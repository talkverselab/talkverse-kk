import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';


/// 시작 로딩 화면 — 그림(장면 컷·단어 그림)을 기기에 내려받는 동안 진행률을 보이고, 끝나면 홈으로.
/// 외부 리뷰 12-13: 묻지 않고 받지 않는다 — 먼저 크기를 보여 주고 「지금 받기 / 나중에」를 묻는다(받기 전 「나중에」는 받지 않고 연다).
/// 받는 중의 「나중에」 = 앱을 먼저 열고 뒤에서 계속 받는다(사용자 지시 2026-11-04 — 단추 글에 그렇게 적혀 있다).
class SyncScreen extends StatefulWidget {
  final Widget next;
  const SyncScreen({super.key, required this.next});

  /// 한 번 지나갔으면 화면 언어를 바꿔 앱이 새로 그려져도 다시 띄우지 않는다(uk 12-10 00:55).
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _left = false;
  bool _started = false;

  void _start() {
    setState(() => _started = true);
    ContentSync.instance.download().then((_) {
      if (mounted && !_left) _go();
    });
  }

  void _go() {
    _left = true;
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => widget.next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final (n, mb) = ContentSync.instance.estimate;
    return Scaffold(
      backgroundColor: AppColors.washi,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ValueListenableBuilder<SyncProgress>(
                valueListenable: ContentSync.instance.progress,
                builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: ShaderMask(shaderCallback: (r) => AppColors.wordmark.createShader(r), child: Text(tr('카자흐어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)))),
                  const SizedBox(height: 28),
                  Text(tr(_started ? '그림 준비 중' : '그림 내려받기'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  const SizedBox(height: 8),
                  Text(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
                  if (!_started) ...[
                    const SizedBox(height: 14),
                    Text(trf('그림 {0}장 · 약 {1}MB', [n, mb]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                    const SizedBox(height: 6),
                    Text(tr('와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고 앱을 엽니다.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight, height: 1.5)),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _start,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50), shape: const StadiumBorder()),
                      child: Text(tr('지금 받기'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _go,
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
                      child: Text(tr('나중에'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ] else ...[
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
                  ),
                  const SizedBox(height: 10),
                  Text('${p.done} / ${p.total}   ·   ${trf('그림 {0}장 · 약 {1}MB', [n, mb])}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 28),
                  OutlinedButton(
                    onPressed: _go,
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
                    child: Text(tr('나중에 — 앱 먼저 열기(뒤에서 계속 받음)'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
