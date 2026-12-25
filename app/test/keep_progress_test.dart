import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/data/db/app_database.dart';
import 'package:kk_app/data/db/seed_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 자료 번호가 올라 DB 를 다시 채워도 학습 기록이 남는다(사용자 결정 2026-12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late SharedPreferences prefs;
  final day = DateTime(2026, 12, 25, 9);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(db).seedIfNeeded();
  });
  tearDown(() => db.close());

  Future<void> bump() => prefs.setInt('kk_db_version', -1); // 저장된 번호가 앱 번호와 달라진 상태 = 업데이트
  Future<TurnRow> find(TurnRow t) => (db.select(db.turns)
        ..where((x) => x.level.equals(t.level) & x.episodeId.equals(t.episodeId!) & x.num.equals(t.num)))
      .getSingle();
  Future<List<TurnRow>> learnTwo() async {
    final all = await db.select(db.turns).get();
    final picked = [all[5], all.last];
    for (final t in picked) {
      await db.into(db.userProgress).insert(UserProgressCompanion.insert(
          turnId: Value(t.id), learned: const Value(true), favorite: const Value(true), lastReviewed: Value(day), reviewCount: const Value(4)));
    }
    return picked;
  }

  test('회화·동사·말하기 기록이 같은 문장에 그대로, 없어진 턴의 기록만 버림', () async {
    final picked = await learnTwo();
    final gone = await db.into(db.turns).insert(TurnsCompanion.insert(level: 'L1', episodeId: const Value('old_ep'), num: 1, speaker: 'A', es: 'x'));
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(turnId: Value(gone), learned: const Value(true)));
    final verb = (await db.select(db.verbs).get()).first.infinitive;
    await db.into(db.verbProgress).insert(VerbProgressCompanion.insert(infinitive: verb, known: const Value(true)));
    await prefs.setInt('kk_speak_best_${picked.first.id}', 3); // 옛 이름(턴 id)
    await prefs.setInt('kk_speak_best_$gone', 2);

    await bump();
    await SeedLoader(db).seedIfNeeded();

    final rows = {for (final p in await db.select(db.userProgress).get()) p.turnId: p};
    expect(rows.length, 2);
    for (final t in picked) {
      final now = await find(t);
      expect(now.id, isNot(t.id), reason: '턴 id 가 새로 매겨져야 이 시험이 뜻이 있다');
      expect(now.es, t.es);
      final p = rows[now.id]!;
      expect((p.learned, p.favorite, p.lastReviewed, p.reviewCount), (true, true, day, 4));
    }
    expect((await db.select(db.verbProgress).get()).single.infinitive, verb);
    expect(prefs.getInt(SeedLoader.speakKey(await find(picked.first))), 3);
    expect(prefs.getKeys().where((k) => RegExp(r'^kk_speak_best_\d+$').hasMatch(k)), isEmpty);

    // 한 번 더 올려도 그대로
    await bump();
    await SeedLoader(db).seedIfNeeded();
    expect((await db.select(db.userProgress).get()).length, 2);
    expect(prefs.getInt(SeedLoader.speakKey(await find(picked.first))), 3);
  });

  test('채우는 도중에 끊기면 통째로 되돌아가 기록이 남고, 다음에 켤 때 다시 채운다', () async {
    final picked = await learnTwo();
    final turns = await SeedLoader(db).turnCount(), words = await SeedLoader(db).wordCount();
    // 기록·턴을 지운 뒤 턴을 다시 넣는 자리에서 실패하게 한다
    await db.customStatement("CREATE TRIGGER boom BEFORE INSERT ON turns BEGIN SELECT RAISE(ABORT, 'boom'); END");
    await bump();
    await expectLater(SeedLoader(db).seedIfNeeded(), throwsA(anything));
    expect((await db.select(db.userProgress).get()).map((p) => p.turnId).toSet(), {for (final t in picked) t.id});
    expect(await SeedLoader(db).turnCount(), turns);
    expect(await SeedLoader(db).wordCount(), words);
    expect(prefs.getInt('kk_db_version'), -1);

    await db.customStatement('DROP TRIGGER boom');
    await SeedLoader(db).seedIfNeeded();
    expect((await db.select(db.userProgress).get()).length, 2);
    expect(prefs.getInt('kk_db_version'), await SeedLoader.bundledVersion());
  });
}
