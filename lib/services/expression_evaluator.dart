import 'dart:math' as math;
import 'package:math_expressions/math_expressions.dart';

class EvaluationResult {
  final bool isSuccess;
  final String value;
  final String? errorMessage;
  final double? numericValue;

  const EvaluationResult({
    required this.isSuccess,
    required this.value,
    this.errorMessage,
    this.numericValue,
  });

  factory EvaluationResult.success(String val, double numVal) {
    return EvaluationResult(
      isSuccess: true,
      value: val,
      numericValue: numVal,
    );
  }

  factory EvaluationResult.failure(String message) {
    return EvaluationResult(
      isSuccess: false,
      value: 'Error',
      errorMessage: message,
    );
  }
}

class ExpressionEvaluator {
  static const double piValue = math.pi;
  static const double eValue = math.e;
  static const double phiValue = 1.6180339887498948482; // Golden ratio
  static const double cValue = 299792458.0; // Speed of light m/s
  static const double hValue = 6.62607015e-34; // Planck constant
  static const double hbarValue = 1.054571817e-34; // Reduced Planck constant
  static const double gValue = 6.67430e-11; // Gravitational constant
  static const double naValue = 6.02214076e23; // Avogadro constant
  static const double kbValue = 1.380649e-23; // Boltzmann constant
  static const double rValue = 8.314462618; // Molar gas constant
  static const double sigmaValue = 5.670374419e-8; // Stefan-Boltzmann constant
  static const double qeValue = 1.602176634e-19; // Elementary charge
  static const double meValue = 9.1093837e-31; // Electron rest mass
  static const double mpValue = 1.67262192e-27; // Proton rest mass

  /// Creates a [ShuntingYardParser] configured with extended scientific functions.
  static ShuntingYardParser createParser() {
    final parser = ShuntingYardParser();
    parser.addFunction('lg', (List<double> args) {
      final x = args[0];
      if (x <= 0) return double.nan;
      return math.log(x) / math.ln10;
    });
    parser.addFunction('cbrt', (List<double> args) {
      final x = args[0];
      if (x < 0) return -math.pow(-x, 1.0 / 3.0).toDouble();
      return math.pow(x, 1.0 / 3.0).toDouble();
    });
    parser.addFunction('sinh', (List<double> args) {
      final x = args[0];
      return (math.exp(x) - math.exp(-x)) / 2.0;
    });
    parser.addFunction('cosh', (List<double> args) {
      final x = args[0];
      return (math.exp(x) + math.exp(-x)) / 2.0;
    });
    parser.addFunction('tanh', (List<double> args) {
      final x = args[0];
      if (x > 20) return 1.0;
      if (x < -20) return -1.0;
      final e2x = math.exp(2.0 * x);
      return (e2x - 1.0) / (e2x + 1.0);
    });
    parser.addFunction('asinh', (List<double> args) {
      final x = args[0];
      if (x < 0) return -math.log(-x + math.sqrt(x * x + 1.0));
      return math.log(x + math.sqrt(x * x + 1.0));
    });
    parser.addFunction('acosh', (List<double> args) {
      final x = args[0];
      if (x < 1.0) return double.nan;
      return math.log(x + math.sqrt(x * x - 1.0));
    });
    parser.addFunction('atanh', (List<double> args) {
      final x = args[0];
      if (x == 1.0) return double.infinity;
      if (x == -1.0) return double.negativeInfinity;
      if (x.abs() > 1.0) return double.nan;
      return 0.5 * math.log((1.0 + x) / (1.0 - x));
    });
    parser.addFunction('fact', (List<double> args) {
      final x = args[0];
      if (x.isNaN || x.isInfinite || x < 0 || x != x.roundToDouble()) {
        return double.nan;
      }
      if (x > 170) return double.infinity;
      return _computeFactorial(x.toInt());
    });
    return parser;
  }

  /// Parses a mathematical expression using the extended scientific preprocessor.
  static Expression parseExpression(
    String expression, {
    bool isDegree = true,
    bool allowVariables = false,
  }) {
    final sanitized = _preprocess(
      expression,
      isDegree: isDegree,
      allowVariables: allowVariables,
    );
    final parser = createParser();
    return parser.parse(sanitized);
  }

