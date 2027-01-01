// 等級一機動部隊（主人 2026-12-18 19:54：「借用的那些全部都能拿掉換上真正的了」）：
// 模型檢視頁做好的 16 台接管車輛與飛機，直接用 vmodels.js 的同一套 Blender 零件組裝成遊戲單位（kind 'm'），取代地圖上暫借的舊單位。
// 部位角色和 emplace.js 相同：hull 主體、gun 武器、tur 砲塔（打穿可能殉爆）、eye 感測（打掉散布 ×3）、feed 供彈（裝填 ×2.5）、key 觀測關鍵、
// eng 引擎（打掉起火、不能動）、trk 履帶／車輪（打斷就趴窩）、plate 裙板（脫落）、ammo 彈藥（打中殉爆）、rot 旋翼／螺旋槳（打掉墜落）、mg 車體機槍、deco 附屬物。
import * as T from 'three';
import {mat,nextObj} from '../renderer/gfx.js';
import {PAL} from './models.js';
import {MODELS} from './vmodels.js';
import {noGround,tips} from './emplace.js';
// 規格：n 中文名、cat 戰術圖分類、pre 零件前綴、mv 移動（trk 履帶、whl 輪型、amph 水陸、air 飛機、heli 直升機、rail 鐵道）、v 速度、see 發現距離、rr 交戰距離 [近,遠]
// 武器同 emplace.js：mode gun／auto／mg／mort／rock／flame／obs，rng 射程、cd 間隔、pen 穿甲、dmg 傷害、spd 彈速、sp 散布、arc 射界（null＝砲塔 360°）、tr 轉速
// P：[部位鍵, 名稱, 耐久, 裝甲, 角色, [零件鍵…]]（零件鍵省略＝和部位鍵同名）；H：主體 [名稱, 耐久, 裝甲]，其餘零件全併進主體
// tg／ag：方向／高低群組是哪個零件的父群組（tgUp：再往上一層，砲塔繞座圈中心轉的那種）
export const MOB={
 gw4c:{n:'Trauergast 弔唁者',role:'as',cat:'中戰車',pre:'p4_',mv:'trk',v:3.2,see:72,rr:[20,34],mode:'gun',rng:95,cd:3.8,pen:105,dmg:85,spd:65,sp:.012,arc:null,tr:.9,
  H:['鑄造車體與側裙',680,100],P:[['tur','砲塔與環抱側裙',200,65,'tur'],['feed','自動裝填尾艙與雙推彈缸',95,24,'feed'],['gun','7.5 公分 L/48 膛線主砲',120,30,'gun'],['eye','圓頂感測罩',40,10,'eye'],['eng','車尾引擎龜背與煙囪',120,18,'eng'],['trk','6 路輪與履帶',140,35,'trk',['trkL','trkR']]],tg:'tur',ag:'gun'},
 pz3:{works:['tin','hin'],n:'Trauerbote 訃報使',role:'as',cat:'輕中戰車',pre:'p3_',mv:'trk',v:3.9,see:78,rr:[18,32],mode:'gun',rng:82,cd:2.9,pen:78,dmg:58,spd:72,sp:.014,arc:null,tr:1.15,
  H:['無人車體',520,75],P:[['tur','焊死的砲塔',150,50,'tur',['tur','tin']],['feed','裝填尾艙',80,20,'feed'],['gun','5 公分 L/60 快砲',95,24,'gun'],['eye','圓頂感測罩',35,10,'eye'],['eng','引擎艙與涉水消音器',95,15,'eng'],['trk','6 對路輪與履帶',120,28,'trk',['trkL','trkR']]],tg:'tur',ag:'gun'},
 tg:{n:'Gevatter Tod 死神教父',role:'as',cat:'重戰車',pre:'tg_',mv:'trk',v:2.3,see:90,rr:[30,52],big:1,mode:'gun',rng:145,cd:5.4,pen:165,dmg:125,spd:82,sp:.007,arc:null,tr:.55,
  H:['寬平鐵堡車體',1050,135],P:[['tur','高厚馬蹄重砲塔',320,100,'tur'],['feed','方肩彈藥庫與推彈軌道',140,34,'feed'],['gun','8.8 公分 L/56 膛線巨砲',175,45,'gun'],['eye','重型圓頂感測罩',50,12,'eye'],['eng','百葉甲板與鼓狀空濾罐',160,22,'eng'],['trk','交錯重疊大路輪與履帶',190,45,'trk',['trkL','trkR']]],tg:'tur',ag:'gun'},
 tm:{n:'Totenmesse 安魂彌撒',role:'hu',cat:'中戰車',pre:'tm2_',mv:'trk',v:3.8,see:85,rr:[30,50],mode:'gun',rng:125,cd:4.4,pen:140,dmg:100,spd:80,sp:.008,arc:null,tr:.85,
  H:['傾斜車體',720,110],P:[['tur','砲塔與裝填尾艙',220,80,'tur'],['gun','7.5 公分 L/70 長砲',120,30,'gun'],['eye','圓頂感測罩',40,10,'eye'],['eng','車尾引擎甲板',120,15,'eng'],['trk','交錯路輪與履帶',150,35,'trk']],tg:'tur',ag:'gun'},
 gs:{n:'Grabstein 墓碑',role:'as',cat:'重戰車',pre:'gs_',mv:'trk',v:2.4,see:70,rr:[14,26],mode:'gun',rng:75,cd:3.6,pen:75,dmg:62,spd:55,sp:.015,arc:null,tr:.7,plow:1,
  sec:{part:'hgun',rng:70,cd:5.2,pen:90,dmg:88,spd:52,sp:.018,arc:.24},
  H:['鑄造車體（Char B1 bis）',780,115],P:[['tur','鑄造單人砲塔',170,50,'tur'],['feed','自動裝填尾艙',85,22,'feed'],['gun','砲塔 4.7 公分砲',90,25,'gun',['tgun']],['hgun','車體 7.5 公分短砲',140,40,'hgun',['hgun']],['eye','圓頂感測罩',35,10,'eye'],['plow','液壓破籬耙',120,30,'deco'],['eng','車尾引擎與雙煙囪',120,16,'eng'],['rad','左側散熱格柵（引擎弱點）',90,12,'eng',['rad']],['trk','履帶與排泥裙板',160,40,'trk',['trkL','trkR']]],tg:'tur',ag:'tgun'},
 gh:{n:'Grabhügel 墳丘',role:'sn',cat:'突擊砲',pre:'gh_',mv:'trk',v:3,see:80,rr:[34,56],mode:'gun',rng:100,cd:4.2,pen:100,dmg:95,spd:70,sp:.01,arc:.2,tr:.6,
  H:['低矮鑄造車身',620,85],P:[['gun','7.5 公分 L/48 與豬頭防盾',150,60,'gun'],['feed','自動裝填機構',85,22,'feed'],['eye','圓頂感測罩',35,10,'eye'],['eng','車尾引擎甲板與雙煙囪',110,16,'eng'],['skirt','側裙板',70,25,'plate'],['trk','履帶',140,30,'trk',['trkL','trkR']]],tg:'gun',ag:'gun'},
 gf:{n:'Gruft 墓穴',role:'sn',cat:'重驅逐車',pre:'gf_',mv:'trk',v:2,see:110,rr:[60,110],big:1,mode:'gun',rng:160,cd:7,pen:190,dmg:135,spd:85,sp:.006,arc:.24,tr:.35,
  H:['鑄造車體與加掛裝甲',900,125],P:[['gun','8.8 公分 L/71 長砲',170,35,'gun'],['cas','後方鑄造戰鬥室',300,100,'tur'],['feed','自動推彈機構',95,24,'feed'],['eye','大型圓頂感測罩',40,10,'eye'],['mast','伸縮感測桅',40,8,'eye'],['eng','中段引擎與發電機',150,20,'eng',['gen']],['trk','履帶與轉向架',170,40,'trk',['trkL','trkR']]],tg:'gun',ag:'gun'},
 sh:{n:'Scheiterhaufen 火葬堆',role:'as',cat:'噴火戰車',pre:'sh_',mv:'trk',v:3,see:60,rr:[8,18],mode:'flame',rng:30,tr:1,arc:null,
  H:['圓肩鑄造車體',600,70],P:[['tur','圓肩砲塔與燃料泵浦',180,50,'tur'],['fl','空心火焰噴射管',70,15,'gun'],['eye','圓頂感測罩',35,10,'eye'],['eng','車尾引擎甲板與雙煙囪',105,16,'eng'],['trl','裝甲燃料拖車',80,12,'ammo'],['trk','履帶',130,30,'trk',['trkL','trkR']]],tg:'tur',ag:'fl'},
 fm:{n:'Fährmann 擺渡人',role:'fs',cat:'迫擊砲車',pre:'fm_',mv:'amph',v:2.6,see:70,rr:[45,75],mode:'mort',rng:240,min:35,cd:9,he:[7.5,55],sc:9,tr:.6,arc:null,
  H:['圓肩船形車體',380,30],P:[['mort','重迫擊砲轉盤',110,15,'tur'],['feed','8 發黃銅彈鼓與投彈臂',45,10,'feed'],['tube','12 公分空心迫擊砲管',80,15,'gun'],['eng','中段引擎與涉水煙囪',90,12,'eng'],['eye','圓頂感測罩',35,8,'eye'],['prop','雙螺旋槳與舵',50,8,'deco'],['trk','履帶',110,20,'trk',['trkL','trkR']]],tg:'mort',ag:null},
 tk:{n:'Totenklage 輓歌',role:'fs',cat:'火箭車',pre:'tk_',mv:'trk',v:3,see:60,rr:[55,90],mode:'rock',rng:320,min:50,salvo:6,st:.4,cd:42,he:[9,70],sc:13,tr:.5,arc:.6,
  H:['半履帶車體與電擊發箱',320,15],P:[['rk','六具重型火箭發射框',90,10,'gun',['rk']],['feed','自動裝填吊臂與備彈架',35,6,'feed'],['eng','車頭散熱與直立煙囪',80,10,'eng'],['eye','圓頂感測罩',25,6,'eye'],['trk','履帶與前輪',100,10,'trk',['trkL','trkR']]],tg:null,ag:null,rk:1},
 lb:{n:'Leichenbitter 報喪人',role:'sc',cat:'觀測車',pre:'lb_',mv:'whl',v:3.4,see:150,rr:[70,110],mode:'obs',spot:'head',tr:.5,arc:null,
  H:['車體與動力',260,10],P:[['head','梯頂觀測頭與天線',45,8,'key'],['l1','三節雲梯',90,10,'key',['l1','l2','l3']],['turn','轉盤與控制櫃',90,12,'key'],['jack','四支支腳',60,10,'deco']],tg:null,ag:null},
 kw:{n:'Klageweib 哭喪婦',role:'zg',cat:'雜魚',pre:'kw_',mv:'trk',v:5.6,see:50,rr:[9,16],fod:1,mode:'mg',rng:40,mt:.12,pen:14,dmg:1.5,sp:.05,tr:2.5,arc:null,
  H:['半履帶機車車體',70,5],P:[['mg','伺服 MG 42',30,4,'gun'],['eng','前格柵與排氣管',30,4,'eng'],['eye','龍頭紅眼',15,3,'eye'],['trk','履帶',30,4,'trk',['trkL','trkR']]],tg:'mg',ag:null},
 ir:{n:'Irrlicht 鬼火',role:'zg',cat:'雜魚',pre:'ir_',mv:'amph',v:5,see:50,rr:[9,16],fod:1,mode:'mg',rng:40,mt:.13,pen:12,dmg:1.4,sp:.05,tr:2.5,arc:null,
  H:['浴缸車體',70,5],P:[['mg','伺服 MG 34',30,4,'gun'],['eye','擋風板紅眼',15,3,'eye'],['eng','後置引擎與排氣',30,4,'eng'],['prop','螺旋槳臂',20,3,'deco']],tg:'mg',ag:null},
 // 第二批：飛機與鐵道
 tv:{n:'Totenvogel 報死鳥',role:'sc',cat:'彈著觀測機',pre:'tv_',mv:'air',v:13,alt:30,see:160,rr:[60,90],mode:'obs',spot:'hull',
  H:['機身與引擎',160,6],P:[['wingL','左翼',80,4,'deco'],['wingR','右翼',80,4,'deco'],['eye','機腹感測吊艙',40,4,'key'],['prop','螺旋槳',30,4,'rot']],tg:null,ag:null},
 rb:{n:'Rabe 渡鴉',role:'ar',cat:'俯衝攻擊機',pre:'rb_',mv:'air',v:26,alt:32,see:130,rr:[30,90],mode:'dive',pen:70,dmg:30,
  H:['機身與引擎',220,12],P:[['gunL','左 3.7 公分機砲莢艙',45,10,'gun'],['gunR','右 3.7 公分機砲莢艙',45,10,'gun'],['wingL','左倒鷗翼',90,8,'deco'],['wingR','右倒鷗翼',90,8,'deco'],['prop','螺旋槳',30,5,'rot']],tg:null,ag:null},
 th:{n:'Totenkopfschwärmer 鬼臉天蛾',role:'ar',cat:'攻擊直升機',pre:'th_',mv:'heli',v:9,alt:9,see:90,rr:[25,40],mode:'heli',bomb:2,bq:[.25,.38,-.58],pen:22,dmg:2.6,
  H:['機身',180,8],P:[['gun','機頭機槍塔',35,6,'gun',['gunb','gun']],['eng','星形引擎',70,6,'eng'],['r1','右旋翼',45,4,'rot'],['r2','左旋翼',45,4,'rot']],tg:'gunb',ag:'gun'},
 tz:{n:'Trauerzug 送葬列車',role:'fs',cat:'鐵道裝甲車',pre:'tz_',mv:'rail',v:5,see:110,rr:[40,80],mode:'auto',rng:110,clip:20,mt:.2,cd:4,pen:32,dmg:10,spd:70,sp:.02,tr:1.2,arc:null,
  H:['裝甲車體與引擎',480,30],P:[['tur','2 公分機砲砲塔與換匣臂',140,25,'tur'],['gun','2 公分機砲與同軸機槍',60,12,'gun'],['whl','鐵道車輪',120,20,'trk']],tg:'tur',ag:'gun'},
 ms:{n:'Mausoleum 陵寢',role:'fs',cat:'列車砲',pre:'ms_',mv:'rail',spur:1,stat:1,v:0,see:0,rr:[0,0],mode:'mort',end:1,blast:1,rng:2400,min:200,cd:45,he:[16,120],sc:16,tr:3,arc:null,lbl:'列車砲落點',wl:'列車砲裝填',
  H:['車架、裝填平台與發電機',900,40],P:[['gun','28 公分 K5 砲身',300,40,'gun'],['bog','前後轉向架',220,40,'trk']],tg:null,ag:null},
 // 第三代飛機（主人 2026-12-28：重做版報死鳥與鬼臉天蛾收成第三代，名字就叫試做版本，先放百科，之後的地圖用）。fly＝照哪一種的飛法（battle/ai/air.gd）；排在最後，前面的單位序號才不會變
 tvp:{n:'Totenvogel-V1 報死鳥（試做版本）',role:'sc',cat:'彈著觀測機',pre:'tvp_',mv:'air',fly:'tv',v:15,alt:34,see:190,rr:[60,90],mode:'obs',spot:'hull',
  H:['機身、引擎與尾翼',260,12],P:[['wingL','左翼',130,8,'deco'],['wingR','右翼',130,8,'deco'],['eye','機腹感測吊艙',70,8,'key'],['prop','螺旋槳',45,6,'rot']],tg:null,ag:null},
 thp:{n:'Totenkopfschwärmer-V1 鬼臉天蛾（試做版本）',role:'ar',cat:'攻擊直升機',pre:'thp_',mv:'heli',fly:'th',v:11,alt:10,see:110,rr:[25,45],mode:'heli',bomb:2,bq:[1.36,.81,.08],pen:30,dmg:4,
  H:['裝甲機身、短翼與尾桁',300,16],P:[['gun','下巴槍塔與 13 公釐機槍',60,10,'gun',['gunb','gun']],['eng','雙排星形引擎',110,10,'eng'],['r1','左旋翼',75,8,'rot'],['r2','右旋翼',75,8,'rot']],tg:'gunb',ag:'gun'}};
