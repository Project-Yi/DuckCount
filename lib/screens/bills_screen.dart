import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../models/transaction_model.dart';
import '../providers/providers.dart';
import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../utils/date_utils.dart';
import '../widgets/amount_text.dart';
import '../widgets/bill_detail_sheet.dart';
import '../widgets/day_bill_card.dart';
import '../widgets/duck_illustrations.dart';
import 'add_transaction_sheet.dart';
import 'search_screen.dart';
import 'settings_sheet.dart';

/// 底部左侧「账单」页面：顶部总览卡 + 右上角备注搜索 + 按日合并倒序账单列表。
class BillsScreen extends ConsumerWidget {
  const BillsScreen({super.key});

  Future<void> _openDetail(
    BuildContext context,
    WidgetRef ref,
    TransactionWithCategory item,
  ) async {
    final action = await showModalBottomSheet<BillDetailAction>(
      context: context,
      useSafeArea: true,
      builder: (_) => BillDetailSheet(item: item),
    );
    if (!context.mounted || action == null) return;

    if (action == BillDetailAction.delete && item.record.id != null) {
      await ref.read(transactionRepositoryProvider).delete(item.record.id!);
      bumpDataVersion(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除这笔账单')),
        );
      }
    } else if (action == BillDetailAction.edit) {
      final msg = await showAddTransactionSheet(context, editing: item);
      if (context.mounted && msg != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  Future<void> _pickMonth(
    BuildContext context,
    WidgetRef ref,
    DateTime current,
  ) async {
    var selectedYear = current.year;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final dc = ctx.duckColors;
          return AlertDialog(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => setState(() => selectedYear--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text('$selectedYear年'),
                IconButton(
                  onPressed: () => setState(() => selectedYear++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            content: SizedBox(
              width: 280,
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: 12,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.5,
                ),
                itemBuilder: (_, idx) {
                  final m = idx + 1;
                  final isSelected =
                      selectedYear == current.year && m == current.month;
                  return InkWell(
                    onTap: () {
                      ref.read(selectedBillMonthProvider.notifier).state =
                          DateTime(selectedYear, m, 1);
                      Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? dc.brandPrimary : dc.bgSubtle,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$m月',
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? Colors.white : dc.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dc = context.duckColors;
    final selectedMonth = ref.watch(selectedBillMonthProvider);
    final overviewAsync = ref.watch(monthlyBillsProvider);
    final settings =
        ref.watch(settingsProvider).valueOrNull ?? const AppSettings();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _buildTopHeader(context, ref, dc, selectedMonth),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: overviewAsync.when(
                  skipLoadingOnReload: true,
                  data: (overview) => _HeroSummaryCard(
                    overview: overview,
                    budgetCents: settings.monthlyBudgetCents,
                    onBudgetTap: () => showBudgetDialog(
                      context,
                      ref,
                      settings.monthlyBudgetCents,
                    ),
                  ),
                  loading: () => Container(
                    height: 156,
                    decoration: dc.cardDecoration(radius: 24),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => Container(
                    padding: const EdgeInsets.all(20),
                    decoration: dc.cardDecoration(radius: 24),
                    child: Text('账单加载出错：$err'),
                  ),
                ),
              ),
            ),
            overviewAsync.when(
              skipLoadingOnReload: true,
              data: (overview) {
                if (overview.dayGroups.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyState(dc, selectedMonth),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverList.separated(
                    itemCount: overview.dayGroups.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final group = overview.dayGroups[index];
                      return DayBillCard(
                        group: group,
                        onItemTap: (item) => _openDetail(context, ref, item),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (_, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context,
    WidgetRef ref,
    DuckColors dc,
    DateTime selectedMonth,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 14, 8),
      child: Row(
        children: [
          Text(
            '记账鸭',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: dc.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => _pickMonth(context, ref, selectedMonth),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: dc.bgSubtle,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: dc.borderHairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          DuckDateUtils.formatMonthLabel(selectedMonth),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: dc.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: dc.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: '设置与分类管理',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            padding: const EdgeInsets.all(6),
            onPressed: () => showSettingsSheet(context),
            icon: Icon(Icons.tune_rounded, color: dc.textSecondary),
          ),
          IconButton(
            key: const ValueKey('bills_search_button'),
            tooltip: '搜索备注',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            padding: const EdgeInsets.all(4),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: dc.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(color: dc.borderHairline),
              ),
              child: Icon(
                Icons.search_rounded,
                size: 20,
                color: dc.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(DuckColors dc, DateTime month) {
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DuckEmptyIllustration(size: 124),
            const SizedBox(height: 12),
            Text(
              isCurrentMonth
                  ? '今天一分钱没花，狠狠夸一下自己！'
                  : '${month.year}年${month.month}月还没有账单记录',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: dc.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '点下方「+ 记一笔」，3 秒轻松记下生活点滴',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: dc.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.overview,
    required this.budgetCents,
    required this.onBudgetTap,
  });

  final MonthlyBillOverview overview;
  final int? budgetCents;
  final VoidCallback onBudgetTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final budget = budgetCents;
    final usedRatio =
        (budget != null && budget > 0) ? overview.totalExpenseCents / budget : 0.0;

    final BudgetMood mood;
    final String microCopy;
    final Color barColor;

    if (budget == null || budget <= 0) {
      mood = BudgetMood.relaxed;
      microCopy = '设置月度预算，温柔掌控花销节奏';
      barColor = dc.financeIncome;
    } else if (usedRatio <= 0.80) {
      mood = BudgetMood.relaxed;
      final remainingPct = ((1 - usedRatio) * 100).round().clamp(0, 100);
      microCopy = '节奏稳稳的，剩余预算 $remainingPct%，满满安全感';
      barColor = dc.financeIncome;
    } else if (usedRatio <= 1.0) {
      mood = BudgetMood.caution;
      microCopy = '哎呀，本月额度悄悄接近警戒线啦';
      barColor = dc.statusWarning;
    } else {
      mood = BudgetMood.over;
      final overCents = overview.totalExpenseCents - budget;
      microCopy =
          '本月多宠了自己 ${DuckTypography.formatCents(overCents)}，下月慢慢攒回来';
      barColor = dc.statusOver;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: dc.cardDecoration(
        radius: 24,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [dc.heroGradientTop, dc.surfaceCard],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '本月支出',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: dc.textSecondary,
                ),
              ),
              const Spacer(),
              BudgetMoodBadge(mood: mood, size: 28),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedAmountText(
            cents: overview.totalExpenseCents,
            integerFontSize: 34,
            decimalFontSize: 18,
            color: dc.financeExpense,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _MiniMetric(
                label: '本月收入',
                value: '+${DuckTypography.formatCents(overview.totalIncomeCents)}',
                valueColor: dc.financeIncome,
              ),
              const SizedBox(width: 22),
              _MiniMetric(
                label: '本月结余',
                value: DuckTypography.formatCents(
                  overview.netCents,
                  showPlus: true,
                ),
                valueColor: overview.netCents >= 0
                    ? dc.textPrimary
                    : dc.statusOver,
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: onBudgetTap,
            borderRadius: BorderRadius.circular(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (budget != null && budget > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '预算 ${DuckTypography.formatCents(budget)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: dc.textSecondary,
                          fontFeatures: DuckTypography.tabularFeatures,
                        ),
                      ),
                      Text(
                        '已用 ${(usedRatio * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: barColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 10,
                      color: dc.bgSubtle,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: usedRatio.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: LinearGradient(
                              colors: [
                                dc.financeIncome,
                                barColor,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: dc.bgSubtle.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      microCopy,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: dc.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: dc.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: valueColor,
            fontFeatures: DuckTypography.tabularFeatures,
          ),
        ),
      ],
    );
  }
}
