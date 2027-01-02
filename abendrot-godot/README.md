# 往日餘暉（Abendrot）Godot 版

用 Godot 4.7.2（相容性算繪器）重建中的版本。目前進度與搬遷順序見 `docs/GODOT_PORT.md`。

程式照用途分資料夾，一個檔案只管一件事。新增功能時放進對應的資料夾，不要塞回 `battle.gd`。

| 位置 | 內容 |
|---|---|
| `scenes/main.tscn`、`scripts/app.gd` | 最外層：在基地選單與戰場之間切換 |
| `scripts/game.gd` | 整個遊戲共用的狀態：畫面設定（存在裝置上）、登陸點、上一場的結果 |
| `scripts/audio/morse.gd` | 敵方無線電的摩斯電碼：電碼表、節拍、波形、同一頻道排隊；由發現座機、觀測彈著、呼叫增援等時機呼叫 |
| `scripts/audio/engines.gd` | 引擎聲：直升機、螺旋槳飛機、登陸艇、列車砲的循環錄音，沒人再呼叫就自動淡出，飛近飛遠會變音高 |
| `scripts/audio/sound.gd` | 音效與音樂：音效壓縮、音效池、距離衰減、各事件的聲音、音樂交叉淡入淡出、音量設定 |
| `scripts/cloud_save.gd` | 雲端存檔（網頁版與 Android 版）：登入、上傳、下載；只改雲端存檔裡的 `abendrot-godot` 這一項。網頁版走 Firebase 的 JS 程式庫 |
| `scripts/world/map_art.gd` | 小地圖與出擊頁地點地圖的底圖（讀 minimap.png，沒有就用地表顏色） |
| `scripts/cloud_android.gd` | Android 版的雲端存檔：Firebase REST API（登入、權杖更新、Firestore 讀寫），Google 登入交給外掛；登入狀態存在 `user://cloud_session.json` |
| `android-plugin/` | Google 登入的 Android 外掛原始碼（Java，Credential Manager）。`tools/android_template.sh` 會編譯成 `addons/google_signin/bin/` 的 AAR（不進倉庫） |
| `addons/google_signin/` | 匯出 Android 時把外掛 AAR 與相依套件放進 Gradle 打包的編輯器外掛 |
| `scripts/old_save.gd` | 匯入舊版存在瀏覽器裡的進度（只有網頁版） |
| `scripts/progress.gd` | 成長：經驗、軍階、天賦（存在裝置上） |
| `scripts/supply.gd` | 補給券與買來的東西：細部改裝、國籍件、野戰套件、任務物資的購買規則與存檔 |
| `scripts/battle/fittings.gd` | 細部改裝、國籍件、野戰套件的資料與倍率（資料檔 `assets/data/fittings.json`） |
| `scripts/battle/paints.gd` | 座機的塗裝（資料檔 `assets/data/paints.json`）：只換色票，免費、不影響數值 |
| `scripts/ui/css_page.gd` | 整頁介面共用的底：照舊版比例排版的小工具、清單捲動（選單與戰場設定都從這裡長出來） |
| `scripts/loadout_shop.gd` | 整備頁每個選項的狀態與動作：看、裝上、購買、升級的規則都在這裡，版面不管錢 |
| `scripts/ui/menu.gd` | 基地選單的總管：主選單、出擊頁，其餘各頁叫各自的檔案來排 |
| `scripts/ui/top_bar.gd` | 整備、天賦、任務物資共用的頂列：分頁、機名、軍階功勳補給券（主選單右上角也用） |
| `scripts/ui/loadout_page.gd` | 整備頁的版面：左邊分組的部位清單、右邊選項與說明、下面的數值條 |
| `scripts/ui/talent_page.gd` | 天賦頁：路線索引籤、前置關係圖、說明與投入鍵；每個天賦擺哪裡寫在 `AT` |
| `scripts/ui/skin/skins.gd` | 介面風格的登記表：有哪幾種、哪些頁可以選、預設哪一種、讀寫設定。**加新風格**：寫一個 `extends UiSkin` 的檔，在這裡的 `LIST` 與 `make()` 各加一行 |
| `scripts/ui/skin/skin.gd` | 一種風格要會的事：顏色、字型、格子、按鍵、開火鍵、搖桿、儀表、對話框怎麼畫；沒寫的用這裡的預設畫法 |
| `scripts/ui/skin/gold.gd`、`cockpit.gd`、`paper.gd` | 三種風格：半透明金黑（預設）、車內儀表板（材質 `assets/ui/cockpit.png`）、1944 技術手冊（材質 `assets/ui/paper.webp`） |
| `scripts/ui/skin/skin_box.gd`、`skin_rule.gd` | 選單頁用的節點：照風格畫的一塊底（可以墊在按鍵下面）、標題底線 |
| `scripts/ui/thumbs.gd` | 縮圖：整備的裝備、百科的單位線描圖 |
| `scripts/ui/book/book_page.gd` | 戰地百科的版面：分類索引籤、清單、插圖、規格與部位表、說明、動作鍵 |
| `scripts/ui/book/book_stage.gd` | 百科插圖框裡的模型：線描、原色、透視、裝甲四種看法，轉動與縮放 |
| `scripts/ui/book/book_tags.gd` | 百科插圖上跟著模型走的部位標註與引線 |
| `scripts/ui/roll_label.gd` | 限寬的一行字：放不下就跑馬燈（選單用；戰場上的在 `hud.gd`） |
| `scripts/ui/debrief_page.gd` | 結算頁與「數據報告」 |
| `scripts/ui/settings_page.gd` | 系統設定的內容，選單與戰場共用 |
| `scripts/ui/keymap_page.gd`、`key_board.gd` | 電腦的按鍵地圖：改鍵的頁面、左邊那張鍵盤圖 |
| `scripts/ui/battle_settings.gd` | 戰場裡的「設定」：暫停、打開設定面板、關掉接著打 |
| `scripts/ui/ui_theme.gd` | 選單共用的外觀：字型、面板、按鍵 |
| `scripts/ui/icons.gd` | 全部圖示（圖集 `assets/ui/icons.png`，148 個），戰場與選單共用 |
| `scripts/battle/mission.gd` | 作戰目標的追蹤與勝敗判定 |
| `scenes/battle.tscn`、`scripts/battle/battle.gd` | 戰場：把畫面、地圖、鏡頭、操作、特效、單位、戰鬥規則組起來 |
| `scripts/battle/part.gd` | 單位的一個部位：耐久、裝甲、種類、對應的模型與材質 |
| `scripts/battle/combat.gd` | 傷害規則：裝甲與跳彈、擊穿、爆風、部位破壞的後果、殉爆、擊毀、場景物件受擊 |
| `scripts/battle/shots.gd` | 直射彈的飛行與命中（用物理射線） |
| `scripts/battle/rockets.gd` | 曲射彈（迫擊砲、火箭砲、海岸砲）的飛行、落地爆炸與爆風 |
| `scripts/battle/ai/enemy_ai.gd` | 敵方行為的總管：每台單位的狀態、小隊（發現座機、叫支援、回復警戒、收到座標）、視線與觀測回報；每幀把單位交給下面幾個檔處理 |
| `scripts/battle/ai/gunnery.gd` | 敵方的射擊：各種火砲、工事、載具武器怎麼瞄準、裝填、開火 |
| `scripts/battle/ai/driving.gd` | 敵方地面單位的移動：保持距離、巡邏、誘敵、包抄、繞路、卡車換位置 |
| `scripts/battle/ai/rail_ride.gd` | 送葬列車沿鐵軌來回走：前後兩個轉向架各自踩在軌面上 |
| `scripts/battle/ai/swarm.gd` | 刺蝟自爆車：一台接一台出發、散開蛇行、衝到身邊點引信自爆（數值都在檔頭） |
| `scripts/battle/ai/road_march.gd` | 車隊沿道路行軍（裝甲增援） |
| `scripts/battle/ai/air.gd` | 敵方飛行單位的行為：觀測機、俯衝攻擊機、轟炸無人機、攻擊直升機，以及墜落 |
| `scripts/battle/scatter.gd` | 曲射砲彈的散布：沿著砲擊方向的細長橢圓（重榴彈砲、海岸砲、列車砲細長，迫擊砲較胖；火箭砲不用這個） |
| `scripts/units/gun_lay.gd` | 曲射火砲的砲管：要抬多高才打、抬多快、真正的砲口在哪裡；砲彈一律沿著砲管飛 |
| `scripts/battle/ai/contact.gd` | 整個敵方共用「知不知道座機在哪」：砲兵手上的座標（普通通報）、什麼時候發電報、什麼時候算跟丟；指揮中樞沒了，後方砲兵的座標晚幾秒 |
| `scripts/battle/ai/coast_battery.gd` | 瓦勒岬砲台：射擊指揮所還在就一起齊射，沒了就各打各的；彈藥庫沒了，靠它供彈的兩門裝填變慢 |
| `scripts/battle/ai/spotting.gd` | 彈著觀測：誰在看著砲彈落點、普通通報的座標誤差與間隔倍數（數值都在檔頭） |
| `scripts/battle/ai/rail_gun.gd` | 陵寢列車砲：開場沿鐵軌開到轉車台、連同鋼梁一起轉向目標、照通報的座標砲擊（有彈著觀測才打得準）（數值都在檔頭） |
| `scripts/battle/ai/flight_pose.gd` | 飛行單位的姿勢與墜落 |
| `scripts/battle/events.gd`、`event_deck.gd` | 機場空襲與隨機事件（增援、低空空襲、濃霧、補給空投、觀測機、武裝列車）；多久抽一次、輪到誰在 `event_deck.gd` |
| `scripts/battle/air_raid.gd` | 機場空襲派哪幾架來：四種雙機編隊輪流、待太久返航、飛回機庫補備機 |
| `scripts/battle/searchlight.gd` | 哨站的探照燈：左右掃、照住座機、連續照住就把座標報給砲兵；光柱的樣子在 `shaders/searchlight.gdshader` |
| `scripts/battle/armored_train.gd`、`rail_path.gd`、`rail_traffic.gd`、`train_guns.gd` | 武裝列車巡邏：怎麼開、脫鉤、離場；路線的幾何；鐵軌上有沒有被佔住、從哪裡進場；車廂的武器規格 |
| `scripts/battle/train_strike.gd` | 行駛中的列車碰到座機就撞毀；快開到時鳴汽笛、出橫幅（數值都在檔頭） |
| `scripts/battle/gun_recon.gd` | 替列車砲觀測彈著的偵察機：什麼時候派、怎麼飛、什麼時候返航 |
| `scripts/battle/fall_mark.gd` | 列車砲的紅色落點警戒區（整片斜紋，不倒數） |
| `scripts/battle/wreckage.gd` | 飛機墜毀：掉翅膀、折尾、機身躺在地上（貼地範圍 `assets/models/rest.json` 與斷開的模型 `*__cut0.res`… 由 `tools/bake_wreck.gd` 產生，**模型有更新時要重跑**） |
| `scripts/battle/support_plane.gd` | 天上的一架支援機：各部位的耐久、打壞哪裡就怎麼掉、彈艙門與艙裡的炸彈 |
| `scripts/battle/support.gd` | 友軍支援：空投、維修箱、偵察、轟炸（飛機、敵方防空、落下的補給與炸彈） |
| `scripts/battle/repair.gd` | 座機的損壞與維修：各級扣多少性能、停擺後自動應急、停車大修、按住用備件，「維修」鍵常駐（數值都在檔頭的表） |
| `scripts/battle/engine_fire.gd`、`hanging.gd` | 引擎被打掉後持續燃燒；掛在別的部位上的東西跟著掉落 |
| `scripts/battle/hit_tally.gd`、`ledger.gd`、`move_hints.gd` | 連射時傷害字合併成一段跳；當下就入帳的功勳與補給券；走路時的地形提示 |
| `scripts/battle/demolition.gd` | 貼牆爆破：哪些目標能裝、安裝、倒數、引爆、份數（數值都在檔頭） |
| `scripts/battle/repair_bill.gd` | 回基地的維修帳單：各部位幾張補給券、最多收這場收入的一半 |
| `scripts/battle/settlement.gd` | 一場作戰的結算：發獎勵、扣維修費；作戰中定時記下戰果，中途關掉遊戲就在下次開啟時補結算 |
| `scripts/battle/battle_stats.gd` | 這一場的數據：各武器開火、命中、跳彈、傷害，座機被誰打、各目標幾分幾秒完成 |
| `scripts/battle/frame_log.gd` | 這一場的幀數：平均、最差的 1%、最慢的 10 秒在哪裡、卡頓 |
| `scripts/battle/flak.gd` | 敵方防空砲打友軍支援機：一門砲一次顧一個目標、要先轉過去、打前置點 |
| `scripts/battle/landing.gd` | 開場搶灘過場的流程：鏡頭的先後、座機上船與下船、跳過、結束後交出操作 |
| `scripts/battle/landing_cams.gd` | 搶灘過場的鏡頭：站哪裡、看哪裡、視角、看多遠 |
| `scripts/battle/landing_fleet.gd` | 搶灘過場裡旁邊一起衝灘的船隊、外海的戰艦、哪一艘中彈 |
| `scripts/battle/landing_fire.gd` | 搶灘過場裡打過來的火力：海岸砲落彈、水柱、跳板放下後的機槍 |
| `scripts/battle/naval_support.gd` | 外海戰艦支援登陸：挑登陸點左右各一座灘頭砲廓、第二輪齊射、之後背景的艦砲 |
| `scripts/battle/landing_shells.gd` | 從頭上飛過的艦砲砲彈：怎麼飛、落地的樣子和聲音 |
| `scripts/battle/landing_stage.gd` | 過場時從海上看不到的東西先不畫，結束後放回來 |
| `scripts/battle/craft_run.gd` | 一艘登陸艇的全程：開進來、放跳板、推補給、退灘、掉頭離開；中彈就漂上岸變殘骸 |
| `scripts/battle/mines.gd` | 灘頭的地雷 |
| `scripts/battle/beach_ambience.gd` | 灘頭氣氛：落彈、燃燒殘骸、後續波次的登陸艇 |
| `scripts/world/landing_craft.gd` | 登陸艇：載入模型、擺在水面上、收放跳板與鋼索、浪花、站在甲板上的高度、擱淺後擋路 |
| `scripts/world/warships.gd` | 搶灘過場外海的俾斯麥號、羅德尼號：每個鏡頭擺在哪、什麼時候齊射、砲聲多大 |
| `scripts/world/battleship.gd` | 一艘戰艦：艦體、會轉的砲塔、會抬會後座的砲管、副砲塔（同一種零件一次畫完） |
| `shaders/wake.gdshader` | 船頭浪與尾浪（畫在水面上） |
| `scripts/battle/ai/beach_fire.gd` | 灘頭預先標定火力：登陸時的機槍掃射與迫擊砲落彈 |
| `scripts/battle/theater.gd` | 戰區連動：三座重砲陣地的砲擊、指揮中樞的加成 |
| `scripts/battle/ai/spec.gd` | 工事與載具的規格判斷：零件作用、還能不能打；哪些是射界固定的砲廓；重榴彈砲近距離平射的數值 |
| `scripts/battle/ai/squad.gd` | 小隊 |
| `scripts/battle/mover.gd` | 擋路判定：邊界、場景物件、其他單位、深水、陡坡 |
| `scripts/battle/player_control.gd` | 座機操控：移動、轉向、瞄準、兩臂武器開火 |
| `scripts/battle/line_of_fire.gd` | 鎖定的目標前面有沒有東西擋住彈道（準星的「被擋住」） |
| `scripts/battle/arsenal.gd` | 武器數值表 |
| `scripts/battle/loadout.gd` | 座機配備與由它算出的數值：重量、承載、速度、耐久倍率、載彈（存在裝置上） |
| `scripts/render/pixel_view.gd` | 像素畫面：顏色與編號兩張低解析度畫面、後製、整數倍放大、畫面設定（像素大小、抖色、描邊） |
| `scripts/render/preheat.gd` | 開遊戲時的預熱：在開始畫面後面把每種著色器偷偷畫一次，免得戰場裡第一次轉鏡頭、第一次開砲時才編譯而卡住；新增著色器時要在這裡也擺一個 |
| `scripts/render/gfx.gd` | 畫面共用工具：圖層、物件編號、材質、`Gfx.dress()` |
| `scripts/world/game_map.gd` | 一張作戰地圖：載入地面、場景物件、草叢與地圖資料；排出每次出擊的敵方編成；命中外形同一種網格共用一份，座機附近平常就建好，遠處在有砲彈飛過或有人要看過去時才建 |
| `scripts/world/terrain_data.gd` | 地面資料與查詢：高度、地表種類、減速、深水、陡坡 |
| `scripts/world/terrain.gd` | 把地面畫出來（切成一塊塊，看不到的不畫） |
| `scripts/world/footprint.gd` | 建築的擋路外形：座機與車輛走到哪裡停下來 |
| `scripts/world/pits.gd` | 工事挖在地裡的坑：坑口在哪（規格表的 `dig`）、把地面剪開、不讓座機走進去、砲彈飛得進去 |
| `scripts/world/grass.gd`、`grass_data.gd` | 跟著座機走的草地 |
| `scripts/world/camera_rig.gd` | 主鏡頭取景（定案值，不准隨意改） |
| `scripts/input/touch_controls.gd` | 觸控與鍵鼠輸入：多指各管各的（按鍵、搖桿、轉鏡頭）、開火鍵拖曳與取消；鍵盤照 `keymap.gd` 寫進引擎的按鍵對應（InputMap） |
| `scripts/input/keymap.gd` | 電腦的動作清單、預設按鍵、玩家改過的按鍵。加新的戰場按鍵時在 `ACTIONS` 加一行，按鍵地圖就會列出來 |
| `scripts/input/mouse_look.gd` | 電腦滑鼠直接轉視角：什麼時候藏游標、什麼時候放出來，網頁版的 Esc |
| `scripts/ui/hud.gd` | 戰場介面的總管：更新資料、把各塊畫出來、準星、戰場文字、橫幅、右上角的敵人命中部位螢幕、作戰失敗畫面 |
| `scripts/ui/battle/gauges.gd` | 羅盤、任務牌、作戰目標清單（長什麼樣子問介面風格；速度與耐久錶整個在風格檔裡） |
| `scripts/ui/battle/mini_map.gd` | 小地圖 |
| `scripts/ui/battle/tac_side.gd` | 戰術地圖右邊那一欄：目標、支援、登陸點 |
| `scripts/ui/hud_layout.gd` | 戰場介面的版面：每顆按鍵與受損圖的位置、按鍵配置的預設組與自訂 |
| `scripts/ui/layout_editor.gd` | 自訂按鍵配置的編輯模式（選單進去是沒有敵人的戰場，戰鬥中進去就在當下的戰場上改）：拖曳、外觀大小、觸控範圍、不透明度、隱藏、復原重做、從現成配置開始、觸控重疊警告 |
| `scripts/ui/tag_marks.gd` | 曳光指示（天賦）的標記：被機砲打中的敵人頭上的小三角 |
| `scripts/ui/damage_view.gd` | 受損圖的小畫面（右上角敵機、下方座機）：只畫一台單位，各部位依耐久上色 |
| `scripts/ui/title_screen.gd` | 開始畫面：封面、雨、閃電、標題與按鈕淡入 |
| `scripts/ui/title_scene.gd`、`title_account.gd` | 標題畫面會動的背景；左下的雲端帳號區（綁定 Google 後要顯示已綁定） |
| `scripts/ui/apk_updater.gd`、`settings_preview.gd` | Android 版的遊戲內更新；設定頁的畫面預覽 |
| `scripts/ui/battle_notes.gd`、`message_filter.gd` | 浮在戰場上的字；哪些戰場訊息要顯示（DESIGN「戰場提示」） |
| `scripts/ui/scope_reticle.gd` | 瞄準鏡的各國分劃 |
| `scripts/ui/battle/map_marks.gd`、`scripts/ui/tac_intel.gd`、`tac_support.gd` | 小地圖與戰術地圖共用的標記；戰術地圖右欄的敵情；友軍支援的航線與防空圈 |
| `scripts/ui/book/book_data.gd`、`book_demo.gd` | 戰地百科的分類資料；動作展示 |
| `scripts/ui/book/book_arms.gd`、`book_fire.gd` | 百科開火示範：每種單位有哪些武器（數值一律讀戰場的規格，兩邊才會一樣）；怎麼播 |
| `scripts/world/ally_roster.gd`、`scripts/ui/book/book_ally.gd` | 百科的「友軍」：有哪些、怎麼用戰場的模型組成百科看得懂的單位；軍艦齊射、開艏門、放跳板這些友軍才有的動作 |
| `scripts/ui/book/book_lamp.gd` | 百科的「照明」示範：哨站的探照燈（光柱用戰場同一份） |
| `scripts/fx/naval_blast.gd` | 戰艦主砲的火光、砲彈落地與落水的長相 |
| `scripts/fx/beam.gd` | 第四代的軌道砲、光束砲與充能的光 |
| `scripts/fx/damage_smoke.gd` | 受損單位冒的煙與火（主人：煙只留給受損單位） |
| `scripts/ui/tac_map.gd` | 戰術地圖本體：底圖、格線、分區、敵我標記，可以縮放拖曳、點格子 |
| `scripts/ui/zone_map.gd` | 出擊頁的地點小地圖 |
| `scripts/ui/hangar_view.gd` | 主選單後面的 3D 機庫與座機 |
| `scripts/ui/model_preview.gd` | 選單裡可以轉的模型檢視（百科、整備） |
| `scripts/battle/targeting.gd` | 鎖定目標與部位選擇 |
| `scripts/battle/weak_spot.gd` | 碉堡、砲廓的弱點：從砲口看得到射口裡的哪個部位、瞄哪一點 |
| `scripts/battle/pierce.gd` | 打到裝甲的結果怎麼分：擊穿、跳彈、未擊穿、無法擊穿；哪些東西算混凝土與建築 |
| `scripts/units/unit.gd` | 單位：材質、部位、命中外形、移動、瞄準、身體姿勢、落腳、殘骸姿態 |
| `scripts/units/leg.gd` | 一條腿的資料與關節角度計算 |
| `scripts/units/rotor.gd`、`sensor_eye.gd`、`mast.gd` | 會動的零件：旋翼與螺旋槳、圓頂感測罩、報喪人的雲梯（戰場與戰地百科共用） |
| `scripts/units/rolling.gd` | 履帶與輪子照車子實際走的距離轉：敵方車輛、列車、友軍戰車、列車砲轉車台、戰地百科共用。頂點由 `shaders/roll.gdshaderinc` 搬，不多用零件、不增加繪製次數 |
| `scripts/units/player_builder.gd` | 依配備組出座機：比對各選項的模型差異，接上或拆掉零件 |
| `scripts/units/unit_catalog.gd` | 單位清單：用序號或檔名產生單位 |
| `scripts/units/aim_points.gd` | 鎖定射擊要瞄部位的哪裡（資料在 `assets/units/aim.json`，由 `tools/bake_aim.gd` 產生，**單位模型有更新時要重跑**） |
| `scripts/fx/particles.gd` | 會飛的粒子池：只在產生時寫一次資料，之後由顯示卡依時間推算 |
| `scripts/fx/decals.gd` | 地面印記（腳印、焦痕） |
| `scripts/fx/gunfire.gd` | 開火特效：砲口、彈頭、落地，照口徑分五級（等級由 `tier()` 判斷） |
| `scripts/fx/falling_bomb.gd` | 飛機投下的炸彈：掛著的那一顆掉下去（戰場與百科共用） |
| `scripts/fx/impact.gd` | 命中特效：擊穿、跳彈、沒打穿（鋼板與混凝土不同）、打中場景物件、高爆彈與曲射彈爆炸，同樣分級 |
| `scripts/fx/fx.gd` | 特效：煙、塵、火花、閃光、火焰、爆炸、砲口焰、腳印、焦痕 |
| `scripts/fx/collapse.gd`、`masonry.gd`、`bunkers.gd`、`rubble.gd` | 大型建築與碉堡垮掉、油庫炸掉：怎麼垮、怎麼切成塊、哪些單位會垮、停下來以後的瓦礫（擋路、命中外形） |
| `scripts/fx/chips.gd`、`debris.gd` | 飛散的碎塊；被打飛的零件 |
| `scripts/dev/dev_args.gd` | 開發用參數（指令列或網址） |
| `scenes/gallery.tscn`、`scripts/dev/gallery.gd` | 單位陳列場：一頁 6 台拍照，檢查模型有沒有轉壞 |
| `shaders/` | 像素畫風：`common`（光影分階、網點、顏色輸出校正）、`unit`（單位與場景物件表面）、`roll`（履帶與輪子的頂點，`unit` 和 `ident` 共用）、`ground`（地面：底圖、浪花、水流、犁溝、岩層）、`grass*`（草叢）、`ident`（編號畫面）、`post`（描邊、天空、霧、顏色分階）、`particle*`（粒子）、`decal`（地面印記）、`damage`、`damage_post`（受損圖與它的描邊後製）、`solid`（單色積木） |
| `assets/data/talents.json` | 天賦資料（由舊版 `prog.js` 匯出，**產生出來的，不手改**） |
| `assets/sfx/`、`assets/music/` | 音效錄音（全部 CC0；大多由 `tools/sound/` 剪成，其餘由舊版 `snd.js` 匯出）與三首音樂，出處見各資料夾的 `CREDITS.txt` |
| `assets/fonts/px.woff2` | 像素字型（Fusion Pixel 12px，和舊版同一套；授權見同資料夾的 px-LICENSE.txt） |
| `assets/fonts/serif.woff2`、`serif-semibold.woff2` | 介面的明體（思源宋體，只收遊戲用到的字，由 `tools/bake_font.py` 產生，**產生出來的，不手改**；新增介面文字後要重跑；授權見 serif-LICENSE.txt） |
| `assets/fonts/sans-bold.woff2` | 儀表板風格的黑體粗體（思源黑體，同樣由 `tools/bake_font.py` 產生，不手改） |
| `assets/ui/gear.png`、`book.png` 與同名 `.json` | 裝備縮圖與單位線描圖（`tools/bake_thumbs.py` 用遊戲模型拍成，不手改；新增單位或配件後要重跑） |
| `assets/ui/icons.png`、`icons.json` | 圖示圖集（`tools/bake_icons.py` 產生，不手改） |
| `assets/ui/cockpit.png`、`cockpit.json`、`wrinkle.png`、`paper.webp` | 介面材質：儀表板鐵板與按鍵、漆面皺紋、米黃紙（`tools/bake_skins.py` 產生，不手改） |
| `assets/models/*.res` | 419 個模型（由舊版 `bl.js` 轉成 Godot 原生網格，**產生出來的，不手改**） |
| `assets/units/*.scn`、`catalog.json` | 座機、71 種單位的場景與清單；`pm_*.scn` 是座機各配備選項的模型（**產生出來的，不手改**） |
| `assets/maps/brv/` | 等級一戰區：地面資料、各分區的場景物件、小地圖、地圖資料（小隊編成、任務、登陸點、道路、增援出發點）（**產生出來的，不手改**） |
| `tools/bake.mjs`、`tools/import_models.gd` | 模型轉檔工具（只在模型有更新時才跑） |
| `tools/roll_mesh.gd`、`add_roll.gd` | 履帶與輪子怎麼動的資料：認出模型裡的履帶板、輪子、連桿，寫進網格。轉檔時自動補；只改規則時跑 `add_roll.gd`（`--dry` 只檢查）。**新的車輛要在 `SPEC` 加一行** |
| `tools/import_map.gd`、`bake_minimap.gd` | 把 `tools/map/build_map.py` 的成品轉成 Godot 的地圖檔；畫小地圖底圖 |
| `tools/blender/kit.py` | Blender 建模共用工具（收集三角形、算法線與環境遮蔽、匯出） |
| `tools/blender/boats.py` | 登陸艇（完好與殘骸）、跳板、補給雪橇的模型；轉檔用 `tools/import_flora.gd -- boats`，成品在 `assets/boats/`（**產生出來的，不手改**） |
| `tools/blender/ships.py`、`ships_nevada.py`、`ships_kit.py` | 三艘戰艦：俾斯麥號、羅德尼號做在 `ships.py`，內華達號做在 `ships_nevada.py`（尺寸、年份與根據寫在檔頭），都由 `ships.py` 匯出；`ships_kit.py` 是艦體、砲管、高射砲、小艇等零件的做法。轉檔用 `tools/import_flora.gd -- ships`，成品在 `assets/ships/`（**產生出來的，不手改**） |
| `tools/blender/ships.py -- --fine`、`ships_guns.py`、`ships_nevada_guns.py`、`tools/import_warships.gd` | 參戰的戰艦（110、95、78 公尺，四、五十個部位）：和過場的小版同一份尺寸，成品是 `assets/units/bismarck.scn`、`rodney.scn`、`nevada.scn`（**產生出來的，不手改**）；部位名稱、耐久、仰角、射界寫在 `import_warships.gd`。改完要重跑 `tools/bake_aim.gd -- bismarck rodney nevada`。執行時的程式是 `scripts/units/warship.gd`；還沒排進任何地圖 |
| `tools/blender/flora.py`、`obstacles.py`、`houses.py`、`railway.py`、`tools/import_flora.gd` | 植被、障礙物、房屋、鐵路與橋的模型（Blender 腳本）與轉檔，成品在 `assets/flora/`、`assets/obstacles/`、`assets/houses/`、`assets/railway/`。每次產生都會跑模型檢查（面朝內、破口） |
| `tools/blender/turntable.py` | 列車砲轉車台會轉的鋼梁橋；轉檔用 `tools/import_flora.gd -- turntable`，成品在 `assets/turntable/`（**產生出來的，不手改**） |
| `tools/blender/gunsite.py` | 列車砲陣地的配套設施（彈體庫、裝藥庫、送彈台車、吊臂、配電房、射擊指揮掩體、照明桿、偽裝網、備用砲管、沙包、庫房殘骸）；轉檔用 `tools/import_flora.gd -- gunsite`，成品在 `assets/gunsite/`（**產生出來的，不手改**） |
| `tools/blender/battery.py` | 海岸砲台與觀測所的配套建築二十種（彈藥庫、掩蔽部、發電、廚房、水站、探照燈、無線電室、測距儀、水塔、壕壁等），共用 `works_kit.py`；只做幾種時在最後寫 `-- 名稱,名稱`，匯入用 `tools/import_flora.gd -- battery`（只匯入 `data/battery/` 裡有的） |
| `tools/blender/manor.py` | 指揮所莊園的座車、卡車、噴水池 |
| `scripts/world/map_geo.gd` | 地圖的地理資料（低潮線、崖腳、谷口、鐵道、地雷、分區、戰術格）與地圖方位換算（`on_map`、`arrow`、`heading`：-x 是東）；各戰場程式都問它，不再各自寫死座標 |
| `scripts/world/road_net.gd` | 道路網：把地圖的道路接成可以找路的圖 |
| `tools/blender/buildings.py`、`tools/import_buildings.gd` | 任務目標建築（機庫、油庫、指揮所、雷達站）的新外形，換進 `assets/units/` 的單位檔；重新轉單位後要再跑一次 |
| `tools/map/plan.py`、`tools/map/build_map.py` | 新地圖（代號 brv）的正本與產生工具：地形、工事地基、射界檢查、障礙物、民房與植被的擺放 |
| `tools/map/gunsite.py` | 列車砲陣地的配置：設施、守備單位、窄軌與電纜溝、整地與地表，由 `build_map.py` 引用；位置照轉車台中心與支線方向算，轉車台搬家會跟著走 |
| `tools/map/coastsite.py` | 瓦勒岬、崖頂觀測所、觀測岬的配置：建築、交通壕、供彈的路、探照燈、鐵絲網，由 `build_map.py` 引用；座標寫死，沉在地裡的建築帶 `sunk` |
| `tools/bake_data.mjs` | 把舊版 `prog.js` 的天賦、細部改裝、套件資料轉成 `assets/data/*.json`（只在舊版資料有更新時才跑） |
| `tools/bake_mods.mjs` | 把舊版整備改裝的選項說明轉成 `assets/data/mods.json`（**產生出來的，不手改**） |
| `tools/bake_specs.mjs`、`tools/import_specs.gd` | 只更新單位的規格數字（射程、裝填、耐久），模型不動 |
| `tools/map/rails.py` | 鐵路網的線形、縱坡與列車路線（`build_map.py` 呼叫；路線正本在 `plan.py`） |
| `tools/next_version.sh` | 算出合併後會是第幾版（100＋Android 自動打包的次數），匯出時寫進遊戲 |
| `tools/title/title_art.py` | 標題封面的前處理 |
| `tools/bake_minimap.gd` | 照舊版做小地圖底圖 `assets/maps/<圖>/minimap.png`（樹籬、大型物件；**產生出來的，不手改**，地圖或場景物件更新時重跑） |
| `tools/bake_font.py`、`unit_words.gd` | 收集程式、資料、單位模型檔裡用到的字，做成介面字型子集（`unit_words.gd` 由引擎讀出單位與部位名稱） |
| `tools/bake_icons.py` | 用程式畫出全部圖示，排成圖集 |
| `tools/bake_thumbs.py`、`tools/thumbs.gd` | 用遊戲的模型拍出整備縮圖與百科線描圖，排成圖集 |
| `tools/sound/` | 聽音工具：開遊戲把聲音錄下來，量音量、爆音、手機喇叭聽到的音量（用法見裡面的 `README.md`） |
| `tools/bake_skins.py` | 用程式算出介面材質（鐵板、按鍵、紙） |
| `tools/bake_icon.py`、`assets/icon/` | 從封面圖 `assets/title/abendrot.webp` 裁出 Android App 圖示（圖檔**產生出來的，不手改**；換封面時重跑，並把 `boot.gd` 的 `SHELL` 加一） |
| `tools/android_template.sh` | 裝 Android 的 Gradle 打包範本到 `android/`（不進倉庫）並編譯 Google 登入外掛；匯出 APK 前要先跑 |
| `tools/blender/hq.py`、`tools/import_hq.gd` | 前進基地（選單背景）的模型與地面遮罩 → `assets/maps/hq.scn`。舊場景是 `hq_old.scn`（`tools/bake_hq.mjs` 轉的，開發參數 `--oldhq`） |
| `tools/mesh_io.gd` | 兩支匯入工具共用的模型讀取 |
| `web/` | 匯出的網頁版（**產生出來的，不手改**） |
| `tests/run_all.sh` | 整套回歸測試（說明在 `tests/README.md`） |
| `tests/checks.gd` | 規則與資料檢查 |
| `tests/fx-gait.gd` | 特效與步態檢查（腿不會被拉長、粒子池、口徑分級），約一秒 |
| `tests/web-smoke.mjs` | 網頁版冒煙測試 |
| `tests/web-portrait.mjs` | 直拿時畫面轉 90 度的測試 |
| `tests/web-import.mjs` | 舊版進度匯入測試 |
| `tests/web-cloud.mjs` | 雲端存檔實測（會用匿名測試帳號讀寫正式的 Firebase 專案，測完自己刪掉；只在主人同意時跑） |
| `tests/menu-drag.gd` | 拖動捲動選單清單時放開不會按到鍵、點一下仍有效（要 xvfb-run，`run_all.sh` 會跑） |
| `tests/android-cloud.gd` | Android 版雲端存檔（REST）實測，在桌面跑：`godot --headless --path abendrot-godot -s tests/android-cloud.gd -- --cloud-android`（同樣讀寫正式專案、測完刪掉；Google 登入要實機才測得到） |

