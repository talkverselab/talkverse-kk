#!/usr/bin/env python3
"""카자흐어 절벽구간 분석 페이지(2026-12-01, ~/talkverse/NOTICES.md 「절벽구간 분석 아티팩트」 — 분석만, 앱 구간은 바꾸지 않는다).

  ~/.venvs/kk-corpus/bin/python tools/corpus/cliff_report_kk.py <lang_kk_full.csv> <출력 폴더> <분석기 모델 폴더> [모집단 낱말 수 — 지금 판은 2000]

- 끊는 법은 베트남어 세션의 cliff_levels.py 와 같다: ① 전체 55·60% 직전 = L0A·L0B ② L0 뺀 나머지의 55% 직전 = L1
  ③ L0·L1 뺀 나머지의 60·70·80% 직전 = L2·L3·L4.
- 회화: 대사를 빈도표와 같은 분석기·같은 단위(기본형 하나 + 굴절 접사 하나하나)로 쪼개 순위와 맞춘다. 줄 = 한 턴, {name}·구두점 제거.
출력: <출력 폴더>/cliff_levels_kk.json · cliff_kk.html(낱말 목록에 번역 자막의 인명이 섞여 저장소 밖에 둔다).
"""
import csv, glob, html, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.expanduser('~/talkverse/vi/tools/freq'))
import stanza
from cliff_kk import tokens
from cliff_levels import levels

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src, out, model = sys.argv[1], sys.argv[2], sys.argv[3]
rows = list(csv.DictReader(open(src, encoding='utf-8')))
ALLTOK, ALLTYPES = sum(int(r['freq']) for r in rows), len(rows)
NPOP = int(sys.argv[4]) if len(sys.argv) > 4 else 0     # 모집단 = 이름을 뺀 빈도 상위 N개(사용자 12-01 「절벽구간은 모집단 2000개까지를 기준으로만」). 0 이면 표 전체
PROP = sum(int(r['freq']) for r in rows if r['pos'] == 'PROPN') / ALLTOK * 100
if NPOP:
    rows = [r for r in rows if r['pos'] != 'PROPN'][:NPOP]
W = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows]; P = [r['pos'] for r in rows]
TOT = sum(F)
LV = levels(F)                       # [(이름, 끝 순위)]
LV = LV[:5]                          # 소수언어 — L3 에서 끝(사용자 12-01 「L3에서 끊자 소수언어잖아」). 80% 문턱(L4)은 쓰지 않는다
K = len(LV); LAST = LV[-1][0]; OUT = LAST + ' 밖'
NAMES = [n for n, _ in LV] + [OUT]
ENDS = [e for _, e in LV] + [len(F)]
rank = {w: i + 1 for i, w in enumerate(W)}
lv_of = lambda r: next(i for i, e in enumerate(ENDS) if r <= e)

# 구간 표
table, prev = [], 0
for name, end in zip(NAMES, ENDS):
    share = sum(F[prev:end]) / TOT * 100
    table.append({'level': name, 'from': prev + 1, 'to': end, 'words': end - prev, 'share': share,
                  'cum': sum(F[:end]) / TOT * 100, 'per100': share / (end - prev) * 100})
    prev = end

# 회화
nlp = stanza.Pipeline('kk', processors='tokenize,pos,lemma', dir=model, verbose=False, download_method=None, tokenize_no_ssplit=True)
eps = []
for f in sorted(glob.glob(f'{R}/app/assets/data/dialogues/R*/*/*.json')):
    e = json.load(open(f, encoding='utf-8'))
    lines = []
    for t in e['turns']:
        s = re.sub(r'\{name\}', ' ', t['tl'])
        s = re.sub(r'[^\w\s\-]|[\d_]', ' ', s)
        s = re.sub(r'\s+', ' ', s).strip()
        if not s:
            continue
        toks = [tok for snt in nlp(s).sentences for w in snt.words for tok, _ in tokens(w)]
        if toks:
            lines.append([lv_of(rank[t]) if t in rank else 99 for t in toks] + [toks])
    eps.append({'id': e['id'], 'title': e.get('title', ''), 'region': e['region'], 'island': e['island'], 'lines': lines})
