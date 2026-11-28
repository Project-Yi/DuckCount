import 'package:material_ui/material_ui.dart';

/// 拆分后的金额展示结构，用于实现「大号整数 + 缩小的弱化小数」金融排版。
@immutable
class FormattedMoneyParts {
  const FormattedMoneyParts({
    required this.isNegative,
    required this.integerText,
    required this.decimalText,
  });

  final bool isNegative;
  final String integerText;
  final String decimalText;
}

class DuckTypography {
  const DuckTypography._();

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  /// 将整型分金额拆分为符号、千分位整数串、两位小数串（含小数点）。
  static FormattedMoneyParts splitCents(int cents) {
    final isNegative = cents < 0;
    final absCents = cents.abs();
    final whole = absCents ~/ 100;
    final fraction = absCents % 100;
    final integerText = _withThousandCommas(whole);
    final decimalText = '.${fraction.toString().padLeft(2, '0')}';
    return FormattedMoneyParts(
      isNegative: isNegative,
      integerText: integerText,
      decimalText: decimalText,
    );
  }

  /// 完整金额文本格式化（如 `¥2,480.50` 或 `-¥35.00`）。
  static String formatCents(
    int cents, {
    bool showCurrency = true,
    bool showPlus = false,
  }) {
    final parts = splitCents(cents);
    final sign = parts.isNegative
        ? '-'
        : (showPlus && cents > 0 ? '+' : '');
    final currency = showCurrency ? '¥' : '';
    return '$sign$currency${parts.integerText}${parts.decimalText}';
  }

  static String _withThousandCommas(int number) {
    final raw = number.toString();
    if (raw.length <= 3) return raw;
    final buffer = StringBuffer();
    var count = 0;
    for (var i = raw.length - 1; i >= 0; i--) {
      buffer.write(raw[i]);
      count++;
      if (count == 3 && i > 0) {
        buffer.write(',');
        count = 0;
      }
    }
    return buffer.toString().split('').reversed.join();
  }
}
