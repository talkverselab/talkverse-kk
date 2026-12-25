#!/usr/bin/env python3
"""문장 낱말의 기본형 — data/lemmas.tsv → 회화 편·언어감각 문장의 `lemmas`(이을 낱말)·`nolink`(잇지 않을 낱말) 칸.

  python3 tools/lemmas.py            # 원고 파일에 써 넣는다(그 뒤 tools/script_publish.py)
  python3 tools/lemmas.py --missing  # 기본형이 없는 문장의 낱말만 보여 준다

data/lemmas.tsv 한 줄 = 문장⇥낱말=기본형 낱말=기본형 … (낱말은 소문자, 문장의 모든 낱말)
· 기본형 = 단어표(assets/data/freq/kk_words.csv)·음식 낱말의 표제어. 문장에서의 뜻이 맞을 때만.
· `*теңге` = 단어표에 없는 말(아무 뜻도 잇지 않음), `-` = 사람·땅 이름.
앱(lib/services/word_lookup.dart)은 이것만 믿고 끝 글자를 떼어 짐작하지 않는다 — 문장을 고치거나 더하면 여기에도 더할 것.
"""
import csv
import glob
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKIP = {'pron', 'conj', 'part', 'postp', 'interj', 'question particle', 'num'}


def plain(tl):
    return re.sub(r'\{([^|{}]*)\|\d+\}', r'\1', tl)


def words(tl):
    return [w for w in re.split(r'[^\w-]+|[\d_]+', re.sub(r'\{[a-z_]+\}', '', plain(tl))) if len(w) >= 2]


def lines(d):
    """기본형을 붙일 줄 — 회화 턴, 언어감각 문장({tl, ko} 가 함께 있는 것)"""
    if isinstance(d, dict):
        if isinstance(d.get('tl'), str) and 'ko' in d: yield d
        for v in d.values(): yield from lines(v)
    elif isinstance(d, list):
        for v in d: yield from lines(v)


def main():
    pos = {r['word'].lower(): r['pos'] for r in csv.DictReader(open(ROOT / 'assets/data/freq/kk_words.csv', encoding='utf-8'))}
    same = set(pos) | set(re.findall(r"'(\S+?)': '", (ROOT / 'lib/data/word_renames.dart').read_text(encoding='utf-8')))
    src = {}
    for l in open(ROOT / 'data/lemmas.tsv', encoding='utf-8'):
        if l.strip() and not l.startswith('#'):
            tl, pairs = l.rstrip('\n').split('\t')
            src[tl] = dict(p.split('=', 1) for p in pairs.split(' '))
    n = miss = 0
    for p in sorted(glob.glob(str(ROOT / 'assets/data/dialogues/R*/**/*.json'), recursive=True)) + [str(ROOT / 'assets/data/grammar/sense_course.json')]:
        raw = open(p, encoding='utf-8').read()
        d = json.loads(raw)
        for t in lines(d):
            m = src.get(plain(t['tl']), {})
            out, no, seen = [], [], set()
            for w in words(t['tl']):
                k = w.lower()
                if k not in m:
                    miss += 1
                    print('기본형 없음', Path(p).stem, w, '|', plain(t['tl']))
                    continue
                b = m[k]
                if w in seen: continue
                seen.add(w)
                if b == '-':
                    if k not in pos: continue
                    b = '*' + k
                if b == k and pos.get(k) in SKIP: continue  # 글자가 똑같은 기능어는 앱이 스스로 잇는다
                # 단어표에 글자만 같은 다른 말이 있으면(감탄사 Ой ≠ ой 생각) 따로 — 빌드 19 까지의 칩은 lemmas 에 있는 글자를 그대로도 찾는다
                if b[0] == '*' and k in same: no.append(w)
                else: out.append([w, b])
            t.pop('lemmas', None)
            t.pop('nolink', None)
            if no: t['nolink'] = no
            if out: t['lemmas'] = out
            n += 1
        if '--missing' in sys.argv: continue
        if json.loads(raw) == d: continue
        keep = []  # 기본형은 한 줄로 — 들여 쓰면 낱말마다 네 줄이 된다
        for t in lines(d):
            for key in ('nolink', 'lemmas'):
                if key in t:
                    keep.append(json.dumps(t[key], ensure_ascii=False))
                    t[key] = f'@@{len(keep) - 1}@@'
        body = re.sub(r'"@@(\d+)@@"', lambda m: keep[int(m[1])], json.dumps(d, ensure_ascii=False, indent=1))
        open(p, 'w', encoding='utf-8').write(body + ('\n' if raw.endswith('\n') else ''))
    print(f'줄 {n} · 기본형 없는 낱말 {miss}')
    if miss: sys.exit(1)


if __name__ == '__main__':
    main()
