# 《往日餘暉》共用開發規則

2026-12-17 建立，格式參考《零號病例》的 `docs/RULES.md`，內容依本作改寫。這是所有 AI（Claude、GPT、Gemini、Copilot 等）唯一要從頭讀完的規則。接著看 `docs/HANDOFF.md`（現況）與 `docs/MODULE_MAP.md`（模組位置）。主人的設計決定在 `docs/DESIGN.md`，**用關鍵字搜尋這次要改的那一塊，不要整份讀**。

## 一、開工與決策原則
1. 從最新的 `main` 開始。在雲端 Claude Code 對話裡，使用系統指定的分支名稱；能自己取名時用 `feat/…`、`fix/…`、`docs/…`。先看 `git log --oneline -5` 和 `更新說明.txt` 最上面 30 行。
2. 主人只是問問題或討論：只回答，不改檔案。主人明確要求做：才動手，已要求的範圍一路做完。
3. **先停下來提 2～4 個方案給主人選**（推薦的放第一個標「（推薦）」）：新系統、改核心規則（傷害、殉爆、平衡、存檔）、刪內容、有兩種以上合理做法、會讓舊測試失敗。
4. 主人的要求有兩種以上讀法時，先照最可能的讀法做，回報裡寫出是照哪一種讀法做的。
5. 把主人的要求拆成清單，做完逐條對照。只改這次要求的東西，不順便重構、格式化、改名。

## 二、主人親自定案的鐵律
- **用語**：一律用台灣繁體中文用語，禁簡體字與中國大陸用語（常見誤用：視頻→影片、激活→啟用、默認→預設、信息→資訊／訊息、菜單→選單、用戶→玩家、點擊→點／按、質量→品質、反饋→回饋、屏幕→螢幕、暴擊→爆擊、優化→改善、項目→專案、鼠標→滑鼠）。寫完新文字對照 `docs/WRITING_STYLE.md` 檢查。
- **主人只有安卓手機**：介面以手機橫拿為主，直拿時整頁轉 90 度；不要叫主人開電腦軟體（建模一律用 Blender 的 Python 腳本）。
- **模型**：每種單位都是獨立模型，不拿別的單位零件拼湊；同系列不同型號才可共用車體。可打掉的部位各自獨立成一個模型。
- **畫風**：照 `docs/ART_STYLE.md`；整個畫面一起處理，不在場景裡混用平滑風格的東西。
- **原創**：不照抄其他遊戲的介面外觀、標誌、名稱；主人說「像某某遊戲那樣」時，只取玩法上的概念，用本作畫風重做。
- **寫實**：主人喜歡硬核、寫實。陣地配置、裝甲、彈種、殉爆要說得出道理（例如碉堡後門要接交通壕、障礙物放在進攻路線上）。
- **不穿模、不懸空**（主人 2026-12-20）：所有單位、設施、工事與場景物件都不能穿模或懸空；放在坡面上要順著坡面貼合地形，零件的活動範圍要留空間。細節見 `docs/DESIGN.md`〈設計鐵則〉。
- **敵人不撤退**（主人 2026-12-20）：敵方是機器，受挫只會進攻更猛烈；後撤只能是誘敵圈套。
- **平衡**：抓在「有挑戰但不至於被壓著打」。
- **地圖與任務**（主人 2026-12-18）：一張作戰地圖的任務就是一開始定好的作戰目標，全部完成才是勝利，沒完成就撤離或被擊毀都是失敗；說明不寫會隨機的東西（說出來就不叫隨機）。不留測試用地圖，之後每種玩法都做專門的地圖。
- **地圖做完要實際走一趟**（主人 2026-12-18）：每次設計或修改地圖，都要用無敵機甲從每個登陸點沿路走到各作戰目標（`tests/walk-l1n.mjs` 的做法），沒有卡住才算完成；防禦設施要用視線檢查射界，不能被房子或地形擋住。
- **所有砲兵類都要真的發現玩家才打**（主人 2026-12-18，2026-12-20 擴大到所有砲兵類，含榴彈砲、迫擊砲、火箭砲、岸防砲台、列車砲、導彈）：要有部隊、觀測所或偵察真的看到、回報座標；砲兵依口徑裝填，輪與輪之間要有喘息時間，迫擊砲可以頻繁；遠處火砲的裝填提示不顯示（會暴露砲位）。
- **介面一律分手機與電腦檢查**（主人 2026-12-17 定的常設規則）：
  - 每個介面（基地、整備、技能樹、百科、設定、戰場、撤離、結算、過場）都要在手機橫拿（含整頁轉 90 度）、手機直拿、平板、電腦四種版面看過截圖。
  - 面板內容放不下時要能捲動（`#mp`、`#hqm` 等面板用 `game.js` 裡的拖曳捲動清單），不能被別的面板或按鈕擋住；重要按鈕（出擊、完成、撤離）要不必捲動就看得到。
  - 版面要自動適應螢幕大小：字級由 `resize()` 依短邊計算（12 的整數倍實體像素），尺寸用 rem 或百分比，不寫死像素。
  - 長按或框選不能跳出瀏覽器的選取、複製、下載圖片選單：全站 `user-select:none`、`-webkit-touch-callout:none`、`-webkit-user-drag:none`，並攔截 `contextmenu`、`selectstart`、`dragstart`。
  - 用 `tests/ui-sizes.mjs` 巡檢（會列出超出畫面的元素並截圖到 `/tmp/ui`），再親眼看截圖。

