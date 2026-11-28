import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// 基于 SharedPreferences 的轻量设置仓储。
class SettingsRepository {
  static const String _themeModeKey = 'duck_theme_mode';
  static const String _monthlyBudgetKey = 'duck_monthly_budget_cents';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_themeModeKey);
    final budgetCents = prefs.getInt(_monthlyBudgetKey);
    final themeMode = switch (themeIndex) {
      1 => ThemeMode.light,
      2 => ThemeMode.dark,
      0 => ThemeMode.system,
      _ => ThemeMode.light,
    };
    return AppSettings(
      themeMode: themeMode,
      monthlyBudgetCents:
          (budgetCents != null && budgetCents > 0) ? budgetCents : null,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.system => 0,
      ThemeMode.light => 1,
      ThemeMode.dark => 2,
    };
    await prefs.setInt(_themeModeKey, value);
  }

  Future<void> saveMonthlyBudget(int? budgetCents) async {
    final prefs = await SharedPreferences.getInstance();
    if (budgetCents == null || budgetCents <= 0) {
      await prefs.remove(_monthlyBudgetKey);
    } else {
      await prefs.setInt(_monthlyBudgetKey, budgetCents);
    }
  }
}
