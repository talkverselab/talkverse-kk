#!/usr/bin/env python3
"""화면 열람 기록의 화면 목록 → tool/usage_catalog.json (USAGE_LOG.md §앱 5, 베트남어 기준 b333a09 · 2026-11-29).
  python3 tools/usage_catalog_kk.py [빌드 번호]
화면 ID·tier 는 앱과 같은 기준 — lib/services/usage.dart(ID) · lib/data/entitlement.dart(잠금).
  회화: conv/<편 id>. 무료 = 구간 R0·R1 또는 무료 커리큘럼 단계의 편(어디서 열든 화면 하나, 여는 가장 낮은 권한).
  언어감각: sense/<회 id>. 무료 = 내용 있는 급 순서로 freeSenseLevels(curriculum_kk.json) 까지.
회화·언어감각이 늘거나 잠금 범위가 바뀌면 다시 내보내고 uk 세션에 알린다(올리기는 uk)."""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = f'{R}/assets'
J = lambda p: json.load(open(f'{A}/{p}', encoding='utf-8'))
cur = J('curriculum_kk.json')
staged = {i for s in cur.get('stages', []) for i in s['dialogueIds']}   # 12-03 편 단위 무료: 무료 단계에 든 편만(단계에 없는 편은 옛 구간 규칙)
free_stage = {i for s in cur.get('stages', []) if s.get('free', s['n'] == 1) for i in s['dialogueIds']}
pages = []
add = lambda page, tier, title: pages.append({'page': page, 'tier': tier, 'title': title})
for f in sorted(glob.glob(f'{A}/data/dialogues/R*/*/*.json')):
    e = json.load(open(f, encoding='utf-8'))
    add(f"conv/{e['id']}", 'free' if e['id'] in free_stage or (e['id'] not in staged and e['region'] in ('R0', 'R1')) else 'pro', f"L{e['region'][1:]} {e.get('title', '')}".strip())
fs = cur.get('freeSenseLevels', 1)
has = lambda ls: bool(ls.get('sentences')) or any(p.get('sentences') for p in ls.get('points') or [])  # SenseCourse.hasContent 와 같음
levels = [{**l, 'lessons': [x for x in l['lessons'] if has(x)]} for l in J('data/grammar/sense_course.json')['levels'] if any(has(x) for x in l.get('lessons') or [])]
for i, lv in enumerate(levels):
    for ls in lv['lessons']:
        add(f"sense/{ls['id']}", 'free' if i < fs else 'pro', f"S{lv['id'][1:]} {ls.get('title', '')}".strip())
for i, st in enumerate(J('data/sentences/kk_l0_bundles.json')['sets'], 1):   # L0 상황 묶음(2026-12-13 지도) — 무료(Usage.l0, 묶음 차례)
    add(f'l0/d{i:02d}', 'free', f'L0 {st["title"]}')
ok = re.compile(r'^[\w./:#-]{1,120}$', re.A)
bad = [p['page'] for p in pages if not ok.match(p['page'])]
assert not bad, bad
assert len({p['page'] for p in pages}) == len(pages), '겹치는 화면 ID'
out = {'pages': pages}
if len(sys.argv) > 1:
    out = {'build': int(sys.argv[1]), **out}
os.makedirs(f'{R}/tool', exist_ok=True)
json.dump(out, open(f'{R}/tool/usage_catalog.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('화면', len(pages), {t: sum(p['tier'] == t for p in pages) for t in ('free', 'pro')})
