import 'package:material_ui/material_ui.dart';

import '../data/category_icons.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../theme/duck_colors.dart';
import 'category_badge.dart';

class CategoryEditorResult {
  const CategoryEditorResult({
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  final String name;
  final String iconKey;
  final int colorValue;
}

/// 新增或编辑两级分类弹窗（可自定义名称、圆润图标与低饱和柔彩）。
Future<CategoryEditorResult?> showCategoryEditorSheet(
  BuildContext context, {
  required TransactionType type,
  CategoryModel? existing,
  CategoryModel? parent,
}) {
  return showModalBottomSheet<CategoryEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CategoryEditorSheet(
      type: type,
      existing: existing,
      parent: parent,
    ),
  );
}

class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({
    required this.type,
    this.existing,
    this.parent,
  });

  final TransactionType type;
  final CategoryModel? existing;
  final CategoryModel? parent;

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  late final TextEditingController _nameController;
  late String _iconKey;
  late int _colorValue;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _iconKey = widget.existing?.iconKey ??
        widget.parent?.iconKey ??
        (widget.type == TransactionType.expense ? 'restaurant' : 'wallet');
    _colorValue = widget.existing?.colorValue ??
        widget.parent?.colorValue ??
        CategoryIcons.paletteColorValues.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = '请先输入分类名称');
      return;
    }
    if (trimmed.length > 12) {
      setState(() => _errorText = '分类名称最多 12 个字');
      return;
    }
    Navigator.pop(
      context,
      CategoryEditorResult(
        name: trimmed,
        iconKey: _iconKey,
        colorValue: _colorValue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEditing = widget.existing != null;
    final isSub = widget.parent != null || (widget.existing?.parentId != null);
    final title = isEditing
        ? '编辑${isSub ? '小类' : '大类'}'
        : (widget.parent != null
            ? '为「${widget.parent!.name}」新增小类'
            : '新增${widget.type.label}大类');

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + bottomInset + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: dc.borderHairline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                CategoryBadge(
                  iconKey: _iconKey,
                  colorValue: _colorValue,
                  size: 46,
                  iconSize: 23,
                  selected: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: dc.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              maxLength: 12,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: InputDecoration(
                labelText: '分类名称',
                hintText: isSub ? '例如：手冲咖啡、停车费' : '例如：宠物、旅行基金',
                errorText: _errorText,
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '选择柔彩色系',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: dc.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final colorVal in CategoryIcons.paletteColorValues)
                  GestureDetector(
                    onTap: () => setState(() => _colorValue = colorVal),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(colorVal),
                        shape: BoxShape.circle,
                        border: _colorValue == colorVal
                            ? Border.all(color: dc.textPrimary, width: 2.5)
                            : null,
                      ),
                      child: _colorValue == colorVal
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              '选择圆润图标',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: dc.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 190,
              child: GridView.builder(
                itemCount: CategoryIcons.options.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final option = CategoryIcons.options[index];
                  final selected = option.key == _iconKey;
                  final accent = Color(_colorValue);
                  return InkWell(
                    onTap: () => setState(() => _iconKey = option.key),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.18)
                            : dc.bgSubtle,
                        borderRadius: BorderRadius.circular(14),
                        border: selected
                            ? Border.all(color: accent, width: 1.6)
                            : null,
                      ),
                      child: Icon(
                        option.icon,
                        size: 22,
                        color: selected ? accent : dc.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              child: Text(isEditing ? '保存修改' : '确认创建'),
            ),
          ],
        ),
      ),
    );
  }
}
