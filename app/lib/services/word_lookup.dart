import 'package:kk_app/services/script_sync.dart';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/db/app_database.dart';
import '../data/kk_affixes.dart';
import '../data/word_renames.dart';
import '../main.dart';
import 'dialogue_service.dart';

/// 문장 레마 ↔ 단어장(빈도 단어 1,500) 연결 — 사용자 지시 2026-11-04(일본어앱 `byLemmas` 와 같은 역할).
/// 턴의 `lemmas: [[표면형, 기본형]]` 으로 잇는다([lemmaKey]).
class LemmaHit {
  final String surface; // 문장 속 형태
  final String base; // 기본형(단어장에 있으면 그 표제어)
  final WordRow? word; // 단어장 항목(없으면 null = 회색 칩)
  const LemmaHit(this.surface, this.base, this.word);
}

/// 내용어가 아닌 품사 — 칩에서 뺀다.
const _skipPos = {'pron', 'conj', 'part', 'postp', 'interj', 'question particle', 'num'};

/// 문장 속 낱말의 단어장 표제어 — 원고의 기본형(`lemmas`)만 믿고, 없으면 글자가 똑같은 낱말만 잇는다.
/// 예전에는 끝 글자를 접사로 보고 떼어 짐작했는데 엉뚱한 뜻이 나왔다(мәнті 만티 → мән 의미, теңге 돈 → тең 같은, uk 12-26).
/// 기본형이 단어장에 없는 말은 원고에 `*теңге` 처럼 적혀 있어 아무것도 잇지 않는다.
/// 원고에 기본형을 붙이는 도구 = tools/lemmas.py, 빠진 줄은 test/lemmas_test.dart 가 잡는다.
String lemmaKey(String surface, Map<String, String> given) => currentWord((given[surface.toLowerCase()] ?? surface).toLowerCase());

Map<String, String> _givenOf(List<(String, String, String)> lemmas) => {for (final l in lemmas) l.$1.toLowerCase(): l.$2};

Future<Map<String, WordRow>> _rowsOf(Set<String> keys) async {
  if (keys.isEmpty) return const {};
  final rows = await (appDb.select(appDb.words)
        ..where((w) => w.word.lower().isIn(keys))
        ..orderBy([(w) => OrderingTerm.desc(w.rank)]))
      .get();
  return {for (final r in rows) r.word.toLowerCase(): r}; // 같은 표제어면 순위 높은 쪽이 남는다
}

Future<List<LemmaHit>> lemmasForTurn(DialogueTurn t) async {
  final given = _givenOf(t.lemmas);
  final surfaces = [for (final s in splitWords(t.tl.replaceAll(RegExp(r'\{[a-z_]+\}'), ''))) if (s.length >= 2) s];
  final rows = await _rowsOf({for (final s in surfaces) lemmaKey(s, given)});
  final seen = <String>{};
  final out = <LemmaHit>[];
  for (final s in surfaces) {
    final key = lemmaKey(s, given);
    final hit = rows[key];
    if (hit != null && _skipPos.contains(hit.pos)) continue;
    if (!seen.add(hit?.word ?? key)) continue;
    out.add(LemmaHit(s, hit?.word ?? key, hit));
  }
  return out;
}

/// 문장의 낱말 → 단어장 항목(기능어 포함) — 회화 문장 탭(`SelectableKkText`)용.
Future<Map<String, WordRow>> wordsInText(String text, {List<(String, String, String)> lemmas = const []}) async {
  final given = _givenOf(lemmas);
  final surfaces = [for (final s in splitWords(text)) if (s.length >= 2) s];
  final rows = await _rowsOf({for (final s in surfaces) lemmaKey(s, given)});
  return {for (final s in surfaces) if (rows[lemmaKey(s, given)] case final r?) s: r};
}

/// 회화 단어 — 회화 레마 중 절벽 목록 밖이면서 주제 단어장에 뜻이 있는 것(등장 횟수순). DB 는 합치지 않고 화면에서만 붙인다.
class ConvWord {
  final String word, reading, ko;
  final int n;
  const ConvWord(this.word, this.reading, this.ko, this.n);
}

Future<List<ConvWord>> convExtraWords() async {
  final j = json.decode(await ScriptSync.instance.load('vocab/travel_words.json')) as Map<String, dynamic>;
  final vocab = <String, Map<String, dynamic>>{};
  for (final t in (j['themes'] as List).cast<Map<String, dynamic>>()) {
    for (final s in (t['sections'] as List).cast<Map<String, dynamic>>()) {
      for (final w in (s['words'] as List).cast<Map<String, dynamic>>()) {
        vocab['${w['tx']}'.toLowerCase()] = w;
      }
    }
  }
  await DialogueService.instance.ensureLoaded();
  final counts = <String, int>{};
  for (final d in DialogueService.instance.all) {
    for (final t in d.turns) {
      final text = t.tl.replaceAll(RegExp(r'\{[a-z_]+\}'), '');
      final known = await wordsInText(text, lemmas: t.lemmas);
      final given = _givenOf(t.lemmas);
      for (final s in splitWords(text)) {
        if (known.containsKey(s)) continue;
        final base = lemmaKey(s, given);
        if (vocab.containsKey(base)) counts[base] = (counts[base] ?? 0) + 1;
      }
    }
  }
  final keys = counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  return [for (final k in keys) ConvWord('${vocab[k]!['tx']}', '${vocab[k]!['rd'] ?? ''}', '${vocab[k]!['ko'] ?? ''}', counts[k]!)];
}
