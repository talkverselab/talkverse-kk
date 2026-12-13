import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/theme.dart';
import 'package:kk_app/screens/l0_course_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final all = L0Data.parse(File('assets/data/sentences/kk_l0_sentences.json').readAsStringSync());

  test('L0 자료 — 200문장·하루 20·독음과 뜻·겹침 없음', () {
    expect(all.length, 200);
    expect(L0Data.dayCount(all), 10);
    expect(all.every((s) => s.kk.isNotEmpty && s.rd.isNotEmpty && s.ko.isNotEmpty), isTrue);
    expect({for (final s in all) s.kk}.length, all.length);
    expect(L0Data.day(all, 2).first.set, 'l0_d02');
    expect(L0Data.day(all, 2).first.turn, 1); // 음성 = (묶음 id, 묶음 안 차례)
    expect(L0Data.before(all, 3).length, 40);
    expect(l0Praise(10), contains('괜찮아요')); // 낮아도 칭찬만
  });

  test('L0 상황 묶음 — 200문장 한 번씩, 장소 10곳 모두 쓰임, 음성 묶음·차례는 그대로', () {
    final bs = L0Data.parseBundles(File('assets/data/sentences/kk_l0_bundles.json').readAsStringSync(), all);
    final ids = [for (final b in bs) ...b.items.map((x) => x.id)];
    expect(ids.length, 200);
    expect(ids.toSet().length, 200);
    expect(bs.every((b) => b.items.length >= 8 && b.items.length <= 14), isTrue);
    final places = RegExp(r'"id": "([a-z]+)"').allMatches(File('assets/data/map_places.json').readAsStringSync()).map((m) => m[1]).toSet();
    expect(bs.map((b) => b.place).toSet(), places);
    expect(bs.first.items.first.set, 'l0_d01'); // 음성 = 원래 날 묶음 id
    expect(L0Data.beforeBundle(bs, 3).length, bs[0].items.length + bs[1].items.length);
  });

  testWidgets('누적 복습 — 뒤집고 아는 문장만 체크 → 달성률', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 700);
    addTearDown(t.view.reset);
    int? got;
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => got = await Navigator.of(c).push<int>(MaterialPageRoute(builder: (_) => L0ReviewScreen(items: all.take(2).toList()))),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('l0-flip')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-known')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-flip')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-unknown')));
    await t.pump();
    expect(find.textContaining('50%'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('l0-review-done')));
    await t.pumpAndSettle();
    expect(got, 50);
  });
}
