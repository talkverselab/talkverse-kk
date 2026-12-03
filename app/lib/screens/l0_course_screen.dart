import 'package:kk_app/services/script_sync.dart';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/ko_reading.dart';
import '../services/tts_service.dart';
import '../services/usage.dart';

/// L0 자주 쓰는 문장 — 200문장, 하루 20문장 × 10일(2026-12-02, 사용자 「L0는 리뷰없이 바로 게시, 음성도 바로 반영」 — 베트남어앱 L0 과정이 본보기).
/// 2일차부터 맨 위에 **누적 복습(필수)**: 한국어 뜻을 보고 말해 본 뒤 카드를 뒤집고, 아는 문장만 체크한다. 달성률은 낮아도 그대로 보이고 칭찬만 한다.
/// 자료 `assets/data/sentences/kk_l0_sentences.json`(원본 저장소 data/l0/). 무료. 음성 = 서버 녹음(편 id = 묶음 id `l0_dNN`, 턴 = 묶음 안 차례).
class L0Item {
  final String id, kk, rd, ko, set;
  final int turn;
  const L0Item(this.id, this.kk, this.rd, this.ko, this.set, this.turn);
}

class L0Data {
  static const perDay = 20;
  static const asset = 'assets/data/sentences/kk_l0_sentences.json';
  static Future<List<L0Item>>? _f;
  static Future<List<L0Item>> load() => _f ??= ScriptSync.instance.load(asset.substring('assets/data/'.length)).then(parse); // 서버 원고가 있으면 그것(빌드 없이 고침)

  static List<L0Item> parse(String raw) => [
        for (final s in ((jsonDecode(raw) as Map<String, dynamic>)['sets'] as List).cast<Map<String, dynamic>>())
          for (final (i, x) in (s['sentences'] as List).cast<Map<String, dynamic>>().indexed)
            L0Item(x['id'] as String, x['kk'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? '', s['id'] as String, i + 1),
      ];

  static int dayCount(List<L0Item> all) => (all.length / perDay).ceil();
  static List<L0Item> day(List<L0Item> all, int d) => all.skip((d - 1) * perDay).take(perDay).toList();
  static List<L0Item> before(List<L0Item> all, int d) => all.take((d - 1) * perDay).toList();

  static Future<void> speak(L0Item s) async {
    if (await DialogueAudio.instance.play(s.set, s.turn, script: s.kk)) return;
    await TtsService.instance.speak(s.kk);
  }
}

/// 진도 — 마친 날, 날마다 누적 복습 달성률(%).
class L0Progress {
  static final _kDone = pk('l0_done_days'), _kRate = pk('l0_review_rate');
  final Set<int> done;
  final Map<int, int> rate;
  const L0Progress(this.done, this.rate);

  static Future<L0Progress> load() async {
    final p = await SharedPreferences.getInstance();
    Map<int, int> rate = {};
    try {
      rate = (jsonDecode(p.getString(_kRate) ?? '{}') as Map).map((k, v) => MapEntry(int.parse('$k'), (v as num).toInt()));
    } catch (_) {}
    return L0Progress({for (final s in p.getStringList(_kDone) ?? const <String>[]) int.parse(s)}, rate);
  }

  static Future<void> markDone(int d) async {
    final p = await SharedPreferences.getInstance();
    final s = (p.getStringList(_kDone) ?? <String>[]).toSet()..add('$d');
    await p.setStringList(_kDone, s.toList());
  }

  static Future<void> setRate(int d, int pct) async {
    final p = await SharedPreferences.getInstance();
    final cur = (await load()).rate..[d] = pct;
    await p.setString(_kRate, jsonEncode({for (final e in cur.entries) '${e.key}': e.value}));
  }