## 建置

```sh
godot --headless --path abendrot-godot --import
godot --headless --path abendrot-godot --export-release Web web/index.html
```

需要 Godot 4.7.2 與同版本的匯出範本。改完要跑 `sh abendrot-godot/tests/run_all.sh`（見 `tests/README.md`）。

Android APK：正式版由 GitHub Actions 打包（`.github/workflows/android-apk.yml`，固定金鑰）。本機要試打包：先 `sh abendrot-godot/tools/android_template.sh`（裝 Gradle 打包範本並編譯 Google 登入外掛；要 JDK 17 以上與 `ANDROID_HOME`），再 `godot --headless --path abendrot-godot --export-debug Android data/abendrot.apk`（輸出在不進倉庫的 `data/`）。Godot 編輯器設定裡要填好 SDK 與 JDK 路徑、除錯用簽章金鑰。只出 arm64 一種；**換一把金鑰簽出來的 APK 不能直接蓋過舊的，要先解除安裝**（存檔會跟著消失），而且 Google 登入只認登記過的正式金鑰（除錯金鑰的 APK 只能用幽靈帳號）。APK 有雲端存檔（v0.98.0 起），沒有匯入舊版進度（那項靠瀏覽器）。

本機看畫面（直接進戰場）：`xvfb-run godot --path abendrot-godot --rendering-driver opengl3 -- --shot=輸出.png`（跑 90 幀後存圖結束；可加 `--frames=數字`、`--walk`、`--fx`、`--orbit=`、`--zoom=`、`--debug=`）。

