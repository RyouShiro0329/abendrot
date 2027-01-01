# 工作台：挑聲音、比畫面、看模型、看台詞

主人專用的固定網頁：每個聲音配著遊戲實際錄下的畫面播，播到一半就能換候選；畫面改動把新舊兩版一起播、隨時互換；模型用遊戲同一套像素畫風轉著看，點部位可以留話。
新聲音、畫面改動、新模型**先上工作台，主人點頭才放進遊戲**（主人 2026-12-28 定案）。每次都更新同一個頁面，不另開新頁。

- 頁面：claude.ai 的「往日餘暉工作台」，網址代號（slug）寫在 `page/slug.txt`。只有主人看得到。
- 選擇存在頁面自己的資料庫：`sound/<項目>`（`pick` 選了哪個、`note` 備註、`rev` 第幾輪、`log` 以前選過的和當時的備註、`want` 想換掉）、`model/<檔名>`（`ok`＝yes／fix、`note`）、`pins/<編號>`（部位留話：`part`、`text`、鏡頭角度）、`look/<場面>`（`ok`＝yes 用新的／fix 新的再改／keep 維持現在的、`note`、`rev`）、`lines/<場合>`（`ok`＝yes 這組可以／fix 這組要改、`note`、`rev`）、`meta/submit`（最後一次送出的整理）。主人說「選好了」就讀 `meta/submit`，再核對各項。

## 檔案

