import '../models/category_model.dart';
import '../models/statistics_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../utils/date_utils.dart';

/// 统计分析核心引擎：支持周报/月报/年报/自定义时间段趋势分桶与两级分类下钻聚合。
class StatisticsService {
  const StatisticsService._();

  static StatisticsSummary computeStatistics({
    required List<TransactionWithCategory> records,
    required DateRange range,
    required StatsPeriodType periodType,
    required TransactionType activeType,
  }) {
    var totalExpense = 0;
    var totalIncome = 0;
    final activeRecords = <TransactionWithCategory>[];

    for (final item in records) {
      if (!range.contains(item.record.occurredAt)) continue;
      if (item.record.type == TransactionType.expense) {
        totalExpense += item.record.amountCents;
      } else {
        totalIncome += item.record.amountCents;
      }
      if (item.record.type == activeType) {
        activeRecords.add(item);
      }
    }

    final activeTotal =
        activeType == TransactionType.expense ? totalExpense : totalIncome;
    final dayCount = range.dayCount < 1 ? 1 : range.dayCount;
    final dailyAverage = activeTotal ~/ dayCount;

    final trendPoints = _buildTrendPoints(
      records: activeRecords,
      range: range,
      periodType: periodType,
    );

    final categoryBreakdowns = _buildCategoryBreakdowns(
      records: activeRecords,
      activeTotal: activeTotal,
      activeType: activeType,
    );

    final dailyAmountMap = <int, int>{};
    if (periodType == StatsPeriodType.month) {
      for (final item in activeRecords) {
        final day = item.record.occurredAt.day;
        dailyAmountMap[day] =
            (dailyAmountMap[day] ?? 0) + item.record.amountCents;
      }
    }

    return StatisticsSummary(
      range: range,
      periodType: periodType,
      activeType: activeType,
      totalExpenseCents: totalExpense,
      totalIncomeCents: totalIncome,
      netCents: totalIncome - totalExpense,
      activeTotalCents: activeTotal,
      dailyAverageCents: dailyAverage,
      transactionCount: activeRecords.length,
      trendPoints: trendPoints,
      categoryBreakdowns: categoryBreakdowns,
      dailyAmountMap: dailyAmountMap,
    );
  }

  static List<TrendPoint> _buildTrendPoints({
    required List<TransactionWithCategory> records,
    required DateRange range,
    required StatsPeriodType periodType,
  }) {
    int dayBucketKey(DateTime dt) =>
        DateTime(dt.year, dt.month, dt.day).millisecondsSinceEpoch;

    switch (periodType) {
      case StatsPeriodType.week:
        return _fillBuckets(
          _buildDailyBuckets(range, useWeekdayLabels: true),
          records,
          bucketKeyOf: dayBucketKey,
        );
      case StatsPeriodType.month:
        return _fillBuckets(
          _buildDailyBuckets(range, useWeekdayLabels: false),
          records,
          bucketKeyOf: dayBucketKey,
        );
      case StatsPeriodType.year:
        return _buildMonthlyBuckets(range, records);
      case StatsPeriodType.custom:
        final days = range.dayCount;
        if (days <= 31) {
          return _fillBuckets(
            _buildDailyBuckets(range, useWeekdayLabels: false),
            records,
            bucketKeyOf: dayBucketKey,
          );
        }
        if (days <= 180) {
          return _buildWeeklyBuckets(range, records);
        }
        return _buildMonthlyBuckets(range, records);
    }
  }

  static List<TrendPoint> _buildDailyBuckets(
    DateRange range, {
    required bool useWeekdayLabels,
  }) {
    final buckets = <TrendPoint>[];
    final totalDays = range.dayCount;
    for (var i = 0; i < totalDays; i++) {
      final date = DateTime(
        range.startDate.year,
        range.startDate.month,
        range.startDate.day + i,
      );
      buckets.add(
        TrendPoint(
          label: useWeekdayLabels
              ? DuckDateUtils.weekdayLabel(date)
              : '${date.day}',
          tooltipLabel:
              '${date.month}月${date.day}日 (${DuckDateUtils.weekdayLabel(date)})',
          bucketStart: date,
          amountCents: 0,
        ),
      );
    }
    return buckets;
  }

  /// 对日桶进行实际金额累加（供 week / month / custom<=31 复用）。
  static List<TrendPoint> _fillBuckets(
    List<TrendPoint> emptyBuckets,
    List<TransactionWithCategory> records, {
    required int Function(DateTime dt) bucketKeyOf,
  }) {
    final totals = <int, int>{};
    for (final item in records) {
      final key = bucketKeyOf(item.record.occurredAt);
      totals[key] = (totals[key] ?? 0) + item.record.amountCents;
    }
    return emptyBuckets
        .map(
          (b) => TrendPoint(
            label: b.label,
            tooltipLabel: b.tooltipLabel,
            bucketStart: b.bucketStart,
            amountCents: totals[bucketKeyOf(b.bucketStart)] ?? 0,
          ),
        )
        .toList();
  }

