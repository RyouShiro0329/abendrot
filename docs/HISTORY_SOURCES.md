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
| Igel（Sd.Kfz. 303b「歌利亞」V 型） | 1.69 × 0.91 × 0.62 公尺、裝藥 100 公斤、雙缸汽油引擎；側面輪位照側視圖量，寬度分配照照片估（沒找到正面、俯視圖）；接管後只多感測鏡、短天線、尾艙封板 | `abendrot-game/igel.py` 檔頭 | https://en.valka.cz/topic/view/10468 　https://the-blueprints.com/blueprints/tanks/ww2-tanks-germany-2/14734/view/sdkfz_303_ausfb_goliath 　https://www.thearmorylife.com/goliath-tracked-mine/ 　https://www.historyofwar.org/Pictures/pictures_goliath_sdkfz_303_left.html |
| 訃報使（Panzer III Ausf. M，三號戰車 M 型） | 車長 5.52～5.56（不含砲管）、寬 2.95、高 2.50 公尺，含砲管 6.41；5 cm KwK 39 L/60，俯仰 -10～+20 度；每側 6 對路輪、3 個托帶輪，履帶寬 40 公分、節距 12 公分；位置照 L 型四面圖與 M 型側面圖量；主動輪齒數、引擎艙內部配置是估的；接管後的改造（砲塔後壁切開接裝填尾艙、砲塔內的推彈機與射控機櫃、圓頂感測罩、遙控機槍、維修機械臂、補給面板等）是虛構，各接手哪件事寫在檔頭；尾艙的彈鼓配置參考 AMX-13（左右各六發，共 12 發） | `abendrot-game/pz3.py` 檔頭 | https://tankmuseum.org/tank-nuts/tank-collection/amx-13 　https://wiki.warthunder.com/AMX-13 　https://www.historyofwar.org/articles/weapons_panzer_III_ausf_M.html 　https://www.quartermastersection.com/german/afvs/444/PzIIIAsufM 　https://www.oocities.org/pentagon/2833/heer/tank/pziii/pziiidata.html 　https://www.the-blueprints.com/blueprints/tanks/ww2-tanks-germany-1/35148/ 　https://worldwarphotos.info/gallery/germany/tanks-2-3/panzer-3-tank/panzer-iii-ausf-m-russia |
| 噴火 Mk IXC | 翼展 11.23、長 9.47 公尺；四葉槳 3.27 公尺；登陸日條紋單發機每條 18 吋、白黑白黑白；C 翼武裝：每邊一門 20 公釐機砲、兩挺 .303 機槍（空戰開火特效照這個做，`scripts/battle/landing_raid.gd`） | `tools/blender/spitfire.py` 檔頭 | https://en.wikipedia.org/wiki/Supermarine_Spitfire_(late_Merlin-powered_variants) 　https://airpages.ru/eng/uk/spitf9.shtml 　https://en.wikipedia.org/wiki/Invasion_stripes |
| 防空氣球（美軍極低空型） | 長約 10.7 公尺、灌氫三千立方呎出頭；第 320 防空氣球營在奧馬哈 | `tools/blender/balloon.py` 檔頭 | https://airandspace.si.edu/stories/editorial/how-black-battalion-protected-d-day-troops-barrage-balloons 　https://www.army.mil/article/119639/ |
| 遠方船團 | 攻擊運輸艦貝菲爾德號（APA-33）、戰車登陸艦 LST(2)、巡洋艦貝爾法斯特號 | `tools/blender/convoy.py` 檔頭（網址也在那裡） | https://en.wikipedia.org/wiki/Bayfield-class_attack_transport 　https://en.wikipedia.org/wiki/LST_Mk.2 　https://en.wikipedia.org/wiki/HMS_Belfast 　https://www.rmg.co.uk/collections/objects/rmgc-object-50686 |
| 登陸日的空戰 | 1944-06-06 早上第 26 戰鬥機聯隊聯隊長普里勒和僚機沃達奇克兩架 Fw 190，低空掃射劍灘一趟就飛走；噴火中隊整天在灘頭上空低空掩護，紐西蘭第 485 中隊擊落 Ju 88。遊戲裡的敵機用渡鴉（戰鬥機）和禿鷲（俯衝轟炸機）代替，三架轟炸機由五架戰鬥機護航、被噴火攔截的過程是照主人的意思安排的，不是哪一場真的空戰 | `scripts/battle/landing_raid.gd` 檔頭 | https://www.dday-overlord.com/?p=155655 　https://fly.historicwings.com/?p=9802 　https://EN.wikipedia.com/wiki/No._485_Squadron_RNZAF 　https://nzhistory.govt.nz/media/sound/485-squadron-in-action-on-d-day |
| 海岸砲台的配套建築 | 彈藥庫、掩蔽部、發電、廚房、水站、探照燈車庫、無線電室、測距儀 | 下面「海岸砲台的配套建築」一節，尺寸寫在 `tools/blender/battery.py` 檔頭，配置的道理寫在 `tools/map/coastsite.py` 檔頭 | 見該節 |

