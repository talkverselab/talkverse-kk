import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/ui_lang.dart';
import 'package:kk_app/data/kk_affixes.dart';
import 'package:kk_app/services/chunk_index_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 화면 언어로 뜻 찾기, 접사 짧은 뜻(uk 12-26 WORDCHECK2 아·자).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('모든 화면 언어: 보이는 뜻으로 문장을 찾고, 접사 짧은 뜻이 한국어로 남지 않는다', () async {
    final dir = Directory.systemTemp.createTempSync('kksearch');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    const s = IndexedSentence('Мен шай ішемін.', '', '저는 차를 마셔요.', '', 'female');
    for (final (c, _, _) in UiLang.langs.where((l) => l.$1 != 'ko')) {
      File('${dir.path}/kk_i18n_content_$c.json').writeAsStringSync(json.encode({
        's': {'저는 차를 마셔요.': 'Zq $c Tea'},
      }));
      await UiLang.set(c);
      expect(ChunkIndexService.meaningHits(const [s], '$c tea').single.sentences.single.tl, s.tl, reason: c);
      expect(ChunkIndexService.meaningHits(const [s], 'xxxx'), isEmpty);
      for (final a in kKkAffixes) {
        expect(UiLang.tr(a.ko).split(' / ').first, isNot(matches(RegExp('[가-힣]'))), reason: '$c ${a.ko}');
      }
    }
    await UiLang.set('ko');
    expect(ChunkIndexService.meaningHits(const [s], 'tea'), isEmpty);
  });
}
