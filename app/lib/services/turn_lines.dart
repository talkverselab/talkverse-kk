import '../data/db/app_database.dart';
import '../screens/dialogue_screen.dart' show dialogueLocked;
import 'curriculum_service.dart';
import 'dialogue_audio.dart';
import 'dialogue_service.dart';
import 'tts_service.dart';

/// DB `turns` 의 문장을 모아 보여 주는 화면(문장 카드·문장 말하기·청크 검색)의 잠금과 듣기(2026-12-29).
/// 표에는 잠긴 편의 문장도 들어 있어, 회화 목록과 같은 판정([dialogueLocked])으로 걸러야 한다.

/// 잠금 판정에 쓰는 단계 목록을 읽어 둔다 — 안 읽으면 L1 의 잠긴 편이 열린 것으로 나온다.
Future<void> loadLocks() => CurriculumService.instance.ensureLoaded();

/// 이 편의 문장을 보여도 되는가. 표의 급 L1·L2 = 회화 R1·R2.
bool episodeOpen(String level, String? episodeId) => episodeId == null || !dialogueLocked(episodeId, level.replaceFirst('L', 'R'));

/// 듣기 단추 — 회화 화면처럼 서버 녹음 먼저, 없으면 기존 음성.
Future<void> speakRow(TurnRow t) async {
  final d = t.episodeId == null ? null : DialogueService.instance.byId(t.episodeId!);
  final now = d?.turns.where((x) => x.num == t.num).firstOrNull;
  if (d != null && now != null) return speakTurn(d, now);
  await TtsService.instance.speakAs(t.es, gender: d?.voiceGender(t.speaker) ?? (t.speaker == 'A' ? 'male' : 'female'));
}

Future<void> stopRow() async {
  await DialogueAudio.instance.stop();
  await TtsService.instance.stop();
}
