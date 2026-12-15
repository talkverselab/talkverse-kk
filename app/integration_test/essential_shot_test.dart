// 토크버스 필수 회화(uk 12-14) — 회화 첫 화면 맨 위 줄 「★ 필수」와 필수 편 목록을 찍는다.
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/essential_shot_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kk_app/core/l10n.dart';
import 'package:kk_app/core/theme.dart';
import 'package:kk_app/screens/dialogue_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 2500);
    // ignore: avoid_print
    print('SHOT:${name}_${UiLang.code}');
    await wait(t, 2500);
  }

  testWidgets('essential shots', timeout: const Timeout(Duration(minutes: 5)), (t) async {
    await UiLang.init();
    await UiLang.set('ko');
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const DialogueHomeScreen()));
    await wait(t, 4000);
    expect(find.byKey(const ValueKey('dialogue-essential-row')), findsOneWidget);
    await shot(t, 'dialogue_home');
    await t.tap(find.byKey(const ValueKey('dialogue-essential-row')));
    await shot(t, 'essential_list');
  });
}
