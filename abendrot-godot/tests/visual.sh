#!/bin/sh
# 畫面比對：固定幾個鏡位各拍一張，和 tests/golden/ 的基準圖比，不同的像素超過 0.2% 就列出來。
# **只是提醒，不算測試失敗**（主人 2026-12-21：很多畫面還不是最終的樣子，卡太緊反而礙事）。看到「不同」要去看差異圖，
# 確認是不是這次本來就要改的；不是的話就是改壞了。只有拍不到圖才算失敗。
# 用法：sh tests/visual.sh            比對（新圖與差異圖放在不進倉庫的 data/visual/，差異圖上桃紅色的地方就是不同）
#       sh tests/visual.sh --update   畫面是故意改的、而且看過新圖沒問題，就用這個更新基準圖
# 為什麼要有：規則和模擬測試全過，畫面還是可能整個錯掉（2026-12-21 模型的板縫、鉚釘、鏽斑全部沒畫，是主人用眼睛發現的）。
# 基準圖不看介面上的訊息條（--nohud），也不用本機存檔。開始畫面的封面有會動的雨，每次拍都不同，所以不在清單裡。
# 需要 xvfb-run（要真的算繪，不開畫面的模式拿不到影像）。同一台機器上拍兩次是一模一樣的；換了顯示驅動可能有極少數像素不同，所以留 0.2%。
cd "$(dirname "$0")/.." || exit 1
MODE=$1; G=tests/golden; O=data/visual; LIMIT=0.002
mkdir -p $G $O
# 存檔放到臨時資料夾：選單上的功勳、補給券與座機的改裝都跟著存檔走，用本機的存檔拍出來每台機器都不一樣
SAVE=$(mktemp -d); export XDG_DATA_HOME=$SAVE
# 名稱|參數（戰場鏡位一律不畫介面、固定亂數種子、不演登陸過場）
LIST='
unit_tiger|--frames=60 --allopt --zoom=0.6 --near=m_tg
unit_train|--frames=60 --allopt --zoom=0.6 --near=m_tz
unit_plane|--frames=60 --allopt --zoom=0.6 --near=m_tv
unit_flak88|--frames=60 --allopt --zoom=0.6 --near=flak88
unit_casemate_mirrored|--frames=60 --allopt --zoom=0.6 --near=c677
unit_casemate|--frames=60 --allopt --zoom=0.6 --near=h669
unit_m272|--frames=60 --allopt --zoom=0.6 --near=m272
unit_hangar|--frames=60 --allopt --zoom=0.6 --near=Flugzeughalle
scene_village|--frames=90 --at=100,610 --orbit=0 --nofoes
scene_beach|--frames=90 --at=-60,-780 --orbit=0 --nofoes
scene_inland|--frames=90 --at=-284,-60 --orbit=0.8 --nofoes
menu_home|--menu=home
menu_loadout|--menu=loadout
menu_sortie|--menu=sortie
menu_settings|--menu=settings
menu_talents|--menu=talents --ownall
menu_book|--menu=book --unit=grabwaechter
skin_cockpit|--menu=talents --ownall --skin=cockpit
skin_paper|--menu=book --unit=grabwaechter --skin=paper
'
one() {   # 拍一個鏡位並比對，結果寫進自己的檔案（同時拍好幾個，最後照順序印）
	rm -f $O/$NAME.png
	# shellcheck disable=SC2086
	xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --fixed-fps 30 --rendering-driver opengl3 --resolution 712x320 -- --shot=$O/$NAME.png --nohud --seed=3 --grace=99 --nocine $ARGS >/dev/null 2>&1
	if [ ! -f $O/$NAME.png ]; then echo "失敗 畫面 $NAME：沒有拍到"; return; fi
	if [ "$MODE" = "--update" ]; then cp $O/$NAME.png $G/$NAME.png; echo "更新 $NAME"; return; fi
	if [ ! -f $G/$NAME.png ]; then echo "不同 畫面 $NAME：沒有基準圖（先跑 --update）"; return; fi
	R=$(godot --headless --path . -s tests/visual_diff.gd -- $G/$NAME.png $O/$NAME.png $O/$NAME.diff.png 2>&1 | grep "^比對")
	P=$(echo "$R" | cut -d' ' -f2)
	if python3 -c "import sys; sys.exit(0 if float('$P' or 9) <= $LIMIT else 1)" 2>/dev/null; then echo "一致 畫面 $NAME"; rm -f $O/$NAME.diff.png
	else echo "不同 畫面 $NAME：不同的像素比例 $P（看 $O/$NAME.png 與 $O/$NAME.diff.png）"; fi
}
# 每一幀固定算 1/30 秒，機器忙也不影響畫面，所以同時拍 JOBS 個（預設 2 個）
N=0; PIDS=
echo "$LIST" > "$SAVE/list"
while IFS='|' read -r NAME ARGS; do
	[ -z "$NAME" ] && continue
	one > "$SAVE/out.$NAME" & PIDS="$PIDS $!"; N=$((N + 1))
	# shellcheck disable=SC2086
	[ $((N % ${JOBS:-2})) = 0 ] && { wait $PIDS; PIDS=; }
done < "$SAVE/list"
wait
while IFS='|' read -r NAME ARGS; do [ -n "$NAME" ] && cat "$SAVE/out.$NAME"; done < "$SAVE/list" > "$SAVE/all"
cat "$SAVE/all"; BAD=$(grep -c "^失敗" "$SAVE/all")
rm -rf "$SAVE"
[ "$BAD" = 0 ]
