import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test/main.dart';
import 'package:test/theme/luxury_theme.dart';

Future<void> _switchToTab(WidgetTester tester, String name) async {
  final tabFinder = find.text(name);
  await tester.ensureVisible(tabFinder);
  await tester.tap(tabFinder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
}

void main() {
  testWidgets('All 8 calculator tabs render without overflow on phone screen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    LuxuryTheme.isDarkNotifier.value = true;
    await tester.pumpWidget(const AetherCalcApp());

    final tabNames = [
      'Scientific',
      'Graphing',
      'Programmer',
      'Matrix',
      'Equations',
      'Unit Converter',
      'Financial',
      'Statistics',
    ];

    for (final name in tabNames) {
      await _switchToTab(tester, name);
      expect(tester.takeException(), isNull, reason: 'Exception/overflow in tab $name');
    }
  });

  testWidgets('Scientific calculator evaluates log and constants properly', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AetherCalcApp());

    await tester.tap(find.text('log'));
    await tester.tap(find.text('1'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text(')'));
    await tester.pump();

    await tester.tap(find.text('='));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Matrix screen refreshes cell values when toggling 2x2 and 3x3', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AetherCalcApp());
    await _switchToTab(tester, 'Matrix');

    // In 2x2 mode, Matrix A has 4, 7, 2, 6
    expect(find.widgetWithText(TextFormField, '7'), findsOneWidget);

    await tester.tap(find.text('3×3'));
    await tester.pump();

    // In 3x3 mode, Matrix A is reset to 1,2,3 / 0,1,4 / 5,6,0 (no '7' in Matrix A)
    expect(find.widgetWithText(TextFormField, '7'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Solver screen handles cubic a=0 and refreshes fields across tabs', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AetherCalcApp());
    await _switchToTab(tester, 'Equations');

    // Quadratic defaults: a=1, b=-5, c=6
    expect(find.widgetWithText(TextFormField, '-5'), findsOneWidget);

    // Switch to Cubic
    await tester.tap(find.text('CUBIC (3°)'));
    await tester.pump();

    // Cubic defaults: a=1, b=-6, c=11, d=-6
    expect(find.widgetWithText(TextFormField, '11'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '-5'), findsNothing);

    // Set cubic a = 0 -> should compute degenerate cubic (quadratic) result inside Cubic tab
    final aField = find.byKey(const ValueKey('solver_3_a'));
    await tester.enterText(aField, '0');
    await tester.pump();

    expect(find.textContaining('Degenerate Cubic (a = 0)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Graphing screen plots exp preset and flags invalid syntax', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AetherCalcApp());
    await _switchToTab(tester, 'Graphing');

    await tester.ensureVisible(find.text('exp(-0.2*x^2) * 3'));
    await tester.tap(find.text('exp(-0.2*x^2) * 3'));
    await tester.pump();
    expect(find.text('Invalid expression syntax'), findsNothing);

    await tester.enterText(find.byType(TextField), 'sin((');
    await tester.pump();
    expect(find.text('Invalid expression syntax'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
