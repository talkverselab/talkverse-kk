# 인계 — 튀르키예어 세션에 (2026-12-27)

사용자 결정: 「튀크키예어 우즈벡어 카자흐어를 한 묶음으로 하고 튀르키예어를 중심으로 해」(uk 경유). 카자흐어 세션은 여기서 닫고 **튀르키예어 세션이 이어받는다.** 합칠 때 볼 답은 `MERGE_ANSWERS.md`, 규칙은 `app/CLAUDE.md`(서명·공개 저장소). 이 절 아래는 옛 기록이다.

## 지금 상태
- **12-29 유료 문장 구멍 막음(uk, 다음 빌드부터)** — 문장 카드·문장 말하기·청크 검색이 표의 554줄을 모두 보여 잠긴 편 272줄이 이용권 없이 나왔음. 이제 회화 목록과 같은 판정(`services/turn_lines.dart` episodeOpen → dialogueLocked, 단계 목록을 먼저 읽음). 회화 첫 카드도 잠긴 편을 안 올림(`cardDialogue`). 듣기는 녹음 먼저(문장 카드·말하기·검색·회화 카드). 이어서 고침: 접사 화면·동사 형태 맵의 예문도 열린 편만(예문이 없으면 설명만), 문장 카드·말하기·찾기·이야기·접사 예문의 `{name}` 자리를 회화 화면처럼 채움(`TurnShown`). 시험 `app/test/turn_lock_test.dart`.
- 코드 `924a7de` + 인계 커밋, 서버 원고 rev 35. 돌고 있는 작업 없음.
- 시험 82개 통과(12-26). 그 뒤 앱 코드는 바꾸지 않았다.
- 마지막 빌드: 안드로이드 19(https://apps.talkverse.uk/ABjlY/1540, `5ded808`) · TestFlight 2612251820. **그 뒤 고친 앱 코드(낱말 뜻·뜻 찾기·이름 든 문장 번역·그림 나누기·철자 잇기)는 빌드에 없고 기기에서 보지 않았다.**
- 카자흐어 원어민 확인은 한 번도 없었다.

## 사용자가 정해 둔 것
- **빌드·Zealot·TestFlight 는 사용자가 「빌드」라고 할 때만.** 심사 제출·언어 공개도 사용자 말이 있을 때만.
- 필수 회화 원고(tv_*)는 Fable 만 쓴다. 번역·검수·코드는 Opus 5.6, 새 메뉴·학습 흐름 기획은 Fable.
- 필수 회화 1편 전화번호는 끝자리를 말하지 않는다. 문화 점검에서 고른 답은 아래 12-25 절.
- 절벽 값 45·62·160·477 은 바꾸지 않는다. 새 서명 키를 만들지 않는다.
- 「나중에」를 고르면 받지 않고 다시 묻지 않는다. 첫 실행 = 내려받기 → 화면 언어 → 홈.
- 결정할 것은 uk 를 거치지 않고 고르는 창으로 직접 묻고 알림을 보낸다(12-25).
- 서버에 올리는 것은 물어보지 않아도 되지만, 지우기와 「빠짐」이 나오는 올리기는 uk 를 거친다.

## 자주 쓰는 명령 (`~/talkverse/kk/app` 에서)
- 시험: `flutter test` · 검사: `dart analyze lib test`
- 서버 원고: `python3 tools/script_publish.py`(미리보기) → `--publish` → 바뀐 `assets/data/script_rev.json` 커밋. 전에 `../data/backup/` 에 서버 사본을 두고, 뒤에 다시 읽어 견준다.
- 화면 문구: `data/i18n/tr/<코드>.json` 고치고 `python3 tools/i18n/pack_ui.py` → 서버 원고 올리기
- 뜻풀이: `data/i18n/content_tr/<코드>/`·`word_fix.json` 고치고 `python3 tools/i18n/pack_content.py` → `--upload`
- 문장을 바꿨으면: `data/lemmas.tsv` 고치고 `python3 tools/lemmas.py`
- 빌드(지시 있을 때만, 백그라운드): 안드로이드는 `build_turn.sh kk doppler run -p keys -c prd --no-check-version -- <빌드 명령>` 뒤 `bash tools/zealot_push.sh`. iOS `~/talkverse/READY/build_turn.sh kk bash tools/ios_release.sh`
- ⚠ `build_apk.sh` 를 그대로 돌리면 `pubspec.yaml` 의 빌드 번호 1 이 들어가 폰에 덮어 설치되지 않는다. 그 안의 `flutter build apk` 줄에 `--build-number=20`(마지막 19 보다 크게)을 붙여 돌릴 것.

## 기다리는 일
| 일 | 무엇을 기다리나 |
|---|---|
| 다음 빌드와 새로 설치해 확인(켜는 시간·내려받기 화면·낱말 뜻·뜻 찾기) | 사용자 「빌드」 |
| 문화 낱말 그림 20개(`~/talkverse/READY/kk_culture_word_art_request_20261225.md`) | 그림 제작 |
| 다시 녹음 101줄(`~/talkverse/READY/rerecord/kk.tsv`) — 그때까지 녹음과 글이 다른 줄은 온라인 합성으로 읽음 | 사용자 「PC 다시」 |
| 필수 회화 장면 그림 | 요청서 보류 중 |
| 빌드 19 PC 백업 | PC |
| 스토어 상품·앱 등록, 안드로이드 실제 결제 시험 | 사용자 |

## 남은 일
1. iOS 스크립트 두 가지(「Apple 로 로그인」 권한 심기, 업로드 성공 판정) — `MERGE_ANSWERS.md` ⑤. iOS 빌드 전에 꼭.
2. 합칠 때 `MERGE_ANSWERS.md` ①-2 의 튀르키예어 쪽 개선이 카자흐어에도 들어오는지.
3. 필수 회화에서 한국어앱과 다른 점: tv_02 의 7시 30분 시간 흐름, tv_03 에 어제·내일이 없음, tv_05 난이도.
4. 웹 문서 「카자흐어 필수 회화」는 옛 원고라 새로 만들어야 함.
5. `test/sync_consent_test.dart` 가 다른 명령과 함께 돌 때 한 번 실패했다(혼자서는 3번 통과, 원인 모름).

---

# HANDOFF — talkverse-kk (카자흐어) — 2026-11-09

## 2026-12-26 — 회화 그림을 줄 수에 맞춰 나눔 (다음 빌드부터)
- 두 줄에 한 컷씩 넘기던 것을 줄 수에 맞춰 고르게(`ArtService.cutNo`, 시험 `test/scene_cut_test.dart`). 지금 서버 장면 그림은 3편(r1_culture_a1·r1_life_a1·r1_love_a1)뿐이고 앱의 회화 번호와 맞는 편이 없어, 당장 보이는 변화는 없다.

## 2026-12-26 — 입말 철자 낱말 5개를 표준 낱말로 합침 (서버 rev 35)
- жәй→жай · аппа→апа(uk 지적) · кәзір→қазір · кәне→қане · әйда→айда(같은 문제라 더 찾음). 외운 표시·문장 누름은 표준 낱말로 이어진다(`word_renames.dart`). 단어표 1,177개.
- 바로 적용: 주제 단어(жәй·кәзір). 다음 빌드부터: 단어장(DB). 되돌릴 사본 `data/backup/server_script_rev34_20261226/`.

## 2026-12-26 — WORDCHECK2 마~차 (서버 rev 34)
- 바로 적용: 완주 화면 핵심 표현 3개를 본문 글자에 맞춤(l1_sh_03·l2_sh_21·l2_sh_04). 되돌릴 사본 `data/backup/server_script_rev33_20261226/`.
- 다음 빌드부터: 단어장·문장 찾기가 화면 언어의 뜻에서도 찾음 · 접사 짧은 뜻이 한국어로 남던 것 · 메모·각주·제목·뜻을 옮긴 뒤 이어 붙임. 시험 `test/meaning_search_test.dart`.
- 기기에서 본 적 없음. `sync_consent_test` 는 다른 명령과 함께 돌릴 때 한 번 떨어졌고, 따로 3번·전체 다시 돌렸을 때는 통과.

## 2026-12-25 — 빌드 19 (안드로이드, Zealot)
- 빌드 19 = 5ded808, https://apps.talkverse.uk/ABjlY/1540 (12-25 17:10). 담긴 것: 필수 회화 10편(원고 rev 25), 여자 학습자판 연애 상대, 첫 실행 순서, 안드로이드 구독 바꾸기. 기기에서 확인·실구매 시험은 안 함.
- 아이폰 TestFlight 2612251820 올림(12-25 18:23, 앱 내용은 안드로이드 19 와 같음, 원고 rev 25). PC 백업은 PC 재개 뒤 — ipa 는 지웠으니 그때 필요하면 다시 만든다. `tools/ios_release.sh --no-backup` 더함.
- **필수 회화 1편 전화번호(사용자 결정 「끝자리를 말하지 않게」) — 서버 rev 26**: 5·6·9·11·12줄과 제목(「육십일이야, 칠십일이야?」)·장면을 고침(Fable 초안, 제미나이 검수 `data/newdlg/TV/gemini_review_20261225_tv01_phone.txt` 에서 5줄 жіберейін 반영, 11줄 마침표 제안은 안 받음). 20개 언어 번역도 바꿈(원어민 확인 없음). 빌드 19·TestFlight 에 든 사본은 옛 대사지만 서버에서 새 대사를 받는다. 되돌릴 사본 `data/backup/server_script_rev25_20261225/`.
- 기다리는 것(uk 가 차례를 알림): 녹음 `~/talkverse/READY/rerecord/kk.tsv` 101줄(tv_01 5줄 더함) · 새 그림 20장 `~/talkverse/READY/kk_culture_word_art_request_20261225.md`.

> 공통 지침 `~/talkverse/LANG_APP_REPLICATE_PROMPT.md`. 이름·서명·배포 규칙은 `app/CLAUDE.md`.
> **범위 = 소수언어(2026-11-08 사용자 결정, 몽골어와 같음)**: 절벽 단어 약 1,500, 회화 150편(R3 까지), 회화 흐름 Claude 초안 → Grok → Gemini 검수 → DB.
> **출시 = Talkverse 통합 앱 하나(com.talkverse.app)** — 이 저장소는 통합 앱이 패키지(`app/`, 이름 `kk_app`)로 가져간다. 단독 앱 빌드(Zealot·TestFlight)는 개발·시험용으로 그대로 유지.

## 2026-12-14 — 토크버스 필수 회화 5편 + 태그 읽는 빌드 (uk 전달 TV_ESSENTIAL_ROLLOUT_20261214) · 빌드 18
- 원고 `data/newdlg/TV/tv_01~05.json`(Claude 초안, `series: 토크버스 필수 회화`) → `python3 tools/tv_to_app.py`(R1/<섬>/tv_*.json, 독음 자동, `free`) → 서버 원고 rev 21.
  ① 숫자 「칠십칠이요, 칠십팔이요?」(카스피 송금 번호) ② 시간 「금방 갈게!」 ③ 요일 「월요일부터 시작!」 ④ 돈 「오백 달러요?」(알마티 시장) ⑤ 큰 숫자 「사천만 텡게요?」(집세·집값).
- 앱: `Dialogue.series`·`free`·`essential`, `DialogueService.essentials`, 회화 첫 화면 맨 위 줄 「★ 필수」 + 묶음 이름 → 필수 편 목록, 주제 목록에도 뱃지, 필수 편은 무료. 편 id 는 코드에 없음 — 서버 원고에서 series 를 빼거나 편을 더하면 빌드 없이 바뀜(시험 `test/essential_dialogue_test.dart`).
- **검수 못 함**: PC 의 kk 크롬 작업(`Grok-Chrome-kk-9257`)이 없어졌다(th 것만 남음). 작업 스케줄러를 새로 만드는 것은 이 일 밖이라 하지 않음 — 사용자가 kk 크롬을 다시 띄우고 구글에 로그인하면 `tools/grok/gemini_send.py`(ANS 고친 판)로 1회.
- **그림 요청서 안 씀**(검수 끝난 편만 — 규칙). **번역 남음**: 5편 제목·장면·대사 20개 언어(사용자 12-14 「말하기 전에는 번역하지 말 것」). 뱃지 두 문구는 vi 묶음 것(vi 화면은 ko 앱 것).
- 빌드 18 = fda7c80, https://apps.talkverse.uk/ABjlY/1469 (12-15 18:30, PC 백업). 시뮬레이터 화면 `~/talkverse/READY/shots/kk/1214_tv/`(dialogue_home_ko·essential_list_ko).
- 음성: 걸지 않음(GPU 차례 때).
- **12-25 문화 점검과 고치기(사용자가 고르는 창에서 결정) — 서버 rev 25**: 목록 `~/talkverse/READY/culture/kk.md`.
  - 연애 회화 14편: 여자 학습자에게는 상대가 남자(편 파일의 `speakers_f`·`genders_f`, 원본은 `data/newconv/final` 의 `b_f`). **앱 코드가 있어야 하므로 다음 빌드부터.** 목소리는 다시 녹음할 때까지 지금(여자) 녹음 — 목록 `~/talkverse/READY/rerecord/kk.tsv` 96줄(다시 60·새로 36).
  - l2_sh_02·l2_sh_08 은 조르는 흐름을 고침(제미나이 검수 `data/newconv/review/l2_sh_02_08.gemini_20261225.md`). l1_sh_19 1줄은 이름을 뺌. 되돌릴 사본 `data/backup/server_script_rev24_20261225/`.
  - 알라·신·넘다/고개 그림은 uk 가 숨김. 새로 그릴 20장 `~/talkverse/READY/kk_culture_word_art_request_20261225.md`.
  - 옛 번역의 성별: 회화 51편 × 20개 언어를 Opus 5.6 으로 보고 13개 언어 342줄을 남녀 모두에 맞는 말로 고쳐 서버 뜻풀이에 올림(태국어·크메르어의 ครับ/ค่ะ·បាទ/ចាស 함께 적기는 그대로).
- **12-25 앱 고침(다음 빌드부터)**: 첫 실행 = 내려받기 → 화면 언어 → 홈(같은 언어를 고르면 내려받기를 건너뛰던 것) · 안드로이드 구독 바꾸기는 사기 직전 스토어에 물음(실구매 시험은 안 함).
- **12-25 조연 이름(사용자 지시) — 서버 rev 24**: 역할로만 적힌 조연 2명에 이름(tv_04 아주머니 = Бақыт, tv_08 할머니 = Сәуле, 대사 속 호칭은 그대로). 「대우렌」→「다우렌」으로 표기 통일, 필수 편에 `genders` 넣음(폰 음성이 남녀 거꾸로 나오던 것). 예르잔 이름표는 앱 이름 표에 더함 — **다음 빌드부터**(그 전 빌드 18 은 키릴로 보임). 사본 `data/backup/server_script_rev23_20261225/`.
- **12-25 필수 회화 10편 검수·번역·서버 올림 끝 (서버 rev 23)**: 제미나이 검수(답 `data/newdlg/TV/gemini_review_20261225_{a,b}.txt`, 반영·물린 것 `gemini_applied_…json`) → Opus 5.6 이 20줄 고침 → 20개 언어 번역(Opus 5.6) → tv_01·02·04·05 교체, tv_06~10 새로 올림(사용자 승인, uk 전달). 되돌릴 사본 = `data/backup/server_script_rev22_20261225/`. 빌드는 사용자가 「빌드」라고 할 때. 남은 것: 음성·그림 없음, NOTES_vs_ko.md 의 tv_02(7:30 앞뒤)·tv_03(어제·내일)·tv_05(급수).
- (끝남 — 위 줄이 우선) **12-21 밤 필수 회화 6~10편 초안(Fable)**: `data/newdlg/TV/tv_06~10.json`(가족·호칭·나이·현재 보조동사 넷·시제 셋, draft) — **서버 올림·태그·빌드·번역·음성·그림 요청은 사용자가 말할 때까지 안 함**(앱 자산에도 안 넣음: `tools/tv_to_app.py` 를 돌리면 10편이 다 들어가니 그때까지 돌리지 말 것). 1~5편에서 고칠 곳은 `data/newdlg/TV/NOTES_vs_ko.md`(tv_01 전화번호가 실제 번호대 707, tv_02 시간 앞뒤 안 맞음 등 — 아직 안 고침). 한 장 보기 = `python3 tools/tv_artifact.py` → `data/review/tv_artifact/index.html`, 아티팩트 https://claude.ai/artifact/Cc8sEw2NGyHBugTicpueub (다시 올릴 때 slug 5dfc67a9-c4c4-4b37-b8c1-bac6fefa254e). 검수 못 함.
- **12-21 필수 회화 5편 Fable 재작성 끝**(서버 rev 22, 빌드 없음 — 새 대사는 서버에서 읽힘, 앱에 든 사본은 다음 일괄 빌드 때). 제목: 구십이야, 구십삼이야? · 차 한 잔만! · 일요일엔 누가 요리해? · 맛보기만 천 텡게어치 · 미래의 백만장자. 제미나이 검수 못 함(kk 크롬 없음) → 그림 요청서 아직 안 씀. 제목·장면 20개 언어 번역 남음. 하위 에이전트는 전부 Fable(12-21 사용자).
- 12-21 회화 41편 장면 그림 계획 = `~/talkverse/grammar-anim/anim/conv_new/plans_1221/kk.json`(그림은 문법 세션·uk, 나중에 대사 대조 검수 부탁 옴).
- (끝남) **12-19 13:00 이후 할 일(uk 12-14)**: 원고 작성은 Fable 하위 에이전트만(Opus 로 대신 쓰지 않음). 12-14 Fable 한도로 실패 → Opus 판 5편은 서버에 그대로 두고, 풀리면 같은 Fable 에이전트를 이어 돌려(SendMessage, 안 되면 같은 지시로 model fable 새 에이전트) `data/newdlg/TV/` 를 다시 쓰고 → `python3 tools/tv_to_app.py` → `flutter test test/essential_dialogue_test.dart` → `cd app && python3 tools/script_publish.py --publish`(빌드 없음) → uk 에 「kk 필수 회화 Fable 재작성 끝」. 그 전에는 Opus 판 기준 그림 요청서를 보내지 않는다.
- 제미나이 검수는 언제나 **Opus 하위 에이전트**로(보내기·답 읽기·반영, uk 12-14). 크롬이 없으면 「검수 못 함」.

## 2026-12-13 — 외부 리뷰 수정·L0 동네 지도 (uk 전달 RELAY_from_uk_20261213) · 빌드 17
- 커밋 2f01c7f(+지도 그림 50f963f·pubspec 지도 자산) · 서버 원고 rev 20 · **빌드 17**(Zealot·PC 백업, BUILD_DONE.tsv 줄 — 빌드 15 는 지도 그림·장소가 자산에 빠짐, 16 은 이름표 겹침 고치기 전). iOS 업로드 안 함.
- 고친 것(상·중): 결제·복원 예외와 30초 제한, 기한 남은 구독만 복원, 영수증 400만 버림, 안드로이드 같은 언어 구독 바꾸기, 결제창 닫기 단추·「회화 모든 편」·해지 안내(상품 없으면 숨김)·환불 문구, 탈퇴 창 「구독은 스토어에서 해지」, 이용 기록 로그인 때만+로그아웃 때 비움(공용 usage_log), 로그인·탈퇴 15초 제한, 앱 안 업데이트·REQUEST_INSTALL_PACKAGES 삭제, RECORD_AUDIO·음성 인식 queries, Gradle 9.3.1·AGP 9.1.1·Kotlin 2.4.0(CI 3.50.1), 키 없으면 릴리스 빌드 멈춤, 카자흐어 인식기 없음 알림, 소리 없음 알림, 뒤로 가면 소리·마이크·영상 멈춤, 듀오 좌우 여백, 연속 학습 칩, 그림 내려받기는 묻고 시작, 코스 시험 뒤로 가기 확인, 스토어 문서·PrivacyInfo, 아이콘 원본.
- **L0 지도**: 200문장 → 상황 17묶음(`assets/data/sentences/kk_l0_bundles.json`, 문장·음성 그대로), 장소 10곳(`map_places.json`, ko id·ix·iy 그대로), 그림 `assets/images/map/l0_town.jpg`, 위젯 `lib/widgets/l0_map.dart` — 이름표는 재어서 아래·옆·위 중 빈 자리에, 좁은 화면(520 미만)은 지도를 옆으로 밀어 봄(ja 방식). 시험 `test/l0_map_test.dart`(20개 언어 중 가장 긴 이름으로 320·390·744 겹침 검사, 붙는 기호 글자는 컷 `READY/shots/kk/1213b`). 옛 날 진도 → 묶음 진도(`L0Progress.migrate`). 추출기가 장소·묶음 이름을 읽고, 화면 문구 묶음이 뜻풀이를 이기게(ui_lang.dart).
- **남김**: 단어·예문 음성 미리 만들기(새 음성 금지), Azure 서버 대리 합성(서버 구조), PrivacyInfo 를 Xcode 자원에 등록(통합 앱 몫), 스토어 콘솔 항목, iOS 실기기 카자흐어 인식 확인, 「나중에」 뒤에서 계속 받기(사용자 11-04 결정대로 둠).
- 새 문구 48개 20개 언어: 26개는 다른 앱 번역 재사용, 22개는 Claude 번역(원어민 검수 없음).

## 2026-12-10 12시 — 마무리(uk 화면 리뷰 2차 통과) · 최종 빌드 14
- **최종 빌드 14** → Zealot https://apps.talkverse.uk/ABjlY/1258 · PC 백업 `D:\OneDrive\app project\kk_app\` · `~/talkverse/BUILD_DONE.tsv` 줄. 서버 원고 rev 19. 화면 컷 `~/talkverse/READY/shots/kk/`(빌드 13 30컷 + README 에 리뷰 답).
- 12-10 한 일: 20개 언어 번역 손질(…·낱말 키 30개·인사말), 늦게 받은 뜻풀이 다시 옮김, 이용권 혜택 줄 사실대로·무료 범위 줄·상품 못 받으면 다시 시도, 이름 한글/로마자 표기·조사, 커리큘럼 단계 번역, 갱신 문구 매월·매년, 영어 화면 남은 한국어(언어감각 머리·💡 설명·접사 알약) 고침 — 영어로 언어감각 회차·접사·동사·글자 시트를 열어 컷으로 확인함.
- **남은 일**: ① 남은 회화 음성 l2_sh_08~21 14편(위 12-03 밤 항목, MOSS 대기 규칙 — 지시 전 하지 않음) ② 화면 문구 Fable 판 mn·uz·km·lo·my(지시 전 하지 않음) ③ 기기 실측(빌드 14 를 폰에 설치해 결제 상품 줄·구매 흐름 확인 — 스토어 상품 등록은 사용자 몫) ④ iOS 빌드 하지 않음(통합 앱이 가져감). 새 문구 20개 언어 번역은 Claude 번역(원어민 검수 없음).

## 2026-12-03 20시 — 회화 마무리·빌드 10(uk 전달 「회화만 쓰고 마무리하라고 해」)
- 회화 41편(목표 L1 20·L2 21)은 이미 다 씀 → `~/talkverse/CONV_DONE.tsv` 에 kk 줄. 안드로이드 **빌드 10** → Zealot https://apps.talkverse.uk/ABjlY/942 · PC 백업 `D:\OneDrive\app project\kk_app\` · `~/talkverse/BUILD_DONE.tsv` 에 kk 줄. 올린 뒤 flutter clean. iOS 는 안 만듦(디스크 12GB). 기기 확인은 못 함.
- 음성: 새로 만들지 않음(uk 58b2f1a1). 남은 L2 14편 336줄은 `~/talkverse/train/moss_pending/kk.tsv`(nomoss — 카자흐어는 MOSS 미지원)에 표시, 앱에서는 기기 TTS 로 나옴(녹음이 없으면 TtsService 로 넘어가는 코드 확인).
- 진행률 페이지 맨 위 두 줄(회화·빌드)은 `cliff_progress_kk.py` 가 앱 자료와 BUILD_DONE.tsv 에서 읽는다. 사용자 알림(PushNotification)은 이제 보내지 않음(uk 53757f4b). uk 에 보고도 보내지 않음.

## 2026-12-03 밤 — 멈춤(uk 전달 「언어세션에 지금 하던 작업 다 멈추고」) — 다음 지시 전에는 아래를 이어 하지 말 것
- **새 회화 음성(Azure)**: 41편 중 27편 올림(L1 20편 전부 + l2_sh_01~07). 남은 것 l2_sh_08~21 14편 — 이어 하기 `CLOUDFLARE_ACCOUNT_ID=… doppler run -p keys -c prd --no-check-version -- /usr/bin/python3 tools/tts/azure_pack.py l2_sh_08 l2_sh_09 … l2_sh_21 --upload`(편 id 를 띄어 따로따로 넘길 것 — 한 덩어리로 넘겨 한 번 실패했음). 편 단위로 끝난 뒤 멈췄으므로 반쯤 올라간 편은 없음.
- **화면 문구 Fable 판**: 15개 언어 반영·서버 원고 rev 12(커밋 48558b0). 남은 5개 mn·uz·km·lo·my 는 옛 판 그대로 — Fable 한도(12-08 09:00 풀림)로 mn·uz 에이전트가 시작 직후 멈춤(결과 파일 없음). 9개(en·ja·zh-Hant·es·vi·th·id·ms·fil)는 uk 판단으로 다시 옮기지 않음.
- **진행률 페이지**: 문구는 고쳐 커밋했으나 다시 만들어 올리지 않음(음성 편 수가 바뀌므로 음성이 끝난 뒤).
- **보내지 않은 보고**: 「새 회화 앱 반영 — 41편」(음성이 끝난 뒤), 「메뉴 다시 옮김 — 678문구 × 20」(5개 언어가 끝난 뒤).
- **빌드 안 함**: M6 디스크 14GB.

## 2026-12-03 밤 — 새 회화 41편 앱 반영(uk 전달 「넘어가라고 해」)
- **앱 자료**: `python3 tools/newconv_to_app.py`(확정본 `data/newconv/final` → `app/assets/data/dialogues/R1|R2/<섬>/l?_sh_NN.json` + pubspec 자료 줄 + `app/assets/curriculum_kk.json` rev 5) → `tools/build_legacy_levels.py` → version.json db 11 → 서버 원고 rev 11. 확정본을 고치면(리뷰 반영) 이 순서를 다시 돌린다 — 앱 파일을 직접 고치지 않는다.
- **무료 범위(편 단위)**: 커리큘럼 1단계 = L1 앞 10편(무료)·2단계 = L1 나머지·3단계 = L2 앞 5편(무료)·4단계 = L2 나머지. `dialogueLocked(id, region)`(dialogue_screen.dart) 이 `CurriculumService.dialogueFree` 로 본다. 화면 목록 71(무료 35·유료 36, `app/tool/usage_catalog.json`). **서버 커리큘럼(운영 DB, rev 4 — 옛 편 id)은 건드리지 않음**(사용자 말 필요) — 앱 안 것이 rev 가 커서 이긴다.
- **음성**: `tools/tts/azure_pack.py all --upload`(여자 이름 표 `FEM` 추가). 결과는 아래 「남은 것」 줄 참고.
- **글쓴이 표시**(uk da7bf34e): 확정본에 `written_by: cg`, 목록 `~/talkverse/train/written_by/kk.tsv`(c 13·cg 41·x 67). 앱 자료·서버 원고에는 넣지 않음(공개 주소).
- **화면 문구 Fable 검토**: en·ja·zh-Hant·es 반영 끝. 나머지는 `_todo/<code>.rev.src.json` → Fable 에이전트(둘씩) → `tools/i18n/todo_ui.py rev <codes>` → `pack_ui.py` → 원고 올림.
- **남은 것**: 빌드(디스크 14GB 라 미룸 — 30GB 규칙) · 회화 뜻풀이 추출(`extract_content.py` 에 회화 넣기) · 리뷰 페이지 새 회화로 다시 · check_dialogues.py 는 옛 규격(반전·감정)이라 새 회화에 오류 164(무시) · 「한국어」 키가 문장 카드 앞면 표시와 겹침(번역 언어에서 Korean 으로 뜸).

## 진행 단계

| 단계 | 상태 |
|---|---|
| 초기 빌드 | 2026-11-08 — 몽골어앱 코드 복사, 콘텐츠 없음(`6cc00b7`). 아이콘 Қ·사이트 색(`f7969ee`) |
| GitHub | https://github.com/talkverselab/talkverse-kk (공개, master). 리포 시크릿 `ANDROID_DEBUG_KEYSTORE_BASE64`, CI Release APK 동작 — 서명 SHA-1 `9cc4bc93…476b` |
| 절벽 구간 | v1 — R1 45 · R2 62 · R3 160 · R4 477, 1,500위 88.5%(`data/corpus/cliff_v1/`, `lib/core/cliff.dart`, `31e87b7`). 사이트 반영됨 |
| 문자와 발음 | `523da4d` — 키릴 42자 격자·묶음 칩·로마자, 발음 시트(자동 재생·IPA·모음 차트·조음 그림·한국어 비교), 모음조화 표, 글자 소리 40개 |
| 가격·결제 | `1ff96bc` — `lang_kk_1m·3m·1y·life` + `all_1y·all_life`, 정가 취소선·출시 기념 30%, 규정 표기·복원·약관/방침 링크(결제·로그인·설정). 스토어 문서 `app/docs/store/listing.md`·`review_notes.md`(4.3 필수 문단)·`app/docs/STORE_PRODUCTS.md` |
| 통합 앱 연결 준비 | `330a573` — `lib/embed.dart`(embedInit·embedApp), `lib/core/embed_env.dart`(assetPath·pk), 저장 이름 `kk_` 접두(단독 앱은 옛 키·`art` 폴더 1회 이전), 통합 모드 clientId `talkverse`·로그아웃은 tv_* 만, 결제 스트림 분리(`Purchase.onPurchaseUpdates`, lang_kk_*·all_* 만), 「다른 언어 배우기」. drift 2.34.4·drift_flutter 0.3.1·sqlite3_flutter_libs 0.6.0+eol. uk 가 연결 — **통합 앱 빌드 4(12개 언어) https://apps.talkverse.uk/IfB4M/419 에 포함** |
| 배포(최신) | Zealot 빌드 9 https://apps.talkverse.uk/ABjlY/655 (2026-11-23 03:3x, PC 백업 kk_app) · TestFlight 2611230337 |
| ① 캐릭터 시안 · ② UX 시안 | 미착수 — Grok 은 직접(한자 세션 대행 중단 2026-11-09): 자기 크롬을 켜고 M4 `~/talkverse-uk/tools/grok_cookie_sync.py 9231 <포트>` 로 쿠키 동기화, 도구는 M6 `~/Hanja/tools/grok_req.py`·`grok_cdp.py` 복사. uk 의 Grok 방은 건드리지 않음 |
| 회화 | **Claude 초안 150편 완료(검수 전, 2026-11-09)** — R1 90 · R2 36 · R3 24, 카오스 33%, 모든 턴 감정 열. 상태·다음 순서·원어민 확인 목록 `docs/DIALOGUE.md`. **Grok 카자흐어 점검 150편 끝(2026-11-09, 사용자 선택 「점검만」)** — 고친 줄 3(`data/grok/check_fixes.md`), Grok 이 한국어 칸(ko·note·scene)에 키릴을 섞는 일이 잦아 반영 전 원문으로 되돌림. 다음: 원어민 확인 표현 목록 Grok 질의 → 겹치는 농담 정리 → Gemini 검수(사용자 지시 때) |
| 콘텐츠(단어·문법·접사 표) | 사용자 지시 뒤. 단어 목록은 외국 인명을 걸러 `talkversehanja` `talkverse_art/words/kk.csv`(mn.csv 형식) → uk 에 알림 |

## 출시 판단
- **2026-11-22: 콜드 출시 가능 상태** — 모든 메뉴에 내용 있음(아래 11-22 절). 통합 앱 심사(11-23)에 22개 언어 전부 들어감(uk). ~~지금은 출시 불가~~(11-09 기록). 출시 순서 = 한자앱 → 완성된 언어앱부터 하나씩(uk 공지).
- 4.3 위험이 큼(몽골어와 구조 비슷) — 스토어 설명·스크린샷은 고유 9자·모음조화 짝·қ/к·ғ/г 로 시작(`listing.md`). 숫자 「(채울 것)」은 콘텐츠 뒤 실측.

## 만든 것(파일)
- 이름: applicationId·번들 ID `com.talkverse.kk`, Zealot 「카자흐어유니버스」, client_id `kk`(통합 모드 `talkverse`), 딥링크 `talkverse.kk://auth`.
- 메뉴: 기초(문자와 발음) → 문법 → 회화 → 단어 → 참고.
- 문자와 발음: `lib/data/kk_letters.dart`, `lib/screens/alphabet_screen.dart`, `lib/widgets/letter_sound_sheet.dart`, `lib/widgets/vowel_compare_chart.dart`, 조음 그림 `assets/images/ipa/places_of_articulation.png`(임시 — 출시 전 Grok 그림으로 교체, 출처 표기 넣지 않음 = 사용자 지시). 소리 = `tools/tts/letters_tts.py`(edge-tts `kk-KZ-AigulNeural`, venv `~/.venvs/kk-corpus`).
- 비어 있는 데이터: `L1.json` episodes [], `kk_words.csv` 머리줄, vocab themes [], 문법 레슨 없음, `kKkAffixes` [].
- 확인: `flutter analyze` 0, `flutter test` 19개 통과(넘침·결제 시트·저장 이름 이전).

## 알아 둘 것
- 새 코드에서 SharedPreferences 키·기기 폴더는 `pk('이름')`(kk_ 접두), 에셋은 `assetPath('assets/…')`, 음성 AssetSource 는 플레이어 `audioCache` 접두로. 학습자 이름·성별·표시 언어·로그인만 접두 없이 공유.
- 글자 소리는 사람이 들어 확인하지 않았다 — ә·ө·ү 등 모음 하나만 합성한 파일이 글자 이름으로 읽혔을 수 있음. 이상하면 `say` 를 바꿔 `letters_tts.py --force`.
- 홈 화면에 스페인어 템플릿 문구(「¡Hola!」 등) 남아 있음 — 콘텐츠 작업 때.
- 빌드 번호: 로컬 Zealot 빌드 6 까지. CI 실행 번호가 아직 작으니 Zealot 은 로컬 `--build-number=<7 이상>`.
- 절벽 순위표 CSV 는 외국 인명이 섞여 저장소 밖 M6 `~/corpus/kk/out/lang_kk_top2500.csv`(말뭉치·분석기 모델 `~/corpus/kk/`).
- iOS 빌드 뒤 pbxproj·xcscheme·xcworkspace·swiftpm 잡음은 되돌린다. 아이콘은 uk 세션 담당.
- 2026-11-09 M6 디스크가 가득 차 명령이 한때 멈췄다 — 빌드 전 `df -h ~` 확인.

## 사용자가 할 일
1. TestFlight 빌드 2611091205 설치 확인, 「문자와 발음」 소리 몇 개 들어 보기.
2. (출시를 정할 때) 스토어 상품 등록 — `app/docs/STORE_PRODUCTS.md`. 개발자 포털 App ID 에 Sign in with Apple.
3. 결제 시트에서 종합 평생 정가(469,000) 취소선을 보일지 결정(PRICING.md 「할인 없음」과 일본어앱 표기가 다름 — 지금은 일본어앱과 같이 표시).

## 작업 규칙(2026-11-09 uk 경유 사용자 지시)
- **Grok 프롬프트 최소화**: 공통 규칙(화풍·인물·구도)은 저장소 문서에 한 번만 적고, 방 첫 메시지에서 "앞으로 파일 이름 한 줄만 보낸다"고 약속한 뒤 채팅은 한 줄씩. 그림이 처음과 달라지면 최초 통과 그림을 기준으로 맞춘다(이미 만든 것은 그대로).
- **회화에 감정 열**: 회화를 만들 때 줄마다 음성(TTS)에 쓸 감정 열을 넣는다.
- **회화는 일상 속에서 터지게**(2026-11-09 정정 반영): 반전·러브·플러팅은 비율 기준대로 다 넣는다(줄이지 않음). 다만 가게·식당·길·집·학교·직장·약속·전화 같은 실제 일상 장면과 그 자리의 실제 표현 흐름 안에서 터지게 하고, 일상과 동떨어진 비현실적 설정·판타지로 가지 않는다. 원칙 페이지 §9 https://talkverse.uk/talkverse/dialogue-rules/
- **Grok 답은 3분까지만(사용자 지시 2026-11-10)**: 넘으면 그 대화의 생성을 중지(토큰 낭비 방지) — `tools/grok/grok_text.py` 가 180초 상한·중지 단추/Escape 로 처리.
- **Grok 은 PC 에서**: PC 크롬 포트 9257(프로필 `D:\chrome-grok\kk`, M4 `GROK_CHROME_PORTS.md` 에 배정). PC 작업 스케줄러 `Grok-Chrome-kk-9257`(john, 2026-11-18 사용자 허락으로 등록) → M4 에서 `ssh -fN -L 9257:127.0.0.1:9257 pc` + `grok_cookie_sync.py 9231 9257`. 모델은 「빠른」(11-18). 한도는 공유라 회차는 작게.

## 현재 상태·다음 할 일 (2026-11-10 세션 종료 시점)
- 회화 150편: Claude 초안 → Grok 카자흐어 점검 완료(고친 줄 3, 원어민 확인 111줄 질의 지적 1건 원문 유지), r1_love_a23 은 찻잔 농담 겹침으로 「짠 밀크티」로 새로 씀(Grok 미점검).
- **Gemini 검수 0/150 — 다음 할 일 1순위.** 도구·150편 프롬프트 준비 끝(`tools/grok/gemini_send.py`·`gemini_batch.py`·`gemini_probe.py`·`gemini_wait_run.sh`, 틀 `tools/prompts/review_gemini_kk.md`, `data/review/dialogues/prompts/`). 재개: 사용자가 PC 크롬 9257(`D:\chrome-grok\kk`)에 구글 로그인 + 3.1 Pro 선택 → M6 `ssh -o BatchMode=yes -f -N -L 9257:127.0.0.1:9257 Administrator@100.127.143.37` → `bash tools/grok/gemini_wait_run.sh > data/review/dialogues/log.txt`(한 번에 한 건·60초 간격, BLOCKED/BADMODEL 이면 멈춤). 11-09 밤 uk 가 이 크롬 쿠키를 다른 크롬으로 복사하다 구글 세션이 끊김 — 쿠키 복사로 로그인하지 말 것.
- 그 뒤: 지적 반영(실제 오류만) → 사용자 리뷰 → 로더를 R 구조로 옮기고 빌드(Android·iOS 함께) → 장면 컷(아트 저장소 `talkverse_art/scene/kk/<편>/cutN.jpg`) → 회화 음성(D1 `audio_lines` + R2 `audio/kk/…`, 표준 `~/talkverse/ja/docs/DIALOGUE_AUDIO.md`).
- 단어 그림: talkversehanja `talkverse_art/words/kk.csv`(1,190, 그림 가능 327)·`kk_food.csv`(50) 푸시(17ec8a46) → uk 가 178장(겹치지 않는 128 + 음식 50) 공개 완료.
- DB: 회화 본문은 D1 표 없음(앱 에셋·저장소가 정본), 음성·장면 컷은 아직 없음 → 올린 것 0.
- Grok 은 주간 한도(11/16 초기화)까지 쓰지 말 것, 쓸 때는 답 3분 상한.
- 11-10 디스크 정리: app/build·.dart_tool·android/.gradle·ios/Pods·__pycache__ 삭제(다음 빌드 전 `flutter pub get`·`pod install`). 터널·Grok/Gemini 탭은 닫음.

## 2026-11-22 — 콜드 출시 준비(사용자 「막힌 것은 각자 판단대로 완료」, 빌드 범위 「콜드출시 가능할 때까지」 — uk 경유)
세션이 스스로 고른 것(사용자 확인 전):
- **회화 = Grok 대사 45편만**(급마다 30%: R1 27·R2 11·R3 7, 반전·형식 고르게 `data/grok/rewrite_45.txt`). 2026-11-18 원칙대로 Claude 초안 150편은 `data/drafts/` 로 빼 앱에 넣지 않음. 「빠른」 모드는 초안 대사를 첨부하면 베끼므로 대사 칸을 비운 뼈대(`tools/grok/brief.py`)를 보냄. 나머지 105편을 Grok 으로 쓸지는 사용자 결정 대기.
- **사용자 리뷰는 건너뜀**(uk: 「사용자 리뷰 — 그냥 진행」). Gemini 검수는 M4 9226(chrome-grok-vi, 구글 로그인된 공용 프로필)에서 페르시아어 다음 차례 — fa 가 「9226 끝」을 보내면 `GEMINI_CDP_PORT=9226 /usr/bin/python3 tools/grok/gemini_batch.py data/review/dialogues/list.tsv -j 1 --gap 60`(M6→M4 `ssh -fN -L 9226:127.0.0.1:9226 macmini4`), 끝나면 9226 크롬을 끈다. 지적 중 실제 오류만 Grok 에 다시 쓰게 해 반영(Claude 가 대사를 고치지 않음). **[12-02 무효: 9226(chrome-grok-vi)은 베트남어 세션 전용 — 아래 「크롬은 자기 것만」]**
- **서버 원고**: ScriptSync(일본어앱 빌드 113·114) 이식, `assets/data/script_rev.json` 은 rev 0 자리표 — Gemini 반영 뒤 `cd app && python3 tools/script_publish.py --init` 으로 rev 1 올리고 커밋(R2 `script/kk/`, 읽는 주소 `https://auth.talkverse.uk/art/script/kk/…`).
- **빈 메뉴 채움**: 단어표 1,190(talkversehanja kk.csv) · 주제 단어(품사별 빈도순 + 음식 50) · 표현 66 · 접사 18(표준 문법 규칙) · 동사 80 활용(규칙 생성, 불규칙 есту, 단어표의 шықу 철자는 동사표에서만 шығу 로) · 언어감각 7급(문장은 Grok 회화에서 `tools/build_sense_course.py`, 설명만 한국어, 영상 없음 = 「영상 준비 중」).
- **장면 컷 10장**: 캐릭터 시트가 없어 시트 1 + 컷 10(3편 4+3+3). uk 그림 순서 ru → ar → hi → **kk** → my → pt, 힌디어앱의 「Grok 끝」이 시작 신호, 끝나면 크롬 끄고 「Grok 끝」을 uk·미얀마어앱에. 통과는 세션 판단.

남은 것: Gemini 45편 → 반영 → 서버 --init → 시트·장면 컷 → 빌드(Zealot·TestFlight, 빌드 번호 7 이상) → uk 에 통합 앱 연결 한 줄(커밋·`kk_app`·새 의존성 video_player·crypto·새 에셋 script_rev.json·grammar/·rev).

## 2026-11-22 저녁 — 결과·남은 것
- **Gemini 검수 44/45 끝**(Gemini 4 **Neon** — 3.1 Pro 가 없어짐, M4 9226, 결과 `data/review/dialogues/<id>_gemini.md`). 남은 1편 `r3_work_a2` — Neon 한도가 22:45 에 초기화돼서 남김. 9226 크롬은 끔(M4 0개). **[12-02 무효: 9226(chrome-grok-vi)은 베트남어 세션 전용 — 아래 「크롬은 자기 것만」]**
  - 새 탭이 「자동」 모드로 떠서 `tools/grok/gemini_send.py` 가 선택기에서 Neon 을 고르게 고침(`GEMINI_MODE` 로 바꿀 수 있음, 카본은 클릭해도 안 바뀜). 백그라운드 작업이 두 번 죽어 배치는 `screen -dmS kk-gemini` 로 돌림.
  - 지적 수(①문법·③말투·④한국어·⑤풍습): 31·19·39·29, ②「교과서체」는 거의 모든 편. Gemini 의 문법 지적 중 틀린 것도 있음(түсу+탈격 강요, келмейді ме, рахмет 표기).
- **Grok 반영 아직** — 도구 준비 끝: `zsh tools/grok/fix_run.sh data/grok/fix_list.txt`(규칙 `tools/prompts/fix_grok_kk.md`: Grok 이 동의하는 실제 오류만 다시 씀, 취향 지적은 둠) → `python3 tools/grok/fix_apply.py --write` → `python3 tools/check_dialogues.py --fix-rd` → `python3 tools/build_sense_course.py` → `python3 tools/build_legacy_levels.py` + version.json db+1 → `cd app && python3 tools/script_publish.py --publish`(rev 2, 깔린 앱이 받음). **PC 크롬이 막혀 멈춤**: 18:16 재부팅 뒤 D: 디스크 과부하(uk 추정) — pl·hu·kk·mn 크롬 모두 grok.com 빈 화면. uk 가 「PC 크롬 풀림」을 보내면 pl → hu → kk → mn 순서로 켬. 켜기 전 9231→9257 쿠키 동기화·빠른 모드.
- **서버 원고 rev 1** 올림(46 파일, `https://auth.talkverse.uk/art/script/kk/index.json` 200).
- **장면 컷 12장 게시**(`/art/kk/scene/manifest` count 12) — `ssh macmini4 'zsh -lc "cd ~/talkverse-uk && /usr/bin/python3 tools/grok_art.py scene kk"'` 로 직접(uk 허락). 다음에 컷을 푸시하면 uk 에 「art 당겨 주세요」.
- **심사 전 빈 화면 정리**(`e2a18c4`): 학습 탭 = R 회화 목록(옛 L 목록은 전 급 「준비 중」이었음), 문장 카드·말하기·청크 검색·오늘의 학습은 옛 `L1~L3.json`(DB turns)만 읽어 비어 있었음 → `tools/build_legacy_levels.py` 가 R 회화에서 생성(441문장). 회화를 바꾸면 이 스크립트 + version.json db+1. 영상 칸은 주소 있을 때만.
- 빌드: Zealot 7 · TestFlight 2611221913.
- 사용자 결정 대기: 나머지 105편 Grok 작성 여부.

## 2026-11-23 새벽 — 60편·음성·커리큘럼·문법 서버
- **회화 60편**(사용자 「카자흐어 60편만 우선 완성」): 초안 105편 중 15편(R1 3·R2 6·R3 6, `data/grok/rewrite_15.txt`)을 M4 크롬 9257(`~/chrome-grok-kk`, `GROK_HOST=m4`)에서 Grok 빠른 모드로 → 앱(R1 30·R2 17·R3 13). 서버 원고 **rev 2**(61 파일). 나머지 90편은 그 뒤(사용자).
- **회화 음성 60편 1240줄**: Azure kk-KZ(Aigul·Daulet) 작업 기계에서 미리 생성 `doppler run -p keys -c prd -- python3 tools/tts/azure_pack.py <편…|all> --upload`(R2 audio/kk + D1 audio_lines). 앱은 `DialogueAudio`(서버 녹음이 지금 대사와 같을 때) → 기존 합성. 키는 앱에 넣지 않음(uk). 대사가 바뀐 편은 그 편만 다시.
- **토크버스 커리큘럼**: 일본어 기준(ja ceb91c3) 옮김 + 칩 줄 Wrap(c941757). 홈 카드로 보임(사용자 「넣어야지」). AI 회화 작성은 `kCustomScriptLive=false` 숨김.
- **언어감각 10급**: L8~10 은 Claude 작성(`data/sense/claude_levels.json`, 사용자 「언어감각 10급은 클로드로만」), 빈 스텝 숨김 + 서버 목록 그대로(테스트 `test/grammar_server_test.dart`).
- **Gemini 자동 이어 돌리기**: screen `kk-gem-auto`(`tools/grok/gemini_auto.sh`) — 검수 안 된 편(지금 16: r3_work_a2 + 새 15)을 M4 9226 에서, 남이 쓰면 30분 뒤, 한도면 1시간 뒤, 0 이면 끝. `data/review/dialogues/WAIT` 가 있으면 멈춤. 9226 은 00:05 에 로그아웃이었다가 hu 가 복구했다고 알림(사용자 허락이라고 hu 전언). **[12-02 무효: 9226(chrome-grok-vi)은 베트남어 세션 전용 — 아래 「크롬은 자기 것만」]**
- **보류(uk 「재개」 전 Grok 금지)**: 옛 45편 Gemini 지적 반영 41편(3편은 `data/grok/fix/` 에 받음, 도구 `fix_run.sh`·`fix_apply.py`).
- 빌드: Zealot 8 · TestFlight 2611230007. iOS 는 디스크 10GB↑·`pgrep -x xcodebuild` 확인 후, 끝나면 build/ 삭제(uk 규칙).

## 2026-11-23 03시 — Gemini 60편 검수·Grok 반영 끝
- 사용자 「그록사용해!」 → 옛 45편 Gemini 지적 Grok 반영 140줄 + 새 16편 48줄(M4 9257 `GROK_HOST=m4`, `tools/grok/fix_run.sh` → `fix_apply.py --write`, 둔 지적은 이유와 함께 `data/grok/fix/applied.md`). 지난 expressions 정리, 서버 원고 **rev 4**, db 7, 바뀐 편 음성 다시(1240줄).
- Gemini 60편 검수 끝(9226, 사용자가 직접 로그인 — 쿠키 복사는 실패·금지). `gemini_send.py` 는 「로그인」 단추가 보이면 LOGGEDOUT 으로 물러남. 자동 예약 screen `kk-gem-auto` 는 WAIT 로 멈춰 둠(남은 편 0). **[12-02 무효: 9226(chrome-grok-vi)은 베트남어 세션 전용 — 아래 「크롬은 자기 것만」]**
- 남은 것: 나머지 초안 90편(사용자 결정), 원어민 확인.

## 2026-11-28 — 세션 닫음(uk 「베트남어·일본어만 남기고 언어 세션 닫음」, 사용자 지시)
- **다시 열면 먼저** `~/talkverse/CHANGES.md`(전 앱 변경·공지) 를 읽는다.
- **끝난 상태**: 회화 60편(Gemini 검수·Grok 반영·음성 1240줄), 서버 원고 rev 5, 커리큘럼 JSON rev 2, 이용권(PAYWALL_SPEC)·로그인 제공자·iOS 시작 복원 끔·심사 수정(87095c4). 「데이팅앱」→「언어교류앱」(c6a7123): 앱·서버 원고엔 원래 없음, 초안 1곳·작성 프롬프트만 바꿈, 대사 목록 0줄, rev 그대로.
- **켜 둔 것 없음**: Grok·Gemini 크롬·터널·screen 루프·예약 0(PC 작업 스케줄러 `Grok-Chrome-kk-9257` 는 등록만, 트리거 없음). 음성·그림·빌드 백그라운드 없음.
- **멈춤 규칙(uk 전달, 사용자 말할 때까지)**: Grok 전부 중지(11-26), Gemini 는 베트남어만(11-25), 단어 작업·단어 그림 베트남어만(11-25), 회화 그림은 공개 편만. 첫 출시 언어 = 베트남어.
- **커밋 안 한 변경(중간 산출물, 일부러 둠)**: `data/review/dialogues/prompts/*.md` 55·`list.tsv`(gemini_prompts.py 가 다시 만든 검수 프롬프트), `data/grok/brief/*.json` 15(초안 재작성 브리프), `.wrangler/`·`app/.wrangler/`(캐시 — 지울 후보). 필요 없으면 `git checkout -- data/review/dialogues` 로 되돌려도 됨.
- **사용자에게 물을 것**: 남은 초안 90편(R1 60·R2 19·R3 11 쪽, `data/drafts`)을 Grok 으로 다시 쓸지 — Grok 중지가 풀린 뒤에만 가능. 원어민 확인 목록(`docs/DIALOGUE.md`).
- 마지막 빌드: Zealot 9(https://apps.talkverse.uk/ABjlY/655)·TestFlight 2611230337 — 11-23 오후 수정(이용권·로그인·복원)은 단독 빌드엔 아직 없음(통합 앱 1.0.0+15 에 묶임).
- **11-29 임시 파일 정리**(uk 「언어세션들에 임시파일 삭제 요청」): app/android/.gradle·app/ios/Pods·.wrangler 2·__pycache__·옛 로그 5(Grok·Gemini·TTS 실행 기록)·scratchpad 지움 → 약 15MB(build/·.dart_tool 은 11-23 에 이미 지움). 남김: 커밋 안 한 검수 프롬프트·브리프, 초안, 서명 키.
- **다시 열면 할 일(11-29 공지)**: `~/talkverse/VI_STANDARD.md` 항목(L 표기·언어감각 S1~S10·열람 기록·결제 문구) 확인, 단계 이름 R→L 화면 글자, 언어감각 무료 S5(freeSenseLevels 기본값·잠금). 카자흐어 출시 예정 2027 가을(미얀마어 다음).

## 2026-12-01 — 절벽 이름 L0A·L0B·L1~L3 + 베트남어 기준(VI_STANDARD) 맞춤
- 화면 글자만: 절벽 `cliffLabel`(lib/core/cliff.dart), 단어·앱 소개·홈 메뉴·표시 언어 사전, 회화 이름 L1~L3(R0·R4·R5 편 없음). 내부 키 R1~R5·편 id 그대로.
- 언어감각 S1~S10(`senseLabel`), 무료 S5(기본값 5, `curriculum_kk.json` rev 4 = 서버 rev 3 과 내용 같음).
- 열람 기록 v2: `lib/usage_log.dart`(공용 복사)·`lib/services/usage.dart`, 화면 ID conv/<편>·sense/<회>, 목록 `app/tool/usage_catalog.json` 80개(무료 40·유료 40, `python3 tools/usage_catalog_kk.py`). 내 정보 열람률 칸, 결제 화면 이용 기록 한 줄. 문법 스텝 화면은 kk 에 없음. 맞춤 회화 메뉴는 숨김 그대로(§6 해당 없음).
- 테스트 43건 통과, analyze 0. 빌드·실기기 확인은 안 함.
- 회화↔구간 어긋남은 재지 못함: 회화 줄에 사전형(lemma)이 없고 카자흐어는 접사가 붙어 형태 분석이 있어야 함.
- 살필 것(안 고침): ① 홈 「오늘의 미션」(main_screen `_TodayMission`)이 L1 편을 다 외우면 잠금 확인 없이 L2 편을 연다. ② 앱 소개 각주 「누적 89.2%」와 표의 88.5%(cliff.dart)가 다르다. 사전의 옛 키(49개·522개)도 화면 글(45·477)과 달라 번역이 안 나온다.
- **12-01 절벽구간 분석 아티팩트**(분석만, 앱 구간은 그대로): https://claude.ai/artifact/BfW2F52UsFkrCGYe5J9t6q — 끝 순위 L0A 44 · L0B 61 · L1 607 · L2 3,048 · L3 4,400 · L4 6,846(전체 누적 54.9/59.9/81.9/92.8/94.6/96.4%). 회화 60편 아는 낱말(누적) 50.6/55.4/84.0/94.0/95.3/96.6%, 담은 구간 낱말 95.5/100/39.0/6.7/2.0/1.3%, 90% 배치 L1 11 · L2 39 · L3 3 · L4 7편. 도구 `tools/corpus/cliff_report_kk.py`(전체 빈도표·페이지 원본은 저장소 밖 M6 `~/corpus/kk/out2/` — 인명 섞임). 회화는 같은 분석기(stanza)로 쪼개 맞춤.
- 12-01 잠금 구멍 고침(4be2afc): 홈 「오늘의 미션」·옛 회화 목록 → L2 이상은 이용권 확인. 언어감각 「마침 · 다음 회」는 원래 확인하고 있었음.
- 12-01 한국어 확정안 방식 값(ko 세션 요청, 교착어 견줌용 — 이름 빼고 상위 5,000 합 = 100%): 끝 34 · 47 · 325 · 1,281 · 2,623, L4 = ~5,000. 전체 누적 51.1/56.0/76.6/86.8/90.9/93.6%, 접사 토큰 39.3%, L0 안 접사 20개. 도구 `tools/corpus/cliff_ko_method_kk.py`. uk 방식(위 줄)과 값이 다른 것은 표를 5,000에서 자르고 이름을 뺐기 때문.
- **12-01 아티팩트 2판(사용자 「3048단어로 모집단을 해서 만들어봐」)**: 이름(2.9%) 빼고 빈도 상위 3,048개 합 = 100%(전체 대사의 91.6%). 끝 순위 **32 · 44 · 272 · 968 · 1,245 · 1,627**, 그 뒤 ~3,048 은 L4 밖. 회화 60편 아는 낱말(누적) 46.4/50.6/76.6/86.9/88.9/91.1%, 90% 배치 L2 20 · L3 9 · L4 31편(L1 0). 같은 모집단을 한국어 방식(L3 = 나머지 60%, L4 = 끝까지)으로 끊으면 32 · 44 · 272 · 968 · 1,823. 위의 44·61·607·3,048… 과 34·47·325… 는 옛 값. 다시 만들기: `cliff_report_kk.py <full.csv> <out> <모델> 3048`.
- **12-01 아티팩트 3판 = 지금 값(사용자 「L3에서 끊자 소수언어잖아」·「절벽구간은 모집단 2000개까지를 기준으로만」)**: 이름 빼고 빈도 상위 2,000개 합 = 100%, L3 에서 끝. 끝 순위 **29 · 40 · 224 · 726 · 915**, 916~2,000 = L3 밖. 회화 60편 아는 낱말(누적) 43.8/48.8/75.3/85.0/86.1%, 90% 배치 L2 17 · L3 43편. 위의 3,048·5,000 기준 값은 모두 옛 값. 다시 만들기: `cliff_report_kk.py <full.csv> <out> <모델> 2000`. 앱 구간(45·62·160·477)은 아직 안 바꿈.
- **12-02 대기(uk 공지)**: 레벨 뜻(L0~L4)·회화 다시 쓰기는 전 언어 공통으로 정해졌으나 소수언어(kk 포함)는 사용자가 다시 정해 줄 때까지 대기 — 회화 분류·새 회화 작성·앱 구간 변경은 시작하지 않는다. 절벽 값(L3 끝 915)은 그대로. 사용자가 kk 창에서 정하면 그것이 우선이고 uk 에도 알린다. 내용 = `~/talkverse/NOTICES.md` 「12-02 레벨의 뜻과 회화 다시 쓰기」.
- 12-02 아티팩트 4판: 회화별(편마다) 배치·커버율 부분 뺌(사용자 uk 창 「회화별 절벽구간 낱말 커버율은 삭제」). 다시 시작할 때는 한 페이지 「카자흐어 절벽구간과 진행률」 구성으로(NOTICES 12-02).
- 12-02 주의: 4판은 베트남어 도구(cliff_levels.py)가 그날 다른 끊는 법으로 바뀐 탓에 L2·L3 끝이 386·726 으로 잘못 나갔음 → 끊는 법을 kk 도구 안에 고정하고 5판에서 726·915 로 바로잡음(몇 분 사이).
- **12-02 L0 「자주 쓰는 문장」 초안**(uk 공지, 사용자 「소수언어에도 L0는 지금 작성」): 200문장(하루 20 × 10일), 문장마다 독음·뜻 — `data/l0/kk_l0_draft.tsv`(고칠 때 여기) → `data/l0/kk_l0_sentences.json`(`tools/corpus/l0_build_kk.py <full.csv> <모델>`). L0 낱말(1~40위, 접사 26 포함) 40/40 덮음(자동 분석 기준). **Claude 초안 — 원어민·Gemini 검수 전, 음성·앱 반영 안 함(대기).**

## 2026-12-02 — L0 게시·음성, 소수언어 회화 계획, 한 페이지 아티팩트
- **L0 「자주 쓰는 문장」 게시**(사용자 uk 창 「L0는 리뷰없이 바로 게시, 음성도 바로 반영」): 앱 `lib/screens/l0_course_screen.dart`(a8d748a) — 200문장·하루 20·2일차부터 누적 복습(필수, 뒤집고 아는 문장만 체크)·달성률과 칭찬, 홈 카드, 무료, 열람 기록 `l0/dNN`, 화면 목록 90개. 자료 `app/assets/data/sentences/kk_l0_sentences.json`(원본 `data/l0/kk_l0_draft.tsv` → `tools/corpus/l0_build_kk.py`). 원어민 검수 전. 그림은 사용자가 이 창에서 말할 때까지 그리지 않는다.
- **L0 음성**: Azure 남·여 판 400줄 올림 — `CLOUDFLARE_ACCOUNT_ID=8112cfd34ae39ba9d47725ed5409d638 doppler run -p keys -c prd -- python3 tools/tts/azure_pack.py l0 --upload`(편 id `l0_d01`~`l0_d10`, 턴 = 묶음 안 차례). 문장을 고치면 그 묶음만 다시. **계정 id 를 주지 않으면 wrangler 가 계정 둘 사이에서 멈춘다**(11-29 에 `.wrangler/` 캐시를 지운 뒤부터).
- **소수언어 회화 계획 확정**(사용자 mn 창, uk 전달): L3 까지 · 새 회화 L1 20편×8턴 · L2 30편×12턴 · L3 는 턴 제한 없이 도메인별 · 옛 회화는 거의 다 L3. **새 회화 쓰기는 아직 시작 안 함**(누가 쓰는지 사용자 결정 대기), 앱 화면도 그대로.
- **아티팩트 = 「카자흐어 절벽구간과 진행률」 한 페이지**(같은 주소 6판, 베트남어 형식): `tools/corpus/cliff_progress_kk.py <full.csv> <out> <모델>`(옛 cliff_report_kk.py 는 지움). 옛 회화 분류(베트남어 기준 90%·밖 4종 이하·L2 구간 3종 이상): L1 0 · L2 9 · L3 51편(도메인 임시: 여행 12·생활 10·연애 12·친구·문화 11·일·공부 6), 편별 값은 `~/corpus/kk/out2/cliff_progress_kk.json`. 만나는 낱말: L0 40/40 · L1 71/184 · L2 57/502 · L3 20/189. 95% 목표를 소수언어에 둘지는 미정.

- **12-02 크롬은 자기 것만(uk)**: M4 9226(`~/chrome-grok-vi`)과 그 터널은 베트남어 세션 전용 — 쓰지도 끄지도 않는다. kk 의 Gemini·Grok 은 kk 포트 9257·프로필 `~/chrome-grok-kk` 로만(도구 기본값 바꿈: `gemini_send.py`·`gemini_auto.sh`). 구글 로그인은 사용자가 그 크롬에 직접(쿠키 복사 금지) — 안 돼 있으면 이 창에서 사용자에게 요청하고 보류. 터널은 내가 연 pid 만 끈다. 지금 kk 크롬·터널 없음, Gemini·Grok 정지 그대로.- **12-02 L2 편 수 확정(사용자 kk 창 「옛 9 + 새 21 로 맞추자」)**: L2 = 남긴 옛 9편 + 새로 쓸 21편 = 30편(12턴). L1 은 새 20편(8턴) 그대로. 아티팩트 7판·도구 PLAN 반영. 새 회화 쓰기는 아직 시작 안 함(누가 쓰는지 미정).
- **12-02 사용자(kk 창) 「카자흐어는 제미나이가 프롬프터를 쓰게 해」**: 카자흐어 새 회화는 Gemini 를 쓴다. 뜻 확인 중(Gemini 가 회화를 쓰는지 / Gemini 가 프롬프트를 쓰고 다른 쪽이 회화를 쓰는지). kk 전용 크롬(M4 9257, `~/chrome-grok-kk`)에 사용자 구글 로그인이 필요 — 로그인 전에는 시작 못 함. 9226 은 쓰지 않는다.
- **12-02 사용자 결정(kk 창)**: Gemini 의 역할 = **L0 는 검수, L1~L3 는 Gemini 가 직접 작성**. kk 전용 크롬(M4 9257)에 구글 로그인이 돼 있어야 시작.
- **12-02 사용자(kk 창) 「제미나이에는 한 다이얼로그씩 요청해」**: Gemini 에 새 회화를 쓰게 할 때 한 번에 한 편만 요청한다(여러 편 묶어 보내지 않음).
- **12-02 사용자(kk 창) 「{name}. 이름 그냥 정해서 진행해」**: 새 회화의 학습자(A)는 {name} 자리 대신 정한 이름을 쓴다 — **Джин(진)**(남녀 어느 쪽으로도 읽히는 이름으로 Claude 가 고름). 옛 회화의 {name} 은 그대로.
- **12-02 사용자(kk 창) 「바꿔」**: 옛 회화 60편의 `{name}` 도 **Джин(진)** 으로 바꿈 — speakers.A 60편 + 대사 1턴(r1_love_a22). 서버 원고 rev 6, db 8, r1_love_a22 음성 다시 올림. 학습자 목소리(남·여 판)는 화자 A 기준이라 그대로. 미공개 초안(data/drafts)의 {name} 은 안 바꿈.
- **12-02 사용자(kk 창) 「레벨별 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」**: 새 회화는 자연스러움이 먼저. 구간 낱말은 참고로만 주고 억지로 넣게 하지 않는다. 낱말 폭을 벗어났다는 이유로 고치거나 다시 쓰게 하지 않는다.
- **12-02 사용자(kk 창) 「랜덤 챗방-> 언어교류앱으로 수정」**: 새 회화의 장소로 「랜덤 챗방」을 쓰지 않는다 — 언어교류앱으로.
- **12-02 아티팩트 주소 바뀜(세션 계정이 lab → jhaha 로 바뀌어 옛 주소 BfW2F52U… 는 이 세션에서 못 고침)**: 진행률 = https://claude.ai/artifact/6jzrX2NVkcwPc1VBPMDhvH (slug 2e7e95d5-066a-4504-8a84-f79968fedf12, 「리뷰 진행률」 구획 + 리뷰 페이지 링크 추가) · 리뷰 페이지 = https://claude.ai/artifact/M1zFWoUq9aERFQav5kgLL8 (slug a21a0e0e-c1bd-476b-b406-5e0f888c0309, db `reviews/kk_v1` notes{id: 글}). 다시 만들기: `python3 tools/review/review_page_kk.py`(→ data/review/page/index.html) → `cliff_progress_kk.py`(→ ~/corpus/kk/out2/progress/index.html, 올릴 때는 `data/_local/progress/` 로 복사 — 저장소 밖 파일은 올리지 못함, 이 폴더는 gitignore).
- 12-02 Gemini(자동 모드)는 긴 답을 자주 끊는다 → L0 검수는 5문장씩(`data/l0/review/part/`), `GEMINI_MODE=자동 GEMINI_MUST='|' GEMINI_STABLE=4`.
- **12-02 저녁 학습자 이름 = 알렉스(남)·스텔라(여), 나라 언급 없음(사용자 uk 창 「전 언어 적용」, uk 공지)** — 위의 Джин 은 무효. 원고는 `{name}` 자리로 되돌리고(60편), 앱이 이름이 비었을 때 성별에 따라 Алекс·Стелла 로 채운다(`LearnerPrefs.defaultName`), 이름 묻는 창은 끔, 음성 여성판 이름 Эмма → Стелла. L0 「Мен Кореядан келдім」 → 「Мен шетелден келдім(외국에서 왔어)」. 서버 원고 rev 7 · db 9 · 음성 r1_love_a22·l0_d05 다시 올림. 새 회화 요청문의 A = Алекс(받은 뒤 `{name}` 자리로 바꿔 넣는다).
- **12-02 Gemini 결과**: L0 검수 200/200 받음(고침 제안 23건 — 리뷰 페이지에 모음, **앱 미반영**) · **L1 새 회화 20편 받음**(`data/newconv/raw/`·`parsed/`, 앱 미반영·검수 전, 리뷰 페이지에 올림). 도구 `zsh tools/grok/newconv_run.sh data/newconv/list_l1.tsv 8`(한 편씩, 편당 약 1분). **Gemini 「자동」 모드는 가려진 탭에서 답이 멈춘다 → `GEMINI_FG=1` 필수.** 다음: 사용자 리뷰 → 반영해 앱 회화 형식으로 넣기(L1 = R1 자리? 미정) → L2 21편(연애 위주 12턴, plan_l2 아직 없음).

## 참고 — 음성학·조음 자료(문법 세션, 12-02)
- 위치 `~/talkverse/grammar-anim/phon/`(읽기만, 필요한 것은 복사). 안내 `phon/data/README.md`. 입 단면 조음도 SVG 는 `src/commons/sagittal_cc0/`(CC0) 우선.
- **카자흐어는 PHOIBLE 에 없어 음소 표가 비어 있음** — 발음 화면을 만들려면 카자흐어 음소 목록을 여기서 따로 마련해야 한다(아직 안 함).

## 출시국 43개국 — `~/talkverse/LAUNCH_COUNTRIES.md` (12-02 확정, uk 전달 12-03)
- 첫 출시는 한국 1개국. 중국 본토 제외. 스토어 등록·설명문의 나라는 이 목록대로, 인도는 현지 가격.
- 카자흐어에 걸리는 점: **카자흐스탄이 출시국에 들어 있다**(중앙아시아·몽골 3 = 우즈베키스탄·카자흐스탄·몽골). 러시아·키르기스스탄 등 카자흐어 화자가 있는 다른 나라는 목록에 없으니 스토어 문서에 적지 않는다.

## 2026-12-03 — 옛 회화 60편 내림 · 새 회화는 섀도잉식 요청문으로
- **사용자(kk 창) 「내려」**: Gemini 가 검수해 넣은 옛 회화 60편(R1 30 · R2 17 · R3 13)을 앱 자료와 서버 원고에서 내림. 서버 원고 **rev 8**(파일은 sense_course.json 하나), `version.json` db 10, 옛 L1~L3.json 은 0편. 되살리려면 git 에서 `app/assets/data/dialogues/R1~R3` 을 되돌리고 `build_legacy_levels.py` → `script_publish.py --publish`.
- **그대로 둔 것**: R2 음성(`audio/kk/` 1,240줄)·D1 `audio_lines`·음성 manifest, `curriculum_kk.json` 의 편 id(앱이 없는 편은 건너뜀)와 서버 커리큘럼, 언어감각 과정(문장은 옛 회화에서 뽑은 것), 장면 그림, 옛 Grok 검수용 요청문 `data/review/dialogues/`.
- **지금 앱에서 비는 화면**: 회화 목록·커리큘럼 단계·홈 「오늘의 미션」·문장 카드·문장 말하기·청크 검색(옛 L 파일을 읽는 화면). **기기에서 빈 화면이 어떻게 보이는지 확인 안 함. 새 빌드도 안 만듦** — 깔린 앱은 서버 rev 8 을 받아 편을 숨긴다.
- 회화가 있어야 도는 테스트 4개는 건너뜀(`test/curriculum_test.dart` `noConv`), 화면 목록 검사는 conv 0편으로(`test/usage_test.dart`) — **새 회화를 넣으면 되돌릴 것**. 화면 목록 30(무료 20 · 유료 10) → uk 가 올려야 함.
- **새 회화 요청문**: `tools/grok/shadow_prompts.py <plan.tsv> <턴>`(섀도잉 교재 짜임 — 한 편 한 장면, 한 숨 길이 입말, 통째 표현 풀이. 책 본문은 저장소 밖 `~/corpus/kk/ref_shadowing/`, 싣지 않음). 계획 `data/newconv/plan_l1.tsv`(20편 8턴)·`plan_l2.tsv`(21편 12턴). 어제 옛 요청문으로 받은 L1 20편은 지움. 받기 `zsh tools/grok/newconv_run.sh data/newconv/list_l2.tsv 12`.
- L2 「옛 9 + 새 21」의 옛 9편도 함께 내려갔다 → L2 편 수를 어떻게 맞출지 사용자 결정 필요.

## 2026-12-03 오후 — 회화 방식: Claude 밑글 → 젬마 → Claude 검토 → Gemini 검수 (uk 전달)
- Gemini 가 회화를 쓰는 것은 멈춤. Gemini 가 새 요청문으로 쓴 L2 21편은 `data/newconv/gemini_written/`(쓸지는 사용자 결정).
- **밑글(Claude)**: `data/newconv/draft/l1.txt`(20편×8턴)·`l2.txt`(21편×12턴). 절벽구간 낱말을 넣어 씀(uk: 「절벽구간 커버률 확인하면서 회화작성」, 낮은 구간부터). 커버률 `~/.venvs/kk-corpus/bin/python tools/corpus/cover_kk.py ~/corpus/kk/out2/lang_kk_full.csv ~/corpus/kk/stanza data/newconv/draft/l1.txt data/newconv/draft/l2.txt` → 회화만으로 L0A 100 · L0B 100 · L1 83 · L2 39 · L3 17%(안 나온 낱말은 `draft/cover.json`). L1 에 남은 것은 자막 말뭉치의 싸움·판타지 낱말이 많음.
- **젬마(GB10)**: `python3 tools/grok/gemma_para.py data/newconv/draft/l1.txt`(한 편씩, 있는 편은 건너뜀) → `data/newconv/gemma/`. **차례제 — uk 의 「젬마 시작」을 받아야 돌린다**(베트남어 다음이 소수언어, 9곳이 한 편씩). 다 받으면 uk 에 「젬마 끝」. 받은 것 3편(l1_sh_01~03). 젬마의 카자흐어는 틀린 꼴이 섞임(예: азғанғандыр·Шынықпа·Распы) → 줄마다 검토 필수.
- **검토(Claude)**: `data/newconv/picked/l1.txt` — 줄 끝 출처 g(젬마 그대로)·gc(젬마를 Claude 가 고침: 구간 낱말·핵심 표현 되살림, 다시 젬마에 안 보냄)·d(밑글, 쓸 변형 없음). 뜻이 달라졌거나 문법이 깨진 변형만 버림.
- **Gemini 검수**: `python3 tools/grok/final_review.py prompt data/newconv/picked/l1.txt` → 목록대로 `gemini_send.py`(M4 9257, `GEMINI_FG=1 GEMINI_MODE=자동 GEMINI_MUST='|' GEMINI_STABLE=3`) → `final_review.py read …` → `data/newconv/final/<id>.json`(독음·표현·고친 까닭 포함). 끝난 것 2편(l1_sh_01·02: 16줄 중 Gemini 고침 5).
- 저장소 커밋까지만 — 앱·운영 서버·리뷰 페이지·음성에는 넣지 않음. 끝나면 진행률 아티팩트에 구간별 커버률 표·편 수(도구 `cliff_progress_kk.py` 는 앱 회화 0편에서 0 나누기가 나므로 먼저 고칠 것).
- 프로세스는 pid 로만 끈다(다른 언어도 `gemma_para.py` 라는 이름을 씀 — pkill 패턴 금지).

## 2026-12-03 화면 언어 고르기 (uk 전달, 베트남어앱 d0b2495 를 옮김)

- 코드: `app/lib/core/ui_lang.dart`(21개 = 한국어 + 20개, 카자흐어 빼고 베트남어) · `tr_text.dart`(Text 를 가려 한국어 문구를 자동으로 옮김) · `screens/ui_lang_select_screen.dart`. 처음 켤 때 고르고(`main.dart` `_FirstLang`) 프로필 「언어 / Language」 에서 바꾼다.
- 옛 `l10n_dict.dart`(en·ja·zh 사전)는 없앴다. `tr()`·`trf()` 는 `l10n.dart` 에 남아 `UiLang.tr` 을 부른다. 옛 선택(`app_lang`)은 처음 한 번 이어받는다.
- **`app/CLAUDE.md` §5(표시 언어 4개·l10n_dict) 는 이제 맞지 않는다** — 그 파일은 사용자가 직접 말해야 고친다(다른 세션 전달로는 고치지 않음).
- 번역: 원본 `app/data/i18n/ui_src.json`(`tools/i18n/extract_ui.py`) → 빠진 것 `tools/i18n/todo_ui.py todo` → 하위 에이전트가 `_todo/<코드>.out.json` → `todo_ui.py merge` → `pack_ui.py` → `tools/script_publish.py --publish`. 지침 `app/data/i18n/TRANSLATE_BRIEF.md`.
- 번역 에이전트는 동시에 2개까지(계정 한도 공용, uk 규칙). 차례 영어 → 일본어 → 번체 → 스페인어 → 나머지. 429 가 나면 한 시간 뒤 끊긴 자리부터.
- 학습 자료 뜻풀이 번역(vi a7b98dc·45b7779)은 화면 문구 뒤, 영어 먼저 — 아직 시작하지 않음.
- 12-03 저녁: 화면 문구 번역 20개 언어 끝(764문장 중 756 — 빠진 8은 화면에 안 나오는 개발용 문구), 서버 원고 rev 10. 한두 글자 낱말(요일·모음 글자 이름·조사 뜻풀이 67개)은 `app/data/i18n/fixed.json` 값으로 고정(번역 원고보다 우선). 번역은 하위 에이전트가 했고 표본만 봤다 — 원어민 검수 없음, 특히 미얀마어·크메르어·라오어 문법 설명. 기기에서 아직 안 봄(빌드 없음).
- 「신사 참배 예절 배우기」 같은 다른 언어 앱 예시 문구가 `custom_script` 쪽에 남아 있다 — 카자흐어 예시로 바꿀 것.
- 12-03 밤: 학습 자료 뜻풀이 영어 번역 끝 — L0 문장·언어감각 과정·주제 단어·빈도 단어 뜻 1,651항목(묶음 1,627문장, 화면 문구와 겹치는 키는 뺌), 서버 `script/kk/i18n_content/en.json`(고른 언어만 받음). 도구 `app/tools/i18n/extract_content.py`·`pack_content.py --upload`, 지침 `TRANSLATE_CONTENT_BRIEF.md`, 원고 `app/data/i18n/content_tr/en/`. 다른 언어는 아직(uk 차례: 영어 먼저). 새 회화가 앱에 들어가면 회화 뜻도 뽑아 번역해야 한다.

## 2026-12-04 번역표 반영 · 뜻풀이 번역(12/20개 언어에서 멈춤)
- 전 앱 공용 화면 문구 번역표 반영 끝(`app/tools/i18n/apply_menu.py`, 서버 원고 rev 14, `~/talkverse/MENU_DONE.tsv` ff0ca5f).
- 뜻풀이(원문 2,481건) 번역 끝: en ja zh-Hant vi th id ms fil my km hi lo → `app/data/i18n/content_tr/<코드>/`. 원어민 검수 없음.
- **남은 것(사용자 uk 창 「지금 에이전트만 마무리하고 추가 작업은 중지」 — 사용자가 다시 말할 때)**: uz mn es pt de fr it nl 번역(조각은 `python3 tools/i18n/chunk_content.py make <코드>`, 지침 `data/i18n/TRANSLATE_CONTENT_BRIEF.md`, 끝나면 `merge <코드>`) → `tools/i18n/pack_content.py --upload`(뜻풀이는 아직 서버에 올리지 않음 — 앱에는 예전 영어 묶음만) → 빌드·Zealot → `~/talkverse/TR_DONE.tsv` 한 줄 + uk 알림.
- 12-25 kk 문법 세션(Azure, 사용자 「무료 요금제 맞음, 돌려」): 회화 음성 33편 올림(없던 l2_sh_08~21·tv_01~10 + 재녹음 목록의 편 통째로), 서버 목록 121편 2,748줄. 도구가 genders·speakers_f 를 따르고 모르는 이름이면 멈춤. 귀로 듣지 않음.
- 12-25 확인(카자흐어 세션): 서버 음성 목록과 서버 원고 rev 26 대조 — 지금 원고 1,508줄(회화 51편 1,108 + 자주 쓰는 문장 400) 모두 녹음 있음·글 같음, 빠진 줄 0. 여자 학습자판에서 상대가 바뀌는 14편 80줄은 음높이로도 남자 목소리. 어긋난 것은 l1_sh_16 가게 주인 Бақыт(여자)이 남자 목소리로 녹음된 4줄(두 판 8파일) → `~/talkverse/READY/rerecord/kk.tsv`. 나머지 1,240줄은 앱에서 뺀 옛 60편 녹음(앱이 쓰지 않음). 귀로 듣지 않음.
- 12-25 켤 때 첫 화면: 시작 화면(`StartingScreen`)을 먼저 그리고 낱말 저장·서버 원고(3초까지)·그림 목록(쓰던 사람 3초, 처음 10초까지)은 뒤에서 함께(`embed.dart` `_startupWork`). 통합 앱 경우까지 시험 `app/test/startup_gate_test.dart`. **빌드 19 에는 없음 — 다음 빌드(사용자가 말할 때)에 들어감.** 기기에서 시간을 재 보지 않았으니 빌드 뒤 새로 설치해 확인할 것.
- 12-25 그림 내려받기(uk 23:00): 「나중에」= 받지 않고 같은 그림 판은 켤 때 다시 묻지 않음, 받는 중 「그만 받고 앱 열기」는 정말 멈춤(전에는 뒤에서 계속 받음), 프로필 → 설정 「그림 내려받기」에서 남은 장수·크기를 보고 이어 받음. 크기 = 서버 파일 전부 실측(낱말 19KB·장면 폰 51KB·태블릿 160KB, 폰 합계 약 20MB). 늦게 온 서버 원고는 열려 있는 목록에 바로 보임(`core/script_reload.dart`). 서버 rev 28. **앱에서 뺀 화면 문구는 `data/i18n/keep.json` 에 적어 서버 묶음에 남길 것**(이미 깔린 앱이 찾음). 빌드 19 에는 없음 — 다음 빌드부터.
- 12-26 학습 기록 지키기(uk KEEP_PROGRESS_20261226): 자료 번호가 올라 DB 를 다시 채울 때 회화 기록(`user_progress`)을 (단계·편·턴 번호)로 빼 두었다가 되붙임, 전체를 한 트랜잭션으로. 말하기 통과 기록(`speak_best_*`)도 턴 id 에 묶여 있어 이름을 (단계/편/턴)으로 바꾸고 옛 기록은 켤 때 한 번 옮김. 낱말(글자)·동사(원형)·언어감각(회차 id)은 원래 안전. **남은 점**: L0 「마친 묶음」·복습률은 묶음 차례(1~17)로 저장 — `kk_l0_bundles.json` 의 묶음 순서를 바꾸거나 중간에 끼우면 기록이 옆 묶음으로 옮겨 붙으니 끝에만 더할 것. 시험 `app/test/keep_progress_test.dart`. 다음 빌드부터.
- 12-26 단어표 고침(uk WORDTABLE_FIX_20261226): 철자 17(шығу·қою·табу·соғу·жабу …), 뜻 2(қую 붓다, ұнау 마음에 들다), 읽기 14(й+л 은 「일ㄹ」, қазақ 카작), 품사 70, 뺀 것 8(꼴바꿈 көмектеу·көр·тап·тыңда·есіңде·қолын, 겹친 қорқу 한 줄, 거친 말 топас) → 1,182개. 순위 번호는 그대로. 주제 단어(명사·동사·형용사 173·부사 102)는 고친 표에서 다시 뽑음, 서버 rev 29 + 뜻 번역 묶음 20개. 옛 글자 → 새 글자는 `app/lib/data/word_renames.dart`(외운 표시·동사 기록·그림·문장 찾기가 이것으로 이어짐 — 철자를 또 고치면 여기에 추가). 단어표·동사표는 db 12, 다음 빌드부터. 시험 `app/test/word_renames_test.dart`. ақымақ(바보)는 가벼운 말이고 회화에도 나와 남김.
- 12-26 같은 글자 다른 말(uk HOMOGRAPH_20261226): 한국어 뜻 7개를 갈라 적고(ат 말(동물)/이름, шай 차(마시는), көлік 차(탈것), алтын 금(귀금속), ара 사이/벌(곤충), шалу 발을 걸다/치다, қарау 바라보다) 15낱말에 낱말별 번역(`data/i18n/word_fix.json`, 20개 언어). 주제 단어·동사 화면이 낱말별 번역을 안 쓰던 것(алтын → Fri, көру → than)도 고침(다음 빌드부터; 단어장·카드·문장 낱말은 빌드 19 에서도 바로 맞게 나옴). 뜻 번역 빠진 낱말 0(시험 `app/test/word_gloss_test.dart`). 서버 rev 30.
- 12-26 낱말 뜻을 화면 언어 20개 모두에서 확인(uk MEANING_ALL_LANGS_20261226): 단어표 1,182 + 음식·표현까지 1,298줄을 언어마다 처음부터 끝까지 읽음(에이전트 Opus 5.6, 고칠 것은 이 세션이 다시 봄). 바뀐 칸 273(20개 언어) — km 는 алла~сынып 아홉 칸이 이웃과 밀려 있었고 uz 는 волейбол·рұқсат 이 뒤바뀌어 있었음, 여러 언어에서 өткізу(물건을 보내다)·төбелесу(투쟁하다)·жылжу(움직이게 하다). 한국어 뜻 4개도 고침: ал ~할 수 있다(보조), сүйеу 기대어 놓다/받치다, түс 한낮/꿈, жал-жая 말 목살·엉덩이 고기(옛 열쇠는 남김). `word_fix.json` 은 이제 언어 일부만 적어도 됨. 서버 rev 31. **빌드 19 의 주제 단어·동사 화면은 낱말별 번역을 안 써서 그 화면에서는 일부가 다음 빌드부터 맞음.** 원어민 확인 없음. топас 는 단어표·주제 단어·동사표에 없음.
- 12-26 이름이 든 문장이 영어로 나오던 것(uk NAME_TEMPLATE_20261226): 영어 말고 19개 화면 언어에서 회화의 이름 든 문장 42개(장면 설명·대사 뜻)가 영어로 나왔음 — 틀(`t`)은 먼저 맞는 것을 쓰는데 영어 뜻풀이를 먼저 실었기 때문. 코드는 화면 문구 → 고른 언어 → 영어 차례로(`ui_lang.dart`, 다음 빌드부터). **깔린 앱도 고침**: 영어 이름 틀을 `i18n_content/en.json` 에서 빼고 영어 화면 문구 묶음 `i18n/en.json` 에 실음(`pack_ui.py`·`pack_content.py` 가 알아서 함 — 영어 뜻풀이의 이름 틀 0 은 정상, 되돌리지 말 것). **이름이 든 문장의 영어 번역을 바꾸면 `pack_ui.py` + `script_publish.py --publish` 도 할 것.** 서버 rev 32, 서버 묶음을 빌드 19 차례로 얹어 본 결과 19개 언어 모두 42 → 0. 시험 `app/test/name_template_test.dart`. 기기에서는 보지 않음.
- 12-26 낱말을 눌렀을 때 엉뚱한 뜻(uk WORDCHECK2_20261226): 회화에 기본형 자료가 없어 앱이 끝 글자를 접사로 보고 떼어 짐작했음 → 만티(мәнті)=의미, 텡게(теңге)=같은, 갔다(бардым)=있다. **앱은 이제 짐작하지 않고 원고의 `lemmas`·`nolink` 만 믿음**(`word_lookup.dart`, 없으면 글자가 똑같은 낱말만). 기본형 원본 = `app/data/lemmas.tsv`(회화 554줄·언어감각 137줄, Opus 5.6 이 문장마다 붙이고 이 세션이 검토) → `python3 tools/lemmas.py` 가 원고에 써 넣음. **회화·언어감각 문장을 고치거나 더하면 lemmas.tsv 에도 더하고 tools/lemmas.py 를 돌릴 것**(안 하면 `test/lemmas_test.dart` 실패). 단어표 뜻과 다르게 쓰인 말(~하고 싶다의 кел, ~해 두다의 ал)은 `*` 로 적어 아무 뜻도 잇지 않음. 칩은 뜻이 둘인 낱말을 둘 다 보임(атың 의 ат 이 「말」로만 나오던 것). шалу 뜻을 「전화를 걸다/발을 걸다」로(20개 언어). 화면 문구가 낱말 뜻을 덮으면 `pack_content.py` 가 멈춤. 서버 rev 33 — 깔린 앱(빌드 19) 계산: 회화 칩 틀림 283 → 2, 문장 속 낱말을 눌렀을 때 310 → 130(나머지와 언어감각 문장은 다음 빌드부터). 기기·원어민 확인 없음.
