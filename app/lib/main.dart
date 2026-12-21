import 'package:flutter/material.dart' hide Text;
import 'core/tr_text.dart';
import 'package:flutter/services.dart';

import 'core/embed_env.dart';
import 'core/theme.dart';
import 'embed.dart';
import 'data/db/app_database.dart';
import 'screens/main_screen.dart';
import 'services/tts_service.dart';
import 'screens/sync_screen.dart';
import 'screens/ui_lang_select_screen.dart';

late final AppDatabase appDb;

/// 단독 앱. 초기화·화면은 embed.dart 와 같다(통합 앱 Talkverse 가 같은 두 함수를 부른다).
void main() async {
  await embedInit();
  await setOrientations(); // 폰은 세로 고정, 태블릿·폴드 펼침(짧은 변 600 이상)은 회전 허용 — 통합 앱은 셸이 정한다
  runApp(embedApp());
}

bool? _wide;

/// 짧은 변 600 이상(아이패드·태블릿·폴드 펼침)이면 가로 회전 허용, 아니면 세로 고정.
/// 폴드를 접고 펼 때마다 builder 에서 다시 계산한다(일본어앱 main.dart 와 같음).
Future<void> setOrientations([double? shortest]) async {
  if (Embed.embedded) return; // 통합 앱은 셸이 화면 방향을 정한다
  shortest ??= () {
    final v = WidgetsBinding.instance.platformDispatcher.views.first;
    return v.physicalSize.shortestSide / v.devicePixelRatio;
  }();
  final wide = shortest >= 600;
  if (wide == _wide && shortest != 0) return;
  _wide = wide;
  await SystemChrome.setPreferredOrientations(wide ? DeviceOrientation.values : [DeviceOrientation.portraitUp]);
}

/// 앱 전체 스낵바 — 화면 밖 서비스(소리 없음 알림 등)가 쓴다.
final appMessenger = GlobalKey<ScaffoldMessengerState>();

class GermanUniverseApp extends StatelessWidget {
  final bool syncFirst;
  const GermanUniverseApp({super.key, this.syncFirst = false});

  @override
  Widget build(BuildContext context) {
    TtsService.onSilent = () => appMessenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(UiLang.tr('아직 소리가 준비되지 않았어요.')), duration: const Duration(seconds: 2)));
    // 표시 언어가 바뀌면 key 가 바뀌어 앱 전체가 새로 그려진다 (홈으로 돌아감).
    return ValueListenableBuilder<String>(
      valueListenable: UiLang.notifier,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey('$lang${UiLang.chosen}'),
        title: UiLang.tr('카자흐어유니버스'),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        // 아이폰 Dynamic Type·갤럭시 글자 크기 설정이 커도 타일이 깨지지 않게 1.2배까지만
        scaffoldMessengerKey: appMessenger,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          WidgetsBinding.instance.addPostFrameCallback((_) => setOrientations(mq.size.shortestSide));
          Widget body = MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2),
            ),
            child: child ?? const SizedBox.shrink(),
          );
          // 두 화면 기기(듀오)·가로 폰의 좌우 시스템 여백(옆 상태 표시줄 84pt 등) — 앱 틀 한 곳에서 비킨다(외부 리뷰 12-13, ko 4525dd6).
          // 비킨 만큼은 안쪽 MediaQuery 에서 빼 화면의 SafeArea 가 두 번 더하지 않게. 세로 폰·아이패드는 좌우가 0 이라 그대로.
          if (mq.padding.left > 0 || mq.padding.right > 0) {
            body = ColoredBox(
              color: AppColors.cal,
              child: Padding(
                padding: EdgeInsets.only(left: mq.padding.left, right: mq.padding.right),
                child: MediaQuery.removePadding(context: context, removeLeft: true, removeRight: true, child: body),
              ),
            );
          }
          // 아랍어·페르시아어 화면은 오른쪽에서 왼쪽으로(12-21) — 대화상자·메뉴도 이 아래라 함께 바뀐다
          return Directionality(textDirection: UiLang.isRtl(lang) ? TextDirection.rtl : TextDirection.ltr, child: body);
        },
        // 화면 언어를 아직 안 골랐으면 먼저 고른다(처음 한 번, 그 뒤에는 프로필 설정에서).
        home: !UiLang.chosen ? const _FirstLang() : (syncFirst && !SyncScreen.passed ? const SyncScreen(next: MainScreen()) : const MainScreen()),
      ),
    );
  }
}

/// 처음 켰을 때 화면 언어 고르기 → 홈.
class _FirstLang extends StatelessWidget {
  const _FirstLang();
  @override
  Widget build(BuildContext context) => UiLangSelectScreen(
      onDone: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const MainScreen())));
}
