#!/usr/bin/env python3
"""두 화면 확인 스크린샷: integration_test/dialogue_pane_test.dart 를 flutter drive 로 돌리며
'SHOT:<이름>' 줄이 나올 때마다 xcrun simctl io screenshot 으로 찍는다(한자유니버스 tools/store_shots.py 와 같음).
사용: python3 tools/pane_shots.py <UDID> <출력폴더> [대상 테스트]"""
import os, subprocess, sys, threading

udid, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
env = dict(os.environ, PATH='/opt/homebrew/bin:' + os.environ.get('PATH', ''))
# Flutter 3.50 부터 flutter drive 가 앱의 print 를 넘겨주지 않는다 → flutter test -d + 기기 로그에서도 SHOT: 을 읽는다(uk 12-13, hi)
cmd = ['flutter', 'test', sys.argv[3] if len(sys.argv) > 3 else 'integration_test/dialogue_pane_test.dart', '-d', udid]
done = set()


def shoot(line):
    name = line.split('SHOT:', 1)[1].strip().split()[0]
    if name in done:
        return
    done.add(name)
    path = os.path.join(out, name + '.png')
    subprocess.run(['xcrun', 'simctl', 'io', udid, 'screenshot', '--type=png', path], check=False)
    print(f'>>> saved {path}', flush=True)


logp = subprocess.Popen(['xcrun', 'simctl', 'spawn', udid, 'log', 'stream', '--style', 'compact',
                         '--predicate', 'eventMessage CONTAINS "SHOT:"'],
                        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)


def watch_log():
    for line in logp.stdout:
        if 'SHOT:' in line and 'eventMessage' not in line:
            threading.Thread(target=shoot, args=(line,), daemon=True).start()


threading.Thread(target=watch_log, daemon=True).start()
p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, text=True, bufsize=1,
                     cwd=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
for line in p.stdout:
    sys.stdout.write(line); sys.stdout.flush()
    if 'SHOT:' in line:
        shoot(line)
rc = p.wait()
logp.terminate()
sys.exit(rc)
