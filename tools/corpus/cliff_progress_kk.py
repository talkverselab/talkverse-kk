#!/usr/bin/env python3
"""「카자흐어 절벽구간과 진행률」 한 페이지(2026-12-02 — 베트남어 페이지와 같은 차례·칸. 본보기 ~/talkverse/_shared/cliff_progress_sample_vi.html).

  ~/.venvs/kk-corpus/bin/python tools/corpus/cliff_progress_kk.py <lang_kk_full.csv> <출력 폴더> <분석기 모델 폴더>

차례: ① 레벨의 뜻과 회화 목표 ② 레벨별 낱말 목표 ③ 구간 표·끊는 법·구간별 특징 ④ 그래프 3개 ⑤ 낱말 목록. 회화별(편마다) 커버율은 넣지 않는다.
카자흐어 확정값(사용자 12-01·12-02): 모집단 = 이름 뺀 빈도 상위 2,000, L3 에서 끝(끝 순위 29·40·224·726·915), 회화 L1 20편×8턴·L2 30편×12턴·L3 도메인별(L2 는 옛 9 + 새 21 = 30편).
낱말 나누기는 빈도표와 같은 분석기·같은 단위(기본형 + 굴절 접사 하나하나). 출력: <출력 폴더>/cliff_kk.html · cliff_progress_kk.json(편 분류 포함).
"""
import csv, datetime, glob, html, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stanza
from cliff_kk import tokens

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src, out, model = sys.argv[1], sys.argv[2], sys.argv[3]
NPOP, PLAN = 2000, {2: (20, 8), 3: (21, 12)}            # 새로 쓸 회화: 구간 번호 → (편 수, 턴 수). L2 는 옛 9 + 새 21 = 30편(사용자 kk 창 12-02 「옛 9 + 새 21 로 맞추자」)
DOMAIN = {'travel': '여행', 'survival': '여행', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'culture': '친구·문화', 'work': '일·공부'}


def ends(f, start, targets):
    base, s, o, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        s += f[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]:
            o.append(i); ti += 1
    return o


full = list(csv.DictReader(open(src, encoding='utf-8')))
ALLTOK, ALLTYPES = sum(int(r['freq']) for r in full), len(full)
PROP = sum(int(r['freq']) for r in full if r['pos'] == 'PROPN') / ALLTOK * 100
rows = [r for r in full if r['pos'] != 'PROPN'][:NPOP]
W = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows]; P = [r['pos'] for r in rows]
TOT = sum(F)
a, b = ends(F, 0, [55, 60]); (l1,) = ends(F, b, [55]); l2, l3 = ends(F, l1, [60, 70])
NAMES = ['L0A', 'L0B', 'L1', 'L2', 'L3']; ENDS = [a, b, l1, l2, l3]; K = 5
C = ['c0', 'c1', 'c2', 'c3', 'c5', 'c4']
rank = {w: i + 1 for i, w in enumerate(W)}
lv_of = lambda r: next((i for i, e in enumerate(ENDS) if r <= e), 5)      # 5 = 학습범위 밖(916~2,000)
band = lambda i: (0 if i == 0 else ENDS[i - 1], ENDS[i])

nlp = stanza.Pipeline('kk', processors='tokenize,pos,lemma', dir=model, verbose=False, download_method=None, tokenize_no_ssplit=True)


def toks(text):
    s = re.sub(r'\s+', ' ', re.sub(r'[^\w\s\-]|[\d_]', ' ', text.replace('{name}', ' '))).strip()
    return [t for snt in nlp(s).sentences for w in snt.words for t, _ in tokens(w)] if s else []


# L0 문장
l0f = f'{R}/app/assets/data/sentences/kk_l0_sentences.json'
l0s = [x for st in json.load(open(l0f, encoding='utf-8'))['sets'] for x in st['sentences']]
l0seen = {t for x in l0s for t in toks(x['kk'])}

