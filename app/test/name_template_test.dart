import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/ui_lang.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 이름이 든 문장(「{name}이 …」)이 고른 화면 언어로 나오는가 — 영어 뜻풀이에 같은 틀이 있어도(uk 12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, String> named(String code) => {
        for (final f in Directory('data/i18n/content_tr/$code').listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
          for (final e in (json.decode(f.readAsStringSync()) as Map<String, dynamic>).entries)
            if (e.key.contains('{name}')) e.key: '${e.value}',
      };

  test('이름이 든 문장은 모든 화면 언어에서 그 언어로', () async {
    final dir = Directory.systemTemp.createTempSync('kkname');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    void put(String c) => File('${dir.path}/kk_i18n_content_$c.json').writeAsStringSync(json.encode({
          's': <String, String>{},
          't': [for (final e in named(c).entries) [e.key.replaceAll('{name}', '{0}'), e.value.replaceAll('{name}', '{0}')]],
        }));
    put('en'); // 기기에 남은 옛 영어 묶음에는 틀이 있다
    for (final (c, _, _) in UiLang.langs.where((l) => l.$1 != 'ko')) {
      final want = named(c);
      expect(want.length, greaterThan(40), reason: c);
      if (c != 'en') put(c);
      await UiLang.set(c);
      for (final e in want.entries) {
        expect(UiLang.tr(e.key.replaceAll('{name}', 'Mina')).replaceAll('Mina', '{name}'), e.value, reason: '$c ${e.key}');
      }
    }
  });

  test('영어 화면 문구 묶음에 이름 틀이 모두 있다(영어 뜻풀이 묶음에서는 뺐다)', () {
    final ui = json.decode(File('assets/data/i18n/en.json').readAsStringSync()) as Map<String, dynamic>;
    final t = {for (final e in ui['t'] as List) e[0]};
    for (final ko in named('en').keys) {
      expect(t.contains(ko.replaceAll('{name}', '{0}')) || (ui['s'] as Map).containsKey(ko), isTrue, reason: ko);
    }
  });
}
