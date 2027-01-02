# 往日餘暉（Abendrot）：給所有 AI 的入口

手機可玩的像素風步行戰車射擊遊戲。現行版本是 Godot 版（`abendrot-godot/`：Android APK、Windows 版，網頁版 2027-01-02 起停止維護）。舊網頁版的試玩作品是 <https://claude.ai/artifact/Gc6wA4qVwheBMpXuUg1mtU>，單檔成品在 `abendrot-game/index.html`。

**硬規則（細節見 `docs/RULES.md`）**
1. 一律使用台灣繁體中文與台灣用語，禁止簡體字與中國大陸用語；遊戲文字、文件、回報都一樣。
2. 每種單位都是獨立模型，不准拿其他單位的零件拼湊；同系列不同型號（掘墓者甲、乙、丙、丁型）才可以共用車體。
3. 畫風照 `docs/ART_STYLE.md`，不另寫一套渲染；不照抄其他遊戲的介面外觀、標誌或名稱。
4. 唯一可編輯的原始碼是 `abendrot-game/*.js`、`abendrot-game/tpl.html`、`renderer/gfx.js` 與建模腳本；`abendrot-game/index.html`、`bl.js`、`bl0.js`、`px.woff2` 是產生出來的，**不准手改**。
5. 平常要給主人看的東西放工作台（同一頁，不另開新頁，見 `workbench/README.md`），原始碼推到這個倉庫。試玩版不必每次跟著更新，真的需要時才更新：例如改的地方要重新走一次流程才看得到，讓主人直接去試玩版看比較省事（主人 2026-12-30）。
6. 不准自己合併 PR；主人在對話裡說「可以合併」才合併。
7. 不准為了讓測試通過去刪測試或放寬檢查。
8. 部署前一定要跑整套測試，而且交給 GitHub 分工跑：推送的最後一筆提交訊息裡寫 `[整套檢查]`，「整套測試」15 台全部打勾才算過（約 9 分鐘）。回報要附那一次執行的網址；沒跑就寫「未測試」，不准說通過。
9. 合併到 `main` 一律走 PR，要等 GitHub 的「可以合併」打勾。只改文件或工作台會自動放行，其他都要整套通過（規則在 `tools/release/need_tests.py`）。沒過就查原因，不准繞過、不准關掉這道檢查。

開工前依序讀（只讀需要的部分）：
1. `docs/RULES.md`：共用開發規則（Godot 版的部署步驟在第五節，主人的長期指示在第九節）
2. `docs/HANDOFF.md`：目前版本、待主人決定、待辦、已知問題
3. `docs/MODULE_MAP.md`：要改的東西在哪個檔案
4. `docs/DESIGN.md`：主人的設計決定，用關鍵字搜尋這次要改的那一塊
5. `docs/ART_STYLE.md`：畫風規格（改畫面、做模型時讀）
6. 要加新聲音或新模型：先放上工作台給主人看，主人點頭才放進遊戲，做法在 `workbench/README.md`
7. 要動聲音：先跑 `sh abendrot-godot/tools/sound/setup.sh` 裝聽音工具（裝過會直接略過；這個專案的雲端環境開新對話時會自動裝），用法在 `abendrot-godot/tools/sound/README.md`，改完要用它量過

規則有衝突時，以主人（了白）在對話裡最新的明確指示為準，並在回報裡寫出衝突。
