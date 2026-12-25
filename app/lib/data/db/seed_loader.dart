import '../../core/embed_env.dart';
import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../word_renames.dart';
import 'app_database.dart';

class SeedLoader {
  /// 번들 `assets/data/version.json` 의 `db`(업데이트 번호)와 저장된 번호가 다르면 DB 를 전부 다시 채운다(사용자 지시 2026-11-04, 일본어앱과 같음).
  /// 옛 키(`db_seeded_v2`)는 더 쓰지 않는다 — 데이터를 바꾸면 version.json 의 번호만 올린다.
  static final _kDbVersion = pk('db_version');

  final AppDatabase db;
  SeedLoader(this.db);

  Future<void> seedIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    await _moveSpeakKeys(prefs); // 턴을 다시 넣기 전에(옛 턴 id 를 알 때) 옮긴다
    final bundled = await bundledVersion();
    if (prefs.getInt(_kDbVersion) == bundled) return;
    // 한 트랜잭션 — 채우는 도중에 앱이 꺼지면 통째로 되돌아가 학습 기록이 남는다(다음에 켤 때 다시 채운다).
    await db.transaction(() async {
      await db.delete(db.words).go();
      await db.delete(db.verbs).go();
      await _seedWords();
      await _seedVerbs();
      // 동사 기록은 원형 글자로 적혀 있다 — 철자를 고친 동사는 새 글자로 잇는다.
      for (final MapEntry(key: from, value: to) in kWordRespelled.entries) {
        await db.customUpdate('UPDATE OR IGNORE verb_progress SET infinitive = ? WHERE infinitive = ?',
            variables: [Variable(to), Variable(from)], updates: {db.verbProgress});
      }
      await _seedTurns();
    });
    await prefs.setInt(_kDbVersion, bundled);
  }

  /// 테스트용 — 단어만 넣는다.
  Future<void> seedWordsOnly() => _seedWords();

  static Future<int> bundledVersion() async {
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/version.json'))) as Map<String, dynamic>;
      return (j['db'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }

  static String? _s(dynamic v) {
    final t = '$v'.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _seedWords() async {
    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath('assets/data/freq/kk_words.csv'));
    } catch (_) {
      return;
    }
    final rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false).convert(raw.replaceAll('\r', ''));
    final batch = <Insertable<WordRow>>[];
    // 카자흐어 단어장 1,500(그림 목록과 같은 것): rank,word,reading,ko,en,pos,level,picturable
    // 칸 대응: region = 절벽 레벨(R1~R5), cefr = 한글 독음(화면에 보조로)
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < 7) continue;
      batch.add(WordsCompanion.insert(
        rank: Value(int.tryParse('${row[0]}') ?? 0),
        word: '${row[1]}'.trim(),
        pos: Value(_s(row[5])),
        meaningKo: Value(_s(row[3])),
        region: Value(_s(row[6])),
        cefr: Value(_s(row[2])),
      ));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.words, batch));
  }

  Future<void> _seedVerbs() async {
    final Map<String, dynamic> data;
    try {
      final raw = await rootBundle.loadString(assetPath('assets/data/grammar/verbs_core.json'));
      data = json.decode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final verbs = (data['verbs'] as List?) ?? [];
    final batch = <Insertable<VerbRow>>[];
    for (final v in verbs.whereType<Map>()) {
      batch.add(VerbsCompanion.insert(
        infinitive: v['inf'] as String,
        group: v['group'] as String,
        meaningKo: Value(v['ko'] as String?),
        rank: Value(v['rank'] as int?),
        presentJson: Value(v['present'] != null ? json.encode(v['present']) : null),
        preteriteJson: Value(v['preterite'] != null ? json.encode(v['preterite']) : null),
      ));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.verbs, batch));
  }

  /// L1~L3 전체 턴 시딩. 'episodes' 또는 'dialogues' 키 사용.
  Future<void> _seedTurns() async {
    final batch = <Insertable<TurnRow>>[];
    for (final level in ['L1', 'L2', 'L3']) {
      final Map<String, dynamic> data;
      try {
        final raw = await rootBundle.loadString(assetPath('assets/data/dialogues/$level.json'));
        data = json.decode(raw) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final variety = (data['variety'] as String?) ?? 'es_ES';
      final units = (data['episodes'] as List?) ?? (data['dialogues'] as List?) ?? [];
      for (final ep in units) {
        final epMap = ep as Map<String, dynamic>;
        final epId = epMap['id'] as String?;
        final turns = (epMap['turns'] as List?) ?? [];
        for (final t in turns) {
          final m = t as Map<String, dynamic>;
          batch.add(TurnsCompanion.insert(
            level: level,
            variety: Value(variety),
            episodeId: Value(epId),
            num: m['num'] as int,
            speaker: m['speaker'] as String,
            es: m['es'] as String,
            rd: Value(m['rd'] as String?),
            ko: Value(m['ko'] as String?),
            note: Value(m['note'] as String?),
            tagsJson: Value(m['tags'] != null ? json.encode(m['tags']) : null),
          ));
        }
      }
    }
    if (batch.isNotEmpty) {
      // 재시딩: turnId 가 새로 발급되므로 학습 기록은 (단계·편·턴 번호)로 빼 두었다가 새 turnId 에 되붙인다(사용자 결정 2026-12-26).
      final saved = await _snapshotProgress();
      await db.delete(db.userProgress).go();
      await db.delete(db.turns).go();
      await db.batch((b) => b.insertAll(db.turns, batch));
      await _restoreProgress(saved);
    }
  }

  static String _turnKey(TurnRow t) => '${t.level}/${t.episodeId}/${t.num}';

  Future<Map<String, UserProgressRow>> _snapshotProgress() async {
    final keys = {for (final t in await db.select(db.turns).get()) t.id: _turnKey(t)};
    return {
      for (final p in await db.select(db.userProgress).get())
        if (keys[p.turnId] != null) keys[p.turnId]!: p,
    };
  }

  Future<void> _restoreProgress(Map<String, UserProgressRow> saved) async {
    if (saved.isEmpty) return;
    final rows = [
      for (final t in await db.select(db.turns).get())
        if (saved[_turnKey(t)] case final p?) p.copyWith(turnId: t.id), // 없어진 턴의 기록은 버린다
    ];
    await db.batch((b) => b.insertAll(db.userProgress, rows));
  }

  /// 말하기 연습에서 통과한 단계의 저장 이름 — 턴 id 는 자료를 다시 채우면 바뀌므로 (단계·편·턴 번호)로 적는다.
  static String speakKey(TurnRow t) => pk('speak_best_${_turnKey(t)}');

  /// 2026-12-26 전에 턴 id 로 적힌 말하기 기록을 새 이름으로 옮긴다. 옮길 것이 없으면 아무 일도 안 한다.
  Future<void> _moveSpeakKeys(SharedPreferences prefs) async {
    final prefix = pk('speak_best_');
    final old = {
      for (final k in prefs.getKeys())
        if (k.startsWith(prefix)) k: int.tryParse(k.substring(prefix.length)),
    }..removeWhere((_, id) => id == null);
    if (old.isEmpty) return;
    final byId = {for (final t in await db.select(db.turns).get()) t.id: t};
    if (byId.isEmpty) return;
    for (final MapEntry(key: k, value: id) in old.entries) {
      final t = byId[id];
      if (t != null) {
        final v = prefs.getInt(k) ?? 0, nk = speakKey(t);
        if (v > (prefs.getInt(nk) ?? 0)) await prefs.setInt(nk, v);
      }
      await prefs.remove(k); // 이미 없어진 턴의 기록은 붙일 곳이 없다
    }
  }

  Future<int> turnCount() => db.turns.count().getSingle();
  Future<int> verbCount() => db.verbs.count().getSingle();
  Future<int> wordCount() => db.words.count().getSingle();
}
