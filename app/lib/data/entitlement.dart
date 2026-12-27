import 'package:flutter/material.dart';

import 'account.dart';
import 'purchase.dart';
import '../screens/paywall_screen.dart';

/// 평생 이용권 — Talkverse 계정 이용권(lang 'kk', auth.talkverse.uk) 또는 이 기기에서 산·복원한 스토어 구매.
/// 2026-11-02 사용자 결정: 지금은 잠그는 것이 없다(모든 기능 무료). 잠금이 생기면 `premium` 으로 판단.
class Entitlement {
  Entitlement._();
  static const lang = 'kk';
  static bool get premium => Account.has(lang) || Account.has('all') || Purchase.owns(lang); // 다른 기기에서 산 종합 이용권(all)도(uz 와 같음)

  static Future<void> showPaywall(BuildContext context) => PaywallScreen.show(context);
}
