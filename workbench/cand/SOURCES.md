# 候選聲音的出處

候選只用 CC0，出處寫在這裡；選上的搬進 `abendrot-godot/assets/sfx/`，同時把出處抄到那邊的 `CREDITS.txt`；淘汰的連檔案一起刪掉。

等著挑的：

- **座機近距離重火力組**（霰彈砲 `sct`、噴火器 `flm`、打樁機 `pil`、多管火箭 `mrl`，各甲 `a`、乙 `b` 兩款；`flm_a_on`、`flm_b_on` 是點火那一下）：2027-01-02 由 `abendrot-godot/tools/sound/mix_close.py` 剪成。錄音全部取自 FSD50K，照它附的授權資料確認是 CC0；選上之後、放進遊戲之前還要到來源頁再確認一次。
  - Gunshot 2.wav，Adam_N：https://freesound.org/s/164646/（霰彈砲甲）
  - Gunshot 1.wav，Adam_N：https://freesound.org/s/164667/（霰彈砲甲）
  - Medium distance shotgun 1.wav，moosegravy：https://freesound.org/s/431825/（霰彈砲甲的回音）
  - Heavy Mortar Artillery System and "FIRE!" voice commands，qubodup：https://freesound.org/s/162263/（四種都墊的低音、霰彈砲乙、火箭乙）
  - Mk 46 30mm gun - single shot，qubodup：https://freesound.org/s/162258/（霰彈砲乙）
  - Gas Torch Burn，OfItAll：https://freesound.org/s/244230/（噴火器甲）
  - MrM_Gas_Steam_Escape.wav，mrmccormack：https://freesound.org/s/182359/（噴火器甲的嘶聲）
  - Gas Torch Light，OfItAll：https://freesound.org/s/244229/（噴火器點火）
  - Fire -massive no cracking.wav，Aegersum：https://freesound.org/s/387924/（噴火器乙、火箭甲的噴焰）
  - Fire Flame Burner，qubodup：https://freesound.org/s/176724/（噴火器乙、乙的點火）
  - howitzer_gun_shot_2_no_echo.flac，qubodup：https://freesound.org/s/67507/（打樁機甲的火藥）
  - Power hammer - Billeter Klunz 50kg - Quantized forging red glow 8 hit，ldezem：https://freesound.org/s/386374/（打樁機的鋼撞鋼）
  - Power hammer - Billeter Klunz 50kg - Exhaust vent end short，ldezem：https://freesound.org/s/386356/（打樁機甲的洩氣）
  - Steel_On_Steel_Impacts_Many.wav，mickyman5000：https://freesound.org/s/340493/（打樁機甲收回來鎖住）
  - 6AM Pile Driver，Locopomo：https://freesound.org/s/412401/（打樁機乙）
  - BottleRocket01.wav，kingsrow：https://freesound.org/s/349788/（火箭甲）
  - BottleRocket02.wav，kingsrow：https://freesound.org/s/349787/（火箭甲）
  - BottleRocket03.wav，kingsrow：https://freesound.org/s/349786/（火箭甲）
  - Bottle Rocket.WAV，Alvinwhatup2：https://freesound.org/s/161405/（火箭乙）

已定案的：

- **噴火長機「目視敵機！就在右邊！」**：2026-12-31 主人在三個候選裡選甲，丙留著給以後別的飛行員用（「用甲 丙也可以留下聲音可以」）。範本由 Kokoro-82M（Apache 2.0）的合成男聲產生，不是真人錄音：甲 `voice/gb_daniel@pilot.ogg`、丙 `voice/gb_lewis+am_liam@pilot.ogg`，再由 Qwen3-TTS 1.7B（Apache 2.0）照範本念台詞。乙和第五輪那個共鳴調高的範本已刪，在提交 `cf31763`。
- **搶灘開場的語音**（德文）：不是錄音，也不是照哪個真人的聲音做的。五組都是 Qwen3-TTS 1.7B（Apache 2.0）念的虛構聲線，再加上無線電的窄頻與沙沙聲。丙、丁、戊用 VoiceDesign（https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign ）照 `cand/voice/plan.json` 的文字描述設計；甲、乙是第一輪設計好的聲線，用 Base（https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-Base ）拿 `cand/voice/` 裡第一輪的錄音當範本，念新的稿子。 丙、丁、戊念出來的試聽稿也留在 `cand/voice/`（`c_`、`d_`、`e_` 開頭，艦隊司令、槍砲官、羅德尼號、觀測員各一檔），選中的話拿它當範本念正式稿，才會是同一個人。
- **搶灘開場的配樂**：2026-12-29 主人聽過三輪十一首候選，選「第一輪齊射那一刻就放戰場曲」，不用另外的曲子。沒選上的剪接表在提交 `4dd59cd` 的 `tools/sound/landing_music.py`。找的過程用程式抓過 Freesound 的搜尋頁，該站 robots.txt 不准（發現後已停）。**之後不要用程式抓 Freesound**：請主人自己開頁面，或改用允許的來源。
- **戰艦砲彈落地的爆炸**：第一輪主人選分層疊起來的那一組，只用炸彈實錄、工程爆破加落石的兩組在提交 `4dd59cd`；第二輪疊上遊戲原本的爆炸聲，2026-12-30 主人選疊好的這一版，定案。沒疊的上一版在提交 `e0cf20b` 的 `workbench/cand/`。
- **戰艦主砲**：2026-12-29 主人選現在用的（實艦錄音與紀錄片兩種疊起來），出處在 `abendrot-godot/assets/sfx/CREDITS.txt`。
- **大型建築倒塌**：2026-12-28 用大石頭滾下坡、工地磚瓦整堆砸地、重物砸水泥地剪了三組，主人比較後仍選原本的石頭滾落聲（只拿掉腳步聲）。三組的剪法和音檔在提交 `7fd3104` 的 `workbench/cand/building/`，錄音來源（都是 CC0）：https://freesound.org/people/AlanCat/sounds/381645/ 、https://freesound.org/people/xkeril/sounds/703247/ 、https://freesound.org/people/xkeril/sounds/703248/ 。
- **零件掉到地上**：主人選甲，已搬進遊戲（`thud_0.ogg`、`thud_1.ogg`，剪法在 `abendrot-godot/tools/sound/mix_effects.py`）。
- **打中裝甲**：2026-12-28 做過兩輪共六個候選，主人都選原聲，定案。原聲的輪廓：從低到高都有、帶沙礫感、0.2 秒內收掉。之後找撞擊聲照這個輪廓，不要乾淨、會鏗鏗響的金屬聲。
- **戰鬥時的音樂和機砲**：三個候選是遊戲實際錄下的整段聲音，不是單一音檔；做法見 `README.md` 的「整段實況」。

不用的錄音：`262436`（頁面說是戰地實錄，量出來槍聲和爆炸是同一段重複貼上的，原始出處不明）、`741175`（多段混音再故意弄破音）、`162261`（中間一直斷訊）、`475780`（低頻破音）、`107640`（用別人的錄音改的，原始授權不明）、`340566` 與 `346299`（整段都破音）。
