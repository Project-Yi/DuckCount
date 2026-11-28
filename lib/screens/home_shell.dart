import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/duck_colors.dart';
import 'add_transaction_sheet.dart';
import 'bills_screen.dart';
import 'statistics_screen.dart';

/// 主界面外壳：底部严格只有三个交互——左「账单」、中「+ 记一笔」、右「统计」。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  Future<void> _openAddSheet() async {
    HapticFeedback.lightImpact();
    final msg = await showAddTransactionSheet(context);
    if (mounted && msg != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          BillsScreen(),
          StatisticsScreen(),
        ],
      ),
      bottomNavigationBar: _DuckBottomBar(
        currentIndex: _tabIndex,
        onSelectTab: (idx) {
          if (_tabIndex != idx) {
            HapticFeedback.selectionClick();
            setState(() => _tabIndex = idx);
          }
        },
        onAddTap: _openAddSheet,
      ),
    );
  }
}

class _DuckBottomBar extends StatelessWidget {
  const _DuckBottomBar({
    required this.currentIndex,
    required this.onSelectTab,
    required this.onAddTap,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: dc.surfaceCard,
        border: Border(
          top: BorderSide(color: dc.borderHairline, width: 1),
        ),
        boxShadow: dc.isDark
            ? null
            : [
                BoxShadow(
                  color: dc.cardShadow,
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      padding: EdgeInsets.fromLTRB(12, 6, 12, 8 + bottomPad),
      child: Row(
        children: [
          Expanded(
            child: _NavTabButton(
              key: const ValueKey('nav_bills'),
              icon: Icons.receipt_long_rounded,
              label: '账单',
              selected: currentIndex == 0,
              onTap: () => onSelectTab(0),
            ),
          ),
          Expanded(
            child: _CenterAddButton(
              key: const ValueKey('nav_add'),
              onTap: onAddTap,
            ),
          ),
          Expanded(
            child: _NavTabButton(
              key: const ValueKey('nav_stats'),
              icon: Icons.pie_chart_rounded,
              label: '统计',
              selected: currentIndex == 1,
              onTap: () => onSelectTab(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final color = selected ? dc.brandPrimary : dc.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? dc.brandSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterAddButton extends StatelessWidget {
  const _CenterAddButton({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: dc.brandPrimary,
                shape: BoxShape.circle,
                boxShadow: dc.isDark
                    ? null
                    : [
                        BoxShadow(
                          color: dc.brandPrimary.withValues(alpha: 0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 26,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '记一笔',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: dc.brandPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
