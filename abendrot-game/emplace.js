// 接管火砲與工事（主人 2026-12-18 確認模型可以放進遊戲）：直接用模型檢視頁 vmodels.js 的同一套 Blender 零件組裝成敵方單位。
// 每個零件對應一個遊戲部位：hull＝結構本體（主部位，打掉＝整座毀）、gun＝武器（全部打掉就停火）、tur＝方向機構（打掉就不能轉）、
// brain＝控制櫃（打掉整座停擺）、eye＝觀測鏡／測距儀（打掉散布 ×3）、pow＝發電機（打掉後只剩蓄壓器裡幾發）、feed＝供彈（打掉裝填 ×2.5）、door＝擋在關鍵機構前面的裝甲（打掉才打得到後面）、deco＝會擋子彈的附屬物。
// 數值照 docs/DESIGN.md「等級一德軍火砲與工事：遊戲數值」。裝填時間 cd 依口徑（主人 2026-12-18：照口徑調、不必照現實那麼慢，迫擊砲可以頻繁）：
// （v0.69.2 起先用舊間隔，實際值由 game.js 的 ARTY_CD 蓋過）5 公分迫擊砲 5 秒、8 公分迫擊砲 7 秒、7.5 公分 6 秒、8.8 公分 7 秒、15 公分海岸砲 24 秒；嶺後 leFH 18 約 30～38 秒一輪、sFH 18 隔一輪（game.js thStepU）
import * as T from 'three';
import {mat,nextObj} from '../renderer/gfx.js';
import {blGeo,PAL} from './models.js';
import {MODELS} from './vmodels.js';
const PI=Math.PI;
// 單位規格：n 名稱、cat 戰術圖分類、mode 射擊方式、see 發現距離、far 運算距離、arc 射界半角（null＝360°）、tr 轉速
// gun：rng 射程、cd 間隔、pen 穿甲、dmg 傷害、spd 彈速、sp 散布；he：[半徑, 傷害]；mort／rock：min 最小射程
// dig 坑口、floor 砲廓室內地板和外面地面同高的那幾塊（草地照輪廓剪掉，不然會和地板搶著顯示）：[x,z,半徑] 或 [x,z,寬,長,轉角]；見 Godot 版 scripts/world/pits.gd
// P：[零件鍵, 部位名, 耐久, 裝甲, 角色]；H：併進結構本體的零件；tg／ag：會轉的方向／高低群組是哪個零件的父群組
export const EMP={
 c677:{floor:[[1.9,-3.9,1.5,1.05],[2.4,-7.5,1.3,1.7]],wing:1,n:'PaK 43/41 側射砲廓',cat:'側射砲廓',mode:'gun',see:120,far:185,arc:.49,tr:.45,rng:180,cd:7,pen:185,dmg:129,spd:82,sp:.006,big:1,
  H:['shell','roof','earth','exh'],har:300,hhp:4000,P:[['car','砲架與推彈器',240,40,'tur'],['gun','砲身',150,40,'gun'],['ctl','控制櫃',90,20,'brain'],['peri','觀測鏡',40,10,'eye'],['gen','柴油發電機',140,15,'pow'],['mag','彈藥輸送槽',100,15,'feed']],tg:'car',ag:'gun'},
 h669:{floor:[[1.6,-4.55,1.4,2]],wing:1,n:'H669 野砲砲廓',cat:'野砲砲廓',mode:'gun',see:90,far:105,arc:.52,tr:.4,rng:85,cd:6,pen:50,dmg:100,spd:60,sp:.012,he:[7.8,40],
  H:['shell','roof','earth','floor'],har:300,hhp:4000,P:[['car','尾輪台車與砲架',220,30,'tur'],['gun','砲身與開閂臂',140,35,'gun'],['drum','六發彈鼓',70,15,'feed'],['mag','彈架與吊車',80,15,'deco'],['ctl','控制櫃',90,20,'brain'],['peri','觀測鏡',40,10,'eye'],['annex','發電機附屋',160,25,'deco'],['aroof','附屋屋頂',80,25,'deco'],['gen','柴油發電機',120,15,'pow'],['exh','排氣管',40,10,'deco']],tg:'car',ag:'gun'},
 r667:{floor:[[1.1,-3.55,1,3.4]],n:'R667 小砲廓',cat:'小砲廓',mode:'gun',see:70,far:105,arc:.52,tr:.5,rng:65,cd:3.2,pen:47,dmg:57,spd:58,sp:.015,
  H:['shell','roof','earth'],har:300,hhp:4000,P:[['car','砲架',180,30,'tur'],['gun','5 公分砲',110,30,'gun'],['mag','鏈式彈庫',80,15,'feed'],['ctl','控制櫃',80,20,'brain'],['rf','圓頂感測罩',40,10,'eye'],['gen','發電機箱',100,10,'pow']],tg:'car',ag:'gun'},
 tbmg:{dig:[[0,-.65,3.1,3.8],[0,-4.11,1.2,3.04]],lift:1.1,n:'托布魯克坑（雙聯 MG 42）',cat:'機槍',mode:'mg',see:55,far:105,arc:null,tr:1.4,rng:50,mt:.05,brl:2,pen:15,dmg:2.4,sp:.035,
  H:['pit','top','earth','mgf'],har:250,hhp:3000,P:[['mg','雙聯 MG 42',70,15,'gun'],['pow','電纜與蓄電池',60,8,'pow']],tg:'mg',ag:null},
 tbmo:{dig:[[0,-.65,3.1,3.8],[0,-4.11,1.2,3.04]],n:'托布魯克坑（5 公分迫擊砲）',cat:'迫擊砲',mode:'mort',see:70,far:105,arc:null,tr:.8,rng:70,min:20,cd:5,he:[4.4,30],sc:6,
  H:['pit','top','earth','mof'],har:250,hhp:3000,P:[['mo','迫擊砲與彈鼓',70,15,'gun'],['moarm','投彈臂',40,8,'gun'],['pow','電纜與蓄電池',60,8,'pow']],tg:'mo',ag:null},
 tbr35:{dig:[[0,-.65,3.1,3.8],[0,-4.11,1.2,3.04]],lift:.5,n:'托布魯克坑（R35 砲塔）',cat:'戰車砲塔',mode:'gun',see:60,far:105,arc:null,tr:.9,rng:55,cd:3.5,pen:35,dmg:45,spd:50,sp:.02,
  H:['pit','top','earth','r35f'],har:250,hhp:3000,P:[['r35','R35 砲塔',200,40,'tur'],['r35g','3.7 公分短砲',70,20,'gun'],['pow','電纜與蓄電池',60,8,'pow']],tg:'r35',ag:'r35g'},
 fmg:{n:'野戰機槍陣地',cat:'機槍',mode:'mg',see:45,far:105,arc:1.05,tr:1.3,rng:40,mt:.05,pen:15,dmg:2.4,sp:.04,
  H:['tri'],har:15,hhp:90,P:[['head','伺服槍架與雙聯 MG 42',60,12,'gun'],['gen','小發電機拖車',60,8,'pow'],['wall','沙包胸牆',140,10,'deco']],tg:'head',ag:null,res:0},
 gw34:{dig:[[0,0,1.82],[0,-2.5,.98,2.08]],n:'8 公分迫擊砲坑',cat:'迫擊砲',mode:'mort',see:60,far:330,arc:null,tr:.6,rng:320,min:55,cd:7,he:[7.1,48],sc:10,
  H:['pit'],har:200,hhp:2500,P:[['tt','轉盤與迫擊砲',100,15,'gun'],['arm','投彈臂',40,8,'gun'],['feed','輸送槽',60,10,'feed'],['base','控制箱',70,15,'brain'],['gen','發電機龕',60,10,'pow']],tg:'tt',ag:null},
 ost:{dig:[[0,-.2,5.7,4.7],[1.1,-4.05,1.32,3.05]],n:'前沿觀測所',cat:'觀測所',mode:'obs',see:150,far:160,arc:null,tr:.5,
  H:['shell','roof','earth'],har:180,hhp:2500,P:[['sch','電動剪式觀測鏡',50,10,'key'],['comp','射擊計算機',90,20,'key'],['rf','圓頂感測罩與天線',40,10,'deco'],['gen','發電機',60,8,'deco']],tg:'sch',ag:null},
 m272:{floor:[[0,0,4.1],[0,-4.5,8.1,2.7],[-3,-5.3,2.7,2.3],[3,-5.3,2.7,2.3],[0,-6.4,1.7,1.5],[-5.8,2.1,.7,1.2],[5.8,2.1,.7,1.2]],n:'M272 海岸砲廓（15 公分）',cat:'海岸砲',mode:'coast',see:0,far:2000,arc:1.05,tr:.25,rng:900,min:45,cd:24,he:[13,87],sc:10,
  H:['shell','roof','earth','ring'],har:300,hhp:5000,P:[['car','艦砲台座',300,60,'tur'],['gun','15 公分砲身',180,50,'gun'],['trol','環形天車',80,15,'feed']],tg:'car',ag:'gun'},
 fcp:{floor:[[-1,-1.9,6,5.4]],n:'砲台射擊指揮所',cat:'射擊指揮所',mode:'obs',see:0,far:120,arc:null,tr:0,
  H:['shell','roof','cool','rack','range','yard','box'],har:300,hhp:5000,P:[['comp','射擊計算機',420,70,'key'],['shut','電動裝甲百葉',380,90,'door'],['rf','圓頂感測罩',40,10,'deco'],['gen','柴油發電機',140,15,'deco'],['wtank','冷卻水箱',90,8,'deco']],tg:'comp',ag:null},
 pak43:{n:'PaK 43 十字砲架',cat:'反戰車砲',mode:'gun',see:110,far:185,arc:null,tr:.5,rng:180,cd:7,pen:185,dmg:129,spd:82,sp:.006,big:1,
  H:['pos'],har:60,hhp:500,P:[['car','十字砲架與彈藥拖車',260,30,'tur'],['gun','8.8 公分砲身',150,35,'gun']],tg:'car',ag:'gun'},
 pak40:{shift:5,n:'PaK 40',cat:'反戰車砲',mode:'gun',see:90,far:105,arc:.57,tr:.6,rng:100,cd:3.4,pen:96,dmg:104,spd:70,sp:.01,big:1,
  H:['pos'],har:10,hhp:300,P:[['car','砲架與輪轂馬達',200,25,'tur'],['gun','7.5 公分砲身',120,30,'gun']],tg:'car',ag:'gun'},
 nw41:{dig:[[0,0,3.07],[4.6,-2.6,2.7,2.1],[3,-2.6,1.1,3.1,1.2]],n:'Nebelwerfer 41 六管火箭砲',cat:'火箭砲',mode:'rock',see:0,far:930,arc:null,tr:.3,rng:920,min:90,salvo:6,brl:[0,3,1,4,2,5].map(i=>[Math.cos(i*Math.PI/3+Math.PI/6)*.1,Math.sin(i*Math.PI/3+Math.PI/6)*.1+.125]),st:1.7,cd:72,he:[12.2,81],sc:16,
  H:['pos'],har:30,hhp:400,P:[['l','轉盤與砲架',160,20,'tur'],['tubes','六管發射管束',110,15,'gun'],['jib','懸臂吊架',60,10,'feed']],tg:'l',ag:'tubes'},
 fv38:{n:'Flakvierling 38',cat:'防空砲',mode:'mg',see:70,far:125,arc:null,tr:1.5,rng:65,mt:.075,pen:20,dmg:3,sp:.03,brl:4,
  H:['pos'],har:20,hhp:300,P:[['car','四聯砲與換匣器',160,15,'gun']],tg:'car',ag:null},
 opel:{drive:1,n:'3.7 公分 FlaK 36（Opel 卡車）',cat:'防空砲',mode:'auto',see:110,far:115,arc:null,tr:1,rng:110,clip:8,mt:.36,cd:2.5,dn:.1,pen:35,dmg:14,spd:65,sp:.02,
  H:['truck','jack'],har:15,hhp:420,P:[['car','砲座與供彈盤',120,15,'tur'],['gun','3.7 公分砲身',70,15,'gun'],['amm','彈夾庫與輸送鏈',80,10,'feed'],['eye','測距感測罩',40,8,'eye'],['ctl','控制櫃與駕駛伺服',80,12,'brain']],tg:'car',ag:'gun'},
 flak88:{n:'8.8 公分 FlaK 36',cat:'防空砲',mode:'gun',see:110,far:175,arc:null,tr:.5,rng:170,cd:3.4,pen:120,dmg:125,spd:80,sp:.008,big:1,
  H:['pit','kg_base'],har:60,hhp:600,P:[['car','上砲架與自動裝填',240,30,'tur'],['gun','8.8 公分砲身',140,35,'gun'],['kg_top','射擊指揮儀',60,10,'eye']],tg:'car',ag:'gun'},
 lefh:{n:'leFH 18 輕榴彈砲',cat:'榴彈砲',mode:'how',see:0,far:0,arc:null,tr:.2,rng:1420,min:140,
  H:['pit','mag'],har:40,hhp:600,P:[['car','砲架與滾輪車',220,25,'tur'],['gun','10.5 公分砲身',140,30,'gun'],['ram','兩段推彈器',60,10,'gun']],tg:'car',ag:'gun'},
 sfh:{n:'sFH 18 重榴彈砲',cat:'榴彈砲',mode:'how',see:0,far:0,arc:null,tr:.15,rng:1770,min:160,
  H:['pit','mag'],har:40,hhp:700,P:[['car','砲架與滾輪車',260,25,'tur'],['gun','15 公分砲身',170,35,'gun'],['ram','兩段推彈器',60,10,'gun'],['crane','液壓吊臂',60,10,'deco']],tg:'car',ag:'gun'},
 battgen:{dig:[[0,0,6.7,5.3],[-1.4,-4.9,1.7,4.5]],n:'砲兵連發電機碉堡',cat:'發電機碉堡',mode:'obs',see:0,far:0,arc:null,tr:0,
  H:['shell','roof','earth'],har:140,hhp:2500,P:[['gen','柴油發電機',140,15,'key'],['sw','配電盤',80,15,'key'],['ext','天線桿',40,8,'deco']],tg:null,ag:null},
 // 主人 2026-12-28：Totenglocke 刪除；MG-Bunker、Flakvierling 重做成有實際作用的工事，新增哨站。P 的第六格＝和這個零件算同一個部位的其他零件
 wach:{n:'哨站（MG 42 與探照燈）',cat:'哨站',mode:'mg',see:75,far:130,arc:null,tr:1.3,rng:70,mt:.05,brl:1,pen:15,dmg:2.4,sp:.035,
  H:['tower','base'],har:12,hhp:420,P:[['car','旋轉槍架',90,12,'tur'],['gun','MG 42 機槍',60,12,'gun'],['lamp','探照燈',45,6,'lamp',['yoke']],['gen','發電機',70,8,'pow'],['ctl','控制櫃與無線電',60,12,'brain'],['amm','彈藥升降機',60,8,'feed']],tg:'car',ag:'gun'},
 wachp:{n:'哨站（2.8 公分反坦克槍與探照燈）',cat:'哨站',mode:'gun',see:75,far:130,arc:null,tr:.9,rng:55,cd:1.6,pen:52,dmg:14,spd:105,sp:.012,big:1,brl:1,
  H:['tower','base'],har:12,hhp:420,P:[['car','旋轉砲架',110,15,'tur'],['gun','2.8 公分反坦克槍',80,15,'gun'],['lamp','探照燈',45,6,'lamp',['yoke']],['gen','發電機',70,8,'pow'],['ctl','控制櫃與無線電',60,12,'brain'],['amm','彈藥升降機',60,8,'feed']],tg:'car',ag:'gun'},
 mgb:{n:'MG-Bunker 機槍碉堡',cat:'機槍碉堡',mode:'mg',see:75,far:110,arc:null,tr:1.1,rng:60,mt:.04,brl:2,pen:18,dmg:2.6,sp:.03,
  H:['shell','base'],har:250,hhp:3000,P:[['ring','環形滑軌與槍架',140,30,'tur'],['gun','雙聯 MG 42',80,20,'gun'],['gen','發電機與配電箱',80,12,'pow'],['net','偽裝網與天線',60,4,'deco']],tg:'ring',ag:'gun'},
 q151:{n:'Flakvierling 151 四聯機槍',cat:'防空砲',mode:'mg',see:80,far:130,arc:null,tr:1.6,rng:75,mt:.055,brl:4,pen:24,dmg:2.6,sp:.03,
  H:['pos'],har:20,hhp:320,P:[['car','旋轉砲座',140,15,'tur'],['gun','四挺 MG 151 與搖架',110,15,'gun'],['sig','環形照門與感測鏡',40,8,'eye'],['amm','彈鏈箱',60,10,'feed']],tg:'car',ag:'gun'}};
