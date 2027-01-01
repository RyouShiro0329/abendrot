---
name: abendrot-workbench
description: 《往日餘暉（Abendrot）》工作台操作流程：將新聲音、畫面改動、新模型或無線電台詞放到同一個固定工作台頁面給主人驗收。
---

# 《往日餘暉》工作台預覽流程

依照 `workbench/README.md` 與 `AGENTS.md` 執行。**新聲音、畫面改動、新模型都必須先放上工作台，主人點頭才放進遊戲；每次更新同一個頁面，不另開新頁。**

## 1. 工作台資料位置
- 頁面代號：`workbench/page/slug.txt`
- 聲音清單與候選：`workbench/sounds.json`、`workbench/cand/`（含 `SOURCES.md`）
- 畫面比較：`workbench/looks.json`
- 模型審查：`workbench/review.json`
- 無線電台詞：`workbench/lines.json`（標 `real` 的句子須先在 `docs/terms/` 查證）
- 頁面與工具：`workbench/page/`、`workbench/tools/`

## 2. 加一組聲音候選
1. 候選音檔剪好放 `workbench/cand/`（僅限 CC0，出處寫進 `SOURCES.md`）。
2. 在 `workbench/sounds.json` 加上 `cand` 並把 `rev` 加一。
3. 需要重錄畫面時，**在專案副本**放 `override.cfg`（視窗 800×360，勿放進正式專案），執行：
   `POP=hedge,wall OUT=錄影資料夾 godot --write-movie 錄影資料夾/b.avi --fixed-fps 30 --path 專案 -s workbench/tools/record.gd -- --norotate --battle --seed=3 --nocine --grace=999 --allopt --calm --vol=1 > 錄影資料夾/b.log`
4. 執行 `python3 -I workbench/tools/pack.py 錄影資料夾 聲音資料夾`（若有未重錄項目，先放線上 `data.json` 沿用）。
5. 若定案後，加上 `"done": 第幾輪`，移除 `cand` 與 `rev`。

## 3. 加一組畫面比較
1. 新舊兩版各開專案副本，用相同參數錄到**兩個不同資料夾**（避免檔名互蓋）。
2. `workbench/looks.json` 加一筆，執行 `python3 -I workbench/tools/pack_look.py 新版錄影 舊版錄影 聲音資料夾`。
3. 開場（`POP=landing DZ=0`）需使用 `real`；建築垮塌額外跑 `python3 -I workbench/tools/fall_sync.py`。

## 4. 加一台模型或改台詞
- 模型：`godot --headless --fixed-fps 30 --path 專案 -s workbench/tools/export_models.gd -- --out=模型資料夾 --only=檔名`（新版比較加 `--tag=a`），並於 `workbench/review.json` 新增一筆。模型有增減時組網頁加 `--thumbs`。
- 台詞：改 `workbench/lines.json`，該組 `rev` 加一。

## 5. 打包與檢查（上傳前必跑）
```sh
node workbench/tools/page.mjs 模型資料夾 聲音資料夾 網頁資料夾
node workbench/tools/check.mjs 網頁資料夾
```
`check.mjs` 全部通過才更新工作台；需要時用 `workbench/tools/changed.py` 只上傳有異動的檔案。

## 6. 讀取主人選擇
主人說「選好了」時，讀取 `meta/submit` 並核對 `sound/<項目>`、`model/<檔名>`、`pins/<編號>`、`look/<場面>`、`lines/<場合>`。
