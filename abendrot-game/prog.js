// 天賦、細部改裝、各國野戰套件（v0.77.0）
// 圖示只給語意鍵；正式圖之後換一套即可，現在用幾何徽章墊著。

export const RANK_CAP=[6,9,12,15,18,21,24,27,30,32];
export const TREE_V=2;
export const SK_MAP={
 f_he:'fB',f_apds:'fA',f3:'f4',fx:'fX',
 s_fast:'sA',s_heavy:'sB',sx:'sX',
 a_add:'aA',ax:'aX',
 m_lite:'aB',m_hyd:'mA',m_servo:'mB',m1:'m1',mx:'mX',
 e1:'f3',e2:'m3',e3:'m4',e4:'f5',e5:'f6',ex:'mY'
};
export const SK=[
 {k:'f',n:'火力管制',d:'主砲、彈種與彈道計算',nodes:[
  {id:'f1',n:'精密裝填',ab:'裝填',c:1,tier:0,r:[],d:'主砲裝填時間 -8%。',icon:'tal-f1'},
  {id:'f2',n:'砲管強化',ab:'砲管',c:1,tier:1,r:['f1'],d:'主砲傷害 +8%、穿深 +10。',icon:'tal-f2'},
  {id:'f3',n:'彈道修正',ab:'測距',c:1,tier:1,r:['f1'],d:'雷射測距：主砲散布 -20%。',icon:'tal-f3'},
  {id:'f4',n:'擴充彈艙',ab:'彈艙',c:2,tier:2,r:['f1'],d:'每門主砲多帶 6 發：75 短砲管 60→66，88 長砲管 20→24。',icon:'tal-f4'},
  {id:'fA',n:'脫殼穿甲彈教範',ab:'脫殼',c:2,tier:3,r:['f2'],ex:'fB',d:'解鎖脫殼穿甲彈（穿深 185）。與「高爆彈教範」二選一。',icon:'tal-fA'},
  {id:'fB',n:'高爆彈教範',ab:'高爆',c:2,tier:3,r:['f2'],ex:'fA',d:'解鎖高爆彈，高爆破片範圍 +30%。與「脫殼穿甲彈教範」二選一。',icon:'tal-fB'},
  {id:'f5',n:'火控計算機',ab:'火控',c:2,tier:3,r:['f3'],d:'鎖定時依目前彈種的實際彈速計算前置量。',icon:'tal-f5'},
  {id:'f6',n:'弱點分析',ab:'弱點',c:2,tier:4,r:['f5'],d:'打鎖定的部位時傷害 +10%。',icon:'tal-f6'},
  {id:'fX',n:'彈藥架獵手',ab:'核心',c:3,tier:5,r:['fA','f6'],core:1,d:'核心。主砲打穿敵方車體時 15% 直接引爆彈藥架；本系每多 2 點再 +3%，最高 24%。',icon:'tal-fX'},
  {id:'fY',n:'彈幕支援',ab:'核心',c:3,tier:5,r:['fB'],core:1,d:'核心。背部曲射砲與火箭的破片半徑 +25%，裝填 -15%。',icon:'tal-fY'}]},
 {k:'s',n:'副武裝與壓制',d:'機砲、火箭、背部飛彈與曲射砲',nodes:[
  {id:'s1',n:'供彈擴充',ab:'供彈',c:1,tier:0,r:[],d:'機砲彈 1500→2000 發。',icon:'tal-s1'},
  {id:'sA',n:'高射速機砲',ab:'高速',c:2,tier:1,r:['s1'],ex:'sB',d:'解鎖高射速機砲（每秒約 22 發）。與「重機砲」二選一。',icon:'tal-sA'},
  {id:'sB',n:'重機砲',ab:'重砲',c:2,tier:1,r:['s1'],ex:'sA',d:'解鎖重機砲（穿深 62，每秒約 8 發）。與「高射速機砲」二選一。',icon:'tal-sB'},
  {id:'s2',n:'火箭快速裝填',ab:'火箭',c:2,tier:2,r:['s1'],d:'火箭莢艙裝填 6→4.5 秒。',icon:'tal-s2'},
  {id:'s3',n:'背部彈艙擴充',ab:'背艙',c:2,tier:2,r:['s1'],d:'背部飛彈 12→18 發，曲射砲 10→14 發。',icon:'tal-s3'},
  {id:'s4',n:'曳光指示',ab:'曳光',c:2,tier:3,r:['s2','s3'],any:1,d:'被你機砲打中的敵人，隊友對它的傷害 +6%。單人也會顯示標記。',icon:'tal-s4'},
  {id:'sX',n:'壓制射擊',ab:'核心',c:3,tier:4,r:['sA'],core:1,d:'核心。被你機砲打中的敵人，3 秒內射擊散布變成 2.5 倍。',icon:'tal-sX'},
  {id:'sY',n:'穿甲彈鏈',ab:'核心',c:3,tier:4,r:['sB'],core:1,d:'核心。機砲每第 4 發換成穿甲彈，穿深 +20。',icon:'tal-sY'}]},
 {k:'a',n:'裝甲與損管',d:'裝甲、反應裝甲、維修與補給',nodes:[
  {id:'a1',n:'焊接補強',ab:'補強',c:1,tier:0,r:[],d:'車體耐久 +10%。',icon:'tal-a1'},
  {id:'aA',n:'重裝甲',ab:'重甲',c:2,tier:1,r:['a1'],ex:'aB',d:'解鎖重裝甲（整備的「車體裝甲」）。與「輕量化裝甲」二選一。',icon:'tal-aA'},
  {id:'aB',n:'輕量化裝甲',ab:'輕甲',c:2,tier:1,r:['a1'],ex:'aA',d:'解鎖輕量化裝甲。與「重裝甲」二選一。',icon:'tal-aB'},
  {id:'a2',n:'間隙裝甲',ab:'間隙',c:2,tier:2,r:['a1'],d:'車體與裝甲板厚度 +8。',icon:'tal-a2'},
  {id:'a3',n:'戰場損管',ab:'損管',c:2,tier:2,r:['a1'],d:'5 秒沒被打中時，車體每秒修復 2 點，最多修到 60%。',icon:'tal-a3'},
  {id:'a4',n:'防爆艙',ab:'防爆',c:1,tier:3,r:['a2'],d:'背部火箭莢艙被打掉時不會殉爆。',icon:'tal-a4'},
  {id:'a5',n:'野戰補給',ab:'補給',c:2,tier:3,r:['a3'],d:'殘骸回收每次多補 1 發主砲彈；維修背包每組回復 30%→38%。',icon:'tal-a5'},
  {id:'aX',n:'反應裝甲',ab:'核心',c:3,tier:4,r:['aA'],core:1,d:'核心。車體與裝甲板掛 3 塊爆炸反應裝甲，各抵銷一發擊穿的大口徑砲彈（傷害只剩 2 成）。',icon:'tal-aX'},
  {id:'aY',n:'損管長',ab:'核心',c:3,tier:4,r:['a5'],core:1,d:'核心。維修背包使用次數 3→4 組，維修時間 4→3 秒；連線時靠近 10 公尺內的隊友，隊友也能回復 15%。',icon:'tal-aY'}]},
 {k:'m',n:'機動偵察與協同',d:'腿部、隱蔽、觀測與連線協同',nodes:[
  {id:'m1',n:'越野行走',ab:'越野',c:1,tier:0,r:[],d:'加寬腳掌：泥沼的減速減半。',icon:'tal-m1'},
  {id:'mA',n:'強化液壓腿',ab:'液壓',c:2,tier:1,r:['m1'],ex:'mB',d:'解鎖重型液壓腿（承載 54 噸）。與「輕型高速腿」二選一。',icon:'tal-mA'},
  {id:'mB',n:'輕型高速腿',ab:'高速',c:2,tier:1,r:['m1'],ex:'mA',d:'解鎖輕型高速腿（步伐 +12%）。與「強化液壓腿」二選一。',icon:'tal-mB'},
  {id:'m2',n:'行進間射擊',ab:'穩定',c:2,tier:2,r:['m1'],d:'主砲穩定器：移動時主砲散布 -40%。',icon:'tal-m2'},
  {id:'m3',n:'光學觀測',ab:'觀測',c:1,tier:2,r:['m1'],d:'小地圖揭露範圍 +40%。',icon:'tal-m3'},
  {id:'m4',n:'低噪音',ab:'消音',c:2,tier:3,r:['m3'],d:'敵人發現你的距離 -20%。',icon:'tal-m4'},
  {id:'m5',n:'協同標定',ab:'標定',c:2,tier:3,r:['m3'],d:'你鎖定的敵人，隊友對它的主砲散布 -10%。單人時改為自己對鎖定目標散布 -5%。',icon:'tal-m5'},
  {id:'mX',n:'急速脫離',ab:'核心',c:3,tier:4,r:['mB','m2'],core:1,d:'核心。車體剩不到 35% 時，引擎超限運轉，速度 +30%。',icon:'tal-mX'},
  {id:'mY',n:'電子反制網',ab:'核心',c:3,tier:4,r:['m5'],core:1,d:'核心。敵方火箭、飛彈與砲擊對你的落點偏移約 4 公尺；連線時 25 公尺內的隊友也享有一半偏移。',icon:'tal-mY'}]}
];
export const NODE={};for(const b of SK)for(const q of b.nodes){q.b=b.k;NODE[q.id]=q}

