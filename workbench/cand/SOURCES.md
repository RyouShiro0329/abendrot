# 候選聲音的出處

候選只用 CC0，出處寫在這裡；選上的搬進 `abendrot-godot/assets/sfx/`，同時把出處抄到那邊的 `CREDITS.txt`；淘汰的連檔案一起刪掉。

等著挑的：

- **搶灘開場的配樂**（2026-12-29）：四首都由 `abendrot-godot/tools/sound/landing_music.py` 剪（起點、響度曲線、收尾都寫在裡面），和「戰鬥時的音樂和機砲」一樣是遊戲實際錄下的整段聲音，這個資料夾沒有音檔。
  - 甲：〈Laments of the War〉，Cethiel，CC0，https://opengameart.org/content/laments-of-the-war
  - 乙：〈Adventure Intro Title Cinematic Epic〉，nene，CC0，https://opengameart.org/content/adventure-intro-title-cinematic-epic
  - 丙：〈War Horns〉，Eldritch Grim（基地曲同一位作者），CC0，https://opengameart.org/content/war-horns
  - 丁：遊戲原本的戰場曲 `combat.ogg`（主人提供的），濾掉高音做成隔著船艙聽的樣子

已定案的：

- **大型建築倒塌**：2026-12-28 用大石頭滾下坡、工地磚瓦整堆砸地、重物砸水泥地剪了三組，主人比較後仍選原本的石頭滾落聲（只拿掉腳步聲）。三組的剪法和音檔在提交 `7fd3104` 的 `workbench/cand/building/`，錄音來源（都是 CC0）：https://freesound.org/people/AlanCat/sounds/381645/ 、https://freesound.org/people/xkeril/sounds/703247/ 、https://freesound.org/people/xkeril/sounds/703248/ 。
- **零件掉到地上**：主人選甲，已搬進遊戲（`thud_0.ogg`、`thud_1.ogg`，剪法在 `abendrot-godot/tools/sound/mix_effects.py`）。
- **打中裝甲**：2026-12-28 做過兩輪共六個候選，主人都選原聲，定案。原聲的輪廓：從低到高都有、帶沙礫感、0.2 秒內收掉。之後找撞擊聲照這個輪廓，不要乾淨、會鏗鏗響的金屬聲。
- **戰鬥時的音樂和機砲**：三個候選是遊戲實際錄下的整段聲音，不是單一音檔；做法見 `README.md` 的「整段實況」。

不用的錄音：`107640`（用別人的錄音改的，原始授權不明）、`340566` 與 `346299`（整段都破音）。
