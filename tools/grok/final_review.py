#!/usr/bin/env python3
"""고른 본문(data/newconv/picked/*.txt)의 Gemini 검수 — 요청문 만들기와 답 읽기(uk 전달 12-03 「제미나이 검수는 반드시」).
  python3 tools/grok/final_review.py prompt <picked.txt>     → data/newconv/review/<id>.prompt.md + review 목록(<picked>.list)
  python3 tools/grok/final_review.py read <picked.txt>       → data/newconv/final/<id>.json (Gemini 답 data/newconv/review/<id>.md 가 있는 편만)
Gemini 는 줄마다 「그대로/고침」과 최종 문장·한글 독음을 주고, 통째로 외울 표현을 뽑는다. 고친 줄은 final 에 fix 로 남는다."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
mode, path = sys.argv[1], sys.argv[2]

def episodes(p):
    eps, cur = [], None
    for l in open(p, encoding='utf-8'):
        l = l.rstrip('\n')
        if not l or l.startswith('#'):
            continue
        if l.startswith('@'):
            i, b, title, scene = l[1:].split('|'); cur = {'id': i, 'b': b, 'title': title, 'scene': scene, 'turns': []}; eps.append(cur)
        else:
            s, kk, ko, src = l.split('|'); cur['turns'].append({'s': s, 'kk': kk, 'ko': ko, 'src': src})
    return eps

eps = episodes(path)
if mode == 'prompt':
    lst = []
    for e in eps:
        n = len(e['turns']); nx = '3~4' if n <= 8 else '4~5'
        body = '\n'.join(f'{k} | {t["s"]} | {t["kk"].replace("{name}", "Алекс")} | {t["ko"].replace("{name}", "알렉스")}' for k, t in enumerate(e['turns'], 1))
        p = f"""당신은 카자흐어 원어민 교열자입니다. 아래는 한국인이 소리 내어 따라 말하며 익힐 카자흐어 대화입니다(장면: {e['scene'].replace('{name}', '알렉스')} A = 카자흐어를 배우는 외국인 Алекс, B = {e['b']}).
줄마다 살펴 주세요: ① 틀린 문법·철자 ② 원어민이 입으로 하지 않는 어색한 말 ③ 러시아어나 다른 글자가 섞인 곳 ④ 한국어 뜻과 어긋나는 곳.
문제가 없는 줄은 손대지 말고, 문제가 있는 줄만 가장 적게 고쳐 주세요(낱말을 바꿔야 할 때만 바꿈). 이름 Алекс 에는 어미를 붙이지 않습니다.

{body}

[답 형식 — 다른 말 없이 이것만, 칸은 | 로 나눔. 모든 줄({n}줄)을 빠짐없이]
줄번호 | 그대로 또는 고침 | 최종 카자흐어 문장 | 한글 독음 | 고친 까닭(한국어 한 줄, 그대로면 -)
그 아래에 이 대화에서 통째로 외워 둘 표현 {nx}개:
표현 | 카자흐어 표현 | 한글 독음 | 한국어 뜻 | 언제 쓰는 말인지 한국어 한 줄
"""
        open(f'{R}/data/newconv/review/{e["id"]}.prompt.md', 'w', encoding='utf-8').write(p)
        lst.append(f'data/newconv/review/{e["id"]}.prompt.md\tdata/newconv/review/{e["id"]}.md')
    open(path.replace('.txt', '.list'), 'w').write('\n'.join(lst) + '\n'); print(len(lst))
else:
    tot = fix = 0
    for e in eps:
        f = f'{R}/data/newconv/review/{e["id"]}.md'
        if not os.path.exists(f):
            continue
        rows, exprs = {}, []
        for l in open(f, encoding='utf-8'):
            p = [x.strip().strip('*') for x in l.strip().strip('|').split('|')]
            if len(p) >= 4 and p[0].isdigit() and p[1][:2] in ('그대', '고침'):
                rows[int(p[0])] = p
            elif len(p) >= 4 and p[0].isdigit():      # 표현을 번호로 적은 답(1 | 표현 | 독음 | 뜻 | 쓰임)
                exprs.append({'kk': p[1], 'rd': p[2], 'ko': p[3], 'use': p[4] if len(p) > 4 else ''})
            elif len(p) >= 4 and p[0] == '표현':
                exprs.append({'kk': p[1], 'rd': p[2], 'ko': p[3], 'use': p[4] if len(p) > 4 else ''})
        if len(rows) < len(e['turns']):
            print('FAIL', e['id'], len(rows), '/', len(e['turns'])); continue
        nm = lambda s, ko=False: re.sub('알렉스' if ko else 'Алекс', '{name}', s)
        for k, t in enumerate(e['turns'], 1):
            p = rows[k]; new = nm(p[2])
            t['rd'] = nm(p[3], True)
            if p[1].startswith('고침') and new != t['kk']:
                t['fix'] = {'from': t['kk'], 'why': p[4] if len(p) > 4 else ''}; t['kk'] = new; fix += 1
            tot += 1
        e['exprs'] = exprs; e['level'] = 'L' + e['id'][1]
        json.dump(e, open(f'{R}/data/newconv/final/{e["id"]}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        print('OK', e['id'], '고침', sum('fix' in t for t in e['turns']), '표현', len(exprs))
    print('줄', tot, 'Gemini 고침', fix)