## 三、原始碼架構
- 可編輯的正本：`abendrot-game/game.js`、`models.js`、`xr.js`、`snd.js`、`tpl.html`、`renderer/gfx.js`、`blender/blib.py`、`abendrot-game/*.py`。
- 產生出來的檔案（**不准手改**）：`abendrot-game/index.html`（正式版）、`dev.html`（測試版，不進倉庫）、`o.js`（不進倉庫）、`px.woff2`（字型子集）、`bl0.js`、`bl.js`（Blender 匯出的模型）。
- 建置：`cd abendrot-game && python3 build.py`。它會列出字型缺字（`missing [...]`），有缺字要處理。
- 重建模型（需要 `bpy`、`numpy`），順序固定：`turret.py → mechs.py → undertaker.py → tank_art.py → rkmount.py → fort.py → newunits.py → quad.py → indep.py → backgun.py → plane.py → scout.py → igel.py → commander.py → hornet.py → walker.py → drone.py → bomber.py → tv.py → rb.py → th.py → tvp.py → thp.py → spider.py → train.py → pzug.py → tz.py → silo.py → gen4.py → longgun.py → newarms.py → addon.py → casemate.py → h669.py → r667.py → tobruk.py → fieldmg.py → grw34.py → ostelle.py → m272.py → fcp.py → pak43.py → pak40.py → nebel.py → flak.py → opel.py → q151.py → mgb.py → wach.py → flak88.py → fh18.py → battgen.py → build.py`。
- 雲端新環境建置前：`pip install bpy fonttools brotli numpy`、`cd abendrot-game && npm i`，再 `ln -s ../abendrot-game/node_modules renderer/node_modules`（`renderer/gfx.js` 要找得到 three）。
- 新增單位時：模型腳本、`models.js` 的建構函式、`game.js` 的 `TY`（出場清單）、`WHO` 與 `PT`（百科）都要加。
- 用腳本做字串替換時，先確認舊字串存在、換完看 diff，避免沒換到卻以為換了。
- 全域新增函式、常數、CSS id／class 前先 `grep` 防撞名。

