import 'ui_lang.dart';

export 'ui_lang.dart';

/// 화면 문구 — 고른 화면 언어(UiLang)로. 표에 없으면 한국어 그대로.
/// 2026-12-03: 옛 4개 언어 사전(l10n_dict.dart)을 없애고 번역 묶음 `assets/data/i18n/<코드>.json`(서버 원고)로 옮겼다.
String tr(String ko) => UiLang.tr(ko);

/// 보간 문구 — 틀의 `{0}`, `{1}`… 자리에 값을 채운다. 틀째로 번역한 뒤 채운다.
/// 예) trf('{0}단계 · 문장당 {1}초', [stage, sec])
String trf(String template, List<Object?> args) {
  var s = UiLang.tr(template);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}

/// 학습자 모국어 쪽 줄의 이름표 — 한국어 화면은 「한국어」, 다른 화면 언어에서는 「번역」(그 줄이 그 언어 번역으로 나오므로).
/// 2026-12-08 uk 판정 결함 ①: 번역 화면에서 "Korean" 으로 보이던 것.
String trMeaningLabel() => UiLang.code == 'ko' ? '한국어' : tr('번역');
