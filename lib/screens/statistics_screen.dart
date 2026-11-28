import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/transaction_repository.dart';
import '../models/statistics_model.dart';
import '../models/transaction_type.dart';
import '../providers/providers.dart';
import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../utils/date_utils.dart';
import '../widgets/amount_text.dart';
import '../widgets/bill_detail_sheet.dart';
import '../widgets/category_badge.dart';
import '../widgets/charts/category_donut_chart.dart';
import '../widgets/charts/monthly_heatmap.dart';
import '../widgets/charts/trend_line_chart.dart';
import '../widgets/day_bill_card.dart';
import '../widgets/duck_illustrations.dart';
import 'add_transaction_sheet.dart';

/// 底部右侧「统计」页面：周报 / 月报 / 年报 / 自定义区间，含趋势图、两级分类构成及月热力图。
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  int? _selectedParentId;
  final Set<int> _expandedParentIds = {};

  Future<void> _pickCustomRange(StatsFilterState filter) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: DateTimeRange(
        start: filter.customRange.startDate,
        end: filter.customRange.endDate,
      ),
      locale: const Locale('zh', 'CN'),
      helpText: '选择自定义统计区间',
      saveText: '确定',
    );
    if (picked == null || !mounted) return;

    ref.read(statsFilterProvider.notifier).setCustomRange(
          DateRange(startDate: picked.start, endDate: picked.end),
        );
    setState(() {
      _selectedParentId = null;
      _expandedParentIds.clear();
    });
  }

  Future<void> _showDayBillsPopup(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final endExclusive = DateTime(day.year, day.month, day.day + 1);
    final items = await ref.read(transactionRepositoryProvider).getByDateRange(
          start.millisecondsSinceEpoch,
          endExclusive.millisecondsSinceEpoch,
        );
    if (!mounted || items.isEmpty) return;

    final groups = TransactionRepository.groupByDay(items);
    if (groups.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          24 + MediaQuery.paddingOf(ctx).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DayBillCard(
                group: groups.first,
                onItemTap: (item) async {
                  Navigator.pop(ctx);
                  final action = await showModalBottomSheet<BillDetailAction>(
                    context: context,
                    useSafeArea: true,
                    builder: (_) => BillDetailSheet(item: item),
                  );
                  if (!mounted || action == null) return;
                  if (action == BillDetailAction.delete &&
                      item.record.id != null) {
                    await ref
                        .read(transactionRepositoryProvider)
                        .delete(item.record.id!);
                    bumpDataVersion(ref);
                  } else if (action == BillDetailAction.edit) {
                    await showAddTransactionSheet(context, editing: item);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final filter = ref.watch(statsFilterProvider);
    final summaryAsync = ref.watch(statisticsSummaryProvider);
    final accentColor = filter.activeType == TransactionType.income
        ? dc.financeIncome
        : dc.brandPrimary;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Column(
                children: [
                  _buildTopHeader(dc, filter),
                  const SizedBox(height: 10),
                  _buildPeriodSegmentedBar(dc, filter),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('stats_list_view'),
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 32),
                children: [
                  _buildPeriodNavigator(dc, filter),
                  const SizedBox(height: 16),
                  summaryAsync.when(
                    skipLoadingOnReload: true,
                    loading: () => Container(
                      height: 220,
                      decoration: dc.cardDecoration(radius: 24),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    error: (err, _) => Container(
                      padding: const EdgeInsets.all(20),
                      decoration: dc.cardDecoration(radius: 24),
                      child: Text('统计加载失败：$err'),
                    ),
                    data: (summary) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildOverviewCard(dc, filter, summary, accentColor),
                        const SizedBox(height: 16),
                        _buildTrendCard(dc, summary, accentColor),
                        const SizedBox(height: 16),
                        _buildCategoryBreakdownCard(dc, summary),
                        if (summary.periodType == StatsPeriodType.month) ...[
                          const SizedBox(height: 16),
                          _buildHeatmapCard(dc, summary, accentColor),
                        ],
                      ],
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

  Widget _buildTopHeader(DuckColors dc, StatsFilterState filter) {
    return Row(
      children: [
        Text(
          '统计分析',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: dc.textPrimary,
          ),
        ),
        const Spacer(),
        if (filter.periodType != StatsPeriodType.custom)
          TextButton.icon(
            onPressed: () {
              ref.read(statsFilterProvider.notifier).resetToCurrent();
              setState(() {
                _selectedParentId = null;
                _expandedParentIds.clear();
              });
            },
            icon: const Icon(Icons.today_rounded, size: 16),
            label: Text(switch (filter.periodType) {
              StatsPeriodType.week => '本周',
              StatsPeriodType.month => '本月',
              StatsPeriodType.year => '今年',
              StatsPeriodType.custom => '',
            }),
          ),
      ],
    );
  }

  Widget _buildPeriodSegmentedBar(DuckColors dc, StatsFilterState filter) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dc.bgSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final type in StatsPeriodType.values)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (type == StatsPeriodType.custom) {
                    if (filter.periodType == StatsPeriodType.custom) {
                      _pickCustomRange(filter);
                    } else {
                      ref.read(statsFilterProvider.notifier).setPeriodType(type);
                    }
                  } else {
                    ref.read(statsFilterProvider.notifier).setPeriodType(type);
                  }
                  setState(() {
                    _selectedParentId = null;
                    _expandedParentIds.clear();
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: filter.periodType == type
                        ? dc.surfaceCard
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    child: Text(
                      type.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: filter.periodType == type
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: filter.periodType == type
                            ? dc.brandPrimary
                            : dc.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPeriodNavigator(DuckColors dc, StatsFilterState filter) {
    final range = filter.effectiveRange;
    final title = DuckDateUtils.formatPeriodTitle(filter.periodType, range);

    if (filter.periodType == StatsPeriodType.custom) {
      return InkWell(
        onTap: () => _pickCustomRange(filter),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: dc.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dc.borderHairline),
          ),
          child: Row(
            children: [
              Icon(Icons.date_range_rounded, size: 18, color: dc.brandPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$title · 共 ${range.dayCount} 天',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: dc.textPrimary,
                  ),
                ),
              ),
              Text(
                '修改区间',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: dc.brandPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: dc.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dc.borderHairline),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              ref.read(statsFilterProvider.notifier).stepPeriod(-1);
              setState(() {
                _selectedParentId = null;
                _expandedParentIds.clear();
              });
            },
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: dc.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              ref.read(statsFilterProvider.notifier).stepPeriod(1);
              setState(() {
                _selectedParentId = null;
                _expandedParentIds.clear();
              });
            },
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(
    DuckColors dc,
    StatsFilterState filter,
    StatisticsSummary summary,
    Color accentColor,
  ) {
    final otherLabel =
        filter.activeType == TransactionType.expense ? '区间收入' : '区间支出';
    final otherCents = filter.activeType == TransactionType.expense
        ? summary.totalIncomeCents
        : summary.totalExpenseCents;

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
                '${filter.periodType.label}${filter.activeType.label}总计',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: dc.textSecondary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: dc.bgSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final t in TransactionType.values)
                      GestureDetector(
                        onTap: () {
                          ref.read(statsFilterProvider.notifier).setActiveType(t);
                          setState(() {
                            _selectedParentId = null;
                            _expandedParentIds.clear();
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: filter.activeType == t
                                ? dc.surfaceCard
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            t.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: filter.activeType == t
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: filter.activeType == t
                                  ? (t == TransactionType.income
                                      ? dc.financeIncome
                                      : dc.brandPrimary)
                                  : dc.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedAmountText(
            cents: summary.activeTotalCents,
            integerFontSize: 34,
            decimalFontSize: 18,
            color: filter.activeType == TransactionType.income
                ? dc.financeIncome
                : dc.financeExpense,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _OverviewChip(
                label: '日均${filter.activeType.label}',
                value: DuckTypography.formatCents(summary.dailyAverageCents),
                color: accentColor,
              ),
              _OverviewChip(
                label: otherLabel,
                value: DuckTypography.formatCents(otherCents),
                color: dc.textPrimary,
              ),
              _OverviewChip(
                label: '净结余',
                value: DuckTypography.formatCents(
                  summary.netCents,
                  showPlus: true,
                ),
                color:
                    summary.netCents >= 0 ? dc.financeIncome : dc.statusOver,
              ),
              _OverviewChip(
                label: '笔数',
                value: '${summary.transactionCount} 笔',
                color: dc.textPrimary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCard(
    DuckColors dc,
    StatisticsSummary summary,
    Color accentColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: dc.cardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.show_chart_rounded, size: 18, color: accentColor),
              const SizedBox(width: 6),
              Text(
                '${summary.activeType.label}趋势',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: dc.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '点击曲线查看详情',
                style: TextStyle(fontSize: 11.5, color: dc.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TrendLineChart(
            points: summary.trendPoints,
            accentColor: accentColor,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdownCard(
    DuckColors dc,
    StatisticsSummary summary,
  ) {
    final breakdowns = summary.categoryBreakdowns;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: dc.cardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.donut_large_rounded, size: 18, color: dc.brandPrimary),
              const SizedBox(width: 6),
              Text(
                '分类构成',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: dc.textPrimary,
                ),
              ),
              const Spacer(),
              if (breakdowns.isNotEmpty)
                Text(
                  '点击大类展开小类',
                  style: TextStyle(fontSize: 11.5, color: dc.textTertiary),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (breakdowns.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  children: [
                    const DuckEmptyIllustration(size: 100),
                    const SizedBox(height: 8),
                    Text(
                      '该时间段内还没有${summary.activeType.label}构成数据',
                      style: TextStyle(fontSize: 13, color: dc.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Center(
              child: CategoryDonutChart(
                breakdowns: breakdowns,
                totalCents: summary.activeTotalCents,
                centerLabel: '总${summary.activeType.label}',
                selectedParentId: _selectedParentId,
                onSliceTap: (parentId) {
                  setState(() {
                    _selectedParentId = parentId;
                    if (parentId != null) {
                      _expandedParentIds.add(parentId);
                    }
                  });
                },
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < breakdowns.length; i++) ...[
              _BreakdownParentTile(
                breakdown: breakdowns[i],
                isHighlighted:
                    _selectedParentId == breakdowns[i].parentCategory.id,
                isExpanded:
                    _expandedParentIds.contains(breakdowns[i].parentCategory.id),
                onTap: () {
                  final id = breakdowns[i].parentCategory.id;
                  if (id == null) return;
                  setState(() {
                    if (_expandedParentIds.contains(id)) {
                      _expandedParentIds.remove(id);
                      if (_selectedParentId == id) _selectedParentId = null;
                    } else {
                      _expandedParentIds.add(id);
                      _selectedParentId = id;
                    }
                  });
                },
              ),
              if (i < breakdowns.length - 1) const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildHeatmapCard(
    DuckColors dc,
    StatisticsSummary summary,
    Color accentColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: dc.cardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_rounded, size: 18, color: accentColor),
              const SizedBox(width: 6),
              Text(
                '月度热力日历',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: dc.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '点按日期看明细',
                style: TextStyle(fontSize: 11.5, color: dc.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          MonthlyHeatmap(
            year: summary.range.startDate.year,
            month: summary.range.startDate.month,
            dailyAmountMap: summary.dailyAmountMap,
            accentColor: accentColor,
            onDayTap: _showDayBillsPopup,
          ),
        ],
      ),
    );
  }
}

class _OverviewChip extends StatelessWidget {
  const _OverviewChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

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
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
            fontFeatures: DuckTypography.tabularFeatures,
          ),
        ),
      ],
    );
  }
}

class _BreakdownParentTile extends StatelessWidget {
  const _BreakdownParentTile({
    required this.breakdown,
    required this.isHighlighted,
    required this.isExpanded,
    required this.onTap,
  });

  final CategoryBreakdown breakdown;
  final bool isHighlighted;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final parent = breakdown.parentCategory;
    final accent = Color(parent.colorValue);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isHighlighted
            ? accent.withValues(alpha: dc.isDark ? 0.12 : 0.08)
            : dc.bgSubtle.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted
              ? accent.withValues(alpha: 0.5)
              : dc.borderHairline.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CategoryBadge(
                    iconKey: parent.iconKey,
                    colorValue: parent.colorValue,
                    size: 38,
                    iconSize: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                parent.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: dc.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${(breakdown.ratio * 100).toStringAsFixed(1)}% · ${breakdown.count}笔',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: dc.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: breakdown.ratio.clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: dc.bgSubtle,
                            valueColor: AlwaysStoppedAnimation(accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DuckTypography.formatCents(breakdown.amountCents),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: dc.textPrimary,
                          fontFeatures: DuckTypography.tabularFeatures,
                        ),
                      ),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: dc.textTertiary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, 12, 12),
              child: Column(
                children: [
                  Divider(height: 1, color: dc.borderHairline),
                  const SizedBox(height: 8),
                  for (final sub in breakdown.subcategories)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: Color(sub.category.colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sub.category.id == parent.id
                                  ? '${parent.name}（未细分）'
                                  : sub.category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: dc.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            '${(sub.ratio * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: dc.textTertiary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            DuckTypography.formatCents(sub.amountCents),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: dc.textPrimary,
                              fontFeatures: DuckTypography.tabularFeatures,
                            ),
                          ),
                        ],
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