拍選單畫面：加 `--menu=home`（或 `sortie`、`loadout`、`talents`、`settings`、`book`、`debrief`；`debrief` 再加 `--report` 直接看數據報告）與 `--shot=輸出.png`。拍整個流程：`--battle --evac --flowshot=輸出.png --frames=140`。

檢查全部單位：`xvfb-run godot --path abendrot-godot --rendering-driver opengl3 res://scenes/gallery.tscn -- --page=0 --shot=輸出.png`，`--page` 從 0 到 11。

## 模型有更新時重新轉檔

```sh
cd abendrot-godot/tools && node bake.mjs          # 需要 abendrot-game 的 node_modules
godot --headless --path abendrot-godot -s tools/import_models.gd
godot --headless --path abendrot-godot -s tools/import_models.gd -- --only=panzerlok,mob_tz     # 只換這幾台（檔名看 assets/units/catalog.json），別的單位不動，下面兩支補丁也不用跑
godot --headless --path abendrot-godot -s tools/open_embrasure.gd    # H669 砲廓的射口在舊版模型裡被一片混凝土封住，每次重新轉檔都要挖開
```

## 地圖有更新時重新產生

地圖的正本是 `tools/map/plan.py`（配置）與 `tools/map/build_map.py`（地形、擺放、射界與邏輯檢查），改完照順序跑：

