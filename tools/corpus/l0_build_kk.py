#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 초안 → json + L0 낱말 커버(2026-12-02, uk 공지 — Claude 초안까지, 검수·음성·앱 반영은 대기).
  ~/.venvs/kk-corpus/bin/python tools/corpus/l0_build_kk.py <lang_kk_full.csv> <분석기 모델 폴더>
입력 data/l0/kk_l0_draft.tsv(카자흐어·독음·뜻, 20문장 = 하루치) → data/l0/kk_l0_sentences.json.
커버 = L0 낱말(이름 뺀 빈도 1~40위, 접사 포함) 가운데 문장에 한 번이라도 나온 것. 빈도표와 같은 분석기로 쪼갠다.
"""
import csv, json, os, re, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stanza
from cliff_kk import tokens
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
L0 = [r['word'] for r in csv.DictReader(open(sys.argv[1], encoding='utf-8')) if r['pos'] != 'PROPN'][:40]
rows = [l.rstrip('\n').split('\t') for l in open(f'{R}/data/l0/kk_l0_draft.tsv', encoding='utf-8') if l.strip()]
assert all(len(r) == 3 for r in rows), [r for r in rows if len(r) != 3]
assert len({r[0] for r in rows}) == len(rows), '겹치는 문장'
nlp = stanza.Pipeline('kk', processors='tokenize,pos,lemma', dir=sys.argv[2], verbose=False, download_method=None, tokenize_no_ssplit=True)
cnt = Counter(); sents = []
for i, (kk, rd, ko) in enumerate(rows, 1):
    s = re.sub(r'\s+', ' ', re.sub(r'[^\w\s\-]|[\d_]', ' ', kk)).strip()
    toks = [t for snt in nlp(s).sentences for w in snt.words for t, _ in tokens(w)]
    cnt.update(set(toks))
    sents.append({'id': f's{i:03d}', 'kk': kk, 'rd': rd, 'ko': ko})
hit = [w for w in L0 if cnt[w]]
out = {'_meta': f'카자흐어 L0 자주 쓰는 문장 — Claude 작성(2026-12-02, 사용자 「L0는 리뷰없이 바로 게시」 — 원어민 검수 전). 하루 20문장 누적 복습. L0 낱말 {len(hit)}/{len(L0)} 덮음(자동 분석 기준).',
       'sets': [{'id': f'l0_d{d + 1:02d}', 'title': f'자주 쓰는 문장 {d + 1}일', 'sentences': sents[d * 20:d * 20 + 20]} for d in range((len(sents) + 19) // 20)]}
for dst in (f'{R}/data/l0/kk_l0_sentences.json', f'{R}/app/assets/data/sentences/kk_l0_sentences.json'):   # 앱 묶음에도 같은 파일
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    json.dump(out, open(dst, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('문장', len(sents), '· L0 낱말', len(hit), '/', len(L0), f'= {len(hit) / len(L0) * 100:.1f}%')
print('안 나온 것', [w for w in L0 if not cnt[w]])
print('문장 수(낱말별)', {w: cnt[w] for w in L0})
