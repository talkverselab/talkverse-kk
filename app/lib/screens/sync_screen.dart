import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';

/// 그림(장면 컷·단어 그림) 내려받기 — 먼저 개수·크기를 보여 주고 「지금 받기 / 나중에」를 묻는다. 누르기 전에는 받지 않는다(외부 리뷰 12-13).
/// 「나중에」·「그만 받고 앱 열기」 = 정말 멈추고, 같은 그림은 켤 때 다시 묻지 않는다. 이어 받기는 프로필 → 설정 「그림 내려받기」(사용자 12-25).
/// [next] 가 있으면 켤 때 화면(끝나면 next 로), 없으면 설정에서 연 화면(끝나면 닫는다).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  /// 한 번 지나갔으면 화면 언어를 바꿔 앱이 새로 그려져도 다시 띄우지 않는다(uk 12-10 00:55).
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _sync = ContentSync.instance;
  bool _left = false;
  bool _started = false;
  bool _listing = false; // 설정에서 열었을 때 그림 목록을 받는 중
  int _failed = 0;
  late (int, int) _size = _sync.estimate; // 받는 동안 줄어들지 않게 시작할 때 값

  bool get _settings => widget.next == null;

  @override
  void initState() {
    super.initState();
    if (!_sync.listed) _list();
  }

  @override
  void dispose() {
    if (_started && !_left) _sync.cancel(); // 뒤로 가기로 나가도 뒤에서 몰래 받지 않는다
    super.dispose();
  }

  Future<void> _list() async {
    setState(() => _listing = true);
    await _sync.ensureListed();
    if (!mounted) return;
    setState(() {
      _listing = false;
      _size = _sync.estimate;
    });
  }

  void _start() {
    setState(() {
      _started = true;
      _failed = 0;
      _size = _sync.estimate;
    });
    _sync.download().then((_) {
      if (!mounted || _left) return;
      final left = _sync.missing;
      left > 0 ? setState(() => _failed = left) : _go();
    });
  }

  void _later() {
    _sync.later();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    final next = widget.next;
    if (next == null) {
      Navigator.of(context).pop();
      return;
    }
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  Widget _text(String s, {double size = 13, FontWeight? w, Color color = AppColors.sumiLight}) =>
      Text(s, textAlign: TextAlign.center, style: TextStyle(fontSize: size, fontWeight: w, color: color, height: 1.5));

  Widget _main(String label, VoidCallback onTap) => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  Widget _sub(String label, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, side: const BorderSide(color: AppColors.line), minimumSize: const Size.fromHeight(46), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  static const _gap = SizedBox(height: 10), _wide = SizedBox(height: 22);

  List<Widget> _ask() {
    if (_listing) return const [Center(child: CircularProgressIndicator(color: AppColors.beni))];
    if (!_sync.listed) {
      return [
        _text(tr('네트워크에 연결하지 못했습니다. 와이파이·데이터를 확인해 주세요.')),
        _wide,
        _main(tr('다시 받기'), _list),
        _gap,
        _sub(_settings ? tr('닫기') : tr('앱 열기'), _go),
      ];
    }
    final (n, mb) = _size;
    if (n == 0) return [_text(tr('모두 받았어요')), _wide, _main(_settings ? tr('닫기') : tr('앱 열기'), _go)];
    return [
      if (!_settings) ...[_text(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.')), const SizedBox(height: 14)],
      _text(trf('그림 {0}장 · 약 {1}MB', [n, mb]), size: 15, w: FontWeight.w800, color: AppColors.sumi),
      if (!_settings) ...[
        const SizedBox(height: 6),
        _text(tr('와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고 앱을 엽니다.'), size: 12.5),
        const SizedBox(height: 6),
        _text(tr('나중에 프로필의 「그림 내려받기」에서 이어 받을 수 있어요.'), size: 12.5),
      ],
      _wide,
      _main(tr('지금 받기'), _start),
      _gap,
      _sub(_settings ? tr('닫기') : tr('나중에'), _later),
    ];
  }

  List<Widget> _loading(SyncProgress p) {
    final (n, mb) = _size;
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
      ),
      _gap,
      _text('${p.done} / ${p.total}   ·   ${trf('그림 {0}장 · 약 {1}MB', [n, mb])}', size: 12, color: AppColors.muted),
      const SizedBox(height: 28),
      if (_failed > 0) ...[
        _text(trf('그림 {0}장을 받지 못했어요.', [_failed]), w: FontWeight.w700, color: AppColors.beni),
        _gap,
        _main(tr('다시 받기'), _start),
        _gap,
        _sub(_settings ? tr('닫기') : tr('앱 열기'), _later),
      ] else
        _sub(_settings ? tr('그만 받기') : tr('그만 받고 앱 열기'), _later),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: ValueListenableBuilder<SyncProgress>(
                  valueListenable: _sync.progress,
                  builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(child: ShaderMask(shaderCallback: (r) => AppColors.wordmark.createShader(r), child: Text(tr('카자흐어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)))),
                    const SizedBox(height: 28),
                    _text(_started && _failed == 0 ? tr('그림 준비 중') : tr('그림 내려받기'), size: 18, w: FontWeight.w800, color: AppColors.sumi),
                    const SizedBox(height: 14),
                    ...(_started ? _loading(p) : _ask()),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
