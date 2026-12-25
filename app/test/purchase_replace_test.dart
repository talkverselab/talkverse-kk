import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show PurchaseStatus;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:kk_app/data/purchase.dart';

/// 안드로이드에서 구독 기간을 바꿀 때 옛 구독을 넘기는가(이중 구독 방지, 2026-12-25).
GooglePlayPurchaseDetails _p(String id, {int time = 0, PurchaseStateWrapper state = PurchaseStateWrapper.purchased}) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
      orderId: 'o_$id', packageName: 'p', purchaseTime: time, purchaseToken: 't_$id', signature: 's', products: [id],
      isAutoRenewing: true, originalJson: '{}', isAcknowledged: true, purchaseState: state)).first;

void main() {
  setUp(() => Purchase.lang = 'kk');

  test('월 → 연: 옛 월 구독을 넘긴다 — 처음 산 지 오래된(자동 갱신된) 구독도', () {
    final old = _p('lang_kk_1m', time: DateTime(2025, 1, 1).millisecondsSinceEpoch);
    expect(Purchase.subToReplace('lang_kk_1y', [old])?.productID, 'lang_kk_1m');
  });

  test('넘기지 않는 것 — 같은 상품·다른 언어·종합·평생·결제 대기', () {
    expect(Purchase.subToReplace('lang_kk_1y', const []), isNull);
    expect(Purchase.subToReplace('lang_kk_1y', [_p('lang_kk_1y')]), isNull);
    expect(Purchase.subToReplace('lang_kk_1y', [_p('lang_id_1m'), _p('all_1y'), _p('lang_kk_life')]), isNull);
    expect(Purchase.subToReplace('lang_kk_1y', [_p('lang_kk_1m', state: PurchaseStateWrapper.pending)]), isNull);
    expect(Purchase.subToReplace('lang_kk_life', [_p('lang_kk_1m')]), isNull);
    expect(Purchase.subToReplace('all_1y', [_p('lang_kk_1m')]), isNull);
  });

  test('둘이면 가장 최근 것', () {
    expect(Purchase.subToReplace('lang_kk_1y', [_p('lang_kk_1m', time: 1), _p('lang_kk_3m', time: 2)])?.productID, 'lang_kk_3m');
  });

  test('갱신된 안드로이드 구독 — 처음 산 지 오래됐어도 스토어가 돌려주면 지금부터 3일 열린다', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    final p = _p('lang_kk_1m', time: DateTime.now().subtract(const Duration(days: 400)).millisecondsSinceEpoch)..status = PurchaseStatus.restored;
    final exp = Purchase.expiryOf('lang_kk_1m', p);
    expect(exp, greaterThan(now + const Duration(days: 2).inMilliseconds));
    expect(exp, lessThan(now + const Duration(days: 4).inMilliseconds));
  });
}