  static List<TrendPoint> _buildWeeklyBuckets(
    DateRange range,
    List<TransactionWithCategory> records,
  ) {
    final buckets = <TrendPoint>[];
    var cursor = range.startDate;
    while (!cursor.isAfter(range.endDate)) {
      final chunkEndCandidate = DateTime(cursor.year, cursor.month, cursor.day + 6);
      final chunkEnd = chunkEndCandidate.isAfter(range.endDate)
          ? range.endDate
          : chunkEndCandidate;
      final startMs = cursor.millisecondsSinceEpoch;
      final endExclusiveMs = DateTime(
        chunkEnd.year,
        chunkEnd.month,
        chunkEnd.day + 1,
      ).millisecondsSinceEpoch;

      var sum = 0;
      for (final item in records) {
        final ms = item.record.occurredAt.millisecondsSinceEpoch;
        if (ms >= startMs && ms < endExclusiveMs) {
          sum += item.record.amountCents;
        }
      }
      buckets.add(
        TrendPoint(
          label: '${cursor.month}/${cursor.day}',
          tooltipLabel:
              '${cursor.month}/${cursor.day} - ${chunkEnd.month}/${chunkEnd.day}',
          bucketStart: cursor,
          amountCents: sum,
        ),
      );
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 7);
    }
    return buckets;
  }

  static List<TrendPoint> _buildMonthlyBuckets(
    DateRange range,
    List<TransactionWithCategory> records,
  ) {
    final totalsByYm = <int, int>{};
    for (final item in records) {
      final dt = item.record.occurredAt;
      final ym = dt.year * 100 + dt.month;
      totalsByYm[ym] = (totalsByYm[ym] ?? 0) + item.record.amountCents;
    }

    final buckets = <TrendPoint>[];
    var year = range.startDate.year;
    var month = range.startDate.month;
    final endYm = range.endDate.year * 100 + range.endDate.month;

    while (year * 100 + month <= endYm) {
      final ym = year * 100 + month;
      final includeYear = range.startDate.year != range.endDate.year;
      final label = includeYear ? '${year % 100}/$month月' : '$month月';
      buckets.add(
        TrendPoint(
          label: label,
          tooltipLabel: '$year年$month月',
          bucketStart: DateTime(year, month, 1),
          amountCents: totalsByYm[ym] ?? 0,
        ),
      );
      month++;
      if (month > 12) {
        month = 1;
        year++;
      }
    }
    return buckets;
  }

  static List<CategoryBreakdown> _buildCategoryBreakdowns({
    required List<TransactionWithCategory> records,
    required int activeTotal,
    required TransactionType activeType,
  }) {
    if (records.isEmpty || activeTotal <= 0) return const [];

    final parentModels = <int, CategoryModel>{};
    final parentAmounts = <int, int>{};
    final parentCounts = <int, int>{};
    final subModelsByParent = <int, Map<int, CategoryModel>>{};
    final subAmountsByParent = <int, Map<int, int>>{};
    final subCountsByParent = <int, Map<int, int>>{};

    for (final item in records) {
      final fallbackCategory = CategoryModel(
        id: -1,
        name: '未分类',
        type: activeType,
        iconKey: 'category',
        colorValue: 0xFFA89E94,
      );
      final category = item.category ?? fallbackCategory;
      final parent = item.parentCategory ?? category;
      final parentId = parent.id ?? -1;
      final subId = category.id ?? parentId;

      parentModels[parentId] = parent;
      parentAmounts[parentId] =
          (parentAmounts[parentId] ?? 0) + item.record.amountCents;
      parentCounts[parentId] = (parentCounts[parentId] ?? 0) + 1;

      subModelsByParent.putIfAbsent(parentId, () => {})[subId] = category;
      final subAmtMap = subAmountsByParent.putIfAbsent(parentId, () => {});
      subAmtMap[subId] = (subAmtMap[subId] ?? 0) + item.record.amountCents;
      final subCntMap = subCountsByParent.putIfAbsent(parentId, () => {});
      subCntMap[subId] = (subCntMap[subId] ?? 0) + 1;
    }

    final result = <CategoryBreakdown>[];
    for (final parentId in parentModels.keys) {
      final parent = parentModels[parentId]!;
      final parentAmt = parentAmounts[parentId] ?? 0;
      final parentCnt = parentCounts[parentId] ?? 0;

      final subMap = subModelsByParent[parentId] ?? {};
      final subList = <SubcategoryBreakdown>[];
      for (final subId in subMap.keys) {
        final subModel = subMap[subId]!;
        final subAmt = subAmountsByParent[parentId]?[subId] ?? 0;
        final subCnt = subCountsByParent[parentId]?[subId] ?? 0;
        subList.add(
          SubcategoryBreakdown(
            category: subModel,
            amountCents: subAmt,
            count: subCnt,
            ratio: parentAmt > 0 ? subAmt / parentAmt : 0.0,
          ),
        );
      }
      subList.sort((a, b) => b.amountCents.compareTo(a.amountCents));

      result.add(
        CategoryBreakdown(
          parentCategory: parent,
          amountCents: parentAmt,
          count: parentCnt,
          ratio: activeTotal > 0 ? parentAmt / activeTotal : 0.0,
          subcategories: subList,
        ),
      );
    }

    result.sort((a, b) => b.amountCents.compareTo(a.amountCents));
    return result;
  }
}
