#!/bin/zsh
# 새 회화를 Gemini 에 한 편씩(사용자 12-02) — zsh tools/grok/newconv_run.sh data/newconv/list_l1.tsv 8
cd ${0:A:h}/../..
while IFS=$'\t' read p f; do
  id=${f:t:r}
  [[ -f data/newconv/parsed/$id.json ]] && continue
  for try in 1 2 3; do
    rm -f $f
    GEMINI_FG=1 GEMINI_MODE=자동 GEMINI_MUST='|' GEMINI_STABLE=3 /usr/bin/python3 tools/grok/gemini_send.py $p $f < /dev/null 2>&1 | tail -1 | cut -c1-80
    python3 tools/grok/newconv_parse.py $id $2 && break
    sleep 20
  done
  sleep 25
done < $1
