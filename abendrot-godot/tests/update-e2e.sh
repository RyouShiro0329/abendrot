#!/bin/sh
# 遊戲內更新從頭到尾實際跑一次（主人 2026-12-23）：用匯出的執行檔當成「裝在手機上的舊版」，放上新版的更新包，看開機後是不是新版。
# Android 上沒辦法自動測，所以用同一個引擎的 Linux 版做同樣的事——開機程式（scripts/boot/boot.gd）與掛更新包的機制是同一套。
# 新版是在專案的暫存副本裡做的（多一個新的類別、標題畫面會叫它），不動到工作目錄的程式。
# 檢查：一、沒有更新包是舊版；二、放上更新包後是新版，而且認得新版才有的類別；三、再開一次還是新版；
#       四、更新包內容壞掉會被丟掉；五、之後開機回到舊版、沒有錯誤；六、更新包比內建的舊不會被採用。
# 用法：sh tests/update-e2e.sh（在 abendrot-godot 底下；run_all.sh 會跑）。需要 Linux 匯出範本，沒有就略過並說明。
cd "$(dirname "$0")/.." || exit 1
T="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$(godot --version | cut -d. -f1-3).stable/linux_release.x86_64"
[ -f "$T" ] || { echo "略過 遊戲內更新的實際開機測試：沒有 Linux 匯出範本（$T）"; exit 0; }
W=$(mktemp -d); FAIL=0
U="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/$(grep '^config/name=' project.godot | cut -d'"' -f2)/update"
trap 'rm -rf "$W" "$U"; rm -f apk_version.json' EXIT
say() { if [ "$1" = 1 ]; then echo "通過 $2"; else echo "失敗 $2　（$OUT）"; FAIL=1; fi; }
# 舊版：直接從工作目錄匯出，版本號 201
printf '{"code":201,"name":"old"}\n' > apk_version.json
mkdir -p "$W/old" && godot --headless --path . --export-release Linux "$W/old/game.x86_64" >/dev/null 2>&1
rm -f apk_version.json
[ -s "$W/old/game.pck" ] || { echo "失敗 遊戲內更新的實際開機測試：舊版匯出失敗"; exit 1; }
# 新版：專案的副本，多一個類別，標題畫面印出它
mkdir -p "$W/new" && tar -c --exclude=./android --exclude=./data --exclude=./web --exclude=./node_modules --exclude=./android-plugin . | tar -x -C "$W/new"
printf 'class_name UpdateProbe\nextends RefCounted\nstatic func hello() -> String:\n\treturn "新類別可以用"\n' > "$W/new/scripts/dev/update_probe.gd"
python3 - "$W/new/scripts/ui/title_screen.gd" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
a = "\tApkUpdater.confirm_boot()"
assert a in s
open(p, 'w', encoding='utf-8').write(s.replace(a, '\tprint("［探測］", UpdateProbe.hello(), "　", FileAccess.get_file_as_string("res://apk_version.json").strip_edges())\n' + a, 1))
PY
printf '{"code":202,"name":"new"}\n' > "$W/new/apk_version.json"
godot --headless --path "$W/new" --import >/dev/null 2>&1
godot --headless --path "$W/new" --export-pack Linux "$W/new.pck" >/dev/null 2>&1
[ -s "$W/new.pck" ] || { echo "失敗 遊戲內更新的實際開機測試：新版資料包匯出失敗"; exit 1; }
SHELL_N=$(sed -n 's/^const SHELL := \([0-9]*\).*/\1/p' scripts/boot/boot.gd)      # 更新包要標成這一代 App 本體用的才會被採用
SIZE=$(stat -c %s "$W/new.pck")
boot() { OUT=$(cd "$W/old" && timeout 270 ./game.x86_64 --headless --quit-after 240 2>&1 | grep -E "探測］|SCRIPT ERROR|Parse Error" | head -4 | tr '\n' ' '); }
place() { rm -rf "$U"; mkdir -p "$U"; cp "$W/new.pck" "$U/game.pck"; printf '{"code":%s,"name":"new","shell":%s,"size":%s,"sha256":"x"}' "$1" "$SHELL_N" "$SIZE" > "$U/meta.json"; }

rm -rf "$U"; boot
[ -z "$OUT" ] && R=1 || R=0; say $R "遊戲內更新（實際開機）：沒有更新包時是內建的舊版"
place 202; boot
echo "$OUT" | grep -q "新類別可以用.*\"code\":202" && ! echo "$OUT" | grep -q "ERROR" && [ ! -e "$U/boot_pending" ] && R=1 || R=0
say $R "遊戲內更新（實際開機）：放上更新包後開起來是新版，認得新版才有的類別，並確認開機成功"
boot
echo "$OUT" | grep -q "\"code\":202" && [ -f "$U/game.pck" ] && R=1 || R=0; say $R "遊戲內更新（實際開機）：再開一次還是新版"
head -c "$SIZE" /dev/urandom > "$U/game.pck"; boot
[ ! -e "$U/game.pck" ] && [ ! -e "$U/meta.json" ] && ! echo "$OUT" | grep -q "探測" && R=1 || R=0
say $R "遊戲內更新（實際開機）：更新包內容壞掉會被丟掉（$(cat "$U/last_error.txt" 2>/dev/null)），照樣開得起來"
boot
[ -z "$OUT" ] && R=1 || R=0; say $R "遊戲內更新（實際開機）：丟掉之後回到內建的舊版，沒有錯誤"
place 201; boot
[ ! -e "$U/game.pck" ] && ! echo "$OUT" | grep -q "探測" && R=1 || R=0
say $R "遊戲內更新（實際開機）：更新包沒有比內建的新就不採用"
[ $FAIL = 0 ] && echo "更新實際開機 全部通過" || echo "更新實際開機 有項目失敗"
exit $FAIL