| 位置 | 做什麼 |
|---|---|
| `sounds.json` | 聲音清單：分類、名稱、什麼時候響、用哪個場面、遊戲裡的取樣名稱、候選 |
| `cand/` | 還在等主人選的候選音檔 `<項目>_<a|b|c><變化>.ogg` 與出處 `SOURCES.md`；選定或淘汰就刪掉 |
| `looks.json` | 等主人比的畫面改動：場面、說明、`rev`（改過再給看就加一）、`still` 封面取第幾秒、`real`＝直接用遊戲實際輸出的聲音（比音量、看聲音和動作有沒有對上時用，不另外混音）、`solo`＝只有新版，沒有新舊切換、`made`＝影片不是遊戲錄的，由寫在這裡的工具先做好放進聲音資料夾的 `v/`（語音試聽、人物樣品用）、`cuts`＝同一支錄影裡的幾個場面照順序接成一支、`crf`＝壓縮程度（沒寫是 36，鏡頭一直在轉的檔案太大才調高） |
| `review.json` | 等主人看的模型：`file`、`title`、`ask`、`rev`；有 `tag` 就能和現在的同角度互換 |
| `lines.json` | 無線電台詞：`groups` 照遊戲場合分組（`id`、`rev`、`name`、`when`、`ask`、`parts`），每一句是 `[誰講, 中文字幕, 原文, 有沒有查到, 出處]`，第四欄 `real`＝當年資料的原句、`form`＝用當年的詞和格式拼成、`own`＝自己編的；`ways` 三國講話的差別、`wrong` 那時候不這樣講的。用詞查證在 `docs/terms/` |
| `page/` | 網頁：`app.js` 介面、`sound.js` 播放、`look.js` 新舊畫面、`lines.js` 台詞、`bar.js` 影片下面拖得動的播放列、`stage.js` 模型、`store.js` 存檔 |
| `tools/record.gd` | 在真的遊戲裡演出每個場面，記下每個聲音的時間、大小、音高 |
| `tools/export_models.gd` | 把正式模型匯出成網頁讀的檔案 |
| `tools/cut_metal.py` | 煙幕彈、換彈種怎麼從原始錄音剪出來的（直接輸出到遊戲） |
| `tools/pack.py` | 切影片、照遊戲實際時間把候選混成一樣長的音軌、拉成一樣響 |
| `tools/pack_look.py` | 同一個場面的新舊兩版切成一樣長的影片，聲音照各自的實況混進去 |
| `tools/fall_sync.py` | 量切好的影片：建築垮掉時，最響的時刻有沒有落在正在垮的期間、畫面不動了聲音有沒有收 |
| `tools/mix.py` | 上面兩支共用的混音與切影片；戰場背景聲含音樂，大小和遊戲裡一樣（檔案原本的大小） |
| `tools/voice_say.py` → `voice_cut.py` → `voice_times.gd` → `voice_fit.py` | 搶灘開場的語音（德文、英國腔、美國腔）：念稿、聽寫切句（切點對準靜音）、從遊戲量出每一句第幾秒講多久、剪成一句一個檔並疊進開場錄影（稿子、聲線、用哪一次在 `cand/voice/plan.json`）。檔名是 `<語言>_<組>_<段>_<種子>`，語言是 `de` 德文、`gb` 英國腔、`us` 美國腔；`voice_fit.py` 的卡司寫 `de_n+gb_n+us_n`，就是照遊戲裡誰講哪種語言混在一起；還在等主人選的位置，先用誰寫在 `plan.json` 的 `try`。`voice_times.gd` 要先複製到專案的 `tests/`，用 `--seed=3 --dz=0` 跑（和 `record.gd` 的 `landing` 同一段）。一個位置一個人，聲音不能重複，不要女聲；口令後面接三國的俚語（主人 2026-12-30） |
| `tools/page.mjs` | 組成一個可以直接上傳的資料夾（加 `--thumbs` 重畫縮圖） |
| `tools/voice_check.py` | 查語音的音高、男女聲、像不像同一個人（模型從哪裡下載寫在檔頭） |
| `tools/voice_ref.py`、`tools/voice_gb.py`、`tools/voice_shift.py` | 新的人從哪裡來：照文字描述設計（德文、美國腔）、Kokoro 的男聲（英國腔、美國腔）、把已有的合成聲音共鳴調高或調低變成另一個人（兩個位置太像時用） |
| `tools/voice_accent.py` | 查英文語音像哪一國的腔調 |
| `tools/voice_radio.py` | 無線電的質感，`voice_fit.py`（放進遊戲）和 `voice_show.py`（試聽）共用一份 |
| `tools/book_tour.gd` | 錄一段戰地百科的導覽（照順序翻頁、按動作），錄好接成一支影片，`looks.json` 寫 `made` |
| `tools/voice_show.py` | 新過場還沒做好之前先決定聲音：照先後順序接成一段有字幕的影片，順序寫在 `plan.json` 的 `show` |
| `tools/record.sh` | 錄影：放好 800×360 的設定、跑 `record.gd`、錄完自動清掉。要用專案的副本 |
| `tools/play.mjs` | 用手機尺寸真的播一次某幾項聲音，查聲音和影片有沒有對上 |
| `tools/changed.py` | 列出組好的頁面和線上那一份差在哪些檔案，更新頁面時只傳有變的 |
| `tools/check.mjs` | 檢查：版面、影音、換候選、拖播放列、留話、送出、每一台都畫得出來 |

## 加一組要挑的聲音

1. 候選剪好放 `cand/`（只用 CC0，出處寫進 `SOURCES.md`）。
2. `sounds.json` 那一項加 `cand`，`rev` 加一（`rev` 變了就會重新排到「等您選」，上一輪選的留在紀錄裡）。
3. 場面沒變就不用重錄；要重錄時先在專案的**副本**放 `override.cfg`（視窗 800×360，不要放進正式專案），再跑：
   `POP=hedge,wall OUT=錄影資料夾 godot --write-movie 錄影資料夾/b.avi --fixed-fps 30 --path 專案 -s workbench/tools/record.gd -- --norotate --battle --seed=3 --nocine --grace=999 --allopt --calm > 錄影資料夾/b.log`
4. `python3 -I workbench/tools/pack.py 錄影資料夾 聲音資料夾`（需要 `numpy`、`scipy`）。只重錄幾段時，先把線上的 `data.json` 放進聲音資料夾，沒重錄的項目就照原本的沿用，更新頁面時只換有變的檔案。
5. `node workbench/tools/page.mjs 模型資料夾 聲音資料夾 網頁資料夾`，再 `node workbench/tools/check.mjs 網頁資料夾`，全部通過才更新頁面。

