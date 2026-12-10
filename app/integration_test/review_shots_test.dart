// 심사 준비 화면 찍기(2026-12-08 uk 공지 「앱 화면을 화면별로 찍어 uk 에 낸다」).
// 실행: python3 tools/pane_shots.py <아이폰 UDID> <출력폴더> integration_test/review_shots_test.dart
// 한국어 화면으로 ①~⑬, 영어 화면으로 ①④⑤⑥⑫ 를 다시 찍는다. 'SHOT:<이름>' 줄마다 호스트가 캡처한다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kk_app/screens/curriculum_screen.dart';
import 'package:kk_app/core/embed_env.dart';
import 'package:kk_app/data/purchase.dart';
import 'package:kk_app/embed.dart';
import 'package:kk_app/core/l10n.dart';
import 'package:kk_app/data/db/app_database.dart';
import 'package:kk_app/data/db/seed_loader.dart';
import 'package:kk_app/main.dart';
import 'package:kk_app/screens/affix_screens.dart';
import 'package:kk_app/screens/alphabet_screen.dart';
import 'package:kk_app/screens/dialogue_screen.dart';
import 'package:kk_app/screens/l0_course_screen.dart';
import 'package:kk_app/screens/login_screen.dart';
import 'package:kk_app/screens/paywall_screen.dart';
import 'package:kk_app/screens/sense_course_screen.dart';
import 'package:kk_app/screens/ui_lang_select_screen.dart';
import 'package:kk_app/screens/verb_screen.dart';
import 'package:kk_app/screens/word_flashcard_screen.dart';
import 'package:kk_app/screens/word_freq_screen.dart';
import 'package:kk_app/services/achievement_service.dart';
import 'package:kk_app/services/ko_reading.dart';
import 'package:kk_app/services/learner_prefs.dart';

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

  var n = 0;
  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 2000);
    n++;
    // ignore: avoid_print
    print('SHOT:${n.toString().padLeft(2, '0')}_${name}_${UiLang.code}');
    await wait(t, 2500);
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);

  Future<void> push(WidgetTester t, Widget w, String name) async {
    nav(t).push(MaterialPageRoute(builder: (_) => w));
    await wait(t, 2500);
    await shot(t, name);
  }

  Future<void> back(WidgetTester t) async {
    nav(t).popUntil((r) => r.isFirst);
    await wait(t, 1000);
  }

  Future<void> tab(WidgetTester t, String label) async {
    final f = find.descendant(of: find.byType(NavigationBar), matching: find.text(tr(label)));
    if (f.evaluate().isEmpty) return;
    await t.tap(f.first);
    await wait(t, 1500);
  }

  Future<void> dialogues(WidgetTester t) async {
    await push(t, const DialogueHomeScreen(), 'dialogue_list');
    await push(t, const DialogueListScreen(region: 'R1', island: 'survival'), 'dialogue_island');
    final tiles = find.byType(ListTile);
    if (tiles.evaluate().isNotEmpty) {
      await t.tap(tiles.first);
      await wait(t, 3000);
      await shot(t, 'dialogue_new_episode');
    }
    await back(t);
  }

  Future<void> locked(WidgetTester t) async {
    PaywallScreen.show(nav(t).context);
    await wait(t, 12000); // 스토어 확인 10초 제한이 끝난 상태(돌림표 없이)
    await shot(t, 'paywall');
    nav(t).pop();
    await wait(t, 800);
    await push(t, const DialogueListScreen(region: 'R2', island: 'life'), 'locked_list');
    final tiles = find.byType(ListTile);
    if (tiles.evaluate().isNotEmpty) {
      await t.tap(tiles.last);
      await wait(t, 3000);
      await shot(t, 'locked_tap');
    }
    await back(t);
  }

  testWidgets('review shots', timeout: const Timeout(Duration(minutes: 20)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    await UiLang.init();
    await UiLang.set('ko');
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    Purchase.configure(Embed.code, plans); // 앱처럼 상품 줄(가격 「—」)이 그려지게 — 기다리지 않음
    await t.pumpWidget(const GermanUniverseApp());
    await wait(t, 3000);

    // 한국어 화면
    await shot(t, 'home'); // ①
    for (final (label, name) in [('학습', 'tab_learn'), ('진행', 'tab_progress'), ('프로필', 'tab_profile')]) {
      await tab(t, label); // ② · ⑪ 프로필
      await shot(t, name);
    }
    await tab(t, '홈');
    await push(t, const L0CourseScreen(), 'l0_sentences'); // ③
    await back(t);
    await dialogues(t); // ④⑤
    await push(t, const WordFreqScreen(), 'word_list'); // ⑥
    await back(t);
    await push(t, const WordFlashcardScreen(), 'word_card');
    await back(t);
    await push(t, const AlphabetScreen(), 'alphabet'); // ⑦
    await back(t);
    await push(t, const SenseCourseScreen(), 'sense_course'); // ⑧
    await back(t);
    await push(t, const AffixDictionaryScreen(), 'only_affix'); // ⑩
    await back(t);
    await push(t, const VerbScreen(), 'only_verb');
    await back(t);
    await push(t, const UiLangSelectScreen(), 'ui_lang_select'); // ⑪
    await back(t);
    await locked(t); // ⑫
    await push(t, const LoginScreen(), 'login'); // ⑬
    await back(t);

    // 영어 화면
    await UiLang.set('en');
    await wait(t, 3000);
    await tab(t, '홈');
    await shot(t, 'home');
    await dialogues(t);
    await push(t, const WordFreqScreen(), 'word_list');
    await back(t);
    await push(t, const WordFlashcardScreen(), 'word_card');
    await back(t);
    await push(t, const CurriculumScreen(), 'curriculum');
    await back(t);
    // 영어 화면에서 한국어가 남는지(uk NOTICES 12-10 11:35): 언어감각 한 회차 · 접사 사전 · 동사 활용 · 글자 설명 시트
    await push(t, const SenseCourseScreen(), 'sense_course');
    final ses = find.descendant(of: find.byType(SenseCourseScreen), matching: find.byType(InkWell));
    if (ses.evaluate().isNotEmpty) {
      await t.tap(ses.first);
      await wait(t, 3000);
      await shot(t, 'sense_session');
    }
    await back(t);
    await push(t, const AffixDictionaryScreen(), 'only_affix');
    await back(t);
    await push(t, const VerbScreen(), 'only_verb');
    await back(t);
    await push(t, const AlphabetScreen(), 'alphabet');
    final let = find.text('Әә');
    if (let.evaluate().isNotEmpty) {
      await t.tap(let.first);
      await wait(t, 2000);
      await shot(t, 'letter_sheet');
    }
    await back(t);
    await locked(t);
    await push(t, const LoginScreen(), 'login');
    await back(t);
    await UiLang.set('ko');
  });
}
