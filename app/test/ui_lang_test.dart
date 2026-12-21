import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/l10n.dart';

void main() {
  test('한국어일 때는 그대로', () {
    expect(UiLang.tr('저장'), '저장');
    expect(trf('{0}편 남음', [3]), '3편 남음');
  });
  test('한글이 없으면 그대로', () {
    expect('Сәлем'.tr, 'Сәлем');
  });
  test('가르치는 말(카자흐어)은 화면 언어 목록에 없고 베트남어가 있다', () {
    expect(UiLang.langs.any((l) => l.$1 == 'kk'), isFalse);
    expect(UiLang.langs.any((l) => l.$1 == 'vi'), isTrue);
    expect(UiLang.langs.length, 29);
  });
  test('12-21 추가 8개는 끝에, 아랍어·페르시아어만 RTL', () {
    expect(UiLang.langs.first.$1, 'ko');
    expect(UiLang.langs.map((l) => l.$1).skip(21).toList(), ['zh-Hans', 'ru', 'tr', 'pl', 'hu', 'el', 'ar', 'fa']);
    expect(UiLang.langs.map((l) => l.$1).where(UiLang.isRtl).toList(), ['ar', 'fa']);
    expect(arrowFwd, '→');
  });
}
