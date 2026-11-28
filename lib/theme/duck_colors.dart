import 'package:material_ui/material_ui.dart';

/// 记账鸭「奶油轻治愈现代风」Semantic Design Tokens。
@immutable
class DuckColors extends ThemeExtension<DuckColors> {
  const DuckColors({
    required this.bgCanvas,
    required this.bgSubtle,
    required this.surfaceCard,
    required this.borderHairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.brandPrimary,
    required this.brandSoft,
    required this.financeExpense,
    required this.financeIncome,
    required this.statusWarning,
    required this.statusOver,
    required this.heroGradientTop,
    required this.cardShadow,
    required this.isDark,
  });

  final Color bgCanvas;
  final Color bgSubtle;
  final Color surfaceCard;
  final Color borderHairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color brandPrimary;
  final Color brandSoft;
  final Color financeExpense;
  final Color financeIncome;
  final Color statusWarning;
  final Color statusOver;
  final Color heroGradientTop;
  final Color cardShadow;
  final bool isDark;

  static const light = DuckColors(
    bgCanvas: Color(0xFFFAF6F0),
    bgSubtle: Color(0xFFF3ECE3),
    surfaceCard: Color(0xFFFFFFFF),
    borderHairline: Color(0xFFECE4DA),
    textPrimary: Color(0xFF2F2A26),
    textSecondary: Color(0xFF7A7067),
    textTertiary: Color(0xFFB2A89E),
    brandPrimary: Color(0xFFE07A5F),
    brandSoft: Color(0xFFFDECE6),
    financeExpense: Color(0xFF2F2A26),
    financeIncome: Color(0xFF52A684),
    statusWarning: Color(0xFFE5A93C),
    statusOver: Color(0xFFD96B52),
    heroGradientTop: Color(0xFFFFF8F1),
    cardShadow: Color(0x0A2F2A26),
    isDark: false,
  );

  static const dark = DuckColors(
    bgCanvas: Color(0xFF1C1917),
    bgSubtle: Color(0xFF24201D),
    surfaceCard: Color(0xFF2A2522),
    borderHairline: Color(0xFF3B342E),
    textPrimary: Color(0xFFF2ECE4),
    textSecondary: Color(0xFFA89E94),
    textTertiary: Color(0xFF6E655E),
    brandPrimary: Color(0xFFEB8C73),
    brandSoft: Color(0xFF3E2923),
    financeExpense: Color(0xFFF2ECE4),
    financeIncome: Color(0xFF6BC4A0),
    statusWarning: Color(0xFFF0B956),
    statusOver: Color(0xFFE87F67),
    heroGradientTop: Color(0xFF302823),
    cardShadow: Colors.transparent,
    isDark: true,
  );

  /// 统一 Bento 卡片修饰：浅色带极柔暖棕弥散阴影，深色靠明度差与细边。
  BoxDecoration cardDecoration({
    double radius = 20,
    Color? color,
    Gradient? gradient,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: gradient == null ? (color ?? surfaceCard) : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? borderHairline, width: 1),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: cardShadow,
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
    );
  }

  @override
  DuckColors copyWith({
    Color? bgCanvas,
    Color? bgSubtle,
    Color? surfaceCard,
    Color? borderHairline,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? brandPrimary,
    Color? brandSoft,
    Color? financeExpense,
    Color? financeIncome,
    Color? statusWarning,
    Color? statusOver,
    Color? heroGradientTop,
    Color? cardShadow,
    bool? isDark,
  }) {
    return DuckColors(
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSubtle: bgSubtle ?? this.bgSubtle,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      borderHairline: borderHairline ?? this.borderHairline,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandSoft: brandSoft ?? this.brandSoft,
      financeExpense: financeExpense ?? this.financeExpense,
      financeIncome: financeIncome ?? this.financeIncome,
      statusWarning: statusWarning ?? this.statusWarning,
      statusOver: statusOver ?? this.statusOver,
      heroGradientTop: heroGradientTop ?? this.heroGradientTop,
      cardShadow: cardShadow ?? this.cardShadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  DuckColors lerp(ThemeExtension<DuckColors>? other, double t) {
    if (other is! DuckColors) return this;
    return DuckColors(
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!,
      bgSubtle: Color.lerp(bgSubtle, other.bgSubtle, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      financeExpense: Color.lerp(financeExpense, other.financeExpense, t)!,
      financeIncome: Color.lerp(financeIncome, other.financeIncome, t)!,
      statusWarning: Color.lerp(statusWarning, other.statusWarning, t)!,
      statusOver: Color.lerp(statusOver, other.statusOver, t)!,
      heroGradientTop: Color.lerp(heroGradientTop, other.heroGradientTop, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension DuckThemeContext on BuildContext {
  DuckColors get duckColors =>
      Theme.of(this).extension<DuckColors>() ?? DuckColors.light;

  bool get isDarkMode => duckColors.isDark;
}
