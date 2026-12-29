#!/bin/sh
# 部署後核對：等三個自動流程跑完，再確認 APK、更新包、Windows 版、網頁版真的都是這一版。約 5～15 分鐘，請在背景跑。
# 用法（倉庫根目錄）：sh tools/release/check.sh main的提交編號 [截圖存哪裡.png]
cd "$(dirname "$0")/../.." || exit 1
R=RyouShiro0329/abendrot; SHA=$(git rev-parse --verify -q "$1^{commit}") || { sed -n 2,3p "$0"; exit 1; }      # 短編號查不到流程，換成完整的
BAD=0; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
say() { if [ "$1" = "$2" ]; then echo "通過 $3：$1"; else echo "失敗 $3：$1，應該是 $2"; BAD=1; fi; }
i=0
while [ $i -lt 90 ]; do
	RUNS=$(gh api "repos/$R/actions/runs?per_page=20&head_sha=$SHA" --jq '.workflow_runs[] | "\(.name)\t\(.status)\t\(.conclusion)\t\(.run_number)"' 2>&1)
	[ "$(echo "$RUNS" | grep -c completed)" -ge 3 ] && break
	i=$((i + 1)); sleep 20
done
echo "$RUNS"
[ "$(echo "$RUNS" | grep -c 'completed.success')" -ge 3 ] || { echo "失敗 自動流程沒有全部成功"; exit 1; }
CODE=$((100 + $(echo "$RUNS" | grep APK | cut -f4)))
json() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1]))
for k in sys.argv[2].split("."): d=d[k]
print(d)' "$1" "$2"; }
L=https://github.com/$R/releases/download/apk-latest
for f in update.json apk_version.json game.pck; do curl -fsSL -o "$W/$f" "$L/$f" || { echo "失敗 下載 $f"; exit 1; }; done
say "$(json "$W/update.json" code)" $CODE "更新說明檔的版本"
say "$(json "$W/apk_version.json" code)" $CODE "APK 的版本"
say "$(json "$W/update.json" shell)" "$(sed -n 's/^const SHELL := \([0-9]*\).*/\1/p' abendrot-godot/scripts/boot/boot.gd)" "App 本體代號（不同就要重裝 APK）"
say "$(sha256sum "$W/game.pck" | cut -d' ' -f1)" "$(json "$W/update.json" pack.sha256)" "更新包的檢查碼"
for t in apk-latest win-latest; do gh api "repos/$R/releases/tags/$t" --jq '.name, (.assets[] | "  \(.name)  \(.size)  \(.updated_at)")'; done
P=https://ryoushiro0329.github.io/abendrot/abendrot-godot/web
curl -fsSL -o "$W/web.json" "$P/version.json?x=$SHA"; curl -fsSL -o "$W/web.pck" "$P/index.pck?x=$SHA"
say "$(json "$W/web.json" code)" $CODE "網頁版的版本"
say "$(sha256sum "$W/web.pck" | cut -d' ' -f1)" "$(git show "$SHA:abendrot-godot/web/index.pck" | sha256sum | cut -d' ' -f1)" "網頁版的資料包和倉庫一致"
if [ -n "$2" ]; then OUT=$(node tools/release/webcheck.mjs "$2"); say "$OUT" "錯誤 0 []" "網頁版實際打開"; fi
[ $BAD = 0 ] && echo "核對 全部通過，第 $CODE 版" || echo "核對 有問題"
exit $BAD
