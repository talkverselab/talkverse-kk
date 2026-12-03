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
NAMES = ['L0', 'L0', 'L1', 'L2', 'L3']       # 12-03 L0A·L0B 를 L0 하나로(끝 순위 a 는 계산에만 남음)
BANDS = [(1, 'L0', 0, None), (2, 'L1', None, None), (3, 'L2', None, None), (4, 'L3', None, None)]; ENDS = [a, b, l1, l2, l3]; K = 5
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

# 회화 — 12-03 옛 회화 60편은 앱에서 내렸고, 새 회화(Claude 밑글 → 젬마 → Claude 검토 → Gemini 검수)가 저장소 data/newconv/final 에만 있다
eps, SRC, FIXN, alltk = [], {'g': 0, 'gc': 0, 'd': 0}, 0, []
for f in sorted(glob.glob(f'{R}/data/newconv/final/l[12]_*.json')):
    e = json.load(open(f, encoding='utf-8'))
    tk = [t for turn in e['turns'] for t in toks(turn['kk'])]
    lv = [lv_of(rank[t]) if t in rank else 9 for t in tk]
    alltk += lv
    for turn in e['turns']:
        SRC[turn.get('src', 'd')] = SRC.get(turn.get('src', 'd'), 0) + 1; FIXN += 'fix' in turn
    place = 2 if e['id'].startswith('l1_') else 3
    eps.append({'id': e['id'], 'title': e.get('title', ''), 'turns': len(e['turns']), 'place': NAMES[place], 'domain': '',
                'cum': [round(sum(x <= i for x in lv) / len(lv) * 100, 1) for i in range(K)], 'types': sorted(set(tk))})
conv_all = [t for e in eps for t in e['types']]
ntok = None
kept = {i: [e for e in eps if e['place'] == NAMES[i]] for i in (2, 3)}; kept[4] = []
seen_upto = {1: set(l0seen)}
for i in (2, 3, 4):
    seen_upto[i] = seen_upto[i - 1] | {t for e in kept[i] for t in e['types']}
seen_any = l0seen | set(conv_all)
# 회화 전체에서 아는 낱말(누적) — 토큰 기준
known = [sum(x <= i for x in alltk) / len(alltk) * 100 for i in range(K)]

table, prev = [], 0
for i, end in [(1, b), (2, l1), (3, l2), (4, l3)]:
    share = sum(F[prev:end]) / TOT * 100
    table.append({'level': NAMES[i], 'ci': 0 if i == 1 else i, 'from': prev + 1, 'to': end, 'words': end - prev, 'share': share, 'cum': sum(F[:end]) / TOT * 100,
                  'per100': share / (end - prev) * 100, 'known': known[i]})
    prev = end
doms = {}
for e in kept[4]:
    doms[e['domain']] = doms.get(e['domain'], 0) + 1
