import 'dart:io';

import 'package:duck_count/data/category_repository.dart';
import 'package:duck_count/data/database_helper.dart';
import 'package:duck_count/data/transaction_repository.dart';
import 'package:duck_count/models/transaction_model.dart';
import 'package:duck_count/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late DatabaseHelper dbHelper;
  late CategoryRepository categoryRepo;
  late TransactionRepository txRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('duck_count_db_test_');
    dbHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      dbPathOverride: p.join(tempDir.path, 'test.db'),
    );
    categoryRepo = CategoryRepository(dbHelper);
    txRepo = TransactionRepository(dbHelper, categoryRepo);
  });

  tearDown(() async {
    await dbHelper.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('CategoryRepository & Seeded Two-Tier Categories', () {
    test('seeds expense and income two-tier categories on creation', () async {
      final expenseTree =
          await categoryRepo.getCategoryTree(TransactionType.expense);
      final incomeTree =
          await categoryRepo.getCategoryTree(TransactionType.income);

      expect(expenseTree.length, greaterThanOrEqualTo(8));
      expect(incomeTree.length, greaterThanOrEqualTo(5));

      final foodNode =
          expenseTree.firstWhere((node) => node.parent.name == '餐饮美食');
      expect(
        foodNode.children.map((c) => c.name),
        containsAll(['早中晚餐', '咖啡奶茶', '零食水果', '粮油调味']),
      );
    });

    test('creates, edits, and archives custom categories safely', () async {
      final customTop = await categoryRepo.createTopCategory(
        type: TransactionType.expense,
        name: '萌宠养育',
        iconKey: 'pets',
        colorValue: 0xFFD6A16B,
      );
      expect(customTop.id, isNotNull);

      final customSub = await categoryRepo.createSubCategory(
        parent: customTop,
        name: '猫粮罐头',
        iconKey: 'pets',
        colorValue: 0xFFE8985E,
      );
      expect(customSub.parentId, customTop.id);

      await categoryRepo.updateCategory(
        customSub.copyWith(name: '主食冻干'),
      );

      final now = DateTime(2026, 11, 28, 14, 30);
      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.expense,
          amountCents: 18800,
          categoryId: customSub.id!,
          note: '双十一囤货',
          occurredAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 归档大类后，不再出现在可选分类树中，但历史账单依然可完整回显！
      await categoryRepo.archiveCategory(customTop);
      final treeAfterArchive =
          await categoryRepo.getCategoryTree(TransactionType.expense);
      expect(
        treeAfterArchive.any((n) => n.parent.id == customTop.id),
        isFalse,
      );

      final bills = await txRepo.getByDateRange(
        DateTime(2026, 11, 1).millisecondsSinceEpoch,
        DateTime(2026, 12, 1).millisecondsSinceEpoch,
      );
      expect(bills.length, 1);
      expect(bills.first.displayCategoryName, '主食冻干');
      expect(bills.first.parentCategoryName, '萌宠养育');
    });
  });

  group('TransactionRepository CRUD, Grouping & Search', () {
    test('groups same-day bills and sorts newest-to-oldest', () async {
      final tree = await categoryRepo.getCategoryTree(TransactionType.expense);
      final coffeeCatId = tree
          .firstWhere((n) => n.parent.name == '餐饮美食')
          .children
          .firstWhere((c) => c.name == '咖啡奶茶')
          .id!;
      final lunchCatId = tree
          .firstWhere((n) => n.parent.name == '餐饮美食')
          .children
          .firstWhere((c) => c.name == '早中晚餐')
          .id!;
      final incomeTree =
          await categoryRepo.getCategoryTree(TransactionType.income);
      final salaryCatId = incomeTree.first.children.first.id!;

      final d1Morning = DateTime(2026, 11, 27, 9, 15);
      final d2Noon = DateTime(2026, 11, 28, 12, 00);
      final d2Afternoon = DateTime(2026, 11, 28, 15, 30);

      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.expense,
          amountCents: 2200,
          categoryId: lunchCatId,
          note: '牛肉面',
          occurredAt: d1Morning,
          createdAt: d1Morning,
          updatedAt: d1Morning,
        ),
      );
      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.income,
          amountCents: 800000,
          categoryId: salaryCatId,
          note: '11月工资',
          occurredAt: d2Noon,
          createdAt: d2Noon,
          updatedAt: d2Noon,
        ),
      );
      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.expense,
          amountCents: 1850,
          categoryId: coffeeCatId,
          note: '瑞幸生椰拿铁',
          occurredAt: d2Afternoon,
          createdAt: d2Afternoon,
          updatedAt: d2Afternoon,
        ),
      );

      final items = await txRepo.getByDateRange(
        DateTime(2026, 11, 1).millisecondsSinceEpoch,
        DateTime(2026, 12, 1).millisecondsSinceEpoch,
      );
      final groups = TransactionRepository.groupByDay(items);

      expect(groups.length, 2);
      // 11月28日排在11月27日之前
      expect(groups[0].date, DateTime(2026, 11, 28));
      expect(groups[0].items.length, 2);
      expect(groups[0].items[0].record.note, '瑞幸生椰拿铁');
      expect(groups[0].items[1].record.note, '11月工资');
      expect(groups[0].totalExpenseCents, 1850);
      expect(groups[0].totalIncomeCents, 800000);

      expect(groups[1].date, DateTime(2026, 11, 27));
      expect(groups[1].totalExpenseCents, 2200);
    });

    test('searches bills by note substring across all dates with wildcard escaping', () async {
      final tree = await categoryRepo.getCategoryTree(TransactionType.expense);
      final catId = tree.first.children.first.id!;

      final oct = DateTime(2026, 10, 5, 10, 0);
      final nov = DateTime(2026, 11, 28, 16, 0);

      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.expense,
          amountCents: 3200,
          categoryId: catId,
          note: '星巴克冰拿铁 50%糖',
          occurredAt: oct,
          createdAt: oct,
          updatedAt: oct,
        ),
      );
      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.expense,
          amountCents: 1900,
          categoryId: catId,
          note: '便利店拿铁咖啡',
          occurredAt: nov,
          createdAt: nov,
          updatedAt: nov,
        ),
      );
      await txRepo.insert(
        TransactionRecord(
          type: TransactionType.expense,
          amountCents: 4500,
          categoryId: catId,
          note: '晚餐火锅',
          occurredAt: nov,
          createdAt: nov,
          updatedAt: nov,
        ),
      );

      final latteResults = await txRepo.searchByNote('拿铁');
      expect(latteResults.length, 2);
      expect(latteResults.first.record.note, '便利店拿铁咖啡');
      expect(latteResults.last.record.note, '星巴克冰拿铁 50%糖');

      // 验证 % 通配符被正确转义，不会匹配所有记录
      final percentResults = await txRepo.searchByNote('50%');
      expect(percentResults.length, 1);
      expect(percentResults.first.record.note, '星巴克冰拿铁 50%糖');

      final blankResults = await txRepo.searchByNote('   ');
      expect(blankResults, isEmpty);
    });
  });
}
