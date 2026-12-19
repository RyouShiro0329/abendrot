# 往日餘暉（Abendrot）

手機可玩的像素風步行戰車射擊遊戲。3D 模型即時渲染成像素畫，玩家駕駛雙足步行戰車「鐵鷲 二型」，在 370 公尺見方的戰場上探索、補給，對付巡邏隊、坦克、火砲陣地與「喪鐘要塞」。

- 線上試玩（claude.ai 作品）：<https://claude.ai/artifact/Gc6wA4qVwheBMpXuUg1mtU>
- 單檔版本：`abendrot-game/index.html`（下載後用瀏覽器直接開就能玩）

## 目錄

| 路徑 | 內容 |
|---|---|
| `abendrot-game/game.js` | 遊戲主程式（操作、AI、傷害判定、介面、百科） |
| `abendrot-game/models.js` | 程式積木版模型、場景與要塞配置、色票 `PAL` |
| `abendrot-game/xr.js` | 右上角裝甲受損圖 |
| `abendrot-game/snd.js` | 音效取樣（base64 OGG） |
| `abendrot-game/bgm.js` | 背景音樂控制 |
| `abendrot-game/bgm/` | 背景音樂與勝利返回音（OGG，相對路徑載入） |
| `abendrot-game/tpl.html` | 頁面樣板與 CSS |
| `abendrot-game/*.py` | Blender 建模腳本，產生 `bl0.js`、`bl.js` |
| `abendrot-game/build.py` | 打包成單一 HTML |
| `renderer/gfx.js` | 像素渲染核心（three.js 0.170.0） |
| `blender/blib.py` | 建模工具函式 |
| `sfx/` | 音效原檔、候選音效與試聽頁 |
| `tests/` | puppeteer 測試 |
| `docs/` | 開發文件 |

## 建置

需要 Node.js，以及 Python 套件 `fonttools`、`brotli`。

```
cd abendrot-game
npm i
ln -s abendrot-game/node_modules ../node_modules
python3 build.py        # 產生 index.html（正式版）與 dev.html（含測試掛鉤）
```

重建模型（需要 `bpy`、`numpy`），依序執行：

```
python turret.py && python mechs.py && python undertaker.py && python tank_art.py && python rkmount.py
python fort.py && python newunits.py && python quad.py && python indep.py && python backgun.py
python3 build.py
```

測試見 `tests/README.md`。

## 開發文件

給參與開發的人與 AI，入口是 `AGENTS.md`：

| 文件 | 內容 |
|---|---|
| `docs/RULES.md` | 共用開發規則、發布流程、回報格式 |
| `docs/HANDOFF.md` | 目前版本、待決定、待辦、已知問題 |
| `docs/VERSIONS.md` | 版本紀錄 |
| `docs/DESIGN.md` | 主人定案的設計決定 |
| `docs/MODULE_MAP.md` | 函式與零件在哪個檔案 |
| `docs/ART_STYLE.md` | 像素畫風規格 |
| `docs/WRITING_STYLE.md` | 中文寫作檢查清單 |
| `更新說明.txt` | 每次更新的詳細說明 |

## 操作（手機）

- 左下搖桿：移動
- 右下開火鍵：按住拖曳校準，放開射擊；拖回中心再放開＝取消
- 開火圈周圍：彈種、第一人稱、自由瞄準、換目標、換部位、背部掛載
- 「整備」：武器、主砲配彈、機砲、裝甲、腿部（武器與配彈只能在據點更換）
- 「百科」：友軍與全部敵軍的模型和說明

電腦鍵盤：WASD 移動、J／空白鍵開火、R 換彈種、F 自由瞄準、V 第一人稱、M 整備。

## 音效授權

取樣音效來自 Freesound 與 npm 套件 `@fastmotion/sfx`，皆為 CC0；機槍聲由 `sfx/synth_gen.py` 合成。

基地與標題音樂〈I Want to go Home〉由 Eldritch Grim 製作，CC0，來源 https://opengameart.org/content/i-want-to-go-home 。戰場曲由使用者提供。檔案與重新編碼說明在 `abendrot-game/bgm/CREDITS.txt`。
