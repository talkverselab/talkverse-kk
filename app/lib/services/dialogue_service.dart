import '../core/embed_env.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ui_lang.dart';
import 'learner_prefs.dart';
import 'script_sync.dart';

/// 회화 리더(일본어앱 시안 02 「만화책 읽기형」)용 회화 모델 — 2026-11-02, 일본어앱 `dialogue_service.dart` 를 옮김.
///
/// 2026-11-22: 새 구조 `assets/data/dialogues/R<레벨>/<주제>/<편id>.json`(일본어앱과 같음)을 읽는다. 대사는 Grok 이 쓴 것(2026-11-18 원칙).
/// 각 파일은 서버에 더 새 판이 있으면 그것([ScriptSync], 사용자 지시 2026-11-18 「다이얼로그까지 DB 에서」).
/// 칸: tl = 카자흐어(키릴), gloss = 없음, rd = 한글 독음, ko = 한국어, emotion = 음성 감정.
/// 원고 한 줄의 `lemmas`(회화 턴·언어감각 문장 공통). `nolink` = 단어장에 글자만 같은 다른 말이 있어 잇지 않을 낱말.
List<(String, String, String)> lemmasOf(Map<String, dynamic> j) => [
      for (final l in (j['lemmas'] as List? ?? const []))
        if (l is List && l.length >= 2) ('${l[0]}', '${l[1]}', l.length > 2 ? '${l[2]}' : ''),
      for (final w in (j['nolink'] as List? ?? const [])) ('$w', '*$w', ''),
    ];

class DialogueTurn {
  final int num;
  final String speaker; // A·B
  final String tl;
  final String gloss;
  final String rd;
  final String ko;
  final String note;
  final List<String> tags;
  final String? art; // 장면 그림 URL(나중에 채움)
  /// 「어순 맞대기」 낱말 대응 [(카자흐어, 한국어)] — 데이터에 `align: [[kk, ko], …]` 가 있을 때만(회화 작업 때 채움).
  final List<(String, String)> align;
  /// 문장 내용어 `lemmas: [[표면형, 기본형, 읽기]]`(있을 때만 — 없으면 글자가 똑같은 낱말만 잇는다, tools/lemmas.py).
  final List<(String, String, String)> lemmas;
  final List<String> newWords;
  final String emotion;
  const DialogueTurn({
    required this.num,
    required this.speaker,
    required this.tl,
    required this.gloss,
    required this.rd,
    required this.ko,
    required this.note,
    required this.tags,
    this.art,
    this.align = const [],
    this.lemmas = const [],
    this.newWords = const [],
    this.emotion = 'neutral',
  });

  factory DialogueTurn.fromJson(Map<String, dynamic> j) => DialogueTurn(
        num: j['num'] as int? ?? 0,
        speaker: j['speaker'] as String? ?? 'A',
        tl: (j['tl'] ?? j['es']) as String? ?? '',
        newWords: (j['new'] as List?)?.cast<String>() ?? const [],
        emotion: j['emotion'] as String? ?? 'neutral',
        gloss: j['gloss'] as String? ?? '',
        rd: j['rd'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        note: j['note'] as String? ?? '',
        tags: (j['tags'] as List?)?.cast<String>() ?? const [],
        art: j['art'] as String?,
        align: [
          for (final a in (j['align'] as List? ?? const []))
            if (a is List && a.length >= 2) ('${a[0]}', '${a[1]}'),
        ],
        lemmas: lemmasOf(j),
      );

  /// 그림 조회용 핵심 단어 후보: 새 단어(new) 먼저, 그다음 카자흐어 문장의 낱말(소문자, 2자 이상).
  List<String> get pictureWords => [
        ...newWords.map((w) => w.toLowerCase()),
        for (final w in tl.toLowerCase().split(RegExp(r'[^\p{L}\p{M}]+', unicode: true)))
          if (w.length >= 2) w,
      ];
}

class Dialogue {
  final String id;
  final String region; // R0..R4
  final String island; // 주제
  final String kind; // survival short long chat
  final int twist;
  final String title;
  final String emoji;
  final String scene;
  final Map<String, String> speakers;
  final Map<String, String> genders;
  /// 여자 학습자일 때만 바뀌는 상대 이름·성별(편 파일의 `speakers_f`·`genders_f`) — 연애 회화의 상대를 남자로(사용자 2026-12-25). 없으면 [speakers]·[genders].
  final Map<String, String> speakersF;
  final Map<String, String> gendersF;
  final List<String> expressions;
  final List<DialogueTurn> turns;
  final String? art;
  /// 묶음 이름(편 파일의 `series`, 서버 원고) — 「토크버스 필수 회화」 편은 회화 목록 맨 위 줄에 「★ 필수」로 보인다(uk 2026-12-14, ko 68c3d3e).
  /// 편 id 를 코드에 박지 않는다 — 서버 원고에서 편을 더하거나 series 를 빼면 빌드 없이 바뀐다.
  final String series;
  /// 이용권 없이 열리는 편(편 파일의 `free`).
  final bool free;
  bool get essential => series.isNotEmpty;
  const Dialogue({
    required this.id,
    required this.region,
    required this.island,
    this.kind = 'long',
    this.twist = 0,
    required this.title,
    required this.emoji,
    required this.scene,
    required this.speakers,
    required this.genders,
    this.speakersF = const {},
    this.gendersF = const {},
    required this.expressions,
    required this.turns,
    this.art,
    this.series = '',
    this.free = false,
  });

