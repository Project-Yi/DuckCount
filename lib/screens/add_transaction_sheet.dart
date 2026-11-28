import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/providers.dart';
import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../utils/calculator_logic.dart';
import '../utils/date_utils.dart';
import '../widgets/calculator_keypad.dart';
import '../widgets/category_badge.dart';
import '../widgets/category_editor_dialog.dart';
import '../widgets/duck_datetime_picker_sheet.dart';

/// 底部滑出记一笔（与编辑账单）大圆角抽屉，返回成功提示语。
Future<String?> showAddTransactionSheet(
  BuildContext context, {
  TransactionWithCategory? editing,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => AddTransactionSheet(editing: editing),
  );
}

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({
    super.key,
    this.editing,
  });

  final TransactionWithCategory? editing;

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  late TransactionType _type;
  late CalculatorState _calc;
  late DateTime _occurredAt;
  late final TextEditingController _noteController;
  final FocusNode _noteFocusNode = FocusNode();

  int? _selectedParentId;
  int? _selectedCategoryId;
  bool _isNoteFocused = false;
  bool _isSaving = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _type = editing.record.type;
      _calc = CalculatorState.fromCents(editing.record.amountCents);
      _occurredAt = editing.record.occurredAt;
      _noteController = TextEditingController(text: editing.record.note);
      _selectedCategoryId = editing.record.categoryId;
      _selectedParentId =
          editing.category?.parentId ?? editing.record.categoryId;
    } else {
      _type = TransactionType.expense;
      _calc = const CalculatorState();
      _occurredAt = DateTime.now();
      _noteController = TextEditingController();
    }
    _noteFocusNode.addListener(_onNoteFocusChanged);
  }

  void _onNoteFocusChanged() {
    if (mounted) {
      setState(() => _isNoteFocused = _noteFocusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _noteFocusNode.removeListener(_onNoteFocusChanged);
    _noteFocusNode.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _switchType(TransactionType nextType) {
    if (_type == nextType) return;
    HapticFeedback.selectionClick();
    setState(() {
      _type = nextType;
      _selectedParentId = null;
      _selectedCategoryId = null;
      _inlineError = null;
    });
  }

  void _ensureDefaultSelection(List<CategoryTreeNode> tree) {
    if (tree.isEmpty) return;

    // 校验当前选中的大类是否存在于树中（支持刚归档历史分类的编辑回显）
    final matchingParent = tree.where((n) => n.parent.id == _selectedParentId);
    if (matchingParent.isNotEmpty) {
      final node = matchingParent.first;
      final isParentSelected = _selectedCategoryId == node.parent.id;
      final isChildSelected =
          node.children.any((c) => c.id == _selectedCategoryId);
      if (!isParentSelected && !isChildSelected) {
        _selectedCategoryId = node.children.isNotEmpty
            ? node.children.first.id
            : node.parent.id;
      }
      return;
    }

    // 首次进入或切换收支类型后默认选中第一个大类及首个小类
    if (_selectedCategoryId == null || widget.editing == null) {
      final first = tree.first;
      _selectedParentId = first.parent.id;
      _selectedCategoryId = first.children.isNotEmpty
          ? first.children.first.id
          : first.parent.id;
    }
  }

  Future<void> _pickDateTime() async {
    _noteFocusNode.unfocus();
    final picked = await showDuckDateTimePickerSheet(
      context,
      initialDateTime: _occurredAt,
    );
    if (picked == null || !mounted) return;

    setState(() => _occurredAt = picked);
  }

  Future<void> _createTopCategory() async {
    _noteFocusNode.unfocus();
    final result = await showCategoryEditorSheet(context, type: _type);
    if (result == null || !mounted) return;

    final created = await ref.read(categoryRepositoryProvider).createTopCategory(
          type: _type,
          name: result.name,
          iconKey: result.iconKey,
          colorValue: result.colorValue,
        );
    bumpDataVersion(ref);
    if (!mounted) return;
    setState(() {
      _selectedParentId = created.id;
      _selectedCategoryId = created.id;
      _inlineError = null;
    });
  }

  Future<void> _createSubCategory(CategoryModel parent) async {
    _noteFocusNode.unfocus();
    final result = await showCategoryEditorSheet(
      context,
      type: _type,
      parent: parent,
    );
    if (result == null || !mounted) return;

    final created = await ref.read(categoryRepositoryProvider).createSubCategory(
          parent: parent,
          name: result.name,
          iconKey: result.iconKey,
          colorValue: result.colorValue,
        );
    bumpDataVersion(ref);
    if (!mounted) return;
    setState(() {
      _selectedParentId = parent.id;
      _selectedCategoryId = created.id;
      _inlineError = null;
    });
  }

  Future<void> _handleSaveOrEvaluate() async {
    if (_calc.hasPendingOperator) {
      setState(() {
        _calc = _calc.evaluate();
        _inlineError = null;
      });
      return;
    }
    if (_isSaving) return;

    final validationError = _calc.validateForSave();
    if (validationError != null) {
      setState(() => _inlineError = validationError);
      return;
    }

    final categoryId = _selectedCategoryId ?? _selectedParentId;
    if (categoryId == null) {
      setState(() => _inlineError = '请先选择一个分类');
      return;
    }

    setState(() {
      _isSaving = true;
      _inlineError = null;
    });

    final amountCents = _calc.evaluateToCentsRaw();
    final note = _noteController.text.trim();
    final repo = ref.read(transactionRepositoryProvider);
    final now = DateTime.now();

    try {
      if (widget.editing != null) {
        await repo.update(
          widget.editing!.record.copyWith(
            type: _type,
            amountCents: amountCents,
            categoryId: categoryId,
            note: note,
            occurredAt: _occurredAt,
            updatedAt: now,
          ),
        );
      } else {
        await repo.insert(
          TransactionRecord(
            type: _type,
            amountCents: amountCents,
            categoryId: categoryId,
            note: note,
            occurredAt: _occurredAt,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      // 将账单页月份对齐到所记账单月份，方便用户即刻看到新记录
      ref.read(selectedBillMonthProvider.notifier).state = DateTime(
        _occurredAt.year,
        _occurredAt.month,
        1,
      );
      bumpDataVersion(ref);
      HapticFeedback.mediumImpact();

      if (mounted) {
        Navigator.pop(
          context,
          widget.editing != null
              ? '已帮你更新好这笔账单啦'
              : '记好啦，又认真打理了一次生活',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _inlineError = '保存失败，请重试：$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final treeAsync = ref.watch(categoryTreeProvider(_type));
    final bottomViewInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: dc.borderHairline,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          _buildHeader(dc),
          _buildAmountBar(dc),
          if (_inlineError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: dc.statusOver.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _inlineError!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: dc.statusOver,
                  ),
                ),
              ),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: treeAsync.when(
                skipLoadingOnReload: true,
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('加载分类失败：$err'),
                ),
                data: (tree) {
                  _ensureDefaultSelection(tree);
                  final selectedNode = tree
                      .where((n) => n.parent.id == _selectedParentId)
                      .firstOrNull;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.editing != null &&
                          selectedNode == null &&
                          widget.editing!.category != null)
                        _buildArchivedCategoryBanner(dc),
                      _buildTopCategoryGrid(dc, tree),
                      if (selectedNode != null) ...[
                        const SizedBox(height: 10),
                        _buildSubcategoryBar(dc, selectedNode),
                      ],
                      const SizedBox(height: 12),
                      _buildMetaInputRow(dc),
                    ],
                  );
                },
              ),
            ),
          ),
          if (_isNoteFocused)
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + bottomViewInset),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _noteFocusNode.unfocus(),
                      style: OutlinedButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('收起键盘继续算金额'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _handleSaveOrEvaluate,
                      child: const Text('完成并保存'),
                    ),
                  ),
                ],
              ),
            )
          else
            CalculatorKeypad(
              hasPendingOperator: _calc.hasPendingOperator,
              onDigit: (d) => setState(() {
                _calc = _calc.inputDigit(d);
                _inlineError = null;
              }),
              onDecimal: () => setState(() {
                _calc = _calc.inputDecimalPoint();
                _inlineError = null;
              }),
              onOperator: (op) => setState(() {
                _calc = _calc.inputOperator(op);
                _inlineError = null;
              }),
              onBackspace: () => setState(() {
                _calc = _calc.backspace();
                _inlineError = null;
              }),
              onClear: () => setState(() {
                _calc = _calc.clear();
                _inlineError = null;
              }),
              onSaveOrEvaluate: _handleSaveOrEvaluate,
              primaryLabel: widget.editing != null ? '更新' : '保存',
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(DuckColors dc) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
      child: Row(
        children: [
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
                    onTap: () => _switchType(t),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _type == t ? dc.surfaceCard : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              _type == t ? FontWeight.w700 : FontWeight.w500,
                          color: _type == t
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
          const Spacer(),
          Text(
            widget.editing != null ? '编辑账单' : '记一笔',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: dc.textSecondary,
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountBar(DuckColors dc) {
    final accentColor =
        _type == TransactionType.income ? dc.financeIncome : dc.brandPrimary;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: dc.bgSubtle.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dc.borderHairline, width: 1),
      ),
      child: Row(
        children: [
          Text(
            '¥',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                _calc.expression,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: dc.textPrimary,
                  fontFeatures: DuckTypography.tabularFeatures,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArchivedCategoryBanner(DuckColors dc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: dc.brandSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '原分类「${widget.editing!.fullCategoryPath}」已归档，不改选将保留原分类',
        style: TextStyle(fontSize: 12, color: dc.textPrimary),
      ),
    );
  }

  Widget _buildTopCategoryGrid(
    DuckColors dc,
    List<CategoryTreeNode> tree,
  ) {
    final totalTiles = tree.length + 1;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalTiles,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        mainAxisExtent: 74,
      ),
      itemBuilder: (context, index) {
        if (index == tree.length) {
          return InkWell(
            onTap: _createTopCategory,
            borderRadius: BorderRadius.circular(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: dc.bgSubtle,
                    shape: BoxShape.circle,
                    border: Border.all(color: dc.borderHairline, width: 1),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: dc.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '自定义',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: dc.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        final node = tree[index];
        final isSelected = _selectedParentId == node.parent.id;
        return BounceCategoryTile(
          label: node.parent.name,
          iconKey: node.parent.iconKey,
          colorValue: node.parent.colorValue,
          selected: isSelected,
          onTap: () {
            setState(() {
              _selectedParentId = node.parent.id;
              _selectedCategoryId = node.children.isNotEmpty
                  ? node.children.first.id
                  : node.parent.id;
              _inlineError = null;
            });
          },
        );
      },
    );
  }

  Widget _buildSubcategoryBar(DuckColors dc, CategoryTreeNode node) {
    final accent = Color(node.parent.colorValue);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: dc.bgSubtle.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${node.parent.name} · 选择小类',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: dc.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SubcategoryChip(
                  label: '不细分',
                  selected: _selectedCategoryId == node.parent.id,
                  accent: accent,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedCategoryId = node.parent.id);
                  },
                ),
                for (final child in node.children) ...[
                  const SizedBox(width: 8),
                  _SubcategoryChip(
                    label: child.name,
                    selected: _selectedCategoryId == child.id,
                    accent: Color(child.colorValue),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategoryId = child.id);
                    },
                  ),
                ],
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _createSubCategory(node.parent),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: dc.surfaceCard,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: dc.borderHairline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 15, color: dc.brandPrimary),
                        const SizedBox(width: 3),
                        Text(
                          '新增小类',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: dc.brandPrimary,
                          ),
                        ),
                      ],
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

  Widget _buildMetaInputRow(DuckColors dc) {
    final now = DateTime.now();
    final isToday = DuckDateUtils.dateOnly(_occurredAt) ==
        DuckDateUtils.dateOnly(now);
    final dateText = isToday
        ? '今天 ${DuckDateUtils.formatTimeHm(_occurredAt)}'
        : _occurredAt.year != now.year
            ? '${_occurredAt.year}/${_occurredAt.month}/${_occurredAt.day} ${DuckDateUtils.formatTimeHm(_occurredAt)}'
            : '${_occurredAt.month}/${_occurredAt.day} ${DuckDateUtils.formatTimeHm(_occurredAt)}';

    return Row(
      children: [
        InkWell(
          key: const ValueKey('add_date_button'),
          onTap: _pickDateTime,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: dc.bgSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dc.borderHairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: dc.brandPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  dateText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: dc.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _noteController,
            focusNode: _noteFocusNode,
            maxLength: 80,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _noteFocusNode.unfocus(),
            decoration: InputDecoration(
              hintText: '写点备注（如：生椰拿铁、超市采购）...',
              counterText: '',
              prefixIcon: Icon(
                Icons.edit_note_rounded,
                size: 20,
                color: dc.textSecondary,
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SubcategoryChip extends StatelessWidget {
  const _SubcategoryChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent : dc.surfaceCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accent : dc.borderHairline,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? Colors.white : dc.textPrimary,
          ),
        ),
      ),
    );
  }
}
