import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kk_app/core/theme.dart';
import 'package:kk_app/screens/about_screen.dart';
import 'package:kk_app/screens/alphabet_screen.dart';

void main() {
  aboutFits(320);
  aboutFits(744);
  for (final w in [300.0, 390.0, 744.0, 1024.0]) {
    testWidgets('Alphabet screen fits at $w', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(w, 900);
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const AlphabetScreen()));
      await t.pump();
      expect(find.text('Әә'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text('모음조화'));
      await t.pump();
      expect(find.text('Ұұ'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Theme builds', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: Text('hola')),
    ));
    expect(find.text('hola'), findsOneWidget);
  });

  test('conjColor maps groups', () {
    expect(conjColor('а'), AppColors.ar); // 카자흐어 현재형 이음 а·е·й(2026-11-22)
    expect(conjColor('й'), AppColors.ir);
    expect(conjColor('irregular'), AppColors.irregular);
    expect(conjColor(null), AppColors.neutral);
  });
}

void aboutFits(double width) => testWidgets('About screen fits at $width', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 900);
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const AboutScreen()));
      await t.pump();
      expect(find.text('L0'), findsOneWidget);
      expect(find.text('L0A'), findsNothing);
      expect(find.text('478-1500'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
