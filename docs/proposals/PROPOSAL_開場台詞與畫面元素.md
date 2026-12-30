# 搶灘開場：正式台詞草稿與缺的畫面元素

2026-12-30 整理。主人的順序：「先處理好語音風格那些就好 我們一個一個來 先挑好風格 然後再寫成正式的台詞那些」。所以這份先放著，**主人選好聲線之後**再拿出來討論；畫面元素「到時候我們在逐個增加那些模型」。

**2026-12-30 稍晚主人決定「先去掉開戰演講好了」**：第二節的演講草稿先不用，留著以後要加回來時參考；遠方船隊那幾個鏡頭的程式在提交 51df545。第三節表格裡「船隊」「海岸」「座機站在艙裡」是演講時的鏡頭，要加那些元素得改放到現有的鏡頭裡（見 `docs/DESIGN.md`「搶灘過場」）。

## 一、別人的戰前講話怎麼寫
主人：「可以查看看其他二戰遊戲開戰宣言台詞那些都怎麼設計的 可以看看業界做法」。

| 對象 | 多長 | 順序 |
|---|---|---|
| 艾森豪 1944-06-06 文告（[國家檔案館全文](https://www.archives.gov/milestone-documents/general-eisenhowers-order-of-the-day)） | 236 字 | 點名 → 這一仗是什麼 → 敵人很強、會死戰 → 「但現在是 1944 年」，列出會贏的理由 → 信任你們 → 祝好運 |
| 《決勝時刻：二戰》上校廣播（[維基語錄](https://en.wikiquote.org/wiki/Call_of_Duty_(series))） | 約 85～90 字 | 這一仗多重要 → 目標 → 敵人做過什麼 → 輸了會怎樣 → 榮譽 |
| 同一款，登陸艇上的中尉 | 約 50 字 | 壓低、不要擠在一起 → 安撫 → 一句道別 |
| 《榮譽勳章：反攻諾曼第》任務簡報（[維基語錄](https://en.wikiquote.org/wiki/Medal_of_Honor:_Allied_Assault)） | 約 300 字 | 背景 → 哪一段灘頭 → 每一吋沙灘都有機槍 → 事情會出錯 → 我們會贏 → 祝好運 |
| 《英雄連》編劇談寫法（[Game Developer 訪談](https://www.gamedeveloper.com/design/narrative-design-for-i-company-of-heroes-i-stephen-dinehart-on-writing-for-games)） | | 從士兵的高度寫，不從將軍的高度喊口號 |
| 《榮譽勳章》奧馬哈那一關（[PC Gamer 回顧](https://www.pcgamer.com/reappraising-medal-of-honor-allied-assault-one-of-our-highest-scoring-shooters-ever)） | | 開火之前先有一段平靜，玩家記得的是那個落差 |

字數是英文字數，遊戲的是照維基語錄估的。遊戲的逐字稿網站（Fandom）擋程式讀取，《決勝時刻 2》與《英雄連》的台詞沒有查到。

共同的做法：先點名；敵人的強要講得具體；講完難處馬上給一個會贏的理由；交代一件上岸就用得到的事；最後一句很短。

## 二、正式台詞草稿（八句，約 40 秒）
試聽稿的毛病：第二、五句是空話，敵人多強、為什麼打得贏都沒講。草稿照上面的順序重寫，每一句對著當時的畫面，鏡頭順序改成 train → armada → coast → stand（12.4、10.2、12.8、8.0 秒），全長約 101 秒；coast 慢慢推近。實際拍過靜止畫面，兩艘戰艦在第二句時剛好同框。

| 鏡頭 | 字幕 | 德文 |
|---|---|---|
| 俾斯麥號側舷，羅德尼號在後面 | 全體艦艇注意，這裡是艦隊司令部。 | An alle Schiffe, an alle Boote. Hier spricht das Flottenkommando. |
| 同上 | 俾斯麥和羅德尼曾經互相開砲，今天對準同一片岸。 | Bismarck und Rodney haben einmal aufeinander geschossen. Heute schießen sie auf dieselbe Küste. |
| 登陸艇船隊 | 我們要打回大陸。還能打的兵力，全在這片海上。 | Wir kehren zurück aufs Festland. Alles, was noch kämpfen kann, ist hier auf See. |
| 同上 | 沒有第二支艦隊，也沒有第二次機會。 | Es gibt keine zweite Flotte. Es gibt keinen zweiten Versuch. |
| 前方的海岸，慢慢推近 | 對面每一公尺沙灘都在砲火下。機器不會累，也不會猶豫。 | Dort drüben liegt jeder Meter Strand unter Feuer. Maschinen werden nicht müde, und sie zögern nicht. |
| 同上 | 但它們得守住整條海岸，我們只要從這裡打穿。 | Aber sie müssen die ganze Küste halten. Wir müssen nur hier durch. |
| 座機站在艙裡 | 跳板一放下就往前衝，別停在沙灘上。 | Wenn die Rampe fällt, dann vorwärts! Bleibt nicht am Strand liegen. |
| 同上 | 祝各位好運。 | Viel Glück euch allen. |

第二句的依據：羅德尼號 1941 年 5 月 27 日參加了擊沉俾斯麥號的那一戰。這個世界的俾斯麥號還在，表示那一戰沒有把它打沉；要主人點頭才算數。

做的時候：每組聲線的範本在 `workbench/cand/voice/`（德文：甲、乙是 `flag`、`cap`，丙、丁、戊是 `de_c`、`de_d`、`de_e` 開頭的 `cmd`、`gun`；英國腔 `gb_*`；美國腔 `us_*_obs`；哪一組用哪個檔寫在 `plan.json` 的 `voice`），用 `voice_say.py` 的 Base 模型沿用同一個人的聲音念新稿。

## 三、開場畫面還缺什麼
看過整段之後最明顯的兩個洞：**天空從頭到尾是空的；座機以外的登陸艇全是空船**。照「看得出差別」和「做起來多重」排：

| 順序 | 元素 | 放在哪裡 | 要不要新模型 |
|---|---|---|---|
| 1 | 別的登陸艇載著戰車、車輛 | 船隊、海岸兩個鏡頭 | 要。英國、美國戰車，和 T-023 的盟軍登陸共用同一批 |
| 2 | 轟炸機編隊從頭上飛往內陸 | 船隊、海岸 | 遠景先用現有的轟炸機（4,764 面） |
| 3 | 護航戰鬥機低空掠過，機翼有登陸用的黑白條紋 | 座機站在艙裡那一段 | 要。可以選噴火、野馬、雷霆 |
| 4 | 防空氣球 | 船隊後面、灘頭上空 | 要，很輕。史實約 60 公尺高（[第 320 防空氣球營](https://en.wikipedia.org/wiki/320th_Barrage_Balloon_Battalion)） |
| 5 | 遠方的船團：運輸艦、巡洋艦 | 海平線 | 要，做成剪影，很輕 |
| 6 | 驅逐艦靠近岸邊直接開砲 | 岸砲還擊前後 | 要。史實是奧馬哈灘頭卡住時驅逐艦靠上來支援（[諾曼第登陸](https://en.wikipedia.org/wiki/Normandy_landings)） |
| 7 | 火箭登陸艇，一艘近千枚火箭齊射 | 第一輪齊射之後 | 要。972 或 1,044 枚（[LCT(R)](https://en.wikipedia.org/wiki/Landing_Craft_Tank_(Rocket))） |
| 8 | 水陸兩用戰車，浮在水面跟著開 | 靠岸前 | 要。和第 1 項的雪曼共用車體 |
| 9 | 敵機來掃射登陸艇，艦上高射砲還擊 | 岸砲還擊前後 | 現有的敵機就能用 |

一次加一樣，每樣先放工作台。手機的負擔要每加一樣就量一次：現在開場最重的是兩艘戰艦。
