import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/cliff.dart';
import 'package:kk_app/screens/sense_course_screen.dart';
import 'package:kk_app/services/usage.dart';

void main() {
  test('화면 목록 — ID 꼴·겹침 없음·무료/유료 경계', () {
    final j = json.decode(File('tool/usage_catalog.json').readAsStringSync()) as Map<String, dynamic>;
    final pages = (j['pages'] as List).cast<Map<String, dynamic>>();
    final re = RegExp(r'^[\w./:#-]{1,120}$');
    expect(pages.every((p) => re.hasMatch(p['page'] as String) && ['free', 'pro'].contains(p['tier'])), isTrue);
    expect({for (final p in pages) p['page']}.length, pages.length);
    expect(pages.where((p) => (p['page'] as String).startsWith('conv/')).length, 60);
    String? tier(String id) => pages.where((p) => p['page'] == id).firstOrNull?['tier'] as String?;
    expect(tier('conv/r1_survival_a1'), 'free');
    expect(tier('conv/r2_love_a3'), 'pro');
    // 앱 묶음 커리큘럼의 무료 급 수와 목록의 무료 급이 같다(S1~S5)
    final sense = pages.where((p) => (p['page'] as String).startsWith('sense/'));
    expect({for (final p in sense) if (p['tier'] == 'free') (p['title'] as String).split(' ').first}, {'S1', 'S2', 'S3', 'S4', 'S5'});
  });

  test('표기 — 절벽 L0A·L0B·L1~L3, 언어감각 S, 환불 문구', () {
    expect([for (var i = 1; i <= 5; i++) cliffLabel('R$i')], ['L0A', 'L0B', 'L1', 'L2', 'L3']);
    expect(cliffLabel('C'), 'C');
    expect(regionOf(1), 'R1'); // 내부 키는 그대로
    expect(senseLabel('L10'), 'S10');
    expect(Usage.refundLine(), contains('${Usage.refundCutPct}%'));
  });
}
