---
name: abendrot-godot-build
description: 《往日餘暉（Abendrot）》Godot 版建置、測試、模型轉入補丁與發布流程。只要準備跑 Godot 測試、轉入模型或發布版本時使用。
---

# 《往日餘暉》Godot 版建置與測試

依照倉庫 `docs/RULES.md` 第四、五節執行，所有回報一律使用台灣繁體中文。

## 1. 常用測試流程
- 完整回歸測試：部署前交給 GitHub 分工跑，推送的最後一筆提交訊息裡寫 `[整套檢查]`，15 台同時跑約 9 分鐘，全部打勾才算過。連不到 GitHub 時才在本機跑（約 30～65 分鐘，放背景，期間不要改 `abendrot-godot/` 內檔案）：
  ```sh
  sh abendrot-godot/tests/run_all.sh
  ```
  - 網頁版 2027-01-02 起停止維護（主人決定），不匯出、不測、不部署。
- 單獨規則檢查：
  ```sh
  sh abendrot-godot/tests/run_all.sh rules
  ```
- 模型或部位破壞相關必跑：
  - `abendrot-godot/tests/air-break.gd`（打掉部位後是否懸空）
  - `abendrot-godot/tests/rolling.gd`（新車輛需先加入 `tools/roll_mesh.gd` 的 `SPEC` 與 `tests/rolling.gd`）
  - `abendrot-godot/tests/buildings.gd`（固定建築、工事與火砲陣地 `is_static` 檢查）
  - `abendrot-godot/tests/book-figure.gd --acts`（百科動作與縮圖）
- 地圖修改後必跑：`climb`、`walk-map`、`rail-net` 三支測試。

## 2. 轉入模型與規格的必跑補丁
- **全量轉入** `abendrot-godot/tools/import_models.gd` 後，**必須**接著跑：
  1. `abendrot-godot/tools/import_buildings.gd`（避免機庫、油庫、指揮所、雷達站被覆蓋回舊外形）
  2. `abendrot-godot/tools/open_embrasure.gd`（避免 H669 砲廓射口被封死）
  3. `python3 abendrot-godot/tools/bake_thumbs.py`（更新百科縮圖 `assets/ui/book.png`、`gear.png`）
- **只改幾台模型**時，改用 `-- --only=檔名,檔名`，避免覆蓋其他單位。
- **重算瞄準點與貼地資料**：
  - `abendrot-godot/tools/bake_aim.gd -- 檔名…`
  - `abendrot-godot/tools/bake_wreck.gd`（跑完再 `--import` 一次）
- **只改規格數字**（射程、裝填、耐久，正本在 `abendrot-game/emplace.js`、`mobile.js`）：
  - `node tools/bake_specs.mjs` → `tools/import_specs.gd`
  - 若改到 `P` 裡個別部位的耐久與裝甲，則需跑 `node tools/bake.mjs` → `tools/import_models.gd -- --only=<單位>`。
- **地圖原稿修改**：`python3 tools/map/build_map.py` → `tools/import_map.gd` → `tools/bake_minimap.gd`，原稿與 `assets/maps/brv/` 一起進同一個 commit。

## 3. 發布流程（`tools/release/`）
1. 確認 GitHub「整套測試」15 台全部通過。
2. 取得主人明確同意部署才繼續；若 `SHELL` 需要加一（需重裝 APK），先告知主人。
3. **版本號由打包流程自動產生（100＋GitHub Actions 次數），不准手改版本號。**
4. APK 一律由 GitHub Actions 打包，不在對話裡自行打包傳送。
5. 依序執行：
   - `python3 tools/release/notes.py 說明檔 "VERSIONS 那一格"`
   - `sh tools/release/ship.sh 提交訊息檔 PR內文檔`
   - `sh tools/release/check.sh <main的提交編號>`（放背景等待核對完成）
6. 禁止自己合併 PR；未經測試的項目誠實標記「未測試（原因）」，手機實機一律寫「待主人實機驗收」。