// 檢視頁的模型帶一塊展示用地面（零件 id 70、kind 0）：遊戲裡有真的地形，把那些三角面拿掉
const NG=new Map();
export function noGround(k,c){const g=blGeo(k,c),id=g.uuid;if(NG.has(id))return NG.get(id);const I=g.getAttribute('aInf'),ix=g.index.array,keep=[];
 // 零件編號會輪迴，別的零件也可能剛好是 70（2026-12-28 查到：四號戰車左邊少一個路輪、墓穴右邊少一個），所以還要看大小：連在一起、長寬都超過 6 公尺、頂面不高於地面的那一塊才是展示用的地面
 const gnd=v=>Math.round(I.getX(v))==70&&Math.round(I.getY(v))==0,P0=g.getAttribute('position'),at=v=>P0.getX(v)+','+P0.getY(v)+','+P0.getZ(v),up=new Map(),top=x=>{while(up.get(x)!==x)x=up.get(x);return x},box=new Map(),hit=[];
 for(let i=0;i<ix.length;i+=3){if(!(gnd(ix[i])&&gnd(ix[i+1])&&gnd(ix[i+2])))continue;hit.push(i);const K=[at(ix[i]),at(ix[i+1]),at(ix[i+2])];for(const k of K)if(!up.has(k))up.set(k,k);up.set(top(K[1]),top(K[0]));up.set(top(K[2]),top(K[0]))}
 for(const i of hit){const r=top(at(ix[i]));if(!box.has(r))box.set(r,new T.Box3());for(let j=0;j<3;j++)box.get(r).expandByPoint(new T.Vector3().fromBufferAttribute(P0,ix[i+j]))}
 const slab=new Set(hit.filter(i=>{const b=box.get(top(at(ix[i])));return b.max.x-b.min.x>3&&b.max.z-b.min.z>3&&b.max.y<.01}));
 for(let i=0;i<ix.length;i+=3)if(!slab.has(i))keep.push(ix[i],ix[i+1],ix[i+2]);
 let o=g;if(keep.length<ix.length){o=g.clone();o.setIndex(keep);const P=g.getAttribute('position'),bb=new T.Box3(),q=new T.Vector3();for(const i of keep)bb.expandByPoint(q.fromBufferAttribute(P,i));o.boundingBox=bb;o.boundingSphere=bb.getBoundingSphere(new T.Sphere())}NG.set(id,o);return o}
