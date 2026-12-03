#!/usr/bin/env python3
"""공용 화면 문구 번역표(~/talkverse/_shared/menu) 반영 — tr/<코드>.json 과 fixed.json 을 표에 맞춘다.

  python3 tools/i18n/apply_menu.py      # 반영한 뒤 pack_ui.py → script_publish.py --publish

shared 먼저, app/kk 가 우선. 표 값이 "" 이거나 표에 없는 문구는 지금 번역 그대로 둔다.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
D = ROOT / 'data/i18n'
MENU = Path.home() / 'talkverse/_shared/menu'


def main():
    src = json.loads((D / 'ui_src.json').read_text(encoding='utf-8'))
    S, T = set(src['s']), set(src['t'])
    fixed = json.loads((D / 'fixed.json').read_text(encoding='utf-8'))
    for p in sorted((D / 'tr').glob('*.json')):
        c = p.stem
        table = {}
        for f in (MENU / 'shared' / f'{c}.json', MENU / 'app/kk' / f'{c}.json'):
            table.update(json.loads(f.read_text(encoding='utf-8')))
        d = json.loads(p.read_text(encoding='utf-8'))
        changed = added = 0
        for k, v in table.items():
            kind = 's' if k in S else 't' if k in T else None
            if not kind or not v:
                continue
            old = d[kind].get(k)
            if old != v:
                d[kind][k] = v
                changed += old is not None
                added += old is None
            if k in fixed and fixed[k].get(c, fixed[k].get('*')) != v:
                fixed[k][c] = v
        p.write_text(json.dumps(d, ensure_ascii=False, indent=0, sort_keys=True) + '\n', encoding='utf-8')
        print(c, f'바꿈 {changed} · 새로 {added}')
    (D / 'fixed.json').write_text(json.dumps(fixed, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
