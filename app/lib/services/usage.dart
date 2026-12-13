import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../data/account.dart';
import 'audio_service.dart';
import 'dialogue_audio.dart';
import 'speech_service.dart';
import 'tts_service.dart';
import '../usage_log.dart';

/// 화면 열람 기록(~/talkverse/_shared/talkverse_usage/USAGE_LOG.md, 2026-11-28 · 베트남어 기준 b333a09) — 학습 화면 한 단위를 열 때 한 줄.
/// 화면 ID 는 `tools/usage_catalog_kk.py` 가 내보내는 목록(tool/usage_catalog.json)과 글자까지 같아야 한다 — 여기를 고치면 그 도구도 함께.
///   회화 편 = conv/<편 id>(읽기·커리큘럼 연습·에피소드 어디서 열든 한 화면) · 언어감각 = sense/<회 id>
class Usage {
  Usage._();
  static const lang = 'kk';

  /// 환불 규정의 열람률 기준(%) — 서버가 rule.none_from 을 주면 그 값을 쓴다.
  static const refundCutPct = 30;
  static const refundUrl = 'https://talkverse.uk/refund/';
  static String refundLine([int? pct]) => '유료 화면의 ${pct ?? refundCutPct}% 이상을 열람하면 환불되지 않습니다';

  /// 이용권 사는 화면(앱 안 결제)에 쓰는 한 줄 — 30% 문구는 쓰지 않는다(앱 안 결제 환불은 스토어가 정함, 사용자 확정 2026-11-28).
  static const storeRefundLine = '환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.';
  static const storeRefundLineEn = 'Your usage records may be provided to the store when a refund is reviewed.';

  static bool _on = false;

  /// 앱 시작 때 한 번. 실패해도 앱에는 영향이 없다.
  static Future<void> init() async {
    if (_on) return;
    _on = true;
    int? build;
    try {
      build = int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
    } catch (_) {}
    UsageLog.init(lang: lang, token: () async => Account.signedIn ? await Account.accessToken() : null, appBuild: build);
    WidgetsBinding.instance.addObserver(_Flush());
  }

  static void dialogue(String episodeId) => UsageLog.view('conv/$episodeId');
  static void sense(String lessonId) => UsageLog.view('sense/$lessonId');
  static void l0(int day) => UsageLog.view('l0/d${day.toString().padLeft(2, '0')}');

  /// 유료 화면 중 연 수·전체(로그인했고 서버가 답할 때만). 못 받으면 null.
  static Future<({int viewed, int total, int cut})?> summary() async {
    try {
      if (!Account.signedIn) return null;
      final at = await Account.accessToken();
      if (at == null || at.isEmpty) return null;
      await UsageLog.flush();
      final r = await http.get(Uri.parse('${Account.base}/v1/usage/summary?lang=$lang'), headers: {'Authorization': 'Bearer $at'}).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final j = json.decode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      var viewed = 0, total = 0;
      for (final t in (j['tiers'] as List? ?? const [])) {
        if (t is! Map || t['tier'] == 'free') continue;
        viewed += (t['viewed'] as num?)?.toInt() ?? 0;
        total += (t['total'] as num?)?.toInt() ?? 0;
      }
      if (total <= 0) return null;
      final rule = j['rule'];
      final cut = rule is Map ? rule['none_from'] : null; // 비율(0~1)
      return (viewed: viewed, total: total, cut: cut is num && cut > 0 && cut <= 1 ? (cut * 100).round() : refundCutPct);
    } catch (_) {
      return null;
    }
  }
}

class _Flush with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      UsageLog.flush();
      // 뒤로 가면 소리·말하기를 멈춘다(외부 리뷰 12-13) — 다른 앱으로 가도 회화·낱말 소리가 계속 나거나 마이크가 열려 있지 않게
      TtsService.instance.stop().ignore();
      AudioService.instance.stop().ignore();
      DialogueAudio.instance.stop().ignore();
      SpeechService.instance.cancel().ignore();
    }
  }
}
