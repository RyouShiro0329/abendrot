#!/bin/sh
# 用法：record.sh 專案副本（裡面有 abendrot-godot/） 錄影資料夾 場面,場面 批次名稱 [record.gd 的路徑]
#   最後一個參數：錄舊版時指到新版的 record.gd，兩版才會演同一段
set -e
P=$1; O=$2; R=${5:-$P/workbench/tools/record.gd}; mkdir -p "$O"
printf '[display]\nwindow/size/viewport_width=800\nwindow/size/viewport_height=360\n' > "$P/abendrot-godot/override.cfg"
trap 'rm -f "$P/abendrot-godot/override.cfg"' EXIT INT TERM
POP=$3 OUT=$O xvfb-run -a -s "-screen 0 800x360x24" godot --path "$P/abendrot-godot" --rendering-driver opengl3 \
  --write-movie "$O/$4.avi" --fixed-fps 30 -s "$R" -- --norotate --battle --seed=3 --nocine --at=-660,660 --grace=999 --allopt --calm --vol=1 > "$O/$4.log" 2>&1
grep -E '^［|SCRIPT ERROR|戰場檢查' "$O/$4.log"
