import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart' hide Stack, ExpressionEvaluator;
import '../services/expression_evaluator.dart' show ExpressionEvaluator;
import '../theme/luxury_theme.dart';

class GraphingScreen extends StatefulWidget {
  const GraphingScreen({super.key});

  @override
  State<GraphingScreen> createState() => _GraphingScreenState();
}

class _GraphingScreenState extends State<GraphingScreen> {
  final TextEditingController _fnController = TextEditingController(text: 'sin(x) * 2');

  // Viewport parameters
  double _xMin = -6.0;
  double _xMax = 6.0;
  double _yMin = -4.0;
  double _yMax = 4.0;

  // Cursor / tap inspection
  Offset? _hoverOffset;
  double? _inspectedX;
  double? _inspectedY;

  // Presets
  final List<String> _presets = [
    'sin(x) * 2',
    'cos(x) + sin(2*x)',
    'x^3 - 3*x',
    'x^2 - 4',
    '1 / (1 + x^2) * 4',
    'exp(-0.2*x^2) * 3',
  ];

  @override
  void dispose() {
    _fnController.dispose();
    super.dispose();
  }

  Expression? _tryParseExpression() {
    final text = _fnController.text.trim();
    if (text.isEmpty) return null;
    try {
      return ExpressionEvaluator.parseExpression(
        text,
        isDegree: false,
        allowVariables: true,
      );
    } catch (_) {
      return null;
    }
  }

  void _updateInspection(Offset? localPos, Size canvasSize, Expression? expression) {
    if (localPos == null || expression == null || canvasSize.width <= 0) {
      _hoverOffset = localPos;
      _inspectedX = null;
      _inspectedY = null;
      return;
    }

    final mathX = _xMin + (localPos.dx / canvasSize.width) * (_xMax - _xMin);
    final cm = ContextModel()..bindVariable(Variable('x'), Number(mathX));
    try {
      final mathY = RealEvaluator(cm).evaluate(expression).toDouble();
      if (mathY.isFinite) {
        _hoverOffset = localPos;
        _inspectedX = mathX;
        _inspectedY = mathY;
        return;
      }
    } catch (_) {}

    _hoverOffset = localPos;
    _inspectedX = null;
    _inspectedY = null;
  }

  void _zoom(double factor) {
    setState(() {
      final xRange = (_xMax - _xMin) * factor;
      final yRange = (_yMax - _yMin) * factor;
      final xCenter = (_xMax + _xMin) / 2;
      final yCenter = (_yMax + _yMin) / 2;

      _xMin = xCenter - xRange / 2;
      _xMax = xCenter + xRange / 2;
      _yMin = yCenter - yRange / 2;
      _yMax = yCenter + yRange / 2;
      _hoverOffset = null;
      _inspectedX = null;
      _inspectedY = null;
    });
  }

  void _resetView() {
    setState(() {
      _xMin = -6.0;
      _xMax = 6.0;
      _yMin = -4.0;
      _yMax = 4.0;
      _hoverOffset = null;
      _inspectedX = null;
      _inspectedY = null;
    });
  }

