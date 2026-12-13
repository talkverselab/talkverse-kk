import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/theme.dart';
import 'package:kk_app/widgets/l0_map.dart';

/// L0 지도 — 20개 언어 중 가장 긴 장소 이름으로도 이름표가 다른 핀·이름표에 닿지 않는지(외부 리뷰 12-13: 이름표 겹침 금지).
void main() {
  final raw = jsonDecode(File('assets/data/map_places.json').readAsStringSync()) as Map<String, dynamic>;
  final longest = <String, String>{};
  // 시험 글꼴은 글자마다 네모 한 칸(실제 글꼴보다 1.5~2배 넓음)이라 넉넉한 시험이다. 붙는 기호가 있는 글자(미얀마·크메르·라오·타이·데바나가리)는
  // 기호까지 한 칸씩 세어 실제와 동떨어지게 길어져 빼고, 시뮬레이터 컷으로 따로 본다(12-13 my·km 컷).
  for (final f in Directory('data/i18n/tr').listSync().whereType<File>().where((f) => f.path.endsWith('.json') && !RegExp(r'/(my|km|lo|th|hi)\.json$').hasMatch(f.path))) {
    final s = (jsonDecode(f.readAsStringSync()) as Map<String, dynamic>)['s'] as Map<String, dynamic>;
    for (final p in (raw['places'] as List).cast<Map<String, dynamic>>()) {
      final v = s[p['name']] as String? ?? '';
      if (v.length > (longest[p['id']] ?? '').length) longest[p['id'] as String] = v;
    }
  }
  final places = L0Place.parse(jsonEncode({
    ...raw,
    'places': [for (final p in (raw['places'] as List).cast<Map<String, dynamic>>()) {...p, 'name': longest[p['id']]}],
  }));

  // 진짜 글자 너비로 재려고 맥의 Arial Bold 를 기본 글꼴 이름들에 얹는다(없는 기계면 네모 글꼴 그대로 — 더 엄격)
  setUpAll(() async {
    final f = File('/System/Library/Fonts/Supplemental/Arial Bold.ttf');
    if (!f.existsSync()) return;
    final bytes = f.readAsBytesSync();
    for (final fam in ['FlutterTest', 'Roboto', 'Pretendard']) {
      await (FontLoader(fam)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final w in [320.0, 390.0, 744.0]) {
    testWidgets('이름표 겹침 없음 at $w', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(w, 900);
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: Align(alignment: Alignment.topCenter, child: L0PlaceMap(places: places, done: const {}, total: const {}, onTap: (_) {}))))));
      await t.pump();
      expect(t.takeException(), isNull);
      Rect r(String k) => t.getRect(find.byKey(ValueKey(k)));
      for (final a in places) {
        final la = r('l0-label-${a.id}').deflate(1);
        expect(r('l0-circle-${a.id}').width, greaterThanOrEqualTo(43.99));
        for (final b in places.where((b) => b != a)) {
          expect(la.overlaps(r('l0-circle-${b.id}')), isFalse, reason: '${a.id} 이름표 ↔ ${b.id} 핀 (${longest[a.id]})');
          expect(la.overlaps(r('l0-label-${b.id}')), isFalse, reason: '${a.id} 이름표 ↔ ${b.id} 이름표');
        }
      }
    });
  }
}
