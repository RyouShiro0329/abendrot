#!/bin/sh
# 跑一場戰場檢查（run_all.sh 的 sim_moves 段用，平常不用自己叫）：sh tests/one_case.sh 名稱 測試檔 參數…
# 環境變數 SAVE＝存檔放哪裡、CASES＝輸出放哪裡。每一場用自己的存檔資料夾：中途紀錄（user://battle.json）同時跑會互相蓋掉
L=$1; F=$2; shift 2; mkdir -p "$SAVE/$L"; export XDG_DATA_HOME="$SAVE/$L"; T0=$(date +%s)
if [ "$F" = cut-short ]; then      # 打到一半真的把遊戲砍掉，再用同一份存檔開一次
	for C in "play --battle --nocine --at=-400,400 --grace=99 --calm" back; do timeout 360 godot --headless --fixed-fps 30 --path . -s tests/cut-short.gd -- --norotate --seed=3 --case=$C >> "$CASES/$L" 2>&1; done
else
	timeout 900 godot --headless --fixed-fps 30 --path . -s tests/$F.gd -- --norotate --battle --seed=3 "$@" > "$CASES/$L" 2>&1
	[ $? = 124 ] && [ -n "$LATE" ] && echo "逾時（900 秒）：$L" >> "$LATE"
fi
echo "$L $(( $(date +%s) - T0 ))" >> "$CASES.times"
