import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/embed_env.dart';
import '../data/entitlement.dart';
import 'dialogue_service.dart';

/// 토크버스 커리큘럼 — 전 언어 공통 기준(`~/talkverse/CURRICULUM_SPEC.md`, 2026-11-22).
///
/// 회화 레벨(R0~R4)에서 학습자가 다이얼로그 3·5·10편을 골라 코스로 묶고 → 편마다 듣기·확인 문제 → 코스 시험 80% 이상이면 통과.
/// 틀린 문제·연습한 줄은 간격 반복(1일 → 3일 → 7일) 복습 대기열에. 하루 목표(새 편 1·2·3 + 복습)와 연속 일수.
/// 저장 = 기기(`curriculum_v1`, 키 이름은 전 언어 같게 — Prefs 가 언어 접두를 붙인다). 서버 동기화는 나중에 uk 가 붙인다.

/// 간격 반복 간격(일). 맞히면 다음 간격, 틀리면 처음(1일)으로. 마지막(7일)을 맞히면 대기열에서 졸업.
const kReviewSteps = [1, 3, 7];

/// 통과 기준(%) — 사용자 원문 「80% 이상이 넘으면 코스가 넘어가고」.
const kPassPercent = 80;

/// 점수 = 정답 수 / 문제 수, 소수점 버림.
int scorePercent(int correct, int total) => total <= 0 ? 0 : (correct * 100) ~/ total;
bool isPass(int correct, int total) => scorePercent(correct, total) >= kPassPercent;

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}
String addDays(String day, int n) {
  final d = parseYmd(day);
  return ymd(DateTime(d.year, d.month, d.day + n));
}

/// 복습 한 줄. lineId = `<편id>#<턴번호>`.
class ReviewItem {
  final String lineId;
  String due; // yyyy-MM-dd
  int step; // kReviewSteps 의 몇 번째 간격까지 왔나
  ReviewItem(this.lineId, this.due, this.step);
  factory ReviewItem.fromJson(Map j) => ReviewItem('${j['lineId']}', '${j['due']}', (j['step'] as num?)?.toInt() ?? 0);
  Map<String, dynamic> toJson() => {'lineId': lineId, 'due': due, 'step': step};
  String get dialogueId => lineId.split('#').first;
  int get turn => int.tryParse(lineId.split('#').last) ?? 0;
}

class Course {
  final String id;
  final List<String> dialogueIds;
  final List<String> practiced;
  final List<int> examScores;
  String? passedAt;
  Course(this.id, this.dialogueIds, {List<String>? practiced, List<int>? examScores, this.passedAt})
      : practiced = practiced ?? [],
        examScores = examScores ?? [];
  factory Course.fromJson(Map j) => Course(
        '${j['id']}',
        [for (final x in (j['dialogueIds'] as List? ?? const [])) '$x'],
        practiced: [for (final x in (j['practiced'] as List? ?? const [])) '$x'],
        examScores: [for (final x in (j['examScores'] as List? ?? const [])) (x as num).toInt()],
        passedAt: j['passedAt'] as String?,
      );
  Map<String, dynamic> toJson() => {'id': id, 'dialogueIds': dialogueIds, 'practiced': practiced, 'examScores': examScores, 'passedAt': passedAt};
  bool get allPracticed => dialogueIds.every(practiced.contains);
  bool get passed => passedAt != null;
}

/// `curriculum_v1` 한 벌. 기준 형식 + `today`(오늘 한 양 — 홈 카드 진행 막대용, 기준 문서에 없는 칸이라 uk 에 알림).
class CurriculumState {
  String? level;
  int dailyGoal; // 하루 목표 단계: 1 가볍게 · 2 보통 · 3 집중
  /// §12 덧붙임 — 단계 JSON 의 pass·daily(저장하지 않음, CurriculumService 가 단계에 맞춰 채움).
  int passPercent = kPassPercent;
  Map<int, int> dailyCounts = const {1: 1, 2: 2, 3: 3};
  int get dailyNew => dailyCounts[dailyGoal] ?? dailyGoal;
  Course? course;
  final List<String> passedDialogues;
  final List<ReviewItem> review;
  int streakCount;
  String? streakLastDay;
  String? todayDay;
  int todayNew, todayReview;

  CurriculumState({
    this.level,
    this.dailyGoal = 2,
    this.course,
    List<String>? passedDialogues,
    List<ReviewItem>? review,
    this.streakCount = 0,
    this.streakLastDay,
    this.todayDay,
    this.todayNew = 0,
    this.todayReview = 0,
  })  : passedDialogues = passedDialogues ?? [],
        review = review ?? [];

