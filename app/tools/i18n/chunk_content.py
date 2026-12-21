#!/usr/bin/env python3
"""뜻풀이 번역 조각 만들기·합치기.

  python3 tools/i18n/chunk_content.py make    # 언어마다 빠진 원문 → data/i18n/_todo/content/<코드>/pN.json [{n,ko,vi?,en?}]
  python3 tools/i18n/chunk_content.py merge 코드…   # pN.out.json(같은 수·같은 차례의 문자열 배열) → content_tr/<코드>/gloss.json

번역 지침 data/i18n/TRANSLATE_CONTENT_BRIEF.md. `_todo/` 는 작업 자리(저장소에 올리지 않음).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
D = ROOT / 'data/i18n'
CODES = 'en ja zh-Hant vi th id ms fil my km lo hi uz mn es pt de fr it nl zh-Hans ru tr pl hu el ar fa'.split()
AREAS = ['sentences', 'grammar', 'vocab', 'dialogues', 'words']
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}|]*\}')
SIZE = 500


def done(code):
    out = {}
    for p in sorted((D / 'content_tr' / code).glob('*.json')):
        out.update(json.loads(p.read_text(encoding='utf-8')))
    return out


def source():
    return [r for a in AREAS for r in json.loads((D / 'content_src' / f'{a}.json').read_text(encoding='utf-8'))]


def make(codes):
    src = source()
    for c in codes:
        have = done(c)
        miss = [r for r in src if r['ko'] not in have]
        w = D / '_todo/content' / c
        w.mkdir(parents=True, exist_ok=True)
        for i in range(0, len(miss), SIZE):
            part = [{'n': i + j, **r} for j, r in enumerate(miss[i:i + SIZE])]
            (w / f'p{i // SIZE + 1}.json').write_text(json.dumps(part, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        print(c, '빠진 것', len(miss))


def merge(codes):
    known = {r['ko'] for r in source()}
    for c in codes:
        w = D / '_todo/content' / c
        got, empty, bad, miss = {}, 0, 0, []
        for p in sorted(w.glob('p[0-9].json')):
            o = p.with_name(p.stem + '.out.json')
            rows = json.loads(p.read_text(encoding='utf-8'))
            if not o.exists():
                miss.append(p.stem); continue
            out = json.loads(o.read_text(encoding='utf-8'))
            if len(out) != len(rows):
                miss.append(f'{p.stem}(수 {len(out)}!={len(rows)})'); continue
            for r, v in zip(rows, out):
                if not v: empty += 1; continue
                if HAN.search(PH.sub('', v)) or sorted(PH.findall(r['ko'])) != sorted(PH.findall(v)):
                    bad += 1; continue
                got[r['ko']] = v
        if got:
            t = D / 'content_tr' / c / 'gloss.json'
            t.parent.mkdir(parents=True, exist_ok=True)
            old = json.loads(t.read_text(encoding='utf-8')) if t.exists() else {}
            old.update(got)
            t.write_text(json.dumps(old, ensure_ascii=False, indent=0, sort_keys=True) + '\n', encoding='utf-8')
        have = done(c)
        print(c, f'합침 {len(got)} · 빈 값 {empty} · 어긋나 뺀 것 {bad} · 남은 원문 {sum(k not in have for k in known)} · 못 읽은 조각 {miss}')


if __name__ == '__main__':
    {'make': make, 'merge': merge}[sys.argv[1]](sys.argv[2:] or CODES)
