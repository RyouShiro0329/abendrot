#!/bin/sh
# 部署 Godot 版：提交、推送、開 PR、合併到 main（合併後 GitHub Actions 自動打包 APK 與 Windows 版，GitHub Pages 自動更新網頁版）。
# 主人在對話裡同意部署、而且整套測試全部通過，才可以執行。
# 用法（倉庫根目錄）：sh tools/release/ship.sh 提交訊息檔 PR內文檔
#   提交訊息檔第一行就是 PR 標題；署名那幾行由當時的對話自己寫在兩個檔案最後面。
cd "$(dirname "$0")/../.." || exit 1
R=RyouShiro0329/abendrot; B=$(git branch --show-current)
[ -s "$1" ] && [ -s "$2" ] || { sed -n 2,5p "$0"; exit 1; }
[ -n "$B" ] && [ "$B" != main ] || { echo "要在開發分支上執行，現在是「$B」"; exit 1; }
git add -A && git commit -q -F "$1" || exit 1
git push -q -u origin "$B" --force-with-lease || exit 1        # 上次合併後分支對齊過 main，所以只覆蓋已經合併的內容
N=$(gh api -X POST "repos/$R/pulls" -f title="$(head -1 "$1")" -f head="$B" -f base=main -F body=@"$2" --jq .number) || exit 1
sleep 4
M=$(gh api -X PUT "repos/$R/pulls/$N/merge" -f merge_method=merge --jq .merged 2>&1)
[ "$M" = true ] || { echo "PR $N 沒有合併成功：$M。分支保持原樣"; exit 1; }
git fetch -q origin main && git checkout -q -B "$B" origin/main && git push -q --force-with-lease origin "$B"
echo "PR $N 已合併，main＝$(git rev-parse HEAD)"