  /// 다음에 할 날(1부터). 다 마쳤으면 마지막 날.
  int next(int days) {
    for (var d = 1; d <= days; d++) {
      if (!done.contains(d)) return d;
    }
    return days;
  }
}

/// 달성률에 붙이는 말 — 낮아도 칭찬만(사용자 11-25 「달성률이 10%가 나와도 괜찮아요」).
String l0Praise(int pct) => pct >= 80
    ? '대단해요! 거의 다 입에 붙었어요.'
    : pct >= 50
        ? '절반을 넘겼어요. 복습할수록 올라가요.'
        : '괜찮아요. 처음에는 낮게 나와요. 며칠만 누적 복습을 이어 가면 쑥 올라가요.';

class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> {
  List<L0Item>? _all;
  L0Progress _pr = const L0Progress({}, {});

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final pr = await L0Progress.load();
    if (mounted) {
      setState(() {
        _all = all;
        _pr = pr;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('L0 자주 쓰는 문장'))),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
              children: [
                Text(trf('카자흐어 화자가 정말 많이 쓰는 문장 {0}개예요. 하루 20문장씩, 2일차부터는 맨 위의 누적 복습을 먼저 해요.', [all.length]),
                    style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
                const SizedBox(height: 4),
                Text(trf('{0}/{1}일 마침', [_pr.done.length, L0Data.dayCount(all)]), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 12),
                for (var d = 1; d <= L0Data.dayCount(all); d++) _dayTile(all, d),
              ],
            ),
    );
  }

  Widget _dayTile(List<L0Item> all, int d) {
    final isNext = d == _pr.next(L0Data.dayCount(all)) && !_pr.done.contains(d);
    final items = L0Data.day(all, d);
    final rate = _pr.rate[d];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isNext ? AppColors.washiDeep : AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: isNext ? AppColors.ai : AppColors.line, width: isNext ? 1.4 : 1)),
        child: InkWell(
          key: ValueKey('l0-day-$d'),
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            await openFull(context, (_) => L0DayScreen(day: d));
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(children: [
              SizedBox(width: 52, child: Text(trf('{0}일차', [d]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ai))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(items.first.kk, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                  Text(rate == null ? trf('{0}문장', [items.length]) : trf('{0}문장 · 누적 복습 달성률 {1}%', [items.length, rate]),
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                ]),
              ),
              if (_pr.done.contains(d))
                const Icon(Icons.check_circle, color: AppColors.matcha, size: 20)
              else if (isNext)
                Text(tr('다음'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ai)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 하루치 — (2일차부터) 누적 복습 → 오늘 20문장 → 「오늘 마침」.
class L0DayScreen extends StatefulWidget {
  final int day;
  const L0DayScreen({super.key, required this.day});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item>? _all;
  int? _rate; // 이번에 한 누적 복습 달성률
  bool _reviewed = false;

  @override
  void initState() {
    super.initState();
    Usage.l0(widget.day);
    L0Data.load().then((all) async {
      final pr = await L0Progress.load();
      if (mounted) {
        setState(() {
          _all = all;
          _rate = pr.rate[widget.day];
          _reviewed = widget.day == 1 || pr.rate.containsKey(widget.day);
        });
      }
    });
  }

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _review() async {
    final pct = await openFull<int>(context, (_) => L0ReviewScreen(items: L0Data.before(_all!, widget.day)));
    if (pct == null || !mounted) return;
    await L0Progress.setRate(widget.day, pct);
    if (mounted) {
      setState(() {
        _rate = pct;
        _reviewed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all == null) return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    final items = L0Data.day(all, widget.day);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(trf('L0 · {0}일차', [widget.day])), actions: const [KoReadingToggleAction()]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          if (widget.day > 1)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.ai)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(trf('누적 복습 (필수) · {0}문장', [(widget.day - 1) * L0Data.perDay]), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 4),
                Text(
                    _rate == null
                        ? tr('어제까지 배운 문장을 한국어 뜻만 보고 말해 봐요. 아는 문장만 체크해요.')
                        : '${trf('달성률 {0}%', [_rate!])} · ${tr(l0Praise(_rate!))}',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight, height: 1.45)),
                const SizedBox(height: 8),
                FilledButton(
                  key: const ValueKey('l0-review'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(44)),
                  onPressed: _review,
                  child: Text(_rate == null ? tr('누적 복습 시작') : tr('한 번 더 복습')),
                ),
              ]),
            ),
          Text(trf('오늘의 문장 {0}개', [items.length]), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          const SizedBox(height: 6),
          for (final s in items) _L0Row(item: s),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('l0-finish'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
          onPressed: !_reviewed
              ? null
              : () async {
                  await L0Progress.markDone(widget.day);
                  if (context.mounted) Navigator.of(context).pop();
                },
          child: Text(_reviewed ? tr('오늘 마침') : tr('누적 복습을 먼저 해요')),
        ),
      ),
    );
  }
}

