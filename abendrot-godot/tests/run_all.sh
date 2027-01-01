#!/bin/sh
# Godot 版回歸測試。用法：sh abendrot-godot/tests/run_all.sh        需要 godot（4.7.2）、node、playwright、python3、xvfb-run
#   sh tests/run_all.sh 段名…     只跑其中幾段（rules sim_rules sim_zone sim_moves menu book update_web visual）
# 一、rules 規則與資料檢查   二、sim_rules／sim_zone 戰場模擬（不開畫面，看戰場訊息）   sim_moves 敵軍動作、支援機、戰場設定（直接讀單位狀態）   menu 選單操作與滑動   book 戰地百科逐台檢查
# 三、update_web 遊戲內更新與網頁版（匯出後用瀏覽器跑：冒煙、直拿、匯入舊版進度）   四、visual 特效看不看得到（tests/fx-look.gd）、履帶與輪子的著色器（tests/rolling.gd --gpu）、敵人命中螢幕不能變（tests/foe-screen.gd）、畫面比對（固定鏡位和基準圖比，只提醒不算失敗，見 visual.sh）
# 各段彼此獨立，分兩輪同時跑：第一輪是照固定步長算的（模擬、畫面比對），機器忙也不影響結果；
# 第二輪是看真實時間的（觸控、瀏覽器），只同時跑兩段，免得太忙造成假失敗。每段的輸出先存起來，最後照順序印。
# 不包含 web-cloud.mjs（會讀寫正式的 Firebase 專案，只在主人同意時另外跑）。
cd "$(dirname "$0")/.." || exit 1
FREE=$(df -Pm "${TMPDIR:-/tmp}" | awk 'NR==2{print $4}')      # 空間不夠時匯出會失敗，看起來像遊戲壞掉（2026-12-29 發生過）
[ "$FREE" -gt 2000 ] || { echo "失敗 磁碟只剩 $FREE MB，至少要 2000 MB 才能測。先清空間再跑"; exit 1; }
TMPDIR=$(mktemp -d); export TMPDIR; trap 'rm -rf "$TMPDIR"' EXIT; trap 'exit 1' INT TERM      # 暫存檔都放這裡，跑完一起清掉
FAIL=0
say() { echo; echo "== $1 =="; }
need() { if echo "$OUT" | grep -q -e "$1"; then echo "通過 $2"; else echo "失敗 $2"; FAIL=1; fi; }
# 每一段用自己的臨時存檔（同時跑才不會互相蓋掉，也不受這台機器上玩過的進度影響）；匯出範本要連過去才找得到
own_save() { D=${XDG_DATA_HOME:-$HOME/.local/share}/godot; SAVE=$(mktemp -d); mkdir -p "$SAVE/godot"; for x in export_templates keystores; do [ -e "$D/$x" ] && ln -s "$D/$x" "$SAVE/godot/$x"; done; export XDG_DATA_HOME="$SAVE"; }
# --fixed-fps 30：每一幀固定算 1/30 秒，不開畫面時才不會因為跑太快而幾乎沒有經過遊戲時間
sim() { OUT=$(timeout 300 godot --headless --fixed-fps 30 --path . -- --shot=/dev/null --log "$@" 2>&1); if echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "失敗 有程式錯誤："; echo "$OUT" | grep -A2 "SCRIPT ERROR" | head -6; FAIL=1; fi; }


rules() {
say "一、規則與資料檢查"
godot --headless --path . --import >/dev/null 2>&1
OUT=$(godot --headless --path . -s tests/checks.gd 2>&1); echo "$OUT" | grep -E "^(通過|失敗|全部通過|有 )"
echo "$OUT" | grep -q "^全部通過" || FAIL=1
OUT=$(timeout 60 godot --headless --path . -s tests/glyphs.gd 2>&1); echo "$OUT" | grep -E "^字型 失敗|SCRIPT ERROR"
if echo "$OUT" | grep -q "字型檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 介面字型沒有缺字（程式與資料用到的中文字和全形標點，三個字型都有）"; else echo "失敗 介面字型缺字"; FAIL=1; fi
OUT=$(timeout 120 godot --headless --path . -s tests/shop.gd -- --norotate --menu=loadout 2>&1); echo "$OUT" | grep -E "^整備 失敗|SCRIPT ERROR"
if echo "$OUT" | grep -q "^整備檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 整備頁點了只看、按鍵才買（$(echo "$OUT" | grep -c "^整備 通過") 項）"; else echo "失敗 整備頁點了只看、按鍵才買"; FAIL=1; fi
OUT=$(timeout 120 godot --headless --path . -s tests/talent-page.gd -- --norotate --menu=talents 2>&1); echo "$OUT" | grep -E "^天賦頁 失敗|SCRIPT ERROR"
if echo "$OUT" | grep -q "^天賦頁檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 天賦頁每個天賦都看得到、不重疊（$(echo "$OUT" | grep -c "^天賦頁 通過") 項）"; else echo "失敗 天賦頁排版"; FAIL=1; fi
OUT=$(timeout 120 godot --headless --path . -s tests/skins.gd -- --norotate --menu=home 2>&1); echo "$OUT" | grep -E "^風格 失敗|SCRIPT ERROR"
if echo "$OUT" | grep -q "^風格檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 每一頁都能自選介面風格，字不超出、按鍵不重疊（$(echo "$OUT" | grep -c "^風格 通過") 項）"; else echo "失敗 介面風格"; FAIL=1; fi
OUT=$(timeout 60 godot --headless --path . -s tests/thumbs.gd -- --norotate --menu=loadout 2>&1); echo "$OUT" | grep -E "^縮圖 失敗|SCRIPT ERROR" | head -4
if echo "$OUT" | grep -q "^縮圖檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 百科、整備、天賦每一格都有圖（$(echo "$OUT" | grep -c "^縮圖 通過") 項）"; else echo "失敗 縮圖或圖示有缺"; FAIL=1; fi
OUT=$(timeout 120 godot --headless --path . -s tests/rolling.gd 2>&1); echo "$OUT" | grep -E "^履帶 失敗|SCRIPT ERROR" | head -8
if echo "$OUT" | grep -q "^履帶檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 會移動的車輛與列車，履帶和輪子都照車速轉（$(echo "$OUT" | grep -c "^履帶 通過") 項）"; else echo "失敗 履帶與輪子"; FAIL=1; fi
OUT=$(timeout 60 godot --headless --path . -s tests/triple-gun.gd 2>&1); echo "$OUT" | grep -E "^三聯砲 失敗|SCRIPT ERROR" | head -8
if echo "$OUT" | grep -q "^三聯砲檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 三叉戟的三根砲依序後座與裝填（$(echo "$OUT" | grep -c "^三聯砲 通過") 項）"; else echo "失敗 三叉戟的三聯砲"; FAIL=1; fi
OUT=$(timeout 60 godot --headless --path . -s tests/hud-layout.gd 2>&1); echo "$OUT" | grep -E "^按鍵重疊 失敗|SCRIPT ERROR" | head -8
if echo "$OUT" | grep -q "^按鍵重疊 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 戰場按鍵互不重疊$(echo "$OUT" | grep -o "（[0-9]* 種排法）")"; else echo "失敗 戰場按鍵互相壓到"; FAIL=1; fi
for F in 60 12; do
	OUT=$(timeout 60 godot --headless --fixed-fps $F --path . -s tests/fx-gait.gd 2>&1); echo "$OUT" | grep -E "^特效步態 失敗|SCRIPT ERROR"
	if echo "$OUT" | grep -q "^特效步態檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 特效與步態，每秒 $F 幀（$(echo "$OUT" | grep -c "^特效步態 通過") 項）"; else echo "失敗 特效與步態，每秒 $F 幀"; FAIL=1; fi
done
}

