#!/usr/bin/env python3
"""카자흐어 리뷰 페이지(아티팩트) 만들기 — 사용자 12-02 kk 창 「리뷰페이지 아티팩트로 만들어줘」.
  python3 tools/review/review_page_kk.py   → data/review/page/index.html
담는 것: ① 새로 쓴 회화(data/newconv/parsed/*.json — 아직 리뷰하지 않은 편만, 10편씩 올린다) ② L0 자주 쓰는 문장 200개와 Gemini 검수 제안.
메모·판정은 아티팩트 저장소(db `reviews/kk_v1` — notes{id: 글}, verdicts{편 id: ok|fix|drop})에 남는다. 메모가 없으면 이상 없음으로 본다.
"""
import glob, html, json, os, re

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
E = html.escape

# L0 + Gemini 검수
l0 = []
for st in json.load(open(f'{R}/data/l0/kk_l0_sentences.json', encoding='utf-8'))['sets']:
    rv = {}
    for f in [f"{R}/data/l0/review/{st['id']}_gemini.md"] + sorted(glob.glob(f"{R}/data/l0/review/part/{st['id']}_*_gemini.md")):   # 하루치 답 또는 5문장 조각 답
        if not os.path.exists(f):
            continue
        for l in open(f, encoding='utf-8'):
            m = re.match(r'^\s*(\d+)\s*\|(.*)$', l)
            if m:
                rv[int(m.group(1))] = ([x.strip() for x in m.group(2).split('|')] + [''] * 4)[:4]
    for i, x in enumerate(st['sentences'], 1):
        v = rv.get(i)
        l0.append({**x, 'day': int(st['id'][-2:]), 'seen': bool(v), 'g': None if not v or v[0].upper() == 'OK' else {'kk': v[1], 'ko': v[2], 'why': v[3]}})
done_ids = set(json.load(open(f'{R}/data/newconv/reviewed.json'))) if os.path.exists(f'{R}/data/newconv/reviewed.json') else set()
conv = [c for c in (json.load(open(f, encoding='utf-8')) for f in sorted(glob.glob(f'{R}/data/newconv/parsed/*.json'))) if c['id'] not in done_ids]
flag = [x for x in l0 if x['g']]
seen = sum(x['seen'] for x in l0)

h = ['''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>카자흐어 리뷰</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
<style>
/* 배치: 맨 위 저장 상태, 새 회화(편마다 카드 + 메모), L0 검수 제안(지금 → 제안), 접어 둔 L0 전체 문장(줄마다 메모) */
:root{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;--acc:#08808e;--warn:#b5560a;--ok:#1f8a6b;--a:#e9f4f5;
--kr:"Noto Sans KR",system-ui,sans-serif;--kk:"Noto Sans","Noto Sans KR",system-ui,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--acc:#4fc3cf;--warn:#f09a4a;--ok:#4fc3a0;--a:#1d2f31;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--acc:#4fc3cf;--warn:#f09a4a;--ok:#4fc3a0;--a:#1d2f31;color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.6;padding:24px 16px 80px}
main{max-width:820px;margin:0 auto;display:flex;flex-direction:column;gap:26px}
h1{font-size:26px;font-weight:900;margin:0}h2{font-size:18px;font-weight:700;margin:0 0 4px}
p{margin:0;max-width:64ch}.mut{color:var(--mut)}.sm{font-size:13px;color:var(--mut)}
.card{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:14px;display:flex;flex-direction:column;gap:8px;min-width:0}
.list{display:flex;flex-direction:column;gap:10px}
.kk{font-family:var(--kk);font-weight:600;font-size:17px;overflow-wrap:anywhere}.rd{font-size:12px;color:var(--mut)}.ko{font-size:14px}
.turn{display:grid;grid-template-columns:22px 1fr;gap:2px 8px;padding:6px 0;border-top:1px solid var(--line)}
.turn b{color:var(--acc)}.turn.a b{color:var(--warn)}
.was{color:var(--mut);text-decoration:line-through;text-decoration-thickness:1px}.to{color:var(--ok);font-weight:800}
select{font:inherit;font-size:14px;padding:4px 8px;border:1px solid var(--line);border-radius:8px;background:var(--bg);color:var(--fg)}
textarea{width:100%;min-height:42px;font:inherit;font-size:14px;padding:8px 10px;border:1px solid var(--line);border-radius:8px;background:var(--bg);color:var(--fg);resize:vertical}
textarea:focus-visible,summary:focus-visible,button:focus-visible{outline:2px solid var(--acc);outline-offset:2px}
.row{display:grid;grid-template-columns:36px 1fr;gap:2px 8px;padding:8px 0;border-top:1px solid var(--line)}
.row .n{font-size:11px;color:var(--mut);font-variant-numeric:tabular-nums;padding-top:4px}
.row textarea{min-height:34px;margin-top:4px}
details{border-top:1px solid var(--line);padding:8px 0}summary{cursor:pointer;font-weight:700}
#st{position:sticky;top:0;z-index:5;background:var(--a);border:1px solid var(--line);border-radius:8px;padding:8px 12px;font-size:13px}
.tag{display:inline-block;font-size:11px;font-weight:700;border-radius:4px;padding:1px 6px;background:var(--a);color:var(--acc);margin-right:6px}
</style></head><body><main>
<header><h1>카자흐어 리뷰</h1>
<p class="mut" style="margin-top:6px">고칠 곳이 보이면 그 칸에 메모만 남겨 주세요. 메모가 없으면 이상 없음으로 봅니다. 메모는 자동으로 저장되고, 다음에 반영한 뒤 그 항목은 목록에서 뺍니다.</p></header>
<div id="st" role="status">저장소에 연결하는 중…</div>''']