  void _pan(double dxFraction, double dyFraction) {
    setState(() {
      final xRange = _xMax - _xMin;
      final yRange = _yMax - _yMin;
      _xMin += xRange * dxFraction;
      _xMax += xRange * dxFraction;
      _yMin -= yRange * dyFraction;
      _yMax -= yRange * dyFraction;
      _hoverOffset = null;
      _inspectedX = null;
      _inspectedY = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final parsedExpression = _tryParseExpression();
    final hasParseError = _fnController.text.trim().isNotEmpty && parsedExpression == null;

    return Column(
      children: [
        // Function input bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: LuxuryTheme.surfaceDark,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: LuxuryTheme.emeraldSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: LuxuryTheme.emeraldPrimary),
                ),
                child: Text(
                  'f(x) =',
                  style: TextStyle(
                    color: LuxuryTheme.emeraldBright,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _fnController,
                  style: TextStyle(
                    color: LuxuryTheme.textBright,
                    fontSize: 16,
                    fontFamily: 'monospace',
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. sin(x) + cos(2*x)',
                    hintStyle: TextStyle(color: LuxuryTheme.textSubtle),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    filled: true,
                    fillColor: LuxuryTheme.surfaceCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: LuxuryTheme.borderMuted),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: hasParseError ? LuxuryTheme.ochreWarm : LuxuryTheme.emeraldPrimary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    _hoverOffset = null;
                    _inspectedX = null;
                    _inspectedY = null;
                  }),
                  onSubmitted: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.check_circle, color: LuxuryTheme.emeraldPrimary),
                tooltip: 'Plot Function',
                onPressed: () => setState(() {}),
              ),
            ],
          ),
        ),

        // Quick Preset chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: _presets.map((preset) {
              final isCurrent = _fnController.text == preset;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(preset),
                  selected: isCurrent,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _fnController.text = preset;
                        _hoverOffset = null;
                        _inspectedX = null;
                        _inspectedY = null;
                      });
                    }
                  },
                  selectedColor: LuxuryTheme.emeraldDark,
                  backgroundColor: LuxuryTheme.surfaceCard,
                  labelStyle: TextStyle(
                    color: isCurrent ? LuxuryTheme.emeraldBright : LuxuryTheme.textMuted,
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isCurrent ? LuxuryTheme.emeraldPrimary : LuxuryTheme.borderMuted,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // Graph Canvas with Gestures
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF070B09),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LuxuryTheme.borderGlowing, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                  return Stack(
                    children: [
                      GestureDetector(
                        onTapDown: (details) {
                          setState(() {
                            _updateInspection(details.localPosition, canvasSize, parsedExpression);
                          });
                        },
                        onPanUpdate: (details) {
                          _pan(
                            -details.delta.dx / (canvasSize.width > 0 ? canvasSize.width : 300),
                            -details.delta.dy / (canvasSize.height > 0 ? canvasSize.height : 300),
                          );
                        },
                        child: MouseRegion(
                          onHover: (event) {
                            setState(() {
                              _updateInspection(event.localPosition, canvasSize, parsedExpression);
                            });
                          },
                          onExit: (_) {
                            setState(() {
                              _hoverOffset = null;
                              _inspectedX = null;
                              _inspectedY = null;
                            });
                          },
                          child: CustomPaint(
                            painter: _GraphPainter(
                              functionString: _fnController.text,
                              expression: parsedExpression,
                              xMin: _xMin,
                              xMax: _xMax,
                              yMin: _yMin,
                              yMax: _yMax,
                              hoverOffset: _hoverOffset,
                              inspectedX: _inspectedX,
                              inspectedY: _inspectedY,
                            ),
                            size: Size.infinite,
                          ),
                        ),
                      ),

                      // Invalid syntax indicator
                      if (hasParseError)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: LuxuryTheme.surfaceDark.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: LuxuryTheme.ochreWarm, width: 1),
                            ),
                            child: Text(
                              'Invalid expression syntax',
                              style: TextStyle(
                                color: LuxuryTheme.ochreWarm,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                      // Inspection coordinates overlay
                      if (!hasParseError && _inspectedX != null && _inspectedY != null)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: LuxuryTheme.surfaceDark.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: LuxuryTheme.emeraldPrimary, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Coordinate: ',
                                  style: TextStyle(color: LuxuryTheme.textMuted, fontSize: 12),
                                ),
                                Text(
                                  '(${_inspectedX!.toStringAsFixed(3)}, ${_inspectedY!.toStringAsFixed(3)})',
                                  style: TextStyle(
                                    color: LuxuryTheme.emeraldBright,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Control overlay buttons (Zoom in/out, Reset view)
                      Positioned(
                        right: 14,
                        bottom: 14,
                        child: Container(
                          decoration: BoxDecoration(
                            color: LuxuryTheme.surfaceDark.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: LuxuryTheme.borderMuted),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: Icon(Icons.add, color: LuxuryTheme.emeraldPrimary, size: 20),
                                tooltip: 'Zoom In',
                                onPressed: () => _zoom(0.8),
                              ),
                              Container(width: 1, height: 20, color: LuxuryTheme.borderMuted),
                              IconButton(
                                icon: Icon(Icons.remove, color: LuxuryTheme.emeraldPrimary, size: 20),
                                tooltip: 'Zoom Out',
                                onPressed: () => _zoom(1.25),
                              ),
                              Container(width: 1, height: 20, color: LuxuryTheme.borderMuted),
                              IconButton(
                                icon: Icon(Icons.center_focus_strong, color: LuxuryTheme.goldPrimary, size: 20),
                                tooltip: 'Reset Origin (0,0)',
                                onPressed: _resetView,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GraphPainter extends CustomPainter {
  final String functionString;
  final Expression? expression;
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final Offset? hoverOffset;
  final double? inspectedX;
  final double? inspectedY;

  _GraphPainter({
    required this.functionString,
    required this.expression,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.hoverOffset,
    required this.inspectedX,
    required this.inspectedY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Coordinate transforms
    double toScreenX(double x) => ((x - xMin) / (xMax - xMin)) * width;
    double toScreenY(double y) => height - ((y - yMin) / (yMax - yMin)) * height;

    // 1. Draw Grid Lines
    final gridPaint = Paint()
      ..color = const Color(0xFF131F17)
      ..strokeWidth = 1.0;

    final stepX = _calculateGridStep(xMax - xMin);
    final startX = (xMin / stepX).floor() * stepX;
    for (double x = startX; x <= xMax; x += stepX) {
      final sx = toScreenX(x);
      canvas.drawLine(Offset(sx, 0), Offset(sx, height), gridPaint);
    }

    final stepY = _calculateGridStep(yMax - yMin);
    final startY = (yMin / stepY).floor() * stepY;
    for (double y = startY; y <= yMax; y += stepY) {
      final sy = toScreenY(y);
      canvas.drawLine(Offset(0, sy), Offset(width, sy), gridPaint);
    }

    // 2. Draw Main Axes (Champagne Gold)
    final axisPaint = Paint()
      ..color = LuxuryTheme.goldWarm.withValues(alpha: 0.8)
      ..strokeWidth = 1.8;

    final originX = toScreenX(0);
    final originY = toScreenY(0);

    // Y Axis (x=0)
    if (originX >= 0 && originX <= width) {
      canvas.drawLine(Offset(originX, 0), Offset(originX, height), axisPaint);
    }
    // X Axis (y=0)
    if (originY >= 0 && originY <= height) {
      canvas.drawLine(Offset(0, originY), Offset(width, originY), axisPaint);
    }

    // 3. Evaluate & Draw Function Curve
    if (expression != null) {
      final curvePaint = Paint()
        ..color = LuxuryTheme.emeraldPrimary
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final glowPaint = Paint()
        ..color = LuxuryTheme.emeraldPrimary.withValues(alpha: 0.3)
        ..strokeWidth = 6.0
        ..style = PaintingStyle.stroke;

      final path = Path();
      bool firstPoint = true;
      double? prevSy;
      const int segments = 240;
      final double dx = (xMax - xMin) / segments;
      final cm = ContextModel();
      final xVar = Variable('x');
      final evaluator = RealEvaluator(cm);

      for (int i = 0; i <= segments; i++) {
        final mathX = xMin + i * dx;
        cm.bindVariable(xVar, Number(mathX));
        try {
          final evalY = evaluator.evaluate(expression!).toDouble();
          if (evalY.isFinite) {
            final sx = toScreenX(mathX);
            final sy = toScreenY(evalY);

            if (sy >= -100 && sy <= height + 100) {
              final jumpedAsymptote = prevSy != null && (sy - prevSy).abs() > height * 1.1;
              if (firstPoint || jumpedAsymptote) {
                path.moveTo(sx, sy);
                firstPoint = false;
              } else {
                path.lineTo(sx, sy);
              }
              prevSy = sy;
            } else {
              firstPoint = true;
              prevSy = null;
            }
          } else {
            firstPoint = true;
            prevSy = null;
          }
        } catch (_) {
          firstPoint = true;
          prevSy = null;
        }
      }

      // Draw curve with glow
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, curvePaint);

      // 4. Hover / Tap Inspection Crosshair
      if (hoverOffset != null && inspectedX != null && inspectedY != null) {
        final ptX = toScreenX(inspectedX!);
        final ptY = toScreenY(inspectedY!);

        final crosshairPaint = Paint()
          ..color = const Color(0xFF9CA3AF).withValues(alpha: 0.5)
          ..strokeWidth = 1.0
          ..style = PaintingStyle.stroke;

        canvas.drawLine(Offset(ptX, 0), Offset(ptX, height), crosshairPaint);
        canvas.drawLine(Offset(0, ptY), Offset(width, ptY), crosshairPaint);

        // Glowing dot on function
        final dotPaint = Paint()..color = LuxuryTheme.goldPrimary;
        final dotGlow = Paint()..color = LuxuryTheme.goldPrimary.withValues(alpha: 0.4);

        canvas.drawCircle(Offset(ptX, ptY), 8, dotGlow);
        canvas.drawCircle(Offset(ptX, ptY), 4.5, dotPaint);
      }
    }
  }

  double _calculateGridStep(double range) {
    if (range <= 2) return 0.2;
    if (range <= 5) return 0.5;
    if (range <= 15) return 1.0;
    if (range <= 30) return 2.0;
    if (range <= 70) return 5.0;
    return 10.0;
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) {
    return oldDelegate.functionString != functionString ||
        oldDelegate.xMin != xMin ||
        oldDelegate.xMax != xMax ||
        oldDelegate.yMin != yMin ||
        oldDelegate.yMax != yMax ||
        oldDelegate.hoverOffset != hoverOffset ||
        oldDelegate.inspectedX != inspectedX ||
        oldDelegate.inspectedY != inspectedY;
  }
}
