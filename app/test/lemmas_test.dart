import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/data/db/app_database.dart';
import 'package:kk_app/data/db/seed_loader.dart';
import 'package:kk_app/main.dart';
import 'package:kk_app/data/kk_affixes.dart' show splitWords;
import 'package:kk_app/services/dialogue_service.dart';
import 'package:kk_app/services/word_lookup.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 문장 속 낱말을 눌렀을 때 엉뚱한 뜻이 나오지 않는다(uk 12-26 WORDCHECK2) — 뜻은 원고의 기본형으로만 잇는다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  String plain(String tl) => tl.replaceAllMapped(RegExp(r'\{([^|{}]*)\|\d+\}'), (m) => m[1]!);
  Iterable<Map<String, dynamic>> lines(Object? d) sync* {
    if (d is Map<String, dynamic>) {
      if (d['tl'] is String && d.containsKey('ko')) yield d;
      for (final v in d.values) {
        yield* lines(v);
      }
    } else if (d is List) {
      for (final v in d) {
        yield* lines(v);
      }
    }
  }

  final files = [
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>())
      if (RegExp(r'/R\d/.*\.json$').hasMatch(f.path)) f,
    File('assets/data/grammar/sense_course.json'),
  ];
  final all = [for (final f in files) ...lines(jsonDecode(f.readAsStringSync()))];
  final src = {
    for (final l in File('data/lemmas.tsv').readAsLinesSync().where((l) => l.isNotEmpty && !l.startsWith('#')))
      l.split('\t')[0]: {for (final p in l.split('\t')[1].split(' ')) p.split('=')[0]: p.split('=')[1]},
  };

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    appDb = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(appDb).seedIfNeeded();
  });
  tearDownAll(() => appDb.close());

  test('모든 문장의 낱말에 기본형이 있고, 앱이 잇는 낱말이 그 기본형과 같다', () async {
    expect(all.length, greaterThan(600));
    final table = {for (final w in await appDb.select(appDb.words).get()) w.word.toLowerCase()};
    for (final t in all) {
      final tl = plain('${t['tl']}');
      final want = src[tl];
      expect(want, isNotNull, reason: 'data/lemmas.tsv 에 없는 문장 — 더한 뒤 tools/lemmas.py: $tl');
      final got = await wordsInText(tl, lemmas: lemmasOf(t));
      for (final w in splitWords(tl.replaceAll(RegExp(r'\{[a-z_]+\}'), '')).where((w) => w.length >= 2)) {
        final base = want![w.toLowerCase()];
        expect(base, isNotNull, reason: '$w | $tl');
        if (!table.contains(base!.toLowerCase())) {
          expect(got[w]?.word, isNull, reason: '$w 는 단어장에 없는 말인데 뜻이 나옴 | $tl');
        } else {
          expect(got[w]?.word.toLowerCase(), base.toLowerCase(), reason: '$w | $tl');
        }
      }
    }
  });

  test('짐작으로 엉뚱한 뜻을 잇지 않는다', () async {
    final hit = await wordsInText('Екі мәнті алты жүз теңге', lemmas: const [('теңге', '*теңге', '')]);
    expect(hit.keys, ['жүз']);
    final all = await wordsInText('Үйден барамын', lemmas: const [('Үйден', 'үй', ''), ('барамын', 'бару', '')]);
    expect([for (final r in all.values) r.word], ['үй', 'бару']);
  });

  test('번역 묶음의 열쇠는 모두 한국어 — 이미 옮긴 글자를 다시 찾지 않는다', () {
    for (final f in Directory('assets/data/i18n').listSync().whereType<File>()) {
      final s = (jsonDecode(f.readAsStringSync()) as Map)['s'] as Map;
      expect(s.keys.where((k) => !RegExp('[가-힣ㄱ-ㅎㅏ-ㅣ]').hasMatch('$k')), isEmpty, reason: f.path);
    }
  });
}
