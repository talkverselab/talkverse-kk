// L0 동네 지도를 여러 화면 언어로 찍기(2026-12-13 외부 리뷰·지도 확인).
// 실행(Flutter 3.50): python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/map_shot_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kk_app/core/l10n.dart';
import 'package:kk_app/core/theme.dart';
import 'package:kk_app/screens/l0_course_screen.dart';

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

  testWidgets('map shots', timeout: const Timeout(Duration(minutes: 5)), (t) async {
    await UiLang.init();
    // 붙는 기호가 있는 글자는 위젯 시험에서 실제 너비로 못 재므로 컷으로 본다(l0_map_test 참고). 영어·결제창은 12-13 첫 컷.
    for (final code in const String.fromEnvironment('LANGS', defaultValue: 'my,km').split(',')) {
      await UiLang.set(code);
      await t.pumpWidget(MaterialApp(key: ValueKey(code), theme: AppTheme.light(), home: const L0CourseScreen()));
      await shot(t, 'l0_map');
    }
  });
}
