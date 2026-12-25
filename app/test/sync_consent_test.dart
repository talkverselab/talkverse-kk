import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/embed_env.dart';
import 'package:kk_app/screens/sync_screen.dart';
import 'package:kk_app/services/content_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 앱의 서버 주소를 이 시험의 로컬 서버로 돌린다.
class _ToLocal extends HttpOverrides {
  final int port;
  _ToLocal(this.port);
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(super.createHttpClient(context), port);
}

class _Client implements HttpClient {
  final HttpClient real;
  final int port;
  _Client(this.real, this.port);
  @override
  Future<HttpClientRequest> getUrl(Uri url) => real.getUrl(Uri(scheme: 'http', host: '127.0.0.1', port: port, path: url.path, query: url.hasQuery ? url.query : null));
  @override
  void close({bool force = false}) => real.close(force: force);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// 그림은 「지금 받기」를 누르기 전에는 받지 않고, 「나중에」는 정말 멈추며, 설정에서 이어 받는다(사용자 지시 2026-12-25). 통합 앱 방식(embedded)으로 돈다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('묻기 전에는 안 받음 → 나중에 = 멈춤·다시 안 물음 → 설정에서 받다 멈추고 이어 받기', (t) async {
    Embed.embedded = true;
    addTearDown(() => Embed.embedded = false);
    final dir = Directory.systemTemp.createTempSync('kk_consent');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);

    const total = 40;
    var images = 0;
    var gate = Completer<void>();
    final server = (await t.runAsync(() => HttpServer.bind('127.0.0.1', 0)))!;
    await t.runAsync(() async => server.listen((r) async {
      if (r.uri.path.endsWith('/scene/manifest')) {
        r.response.write('{"items":[]}');
      } else if (r.uri.path.endsWith('/manifest')) {
        r.response.write(json.encode({'items': [for (var i = 0; i < total; i++) {'key_512': 'words/$i.jpg?v=a'}]}));
      } else {
        images++;
        await gate.future;
        r.response.write('x');
      }
      await r.response.close();
    }));
    addTearDown(() => t.runAsync(() => server.close(force: true)));
    final old = HttpOverrides.current;
    HttpOverrides.global = _ToLocal(server.port);
    addTearDown(() => HttpOverrides.global = old);
    Future<void> settle([int ms = 300]) async {
      await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    final sync = ContentSync.instance;
    expect(await t.runAsync(sync.init), isTrue); // 처음 = 물어야 한다
    await t.pumpWidget(const MaterialApp(home: SyncScreen(next: Text('HOME'))));
    await settle();
    expect(find.text('그림 40장 · 약 1MB'), findsOneWidget);
    expect(images, 0, reason: '누르기 전에는 받지 않는다');
    // 작은 화면에서도 넘치지 않는다
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    await t.pump();
    expect(t.takeException(), isNull);
    t.view.reset();
    await t.pump();

    await t.runAsync(() => t.tap(find.text('나중에')));
    await settle();
    expect(find.text('HOME'), findsOneWidget);
    expect(images, 0);
    expect(await t.runAsync(sync.init), isFalse, reason: '같은 그림이면 다시 묻지 않는다');

    // 설정에서 열어 받다가 그만두면 멈춘다
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(key: UniqueKey(), navigatorKey: nav, home: const Text('SET')));
    unawaited(nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const SyncScreen())));
    await settle();
    await t.runAsync(() => t.tap(find.text('지금 받기')));
    await settle();
    expect(images, 6); // 한 번에 여섯 장
    await t.runAsync(() => t.tap(find.text('그만 받기')));
    await settle();
    gate.complete();
    await settle(600);
    expect(find.text('SET'), findsOneWidget);
    expect(images, 6, reason: '그만두면 더 받지 않는다');
    expect(sync.missing, total); // 받던 여섯 장도 바로 끊는다

    // 이어 받으면 나머지만 받고 저절로 닫힌다
    gate = Completer<void>()..complete();
    unawaited(nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const SyncScreen())));
    await settle();
    expect(find.textContaining('그림 40장'), findsOneWidget);
    await t.runAsync(() => t.tap(find.text('지금 받기')));
    for (var i = 0; i < 20 && sync.missing > 0; i++) {
      await settle(200);
    }
    await settle();
    expect(sync.missing, 0);
    expect(images, 6 + total);
    expect(find.text('SET'), findsOneWidget);
    expect(find.byType(SyncScreen), findsNothing);
  });

  test('화면 문구는 번역 묶음 20개에 모두 있다', () {
    final src = File('lib/screens/sync_screen.dart').readAsStringSync();
    final keys = {'남은 그림 {0}장 · 약 {1}MB', for (final m in RegExp(r"trf?\('([^']+)'").allMatches(src)) m[1]!};
    expect(keys.length, greaterThan(12));
    final files = Directory('assets/data/i18n').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
    expect(files.length, 20);
    for (final f in files) {
      final s = (json.decode(f.readAsStringSync()) as Map)['s'] as Map;
      expect([for (final k in keys) if (s[k] == null) k], isEmpty, reason: f.path);
    }
  });
}