主人選定後照 `docs/DESIGN.md`「音效」放進遊戲：檔案搬到 `abendrot-godot/assets/sfx/`，音量乘上 `data.json` 裡那個候選的 `gain`，出處抄進 `CREDITS.txt`，`sounds.json` 的 `now` 改寫、拿掉 `cand`。

### 整段實況（比的是音量、音樂這種整體的東西）

`sounds.json` 那一項寫 `"mix": true`、不寫 `keys`：每個候選都是遊戲真的錄下來的完整聲音。同一個場面每版各錄一次，放在 `<錄影資料夾>/<場面>_<old|a|b|c>/`，演出要一模一樣（同一個種子），影片只用 `<錄影資料夾>/<場面>.json` 那一份。這種項目沒有「只聽這個」「加戰場聲」。同一段影片要挑好幾題的（例如三種語言的語音），每一項多寫一個 `"takes": "名字"`，候選就放在 `<錄影資料夾>/<名字>_<a|b|c>/`，各題才不會撞在一起。

### 定案之後

那一項加 `"done": 第幾輪`、拿掉 `cand` 和 `rev`，網頁才不會把上一輪的備註和「想換掉」帶過來。之後又要重找，`rev` 填 `done` 加一。

## 加一組要比的畫面

1. 場面寫在 `tools/record.gd`；新版用現在的程式、舊版用上線那一版的程式（各開一個專案副本），用同樣的參數各錄一次，輸出到**兩個不同的資料夾**（檔名一樣，會互相蓋掉）。兩版的音檔不同時，在舊版錄影資料夾放一個 `sfx` 捷徑，指到舊版的 `assets/sfx`，混音就會用那一版的聲音。
2. `looks.json` 加一筆，跑 `python3 -I workbench/tools/pack_look.py 新版錄影 舊版錄影 聲音資料夾`，再照上面第 5 步組網頁。
3. 開場（`POP=landing DZ=0`）要用 `real`，語音和配樂才會在裡面；新舊長度不同時，舊版多錄幾秒，把 `landing.json` 的 `to` 改成一樣長。友軍戰車上岸是 `POP=ashore`、實戰是 `POP=allies DZ=1`（分七段），另外錄。800×360 錄一分鐘的影片約要六分鐘。
4. 建築垮掉的場面再跑 `python3 -I workbench/tools/fall_sync.py 新版錄影 舊版錄影 聲音資料夾`，每一段都要合。

## 加一組或改一組台詞

改 `lines.json`：改過再給主人看，那一組的 `rev` 加一；新的字會自動帶進像素字型。新說法先到 `docs/terms/` 查，標 `real` 的句子要在那裡找得到。組網頁、檢查照上面第 5 步。

## 加一台要看的模型

1. `godot --headless --fixed-fps 30 --path 專案 -s workbench/tools/export_models.gd -- --out=模型資料夾 --only=檔名`；要和現在的比就在新版的專案副本加 `--tag=a`。
2. `review.json` 加一筆，照上面第 5 步組網頁。模型有增減時加 `--thumbs`。

## 看還沒定案的座機草模

`me_b1`（戰車工業派）、`me_b2`（工程重機派）、`me_b3`（低伏獵殲派）是給主人挑外形用的臨時單位，不在遊戲的單位清單、百科和打包裡，不指名就不會匯出。

1. 改 `abendrot-game/me_bN.py` 後，在 `abendrot-game` 跑 `blender --background --python me_bN.py`（共用工具是 `blender/mekit.py`）。
2. `godot --headless --path abendrot-godot -s tools/draft_units.gd`：沿用現在座機的骨架組成 `data/drafts/me_bN.scn`（不進版本庫，換機器要重跑）。
3. `export_models.gd -- --out=模型資料夾 --only=me_b1,me_b2,me_b3`，會歸在「座機」那一類，標「草模」。
4. `blender --background --python blender/check_draft.py -- 模型資料夾/me_b1.bin …`：查穿模、懸空，並印出重心、接地壓力與膝關節液壓的算式。

主人選定之後，把沒選上的草模和這一段一起刪掉。