  factory CurriculumState.fromJson(Map j) {
    final st = (j['streak'] as Map?) ?? const {};
    final td = (j['today'] as Map?) ?? const {};
    return CurriculumState(
      level: j['level'] as String?,
      dailyGoal: (j['dailyGoal'] as num?)?.toInt() ?? 2,
      course: j['course'] is Map ? Course.fromJson(j['course'] as Map) : null,
      passedDialogues: [for (final x in (j['passedDialogues'] as List? ?? const [])) '$x'],
      review: [for (final x in (j['review'] as List? ?? const [])) if (x is Map) ReviewItem.fromJson(x)],
      streakCount: (st['count'] as num?)?.toInt() ?? 0,
      streakLastDay: st['lastDay'] as String?,
      todayDay: td['day'] as String?,
      todayNew: (td['new'] as num?)?.toInt() ?? 0,
      todayReview: (td['review'] as num?)?.toInt() ?? 0,
    );
  }
  Map<String, dynamic> toJson() => {
        'level': level,
        'dailyGoal': dailyGoal,
        'course': course?.toJson(),
        'passedDialogues': passedDialogues,
        'review': [for (final r in review) r.toJson()],
        'streak': {'count': streakCount, 'lastDay': streakLastDay},
        'today': {'day': todayDay, 'new': todayNew, 'review': todayReview},
      };

  void _rollDay(String today) {
    if (todayDay == today) return;
    todayDay = today;
    todayNew = 0;
    todayReview = 0;
  }

  /// 오늘 복습할 줄(기한이 오늘이거나 지난 것).
  List<ReviewItem> dueReview(String today) => review.where((r) => r.due.compareTo(today) <= 0).toList();

  /// 오늘 남은 새 편 수.
  int newLeft(String today) => max(0, dailyNew - (todayDay == today ? todayNew : 0));

  /// 오늘 분량을 다 했나(복습 0 + 새 편 목표 채움).
  bool dayDone(String today) => dueReview(today).isEmpty && newLeft(today) == 0;

  /// 줄을 대기열에 넣는다(이미 있으면 그대로). 내일부터.
  void enqueue(String lineId, String today) {
    if (review.any((r) => r.lineId == lineId)) return;
    review.add(ReviewItem(lineId, addDays(today, kReviewSteps[0]), 0));
  }

  /// 복습·연습 문제 한 개의 결과. 맞히면 다음 간격(마지막을 맞히면 졸업), 틀리면 1일 뒤 처음 간격으로.
  void grade(String lineId, bool correct, String today, {bool countReview = true}) {
    _rollDay(today);
    final i = review.indexWhere((r) => r.lineId == lineId);
    if (countReview && i >= 0 && review[i].due.compareTo(today) <= 0) todayReview++;
    if (!correct) {
      if (i >= 0) {
        review[i]
          ..step = 0
          ..due = addDays(today, kReviewSteps[0]);
      } else {
        review.add(ReviewItem(lineId, addDays(today, kReviewSteps[0]), 0));
      }
      _touchStreak(today);
      return;
    }
    if (i < 0) return _touchStreak(today);
    final next = review[i].step + 1;
    if (next >= kReviewSteps.length) {
      review.removeAt(i);
    } else {
      review[i]
        ..step = next
        ..due = addDays(today, kReviewSteps[next]);
    }
    _touchStreak(today);
  }

  /// 편 연습을 마침 — 코스의 연습 표시 + 오늘 새 편 +1 + 그 편 줄을 대기열에.
  void markPracticed(String dialogueId, Iterable<int> turns, String today) {
    _rollDay(today);
    final c = course;
    if (c != null && c.dialogueIds.contains(dialogueId) && !c.practiced.contains(dialogueId)) {
      c.practiced.add(dialogueId);
      todayNew++;
    }
    for (final t in turns) {
      enqueue('$dialogueId#$t', today);
    }
    _touchStreak(today);
  }

  /// 코스 시험 결과. 통과면 코스 완료·통과 편 기록, 아니면 틀린 편의 연습 표시를 지워 다시 연습하게.
  bool recordExam(int correct, int total, Set<String> wrongDialogues, String today) {
    final c = course;
    if (c == null) return false;
    final s = scorePercent(correct, total);
    c.examScores.add(s);
    if (s >= passPercent) {
      c.passedAt = today;
      for (final id in c.dialogueIds) {
        if (!passedDialogues.contains(id)) passedDialogues.add(id);
      }
      return true;
    }
    c.practiced.removeWhere(wrongDialogues.contains);
    return false;
  }

