import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/services/art_service.dart';

/// 회화 그림이 대사보다 앞서가지 않게 줄 수에 맞춰 나눈다(uk 12-26 CUT_SPLIT).
void main() {
  List<int> cuts(int n, int c) => [for (var i = 1; i <= n; i++) ArtService.cutNo(i, n, c)];

  test('줄 수에 맞춰 컷을 고르게 나눔', () {
    expect(cuts(8, 4), [1, 1, 2, 2, 3, 3, 4, 4]);
    expect(cuts(10, 4), [1, 1, 1, 2, 2, 3, 3, 3, 4, 4]);
    expect(cuts(12, 4), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]);
    expect(cuts(14, 4), [1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]);
    expect(cuts(12, 6), [for (var i = 1; i <= 12; i++) (i + 1) ~/ 2], reason: '컷이 줄 수의 반이면 옛 방식과 같다');
  });

  test('빠진 컷은 가장 가까운 컷, 줄 번호가 벗어나도 안 넘침', () {
    const m = {1: 'a', 2: 'b', 4: 'd'};
    expect([for (var i = 1; i <= 8; i++) ArtService.pickCut(m, i, 8)], ['a', 'a', 'b', 'b', anyOf('b', 'd'), anyOf('b', 'd'), 'd', 'd']);
    expect(ArtService.pickCut(m, 0, 8), 'a');
    expect(ArtService.pickCut(m, 99, 8), 'd');
    expect(ArtService.pickCut(const {}, 1, 8), isNull);
  });
}
