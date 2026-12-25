import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/ui_lang.dart';
import 'package:kk_app/main.dart';
import 'package:kk_app/screens/sync_screen.dart';
import 'package:kk_app/screens/ui_lang_select_screen.dart';
import 'package:kk_app/services/dialogue_service.dart';
import 'package:kk_app/services/learner_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('여자 학습자판 연애 회화 14편 — 상대가 남자 이름·남자 목소리, 이름표에 키릴 글자 없음', () {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => LearnerPrefs.gender.value = 'male');
    var n = 0;
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => RegExp(r'/R\d/.*\.json$').hasMatch(f.path))) {
      final d = Dialogue.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      LearnerPrefs.gender.value = 'male';
      final m = d.speakerName('B');
      LearnerPrefs.gender.value = 'female';
      if (d.speakersF.isEmpty) {
        expect(d.speakerName('B'), m);
        continue;
      }
      n++;
      expect(d.genders['B'], 'female');
      expect(d.speakerName('B'), isNot(m));
      expect(d.voiceGender('B'), 'male');
      expect(RegExp(r'[\u0400-\u04FF]').hasMatch(d.speakerLabel('B')), isFalse, reason: d.id);
      expect(d.turns.any((t) => t.tl.contains(m)), isFalse, reason: '${d.id} 대사에 여자 이름이 남음');
    }
    expect(n, 14);
  });

  testWidgets('첫 실행 — 내려받기 → 화면 언어(언어를 안 골랐어도 내려받기가 먼저)', (t) async {
    UiLang.chosen = false;
    SyncScreen.passed = false;
    await t.pumpWidget(const GermanUniverseApp(syncFirst: true));
    expect(find.byType(SyncScreen), findsOneWidget);
    expect(find.byType(UiLangSelectScreen), findsNothing);
    // 시험에는 그림 목록이 없으니 「앱 열기」가 나온다(목록이 있을 때의 「나중에」는 sync_consent_test)
    for (var i = 0; i < 30 && find.byType(OutlinedButton).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    await t.tap(find.byType(OutlinedButton));
    await t.pumpAndSettle();
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
