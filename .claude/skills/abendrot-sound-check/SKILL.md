---
name: abendrot-sound-check
description: 《往日餘暉（Abendrot）》音效剪輯、授權檢查與 Earshot 聽音量測流程。只要修改、新增、更換遊戲音效或語音時使用。
---

# 《往日餘暉》音效製作與量測

依照 `abendrot-godot/tools/sound/README.md` 與 `docs/RULES.md` 第九節執行。好不好聽由主人決定，AI 負責量音量、檢查同步與授權。

## 1. 安裝與準備聽音工具
動聲音前先跑（裝過會自動略過，雲端環境重開後需重跑，約 1.5 GB，不動專案）：
```sh
sh abendrot-godot/tools/sound/setup.sh
```
Earshot 執行檔路徑：`~/.cache/lunexia/earshot/bin/earshot`。

## 2. 授權與選音鐵律
- **只用 CC0 授權**；錄音進遊戲前必須回來源頁面再確認一次授權，並將出處記入 `CREDITS.txt`（候選階段記於 `workbench/cand/SOURCES.md`）。
- 禁止使用已知問題 Freesound 編號：`387508`、`758467`、`107640`、`132929`、`340566`、`346299`、`712918`、`202098`。
- 除了主人指定的 8 個合成音（見 `mix_kept.py`），遊戲不使用合成音；禁止使用 `earshot make`。
- **禁止使用 `earshot llm`**（會把音檔上傳給 Google）。
- 提示音要乾脆利落、越短越好；主人已選定的聲音不要擅自更換。

## 3. 量測與同步檢查
- 單檔檢查（描述用英文）：
  ```sh
  E=~/.cache/lunexia/earshot/bin
  $E/earshot describe assets/sfx/<檔名>.ogg
  $E/earshot match assets/sfx/<檔名>.ogg "<english description>"
  $E/earshot ab 舊.ogg 新.ogg
  ```
- 遊戲實況錄音量測：使用 `abendrot-godot/tools/sound/listen.py` 與 `events.gd`，確認音量、爆音與**手機喇叭欄位**（濾掉 350 Hz 以下的估計值，主人用手機玩，低音在手機上容易消失）。
- 跟著動作響的聲音，主要聲響必須落在開頭 **30 毫秒內**（剪輯用 `cutter.py` 的 `prompt()`，把關測試為 `tests/sync.gd`）。
- 建築垮掉的音效需另外確認最響時刻落在垮塌期間，畫面靜止後聲音有收尾（`workbench/tools/fall_sync.py`）。

## 4. 上架流程
- 新聲音**先放上同一個工作台**給主人試聽，主人點頭才搬進 `abendrot-godot/assets/sfx/`（音量乘上 `data.json` 中選定候選的 `gain`）。
- 回報時提供實際量測數字；未量測的項目誠實標記「未測試」。
