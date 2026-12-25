#!/bin/sh
# 遊戲內更新的下載流程（scripts/ui/apk_updater.gd）：在本機開一個小伺服器假裝是發行頁，讓遊戲從標題畫面自動下載。
# 測三種情況：一、正常——下載完大小與檢查碼都對，game.pck 與 meta.json 就位；二、檔案內容被換過（檢查碼不符）——不能留下 game.pck；
# 三、伺服器上沒有檔案（下載中斷）——同樣不能留下東西。用法：sh tests/update-download.sh（在 abendrot-godot 底下；run_all.sh 會跑）
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d); PORT=8765; FAIL=0
U="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/$(grep '^config/name=' project.godot | cut -d'"' -f2)/update"
head -c 3000000 /dev/urandom > "$W/game.pck"
SHA=$(sha256sum "$W/game.pck" | cut -d' ' -f1)
json() { printf '{"code":999,"name":"9.9.9","shell":1,"pack":{"size":%s,"sha256":"%s"}}\n' "$1" "$2" > "$W/update.json"; }
(cd "$W" && python3 -m http.server $PORT --bind 127.0.0.1 >/dev/null 2>&1) & SRV=$!
sleep 1
run() { rm -rf "$U"; OUT=$(timeout 120 godot --headless --path . --quit-after 500 -- --checkupdate --updateurl=http://127.0.0.1:$PORT/ --updateshell=1 --updatelocal=100 --autoupdate 2>&1 | grep "更新］"); }
say() { if [ "$1" = 1 ]; then echo "通過 $2"; else echo "失敗 $2　（$OUT）"; FAIL=1; fi; }

json 3000000 "$SHA"; run
[ -f "$U/game.pck" ] && [ "$(sha256sum "$U/game.pck" | cut -d' ' -f1)" = "$SHA" ] && grep -q '"code":999' "$U/meta.json" 2>/dev/null && [ ! -e "$U/game.pck.part" ] && echo "$OUT" | grep -q "下載完成" && R=1 || R=0
say $R "遊戲內更新：下載完成，資料包與說明檔就位、內容一致"

json 3000000 "0000000000000000000000000000000000000000000000000000000000000000"; run
[ ! -e "$U/game.pck" ] && [ ! -e "$U/meta.json" ] && [ ! -e "$U/game.pck.part" ] && echo "$OUT" | grep -q "檢查碼不符" && R=1 || R=0
say $R "遊戲內更新：檔案內容不對（檢查碼不符）時不留下任何東西"

json 2999999 "$SHA"; run
[ ! -e "$U/game.pck" ] && [ ! -e "$U/game.pck.part" ] && echo "$OUT" | grep -q "大小不對" && R=1 || R=0
say $R "遊戲內更新：檔案大小不對時不留下任何東西"

json 3000000 "$SHA"; rm "$W/game.pck"; run
[ ! -e "$U/game.pck" ] && [ ! -e "$U/game.pck.part" ] && echo "$OUT" | grep -q "失敗" && R=1 || R=0
say $R "遊戲內更新：伺服器上沒有檔案（下載中斷）時不留下任何東西"

kill $SRV 2>/dev/null; rm -rf "$W" "$U"
[ $FAIL = 0 ] && echo "更新下載 全部通過" || echo "更新下載 有項目失敗"
exit $FAIL
