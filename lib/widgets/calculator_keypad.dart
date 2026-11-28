import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/duck_colors.dart';

/// 奶油风格计算器键盘：燕麦色底板 + 14dp 圆角纯白按键 + 暖陶橘保存键。
class CalculatorKeypad extends StatelessWidget {
  const CalculatorKeypad({
    super.key,
    required this.hasPendingOperator,
    required this.onDigit,
    required this.onDecimal,
    required this.onOperator,
    required this.onBackspace,
    required this.onClear,
    required this.onSaveOrEvaluate,
    this.primaryLabel = '保存',
  });

  final bool hasPendingOperator;
  final ValueChanged<String> onDigit;
  final VoidCallback onDecimal;
  final ValueChanged<String> onOperator;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onSaveOrEvaluate;
  final String primaryLabel;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;

    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        10,
        14,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: dc.bgSubtle,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(color: dc.borderHairline, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow([
            _KeyButton(label: '7', onTap: () => onDigit('7')),
            _KeyButton(label: '8', onTap: () => onDigit('8')),
            _KeyButton(label: '9', onTap: () => onDigit('9')),
            _KeyButton(
              label: '⌫',
              icon: Icons.backspace_outlined,
              isAction: true,
              onTap: onBackspace,
            ),
          ]),
          const SizedBox(height: 8),
          _buildRow([
            _KeyButton(label: '4', onTap: () => onDigit('4')),
            _KeyButton(label: '5', onTap: () => onDigit('5')),
            _KeyButton(label: '6', onTap: () => onDigit('6')),
            _KeyButton(
              label: '+',
              isAction: true,
              onTap: () => onOperator('+'),
            ),
          ]),
          const SizedBox(height: 8),
          _buildRow([
            _KeyButton(label: '1', onTap: () => onDigit('1')),
            _KeyButton(label: '2', onTap: () => onDigit('2')),
            _KeyButton(label: '3', onTap: () => onDigit('3')),
            _KeyButton(
              label: '-',
              isAction: true,
              onTap: () => onOperator('-'),
            ),
          ]),
          const SizedBox(height: 8),
          _buildRow([
            _KeyButton(label: 'C', isAction: true, onTap: onClear),
            _KeyButton(label: '0', onTap: () => onDigit('0')),
            _KeyButton(label: '.', onTap: onDecimal),
            _KeyButton(
              label: hasPendingOperator ? '=' : primaryLabel,
              isPrimary: true,
              onTap: onSaveOrEvaluate,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildRow(List<Widget> children) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          Expanded(child: children[i]),
          if (i < children.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.isAction = false,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isAction;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final dc = context.duckColors;
    final bgColor = isPrimary
        ? dc.brandPrimary
        : (isAction
            ? (dc.isDark ? const Color(0xFF312B27) : const Color(0xFFFAF6F0))
            : dc.surfaceCard);
    final fgColor = isPrimary
        ? Colors.white
        : (isAction ? dc.textSecondary : dc.textPrimary);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isPrimary
                ? null
                : Border.all(
                    color: dc.borderHairline.withValues(alpha: 0.7),
                    width: 1,
                  ),
          ),
          child: icon != null
              ? Icon(icon, size: 20, color: fgColor)
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: isPrimary ? 16 : 19,
                    fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                    color: fgColor,
                  ),
                ),
        ),
      ),
    );
  }
}
