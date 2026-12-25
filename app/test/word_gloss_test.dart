import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

/// 단어표의 모든 뜻이 20개 화면 언어로 옮겨져 있고, 글자가 같은 다른 말(шай 차·көлік 차)의 번역이 갈려 있다(2026-12-26).
void main() {
  final rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false)
      .convert(File('assets/data/freq/kk_words.csv').readAsStringSync().replaceAll('\r', ''))
      .skip(1)
      .where((r) => r.length > 6);
  final fix = jsonDecode(File('data/i18n/word_fix.json').readAsStringSync()) as Map<String, dynamic>;

  test('뜻 번역이 빠진 낱말 0', () {
    final langs = Directory('data/i18n/content_tr').listSync().whereType<Directory>().toList();
    expect(langs.length, 20);
    for (final d in langs) {
      final tr = {for (final f in d.listSync().whereType<File>()) ...jsonDecode(f.readAsStringSync()) as Map<String, dynamic>};
      final miss = [for (final r in rows) if ('${tr[r[3]] ?? ''}'.isEmpty || RegExp('[가-힣]').hasMatch('${tr[r[3]]}')) r[1]];
      expect(miss, isEmpty, reason: d.path);
      for (final e in fix.entries.where((e) => e.key != '_')) {
        final v = (e.value as Map)[d.path.split('/').last]; // 그 언어만 다르게 쓰는 낱말은 일부 언어만 있다
        expect(v == null || '$v'.trim().isNotEmpty, isTrue, reason: '${e.key} ${d.path}');
      }
    }
  });

  test('같은 글자 다른 말은 한국어 뜻부터 다르다', () {
    final ko = {for (final r in rows) r[1]: r[3]};
    expect(ko['шай'], isNot(ko['көлік']));
    expect((fix['шай'] as Map)['en'], 'tea');
    expect((fix['көлік'] as Map)['en'], 'vehicle');
    expect((fix['ат'] as Map)['en'], startsWith('horse'));
  });
}
