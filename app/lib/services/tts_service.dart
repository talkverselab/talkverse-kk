import '../core/embed_env.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import '../core/platform.dart';

/// 카자흐어 음성 — 1초 지연 후 재생.
///
/// ① 앱에 동봉된 사전 합성 mp3(`assets/audio/`, manifest 매핑)를 오프라인 재생.
/// ② 번들에 없는 텍스트만 Azure REST(kk-KZ, `--dart-define=AZURE_SPEECH_KEY`)로
///    런타임 합성(온라인). 실패 시 무음 — 기기 내장 TTS 는 카자흐어 보이스가 없어 쓰지 않는다.
class TtsService {
  TtsService._();

  /// 음성 인식 로케일 (말하기 연습). 재생은 번들 mp3 를 쓴다.
  static const String locale = 'kk-KZ';
  static final TtsService instance = TtsService._();

  // --- 설정 (빌드 시 --dart-define 으로 주입) ---
  static const _azureKey = String.fromEnvironment('AZURE_SPEECH_KEY');
  static const _azureRegion =
      String.fromEnvironment('AZURE_SPEECH_REGION', defaultValue: 'koreacentral');
  static const _voice =
      String.fromEnvironment('AZURE_SPEECH_VOICE', defaultValue: 'kk-KZ-AigulNeural');

  /// 탭 후 재생까지의 지연(요청: 1초).
  static const _delay = Duration(seconds: 1);

  late final AudioPlayer _player = AudioPlayer()..audioCache = AudioCache(prefix: audioAssetPrefix); // 통합 앱이면 packages/kk_app/assets/
  final Map<String, String> _fileCache = {}; // text -> 로컬 mp3 경로
  Map<String, String>? _manifest; // clean text -> 번들 에셋 경로(audio/xxx.mp3)
  int _seq = 0; // 빠른 연속 탭 시 직전 요청 취소용

  bool get _azureOn => _azureKey.isNotEmpty && !kIsWeb;

  /// 소리가 없을 때(번들에 없고 온라인 합성도 못 함) 화면에 알리는 곳 — 앱 틀이 스낵바로 잇는다(외부 리뷰 12-13: 눌러도 아무 일 없던 것).
  static void Function()? onSilent;
  DateTime _lastSilent = DateTime(2000);
  void _silent() {
    final now = DateTime.now();
    if (now.difference(_lastSilent) < const Duration(seconds: 4)) return; // 연속 탭에 여러 번 뜨지 않게
    _lastSilent = now;
    onSilent?.call();
  }

  /// 학습용 마크업·강세 기호 제거.
  String _clean(String text) => text
      .replaceAll(RegExp(r'\((?:원형)?[^)]*\)'), '')
      .replaceAll(RegExp(r'[\[\]{}]'), '')
      .replaceAll('__', '')
      .replaceAll('́', '')
      .trim();

  bool _iosAudioSet = false;

