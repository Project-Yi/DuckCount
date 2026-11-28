import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/statistics_model.dart';
import '../../theme/duck_colors.dart';
import '../amount_text.dart';

/// 粗圆角环形图：扇区间保留 4dp 呼吸缝隙，圆心展示总金额或当前选中大类。
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.breakdowns,
    required this.totalCents,
    required this.centerLabel,
    this.selectedParentId,
    this.onSliceTap,
    this.size = 210,
  });

  final List<CategoryBreakdown> breakdowns;
  final int totalCents;
  final String centerLabel;
  final int? selectedParentId;
  final ValueChanged<int?>? onSliceTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final selectedSlice = selectedParentId == null
        ? null
        : breakdowns
            .where((b) => b.parentCategory.id == selectedParentId)
            .firstOrNull;

    final displayCents = selectedSlice?.amountCents ?? totalCents;
    final displayTitle = selectedSlice?.parentCategory.name ?? centerLabel;

    return GestureDetector(
      onTapUp: breakdowns.isEmpty || onSliceTap == null
          ? null
          : (details) => _handleTap(details.localPosition),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _DonutPainter(
                breakdowns: breakdowns,
                dc: dc,
                selectedParentId: selectedParentId,
              ),
            ),
            SizedBox(
              width: size * 0.56,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: dc.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AmountText(
                    cents: displayCents,
                    integerFontSize: 22,
                    decimalFontSize: 13,
                    fitScaleDown: true,
                  ),
                  if (selectedSlice != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '${(selectedSlice.ratio * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(selectedSlice.parentCategory.colorValue),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleTap(Offset localPosition) {
    final center = Offset(size / 2, size / 2);
    final delta = localPosition - center;
    final dist = delta.distance;
    final outerRadius = size / 2 - 10;
    final innerRadius = outerRadius - 32;
    if (dist < innerRadius || dist > outerRadius + 10) {
      onSliceTap?.call(null);
      return;
    }

    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;

    var cursor = 0.0;
    for (final item in breakdowns) {
      final sweep = item.ratio * math.pi * 2;
      if (angle >= cursor && angle <= cursor + sweep) {
        final id = item.parentCategory.id;
        onSliceTap?.call(selectedParentId == id ? null : id);
        return;
      }
      cursor += sweep;
    }
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.breakdowns,
    required this.dc,
    required this.selectedParentId,
  });

  final List<CategoryBreakdown> breakdowns;
  final DuckColors dc;
  final int? selectedParentId;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 22.0;
    final radius = size.width / 2 - strokeWidth / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (breakdowns.isEmpty) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = dc.bgSubtle
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      return;
    }

    if (breakdowns.length == 1) {
      final slice = breakdowns.first;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Color(slice.parentCategory.colorValue)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      return;
    }

    // 按 4dp 呼吸间隙及圆角端点宽度折算角度，避免小扇区反折
    final capCompensation = strokeWidth / radius;
    final gapAngle = (4.0 / radius) + capCompensation;
    var startAngle = -math.pi / 2;

    for (final item in breakdowns) {
      final fullSweep = item.ratio * math.pi * 2;
      final isSelected = selectedParentId == item.parentCategory.id;
      final effectiveStroke = isSelected ? strokeWidth + 4 : strokeWidth;
      final alpha = (selectedParentId != null && !isSelected) ? 0.35 : 1.0;

      final paint = Paint()
        ..color = Color(item.parentCategory.colorValue).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = effectiveStroke
        ..strokeCap = StrokeCap.round;

      final arcStart = startAngle + gapAngle / 2;
      final drawSweep = math.max(0.02, fullSweep - gapAngle);
      final path = Path();
      if (drawSweep > math.pi * 0.9) {
        final half = drawSweep / 2;
        path.arcTo(rect, arcStart, half, true);
        path.arcTo(rect, arcStart + half, half, false);
      } else {
        path.arcTo(rect, arcStart, drawSweep, true);
      }
      canvas.drawPath(path, paint);
      startAngle += fullSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.breakdowns != breakdowns ||
        oldDelegate.selectedParentId != selectedParentId ||
        oldDelegate.dc != dc;
  }
}