表裡的 `tools/blender/` 都在 `abendrot-godot/` 底下。

## 海岸砲台的配套建築
2026-12-31 查。後面的英文字母是來源代號，列在這一節最後。

| 設施 | 查到的尺寸（公尺） | 來源 |
|---|---|---|
| R607 彈藥庫 | 15 × 11 × 5.1 | C（編號 19） |
| R622 雙班掩蔽部 | 12.6 × 11.5 × 5.1，頂上六個通風孔、中間一對是假的，有潛望鏡，附一座機槍觀測井 | C（編號 8） |
| R645 廚房 | 11.5 × 11.5 × 5.1，大小兩個入口、室內水槽 | C（編號 26） |
| R646 水站 | 8.4 × 8.4 × 5.3，門前是半圓的階梯井，水箱 14 立方公尺 | C（編號 66） |
| M183 發電 | 13.8 × 13.3 × 5.7，最多三部柴油機 | C（編號 80）、E 第 126～127 頁 |
| V277 探照燈 | 車庫 12.8 × 16.1、八角平台 6.7，相距 6～7 公尺，用軌道和絞盤把燈推出去，混凝土拉門 | C（編號 86）、E 第 43～44 頁 |
| M283 小機電掩體 | 8 × 8.45 | E |
| 雙室掩蔽部兼彈藥庫 | 隆格砲台每座砲旁邊一處，頂和地面齊平；尺寸查無，模型用 8 × 5.5 × 3.5〔判斷〕 | A、B |
| 58c 機槍托布魯克 | 2.35 × 3.7 × 2.75，開口 0.8 | C（編號 489）、F |
| 測距儀 | 基線最長 6；基座尺寸查無〔判斷〕 | E |
| 無線電室 | 獨立一棟，在觀測所上坡幾公尺外；天線用搖把升降，平常縮在裝甲套管裡 | E 第 122 頁、K |
| 電纜 | 埋深約 2 公尺，中途有接線井 | L |
| 鐵絲網 | 梅維爾砲台兩道，各深 4.6、高 1.5 | G、J |
| 入口壕溝 | 上面張偽裝網 | A |

- **隆格砲台現場有明確紀錄的**：雙室掩蔽部、托布魯克、迫擊砲托布魯克（隆格的編號 Ic124）、照明彈砲坑、建造期的木造水塔（A、B、D）。R607、R622、R645、R646、M183、V277 是借其他砲台或海軍標準圖的，不是隆格的東西。
- **遊戲裡的取捨**：主砲維持四門，和隆格一樣。照明彈砲沒做：口徑兩種說法對不起來（A 寫 K370(b)，B、I 寫 12.2 公分 K390(r)）。岸砲不鋪窄軌鐵路，沒查到隆格有。托布魯克的數量 A 說 15 座，B 列 5 座、內文又寫 10 座，遊戲照範圍縮小放 8 座。
- **查無**：隆格據點 1944 年的範圍、專用發電機房與廚房、備用砲管、砲台自己的雷達、測距儀基座尺寸、掩蔽部離砲位的實測距離。

來源：A https://fr.wikipedia.org/wiki/Batterie_de_Longues-sur-Mer 　B https://atlantikwall.co.uk/location/wn48-longues-sur-mer-mkb 　C https://www.regelbau.dk/regelbau_visbunker.asp?id= （後面接編號）　D https://atlantikwall.co.uk/location/stp84-maisy-batterie-brasilia 　E https://archive.org/download/regelbauten-der-kriegsmarine/regelbauten-der-kriegsmarine_text.pdf 　F https://www.ibiblio.org/hyperwar/Germany/HB/HB-5.html 　G https://atlantikwall.co.uk/location/wn01-merville-batterie 　H https://atlantikwall.co.uk/location/vill13-mont-canisy 　I https://en.wikipedia.org/wiki/Longues-sur-Mer_battery 　J https://en.wikipedia.org/wiki/Battle_of_Merville_Gun_Battery 　K https://de.wikipedia.org/wiki/Widerstandsnest_62 　L https://warfarehistorynetwork.com/article/a-german-soldier-who-defended-omaha-beach-on-d-day/ 　M https://atlantikwall.co.uk/location/wn62-colleville-sur-mer-les-moulins-omaha-beach 　N https://warhistory.org/2015/09/01/features-of-an-atlantic-wall-bunker/