```sh
python3 abendrot-godot/tools/map/build_map.py                       # 約 40 秒；最後會列出檢查結果，要 0 個問題（需要 numpy、scipy、中文字型）
blender --background --python abendrot-godot/tools/blender/flora.py && godot --headless --path abendrot-godot -s tools/import_flora.gd   # 植被模型有改才需要
godot --headless --path abendrot-godot -s tools/import_map.gd && godot --headless --path abendrot-godot --import
godot --headless --path abendrot-godot -s tools/bake_minimap.gd
```

開發時可用 `--at=x,z` 從指定位置出發、`--dz=1` 換登陸點、`--nofoes` 不放敵方單位、`--fire` 每秒開一砲、`--gat` 機砲連射、`--walk[=速度]` 自動往鏡頭方向走、`--grace=秒數` 開場多久內敵人不會發現座機（預設 3）、`--seed=數字` 固定這次的隨機編成、`--report` 當成座標一直被回報（測砲擊）、`--mod=armR:c88,back:how` 指定配備、`--backfire` 定時用背部武器。加 `--log` 會把戰場訊息（跳彈、擊毀、橫幅）也印到主控台。

## 畫面做法（和舊版不同的地方）

- Godot 的表面著色器一次只能輸出一張畫面，所以每個模型放兩份：本體畫顏色（第 1 層），分身畫編號（第 2 層）。新增任何看得見的模型都要經過 `Gfx.dress()`，否則不會有描邊。
- 粒子也一樣有顏色版和編號版兩份（`Particles` 會自己建），兩份共用 `particle_common.gdshaderinc`，形狀才會一致。粒子的運動公式也在那裡（阻力加重力的公式解），腳本不逐顆計算。
- 編號畫面不能直接把編號當顏色寫，很暗的數值會被算繪器壓掉；編碼方式寫在 `shaders/ident.gdshader` 開頭。
- 陰影用 Godot 內建的平行光陰影（硬邊）。光影在著色器的 `light()` 裡算，數值照 `docs/ART_STYLE.md`。