  factory Dialogue.fromJson(Map<String, dynamic> j) => Dialogue(
        id: j['id'] as String,
        region: j['region'] as String? ?? 'R1',
        island: j['island'] as String? ?? '',
        kind: j['kind'] as String? ?? 'long',
        twist: j['twist'] as int? ?? 0,
        title: j['title'] as String? ?? '',
        emoji: j['emoji'] as String? ?? '💬',
        scene: j['scene'] as String? ?? '',
        speakers: ((j['speakers'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        genders: ((j['genders'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        speakersF: ((j['speakers_f'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        gendersF: ((j['genders_f'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        expressions: (j['expressions'] as List?)?.cast<String>() ?? const [],
        turns: ((j['turns'] as List?) ?? const []).map((t) => DialogueTurn.fromJson(t as Map<String, dynamic>)).toList(),
        art: j['art'] as String?,
        series: j['series'] as String? ?? '',
        free: j['free'] == true,
      );

  bool get isChat => kind == 'chat';

  /// 화면에 보일 장면 설명 — 원고의 「A」(학습자)를 이름(없으면 「나」)으로(일본어앱 빌드 111, 사용자 지시 2026-11-17).
  /// 화면에 보일 장면 글 — 번역을 먼저 하고 그다음 {name} 을 채운다(채운 뒤 찾으면 틀이 안 맞아 한국어로 남는다, uk 12-09 06:20).
  String get sceneShown {
    final t = UiLang.tr(scene);
    final s = t == scene ? scene.replaceAllMapped(RegExp(r'(?<![A-Za-z])A(?![A-Za-z]) ?(?=[가-힣])'), (_) => speakerLabel('A')) : t;
    return _withName(s);
  }

  /// {name} 을 화면 글자 이름(알렉스/Alex)으로 — 한국어는 받침에 맞춰 조사(이/가·은/는·을/를·과/와)도 고친다.
  String _withName(String s) {
    if (!s.contains('{name}')) return LearnerPrefs.fill(s, ko: UiLang.code == 'ko');
    final n = speakerLabel('A');
    if (UiLang.code == 'ko' && n.isNotEmpty) {
      final c = n.codeUnitAt(n.length - 1);
      final open = c >= 0xAC00 && c <= 0xD7A3 && (c - 0xAC00) % 28 == 0; // 받침 없음
      if (open) {
        s = s.replaceAllMapped(RegExp(r'\{name\}(이|은|을|과)(?![가-힣])'),
            (m) => '{name}${const {'이': '가', '은': '는', '을': '를', '과': '와'}[m[1]]}');
      }
    }
    return LearnerPrefs.fill(s.replaceAll('{name}', n), ko: UiLang.code == 'ko');
  }

  /// 화면에 보일 글 — 「〇〇」(학습자 자리)·`{name}` 을 이름으로(일본어앱 빌드 111).
  String nameIn(String s) {
    final n = speakerLabel('A');
    return s.replaceAll('{name}', n).replaceAll('〇〇', n).replaceAll('{country}', '한국').replaceAll('{city}', '서울');
  }

  /// 편 순서 키: survival → a → b → c, 번호 순.
  String get orderKey {
    final m = RegExp(r'_([abcs])(\d+)$').firstMatch(id);
    if (m == null) return id;
    const o = {'s': 0, 'a': 1, 'b': 2, 'c': 3};
    return '${o[m.group(1)]}${m.group(2)!.padLeft(2, '0')}';
  }

  /// 화자 표시 이름. `{name}` 자리는 학습자 이름(없으면 알렉스·스텔라).
  String speakerName(String sp) {
    final raw = (LearnerPrefs.isFemale ? speakersF[sp] : null) ?? speakers[sp] ?? sp;
    if (raw.contains('{name}')) return LearnerPrefs.shownName;
    return raw.replaceAll(RegExp(r'[{}]'), '');
  }

  /// 말한 사람 꼬리표·한국어/번역 글 속 이름 — 키릴 이름은 한국어 화면에서 한글, 다른 화면 언어에서 로마자로(uk 12-09 23:40).
  /// 카자흐어 대사 안의 이름은 [speakerName](키릴 그대로).
  String speakerLabel(String sp) {
    final n = speakerName(sp);
    final m = _nameScripts[n];
    return m == null ? n : (UiLang.code == 'ko' ? m.$1 : m.$2);
  }

  static const _nameScripts = <String, (String, String)>{
    'Айгерім': ('아이게림', 'Aigerim'),
    'Айгүл': ('아이귈', 'Aigul'),
    'Айдана': ('아이다나', 'Aidana'),
    'Айсұлу': ('아이술루', 'Aisulu'),
    'Алуа': ('알루아', 'Alua'),
    'Арай': ('아라이', 'Arai'),
    'Арман': ('아르만', 'Arman'),
    'Аружан': ('아루잔', 'Aruzhan'),
    'Асель': ('아셀', 'Asel'),
    'Асхат': ('아스하트', 'Askhat'),
    'Аяулым': ('아야울름', 'Ayaulym'),
    'Бауыржан': ('바우르잔', 'Bauyrzhan'),
    'Бақыт': ('바크트', 'Bakyt'),
    'Ботагөз': ('보타괴즈', 'Botagoz'),
    'Гүлнар': ('귈나르', 'Gulnar'),
    'Гүлім': ('귈름', 'Gulim'),
    'Дана': ('다나', 'Dana'),
    'Данияр': ('다니야르', 'Daniyar'),
    'Дина': ('디나', 'Dina'),
    'Дәурен': ('다우렌', 'Dauren'),
    'Ержан': ('예르잔', 'Yerzhan'),
    'Ерке': ('예르케', 'Yerke'),
    'Ерлан': ('예를란', 'Yerlan'),
    'Жанар': ('자나르', 'Zhanar'),
    'Жанель': ('자넬', 'Zhanel'),
    'Камила': ('카밀라', 'Kamila'),
    'Ләйла': ('라일라', 'Laila'),
    'Мадина': ('마디나', 'Madina'),
    'Нұрлан': ('누를란', 'Nurlan'),
    'Сабина': ('사비나', 'Sabina'),
    'Санжар': ('산자르', 'Sanzhar'),
    'Сәуле': ('사울레', 'Saule'),
    'Тимур': ('티무르', 'Timur'),
    'Томирис': ('토미리스', 'Tomiris'),
    'Ұлжан': ('울잔', 'Ulzhan'),
    'Әлия': ('알리야', 'Aliya'),
    'Әсел': ('아셀', 'Asel'),
    'Азамат': ('아자마트', 'Azamat'),
    'Айбек': ('아이베크', 'Aibek'),
    'Дархан': ('다르한', 'Darkhan'),
    'Диас': ('디아스', 'Dias'),
    'Ерасыл': ('예라슬', 'Yerassyl'),
    'Ернар': ('예르나르', 'Yernar'),
    'Мирас': ('미라스', 'Miras'),
    'Нұржан': ('누르잔', 'Nurzhan'),
    'Олжас': ('올자스', 'Olzhas'),
    'Рустем': ('루스템', 'Rustem'),
    'Қайрат': ('카이라트', 'Kairat'),
    'Әділ': ('아딜', 'Adil'),
    'Әлихан': ('알리한', 'Alikhan'),
    'Алекс': ('알렉스', 'Alex'),
    'Стелла': ('스텔라', 'Stella'),
  };

  /// 목소리 성별 — 지금 회화는 화자 이름·성별이 정해진 이야기(A 민 남 · B 사라 여)라 데이터의 성별을 따른다.
  String voiceGender(String sp) => (LearnerPrefs.isFemale ? gendersF[sp] : null) ?? genders[sp] ?? LearnerPrefs.voiceGender(sp);
}

class DialogueService {
  DialogueService._();
  static final DialogueService instance = DialogueService._();

  static const islands = ['survival', 'friends', 'love', 'life', 'travel', 'culture', 'work', 'study'];
  static const islandKo = {
    'survival': '서바이벌',
    'friends': '친구',
    'love': '사랑',
    'life': '생활',
    'travel': '여행',
    'culture': '문화',
    'work': '일',
    'study': '학업',
  };
  static const islandEmoji = {
    'survival': '🆘',
    'friends': '🤝',
    'love': '💘',
    'life': '🏠',
    'travel': '✈️',
    'culture': '🎬',
    'work': '💼',
    'study': '🎓',
  };
  static const levels = ['R0', 'R1', 'R2', 'R3', 'R4'];
  static const levelKo = {'L1': '이야기', 'R0': '왕초보', 'R1': '초보', 'R2': '중급', 'R3': '고급', 'R4': '최상급'};
  static final _prefLast = pk('dialogue_last');

  final List<Dialogue> _all = [];
  Future<void>? _loading;
  String? _lastOpened;
  String? get lastOpenedId => _lastOpened;
  Future<void> setLastOpened(String id) async {
    _lastOpened = id;
    (await SharedPreferences.getInstance()).setString(_prefLast, id);
  }

  /// 넓은 화면에서 탭이 동시에 떠 두 번 불려도 한 번만 읽는다(플래그로 막으면 경쟁으로 목록이 두 번 찬다).
  Future<void> ensureLoaded() => _loading ??= _load();

  /// 원고가 서버 판으로 바뀌어 다시 읽힐 때마다 오른다.
  final ValueNotifier<int> revision = ValueNotifier(0);

  Future<void> _load() async {
    _lastOpened = (await SharedPreferences.getInstance()).getString(_prefLast);
    await ScriptSync.instance.init();
    final before = ScriptSync.instance.rev;
    await _readAll();
    // 서버에 더 새 원고가 있으면 뒤에서 받아 다시 읽는다(없거나 실패하면 그대로)
    ScriptSync.instance.refresh().then((changed) async {
      if (!changed && ScriptSync.instance.rev == before) return; // 읽는 사이에 받기가 끝났을 수도 있다
      await _readAll();
      revision.value++;
      ScriptSync.arrived.value++; // 열려 있는 목록도 새 편으로
    });
  }

  /// 앱 안 편 + 서버에서 받은 새 편 − 서버에서 빠진 편. 각 파일은 덮어쓴 판이 있으면 그것.
  Future<void> _readAll() async {
    final sync = ScriptSync.instance;
    await sync.init();
    final pat = RegExp(r'^assets/data/dialogues/R[0-4]/[^/]+/[^/]+\.json$');
    final rels = <String>{};
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      // 통합 앱이면 키에 packages/kk_app/ 가 붙어 있다 — 떼고 견준다
      rels.addAll([for (final p in manifest.listAssets().map(stripAssetPrefix).where(pat.hasMatch)) p.substring('assets/data/'.length)]);
    } catch (_) {}
    rels
      ..addAll(sync.added.where((p) => pat.hasMatch('assets/data/$p')))
      ..removeAll(sync.removed);
    final next = <Dialogue>[];
    for (final rel in rels) {
      try {
        final d = Dialogue.fromJson(json.decode(await sync.load(rel)) as Map<String, dynamic>);
        if (d.turns.isNotEmpty) next.add(d);
      } catch (_) {}
    }
    next.sort((a, b) => a.region != b.region ? a.region.compareTo(b.region) : a.orderKey.compareTo(b.orderKey));
    _all
      ..clear()
      ..addAll(next);
  }

  Dialogue? byId(String id) => _all.where((d) => d.id == id).firstOrNull;
  List<Dialogue> get all => List.unmodifiable(_all);
  List<String> get regions => [for (final r in levels) if (_all.any((d) => d.region == r)) r];

  List<Dialogue> list({String? region, String? island}) =>
      _all.where((d) => (region == null || d.region == region) && (island == null || d.island == island)).toList();

  List<String> islandsOf(String region) {
    final has = _all.where((d) => d.region == region).map((d) => d.island).toSet();
    return islands.where(has.contains).toList();
  }

  int count(String region) => _all.where((d) => d.region == region).length;

  /// 필수 회화(series 가 있는 편) — 편 id 순.
  List<Dialogue> get essentials => _all.where((d) => d.essential).toList()..sort((a, b) => a.id.compareTo(b.id));
}