sim_rules() {
say "二、戰場模擬：基本規則"
sim --at=-20,-800 --orbit=0 --walk=5.4 --frames=800 --nofoes
Z=$(echo "$OUT" | grep -o "座機位置 ([^)]*" | sed 's/.*, //'); echo "從灘頭往北走，停在 z=$Z（海堤前，應在 -732～-722）"
python3 -c "import sys; z=float('$Z' or 0); sys.exit(0 if -732 <= z <= -722 else 1)" && echo "通過 海堤擋得住座機" || { echo "失敗 海堤擋不住座機"; FAIL=1; }
sim --at=-468,-212 --orbit=0 --walk=5.4 --frames=600 --nofoes
need "推倒樹籬" "硬擠可以推倒樹籬"
# 迎面打戰車約兩成五打不穿，只看幾組亂數會被運氣左右：第 157、158 版各跑 42 組，擊毀 41 與 39 場；同一組亂數下兩版每一發都相同，
# 只是特效多用一個亂數，後面就整串錯開（2026-12-26，原本只抽三場、要兩場，剛好抽到兩組倒楣的）。所以固定抽 12 場：
# 至少 9 場擊毀，而且每場 14 發、合計至少 120 發打在敵人身上（擊穿、跳彈、未擊穿都算）
DUEL=$(mktemp -d)
for K in 1 2 3; do (for R in $K $((K + 3)) $((K + 6)) $((K + 9)); do mkdir -p "$SAVE/duel$R"; XDG_DATA_HOME="$SAVE/duel$R" timeout 300 godot --headless --fixed-fps 30 --path . -- --shot=/dev/null --log --at=-110,-530 --orbit=0 --fire --frames=700 --grace=99 --seed=$R > "$DUEL/$R" 2>&1; done) & done; wait
OUT=$(cat "$DUEL"/*)
KILLS=$(grep -l "擊毀\|喪失戰鬥能力" "$DUEL"/* | wc -l); HITS=$(echo "$OUT" | grep -c "戰場］\(跳彈\|未擊穿\|無法擊穿\|致命一擊\|-[0-9]\)")
if echo "$OUT" | grep -q "SCRIPT ERROR" || [ "$(echo "$OUT" | grep -c "座機位置")" != 12 ]; then echo "失敗 打戰車的 12 場有程式錯誤或沒跑完"; FAIL=1; fi
if [ $KILLS -ge 9 ]; then echo "通過 主砲連續射擊能擊毀戰車（12 場裡 $KILLS 場）"; else echo "失敗 主砲連續射擊能擊毀戰車（12 場裡 $KILLS 場）"; FAIL=1; fi
if [ $HITS -ge 120 ]; then echo "通過 鎖定戰車打得中（168 發中 $HITS 發）"; else echo "失敗 鎖定戰車打得中（168 發中 $HITS 發）"; FAIL=1; fi
rm -rf "$DUEL"
need "-[0-9]" "擊穿時有傷害數字"
sim --frames=2600 --seed=3            # 開場先演約 71 秒的登陸過場，再加 6 秒保護時間（火網提示在第 2250 格之前出現）
need "海岸砲正在打登陸艇" "登陸過場：海岸砲會打登陸艇"
need "布雷瓦勒戰役　開始" "登陸過場演完會交出操作"
need "潮間帶在預先標定的火網裡" "登陸時出現灘頭火網提示"
sim --at=-330,-120 --orbit=0 --frames=1100 --grace=0 --seed=3 --report
need "砲擊落點" "座標被回報時重砲陣地會砲擊"
need "換位置" "Opel 卡車打完一個彈夾會換位置"
sim --at=-60,-535 --orbit=0 --frames=400 --grace=99 --seed=3 --fire --backfire --mod=armR:c88,amR:heavy,armL:rkt,back:how,ad:both
need "右臂彈 1[0-9] " "88 長砲管有開火（20 發裡用掉幾發）"
sim --at=-60,-535 --orbit=0 --frames=300 --grace=99 --seed=3 --free --fire
need "右臂彈 5[0-9] " "自由瞄準時主砲能開火"
sim --at=-60,-535 --orbit=0 --frames=300 --grace=99 --seed=3 --ownall --carry=L --smoke --mod=sup:smoke,muz:brake,skirt:mesh,kit:cz,hyd:quiet
need "煙幕　剩 1" "煙霧彈可以放，剩 1 次"
need "被發現倍率 0.968" "砲口制退器與低噪音液壓泵改變被發現距離（1.1×0.88）"
need "legR 224/224" "腿耐久算進捷系套件（160×1.25×1.12）"
need "物資 L" "任務物資帶上戰場"
sim --at=-60,-535 --orbit=0 --frames=300 --grace=0 --seed=3 --event=supply
need "友軍空投補給箱已降落" "隨機事件會發生（補給空投）"
sim --at=-150,625 --orbit=0 --frames=900 --grace=0 --seed=3 --calm
need "中了埋伏！林道伏擊組開火" "走進埋伏會被伏擊"
sim --at=-190,-350 --orbit=0 --frames=900 --grace=0 --seed=3 --calm
need "後撤" "誘餌小隊交戰後先後撤"
sim --near=c677 --probe --frames=20
need "［外形］\.\{16\}##\." "側射砲廓朝 +x 時整座鏡像，命中外形也跟著（翼牆在 +x 側）"
sim --at=-30,-740 --orbit=0 --frames=60 --grace=99 --seed=3 --tapfoe --look=0,-900
need "［點選］.*成功" "點一下畫面上的敵人會換成鎖定它"
need "俯角修正 -1.6" "往上拖畫面可以把鏡頭壓到最低、再抬頭（照舊版 -1.6）"
sim --editlayout --frames=60
need "座機位置" "按鍵配置的編輯模式能啟動（沒有程式錯誤）"
}

sim_zone() {
say "二、戰場模擬：布雷瓦勒戰區的機制、瞄準"
sim --at=-30,-740 --orbit=0 --frames=900 --grace=0 --seed=3 --allopt --nocine
need "發現目標" "敵方會發現座機"
need '"電報": [1-9]' "敵方無線電會用摩斯電碼通報"
need "車體 -\|跳彈 -\|未擊穿 -\|爆風" "敵方開火會打到座機"
sim --at=-172.0,-807.4 --orbit=0 --walk=5.4 --frames=240 --grace=99 --calm --nocine
need "踩到地雷" "地雷會爆（位置由地圖資料給）"
sim --at=-30,-600 --orbit=0 --frames=900 --grace=99 --nofoes --nocine --support=bomb
need "轟炸已完成" "友軍轟炸機會飛到目標格投彈"
sim --at=-30,-700 --orbit=0 --frames=900 --grace=0 --seed=3 --nocine --raid
need "空襲機隊來襲" "機場空襲會來"
sim --at=-30,-700 --orbit=0 --frames=900 --grace=0 --seed=3 --nocine --raid=geier
need "俯衝轟炸" "禿鷲會俯衝投彈"
sim --at=281,-204.1 --orbit=1.5708 --walk=5.4 --frames=330 --grace=99 --calm --nofoes --nocine --trace
need "座機走上橋面" "橋面站得上去（橋下是挖空的河道）"
need "過橋了，到了對岸" "橋走得過去"
sim --at=-30,-500 --orbit=0 --frames=200 --grace=99 --calm --nofoes --nocine --trace
need "縮圈 1.00" "瞄準：站穩不動時散布圈縮到最小"
sim --at=-30,-500 --orbit=0 --walk=5.4 --frames=200 --grace=99 --calm --nofoes --nocine --trace
need "縮圈 2.30" "瞄準：全速走路時散布圈變大"
sim --at=-30,-700 --orbit=0 --frames=200 --grace=99 --nocine --seed=3 --trace
need "穿深指示 [123]" "瞄準：鎖定敵人時有穿深指示"
sim --at=-246,-722 --orbit=0.1 --scope=4 --walk=5.4 --frames=200 --grace=99 --calm --nofoes --nocine --trace
need "瞄準鏡 4.0 倍" "瞄準鏡：進得去、倍率正確"
need "縮圈 2.9" "瞄準鏡：在瞄準鏡裡走路散布更大"
sim --at=-246,-722 --orbit=0.1 --free --wheel=11 --frames=130 --grace=99 --calm --nofoes --nocine --trace
need "瞄準鏡 3.0 倍" "電腦：自由瞄準滾輪拉近到底再滾一格就進瞄準鏡"
sim --at=-246,-722 --orbit=0.1 --free --wheel=9 --frames=130 --grace=99 --calm --nofoes --nocine --trace
need "自由瞄準$" "電腦：還沒拉到底不會進瞄準鏡"
sim --at=-246,-722 --orbit=0.1 --free --touch --frames=130 --grace=99 --calm --nofoes --nocine --trace
need "自由瞄準　有瞄準鏡鍵" "手機：自由瞄準時有「瞄準鏡」鍵"
for R in 0 1 2 3; do sim --at=-246,-722 --orbit=0.1 --free --reticle=$R --frames=130 --grace=99 --calm --nofoes --nocine --trace; case $R in 1|3) need "自由瞄準　有距離鍵" "自由瞄準的分劃 $R（要裝定距離）：畫得出來、有距離鍵";; *) need "自由瞄準$" "自由瞄準的分劃 $R（固定）：畫得出來、沒有多的鍵";; esac; done
for R in 0 1 2 3; do sim --at=-246,-722 --orbit=0.1 --scope=4 --reticle=$R --range=125 --frames=130 --grace=99 --calm --nofoes --nocine --trace; case $R in 1|3) need "裝定 125 公尺　有距離鍵" "瞄準鏡分劃 $R（要裝定距離）：畫得出來、有距離鍵";; *) need "裝定 125 公尺$" "瞄準鏡分劃 $R（固定刻度）：畫得出來、沒有距離鍵";; esac; done
sim --at=-30,-500 --orbit=0 --frames=320 --grace=0 --seed=3 --nocine --wreck=油料 --event=reinf
need "林中油料堆棧已經摧毀" "油料堆棧打掉會公告"
need "［事件］這次沒有成立的事件" "油料被毀後裝甲增援來不了（改抽別的，不出聲）"
if echo "$OUT" | grep -q "裝甲增援從"; then echo "失敗 油料被毀後裝甲增援還是來了"; FAIL=1; fi
sim --at=-30,-500 --orbit=0 --frames=200 --grace=99 --calm --seed=3 --nocine --wreck=彈藥
need "採石場彈藥庫已經摧毀" "彈藥庫（場景物件）打掉會公告"
sim --at=-30,-500 --orbit=0 --frames=200 --grace=99 --calm --seed=3 --nocine --wreck=觀測所
need "失去觀測，砲擊變得不準" "觀測所打掉後砲兵陣地打不準"
sim --at=-30,-500 --orbit=0 --frames=200 --grace=99 --calm --seed=3 --nocine --wreck=砲兵連發電機
need "近砲兵陣地斷電停擺" "變電所打掉後近砲兵陣地停擺"
}

sim_moves() {
say "二、戰場模擬：敵軍動作、支援機、戰場設定、鎖定射擊"
# 直接讀單位的狀態來判斷（tests/battle_case.gd），分三批、每批三場同時跑
# 每一場用自己的存檔資料夾：中途紀錄（user://battle.json）同時跑會互相蓋掉
one_case() { L=$1; F=$2; shift 2; mkdir -p "$SAVE/$L"; XDG_DATA_HOME="$SAVE/$L" timeout 300 godot --headless --fixed-fps 30 --path . -s tests/$F.gd -- --norotate --battle --seed=3 "$@" > "$CASES/$L" 2>&1; }
# 打到一半真的把遊戲砍掉，再用同一份存檔開一次
cut_short() { mkdir -p "$SAVE/中途關掉"; for C in "play --battle --nocine --at=-400,400 --grace=99 --calm" back; do XDG_DATA_HOME="$SAVE/中途關掉" timeout 120 godot --headless --fixed-fps 30 --path . -s tests/cut-short.gd -- --norotate --seed=3 --case=$C >> "$CASES/中途關掉" 2>&1; done; }
CASES=$(mktemp -d)
one_case 觀測車雲梯 foe-moves --case=mast --nocine --at=-30,-600 --grace=0 --allopt --calm &
one_case 飛機墜落 foe-moves --case=crash --nocine --at=-30,-700 --grace=0 --raid=geier &
one_case 裝甲增援 foe-moves --case=reinf --nocine --at=-600,560 --grace=0 --calm --event=reinf &
wait
one_case 支援機部位 plane-parts --nocine --at=-400,440 --grace=999 &
one_case 自爆車名冊 swarm --part=map --nocine --grace=999 --calm &
one_case 自爆車衝來 swarm --part=rush --nocine --at=-400,440 --grace=0 &
one_case 自爆車一台一台爆 swarm --part=chain --nocine --at=-330,60 --grace=99 --calm &
one_case 自爆車找上友軍 swarm --part=ally --dz=0 &
wait
one_case 支援機 support-planes --nocine --at=-30,-600 --grace=99 --calm &
one_case 戰場設定 battle-pause --nocine --at=-30,-600 --grace=99 --calm &
one_case 自訂按鍵與滑鼠視角 keymap --nocine --at=-30,-600 --grace=99 --calm &
one_case 登陸掃射 foe-moves --case=landing &
wait
one_case 鎖定摩托車 aim-lock --part=moto --nocine --at=-400,400 --grace=0 --calm --allopt &
one_case 鎖定射擊 aim-lock --part=rest --nocine --at=-400,400 --grace=0 --calm --allopt &
one_case 被擋住提示 aim-block --nocine --at=-400,400 --grace=99 --calm --allopt &
one_case 鎖定散布 aim-spread --nocine --at=-400,400 --grace=99 --calm --allopt &
wait
one_case 登陸過場 landing-scene --case=scene --dz=0 &
one_case 登陸過場內容 landing-scene --case=story --dz=2 &
one_case 登陸艇退灘 landing-scene --case=leave --dz=1 &
one_case 戰艦支援登陸 landing-scene --case=navy --dz=1 &
one_case 海岸砲威脅 landing-scene --case=odds --nofoes &
wait
one_case 友軍戰車上岸 allied-tanks --case=drive --dz=0 &
one_case 友軍戰車上岸二 allied-tanks --case=drive --dz=2 &
one_case 友軍戰車挨打 allied-tanks --case=fight --dz=1 &
one_case 友軍三批援軍 allied-tanks --case=waves --dz=1 &
one_case 玩家的航道 allied-tanks --case=lanes --dz=1 &
one_case 登陸過場空戰 landing-scene --case=raid --dz=1 &
wait
one_case 友軍戰車推進 allied-tanks --case=push --dz=0 &
one_case 友軍戰車打雜魚 allied-tanks --case=small --dz=1 &
one_case 友軍的戰果 allied-tanks --case=credit --dz=1 &
wait
one_case 近看戰艦時跳過過場 landing-scene --case=skip --at_scene=rodney --dz=0 &
one_case 岸上跳過過場 landing-scene --case=skip --at_scene=shore --dz=1 &
one_case 艙內跳過過場 landing-scene --case=skip --at_scene=gate --dz=1 &
one_case 下船時跳過過場 landing-scene --case=skip --at_scene=walk --dz=2 &
one_case 敵機來襲時跳過過場 landing-scene --case=skip --at_scene=inbound --dz=1 &
one_case 空戰時跳過過場 landing-scene --case=skip --at_scene=chase --dz=0 &
wait
one_case 岸砲打過來時跳過過場 landing-scene --case=skip --at_scene=battery --dz=2 &
one_case 第二次齊射時跳過過場 landing-scene --case=skip --at_scene=again --dz=0 &
one_case 交還鏡頭時跳過過場 landing-scene --case=skip --at_scene=hand --dz=1 &
one_case 平常冒的煙 idle-smoke --nocine --at=-200,-640 --grace=99 --calm &
one_case 戰場規則 battle-rules --case=rules --nocine --at=-400,400 --grace=99 --calm --allopt &
one_case 灘頭規則 battle-rules --case=beach --nocine --at=-30,-600 --grace=99 --allopt &
one_case 觀測機 foe-moves --case=spotter --nocine --at=-100,-110 --grace=0 --calm --allopt &
wait
for P in ride fire recon; do one_case 列車砲$P rail-gun --part=$P --nocine --at=60,760 --grace=999 --allopt & done
wait
for P in place walk hit; do one_case 列車砲陣地$P gun-site --part=$P --nocine --at=60,760 --grace=999 --allopt & done
wait
for K in 0 1 2; do one_case 海岸砲台與觀測所place$K coast-site --part=place --site=$K --nocine --at=-440,-600 --grace=999 --calm --allopt & done
wait
for K in 0 1 2; do one_case 海岸砲台與觀測所walk$K coast-site --part=walk --site=$K --nocine --at=-440,-600 --grace=999 --calm --allopt & done
one_case 海岸砲台與觀測所hit coast-site --part=hit --site=0 --nocine --at=-440,-600 --grace=999 --calm --allopt &
wait
one_case 遠處掩體 far-cover --nocine --at=-400,400 --grace=99 --calm --nofoes &
one_case 天賦與改裝 upgrades --nocine --at=-400,400 --grace=99 --calm &
one_case 座機維修 repair --nocine --at=-400,400 --grace=999 --calm --allopt &
one_case 加掛裝甲 add-armor --nocine --at=-400,400 --grace=999 --calm --nofoes &
one_case 近距離武器near close-arms --part=near --mod=armR:sct,armL:flm,back:mrl --nocine --at=-440,360 --grace=999 --calm --allopt &
one_case 近距離武器pile close-arms --part=pile --mod=armR:pil,armL:flm --nocine --at=-440,360 --grace=999 --calm --allopt &
one_case 聲音 sound --nocine --at=60,760 --grace=999 --allopt &
one_case 按鍵配置編輯 layout-edit --nocine --editlayout &
wait
one_case 目標失去戰力 foe-down --nocine --at=-400,400 --grace=999 --calm --allopt &
one_case 打掉的是什麼 kill-text --nocine --at=-400,400 --grace=999 --calm --allopt &
one_case 樹倒下 tree-fall --nocine --at=-178,240 --grace=999 --calm &
one_case 敵砲挑部位 next-spot --nocine --at=-400,400 --grace=999 --calm --allopt &
one_case 地圖左右 map-side --nocine --at=-30,-600 --grace=999 --calm &
one_case 方位提示 pointers --nocine --nofoes --at=-400,400 --grace=999 --calm &
one_case 飛機殘骸 wreck --nocine --at=-400,-600 --grace=999 --calm &
one_case 結算與數據報告 debrief --nocine --at=-400,400 --grace=999 --calm --allopt &
cut_short &
wait
for P in church windmill ammo_bunker; do one_case 建築倒塌$P ruins --part=$P --nocine --at=-400,400 --grace=999 --calm & done
wait
for P in emp_c677,emp_h669,emp_r667 emp_m272,emp_mgb,emp_ost emp_fcp,emp_battgen,gefechtsstand; do one_case 碉堡倒塌$P ruins --part=$P --nocine --at=-400,400 --grace=999 --calm & done
wait
for P in flugzeughalle,radarstation emp_wach,emp_wachp treibstofflager,raketensilo; do one_case 碉堡倒塌$P ruins --part=$P --nocine --at=-400,400 --grace=999 --calm & done
wait
for P in act church windmill ammo_bunker; do one_case 聲音跟著動作$P sync --part=$P --nocine --at=-400,400 --grace=999 --calm --allopt & done
wait
for P in emp_c677,emp_h669,emp_r667 emp_m272,emp_mgb,emp_ost emp_fcp,emp_battgen,gefechtsstand; do one_case 聲音跟著動作$P sync --part=$P --nocine --at=-400,400 --grace=999 --calm --allopt & done
wait
for P in flugzeughalle,radarstation emp_wach,emp_wachp treibstofflager,raketensilo; do one_case 聲音跟著動作$P sync --part=$P --nocine --at=-400,400 --grace=999 --calm --allopt & done
wait
one_case 走不出來的地方 climb --nocine --nofoes --at=-400,400 --grace=999 --calm &
one_case 目標標記與點選 goal-marks --nocine --at=-400,400 --grace=999 --calm &
for P in walk use; do one_case 貼牆爆破$P demolition --part=$P --nocine --at=-400,400 --grace=999 --calm --allopt & done
wait
one_case 飛機打掉部位 air-break --nocine --nofoes --at=-400,288 --grace=999 --allopt &
one_case 雷達站天線 radar-set --nocine --nofoes --at=-400,330 --grace=999 --calm &
for P in c677,h669 r667 m272; do one_case 砲廓弱點$P weak-spot --part=$P --nocine --at=-400,400 --grace=999 --calm --allopt & done
wait
for P in fmg,tbmg,fv38,flak88 pak40,tbr35 pak43,c677,h669,r667 sfh; do one_case 露天砲位轉向$P gun-turn --part=$P --nocine --at=-400,400 --grace=0 --calm --allopt & done
wait
for P in run fight leave,map bend,ring; do one_case 武裝列車$P armored-train --case=$P --nocine --at=40,420 --grace=999 --allopt & done
wait
for P in front side safe tz; do one_case 列車撞座機$P train-strike --case=$P --nocine --at=40,420 --grace=999 --allopt & done
wait
one_case 列車撞座機ms train-strike --case=ms --nocine --at=40,420 --grace=999 --allopt &
for P in tz ms wagon; do one_case 車輪貼著鐵軌$P on-rails --case=$P --nocine --at=-400,400 --grace=9999 --calm & done
wait
one_case 車輪貼著鐵軌run on-rails --case=run --nocine --at=-400,400 --grace=9999 --calm &
one_case 單位離場 leave-field --nocine --at=-400,400 --grace=9999 --calm &
one_case 飛機掉下來 plane-fall --nocine --at=-400,400 --grace=9999 --calm &
for P in gun,burst lob; do one_case 砲彈飛到底$P shell-land --part=$P --nocine --at=-400,400 --grace=0 --calm --allopt & done
wait
one_case 隨機事件 random-events --nocine --at=-400,400 --grace=0 --calm &
for P in deck muzzle range; do one_case 空襲$P air-raid --part=$P --nocine --at=-400,-100 --grace=0 --calm & done
wait
one_case 飛機飛多高 air-height --nocine --at=-400,-100 --grace=0 --calm &
one_case 座機死後 after-death --nocine --nofoes --at=-400,-100 --grace=0 --calm &
for P in own foe; do one_case 飛機過地形$P flight-level --part=$P --nocine --at=-30,-600 --grace=99 --calm & done
wait
one_case 空襲fight2 air-raid --part=fight2 --nocine --at=-400,-100 --grace=0 --allopt &
for P in land port; do one_case 鎖定敵機的鏡頭$P sky-view --part=$P --nocine --at=-400,-100 --grace=0 --calm & done
wait
for P in fight home; do one_case 空襲$P air-raid --part=$P --nocine --at=-400,-100 --grace=0 --allopt & done
one_case 探照燈哨站 searchlight --nocine --at=-284,380 --grace=0 --calm --allopt &
one_case 工事的坑 pits --nocine --at=-400,400 --grace=999 --calm &
wait
for P in emp mob air; do one_case 百科示範攻擊$P book-attack --part=$P --nocine --nofoes --at=-330,60 --grace=0 & done
one_case 火箭砲連 rocket-battery --nocine --at=0,120 --grace=0 &
wait
for P in m272 c677,r667 h669; do one_case 準星停得住$P aim-steady --part=$P --nocine --at=-400,400 --grace=0 --calm --allopt & done
one_case 看不見的牆 air-wall --nocine --nofoes --at=-400,330 --grace=999 --calm &
wait
for P in emp_c677,emp_h669,emp_r667,emp_m272 emp_mgb,emp_ost,emp_fcp,emp_battgen,gefechtsstand radarstation,emp_wach,emp_wachp,treibstofflager,raketensilo flugzeughalle; do one_case 瓦礫的牆$P air-wall --part=ruins --only=$P --nocine --nofoes --at=-400,330 --grace=999 --calm & done
wait
for P in 0 1 2; do one_case 打壞部位後換瞄$P next-part --half=$P --nocine --at=-400,400 --grace=999 --calm & done
one_case 鐵路網 rail-net --nocine --nofoes --at=-400,330 --grace=999 --calm &
wait
for P in mort rock,coast,how; do one_case 砲兵射程$P arty-range --part=$P --nocine --at=-400,400 --grace=0 --calm --allopt & done
one_case 建築毀損與牆 buildings --nocine --nofoes --at=-400,330 --grace=999 --calm &
one_case 全圖實走 walk-map --nocine --at=-400,400 --grace=999 --calm &
wait
for P in mort rock heavy; do one_case 曲射砲管$P gun-lay --part=$P --nocine --nofoes --at=-330,60 --grace=0 & done
one_case 曲射砲管百科 gun-lay --menu=book &
one_case 百科近距離武器 book-close --menu=book &
wait
for P in post salvo alone relay; do one_case 岸砲與指揮所$P coast-battery --part=$P --nocine --at=0,-430 --grace=0 --calm --allopt & done
wait
for P in bismarck rodney nevada; do one_case 參戰的戰艦$P warship --ship=$P --nocine --nofoes --calm --at=-400,400 --grace=9999 & done
wait
for P in belfast bayfield lst; do one_case 登陸船團$P warship --ship=$P --nocine --nofoes --calm --at=-400,400 --grace=9999 & done
wait
for P in tell gap gap2 half; do one_case 通報分兩種$P spotting --part=$P --nocine --at=-330,60 --grace=0 --calm & done
wait
for P in how mort coast rail rock; do one_case 落點散布$P shell-spread --part=$P --nocine --at=-330,60 --grace=0 --calm & done
wait
for L in $(ls "$CASES" | sort); do
	grep -E "^戰場檢查 (通過|失敗)|SCRIPT ERROR" "$CASES/$L" | sed "s/^戰場檢查 //"
	if grep -q "^戰場檢查 全部通過" "$CASES/$L" && ! grep -q "SCRIPT ERROR" "$CASES/$L"; then echo "通過 $L（$(grep -c "^戰場檢查 通過" "$CASES/$L") 項）"; else echo "失敗 $L"; FAIL=1; fi
done
rm -rf "$CASES"
}

menu() {
OUT=$(timeout 200 godot --headless --path . -s tests/deploy.gd -- --norotate 2>&1); echo "$OUT" | grep -E "^出擊檢查 失敗|SCRIPT ERROR"; need "^出擊檢查 全部通過" "點了出擊就順順進場：要現算的都在選單裡先準備好"
say "選單操作（要 xvfb-run，有畫面才收得到觸控）"
drag() { timeout 120 xvfb-run -a godot --rendering-driver opengl3 --resolution 800x360 --path . -s tests/menu-drag.gd -- --menu=settings --norotate "$1" 2>&1 | grep "^結果"; }
[ "$(drag --back)" = "結果 選單" ] && echo "通過 拖動捲動設定清單，放開不會按到手指下的鍵" || { echo "失敗 拖動捲動設定清單會按到手指下的鍵"; FAIL=1; }
[ "$(drag --tap)" = "結果 戰場" ] && echo "通過 點一下按鍵仍然有效" || { echo "失敗 點一下按鍵沒有反應"; FAIL=1; }
# 所有滑動逐項檢查（tests/swipes.gd）：戰場四種按鍵配置（轉鏡頭、捏合、搖桿、自由瞄準、瞄準鏡、戰術地圖），選單每一頁的清單（從按鍵上開始拖也要捲得動）與模型預覽
swipe() { OUT=$(timeout 200 xvfb-run -a godot --rendering-driver opengl3 --resolution 800x360 --path . -s tests/swipes.gd -- --norotate "$@" 2>&1); if echo "$OUT" | grep -q "^滑動檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 $LABEL（$(echo "$OUT" | grep -c "^滑動 通過") 項）"; else echo "失敗 $LABEL"; echo "$OUT" | grep -E "^滑動 失敗|SCRIPT ERROR" | head -6; FAIL=1; fi; }
for L in 0 1 2 3; do LABEL="滑動：戰場，按鍵配置 $L"; swipe --battle --at=-246,-722 --orbit=0.1 --grace=99 --calm --nofoes --nocine --layout=$L; done
# 戰鬥中按「設定」→「編輯按鍵」（tests/layout-live.gd）：遊戲停著、敵人命中螢幕看得到也拖得動、存好接著打就生效
OUT=$(timeout 200 xvfb-run -a -s "-screen 0 1600x720x24" godot --fixed-fps 30 --rendering-driver opengl3 --resolution 1600x720 --path . -s tests/layout-live.gd -- --norotate --battle --seed=3 --nocine --at=-400,400 --grace=999 --calm 2>&1)
if echo "$OUT" | grep -q "^戰場檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 戰鬥中編輯按鍵（$(echo "$OUT" | grep -c "^戰場檢查 通過") 項）"; else echo "失敗 戰鬥中編輯按鍵"; echo "$OUT" | grep -E "^戰場檢查 失敗|SCRIPT ERROR" | head -6; FAIL=1; fi
for PG in sortie loadout talents book settings unit debrief; do LABEL="滑動：選單 $PG 頁"; swipe --menu=$PG; done
# 標題畫面的帳號與版本號（tests/title-account.gd）：綁定 Google 後畫面要跟著變，版本號不能停在舊的
OUT=$(timeout 120 godot --headless --path . -s tests/title-account.gd -- --norotate --menu=title --cloud-android 2>&1)
if echo "$OUT" | grep -q "^標題檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 標題畫面的帳號與版本號（$(echo "$OUT" | grep -c "^標題 通過") 項）"; else echo "失敗 標題畫面的帳號與版本號"; echo "$OUT" | grep -E "^標題 失敗|SCRIPT ERROR" | head -6; FAIL=1; fi
# 雲端自動同步（tests/cloud-sync.gd、web-sync.mjs）：誰蓋誰、兩邊都有新進度要問、斷線補傳；連線都是假的，不碰正式專案
OUT=$(timeout 120 godot --headless --path . -s tests/cloud-sync.gd -- --norotate --menu=home --cloud-android 2>&1)
if echo "$OUT" | grep -q "^同步檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 雲端自動同步（$(echo "$OUT" | grep -c "^同步 通過") 項）"; else echo "失敗 雲端自動同步"; echo "$OUT" | grep -E "^同步 失敗|SCRIPT ERROR" | head -6; FAIL=1; fi
OUT=$(timeout 60 node tests/web-sync.mjs 2>&1) && echo "通過 雲端自動同步：網頁版的讀寫（$(echo "$OUT" | grep -c "^通過") 項）" || { echo "失敗 雲端自動同步：網頁版的讀寫"; echo "$OUT" | grep -v "^通過" | head -6; FAIL=1; }
}

book() {
# 百科插圖（tests/book-figure.gd）：每一台都完整落在框裡、每一個部位點了都看得到、標註不重疊；--acts 是播每一個動作
figure() { OUT=$(timeout 400 godot --headless --fixed-fps 15 --path . -s tests/book-figure.gd -- --norotate --menu=book "$@" 2>&1); if echo "$OUT" | grep -q "^插圖檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "$OUT" | grep "^插圖 通過" | sed 's/^插圖 通過　/通過 百科插圖：/'; else echo "失敗 百科插圖"; echo "$OUT" | grep -E "^插圖 失敗|SCRIPT ERROR" | cut -c1-600 | head -6; return 1; fi; }
F1=$(mktemp); (figure --acts > "$F1") & FP=$!
figure || FAIL=1
wait $FP || FAIL=1; cat "$F1"; rm -f "$F1"
# 戰地百科逐台檢查（tests/book-smoke.gd）：每一台載入、每個動作與部位、三種檢視、點項目清單不跳回最上面
OUT=$(timeout 600 xvfb-run -a godot --rendering-driver opengl3 --resolution 800x360 --path . -s tests/book-smoke.gd -- --norotate --menu=book 2>&1)
if echo "$OUT" | grep -q "^百科檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 戰地百科：$(echo "$OUT" | grep "^百科 共" | cut -c4-)"; else echo "失敗 戰地百科逐台檢查"; echo "$OUT" | grep -E "^百科 失敗|SCRIPT ERROR" | head -8; FAIL=1; fi
# 百科「友軍」的動作（tests/book-ally.gd）：軍艦齊射、開艏門、放跳板、投彈、空投
OUT=$(timeout 120 godot --headless --fixed-fps 30 --path . -s tests/book-ally.gd -- --norotate --menu=book 2>&1)
if echo "$OUT" | grep -q "^友軍檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "通過 百科友軍的動作（$(echo "$OUT" | grep -c "^友軍 通過") 項）"; else echo "失敗 百科友軍的動作"; echo "$OUT" | grep -E "^友軍 失敗|SCRIPT ERROR" | head -10; FAIL=1; fi
K=$(timeout 120 xvfb-run -a godot --rendering-driver opengl3 --resolution 800x360 --path . -s tests/menu-drag.gd -- --menu=settings --norotate --keep 2>&1 | grep "^捲動")
echo "$K" | awk '{exit !($2 == $4 && $2 > 0)}' && echo "通過 在設定頁點選項，清單停在原處（$K）" || { echo "失敗 在設定頁點選項，清單跳走了（$K）"; FAIL=1; }
}

update_web() {
say "遊戲內更新（下載流程、實際用舊版開機掛新版的更新包）"
OUT=$(sh tests/update-download.sh 2>&1); echo "$OUT" | grep -E "^(通過|失敗)"; echo "$OUT" | grep -q "^更新下載 全部通過" || FAIL=1
OUT=$(sh tests/update-e2e.sh 2>&1); echo "$OUT" | grep -E "^(通過|失敗|略過)"; echo "$OUT" | grep -q "^更新實際開機 全部通過\|^略過" || FAIL=1

say "三、網頁版"
sh tools/export_web.sh
python3 -m http.server 8765 -d web >/dev/null 2>&1 & SRV=$!
sleep 1
SHOTS=${SHOTS:-/tmp}
for t in web-smoke web-portrait; do OUT=$(timeout 600 node tests/$t.mjs "$SHOTS" 2>&1); need "沒有錯誤訊息" "$t（截圖在 $SHOTS，要親眼看）"; done
OUT=$(timeout 300 node tests/web-import.mjs 2>&1); need "^通過" "web-import 匯入舊版進度"
kill $SRV
}

visual() {
say "四、特效與畫面比對（固定鏡位的比對只提醒，不算失敗）"
# 特效：真的畫出來數像素（網點關時火光、硝煙、砲彈煙尾看不看得到、照在地上的光有沒有硬邊），這一項不過就算失敗
OUT=$(timeout 150 xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x720 --fixed-fps 60 -s tests/fx-look.gd -- --norotate --battle --nocine --nofoes --calm --grace=99 --seed=3 --at=-400,400 --orbit=0 2>&1); echo "$OUT" | grep "^戰場檢查 [通失]" | sed 's/^戰場檢查 //'
if echo "$OUT" | grep -q "^戰場檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then :; else echo "失敗 特效看不看得到"; FAIL=1; fi
# 著色器寫錯只有開畫面才會報（開場時 render/preheat.gd 會把戰場用到的全部畫一次）
if echo "$OUT" | grep -q "SHADER ERROR"; then echo "失敗 著色器編不過"; echo "$OUT" | grep -A3 "SHADER ERROR" | head -8; FAIL=1; else echo "通過 戰場用到的著色器都編得過"; fi
# 履帶與輪子：頂點是著色器搬的，讀回顯示卡真的搬到哪裡，和 rules 段檢查過的公式比
OUT=$(timeout 150 xvfb-run -a godot --path . --rendering-driver opengl3 -s tests/rolling.gd -- --gpu 2>&1); echo "$OUT" | grep "^履帶 [通失]" | sed 's/^履帶 //'
if echo "$OUT" | grep -q "^履帶檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR\|SHADER ERROR"; then :; else echo "失敗 履帶與輪子的著色器"; FAIL=1; fi
# 右上角的敵人命中螢幕：主人指定不能改，選哪一種介面風格都要和換介面之前（第 151 版）拍的圖一樣，不一樣就算失敗
for K in gold cockpit paper; do echo "（介面風格 $K）"
D=$(mktemp -d); OUT=$(timeout 100 xvfb-run -a -s "-screen 0 1600x720x24" godot --path . --fixed-fps 30 --rendering-driver opengl3 --resolution 1600x720 -s tests/foe-screen.gd -- --norotate --battle --nocine --nofoes --seed=3 --grace=99 --skin=$K --out="$D" 2>&1); echo "$OUT" | grep "^戰場檢查 [通失]" | sed 's/^戰場檢查 //'
if echo "$OUT" | grep -q "^戰場檢查 全部通過" && ! echo "$OUT" | grep -q "SCRIPT ERROR"; then :; else echo "失敗 敵人命中螢幕被改到了（介面風格 $K）"; FAIL=1; fi
done
OUT=$(sh tests/visual.sh 2>&1); echo "$OUT" | grep "^失敗\|^不同"
echo "$OUT" | grep -q "^失敗" && FAIL=1
N=$(echo "$OUT" | grep -c "^不同")
if [ "$N" = 0 ]; then echo "$(echo "$OUT" | grep -c "^一致") 個鏡位都和基準圖一致"; else echo "提醒：有 $N 個鏡位和基準圖不同，去看 data/visual/ 的差異圖，確認是不是這次本來就要改的"; fi
}

LOGS=$(mktemp -d)
part() { FAIL=0; T0=$(date +%s); own_save; $1 > "$LOGS/$1" 2>&1; echo "（$1 花了 $(( $(date +%s) - T0 )) 秒）" >> "$LOGS/$1"; echo $FAIL > "$LOGS/$1.fail"; rm -rf "$SAVE"; }
if [ $# = 0 ]; then
	(part rules)
	(part sim_rules) & A=$!; (part sim_zone) & B=$!; { (part visual); (part sim_moves); } & C=$!; wait $A $B $C
	(part menu) & A=$!; { (part update_web); (part book); } & B=$!; wait $A $B
	set -- rules sim_rules sim_zone sim_moves menu book update_web visual
else
	for p in "$@"; do (part "$p"); done
fi
FAIL=0
for p in "$@"; do cat "$LOGS/$p"; [ "$(cat "$LOGS/$p.fail" 2>/dev/null)" = 0 ] || FAIL=1; done
rm -rf "$LOGS"
echo
[ $FAIL = 0 ] && echo "全部通過" || echo "有測試失敗"
exit $FAIL
