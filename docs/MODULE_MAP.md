# 模組位置（MODULE_MAP）

只寫「東西在哪個檔案」，不寫行號（行號會一直變；要找用 `grep -n "function 名稱" 檔案`）。新增、搬移、改名列出的函式時，同一次更新改這張表。

## 原始碼

| 檔案 | 用途與主要函式／資料 |
|---|---|
| `abendrot-game/game.js` | 遊戲主程式。音效：`SB` 解碼、`playS`、`SND`、`BRKS`（部位破壞音候選）。背景音樂：`BGM`、`bgmScene`、`bgmSync`。特效：`smoke`、`dust`、`sparks`、`flash`、`fire`、`splinter`、`boom`、`muzzle`、`detach`。機體動作：`setup`、`gait`、`pose`。傷害：`kill`（擊毀與殉爆、頭上「擊毀／喪失戰鬥能力」）、`breakPart`（部位被打掉：砲塔、引擎殉爆機率在這裡）、`hurt`（玩家命中紀錄）、`hurt0`（裝甲、跳彈、傷害計算）、`splash`（範圍傷害）。射擊：`shoot`、`stepShots`、`launch`、`stepRockets`、`fireSlot`（雙臂武器、主砲彈種）、`fireBack`（背部飛彈／曲射砲）。右上角：`hitCam`。介面：`hud`、`banner`、`label`、`stepLabs`、`resize`、開火鍵拖曳（`#bc` 的 pointer 事件）。改裝與彈藥：`MODS`、`WT`／`CAP`／`ENG`／`ACAP`／`ATURN`／`AHP`／`wt`（組裝重量、承載、功重比、手臂承重）、`capOf`／`mixOf`／`fillCan`（每門砲的裝彈量，88 長砲管換算）、`useKit`（維修／彈藥背包）、`AT`（主砲彈種表）、`fixLoad`、`setAT`、`cycleAT`、`calcLD`、`applyMod`、`loadUI`、`modUI`、`AM`（彈藥上限）。天賦與改裝進度：資料在 `prog.js`（`SK` 四條路線、`SUB` 六槽、`KITS`／`KIT_IDS` 九國聯軍套件、`migrateTree` 舊存檔轉換）；`game.js` 的 `TS`、`tpEarn`、`tpCap`、`has`、`tpAvail`、`locked`、`skBuy`、`skDrop`、`skReset`、`skUI`、`buyItem`、`upKit`、`mTabSet`、`canStat`（主砲實際數值）。地圖與軍階：`MAPS`／`MAPO`（地圖資料表：地形、場景、小隊、任務、空降點、標示、迷霧；`PATROLS_A`／`MS_A`／`DZ_A` 是灰燼平原，`PATROLS_B1`／`MS_B1`／`DZ_B1` 是等級一樹籬區）、`loadMap`、`groundH`（重算地面）、`buildMbg`／`mapCol`（小地圖底圖）、`grpOn`（小隊出場條件）、`RANKS`／`rankI`／`xpAdd`／`mapOpen`／`msOpen`（軍階與解鎖）、`hedgeBlock`（樹籬擋路與推倒）。地圖大小與分區：`HALF`／`MW`（目前地圖半寬與小地圖寬）、`groundSize`、`BIGX`（無縫大地圖外圍小隊）、`SEC_E`（分區東區小隊）、`SEC`／`secDead`／`secMove`／`secStep`（換區、擊毀紀錄、隔區砲擊）。戰區（v0.64.0，等級一五大區）：`DZ_L1`、`PATROLS_L1A`／`L1C`／`L1D`／`L1E`、`LAND`／`ALL`／`MS_L1`（任務）、`SDESC`、`TH`（各戰區的連動來源）、`thL`（這次出擊的配置）、`thPick`／`grpIn`（隨機配置、可選小隊）、`thNew`（配置與入口相鄰關係）、`gatesOf`／`placeGates`（入口）、`thAlive`／`thStep`／`thInfo`／`thLine`（連動：砲擊、空襲、指揮加成 `c3K`）、`gateGo`／`gateStep`／`gateEnd`／`secGo`／`gateStepF`（換區過場）、`landStart`／`landStep`／`landEnd`（登陸艇搶灘；連線時 `landS.cs` 是隊友的登陸艇）、`beachFire`／`BF`／`bfSrc`（灘頭預先標定火力：潮間帶上的遠距機槍與曲射）、`bfBurst`／`bfQ`（一串機槍彈）、`beachAmb`／`stepLC`／`beachDress`／`beachClear`／`BD`（灘頭戰場氣氛：全灘頭砲擊、燃燒殘骸、草火、後續波次登陸艇、每次出擊重擺）、`mkGroup`（一個小隊出場）、`drawTac`／`mapDraw`（戰術圖）。等級一合併大地圖（v0.66.0）：`MAPS.l1n`、敵人配置 `G1`（未鏡像座標，`mirG` 依鏡像換算）、任務 `L1N_LAND`／`L1N_ALL`、連動 `TH.L1U`／`thStepU`／`uAlive`、戰術圖 `drawTacU`／`tacImg`、各區敵情 `regInfo`。護送：`escStart`、`escStep`、`truckHit`、`escClear`。基地與任務：`MS`（目前地圖的任務）、`DZ`（空降地點）、`msnFail`、`msn`、`msnKill`、`msnStep`、`msnMap`、`objHUD`、`hqStep`、`hqUI`、`drawDZ`、`hqPage`、`goHQ`、`sortie`、`mode`（hq／field）。空投：`dropStart`、`dropStep`、`dropEnd`、`stepCine`、`cineClear`。百科：`PT`（零件說明）、`WHO`（單位清單、陣營）、`whoUI`（`keep` 保留捲動位置）、`stage`、`part`、`stepShow`。瞄準與視角：`toggleLock`／`lockCand`／`alock`（手動鎖定）、`QUIET`（戰場提示過濾）、`WARN`／`warn`（衝著你來的威脅照樣顯示，並送到黃色戰場訊息）、`setFree`、`camFree`、`setFPV`、`camFPV`、`cockpit`、`ckDash`、`fpvBody`。敵人：`TY`（敵人種類）、`PATROLS`、`GEN`／`GENL`／`GENK`（世代）、`hoverFx`（浮升扇推力光與揚塵）、`HPK`（敵人耐久倍率）、`RNG`（各型射程）、`spawnAll`、`alert`（伏擊組觸發）、`roleGoal`（含誘餌後撤）、`patrol`、`retarget`、`nextTarget`、`stepFoe`、`howAI`、`podAI`、`safe`（著陸後短暫不被發現）。地圖：`reveal`、`drawMap`。流程：`rest`（撤離回基地）、`hot`、`save`、`buildP`（建立座機）、`reset`、`step`（主迴圈）。測試掛鉤：`window.g`（只在 `dev.html`） |
| `abendrot-game/models.js` | 模型組裝與場景：`PAL`（色票，座機黑色 `blk`）、`part`、`leg`、`player`、`enemy`、`podPair`、`stdTurret`、`undertaker`、`tank`、`destroyer`、`atgun`、`quadAA`、`artillery`、`bunker`、`scenery`（灰燼平原，含要塞）、`bocage`（等級一樹籬區）、`B1`（樹籬區地點：村、教堂、橋、果園、碉堡線、圈套）、`truck`（聯軍工兵卡車）、`hangar`（機庫）、`leitstand`（指揮所）、`grassField`（草，可傳 `ok` 排除區域）、`grassField`、`eyes`（敵方紅色感測眼與第一代感測桿）、`BASE`、`ATP`、`AAP`、`MINES`、`useBlender`（換成 Blender 模型） |
| `abendrot-game/theater.js` | 等級一戰區的場景（程式積木）：`WIN`（各區在樹籬地形上的視窗）、`AF`（機場跑道與停機坪，整平）、`TN`（聖阿芒鎮）、`RV`（河谷砲坑）、`beach`（灘頭）、`valley`（河谷砲兵區）、`airfield`（機場）、`town`（鎮上）、`lcraft`（登陸艇）、`gateMark`（入口路牌） |
| `abendrot-game/emplace.js` | 接管火砲與工事（v0.68.0）：`EMP` 規格表（20 種：射擊方式、射程、射界、穿甲、傷害、部位與角色）、`emplace()` 用 `vmodels.js` 的 Blender 零件組裝成敵方單位（kind `e`，`noGround` 拿掉展示地板）、`empArmed()`。AI 在 `game.js` 的 `empAI`，佈陣在 `G1`，百科條目 `x_<id>` 自動產生 |
| `abendrot-game/l1n.js` | 等級一合併大地圖 `l1n` 的場景（程式積木）：`build`（樹籬、村鎮、教堂、農莊、森林、白楊、橋、斷橋、淺灘標、灘頭障礙、擱淺登陸艇、海堤與反戰車牆 `cwall`、沙包胸牆 `parapet`、塹壕踏板 `duck`、鐵絲網帶 `wireBelt`、隆美爾蘆筍、彈坑、機場、鎮、砲兵陣地砲坑與掩體、鐵路 `track`、補給站與貨車 `wagon`、海岸補給站、電線桿）、`l1Tex`（地面貼圖上傳給著色器）、`l1Mirror`（東西鏡像） |
| `abendrot-game/net.js` | 連線傳輸層（照搬零號病例即時版 `src/net.js`）：`openNet`（Firebase 開房 `rooms/zc-房號`、WebRTC 直連、轉送、`?net=bc` 用 BroadcastChannel） |
| `abendrot-game/prog.js` | 天賦、細部改裝、各國野戰套件的資料與純計算：`SK`／`NODE`、`RANK_CAP`、`SUB`、`KITS`、`kitOf`、`migrateTree`、`ico`（`data-icon` 徽章） |
| `abendrot-game/mp.js` | 連線合作：`MP` 狀態、`ui`（基地「連線合作」頁 `#hqr`）、`openRoom`／`joinRoom`／`leaveRoom`、`hostGo`／`startField`／`stopField`（出擊、代理座機 `mkProxy`）、`seeded`（同一個亂數種子產生敵人）、`reg`（敵人編號 `nid`）、`tgt`（敵人挑最近的玩家）、`step`（送狀態與敵人快照）、`clientFoes`（隊員套用快照）、`shot`／`rocket`（開火畫面）、`hurtFoe`／`splFoe`／`hitRemote`／`splRemote`（傷害轉送）、`pb`／`kl`（打掉部位、擊毀）、`onMsg`（收訊）。`game.js` 端的對應：`ghostShot`、`ghostRocket`、`endField`、`clientGo`、`mpLock`、`initMP({...})` |
| `abendrot-game/hq.js` | 基地場景與空投道具（程式積木）：`hqWorld`（拱頂機庫、整備架、卡車、帳篷、彈藥、沙包、無線電塔、遠山）、`transport`（運輸機）、`chute`（降落傘） |
| `abendrot-game/xr.js` | 右上角裝甲受損圖：`XR`（`build`、`hit`、`step`、`flashPart`、`fade`） |
| `abendrot-game/snd.js` | 音效取樣 `SB`（base64 OGG）；`SB.click` 是介面按鈕喀聲（取自零號病例即時版 `assets/sfx/click.mp3`） |
| `abendrot-game/bgm.js` | 背景音樂：`bgmSys`（解鎖、交叉淡化、基地／戰場切換、同一首不重頭、勝利過場音、音樂音量） |
| `abendrot-game/outpost.js` | 標題畫面「前線哨所」：雨、閃電、環境音效 `#stormSound` |
| `abendrot-game/bgm/` | 背景音樂與勝利返回音（OGG）與 `CREDITS.txt` |
| `abendrot-game/tpl.html` | 頁面樣板、CSS、按鈕版面（開火圈與圓弧按鈕、`#hc` 右上角、`#ck` 座艙、`#hq` 基地主頁面、`#cine` 空投過場、`#obj` 任務目標） |
| `abendrot-game/build.py` | 字型子集、esbuild 打包，產生 `index.html` 與 `dev.html` |
| `renderer/gfx.js` | 像素渲染核心：`Pipe`（`draw`、`inset` 畫右上角小畫面）、`mat`（材質，`GHOST`、`XMOD`、`GRASS`、`TINT` 選項）、`B`（幾何積木）、`Parts`（粒子）、`TER`／`setTerrain`（目前地形：ash、bocage、beach、merge、l1；l1 的地面用貼圖 `uGT` 與鏡像 `uMir`）、`BCH`／`deep`（灘頭：海岸線、谷口、崖；深水擋路）、`flatZone`（樹籬地形整平）、`BOC`（樹籬區小路、河、田埂格線、橋）、`height`、`rim`、`swamp`（依地形分派）、`hill`、`PLAT`（要塞台地）、`SUN`、`G`（共用 uniform） |
| `renderer/l1ter.js` | 等級一合併大地圖的地形 `L1`：區域 `REG`／`RN`、海岸 `shoreX`、谷口 `DRAWS`、灰柳河 `xr`、淺灘 `FORDS`、橋 `BR`、聖阿芒嶺 `ridgeZ`、地物折線 `feats`（道路、鐵路、支線、反戰車壕、塹壕、鐵絲網）、`initL1`（2 公尺網格：整平、鐵路縱斷面、低窪小路、塹壕）、灘頭砲廓土丘 `L1.CASE`／`L1.padZ`／`flatR`、工事座位整平 `L1.SEAT`、`hL`、世界座標分派 `heightW`／`deepW`／`swampW`／`rimW`、`regionOf`、地面貼圖 `bakeL1`／`groundCol` |
| `blender/blib.py` | Blender 建模工具函式（`reg`、`lathe`、`loft`、`sect`、`ring` 等） |
| `blender/check_draft.py` | 座機模型檢查：手臂俯仰、上半身轉一圈、走路時的穿模與懸空（吃工作台匯出的 `.bin`） |
| `blender/check_arms.py` | 座機 20 種手臂配備的穿模檢查：俯仰全範圍、上半身轉一圈、走路（吃工作台匯出的 `.bin`，一次可以給很多個） |

