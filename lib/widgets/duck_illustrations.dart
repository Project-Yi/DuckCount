import 'package:material_ui/material_ui.dart';

import '../theme/duck_colors.dart';

/// 预算健康度情绪状态。
enum BudgetMood { relaxed, caution, over }

/// 10% 轻手绘触点一：空状态「小鸭子与热咖啡」简笔插画。
class DuckEmptyIllustration extends StatelessWidget {
  const DuckEmptyIllustration({
    super.key,
    this.size = 128,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DuckEmptyPainter(dc),
      ),
    );
  }
}

class _DuckEmptyPainter extends CustomPainter {
  _DuckEmptyPainter(this.dc);

  final DuckColors dc;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 淡杏奶油背景圆盘
    final backdropPaint = Paint()
      ..color = dc.brandSoft.withValues(alpha: dc.isDark ? 0.7 : 0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.5, h * 0.54), w * 0.39, backdropPaint);

    // 地面投影椭圆
    final shadowPaint = Paint()
      ..color = dc.borderHairline.withValues(alpha: 0.7)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.83),
        width: w * 0.62,
        height: h * 0.08,
      ),
      shadowPaint,
    );

    // 暖鸭身体与头部（奶油黄）
    final bodyPaint = Paint()
      ..color = const Color(0xFFF6D98C)
      ..style = PaintingStyle.fill;
    final outlinePaint = Paint()
      ..color = dc.textSecondary.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 身体椭圆
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.43, h * 0.67),
      width: w * 0.40,
      height: h * 0.29,
    );
    canvas.drawOval(bodyRect, bodyPaint);
    canvas.drawOval(bodyRect, outlinePaint);

    // 小翅膀
    final wingPath = Path()
      ..moveTo(w * 0.34, h * 0.63)
      ..quadraticBezierTo(w * 0.45, h * 0.59, w * 0.48, h * 0.70)
      ..quadraticBezierTo(w * 0.39, h * 0.75, w * 0.34, h * 0.68);
    canvas.drawPath(
      wingPath,
      Paint()..color = const Color(0xFFEBC66A),
    );
    canvas.drawPath(wingPath, outlinePaint);

    // 头部圆形
    final headCenter = Offset(w * 0.45, h * 0.44);
    final headRadius = w * 0.145;
    canvas.drawCircle(headCenter, headRadius, bodyPaint);
    canvas.drawCircle(headCenter, headRadius, outlinePaint);

    // 头顶呆毛
    final tuftPath = Path()
      ..moveTo(w * 0.44, h * 0.30)
      ..quadraticBezierTo(w * 0.40, h * 0.22, w * 0.47, h * 0.25)
      ..quadraticBezierTo(w * 0.49, h * 0.21, w * 0.50, h * 0.29);
    canvas.drawPath(tuftPath, outlinePaint);

    // 暖陶橘扁鸭嘴
    final beakRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.59, h * 0.46),
        width: w * 0.12,
        height: h * 0.065,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(beakRect, Paint()..color = dc.brandPrimary);
    canvas.drawRRect(beakRect, outlinePaint);

    // 微笑弯弯眼与红润腮红
    final eyePaint = Paint()
      ..color = dc.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final eyePath = Path()
      ..moveTo(w * 0.46, h * 0.42)
      ..quadraticBezierTo(w * 0.485, h * 0.395, w * 0.51, h * 0.42);
    canvas.drawPath(eyePath, eyePaint);

    canvas.drawCircle(
      Offset(w * 0.43, h * 0.47),
      w * 0.025,
      Paint()..color = const Color(0xFFD98296).withValues(alpha: 0.45),
    );

    // 旁边的热咖啡杯
    final cupRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.66, h * 0.63, w * 0.17, h * 0.16),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
    );
    canvas.drawRRect(cupRect, Paint()..color = dc.surfaceCard);
    canvas.drawRRect(cupRect, outlinePaint);

    // 杯把手
    final handlePath = Path()
      ..moveTo(w * 0.83, h * 0.66)
      ..quadraticBezierTo(w * 0.89, h * 0.66, w * 0.88, h * 0.71)
      ..quadraticBezierTo(w * 0.88, h * 0.75, w * 0.83, h * 0.74);
    canvas.drawPath(handlePath, outlinePaint);

    // 热气波浪线
    final steamPaint = Paint()
      ..color = dc.brandPrimary.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final steam1 = Path()
      ..moveTo(w * 0.71, h * 0.59)
      ..quadraticBezierTo(w * 0.69, h * 0.54, w * 0.72, h * 0.50);
    final steam2 = Path()
      ..moveTo(w * 0.77, h * 0.59)
      ..quadraticBezierTo(w * 0.79, h * 0.54, w * 0.76, h * 0.49);
    canvas.drawPath(steam1, steamPaint);
    canvas.drawPath(steam2, steamPaint);
  }

  @override
  bool shouldRepaint(covariant _DuckEmptyPainter oldDelegate) =>
      oldDelegate.dc != dc;
}