// 砲管前端的位置：最前面那一圈頂點照左右上下分堆，每一堆的中心就是一根砲管的砲口（不能用外框的正中間：兩管、四管的正中間是空的）。n＝應該有幾根，對不上就停下來
export function tips(g,n,back=.06,gap=.045){const P=g.getAttribute('position'),q=new T.Vector3(),ix=g.index?new Set(g.index.array):[...Array(P.count).keys()];let far=-1e9;for(const i of ix)far=Math.max(far,P.getZ(i));
 const L=[];for(const i of ix)if(P.getZ(i)>far-back)L.push(q.fromBufferAttribute(P,i).clone());
 const C=[];for(const p of L){const hit=C.filter(c=>c.some(o=>Math.hypot(o.x-p.x,o.y-p.y)<gap));if(!hit.length)C.push([p]);else{hit[0].push(p);for(const c of hit.slice(1)){hit[0].push(...c);C.splice(C.indexOf(c),1)}}}
 const out=C.map(c=>{const b=new T.Box3().setFromPoints(c);return new T.Vector3((b.min.x+b.max.x)/2,(b.min.y+b.max.y)/2,far)}).sort((a,b)=>b.x-a.x||b.y-a.y);
 if(out.length!=n)throw new Error('砲口數不對：要 '+n+' 根，量到 '+out.length+' 根');return out}