all_lines = [l for e in eps for l in e['lines']]
ntok = sum(len(l) - 1 for l in all_lines)
seen = {t for l in all_lines for t in l[-1]}
unknown = sorted({t for l in all_lines for t in l[-1] if t not in rank})
for i, row in enumerate(table):
    row['conv_known'] = sum(1 for l in all_lines for x in l[:-1] if x <= i) / ntok * 100
    row['conv_lines'] = sum(1 for l in all_lines if all(x <= i for x in l[:-1])) / len(all_lines) * 100
    lo, hi = row['from'] - 1, row['to']
    row['conv_holds'] = sum(1 for w in W[lo:hi] if w in seen) / (hi - lo) * 100
    row['conv_holds_n'] = sum(1 for w in W[lo:hi] if w in seen)
for e in eps:   # 편 배치: 아는 낱말 90% 를 처음 넘는 구간(끝 구간까지 안 되면 끝 구간)
    n = sum(len(l) - 1 for l in e['lines'])
    cum = [sum(1 for l in e['lines'] for x in l[:-1] if x <= i) / n * 100 for i in range(K)]
    e['cum'] = cum
    e['place'] = max(2, next((i for i, c in enumerate(cum) if c >= 90), K - 1))

json.dump({'total_tokens': TOT, 'types': len(F), 'all_tokens': ALLTOK, 'all_types': ALLTYPES, 'names_pct': PROP, 'levels': table, 'conv': {'episodes': len(eps), 'lines': len(all_lines), 'tokens': ntok,
           'not_in_table': len(unknown)}, 'place': {NAMES[i]: sum(e['place'] == i for e in eps) for i in range(2, K)}},
          open(f'{out}/cliff_levels_kk.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

# ── 페이지 ──
app = {r['word']: r for r in csv.DictReader(open(f'{R}/app/assets/data/freq/kk_words.csv', encoding='utf-8'))}
POSKO = {'PROPN': '이름', 'SUFF': '접사', 'AUX': '보조 동사', 'INTJ': '감탄사'}
C = ['c0', 'c1', 'c2', 'c3', 'c5', 'c6'][:K] + ['c4']
E = html.escape
n0 = lambda v: f'{v:,}'
p1 = lambda v: f'{v:.1f}'


def graph(title, start, cuts, xmax, note):
    """start(0부터) 뒤 낱말만 100% 로 놓은 누적 곡선. cuts = [(구간 번호, 끝 순위)]."""
    base = sum(F[start:]); X0, X1, Y0, Y1 = 44, 706, 266, 16
    n = xmax - start
    cum, s = [], 0
    for i in range(start, xmax):
        s += F[i]; cum.append(s / base * 100)
    x = lambda k: X0 + (X1 - X0) * k / n            # k = start 뒤로 몇 번째
    y = lambda v: Y0 - (Y0 - Y1) * v / 100
    step = max(1, n // 330)
    o = [f'<div class="fig"><svg viewBox="0 0 720 300" role="img" aria-label="{E(title)}">']
    for v in range(0, 101, 20):
        o.append(f'<line x1="{X0}" x2="{X1}" y1="{y(v):.1f}" y2="{y(v):.1f}" class="g"/><text x="38" y="{y(v) + 4:.1f}" class="ax" text-anchor="end">{v}%</text>')
    bounds = [start] + [e for _, e in cuts] + [xmax]
    cols = [C[i] for i, _ in cuts] + ['c4']
    for (a, b), col in zip(zip(bounds, bounds[1:]), cols):
        if b <= a:
            continue
        ks = sorted(set(list(range(a - start, b - start, step)) + [b - start]))
        pts = [f'{x(k):.1f},{y(cum[k - 1] if k else 0):.1f}' for k in ks]
        o.append(f'<polygon points="{x(a - start):.1f},{Y0} {" ".join(pts)} {x(b - start):.1f},{Y0}" fill="var(--{col})" opacity=".8"/>')
    for i, e in cuts:
        k = e - start
        o.append(f'<line x1="{x(k):.1f}" x2="{x(k):.1f}" y1="{y(cum[k - 1]) - 22:.1f}" y2="{Y0}" class="cut"/>'
                 f'<text x="{x(k) + 4:.1f}" y="{y(cum[k - 1]) - 26:.1f}" class="ax">{NAMES[i]} 끝 {n0(e)}위 · {p1(cum[k - 1])}%</text>')
    ticks = [start + 1] + [start + round(n * q) for q in (.25, .5, .75, 1)]
    for t in ticks:
        o.append(f'<text x="{x(t - start):.1f}" y="284" class="ax" text-anchor="{"start" if t == start + 1 else "end" if t == xmax else "middle"}">{n0(t)}위</text>')
    o.append(f'</svg><p class="sm" style="margin-top:6px">{note}</p></div>')
    return ''.join(o)


a, b, l1, l2, l3 = [e for _, e in LV]; l4 = l3
h = []
h.append(f'''<title>카자흐어 절벽구간</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
<style>
/* 배치: 맨 위 두 줄 막대(낱말 수 대 덮는 몫)로 절벽을 보이고, 구간 표, 그래프 세 개, 회화, 접어 둔 구간별 낱말 타일 */
:root{{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;
--c0:#d9363e;--c1:#e07a1c;--c2:#b58a00;--c3:#1f8a6b;--c4:#7d8a94;--c5:#2f6fb5;--c6:#7a55b8;
--kr:"Noto Sans KR",system-ui,sans-serif;--kk:"Noto Sans","Noto Sans KR",system-ui,sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;color-scheme:dark}}
body{{background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.65;padding-block:28px 56px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}}
main{{max-width:920px;margin:0 auto;display:flex;flex-direction:column;gap:28px}}
h1{{font-size:28px;font-weight:900;margin:0;text-wrap:balance}}
h2{{font-size:18px;font-weight:700;margin:0 0 10px}}
p{{margin:0;max-width:62ch}} .mut{{color:var(--mut)}} section>p+p{{margin-top:8px}}
.c0{{background:var(--c0)}}.c1{{background:var(--c1)}}.c2{{background:var(--c2)}}.c3{{background:var(--c3)}}.c4{{background:var(--c4)}}.c5{{background:var(--c5)}}.c6{{background:var(--c6)}}
.bars{{display:grid;grid-template-columns:auto 1fr;gap:10px 12px;align-items:center}}
.bars .lab{{font-size:13px;color:var(--mut);white-space:nowrap}}
.bar{{display:flex;height:34px;border-radius:6px;overflow:hidden;gap:2px;min-width:0}}
.bar span{{display:flex;align-items:center;justify-content:center;min-width:3px;overflow:hidden}}
.bar b{{color:#fff;font-size:12px;font-weight:700}}
.dot{{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:7px}}
.tw{{overflow-x:auto}}
table{{border-collapse:collapse;width:100%;min-width:680px;font-variant-numeric:tabular-nums}}
th,td{{padding:8px 10px;border-bottom:1px solid var(--line);text-align:right;white-space:nowrap}}
thead th{{font-size:12px;color:var(--mut);font-weight:500;vertical-align:bottom;white-space:normal}}
tbody th,th:first-child{{text-align:left}} tbody th{{font-weight:700}}
.grp{{border-left:1px solid var(--line)}}
.lv{{border-top:1px solid var(--line);padding:10px 0}}
summary{{cursor:pointer;display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;font-size:16px}}
summary:focus-visible{{outline:2px solid var(--c3);outline-offset:3px}}
.sm{{font-size:13px;color:var(--mut)}}
.tiles{{list-style:none;margin:12px 0 4px;padding:0;display:grid;grid-template-columns:repeat(auto-fill,minmax(112px,1fr));gap:8px}}
.tiles.ep{{grid-template-columns:repeat(auto-fill,minmax(170px,1fr))}}
.tiles li{{background:var(--card);border:1px solid var(--line);border-radius:6px;padding:7px 8px;display:flex;flex-direction:column;min-width:0}}
.rk{{font-size:10px;color:var(--mut);font-variant-numeric:tabular-nums}}
.kk{{font-family:var(--kk);font-weight:600;font-size:16px;line-height:1.3;overflow-wrap:anywhere}}
.rd{{font-size:12px;color:var(--mut)}} .ko{{font-size:12px;overflow-wrap:anywhere}} .ept{{font-size:14px;font-weight:500;overflow-wrap:anywhere}}
svg{{width:100%;height:auto;display:block}}.g{{stroke:var(--line);stroke-width:1}}.cut{{stroke:var(--fg);stroke-width:1;stroke-dasharray:3 3}}.ax{{fill:var(--mut);font-size:11px;font-family:var(--kr)}}
.fig{{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:12px}}
ul.note{{margin:0;padding-left:1.2em;max-width:70ch}} ul.note li{{margin:4px 0}}
</style>
<main>
<header><h1>카자흐어 절벽구간</h1>
<p class="mut">대사에 나오는 말을 자주 쓰는 순서로 세우면 앞쪽 몇십 개가 절반을 넘게 차지하고, 뒤로 갈수록 한 낱말이 보태는 몫이 급하게 줄어듭니다. 그 경사가 꺾이는 자리에서 구간을 끊습니다. 카자흐어는 낱말에 접사가 붙으므로 기본형 하나와 굴절 접사 하나하나를 각각 한 낱말로 셉니다. 대사 {n0(ALLTOK)}토큰, 낱말 종류 {n0(ALLTYPES)}개 가운데 이름({PROP:.1f}%)을 빼고 자주 쓰는 순서로 앞 {n0(len(F))}개만 모집단으로 삼아, 그 합을 100%로 놓았습니다. 이 {n0(len(F))}개가 전체 대사의 {TOT / ALLTOK * 100:.1f}%입니다. 이 페이지는 분석이고, 앱의 구간은 아직 그대로입니다.</p></header>''')

# 합친 안
h.append('<section><h2>합친 안 — L0A · L0B · L1 · L2 · L3</h2>')
h.append(f'<p class="mut">전체 누적 55 · 60% 직전에서 L0A · L0B를 끊고, L0를 뺀 나머지의 55% 직전에서 L1을, L0 · L1을 뺀 나머지의 60 · 70% 직전에서 L2 · L3을 끊었습니다. 소수언어라 L3에서 끝내고, 그 뒤는 학습 범위 밖으로 둡니다. 끝 순위는 {" · ".join(n0(e) for _, e in LV)}위입니다.</p>')
h.append('<div class="bars" style="margin-top:12px"><span class="lab">낱말 수</span><div class="bar">' + ''.join(
    f'<span class="{C[i]}" style="flex:{r["words"]}" title="{r["level"]} {n0(r["words"])}개"></span>' for i, r in enumerate(table)) + '</div><span class="lab">덮는 몫</span><div class="bar">' + ''.join(
    f'<span class="{C[i]}" style="flex:{r["share"]:.1f}" title="{r["level"]} {p1(r["share"])}%p"><b>{r["level"] if r["share"] >= 6 else ""}</b></span>' for i, r in enumerate(table)) + '</div></div>')
h.append(f'<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>모집단 안 누적</th><th>전체 대사 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 {len(eps)}편에서 아는 낱말(누적)</th><th>통째로 읽히는 줄(누적)</th></tr></thead><tbody>')
for i, r in enumerate(table):
    h.append(f'<tr><th><span class="dot {C[i]}"></span>{r["level"]}</th><td>{n0(r["from"])}~{n0(r["to"])}위</td><td>{n0(r["words"])}</td><td>{p1(r["share"])}%p</td><td>{p1(r["cum"])}%</td><td>{p1(r["cum"] * TOT / ALLTOK)}%</td><td>{r["per100"]:.2f}</td><td class="grp">{p1(r["conv_known"])}%</td><td>{p1(r["conv_lines"])}%</td></tr>')
h.append(f'</tbody></table></div><p class="sm" style="margin-top:8px">「{OUT}」은 {n0(l4 + 1)}위부터 모집단 끝 {n0(len(F))}위까지입니다. 덮는 몫과 100개당 %p는 모집단 합 기준입니다. 회화 열은 그 구간까지 다 익혔을 때의 값입니다. 「{OUT}」 줄이 100%가 안 되는 것은 모집단에 없는 낱말(이름, 드문 낱말, 분석이 어긋난 꼴 {n0(len(unknown))}종) 때문입니다.</p></section>')

# 그래프
h.append('<section><h2>L0 포함 — 전체 낱말로 끊기</h2>' + graph('L0 포함 누적', 0, [(0, a), (1, b)], max(300, b * 5),
         f'모집단 합을 100%로 놓은 누적 곡선입니다. 55% 직전 {n0(a)}위에서 L0A, 60% 직전 {n0(b)}위에서 L0B가 끝납니다. 가로는 {n0(max(300, b * 5))}위까지만 그렸습니다.') + '</section>')
h.append('<section><h2>L0 제외 — 나머지로 다시 끊기</h2>' + graph('L0 제외 누적', b, [(2, l1)], min(len(F), b + (l1 - b) * 3),
         f'L0({n0(b)}위까지)를 빼고 남은 빈도 합을 100%로 놓았습니다. 55% 직전 {n0(l1)}위에서 L1이 끝납니다.') + '</section>')
h.append('<section><h2>L0 · L1 제외 — 한 번 더 끊기</h2>' + graph('L0·L1 제외 누적', l1, [(3, l2), (4, l3)], min(len(F), l1 + round((l3 - l1) * 1.4)),
         f'L0 · L1({n0(l1)}위까지)을 빼고 남은 빈도 합을 100%로 놓았습니다. 60 · 70% 직전 {n0(l2)} · {n0(l3)}위에서 L2 · L3이 끝납니다. 55~60% 사이 좁은 구간은 L2에 합쳤습니다.') + '</section>')

# 회화가 담은 구간 낱말
h.append(f'<section><h2>지금 회화가 구간 낱말을 담은 비율</h2><p class="mut">회화 {len(eps)}편 {n0(len(all_lines))}줄({n0(ntok)}토큰)에 한 번이라도 나온 낱말이 그 구간 낱말의 몇 %인지입니다.</p>'
         '<div class="tw" style="margin-top:10px"><table style="min-width:420px"><thead><tr><th>구간</th><th>구간 낱말 수</th><th>회화에 나온 낱말</th><th>담은 비율</th></tr></thead><tbody>')
for i, r in enumerate(table):
    h.append(f'<tr><th><span class="dot {C[i]}"></span>{r["level"]}</th><td>{n0(r["words"])}</td><td>{n0(r["conv_holds_n"])}</td><td>{p1(r["conv_holds"])}%</td></tr>')
h.append('</tbody></table></div></section>')

# 회화 배치
h.append(f'<section><h2>회화 배치 — 지금 {len(eps)}편을 구간에 놓기</h2><p class="mut">편마다 「그 구간까지 익히면 대사 낱말의 몇 %를 아는가」를 재어 90%를 처음 넘는 구간에 놓았습니다. L0에는 회화를 두지 않으므로 가장 낮은 자리는 L1이고, L3까지 익혀도 90%가 안 되는 편은 L3에 넣었습니다. 괄호는 L1까지 / L2까지 익혔을 때 아는 낱말 비율이고, 앞의 L1~L3은 지금 앱의 단계입니다.</p>')
for i in range(2, K):
    es = sorted((e for e in eps if e['place'] == i), key=lambda e: -e['cum'][2])
    if not es:
        h.append(f'<div class="lv"><span class="dot {C[i]}"></span><b>{NAMES[i]}</b> <span class="sm">0편</span></div>')
        continue
    h.append(f'<details class="lv"{" open" if i == 2 else ""}><summary><span class="dot {C[i]}"></span><b>{NAMES[i]}</b><span class="sm">{len(es)}편</span></summary><ul class="tiles ep">')
    for e in es:
        h.append(f'<li><span class="ept">{E(e["title"])}</span><span class="rd">지금 L{e["region"][1:]} · {E(e["island"])} · {p1(e["cum"][2])}% / {p1(e["cum"][3])}%</span></li>')
    h.append('</ul></details>')
h.append('</section>')

# 낱말 목록
h.append('<section><h2>구간별 낱말</h2><p class="mut">순위 · 낱말 · 독음 · 뜻입니다. 독음과 뜻은 앱 단어 목록에 있는 낱말만 채웠습니다. 접사는 대표형과 이름으로 적었습니다.</p>')
filled = 0
for i in range(K):
    lo, hi = table[i]['from'] - 1, table[i]['to']
    h.append(f'<details class="lv"><summary><span class="dot {C[i]}"></span><b>{NAMES[i]}</b><span class="sm">{n0(lo + 1)}~{n0(hi)}위 · {n0(hi - lo)}개</span></summary><ul class="tiles">')
    for k in range(lo, hi):
        w, pos = W[k], P[k]
        m = re.match(r'^(\S+) \((.+)\)$', w) if pos == 'SUFF' else None
        ar = app.get(w)
        word, rd, ko = (m.group(1), '', m.group(2) + ' 접사') if m else (w, ar['reading'] if ar else '', ar['ko'] if ar else POSKO.get(pos, ''))
        filled += bool(ar or m)
        h.append(f'<li><span class="rk">{k + 1}</span><span class="kk">{E(word)}</span>' + (f'<span class="rd">{E(rd)}</span>' if rd else '') + (f'<span class="ko">{E(ko)}</span>' if ko else '') + '</li>')
    h.append('</ul></details>')
h.append(f'<p class="sm" style="margin-top:8px">L3까지 {n0(l3)}개 가운데 독음 · 뜻을 채운 것은 {n0(filled)}개입니다.</p></section>')

# 방법과 한계
h.append(f'''<section><h2>잰 방법과 한계</h2><ul class="note">
<li>낱말 단위: 형태 분석기가 낸 기본형 하나(동사는 사전형 -у)와 굴절 접사(복수 · 소유 · 격 · 부정 · 시제 · 인칭 · 부동사 · 분사 · 동명사) 하나하나. 접사는 모음조화로 꼴이 달라도 대표형 하나로 묶었습니다.</li>
<li>회화도 같은 분석기 · 같은 단위로 쪼개 빈도표 순위와 맞췄습니다. 줄은 한 턴이고, 이름 자리와 구두점 · 숫자는 뺐습니다.</li>
<li>분석기가 틀리는 낱말이 있습니다. 드문 동사의 사전형이 어긋나고(шығу가 шықу로 나오는 식), 짧은 구어 줄에서 품사를 잘못 잡기도 합니다. 빈도표와 회화가 같은 식으로 틀리므로 서로 맞추는 데는 영향이 작지만, 낱말 목록의 꼴은 사전과 다를 수 있습니다.</li>
<li>이름은 분석기가 고유명사로 본 것을 뺐습니다. 번역 대사가 많아 분석기가 놓친 외국 이름이 목록에 조금 남아 있고, 보통 낱말이 이름으로 빠진 것도 있습니다. 사전과 맞춰 없는 말 · 오타를 거르는 일은 하지 못했습니다.</li>
<li>회화 줄은 짧아서(한 줄 평균 {ntok / len(all_lines):.1f}토큰) 「통째로 읽히는 줄」은 낱말 하나에 크게 흔들립니다.</li>
</ul></section>
</main>''')
open(f'{out}/cliff_kk.html', 'w', encoding='utf-8').write('\n'.join(h))
print('끝 순위', [e for _, e in LV])
for r in table:
    print(f"{r['level']:6} {r['from']:>6}~{r['to']:<6} {r['words']:>6}개 {r['share']:5.1f}%p 누적 {r['cum']:5.1f}% 100개당 {r['per100']:.2f} | 아는 낱말 {r['conv_known']:5.1f}% 줄 {r['conv_lines']:5.1f}% 담음 {r['conv_holds']:5.1f}%")
print('배치', {NAMES[i]: sum(e['place'] == i for e in eps) for i in range(2, K)}, '· 표에 없는 낱말', len(unknown), unknown[:40])