## Blender 建模腳本（`abendrot-game/`）

依重建順序排列。每支會把零件加進 `bl.js`（`turret.py` 產生 `bl0.js`）。

| 檔案 | 產生的零件 |
|---|---|
| `turret.py` | 砲塔、主砲（`bl0.js`） |
| `mechs.py` | 掘墓者 `e_*`、座機 `p_*` |
| `undertaker.py` | 送葬者低矮砲塔 `u_tur`、火箭莢艙 `u_pod` |
| `tank_art.py` | 守墓人 `t_*`、喪鐘榴彈砲 `a_*` |
| `rkmount.py` | 座機火箭莢艙臂座 `p_rkmR`、`p_rkmL` |
| `fort.py` | 機槍碉堡 `g_hull`、`g_mg`（Godot 版 2026-12-28 起改用 `mgb.py`） |
| `newunits.py` | 八八型反戰車砲 `k_*`、斷頭台 `h_*`、肩掛飛彈 `s_pod`、座機背部飛彈架 `p_msl` |
| `quad.py` | 四聯裝防空機槍 `q_*`（Godot 版 2026-12-28 起改用 `q151.py`） |
| `indep.py` | 拆掉共用：坦克專用砲塔與主砲 `t_tur`／`t_gun`／`t_opt`／`t_mg`、榴彈砲測距儀 `a_opt`、送葬者專用車體與腿 `u_*` |
| `backgun.py` | 敵方背掛榴彈砲 `b_how`、座機背掛曲射砲 `p_how` |
| `igel.py` | 刺蝟自爆車：車體與裝藥 `z_hub`、左右履帶 `z_whlL`／`z_whlR`、汽油引擎 `z_eng`、感測鏡 `z_eye` |
| `commander.py` | 指揮型三足指揮機 `c_hull`、`c_ant`（旋轉雷達）、`c_tur`、`c_gun`、腿 `c_up`／`c_lo`／`c_ft` |
| `hornet.py` | 空中襲擊直升機 `v_hull`、`v_rot`（旋翼軸）、`v_blade`（三葉槳）、`v_tur`、`v_gun`、`v_pod`、`v_fan`（尾推涵道扇） |
| `walker.py` | 兩足自走砲 `w_hull`、`w_eng`（引擎艙）、`w_tur`、`w_feed`（供彈尾艙）、`w_crd`（搖架）、`w_brl`／`w_rec`／`w_blk`（砲身、復進筒、閂體，三根共用）、`w_fcs`（射控機匣）、`w_tray`／`w_ram`／`w_rnd`／`w_cas`／`w_trl`／`w_rop`／`w_grp`／`w_hst`（裝填機構的活動件，動作在 `abendrot-godot/scripts/units/triple_gun.gd`）、`w_opt`／`w_eye`（感測圓頂）、腿 `w_up`／`w_lo`／`w_ft` 左右各一（`L`／`R`） |
| `drone.py` | 空中雜魚無人機 `d_hull`（機身與導管）、`d_prop`（槳葉，四組共用）、`d_gun` |
| `bomber.py` | 俯衝轟炸無人機 `b_hull`、`b_wingL`／`b_wingR`（含尾桁）、`b_prop`、`b_bomb` |
| `spider.py` | 地面雜魚四足爬蟲 `n_body`、`n_tur`、`n_gun`、腿 `n_up`／`n_lo`／`n_ft` |
| `train.py` | 燃料庫 `y_dep`（列車已搬到 `pzug.py`） |
| `pzug.py` | 武裝列車（2026-12-27 整列重做，每節獨立車體）：機關車 `r_loco`、機槍塔 `r_ltur`／`r_lgun`；砲車 `r_gdeck`、`r_gtur`、`r_ggun`；防空車 `r_fdeck`、`r_ftur`、`r_fgun`；導彈車 `r_mdeck`、`r_ers`（豎起架）、`r_rkt`（導彈） |
| `tz.py` | 送葬列車（整台重做）：鐵軌 `tz_rail`、車體 `tz_body`、輪軸 `tz_whl`、砲塔 `tz_tur`、機砲 `tz_gun` |
| `../blender/rkit.py` | 鐵道車輛共用零件：裝甲殼、側板、有輪緣的車輪、轉向架、車端緩衝器與連結器、車底構架 |
| `silo.py` | 導彈基地 `o_silo`、`o_door`（井蓋）、`o_rkt`（彈道導彈）、雷達站 `j_mast`、`j_dish` |
| `gen4.py` | 第四代 Götterdämmerung：`g4_hull`、`g4_core`（反應爐）、`g4_rtur`、`g4_rail`（軌道砲）、`g4_cap`（電容組）、`g4_rad`（散熱片）、`g4_beam`（光束砲）、`g4_up/lo/ft` |
| `longgun.py` | 座機 88 長砲管 `p_c88`（機匣）、`p_b88`（砲管）；手臂種類肩部 `p_shHR`／`p_shHL`（重型臂）、`p_shLR`／`p_shLL`（輕型臂） |
| `newarms.py` | 座機新武器（T-045）：霰彈砲 `p_sct`（機匣）、`p_scr`（轉輪，原點在轉輪中心）、`p_scb`（砲管）；噴火器 `p_flm`、`p_fln`（噴管）；打樁機 `p_pil`、`p_pis`（鋼樁）；背部多管火箭 `p_mrl`（24 根空管）、`p_mrr`（24 支火箭彈頭，照還剩幾支露出來，見 `abendrot-godot/scripts/units/rocket_rack.gd`）、`p_mrm`（車頂架子）。命中外形與砲口位置在 `models.js` 的 `ARM2` |
| `shaft.py` | 座機砲耳軸的鋼軸 `p_shaft`（武器往外滑開時露出來；滑多少在 `abendrot-godot/scripts/units/gun_slide.gd`） |
| `addon.py` | 座機加掛裝甲 `p_adF`（正面）、`p_adSR`／`p_adSL`（兩側） |
| `scout.py` | 偵察型窺伺者（氣墊偵察艇）`s_hull`、`s_fan`、`s_prop`、`s_tur`、`s_gun`、`s_mast` |
| `plane.py` | （只剩舊網頁版用）空投運輸機 `x_plane`、螺旋槳 `x_prop`（1/5 比例建模，`hq.js` 的 `transport()` 放大 5 倍；配色 `PAL.air`） |
| `tv.py`、`rb.py`、`th.py` | 第一代飛機翻新（2026-12-28）：報死鳥觀測機 `tv_*`、渡鴉攻擊機 `rb_*`、鬼臉天蛾雙旋翼直升機 `th_*` |
| `tvp.py`、`thp.py` | 報死鳥、鬼臉天蛾的「試做版本」`tvp_*`、`thp_*`：歸第三代，先只放百科 |
| `opel.py` | 3.7 公分 FlaK 36 的 Opel 卡車 `op_*`（千斤頂 `op_jack` 獨立，開車時往上收） |
| `q151.py`、`mgb.py` | Flakvierling 151 四聯機槍 `qv_*`；MG-Bunker 環形射口機槍碉堡 `mb_*` |
| `wach.py` | 哨站 `wt_*`：木造塔、武器、屋頂探照燈、發電機 |
| `../blender/check_*.py` | 出廠檢查：砲塔 360 度掃掠、碉堡與四聯機槍的射口、Opel 的俯仰、哨站、大黃蜂 |