# ① 새 회화
h.append('<section><h2>새로 쓴 회화</h2>')
if conv:
    h.append(f'<p class="sm">아직 리뷰하지 않은 {len(conv)}편입니다. Gemini가 쓴 그대로입니다.</p><div class="list" style="margin-top:10px">')
    for c in conv:
        h.append(f'<div class="card"><div><span class="tag">{E(c["level"])}</span><b>{E(c["title"])}</b></div><p class="sm">{E(c["scene"])} · B = {E(c["b"])}</p>')
        for t in c['turns']:
            h.append(f'<div class="turn {"a" if t["s"] == "A" else ""}"><b>{t["s"]}</b><div><div class="kk" lang="kk">{E(t["kk"])}</div><div class="rd">{E(t["rd"])}</div><div class="ko">{E(t["ko"])}</div></div></div>')
        if c.get('exprs'):
            h.append('<p class="sm" style="margin-top:8px"><b>골라 익힐 표현</b></p>' + ''.join(f'<div class="turn"><b>·</b><div><div class="kk" lang="kk">{E(x["kk"])}</div><div class="rd">{E(x["rd"])}</div><div class="ko">{E(x["ko"])} — {E(x["use"])}</div></div></div>' for x in c['exprs']))
        h.append(f'<label class="sm">판정 <select id="v-{E(c["id"])}" data-v="{E(c["id"])}"><option value="">아직 안 봄</option><option value="ok">통과</option><option value="fix">고칠 곳 있음</option><option value="drop">빼기</option></select></label>'
                 f'<textarea id="n-{E(c["id"])}" data-k="{E(c["id"])}" placeholder="이 편에 대한 메모(없으면 비워 두세요)" aria-label="{E(c["title"])} 메모"></textarea></div>')
    h.append('</div>')
else:
    h.append('<p class="sm">아직 올라온 편이 없습니다. L1 20편과 L2 21편을 Gemini가 한 편씩 쓰는 대로 10편씩 여기에 올립니다.</p>')
h.append('</section>')

# ② L0 검수 제안
h.append(f'<section><h2>L0 자주 쓰는 문장 — Gemini 검수 제안 {len(flag)}건</h2><p class="sm">200문장 가운데 {seen}문장의 검수 답을 받았습니다. Gemini가 고치자고 한 문장만 모았습니다. 아직 앱에는 반영하지 않았습니다.</p><div class="list" style="margin-top:10px">')
for x in flag:
    g = x['g']
    h.append(f'<div class="card"><div class="sm">{x["day"]}일차 · {E(x["id"])}</div><div><span class="kk{" was" if g["kk"] else ""}" lang="kk">{E(x["kk"])}</span> <span class="ko{" was" if g["ko"] else ""}">{E(x["ko"])}</span></div>'
             + (f'<div class="to"><span class="kk" lang="kk">→ {E(g["kk"])}</span></div>' if g['kk'] else '') + (f'<div class="to ko">→ 뜻: {E(g["ko"])}</div>' if g['ko'] else '')
             + (f'<p class="sm">{E(g["why"])}</p>' if g['why'] else '')
             + f'<textarea id="n-{x["id"]}" data-k="{x["id"]}" placeholder="메모(예: 그대로 두기 / 이렇게 고치기)" aria-label="{E(x["kk"])} 메모"></textarea></div>')
