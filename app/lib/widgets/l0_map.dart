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
          L0Place(p['id'] as String, p['name'] as String, p['emoji'] as String? ?? '📍', ((p['ix'] ?? p['x']) as num).toDouble(), ((p['iy'] ?? p['y']) as num).toDouble()),
      ];

  static Future<List<L0Place>>? _f;
  static Future<List<L0Place>> load() => _f ??= ScriptSync.instance.load('map_places.json').then(parse).catchError((Object _) => const <L0Place>[]);
}

/// L0 상황 지도 — 카자흐 동네 그림(assets/images/map/l0_town.jpg, 서버 art/map/kk) 위에 장소 핀. 핀을 누르면 [onTap].
/// 핀은 44 이상, 이름표는 핀 사이 너비 안에서 두 줄까지(외부 리뷰: ko 는 핀이 작고 이름이 가려졌다).
class L0PlaceMap extends StatelessWidget {
  final List<L0Place> places;
  final Map<String, int> done; // 장소별 끝낸 묶음 수
  final Map<String, int> total; // 장소별 묶음 수
  final void Function(L0Place) onTap;
  const L0PlaceMap({super.key, required this.places, required this.done, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 3 / 2,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line), color: const Color(0xFFEAF4E4)),
          child: LayoutBuilder(builder: (context, c) {
            final pin = (c.maxWidth / 9).clamp(44.0, 60.0);
            // 가장 가까운 두 핀의 가로 간격(약 0.19)보다 조금 좁게 — 이름표끼리 닿지 않는다
            final label = (c.maxWidth * 0.18).clamp(pin, 130.0);
            return Stack(children: [
              Positioned.fill(
                child: Image.asset(assetPath('assets/images/map/l0_town.jpg'), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
              ),
              for (final p in places)
                Positioned(
                  left: p.x * c.maxWidth - label / 2,
                  top: p.y * c.maxHeight - pin * 0.9,
                  width: label,
                  child: _Pin(place: p, size: pin, done: done[p.id] ?? 0, total: total[p.id] ?? 0, onTap: () => onTap(p)),
                ),
            ]);
          }),
        ),
      );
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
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
                  decoration: BoxDecoration(color: done > 0 ? AppColors.matcha : AppColors.muted, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)),
                  child: Text('$done/$total', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
          ]),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(8)),
            child: Text(tr(place.name),
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: (size * 0.22).clamp(10.0, 12.5), height: 1.15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          ),
        ]),
      ),
    );
  }
}
