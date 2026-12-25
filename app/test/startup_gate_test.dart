import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/embed_env.dart';
import 'package:kk_app/core/ui_lang.dart';
import 'package:kk_app/data/db/seed_loader.dart';
import 'package:kk_app/embed.dart';
import 'package:kk_app/main.dart';
import 'package:kk_app/screens/sync_screen.dart';
import 'package:kk_app/screens/ui_lang_select_screen.dart';
import 'package:kk_app/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 답이 영영 안 오는 서버(느린 망).
class _Stuck extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _StuckClient();
}

class _StuckClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) => url.path.contains('manifest') ? Future.error(const SocketException('끊김')) : Completer<HttpClientRequest>().future;
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => Completer<HttpClientRequest>().future;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// 켤 때 할 일(서버 확인·낱말 채우기)이 끝나지 않아도 첫 화면은 바로 그려지고, 끝나면 다음 화면으로 넘어간다(12-25).
void main() {
  testWidgets('시작 일이 끝나기 전에는 시작 화면, 끝나면 내려받기 화면', (t) async {
    UiLang.chosen = false;
    SyncScreen.passed = false;
    final st = ValueNotifier<bool?>(null);
    await t.pumpWidget(GermanUniverseApp(startup: st));
    expect(find.byType(StartingScreen), findsOneWidget);
    st.value = true;
    await t.pump();
    expect(find.byType(StartingScreen), findsNothing);
    expect(find.byType(SyncScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('서버 원고는 3초까지만 기다린다', () => expect(ScriptSync.startupWait, const Duration(seconds: 3)));

  testWidgets('통합 앱(embedded) — 서버가 답이 없어도 embedInit 이 바로 끝나 시작 화면이 나오고, 낱말을 채운 뒤 넘어간다', (t) async {
    final dir = Directory.systemTemp.createTempSync('kk_embed');
    final m = t.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    // 통합 앱의 에셋 자리(packages/kk_app/assets/…)를 이 저장소의 파일로 잇는다
    final asked = <String>[];
    m.setMockMessageHandler('flutter/assets', (msg) async {
      final key = Uri.decodeFull(utf8.decode(msg!.buffer.asUint8List(msg.offsetInBytes, msg.lengthInBytes)));
      asked.add(key);
      if (!key.startsWith('packages/kk_app/')) return null;
      final f = File(stripAssetPrefix(key));
      return f.existsSync() ? ByteData.sublistView(f.readAsBytesSync()) : null;
    });
    SharedPreferences.setMockInitialValues({});
    SyncScreen.passed = false;
    final old = HttpOverrides.current;
    HttpOverrides.global = _Stuck();
    addTearDown(() {
      HttpOverrides.global = old;
      m.setMockMessageHandler('flutter/assets', null);
      Embed.embedded = false;
      Embed.onSwitchLanguage = null;
      UiLang.chosen = true;
    });

    await t.runAsync(() async {
      final w = Stopwatch()..start();
      await embedInit(embedded: true);
      expect(w.elapsed, lessThan(const Duration(seconds: 2)), reason: '서버를 기다리면 안 된다');
    });
    await t.pumpWidget(embedApp(onSwitchLanguage: () {}));
    expect(find.byType(StartingScreen), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.runAsync(() async {
      for (var i = 0; i < 80 && find.byType(StartingScreen).evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await t.pump();
      }
      expect(await SeedLoader(appDb).wordCount(), greaterThan(1000));
      expect(await SeedLoader(appDb).turnCount(), greaterThan(100));
    });
    expect(find.byType(StartingScreen), findsNothing);
    expect(find.byType(UiLangSelectScreen), findsOneWidget); // 그림 목록을 못 받았으니 내려받기는 건너뛴다
    expect(asked.where((k) => k.startsWith('assets/')), isEmpty);
    expect(t.takeException(), isNull);
    await t.runAsync(() => appDb.close());
    dir.deleteSync(recursive: true);
  });
}