## 四、測試
- **Godot 版整套測試交給 GitHub 分工跑**（主人 2027-01-02：「直接改成分給github試試看」）：推送的最後一筆提交訊息裡寫 `[整套檢查]`，`.github/workflows/tests.yml` 就開 15 台電腦同時跑，約 9 分鐘；15 台全綠才能部署。平常改東西只在本機跑相關的段落。新的戰場檢查照樣加在 `run_all.sh` 的 `sim_moves`，會自動分到某一台。
- 舊網頁版的測試是 `tests/*.mjs`（puppeteer，開 `dev.html` 實際跑遊戲），用法見 `tests/README.md`。
- 每次改完至少跑 `regression.mjs`；改到畫面要跑 `phone-layout.mjs` 並親眼看截圖（橫拿 800×360、直拿 360×800 都要看）；改到哪個系統就跑那個系統的測試。
- **改到 3D 模型（`abendrot-game/*.py` 或 `blender/*.py`）一定要跑懸空零件出廠檢查**：`blender --background --python tests/check-floating.py`（或 `-- 腳本名.py` 聚焦單支），確認無新增懸空／脫離零件，並親眼看截圖（含像素解析度下小底座是否顯空）。
- **可旋轉砲塔／武器出廠必查（主人 2026-12-27）**：
  - **360° 旋轉穿模掃掠**：凡是有可轉砲塔的單位，改完模型都要跑 `blender/check_turret_sweep.py`（每 5° 掃掠 72 個角度）確認不會穿模或撞到車體固定件。
  - **連俯仰一起查、打掉部位也要查**：露天砲架用 `blender/check_gun_sweep.py`，從射口伸出去的用 `check_aim_sweep.py`，哨站用 `check_wach.py`，大黃蜂用 `check_hornet.py`，雙旋翼直升機用 `tests/check-heli.py -- th`（或 `thp`）；用法寫在各檔開頭。遊戲裡打掉一個部位後有沒有東西浮在半空，由 `abendrot-godot/tests/air-break.gd` 把關，有就補進 `scripts/battle/hanging.gd`。
  - **百科射界與轉車身檢查**：確認無砲塔／固定戰鬥室載具（如 `fallbeil`、`mob_gh`、`mob_gf`、`mob_tk`）在 `book_demo.gd` 的 `_gun_arc()`／`_hull_turn_demo()` 有正確限制射界並改以轉車身示意，不可因缺 `sp.arc` 或空虛擬砲塔節點掉回 `±1.2 rad` 亂甩砲管。
  - **武器攻擊類型與砲口位置檢查**：逐台核對主／副武器的射擊類型（直射 `gun`、曲射 `lob`、噴火 `flame`、機槍 `mg`、火箭 `salvo`；固定車體副砲須沿 `unit.yaw` 發射），並比對 `muz`／`muz2`／`muzH` 是否對齊砲管／發射框前端（`bb.end.z`），避免從網格中段或奇怪位置噴出特效。
  - **百科縮圖同步更新**：凡是模型有改動，必須重跑 `python3 abendrot-godot/tools/bake_thumbs.py` 更新 `assets/ui/book.png`／`gear.png`，再跑 `tests/book-figure.gd --acts` 與 `tests/run_all.sh rules`。
  - **重新轉入 Godot 模型後的必跑補丁**：每次跑完 `abendrot-godot/tools/import_models.gd`，**必須**接著跑 `tools/import_buildings.gd`（否則 `flugzeughalle` 機庫、`treibstofflager` 油庫、`gefechtsstand` 指揮所、`radarstation` 雷達站會被覆蓋回舊外形）以及 `tools/open_embrasure.gd`（否則 H669 砲廓射口會被封死），之後再重拍縮圖與匯出。只改幾台時改用 `tools/import_models.gd -- --only=檔名,檔名`，不會動到別的單位，也就不必跑這兩支補丁。
  - **瞄準點與貼地資料要跟著重算**（主人 2026-12-27：之前改了模型沒重算，鎖定會瞄到空的地方）：`tools/bake_aim.gd -- 檔名…`（只算那幾台，幾秒）與 `tools/bake_wreck.gd`（跑完再 `--import` 一次）。
  - **只改規格數字**（射程、裝填、耐久，正本在 `abendrot-game/emplace.js`、`mobile.js`）：`node tools/bake_specs.mjs` → `tools/import_specs.gd`，不必重轉模型。**`P` 裡每個部位的耐久與裝甲例外**：它們存在部位節點上，`import_specs.gd` 不會改到，要跑 `node tools/bake.mjs` → `tools/import_models.gd -- --only=<單位>`。
  - **地圖原稿改了一定要重建**：`tools/map/plan.py`、`build_map.py` 改完要 `python3 tools/map/build_map.py` → `tools/import_map.gd` → `tools/bake_minimap.gd`，原稿和 `assets/maps/brv/` 一起進同一個 commit；再跑 `climb`、`walk-map`、`rail-net` 三支測試。
