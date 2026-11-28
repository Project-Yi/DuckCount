import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/statistics_model.dart';
import '../../theme/duck_colors.dart';
import '../../theme/duck_typography.dart';

/// 去报表化平滑贝塞尔曲线趋势图，支持点按/滑动查看节点气泡。
class TrendLineChart extends StatefulWidget {
  const TrendLineChart({
    super.key,
    required this.points,
    required this.accentColor,
    this.height = 190,
  });

  final List<TrendPoint> points;
  final Color accentColor;
  final double height;

  @override
  State<TrendLineChart> createState() => _TrendLineChartState();
}

class _TrendLineChartState extends State<TrendLineChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant TrendLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _selectedIndex = null;
    }
  }

  void _selectAtOffset(Offset localPosition, double width) {
    if (widget.points.isEmpty) return;
    const horizontalPad = 14.0;
    final plotWidth = (width - horizontalPad * 2).clamp(1.0, double.infinity);
    final count = widget.points.length;
    if (count == 1) {
      setState(() => _selectedIndex = 0);
      return;
    }
    final ratio = ((localPosition.dx - horizontalPad) / plotWidth).clamp(0.0, 1.0);
    final idx = (ratio * (count - 1)).round().clamp(0, count - 1);
    if (idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final hasNonZero = widget.points.any((p) => p.amountCents > 0);
    final selectedIdx = (_selectedIndex != null &&
            _selectedIndex! < widget.points.length)
        ? _selectedIndex
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) =>
                    _selectAtOffset(d.localPosition, constraints.maxWidth),
                onHorizontalDragUpdate: (d) =>
                    _selectAtOffset(d.localPosition, constraints.maxWidth),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TrendCurvePainter(
                          points: widget.points,
                          accentColor: widget.accentColor,
                          dc: dc,
                          selectedIndex: selectedIdx,
                        ),
                      ),
                    ),
                    if (!hasNonZero)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: dc.bgSubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '这一段还没有流动记录哦',
                            style: TextStyle(
                              fontSize: 12,
                              color: dc.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    if (selectedIdx != null)
                      _buildTooltip(
                        context,
                        widget.points[selectedIdx],
                        selectedIdx,
                        widget.points.length,
                        constraints.maxWidth,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        _buildXAxisLabels(dc),
      ],
    );
  }

  Widget _buildTooltip(
    BuildContext context,
    TrendPoint point,
    int index,
    int total,
    double maxWidth,
  ) {
    final dc = context.duckColors;
    const horizontalPad = 14.0;
    final plotWidth = (maxWidth - horizontalPad * 2).clamp(1.0, double.infinity);
    final x = total <= 1
        ? maxWidth / 2
        : horizontalPad + (plotWidth * index / (total - 1));
    const bubbleWidth = 140.0;
    final left = (x - bubbleWidth / 2).clamp(4.0, (maxWidth - bubbleWidth - 4.0).clamp(4.0, maxWidth));

    return Positioned(
      top: 4,
      left: left,
      width: bubbleWidth,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: dc.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: dc.borderHairline, width: 1),
          boxShadow: dc.isDark
              ? null
              : [
                  BoxShadow(
                    color: dc.textPrimary.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              point.tooltipLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: dc.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              DuckTypography.formatCents(point.amountCents),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: widget.accentColor,
                fontFeatures: DuckTypography.tabularFeatures,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildXAxisLabels(DuckColors dc) {
    final pts = widget.points;
    if (pts.isEmpty) return const SizedBox.shrink();

    // 控制最多显示 ~7 个横轴刻度避免挤叠
    final count = pts.length;
    final step = count <= 7 ? 1 : (count / 6).ceil();
    final indices = <int>[];
    for (var i = 0; i < count; i += step) {
      indices.add(i);
    }
    if (indices.last != count - 1) {
      if (count - 1 - indices.last < (step / 2)) {
        indices[indices.length - 1] = count - 1;
      } else {
        indices.add(count - 1);
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final idx in indices)
            Text(
              pts[idx].label,
              style: TextStyle(
                fontSize: 11,
                color: _selectedIndex == idx
                    ? widget.accentColor
                    : dc.textTertiary,
                fontWeight: _selectedIndex == idx
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
        ],
      ),
    );
  }
}

class _TrendCurvePainter extends CustomPainter {
  _TrendCurvePainter({
    required this.points,
    required this.accentColor,
    required this.dc,
    required this.selectedIndex,
  });

  final List<TrendPoint> points;
  final Color accentColor;
  final DuckColors dc;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const topPad = 48.0;
    const bottomPad = 14.0;
    const horizontalPad = 14.0;

    final plotHeight = math.max(10.0, size.height - topPad - bottomPad);
    final plotWidth = math.max(10.0, size.width - horizontalPad * 2);
    final baselineY = topPad + plotHeight;

    // 极淡底线，无生硬网格线
    final basePaint = Paint()
      ..color = dc.borderHairline
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(horizontalPad, baselineY),
      Offset(size.width - horizontalPad, baselineY),
      basePaint,
    );

    final maxAmount = points.fold<int>(
      0,
      (prev, e) => e.amountCents > prev ? e.amountCents : prev,
    );

    if (maxAmount <= 0) {
      // 全零时绘制柔和基线虚感曲线
      final zeroLine = Paint()
        ..color = accentColor.withValues(alpha: 0.28)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(horizontalPad, baselineY - 2),
        Offset(size.width - horizontalPad, baselineY - 2),
        zeroLine,
      );
      return;
    }

    final coords = <Offset>[];
    final count = points.length;
    for (var i = 0; i < count; i++) {
      final x = count == 1
          ? size.width / 2
          : horizontalPad + plotWidth * i / (count - 1);
      final ratio = points[i].amountCents / maxAmount;
      final y = baselineY - ratio * plotHeight;
      coords.add(Offset(x, y));
    }

    if (coords.length == 1) {
      canvas.drawCircle(coords.first, 5, Paint()..color = accentColor);
      return;
    }

    // 构造防过冲单调平滑曲线（Control points clamped within segment y range）
    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // 下方暖色垂直渐变填充
    final fillPath = Path.from(linePath)
      ..lineTo(coords.last.dx, baselineY)
      ..lineTo(coords.first.dx, baselineY)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: dc.isDark ? 0.28 : 0.22),
          accentColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, topPad, size.width, plotHeight));

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    // 选中节点垂直指示线与圆点
    if (selectedIndex != null && selectedIndex! < coords.length) {
      final sel = coords[selectedIndex!];
      canvas.drawLine(
        Offset(sel.dx, topPad),
        Offset(sel.dx, baselineY),
        Paint()
          ..color = accentColor.withValues(alpha: 0.25)
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(
        sel,
        6.5,
        Paint()..color = dc.surfaceCard,
      );
      canvas.drawCircle(
        sel,
        4.5,
        Paint()..color = accentColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendCurvePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.dc != dc;
  }
}
