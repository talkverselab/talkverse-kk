#!/usr/bin/env python3
"""토크버스 필수 회화(data/newdlg/TV/tv_*.json) → 앱 자료 app/assets/data/dialogues/R1/<섬>/tv_*.json (uk 2026-12-14).

  python3 tools/tv_to_app.py      → 이어서 cd app && python3 tools/script_publish.py --publish

편 파일의 `series`(「토크버스 필수 회화」)를 그대로 싣는다 — 앱은 이 값이 있는 편을 회화 목록 맨 위 줄에 「★ 필수」로 보인다.
편 id 는 코드에 박지 않는다: 서버 원고에서 편을 더하거나 series 를 빼면 빌드 없이 바뀐다. 필수 편은 무료(`free`).
독음(rd)은 scripts/normalize_pron.py 로 채운다(손으로 쓰지 않음). 커리큘럼 단계에는 넣지 않는다(목록 맨 위 줄로만).
"""
import glob, json, os, re, sys

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, f'{R}/scripts')
from normalize_pron import transliterate  # noqa: E402
sys.path.insert(0, f'{R}/tools')
from newconv_to_app import emotion  # noqa: E402

for old in glob.glob(f'{R}/app/assets/data/dialogues/R1/*/tv_*.json'):
    os.remove(old)
for f in sorted(glob.glob(f'{R}/data/newdlg/TV/tv_*.json')):
    e = json.load(open(f, encoding='utf-8'))
    rd = lambda s: re.sub(r'\s+', ' ', transliterate(s.replace('{name}', '@'))).replace('@', '{name}').strip()
    d = {'id': e['id'], 'region': 'R1', 'island': e['island'], 'kind': 'chat', 'domain': [e['island']], 'title': e['title'], 'emoji': e['emoji'],
         'scene': e['scene'], 'speakers': e.get('speakers') or {'A': '{name}', 'B': e['b']}, 'genders': e.get('genders', {}), 'register': 'mixed', 'flags': [], 'series': e.get('series', ''), 'free': True,
         'expressions': [], 'exprs': [],
         'turns': [{'num': n, 'speaker': t['s'], 'tl': t['kk'], 'rd': rd(t['kk']), 'ko': t['ko'], 'note': '', 'tags': [], 'new': [], 'emotion': emotion(t['kk'])}
                   for n, t in enumerate(e['turns'], 1)]}
    p = f'{R}/app/assets/data/dialogues/R1/{e["island"]}/{e["id"]}.json'
    os.makedirs(os.path.dirname(p), exist_ok=True)
    json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    open(p, 'a').write('\n')
    print(e['id'], e['island'], len(d['turns']), d['series'])
