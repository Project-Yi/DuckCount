import '../models/category_model.dart';
import '../models/transaction_type.dart';
import 'database_helper.dart';

/// 分类仓库：提供两级分类树查询与自定义增删改能力。
class CategoryRepository {
  CategoryRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  /// 获取指定收支类型下处于启用状态的两级分类树。
  Future<List<CategoryTreeNode>> getCategoryTree(TransactionType type) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'categories',
      where: 'type = ? AND is_archived = 0',
      whereArgs: [type.dbValue],
      orderBy: 'sort_order ASC, id ASC',
    );
    final categories = rows.map(CategoryModel.fromMap).toList();
    final parents = categories.where((c) => c.parentId == null).toList();
    final childrenByParent = <int, List<CategoryModel>>{};

    for (final cat in categories) {
      final pid = cat.parentId;
      if (pid != null) {
        childrenByParent.putIfAbsent(pid, () => []).add(cat);
      }
    }

    return [
      for (final parent in parents)
        CategoryTreeNode(
          parent: parent,
          children: childrenByParent[parent.id!] ?? const [],
        ),
    ];
  }

  /// 获取包含已归档分类在内的全量映射，用于历史账单与统计完整回显。
  Future<Map<int, CategoryModel>> getAllCategoryMap() async {
    final db = await _dbHelper.database;
    final rows = await db.query('categories', orderBy: 'sort_order ASC, id ASC');
    final map = <int, CategoryModel>{};
    for (final row in rows) {
      final cat = CategoryModel.fromMap(row);
      if (cat.id != null) {
        map[cat.id!] = cat;
      }
    }
    return map;
  }

  /// 新增自定义一级大类。
  Future<CategoryModel> createTopCategory({
    required TransactionType type,
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    final db = await _dbHelper.database;
    final maxSortRow = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) AS max_sort FROM categories WHERE type = ? AND parent_id IS NULL',
      [type.dbValue],
    );
    final nextSort = ((maxSortRow.first['max_sort'] as int?) ?? -1) + 1;

    final model = CategoryModel(
      name: trimmed,
      type: type,
      parentId: null,
      iconKey: iconKey,
      colorValue: colorValue,
      sortOrder: nextSort,
      isSystem: false,
      isArchived: false,
    );
    final id = await db.insert('categories', model.toMap());
    return model.copyWith(id: id);
  }

  /// 在指定大类下新增自定义二级小类。
  Future<CategoryModel> createSubCategory({
    required CategoryModel parent,
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    if (parent.id == null || !parent.isTopLevel) {
      throw ArgumentError('必须在有效的一级大类下创建小类');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    final db = await _dbHelper.database;
    final maxSortRow = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) AS max_sort FROM categories WHERE parent_id = ?',
      [parent.id],
    );
    final nextSort = ((maxSortRow.first['max_sort'] as int?) ?? -1) + 1;

    final model = CategoryModel(
      name: trimmed,
      type: parent.type,
      parentId: parent.id,
      iconKey: iconKey,
      colorValue: colorValue,
      sortOrder: nextSort,
      isSystem: false,
      isArchived: false,
    );
    final id = await db.insert('categories', model.toMap());
    return model.copyWith(id: id);
  }

  /// 更新分类名称、图标或颜色。
  Future<void> updateCategory(CategoryModel category) async {
    if (category.id == null) return;
    final trimmed = category.name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    final db = await _dbHelper.database;
    await db.update(
      'categories',
      {
        'name': trimmed,
        'icon_key': category.iconKey,
        'color_value': category.colorValue,
      },
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  /// 软删除（归档）分类；若归档大类则同步归档其下小类，并保留同类型至少 1 个大类。
  Future<void> archiveCategory(CategoryModel category) async {
    if (category.id == null) return;
    final db = await _dbHelper.database;

    if (category.isTopLevel) {
      final activeTopRows = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM categories WHERE type = ? AND parent_id IS NULL AND is_archived = 0',
        [category.type.dbValue],
      );
      final count = (activeTopRows.first['cnt'] as int?) ?? 0;
      if (count <= 1) {
        throw StateError('至少需要保留一个${category.type.label}大类哦');
      }
      await db.transaction((txn) async {
        await txn.update(
          'categories',
          {'is_archived': 1},
          where: 'id = ? OR parent_id = ?',
          whereArgs: [category.id, category.id],
        );
      });
    } else {
      await db.update(
        'categories',
        {'is_archived': 1},
        where: 'id = ?',
        whereArgs: [category.id],
      );
    }
  }
}
