import 'dart:convert';

import 'package:flutter/material.dart' hide Text;

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/tr_text.dart';
import '../services/script_sync.dart';

/// 동네 지도의 장소 하나 — `assets/data/map_places.json`(서버 원고가 있으면 그것). 자리(0~1) = 그림 지도 위 ix·iy.
/// 본보기 = 한국어앱 `features/l0/l0_map.dart`(uk L0_MAP_GUIDE, 2026-12-13). 핀 자리는 모든 나라 지도가 같다 — 옮기지 않는다.
class L0Place {
  final String id, name, emoji;
  final double x, y;
  const L0Place(this.id, this.name, this.emoji, this.x, this.y);

  static List<L0Place> parse(String raw) => [
    for (final p in ((jsonDecode(raw) as Map<String, dynamic>)['places'] as List).cast<Map<String, dynamic>>())
      L0Place(
        p['id'] as String,
        p['name'] as String,
        p['emoji'] as String? ?? '📍',
        ((p['ix'] ?? p['x']) as num).toDouble(),
        ((p['iy'] ?? p['y']) as num).toDouble(),
      ),
  ];

  static Future<List<L0Place>>? _f;
  static int _rev = 0;
  static Future<List<L0Place>> load() {
    if (_rev != ScriptSync.instance.rev) _f = null;
    _rev = ScriptSync.instance.rev;
    return _f ??= ScriptSync.instance.load('map_places.json').then(parse).catchError((Object _) => const <L0Place>[]);
  }
}

/// L0 상황 지도 — 카자흐 동네 그림(assets/images/map/l0_town.jpg, 서버 art/map/kk) 위에 장소 핀. 핀을 누르면 [onTap].
/// 핀은 44 이상. 이름표는 재어 보고 아래 → 오른쪽 → 왼쪽 → 위 중 다른 핀·이름표에 닿지 않고 지도 안에 드는 첫 자리에 둔다
/// (외부 리뷰 12-13: ko 는 핀이 작고 이름이 가려졌다 · 「우리 집」 이름표가 학교 핀에 닿았다). 긴 낱말은 줄이 갈리지 않게 글자를 줄인다.
class L0PlaceMap extends StatelessWidget {
  final List<L0Place> places;
  final Map<String, int> done; // 장소별 끝낸 묶음 수
  final Map<String, int> total; // 장소별 묶음 수
  final void Function(L0Place) onTap;
  const L0PlaceMap({super.key, required this.places, required this.done, required this.total, required this.onTap});

  static const _padH = 5.0, _padV = 1.0, _gap = 2.0;

  static TextStyle _base = const TextStyle();
  // 재는 글꼴 = 그리는 글꼴(물려받는 기본 글꼴까지) — 다르면 미얀마·크메르 이름표가 잘렸다(12-13 컷)
  static TextStyle _style(double f) => _base.merge(TextStyle(fontSize: f, height: 1.15, fontWeight: FontWeight.w800, color: AppColors.sumi));

