import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../providers/providers.dart';
import '../theme/duck_colors.dart';
import '../theme/duck_typography.dart';
import '../utils/app_info.dart';
import '../widgets/github_mark_icon.dart';
import 'category_manage_screen.dart';

/// 轻量底部设置抽屉：收拢分类管理、月度预算、浅/深色主题切换与关于信息，保持底栏仅 3 个交互。
Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const _SettingsSheet(),
  );
}

class _BudgetDialogResult {
  const _BudgetDialogResult({required this.budgetCents});
  final int? budgetCents;
}

Future<void> showBudgetDialog(
  BuildContext context,
  WidgetRef ref,
  int? currentBudgetCents,
) async {
  final result = await showDialog<_BudgetDialogResult>(
    context: context,
    builder: (ctx) => _BudgetDialog(currentBudgetCents: currentBudgetCents),
  );
  if (result == null) return;
  await ref
      .read(settingsProvider.notifier)
      .setMonthlyBudget(result.budgetCents);
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.currentBudgetCents});

  final int? currentBudgetCents;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    final budget = widget.currentBudgetCents;
    final initialText = budget != null
        ? (budget / 100).toStringAsFixed(budget % 100 == 0 ? 0 : 2)
        : '';
    _controller = TextEditingController(text: initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final val = double.tryParse(_controller.text.trim());
    if (val == null || val <= 0) {
      setState(() => _error = '请输入大于 0 的预算金额');
      return;
    }
    final cents = (val * 100).round();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context, _BudgetDialogResult(budgetCents: cents));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('设置本月支出预算'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              prefixText: '¥ ',
              hintText: '输入每月预算金额（如 3000）',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in [1500, 3000, 5000, 8000])
                ActionChip(
                  label: Text('¥$preset'),
                  onPressed: () {
                    _controller.text = '$preset';
                    setState(() => _error = null);
                  },
                ),
            ],
          ),
        ],
      ),
      actions: [
        if (widget.currentBudgetCents != null)
          TextButton(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.pop(
                context,
                const _BudgetDialogResult(budgetCents: null),
              );
            },
            child: const Text('清除预算'),
          ),
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            Navigator.pop(context);
          },
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('保存'),
        ),
      ],
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dc = context.duckColors;
    final settings = ref.watch(settingsProvider).valueOrNull ?? const AppSettings();

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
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
          Text(
            '小鸭设置',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: dc.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Material(
            color: dc.bgSubtle.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.category_rounded, color: dc.brandPrimary),
                  title: const Text('两级分类管理'),
                  subtitle: const Text('自定义消费/收入大类、小类图标与颜色'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CategoryManageScreen(),
                      ),
                    );
                  },
                ),
                Divider(height: 1, indent: 56, color: dc.borderHairline),
                ListTile(
                  leading: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: dc.financeIncome,
                  ),
                  title: const Text('月度预算设置'),
                  subtitle: Text(
                    settings.monthlyBudgetCents != null
                        ? '当前每月预算 ${DuckTypography.formatCents(settings.monthlyBudgetCents!)}'
                        : '暂未设置，设置后展示温和水滴进度条',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await showBudgetDialog(
                      context,
                      ref,
                      settings.monthlyBudgetCents,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '主题外观',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: dc.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: dc.bgSubtle,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                for (final item in [
                  (ThemeMode.light, '燕麦浅色'),
                  (ThemeMode.dark, '暖炭深色'),
                  (ThemeMode.system, '跟随系统'),
                ])
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          ref.read(settingsProvider.notifier).setThemeMode(item.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: settings.themeMode == item.$1
                              ? dc.surfaceCard
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Text(
                            item.$2,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: settings.themeMode == item.$1
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: settings.themeMode == item.$1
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
          ),
          const SizedBox(height: 16),
          Material(
            color: dc.bgSubtle.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: dc.borderHairline, width: 1),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.asset(
                      AppInfo.iconAssetPath,
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              AppInfo.appName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: dc.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: dc.brandSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                AppInfo.versionLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: dc.brandPrimary,
                                  fontFeatures: DuckTypography.tabularFeatures,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${AppInfo.appEnglishName} · 奶油轻治愈离线记账',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: dc.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: '访问 GitHub 主页',
                    child: Material(
                      color: dc.surfaceCard,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('settings_github_button'),
                        onTap: () async {
                          final ok = await AppInfo.openExternalUrl(
                            AppInfo.githubUrl,
                          );
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  '未能唤起系统浏览器，请访问 ${AppInfo.githubUrl}',
                                ),
                              ),
                            );
                          }
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: dc.borderHairline,
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: GitHubMarkIcon(
                            size: 22,
                            color: dc.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
