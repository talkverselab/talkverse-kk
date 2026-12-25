import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/data/db/app_database.dart';
import 'package:kk_app/data/db/seed_loader.dart';
import 'package:kk_app/data/word_renames.dart';
import 'package:kk_app/main.dart';
import 'package:kk_app/services/art_service.dart';
import 'package:kk_app/services/memorized_store.dart';
import 'package:kk_app/services/word_lookup.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 단어표 철자를 고친 뒤에도 외운 표시·동사 기록·그림·문장 찾기가 이어진다(2026-12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('옛 글자의 기록·그림이 새 글자로 이어짐', () async {
    SharedPreferences.setMockInitialValues({
      'kk_memorized_words': ['шықу', 'көр', 'су'],
      'art_manifest_kk_at': DateTime.now().millisecondsSinceEpoch,
      'art_manifest_kk_v1': jsonEncode({
        'base': 'https://x/',
        'items': [
          {'word': 'шықу', 'rank': 63, 'key_512': 'exit.webp'},
          {'word': 'көр', 'rank': 412, 'key_512': 'grave.webp'},
        ],
      }),
    });
    appDb = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() => appDb.close());
    await appDb.into(appDb.verbProgress).insert(VerbProgressCompanion.insert(infinitive: 'тапу', known: const Value(true)));
    await SeedLoader(appDb).seedIfNeeded();

    final words = {for (final w in await appDb.select(appDb.words).get()) w.word};
    expect(words.length, 1182);
    expect(kWordRespelled.keys.where(words.contains), isEmpty);
    expect(kWordMerged.keys.where(words.contains), isEmpty);
    expect(kWordRespelled.values.where((w) => !words.contains(w)), isEmpty);
    expect(kWordMerged.values.where((w) => !words.contains(w)), isEmpty);
    expect((await appDb.select(appDb.verbProgress).get()).single.infinitive, 'табу');

    await MemorizedStore.load();
    expect(['шығу', 'көру', 'су'].every(MemorizedStore.contains), isTrue);
    expect(MemorizedStore.contains('шықу'), isFalse);

    expect(await ArtService.instance.urlFor('шығу', rank: 63), 'https://x/exit.webp');
    expect(await ArtService.instance.urlInText('Жеп көр.'), isNull, reason: '「먹어 봐」에 무덤 그림이 나오면 안 된다');

    final hit = await wordsInText('Жеп көр. Мені тыңда. Мен таптым. Қолын ұстап.');
    expect(hit['көр']?.word, 'көру');
    expect(hit['тыңда']?.word, 'тыңдау');
    expect(hit['таптым']?.word, 'табу');
    expect(hit['Қолын']?.word, 'қол');
  });

  test('주제 단어·동사표에도 옛 글자가 없다', () {
    final old = {...kWordRespelled.keys, ...kWordMerged.keys, 'топас'};
    final t = jsonDecode(File('assets/data/vocab/travel_words.json').readAsStringSync()) as Map;
    final tx = [for (final h in t['themes']) for (final s in h['sections']) for (final w in s['words']) w['tx']];
    expect(tx.where(old.contains), isEmpty);
    final v = jsonDecode(File('assets/data/grammar/verbs_core.json').readAsStringSync()) as Map;
    expect([for (final x in v['verbs']) x['inf']].where(old.contains), isEmpty);
  });
}
