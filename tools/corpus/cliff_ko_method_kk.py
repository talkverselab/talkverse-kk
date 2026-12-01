#!/usr/bin/env python3
"""한국어 확정안 방식으로 카자흐어 절벽구간 값 내기(2026-12-01, ~/talkverse/ko/data/corpus/CLIFF_METHOD_20261201.md — 분석만).
  ~/.venvs/kk-corpus/bin/python tools/corpus/cliff_ko_method_kk.py <lang_kk_full.csv> <분석기 모델 폴더>
이름(분석기가 PROPN 으로 본 것)을 빼고 빈도 상위 5,000개 합을 100% 로: L0A·L0B = 55·60% 직전, L1 = L0 뺀 나머지 55%, L2·L3 = 앞을 뺀 나머지 60%, L4 = 5,000위까지.
"""
import csv, glob, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.expanduser('~/talkverse/vi/tools/freq'))
from cliff_levels import ends
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
rows = list(csv.DictReader(open(sys.argv[1], encoding='utf-8')))
ALL = sum(int(r['freq']) for r in rows)
prop = sum(int(r['freq']) for r in rows if r['pos'] == 'PROPN')
keep = [r for r in rows if r['pos'] != 'PROPN']
top = keep[:5000]; f = [int(r['freq']) for r in top]
a, b = ends(f, 0, [55, 60]); (l1,) = ends(f, b, [55]); (l2,) = ends(f, l1, [60]); (l3,) = ends(f, l2, [60])
E = [a, b, l1, l2, l3, len(f)]; N = ['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4']
print(f'토큰 {ALL:,} · 종류 {len(rows):,} · 이름 뺌 {prop / ALL * 100:.2f}%({sum(r["pos"] == "PROPN" for r in rows):,}종) · 표 {len(f):,}개(끝 낱말 {f[-1]}회) · 5,000 밖 {sum(int(r["freq"]) for r in keep[5000:]) / ALL * 100:.2f}%')
print(f'접사 토큰 몫 {sum(int(r["freq"]) for r in rows if r["pos"] == "SUFF") / ALL * 100:.1f}% · L0 안 접사 {sum(r["pos"] == "SUFF" for r in top[:b])}개(L0A {sum(r["pos"] == "SUFF" for r in top[:a])})')
rank = {r['word']: i + 1 for i, r in enumerate(top)}
conv = None
if len(sys.argv) > 2:
    import stanza
    from cliff_kk import tokens
    nlp = stanza.Pipeline('kk', processors='tokenize,pos,lemma', dir=sys.argv[2], verbose=False, download_method=None, tokenize_no_ssplit=True)
    conv = []
    for p in sorted(glob.glob(f'{R}/app/assets/data/dialogues/R*/*/*.json')):
        for t in json.load(open(p, encoding='utf-8'))['turns']:
            s = re.sub(r'\s+', ' ', re.sub(r'[^\w\s\-]|[\d_]', ' ', t['tl'].replace('{name}', ' '))).strip()
            if s:
                conv += [rank.get(tok, 10 ** 9) for snt in nlp(s).sentences for w in snt.words for tok, _ in tokens(w)]
prev = 0
for n, e in zip(N, E):
    sh = sum(f[prev:e])
    print(f'{n:4} {prev + 1:>5}~{e:<5} {e - prev:>5}개 · 표 안 누적 {sum(f[:e]) / sum(f) * 100:5.1f}% · 전체 누적 {sum(f[:e]) / ALL * 100:5.1f}% · 100개당 {sh / ALL * 100 / (e - prev) * 100:6.2f}'
          + (f' · 회화 아는 낱말 {sum(x <= e for x in conv) / len(conv) * 100:5.1f}%' if conv else ''))
    prev = e
if conv:
    print('회화 토큰', len(conv))
