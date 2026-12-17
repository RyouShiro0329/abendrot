# 測試

用 puppeteer 開 `abendrot-game/dev.html`（含測試掛鉤 `window.g`）實際跑遊戲。截圖輸出到執行時的資料夾，建議在 `tests/out/`（不進倉庫）跑。

## 準備

```
cd abendrot-game && python3 build.py     # 產生 dev.html
cd ../tests && npm i                     # 裝 puppeteer-core
mkdir -p out && cd out
```

Chrome 路徑預設 `/usr/bin/google-chrome`，可用環境變數 `CHROME` 指定。雲端沒有 GPU，用 swiftshader 軟體渲染。

## 測試清單

| 檔案 | 測什麼 | 通過時印出 |
|---|---|---|
| `regression.mjs` | 回歸：開局、移動、射擊等基本流程，看有沒有執行錯誤 | 最後一行 `errors []` |
| `phone-layout.mjs` | 手機橫拿、直拿版面截圖（`ph_land.png`、`ph_port.png`） | 沒有錯誤；要親眼看截圖 |
| `multitouch.mjs` | 移動中同時按其他按鍵（雙指觸控） | `fpv after tap while moving: true []` |
| `fire-drag.mjs` | 開火鍵：輕點、拖曳放開、拖回中心取消 | 彈數依序 30→29→28→28 |
| `ammo-loadout.mjs` | 整備配彈與戰鬥中切換彈種 | `[]` |
| `assembly.mjs` | 組裝重量、超重停用出擊、大型引擎佔背部、維修背包 | 維修前後車體數值上升、`[]` |
| `arms-88.mjs` | 手臂承重（扛不動不能出擊、吃力）、88 長砲管 20 發與開火 | 各組合的承重說明、`[]` |
| `trap-range.mjs` | 敵人耐久與射程、誘餌後撤把玩家引進伏擊範圍 | 伏擊 `fight/已觸發`、`[]` |
| `addon-armor.mjs` | 加掛裝甲的重量、裝甲板耐久與厚度、模型截圖 | 四種組合數值、`[]` |
| `maps-b1.mjs` | 等級一樹籬區：地圖切換、逐關解鎖、觀測停留、限時失敗、護送卡車前進與拆炸藥、卡車被炸毀失敗、樹籬擋路與推倒、軍階解鎖灰燼平原（截圖 /tmp/b1） | 各段數值、最後 `[]` |
| `maps-test.mjs` | 兩張測試地圖：無縫大地圖大小與邊界、分區換區、擊毀紀錄保留、隔區砲擊與拆光停止（截圖 /tmp/mt） | 各段數值、最後 `[]` |
| `maps-l1.mjs` | 等級一戰區：登陸艇搶灘、深水與崖擋路、谷口上崖、入口換區過場、隨機配置、隔區砲擊／空襲／指揮加成與拆光停止、戰術圖、五區場景截圖、收復戰區（截圖 /tmp/l1） | 各段數值、最後 `[]` |
| `maps-merge.mjs` | 合併測試圖：五區一整張、登陸、各區位置截圖、效能；換區入口附近沒有樹籬（截圖 /tmp/mg） | 各段數值、最後 `[]` |
| `skill-tree.mjs` | 技能樹：五大分支、前置條件、技術點、解鎖後改裝頁跟著開放 | `[]` |
| `ui-sizes.mjs` | 手機橫拿／整頁旋轉／直拿、平板、電腦六種尺寸，逐一打開各介面，列出超出畫面的元素，截圖到 /tmp/ui | 每列 `ok`，最後 `[]` |
| `hq-sortie.mjs` | 基地主頁面 → 出擊 → 空投過場 → 撤離 → 任務結算（截圖寫到 /tmp） | `[]` |
| `encyclopedia.mjs` | 百科：每個單位都能切換、友軍分頁 | 12 個敵人代號與 `[]` |
| `damage-diagram.mjs` | 右上角裝甲受損圖 | 敵人名稱、擊穿與 `[]` |
| `kill-label.mjs` | 擊毀時頭上跳出「擊毀」 | labels 裡有 `擊毀:r k` |
| `sound-decode.mjs` | 所有音效取樣都能解碼 | `[]` |
| `artillery.mjs` | 榴彈砲射擊與傷害 | `errors []` |
| `title.mjs` | 標題畫面截圖 | 沒有錯誤 |

## 注意

- 觸控測試的 `deviceScaleFactor` 要設 1：設 2 時 touchMove 座標會減半。
- 沒跑的測試回報時寫「未測試（原因）」；手機實機一律寫「待主人實機驗收」。
