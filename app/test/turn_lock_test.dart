import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/data/kk_affixes.dart';
import 'package:kk_app/services/learner_prefs.dart';
import 'package:kk_app/widgets/affix_sheet.dart';
import 'package:kk_app/data/account.dart';
import 'package:kk_app/data/db/app_database.dart';
import 'package:kk_app/data/db/seed_loader.dart';
import 'package:kk_app/main.dart';
import 'package:kk_app/screens/dialogue_screen.dart';
import 'package:kk_app/screens/sentence_flashcard_screen.dart';
import 'package:kk_app/screens/speaking_practice_screen.dart';
import 'package:kk_app/services/chunk_index_service.dart';
import 'package:kk_app/services/dialogue_service.dart';
import 'package:kk_app/services/turn_lines.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 잠긴 회화의 문장이 문장 카드·문장 말하기·청크 검색으로 새지 않는다(2026-12-29).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<TurnRow> turns;
  bool locked(TurnRow t) => dialogueLocked(t.episodeId!, t.level.replaceFirst('L', 'R'));

  setUpAll(() async {
    // 재생 플러그인 흉내 — 화면을 닫을 때 소리를 멈추느라 재생기가 생긴다(재생기마다 제 이름의 이벤트 통로를 쓴다)
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    void quiet(String c) => m.setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    quiet('xyz.luan/audioplayers.global');
    quiet('xyz.luan/audioplayers.global/events');
    m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (c) async {
      if (c.method == 'create') quiet('xyz.luan/audioplayers/events/${(c.arguments as Map)['playerId']}');
      return null;
    });
    SharedPreferences.setMockInitialValues({});
    appDb = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(appDb).seedIfNeeded();
    await loadLocks();
    turns = await appDb.select(appDb.turns).get();
  });
  tearDown(() => Account.entitlements.value = const []);
  tearDownAll(() => appDb.close());

  test('표에는 열린 편과 잠긴 편의 문장이 다 있다(L1 의 잠긴 편도)', () {
    expect(turns.where(locked), isNotEmpty);
    expect(turns.where((t) => !locked(t)), isNotEmpty);
    expect(turns.where((t) => t.level == 'L1' && locked(t)), isNotEmpty);
    expect(turns.where((t) => episodeOpen(t.level, t.episodeId) == locked(t)), isEmpty);
  });

  test('청크 검색: 이용권이 없으면 열린 편만, 있으면 전부', () async {
    final svc = ChunkIndexService.instance;
    await svc.ensureLoaded();
    int rows() => svc.all.where((s) => s.row != null).length;
    expect(rows(), turns.where((t) => !locked(t)).length);
    final openText = {for (final t in turns) if (!locked(t)) t.es};
    final secret = turns.where((t) => locked(t) && !openText.contains(t.es)).toList();
    expect(secret, isNotEmpty);
    bool found(TurnRow t) => [...svc.search(t.es.split(' ').first), ...svc.search(t.ko!)].any((h) => h.sentences.any((s) => s.tl == t.es));
    expect(secret.where(found), isEmpty);
    for (final w in svc.topWords(24)) {
      expect(svc.search(w), isNotEmpty, reason: w);
    }
    Account.entitlements.value = const ['kk'];
    expect(rows(), turns.length);
    expect(secret.where((t) => svc.search(t.ko!).any((h) => h.sentences.any((s) => s.tl == t.es))), isNotEmpty);
  });

  test('회화 첫 화면 카드: 마지막으로 연 편이 잠겼으면 열린 편으로, 이용권이 있으면 그 편', () {
    final all = DialogueService.instance.all;
    final shut = all.firstWhere((d) => dialogueLocked(d.id, d.region)), open = all.lastWhere((d) => !dialogueLocked(d.id, d.region));
    expect(cardDialogue(all, open.id)!.id, open.id);
    final c = cardDialogue(all, shut.id)!;
    expect(dialogueLocked(c.id, c.region), isFalse);
    Account.entitlements.value = const ['kk'];
    expect(cardDialogue(all, shut.id)!.id, shut.id);
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
  }

  testWidgets('문장 카드: 이용권이 없으면 열린 편의 문장 수만큼만', (t) async {
    await t.pumpWidget(const MaterialApp(home: SentenceFlashcardScreen()));
    await settle(t);
    final open = turns.where((x) => !locked(x)).length;
    expect(find.textContaining('$open'), findsWidgets);
    expect(find.textContaining('${turns.length}'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await settle(t);
  });

  testWidgets('문장 카드: 잠긴 편을 바로 열어도 비어 있다', (t) async {
    final x = turns.firstWhere(locked);
    await t.pumpWidget(MaterialApp(home: SentenceFlashcardScreen(level: x.level, episodeId: x.episodeId)));
    await settle(t);
    expect(find.text(x.es), findsNothing);
    expect(find.text(x.ko!), findsNothing);
    await t.pumpWidget(const SizedBox());
    await settle(t);
  });

  testWidgets('문장 말하기: 잠긴 편은 목록에 없다', (t) async {
    t.view.physicalSize = const Size(1200, 12000);
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: SpeakingPracticeScreen()));
    await settle(t);
    final open = {for (final x in turns) if (!locked(x)) x.episodeId}.length;
    expect(find.byType(ListTile), findsNWidgets(open));
    await t.pumpWidget(const SizedBox());
    await settle(t);
  });

  test('접사 예문: 이용권이 없으면 열린 편의 문장만, 있으면 전부', () async {
    final c = AffixCorpus.instance;
    await c.ensureLoaded();
    bool shut(AffixExample e) => e.dialogue != null && dialogueLocked(e.dialogue!.id, e.dialogue!.region);
    final open = c.all;
    expect(open, isNotEmpty);
    expect(open.where(shut), isEmpty);
    for (final a in kKkAffixes) {
      expect(c.examplesOf(a.id).where(shut), isEmpty, reason: a.id);
      expect(c.count(a.id), c.examplesOf(a.id).length);
    }
    Account.entitlements.value = const ['kk'];
    expect(c.all.length, greaterThan(open.length));
    Account.entitlements.value = const [];
    expect(c.all.length, open.length);
  });

  testWidgets('예문이 없는 접사는 설명만 보인다', (t) async {
    const none = Affix('zz', AffixKind.kase, '시험 접사', '-시험', ['시험'], {}, '설명 글');
    await t.runAsync(AffixCorpus.instance.ensureLoaded);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: AffixSheet(affix: none))));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('설명 글'), findsOneWidget);
    expect(find.textContaining('예문'), findsNothing);
    expect(find.textContaining('아직 앱 문장에는'), findsNothing);
  });

  test('찾기·카드의 글에 {name} 같은 자리가 남지 않고, 이름을 바꾸면 따라간다', () async {
    addTearDown(() => LearnerPrefs.name.value = '');
    Account.entitlements.value = const ['kk'];
    final svc = ChunkIndexService.instance;
    LearnerPrefs.name.value = 'Zorro';
    await svc.ensureLoaded();
    final rows = await appDb.select(appDb.turns).get();
    expect(rows.where((t) => t.es.contains('{name}')), isNotEmpty);
    for (final t in rows) {
      expect('${t.tlShown}${t.rdShown}${t.koShown}${t.noteShown}', isNot(contains('{')));
    }
    for (final s in svc.all) {
      expect('${s.tl}${s.rd}${s.koShown}', isNot(contains('{')));
    }
    expect(svc.search('Zorro'), isNotEmpty);
    LearnerPrefs.name.value = 'Minsu';
    await svc.ensureLoaded();
    expect(svc.search('Zorro'), isEmpty);
    expect(svc.search('Minsu'), isNotEmpty);
    for (final e in AffixCorpus.instance.all) {
      expect('${e.tlShown}${e.koShown}', isNot(contains('{')));
    }
  });
}
