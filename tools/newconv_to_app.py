#!/usr/bin/env python3
"""새 회화(data/newconv/final/<id>.json — 검수 끝난 확정본)를 앱 자료(app/assets/data/dialogues/R<n>/<섬>/<id>.json)로 옮긴다.

  python3 tools/newconv_to_app.py        # 41편을 쓰고 pubspec 의 자료 줄·커리큘럼(assets/curriculum_kk.json)을 맞춘다
  → 이어서 python3 tools/build_legacy_levels.py · version.json db 올림 · app/tools/script_publish.py --publish · app/tools/usage_catalog_kk.py

L1 → R1, L2 → R2. 섬(주제)은 계획표(data/newconv/plan_l?.tsv)의 파트에서. 감정 열은 문장부호로만 가볍게 붙인다(음성 말투용).
확정본을 고치면(리뷰 반영) 이 도구를 다시 돌린다 — 앱 파일을 직접 고치지 않는다.
"""
import csv, glob, json, os, re

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = f'{R}/app'
ISLAND = {'인사·만남': 'survival', '맛집·쇼핑': 'life', '취미': 'culture', '친구': 'friends', '연애·썸': 'love'}
EMOJI = {'survival': '👋', 'life': '🛍️', 'culture': '🎨', 'friends': '🧑‍🤝‍🧑', 'love': '💕'}
MALE = {'Арман', 'Асхат', 'Бауыржан', 'Данияр', 'Дәурен', 'Ерлан', 'Нұрлан', 'Санжар', 'Тимур'}      # 상대가 남자인 이름(나머지는 여자)
FREE = {'R1': 10, 'R2': 5}          # 무료 편 수(베트남어 기준: L1 절반 · L2~L3 다섯 편씩) — 순서의 앞에서부터


def emotion(kk):
    if '?!' in kk or kk.startswith('Не?') or kk.startswith('Ой'): return 'surprised'
    if '...' in kk or '…' in kk: return 'flustered'
    if kk.count('!') >= 1: return 'cheerful'
    return 'neutral'


def main():
    part = {}
    for f in glob.glob(f'{R}/data/newconv/plan_l?.tsv'):
        for row in csv.reader(open(f, encoding='utf-8'), delimiter='\t'):
            if len(row) >= 2: part[row[0]] = row[1]
    for old in glob.glob(f'{APP}/assets/data/dialogues/R[12]/*/l[12]_sh_*.json'): os.remove(old)
    ids = {'R1': [], 'R2': []}
    for f in sorted(glob.glob(f'{R}/data/newconv/final/l[12]_*.json')):
        e = json.load(open(f, encoding='utf-8'))
        region = 'R' + e['id'][1]
        isl = ISLAND.get(part.get(e['id'], ''), 'friends')
        ex = [x for x in e.get('exprs', []) if re.search('[а-яәғқңөұүһі]', x.get('kk', ''), re.I)]      # 표 머리줄이 표현으로 읽힌 것은 뺀다
        d = {'id': e['id'], 'region': region, 'island': isl, 'kind': 'chat' if region == 'R1' else 'short', 'domain': [isl], 'title': e['title'], 'emoji': EMOJI[isl],
             'scene': e['scene'], 'speakers': {'A': '{name}', 'B': e['b']}, 'genders': {'B': 'male' if e['b'] in MALE else 'female'},
             **({'speakers_f': {'B': e['b_f']}, 'genders_f': {'B': 'male'}} if e.get('b_f') else {}),      # 여자 학습자판 연애 상대(사용자 12-25)
             'register': 'mixed', 'flags': [],
             'expressions': [x['kk'] for x in ex], 'exprs': ex,
             'turns': [{'num': n, 'speaker': t.get('s', 'A'), 'tl': t['kk'], 'rd': t.get('rd', ''), 'ko': t['ko'], 'note': '', 'tags': [], 'new': [], 'emotion': emotion(t['kk'])}
                       for n, t in enumerate(e['turns'], 1)]}
        p = f'{APP}/assets/data/dialogues/{region}/{isl}/{e["id"]}.json'
        os.makedirs(os.path.dirname(p), exist_ok=True)
        json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        ids[region].append(e['id'])
    # pubspec 자료 줄
    ps = open(f'{APP}/pubspec.yaml', encoding='utf-8').read()
    ps = re.sub(r'    - assets/data/dialogues/R\d/[a-z]+/\n', '', ps)
    dirs = sorted({os.path.relpath(os.path.dirname(p), APP) for p in glob.glob(f'{APP}/assets/data/dialogues/R*/*/*.json')})
    anchor = '    - assets/data/dialogues/\n'
    assert anchor in ps
    open(f'{APP}/pubspec.yaml', 'w', encoding='utf-8').write(ps.replace(anchor, anchor + ''.join(f'    - {d}/\n' for d in dirs)))
    # 커리큘럼: 1단계 = L1 앞 10편(무료) · 2단계 = L1 나머지 · 3단계 = L2 앞 5편(무료) · 4단계 = L2 나머지
    cp = f'{APP}/assets/curriculum_kk.json'
    cur = json.load(open(cp, encoding='utf-8'))
    base = {k: v for k, v in cur['stages'][0].items() if k not in ('n', 'title', 'desc', 'dialogueIds', 'free')}
    a, b = ids['R1'], ids['R2']
    plan = [('L1 첫걸음', '인사·만남·맛집 — 짧은 채팅', a[:FREE['R1']], True), ('L1 이어서', '취미·친구·썸 — 짧은 채팅', a[FREE['R1']:], False),
            ('L2 맛보기', '친구를 만드는 긴 대화', b[:FREE['R2']], True), ('L2 이어서', '연애·친구 — 긴 대화', b[FREE['R2']:], False)]
    cur['stages'] = [{'n': i, 'title': f'{i}단계', 'desc': f'{t} — {d}', 'dialogueIds': x, **base, 'free': fr} for i, (t, d, x, fr) in enumerate(plan, 1)]
    cur['rev'] = max(int(cur.get('rev', 0)), 5)      # 서버(rev 4)보다 커야 앱 안 것이 쓰인다. 단계를 바꾸면 손으로 올린다
    json.dump(cur, open(cp, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('회화', {k: len(v) for k, v in ids.items()}, '· 섬', dirs, '· 커리큘럼 rev', cur['rev'])


if __name__ == '__main__':
    main()