/// 10% 轻手绘触点二：28dp 预算情绪小徽章。
class BudgetMoodBadge extends StatelessWidget {
  const BudgetMoodBadge({
    super.key,
    required this.mood,
    this.size = 28,
  });

  final BudgetMood mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BudgetMoodPainter(mood, dc),
      ),
    );
  }
}

class _BudgetMoodPainter extends CustomPainter {
  _BudgetMoodPainter(this.mood, this.dc);

  final BudgetMood mood;
  final DuckColors dc;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;

    final bgColor = switch (mood) {
      BudgetMood.relaxed => dc.financeIncome.withValues(alpha: 0.16),
      BudgetMood.caution => dc.statusWarning.withValues(alpha: 0.18),
      BudgetMood.over => dc.statusOver.withValues(alpha: 0.18),
    };
    final accentColor = switch (mood) {
      BudgetMood.relaxed => dc.financeIncome,
      BudgetMood.caution => dc.statusWarning,
      BudgetMood.over => dc.statusOver,
    };

    canvas.drawCircle(c, r, Paint()..color = bgColor);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = accentColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final facePaint = Paint()
      ..color = dc.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = dc.textPrimary
      ..style = PaintingStyle.fill;

    switch (mood) {
      case BudgetMood.relaxed:
        // 弯弯笑眼 + 微笑小嘴
        final leftEye = Path()
          ..moveTo(c.dx - r * 0.42, c.dy - r * 0.08)
          ..quadraticBezierTo(
              c.dx - r * 0.28, c.dy - r * 0.26, c.dx - r * 0.14, c.dy - r * 0.08);
        final rightEye = Path()
          ..moveTo(c.dx + r * 0.14, c.dy - r * 0.08)
          ..quadraticBezierTo(
              c.dx + r * 0.28, c.dy - r * 0.26, c.dx + r * 0.42, c.dy - r * 0.08);
        canvas.drawPath(leftEye, facePaint);
        canvas.drawPath(rightEye, facePaint);
        final smile = Path()
          ..moveTo(c.dx - r * 0.26, c.dy + r * 0.18)
          ..quadraticBezierTo(
              c.dx, c.dy + r * 0.42, c.dx + r * 0.26, c.dy + r * 0.18);
        canvas.drawPath(smile, facePaint);
      case BudgetMood.caution:
        // 小圆眼 + 认真抿嘴 + 额头小汗滴
        canvas.drawCircle(Offset(c.dx - r * 0.28, c.dy - r * 0.10), 1.4, dotPaint);
        canvas.drawCircle(Offset(c.dx + r * 0.28, c.dy - r * 0.10), 1.4, dotPaint);
        final mouth = Path()
          ..moveTo(c.dx - r * 0.22, c.dy + r * 0.24)
          ..quadraticBezierTo(
              c.dx, c.dy + r * 0.18, c.dx + r * 0.22, c.dy + r * 0.26);
        canvas.drawPath(mouth, facePaint);
        // 汗滴
        canvas.drawCircle(
          Offset(c.dx + r * 0.56, c.dy - r * 0.42),
          2.0,
          Paint()..color = const Color(0xFF6E9BC5),
        );
      case BudgetMood.over:
        // 温柔抱抱笑眼 + 小红心点缀
        canvas.drawCircle(Offset(c.dx - r * 0.28, c.dy - r * 0.08), 1.4, dotPaint);
        canvas.drawCircle(Offset(c.dx + r * 0.28, c.dy - r * 0.08), 1.4, dotPaint);
        final gentleMouth = Path()
          ..moveTo(c.dx - r * 0.20, c.dy + r * 0.20)
          ..quadraticBezierTo(
              c.dx, c.dy + r * 0.34, c.dx + r * 0.20, c.dy + r * 0.20);
        canvas.drawPath(gentleMouth, facePaint);
        canvas.drawCircle(
          Offset(c.dx - r * 0.45, c.dy + r * 0.12),
          2.0,
          Paint()..color = accentColor.withValues(alpha: 0.5),
        );
        canvas.drawCircle(
          Offset(c.dx + r * 0.45, c.dy + r * 0.12),
          2.0,
          Paint()..color = accentColor.withValues(alpha: 0.5),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _BudgetMoodPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.dc != dc;
}