if not flag:
    h.append('<p class="sm">고치자는 제안이 없습니다.</p>')
h.append('</div></section>')

# ③ L0 전체
h.append('<section><h2>L0 자주 쓰는 문장 — 전체 200문장</h2><p class="sm">하루치씩 접어 두었습니다. 앱에 이미 들어가 있는 문장입니다.</p>')
for d in range(1, 11):
    rows = [x for x in l0 if x['day'] == d]
    h.append(f'<details><summary>{d}일차 <span class="sm">{len(rows)}문장 · 제안 {sum(1 for x in rows if x["g"])}건</span></summary>')
    for i, x in enumerate(rows, 1):
        ta = '' if x['g'] else f'<textarea id="n-{x["id"]}" data-k="{x["id"]}" placeholder="메모" aria-label="{E(x["kk"])} 메모"></textarea>'
        h.append(f'<div class="row"><span class="n">{i}</span><div><div class="kk" lang="kk">{E(x["kk"])}</div><div class="rd">{E(x["rd"])}</div><div class="ko">{E(x["ko"])}{" · 위 제안 목록에 있음" if x["g"] else ""}</div>{ta}</div></div>')
    h.append('</details>')
h.append('</section>')

h.append('''</main>
<script>
(async () => {
  const st = document.getElementById('st'), boxes = [...document.querySelectorAll('textarea[data-k]')];
  const say = t => { st.textContent = t; };
  const sels = [...document.querySelectorAll('select[data-v]')];
  let verdicts = {};
  let notes = {}, doc = null, timer = null, saving = false, dirty = false;
  const count = () => Object.values(notes).filter(v => v && v.trim()).length;
  const fail = setTimeout(() => say('저장소에 연결하지 못했습니다. 메모는 이 화면에만 남습니다 — 새로 고치면 사라집니다.'), 10000);
  let db = null;
  try { db = await (window.claude && window.claude.use ? window.claude.use('db') : null); } catch (e) {}
  if (!db) { clearTimeout(fail); say('저장소를 쓸 수 없습니다(로그인 필요). 메모는 이 화면에만 남습니다.'); return; }
  doc = db.doc('reviews/kk_v1');
  try {
    const s = await doc.get();
    const d = s && (typeof s.data === 'function' ? s.data() : s.data);
    notes = (d && d.notes) || {}; verdicts = (d && d.verdicts) || {};
    for (const x of sels) if (verdicts[x.dataset.v]) x.value = verdicts[x.dataset.v];
    for (const b of boxes) if (notes[b.dataset.k]) b.value = notes[b.dataset.k];
    clearTimeout(fail); say('메모 ' + count() + '건 저장됨');
  } catch (e) { clearTimeout(fail); say('저장된 메모를 읽지 못했습니다. 새로 쓰는 메모는 저장을 시도합니다.'); }
  const save = async () => {
    if (saving) { dirty = true; return; }
    saving = true; say('저장하는 중…');
    try { await doc.set({ notes, verdicts, updated: new Date().toISOString() }); say('메모 ' + count() + '건 저장됨'); }
    catch (e) { say('저장하지 못했습니다. 잠시 뒤 다시 입력해 보세요.'); }
    saving = false; if (dirty) { dirty = false; save(); }
  };
  for (const x of sels) x.addEventListener('change', () => { if (x.value) verdicts[x.dataset.v] = x.value; else delete verdicts[x.dataset.v]; save(); });
  for (const b of boxes) b.addEventListener('input', () => {
    const v = b.value.trim(); if (v) notes[b.dataset.k] = v; else delete notes[b.dataset.k];
    clearTimeout(timer); timer = setTimeout(save, 900);
  });
})();
</script></body></html>''')
os.makedirs(f'{R}/data/review/page', exist_ok=True)
open(f'{R}/data/review/page/index.html', 'w', encoding='utf-8').write('\n'.join(h))
json.dump({'l0': len(l0), 'l0_seen': seen, 'l0_flag': len(flag), 'conv_wait': len(conv), 'conv_done': len(done_ids)}, open(f'{R}/data/review/page/status.json', 'w'))
print('L0', len(l0), '검수 받음', seen, '제안', len(flag), '· 새 회화', len(conv))