# 회화 — 옛 회화는 거의 다 L3. L1·L2 에는 쓸 만한 편만(베트남어 기준: 그 레벨까지 낱말 90% 이상 + 레벨 밖 낱말 4종 이하 + L2 는 그 구간 낱말 3종 이상)
eps = []
for f in sorted(glob.glob(f'{R}/app/assets/data/dialogues/R*/*/*.json')):
    e = json.load(open(f, encoding='utf-8'))
    tk = [t for turn in e['turns'] for t in toks(turn['tl'])]
    lv = [lv_of(rank[t]) if t in rank else 9 for t in tk]
    cum = [sum(x <= i for x in lv) / len(lv) * 100 for i in range(K)]
    out_types = lambda i: len({t for t, x in zip(tk, lv) if x > i})
    in_types = lambda i: len({t for t, x in zip(tk, lv) if x == i})
    place = 2 if cum[2] >= 90 and out_types(2) <= 4 else 3 if cum[3] >= 90 and out_types(3) <= 4 and in_types(3) >= 3 else 4
    eps.append({'id': e['id'], 'title': e.get('title', ''), 'old': 'L' + e['region'][1:], 'island': e['island'], 'domain': DOMAIN.get(e['island'], '생활'),
                'turns': len(e['turns']), 'place': NAMES[place], 'cum': [round(c, 1) for c in cum], 'types': sorted(set(tk))})
conv_all = [t for e in eps for t in e['types']]
ntok = None
kept = {i: [e for e in eps if e['place'] == NAMES[i]] for i in (2, 3, 4)}
seen_upto = {1: set(l0seen)}
for i in (2, 3, 4):
    seen_upto[i] = seen_upto[i - 1] | {t for e in kept[i] for t in e['types']}
seen_any = l0seen | set(conv_all)
# 회화 전체에서 아는 낱말(누적) — 토큰 기준
alltk = []
for f in sorted(glob.glob(f'{R}/app/assets/data/dialogues/R*/*/*.json')):
    for turn in json.load(open(f, encoding='utf-8'))['turns']:
        alltk += [lv_of(rank[t]) if t in rank else 9 for t in toks(turn['tl'])]
known = [sum(x <= i for x in alltk) / len(alltk) * 100 for i in range(K)]

table, prev = [], 0
for i, (name, end) in enumerate(zip(NAMES, ENDS)):
    share = sum(F[prev:end]) / TOT * 100
    table.append({'level': name, 'from': prev + 1, 'to': end, 'words': end - prev, 'share': share, 'cum': sum(F[:end]) / TOT * 100,
                  'per100': share / (end - prev) * 100, 'known': known[i]})
    prev = end
doms = {}
for e in kept[4]:
    doms[e['domain']] = doms.get(e['domain'], 0) + 1
