import '../models/statistics_model.dart';

/// 记账鸭日期计算与本地化显示工具。
class DuckDateUtils {
  const DuckDateUtils._();

  static const List<String> _weekdays = [
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  static String weekdayLabel(DateTime date) => _weekdays[date.weekday - 1];

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// 账单卡片头部日期格式化：今天 / 昨天 / M月d日 周X（跨年附带年份）。
  static String formatDayHeader(DateTime date, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final target = dateOnly(date);
    final diff = today.difference(target).inDays;
    final weekday = weekdayLabel(target);

    if (diff == 0) {
      return '今天 · ${target.month}月${target.day}日 $weekday';
    }
    if (diff == 1) {
      return '昨天 · ${target.month}月${target.day}日 $weekday';
    }
    if (target.year != today.year) {
      return '${target.year}年${target.month}月${target.day}日 $weekday';
    }
    return '${target.month}月${target.day}日 $weekday';
  }

  static String formatTimeHm(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatFullDateTime(DateTime dt) {
    return '${dt.year}年${dt.month}月${dt.day}日 ${formatTimeHm(dt)}';
  }

  static String formatMonthLabel(DateTime month) {
    return '${month.year}年${month.month}月';
  }

  /// 获取某日期所在自然周（周一为起点，周日为终点）。
  static DateRange weekRangeFor(DateTime anchor) {
    final d = dateOnly(anchor);
    final start = DateTime(d.year, d.month, d.day - (d.weekday - 1));
    final end = DateTime(start.year, start.month, start.day + 6);
    return DateRange(startDate: start, endDate: end);
  }

  /// 获取某月完整自然月区间。
  static DateRange monthRangeFor(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0);
    return DateRange(startDate: start, endDate: end);
  }

  /// 获取某年完整自然年区间。
  static DateRange yearRangeFor(int year) {
    return DateRange(
      startDate: DateTime(year, 1, 1),
      endDate: DateTime(year, 12, 31),
    );
  }

  /// 统计周期标题文案。
  static String formatPeriodTitle(
    StatsPeriodType type,
    DateRange range, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    switch (type) {
      case StatsPeriodType.week:
        final currentWeek = weekRangeFor(ref);
        if (range == currentWeek) {
          return '本周 (${range.startDate.month}/${range.startDate.day} - ${range.endDate.month}/${range.endDate.day})';
        }
        if (range.startDate.year != range.endDate.year) {
          return '${range.startDate.year}.${range.startDate.month}.${range.startDate.day} - ${range.endDate.year}.${range.endDate.month}.${range.endDate.day}';
        }
        return '${range.startDate.year}年 ${range.startDate.month}/${range.startDate.day} - ${range.endDate.month}/${range.endDate.day}';
      case StatsPeriodType.month:
        return '${range.startDate.year}年${range.startDate.month}月';
      case StatsPeriodType.year:
        return '${range.startDate.year}年';
      case StatsPeriodType.custom:
        if (range.startDate.year == range.endDate.year) {
          return '${range.startDate.year}年 ${range.startDate.month}/${range.startDate.day} - ${range.endDate.month}/${range.endDate.day}';
        }
        return '${range.startDate.year}/${range.startDate.month}/${range.startDate.day} - ${range.endDate.year}/${range.endDate.month}/${range.endDate.day}';
    }
  }
}
