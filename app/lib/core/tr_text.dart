import 'package:flutter/material.dart' as m;

import 'ui_lang.dart';

export 'ui_lang.dart';

/// 화면 언어를 따라가는 Text — material 의 Text 를 가리고 쓴다(`hide Text`).
/// 한국어 문장은 [UiLang.tr] 로 옮기고, 그 밖의 글자(베트남어 등)는 그대로 둔다.
class Text extends m.StatelessWidget {
  const Text(
    String this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : textSpan = null;

  const Text.rich(
    m.InlineSpan this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : data = null;

  final String? data;
  final m.InlineSpan? textSpan;
  final m.TextStyle? style;
  final m.StrutStyle? strutStyle;
  final m.TextAlign? textAlign;
  final m.TextDirection? textDirection;
  final m.Locale? locale;
  final bool? softWrap;
  final m.TextOverflow? overflow;
  final m.TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final m.TextWidthBasis? textWidthBasis;
  final m.TextHeightBehavior? textHeightBehavior;
  final m.Color? selectionColor;

  static m.InlineSpan _span(m.InlineSpan s) {
    if (s is! m.TextSpan) return s;
    final t = s.text, c = s.children;
    if ((t == null || UiLang.show(t) == t) && c == null) return s;
    return m.TextSpan(
      text: t == null ? null : UiLang.show(t),
      children: c?.map(_span).toList(),
      style: s.style,
      recognizer: s.recognizer,
      mouseCursor: s.mouseCursor,
      onEnter: s.onEnter,
      onExit: s.onExit,
      semanticsLabel: s.semanticsLabel,
      locale: s.locale,
      spellOut: s.spellOut,
    );
  }

  // 뜻풀이 묶음을 뒤늦게 받으면(화면 언어를 바꾼 직후) 이미 그린 글도 다시 옮긴다(uk 리뷰 12-10 ③).
  @override
  m.Widget build(m.BuildContext context) => UiLang.code == 'ko'
      ? _build(context)
      : m.ValueListenableBuilder<int>(valueListenable: UiLang.revision, builder: (c, _, _) => _build(c));

  m.Widget _build(m.BuildContext context) {
    final d = data;
    if (d != null) {
      return m.Text(UiLang.show(d),
          style: style, strutStyle: strutStyle, textAlign: textAlign, textDirection: textDirection, locale: locale, softWrap: softWrap,
          overflow: overflow, textScaler: textScaler, maxLines: maxLines, semanticsLabel: semanticsLabel, textWidthBasis: textWidthBasis,
          textHeightBehavior: textHeightBehavior, selectionColor: selectionColor);
    }
    return m.Text.rich(UiLang.code == 'ko' ? textSpan! : _span(textSpan!),
        style: style, strutStyle: strutStyle, textAlign: textAlign, textDirection: textDirection, locale: locale, softWrap: softWrap,
        overflow: overflow, textScaler: textScaler, maxLines: maxLines, semanticsLabel: semanticsLabel, textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior, selectionColor: selectionColor);
  }
}