- **會開動的車輛，履帶和輪子都要跟著轉**（主人 2026-12-30：「坦克履帶那些沒有動是正常的嗎」）：敵我車輛、列車、拖車都算，轉多快照實際走的距離，停下、打斷、陣亡就不轉。新車輛在 `abendrot-godot/tools/roll_mesh.gd` 的 `SPEC` 加一行、在 `tests/rolling.gd` 的盤點表列進去（沒列就不會過）；百科的「行駛」會自動跟著動。
- **不會動的東西不是車輛**（主人 2026-12-27：「把設施建築當作車輛了」）：建築、工事、火砲陣地毀掉後留在原地，不下沉、不歪斜；鐵道車輛留在鐵軌上。`scripts/units/unit.gd` 的 `_come_down()` 統一決定，新增固定設施要讓 `is_static` 成立；`tests/buildings.gd` 會自動把所有單位都驗過。
- 新功能補一支聚焦測試。
- 觸控測試的 `deviceScaleFactor` 要設 1：設 2 時 puppeteer 送出的 touchMove 座標會減半，會誤判。
- **誠實回報**：沒跑的寫「未測試（原因）」，不能寫通過。手機實機一律寫「待主人實機驗收」。

## 五、發布流程（照順序）
1. 改原始碼、建置、跑測試。
2. 真的需要時才更新試玩版（主人 2026-12-30，見 `AGENTS.md` 硬規則第 5 條），平常用工作台給主人看。舊網頁版的試玩版是 claude.ai 作品（slug `7e5fc4c5-a117-4eab-9734-d8ee66ff9a29`，公開，標題 Abendrot）：`publish_files` 帶 `shared_live="public"`、`artifact_title="Abendrot"`，`base_version` 用最新版本。**不另開新作品**。
3. 寫紀錄（Godot 版的版本號由打包次數自動產生：100＋GitHub Actions 的次數，`tools/export_web.sh` 與打包流程會寫進遊戲，**不要手改版本號**）：`更新說明.txt` 最上面加一段；`docs/VERSIONS.md` 表格最上面加一行；`docs/HANDOFF.md` 照第七節改寫。
4. 一個 commit（訊息用 `v版本：` 開頭），推上 `main`，或開 PR（主人要求走 PR 時）。
5. 回報主人。

上面第 2、4 點是舊網頁版的做法。**Godot 版照下面的順序**（在倉庫根目錄執行，腳本在 `tools/release/`，用法寫在各檔開頭）：
1. 整套測試交給 GitHub 跑（推送的最後一筆提交訊息寫 `[整套檢查]`，約 9 分鐘），15 台全部通過才往下做。只改文件或工作台不用跑，由 `tools/release/need_tests.py` 判斷。網頁版停止維護（主人 2027-01-02），不匯出、不測、不部署，`abendrot-godot/web/` 停在第 183 版。
2. 主人在對話裡同意過部署才繼續。`SHELL` 要加一（得重裝 APK）時先告訴主人。
3. `python3 tools/release/notes.py 說明檔 "VERSIONS 那一格"`：寫好三份紀錄，版本號自動查。
4. `sh tools/release/ship.sh 提交訊息檔 PR內文檔`：提交、開 PR、等「可以合併」打勾、合併、把開發分支對齊 `main`（放背景；整套測過之後只加紀錄的話約一分鐘）。
5. `sh tools/release/check.sh main的提交編號`（背景）：等手機版、電腦版兩個打包流程跑完，核對 APK、更新包、Windows 版都是這一版。
6. 用推播提醒主人，並把 `docs/VERSIONS.md` 那一行的「見 main」補成 `main` 的提交編號（下次提交一起帶上）。

