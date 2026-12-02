#!/usr/bin/env python3
"""새 회화 요청문 — Gemini 에 한 편씩(사용자 12-02 kk 창 「제미나이에는 한 다이얼로그씩 요청해」·「L1~L3는 직접작성」).
  python3 tools/grok/newconv_prompts.py data/newconv/plan_l1.tsv 8      → data/newconv/prompts/<id>.md + data/newconv/<plan>.list
계획 줄: id · 주고받는 곳 · 상황 · 넣을 낱말(띄어쓰기). 요청문은 짧게(NOTICES 12-02: 누가 어디서 · 줄 수 · 재미 · 넣을 낱말 한 줄)."""
import os, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
plan, turns = sys.argv[1], int(sys.argv[2])
love = len(sys.argv) > 3 and sys.argv[3] == 'love'
out = []
for l in open(plan, encoding='utf-8'):
    if not l.strip():
        continue
    i, where, what, words = l.rstrip('\n').split('\t')
    p = f"""카자흐어 원어민 작가로서 한국인 학습자용 짧은 대화 한 편을 써 주세요.
- 주고받는 곳: {where}. 상황: {what}.
- {turns}턴(A·B 가 번갈아, A 는 학습자). 한 턴은 한두 문장, 카자흐스탄 젊은 사람이 실제 메신저에서 쓰는 쉬운 구어.
- 회화 공부가 재밌도록 반전이나 심쿵 포인트를 넣어 주세요.{' 연애 감정이 드러나는 대화(썸까지, 12세 이용가).' if love else ''}
- 참고 낱말(쓰면 좋지만 억지로 넣지 말 것, 꼴은 바꿔도 됨): {' · '.join(words.split())}
- 자연스러움이 가장 중요합니다. 참고 낱말 밖의 말을 써도 됩니다. 실존 인물·브랜드·술·폭력 없음. A 는 카자흐어를 배우는 외국인이고 이름은 Алекс(알렉스)입니다. 어느 나라 사람인지는 말하지 않습니다. 이름 Алекс 에는 어미·접사를 붙이지 마세요(Алекспын ✗ → Менің атым Алекс ✓, Алекс, …처럼 부르는 말 ✓).
답 형식(다른 말 없이 이것만):
제목 | 한국어 제목
장면 | 한국어 한 줄
B | B 의 카자흐 이름
그 아래 턴마다 한 줄: 화자(A/B) | 카자흐어 | 한글 독음 | 한국어 뜻
"""
    f = f'{R}/data/newconv/prompts/{i}.md'; open(f, 'w', encoding='utf-8').write(p)
    out.append(f'data/newconv/prompts/{i}.md\tdata/newconv/raw/{i}.md')
lst = plan.replace('plan_', 'list_'); open(lst, 'w').write('\n'.join(out) + '\n'); print(len(out), lst)
