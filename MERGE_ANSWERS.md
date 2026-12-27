# 튀르키예어·우즈벡어·카자흐어 묶음 — 카자흐어 쪽 답 (2026-12-27)

튀르키예어앱이 중심(사용자 결정). kk `924a7de`·서버 rev 35 와 tr `06cf0f6`·rev 48 의 `lib` 를 견줘 읽고 쓴 것이다. **코드를 읽은 결과이고, 기기에서 켜 보거나 빌드해 보지는 않았다.** 공통 파일 72개 가운데 핵심 서비스는 다른 줄을 읽었고, 큰 화면(커리큘럼·L0·회화·홈)은 일부만 읽었다 — 그 화면은 「읽은 범위」 칸을 볼 것. tr·uz 폴더는 읽기만 했다.

## ① 카자흐어가 더 나은 곳 (합칠 때 가져갈 것)
| 곳 | kk 가 나은 점 |
|---|---|
| `core/ui_lang` 의 뜻풀이 틀 | 뜻풀이 묶음에 든 틀(`{name}` 같은 자리가 있는 문장, 서버의 ja 묶음에 44개)도 읽고, 화면 문구 → 고른 언어 → 영어 차례로 맞춘다. **tr 은 화면 문구 묶음의 틀만 읽고 뜻풀이의 틀은 버린다** — tr 은 이름을 채우기 전에 번역해서 괜찮지만, tr 코드로 kk 자료를 읽으면 이름이 든 회화 문장이 다시 한국어나 영어로 나올 수 있다(kk 에서 42개가 그랬음, rev 32). 시험 `test/name_template_test.dart` 를 함께 가져갈 것 |
| `screens/main_screen` 의 연속 일수 | 커리큘럼 기록의 실제 값, 0 이면 숨김. tr 은 `StreakChip(days: 1)` 로 늘 1 |
| `screens/main_screen` 오늘의 학습 | 잠긴 편이면 결제 화면으로 보낸다. tr 의 같은 단추는 검사 없이 `EpisodeScreen` 을 연다(그 화면 안에서 막는지는 확인 안 함) |
| `services/speech_service` | 성공만 기억한다 — 설정에서 권한을 켜고 돌아오면 바로 된다. 기기가 이 언어 인식을 모르면 `langSupported` 로 알린다. tr 은 실패를 기억하고 `reset()` 을 눌러야 풀린다(대신 권한 앞 설명 창은 tr 이 낫다 — 둘을 합칠 것) |
| `services/tts_service` | 서버 녹음 → 앱에 든 mp3 → 온라인 합성. 소리가 없으면 화면에 알림(`onSilent`). 기기 음성이 없는 언어(kk)에는 이 방식이 꼭 필요 — ② 참고 |
| `data/word_renames` | 고친 철자·합친 낱말의 외운 표시·동사 기록·그림을 한 표로 잇는다. tr 의 `_renamed` 는 외운 표시만(`memorized_store`) |
| `widgets/selectable_kk_text`·`services/word_lookup` | 회화 문장에서 낱말을 바로 눌러 뜻을 본다. 원고에 적은 기본형만 믿고 짐작하지 않음. tr 은 칩(`lemma_chips`)과 `lemma_text` — 어느 쪽 화면을 남길지는 `lemma_text` 를 보고 정할 것 |
| `screens/verb_map_screen` | 동사 지도 화면. tr 에 없음 |
| `widgets/vowel_compare_chart` | 모음 견줌 그림. tr 에 없음(자료는 언어별) |
| `screens/profile_screen` | 「학습 기록 초기화」. tr 프로필에는 없음(그림 내려받기 줄은 양쪽 다 있음) |
| `core/cliff` | 절벽 값·구간 이름을 한 곳에 둔다. tr 은 `word_freq_screen` 안에 숫자를 직접 적음 → 언어별 설정으로 빼기 좋다 |