## 六、回報給主人的格式
- 繁體中文、簡短好讀（主人用安卓手機閱讀）。稱呼「主人」。
- 先答問題，再講結果；附遊戲連結；列出實際通過的測試、未測試和原因、待主人決定的事。
- 主人問「是什麼意思」時，用遊戲裡的具體例子回答。

## 七、`docs/HANDOFF.md` 的寫法
1. 只寫現況，固定 5 段，標題和順序不變：`## 1. 目前版本`、`## 2. 進行中的 PR`、`## 3. 待主人決定`、`## 4. 待辦`、`## 5. 已知問題`。每次是**改寫**這 5 段，不往後加。
2. 每版的經過寫在 `docs/VERSIONS.md` 和 `更新說明.txt`，不寫進 HANDOFF。架構、規則、設計決定寫進 `docs/MODULE_MAP.md`、`docs/RULES.md`、`docs/DESIGN.md`。
3. 條目寫成 `- **D-001**：…`（待決定）、`- **T-001**：…`（待辦）、`- **K-001**：…`（已知問題），號碼接著用過的最大號往下編，結案的號碼不重用。
4. 結案：把那一條從 HANDOFF 移到 `docs/VERSIONS.md` 最後的「結案紀錄」表，寫上結案方式（完成的版本，或「不做 主人 年-月-日 原因」）。

## 八、對話流程
1. 主人訊息有問句，答案放回覆最前面。
2. 討論告一段落時：已定案的寫 `docs/DESIGN.md`，未定案的寫 `docs/proposals/PROPOSAL_<主題>.md`，兩者都在 `docs/HANDOFF.md` 加 D／T 編號。
3. 能自己測的不要丟給主人測；工具第一次失敗時，先找替代方法。
4. 強制推送要先問主人。

- 鏡頭（主人 2026-12-17）：遊戲視角以 v0.48.0 為定案，唯一例外是 v0.57.4 依主人要求把落地預設俯角改成 pitchO -0.3（主人嫌一開始像鳥瞰）（game.js 的 camLock/camFree 取景）。沒有主人交代，任何功能都不准改主鏡頭的距離、俯角、注視點（v0.49 曾為空中目標加 airK 壓低鏡頭，主人不滿，已於 v0.57.3 拿掉）。Godot 版第 172 版起有一個主人同意的例外：鎖定敵機時平滑抬高、打完平滑回到原本角度（主人 2026-12-29：「可以 然後要平滑的過渡」，見 DESIGN）；其他情況照舊不准動。

## 九、Godot 版的長期指示（主人在對話裡說過、一直有效）
- **檔案**：一個檔案只管一件事，一次分好；能重建的就重建，不硬搬舊程式。
- **要先給主人看過才放進遊戲**：新聲音、新模型、畫面改動。放在同一個工作台頁面，不另開新頁（`workbench/README.md`）。
- **不主動加煙**：只有受損的單位冒煙；煙幕彈與建築倒塌的塵土不算。
- **敵人命中部位的螢幕外觀不改**，`tests/golden/foe_*.png` 不更新。畫面預設（細像素 320、網點關、描邊開）不改。
- **提示音乾脆利落**：越短越好，只是提醒；真正長的呼嘯聲給攻擊本身用。聲音要和動作對上。主人不喜歡乾淨的電子合成提示音。主人選定的聲音不要再換。
- **列車**：行駛中碰到座機，座機就撞毀；只有列車砲有地面警戒區，其他砲兵不標落點。
- **座機的高爆彈打在地上沒有爆風傷害**：主人說先這樣，不用再問。
- **APK 一律由 GitHub Actions 打包**，不在對話裡自己打包傳給主人。
- **聲音授權**：只用 CC0。查過不能用的 Freesound 編號：387508（混了商業遊戲音效）、758467 與 107640（來源或授權不明）、132929（疊了別人的素材包）、340566 與 346299（錄音本身破音）、712918 與 202098（頁面擋掉抓取）。
- **做完要提醒**：主人常常離開去做別的事，部署好用推播通知。回報要有實際數字，沒測的寫「未測試」；主人會抽查。
