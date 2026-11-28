import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/category_repository.dart';
import '../data/database_helper.dart';
import '../data/settings_repository.dart';
import '../data/transaction_repository.dart';
import '../models/app_settings.dart';
import '../models/category_model.dart';
import '../models/statistics_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../services/statistics_service.dart';
import '../utils/date_utils.dart';

/// 全局数据库实例 Provider（测试时可通过 ProviderScope overrides 替换）。
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  final helper = DatabaseHelper();
  ref.onDispose(() {
    helper.close();
  });
  return helper;
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.watch(databaseHelperProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(
    ref.watch(databaseHelperProvider),
    ref.watch(categoryRepositoryProvider),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

/// 数据版本号：所有账单或分类变更后自增，触发依赖 Provider 同步刷新。
final dataVersionProvider = StateProvider<int>((ref) => 0);

void bumpDataVersion(WidgetRef ref) {
  ref.read(dataVersionProvider.notifier).state++;
}

/// 全局应用配置（主题模式与月预算）Notifier。
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    return ref.read(settingsRepositoryProvider).load();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.valueOrNull ?? const AppSettings();
    state = AsyncData(current.copyWith(themeMode: mode));
    await ref.read(settingsRepositoryProvider).saveThemeMode(mode);
  }

  Future<void> setMonthlyBudget(int? budgetCents) async {
    final current = state.valueOrNull ?? const AppSettings();
    final next = budgetCents == null || budgetCents <= 0
        ? current.copyWith(clearBudget: true)
        : current.copyWith(monthlyBudgetCents: budgetCents);
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).saveMonthlyBudget(budgetCents);
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// 账单页当前选中的年月（固定日为 1）。
final selectedBillMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

/// 账单页月度汇总模型。
@immutable
class MonthlyBillOverview {
  const MonthlyBillOverview({
    required this.month,
    required this.totalExpenseCents,
    required this.totalIncomeCents,
    required this.dayGroups,
  });

  final DateTime month;
  final int totalExpenseCents;
  final int totalIncomeCents;
  final List<DailyBillGroup> dayGroups;

  int get netCents => totalIncomeCents - totalExpenseCents;
}

/// 账单页核心查询 Provider：读取当月所有账单并按日分组倒序返回。
final monthlyBillsProvider = FutureProvider<MonthlyBillOverview>((ref) async {
  ref.watch(dataVersionProvider);
  final month = ref.watch(selectedBillMonthProvider);
  final range = DuckDateUtils.monthRangeFor(month.year, month.month);
  final repo = ref.read(transactionRepositoryProvider);
  final records = await repo.getByDateRange(range.startMs, range.endExclusiveMs);

  var expense = 0;
  var income = 0;
  for (final item in records) {
    if (item.record.type == TransactionType.expense) {
      expense += item.record.amountCents;
    } else {
      income += item.record.amountCents;
    }
  }
  return MonthlyBillOverview(
    month: month,
    totalExpenseCents: expense,
    totalIncomeCents: income,
    dayGroups: TransactionRepository.groupByDay(records),
  );
});

/// 按收支类型获取当前启用中的两级分类树。
final categoryTreeProvider =
    FutureProvider.family<List<CategoryTreeNode>, TransactionType>(
        (ref, type) async {
  ref.watch(dataVersionProvider);
  return ref.read(categoryRepositoryProvider).getCategoryTree(type);
});

/// 统计页筛选条件。
@immutable
class StatsFilterState {
  const StatsFilterState({
    required this.periodType,
    required this.activeType,
    required this.weekAnchor,
    required this.monthAnchor,
    required this.yearAnchor,
    required this.customRange,
  });

  factory StatsFilterState.initial() {
    final now = DateTime.now();
    final today = DuckDateUtils.dateOnly(now);
    return StatsFilterState(
      periodType: StatsPeriodType.month,
      activeType: TransactionType.expense,
      weekAnchor: today,
      monthAnchor: DateTime(now.year, now.month, 1),
      yearAnchor: now.year,
      customRange: DateRange(
        startDate: DateTime(today.year, today.month, 1),
        endDate: today,
      ),
    );
  }

  final StatsPeriodType periodType;
  final TransactionType activeType;
  final DateTime weekAnchor;
  final DateTime monthAnchor;
  final int yearAnchor;
  final DateRange customRange;

  DateRange get effectiveRange {
    switch (periodType) {
      case StatsPeriodType.week:
        return DuckDateUtils.weekRangeFor(weekAnchor);
      case StatsPeriodType.month:
        return DuckDateUtils.monthRangeFor(monthAnchor.year, monthAnchor.month);
      case StatsPeriodType.year:
        return DuckDateUtils.yearRangeFor(yearAnchor);
      case StatsPeriodType.custom:
        return customRange;
    }
  }

  StatsFilterState copyWith({
    StatsPeriodType? periodType,
    TransactionType? activeType,
    DateTime? weekAnchor,
    DateTime? monthAnchor,
    int? yearAnchor,
    DateRange? customRange,
  }) {
    return StatsFilterState(
      periodType: periodType ?? this.periodType,
      activeType: activeType ?? this.activeType,
      weekAnchor: weekAnchor ?? this.weekAnchor,
      monthAnchor: monthAnchor ?? this.monthAnchor,
      yearAnchor: yearAnchor ?? this.yearAnchor,
      customRange: customRange ?? this.customRange,
    );
  }
}

class StatsFilterNotifier extends Notifier<StatsFilterState> {
  @override
  StatsFilterState build() => StatsFilterState.initial();

  void setPeriodType(StatsPeriodType type) {
    state = state.copyWith(periodType: type);
  }

  void setActiveType(TransactionType type) {
    state = state.copyWith(activeType: type);
  }

  void setCustomRange(DateRange range) {
    state = state.copyWith(
      periodType: StatsPeriodType.custom,
      customRange: range,
    );
  }

  void stepPeriod(int delta) {
    switch (state.periodType) {
      case StatsPeriodType.week:
        state = state.copyWith(
          weekAnchor: DateTime(
            state.weekAnchor.year,
            state.weekAnchor.month,
            state.weekAnchor.day + delta * 7,
          ),
        );
      case StatsPeriodType.month:
        state = state.copyWith(
          monthAnchor: DateTime(
            state.monthAnchor.year,
            state.monthAnchor.month + delta,
            1,
          ),
        );
      case StatsPeriodType.year:
        state = state.copyWith(yearAnchor: state.yearAnchor + delta);
      case StatsPeriodType.custom:
        break;
    }
  }

  void resetToCurrent() {
    final now = DateTime.now();
    final today = DuckDateUtils.dateOnly(now);
    switch (state.periodType) {
      case StatsPeriodType.week:
        state = state.copyWith(weekAnchor: today);
      case StatsPeriodType.month:
        state = state.copyWith(monthAnchor: DateTime(now.year, now.month, 1));
      case StatsPeriodType.year:
        state = state.copyWith(yearAnchor: now.year);
      case StatsPeriodType.custom:
        state = state.copyWith(
          customRange: DateRange(
            startDate: DateTime(today.year, today.month, 1),
            endDate: today,
          ),
        );
    }
  }
}

final statsFilterProvider =
    NotifierProvider<StatsFilterNotifier, StatsFilterState>(
        StatsFilterNotifier.new);

/// 统计页完整计算结果 Provider。
final statisticsSummaryProvider = FutureProvider<StatisticsSummary>((ref) async {
  ref.watch(dataVersionProvider);
  final filter = ref.watch(statsFilterProvider);
  final range = filter.effectiveRange;
  final repo = ref.read(transactionRepositoryProvider);
  final records = await repo.getByDateRange(range.startMs, range.endExclusiveMs);

  return StatisticsService.computeStatistics(
    records: records,
    range: range,
    periodType: filter.periodType,
    activeType: filter.activeType,
  );
});
