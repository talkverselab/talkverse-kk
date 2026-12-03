#!/usr/bin/env python3
"""Claude 밑글(data/newconv/draft/*.txt)을 한 편씩 GB10 젬마에 보내 줄마다 바꿔 말한 문장 2개를 받는다(uk 전달 12-03).
  python3 tools/grok/gemma_para.py data/newconv/draft/l1.txt      → data/newconv/gemma/<id>.json  (있는 편은 건너뜀)
한 번에 한 편, 제한 30분, 실패하면 5분 뒤 다시(세 번까지). 서버 설정은 건드리지 않는다(챗리쉬 서비스와 함께 씀)."""
import json, os, re, sys, time, urllib.request
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
URL, MODEL = 'http://100.84.94.23:11434/api/chat', 'gemma4:31b-it-qat'

def episodes(path):
    eps, cur = [], None
    for l in open(path, encoding='utf-8'):
        l = l.rstrip('\n')
        if not l or l.startswith('#'):
            continue
        if l.startswith('@'):
            i, b, title, scene = l[1:].split('|')
            cur = {'id': i, 'b': b, 'title': title, 'scene': scene, 'turns': []}; eps.append(cur)
        else:
            s, kk, ko = l.split('|')
            cur['turns'].append({'s': s, 'kk': kk, 'ko': ko})
    return eps

def ask(ep):
    lines = '\n'.join(f'{n}. {t["s"]}: {t["kk"]}' for n, t in enumerate(ep['turns'], 1))
    p = (f'Төменде қазақ тілін үйреніп жүрген шетелдік (A) пен қазақ (B) арасындағы қысқа диалог берілген. Жағдай: {ep["title"]}.\n'
         'Әр жолды мағынасын, кімге айтылғанын (сіз/сен) және ұзындығын шамамен сақтап, Қазақстандағы жастар ауызекі сөйлегендей табиғи етіп ЕКІ түрлі қайта айт.\n'
         'Ережелер: тек қазақ әліпбиі (кирилл), орыс сөздерін қоспа; {name} деген жерді өзгертпей, жалғау жалғамай қалдыр; кісі есімдерін өзгертпе; бір деммен айтуға болатындай қысқа болсын; жолдағы негізгі сөздерді (зат есім мен етістікті) мүмкіндігінше сақтап, сөз тәртібі мен шылауларды өзгерт.\n'
         'Жауап тек JSON болсын, басқа сөз жазба: {"1":["...","..."],"2":["...","..."], ...}\n\n' + lines)
    body = json.dumps({'model': MODEL, 'stream': False, 'think': False, 'options': {'temperature': 0.7, 'num_ctx': 4096},
                       'messages': [{'role': 'user', 'content': p}]}).encode()
    r = json.load(urllib.request.urlopen(urllib.request.Request(URL, body, {'Content-Type': 'application/json'}), timeout=1800))
    m = re.search(r'\{.*\}', r['message']['content'], re.S)
    v = json.loads(m.group(0))
    assert all(isinstance(v.get(str(n)), list) and len(v[str(n)]) >= 1 for n in range(1, len(ep['turns']) + 1)), '줄이 모자람'
    return v

os.makedirs(f'{R}/data/newconv/gemma', exist_ok=True)
for ep in episodes(sys.argv[1]):
    out = f'{R}/data/newconv/gemma/{ep["id"]}.json'
    if os.path.exists(out):
        continue
    for k in range(3):
        try:
            v = ask(ep)
            for n, t in enumerate(ep['turns'], 1):
                t['v'] = v[str(n)][:2]
            json.dump(ep, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1); print('OK', ep['id'], flush=True); break
        except Exception as e:
            print('FAIL', ep['id'], k + 1, repr(e)[:120], flush=True); time.sleep(300)