json.dump({'ends': ENDS, 'levels': table, 'place': {NAMES[i]: len(kept[i]) for i in (2, 3, 4)}, 'src': SRC, 'gemini_fix': FIXN,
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


# 맨 위 두 줄(uk 공지 53757f4b) — 회화·빌드. 빌드는 ~/talkverse/BUILD_DONE.tsv 의 kk 마지막 줄
_n = len(glob.glob(f'{R}/app/assets/data/dialogues/R*/*/*.json')); _m = sum(v[0] for v in PLAN.values())
TOP_CONV = f'다 씀 {_n}편' if _n >= _m else f'쓰는 중 {_n}/{_m}'
_b = [l.split('\t') for l in open(os.path.expanduser('~/talkverse/BUILD_DONE.tsv'), encoding='utf-8').read().splitlines() if l.startswith('kk\t')] if os.path.exists(os.path.expanduser('~/talkverse/BUILD_DONE.tsv')) else []
TOP_BUILD = f'{_b[-1][1]} 끝 (<a href="{_b[-1][3]}">{_b[-1][3]}</a>)' if _b else '아직'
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
<p style="margin:6px 0 2px;font-weight:700">회화: {TOP_CONV}</p>
<p style="margin:2px 0 8px;font-weight:700">빌드: {TOP_BUILD}</p>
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
        now = f'{n}편<span class="sub">앱에 넣은 것</span>'
        goal = meter(ci, n, PLAN[ci][0]) if ci in PLAN else '아직 계획 없음'
        au = (f'{cnt_a}/{n}편' if cnt_a else '아직 안 만듦') if n else '—'
    h.append(f'<tr><th>{dot(ci)}{name}</th><td class="tx">{m}</td><td class="tx">{form}</td><td>{now}</td><td class="m">{goal}</td><td class="tx">{au}</td></tr>')
h.append('</tbody></table></div>')
h.append(f'<p class="mut" style="margin-top:10px">옛 회화 60편은 12월 3일 앱에서 내렸습니다. 새 회화는 절벽구간 낱말을 옆에 두고 밑글을 쓰고, 바꿔쓰기 모델이 줄마다 두 가지로 바꿔 쓰고, 그중에서 골라 고친 뒤 검수 모델이 한 편씩 검수했습니다. L1 {len(kept[2])}편(8턴) · L2 {len(kept[3])}편(12턴)을 12월 3일 앱 자료와 서버 원고에 넣었습니다(빌드는 아직). L3는 아직 계획이 없습니다.</p></section>')

# 리뷰 진행률(사용자 12-02 kk 창 「진행률 아티팩트에 리뷰진행률도 올려 아티팩트 링크도 달아주고」)
REVIEW_URL = 'https://claude.ai/artifact/M1zFWoUq9aERFQav5kgLL8'
rs = json.load(open(f'{R}/data/review/page/status.json')) if os.path.exists(f'{R}/data/review/page/status.json') else {}
NLINE = sum(SRC.values())
h.append(f'<section><h2>새 회화 만들기 진행</h2><p class="mut">밑글 → 바꿔 쓰기(바꿔쓰기 모델, 줄마다 2가지) → 고르고 고치기 → 검수(검수 모델, 한 편씩). 리뷰 페이지: <a href="{REVIEW_URL}">카자흐어 리뷰</a>(새 회화는 아직 올리지 않았습니다).</p>'
         '<div class="tw" style="margin-top:10px"><table><thead><tr><th>대상</th><th>목표</th><th style="text-align:left">검수까지 끝난 편 수 / 목표</th><th>줄 수</th><th>앱에 넣은 편 수</th></tr></thead><tbody>'
         + ''.join(f'<tr><th>{dot(i)}{NAMES[i]} 새 회화</th><td>{PLAN[i][0]}편</td><td class="m">{meter(i, len(kept[i]), PLAN[i][0])}</td><td>{sum(e["turns"] for e in kept[i])}</td><td>{len(glob.glob(f"{R}/app/assets/data/dialogues/R{i - 1}/*/*.json"))}편</td></tr>' for i in (2, 3))
         + f'</tbody></table></div><div class="tw" style="margin-top:12px"><table style="min-width:420px"><thead><tr><th>줄의 출처({NLINE}줄)</th><th>바꿔쓰기 모델 그대로</th><th>바꿔 쓴 것을 고침</th><th>밑글 그대로</th><th class="grp">검수 모델이 고친 줄</th></tr></thead><tbody>'
         f'<tr><th>줄 수</th><td>{SRC.get("g", 0)}</td><td>{SRC.get("gc", 0)}</td><td>{SRC.get("d", 0)}</td><td class="grp">{FIXN}</td></tr></tbody></table></div>'
         f'<p class="sm" style="margin-top:6px">L0 자주 쓰는 문장 {len(l0s)}개는 앱에 있습니다(검수 모델의 제안 {rs.get("l0_flag", 0)}건은 아직 반영하지 않음).</p></section>')

# 구간별 커버률 — 새 회화와 L0 문장에 그 구간 낱말이 한 번이라도 나오는가(기본형·접사 단위)
conv_seen = set(conv_all)
h.append('<section><h2>구간별 커버률</h2><div class="tw"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th style="text-align:left">L0 문장에 나오는 낱말</th><th style="text-align:left">새 회화에 나오는 낱말</th><th style="text-align:left">둘을 합쳐</th></tr></thead><tbody>')
for r in table:
    ws = W[r['from'] - 1:r['to']]; n = len(ws)
    h.append(f'<tr><th>{dot(r["ci"])}{r["level"]}</th><td>{n0(r["from"])}~{n0(r["to"])}위</td><td>{n0(n)}</td><td class="m">{meter(r["ci"], sum(w in l0seen for w in ws), n)}</td><td class="m">{meter(r["ci"], sum(w in conv_seen for w in ws), n)}</td><td class="m">{meter(r["ci"], sum(w in seen_any for w in ws), n)}</td></tr>')
h.append(f'</tbody></table></div><p class="mut" style="margin-top:10px">새 회화 {len(eps)}편({NLINE}줄) 기준입니다. 낮은 구간부터 채웠고, 자연스러움이 먼저라 구간 밖 낱말도 씁니다. L2 · L3 구간은 낱말이 많아 41편으로는 다 덮이지 않습니다.</p></section>')

# 앱 상태 — 무료 범위·화면 언어·음성·낱말 그림·빌드·정할 것(uk 공지 12-03 「진행률 아티팩트 모두 업데이트」)
cat = json.load(open(f'{R}/app/tool/usage_catalog.json', encoding='utf-8'))['pages']
nfree = sum(1 for p in cat if p.get('tier') == 'free')
uisrc = json.load(open(f'{R}/app/data/i18n/ui_src.json', encoding='utf-8'))
uipack = json.load(open(f'{R}/app/assets/data/i18n/en.json', encoding='utf-8'))
ctr = sum(len(json.load(open(p, encoding='utf-8'))) for p in glob.glob(f'{R}/app/data/i18n/content_tr/en/*.json'))
nlang = len(glob.glob(f'{R}/app/assets/data/i18n/*.json'))
pict = sum(1 for r in app.values() if r.get('picturable') == 'Y')
NAUD = sum(1 for e in kept[2] + kept[3] if e['id'] in audio)
state = [
    ('무료 범위', f'L0 문장 10일 치 전부와 언어감각 과정 20급 가운데 앞 10급이 무료입니다. 새 회화는 L1 20편 가운데 앞 10편 · L2 21편 가운데 앞 5편이 무료이고, 나머지는 목록에 자물쇠로 보입니다(12월 3일).'),
    ('화면 목록', f'{len(cat)}개(무료 {nfree} · 유료 {len(cat) - nfree}) — L0 10 · 언어감각 20 · 회화 {len(cat) - 30}'),
    ('화면 언어 — 문구', f'한국어 + {nlang}개 언어. 화면 문구 {len(uisrc["s"])}문장 가운데 {len(uipack["s"])}문장 번역(나머지는 화면에 안 나오는 기록용 문구). 처음 켤 때 고르고 프로필에서 바꿉니다. 원어민 검수는 하지 않았습니다.'),
    ('화면 언어 — 뜻풀이', f'영어만 끝({n0(ctr)}항목: L0 문장 · 언어감각 과정 · 주제 단어 · 빈도 단어 뜻). 다른 {nlang - 1}개 언어는 아직입니다. 새 회화 41편의 뜻은 아직 한국어만 있습니다.'),
    ('음성 — 녹음 있는 줄', f'L0 문장 {len(l0s)}개(남 · 여 판 {len(l0s) * 2}줄)'),
    ('음성 — 새 회화', (f'{NAUD}편 녹음 있음(남 · 여 판)' if NAUD else f'{NLINE}줄 아직 없음') + '. 언어감각 과정 · 주제 단어는 녹음 파일이 없습니다.'),
    ('낱말 그림', f'그림으로 나타낼 수 있는 낱말 {pict}개 가운데 178장(음식 50장 포함) 있음. 나머지는 멈춰 둔 상태입니다.'),
    ('마지막 빌드', '12월 3일 안드로이드 빌드 10(새 회화 41편 · 편 단위 무료 범위 · 화면 언어 20개 포함). iOS 는 11월 23일 판(2611230337) 그대로입니다. 기기에서 직접 확인하지는 못했습니다.'),
]
todo = ['iOS 빌드(기기 디스크 여유가 모자라 미룸)', 'L3 회화 계획', '검수 모델이 따로 쓴 L2 21편을 쓸지', '언어감각 과정을 내릴지(옛 회화 문장으로 만든 것)',
        'L0 검수 제안 23건 반영', '소수언어에도 낱말 목표 95%를 둘지', '없는 화면(새 단어 · 문법 한 장 · 달성률 등)을 지금 넣을지']
h.append('<section><h2>앱 상태</h2><div class="tw"><table style="min-width:520px"><thead><tr><th>항목</th><th style="text-align:left">지금</th></tr></thead><tbody>'
         + ''.join(f'<tr><th>{E(k)}</th><td class="tx">{E(v)}</td></tr>' for k, v in state)
         + '</tbody></table></div><h2 style="margin-top:20px">정해야 할 것</h2><ul style="margin:0;padding-left:20px">' + ''.join(f'<li>{E(t)}</li>' for t in todo) + '</ul></section>')

# ② 레벨별 낱말 목표
h.append('<section><h2>레벨별 낱말 목표</h2><div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>')
for name, ci, lo, hi, upto in [('L0', 0, 0, b, 1), ('L1', 2, b, l1, 2), ('L2', 3, l1, l2, 3), ('L3', 4, l2, l3, 4)]:
    words = W[lo:hi]; n = len(words); goal = round(n * 0.95)
    met = sum(w in seen_upto[upto] for w in words); anyw = sum(w in seen_any for w in words)
    if name == 'L0':
        now = plan = f'문장 {len(l0s)}개'
    else:
        k = len(kept[ci]); now = f'{k}편' if k else '0편'
        plan = f'{PLAN[ci][0]}편<span class="sub">새 회화</span>' if ci in PLAN else '아직 계획 없음'
    h.append(f'<tr><th>{dot(ci)}{name}</th><td>{now}</td><td>{plan}</td><td>{n0(n)}</td><td>0</td><td>{n0(goal)}</td><td class="m">{meter(ci, met, goal)}</td><td>{n0(max(0, goal - met))}</td><td class="m">{meter(ci, anyw, n)}</td></tr>')
h.append('</tbody></table></div>')
h.append('<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 가운데 실제로 한 번이라도 본 낱말 수입니다. 회화는 저장소에 있는 새 회화(L1 20편 · L2 21편)로 셉니다. 목표 칸은 다른 언어와 같이 학습 낱말의 95%로 적었지만, 소수언어에도 95%를 둘지는 아직 정해지지 않았습니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 문장 · 회화에든 나오는 낱말 수입니다. 가르치지 않을 낱말(제외)은 아직 고르지 않았습니다.</p></section>')

# ③ 절벽구간
h.append('<h1 style="margin-top:14px">절벽구간</h1><section><h2>구간 — L0 · L1 · L2 · L3</h2>')
rest = sum(F[l3:]) / TOT * 100
h.append('<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">' + ''.join(f'<span class="{C[r["ci"]]}" style="flex:{r["words"]}" title="{r["level"]}"></span>' for r in table)
         + '</div><span class="lab">덮는 몫</span><div class="bar">' + ''.join(f'<span class="{C[r["ci"]]}" style="flex:{r["share"]:.1f}" title="{r["level"]}"><b>{r["level"] if r["share"] >= 5 else ""}</b></span>' for r in table)
         + f'<span class="rest" style="flex:{rest:.1f}"></span></div></div>')
h.append(f'<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">새 회화 {len(eps)}편에서 아는 낱말(누적)</th></tr></thead><tbody>')
for r in table:
    h.append(f'<tr><th>{dot(r["ci"])}{r["level"]}</th><td>{n0(r["from"])}~{n0(r["to"])}위</td><td>{n0(r["words"])}</td><td>{p1(r["share"])}%p</td><td>{p1(r["cum"])}%</td><td>{p1(r["per100"])}</td><td class="grp">{p1(r["known"])}%</td></tr>')
h.append('</tbody></table></div>')
suff = lambda lo, hi: sum(p == 'SUFF' for p in P[lo:hi])
ex = lambda lo, hi, k=8: ' · '.join(E(re.sub(r' \(.*\)$', '', w)) for w in [w for w, p in zip(W[lo:hi], P[lo:hi])][:k])
pick = lambda ws: ' · '.join(w for w in ws if w in rank)
feat = [
    ('말의 뼈대', f'격 · 소유 · 시제 · 인칭을 나타내는 접사와 대명사, 그리고 있다 · 없다 · 대답 · 「하지만」 같은 가장 흔한 말. {b}개 가운데 {suff(0, b)}개가 접사입니다. 「자주 쓰는 문장」으로 배우는 범위입니다.', '-ы · -ны · -ды · -мын · -ға · ' + pick(['мен', 'ол', 'бұл', 'сен', 'жоқ', 'иә', 'бар', 'болу'])),
    ('기본 동사 · 형용사', f'말하다 · 알다 · 보다 · 가다 같은 기본 동사와 사람 · 때 · 곳을 가리키는 낱말. 접사는 {suff(b, l1)}개뿐입니다. {n0(F[b])}~{n0(F[l1 - 1])}번.', pick(['айту', 'білу', 'керек', 'көру', 'кету', 'адам', 'қазір', 'уақыт'])),
    ('생활 낱말', f'학교 · 도움 · 놀이 · 먹다처럼 생활 장면에서 쓰는 명사와 동사. 명사가 가장 많습니다. {n0(F[l1])}~{n0(F[l2 - 1])}번.', pick(['мектеп', 'көмек', 'жеу', 'үлкен', 'іздеу', 'ұмыту', 'түн', 'қиын'])),
    ('장면 낱말', f'장면마다 다른 물건 · 자연 · 감정 낱말. {n0(F[l2])}~{n0(F[l3 - 1])}번이라 한 편에 한두 번만 나옵니다.', pick(['терезе', 'орман', 'кілт', 'сабақ', 'балық', 'ауыр', 'күлу', 'қызықты'])),
]
h.append('<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>')
for i, (kind, what, sample) in zip((0, 2, 3, 4), feat):
    h.append(f'<tr><th>{dot(i)}{NAMES[i]}</th><td class="tx"><b>{kind}</b></td><td class="tx">{what}</td><td class="tx" lang="kk">{E(sample)}</td></tr>')
h.append('</tbody></table></div>')
h.append(f'<p class="mut" style="margin-top:10px">학습 범위는 1~{n0(l3)}위이고, 그 뒤는 학습범위 밖입니다.</p>')
h.append(f'<p class="mut" style="margin-top:6px">끊는 법: 이름({PROP:.1f}%)을 빼고 자주 쓰는 순서로 앞 {n0(NPOP)}개만 모집단으로 삼아 그 합을 100%로 놓았습니다(전체 대사의 {TOT / ALLTOK * 100:.1f}%). L0는 그 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3는 L0 · L1을 뺀 나머지의 60 · 70%. 소수언어라 L3에서 끝납니다. 표의 몫과 누적은 모집단 합 기준입니다.</p>')
h.append('<p class="mut" style="margin-top:6px">회화도 빈도표와 같은 분석기 · 같은 단위로 쪼개 맞췄습니다. 분석기가 드문 동사의 사전형을 틀리게 내는 일이 있어(шығу가 шықу로 나오는 식) 낱말 목록의 꼴이 사전과 다를 수 있습니다.</p></section>')

# ④ 그래프
h.append(f'<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2>{graph("L0 포함 누적", 0, [(0, b)], "그 뒤")}<p class="mut" style="margin-top:8px">세로는 모집단에서 차지하는 누적 몫입니다. 낱말 {b}개가 60%를 덮습니다.</p></section>')
h.append(f'<section><h2>그래프 2 — L0 제외, {b + 1}위부터 남은 낱말로</h2>{graph("L0 제외 누적", b, [(2, l1)], "그 뒤")}<p class="mut" style="margin-top:8px">L0가 덮는 {table[0]["cum"]:.0f}%를 빼고 남은 {100 - table[0]["cum"]:.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {n0(l1)}위가 L1의 끝입니다.</p></section>')
h.append(f'<section><h2>그래프 3 — L0 · L1 제외, {l1 + 1}위부터 남은 낱말로</h2>{graph("L0·L1 제외 누적", l1, [(3, l2), (4, l3)], "학습범위 밖")}<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {table[1]["cum"]:.0f}%를 빼고 남은 {100 - table[1]["cum"]:.0f}%를 100%로 놓았습니다. 60%와 70%에서 끊어 L2 · L3가 됩니다.</p></section>')

# ⑤ 낱말 목록
h.append(f'<section><h2>낱말 목록 — {n0(l3)}위가 기준</h2><p class="mut">{n0(l3 + 1)}위부터는 「학습범위 밖」으로 두었습니다. 가르치지 않을 낱말은 아직 고르지 않아 「제외」 표시가 없습니다. 분석기가 놓친 사람 이름과 잘못 붙은 조각이 남아 있습니다. 독음과 뜻은 앱 단어 목록에 있는 낱말만 채웠고, 접사는 대표형과 이름으로 적었습니다.</p><div style="margin-top:14px">')


def tile(k, x=False):
    w, pos = W[k], P[k]
    m = re.match(r'^(\S+) \((.+)\)$', w) if pos == 'SUFF' else None
    ar = app.get(w)
    word, rd, ko = (m.group(1), '', m.group(2) + ' 접사') if m else (w, ar['reading'] if ar else '', ar['ko'] if ar else '')
    return f'<li{" class=\"x\"" if x else ""}><span class="rk">{k + 1}</span><span class="vi" lang="kk">{E(word)}</span><span class="rd">{E(rd)}</span><span class="ko">{E(ko)}</span></li>'


for i, lo, hi in [(0, 0, b), (2, b, l1), (3, l1, l2), (4, l2, l3)]:
    h.append(f'<details class="lv"><summary>{dot(i)}<b>{NAMES[i]}</b><span class="sm">{n0(lo + 1)}~{n0(hi)}위 · 학습 {n0(hi - lo)}개</span></summary><ul class="tiles">' + ''.join(tile(k) for k in range(lo, hi)) + '</ul></details>')
h.append(f'<details class="lv"><summary>{dot(5)}<b>학습범위 밖</b><span class="sm">{n0(l3 + 1)}위~ · {n0(len(F) - l3)}개 · 지우지 않고 둠(앞 400개만 보임)</span></summary><ul class="tiles">' + ''.join(tile(k, True) for k in range(l3, min(len(F), l3 + 400))) + '</ul></details>')
h.append('</div></section></main></body></html>')
os.makedirs(f'{out}/progress', exist_ok=True)
open(f'{out}/progress/index.html', 'w', encoding='utf-8').write('\n'.join(h))
print('끝 순위', ENDS, '· 남긴 편', {NAMES[i]: len(kept[i]) for i in (2, 3, 4)}, '· L3 도메인', doms)
for name, lo, hi, upto in [('L0', 0, b, 1), ('L1', b, l1, 2), ('L2', l1, l2, 3), ('L3', l2, l3, 4)]:
    print(name, hi - lo, '만남', sum(w in seen_upto[upto] for w in W[lo:hi]), '어디든', sum(w in seen_any for w in W[lo:hi]))
print('아는 낱말(누적)', [round(k, 1) for k in known], '· L0 음성 묶음', l0_audio)
