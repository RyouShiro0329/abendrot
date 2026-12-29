# 候選聲音的出處

候選只用 CC0，出處寫在這裡；選上的搬進 `abendrot-godot/assets/sfx/`，同時把出處抄到那邊的 `CREDITS.txt`；淘汰的連檔案一起刪掉。

等著挑的：

- **搶灘開場的配樂（第二輪，2026-12-29）**：四首都由 `abendrot-godot/tools/sound/landing_music.py` 產生，剪接點、響度曲線、收尾都寫在裡面；和「戰鬥時的音樂和機砲」一樣是遊戲實際錄下的整段聲音，這個資料夾沒有音檔。第一輪四首（〈Laments of the War〉、〈Adventure Intro〉、〈War Horns〉、隔著船艙聽的戰場曲）主人都不要。
  - 甲：霍爾斯特〈火星，戰爭使者〉，美國空軍樂隊，公有領域，https://opengameart.org/content/holst-the-planets-suite
  - 乙、丙：本專案自己作曲（`landing_score.py`），樂器取樣 VSCO-2 CE 與 VCSL，CC0，https://github.com/sgossner/VSCO-2-CE （經由 npm 套件 `tiny-orchestra`、`@minicut/music-samples-1`、`-2` 取得，授權照套件裡附的文字）
  - 丁：布拉姆斯第一號交響曲第一樂章，捷克國家交響樂團，Musopen 錄音，CC0，https://archive.org/details/MusopenKickstarterRecordings

- **戰艦砲彈落地的爆炸**：三組各四段，都由 `abendrot-godot/tools/sound/mix_impact.py --cand` 產生，錄音全部是 CC0。
  - 甲（`impact_a0`～`a3`）：炸彈與實彈引爆，不混別的錄音。a0 是 https://archive.org/details/gov.dod.dimoc.26392 ，a1～a3 是 https://freesound.org/s/189778/ 裡三次不同的爆炸
  - 乙（`impact_b0`～`b3`）：工程爆破加落石。https://freesound.org/s/165808/ 、https://freesound.org/s/251401/ 、https://freesound.org/s/530163/ 、https://freesound.org/s/768370/ ，落石 https://freesound.org/s/381645/
  - 丙（現在遊戲裡的 `impact_0`～`3`）：上面幾種加 https://freesound.org/s/182429/ 分層疊起來

已定案的：

- **戰艦主砲**：2026-12-29 主人選現在用的（實艦錄音與紀錄片兩種疊起來），出處在 `abendrot-godot/assets/sfx/CREDITS.txt`。
- **大型建築倒塌**：2026-12-28 用大石頭滾下坡、工地磚瓦整堆砸地、重物砸水泥地剪了三組，主人比較後仍選原本的石頭滾落聲（只拿掉腳步聲）。三組的剪法和音檔在提交 `7fd3104` 的 `workbench/cand/building/`，錄音來源（都是 CC0）：https://freesound.org/people/AlanCat/sounds/381645/ 、https://freesound.org/people/xkeril/sounds/703247/ 、https://freesound.org/people/xkeril/sounds/703248/ 。
- **零件掉到地上**：主人選甲，已搬進遊戲（`thud_0.ogg`、`thud_1.ogg`，剪法在 `abendrot-godot/tools/sound/mix_effects.py`）。
- **打中裝甲**：2026-12-28 做過兩輪共六個候選，主人都選原聲，定案。原聲的輪廓：從低到高都有、帶沙礫感、0.2 秒內收掉。之後找撞擊聲照這個輪廓，不要乾淨、會鏗鏗響的金屬聲。
- **戰鬥時的音樂和機砲**：三個候選是遊戲實際錄下的整段聲音，不是單一音檔；做法見 `README.md` 的「整段實況」。

不用的錄音：`262436`（頁面說是戰地實錄，量出來槍聲和爆炸是同一段重複貼上的，原始出處不明）、`741175`（多段混音再故意弄破音）、`162261`（中間一直斷訊）、`475780`（低頻破音）、`107640`（用別人的錄音改的，原始授權不明）、`340566` 與 `346299`（整段都破音）。