  /// 가장 긴 낱말이 [maxW] 에 한 줄로 드는 글자 크기.
  static double _fit(String s, double f, double maxW) {
    final longest = s.split(RegExp(r'\s+')).fold('', (a, b) => b.length > a.length ? b : a);
    while (f > 8) {
      final tp = TextPainter(
        text: TextSpan(text: longest, style: _style(f)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (tp.width <= maxW) break;
      f -= 0.5;
    }
    return f;
  }

  /// 이보다 좁은 화면에서는 지도를 이 너비로 두고 옆으로 밀어 본다 — 좁으면 우리 집·학교 핀이 거의 닿아 이름표 둘 자리가 없다(ja 와 같은 방식).
  static const minWidth = 520.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, outer) => outer.maxWidth >= minWidth
        ? _map(context)
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(width: minWidth, child: _map(context)),
          ),
  );

  Widget _map(BuildContext context) {
    _base = DefaultTextStyle.of(context).style;
    return AspectRatio(
      aspectRatio: 3 / 2,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          color: const Color(0xFFEAF4E4),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            final pin = (w / 9).clamp(44.0, 60.0);
            final maxLabel = (w * 0.2).clamp(pin + 10, 140.0);
            final base = (pin * 0.22).clamp(10.0, 12.5);
            final scale = MediaQuery.textScalerOf(context);
            // 핀 동그라미 자리(배지 몫 위·오른쪽 조금 더)
            final circles = {for (final p in places) p.id: Rect.fromLTWH(p.x * w - pin / 2, p.y * h - pin * 0.9, pin, pin)};
            final hit = {for (final e in circles.entries) e.key: Rect.fromLTRB(e.value.left, e.value.top - 4, e.value.right + 8, e.value.bottom)};
            final labels = <String, (Rect, String, double)>{};
            for (final p in places) {
              final name = tr(p.name);
              final cr = circles[p.id]!;
              bool free(Rect r) => !hit.entries.any((e) => e.key != p.id && e.value.overlaps(r)) && !labels.values.any((l) => l.$1.overlaps(r));
              // 지도 밖으로 조금 나가면 안으로 밀어 넣는다(제 핀을 덮게 되면 그 자리는 버림)
              Rect clampIn(Rect r) => r.shift(
                Offset(r.left < 2 ? 2 - r.left : (r.right > w - 2 ? w - 2 - r.right : 0), r.top < 2 ? 2 - r.top : (r.bottom > h - 2 ? h - 2 - r.bottom : 0)),
              );
              Rect? pick;
              Rect? first;
              var f = _fit(name, base, maxLabel - _padH * 2);
              // 자리가 없으면 글자를 조금씩 줄여 다시(좁은 화면 · 띄어쓰기 없는 긴 이름 — 미얀마어 「우리 집」)
              // 넓은 이름표(두 줄까지) → 좁은 이름표(핀 옆 틈에 드는 너비)
              double fPick = f;
              for (; pick == null && f >= 7.5; f -= 0.5) {
                for (final lw in [maxLabel, maxLabel * 1.5, maxLabel * 0.8, pin + 6]) {
                  if (pick != null) break;
                  final tp = TextPainter(
                    text: TextSpan(text: name, style: _style(f)),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    ellipsis: '…',
                    textScaler: scale,
                  )..layout(maxWidth: lw - _padH * 2);
                  if (tp.didExceedMaxLines) continue; // 잘려 「…」 이 되면 이 크기·너비는 쓰지 않음
                  final sz = Size(tp.width + _padH * 2 + 1, tp.height + _padV * 2 + 1);
                  final candidates = [
                    Rect.fromLTWH(cr.center.dx - sz.width / 2, cr.bottom + _gap, sz.width, sz.height), // 아래
                    Rect.fromLTWH(cr.right + _gap + 6, cr.center.dy - sz.height / 2, sz.width, sz.height), // 오른쪽(배지 비킴)
                    Rect.fromLTWH(cr.left - _gap - sz.width, cr.center.dy - sz.height / 2, sz.width, sz.height), // 왼쪽
                    Rect.fromLTWH(cr.center.dx - sz.width / 2, cr.top - 4 - _gap - sz.height, sz.width, sz.height), // 위
                    // 아래·위를 핀 한쪽 끝에 맞춰 옆으로 비킨 자리(긴 이름표가 이웃 핀에 조금 닿을 때)
                    Rect.fromLTWH(cr.right - sz.width, cr.bottom + _gap, sz.width, sz.height),
                    Rect.fromLTWH(cr.left, cr.bottom + _gap, sz.width, sz.height),
                    Rect.fromLTWH(cr.right - sz.width, cr.top - 4 - _gap - sz.height, sz.width, sz.height),
                    Rect.fromLTWH(cr.left, cr.top - 4 - _gap - sz.height, sz.width, sz.height),
                  ].map(clampIn).where((r) => !r.overlaps(hit[p.id]!.deflate(2))).toList();
                  first ??= candidates.isEmpty ? null : candidates.first;
                  for (final r in candidates) {
                    if (free(r)) {
                      pick = r;
                      fPick = f;
                      break;
                    }
                  }
                }
              }
              f = pick != null ? fPick : base;
              pick ??= first ?? clampIn(Rect.fromLTWH(cr.center.dx - maxLabel / 2, cr.bottom + _gap, maxLabel, 16));
              labels[p.id] = (pick, name, f);
            }
            return Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(assetPath('assets/images/map/l0_town.jpg'), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                ),
                for (final p in places) ...[
                  Positioned.fromRect(
                    rect: circles[p.id]!,
                    child: _Pin(place: p, size: pin, done: done[p.id] ?? 0, total: total[p.id] ?? 0, onTap: () => onTap(p)),
                  ),
                  Positioned.fromRect(
                    rect: labels[p.id]!.$1,
                    child: GestureDetector(
                      onTap: () => onTap(p),
                      child: Container(
                        key: ValueKey('l0-label-${p.id}'),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: _padH, vertical: _padV),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(8)),
                        // 그래도 넘치면 잘리지 않고 작아지게
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(labels[p.id]!.$2, maxLines: 2, textAlign: TextAlign.center, style: _style(labels[p.id]!.$3)),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  final L0Place place;
  final double size;
  final int done, total;
  final VoidCallback onTap;
  const _Pin({required this.place, required this.size, required this.done, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final all = total > 0 && done >= total;
    return Semantics(
      button: true,
      label: tr(place.name),
      child: GestureDetector(
        key: ValueKey('l0-pin-${place.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              key: ValueKey('l0-circle-${place.id}'),
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: all ? AppColors.matcha : AppColors.sumi, width: 2),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Text(place.emoji, style: TextStyle(fontSize: size * 0.44)),
            ),
            if (total > 0)
              Positioned(
                right: -8,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: done > 0 ? AppColors.matcha : AppColors.muted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    '$done/$total',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
