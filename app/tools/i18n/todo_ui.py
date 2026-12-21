#!/usr/bin/env python3
"""빠진 번역 뽑기·합치기 — 키를 손으로 치지 않게 번호로 짝짓는다.

  python3 tools/i18n/todo_ui.py todo            # 언어마다 data/i18n/_todo/<코드>.src.json (빠진 원문 목록: [[번호, 한국어], …])
  python3 tools/i18n/todo_ui.py rev [코드…]     # Fable 검토 결과(_todo/<코드>.rev.out.json {번호: 고친 번역}) 덮어쓰기
  python3 tools/i18n/todo_ui.py merge [코드…]   # _todo/<코드>.out.json (번역 목록: 같은 수·같은 차례의 문자열 배열) → tr/<코드>.json 에 합침

합칠 때 검사: 수가 같은지, 자리표 `{0}` 집합이 같은지, 한글이 남지 않았는지. 어긋난 줄은 빼고 알린다. `_todo/` 는 작업 자리(저장소에 올리지 않음).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
D = ROOT / 'data/i18n'
CODES = 'en ja zh-Hant vi th id ms fil my km lo hi uz mn es pt de fr it nl zh-Hans ru tr pl hu el ar fa'.split()
HAN = re.compile('[가-힣]')
PH = re.compile(r'\{\d+\}')


def load(code):
    p = D / 'tr' / f'{code}.json'
    return json.loads(p.read_text(encoding='utf-8')) if p.exists() else {'s': {}, 't': {}}


def missing(code, src):
    d = load(code)
    return [('s', k) for k in src['s'] if k not in d['s']] + [('t', k) for k in src['t'] if k not in d['t']]


def main():
    src = json.loads((D / 'ui_src.json').read_text(encoding='utf-8'))
    cmd = sys.argv[1]
    codes = sys.argv[2:] or CODES
    (D / '_todo').mkdir(exist_ok=True)
    for code in codes:
        miss = missing(code, src)
        if cmd == 'todo':
            (D / '_todo' / f'{code}.src.json').write_text(
                json.dumps([[i, k] for i, (_, k) in enumerate(miss)], ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
            print(code, '빠진 것', len(miss))
            continue
        o = D / '_todo' / f'{code}.out.json'
        if not o.exists():
            print(code, '번역 없음'); continue
        srcl = json.loads((D / '_todo' / f'{code}.src.json').read_text(encoding='utf-8'))
        out = json.loads(o.read_text(encoding='utf-8'))
        if len(out) != len(srcl):
            print(code, f'수가 다름 {len(out)} != {len(srcl)} — 합치지 않음'); continue
        d = load(code)
        kind = {k: s for s, k in [('s', k) for k in src['s']] + [('t', k) for k in src['t']]}
        ok = empty = bad = 0
        for (_, k), v in zip(srcl, out):
            if k not in kind: continue
            if v and (HAN.search(v) or sorted(PH.findall(k)) != sorted(PH.findall(v))):
                bad += 1; continue
            d[kind[k]][k] = v
            ok += bool(v); empty += not v
        (D / 'tr').mkdir(exist_ok=True)
        (D / 'tr' / f'{code}.json').write_text(json.dumps(d, ensure_ascii=False, indent=0, sort_keys=True) + '\n', encoding='utf-8')
        print(code, f'합침 {ok} · 빈 값 {empty} · 어긋나 뺀 것 {bad} · 아직 빠진 것 {len(missing(code, src))}')


if __name__ == '__main__' and sys.argv[1] != 'rev':
    main()


def apply_rev(codes):
    """Fable 검토 결과 합치기 — `_todo/<코드>.rev.out.json` {번호: 고친 번역} 을 tr/<코드>.json 에 덮어쓴다.
    번호는 `_todo/<코드>.rev.src.json`([[번호, 한국어, 지금 번역]])의 것. 자리표가 다르거나 한글이 남은 줄은 빼고 알린다."""
    src = json.loads((D / 'ui_src.json').read_text(encoding='utf-8'))
    S = set(src['s'])
    for code in codes:
        o = D / '_todo' / f'{code}.rev.out.json'
        if not o.exists():
            print(code, '검토 결과 없음'); continue
        key = {str(n): k for n, k, _ in json.loads((D / '_todo' / f'{code}.rev.src.json').read_text(encoding='utf-8'))}
        d, ok, bad = load(code), 0, 0
        for n, v in json.loads(o.read_text(encoding='utf-8')).items():
            k = key.get(str(n))
            if k is None or not v or re.search('[가-힣ㄱ-ㅎㅏ-ㅣ]', v) or sorted(PH.findall(k)) != sorted(PH.findall(v)):
                bad += 1; continue
            d['s' if k in S else 't'][k] = v; ok += 1
        (D / 'tr' / f'{code}.json').write_text(json.dumps(d, ensure_ascii=False, indent=0, sort_keys=True) + '\n', encoding='utf-8')
        print(code, f'고침 {ok} · 어긋나 뺀 것 {bad}')


if len(sys.argv) > 1 and sys.argv[1] == 'rev':
    apply_rev(sys.argv[2:] or CODES)
