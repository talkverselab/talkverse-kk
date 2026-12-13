#!/usr/bin/python3
"""Gemini(M4 Chrome, GEMINI_CDP_PORT 기본 9257 = kk 전용 크롬. 9226 은 베트남어 세션 전용이라 쓰지 않는다 — ssh -L 터널)에 프롬프트 파일을 보내고 답을 저장한다.
  /usr/bin/python3 tools/gemini_send.py <프롬프트> <저장>
건마다 전용 백그라운드 탭을 열고 끝나면 닫는다(새 창은 M4 화면을 가린다) — 그래서 여러 건을 동시에 돌릴 수 있다(tools/gemini_batch.py).
마지막 줄: OK <저장> | TIMEOUT | NOINPUT | BLOCKED(Google 로봇 확인) | NOSEND | BADMODEL <모델> | REFUSED <답 앞부분>
모델은 Pro 여야 한다(2026-11-06: 기본 Flash-Lite 는 거절·끊긴 답이 많았다 — 화면 왼쪽 아래 선택기에서 3.1 Pro). 저장 파일 첫 줄에 모델을 남긴다.
왜 전용 창인가(2026-11-06): 한 탭을 새 채팅으로 돌리면 옛 채팅이 남은 사이에 글을 넣었다가 화면이 바뀌며 글이 사라져, 질문 없이 5분을 기다리는 TIMEOUT 이 났다."""
import json, os, sys, time, urllib.request
sys.path.insert(0, '/Users/talkverse/Hanja/tools'); import grok_cdp as g
import websocket
PORT = os.environ.get('GEMINI_CDP_PORT', '9257'); g.PORT = PORT; g.BASE = 'http://127.0.0.1:' + PORT
src, dst = sys.argv[1], sys.argv[2]
WANT = os.environ.get('GEMINI_MODE', 'Neon')  # Neon 한도가 차면 GEMINI_MODE=카본
ANS = "[...document.querySelectorAll('model-response')].map(e=>{const out=[];e.querySelectorAll('p,li,h1,h2,h3,h4,td,th,pre').forEach(x=>{if(!x.querySelector('p,li'))out.push(x.textContent.trim())});return out.length?out.join(String.fromCharCode(10)):e.textContent})"  # 2026-12-14 zh 제보: 백그라운드 탭에서 innerText 가 첫 단락만 줌 → 블록별 textContent
BOX = "document.querySelector('rich-textarea .ql-editor, div[contenteditable=true]')"
BUSY = "!!document.querySelector('button[aria-label*=\"중지\"], button[aria-label*=\"Stop\"]')"
SEND = "(()=>{const b=document.querySelector('button.send-button, button[aria-label*=\"보내기\"], button[aria-label*=\"Send\"]');if(b)b.click()})()"
# 2026-11-22: 선택기가 「모드 선택 도구 열기, 현재 Neon 모드 사용 중」(Gemini 4 Hydrogen·Neon·카본)으로 바뀜 — aria-label 도 읽는다.
MODEL = "(()=>{const m=document.querySelector('[aria-label*=\\\"모드 선택 도구\\\"]');if(m){const a=m.getAttribute('aria-label').match(/현재 (.+?) 모드/);if(a)return a[1]}return [...document.querySelectorAll('button')].map(b=>b.innerText.trim()).filter(t=>/Flash|Pro|Argon/.test(t))[0]||''})()"


def browser(method, **params):
    v = json.load(urllib.request.urlopen(g.BASE + '/json/version'))['webSocketDebuggerUrl']
    ws = websocket.create_connection(v.replace(':9222/', ':' + PORT + '/').replace('localhost', '127.0.0.1'), timeout=30, suppress_origin=True)
    ws.send(json.dumps({'id': 1, 'method': method, 'params': params}))
    while True:
        m = json.loads(ws.recv())
        if m.get('id') == 1:
            ws.close(); return m.get('result', m)


