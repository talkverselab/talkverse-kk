# uk → kk 세션: 외부 앱 리뷰(26개 언어) 수정 + 빌드 (2026-12-13, 사용자 지시)

사용자 지시: 「세션들 열어서 다 전달하고 … 빌드하라고」. 외부 리뷰어가 26개 언어앱 코드를 읽고 낸 리뷰입니다(화면 사진 없이 코드만).

## 읽을 것 (이 순서로, 자기 앱 것만)
1. `~/talkverse/READY/app_review_26_20261213.md`
   - 3장 「26개 공통」 — 줄마다 앱 코드가 적혀 있다. **kk 가 든 줄**만.
   - 4장 「다른 언어 앱을 복사하고 남은 것」 — kk 가 든 줄.
   - 5장 「kk · mn」 절 — kk 줄.
2. `~/talkverse/NOTICES.md` 맨 위 「12-13 외부 앱 리뷰에서 나온 공통 지적」 — ko·vi 가 이미 고친 것. 본보기 커밋: ko dd2fca9·4525dd6, vi 3b89e4ac·56b85532 (결제 예외·영수증 400 만 버림·이용 기록은 로그인 때만·결제창 X·좌우 시스템 여백).
   - 이용 기록 파일은 공용 원본 `~/talkverse/_shared/talkverse_usage/lib/usage_log.dart` 를 그대로 복사하고, 로그아웃·탈퇴 때 `UsageLog.clear()` 를 부른다.
   - 두 화면 기기 가림은 경첩(displayFeatures)이 아니라 **좌우 시스템 여백**(TV-Duo: MediaQuery.padding.right=84)이다. 앱 바깥 틀 한 곳에서 비킨다.

## 고칠 범위
- **high 와 mid 전부.** low 는 하지 않는다. (추정)이라고 적힌 줄은 코드를 열어 사실인지 먼저 확인하고, 사실이 아니면 고치지 말고 보고에 「해당 없음」으로 적는다.
- 새 그림·새 음성·서버 원고 구조 바꾸기·스토어 콘솔 작업은 하지 않는다 → 보고에 「남김」으로.
- 새 한국어 문구가 생기면 자기 번역 묶음(서버 원고)에 넣는다.
- 안드로이드 항목(설치 권한 REQUEST_INSTALL_PACKAGES·자체 업데이트 코드 빼기, 마이크 권한·음성 인식 선언, Gradle/AGP)은 이번에 같이 고친다.

## 빌드 (M6 가 좁다 — 꼭 지킬 것)
- 빌드는 **한 번에 한 세션만**: 시작 전에 `while ! mkdir ~/talkverse/READY/.build_lock 2>/dev/null; do sleep 60; done`, 끝나면(실패해도) `rmdir ~/talkverse/READY/.build_lock`. 자물쇠를 잡고도 1분 부하가 15 를 넘으면 내려갈 때까지 기다린다.
- 평소대로 APK 를 빌드해 Zealot 에 올리고(`~/bin/zealot-upload`), PC 백업은 평소 규칙대로. iOS 는 올리지 않는다(통합 앱은 uk 가 빌드).
- 올린 뒤 `build/`·`.dart_tool/`·`ios/Pods`·`android/.gradle` 을 지워 디스크를 돌려준다(여유 57GB).
- 시뮬레이터 화면 확인은 고친 화면 한두 컷만. 아이폰·아이패드 시뮬레이터(~/Library/Developer/CoreSimulator)는 지우지 말 것.

## 끝나면
커밋·푸시 → HANDOFF 맨 위 갱신 → uk(이름 「talkverse.uk」)에 한 줄: 「kk 리뷰 수정 끝 <커밋> 빌드 <번호> · 해당 없음 n · 남김 n」. 그 뒤 새 일을 시작하지 말고 기다린다(닫는 것은 uk 가 사용자 확인을 받아 알림).

## 추가(12-13 사용자 지시) — L0 상황 지도(주제별 동네 지도)도 넣는다
`~/talkverse/READY/L0_MAP_GUIDE.md` 를 읽고 자기 앱에 넣은 뒤 같이 빌드한다. 본보기는 한국어앱(lib/features/l0/l0_map.dart). **그림 지도는 서버에 이미 있다**(`https://auth.talkverse.uk/art/map/<언어코드>/l0_town.jpg`, 한국어 세션이 12-11 올림) — 내려받아 앱에 넣는다. 핀 자리는 ko map_places.json 의 ix·iy 그대로. vi 만 그림이 아직 없어 코드 지도.