json.dump({'ends': ENDS, 'levels': table, 'place': {NAMES[i]: len(kept[i]) for i in (2, 3, 4)}, 'l3_domains': doms,
           'episodes': [{k: v for k, v in e.items() if k != 'types'} for e in eps]},
          open(f'{out}/cliff_progress_kk.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

# ── 페이지 ──
app = {r['word']: r for r in csv.DictReader(open(f'{R}/app/assets/data/freq/kk_words.csv', encoding='utf-8'))}
audio = json.load(open(f'{R}/data/tts/audio_kk.json', encoding='utf-8')) if os.path.exists(f'{R}/data/tts/audio_kk.json') else {}
l0_audio = sum(1 for k in audio if k.startswith('l0_'))
conv_audio = sum(1 for e in eps if e['id'] in audio)
E = html.escape
n0 = lambda v: f'{v:,}'
p1 = lambda v: f'{v:.1f}'
dot = lambda i: f'<span class="dot {C[i]}"></span>'


def meter(i, num, den):
    pct = round(num * 100 / den) if den else 0
    return f'<div class="mt"><span class="{C[i]}" style="width:{min(pct, 100)}%"></span></div><span class="mv">{n0(num)}/{n0(den)} · {pct}%</span>'


def graph(title, start, cuts, tail_name):
    """start 뒤 낱말만 100% 로 놓은 누적 곡선(가로 = 모집단 끝 2,000위까지). cuts = [(구간 번호, 끝 순위)]."""
    base = sum(F[start:]); X0, X1, Y0, Y1 = 44, 706, 266, 16
    n = len(F) - start
    cum, s = [], 0
    for i in range(start, len(F)):
        s += F[i]; cum.append(s / base * 100)
    x = lambda k: X0 + (X1 - X0) * k / n
    y = lambda v: Y0 - (Y0 - Y1) * v / 100
    step = max(1, n // 330)
    o = [f'<div class="fig"><svg viewBox="0 0 720 300" role="img" aria-label="{E(title)}">']
    for v in range(0, 101, 20):
        o.append(f'<line x1="{X0}" x2="{X1}" y1="{y(v):.1f}" y2="{y(v):.1f}" class="g"/><text x="38" y="{y(v) + 4:.1f}" class="ax" text-anchor="end">{v}%</text>')
    bounds = [start] + [e for _, e in cuts] + [len(F)]
    cols = [C[i] for i, _ in cuts] + ['c4']
    for (lo, hi), col in zip(zip(bounds, bounds[1:]), cols):
        ks = sorted(set(list(range(lo - start, hi - start, step)) + [hi - start]))
        pts = [f'{x(k):.1f},{y(cum[k - 1] if k else 0):.1f}' for k in ks]
        o.append(f'<polygon points="{x(lo - start):.1f},{Y0} {" ".join(pts)} {x(hi - start):.1f},{Y0}" fill="var(--{col})" opacity=".8"/>')
    for j, (i, e) in enumerate(cuts):
        k = e - start
        o.append(f'<line x1="{x(k):.1f}" x2="{x(k):.1f}" y1="{y(cum[k - 1]) - 22:.1f}" y2="{Y0}" class="cut"/>'
                 f'<text x="{x(k) + 4:.1f}" y="{y(cum[k - 1]) - 26 + (14 if j % 2 else 0):.1f}" class="ax">{n0(e)}위 · {cum[k - 1]:.0f}%</text>')
    for t in [start + 1, 500, 1000, 1500, 2000]:
        if t > start:
            o.append(f'<text x="{x(t - start):.1f}" y="284" class="ax" text-anchor="{"start" if t == start + 1 else "end" if t == len(F) else "middle"}">{n0(t)}위</text>')
    o.append('</svg><div class="leg">' + ''.join(f'<span>{dot(i)}{NAMES[i]}</span>' for i, _ in cuts) + f'<span>{dot(5)}{tail_name}</span></div></div>')
    return ''.join(o)


h = []
h.append(f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>카자흐어 절벽구간과 진행률</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
<style>
/* 배치(베트남어 페이지와 같음): 레벨의 뜻과 회화 목표 표, 레벨별 낱말 목표 표, 절벽구간 표·특징, 그래프 세 개, 접어 둔 구간별 낱말 타일 */
:root{{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;
--c0:#d9363e;--c1:#e07a1c;--c2:#b58a00;--c3:#1f8a6b;--c4:#7d8a94;--c5:#2f6fb5;--c6:#7a55b8;--rest:#cfd6d3;
--kr:"Noto Sans KR",system-ui,sans-serif;--vi:"Noto Sans","Noto Sans KR",system-ui,sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;--rest:#3a4541;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;--rest:#3a4541;color-scheme:dark}}
body{{background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.65;padding-block:28px 56px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}}
main{{max-width:920px;margin:0 auto;display:flex;flex-direction:column;gap:28px}}
h1{{font-size:28px;font-weight:900;margin:0;text-wrap:balance}}
h2{{font-size:18px;font-weight:700;margin:0 0 10px}}
p{{margin:0;max-width:62ch}} .mut{{color:var(--mut)}}
.c0{{background:var(--c0)}}.c1{{background:var(--c1)}}.c2{{background:var(--c2)}}.c3{{background:var(--c3)}}.c4{{background:var(--c4)}}.c5{{background:var(--c5)}}.c6{{background:var(--c6)}}.rest{{background:var(--rest)}}
.bars{{display:grid;grid-template-columns:auto 1fr;gap:10px 12px;align-items:center}}
.bars .lab{{font-size:13px;color:var(--mut);white-space:nowrap}}
.bar{{display:flex;height:34px;border-radius:6px;overflow:hidden;gap:2px;min-width:0}}
.bar span{{display:flex;align-items:center;justify-content:center;min-width:3px;overflow:hidden}}
.bar b{{color:#fff;font-size:12px;font-weight:700}}
.dot{{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:7px}}
.tw{{overflow-x:auto}}
table{{border-collapse:collapse;width:100%;min-width:640px;font-variant-numeric:tabular-nums}}
th,td{{padding:8px 10px;border-bottom:1px solid var(--line);text-align:right;white-space:nowrap}}
thead th{{font-size:12px;color:var(--mut);font-weight:500;vertical-align:bottom;white-space:normal}}
tbody th,th:first-child{{text-align:left}} tbody th{{font-weight:700}}
.grp{{border-left:1px solid var(--line)}}
.lv{{border-top:1px solid var(--line);padding:10px 0}}
summary{{cursor:pointer;display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;font-size:16px}}
summary:focus-visible{{outline:2px solid var(--c3);outline-offset:3px}}
.sm{{font-size:13px;color:var(--mut)}}
.tiles{{list-style:none;margin:12px 0 4px;padding:0;display:grid;grid-template-columns:repeat(auto-fill,minmax(112px,1fr));gap:8px}}
.tiles li{{background:var(--card);border:1px solid var(--line);border-radius:6px;padding:7px 8px;display:flex;flex-direction:column;min-width:0}}
.rk{{font-size:10px;color:var(--mut);font-variant-numeric:tabular-nums}}
.vi{{font-family:var(--vi);font-weight:600;font-size:16px;line-height:1.3;overflow-wrap:anywhere}}
.rd{{font-size:12px;color:var(--mut)}} .ko{{font-size:12px;overflow-wrap:anywhere}}
a{{color:var(--c5)}}
svg{{width:100%;height:auto;display:block}}.g{{stroke:var(--line);stroke-width:1}}.cut{{stroke:var(--fg);stroke-width:1;stroke-dasharray:3 3}}.ax{{fill:var(--mut);font-size:11px;font-family:var(--kr)}}.leg{{display:flex;flex-wrap:wrap;gap:4px 14px;font-size:13px;margin:8px 0 0}}.fig{{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:12px}}.tiles li.x{{opacity:.55;border-style:dashed}}
.mt{{display:inline-block;width:70px;height:8px;border-radius:4px;background:var(--line);overflow:hidden;vertical-align:middle;margin-right:6px}}.mt span{{display:block;height:100%}}.mv{{font-size:12px;color:var(--mut)}}td.m{{white-space:nowrap;text-align:left}}
.sub{{display:block;font-size:11px;color:var(--mut);font-weight:400}}td.tx{{text-align:left;white-space:normal;min-width:120px}}
</style></head><body>
<main>
<header><h1>카자흐어 절벽구간과 진행률</h1>
<p class="mut">{datetime.datetime.now().strftime("%Y년 %-m월 %-d일 %H:%M")} 기준입니다. 확정한 절벽구간(L0 1~{b}위 · L1 ~{l1} · L2 ~{l2} · L3 ~{l3}위, 소수언어라 L3까지)으로 회화와 낱말이 어디까지 됐는지 정리했고, 아래쪽에 구간을 끊은 방법과 그래프, 낱말 목록을 붙였습니다. 낱말은 기본형 하나와 굴절 접사 하나하나를 각각 한 개로 셉니다. 회화는 {len(eps)}편입니다.</p></header>''')

# ① 레벨의 뜻과 회화 목표
mean = [('L0', 0, '화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장'), ('L1', 2, '챗으로 갈 수 있는 교두보', '짧은 채팅(8턴)'),
        ('L2', 3, '친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(12턴)'), ('L3', 4, '일상 회화 가능', '장면 회화 — 턴 수 제한 없이 도메인별')]
h.append('<section><h2>레벨의 뜻과 회화 목표</h2><div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">음성</th></tr></thead><tbody>')
for name, ci, m, form in mean:
    if name == 'L0':
        now, goal, au = f'문장 {len(l0s)}개', '—', (f'끝(남·여 판, {l0_audio}묶음)' if l0_audio * 20 >= len(l0s) else f'만드는 중({l0_audio}/{len(l0s) // 20}묶음)')
    else:
        n = len(kept[ci]); cnt_a = sum(1 for e in kept[ci] if e['id'] in audio)
        now = f'{n}편<span class="sub">옛 {n} · 새 0</span>'
        goal = meter(ci, 0, PLAN[ci][0]) if ci in PLAN else '—'
        au = f'{cnt_a}편(남·여 판)' if n else '—'
    h.append(f'<tr><th>{dot(ci)}{name}</th><td class="tx">{m}</td><td class="tx">{form}</td><td>{now}</td><td class="m">{goal}</td><td class="tx">{au}</td></tr>')
h.append('</tbody></table></div>')
h.append(f'<p class="mut" style="margin-top:10px">옛 회화 {len(eps)}편은 장면을 먼저 정하고 쓴 것이라 거의 다 L3로 옮기고, L1 · L2에는 쓸 만한 편만 남깁니다. 남길 기준은 그 레벨까지의 낱말을 90% 이상 알고, 레벨 밖 낱말이 4종류 이하이며, L2는 L2 구간 낱말을 3종류 이상 쓰는 편입니다. 이 기준으로 L1에 {len(kept[2])}편, L2에 {len(kept[3])}편이 남고 {len(kept[4])}편이 L3로 갑니다. L1 20편(8턴)은 절벽구간 낱말에 맞춰 새로 쓰고, L2는 남긴 옛 {len(kept[3])}편에 새 {PLAN[3][0]}편(12턴)을 더해 {len(kept[3]) + PLAN[3][0]}편으로 맞춥니다. 누가 쓸지는 아직 정해지지 않아 시작하지 않았습니다.</p>')
h.append('<div class="tw" style="margin-top:12px"><table style="min-width:420px"><thead><tr><th>L3 도메인(임시)</th>' + ''.join(f'<th>{d}</th>' for d in ('여행', '생활', '연애', '친구·문화', '일·공부')) + '<th>합</th></tr></thead><tbody><tr><th>옛 회화 편 수</th>'
         + ''.join(f'<td>{doms.get(d, 0)}</td>' for d in ('여행', '생활', '연애', '친구·문화', '일·공부')) + f'<td>{len(kept[4])}</td></tr></tbody></table></div>')
h.append('<p class="sm" style="margin-top:6px">도메인 묶음의 이름과 개수는 아직 정해지지 않아 다른 언어의 다섯 주제를 임시로 썼습니다. 지금 앱의 묶음(생존 · 여행 → 여행, 친구 · 문화 → 친구·문화)을 그대로 옮긴 것입니다.</p></section>')

# 리뷰 진행률(사용자 12-02 kk 창 「진행률 아티팩트에 리뷰진행률도 올려 아티팩트 링크도 달아주고」)
REVIEW_URL = 'https://claude.ai/artifact/M1zFWoUq9aERFQav5kgLL8'
rs = json.load(open(f'{R}/data/review/page/status.json')) if os.path.exists(f'{R}/data/review/page/status.json') else {}
written = {i: len(glob.glob(f'{R}/data/newconv/parsed/l{i - 1}_*.json')) for i in (2, 3)}
h.append(f'<section><h2>새 회화 리뷰 진행</h2><p class="mut">리뷰 페이지: <a href="{REVIEW_URL}">카자흐어 리뷰</a> — 고칠 곳에 메모를 남기는 곳입니다. 메모가 없으면 이상 없음으로 봅니다.</p>'
         '<div class="tw" style="margin-top:10px"><table><thead><tr><th>대상</th><th>목표</th><th style="text-align:left">쓴 편 수 / 목표</th><th>리뷰 마친 편 수</th><th>앱에 넣은 편 수</th></tr></thead><tbody>'
         f'<tr><th>{dot(0)}L0 자주 쓰는 문장</th><td>{len(l0s)}문장</td><td class="m">{meter(0, rs.get("l0_seen", 0), len(l0s))}<span class="sub">검수 받음 · 고침 제안 {rs.get("l0_flag", 0)}건</span></td><td>검수 중</td><td>{len(l0s)}문장</td></tr>'
         + ''.join(f'<tr><th>{dot(i)}{NAMES[i]} 새 회화</th><td>{PLAN[i][0]}편</td><td class="m">{meter(i, written[i], PLAN[i][0])}<span class="sub">Gemini가 쓴 편</span></td><td>{rs.get("conv_done", 0) if i == 2 else 0}편</td><td>0편</td></tr>' for i in (2, 3))
         + '</tbody></table></div><p class="sm" style="margin-top:6px">L0 검수 제안은 리뷰 페이지에 「지금 → 제안」으로 모아 두었고, 아직 앱에는 반영하지 않았습니다. 새 회화는 Gemini가 한 편씩 쓰는 대로 올립니다.</p></section>')

# ② 레벨별 낱말 목표
h.append('<section><h2>레벨별 낱말 목표</h2><div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>')
for name, ci, lo, hi, upto in [('L0', 0, 0, b, 1), ('L1', 2, b, l1, 2), ('L2', 3, l1, l2, 3), ('L3', 4, l2, l3, 4)]:
    words = W[lo:hi]; n = len(words); goal = round(n * 0.95)
    met = sum(w in seen_upto[upto] for w in words); anyw = sum(w in seen_any for w in words)
    if name == 'L0':
        now = plan = f'문장 {len(l0s)}개'
    else:
        k = len(kept[ci]); now = f'{k}편'
        plan = f'{k + PLAN[ci][0]}편<span class="sub">옛 {k} + 새 {PLAN[ci][0]}</span>' if ci in PLAN else f'{k}편<span class="sub">옛 회화 그대로</span>'
    h.append(f'<tr><th>{dot(ci)}{name}</th><td>{now}</td><td>{plan}</td><td>{n0(n)}</td><td>0</td><td>{n0(goal)}</td><td class="m">{meter(ci, met, goal)}</td><td>{n0(max(0, goal - met))}</td><td class="m">{meter(ci, anyw, n)}</td></tr>')
h.append('</tbody></table></div>')
h.append('<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 가운데 실제로 한 번이라도 본 낱말 수입니다. L1 · L2는 새 회화를 아직 쓰지 않아 지금은 L0 문장과 남긴 옛 회화에서 만나는 낱말만 셉니다. 목표 칸은 다른 언어와 같이 학습 낱말의 95%로 적었지만, 소수언어에도 95%를 둘지는 아직 정해지지 않았습니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 문장 · 회화에든 나오는 낱말 수입니다. 가르치지 않을 낱말(제외)은 아직 고르지 않았습니다.</p></section>')

# ③ 절벽구간
h.append('<h1 style="margin-top:14px">절벽구간</h1><section><h2>구간 — L0 · L1 · L2 · L3</h2>')
rest = sum(F[l3:]) / TOT * 100
h.append('<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">' + ''.join(f'<span class="{C[i]}" style="flex:{r["words"]}" title="{r["level"]}"></span>' for i, r in enumerate(table))
         + '</div><span class="lab">덮는 몫</span><div class="bar">' + ''.join(f'<span class="{C[i]}" style="flex:{r["share"]:.1f}" title="{r["level"]}"><b>{r["level"] if r["share"] >= 5 else ""}</b></span>' for i, r in enumerate(table))
         + f'<span class="rest" style="flex:{rest:.1f}"></span></div></div>')
h.append(f'<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 {len(eps)}편에서 아는 낱말(누적)</th></tr></thead><tbody>')
for i, r in enumerate(table):
    h.append(f'<tr><th>{dot(i)}{r["level"]}</th><td>{n0(r["from"])}~{n0(r["to"])}위</td><td>{n0(r["words"])}</td><td>{p1(r["share"])}%p</td><td>{p1(r["cum"])}%</td><td>{p1(r["per100"])}</td><td class="grp">{p1(r["known"])}%</td></tr>')
h.append('</tbody></table></div>')
suff = lambda lo, hi: sum(p == 'SUFF' for p in P[lo:hi])
ex = lambda lo, hi, k=8: ' · '.join(E(re.sub(r' \(.*\)$', '', w)) for w in [w for w, p in zip(W[lo:hi], P[lo:hi])][:k])
pick = lambda ws: ' · '.join(w for w in ws if w in rank)
feat = [
    ('말의 뼈대', f'격 · 소유 · 시제 · 인칭을 나타내는 접사와 대명사. {a}개 가운데 {suff(0, a)}개가 접사입니다. 낱말 하나가 {n0(F[0])}~{n0(F[a - 1])}번 나옵니다.', '-ы · -ны · -ды · -мын · -ға · ' + pick(['мен', 'ол', 'бұл', 'сен', 'не'])),
    ('뼈대 마무리', '있다 · 없다, 대답, 「하지만」, 오다 · 되다 같은 가장 흔한 말. 여기까지가 「자주 쓰는 문장」으로 배우는 범위입니다.', pick(['біз', 'жоқ', 'иә', 'бірақ', 'бар', 'келу', 'болу', 'жақсы'])),
    ('기본 동사 · 형용사', f'말하다 · 알다 · 보다 · 가다 같은 기본 동사와 사람 · 때 · 곳을 가리키는 낱말. 접사는 {suff(b, l1)}개뿐입니다. {n0(F[b])}~{n0(F[l1 - 1])}번.', pick(['айту', 'білу', 'керек', 'көру', 'кету', 'адам', 'қазір', 'уақыт'])),
    ('생활 낱말', f'학교 · 도움 · 놀이 · 먹다처럼 생활 장면에서 쓰는 명사와 동사. 명사가 가장 많습니다. {n0(F[l1])}~{n0(F[l2 - 1])}번.', pick(['мектеп', 'көмек', 'жеу', 'үлкен', 'іздеу', 'ұмыту', 'түн', 'қиын'])),
    ('장면 낱말', f'장면마다 다른 물건 · 자연 · 감정 낱말. {n0(F[l2])}~{n0(F[l3 - 1])}번이라 한 편에 한두 번만 나옵니다.', pick(['терезе', 'орман', 'кілт', 'сабақ', 'балық', 'ауыр', 'күлу', 'қызықты'])),
]
h.append('<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>')
for i, (kind, what, sample) in enumerate(feat):
    h.append(f'<tr><th>{dot(i)}{NAMES[i]}</th><td class="tx"><b>{kind}</b></td><td class="tx">{what}</td><td class="tx" lang="kk">{E(sample)}</td></tr>')
h.append('</tbody></table></div>')
h.append(f'<p class="mut" style="margin-top:10px">L0는 L0A와 L0B 둘로 나뉩니다. 학습 범위는 1~{n0(l3)}위이고, 그 뒤는 학습범위 밖입니다.</p>')
h.append(f'<p class="mut" style="margin-top:6px">끊는 법: 이름({PROP:.1f}%)을 빼고 자주 쓰는 순서로 앞 {n0(NPOP)}개만 모집단으로 삼아 그 합을 100%로 놓았습니다(전체 대사의 {TOT / ALLTOK * 100:.1f}%). L0A · L0B는 그 55 · 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3는 L0 · L1을 뺀 나머지의 60 · 70%. 소수언어라 L3에서 끝납니다. 표의 몫과 누적은 모집단 합 기준입니다.</p>')
h.append('<p class="mut" style="margin-top:6px">회화도 빈도표와 같은 분석기 · 같은 단위로 쪼개 맞췄습니다. 분석기가 드문 동사의 사전형을 틀리게 내는 일이 있어(шығу가 шықу로 나오는 식) 낱말 목록의 꼴이 사전과 다를 수 있습니다.</p></section>')

# ④ 그래프
h.append(f'<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2>{graph("L0 포함 누적", 0, [(0, a), (1, b)], "그 뒤")}<p class="mut" style="margin-top:8px">세로는 모집단에서 차지하는 누적 몫입니다. 낱말 {b}개가 60%를 덮습니다.</p></section>')
h.append(f'<section><h2>그래프 2 — L0 제외, {b + 1}위부터 남은 낱말로</h2>{graph("L0 제외 누적", b, [(2, l1)], "그 뒤")}<p class="mut" style="margin-top:8px">L0가 덮는 {table[1]["cum"]:.0f}%를 빼고 남은 {100 - table[1]["cum"]:.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {n0(l1)}위가 L1의 끝입니다.</p></section>')
h.append(f'<section><h2>그래프 3 — L0 · L1 제외, {l1 + 1}위부터 남은 낱말로</h2>{graph("L0·L1 제외 누적", l1, [(3, l2), (4, l3)], "학습범위 밖")}<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {table[2]["cum"]:.0f}%를 빼고 남은 {100 - table[2]["cum"]:.0f}%를 100%로 놓았습니다. 60%와 70%에서 끊어 L2 · L3가 됩니다.</p></section>')

# ⑤ 낱말 목록
h.append(f'<section><h2>낱말 목록 — {n0(l3)}위가 기준</h2><p class="mut">{n0(l3 + 1)}위부터는 「학습범위 밖」으로 두었습니다. 가르치지 않을 낱말은 아직 고르지 않아 「제외」 표시가 없습니다. 분석기가 놓친 사람 이름과 잘못 붙은 조각이 남아 있습니다. 독음과 뜻은 앱 단어 목록에 있는 낱말만 채웠고, 접사는 대표형과 이름으로 적었습니다.</p><div style="margin-top:14px">')


def tile(k, x=False):
    w, pos = W[k], P[k]
    m = re.match(r'^(\S+) \((.+)\)$', w) if pos == 'SUFF' else None
    ar = app.get(w)
    word, rd, ko = (m.group(1), '', m.group(2) + ' 접사') if m else (w, ar['reading'] if ar else '', ar['ko'] if ar else '')
    return f'<li{" class=\"x\"" if x else ""}><span class="rk">{k + 1}</span><span class="vi" lang="kk">{E(word)}</span><span class="rd">{E(rd)}</span><span class="ko">{E(ko)}</span></li>'


for i in range(K):
    lo, hi = band(i)
    h.append(f'<details class="lv"><summary>{dot(i)}<b>{NAMES[i]}</b><span class="sm">{n0(lo + 1)}~{n0(hi)}위 · 학습 {n0(hi - lo)}개</span></summary><ul class="tiles">' + ''.join(tile(k) for k in range(lo, hi)) + '</ul></details>')
h.append(f'<details class="lv"><summary>{dot(5)}<b>학습범위 밖</b><span class="sm">{n0(l3 + 1)}위~ · {n0(len(F) - l3)}개 · 지우지 않고 둠(앞 400개만 보임)</span></summary><ul class="tiles">' + ''.join(tile(k, True) for k in range(l3, min(len(F), l3 + 400))) + '</ul></details>')
h.append('</div></section></main></body></html>')
os.makedirs(f'{out}/progress', exist_ok=True)
open(f'{out}/progress/index.html', 'w', encoding='utf-8').write('\n'.join(h))
print('끝 순위', ENDS, '· 남긴 편', {NAMES[i]: len(kept[i]) for i in (2, 3, 4)}, '· L3 도메인', doms)
for name, lo, hi, upto in [('L0', 0, b, 1), ('L1', b, l1, 2), ('L2', l1, l2, 3), ('L3', l2, l3, 4)]:
    print(name, hi - lo, '만남', sum(w in seen_upto[upto] for w in W[lo:hi]), '어디든', sum(w in seen_any for w in W[lo:hi]))
print('아는 낱말(누적)', [round(k, 1) for k in known], '· L0 음성 묶음', l0_audio)
