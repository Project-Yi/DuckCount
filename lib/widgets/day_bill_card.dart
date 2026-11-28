import 'package:material_ui/material_ui.dart';

import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../utils/date_utils.dart';
import 'category_badge.dart';

/// 同一自然日合并在一个圆角框内的账单卡片。
class DayBillCard extends StatelessWidget {
  const DayBillCard({
    super.key,
    required this.group,
    required this.onItemTap,
    this.highlightKeyword,
  });

  final DailyBillGroup group;
  final ValueChanged<TransactionWithCategory> onItemTap;
  final String? highlightKeyword;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;

    return Container(
      decoration: dc.cardDecoration(radius: 20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            color: dc.bgSubtle.withValues(alpha: 0.45),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DuckDateUtils.formatDayHeader(group.date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: dc.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildDayTotals(dc),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: dc.borderHairline),
          for (var i = 0; i < group.items.length; i++) ...[
            _BillItemRow(
              item: group.items[i],
              onTap: () => onItemTap(group.items[i]),
              highlightKeyword: highlightKeyword,
            ),
            if (i < group.items.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: 70,
                endIndent: 16,
                color: dc.borderHairline.withValues(alpha: 0.7),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayTotals(DuckColors dc) {
    final segments = <String>[];
    if (group.totalExpenseCents > 0) {
      segments.add('支 ${DuckTypography.formatCents(group.totalExpenseCents)}');
    }
    if (group.totalIncomeCents > 0) {
      segments.add('收 ${DuckTypography.formatCents(group.totalIncomeCents)}');
    }
    return Text(
      segments.join('  ·  '),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: dc.textSecondary,
        fontFeatures: DuckTypography.tabularFeatures,
      ),
    );
  }
}

class _BillItemRow extends StatelessWidget {
  const _BillItemRow({
    required this.item,
    required this.onTap,
    this.highlightKeyword,
  });

  final TransactionWithCategory item;
  final VoidCallback onTap;
  final String? highlightKeyword;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final record = item.record;
    final isIncome = record.type == TransactionType.income;
    final amountColor = isIncome ? dc.financeIncome : dc.financeExpense;
    final sign = isIncome ? '+' : '-';
    final timeStr = DuckDateUtils.formatTimeHm(record.occurredAt);
    final note = record.note.trim();

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              CategoryBadge(
                iconKey: item.effectiveIconKey,
                colorValue: item.effectiveColorValue,
                size: 42,
                iconSize: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.displayCategoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: dc.textPrimary,
                            ),
                          ),
                        ),
                        if (item.parentCategoryName != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: dc.bgSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item.parentCategoryName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: dc.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    _buildSubtitle(dc, note, timeStr),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$sign${DuckTypography.formatCents(record.amountCents)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: amountColor,
                  fontFeatures: DuckTypography.tabularFeatures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitle(DuckColors dc, String note, String timeStr) {
    if (note.isEmpty) {
      return Text(
        timeStr,
        style: TextStyle(fontSize: 12, color: dc.textTertiary),
      );
    }

    final keyword = highlightKeyword?.trim() ?? '';
    if (keyword.isEmpty) {
      return Text(
        '$timeStr · $note',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: dc.textSecondary),
      );
    }

    final lowerNote = note.toLowerCase();
    final lowerKey = keyword.toLowerCase();
    final spans = <TextSpan>[
      TextSpan(
        text: '$timeStr · ',
        style: TextStyle(color: dc.textTertiary),
      ),
    ];

    var start = 0;
    while (true) {
      final idx = lowerNote.indexOf(lowerKey, start);
      if (idx < 0) {
        if (start < note.length) {
          spans.add(TextSpan(text: note.substring(start)));
        }
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: note.substring(start, idx)));
      }
      spans.add(
        TextSpan(
          text: note.substring(idx, idx + keyword.length),
          style: TextStyle(
            color: dc.brandPrimary,
            fontWeight: FontWeight.w700,
            backgroundColor: dc.brandSoft,
          ),
        ),
      );
      start = idx + keyword.length;
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: 12, color: dc.textSecondary),
        children: spans,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
