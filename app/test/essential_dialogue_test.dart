import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/services/dialogue_service.dart';

/// 토크버스 필수 회화(uk 12-14) — 편 파일의 series 로만 정해진다(편 id 를 코드에 박지 않음). 서버 원고에서 series 를 빼면 내려간다.
void main() {
  final files = Directory('assets/data/dialogues/R1').listSync(recursive: true).whereType<File>().where((f) => f.path.contains('/tv_')).toList();

  test('필수 편(10) — series·무료·14줄 안팎·대사와 독음', () {
    expect(files.length, 10);
    for (final f in files) {
      final d = Dialogue.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      expect(d.series, '토크버스 필수 회화');
      expect(d.essential, isTrue);
      expect(d.free, isTrue);
      expect(d.turns.length, inInclusiveRange(12, 16));
      expect(d.turns.every((t) => t.tl.isNotEmpty && t.rd.isNotEmpty && t.ko.isNotEmpty), isTrue);
    }
  });

  test('series 를 빼면 필수가 아니다', () {
    final j = jsonDecode(files.first.readAsStringSync()) as Map<String, dynamic>..remove('series');
    expect(Dialogue.fromJson(j).essential, isFalse);
  });

  test('이름표 — 모든 회화의 상대 이름이 이름 표에 있어 키릴 글자로 남지 않는다', () {
    final all = Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => RegExp(r'/R\d/.*\.json$').hasMatch(f.path));
    for (final f in all) {
      final d = Dialogue.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      for (final sp in d.speakers.keys.where((k) => k != 'A')) {
        expect(RegExp(r'[\u0400-\u04FF]').hasMatch(d.speakerLabel(sp)), isFalse, reason: '${d.id} $sp ${d.speakers[sp]}');
      }
    }
  });
}
