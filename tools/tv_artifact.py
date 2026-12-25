#!/usr/bin/env python3
"""필수 회화 전체를 한 장짜리 HTML(아티팩트용)로 만든다: data/newdlg/TV/tv_*.json → data/review/tv_artifact/index.html"""
import json, glob, html, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
eps = [json.load(open(p)) for p in sorted(glob.glob(ROOT + '/data/newdlg/TV/tv_*.json'))]
e = html.escape
def who(d, s):
    sp = d.get('speakers') or {}
    if s == 'A': return '나'
    return sp.get(s) or (d.get('b') if s == 'B' else s)
secs, nav = [], []
for i, d in enumerate(eps, 1):
    topic, _, hook = d['title'].partition(' · ')
    topic = topic.replace(' 필수 다이얼로그', '')
    rows = ''.join(
        f'<li class="t {"me" if t["s"] == "A" else "you"}"><span class="who">{e(who(d, t["s"]))}</span>'
        f'<p class="kk" lang="kk">{e(t["kk"])}</p><p class="ko">{e(t["ko"])}</p></li>' for t in d['turns'])
    new = '<span class="pill">새로 씀</span>' if d.get('draft') else ''
    secs.append(f'''<section class="ep" id="tv-{i:02d}"><header><p class="no">{i:02d} / {len(eps):02d} {new}</p>
<h2>{e(topic)}</h2><p class="hook">{e(hook)}</p>
<p class="why"><b>고른 까닭</b> {e(d.get("why", ""))}</p>
<p class="scene">{e(d["scene"].replace("{name}", "나"))}</p></header><ol class="chat">{rows}</ol></section>''')
    nav.append(f'<a href="#tv-{i:02d}">{i:02d} {e(topic)}</a>')
page = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>카자흐어 필수 회화</title>
<meta name="claude:search" content="카자흐어 필수 회화 {len(eps)}편을 한 화면에 한 편씩 채팅 모양으로 보여 주는 원고 검토 페이지. 편마다 주제와 고른 까닭, 장면, 화자별 카자흐어 대사와 한국어 뜻이 있다. 옆으로 넘기거나 위 목록에서 편을 고른다.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+KR:wght@400;500;700&family=Noto+Serif:wght@500;700&display=swap">
<style>
:root{{ /* 한 화면 한 편, 옆으로 넘기는 채팅 원고 */
 --bg:#f3f6f7;--card:#fff;--ink:#12242b;--mute:#5b6f77;--accent:#08808e;--accent-ink:#fff;--you:#e7eef0;--line:#d5dfe2;
 --display:"Noto Serif","Noto Sans KR",serif;--body:"Noto Sans KR",system-ui,sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#0e181c;--card:#16242a;--ink:#e6eef0;--mute:#93a7ae;--accent:#3fb3c0;--accent-ink:#06272c;--you:#22343b;--line:#2b3f47;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#0e181c;--card:#16242a;--ink:#e6eef0;--mute:#93a7ae;--accent:#3fb3c0;--accent-ink:#06272c;--you:#22343b;--line:#2b3f47;color-scheme:dark}}
*{{box-sizing:border-box}}html,body{{height:100%;margin:0}}
body{{background:var(--bg);color:var(--ink);font-family:var(--body);display:flex;flex-direction:column}}
.top{{padding:12px 16px 8px;border-bottom:1px solid var(--line);background:var(--card)}}
h1{{font-family:var(--display);font-size:1.15rem;margin:0 0 8px}}
h1 small{{font-family:var(--body);font-weight:400;color:var(--mute);font-size:.8rem;margin-left:8px}}
nav{{display:flex;gap:6px;overflow-x:auto;padding-bottom:4px}}
nav a{{flex:none;font-size:.8rem;color:var(--ink);text-decoration:none;border:1px solid var(--line);border-radius:999px;padding:4px 10px}}
nav a.on{{background:var(--accent);color:var(--accent-ink);border-color:var(--accent)}}
nav a:focus-visible,button:focus-visible{{outline:2px solid var(--accent);outline-offset:2px}}
.deck{{flex:1;min-height:0;display:flex;overflow-x:auto;scroll-snap-type:x mandatory}}
.ep{{flex:none;width:100%;min-width:0;scroll-snap-align:start;overflow-y:auto;padding:16px}}
.ep>*{{max-width:640px;margin-inline:auto}}
.no{{color:var(--mute);font-size:.8rem;margin:0;font-variant-numeric:tabular-nums}}
.pill{{background:var(--accent);color:var(--accent-ink);border-radius:999px;padding:1px 8px;font-size:.7rem;margin-left:6px}}
h2{{font-family:var(--display);font-size:1.6rem;margin:2px 0 0;text-wrap:balance}}
.hook{{margin:2px 0 10px;color:var(--accent);font-weight:700}}
.why,.scene{{margin:0 0 6px;font-size:.9rem;line-height:1.55}}.why b{{color:var(--accent);margin-right:6px}}.scene{{color:var(--mute)}}
.chat{{list-style:none;padding:0;margin-top:14px;margin-bottom:24px;display:flex;flex-direction:column;gap:10px}}
.t{{max-width:84%;padding:8px 12px;border-radius:14px;background:var(--you);align-self:flex-start}}
.t.me{{align-self:flex-end;background:var(--accent);color:var(--accent-ink)}}
.who{{font-size:.72rem;opacity:.75}}.kk{{margin:2px 0;font-weight:500;line-height:1.45}}.ko{{margin:0;font-size:.85rem;opacity:.85;line-height:1.45}}
.bar{{display:flex;justify-content:space-between;padding:8px 16px;border-top:1px solid var(--line);background:var(--card)}}
button{{font:inherit;border:1px solid var(--line);background:var(--card);color:var(--ink);border-radius:8px;padding:6px 14px;cursor:pointer}}
</style></head><body>
<div class="top"><h1>카자흐어 필수 회화<small>{len(eps)}편 · 원고 검토용 · 제미나이 검수 끝(12-25)</small></h1><nav>{"".join(nav)}</nav></div>
<main class="deck" id="deck">{"".join(secs)}</main>
<div class="bar"><button id="prev" type="button">← 앞 편</button><button id="next" type="button">다음 편 →</button></div>
<script>
const deck=document.getElementById('deck'),eps=[...deck.children],links=[...document.querySelectorAll('nav a')];
const cur=()=>Math.round(deck.scrollLeft/deck.clientWidth);
const go=i=>eps[Math.max(0,Math.min(eps.length-1,i))].scrollIntoView({{behavior:'smooth',inline:'start',block:'nearest'}});
const mark=()=>links.forEach((a,i)=>a.classList.toggle('on',i===cur()));
deck.addEventListener('scroll',mark);mark();
links.forEach((a,i)=>a.addEventListener('click',ev=>{{ev.preventDefault();go(i)}}));
document.getElementById('prev').onclick=()=>go(cur()-1);document.getElementById('next').onclick=()=>go(cur()+1);
addEventListener('keydown',ev=>{{if(ev.key==='ArrowRight')go(cur()+1);if(ev.key==='ArrowLeft')go(cur()-1)}});
</script></body></html>'''
out = ROOT + '/data/review/tv_artifact/index.html'
open(out, 'w').write(page); print(out, len(eps), len(page))
