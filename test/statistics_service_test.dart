import 'package:duck_count/models/category_model.dart';
import 'package:duck_count/models/statistics_model.dart';
import 'package:duck_count/models/transaction_model.dart';
import 'package:duck_count/models/transaction_type.dart';
import 'package:duck_count/services/statistics_service.dart';
import 'package:duck_count/utils/date_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const foodParent = CategoryModel(
    id: 1,
    name: '餐饮美食',
    type: TransactionType.expense,
    iconKey: 'restaurant',
    colorValue: 0xFFE8985E,
  );
  const coffeeSub = CategoryModel(
    id: 2,
    name: '咖啡奶茶',
    type: TransactionType.expense,
    parentId: 1,
    iconKey: 'cafe',
    colorValue: 0xFFD98296,
  );
  const lunchSub = CategoryModel(
    id: 3,
    name: '早中晚餐',
    type: TransactionType.expense,
    parentId: 1,
    iconKey: 'ramen',
    colorValue: 0xFFE8985E,
  );
  const transitParent = CategoryModel(
    id: 4,
    name: '交通出行',
    type: TransactionType.expense,
    iconKey: 'subway',
    colorValue: 0xFF6E9BC5,
  );
  const salaryParent = CategoryModel(
    id: 10,
    name: '工资薪水',
    type: TransactionType.income,
    iconKey: 'wallet',
    colorValue: 0xFF52A684,
  );

  TransactionWithCategory makeTx({
    required int id,
    required TransactionType type,
    required int amountCents,
    required CategoryModel category,
    CategoryModel? parent,
    required DateTime occurredAt,
  }) {
    return TransactionWithCategory(
      record: TransactionRecord(
        id: id,
        type: type,
        amountCents: amountCents,
        categoryId: category.id!,
        note: '',
        occurredAt: occurredAt,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
      category: category,
      parentCategory: parent,
    );
  }

  group('StatisticsService', () {
    test('computes week range Mon-Sun and fills 7 daily trend buckets', () {
      // 2026-11-28 is Saturday -> week is 2026-11-23 (Mon) to 2026-11-29 (Sun)
      final weekRange = DuckDateUtils.weekRangeFor(DateTime(2026, 11, 28));
      expect(weekRange.startDate, DateTime(2026, 11, 23));
      expect(weekRange.endDate, DateTime(2026, 11, 29));
      expect(weekRange.dayCount, 7);

      final items = [
        makeTx(
          id: 1,
          type: TransactionType.expense,
          amountCents: 2000,
          category: coffeeSub,
          parent: foodParent,
          occurredAt: DateTime(2026, 11, 23, 10, 0),
        ),
        makeTx(
          id: 2,
          type: TransactionType.expense,
          amountCents: 8000,
          category: lunchSub,
          parent: foodParent,
          occurredAt: DateTime(2026, 11, 28, 12, 30),
        ),
        makeTx(
          id: 3,
          type: TransactionType.income,
          amountCents: 50000,
          category: salaryParent,
          occurredAt: DateTime(2026, 11, 28, 18, 0),
        ),
      ];

      final summary = StatisticsService.computeStatistics(
        records: items,
        range: weekRange,
        periodType: StatsPeriodType.week,
        activeType: TransactionType.expense,
      );

      expect(summary.totalExpenseCents, 10000);
      expect(summary.totalIncomeCents, 50000);
      expect(summary.netCents, 40000);
      expect(summary.trendPoints.length, 7);
      expect(summary.trendPoints[0].amountCents, 2000); // 周一
      expect(summary.trendPoints[5].amountCents, 8000); // 周六
      expect(summary.trendPoints[6].amountCents, 0); // 周日
    });

    test('computes two-tier category breakdowns and monthly heatmap', () {
      final monthRange = DuckDateUtils.monthRangeFor(2026, 11);
      final items = [
        makeTx(
          id: 1,
          type: TransactionType.expense,
          amountCents: 3000,
          category: coffeeSub,
          parent: foodParent,
          occurredAt: DateTime(2026, 11, 1, 9, 0),
        ),
        makeTx(
          id: 2,
          type: TransactionType.expense,
          amountCents: 4500,
          category: lunchSub,
          parent: foodParent,
          occurredAt: DateTime(2026, 11, 1, 19, 0),
        ),
        // 直接记在一级大类下
        makeTx(
          id: 3,
          type: TransactionType.expense,
          amountCents: 2500,
          category: transitParent,
          occurredAt: DateTime(2026, 11, 30, 23, 59, 59),
        ),
      ];

      final summary = StatisticsService.computeStatistics(
        records: items,
        range: monthRange,
        periodType: StatsPeriodType.month,
        activeType: TransactionType.expense,
      );

      expect(summary.activeTotalCents, 10000);
      expect(summary.trendPoints.length, 30);
      expect(summary.trendPoints.first.amountCents, 7500);
      expect(summary.trendPoints.last.amountCents, 2500);
      expect(summary.dailyAmountMap[1], 7500);
      expect(summary.dailyAmountMap[30], 2500);

      expect(summary.categoryBreakdowns.length, 2);
      final top = summary.categoryBreakdowns[0];
      expect(top.parentCategory.id, 1);
      expect(top.amountCents, 7500);
      expect(top.ratio, closeTo(0.75, 0.0001));
      expect(top.subcategories.length, 2);
      expect(top.subcategories[0].category.id, 3); // 4500 > 3000
      expect(top.subcategories[1].category.id, 2);
    });

    test('adapts custom date range buckets for weekly and monthly spans', () {
      // 60 天 -> 按周分桶
      final sixtyDays = DateRange(
        startDate: DateTime(2026, 10, 1),
        endDate: DateTime(2026, 11, 29),
      );
      final weeklyStats = StatisticsService.computeStatistics(
        records: const [],
        range: sixtyDays,
        periodType: StatsPeriodType.custom,
        activeType: TransactionType.expense,
      );
      expect(weeklyStats.trendPoints.length, 9);

      // 365 天 -> 按月分桶
      final fullYear = DateRange(
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 12, 31),
      );
      final yearlyCustom = StatisticsService.computeStatistics(
        records: const [],
        range: fullYear,
        periodType: StatsPeriodType.custom,
        activeType: TransactionType.expense,
      );
      expect(yearlyCustom.trendPoints.length, 12);
    });
  });
}