class _L0Row extends StatelessWidget {
  final L0Item item;
  const _L0Row({required this.item});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.line)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.kk, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.3)),
              if (item.rd.isNotEmpty) KoReadingText(item.rd, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
              Text(item.ko, style: const TextStyle(fontSize: 13, color: AppColors.ai, fontWeight: FontWeight.w600)),
            ]),
          ),
          IconButton(tooltip: tr('듣기'), icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 22), onPressed: () => L0Data.speak(item)),
        ]),
      );
}

/// 누적 복습 — 플래시카드. 뜻을 보고 말해 본 뒤 뒤집고, 아는 문장만 체크. 「달성률 보기」로 언제든 끝낸다(본 카드만 센다).
class L0ReviewScreen extends StatefulWidget {
  final List<L0Item> items;
  const L0ReviewScreen({super.key, required this.items});
  @override
  State<L0ReviewScreen> createState() => _L0ReviewScreenState();
}

class _L0ReviewScreenState extends State<L0ReviewScreen> {
  late final List<L0Item> _q = [...widget.items]..shuffle();
  int _i = 0, _known = 0, _seen = 0;
  bool _flipped = false, _done = false;

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    super.dispose();
  }

  int get _pct => _seen == 0 ? 0 : (_known * 100 / _seen).round();

  void _flip() {
    setState(() => _flipped = true);
    L0Data.speak(_q[_i]);
  }

  void _answer(bool known) {
    setState(() {
      _seen++;
      if (known) _known++;
      _flipped = false;
      if (_i + 1 >= _q.length) {
        _done = true;
      } else {
        _i++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _q[_i];
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text(_done ? tr('누적 복습') : '${tr('누적 복습')} ${_i + 1}/${_q.length}'),
        actions: [
          if (!_done && _seen > 0) TextButton(key: const ValueKey('l0-show-rate'), onPressed: () => setState(() => _done = true), child: Text(tr('달성률 보기'))),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset(context)),
        child: _done
            ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(trf('달성률 {0}%', [_pct]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.ai)),
                const SizedBox(height: 6),
                Text(trf('{0}문장 가운데 {1}문장', [_seen, _known]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 14),
                Text(tr(l0Praise(_pct)), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: AppColors.sumi, height: 1.5)),
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('l0-review-done'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
                  onPressed: () => Navigator.of(context).pop(_pct),
                  child: Text(tr('오늘의 문장으로')),
                ),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: InkWell(
                    key: const ValueKey('l0-card'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: _flipped ? () => L0Data.speak(s) : _flip,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(s.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ai, height: 1.4)),
                            const SizedBox(height: 16),
                            if (_flipped) ...[
                              Text(s.kk, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.sumi, height: 1.3)),
                              if (s.rd.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: KoReadingText(s.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight))),
                            ] else
                              Text(tr('카자흐어로 말해 보고 눌러서 확인해요'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (!_flipped)
                  FilledButton(
                    key: const ValueKey('l0-flip'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(48)),
                    onPressed: _flip,
                    child: Text(tr('뒤집기')),
                  )
                else
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('l0-unknown'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: () => _answer(false),
                        child: Text(tr('다음')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('l0-known'),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.matcha, minimumSize: const Size.fromHeight(48)),
                        onPressed: () => _answer(true),
                        icon: const Icon(Icons.check, size: 18),
                        label: Text(tr('아는 문장')),
                      ),
                    ),
                  ]),
              ]),
      ),
    );
  }
}

/// 홈 카드 — L0 과정으로 들어가는 문(커리큘럼 카드 위).
class L0HomeCard extends StatefulWidget {
  const L0HomeCard({super.key});
  @override
  State<L0HomeCard> createState() => _L0HomeCardState();
}

class _L0HomeCardState extends State<L0HomeCard> {
  int _done = 0, _days = 10;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final pr = await L0Progress.load();
    final all = await L0Data.load();
    if (mounted) {
      setState(() {
        _done = pr.done.length;
        _days = L0Data.dayCount(all);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
        child: InkWell(
          key: const ValueKey('l0-home'),
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            await openPane(context, (_) => const L0CourseScreen());
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.record_voice_over_outlined, color: AppColors.beni),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('L0 자주 쓰는 문장'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  Text(trf('하루 20문장 · 누적 복습 · {0}/{1}일', [_done, _days]), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      );
}