export const SUB={
 muz:{n:'砲口裝置',none:'none',rank:{brake:1,flash:0},cost:{brake:12,flash:8},w:{none:0,brake:.3,flash:.2},
  o:[{id:'none',n:'不裝',d:'不加重量。'},{id:'brake',n:'雙室砲口制退器',d:'重 0.3 噸。主砲後座造成的散布累積 -25%；砲口焰與揚塵更大，開火後被發現的距離 +10%。'},{id:'flash',n:'消焰器',d:'重 0.2 噸。開火不會增加被發現距離；主砲散布 +5%。'}]},
 breech:{n:'裝填機構',none:'none',rank:{reserve:1,ram:1,rack:3},cost:{reserve:12,ram:14,rack:18},w:{reserve:0.5,none:0,ram:.8,rack:.6},
  o:[{id:'none',n:'人工裝填',d:'不加重量。'},{id:'ram',n:'電動推彈器',d:'重 0.8 噸。主砲裝填 -10%；機構佔彈架空間，每門主砲少帶 4 發（88 長砲管少帶 2 發）。'},{id:'rack',n:'濕式彈架',d:'重 0.6 噸。被擊穿時彈藥殉爆機率降低；主砲裝填 +5%。'},
     {id:'reserve',n:'備用主砲彈架',d:'空架重 0.5 噸，另計彈藥重量。每門短砲可多配 8 發，長砲可多配 4 發。請在主砲配彈頁配置。'}]},
 skirt:{n:'防護配件',none:'none',rank:{boots:0,mesh:1,cover:0},cost:{boots:0,mesh:14,cover:10},w:{boots:0.8,none:0,mesh:.9,cover:.7},
  o:[{id:'none',n:'不裝',d:'不加重量。'},{id:'mesh',n:'側裙鐵絲網',d:'重 0.9 噸。火箭、飛彈打在側面時，提前引爆的機率提高，傷害 -30%；被機砲打幾輪就破。'},{id:'cover',n:'背部掛載護罩',d:'重 0.7 噸。背部掛載耐久 +40%。'},
     {id:'boots',n:'腿部護套',d:'重 0.8 噸。腿部耐久提高 20%。'}]},
 hyd:{n:'液壓系統',none:'none',rank:{quiet:0,hi:1,seal:0},cost:{quiet:0,hi:12,seal:10},w:{quiet:0.4,none:0,hi:.6,seal:.5},
  o:[{id:'none',n:'標準液壓',d:'不加重量。'},{id:'hi',n:'高壓液壓泵',d:'重 0.6 噸。上半身轉動速度 +12%；液壓噪音大，被發現距離 +8%。'},{id:'seal',n:'自封液壓管路',d:'重 0.5 噸。腿被打壞時的速度懲罰減半；步伐速度 -3%。'},
     {id:'quiet',n:'低噪音液壓泵',d:'重 0.4 噸。被發現距離縮短 12%，上半身轉向慢 8%。'}]},
 sup:{n:'戰場支援模組',none:'none',rank:{belt:1,tools:0,smoke:4,radio:4},cost:{belt:12,tools:8,smoke:24,radio:22},w:{belt:0.7,tools:0.5,none:0,smoke:.5,radio:.4},
  o:[{id:'none',n:'不裝',d:'不加重量。'},{id:'smoke',n:'煙霧彈發射器',d:'重 0.5 噸。每場 2 次，放出煙幕 8 秒，敵人命中散布變大；自己的視野也受影響。'},{id:'radio',n:'增程無線電',d:'重 0.4 噸。連線時協同天賦的作用距離 +50%；單人沒有效果。'},
     {id:'tools',n:'快拆工具架',d:'重 0.5 噸。維修背包和補彈背包的作業時間縮短 25%，需搭配其中一種背包。'},
     {id:'belt',n:'備用彈鏈箱',d:'空箱重 0.7 噸，另計彈藥重量。每支機砲增加 300 發備彈。'}]},
 fc:{n:'觀測與火控',none:'none',rank:{stereo:0,ir:3},cost:{stereo:8,ir:18},w:{none:0,stereo:.3,ir:.4},
  o:[{id:'none',n:'標準潛望鏡',d:'不加重量。'},{id:'stereo',n:'立體測距儀',d:'重 0.3 噸。靜止時主砲散布 -10%；移動時沒有效果。'},{id:'ir',n:'紅外線探照燈',d:'重 0.4 噸。小地圖揭露範圍 +20%；被發現距離 +10%。'}]}
};
export const nationalParts=[
 {
  "id": "field_de",
  "slot": "fc",
  "n": "德系校準鏡座",
  "w": 0.4,
  "d": "重 0.4 噸。主砲散布減少 8%，轉向慢 4%。",
  "effects": {
   "sp": 0.92,
   "turn": 0.96
  }
 },
 {
  "id": "field_su",
  "slot": "skirt",
  "n": "蘇系加強骨架",
  "w": 1.2,
  "d": "重 1.2 噸。車體耐久提高 10%，移速降低 3%。",
  "effects": {
   "hp": 1.1,
   "spd": 0.97
  }
 },
 {
  "id": "field_us",
  "slot": "breech",
  "n": "美系供彈盤",
  "w": 0.6,
  "d": "重 0.6 噸。機砲備彈提高 15%，主砲裝填時間增加 4%。",
  "effects": {
   "gat": 1.15,
   "cd": 1.04
  }
 },
 {
  "id": "field_uk",
  "slot": "hyd",
  "n": "英系工兵步行架",
  "w": 0.9,
  "d": "重 0.9 噸。跛行減速懲罰減少 30%，步伐速度降低 2%。",
  "effects": {
   "lame": 0.7,
   "spd": 0.98
  }
 },
 {
  "id": "field_fr",
  "slot": "skirt",
  "n": "法系鑄造護板",
  "w": 1.1,
  "d": "重 1.1 噸。裝甲板耐久提高 15%，轉向慢 5%。",
  "effects": {
   "plate": 1.15,
   "turn": 0.95
  }
 },
 {
  "id": "field_se",
  "slot": "fc",
  "n": "瑞系行進瞄具",
  "w": 0.4,
  "d": "重 0.4 噸。行進時主砲散布減少 14%，裝填時間增加 3%。",
  "effects": {
   "mvSp": 0.86,
   "cd": 1.03
  }
 },
 {
  "id": "field_jp",
  "slot": "hyd",
  "n": "日系靜音傳動",
  "w": 0.5,
  "d": "重 0.5 噸。被發現距離縮短 15%，腿部耐久降低 5%。",
  "effects": {
   "loud": 0.85,
   "leg": 0.95
  }
 },
 {
  "id": "field_it",
  "slot": "hyd",
  "n": "義系快速傳動",
  "w": 0.7,
  "d": "重 0.7 噸。步伐速度提高 8%，車體耐久降低 5%。",
  "effects": {
   "spd": 1.08,
   "hp": 0.95
  }
 },
 {
  "id": "field_cz",
  "slot": "hyd",
  "n": "捷系強化懸吊",
  "w": 0.8,
  "d": "重 0.8 噸。腿部耐久提高 12%，轉向慢 3%。",
  "effects": {
   "leg": 1.12,
   "turn": 0.97
  }
 }
]
for(const part of nationalParts){
 const slot=SUB[part.slot]
 slot.o.push(part);slot.w[part.id]=part.w;slot.rank[part.id]=0;slot.cost[part.id]=14
}
export function fitParts(base,loadout,grades={}){
 for(const slot of SUBK){
  const part=partsById.get(loadout[slot])
  if(!part)continue
  const entries=Object.entries(part.effects)
  for(const [stat,factor] of entries){
   const upgraded=grades[part.id]===2&&stat===entries[0][0]
   base[stat]=(base[stat]??1)*(upgraded?1+(factor-1)*1.25:factor)
  }
 }
 return base
}
const partsById=new Map(nationalParts.map(p=>[p.id,p]))
export const SUBK=Object.keys(SUB);
export const KIT_RANK=3,KIT_COST=36,MK_RANK=[0,0,4,6],MK_COST=[0,0,20,32],MK_SORT=[0,0,2,4];
export const KIT_IDS=['de','su','us','uk','fr','se','jp','it','cz'];
export const kitCost=id=>id=='cz'?44:KIT_COST;
export const KITS={
 none:{n:'不裝野戰套件',ab:'不裝',d:'保持原廠狀態。',w:[0,0,0],icon:'kit-none'},
 de:{n:'德系・精密火控套件',ab:'德系火控',icon:'kit-de',w:[.6,.5,.45],
  d:['主砲散布 -12%，鎖定切換更快；主砲裝填 +6%。','主砲散布 -14%，裝填懲罰降為 +4%，重量 0.5 噸。','主砲散布 -16%，裝填懲罰降為 +3%，重量 0.45 噸。'],
  sp:[.88,.86,.84],cd:[1.06,1.04,1.03]},
 su:{n:'蘇系・粗獷耐用套件',ab:'蘇系耐用',icon:'kit-su',w:[1.8,1.5,1.3],
  d:['車體與腿耐久 +12%，戰場損管效果加倍；速度 -5%，主砲散布 +8%。','耐久 +14%，速度懲罰 -4%，散布 +6%。','耐久 +16%，速度懲罰 -3%，散布 +4%。'],
  hp:[1.12,1.14,1.16],spd:[.95,.96,.97],sp:[1.08,1.06,1.04],rg:[2,2.2,2.4]},
 us:{n:'美系・模組化供彈套件',ab:'美系供彈',icon:'kit-us',w:[.9,.75,.65],
  d:['機砲彈 +25%，火箭與背部武器裝填 -15%；主砲穿深 -5。','機砲彈 +30%，裝填 -18%，穿深 -4。','機砲彈 +35%，裝填 -20%，穿深 -3。'],
  gat:[1.25,1.3,1.35],rel:[.85,.82,.8],pen:[-5,-4,-3]},
 uk:{n:'英系・霍巴特特化套件',ab:'英系特化',icon:'kit-uk',w:[2.2,1.9,1.6],
  d:['地雷傷害 -70%，火箭齊射打斷腿與履帶的效果 +30%；速度 -6%。套件可被打掉，打掉後只剩慢吞吞的座機。','地雷傷害 -75%，破腿 +35%，速度 -5%。','地雷傷害 -80%，破腿 +40%，速度 -4%。'],
  mine:[.3,.25,.2],rkt:[1.3,1.35,1.4],spd:[.94,.95,.96],hp:[80,100,120]},
 fr:{n:'法系・要塞鑄造套件',ab:'法系鑄造',icon:'kit-fr',w:[3.2,2.8,2.4],
  d:['正面裝甲厚度 +18，車體耐久 +10%；上半身轉動 -15%，速度 -4%。','正面厚度 +20，車體 +12%，轉動 -12%，速度 -3%。','正面厚度 +22，車體 +14%，轉動 -10%，速度 -2.5%。'],
  ar:[18,20,22],hp:[1.1,1.12,1.14],turn:[.85,.88,.9],spd:[.96,.97,.975]},
 se:{n:'瑞系・博福斯精工套件',ab:'瑞系博福斯',icon:'kit-se',w:[.8,.65,.5],
  d:['原型：博福斯 40 公釐、Strv m/42、Pvkv m/43。機砲射速與各武器裝填加快，移動與坡地散布較穩；重量 +0.8 噸，高爆破片與裝甲板略減。','射速與裝填再加快，重量 0.65 噸，破片懲罰減輕。','射速與裝填再加快，重量 0.5 噸，破片懲罰再減輕。'],
  gatCd:[.88,.85,.82],cd:[.94,.92,.9],rel:[.92,.9,.88],mvSp:[.88,.85,.82],slope:[.7,.6,.5],heR:[.92,.94,.96],plate:[.96,.97,.98]},
 jp:{n:'日系・輕量伏擊套件',ab:'日系伏擊',icon:'kit-jp',w:[-.6,-.8,-1],
  d:['原型：一式 47 公釐、三式 75 公釐、四式 15 公分榴彈砲。總重 -0.6 噸，被發現距離 -18%，轉動加快，高爆傷害與破片提高；車體與裝甲較薄。','減重 0.8 噸，隱蔽與高爆再加強，裝甲懲罰減輕。','減重 1.0 噸，隱蔽與高爆再加強，裝甲懲罰再減輕。'],
  loud:[.82,.8,.78],turn:[1.12,1.14,1.16],heD:[1.18,1.22,1.26],heR:[1.15,1.18,1.22],hp:[.88,.9,.92],plate:[.9,.92,.94]},
 it:{n:'義系・突擊砲高機動套件',ab:'義系突擊砲',icon:'kit-it',w:[.7,.55,.4],
  d:['原型：Semovente 75/18、90/53、AB41、Breda 20 公釐。速度 +10%，主砲穿深 +12、傷害 +12%；彈量 -18%，後座較大，裝甲較薄。','速度 +12%，穿深 +14，彈量懲罰減輕。','速度 +14%，穿深 +16，彈量懲罰再減輕。'],
  spd:[1.1,1.12,1.14],pen:[12,14,16],dmg:[1.12,1.14,1.16],ammo:[.82,.85,.88],rcl:[1.25,1.18,1.12],plate:[.88,.9,.92]},
 cz:{n:'捷系・斯柯達精工底盤套件',ab:'捷系斯柯達',icon:'kit-cz',w:[.5,.4,.3],
  d:['原型：LT vz.38（38(t)）、斯柯達 47 公釐。移動射擊較穩，腿部耐久提高、斷腿減速減輕，承載 +3 噸；沒有單項極端加成，採購較貴（44 技術點）。','移動更穩，承載 +3.5 噸，重量 0.4 噸。','移動更穩，承載 +4 噸，重量 0.3 噸。'],
  mvSp:[.9,.88,.86],leg:[1.12,1.14,1.16],lame:[.7,.65,.6],cap:[3,3.5,4]}
};

