# 裝備與建築的史實來源索引

這裡只列「查了什麼、寫在哪、網址」。尺寸與取捨寫在各模型程式的檔頭，遊戲數值寫在 `docs/DESIGN.md`。軍事用語另外放在 `docs/terms/`。

| 對象 | 查到的重點 | 詳細寫在哪 | 來源 |
|---|---|---|---|
| 俾斯麥號 | 全長 250.5（水線 241.6）、寬 36.0 公尺；38 公分砲 8 門，砲管 19.63 公尺、仰角 -5.5～+30 度、每分鐘每管 2.4 發以上；15 公分砲 12 門、10.5 公分砲 16 門；三軸三槳 | `tools/blender/ships.py`、`ships_guns.py` 檔頭 | https://kbismarck.com/genedata.html 　https://kbismarck.com/armament.html 　https://en.wikipedia.org/wiki/Bismarck-class_battleship 　https://en.wikipedia.org/wiki/German_battleship_Bismarck 　https://en.wikipedia.org/wiki/38_cm_SK_C/34_naval_gun |
| 羅德尼號 | 全長 216.5、寬 32.3 公尺；16 吋三聯裝 3 座全在艦橋前方，砲管 18.3 公尺、仰角 -3～+40 度、每分鐘 2 發；6 吋雙聯裝 6 座在後段 | `tools/blender/ships.py`、`ships_guns.py` 檔頭 | https://en.wikipedia.org/wiki/Nelson-class_battleship 　https://en.wikipedia.org/wiki/HMS_Rodney_(29) 　https://en.wikipedia.org/wiki/BL_16-inch_Mk_I_naval_gun 　https://en.wikipedia.org/wiki/BL_6-inch_Mk_XXII_naval_gun 　https://en.wikipedia.org/wiki/QF_4.7-inch_Mk_VIII_naval_gun |
| 內華達號 | 1944 年 6 月諾曼第的樣子；位置與高度量自美國海軍造船局的迷彩圖 | `tools/blender/ships_nevada.py`、`ships_nevada_guns.py` 檔頭（網址也在那裡） | https://en.wikipedia.org/wiki/USS_Nevada_(BB-36) 　https://en.wikipedia.org/wiki/Vought_OS2U_Kingfisher |
| 射擊指揮所 M262、海岸砲廓 M272 | 隆格砲台：四座 M272 砲廓、崖邊一座兩層的 M262 指揮所，在砲前方約 300 公尺（遊戲改成放在四門砲正中央，是主人的決定） | `docs/DESIGN.md`「射擊指揮所」 | https://en.wikipedia.org/wiki/Longues-sur-Mer_battery 　https://fr.wikipedia.org/wiki/Batterie_de_Longues-sur-Mer 　https://www.dday-overlord.com/en/?p=136214 　https://liberationroute.com/pois/292/longues-sur-mer-german-battery |
| 維爾茨堡巨人雷達 | 碟面 7.4～7.5 公尺（來源不一致，模型用 7.4）、約 15 公噸、齊柏林廠用輕合金骨架做的、操作艙跟著轉 | `tools/blender/radar.py` 檔頭 | https://en.wikipedia.org/wiki/W%C3%BCrzburg_radar 　https://landmarkscout.com/wurzburg-riese-fumg-65-a-german-gun-laying-radar 　https://www.waymarking.com/waymarks/wm17PZ1_FuG_65_Wurzburg_Riese_Giant_Radar_Antenna_Linthicum_Heights_MD |
| 雷達站的配置、Freya | 杜夫雷雷達站：巨人雷達 2 座、Freya 2 座、發電機掩體 L486；Freya 床架寬約 6 公尺 | 同上 | https://www.dday-overlord.com/en/d-day/atlantic-wall/strongpoints/douvres-la-delivrande-distelfink-radar 　https://en.wikipedia.org/wiki/Operation_Biting |
| 野戰彈藥掩體、砲彈 | Vf7a、134、S 468 三種彈藥庫；15 公分榴彈長 0.62 公尺、43.5 公斤 | `tools/blender/ammo_bunker.py` 檔頭（網址也在那裡） | https://ww2data.blogspot.com/2017/07/german-projectiles-150mm-projectiles.html |
| 火砲散布、射程、碉堡規格 | 15 公分 sFH 18 射表等 | `docs/DESIGN.md`（射程、散布、火砲與工事那幾節） | 寫在該節 |
| 登陸當天外海的東西 | 防空氣球、入侵識別條紋、火箭登陸艇、海王星行動的船團 | `docs/proposals/PROPOSAL_開場台詞與畫面元素.md` | https://en.wikipedia.org/wiki/Operation_Neptune 　https://en.wikipedia.org/wiki/Barrage_balloon 　https://en.wikipedia.org/wiki/Invasion_stripes 　https://en.wikipedia.org/wiki/Landing_craft_tank_(rocket) |
| 雪曼 M4A1（75） | 登陸日早期小艙門車體；車長 230 吋、車寬 103 吋、火線高 88 吋、離地 17 吋、每側履帶 79 節；裝深涉水進排氣筒上岸 | `tools/blender/sherman.py` 檔頭 | https://afvdatabase.com/usa/m4sherman.html 　https://www.the-blueprints.com/ （三面圖 38690、9103、47624）　https://worldwarphotos.info/gallery/usa/tanks/sherman/tanks-and-other-equipment-loaded-in-a-lct-ready-for-the-invasion-of-france |
| 邱吉爾 Mk VII | 長 7.44、寬 3.45、高約 2.74 公尺；每側履帶 72 節、路輪 11 個；履帶護板分三段可拆。登陸日上岸的例子：皇家裝甲兵團第 141 團的鱷魚式（同一種底盤）在黃金灘 | `tools/blender/churchill.py` 檔頭 | https://en.wikipedia.org/wiki/Churchill_tank 　https://www.historyofwar.org/ 　AFV Weapons Profile 01（archive.org）　加拿大檔案館 MIKAN 5514351 　https://www.normandywarguide.com/articles/141st-rac-normandy-june-1944 |
| 噴火 Mk IXC | 翼展 11.23、長 9.47 公尺；四葉槳 3.27 公尺；登陸日條紋單發機每條 18 吋、白黑白黑白；C 翼武裝：每邊一門 20 公釐機砲、兩挺 .303 機槍（空戰開火特效照這個做，`scripts/battle/landing_raid.gd`） | `tools/blender/spitfire.py` 檔頭 | https://en.wikipedia.org/wiki/Supermarine_Spitfire_(late_Merlin-powered_variants) 　https://airpages.ru/eng/uk/spitf9.shtml 　https://en.wikipedia.org/wiki/Invasion_stripes |
| 防空氣球（美軍極低空型） | 長約 10.7 公尺、灌氫三千立方呎出頭；第 320 防空氣球營在奧馬哈 | `tools/blender/balloon.py` 檔頭 | https://airandspace.si.edu/stories/editorial/how-black-battalion-protected-d-day-troops-barrage-balloons 　https://www.army.mil/article/119639/ |
| 遠方船團 | 攻擊運輸艦貝菲爾德號（APA-33）、戰車登陸艦 LST(2)、巡洋艦貝爾法斯特號 | `tools/blender/convoy.py` 檔頭（網址也在那裡） | https://en.wikipedia.org/wiki/Bayfield-class_attack_transport 　https://en.wikipedia.org/wiki/LST_Mk.2 　https://en.wikipedia.org/wiki/HMS_Belfast 　https://www.rmg.co.uk/collections/objects/rmgc-object-50686 |
| 登陸日的空戰 | 1944-06-06 早上第 26 戰鬥機聯隊聯隊長普里勒和僚機沃達奇克兩架 Fw 190，低空掃射劍灘一趟就飛走；噴火中隊整天在灘頭上空低空掩護，紐西蘭第 485 中隊擊落 Ju 88。遊戲裡的敵機用渡鴉（戰鬥機）和禿鷲（俯衝轟炸機）代替，三架轟炸機由五架戰鬥機護航、被噴火攔截的過程是照主人的意思安排的，不是哪一場真的空戰 | `scripts/battle/landing_raid.gd` 檔頭 | https://www.dday-overlord.com/?p=155655 　https://fly.historicwings.com/?p=9802 　https://EN.wikipedia.com/wiki/No._485_Squadron_RNZAF 　https://nzhistory.govt.nz/media/sound/485-squadron-in-action-on-d-day |

表裡的 `tools/blender/` 都在 `abendrot-godot/` 底下。

## 程式讀不到的網站
2026-12-29～30 用程式開會被擋或頁面已經不在，不要重複嘗試，請換來源或請主人用手機看：hmdb.org、tracesofwar.com（403）；bunkermuseumhanstholm.dk 的三個彈藥庫頁面、history.navy.mil 的幾篇（404）；navweaps.com 的部分頁面、cdvandt.org、panzerworld.com（只給驗證畫面）；tapatalk.com（只看得到搜尋摘要）。

彈藥掩體檔頭引用的 tracesofwar.com 與 bunkermuseumhanstholm.dk，直接開都讀不到全文，數字要再用時先另找來源核對。
