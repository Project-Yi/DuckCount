import 'package:material_ui/material_ui.dart';

import '../../theme/duck_colors.dart';

/// 月度消费 4 阶暖杏色热力日历（仅月报展示），点击日期展开当日账单。
class MonthlyHeatmap extends StatelessWidget {
  const MonthlyHeatmap({
    super.key,
    required this.year,
    required this.month,
    required this.dailyAmountMap,
    required this.accentColor,
    required this.onDayTap,
  });

  final int year;
  final int month;
  final Map<int, int> dailyAmountMap;
  final Color accentColor;
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // 周一 = 1 -> 0 blanks
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    final maxAmount = dailyAmountMap.values.fold<int>(
      0,
      (prev, e) => e > prev ? e : prev,
    );

    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];

    return Column(
      children: [
        Row(
          children: [
            for (final w in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: dc.textTertiary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var r = 0; r < rows; r++) ...[
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: _buildCell(
                    context,
                    dc,
                    cellIndex: r * 7 + c,
                    leadingBlanks: leadingBlanks,
                    daysInMonth: daysInMonth,
                    maxAmount: maxAmount,
                  ),
                ),
            ],
          ),
          if (r < rows - 1) const SizedBox(height: 6),
        ],
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '少',
              style: TextStyle(fontSize: 11, color: dc.textTertiary),
            ),
            const SizedBox(width: 4),
            for (final level in [0.0, 0.22, 0.45, 0.72, 1.0])
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: level == 0
                      ? dc.bgSubtle
                      : accentColor.withValues(alpha: level),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            const SizedBox(width: 4),
            Text(
              '多',
              style: TextStyle(fontSize: 11, color: dc.textTertiary),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCell(
    BuildContext context,
    DuckColors dc, {
    required int cellIndex,
    required int leadingBlanks,
    required int daysInMonth,
    required int maxAmount,
  }) {
    final dayNumber = cellIndex - leadingBlanks + 1;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 36);
    }

    final amount = dailyAmountMap[dayNumber] ?? 0;
    final ratio = maxAmount > 0 ? amount / maxAmount : 0.0;

    final double? alpha;
    if (amount <= 0) {
      alpha = null;
    } else if (ratio <= 0.25) {
      alpha = 0.22;
    } else if (ratio <= 0.50) {
      alpha = 0.44;
    } else if (ratio <= 0.75) {
      alpha = 0.68;
    } else {
      alpha = 0.92;
    }

    final bgColor =
        alpha == null ? dc.bgSubtle : accentColor.withValues(alpha: alpha);
    final textColor = alpha != null && alpha >= 0.68
        ? Colors.white
        : (amount > 0 ? dc.textPrimary : dc.textTertiary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: InkWell(
        onTap: amount > 0
            ? () => onDayTap(DateTime(year, month, dayNumber))
            : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$dayNumber',
            style: TextStyle(
              fontSize: 12,
              fontWeight: amount > 0 ? FontWeight.w600 : FontWeight.w400,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
