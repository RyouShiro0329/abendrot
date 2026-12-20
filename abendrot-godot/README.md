# 往日餘暉（Abendrot）Godot 版

用 Godot 4.7.2（相容性算繪器）重建中的版本。目前進度與搬遷順序見 `docs/GODOT_PORT.md`。

| 位置 | 內容 |
|---|---|
| `scenes/main.tscn`、`scripts/main.gd` | 戰場場景：低解析度 3D 畫面、後製、鏡頭、操作 |
| `scripts/unit.gd` | 單位：材質、移動、身體姿勢、落腳與腿部關節 |
| `scripts/terrain.gd` | 地面與高度查詢（目前是展示用的臨時地形） |
| `scripts/gfx.gd` | 畫面共用工具：圖層、物件編號、材質 |
| `shaders/` | 像素畫風：`common.gdshaderinc`（光影分階、網點）、`unit`（單位表面）、`ground`（地面）、`ident`（編號畫面）、`post`（描邊、天空、霧、顏色分階） |
| `models/*.res` | 419 個模型（由舊版 `bl.js` 轉成 Godot 原生網格，**產生出來的，不手改**） |
| `units/*.scn` | 各單位的場景（節點樹＋部位與腿部資料，**產生出來的，不手改**） |
| `tools/bake.mjs`、`tools/import_models.gd` | 模型轉檔工具（只在模型有更新時才跑） |
| `web/` | 匯出的網頁版（**產生出來的，不手改**） |
| `tests/web-smoke.mjs` | 網頁版冒煙測試 |

## 建置

```sh
godot --headless --path abendrot-godot --import
godot --headless --path abendrot-godot --export-release Web web/index.html
```

需要 Godot 4.7.2 與同版本的匯出範本。本機看畫面：`xvfb-run godot --path abendrot-godot --rendering-driver opengl3 -- --shot=輸出.png`（跑 90 幀後存圖結束）。

## 模型有更新時重新轉檔

```sh
cd abendrot-godot/tools && node bake.mjs          # 需要 abendrot-game 的 node_modules
godot --headless --path abendrot-godot -s tools/import_models.gd
```

## 畫面做法（和舊版不同的地方）

- Godot 的表面著色器一次只能輸出一張畫面，所以每個模型放兩份：本體畫顏色（第 1 層），分身畫編號（第 2 層）。新增任何看得見的模型都要經過 `Gfx.dress()`，否則不會有描邊。
- 編號畫面不能直接把編號當顏色寫，很暗的數值會被算繪器壓掉；編碼方式寫在 `shaders/ident.gdshader` 開頭。
- 陰影用 Godot 內建的平行光陰影（硬邊）。光影在著色器的 `light()` 裡算，數值照 `docs/ART_STYLE.md`。