const MG=new Map();
function mirGeo(g){if(MG.has(g.uuid))return MG.get(g.uuid);const o=g.clone();for(const k of['position','normal']){const a=o.getAttribute(k).clone();for(let i=0;i<a.count;i++)a.setX(i,-a.getX(i));o.setAttribute(k,a)}
 const ix=Array.from(o.index.array);for(let i=0;i<ix.length;i+=3){const t=ix[i+1];ix[i+1]=ix[i+2];ix[i+2]=t}o.setIndex(ix);
 if(g.boundingBox){const b=g.boundingBox.clone(),x0=b.min.x;b.min.x=-b.max.x;b.max.x=-x0;o.boundingBox=b;o.boundingSphere=b.getBoundingSphere(new T.Sphere())}MG.set(g.uuid,o);return o}
// 組裝：回傳和 models.js 其他單位相同結構的 M（parts、root、body、tur、arm、muz…），kind 'e'
export function emplace(scene,C,name,id,yaw=0){const S=EMP[id],md=MODELS.find(m=>m.id==id);
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'e',heavy:true,sp:S,eid:id,exh:[],fireP:[0,1.5,0]};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=new T.Group();M.root.add(M.body);
 const sc=new T.Group();sc.scale.setScalar(2);M.body.add(sc);// 模型以 1/2 比例烘焙
 // 側射砲廓的翼牆在模型的 -x（朝海那面）；砲口朝東打的那座翼牆會跑到陸側，整座左右鏡像，讓翼牆一定朝海（海在 -z）
 const mir=!!S.wing&&Math.sin(yaw)>0;M.mir=mir;
 const ms={},add=(k,c,par=sc)=>{const m=new T.Mesh(mir?mirGeo(noGround(k,c)):noGround(k,c),mat(M.obj,M.flag));if(k.endsWith('_earth'))return m;m.layers.enable(1);par.add(m);ms[k]=m;return m};
 const r=md.build(sc,add,PAL),RM=r.M;
 if(mir)sc.traverse(o=>{if(o===sc)return;o.position.x*=-1;o.rotation.y*=-1;o.rotation.z*=-1});
 const mk=(key,label,hp,ar,role,list)=>{const p={key,label,hp,max:hp,ar,mesh:list[0],meshes:list,m:list[0].material,alive:true,mech:M,role,nobl:1};for(const m of list){m.material=p.m;m.userData.part=p}M.parts[key]=p;return p};
 const used=new Set(),eyeK=RM.eye&&S.P.find(x=>x[4]=='eye'||x[0]=='rf');
 // 圓頂感測罩本體（eye）併進觀測部位，打掉就一起掉
 for(const[k,label,hp,ar,role,more]of S.P){if(!RM[k])continue;used.add(k);const L=[RM[k]];for(const x of more||[]){L.push(RM[x]);used.add(x)}if(eyeK&&eyeK[0]==k){L.push(RM.eye);used.add('eye')}mk(k,label,hp,ar,role,L)}
 if(RM.eye&&!used.has('eye')){used.add('eye');mk('eye','圓頂感測罩',40,10,'eye',[RM.eye])}
 
 const hl=[];for(const k in RM)if(!used.has(k))hl.push(RM[k]);
 mk('hull',S.n,S.hhp,S.har,'hull',hl).main=true;
 // 方向／高低群組：沒有就放一個空群組，讓共用的 pose() 照常運作
 M.tur=S.tg&&RM[S.tg]&&RM[S.tg].parent!==sc?RM[S.tg].parent:new T.Group();if(!M.tur.parent)M.body.add(M.tur);
 M.arm=S.ag&&RM[S.ag]&&RM[S.ag].parent!==M.tur&&RM[S.ag].parent!==sc?RM[S.ag].parent:new T.Group();if(!M.arm.parent)M.tur.add(M.arm);
 // 圓頂盯人：和方向機構是同一個群組的（觀測所、射擊指揮所）交給方向機構轉，不重複
 M.look=(r.look||[]).filter(g=>g!==M.tur);if(M.look.length)M.eyeP=r.eyeP||(eyeK?eyeK[0]:'eye');else M.look=null;
 M.arm0=M.arm.rotation.x;M.tur0=M.tur.position.clone();M.lift=0;M.off=0;M.barrel=new T.Group();
 // 砲口：武器零件外框的最前端
 const g=S.ag&&RM[S.ag]||S.P.find(x=>x[4]=='gun')&&RM[S.P.find(x=>x[4]=='gun')[0]];
 if(g){g.geometry.computeBoundingBox();const b=g.geometry.boundingBox;M.muz=new T.Object3D();M.muz.position.set((b.min.x+b.max.x)/2,(b.min.y+b.max.y)/2+(S.mode=='mort'?b.max.y-(b.min.y+b.max.y)/2:0),S.mode=='mort'||S.mode=='rock'?(b.min.z+b.max.z)/2:b.max.z);g.add(M.muz)}else{M.muz=new T.Object3D();M.muz.position.set(0,1,0);M.body.add(M.muz)}
 M.muz2=M.muz;M.mgH=M.tur;if(r.lamp)M.lamp=r.lamp;if(r.jack)M.jack=r.jack;      // 探照燈：pan 左右轉的群組、tilt 上下轉的群組、eye 燈面中心
 if(S.brl){g.geometry.computeBoundingBox();M.muzQ=(Array.isArray(S.brl)?S.brl.map(([x,y])=>new T.Vector3(x,y,g.geometry.boundingBox.max.z)):tips(g.geometry,S.brl)).map(p=>{const q=new T.Object3D();q.position.copy(p);g.add(q);return q});M.muz=M.muzQ[0]}      // 多管：每根砲管各有砲口，輪流開火。brl＝幾根（管子彼此貼著、量不出來的直接寫每根的左右與高低）
 M.res=S.res??3;return M}
export const empArmed=M=>{const a=M.parts,S=M.sp,k=S.P.filter(x=>x[4]=='key').map(x=>x[0]),gn=S.P.filter(x=>x[4]=='gun').map(x=>x[0]);
 if(k.length)return k.every(x=>a[x]&&a[x].alive);if(S.mode=='how')return gn.every(x=>a[x]&&a[x].alive)&&(!a.ctl||a.ctl.alive);
 return gn.every(x=>a[x]&&a[x].alive)&&(!a.ctl||a.ctl.alive)&&(!a.base||a.base.alive)&&(!a.pow&&!a.gen||(a.pow||a.gen).alive||M.res>0)};