## ①-2 튀르키예어 것을 남길 곳 (kk 가 뒤진 곳)
| 곳 | tr 이 나은 점 |
|---|---|
| `core/prefs`·`core/embed_env` 의 `dataDir()` | 저장 이름 머리글을 한 곳에서 붙인다. kk 는 부를 때마다 `pk()` 를 써야 해서 빠뜨릴 수 있다. **단 저장된 이름은 `kk_…` 그대로여야 함** |
| `core/ui_lang` 의 나머지 | 번역 묶음을 다 읽은 다음 한꺼번에 바꿔 한국어가 잠깐 비치지 않음. 「💡 메모」처럼 기호가 앞에 붙은 글도 번역 |
| `services/art_service` | 낱말 그림을 순위로 찾지 않음(kk 에는 아직 순위로 찾는 길이 있다. 지금 자료로 세면 순위로만 붙는 낱말은 0개지만, 목록이 바뀌면 엉뚱한 그림이 붙을 수 있음) |
| `services/content_sync`·`screens/sync_screen` | 멈췄다 다시 받기, 연결 없음·확인 중 화면. kk 도 같은 뼈대 |
| `data/db/seed_loader` | 서버 단어표가 바뀌면 빌드 없이 단어 표를 다시 채움. kk 단어표(`freq/kk_words.csv`)는 앱에 든 것만 읽음. 기록 지키기는 양쪽 다 있음 |
| `data/purchase`·`screens/paywall_screen` | 가격을 스토어 값만 보임(코드에 원화 없음). kk 는 못 받았을 때 코드의 원화·할인을 보임 |
| `embed` | 자료 넣기가 실패하면 안내·다시 시도 화면(`_seedError`). kk 는 기록만 남기고 넘어감 |
| `core/display_feature_inset`·`widgets/leave_guard` | 접는 기기 좌우 여백, 시험 도중 나가기 확인. kk 에는 없음 |
| `widgets/episode_intro`·`screens/word_quiz_screen` | 회화 앞 새 단어·문법, 단어 퀴즈. kk 에는 없음(kk 자료가 따로 필요 — ②) |
| `services/learner_prefs` | `{country}`·`{city}`·`{lang}` 도 채우고 한국어 조사를 맞춤. kk 는 이름 말고는 「○○」 |
| `services/dialogue_audio` | 음성 목록을 기기에 6시간 둠. kk 는 켤 때마다 새로 받음 |
| `widgets/lemma_chips` | 폰에서 한 줄로 밀기. kk 는 칩이 쌓임 |
| `widgets/l0_map` | 핀 44pt·이름표가 겹치지 않게 놓음 |
| `tools/ios_release.sh` | 「Apple 로 로그인」 권한을 아카이브에 심음. **kk 스크립트에는 이 단계가 없음** — ⑤ |

양쪽이 같은 것: 그림 컷을 줄 수로 고르게 나누기, 화면 언어로 뜻 찾기(단어·청크), 낱말 열쇠로 뜻 가르기, 켤 때 첫 화면 먼저 그리기, 서버 원고가 늦게 와도 목록 다시 그리기, 계정·이용권 판정(`Account.has(lang) || Purchase.owns(lang)`), 이용 기록.

읽은 범위가 모자란 화면(합치기 전에 직접 견줄 것): `curriculum_screen`(다른 줄 1075)·`l0_course_screen`(723)·`dialogue_service`(477)·`dialogue_screen`(282)·`alphabet_screen`(271)·`sense_course_screen`(186)·`episode_play_pane`(178).

## ② 한 벌로 맞추면 안 되는 카자흐어 고유
**패키지는 따로 남겨야 한다.** 통합 앱(`talkverse-app`)이 `kk_app`·`uz_app`·`turkish_universe` 를 한 앱 안에서 함께 쓴다. 화면 언어·결제·로그인·자료 목록이 static 이라, 한 패키지를 세 언어가 나눠 쓰면 서로 덮는다. 원본 코드는 한 벌이어도 패키지는 셋이어야 한다.

