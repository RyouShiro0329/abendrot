# 遊戲標誌草稿（2026-12-22，等主人挑選）

十款方向：a 座機站在夕陽前、b 沉日標題字、c 瞄準鏡中的掘墓者、d 德文哥德體、e 裝甲噴漆隊徽、f 煤油燈、g 敵人的紅眼、h 摩斯電碼、i 宣傳海報、j 砲彈底部。`mark-*` 是圖示，`lock-*` 是標題，`mono-*` 是單色版，`over.png` 是總覽。

- 機體剪影取自遊戲模型：`silhouette.gd.txt` 在 Godot 裡正交拍照，`trace.py` 描成向量，結果存在 `mech.json`。
- `build.py`（a 到 d）與 `build2.py`（e 到 j，剪影用 `trace2.py`、`mech2.json`）產生全部 SVG 與展示頁。裡面的路徑是製作時的暫存位置（`/tmp/logo/`），重跑前要改；字型從 Google Fonts 下載。
- 字型：Noto Serif TC、Noto Sans TC、Cinzel、UnifrakturCook、Stardos Stencil、Dela Gothic One，都是 OFL 授權。
- 還沒做：正式版簡化節點、極小尺寸專用版、Android 自適應圖示、換進遊戲。
