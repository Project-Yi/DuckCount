import 'package:material_ui/material_ui.dart';

/// 应用配置模型，持久化在 SharedPreferences 中。
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.monthlyBudgetCents,
  });

  final ThemeMode themeMode;
  final int? monthlyBudgetCents;

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? monthlyBudgetCents,
    bool clearBudget = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      monthlyBudgetCents:
          clearBudget ? null : (monthlyBudgetCents ?? this.monthlyBudgetCents),
    );
  }
}
