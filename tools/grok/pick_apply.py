#!/usr/bin/env python3
"""Claude 검토 결과(고른 번호)를 본문 파일로 — 밑글·젬마 답·고른 번호를 합친다.
  python3 tools/grok/pick_apply.py data/newconv/picked/l2.pick  → data/newconv/picked/l2.txt
.pick 줄:  `<id>: 1 2 d c …`  줄마다 1·2 = 젬마 변형(g), d = 밑글(쓸 변형 없음), c = 아래 고침 줄을 씀(gc: 젬마를 Claude 가 고침)
          `<id>.<줄>|카자흐어|한국어`  고침 줄. 카자흐어가 비면 고른 변형 그대로, 한국어가 비면 밑글의 뜻."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src = sys.argv[1]; picks, over = {}, {}
for l in open(src, encoding='utf-8'):
    l = l.rstrip('\n')
    if not l or l.startswith('#'):
        continue
    m = re.match(r'^(\w+)\.(\d+)\|(.*)\|(.*)$', l)
    if m:
        over[(m.group(1), int(m.group(2)))] = (m.group(3), m.group(4))
    else:
        i, v = l.split(':'); picks[i.strip()] = v.split()
out = ['# Claude 검토 뒤 고른 본문 — 줄: 화자|카자흐어|한국어|출처(g = 젬마 그대로 · gc = 젬마를 Claude 가 고침 · d = 밑글, 쓸 변형 없음)']
n = {'g': 0, 'gc': 0, 'd': 0}
for i, v in picks.items():
    e = json.load(open(f'{R}/data/newconv/gemma/{i}.json', encoding='utf-8'))
    assert len(v) == len(e['turns']), (i, len(v))
    out.append(f'@{i}|{e["b"]}|{e["title"]}|{e["scene"]}')
    for k, (t, c) in enumerate(zip(e['turns'], v), 1):
        okk, oko = over.get((i, k), ('', ''))
        if c == 'c':
            assert okk, (i, k); kk, s = okk, 'gc'
        elif c == 'd':
            kk, s = t['kk'], 'd'
        else:
            kk, s = okk or t['v'][int(c) - 1], 'g'
        n[s] += 1
        out.append(f'{t["s"]}|{kk}|{oko or t["ko"]}|{s}')
open(src.replace('.pick', '.txt'), 'w', encoding='utf-8').write('\n'.join(out) + '\n'); print(len(picks), '편', n)
