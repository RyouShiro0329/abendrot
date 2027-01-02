#!/bin/sh
# 部署 Godot 版：提交、推送、開 PR、合併到 main（合併後 GitHub Actions 自動打包 APK 與 Windows 版）。
# 主人在對話裡同意部署、而且整套測試全部通過，才可以執行。
# 合併前會等 GitHub 的「可以合併」打勾（整套測過、之後只加紀錄的話約一分鐘；要重跑整套約 10 分鐘，請放背景）。沒過就停下來，PR 留著。
# 用法（倉庫根目錄）：sh tools/release/ship.sh 提交訊息檔 PR內文檔
#   提交訊息檔第一行就是 PR 標題；署名那幾行由當時的對話自己寫在兩個檔案最後面。
cd "$(dirname "$0")/../.." || exit 1
R=RyouShiro0329/abendrot; B=$(git branch --show-current)
[ -s "$1" ] && [ -s "$2" ] || { sed -n 2,6p "$0"; exit 1; }
[ -n "$B" ] && [ "$B" != main ] || { echo "要在開發分支上執行，現在是「$B」"; exit 1; }
git fetch -q origin main && git merge-base --is-ancestor origin/main HEAD || { echo "main 有新的內容，先合併進來、重新測過再部署"; exit 1; }
git add -A && git commit -q -F "$1" || exit 1
git push -q -u origin "$B" --force-with-lease || exit 1        # 上次合併後分支對齊過 main，所以只覆蓋已經合併的內容
N=$(gh api -X POST "repos/$R/pulls" -f title="$(head -1 "$1")" -f head="$B" -f base=main -F body=@"$2" --jq .number) || exit 1
H=$(git rev-parse HEAD); i=0; C=
while [ $i -lt 120 ]; do      # 最多等 40 分鐘
	C=$(gh api "repos/$R/commits/$H/check-runs?per_page=100" --jq '[.check_runs[] | select(.name == "可以合併" and .status == "completed")][0].conclusion // empty' 2>/dev/null)
	[ -n "$C" ] && break
	i=$((i + 1)); sleep 20
done
[ "$C" = success ] || { echo "PR $N 沒有通過「可以合併」（${C:-等不到結果}），沒有合併，PR 留著"; exit 1; }
M=$(gh api -X PUT "repos/$R/pulls/$N/merge" -f merge_method=merge --jq .merged 2>&1)
[ "$M" = true ] || { echo "PR $N 沒有合併成功：$M。分支保持原樣"; exit 1; }
git fetch -q origin main && git checkout -q -B "$B" origin/main && git push -q --force-with-lease origin "$B"
echo "PR $N 已合併，main＝$(git rev-parse HEAD)"