## 其他

| 路徑 | 內容 |
|---|---|
| `workbench/` | 工作台：主人挑聲音、比畫面、看模型、看台詞的固定網頁，與錄影、混音、匯出模型、檢查的工具（見 `workbench/README.md`） |
| `docs/HISTORY_SOURCES.md` | 戰艦、碉堡、雷達、彈藥庫的史實來源索引：重點、寫在哪、網址、哪些網站讀不到 |
| `docs/terms/` | 德、英、美三國海陸空軍當年真實用語的查證，附出處；遊戲台詞在 `workbench/lines.json` |
| `tools/release/` | 部署 Godot 版：寫三份紀錄（`notes.py`）、開 PR 並合併（`ship.sh`）、部署後核對（`check.sh`、`webcheck.mjs`）；順序見 `docs/RULES.md` 第五節 |
| `sfx/index.html` | 舊的音效試聽頁（主人用代號指出要換的音效） |
| `sfx/ogg/` | 音效原檔與候選 |
| `sfx/synth_gen.py` | 機槍合成音產生腳本 |
| `tests/*.mjs` | puppeteer 測試，見 `tests/README.md` |
| `docs/art/approved-look.jpg` | 主人核准的畫面參考 |

- `abendrot-game/viewer.js`＋`vmodels.js`＋`vtpl.html` → `viewer.html`：模型檢視頁（拖曳旋轉、縮放、部位說明、拿掉屋頂／覆土、橫向全螢幕），`build.py` 一起建；模型清單在 `vmodels.js` 的 `MODELS`。`casemate.py`：R677 側射砲廓（零件 `c677_*`，1/2 比例）。`h669.py`：H669 野砲砲廓＋FK 235(b)（`h669_*`）。`r667.py`：R667 小砲廓＋5 公分 KwK（`r667_*`）。`tobruk.py`：托布魯克坑三型共用坑體＋雙聯 MG 42／5 公分迫擊砲／R35 砲塔（`tb_*`）。`fieldmg.py`：野戰機槍伺服台（`fm_*`）。`grw34.py`：GrW 34 迫擊砲坑（`gw_*`）。`ostelle.py`：前沿觀測所（`os_*`）。`m272.py`：瓦勒岬 M272 砲廓＋15 公分 TbtsK C/36（`m272_*`）。`fcp.py`：砲台射擊指揮所（`fc_*`）。`pak43.py`：PaK 43 十字砲架＋彈藥拖車（`p43_*`）。`pak40.py`：PaK 40 輪轂馬達型（`p40_*`）。`nebel.py`：Nebelwerfer 41（`nw_*`）。`flak.py`：Flakvierling 38（`fv_*`）與 Opel 卡車 3.7 公分（`op_*`）。`flak88.py`：FlaK 36 與射擊指揮儀（`f88_*`、`kg_*`）。這幾支都在 `casemate.py` 之後執行（任何順序），把零件加進 `bl.js`。
- `abendrot-game/fh18.py`：10.5 公分 leFH 18（lf_*）與 15 公分 sFH 18（sf_*）：中央頂柱＋架腳動力滾輪車跑環形軌道、兩段推彈器（ram）、裝藥選擇架（mag）、sFH 液壓吊臂（crane）。
- `abendrot-game/battgen.py`：砲兵連發電機碉堡（gb_*）：兩台柴油發電機、配電盤＋無線電、天線桿、六條地下電纜。
