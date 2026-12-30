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

表裡的 `tools/blender/` 都在 `abendrot-godot/` 底下。

## 程式讀不到的網站
2026-12-29～30 用程式開會被擋或頁面已經不在，不要重複嘗試，請換來源或請主人用手機看：hmdb.org、tracesofwar.com（403）；bunkermuseumhanstholm.dk 的三個彈藥庫頁面、history.navy.mil 的幾篇（404）；navweaps.com 的部分頁面、cdvandt.org、panzerworld.com（只給驗證畫面）。

彈藥掩體檔頭引用的 tracesofwar.com 與 bunkermuseumhanstholm.dk，直接開都讀不到全文，數字要再用時先另找來源核對。
