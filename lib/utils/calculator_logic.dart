import 'package:flutter/foundation.dart';

/// 轻量记账计算器状态机（纯 Dart，支持数字、两位小数限制与加减表达式）。
@immutable
class CalculatorState {
  const CalculatorState({
    this.expression = '0',
    this.hasPendingOperator = false,
  });

  final String expression;
  final bool hasPendingOperator;

  static const int maxAmountCents = 9999999999; // 99,999,999.99 元

  factory CalculatorState.fromCents(int cents) {
    if (cents <= 0) {
      return const CalculatorState();
    }
    final whole = cents ~/ 100;
    final frac = cents % 100;
    final text = frac == 0
        ? whole.toString()
        : '$whole.${frac.toString().padLeft(2, '0')}';
    return CalculatorState(expression: text, hasPendingOperator: false);
  }

  /// 输入数字 '0'..'9'。
  CalculatorState inputDigit(String digit) {
    assert(digit.length == 1 && digit.codeUnitAt(0) >= 48 && digit.codeUnitAt(0) <= 57);
    final tokens = _splitLastNumber();
    final prefix = tokens.$1;
    final current = tokens.$2;

    if (current == '0') {
      if (digit == '0') return this;
      return CalculatorState(
        expression: '$prefix$digit',
        hasPendingOperator: _containsOperator('$prefix$digit'),
      );
    }

    if (current.contains('.')) {
      final dotIndex = current.indexOf('.');
      final decimals = current.length - dotIndex - 1;
      if (decimals >= 2) return this;
    } else if (current.length >= 8) {
      // 整数部分限制最多 8 位，避免金额超限。
      return this;
    }

    final next = '$prefix$current$digit';
    return CalculatorState(
      expression: next,
      hasPendingOperator: _containsOperator(next),
    );
  }

  /// 输入小数点 '.'。
  CalculatorState inputDecimalPoint() {
    final tokens = _splitLastNumber();
    final prefix = tokens.$1;
    final current = tokens.$2;

    if (current.contains('.')) return this;
    final nextCurrent = current.isEmpty ? '0.' : '$current.';
    final next = '$prefix$nextCurrent';
    return CalculatorState(
      expression: next,
      hasPendingOperator: _containsOperator(next),
    );
  }

  /// 输入 '+' 或 '-' 运算符。
  CalculatorState inputOperator(String op) {
    assert(op == '+' || op == '-');
    if (expression.isEmpty) {
      return const CalculatorState(expression: '0');
    }
    final lastChar = expression[expression.length - 1];
    if (lastChar == '+' || lastChar == '-') {
      final replaced = '${expression.substring(0, expression.length - 1)}$op';
      return CalculatorState(
        expression: replaced,
        hasPendingOperator: _containsOperator(replaced),
      );
    }

    // 若已存在待求值运算符，先折叠求值再追加新运算符，保持表达式简洁。
    if (_containsOperator(expression)) {
      final evaluated = evaluate();
      final next = '${evaluated.expression}$op';
      return CalculatorState(
        expression: next,
        hasPendingOperator: true,
      );
    }

    final trimmed = expression.endsWith('.')
        ? expression.substring(0, expression.length - 1)
        : expression;
    return CalculatorState(
      expression: '$trimmed$op',
      hasPendingOperator: true,
    );
  }

  /// 退格删除最后一个字符。
  CalculatorState backspace() {
    if (expression.length <= 1) {
      return const CalculatorState();
    }
    final next = expression.substring(0, expression.length - 1);
    if (next == '-') {
      return const CalculatorState();
    }
    return CalculatorState(
      expression: next,
      hasPendingOperator: _containsOperator(next),
    );
  }

  /// 清空为 0。
  CalculatorState clear() => const CalculatorState();

  /// 计算当前表达式并返回格式化后的单值状态。
  CalculatorState evaluate() {
    final cents = evaluateToCentsRaw();
    if (cents <= 0) {
      return const CalculatorState(expression: '0', hasPendingOperator: false);
    }
    final clamped = cents > maxAmountCents ? maxAmountCents : cents;
    return CalculatorState.fromCents(clamped);
  }

  /// 以整型分计算当前表达式结果（可能 <= 0 用于校验提示）。
  int evaluateToCentsRaw() {
    final cleaned = expression.trim();
    if (cleaned.isEmpty) return 0;

    final tokens = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < cleaned.length; i++) {
      final ch = cleaned[i];
      if ((ch == '+' || ch == '-') && i > 0) {
        tokens.add(buffer.toString());
        tokens.add(ch);
        buffer.clear();
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isNotEmpty) {
      tokens.add(buffer.toString());
    }

    if (tokens.isEmpty) return 0;
    var acc = _parseCents(tokens[0]);
    var i = 1;
    while (i + 1 < tokens.length) {
      final op = tokens[i];
      final rhs = _parseCents(tokens[i + 1]);
      if (op == '+') {
        acc += rhs;
      } else if (op == '-') {
        acc -= rhs;
      }
      i += 2;
    }
    return acc;
  }

  /// 校验是否可保存为合法正数金额（返回 null 表示合法，否则返回中文错误原因）。
  String? validateForSave() {
    final cents = evaluateToCentsRaw();
    if (cents <= 0) {
      return '请输入大于 0 的金额再保存哦';
    }
    if (cents > maxAmountCents) {
      return '单笔金额不能超过 99,999,999.99 元';
    }
    return null;
  }

  (String, String) _splitLastNumber() {
    final plusIdx = expression.lastIndexOf('+');
    final minusIdx = expression.lastIndexOf('-');
    final opIdx = plusIdx > minusIdx ? plusIdx : minusIdx;
    // 索引 0 的负号不算二元运算符
    if (opIdx <= 0) {
      return ('', expression);
    }
    return (
      expression.substring(0, opIdx + 1),
      expression.substring(opIdx + 1),
    );
  }

  static bool _containsOperator(String expr) {
    for (var i = 1; i < expr.length; i++) {
      if (expr[i] == '+' || expr[i] == '-') return true;
    }
    return false;
  }

  static int _parseCents(String token) {
    if (token.isEmpty || token == '-' || token == '+') return 0;
    final negative = token.startsWith('-');
    final absToken = negative ? token.substring(1) : token;
    final parts = absToken.split('.');
    final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
    var frac = 0;
    if (parts.length > 1) {
      final fracStr = parts[1].padRight(2, '0').substring(0, 2);
      frac = int.tryParse(fracStr) ?? 0;
    }
    final result = whole * 100 + frac;
    return negative ? -result : result;
  }
}