  /// iOS: 무음 스위치가 켜져 있어도 학습 음성이 나오게 재생 카테고리를 잡는다.
  Future<void> _ensureIosAudio() async {
    if (_iosAudioSet || !isIOS) return;
    _iosAudioSet = true;
    await AudioPlayer.global.setAudioContext(AudioContext(
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {AVAudioSessionOptions.duckOthers},
      ),
      android: const AudioContextAndroid(),
    ));
  }

  /// 1초 지연 후 재생. 연속 호출 시 마지막 것만 재생.
  Future<void> speak(String text) => _play(text, delay: _delay);

  /// 재생 속도 [playbackRate](1.0 = 보통)로 지연 없이 재생하고, [wait] 면 끝날 때까지 기다린다(회화 리더 연속 재생용).
  Future<void> _play(String text, {Duration delay = Duration.zero, double playbackRate = 1.0, bool wait = false}) async {
    final clean = _clean(text);
    if (clean.isEmpty) return;
    await _ensureIosAudio();

    await stop(); // 이전 재생/지연 취소 (_seq 증가)
    final my = ++_seq; // 그 다음 내 시퀀스 토큰을 잡는다
    if (delay > Duration.zero) await Future.delayed(delay);
    if (my != _seq) return; // 그새 다른 문장이 들어옴 → 취소
    final done = wait ? _player.onPlayerComplete.first.timeout(const Duration(seconds: 30), onTimeout: () {}) : null;

    // 1) 사전 합성 번들 음성 (오프라인·무지연) — 앱에 mp3 동봉
    final asset = (await _bundled())[clean];
    if (asset != null) {
      try {
        await _player.stop();
        await _player.play(AssetSource(asset)); // 'audio/<id>.mp3'
        if (playbackRate != 1.0) await _player.setPlaybackRate(playbackRate);
        if (done != null) await done;
        return;
      } catch (_) {
        // 번들 재생 실패 → 온라인 폴백 시도
      }
    }

    // 2) 번들에 없는 텍스트만 런타임 Azure (온라인). 실패 시 무음.
    //    기기 내장 flutter_tts 는 카자흐어 보이스가 없어 오발음 → 사용 안 함.
    if (_azureOn) {
      try {
        final path = await _azureFile(clean);
        if (my != _seq) return;
        await _player.stop();
        await _player.play(DeviceFileSource(path));
        if (playbackRate != 1.0) await _player.setPlaybackRate(playbackRate);
        if (done != null) await done;
        return;
      } catch (_) {
        // 오프라인 등 → 아래에서 알림
      }
    }
    if (my == _seq) _silent();
  }

  Future<void> stop() async {
    _seq++; // 진행 중인 지연 취소
    try {
      await _player.stop();
    } catch (_) {}
  }

  // --- 사전 합성 manifest (clean text -> 번들 mp3 경로) ---
  Future<Map<String, String>> _bundled() async {
    final m = _manifest;
    if (m != null) return m;
    try {
      final raw = await rootBundle.loadString(assetPath('assets/audio/manifest.json'));
      final map = (json.decode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as String));
      return _manifest = map;
    } catch (_) {
      return _manifest = <String, String>{};
    }
  }

  // --- Azure REST 합성 + 캐시 (번들 미수록 텍스트 온라인 폴백) ---
  Future<String> _azureFile(String text) async {
    final cached = _fileCache[text];
    if (cached != null && File(cached).existsSync()) return cached;

    final dir = await getTemporaryDirectory();
    final fname = '${dir.path}/tts_${_voice}_${text.hashCode}.mp3';
    final f = File(fname);
    if (await f.exists() && await f.length() > 1000) {
      _fileCache[text] = fname;
      return fname;
    }

    final bytes = await _azureSynth(text);
    await f.writeAsBytes(bytes, flush: true);
    _fileCache[text] = fname;
    return fname;
  }

  Future<List<int>> _azureSynth(String text) async {
    final endpoint =
        'https://$_azureRegion.tts.speech.microsoft.com/cognitiveservices/v1';
    final ssml = '<speak version="1.0" xml:lang="kk-KZ">'
        '<voice name="$_voice">${_xml(text)}</voice></speak>';
    final client = HttpClient();
    try {
      final req = await client.postUrl(Uri.parse(endpoint));
      req.headers.set('Ocp-Apim-Subscription-Key', _azureKey);
      req.headers.set('Content-Type', 'application/ssml+xml');
      req.headers
          .set('X-Microsoft-OutputFormat', 'audio-24khz-48kbitrate-mono-mp3');
      req.headers.set('User-Agent', 'kk-app-tts');
      req.add(utf8.encode(ssml));
      final resp = await req.close();
      if (resp.statusCode != 200) {
        throw HttpException('Azure TTS ${resp.statusCode}');
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in resp) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    } finally {
      client.close();
    }
  }

  String _xml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  /// 회화 리더용 — 지연 없이 재생하고 끝날 때까지 기다린다.
  /// 화자 성별은 번들 음성이 하나라 구분하지 않는다. [rate] 는 일본어앱과 같은 flutter_tts 척도(0.45 = 보통)로 받아 재생 속도로 바꾼다.
  Future<void> speakAs(String text, {required String gender, double? rate}) =>
      _play(text, playbackRate: rate == null ? 1.0 : (rate / 0.45).clamp(0.5, 2.0), wait: true);
}