## 百科「友軍」的規格
2026-12-31 查，寫在 `abendrot-godot/assets/data/book.json` 的 `facts`。武裝照模型那一天的樣子（各船的年份寫在模型腳本檔頭）。

| 單位 | 數字 | 出處 |
|---|---|---|
| 俾斯麥號 | 全長 250.5、寬 36.0 公尺；標準 43,978 公噸；30.12 節；38 公分 8、15 公分 12、10.5 公分 16 | https://kbismarck.com/genedata.html |
| 羅德尼號 | 216.5 × 32.3 公尺；標準 33,730 長噸＝34,270 公噸；23 節；16 吋 9、6 吋 12 | https://en.wikipedia.org/wiki/HMS_Rodney_(29) 、https://www.maritimequest.com/warship_directory/great_britain/pages/battleships/hms_rodney_1925_data.htm |
| 內華達號 | 177.7 × 32.9 公尺（含防雷突出部）；20.5 節；14 吋 10、5 吋 L/38 16 | https://ibiblio.org/hyperwar/USN/ships/dafs/BB/bb36.html ，尺寸見 `tools/blender/ships_nevada.py` 檔頭 |
| 貝爾法斯特號 | 187.0 公尺；寬原本 19.3，1942 年加突出部後約 21；32 節；6 吋 12、4 吋 12 | https://en.wikipedia.org/wiki/HMS_Belfast |
| 貝菲爾德號 | 150 × 21.2 公尺；18.4 節；載 1,226 人；5 吋 2。40 公厘的座數各處寫的不一樣，照模型寫兩座 | https://ibiblio.org/hyperwar/USN/ships/dafs/APA/apa33.html 、https://history.navy.mil/research/histories/ship-histories/danfs/b/bayfield-i.html |
| LST(2) 型 | 99.9 × 15.2 公尺；12 節；部隊約 140 人（各處寫 140～163） | https://en.wikipedia.org/wiki/LST_Mk.2 、https://navsource.org/archives/10/16/160002.htm |
| 雪曼 M4A1 | 30.3 公噸；長 5.84、高 2.74 公尺；公路最快 39、持續 34 公里；5 人 | https://afvdatabase.com/usa/m4sherman.html |
| 邱吉爾 Mk VII | 89,600 磅＝40.6 公噸；7.44 × 3.45 × 2.74 公尺；20 公里；5 人；裝甲 25～152 公釐 | https://www.historyofwar.org/articles/weapons_churchill_VII.html |
| 噴火 Mk IX | 翼展 11.23、長 9.47 公尺；25,000 呎高度 657 公里；最大起飛 4,309 公斤 | https://airpages.ru/eng/uk/spitf9.shtml |

座機草模（`me_b1.py`～`me_b3.py`）是虛構的機器，只借用下面這些實物的做法和數字：

| 借用的實物 | 用到什麼 | 出處 |
|---|---|---|
| M26 潘興 | 41.9 公噸、接地壓力 12.5 psi（約 86 kPa）：和座機同重量級，拿來當腳掌大小的標準；鑄鋼砲塔 | https://afvdatabase.com/usa/m26pershing.html |
| M10 驅逐戰車 | 前上裝甲傾 55 度、側面 38 度；砲塔後面的鴨嘴形配重 | https://en.wikipedia.org/wiki/M10_tank_destroyer |
| M18 驅逐戰車 | 約 17 公噸、扭力桿、公路時速 89 公里 | https://en.wikipedia.org/wiki/M18_Hellcat |
| 蒸汽挖土機 | 迴轉平台、機房、桁架與鋼索滑輪 | https://en.wikipedia.org/wiki/Steam_shovel |
| 裝甲推土機 | D7 加裝甲駕駛室（英國第 79 裝甲師） | https://en.wikipedia.org/wiki/Armored_bulldozer |
| 地面承載力 | 中等密實的砂約 100～300 kPa（只看到 BS 8004 的轉述） | https://environment.uwe.ac.uk/geocal/foundations/founbear.htm |

