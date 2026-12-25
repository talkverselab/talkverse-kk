import 'package:flutter/foundation.dart' show ValueListenable;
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

  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면). 없으면 [syncFirst] 를 그대로 쓴다.
  final ValueListenable<bool?>? startup;
  const GermanUniverseApp({super.key, this.syncFirst = false, this.startup});

  static Widget _open(bool sync) => sync && !SyncScreen.passed ? const SyncScreen(next: FirstLangGate()) : const FirstLangGate();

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
          return body;
        },
        // 첫 실행 = 그림 내려받기 → 화면 언어 → 홈(전 언어 공통 12-08). 언어를 먼저 고르면 내려받기를 건너뛰는 일이 있었다(12-25).
        home: startup == null
            ? _open(syncFirst)
            : ValueListenableBuilder<bool?>(valueListenable: startup!, builder: (_, sync, _) => sync == null ? const StartingScreen() : _open(sync)),
      ),
    );
  }
}

/// 켤 때 할 일을 하는 동안 바로 보이는 시작 화면 — 언어 이름과 도는 표시만.
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.washi,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Қазақша', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            SizedBox(height: 24),
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.muted)),
          ]),
        ),
      );
}

/// 화면 언어를 아직 안 골랐으면 고르기(처음 한 번), 골랐으면 홈.
class FirstLangGate extends StatefulWidget {
  const FirstLangGate({super.key});
  @override
  State<FirstLangGate> createState() => _FirstLangGateState();
}

class _FirstLangGateState extends State<FirstLangGate> {
  @override
  Widget build(BuildContext context) => UiLang.chosen ? const MainScreen() : UiLangSelectScreen(onDone: () => setState(() {}));
}
