#!/usr/bin/env python3
"""Gemini 가 쓴 새 회화(data/newconv/raw/<id>.md) → data/newconv/parsed/<id>.json. 턴 수가 모자라면 실패(종료 코드 1).
  python3 tools/grok/newconv_parse.py <id> <턴 수>
학습자 이름 Алекс·알렉스 는 `{name}` 자리로 바꾼다(앱·음성이 성별에 따라 Алекс·Стелла 로 채움)."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
i, need = sys.argv[1], int(sys.argv[2])
head, turns, exprs = {}, [], []
for l in open(f'{R}/data/newconv/raw/{i}.md', encoding='utf-8'):
    p = [x.strip().strip('*') for x in l.strip().strip('|').split('|')]
    if len(p) >= 4 and p[0] in ('A', 'B') and re.search('[а-яәғқңөұүһі]', p[1], re.I):
        nm = lambda s, ko: re.sub('알렉스' if ko else 'Алекс', '{name}', s)
        turns.append({'s': p[0], 'kk': nm(p[1], False), 'rd': nm(p[2], True), 'ko': nm(p[3], True)})
    elif len(p) >= 4 and p[0] == '표현':   # 섀도잉 편의 덩어리 표현
        exprs.append({'kk': p[1], 'rd': p[2], 'ko': p[3], 'use': p[4] if len(p) > 4 else ''})
    elif len(p) >= 3 and p[0] == '제목' and re.search('[가-힣]', p[2]):   # 제목 | 카자흐어 | 한국어
        head['제목'], head['제목kk'] = p[2], p[1]
    elif len(p) >= 2 and p[0] in ('제목', '장면', 'B'):
        head[p[0]] = p[1]
    elif len(p) == 2 and '제목' not in head and '장면' not in head and re.search('[가-힣]', p[1]):   # 「카자흐어 제목 | 한국어 제목」으로 쓴 답
        head['제목'] = p[1]
if any(re.search(r'\{name\}[а-яәғқңөұүһі]', t['kk'], re.I) for t in turns):
    sys.exit(f'FAIL {i} 이름에 어미가 붙음')
if len(turns) < need or not head.get('제목'):
    sys.exit(f'FAIL {i} 턴 {len(turns)}/{need} 머리 {list(head)}')
os.makedirs(f'{R}/data/newconv/parsed', exist_ok=True)
json.dump({'id': i, 'level': 'L' + i[1], 'title': head['제목'], 'scene': re.sub('한국인 (학습자 )?', '', head.get('장면', '')).replace('알렉스', '{name}'), 'b': head.get('B', ''), 'turns': turns[:need + 4], **({'title_kk': head['제목kk']} if head.get('제목kk') else {}), **({'exprs': exprs} if exprs else {})},
          open(f'{R}/data/newconv/parsed/{i}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('OK', i, len(turns), head['제목'])