const SKIP=new Set(['tgc_gnd','tz_rail','ms_rail']);
// 組裝：回傳和其他單位相同結構的 M（parts、root、body、tur、arm、muz…），kind 'm'
export function vehicle(scene,C,name,id){const S=MOB[id],md=MODELS.find(m=>m.id==id);
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'m',heavy:!S.fod,sp:S,mid:id,eid:'m_'+id,exh:[],fireP:[0,1.5,0],big:!!S.big,trk:S.mv=='trk'||S.mv=='amph',amph:S.mv=='amph',fod:!!S.fod,air:S.mv=='air'||S.mv=='heli'};if(M.air)M.bodyH=S.alt;
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=new T.Group();M.root.add(M.body);
 const sc=new T.Group();sc.scale.setScalar(2);M.body.add(sc);// 模型以 1/2 比例烘焙
 const by={},add=(k,c,par=sc)=>{const m=new T.Mesh(noGround(k,c),mat(M.obj,M.flag));if(SKIP.has(k))return m;m.layers.enable(1);par.add(m);(by[k]||(by[k]=[])).push(m);return m};
 const r=md.build(sc,add,PAL);M.anim=r.anim;
 const mk=(key,label,hp,ar,role,list)=>{const p={key,label,hp,max:hp,ar,mesh:list[0],meshes:list,m:list[0].material,alive:true,mech:M,role,nobl:1};for(const m of list){m.material=p.m;m.userData.part=p}
  if(/[LR]$/.test(key)){p.side=key.endsWith('L')?1:-1;p.z=0}
  if(role=='trk')p.kind='track';else if(role=='gun'&&S.rk)p.ammo=true;else if(role=='plate'){p.kind='plate';p.ax='x'}else if(role=='ammo')p.ammo=true;else if(role=='rot'){p.kind='fan';p.crash=true;p.z=0;p.side=0;p.ax='y'}M.parts[key]=p;return p};
 const used=new Set();
 for(const[k,label,hp,ar,role,ks]of S.P){const L=[];for(const q of ks||[k]){const b=S.pre+q;if(by[b]){L.push(...by[b]);used.add(b)}}if(L.length)mk(k,label,hp,ar,role,L)}
 const hl=[];for(const k in by)if(!used.has(k))hl.push(...by[k]);
 for(const q of S.works||[])for(const m of by[S.pre+q]||[])m.userData.works=1;      // 外殼裡面的機構：百科切開時留著
 mk('hull',S.H[0],S.H[1],S.H[2],'hull',hl).main=true;
 const first=k=>k&&by[S.pre+k]&&by[S.pre+k][0];
 // 方向／高低群組：沒有就放一個空群組，讓共用的 pose() 照常運作
 let tg=first(S.tg)&&first(S.tg).parent;if(tg&&S.tgUp)tg=tg.parent;M.tur=tg&&tg!==sc?tg:new T.Group();if(!M.tur.parent)M.body.add(M.tur);
 const ag=first(S.ag)&&first(S.ag).parent;M.arm=ag&&ag!==sc&&ag!==M.tur?ag:new T.Group();if(!M.arm.parent)M.tur.add(M.arm);
 M.arm0=M.arm.rotation.x;M.tur0=M.tur.position.clone();M.barrel=new T.Group();M.off=0;M.lift=0;
 // 火箭發射框（輓歌）：六個框各自的父群組，發射前一起抬起
 if(S.rk)M.rkF=by[S.pre+'rk'].map(m=>m.parent);
 // 砲口：武器零件外框的最前端
 const g=first(S.ag)||first(S.P.find(x=>x[4]=='gun')?.[5]?.[0]||S.P.find(x=>x[4]=='gun')?.[0]);
 M.muz=new T.Object3D();const mo=(S.mode=='mort'||S.mode=='rock')&&!S.end;if(g){g.geometry.computeBoundingBox();const b=g.geometry.boundingBox;M.muz.position.set((b.min.x+b.max.x)/2,mo&&S.mode=='mort'?b.max.y:(b.min.y+b.max.y)/2,mo?(b.min.z+b.max.z)/2:b.max.z);g.add(M.muz)}else{M.muz.position.set(0,1,0);M.body.add(M.muz)}
 // 火箭發射框（輓歌）：六框各一個發射口，一發換一框，不會全部從同一框飛出去
 if(M.rkF)M.muzQ=by[S.pre+'rk'].map(f=>{const o=new T.Object3D();f.geometry.computeBoundingBox();const b=f.geometry.boundingBox;o.position.set((b.min.x+b.max.x)/2,(b.min.y+b.max.y)/2,b.max.z);f.add(o);return o}),M.muz=M.muzQ[0];
 M.muz2=M.muz;M.mgH=M.tur;
 // 車體機槍：零件中心
 if(M.parts.mg&&S.mode!='mg'){const m=M.parts.mg.mesh;m.geometry.computeBoundingBox();const b=m.geometry.boundingBox;M.muz2=new T.Object3D();M.muz2.position.set((b.min.x+b.max.x)/2,(b.min.y+b.max.y)/2,b.max.z);m.add(M.muz2)}
 // 車體副砲（墓碑 7.5 公分短砲）：獨立砲口 M.muzH
 if(S.sec&&M.parts[S.sec.part]){const m=M.parts[S.sec.part].mesh;m.geometry.computeBoundingBox();const b=m.geometry.boundingBox;M.muzH=new T.Object3D();M.muzH.position.set((b.min.x+b.max.x)/2,(b.min.y+b.max.y)/2,b.max.z);m.add(M.muzH)}
 // 排氣與起火位置：主體外框的後上方
 {const bb=new T.Box3();for(const m of hl){m.geometry.computeBoundingBox();bb.union(m.geometry.boundingBox)}const w=(bb.max.x-bb.min.x),top=bb.max.y*2,back=bb.min.z*2;
  M.exh=S.mv=='air'||S.mv=='heli'?[]:[[w*.3,top+.2,back+.6],[-w*.3,top+.2,back+.6]];M.fireP=[0,top*.7,(bb.min.z+bb.max.z)];M.box=bb}
 if(S.mode=='obs'&&M.anim){M.up=0;M.anim(2)}
 if(M.air)M.up=1;
 // 左右各一具的武器莢艙（渡鴉）：各有自己的砲口，打掉一邊就只剩另一邊開火
 {const L=S.P.filter(x=>x[4]=='gun'&&/[LR]$/.test(x[0])&&M.parts[x[0]]);if(L.length>1){M.muzP={};for(const[k]of L){const m=M.parts[k].mesh,q=new T.Object3D();q.position.copy(tips(m.geometry,1)[0]);m.add(q);M.muzP[k]=q}M.muz=M.muzP[L[0][0]]}}
 // 炸彈掛架：左右各一枚的彈體中心（bq，公尺），投彈從這裡掉下去
 if(S.bq)M.bombQ=[1,-1].map(q=>{const o=new T.Object3D();o.position.set(q*S.bq[0]/2,S.bq[1]/2,S.bq[2]/2);sc.add(o);return o});
 // 螺旋槳與旋翼：零件的父群組（螺旋槳繞 z、旋翼繞 y）
 if(by[S.pre+'prop']&&M.air)M.propM=by[S.pre+'prop'][0].parent;
 if(by[S.pre+'r1'])M.rotG=[by[S.pre+'r1'][0].parent,by[S.pre+'r2'][0].parent];
 if(S.mv=='rail'||S.mv=='air'||S.mv=='heli')M.exh=[];
 M.res=3;return M}
