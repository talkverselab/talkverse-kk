#!/usr/bin/env python3
"""학습 자료 뜻풀이 번역 원고 → 서버 묶음.

  python3 tools/i18n/pack_content.py            # 묶음만 만들어 수를 본다(build/i18n_content/<코드>.json)
  python3 tools/i18n/pack_content.py --upload   # 서버 script/kk/i18n_content/<코드>.json 에 올린다

원고 = data/i18n/content_tr/<코드>/*.json {한국어: 번역}. 앱(lib/core/ui_lang.dart)은 고른 언어의 묶음만 받아
화면 문구 묶음 뒤에 얹는다. 그래서 화면 문구와 같은 키는 뺀다(화면 문구가 이긴다).
`{name}` 이 든 문장은 앱이 이름을 넣은 뒤에 그리므로 틀(t)로 보낸다.
낱말 뜻 중 화면 문구와 같은 한국어(금=Fri 로 덮임)와 동음이의(data/i18n/word_fix.json)는 카자흐어 낱말 열쇠(w)로도 싣는다
— 앱은 낱말 화면에서 UiLang.trWord 로 이것을 먼저 쓴다.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}]*\}')


def ph_key(x):
    # {낱말|번호} 색칠 표시는 안의 낱말이 번역되므로 번호만 견준다
    return '|' + x.rsplit('|', 1)[1] if '|' in x else x


def word_pairs():
    """(카자흐어 낱말, 한국어 뜻) — 빈도 단어장 + 주제 단어"""
    import csv
    out = [(r['word'].strip(), r['ko'].strip()) for r in csv.DictReader(open(ROOT / 'assets/data/freq/kk_words.csv', encoding='utf-8'))]
    for p in sorted((ROOT / 'assets/data/vocab').glob('*.json')):
        for th in json.loads(p.read_text(encoding='utf-8')).get('themes', []):
            for sec in th.get('sections', []):
                out += [(w['tx'].strip(), w['ko'].strip()) for w in sec.get('words', []) if w.get('tx') and w.get('ko')]
    return out


def name_templates(code):
    """이름이 든 문장 틀 [[한국어 틀, 번역 틀]] — 영어 것은 pack_ui.py 가 영어 화면 문구 묶음에 싣는다."""
    ui = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['s'])
    out = []
    for p in sorted((ROOT / f'data/i18n/content_tr/{code}').glob('*.json')):
        for ko, tr in json.loads(p.read_text(encoding='utf-8')).items():
            if '{name}' not in ko or ko in ui or not tr or HAN.search(PH.sub('', tr)): continue
            if sorted(map(ph_key, PH.findall(ko))) != sorted(map(ph_key, PH.findall(tr))): continue
            out.append([ko.replace('{name}', '{0}'), tr.replace('{name}', '{0}')])
    return out


def main():
    ui = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['s'])
    fix = {k: v for k, v in json.loads((ROOT / 'data/i18n/word_fix.json').read_text(encoding='utf-8')).items() if k != '_'}
    pairs = word_pairs()
    out_dir = ROOT / 'build/i18n_content'
    out_dir.mkdir(parents=True, exist_ok=True)
    en_t = name_templates('en')
    for d in sorted((ROOT / 'data/i18n/content_tr').iterdir()):
        if not d.is_dir(): continue
        s, t, empty, han, ph = {}, [], 0, 0, 0
        for p in sorted(d.glob('*.json')):
            for ko, tr in json.loads(p.read_text(encoding='utf-8')).items():
                if ko in ui: continue
                if not tr: empty += 1; continue
                if HAN.search(PH.sub('', tr)): han += 1; continue
                if sorted(map(ph_key, PH.findall(ko))) != sorted(map(ph_key, PH.findall(tr))): ph += 1; continue
                if '{name}' in ko:
                    t.append([ko.replace('{name}', '{0}'), tr.replace('{name}', '{0}')])
                else:
                    s[ko] = tr
        # 빌드 19 까지의 앱은 영어 뜻풀이의 틀을 고른 언어보다 먼저 쓴다 → 영어 틀은 여기 싣지 않고 영어 화면 문구 묶음에 싣는다.
        # 그 언어에 없는 틀만 영어로 채운다.
        if d.name == 'en': t = []
        else: t += [x for x in en_t if x[0] not in {y[0] for y in t}]
        allm = {}
        for p in sorted(d.glob('*.json')):
            allm.update(json.loads(p.read_text(encoding='utf-8')))
        w = {kk: allm[ko] for kk, ko in pairs if ko in ui and allm.get(ko) and not HAN.search(allm[ko])}
        w.update({kk: v[d.name] for kk, v in fix.items() if v.get(d.name)})
        # 낱말 화면에 나올 글(낱말 열쇠 → 화면 문구 → 뜻풀이)이 그 낱말의 뜻 번역과 같은가 — 화면 문구가 덮으면 멈춘다(회사 → Office 같은 것)
        uit = json.loads((ROOT / f'assets/data/i18n/{d.name}.json').read_text(encoding='utf-8'))['s']
        for kk, ko in pairs:
            want = (fix.get(kk) or {}).get(d.name) or allm.get(ko)
            got = w.get(kk) or uit.get(ko) or s.get(ko)
            if got != want: sys.exit(f'{d.name}: {kk}({ko}) 가 「{got}」로 나옴 — 「{want}」 이어야 함')
        f = out_dir / f'{d.name}.json'
        f.write_text(json.dumps({'s': s, 't': t, 'w': w}, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        print(f'{d.name}: 문장 {len(s)} · 이름 틀 {len(t)} · 낱말 열쇠 {len(w)} · 빈 값 {empty} · 한글 남아 뺌 {han} · 자리표 달라 뺌 {ph} · {f.stat().st_size // 1024}KB')
        if '--upload' in sys.argv:
            r = subprocess.run(['npx', '-y', 'wrangler@4', 'r2', 'object', 'put', f'talkverse-art/script/kk/i18n_content/{d.name}.json', '--file', str(f),
                                '--content-type', 'application/json; charset=utf-8', '--remote'], cwd=ROOT, capture_output=True, text=True)
            if r.returncode != 0: sys.exit(f'올리기 실패 {d.name}\n{r.stdout[-300:]}{r.stderr[-300:]}')
            print('  올림')


if __name__ == '__main__':
    main()
