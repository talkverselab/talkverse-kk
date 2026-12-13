# 심사 메모(App Review Notes) — 카자흐어유니버스 (2026-12-13 새로 씀)

> 2026-12-13 외부 리뷰 지적으로 한자앱에서 옮겨 온 옛 문안(4급 잠금·어린이 모드·옛 평생 상품 하나)을 지우고 지금 앱 기준으로 새로 썼다.
> **카자흐어앱은 아직 제출하지 않는다**(출시 = Talkverse 통합 앱, 단독 앱은 시험용). 제출 직전에 [N]·빌드 번호를 채우고 다시 확인한다.
> 데모 계정 주소·비밀번호는 이 저장소(공개)에 적지 않는다 — Doppler `keys/prd` `TALKVERSE_REVIEW_ACCOUNT` 에서 복사해 App Store Connect 에만 넣는다.

## 필수 문단(STORE_DIFFERENTIATION.md, 애플 지침 4.3 대비)
```
This app is one of a family of language-specific apps by Universal Talking Lab (Talkverse). Each app is built from scratch for one target language for Korean speakers and is NOT a re-skin: the Kazakh app has its own script & pronunciation module (all 42 Kazakh Cyrillic letters with the 9 Kazakh-specific letters ә ғ қ ң ө ұ ү һ і highlighted, Russian-loan letters separated, IPA, articulation and a Kazakh-vs-Korean vowel chart), its own grammar tools (front/back vowel-harmony pairs and the қ/к, ғ/г consonant pairs, case suffixes mapped one-to-one to Korean particles with colour-coded suffix blocks, a verb conjugation table), [N] original conversation episodes written for this language, and a vocabulary list measured from a Kazakh conversation corpus (45 units = 55% and 477 units = 80% of dialogue, suffixes counted separately). Content, curriculum and UI flows differ between apps; we keep them separate because learners search for and buy one language at a time.
```

## App Store Connect "심사 정보 → 메모"
```
[Sign-in] Optional. Learning works without an account; sign-in only shares purchases across devices.
- Where: Profile tab → Account → Sign in (Apple / Google / Naver / Kakao, or "Sign in with email (review/testing)").
- Demo account: <paste from Doppler> — it owns a pass, so every locked item opens.
- Account deletion: Profile tab → Account → Delete account (confirmation) → personal data is deleted on the server and all sessions are revoked. Store subscriptions must be cancelled separately in the store (the confirmation says so).
[In-app purchases] Auto-renewing subscriptions in one group: lang_kk_1m, lang_kk_3m, lang_kk_1y, all_1y (all Talkverse language apps). Non-consumables: lang_kk_life, all_life ("for as long as the service runs").
- Free: frequent sentences (L0), letters & pronunciation, words, Curriculum stage 1, some conversation episodes, Language Sense S1–S5.
- Locked items show a lock; tapping one opens the purchase sheet (no plan pre-selected; price, period, auto-renewal and how to cancel are shown above the Buy button; Restore purchases; Terms and Privacy links; close button at the top right).
- Sign-in is not required to buy or restore. Refunds follow the store's policy.
[Network] Scene pictures are downloaded once after asking (the user can choose "Later"); offline the app keeps working.
[Microphone] "Speak the sentence" uses the system speech recognizer; audio is not stored or sent by the app. If the device's recognizer has no Kazakh, the screen says so.
```

## 이용 기록(심사·개인정보 답과 맞출 것)
- 로그인한 경우에만 「어느 화면을 열었는지」(화면 ID·날짜)를 auth.talkverse.uk 로 보낸다(talkverse.uk 환불 규정의 열람률). 로그인 전 열람은 쌓지 않고, 로그아웃·탈퇴 때 대기열을 지운다(`lib/usage_log.dart`). 스토어 답은 `data_safety.md`.

## 개인정보처리방침
- 앱이 여는 주소 = https://talkverse.uk/talkverse/kk/privacy/ (`lib/widgets/legal_links.dart`). 문안은 talkverse.uk 세션 담당.
