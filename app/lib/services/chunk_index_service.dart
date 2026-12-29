import '../data/db/app_database.dart' show TurnRow;
import '../main.dart';
import '../screens/episode_screen.dart';
import '../screens/grammar_lesson_screen.dart';
import 'learner_prefs.dart';
import 'speak_match.dart';
import 'turn_lines.dart';
import '../core/l10n.dart';
import '../core/ui_lang.dart';

/// 검색 대상 문장 — 회화 턴 + 문법 예문.
class IndexedSentence {
  final String tl; // 대상어
  final String rd; // 한글 독음
  final String ko; // 뜻 — 번역을 찾는 열쇠라 `{name}` 자리가 그대로 있다. 보일 때는 [koShown]
  String get koShown => LearnerPrefs.fill(ko, ko: true);
  final String source; // '회화 · 제목' | '문법 · 강의'
  final String gender; // TTS 음성
  final TurnRow? row; // 회화 줄이면 DB 의 그 줄(문법 예문은 null)
  const IndexedSentence(this.tl, this.rd, this.ko, this.source, this.gender, {this.row});
}

/// 청크 = 단어 1개 또는 이어진 단어 2~3개. 검색어가 들어간 청크별로 문장을 모은다.
class ChunkHit {
  final String chunk;
  final List<IndexedSentence> sentences;
  const ChunkHit(this.chunk, this.sentences);
}

/// 전 문장 청크 역인덱스 (언어 중립 — 띄어쓰기 단위).
class ChunkIndexService {
  ChunkIndexService._();
  static final ChunkIndexService instance = ChunkIndexService._();

  final List<IndexedSentence> _all = [];
  final Map<String, Set<int>> _index = {}; // 정규화 청크 → 문장 번호
  final Map<String, Map<String, int>> _surface = {}; // 정규화 청크 → 원형 빈도
  Object? _loadedFor; // 모을 때의 학습자 이름·성별 — 바뀌면 문장 속 이름도 달라져 다시 모은다

  List<IndexedSentence> get all => [for (final s in _all) if (_open(s)) s];

  /// 잠긴 편의 문장은 찾기에 내지 않는다 — 이용권이 바뀔 수 있어 모을 때가 아니라 보일 때 본다(2026-12-29).
  static bool _open(IndexedSentence s) => s.row == null || episodeOpen(s.row!.level, s.row!.episodeId);

  Future<void> ensureLoaded() async {
    final at = (LearnerPrefs.name.value, LearnerPrefs.isFemale);
    if (_loadedFor == at) return;
    await EpisodeCatalog.instance.ensureLoaded();
    await loadLocks();
    final titles = {
      for (final m in EpisodeCatalog.instance.all) '${m.level}/${m.id}': m.title,
    };
    final turns = await appDb.select(appDb.turns).get();
    final lessons = await GrammarLesson.loadAll();
    _all.clear();
    _index.clear();
    _surface.clear();
    for (final t in turns) {
      _add(IndexedSentence(
        t.tlShown,
        t.rdShown,
        t.ko ?? '',
        trf('회화 · {0}', [tr(titles['${t.level}/${t.episodeId}'] ?? t.level)]),
        EpisodeCatalog.instance.speaker(t.level, t.speaker).gender,
        row: t,
      ));
    }
    for (final l in lessons) {
      for (final p in l.patterns) {
        for (final ex in (p['examples'] as List? ?? const []).whereType<Map>()) {
          final tl = '${ex['tl'] ?? ''}';
          if (tl.isEmpty) continue;
          _add(IndexedSentence(tl, '${ex['rd'] ?? ''}', '${ex['ko'] ?? ''}',
              trf('문법 · {0}', [tr(l.title)]), 'female'));
        }
      }
    }
    _loadedFor = at;
  }

  static final _wordRe = RegExp(r"[\p{L}\p{M}\p{N}'’-]+", unicode: true);

  void _add(IndexedSentence s) {
    final idx = _all.length;
    _all.add(s);
    final raw = _wordRe.allMatches(s.tl).map((m) => m.group(0)!).toList();
    for (var n = 1; n <= 3; n++) {
      for (var i = 0; i + n <= raw.length; i++) {
        final surface = raw.sublist(i, i + n).join(' ');
        final key = _norm(surface);
        if (key.isEmpty) continue;
        _index.putIfAbsent(key, () => {}).add(idx);
        final sf = _surface.putIfAbsent(key, () => {});
        sf[surface] = (sf[surface] ?? 0) + 1;
      }
    }
  }

  static String _norm(String s) => SpeakMatch.words(s).join(' ');

  static bool _hasHangul(String s) => RegExp(r'[가-힣]').hasMatch(s);

  String _display(String key) {
    final sf = _surface[key];
    if (sf == null || sf.isEmpty) return key;
    return (sf.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  /// 자주 나오는 단어 (검색 전 추천 칩).
  List<String> topWords(int n) {
    final open = [for (final s in _all) _open(s)];
    final singles = [
      for (final e in _index.entries)
        if (!e.key.contains(' ') && e.key.length > 1)
          if (e.value.where((i) => open[i]).length case final c when c > 0) (e.key, c),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final e in singles.take(n)) _display(e.$1)];
  }

  List<ChunkHit> search(String query) => [
        for (final h in _search(query))
          if (h.sentences.where(_open).toList() case final list when list.isNotEmpty) ChunkHit(h.chunk, list),
      ];

  List<ChunkHit> _search(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    // 한글 → 뜻·독음에서 찾는다.
    if (_hasHangul(q)) {
      final hits = [
        for (final s in _all)
          if (s.ko.contains(q) || s.rd.contains(q)) s,
      ];
      return hits.isEmpty ? const [] : [ChunkHit(q, hits)];
    }
    // 한국어가 아닌 화면 언어 — 화면에 보이는 뜻에서도 찾는다(uk 12-26). 대상어 청크 뒤에 붙인다.
    final byMeaning = meaningHits(_all, q);
    final nq = _norm(q);
    if (nq.isEmpty) return byMeaning;
    final keys = _index.keys.where((k) => k.contains(nq)).toList()
      ..sort((a, b) {
        final ea = a == nq ? 0 : (a.startsWith(nq) ? 1 : 2);
        final eb = b == nq ? 0 : (b.startsWith(nq) ? 1 : 2);
        if (ea != eb) return ea.compareTo(eb);
        final c = _index[b]!.length.compareTo(_index[a]!.length);
        return c != 0 ? c : a.length.compareTo(b.length);
      });
    return [
      for (final k in keys.where((k) => _index[k]!.any((i) => _open(_all[i]))).take(40))
        ChunkHit(_display(k), [for (final i in _index[k]!) _all[i]]),
      ...byMeaning,
    ];
  }

  /// 고른 화면 언어로 옮긴 뜻에 [query] 가 든 문장(한국어 화면은 위에서 한글로 찾으므로 비어 있다).
  static List<ChunkHit> meaningHits(List<IndexedSentence> all, String query) {
    if (UiLang.code == 'ko') return const [];
    final q = query.trim().toLowerCase();
    final hits = [for (final s in all) if (UiLang.tr(s.ko).toLowerCase().contains(q)) s];
    return hits.isEmpty ? const [] : [ChunkHit(query.trim(), hits)];
  }
}
