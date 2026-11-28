import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/category_icons.dart';
import '../theme/duck_colors.dart';

/// 规范分类图标圆徽章：主色 15% 透明度圆形底衬 + 100% 柔色主体图形。
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.iconKey,
    required this.colorValue,
    this.size = 42,
    this.iconSize = 21,
    this.selected = false,
  });

  final String iconKey;
  final int colorValue;
  final double size;
  final double iconSize;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    final dc = context.duckColors;
    final bgAlpha = selected ? 0.24 : (dc.isDark ? 0.20 : 0.15);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: bgAlpha),
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: color, width: 1.8)
            : null,
      ),
      child: Icon(
        CategoryIcons.resolve(iconKey),
        size: iconSize,
        color: color,
      ),
    );
  }
}

/// 可点选的分类网格单元：带轻回弹动效与轻震动反馈。
class BounceCategoryTile extends StatefulWidget {
  const BounceCategoryTile({
    super.key,
    required this.label,
    required this.iconKey,
    required this.colorValue,
    required this.selected,
    required this.onTap,
    this.badgeSize = 40,
    this.iconSize = 20,
  });

  final String label;
  final String iconKey;
  final int colorValue;
  final bool selected;
  final VoidCallback onTap;
  final double badgeSize;
  final double iconSize;

  @override
  State<BounceCategoryTile> createState() => _BounceCategoryTileState();
}

class _BounceCategoryTileState extends State<BounceCategoryTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.94), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.05), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _controller.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final accent = Color(widget.colorValue);

    return ScaleTransition(
      scale: _scale,
      child: InkWell(
        onTap: _handleTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          decoration: BoxDecoration(
            color: widget.selected
                ? accent.withValues(alpha: dc.isDark ? 0.16 : 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CategoryBadge(
                iconKey: widget.iconKey,
                colorValue: widget.colorValue,
                size: widget.badgeSize,
                iconSize: widget.iconSize,
                selected: widget.selected,
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: widget.selected ? dc.textPrimary : dc.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
