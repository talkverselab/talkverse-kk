#!/bin/zsh
# Gemini 검수 자동 이어 돌리기(사용자 「완료되더라도 제미나이 검수는 제미나이 풀리면 계속 진행할 수 있도록 해」 2026-11-22).
#   screen -dmS kk-gem-auto zsh tools/grok/gemini_auto.sh
# 앱에 들어간 회화 중 Gemini 답(data/review/dialogues/<id>_gemini.md)이 없는 편을 찾아 M4 의 kk 전용 크롬(포트 9257, 프로필 ~/chrome-grok-kk)에서 돌린다. 9226(chrome-grok-vi)은 베트남어 세션 전용 — 쓰지도 끄지도 않는다(uk 12-02).
#   구글 로그인은 사용자가 kk 크롬에 직접 한다(쿠키 복사 금지). 로그인이 안 돼 있으면 gemini_batch 가 LOGGEDOUT 으로 멈춘다 — 사용자에게 요청하고 보류.
# - data/review/dialogues/WAIT 가 있으면 기다린다(새 편을 앱에 넣는 중).
# - 9257 이 이미 켜져 있으면 kk 의 다른 작업(Grok)이 쓰는 중 → 30분 뒤. M4 부하 20↑·스왑 4GB↑ 이면 30분 뒤.
# - 끝나면(또는 한도로 실패하면) 크롬을 직접 끈다(Browser.close). 한도·모드 실패가 남으면 1시간 뒤 다시.
# - 남은 편이 0 이면 끝. 쿠키는 복사하지 않는다.
cd ${0:A:h}/../..
L=data/review/dialogues/auto.log
log() { echo "$(date '+%m-%d %H:%M') $*" >> $L; }
close_own() {
  /usr/bin/python3 - <<'P' 2>/dev/null
import json,urllib.request,websocket
v=json.load(urllib.request.urlopen('http://127.0.0.1:9257/json/version',timeout=5))['webSocketDebuggerUrl']
ws=websocket.create_connection(v.replace('localhost','127.0.0.1').replace(':9222/',':9257/'),timeout=10,suppress_origin=True)
ws.send(json.dumps({'id':1,'method':'Browser.close'})); ws.recv()
P
  sleep 3
  [[ -n "$TUN" ]] && kill $TUN 2>/dev/null; TUN=   # 내가 연 터널 pid 만
}
while true; do
  if [[ -f data/review/dialogues/WAIT ]]; then sleep 300; continue; fi
  python3 tools/grok/gemini_prompts.py > /dev/null
  n=$(grep -c . data/review/dialogues/list.tsv)
  if [[ $n -eq 0 ]]; then log "남은 편 0 — 끝"; exit 0; fi
  st=$(ssh macmini4 'curl -s -m 3 127.0.0.1:9257/json/version >/dev/null && echo busy; uptime | awk -F"load averages: " "{print \$2}" | cut -d" " -f1; sysctl -n vm.swapusage | awk "{print \$6}"')
  if echo "$st" | grep -q busy; then log "9257 누가 쓰는 중 — 30분 뒤 (남은 $n)"; sleep 1800; continue; fi
  load=$(echo "$st" | sed -n 1p | cut -d. -f1); swap=$(echo "$st" | sed -n 2p | tr -d M | cut -d. -f1)
  if [[ ${load:-0} -ge 20 || ${swap:-0} -ge 4096 ]]; then log "M4 부하 $load·스왑 ${swap}M — 30분 뒤"; sleep 1800; continue; fi
  log "시작 — 남은 $n"
  ssh macmini4 'open -na "Google Chrome" --args --user-data-dir=/Users/talkverse/chrome-grok-kk --remote-debugging-port=9257 --no-first-run --no-default-browser-check https://gemini.google.com/app'
  sleep 10
  ssh -N -L 9257:127.0.0.1:9257 macmini4 & TUN=$!; sleep 3
  GEMINI_CDP_PORT=9257 /usr/bin/python3 tools/grok/gemini_batch.py data/review/dialogues/list.tsv -j 1 --gap 60 >> data/review/dialogues/gemini_run.log 2>&1
  close_own
  python3 tools/grok/gemini_prompts.py > /dev/null
  n2=$(grep -c . data/review/dialogues/list.tsv)
  log "끝남 — 남은 $n2 (크롬 끔)"
  [[ $n2 -eq 0 ]] && { log "남은 편 0 — 끝"; exit 0; }
  sleep 3600
done
