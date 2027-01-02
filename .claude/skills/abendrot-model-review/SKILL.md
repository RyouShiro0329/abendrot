---
name: abendrot-model-review
description: 《往日餘暉（Abendrot）》3D 模型與畫風檢核流程，搭配 Blender MCP（rust-blender-mcp）與 Python 腳本使用。製作、修改或驗收任何單位模型時使用。
---

# 《往日餘暉》模型與畫風檢核

依照 `docs/ART_STYLE.md` 與 `docs/RULES.md` 執行。主人只有安卓手機，所有建模一律用 Blender Python 腳本（`blender/blib.py`、`abendrot-game/*.py`）或 `.mcp.json` 設定的 `blender` MCP（`rust-blender-mcp`）；做出來的成果必須落成倉庫內的腳本或匯出檔，不可只留在 Blender 工作階段裡。

## 1. 硬性規範
- **獨立模型**：每種單位都是獨立模型，禁止拿其他單位零件拼湊；同系列不同型號才可共用車體。
- **不穿模、不懸空**：貼合地形坡面，零件活動範圍留空間。
- **不手改產生檔**：禁止手改 `abendrot-game/index.html`、`bl.js`、`bl0.js`、`px.woff2`。
- **原創外觀**：不畫真實軍隊或其他遊戲標誌，標記避免兩條白線交叉成十字。

## 2. 畫風與細節下限
- 配色：低彩度軍用色（色票見 `abendrot-game/models.js` 的 `PAL`）；座機 12 種塗裝、預設黑金（`abendrot-godot/assets/data/paints.json`）；敵機主色藍灰 `#6C7F86`。
- 細節下限：
  - **三角面數**：戰車目標 2～2.6 萬面（上限 44,000；座機第 183 版起 10.6 萬，新型號不要更重），飛機 1.1～1.4 萬面。
  - **大面分片**：超過 0.6 公尺見方的平滑面必須依接縫、焊道、檢修蓋拆開並做高低/深淺差。
  - **材質分離**：漆面 `PAINT` 不得一種用到底（核准模型約佔 1～5 成），鋼件、素色、帆布、木頭分開指定。
- 背景遠景模型（如船艦）一次做好完整版，再用同一支腳本的開關產生少面版（例如 `FINE`）。

## 3. 戰車類出廠必備規格
- **獨立可破壞弱點拆件**：`*_hull`、`*_eng`、`*_trkL`／`*_trkR`（或 `*_trk`）、`*_tur`、`*_feed`（自動裝填尾艙，打掉後砲塔後壁須封閉完整）、`*_eye`（雙鏡測距處圓頂感測罩）、`*_gun`。
- **前燈護罩**：禁止舊版三片反插直立鐵片；一律用「底座支架＋上方遮光帽簷＋正面兩道橫向護條」。
- **砲口空心砲膛**：禁止實心封口；內凹 ≥ 0.15 公尺，深黑內壁，並標註膛線或滑膛。

## 4. 出廠自動檢查
- 幾何檢查：`python3 blender/check_model.py <script.py> <baked_bl.js>`
- 懸空零件：`blender --background --python tests/check-floating.py`（或 `-- 腳本名.py`）
- 旋轉／俯仰穿模掃掠：
  - 可轉砲塔：`blender/check_turret_sweep.py`（每 5° 掃掠 72 角度）
  - 露天砲架：`blender/check_gun_sweep.py`
  - 射口武器：`check_aim_sweep.py`
  - 特殊單位：`check_wach.py`、`check_hornet.py`、`tests/check-heli.py -- th`（或 `thp`）
- 百科射界、砲口位置（`muz`／`muz2`／`muzH` 對齊 `bb.end.z`）與縮圖更新（見 `abendrot-godot-build` 技能）。

## 5. 驗收流程
拍齊：**前側、側面、後側、俯視、機槍與前燈近拍、砲口近拍、尾艙近拍、模擬打掉 `*_feed` 後**，確認無瑕疵後放上工作台（`abendrot-workbench` 技能）給主人確認。
