import 'package:flutter/foundation.dart';

import 'category_model.dart';
import 'transaction_type.dart';

/// 统计维度枚举：周报 / 月报 / 年报 / 自定义时间段。
enum StatsPeriodType {
  week('周报'),
  month('月报'),
  year('年报'),
  custom('自定义');

  const StatsPeriodType(this.label);
  final String label;
}

/// 闭区间自然日期范围，对外提供左闭右开毫秒时间戳边界。
@immutable
class DateRange {
  DateRange({
    required DateTime startDate,
    required DateTime endDate,
  })  : startDate = DateTime(startDate.year, startDate.month, startDate.day),
        endDate = DateTime(endDate.year, endDate.month, endDate.day);

  final DateTime startDate;
  final DateTime endDate;

  int get startMs => startDate.millisecondsSinceEpoch;

  int get endExclusiveMs =>
      DateTime(endDate.year, endDate.month, endDate.day + 1)
          .millisecondsSinceEpoch;

  int get dayCount => endDate.difference(startDate).inDays + 1;

  bool contains(DateTime dt) {
    final ms = dt.millisecondsSinceEpoch;
    return ms >= startMs && ms < endExclusiveMs;
  }

  @override
  bool operator ==(Object other) {
    return other is DateRange &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

/// 趋势折线图上的单个统计分桶节点。
@immutable
class TrendPoint {
  const TrendPoint({
    required this.label,
    required this.tooltipLabel,
    required this.bucketStart,
    required this.amountCents,
  });

  final String label;
  final String tooltipLabel;
  final DateTime bucketStart;
  final int amountCents;
}

/// 二级小类构成明细。
@immutable
class SubcategoryBreakdown {
  const SubcategoryBreakdown({
    required this.category,
    required this.amountCents,
    required this.count,
    required this.ratio,
  });

  final CategoryModel category;
  final int amountCents;
  final int count;
  final double ratio;
}

/// 一级大类构成明细，聚合其下各二级小类。
@immutable
class CategoryBreakdown {
  const CategoryBreakdown({
    required this.parentCategory,
    required this.amountCents,
    required this.count,
    required this.ratio,
    required this.subcategories,
  });

  final CategoryModel parentCategory;
  final int amountCents;
  final int count;
  final double ratio;
  final List<SubcategoryBreakdown> subcategories;
}

/// 完整统计汇总结果。
@immutable
class StatisticsSummary {
  const StatisticsSummary({
    required this.range,
    required this.periodType,
    required this.activeType,
    required this.totalExpenseCents,
    required this.totalIncomeCents,
    required this.netCents,
    required this.activeTotalCents,
    required this.dailyAverageCents,
    required this.transactionCount,
    required this.trendPoints,
    required this.categoryBreakdowns,
    required this.dailyAmountMap,
  });

  final DateRange range;
  final StatsPeriodType periodType;
  final TransactionType activeType;
  final int totalExpenseCents;
  final int totalIncomeCents;
  final int netCents;
  final int activeTotalCents;
  final int dailyAverageCents;
  final int transactionCount;
  final List<TrendPoint> trendPoints;
  final List<CategoryBreakdown> categoryBreakdowns;

  /// 仅当月报时使用：key 为自然日号 `1..31`，value 为当日对应收支总额（分）。
  final Map<int, int> dailyAmountMap;
}
