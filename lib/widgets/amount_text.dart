import 'package:material_ui/material_ui.dart';

import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';

/// 金融等宽数字展示组件：支持「大号整数 + 缩小弱化小数」风格排版。
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.cents,
    this.prefix = '¥',
    this.color,
    this.integerFontSize = 34,
    this.decimalFontSize = 18,
    this.prefixFontSize,
    this.fontWeight = FontWeight.w700,
    this.decimalOpacity = 0.6,
    this.fitScaleDown = false,
  });

  final int cents;
  final String prefix;
  final Color? color;
  final double integerFontSize;
  final double decimalFontSize;
  final double? prefixFontSize;
  final FontWeight fontWeight;
  final double decimalOpacity;
  final bool fitScaleDown;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final resolvedColor = color ?? dc.textPrimary;
    final parts = DuckTypography.splitCents(cents);
    final resolvedPrefix = parts.isNegative && !prefix.startsWith('-')
        ? '-$prefix'
        : prefix;

    final rich = Text.rich(
      TextSpan(
        style: TextStyle(
          color: resolvedColor,
          fontFeatures: DuckTypography.tabularFeatures,
          height: 1.1,
        ),
        children: [
          if (resolvedPrefix.isNotEmpty)
            TextSpan(
              text: resolvedPrefix,
              style: TextStyle(
                fontSize: prefixFontSize ?? (integerFontSize * 0.62),
                fontWeight: FontWeight.w600,
              ),
            ),
          TextSpan(
            text: parts.integerText,
            style: TextStyle(
              fontSize: integerFontSize,
              fontWeight: fontWeight,
              letterSpacing: -0.4,
            ),
          ),
          TextSpan(
            text: parts.decimalText,
            style: TextStyle(
              fontSize: decimalFontSize,
              fontWeight: FontWeight.w600,
              color: resolvedColor.withValues(alpha: decimalOpacity),
            ),
          ),
        ],
      ),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );

    if (fitScaleDown) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: rich,
      );
    }
    return rich;
  }
}

/// 金额变化平滑滚动过渡组件（250-350ms 温柔曲线）。
class AnimatedAmountText extends StatelessWidget {
  const AnimatedAmountText({
    super.key,
    required this.cents,
    this.prefix = '¥',
    this.color,
    this.integerFontSize = 34,
    this.decimalFontSize = 18,
    this.fitScaleDown = true,
  });

  final int cents;
  final String prefix;
  final Color? color;
  final double integerFontSize;
  final double decimalFontSize;
  final bool fitScaleDown;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: cents.toDouble()),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return AmountText(
          cents: value.round(),
          prefix: prefix,
          color: color,
          integerFontSize: integerFontSize,
          decimalFontSize: decimalFontSize,
          fitScaleDown: fitScaleDown,
        );
      },
    );
  }
}