當時液壓系統的壓力（約 1,000 psi，戰後才普及 3,000 psi）只查到搜尋摘要，要正式引用前先另找來源。

登陸艇、氣球、支援機的數字是模型的尺寸，原型的出處寫在 `boats.py`、`balloon.py`、`mustang.py`、`marauder.py`、`skytrain.py` 檔頭。

## 座機配件（細部改裝與各國野戰套件）
2027-01-01 查。模型在 `abendrot-game/eisen_kits.py`，座機是虛構的，只借用下面這些實物的做法與輪廓，尺寸照座機縮放，不是實物尺寸。

| 遊戲裡的配件 | 借用的實物做法 | 出處 |
|---|---|---|
| 側裙鐵絲網 | 四號戰車 J 型後期的鐵絲網側裙（俗稱托馬側裙），比鋼板輕，用來擋反戰車槍。裝了多少輛各處說法不一 | https://panzerworld.com/add-on-armor 、https://axisafvs.blogspot.com/2015/03/thoma-schilde.html （只看到搜尋摘要） |
| 濕式彈架 | 雪曼後期把彈藥移到底板，每個彈架外面包水套 | https://en.wikipedia.org/wiki/M4_Sherman |
| 煙霧彈發射器 | 虎式 1942 年 8 月起砲塔兩側各三具煙霧彈筒 | https://en.wikipedia.org/wiki/Tiger_I |
| 立體測距儀 | 長筒兩端各一個朝前的鏡頭、中間目鏡。這是合像式測距儀的做法，立體式外形相近 | https://en.wikipedia.org/wiki/Coincidence_rangefinder |
| 紅外線探照燈 | 黑豹的 FG 1250：車長塔上的紅外線燈，約 20 公分、200 瓦。遊戲裡做得比較大，才看得出來 | https://en.wikipedia.org/wiki/FG_1250 、https://www.panther1944.de/index.php/en/sdkfz-171-pzkpfwg-panther/technology/infrarotausstattung （只看到搜尋摘要） |
| 德系校準鏡座 | 蔡司、萊茲的剪形鏡，兩支鏡筒可以張開 | 只查到商家的收藏品說明（https://www.ima-usa.com/ ，Scherenfernrohr S.F.14.Z），沒有更好的來源 |
| 瑞系行進瞄具、瑞系套件的供彈導槽 | 博福斯 40 公釐的同心環瞄具（綽號鬆餅）；四發一夾從上方供彈 | https://en.wikipedia.org/wiki/Bofors_40_mm_L/60_gun |
| 英系工兵步行架 | 貝雷橋的桁架板 | https://en.wikipedia.org/wiki/Bailey_bridge |
| 英系套件：掃雷鏈枷 | 兩根支臂前端一根橫的轉鼓，鏈條末端是拳頭大的鋼球 | https://en.wikipedia.org/wiki/Mine_flail |
| 英系套件：柴捆 | 邱吉爾 AVRE 攜帶、填壕溝用的柴捆 | https://en.wikipedia.org/wiki/Fascine |
| 捷系強化懸吊、捷系套件 | LT vz.38：四個大路輪，兩輪一組裝在鋼板彈簧上；鉚接裝甲 | https://en.wikipedia.org/wiki/Panzer_38(t) 、https://tank-afv.com/ww2/czech/CKD-Skoda_LT-Vz-38.php （只看到搜尋摘要） |
| 蘇系套件：圓油桶、脫困木 | T-34 系列 1943 年起改用車外圓筒油桶；木樑綁在履帶下脫困 | https://www.tankarchives.com/2022/07/captured-containers.html ；脫困木只有論壇的說法（都只看到搜尋摘要） |
| 美系套件：沙包、汽油罐 | 雪曼乘員自己加沙包、備用履帶（對裝藥彈效果有限）；美軍汽油罐沿用德國的形狀與三個提把 | https://en.wikipedia.org/wiki/M4_Sherman 、https://en.wikipedia.org/wiki/Jerrycan |
| 法系護板、法系套件 | 索瑪 S35 的車體是幾大塊鑄件用螺栓接起來，砲塔整個鑄造（車體幾塊各處寫三或四塊） | https://en.wikipedia.org/wiki/SOMUA_S35 、https://www.historyofwar.org/articles/weapons_somua_S35.html （只看到搜尋摘要） |
| 義系套件：備胎 | AB 41 裝甲車掛在車側、可以自由轉動的備胎 | https://en.wikipedia.org/wiki/Autoblindo_Fiat-Ansaldo （只看到搜尋摘要） |
| 日系套件：草束與偽裝網 | 1942 年美軍通報：日軍人員與裝備用偽裝網，再加上叢林枝葉；呂宋的九七式戰車埋在枝葉底下。戰車掛網沒有直接證據 | https://lonesentry.com/manuals/japanese-warfare/camouflage.html 、https://lonesentry.com/articles/jp_type97_tank/index.html （只看到搜尋摘要） |

