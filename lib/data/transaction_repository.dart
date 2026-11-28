import '../models/transaction_model.dart';
import '../utils/date_utils.dart';
import 'category_repository.dart';
import 'database_helper.dart';

/// 账单数据访问层，负责 CRUD、备注搜索及按日倒序归组。
class TransactionRepository {
  TransactionRepository(this._dbHelper, this._categoryRepo);

  final DatabaseHelper _dbHelper;
  final CategoryRepository _categoryRepo;

  Future<TransactionRecord> insert(TransactionRecord record) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final toInsert = record.copyWith(
      note: record.note.trim(),
      createdAt: now,
      updatedAt: now,
    );
    final id = await db.insert('transactions', toInsert.toMap());
    return toInsert.copyWith(id: id);
  }

  Future<void> update(TransactionRecord record) async {
    if (record.id == null) {
      throw ArgumentError('更新账单必须包含有效的 id');
    }
    final db = await _dbHelper.database;
    final updated = record.copyWith(
      note: record.note.trim(),
      updatedAt: DateTime.now(),
    );
    await db.update(
      'transactions',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 查询左闭右开时间区间 `[startMs, endExclusiveMs)` 内的所有账单（从新到旧）。
  Future<List<TransactionWithCategory>> getByDateRange(
    int startMs,
    int endExclusiveMs,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'transactions',
      where: 'occurred_at >= ? AND occurred_at < ?',
      whereArgs: [startMs, endExclusiveMs],
      orderBy: 'occurred_at DESC, id DESC',
    );
    return _attachCategories(rows);
  }

  /// 按备注内容跨全历史模糊搜索（从新到旧）。
  Future<List<TransactionWithCategory>> searchByNote(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return const [];
    final db = await _dbHelper.database;
    final escaped = trimmed
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final rows = await db.query(
      'transactions',
      where: r"note LIKE ? ESCAPE '\' COLLATE NOCASE",
      whereArgs: ['%$escaped%'],
      orderBy: 'occurred_at DESC, id DESC',
    );
    return _attachCategories(rows);
  }

  Future<List<TransactionWithCategory>> _attachCategories(
    List<Map<String, Object?>> rows,
  ) async {
    if (rows.isEmpty) return const [];
    final categoryMap = await _categoryRepo.getAllCategoryMap();
    return rows.map((row) {
      final record = TransactionRecord.fromMap(row);
      final category = categoryMap[record.categoryId];
      final parentCategory =
          category?.parentId != null ? categoryMap[category!.parentId!] : null;
      return TransactionWithCategory(
        record: record,
        category: category,
        parentCategory: parentCategory,
      );
    }).toList();
  }

  /// 将已按时间倒序排列的账单按本地自然日合并为当日卡片分组。
  static List<DailyBillGroup> groupByDay(List<TransactionWithCategory> items) {
    if (items.isEmpty) return const [];

    // 保险起见确保天倒序、天内时间倒序
    final sorted = [...items]..sort((a, b) {
        final cmp = b.record.occurredAt.compareTo(a.record.occurredAt);
        if (cmp != 0) return cmp;
        return (b.record.id ?? 0).compareTo(a.record.id ?? 0);
      });

    final groups = <DailyBillGroup>[];
    DateTime? currentDay;
    var dayItems = <TransactionWithCategory>[];
    var dayExpense = 0;
    var dayIncome = 0;

    void flushGroup() {
      final day = currentDay;
      if (day == null || dayItems.isEmpty) return;
      groups.add(
        DailyBillGroup(
          date: day,
          items: List.unmodifiable(dayItems),
          totalExpenseCents: dayExpense,
          totalIncomeCents: dayIncome,
        ),
      );
    }

    for (final item in sorted) {
      final day = DuckDateUtils.dateOnly(item.record.occurredAt);
      if (currentDay != day) {
        flushGroup();
        currentDay = day;
        dayItems = [];
        dayExpense = 0;
        dayIncome = 0;
      }
      dayItems.add(item);
      if (item.record.type.dbValue == 'expense') {
        dayExpense += item.record.amountCents;
      } else {
        dayIncome += item.record.amountCents;
      }
    }
    flushGroup();
    return groups;
  }
}