  /// 오늘 분량을 처음 다 했을 때 연속 일수를 올린다(어제도 했으면 +1, 아니면 1).
  void _touchStreak(String today) {
    if (!dayDone(today) || streakLastDay == today) return;
    streakCount = streakLastDay == addDays(today, -1) ? streakCount + 1 : 1;
    streakLastDay = today;
  }

  /// 화면에 보일 연속 일수(어제·오늘 끊기지 않았을 때만).
  int streakShown(String today) => streakLastDay == today || streakLastDay == addDays(today, -1) ? streakCount : 0;
}

/// 확인 문제 한 개.
class CurQuestion {
  final String dialogueId;
  final int turn;
  final String kind; // meaning · blank
  final String prompt; // 보여 줄 줄(빈칸이면 ＿＿ 가 들어간 글)
  final String hint; // 아래 작은 글(뜻 고르기 = 없음, 빈칸 = 우리말 뜻)
  final List<String> choices;
  final int answer;
  const CurQuestion(this.dialogueId, this.turn, this.kind, this.prompt, this.hint, this.choices, this.answer);
  String get lineId => '$dialogueId#$turn';
}

/// 빈칸 낱말 후보(카자흐어앱) — 데이터의 lemmas 표면형, 없으면 대사를 낱말로 잘라 세 글자 이상만(구두점·이름 자리 제외).
List<String> curWords(DialogueTurn t) {
  if (t.lemmas.isNotEmpty) return [for (final l in t.lemmas) l.$1];
  return [for (final m in RegExp(r'[\p{L}]+', unicode: true).allMatches(t.tl.replaceAll(RegExp(r'\{[a-z_]+\}'), ''))) if (m[0]!.length >= 3) m[0]!];
}

/// 편의 줄로 문제를 만든다 — 뜻 고르기(4지선다)와 빈칸 낱말 고르기를 번갈아. 줄 수만큼, 최대 [limit].
/// [pool] = 오답 보기를 뽑을 다른 편들(같은 레벨). 같은 [seed] 면 같은 문제.
List<CurQuestion> buildQuestions(Dialogue d, {required int limit, List<Dialogue> pool = const [], int seed = 0, Set<int>? onlyTurns}) {
  final rnd = Random(seed ^ d.id.hashCode);
  final turns = d.turns.where((t) => t.tl.trim().isNotEmpty && t.ko.trim().isNotEmpty && (onlyTurns == null || onlyTurns.contains(t.num))).toList()..shuffle(rnd);
  final kos = <String>{for (final t in d.turns) t.ko.trim(), for (final p in pool) for (final t in p.turns) t.ko.trim()}..removeWhere((s) => s.isEmpty);
  final words = <String>{for (final t in d.turns) ...curWords(t), for (final p in pool) for (final t in p.turns) ...curWords(t)}
    ..removeWhere((s) => s.trim().isEmpty);
  final out = <CurQuestion>[];
  for (final t in turns) {
    if (out.length >= limit) break;
    final ja = t.tl.replaceAll(RegExp(r'\{[a-z_]+\}'), '○○');
    final lem = curWords(t).where((w) => w.length >= 2 && ja.contains(w)).toList();
    if (out.length.isOdd && lem.isNotEmpty && words.length >= 4) {
      final l = lem[rnd.nextInt(lem.length)];
      final wrong = (words.toList()..remove(l)..shuffle(rnd)).take(3).toList();
      final ch = [l, ...wrong]..shuffle(rnd);
      out.add(CurQuestion(d.id, t.num, 'blank', ja.replaceFirst(l, '＿＿'), t.ko, ch, ch.indexOf(l)));
      continue;
    }
    final right = t.ko.trim();
    final wrong = (kos.toList()..remove(right)..shuffle(rnd)).take(3).toList();
    if (wrong.length < 3) continue;
    final ch = [right, ...wrong]..shuffle(rnd);
    out.add(CurQuestion(d.id, t.num, 'meaning', ja, '', ch, ch.indexOf(right)));
  }
  return out;
}

/// 코스 시험 문제 수: 편당 최소 3, 전체 최대 30.
int examPerDialogue(int dialogues) => dialogues <= 0 ? 0 : max(3, min(10, 30 ~/ dialogues));