  /// Evaluates mathematical expression in DEG or RAD angle mode.
  static EvaluationResult evaluate(String expression, {bool isDegree = true}) {
    if (expression.trim().isEmpty) {
      return const EvaluationResult(isSuccess: true, value: '0', numericValue: 0.0);
    }

    try {
      final exp = parseExpression(expression, isDegree: isDegree);
      final cm = ContextModel();
      final eval = RealEvaluator(cm).evaluate(exp).toDouble();

      if (eval.isNaN) {
        return EvaluationResult.failure('Undefined result (NaN)');
      }
      if (eval.isInfinite) {
        return EvaluationResult.failure(eval.isNegative ? '-Infinity' : 'Infinity');
      }

      final formatted = formatResult(eval);
      return EvaluationResult.success(formatted, eval);
    } catch (e) {
      return EvaluationResult.failure(e.toString());
    }
  }

  /// Live preview evaluation: returns formatted result or empty if incomplete
  static String? livePreview(String expression, {bool isDegree = true}) {
    if (expression.trim().isEmpty) return null;
    final res = evaluate(expression, isDegree: isDegree);
    return res.isSuccess ? res.value : null;
  }

  static String _preprocess(
    String exp, {
    required bool isDegree,
    bool allowVariables = false,
  }) {
    String s = exp.trim();

    // Normalize multiplication, division, and minus signs
    s = s.replaceAll('×', '*').replaceAll('÷', '/');
    s = s.replaceAll('–', '-').replaceAll('—', '-').replaceAll('−', '-');

    // Auto-balance closing parentheses before balanced-paren passes
    int openCount = 0;
    int closeCount = 0;
    for (int i = 0; i < s.length; i++) {
      if (s[i] == '(') openCount++;
      if (s[i] == ')') closeCount++;
    }
    while (closeCount < openCount) {
      s += ')';
      closeCount++;
    }

    // Normalize inverse trig names to math_expressions keywords (keep asinh/acosh/atanh intact)
    s = s.replaceAllMapped(
      RegExp(r'(?<![a-zA-Z])a(sin|cos|tan)\('),
      (m) => 'arc${m[1]}(',
    );

    // Handle Combinations nCr and Permutations nPr: e.g. 5 nCr 2 or 5C2
    s = _replaceCombinatorics(s);

    // Convert user scientific notation (e.g., 1.5e-5 or 2E10) before substituting 'e'
    s = _expandScientificNotation(s);

    // Replace scientific & physical constants (pre-expanding any scientific notation)
    String constExpr(double v) => '(${_expandScientificNotation(v.toString())})';
    s = s.replaceAll('π', constExpr(piValue));
    s = s.replaceAll('φ', constExpr(phiValue));
    s = s.replaceAll('ħ', constExpr(hbarValue));
    s = s.replaceAll('σ', constExpr(sigmaValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])(c_0|c)(?![a-zA-Z0-9_])'), (_) => constExpr(cValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])(h_0|h)(?![a-zA-Z0-9_])'), (_) => constExpr(hValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])(G_0|G)(?![a-zA-Z0-9_])'), (_) => constExpr(gValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])N_A(?![a-zA-Z0-9_])'), (_) => constExpr(naValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])k_B(?![a-zA-Z0-9_])'), (_) => constExpr(kbValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])q_e(?![a-zA-Z0-9_])'), (_) => constExpr(qeValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])m_e(?![a-zA-Z0-9_])'), (_) => constExpr(meValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])m_p(?![a-zA-Z0-9_])'), (_) => constExpr(mpValue));
    s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z0-9_])R(?![a-zA-Z0-9_])'), (_) => constExpr(rValue));

    // Replace standalone Euler 'e' (also supports 2e) without matching exp, ceil, etc.
    s = s.replaceAllMapped(
      RegExp(r'(?<![a-zA-Z_.])e(?![a-zA-Z0-9_])'),
      (_) => constExpr(eValue),
    );

    // Handle square root √ and cube root ∛
    s = s.replaceAll('√(', 'sqrt(');
    s = s.replaceAllMapped(RegExp(r'√\s*(\d+(?:\.\d+)?)'), (m) => 'sqrt(${m[1]})');
    s = s.replaceAll('√', 'sqrt');
    s = s.replaceAll('∛(', 'cbrt(');
    s = s.replaceAllMapped(RegExp(r'∛\s*(\d+(?:\.\d+)?)'), (m) => 'cbrt(${m[1]})');
    s = s.replaceAll('∛', 'cbrt');

    // Rewrite exp(...) to ($eValue)^(...) so math_expressions Lexer doesn't split 'e'
    s = s.replaceAllMapped(
      RegExp(r'(?<![a-zA-Z_])exp\('),
      (_) => '($eValue)^(',
    );

    // Rewrite single-argument log(expr) to lg(expr); leave 2-arg log(base, expr) intact
    s = _rewriteSingleArgLog(s);

    // Handle factorial `expr!` safely with balanced parenthesis scanning
    s = _replaceFactorials(s);

    // Handle percentage `%` (when not followed by an operand as modulo, e.g., 10 % 3)
    s = s.replaceAllMapped(
      RegExp(r'(\d+(?:\.\d+)?|\))%(?!\s*[0-9a-zA-Z(])'),
      (m) => '(${m[1]}/100)',
    );

    // Implicit multiplication: e.g. 2(3), (2)(3), 2sin(30), 2x
    s = _insertImplicitMultiplication(s, allowVariables: allowVariables);

    // Handle degree conversion for trig functions using balanced parens
    if (isDegree) {
      s = _convertTrigDegrees(s);
    }

    return s;
  }

  static String _expandScientificNotation(String input) {
    return input.replaceAllMapped(
      RegExp(r'(\d+(?:\.\d+)?)[eE]([+-]?\d+)'),
      (m) => '(${m[1]}*10^(${m[2]}))',
    );
  }

  static String _insertImplicitMultiplication(String input, {required bool allowVariables}) {
    String s = input;
    // ')(' or ')2' or ')fn'
    s = s.replaceAllMapped(RegExp(r'\)\s*(?=[0-9a-zA-Z(])'), (_) => ')*');
    // '2(' or '2fn'
    s = s.replaceAllMapped(RegExp(r'(\d)\s*(?=[a-zA-Z(])'), (m) => '${m[1]}*');
    if (allowVariables) {
      // 'x(' -> 'x*(' (single-letter variable x followed by '(')
      s = s.replaceAllMapped(RegExp(r'(?<![a-zA-Z])x\s*(?=\()'), (_) => 'x*');
    }
    return s;
  }

  static int _findMatchingParen(String s, int openIndex) {
    int depth = 0;
    for (int i = openIndex; i < s.length; i++) {
      if (s[i] == '(') {
        depth++;
      } else if (s[i] == ')') {
        depth--;
        if (depth == 0) return i;
      }
    }
    return s.length - 1;
  }

  static String _rewriteSingleArgLog(String input) {
    final buf = StringBuffer();
    int i = 0;
    while (i < input.length) {
      if (input.startsWith('log(', i) &&
          (i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(input[i - 1]))) {
        final openIdx = i + 3;
        final closeIdx = _findMatchingParen(input, openIdx);
        final inner = input.substring(openIdx + 1, closeIdx);
        final processedInner = _rewriteSingleArgLog(inner);

        // Check for a top-level comma (2-arg log(base, x))
        bool hasTopLevelComma = false;
        int depth = 0;
        for (int k = 0; k < processedInner.length; k++) {
          final ch = processedInner[k];
          if (ch == '(') depth++;
          if (ch == ')') depth--;
          if (ch == ',' && depth == 0) {
            hasTopLevelComma = true;
            break;
          }
        }

        buf.write(hasTopLevelComma ? 'log($processedInner)' : 'lg($processedInner)');
        i = closeIdx + 1;
      } else {
        buf.write(input[i]);
        i++;
      }
    }
    return buf.toString();
  }

  static String _replaceFactorials(String input) {
    String s = input;
    while (true) {
      final idx = s.indexOf('!');
      if (idx <= 0) break;

      int start = idx - 1;
      if (s[start] == ')') {
        int depth = 1;
        start--;
        while (start >= 0 && depth > 0) {
          if (s[start] == ')') depth++;
          if (s[start] == '(') depth--;
          start--;
        }
        start++; // points to matching '('
        // Include preceding function name if any (e.g. sqrt(4)!)
        while (start > 0 && RegExp(r'[a-zA-Z0-9_]').hasMatch(s[start - 1])) {
          start--;
        }
      } else if (RegExp(r'[0-9.]').hasMatch(s[start])) {
        while (start > 0 && RegExp(r'[0-9.]').hasMatch(s[start - 1])) {
          start--;
        }
      } else {
        // Cannot parse operand before '!'
        break;
      }

      final operand = s.substring(start, idx);
      s = '${s.substring(0, start)}fact($operand)${s.substring(idx + 1)}';
    }
    return s;
  }

  static double _computeFactorial(int n) {
    if (n < 0) return double.nan;
    if (n <= 1) return 1.0;
    double res = 1.0;
    for (int i = 2; i <= n; i++) {
      res *= i;
    }
    return res;
  }

  static String _replaceCombinatorics(String input) {
    // 5 nCr 2 or 5C2
    final nCrReg = RegExp(r'(\d+)\s*(nCr|C)\s*(\d+)');
    var s = input.replaceAllMapped(nCrReg, (m) {
      final n = int.parse(m[1]!);
      final r = int.parse(m[3]!);
      return '(${combinations(n, r)})';
    });

    final nPrReg = RegExp(r'(\d+)\s*(nPr|P)\s*(\d+)');
    s = s.replaceAllMapped(nPrReg, (m) {
      final n = int.parse(m[1]!);
      final r = int.parse(m[3]!);
      return '(${permutations(n, r)})';
    });

    return s;
  }

  static double combinations(int n, int r) {
    if (r < 0 || r > n) return 0;
    if (r == 0 || r == n) return 1;
    if (r > n / 2) r = n - r;
    double res = 1;
    for (int i = 1; i <= r; i++) {
      res = res * (n - i + 1) / i;
    }
    return res;
  }

  static double permutations(int n, int r) {
    if (r < 0 || r > n) return 0;
    double res = 1;
    for (int i = 0; i < r; i++) {
      res *= (n - i);
    }
    return res;
  }

  static String _convertTrigDegrees(String input) {
    final buf = StringBuffer();
    int i = 0;

    const invFns = ['arcsin(', 'arccos(', 'arctan('];
    const fwdFns = ['sin(', 'cos(', 'tan('];

    while (i < input.length) {
      final isWordStart = i == 0 || !RegExp(r'[a-zA-Z0-9_]').hasMatch(input[i - 1]);
      if (isWordStart) {
        String? matchedInv;
        for (final fn in invFns) {
          if (input.startsWith(fn, i)) {
            matchedInv = fn;
            break;
          }
        }
        if (matchedInv != null) {
          final openIdx = i + matchedInv.length - 1;
          final closeIdx = _findMatchingParen(input, openIdx);
          final inner = _convertTrigDegrees(input.substring(openIdx + 1, closeIdx));
          final fnName = matchedInv.substring(0, matchedInv.length - 1);
          buf.write('($fnName($inner) * (180 / $piValue))');
          i = closeIdx + 1;
          continue;
        }

        String? matchedFwd;
        for (final fn in fwdFns) {
          if (input.startsWith(fn, i)) {
            matchedFwd = fn;
            break;
          }
        }
        if (matchedFwd != null) {
          final openIdx = i + matchedFwd.length - 1;
          final closeIdx = _findMatchingParen(input, openIdx);
          final inner = _convertTrigDegrees(input.substring(openIdx + 1, closeIdx));
          final fnName = matchedFwd.substring(0, matchedFwd.length - 1);
          buf.write('$fnName(($inner) * ($piValue / 180))');
          i = closeIdx + 1;
          continue;
        }
      }

      buf.write(input[i]);
      i++;
    }

    return buf.toString();
  }

  static String formatResult(double val) {
    if (!val.isFinite) {
      return val.toString();
    }
    if (val == 0) {
      return '0';
    }
    if (val.abs() < 1e-12) {
      return val.toStringAsExponential(6);
    }
    if (val.abs() >= 1e12) {
      return val.toStringAsExponential(6);
    }
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    // Remove trailing zeros
    String str = val.toStringAsPrecision(10);
    if (str.contains('.') && !str.contains('e') && !str.contains('E')) {
      str = str.replaceAll(RegExp(r'0+$'), '');
      str = str.replaceAll(RegExp(r'\.$'), '');
    }
    return str;
  }
}
