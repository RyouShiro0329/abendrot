# 候選聲音的出處

候選只用 CC0，出處寫在這裡；選上的搬進 `abendrot-godot/assets/sfx/`，同時把出處抄到那邊的 `CREDITS.txt`；淘汰的連檔案一起刪掉。

等著挑的：

- **搶灘開場的配樂（第三輪，2026-12-29）**：「現在的」是第一輪齊射就放戰場曲（主人的意見），沒有另外的音檔。甲乙丙由 `abendrot-godot/tools/sound/landing_music.py` 產生（程式裡的代號依序是 `b`、`c`、`d`），工作台放的是遊戲實際錄下的整段聲音，這個資料夾沒有音檔。
  - 甲：Misterbates〈Suspense Orchestral Soundtrack - Hurricane〉，CC0，https://freesound.org/people/MusicByMisterbates/sounds/608813/ （作者另外希望列出姓名與曲名）
  - 乙：harrisonlace〈cinematic_drum_loop_construction_elements_140〉，CC0，https://freesound.org/people/harrisonlace/sounds/878033/
  - 丙：Bryan Teoh〈Honor Bound〉，公有領域，https://archive.org/details/freepd （`epic/Honor Bound.mp3`）。證據比前兩首弱：來源頁是別人上傳的 FreePD.com 備份，同一包有些曲子標 CC BY；依據是檔案裡作者自己寫的標籤「This piece was composed and dedicated to the Public Domain in 2020.」
  - **甲乙用的是約 128 kbps 的試聽檔**。主人選上時，請主人登入 Freesound 下載原檔再剪一次，順便看一眼授權
  - 找的過程用程式抓過 Freesound 的搜尋頁，該站 robots.txt 不准（發現後已停）。**之後不要用程式抓 Freesound**：請主人自己開頁面，或改用允許的來源
  - 前兩輪八首主人都不要：〈Laments of the War〉、〈Adventure Intro〉、〈War Horns〉、隔著船艙聽的戰場曲；〈火星，戰爭使者〉、自己作曲的「緊張」與「悲壯」（樂譜程式在提交 `10e9e6e` 的 `tools/sound/landing_score.py`）、布拉姆斯第一號交響曲

- **戰艦砲彈落地的爆炸**：三組各四段，都由 `abendrot-godot/tools/sound/mix_impact.py --cand` 產生，錄音全部是 CC0。
  - 甲（`impact_a0`～`a3`）：炸彈與實彈引爆，不混別的錄音。a0 是 https://archive.org/details/gov.dod.dimoc.26392 ，a1～a3 是 https://freesound.org/s/189778/ 裡三次不同的爆炸
  - 乙（`impact_b0`～`b3`）：工程爆破加落石。https://freesound.org/s/165808/ 、https://freesound.org/s/251401/ 、https://freesound.org/s/530163/ 、https://freesound.org/s/768370/ ，落石 https://freesound.org/s/381645/
  - 「現在的」（遊戲裡的 `impact_0`～`3`）：上面幾種加 https://freesound.org/s/182429/ 分層疊起來

已定案的：

- **戰艦主砲**：2026-12-29 主人選現在用的（實艦錄音與紀錄片兩種疊起來），出處在 `abendrot-godot/assets/sfx/CREDITS.txt`。
- **大型建築倒塌**：2026-12-28 用大石頭滾下坡、工地磚瓦整堆砸地、重物砸水泥地剪了三組，主人比較後仍選原本的石頭滾落聲（只拿掉腳步聲）。三組的剪法和音檔在提交 `7fd3104` 的 `workbench/cand/building/`，錄音來源（都是 CC0）：https://freesound.org/people/AlanCat/sounds/381645/ 、https://freesound.org/people/xkeril/sounds/703247/ 、https://freesound.org/people/xkeril/sounds/703248/ 。
- **零件掉到地上**：主人選甲，已搬進遊戲（`thud_0.ogg`、`thud_1.ogg`，剪法在 `abendrot-godot/tools/sound/mix_effects.py`）。
- **打中裝甲**：2026-12-28 做過兩輪共六個候選，主人都選原聲，定案。原聲的輪廓：從低到高都有、帶沙礫感、0.2 秒內收掉。之後找撞擊聲照這個輪廓，不要乾淨、會鏗鏗響的金屬聲。
- **戰鬥時的音樂和機砲**：三個候選是遊戲實際錄下的整段聲音，不是單一音檔；做法見 `README.md` 的「整段實況」。

不用的錄音：`262436`（頁面說是戰地實錄，量出來槍聲和爆炸是同一段重複貼上的，原始出處不明）、`741175`（多段混音再故意弄破音）、`162261`（中間一直斷訊）、`475780`（低頻破音）、`107640`（用別人的錄音改的，原始授權不明）、`340566` 與 `346299`（整段都破音）。
