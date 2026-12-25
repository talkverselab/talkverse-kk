import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'core/tr_text.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/embed_env.dart';
import 'core/l10n.dart';
import 'data/account.dart';
import 'data/db/app_database.dart';
import 'data/db/seed_loader.dart';
import 'data/purchase.dart';
import 'main.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/script_sync.dart';
import 'services/usage.dart';
import 'services/ko_reading.dart';
import 'services/learner_prefs.dart';

/// 임베드 약속(~/talkverse/talkverse-app/EMBED_GUIDE.md, 2026-11-09) — 단독 앱 main() 과 통합 앱이 같은 두 함수를 쓴다.
/// 통합 앱: `await embedInit(embedded: true); … embedApp(onSwitchLanguage: …)`. 단독: main.dart.

/// 켤 때 할 일(낱말 채우기·서버 원고·그림 목록)의 결과 — null 이면 아직 하는 중(시작 화면), 끝나면 내려받기 화면을 띄울지.
final ValueNotifier<bool?> _startup = ValueNotifier(null);
Future<void>? _init;

/// 가격표 = ~/talkverse/PRICING.md(사용자 확정 2026-11-09) — 앱 할인가(출시 기념 30%)·앱 정가(취소선). 스토어 등록 목록 docs/STORE_PRODUCTS.md
const plans = [
  Plan('lang_kk_1m', 1, 3900, listKrw: 5500),
  Plan('lang_kk_3m', 3, 9000, listKrw: 12900),
  Plan('lang_kk_1y', 12, 19900, listKrw: 28500),
  Plan('lang_kk_life', 0, 65000, listKrw: 92900),
  Plan('all_1y', 12, 79000, listKrw: 112900, bundle: true),
  Plan('all_life', 0, 329000, listKrw: 469000, bundle: true),
];

/// 지금까지의 main() 초기화 전부(runApp·화면 방향 제외). 두 번 불러도 한 번만 돈다.
Future<void> embedInit({bool embedded = false}) => _init ??= _embedInit(embedded);

Future<void> _embedInit(bool embedded) async {
  WidgetsFlutterBinding.ensureInitialized();
  Embed.embedded = embedded;
  if (!embedded) await migrateStorage(); // 단독 앱만 옛 저장 이름에서 한 번 옮긴다
  appDb = AppDatabase();
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  await KoReadingPrefs.load();
  await UiLang.init(); // 화면 언어(설명 언어) — 번역 묶음은 서버 원고로도 받는다(ScriptSync 를 먼저 읽을 필요는 없음: 없으면 앱 안 묶음)
  await LearnerPrefs.load(); // 학습자 이름·성별 — 화자 A 의 목소리·{name}(언어 공통)
  await AchievementService.instance.load(); // 성과(편 완주·그림 카드)
  Account.load(); // Talkverse ID — 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  Purchase.configure(Embed.code, plans);
  _startupWork().then((v) => _startup.value = v); // 기다리지 않는다 — 첫 화면을 먼저 그린다(12-25, 전에는 25초까지 로고에 멈춤)
}

/// 시간이 걸리는 시작 일 — 화면을 그린 뒤 셋을 함께 한다. 하나가 실패해도 앱은 열린다.
Future<bool> _startupWork() async {
  Future<void> seed() async {
    try {
      await SeedLoader(appDb).seedIfNeeded();
    } catch (e) {
      debugPrint('SeedLoader: $e');
    }
  }

  // 회화 원고는 켤 때마다 무조건 서버 판을 확인해 받는다 — 그림·음성 내려받기와 따로(일본어앱 빌드 114, 사용자 지시 2026-11-17).
  // 느린 망에서는 startupWait 까지만 기다리고 앱을 연다(받기는 뒤에서 이어지고, 끝나면 회화 목록·번역 묶음을 다시 읽는다).
  Future<void> script() async {
    final all = ScriptSync.instance.refresh().then((changed) async {
      if (!changed) return;
      await UiLang.reload();
      ScriptSync.arrived.value++;
    });
    try {
      await all.timeout(ScriptSync.startupWait);
    } catch (_) {}
  }

  // 그림(장면 컷·단어 그림) 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(사용자 지시 2026-11-04).
  // 처음 켤 때는 내려받기 화면을 띄울지 알아야 하므로 10초까지, 쓰던 사람은 3초까지만 기다린다.
  Future<bool> art() async {
    try {
      final view = WidgetsBinding.instance.platformDispatcher.views.first;
      final shortest = view.physicalSize.shortestSide / view.devicePixelRatio;
      return await ContentSync.instance.init(large: shortest >= 600).timeout(Duration(seconds: UiLang.chosen ? 3 : 10));
    } catch (_) {
      return false;
    }
  }

  final (_, _, syncFirst) = await (seed(), script(), art()).wait;
  return syncFirst;
}

/// runApp 에 넘기는 위젯(MaterialApp). onSwitchLanguage 가 있으면 프로필 설정 맨 위에 「다른 언어 배우기」.
Widget embedApp({VoidCallback? onSwitchLanguage}) {
  Embed.onSwitchLanguage = onSwitchLanguage;
  return GermanUniverseApp(startup: _startup);
}

/// 설계 문서 이름(init/app)으로도 부를 수 있게.
Future<void> init() => embedInit(embedded: true);
Widget app({VoidCallback? onSwitchLanguage}) => embedApp(onSwitchLanguage: onSwitchLanguage);

/// 옛 저장 이름(접두 없음) → `kk_` 접두로 한 번 옮긴다: SharedPreferences 키·그림 폴더.
/// 학습자 이름·성별(learner_*)·표시 언어(app_lang)·로그인(보안 저장소 tv_*)은 언어 공통이라 그대로.
/// DB 파일 `kk_universe.sqlite` 는 처음부터 언어 접두라 그대로 둔다.
Future<void> migrateStorage() async {
  final p = await SharedPreferences.getInstance();
  if (p.getBool(pk('storage_migrated_v1')) ?? false) return;
  const fixed = ['iap_owned2', 'iap_owned', 'iap_pending', 'achievements_v1', 'db_version', 'dialogue_last', 'ko_reading_show_v2',
    'art_version_v1', 'art_scene_manifest_v1', 'memorized_words', 'card_ko_first', 'card_show_hint', 'speak_stage', 'speak_show_hint'];
  final keys = [...fixed, ...p.getKeys().where((k) => k.startsWith('speak_best_') || k.startsWith('memo:'))];
  for (final k in keys) {
    final v = p.get(k);
    final nk = k.startsWith('memo:') ? '${pk('memo')}${k.substring(4)}' : pk(k);
    if (v == null || p.containsKey(nk)) continue;
    switch (v) {
      case String s: await p.setString(nk, s);
      case bool b: await p.setBool(nk, b);
      case int i: await p.setInt(nk, i);
      case double d: await p.setDouble(nk, d);
      case List l: await p.setStringList(nk, l.cast<String>());
    }
    await p.remove(k);
  }
  try {
    final sup = (await getApplicationSupportDirectory()).path;
    final art = Directory('$sup/art'), artn = Directory('$sup/${pk('art')}');
    if (await art.exists() && !await artn.exists()) await art.rename(artn.path);
  } catch (e) {
    debugPrint('migrateStorage: $e');
  }
  await p.setBool(pk('storage_migrated_v1'), true);
}