export const ico=k=>'<i class="ico" data-icon="'+k+'" aria-hidden="true"></i>';
export const mkI=m=>Math.max(1,Math.min(3,m|0))-1;
export function kitOf(id,mk,alive=true){
 const K=KITS[id]||KITS.none,i=mkI(mk),o={id,mk:mk||1,w:K.w[i]||0,alive:!!alive&&id!='none'};
 if(id=='none'||!alive&&id!='uk')return o;
 if(id=='de'){o.sp=K.sp[i];o.cd=K.cd[i];o.lock=1}
 if(id=='su'){o.hp=K.hp[i];o.spd=K.spd[i];o.sp=K.sp[i];o.rg=K.rg[i]}
 if(id=='us'){o.gat=K.gat[i];o.rel=K.rel[i];o.pen=K.pen[i]}
 if(id=='uk'){o.spd=K.spd[i];o.kitHp=K.hp[i];if(alive){o.mine=K.mine[i];o.rkt=K.rkt[i]}else o.dead=1}
 if(id=='fr'){o.ar=K.ar[i];o.hp=K.hp[i];o.turn=K.turn[i];o.spd=K.spd[i]}
 if(id=='se'){o.gatCd=K.gatCd[i];o.cd=K.cd[i];o.rel=K.rel[i];o.mvSp=K.mvSp[i];o.slope=K.slope[i];o.heR=K.heR[i];o.plate=K.plate[i]}
 if(id=='jp'){o.loud=K.loud[i];o.turn=K.turn[i];o.heD=K.heD[i];o.heR=K.heR[i];o.hp=K.hp[i];o.plate=K.plate[i]}
 if(id=='it'){o.spd=K.spd[i];o.pen=K.pen[i];o.dmg=K.dmg[i];o.ammo=K.ammo[i];o.rcl=K.rcl[i];o.plate=K.plate[i]}
 if(id=='cz'){o.mvSp=K.mvSp[i];o.leg=K.leg[i];o.lame=K.lame[i];o.cap=K.cap[i]}
 return o;
}
export function reqOk(q,own){return q.any?q.r.some(r=>own.has(r)):q.r.every(r=>own.has(r))}
export function prune(ids){let cur=[...ids],ch=true;while(ch){ch=false;const own=new Set(cur),nx=cur.filter(id=>NODE[id]&&reqOk(NODE[id],own));if(nx.length!=cur.length){cur=nx;ch=true}}return cur}
export function spentOf(ids){return ids.reduce((a,id)=>a+(NODE[id]?NODE[id].c:0),0)}
export function migrateTree(raw,cap){
 let ids=[];try{ids=JSON.parse(raw||'[]')}catch(e){ids=[]}
 if(!Array.isArray(ids))ids=[];
 const mapped=[],seen=new Set();
 for(const k of ids){const id=NODE[k]?k:SK_MAP[k];if(id&&NODE[id]&&!seen.has(id)){seen.add(id);mapped.push(id)}}
 const dropEx=ex=>{if(seen.has(ex[0])&&seen.has(ex[1])){const lose=ex[1];seen.delete(lose);const i=mapped.indexOf(lose);if(i>=0)mapped.splice(i,1)}};
 dropEx(['fA','fB']);dropEx(['sA','sB']);dropEx(['aA','aB']);dropEx(['mA','mB']);
 let cur=prune(mapped);
 while(spentOf(cur)>cap&&cur.length){
  const own=new Set(cur);
  const leaf=cur.filter(id=>!cur.some(o=>NODE[o].r.includes(id)));
  const pick=(leaf.length?leaf:cur).sort((a,b)=>NODE[b].tier-NODE[a].tier||NODE[b].c-NODE[a].c)[0];
  cur=prune(cur.filter(id=>id!=pick));
 }
 return cur;
}
export function branchPts(ids,b){return spentOf(ids.filter(id=>NODE[id]&&NODE[id].b==b))}
export function rackChance(ids){if(!ids.includes('fX'))return 0;return Math.min(.24,.15+.03*Math.floor(branchPts(ids,'f')/2))}