def run(c):
    if FG:
        c.call('Page.bringToFront'); c.call('Emulation.setFocusEmulationEnabled', enabled=True)
    for _ in range(60):  # 입력창·모델 단추가 뜰 때까지
        time.sleep(0.5)
        model = (c.ev(MODEL) or '').strip()
        if model and (model != '자동' or WANT == '자동') and c.ev("!!" + BOX): break  # GEMINI_MODE=자동 이면 고르지 않고 그대로(사용자 12-02 kk 창 「일반모드로 해」)  # 2026-11-22: 새 탭은 잠깐 「자동」으로 떴다가 마지막 모드로 바뀐다
        if model == '자동' and c.ev("!!" + BOX):  # 2026-11-22: 새 탭이 「자동」으로 뜨면 선택기에서 Neon 을 고른다
            r = c.ev("document.querySelector('[aria-label*=\"모드 선택 도구\"]').getBoundingClientRect().toJSON()")
            for tp in ('mousePressed', 'mouseReleased'): c.call('Input.dispatchMouseEvent', type=tp, x=r['x'] + r['width'] / 2, y=r['y'] + r['height'] / 2, button='left', clickCount=1)
            time.sleep(1.5)
            c.ev("(()=>{const e=[...document.querySelectorAll('[role=menuitem],[role=menuitemradio],[role=option],mat-option')].find(e=>e.innerText.includes('" + WANT + "'));if(e)e.click()})()"); time.sleep(1.5)
    else:
        if model: return 'BADMODEL ' + model
        return 'BLOCKED' if 'google.com/sorry' in (c.ev('location.href') or '') else 'NOINPUT'
    # 2026-11-23: 로그인 판정 — 「로그인」 단추가 있으면 손님 상태. 보내지 않고 물러난다(uk: 자동 모드는 한도 표시가 아님).
    if c.ev("[...document.querySelectorAll('a,button')].some(e=>/^(로그인|Sign in)$/.test(e.innerText.trim()))"): return 'LOGGEDOUT'
    if WANT != '자동' and ('Lite' in model or model.startswith(('Hydrogen', '자동'))): return 'BADMODEL ' + model
    c.ev(BOX + ".focus()")
    c.call('Input.insertText', text=open(src, encoding='utf-8').read().strip()); time.sleep(1)
    for _ in range(5):
        c.ev(SEND); time.sleep(3)
        if c.ev("document.querySelectorAll('user-query').length"): break
    else:
        return 'NOSEND'
    last, stable, blank = '', 0, 0
    for k in range(int(os.environ.get('GEMINI_WAIT', '60'))):
        time.sleep(5)
        path = c.ev('location.pathname') or ''
        busy = c.ev(BUSY)
        els = [x for x in (c.ev(ANS) or []) if len(x.strip()) > 40]
        cur = els[-1] if els else ''
        # 생성이 끝났는데 본문이 비면 바로 새로 고친다. 채팅 주소(/app/…)가 생기기 전에 고치면 채팅이 사라진다.
        blank = blank + 1 if not busy and not cur and '/app/' in path else 0
        if blank >= 2:
            blank = 0; c.call('Page.reload'); time.sleep(6); continue
        if cur and cur == last and not busy:
            stable += 1
            if stable >= int(os.environ.get('GEMINI_STABLE', '2')): break  # 「자동」 모드는 쓰다가 10초 넘게 쉬는 일이 있어 끊긴 답이 저장됐다(12-02) — 그때는 GEMINI_STABLE=6
        else: stable = 0
        last = cur
    if not last:
        return 'TIMEOUT %s q %s r %s' % (c.ev('location.pathname'), c.ev("document.querySelectorAll('user-query').length"), c.ev("document.querySelectorAll('model-response').length"))
    MUST = os.environ.get('GEMINI_MUST', '①②③④⑤')  # 답에 꼭 있어야 하는 글자들(회화 검수 양식). 다른 양식은 GEMINI_MUST 로 바꾼다(빈 값 = 검사 안 함)
    if sum(m in last for m in MUST) < len(MUST):  # 양식이 아닌 답은 저장하지 않는다
        return 'REFUSED ' + last.strip()[:60].replace('\n', ' ')
    open(dst, 'w', encoding='utf-8').write(f'<!-- Gemini 모델: {model} -->\n' + last.strip() + '\n')
    return 'OK ' + dst


# 2026-12-02: 「자동」 모드는 가려진 탭(hidden)에서 답이 몇 글자에서 멈춘다 → GEMINI_FG=1 이면 앞에 보이는 탭으로 연다(kk 전용 크롬이라 남을 가리지 않음)
FG = os.environ.get('GEMINI_FG') == '1'
tid = browser('Target.createTarget', url='https://gemini.google.com/app', background=not FG)['targetId']
try:
    r = run(g.CDP({'webSocketDebuggerUrl': f'ws://127.0.0.1:{PORT}/devtools/page/{tid}'}))
finally:
    urllib.request.urlopen(g.BASE + '/json/close/' + tid).read()
print(r); sys.exit(0 if r.startswith('OK') else 1)