沒有查證、照一般做法畫的：制退器與消焰器的形狀、推彈器、美系供彈圓盤、高壓泵、自封管路、隔音罩、日系的圓鼓殼與蛇腹、義系的飛輪、無線電天線、工具架、德系備用履帶與工具箱。

## 前進基地（選單背景）
2027-01-01 查。模型在 `abendrot-godot/tools/blender/hq*.py`，地勤在 `tools/blender/people/hq_*.py`。

| 東西 | 查到的 | 出處 |
|---|---|---|
| PSP 跑道板 | 一片 10 呎 × 15 吋（3.05 × 0.38 公尺）、66 磅；一邊鉤一邊槽，錯縫鋪 | https://en.wikipedia.org/wiki/Marston_Mat |
| 諾曼第前進機場的鋪面 | 方格鋼絲網（SMT）、PSP、塗柏油麻布 | https://www.dday-overlord.com/?p=167799 |
| Blister 機棚 | 弧形、鋼桁架肋加波浪鋼板，Miskins 1939 年專利 | https://en.wikipedia.org/wiki/Blister_hangar 、https://www.abct.org.uk/airfield-buildings/hangar-types/ |
| GMC CCKW-353 | 256 × 90 × 117 吋、軸距 164 吋、輪胎 7.50-20 | https://en.wikipedia.org/wiki/GMC_CCKW |
| M1A1 重型救援車 | 23 呎 5 吋 × 8 呎 3 吋 × 9 呎 9 吋；單臂吊車轉 180 度、兩側外伸腳、兩瓶氧一瓶乙炔 | https://en.wikipedia.org/wiki/Kenworth_10-ton_6x6_heavy_wrecking_truck 、https://www.militarytrader.com/military-vehicles/m1-m1a1-wreckers |
| B-1 整備架 | 可升降 3～10 呎、承重 500 磅 | https://aviationmiscmanuals.tpub.com/TM-1-1500-204-23-9/css/TM-1-1500-204-23-9_177.htm |
| 金字塔帳篷 M-1934 | 16 呎見方、11 呎高 | https://a-i-m.forumotion.co.uk/t1327-ref-tent-fire-resistant-pyramidal-m-1934-olive-drab-stock-no-24-t-320 |
| 偽裝網 | 撐離車身、邊緣拉開釘在地上 | https://lonesentry.com/camouflage_manual/useofnets.html |

**前進基地的地勤**：人字斜紋布（HBT）工作服 1941 年起取代丹寧布，有上衣、褲子、連身服和帽子；保修兵穿的連身服 1943 年改版，同年秋天起布色改成較深的橄欖綠（https://blog.atthefront.com/wwii-army-hbt-uniforms/ 、https://si.edu/object/herringbone-twill-model-1943%3Anmah_1108110 ，只讀到搜尋摘要，月份各家寫的不一樣）。M1 步槍全長 43.6 吋（https://www.nps.gov/Museum/exhibits/eise/Military/WWII_normandy_VEday/EISE15833_MIrifle4.html ，同樣是摘要）。

**查無或取捨**：Blister 各型的確切跨距與高度查不到原始圖，遊戲照大型的量級取跨距 19.8、進深 13.7 公尺，為了放得下座機再墊高 1.5 公尺的矮牆。A-3 型 600 加侖加油拖車只查到型號與年份，發電機拖車、彈藥堆查不到圖，照車輪和人的比例做。整備架的來源是戰後的手冊。

## 程式讀不到的網站
2026-12-29～30 用程式開會被擋或頁面已經不在，不要重複嘗試，請換來源或請主人用手機看：hmdb.org、tracesofwar.com（403）；bunkermuseumhanstholm.dk 的三個彈藥庫頁面、history.navy.mil 的幾篇（404）；navweaps.com 的部分頁面、cdvandt.org、panzerworld.com（只給驗證畫面）；tapatalk.com（只看得到搜尋摘要）。

彈藥掩體檔頭引用的 tracesofwar.com 與 bunkermuseumhanstholm.dk，直接開都讀不到全文，數字要再用時先另找來源核對。
