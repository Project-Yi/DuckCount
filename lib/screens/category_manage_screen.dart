import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../providers/providers.dart';
import '../theme/duck_colors.dart';
import '../widgets/category_badge.dart';
import '../widgets/category_editor_dialog.dart';

/// 两级分类管理页：支持新增大类/小类、编辑名称图标颜色及安全归档删除。
class CategoryManageScreen extends ConsumerStatefulWidget {
  const CategoryManageScreen({super.key});

  @override
  ConsumerState<CategoryManageScreen> createState() =>
      _CategoryManageScreenState();
}

class _CategoryManageScreenState extends ConsumerState<CategoryManageScreen> {
  TransactionType _type = TransactionType.expense;

  Future<void> _addTopCategory() async {
    final result = await showCategoryEditorSheet(context, type: _type);
    if (result == null || !mounted) return;
    await ref.read(categoryRepositoryProvider).createTopCategory(
          type: _type,
          name: result.name,
          iconKey: result.iconKey,
          colorValue: result.colorValue,
        );
    bumpDataVersion(ref);
  }

  Future<void> _addSubCategory(CategoryModel parent) async {
    final result = await showCategoryEditorSheet(
      context,
      type: _type,
      parent: parent,
    );
    if (result == null || !mounted) return;
    await ref.read(categoryRepositoryProvider).createSubCategory(
          parent: parent,
          name: result.name,
          iconKey: result.iconKey,
          colorValue: result.colorValue,
        );
    bumpDataVersion(ref);
  }

  Future<void> _editCategory(CategoryModel category) async {
    final result = await showCategoryEditorSheet(
      context,
      type: category.type,
      existing: category,
    );
    if (result == null || !mounted) return;
    await ref.read(categoryRepositoryProvider).updateCategory(
          category.copyWith(
            name: result.name,
            iconKey: result.iconKey,
            colorValue: result.colorValue,
          ),
        );
    bumpDataVersion(ref);
  }

  Future<void> _archiveCategory(CategoryModel category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('移除「${category.name}」？'),
        content: Text(
          category.isTopLevel
              ? '移除后该大类及其下属小类将不再出现在记账选择中，但历史账单与统计依然会完整保留。'
              : '移除后该小类将不再出现在记账选择中，但历史账单依然会完整保留。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认移除'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await ref.read(categoryRepositoryProvider).archiveCategory(category);
      bumpDataVersion(ref);
    } on StateError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final treeAsync = ref.watch(categoryTreeProvider(_type));

    return Scaffold(
      appBar: AppBar(
        title: const Text('分类管理'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _addTopCategory,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('新增大类'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: dc.bgSubtle,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  for (final t in TransactionType.values)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _type = t),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: _type == t
                                ? dc.surfaceCard
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              '${t.label}分类',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: _type == t
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _type == t
                                    ? dc.textPrimary
                                    : dc.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: treeAsync.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('加载失败：$err')),
              data: (tree) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 72),
                itemCount: tree.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final node = tree[index];
                  return _CategoryGroupCard(
                    node: node,
                    onEditCategory: _editCategory,
                    onArchiveCategory: _archiveCategory,
                    onAddSubCategory: () => _addSubCategory(node.parent),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGroupCard extends StatelessWidget {
  const _CategoryGroupCard({
    required this.node,
    required this.onEditCategory,
    required this.onArchiveCategory,
    required this.onAddSubCategory,
  });

  final CategoryTreeNode node;
  final ValueChanged<CategoryModel> onEditCategory;
  final ValueChanged<CategoryModel> onArchiveCategory;
  final VoidCallback onAddSubCategory;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final parent = node.parent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: dc.cardDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryBadge(
                iconKey: parent.iconKey,
                colorValue: parent.colorValue,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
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
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: dc.textPrimary,
                            ),
                          ),
                        ),
                        if (!parent.isSystem) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: dc.brandSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '自定义',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: dc.brandPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${node.children.length} 个小类',
                      style: TextStyle(fontSize: 12, color: dc.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '编辑大类',
                onPressed: () => onEditCategory(parent),
                icon: Icon(Icons.edit_outlined, size: 19, color: dc.textSecondary),
              ),
              IconButton(
                tooltip: '移除大类',
                onPressed: () => onArchiveCategory(parent),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: dc.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final child in node.children)
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: dc.bgSubtle,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: dc.borderHairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => onEditCategory(child),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Color(child.colorValue),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              child.name,
                              style: TextStyle(
                                fontSize: 13,
                                color: dc.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () => onArchiveCategory(child),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: dc.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              InkWell(
                onTap: onAddSubCategory,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: dc.brandSoft.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 15, color: dc.brandPrimary),
                      const SizedBox(width: 3),
                      Text(
                        '小类',
                        style: TextStyle(
                          fontSize: 12.5,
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
        ],
      ),
    );
  }
}