| 항목 | 카자흐어 값 |
|---|---|
| 언어 코드·저장 머리글·DB | `kk` · `kk_` · `kk_universe.sqlite` |
| 번들 ID / 안드로이드 ID | `com.talkverse.kk` (둘 다) |
| 앱 이름(폰·Zealot) | 카자흐어유니버스 |
| 상품 | `lang_kk_1m` 3,900 · `lang_kk_3m` 9,000 · `lang_kk_1y` 19,900 · `lang_kk_life` 65,000 · 공용 `all_1y` 79,000 · `all_life` 329,000 |
| 옛 상품(산 것으로 인정) | `com.talkverse.kk.lifetime` · `lang_kk` → `lang_kk_life` |
| 저장 이름 가운데 tr 과 다른 것 | 「나중에」 = kk `art_later_v1` / tr `art_sync_later_version`. 화면 언어 = kk `kk_ui_lang`(없으면 옛 `app_lang`) / tr `app_lang`. 안 이으면 깔린 앱이 다시 묻는다 |
| 옛 저장 이름 옮기기 | kk `migrateStorage()`(정한 이름만) / tr `Prefs._migrate`(머리글 없는 것 전부 옮기고 지움). **tr 방식을 kk 에 그대로 넣으면** `kk_` 로 시작하는 것은 건너뛰지만 언어 공통 이름(학습자 이름·성별, `all_entitlement_v1`)까지 `kk_` 로 옮기고 지울 수 있으니 먼저 확인 |
| 음성 | `kk-KZ`, `kk-KZ-AigulNeural`. 폰에 카자흐어 음성이 없는 경우가 대부분이라 **기기 음성으로 읽지 않음**. 아이폰은 음성 인식도 없을 수 있음 |
| 녹음 속 기본 이름 | 남 Алекс · 여 Стелла (tr 은 Aleks · Emma) |
| 화면 언어 20개 | kk 를 빼고 uz·vi 가 있음. tr 목록에는 kk 가 있고 옛 `zh` 도 남아 있음 |
| 절벽 값 | 45·62·160·477, 단어 1,500위까지(88.5%). 사용자 확정 — 바꾸지 않음 |
| 글자·독음 | 키릴 42자(`data/kk_letters`·`letter_sound_sheet`). 소문자 바꾸기는 보통 방식 — tr 의 İ/ı 처리를 넣으면 안 됨 |
| 모음조화 점 | 남성 а о ұ ы / 여성 ә ө ү і е / 중립 и у (`word_order_panel`). tr 의 원순·평순 모양 구분은 터키어 것 |
| 접사 18·동사 80 | `kk_affixes`, `grammar/verbs_core.json`. 동사 이름꼴은 -у |
| 낱말 잇기 | `app/data/lemmas.tsv` → `tools/lemmas.py`. 문장을 바꾸면 다시 돌림 |
| 자료 범위 | 회화 51편(L1·L2, 그중 필수 10편) · L0 200문장 17묶음 · 단어 1,177 · 언어감각. 무료 편은 `curriculum_kk.json` 이 정함(tr 은 편 파일의 `free`) |
| 개인정보 주소 | `talkverse.uk/talkverse/kk/privacy/` |

**카자흐어에서 꺼 둘 메뉴**: 단어 퀴즈의 「철자」 문제(ı↔i 같은 터키어 글자로 오답을 만듦 — 뜻 고르기만은 가능) · 회화 앞 「문법 한 장」(카자흐어 문법 자료가 없음) · 접미사 구간(`sfx`, 단어표에 없음) · 기기 음성 안내. **우즈벡어·튀르키예어에서 꺼 둘 것**: 동사 지도·모음 견줌은 자료가 생길 때까지.

