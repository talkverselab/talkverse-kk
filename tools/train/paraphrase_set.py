#!/usr/bin/env python3
"""젬마 바꿔쓰기 학습셋 — 밑글·젬마 변형·고른 본문·Gemini 검수 결과를 한 턴 한 줄 JSONL 로(uk 공지 12-03).

  python3 tools/train/paraphrase_set.py     → data/train/paraphrase/kk.jsonl (+ M6 ~/talkverse/train/paraphrase/kk.jsonl)

원본: data/newconv/draft/*.txt(밑글) · gemma/<id>.json(변형) · final/<id>.json(확정·출처·Gemini 가 고치기 전 문장).
버린 변형의 이유는 고를 때 따로 적지 않았다 — 기계로 알 수 있는 것(다른 문자 섞임·문장부호 빠짐)만 적고 나머지는 「고르지 않음」.
"""
import datetime, glob, json, os, re, shutil

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
norm = lambda s: re.sub(r'\s+', ' ', s).strip()


def why(v, src):
    if re.search('[A-Za-z]', v.replace('{name}', '')): return '비문(다른 문자 섞임)'
    if not re.search(r'[.!?…»"]$', v.strip()): return '문장부호 빠짐'
    return {'g': '고르지 않음(다른 변형을 씀)', 'gc': '그대로 쓰지 않음(Claude 가 고쳐 씀)', 'd': '쓰지 않음(밑글을 씀)'}[src]


def main():
    out, cnt, drop = [], {'g': 0, 'gc': 0, 'd': 0}, 0
    for f in sorted(glob.glob(f'{R}/data/newconv/final/l[12]_*.json')):
        fin = json.load(open(f, encoding='utf-8'))
        gp = f'{R}/data/newconv/gemma/{fin["id"]}.json'
        gem = json.load(open(gp, encoding='utf-8')) if os.path.exists(gp) else None
        date = datetime.date.fromtimestamp(os.path.getmtime(gp)).isoformat() if gem else None
        for n, t in enumerate(fin['turns'], 1):
            g = gem['turns'][n - 1] if gem else None
            picked = t['fix']['from'] if 'fix' in t else t['kk']          # Gemini 검수 전(= Claude 가 고른 본문)
            src = t.get('src', 'd')
            vs = g['v'] if g else None
            dropped = [{'text': v, 'why': why(v, src)} for v in (vs or []) if not (src == 'g' and norm(v) == norm(picked))]
            cnt[src] += 1; drop += len(dropped)
            out.append({'lang': 'kk', 'dialogue': fin['id'], 'turn': n, 'level': fin['id'][:2].upper(), 'speaker': t.get('s', g['s'] if g else ''),
                        'base': g['kk'] if g else None, 'ko': t['ko'], 'variants': vs, 'picked': picked, 'final': t['kk'], 'source': src, 'dropped': dropped,
                        'review': picked if 'fix' in t else None, 'review_why': t['fix'].get('why') if 'fix' in t else None,
                        'model': 'gemma4:31b-it-qat', 'date': date})
    p = f'{R}/data/train/paraphrase/kk.jsonl'
    open(p, 'w', encoding='utf-8').write(''.join(json.dumps(r, ensure_ascii=False) + '\n' for r in out))
    dst = os.path.expanduser('~/talkverse/train/paraphrase')
    os.makedirs(dst, exist_ok=True)
    for name in ('kk.jsonl', 'PROMPT_kk.md'):
        if os.path.exists(f'{R}/data/train/paraphrase/{name}'): shutil.copy(f'{R}/data/train/paraphrase/{name}', dst)
    print(f'바꿔쓰기 학습셋 — {len(out)}줄(g {cnt["g"]}·gc {cnt["gc"]}·d {cnt["d"]}·버린 변형 {drop}) · Gemini 가 고친 줄 {sum(r["review"] is not None for r in out)}')


if __name__ == '__main__':
    main()