/// 추천으로 채우기: 아직 통과·선택 안 한 편에서 주제가 겹치지 않게 돌아가며.
List<String> recommend(List<Dialogue> levelList, Set<String> passed, Set<String> picked, int count) {
  final left = levelList.where((d) => !passed.contains(d.id) && !picked.contains(d.id)).toList();
  final byIsland = <String, List<Dialogue>>{};
  for (final d in left) {
    byIsland.putIfAbsent(d.island, () => []).add(d);
  }
  final usedIslands = <String>{
    for (final id in picked)
      for (final d in levelList)
        if (d.id == id) d.island
  };
  final out = <String>[];
  var round = 0;
  while (out.length + picked.length < count && byIsland.values.any((l) => l.length > round)) {
    for (final isl in [...byIsland.keys.where((k) => !usedIslands.contains(k)), ...byIsland.keys.where(usedIslands.contains)]) {
      if (out.length + picked.length >= count) break;
      final l = byIsland[isl]!;
      if (l.length > round) out.add(l[round].id);
    }
    round++;
  }
  return out;
}

class CurriculumService {
  CurriculumService._();
  static final CurriculumService instance = CurriculumService._();
  static const key = 'curriculum_v1';

  CurriculumState state = CurriculumState();
  bool _loaded = false;
  final ValueNotifier<int> changed = ValueNotifier(0);

