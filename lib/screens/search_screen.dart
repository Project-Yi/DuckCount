import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/transaction_repository.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/providers.dart';
import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../widgets/bill_detail_sheet.dart';
import '../widgets/day_bill_card.dart';
import '../widgets/duck_illustrations.dart';
import 'add_transaction_sheet.dart';

/// 备注搜索页面：按备注模糊检索全量历史账单，同日合并卡片并高亮命中关键字。
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<TransactionWithCategory> _results = const [];
  bool _isSearching = false;
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    final seq = ++_searchSeq;
    if (trimmed.isEmpty) {
      setState(() {
        _results = const [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    final matches =
        await ref.read(transactionRepositoryProvider).searchByNote(trimmed);
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _results = matches;
      _isSearching = false;
    });
  }

  Future<void> _openDetail(TransactionWithCategory item) async {
    final action = await showModalBottomSheet<BillDetailAction>(
      context: context,
      useSafeArea: true,
      builder: (_) => BillDetailSheet(item: item),
    );
    if (!mounted || action == null) return;

    if (action == BillDetailAction.delete && item.record.id != null) {
      await ref.read(transactionRepositoryProvider).delete(item.record.id!);
      bumpDataVersion(ref);
      await _runSearch(_controller.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除这笔账单')),
        );
      }
    } else if (action == BillDetailAction.edit) {
      final msg = await showAddTransactionSheet(context, editing: item);
      if (!mounted) return;
      await _runSearch(_controller.text);
      if (mounted && msg != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final query = _controller.text.trim();
    final dayGroups = TransactionRepository.groupByDay(_results);

    var totalExpense = 0;
    var totalIncome = 0;
    for (final item in _results) {
      if (item.record.type == TransactionType.expense) {
        totalExpense += item.record.amountCents;
      } else {
        totalIncome += item.record.amountCents;
      }
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textInputAction: TextInputAction.search,
            onChanged: _runSearch,
            decoration: InputDecoration(
              hintText: '搜索账单备注内容...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _controller.clear();
                        _runSearch('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(
        dc,
        query: query,
        dayGroups: dayGroups,
        totalExpense: totalExpense,
        totalIncome: totalIncome,
      ),
    );
  }

  Widget _buildBody(
    DuckColors dc, {
    required String query,
    required List<DailyBillGroup> dayGroups,
    required int totalExpense,
    required int totalIncome,
  }) {
    if (query.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DuckEmptyIllustration(size: 112),
              const SizedBox(height: 12),
              Text(
                '输入备注关键词，快速找回任意时间的一笔花销',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: dc.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (dayGroups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DuckEmptyIllustration(size: 112),
              const SizedBox(height: 12),
              Text(
                '没有找到备注包含「$query」的账单',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: dc.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '换个词试试看吧',
                style: TextStyle(fontSize: 13, color: dc.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      itemCount: dayGroups.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: dc.brandSoft.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '共 ${_results.length} 笔匹配',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: dc.textPrimary,
                  ),
                ),
                if (totalExpense > 0)
                  Text(
                    '支出 ${DuckTypography.formatCents(totalExpense)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: dc.textSecondary,
                      fontFeatures: DuckTypography.tabularFeatures,
                    ),
                  ),
                if (totalIncome > 0)
                  Text(
                    '收入 ${DuckTypography.formatCents(totalIncome)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: dc.financeIncome,
                      fontFeatures: DuckTypography.tabularFeatures,
                    ),
                  ),
              ],
            ),
          );
        }

        final group = dayGroups[index - 1];
        return DayBillCard(
          group: group,
          onItemTap: _openDetail,
          highlightKeyword: query,
        );
      },
    );
  }
}
