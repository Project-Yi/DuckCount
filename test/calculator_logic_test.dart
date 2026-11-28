import 'package:duck_count/utils/calculator_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CalculatorState', () {
    test('handles digits and decimal precision up to 2 places', () {
      var calc = const CalculatorState();
      expect(calc.expression, '0');

      calc = calc.inputDigit('0');
      expect(calc.expression, '0');

      calc = calc.inputDigit('3').inputDigit('5').inputDecimalPoint();
      expect(calc.expression, '35.');

      calc = calc.inputDigit('5').inputDigit('8').inputDigit('9');
      expect(calc.expression, '35.58');
      expect(calc.evaluateToCentsRaw(), 3558);
      expect(calc.validateForSave(), isNull);
    });

    test('supports addition, subtraction, chaining and evaluation', () {
      var calc = const CalculatorState()
          .inputDigit('1')
          .inputDigit('2')
          .inputDecimalPoint()
          .inputDigit('5')
          .inputOperator('+')
          .inputDigit('7')
          .inputDecimalPoint()
          .inputDigit('5');
      expect(calc.hasPendingOperator, isTrue);
      expect(calc.evaluateToCentsRaw(), 2000);

      calc = calc.inputOperator('-').inputDigit('5');
      expect(calc.expression, '20-5');
      final evaluated = calc.evaluate();
      expect(evaluated.expression, '15');
      expect(evaluated.hasPendingOperator, isFalse);
      expect(evaluated.evaluateToCentsRaw(), 1500);
    });

    test('handles backspace, clear, and zero or negative save guards', () {
      var calc = const CalculatorState()
          .inputDigit('1')
          .inputDigit('0')
          .inputOperator('-')
          .inputDigit('2')
          .inputDigit('5');
      expect(calc.evaluateToCentsRaw(), -1500);
      expect(calc.validateForSave(), isNotNull);

      calc = calc.backspace().backspace().backspace();
      expect(calc.expression, '10');
      expect(calc.validateForSave(), isNull);

      calc = calc.clear();
      expect(calc.expression, '0');
      expect(calc.validateForSave(), isNotNull);
    });

    test('fromCents formats cleanly', () {
      expect(CalculatorState.fromCents(0).expression, '0');
      expect(CalculatorState.fromCents(1200).expression, '12');
      expect(CalculatorState.fromCents(1250).expression, '12.50');
      expect(CalculatorState.fromCents(1205).expression, '12.05');
    });
  });
}
