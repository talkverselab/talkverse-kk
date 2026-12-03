#!/usr/bin/env python3
"""섀도잉용 회화 요청문 — 편마다 하나(12-03 새로 씀, 옛 newconv_prompts.py 를 고친 것이 아님).
  python3 tools/grok/shadow_prompts.py data/newconv/plan_l2.tsv 12   → data/newconv/prompts/<id>.md + data/newconv/list_l2.tsv
계획 줄: id · 파트 · 편 제목(한국어) · 두 사람과 벌어지는 일.
기준으로 삼은 구성(시중 섀도잉 교재의 짜임, 본문은 쓰지 않음): 하루 한 장면 · 제목만 봐도 무슨 일인지 아는 생활 속 상황 ·
두 사람이 입으로 주고받는 말 · 원어민이 통째로 쓰는 표현 몇 개를 골라 풀이 · 자연스러운 우리말 옮김 · 듣고 → 보고 따라 → 안 보고 따라 → 녹음.
Gemini 에는 한 편씩 보낸다(newconv_run.sh)."""
import os, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
plan, turns = sys.argv[1], int(sys.argv[2])
out = []
NX = '3~4' if turns <= 8 else '4~5'   # 편 길이에 맞춘 표현 수
for l in open(plan, encoding='utf-8'):
    if not l.strip() or l.startswith('#'):
        continue
    i, part, title, what = l.rstrip('\n').split('\t')
    love = '연애' in part
    p = f"""당신은 카자흐스탄에서 나고 자란 방송 대본 작가입니다. 한국인이 소리 내어 따라 말하며(섀도잉) 익힐 카자흐어 대화 한 편을 써 주세요.

[이번 편]
- 파트: {part}
- 제목: {title}
- 두 사람과 벌어지는 일: {what}

[쓰는 법]
- 글로 쓴 문장이 아니라 **입으로 하는 말**입니다. 카자흐스탄의 20~30대가 얼굴을 보거나 전화로 실제로 하는 말투 그대로 써 주세요. 교과서 문장, 러시아어를 그대로 옮긴 듯한 문장은 안 됩니다.
- A 와 B 가 번갈아 {turns}턴. 한 턴은 한두 문장이고, 한 문장은 **한 숨에 말할 수 있는 길이**로 씁니다.
- 맞장구, 되묻기, 말끝 흐리기처럼 실제 대화에 있는 반응을 넣어 주세요. 듣는 사람이 다음 말이 궁금해지도록 두 사람의 생각이 살짝 엇갈리게 하고, 끝은 웃음이 나거나 여운이 남게 맺습니다.{' 설레는 감정이 드러나도 좋습니다(썸·연인 사이의 말, 12세 이용가).' if love else ''}
- **원어민이 통째로 외워 쓰는 표현 {NX}개**를 대화에 자연스럽게 넣고, 대화 아래에 따로 뽑아 풀이해 주세요(낱말 하나가 아니라 덩어리 표현).
- 낱말 수준에 얽매이지 마세요. 자연스러움이 가장 중요합니다.
- A 는 카자흐어를 배우며 카자흐스탄에서 지내는 외국인이고 이름은 Алекс 입니다. 어느 나라 사람인지는 말하지 않습니다. 이름 Алекс 에는 어미·접사를 붙이지 않습니다(Алекспын ✗, 「Алекс, …」 하고 부르는 말 ✓).
- A 가 남자든 여자든 그대로 쓸 수 있게, 상대를 аға·әпке·қарындас 같은 성별이 드러나는 친족 호칭으로 부르지 않습니다.
- 실존 인물·상표·술·폭력은 넣지 않습니다.

[답 형식 — 다른 말 없이 이것만, 칸은 | 로 나눔]
제목 | 카자흐어 제목 | 한국어 제목
장면 | 한국어 한 줄
B | B 의 카자흐 이름
A | 카자흐어 | 한글 독음 | 자연스러운 한국어 뜻
B | 카자흐어 | 한글 독음 | 자연스러운 한국어 뜻
(… {turns}턴)
표현 | 카자흐어 표현 | 한글 독음 | 한국어 뜻 | 언제 쓰는 말인지 한국어 한 줄
(… {NX}줄)
"""
    open(f'{R}/data/newconv/prompts/{i}.md', 'w', encoding='utf-8').write(p)
    out.append(f'data/newconv/prompts/{i}.md\tdata/newconv/raw/{i}.md')
lst = plan.replace('plan_', 'list_'); open(lst, 'w').write('\n'.join(out) + '\n'); print(len(out), lst)
