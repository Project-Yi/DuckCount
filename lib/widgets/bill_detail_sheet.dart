import 'package:material_ui/material_ui.dart';

import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../theme/duck_colors.dart';
import '../utils/date_utils.dart';
import 'amount_text.dart';
import 'category_badge.dart';

enum BillDetailAction { edit, delete }

/// 账单详情底部抽屉：展示完整两级分类、金额、时间与备注，支持编辑和删除。
class BillDetailSheet extends StatelessWidget {
  const BillDetailSheet({
    super.key,
    required this.item,
  });

  final TransactionWithCategory item;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final record = item.record;
    final isIncome = record.type == TransactionType.income;
    final amountColor = isIncome ? dc.financeIncome : dc.financeExpense;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: dc.borderHairline,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              CategoryBadge(
                iconKey: item.effectiveIconKey,
                colorValue: item.effectiveColorValue,
                size: 52,
                iconSize: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fullCategoryPath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: dc.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isIncome
                            ? dc.financeIncome.withValues(alpha: 0.14)
                            : dc.bgSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        record.type.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isIncome ? dc.financeIncome : dc.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dc.bgSubtle.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '金额',
                  style: TextStyle(fontSize: 12, color: dc.textSecondary),
                ),
                const SizedBox(height: 4),
                AmountText(
                  cents: record.amountCents,
                  prefix: '${record.type.signPrefix}¥',
                  color: amountColor,
                  integerFontSize: 32,
                  decimalFontSize: 18,
                  fitScaleDown: true,
                ),
                const SizedBox(height: 14),
                _DetailInfoRow(
                  label: '记录时间',
                  value: DuckDateUtils.formatFullDateTime(record.occurredAt),
                ),
                const SizedBox(height: 10),
                _DetailInfoRow(
                  label: '备注说明',
                  value: record.note.trim().isEmpty
                      ? '暂无备注'
                      : record.note.trim(),
                  isMuted: record.note.trim().isEmpty,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('删除这笔账单？'),
                        content: const Text('删除后将无法恢复，同时会更新对应的统计数据。'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('再想想'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: dc.statusOver,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('确认删除'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      Navigator.pop(context, BillDetailAction.delete);
                    }
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: dc.statusOver),
                  label: Text('删除', style: TextStyle(color: dc.statusOver)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: dc.statusOver.withValues(alpha: 0.45)),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(context, BillDetailAction.edit),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('编辑这笔账单'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.label,
    required this.value,
    this.isMuted = false,
  });

  final String label;
  final String value;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: dc.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isMuted ? FontWeight.w400 : FontWeight.w500,
              color: isMuted ? dc.textTertiary : dc.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