  /// 테스트에서 날짜를 고정할 때.
  @visibleForTesting
  DateTime Function() now = DateTime.now;
  String get today => ymd(now());

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    await DialogueService.instance.ensureLoaded();
    final raw = (await SharedPreferences.getInstance()).getString(pk(key));
    if (raw != null) {
      try {
        state = CurriculumState.fromJson(json.decode(raw) as Map);
      } catch (_) {}
    }
    await _loadStages();
    // 옛 진도(회화 레벨 R*)는 단계 번호로 바꿔 읽는다(§12).
    if (state.level != null && state.level!.startsWith('R')) state.level = stageOfRegion(state.level!);
    if (state.level != null && !levels.contains(state.level)) state.level = null;
    applyStage();
    _loaded = true;
  }

  Future<void> save() async {
    applyStage();
    await (await SharedPreferences.getInstance()).setString(pk(key), json.encode(state.toJson()));
    changed.value++;
  }

  // ── 단계(§12, 2026-11-23 사용자 「커리큘럼 내용도 DB 에서 · 5단계」) ──
  // 단계 목록·편 목록은 assets/curriculum_kk.json(기본값) → 서버 GET /api/curriculum/kk 의 rev 가 더 크면 그것. 읽기 실패면 회화 레벨로 만든 기본 대응(R0+R1→1, R2→2 …).
  static const asset = 'assets/curriculum_kk.json';
  static const serverUrl = 'https://talkverse.uk/api/curriculum/kk';
  static final _kServer = pk('curriculum_server');
  List<Map<String, dynamic>> _stages = [];
  int _freeSense = 5, _freeSteps = 2;
  /// 무료 언어감각 급 수 · 문법 스텝 수(PAYWALL_SPEC §2, 서버 커리큘럼 JSON 최상위 — 없으면 5·2, 사용자 11-29 「무료는 s5까지 일단 통일」).
  int get freeSenseLevels => _freeSense;
  int get freeSteps => _freeSteps;

  /// 무료 단계인가 — 서버 값, 없으면 1단계만.
  bool isFree(String? n) => (_stage(n)?['free'] as bool?) ?? n == '1';
  /// 그 편이 무료 단계에 들었는가 — 어느 단계에도 없으면 null.
  bool? dialogueFree(String id) {
    bool? hit;
    for (final s in _stages) {
      if ((s['ids'] as List).contains(id)) {
        if (s['free'] == true) return true;
        hit = false;
      }
    }
    return hit;
  }

  /// 잠겼는가(이용권이 없고 무료가 아님).
  bool stageLocked(String? n) => !isFree(n) && !Entitlement.premium;

  static String stageOfRegion(String r) => switch (r) { 'R0' || 'R1' => '1', 'R2' => '2', 'R3' => '3', 'R4' => '4', 'R5' => '5', _ => r };

  Future<void> _loadStages() async {
    Map<String, dynamic>? best;
    try {
      best = json.decode(await rootBundle.loadString(assetPath(asset))) as Map<String, dynamic>;
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    try {
      final cached = prefs.getString(_kServer);
      if (cached != null) {
        final c = json.decode(cached) as Map<String, dynamic>;
        if (((c['rev'] as num?) ?? 0) > ((best?['rev'] as num?) ?? 0)) best = c;
      }
    } catch (_) {}
    try {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final res = await (await c.getUrl(Uri.parse(serverUrl))).close().timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final j = json.decode(body) as Map<String, dynamic>;
        if (j['stages'] is List && ((j['rev'] as num?) ?? 0) > ((best?['rev'] as num?) ?? 0)) {
          best = j;
          await prefs.setString(_kServer, body);
        }
      }
      c.close(force: true);
    } catch (_) {}
    setStages(best);
  }

  /// 단계 JSON 을 쓴다(테스트에서도 부른다). null·형식 오류면 회화 레벨 기본 대응.
  void setStages(Map<String, dynamic>? j) {
    final all = {for (final d in DialogueService.instance.list()) d.id};
    final out = <Map<String, dynamic>>[];
    try {
      for (final st in ((j?['stages'] as List?) ?? const []).cast<Map>()) {
        final ids = [for (final id in ((st['dialogueIds'] as List?) ?? const [])) if (all.contains('$id')) '$id'];
        final d = (st['daily'] as Map?) ?? const {};
        out.add({
          'n': '${st['n']}', 'title': st['title'] ?? '${st['n']}단계', 'desc': st['desc'] ?? '', 'ids': ids,
          'pick': [for (final x in ((st['pick'] as List?) ?? const [])) if (x is num && x > 0) x.toInt()],
          'pass': (st['pass'] as num?)?.toInt(),
          'free': st['free'] is bool ? st['free'] : '${st['n']}' == '1',
          'daily': {for (final e in const {'light': 1, 'normal': 2, 'focus': 3}.entries) if (d[e.key] is num) e.value: (d[e.key] as num).toInt()},
        });
      }
    } catch (_) {
      out.clear();
    }
    if (out.every((s) => (s['ids'] as List).isEmpty)) {
      out.clear();
      final by = <String, List<String>>{};
      for (final d in DialogueService.instance.list()) {
        (by[stageOfRegion(d.region)] ??= []).add(d.id);
      }
      for (final n in (by.keys.toList()..sort())) {
        out.add({'n': n, 'title': '$n단계', 'desc': '', 'ids': by[n]!});
      }
    }
    _stages = out;
    _freeSense = ((j?['freeSenseLevels'] as num?) ?? 5).toInt();
    _freeSteps = ((j?['freeSteps'] as num?) ?? 2).toInt();
  }

  Map<String, dynamic>? _stage(String? n) => _stages.where((s) => s['n'] == n).firstOrNull;
  String desc(String n) => (_stage(n)?['desc'] as String?) ?? '';
  /// 고를 개수(없으면 3·5·10).
  List<int> pickFor(String? n) {
    final p = ((_stage(n)?['pick'] as List?) ?? const []).cast<int>();
    return p.isEmpty ? const [3, 5, 10] : p;
  }

  /// 통과 점수(없으면 80).
  int passFor(String? n) => (_stage(n)?['pass'] as int?) ?? kPassPercent;

  /// 단계 값을 진도 상태에 채운다 — 시험 판정·오늘 분량이 이 값을 쓴다.
  void applyStage() {
    state.passPercent = passFor(state.level);
    final d = ((_stage(state.level)?['daily'] as Map?) ?? const {}).cast<int, int>();
    state.dailyCounts = {1: d[1] ?? 1, 2: d[2] ?? 2, 3: d[3] ?? 3};
  }

  /// 보일 단계(편이 1개 이상).
  List<String> get levels => [for (final s in _stages) if ((s['ids'] as List).isNotEmpty) s['n'] as String];
  String title(String n) => (_stages.where((s) => s['n'] == n).firstOrNull?['title'] as String?) ?? '$n단계';

  List<Dialogue> levelList([String? level]) {
    final n = level ?? state.level;
    final ids = (_stages.where((s) => s['n'] == n).firstOrNull?['ids'] as List?)?.cast<String>() ?? const [];
    return [for (final id in ids) ?DialogueService.instance.byId(id)];
  }

  /// 편이 든 단계.
  String? stageOf(String dialogueId) => _stages.where((s) => (s['ids'] as List).contains(dialogueId)).firstOrNull?['n'] as String?;

  /// 단계의 편을 모두 통과했나.
  bool levelDone(String level) {
    final l = levelList(level);
    return l.isNotEmpty && l.every((d) => state.passedDialogues.contains(d.id));
  }

  /// 다음 단계(편이 있는 것), 없으면 null.
  String? nextLevel(String level) {
    final lv = levels;
    final i = lv.indexOf(level);
    return i >= 0 && i + 1 < lv.length ? lv[i + 1] : null;
  }

  Future<void> startCourse(List<String> ids) async {
    state.course = Course('c${now().millisecondsSinceEpoch}', ids);
    await save();
  }
}

/// 레벨 이름(카자흐어앱 — 일본어앱 DialogueService.levelKo 와 같은 값).
const kCurLevelKo = <String, String>{}; // §12 이후 단계 이름은 CurriculumService.title