## ③ 같이 쓰면 안 되는 그림
- 낱말 그림 목록 1,087개 가운데 카자흐어 폴더 것은 193개, 나머지는 다른 언어 그림을 이미 같이 쓴다(tr 목록과 같은 파일 206개).
- **문화 그림**(음식·옷·집·명절)은 나라별로 따로. 새로 그릴 20개는 `~/talkverse/READY/kk_culture_word_art_request_20261225.md`(아직 안 그림).
- **글자가 같아도 뜻이 다른 낱말**: 같은 낱말 글자로 언어 사이에 그림을 잇지 말 것. 서버 목록에는 옛 철자(шықу·көр·жәй…)가 남아 있고 앱의 `word_renames` 가 잇는다. `көр` 그림은 무덤이라 「보다」에 붙으면 안 된다.
- **회화 장면** 12장(r1_culture_a1·r1_life_a1·r1_love_a1)은 지금 회화 어느 편에도 맞지 않는다. 다른 언어에도 쓰지 말 것. tr 장면도 편 번호가 같다고 kk 에 붙이면 안 된다(대사가 다름).
- 동네 지도 `l0_town.jpg` 는 언어별 그림. 핀 자리는 한국어앱과 같다.

## ④ 서버 경로·판 번호
- 그림 `auth.talkverse.uk/art/kk/manifest`, 장면 `/art/kk/scene/manifest`, 음성 `/art/kk/audio/manifest`(2,748개·121편), 원고 `/art/script/kk/`(**rev 35**, 76파일), 맞춤 회화 `talkverse.uk/api/script/kk`, 커리큘럼 `talkverse.uk/api/curriculum/kk`.
- **경로와 rev 는 언어마다 따로 둔다.** 깔린 앱은 자기 rev 보다 큰 것만 받으므로 kk 를 낮은 번호로 다시 시작하면 새 원고가 안 내려간다. 다음은 36.
- 파일 구성이 다르다(tr 은 `cliff/words_tr.json` 등). 깔린 kk 앱이 읽는 이름을 없애지 말 것. 올리기 전 미리보기에 「빠짐」이 1개라도 나오면 멈추고 uk 에.
- `i18n_content/<코드>.json`(뜻풀이)은 rev 에 들지 않고 따로 올린다. kk 는 낱말 열쇠를 `w` 칸(카자흐어 낱말)에, tr 은 `c` 칸(「낱말\|뜻」)에 둔다. **읽는 코드를 tr 것으로 바꾸면 kk 파일도 새 꼴로 만들되, 깔린 앱을 위해 `w` 를 남겨야 한다.** `trWord` 의 인자 차례도 반대다(kk 낱말·뜻 / tr 뜻·낱말).
- 단어표·동사표는 kk 에서 앱 안 자료다. `version.json` 의 `db` 번호(지금 12)를 올려야 다시 채운다.

## ⑤ 빌드 설정과 기다리는 일
- **안드로이드**: `app/build_apk.sh`(음성 키는 `doppler run` 으로), 서명은 M6 의 기존 debug 키, SHA-1 `9cc4bc93…476b`. 키 파일이 없으면 빌드가 멈춘다. 새 키를 만들지 말 것. 올리기 `app/tools/zealot_push.sh`. 다음 빌드 번호는 20 이상.
- **iOS**: `app/tools/ios_release.sh`, 팀 `QP8QRMA9CC`, 빌드 번호는 시각(yymmddHHMM). 다음 빌드 전에 고칠 두 가지: ① 아카이브에 「Apple 로 로그인」 권한을 심는 단계가 없다(tr·uz·id 에는 있음) → **빌드 2612251820 도 그 로그인이 안 될 수 있다(확인 안 함)** ② 업로드 성공을 `error` 가 든 줄만 나와도 성공으로 본다 → id 처럼 `EXPORT SUCCEEDED` 만. ②는 tr 스크립트도 같다.
- `ios/Podfile.lock` 은 저장소에 없다(무시 목록). 빌드할 때 다시 만들어진다.
- 저장소에 푸시하면 GitHub 에서 안드로이드 빌드가 돈다 → 커밋 제목 끝에 `[skip ci]`.
- 마지막 빌드: 안드로이드 19(`5ded808`), TestFlight 2612251820. **그 뒤 고친 코드는 아직 어느 빌드에도 없다.**
- 기다리는 일은 `HANDOFF.md` 맨 위.
