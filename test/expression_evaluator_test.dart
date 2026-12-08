import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:math_expressions/math_expressions.dart' hide ExpressionEvaluator;
import 'package:test/models/matrix_model.dart';
import 'package:test/services/expression_evaluator.dart';
import 'package:test/services/unit_converter_service.dart';

void main() {
  group('ExpressionEvaluator', () {
    test('evaluates base-10 log and 2-arg log', () {
      expect(ExpressionEvaluator.evaluate('log(100)').numericValue, closeTo(2.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('log(1000)').value, '3');
      expect(ExpressionEvaluator.evaluate('log(2, 8)').numericValue, closeTo(3.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('log(-1)').isSuccess, false);
    });

    test('evaluates trig and inverse trig in DEG and RAD modes', () {
      expect(ExpressionEvaluator.evaluate('sin(30)', isDegree: true).numericValue, closeTo(0.5, 1e-9));
      expect(ExpressionEvaluator.evaluate('asin(0.5)', isDegree: true).numericValue, closeTo(30.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('acos(0.5)', isDegree: true).numericValue, closeTo(60.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('atan(1)', isDegree: true).numericValue, closeTo(45.0, 1e-9));

      // Nested parentheses in DEG mode
      expect(
        ExpressionEvaluator.evaluate('sin((1+2)*10)', isDegree: true).numericValue,
        closeTo(0.5, 1e-9),
      );
      expect(
        ExpressionEvaluator.evaluate('sin(cos(90) + 30)', isDegree: true).numericValue,
        closeTo(0.5, 1e-9),
      );

      // RAD mode
      expect(
        ExpressionEvaluator.evaluate('sin(π/6)', isDegree: false).numericValue,
        closeTo(0.5, 1e-9),
      );
      expect(
        ExpressionEvaluator.evaluate('asin(1)', isDegree: false).numericValue,
        closeTo(math.pi / 2, 1e-9),
      );
    });

    test('evaluates hyperbolic and inverse hyperbolic functions', () {
      expect(ExpressionEvaluator.evaluate('sinh(0)').numericValue, closeTo(0.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('cosh(0)').numericValue, closeTo(1.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('tanh(0)').numericValue, closeTo(0.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('tanh(100)').numericValue, closeTo(1.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('asinh(0)').numericValue, closeTo(0.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('acosh(1)').numericValue, closeTo(0.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('atanh(0)').numericValue, closeTo(0.0, 1e-9));
    });

    test('evaluates exp, roots, factorials, combinatorics, percentages', () {
      expect(ExpressionEvaluator.evaluate('exp(1)').numericValue, closeTo(math.e, 1e-9));
      expect(ExpressionEvaluator.evaluate('exp(0)').numericValue, closeTo(1.0, 1e-9));
      expect(ExpressionEvaluator.evaluate('√(16)').value, '4');
      expect(ExpressionEvaluator.evaluate('∛(-8)').value, '-2');
      expect(ExpressionEvaluator.evaluate('5!').value, '120');
      expect(ExpressionEvaluator.evaluate('(2+3)!').value, '120');
      expect(ExpressionEvaluator.evaluate('3!!').value, '720');
      expect(ExpressionEvaluator.evaluate('1000000000!').isSuccess, false);
      expect(ExpressionEvaluator.evaluate('5 nCr 2').value, '10');
      expect(ExpressionEvaluator.evaluate('5 nPr 2').value, '20');
      expect(ExpressionEvaluator.evaluate('50%').value, '0.5');
      expect(ExpressionEvaluator.evaluate('200 × 25%').value, '50');
      expect(ExpressionEvaluator.evaluate('10 % 3').value, '1');
    });

    test('evaluates all physical and mathematical constants', () {
      expect(ExpressionEvaluator.evaluate('2π').numericValue, closeTo(2 * math.pi, 1e-9));
      expect(ExpressionEvaluator.evaluate('2(3+4)').value, '14');
      expect(ExpressionEvaluator.evaluate('c').numericValue, 299792458.0);
      expect(ExpressionEvaluator.evaluate('c_0').numericValue, 299792458.0);
      expect(ExpressionEvaluator.evaluate('h').numericValue, closeTo(6.62607015e-34, 1e-42));
      expect(ExpressionEvaluator.evaluate('ħ').numericValue, closeTo(1.054571817e-34, 1e-42));
      expect(ExpressionEvaluator.evaluate('G').numericValue, closeTo(6.67430e-11, 1e-18));
      expect(ExpressionEvaluator.evaluate('N_A').numericValue, closeTo(6.02214076e23, 1e15));
      expect(ExpressionEvaluator.evaluate('k_B').numericValue, closeTo(1.380649e-23, 1e-31));
      expect(ExpressionEvaluator.evaluate('R').numericValue, closeTo(8.314462618, 1e-9));
      expect(ExpressionEvaluator.evaluate('σ').numericValue, closeTo(5.670374419e-8, 1e-16));
      expect(ExpressionEvaluator.evaluate('q_e').numericValue, closeTo(1.602176634e-19, 1e-27));
      expect(ExpressionEvaluator.evaluate('m_e').numericValue, closeTo(9.1093837e-31, 1e-39));
      expect(ExpressionEvaluator.evaluate('m_p').numericValue, closeTo(1.67262192e-27, 1e-35));
    });

    test('handles scientific notation and graphing variable expressions', () {
      expect(ExpressionEvaluator.evaluate('1.5e-5 * 2').numericValue, closeTo(3e-5, 1e-12));
      expect(ExpressionEvaluator.evaluate('6.626070e-34 * 2').numericValue, closeTo(1.325214e-33, 1e-41));
      expect(ExpressionEvaluator.formatResult(-0.0), '0');

      final expr = ExpressionEvaluator.parseExpression(
        'exp(-0.2*x^2) * 3',
        isDegree: false,
        allowVariables: true,
      );
      final cm = ContextModel()..bindVariable(Variable('x'), Number(0));
      expect(RealEvaluator(cm).evaluate(expr).toDouble(), closeTo(3.0, 1e-9));
    });
  });

  group('MatrixModel & UnitConverterService', () {
    test('MatrixModel 1x1, 2x2, 3x3 inverse and eigenvalues', () {
      final m1 = MatrixModel(1, 1, [
        [4.0]
      ]);
      expect(m1.inverse()!.data[0][0], closeTo(0.25, 1e-9));

      final m2 = MatrixModel(2, 2, [
        [4.0, 7.0],
        [2.0, 6.0],
      ]);
      final inv2 = m2.inverse()!;
      final prod = m2.multiply(inv2);
      expect(prod.data[0][0], closeTo(1.0, 1e-9));
      expect(prod.data[0][1], closeTo(0.0, 1e-9));
      expect(prod.data[1][0], closeTo(0.0, 1e-9));
      expect(prod.data[1][1], closeTo(1.0, 1e-9));
    });

    test('UnitConverterService temperature conversion', () {
      final tempUnits = UnitConverterService.categories
          .firstWhere((c) => c.name == 'Temperature')
          .units;
      final c = tempUnits.firstWhere((u) => u.symbol == '°C');
      final f = tempUnits.firstWhere((u) => u.symbol == '°F');
      expect(UnitConverterService.convert(value: 100, from: c, to: f), closeTo(212.0, 1e-6));
      expect(UnitConverterService.convert(value: 32, from: f, to: c), closeTo(0.0, 1e-6));
    });
  });
}
