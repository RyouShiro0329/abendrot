#!/bin/sh
# 印出「現在合併上去的話會是第幾版」：Android 自動打包（android-apk.yml）最新一次的編號加一，再加 100（和那支流程的 CODE 同一個算法）。
# 網頁版是合併前先匯出好、放在版本庫裡的，所以要先問好編號；重複執行結果一樣，合併之後才會變。
# 問不到（沒有網路）就用 web/version.json 裡上次的編號加一。用法（在 abendrot-godot 底下）：sh tools/next_version.sh
cd "$(dirname "$0")/.." || exit 1
Q="repos/RyouShiro0329/abendrot/actions/workflows/android-apk.yml/runs?per_page=1"
N=$(gh api "$Q" -q '.workflow_runs[0].run_number' 2>/dev/null) || N=
[ -n "$N" ] || N=$(curl -sf -m 15 "https://api.github.com/$Q" | python3 -c 'import json,sys; print(json.load(sys.stdin)["workflow_runs"][0]["run_number"])' 2>/dev/null) || N=
if [ -n "$N" ]; then echo $((101 + N)); else python3 -c 'import json; print(json.load(open("web/version.json")).get("code", 168) + 1)'; fi
