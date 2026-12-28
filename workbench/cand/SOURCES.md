# 候選聲音的出處

候選只用 CC0，出處寫在這裡；選上的搬進 `abendrot-godot/assets/sfx/`，同時把出處抄到那邊的 `CREDITS.txt`；淘汰的連檔案一起刪掉。

等著挑的（四段都是 Freesound 上標明 CC0、作者說明是自己錄的）：

- **大型建築倒塌**（甲、乙、丙）：三組都用下面四段剪成，差在比例；候選是遊戲實際錄下的整段聲音。
  - 小型巨石滾下短坡：https://freesound.org/people/AlanCat/sounds/381645/
  - 工地磚瓦、石塊、金屬整堆砸在硬地：https://freesound.org/people/xkeril/sounds/703247/ 、https://freesound.org/people/xkeril/sounds/703248/
  - 重物從高處砸在水泥地：https://freesound.org/people/AugustSandberg/sounds/270300/
  - 主人還沒選，所以還沒放進遊戲。`cand/building/` 有三組音檔、剪輯腳本 `mix_rubble.py` 和程式改動 `game.patch`。選好以後：`git apply workbench/cand/building/game.patch`、把選中那組的 ogg 搬進 `abendrot-godot/assets/sfx/`（`grind.ogg` 直接換掉舊的）、腳本留下選中的剪法搬到 `abendrot-godot/tools/sound/`、出處抄進 `CREDITS.txt`、重烘字型並匯入，再跑 `tests/sync.gd` 和整套測試，最後刪掉這個資料夾。
- **零件掉到地上**（`thud_a0.ogg`、`thud_a1.ogg`）：同一段重物砸水泥地（270300）。

已定案的：

- **打中裝甲**：2026-12-28 做過兩輪共六個候選，主人都選原聲，定案。原聲的輪廓：從低到高都有、帶沙礫感、0.2 秒內收掉。之後找撞擊聲照這個輪廓，不要乾淨、會鏗鏗響的金屬聲。
- **戰鬥時的音樂和機砲**：三個候選是遊戲實際錄下的整段聲音，不是單一音檔；做法見 `README.md` 的「整段實況」。

不用的錄音：`107640`（用別人的錄音改的，原始授權不明）、`340566` 與 `346299`（整段都破音）。
