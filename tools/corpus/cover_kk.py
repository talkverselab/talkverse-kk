#!/usr/bin/env python3
"""절벽구간 커버률 — 회화 밑글에 구간 낱말이 얼마나 나왔는지 센다(uk 전달 12-03 「절벽구간 커버률 확인하면서 회화작성」).
  ~/.venvs/kk-corpus/bin/python tools/corpus/cover_kk.py <lang_kk_full.csv> <모델 폴더> <밑글.txt ...>
구간 = 이름 뺀 빈도 상위 2,000, 끝 40·224·726·915(L0·L1·L2·L3)(cliff_progress_kk.py 와 같은 끊는 법·같은 분석기·같은 단위).
출력: 구간별 「L0 문장만 / 회화만 / 합」 커버률과, 회화에 아직 안 나온 구간 낱말(빈도순) → <밑글 폴더>/cover.json"""
import csv, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stanza
from cliff_kk import tokens
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src, model, files = sys.argv[1], sys.argv[2], sys.argv[3:]


def ends(f, start, targets):
    base, s, o, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        s += f[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]:
            o.append(i); ti += 1
    return o


rows = [r for r in csv.DictReader(open(src, encoding='utf-8')) if r['pos'] != 'PROPN'][:2000]
W = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows]
a, b = ends(F, 0, [55, 60]); (l1,) = ends(F, b, [55]); l2, l3 = ends(F, l1, [60, 70])
NAMES, ENDS = ['L0', 'L1', 'L2', 'L3'], [b, l1, l2, l3]   # 12-03 L0A·L0B 를 L0 하나로(1~b)
nlp = stanza.Pipeline('kk', processors='tokenize,pos,lemma', dir=model, verbose=False, download_method=None, tokenize_no_ssplit=True)


def toks(text):
    s = re.sub(r'\s+', ' ', re.sub(r'[^\w\s\-]|[\d_]', ' ', text.replace('{name}', ' '))).strip()
    return {t for snt in nlp(s).sentences for w in snt.words for t, _ in tokens(w)} if s else set()


l0 = set()
for st in json.load(open(f'{R}/app/assets/data/sentences/kk_l0_sentences.json', encoding='utf-8'))['sets']:
    for x in st['sentences']:
        l0 |= toks(x['kk'])
conv, per = set(), {}
for f in files:
    cur = None
    for l in open(f, encoding='utf-8'):
        l = l.rstrip('\n')
        if l.startswith('@'):
            cur = l[1:].split('|')[0]; per[cur] = set()
        elif l and not l.startswith('#'):
            per[cur] |= toks(l.split('|')[1])
for v in per.values():
    conv |= v
out, prev = {'episodes': len(per), 'bands': {}}, 0
print(f'회화 {len(per)}편')
for name, end in zip(NAMES, ENDS):
    band = W[prev:end]; n = len(band)
    c0, c1, c2 = (sum(w in s for w in band) for s in (l0, conv, l0 | conv))
    miss = [w for w in band if w not in conv]
    out['bands'][name] = {'words': n, 'l0': c0, 'conv': c1, 'both': c2, 'missing_conv': miss}
    print(f'{name} {prev + 1}~{end} ({n}개)  L0 문장 {c0} ({c0 / n * 100:.0f}%) · 회화 {c1} ({c1 / n * 100:.0f}%) · 합 {c2} ({c2 / n * 100:.0f}%)')
    prev = end
out['per_episode'] = {k: {nm: sum(w in v for w in W[(0 if i == 0 else ENDS[i - 1]):ENDS[i]]) for i, nm in enumerate(NAMES)} for k, v in per.items()}
json.dump(out, open(os.path.join(os.path.dirname(files[0]), 'cover.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for nm in NAMES[:2]:
    print(f'\n{nm} 회화에 안 나온 낱말 {len(out["bands"][nm]["missing_conv"])}:', ' · '.join(out['bands'][nm]['missing_conv']))
