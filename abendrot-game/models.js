import * as T from 'three';
import {B,mat,nextObj,height,swamp,hill,BOC} from '../renderer/gfx.js';
import {BL} from './bl.js';
const PI=Math.PI;
const raw={},geos=new Map(),KEYS=['a','b','c','d','m','dk','x','w'],FIX=[0xb08a3e,0xe7604a,0xf3d98a,0xf1c65a,0x9ed4d0,0x9a6b3c,0xb3a27e];
export function blGeo(k,C){const id=k+C.a;if(geos.has(id))return geos.get(id);if(!raw[k])raw[k]=Uint8Array.from(atob(BL[k]),c=>c.charCodeAt(0)).buffer;
 const b=raw[k],[nv,ni]=new Uint32Array(b,0,2),p=new Int16Array(b,8,nv*3),n=new Int8Array(b,8+nv*6,nv*3),q=new Uint8Array(b,8+nv*9,nv*4);let o=8+nv*13;o+=o%2;const ix=new Uint16Array(b,o,ni);
 const P=new Float32Array(nv*3),N=new Float32Array(nv*3),A=new Float32Array(nv*3),I=new Float32Array(nv*2);
 for(let i=0;i<nv;i++){const key=q[i*4],h=key<8?C[KEYS[key]]:FIX[key-8],ao=q[i*4+2]==3?1:.42+.58*q[i*4+3]/255;for(let j=0;j<3;j++){P[i*3+j]=p[i*3+j]/4000;N[i*3+j]=n[i*3+j]/127;A[i*3+j]=(h>>(16-8*j)&255)/255*ao}I[i*2]=q[i*4+1];I[i*2+1]=q[i*4+2]}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(P,3));g.setAttribute('normal',new T.BufferAttribute(N,3));g.setAttribute('aCol',new T.BufferAttribute(A,3));g.setAttribute('aInf',new T.BufferAttribute(I,2));g.setIndex(new T.BufferAttribute(ix.slice(),1));g.computeBoundingBox();g.computeBoundingSphere();geos.set(id,g);return g}
export function blMesh(k,C){const m=new T.Mesh(blGeo(k,C),mat());m.layers.enable(1);return m}
// swap every box-built mesh for its Blender twin; hits always use the simple shape
const GK={hull:'g_hull',mg:'g_mg'};
const TK={hull:'t_hull',eng:'t_eng',trkL:'t_trk',trkR:'t_trk',plL:'t_skirt',plR:'t_skirt',tur:'t_tur',gun:'t_gun',opt:'t_opt',mg:'t_mg'},AK={hull:'a_base',tur:'a_tur',gun:'a_gun',shd:'a_shd',amm:'a_amm',opt:'a_opt'};
export function blMap(M){if(M.bl)return M.bl;const L=M.bl=[],add=(m,k)=>L.push([m,k]),p=M.parts,e=!M.player;for(const k in p){const q=p[k];if(q.nobl)continue;if(q.bk){add(q.mesh,q.bk);continue}if(q.kind=='leg'){const lp=M.lp||(!e?'p_':M.kind=='u'?'u_':'e_');const sd=M.lr?q.leg.side>0?'L':'R':'';add(q.leg.up,lp+'up'+sd);add(q.leg.lo,lp+'lo'+sd);add(q.leg.ft,lp+'ft'+sd)}else if(e)add(q.mesh,M.kind=='t'?TK[k]:M.kind=='a'?AK[k]:M.kind=='g'?GK[k]:M.kind=='u'?(q.pod?'ub_pod':k.startsWith('sh')?'u_sh':'ub_'+k):k=='tur'||k=='gun'?k:k.startsWith('sh')?'e_sh':'e_'+k);else if(k!='cannon'&&k!='gat')add(q.mesh,'p_'+k)}
 if(!e)add(M.pel,'p_pel');if(M.blx)for(const x of M.blx)add(...x);return L}
export function useBlender(M,on){for(const[m,k]of blMap(M)){if(!m.userData.box){const bx=m.userData.box=m.geometry;m.raycast=function(r,h){const g=this.geometry;this.geometry=bx;T.Mesh.prototype.raycast.call(this,r,h);this.geometry=g}}m.geometry=on?blGeo(k,M.C):m.userData.box;if(k&&k.startsWith('ub_'))m.scale.setScalar(on?2:1)}}
export const tris=M=>blMap(M).reduce((a,[m])=>a+(m.geometry.index?m.geometry.index.count:m.geometry.attributes.position.count)/3,0);
export const PAL={air:{a:0x5d6148,b:0x4f5342,c:0x6c705a,d:0x8a8c80,m:0x5a5852,dk:0x26282a,x:0xd8d2bd,w:0x6e5a3e},tan:{a:0xa79a6c,b:0x8f8459,c:0xc3b88c,d:0x6f6748,m:0x55524a,dk:0x3b3833,x:0xe7dcc0,w:0x8a6f4c},
 slate:{a:0x6c7f86,b:0x586a73,c:0x8a9a9c,d:0x46545c,m:0x4b4d50,dk:0x33353a,x:0xd8d2bd,w:0x7a6148},
 rust:{a:0x9a6250,b:0x7f5043,c:0xb88068,d:0x60403a,m:0x504b49,dk:0x37322f,x:0xe2d5b4,w:0x75604a},
 conc:{a:0x9c968a,b:0x8a857a,c:0xa8a294,d:0x77736a,m:0x4b4d50,dk:0x33353a,x:0xd8d2bd,w:0x7a6148},
 blk:{a:0x3e3d3a,b:0x34332f,c:0x5a5852,d:0x2b2a27,m:0x4a4844,dk:0x1f1e1c,x:0xd8cfb4,w:0x6b5a44},
 moss:{a:0x737657,b:0x5f6349,c:0x8f9170,d:0x484b39,m:0x4c4b45,dk:0x34332f,x:0xd9d0b0,w:0x7d6747}};
function part(M,key,label,hp,ar,parent,build,o={}){const m=mat(M.obj,M.flag);const mesh=build.mesh(m);parent.add(mesh);const p={key,label,hp,max:hp,ar,mesh,meshes:[mesh],m,alive:true,mech:M,...o};mesh.userData.part=p;M.parts[key]=p;return p}
const hold=(par,x,y,z)=>{const g=new T.Group();g.position.set(x,y,z);par.add(g);return g};
function leg(M,scene,key,label,side,o){const m=mat(M.obj,M.flag);const g=M.legsG;const mk=b=>{const x=b.mesh(m);g.add(x);return x};
 const up=mk(o.up),lo=mk(o.lo),ft=mk(o.ft);const p={key,label,hp:o.hp,max:o.hp,ar:o.ar,meshes:[up,lo,ft],mesh:lo,m,alive:true,mech:M,kind:'leg'};for(const x of p.meshes)x.userData.part=p;M.parts[key]=p;
 const L={part:p,up,lo,ft,side,hip:o.hip,home:o.home,l1:o.l1,l2:o.l2,ank:o.ank,pole:o.pole,foot:new T.Vector3(),from:new T.Vector3(),to:new T.Vector3(),t:1,yaw:0,grp:o.grp};M.legs.push(L);p.leg=L;return L}

/* player: two-legged reverse-joint walker */
// 後來加的手持武器（主人 2027-01-02：武器太少），模型在 newarms.py，都以右臂（-x）為準：b 本體、t 會前後動的部分（砲管、噴管、鋼樁）、r 轉輪；muz 砲口、ej 拋殼口
const ARM2={
 sct:{n:'霰彈砲',hp:130,ar:44,k:'p_sct',kt:'p_scb',kr:'p_scr',ro:[-1.42,-.07,.5],muz:[-1.42,.18,2.4],ej:[-1.8,.2,-.3],
  b:(b,C)=>b.box(.64,.86,.93,-1.42,0,-.1,C.a).box(.6,.95,.24,-1.42,-.02,1.17,C.a).box(.3,.1,.86,-1.42,.46,.74,C.a).box(.34,.1,.86,-1.42,-.53,.74,C.b).box(.42,.34,.3,-1.42,.02,-.68,C.b),
  t:(b,C)=>b.cyl(.22,.22,1.17,-1.42,.18,1.78,C.b,{ax:'z'}),r:(b,C)=>b.cyl(.38,.38,.6,0,0,.2,C.m,{ax:'z'})},
 flm:{n:'噴火器',hp:90,ar:26,k:'p_flm',kt:'p_fln',muz:[-1.42,-.08,2.24],
  b:(b,C)=>b.box(.54,.52,1.05,-1.42,-.08,.04,C.a).cyl(.17,.17,1.1,-1.585,.36,-.09,C.b,{ax:'z'}).cyl(.17,.17,1.1,-1.255,.36,-.09,C.b,{ax:'z'}).cyl(.1,.1,.85,-1.42,-.44,.03,C.x,{ax:'z'}),
  t:(b,C)=>b.cyl(.15,.15,1.65,-1.42,-.08,1.38,C.dk,{ax:'z'})},
 pil:{n:'打樁機',hp:160,ar:50,k:'p_pil',kt:'p_pis',muz:[-1.42,-.02,2.38],ej:[-1.8,.35,-.2],
  b:(b,C)=>b.box(.68,.74,1.42,-1.42,0,.17,C.a).cyl(.23,.23,.34,-1.42,-.02,-.69,C.m,{ax:'z'}).box(.44,.2,.5,-1.42,.47,-.12,C.dk).box(.46,.2,1.9,-1.42,-.45,.55,C.dk).cyl(.32,.32,.26,-1.42,-.02,1.53,C.b,{ax:'z'}),
  t:(b,C)=>b.cyl(.13,.13,1.5,-1.42,-.02,1.35,C.x,{ax:'z'})}};
const v3=(x,y,z)=>new T.Vector3(x,y,z);
export function player(scene,C=PAL.tan,arms={R:'can',L:'gat'},back=false,eng='std',at={R:'std',L:'std'},ad='none'){
 const M={obj:nextObj(),flag:0,parts:{},legs:[],root:new T.Group(),bodyH:2.35,name:'鐵鷺 二型',player:true,C};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();
 b.box(1.5,.5,1.7,0,0,0,C.d,{tx:.9}).cyl(.28,.28,2.3,0,-.02,0,C.m,{ax:'x'});
 for(const s of[-1,1])b.cyl(.42,.42,.3,s*1.02,-.02,0,C.b,{ax:'x',k:1}).cyl(.2,.2,.36,s*1.06,-.02,0,C.dk,{ax:'x'});
 b.box(1.1,.3,.35,0,.02,.95,C.b,{k:1}).box(.9,.34,.3,0,0,-.95,C.m,{k:4}).cyl(.75,.85,.22,0,.34,0,C.m,{seg:14});
 const pel=M.pel=b.mesh(M.matH=mat(M.obj,0));M.body.add(pel);
 M.tur=hold(M.body,0,.45,0);
 // torso
 b=new B();
 b.box(1.75,.95,1.9,0,.55,.15,C.a,{tx:.82,tz:.84,sz:-.08})      // cab
  .box(1.5,.5,.5,0,.42,1.2,C.a,{rx:-.35,tx:.9})
  .box(.95,.16,.1,0,.82,1.09,C.dk,{k:0}).box(.8,.07,.12,0,.82,1.1,0xf1c65a,{k:3})
  .box(1.55,.8,1.25,0,.5,-1.15,C.b,{tx:.9,tz:.9})                // engine bay
  .box(1.2,.08,.85,0,.93,-1.15,C.dk,{k:4})
  .cyl(.36,.4,.2,.36,1.12,.05,C.c,{seg:12,k:1}).cyl(.28,.28,.08,.36,1.25,.05,C.b,{seg:12,k:1}).box(.1,.06,.3,.36,1.32,.05,C.dk,{k:0})
  .box(.42,.08,.5,-.38,1.06,.2,C.b,{k:1}).box(.22,.2,.16,-.4,1.15,.45,C.m,{k:2}).box(.14,.1,.05,-.4,1.17,.54,0x9ed4d0,{k:3})
  .cyl(.2,.2,1.35,0,.32,-1.95,C.d,{ax:'x'}).cyl(.2,.2,1.35,0,.74,-1.92,C.c,{ax:'x',k:1});
 for(const s of[-1,1]){b.cyl(.13,.15,.95,s*.6,1.25,-1.5,C.m,{rx:-.12}).cyl(.17,.17,.12,s*.6,1.72,-1.56,C.dk,{rx:-.12}).cyl(.17,.17,.1,s*.6,1.12,-1.48,C.dk)
  .box(.12,.5,.06,s*.35,.53,-2.14,C.m,{k:0}).rod(s*.8,1.0,.9,s*.8,1.22,.5,.025,C.dk).rod(s*.8,1.22,.5,s*.8,1.22,-.4,.025,C.dk)
  .box(.1,.36,.7,s*.92,.5,-1.05,C.d,{k:1})}
 b.box(.62,.3,.36,-.3,1.1,-.62,C.w,{k:6}).cyl(.15,.15,.95,.0,1.12,-.45,0xb7a681,{ax:'x',k:6}).box(.36,.26,.3,.48,1.1,-.75,C.d,{k:1})
  .rod(-.75,1.0,-.75,-.92,2.7,-.95,.028,C.dk).rod(.78,1.,-.5,.86,1.9,-.6,.024,C.dk)
  .box(.5,.04,.12,0,1.05,.75,C.x,{k:0}).box(.5,.04,.12,0,1.05,.52,C.x,{k:0});
 const hull=part(M,'hull','車體',400,60,M.tur,b,{main:true});hull.meshes.push(pel);pel.userData.part=hull;pel.material=hull.m;
 // 大型引擎：增壓器與中冷器（增壓）或加高的引擎艙（重型）佔掉背部，排氣管跟著加粗加高；算在車體上
 if(eng!='std'){const H=eng=='heavy',b=new B();
  b.box(H?1.5:1.1,H?.75:.45,H?1.35:.9,0,1.05+(H?.36:.2),-.95,C.b,{tx:.9,tz:.9}).box(H?1.3:.9,.07,H?1.1:.7,0,1.05+(H?.75:.44),-.95,C.dk,{k:4});
  for(let i=0;i<(H?5:3);i++)b.box(.04,H?.5:.3,H?1.1:.7,(i-(H?2:1))*.22,1.05+(H?.36:.2),-1.66+(H?0:.2),C.dk,{k:0});
  if(!H)b.cyl(.2,.2,.42,-.32,1.36,-.6,C.c,{ax:'x',seg:12,k:1}).cyl(.1,.1,.3,-.02,1.36,-.6,C.m,{ax:'x',seg:8});
  for(const s of[-1,1])b.cyl(H?.16:.13,H?.18:.15,H?1.5:1.15,s*.62,(H?1.55:1.4),-1.5,C.m,{rx:-.12}).cyl(H?.2:.17,H?.2:.17,.12,s*.62,H?2.3:1.98,-1.58,C.dk,{rx:-.12});
  const g=b.mesh(hull.m);M.tur.add(g);hull.meshes.push(g);g.userData.part=hull;M.exh=H?2.36:2.04}
 // weapon slots: right arm (-x) keeps the key 'cannon', left arm (+x) the key 'gat'; any weapon fits either arm (mirrored)
 M.arm=hold(M.tur,0,.62,.1);M.barrel=new T.Group();M.blx=[];M.slots=[];
 for(const side of['R','L']){const w0=arms[side],lg=w0=='c88',w=lg?'can':w0,key=side=='R'?'cannon':'gat',nat=w=='can'||ARM2[w]?'R':w=='gat'?'L':side;let par=M.arm;if(nat!=side){par=new T.Group();par.scale.x=-1;M.arm.add(par)}
  const S={side,w,key,par,recoil:0,cd:0,spin:0,l:lg};M.slots.push(S);const lb=(side=='R'?'右臂':'左臂')+(lg?'88 長砲':({can:'主砲',gat:'旋轉機砲',rkt:'火箭莢艙'})[w]);let b;
  if(lg){b=new B();b.cyl(.38,.38,.56,-1.14,0,0,C.d,{ax:'x'}).box(.72,.74,1.95,-1.42,0,-.07,C.a,{tx:.85}).box(.52,.4,.6,-1.42,0,-1.3,C.m,{k:2}).box(.5,.36,.32,-1.42,-.1,-1.78,C.dk,{k:0}).box(.3,.16,.6,-1.42,.48,-.3,C.b);for(const y of[-.48,.4])b.cyl(.17,.17,1.25,-1.37,y,.48,C.m,{ax:'z'});
   const p=part(M,key,lb,170,44,par,b);M.blx.push([p.mesh,'p_c88']);
   b=new B();b.cyl(.21,.25,1.0,-1.42,.06,1.1,C.b,{ax:'z',k:1}).cyl(.15,.17,1.0,-1.42,.06,2.1,C.m,{ax:'z'}).cyl(.13,.15,1.8,-1.42,.06,3.5,C.m,{ax:'z'}).cyl(.2,.2,.14,-1.42,.06,2.66,C.dk,{ax:'z'}).cyl(.25,.25,.6,-1.42,.06,4.6,C.m,{ax:'z',seg:8}).box(.6,.16,.18,-1.42,.06,4.55,C.dk,{k:0}).box(.6,.16,.18,-1.42,.06,4.8,C.dk,{k:0});
   S.barrel=b.mesh(p.m);par.add(S.barrel);p.meshes.push(S.barrel);S.barrel.userData.part=p;M.blx.push([S.barrel,'p_b88']);S.muz=hold(S.barrel,-1.42,.06,4.95);S.eject=v3(-1.85,.35,-.6)}
  else if(w=='can'){b=new B();b.cyl(.34,.34,.5,-1.12,0,0,C.d,{ax:'x'}).box(.62,.62,1.35,-1.42,0,.05,C.a,{tx:.85}).box(.5,.3,.6,-1.42,.02,-.85,C.m,{k:2}).box(.3,.14,.5,-1.42,.4,-.2,C.b).cyl(.17,.17,.7,-1.42,-.4,.4,C.m,{ax:'z'});
   const p=part(M,key,lb,150,40,par,b);M.blx.push([p.mesh,'p_cannon']);
   b=new B();b.cyl(.15,.2,1.4,-1.42,.04,1.3,C.b,{ax:'z',k:1}).cyl(.115,.13,1.2,-1.42,.04,2.4,C.m,{ax:'z'}).cyl(.2,.2,.16,-1.42,.04,1.95,C.dk,{ax:'z'}).cyl(.22,.22,.42,-1.42,.04,3.05,C.m,{ax:'z',seg:8}).box(.5,.14,.16,-1.42,.04,3.02,C.dk,{k:0});
   S.barrel=b.mesh(p.m);par.add(S.barrel);p.meshes.push(S.barrel);S.barrel.userData.part=p;M.blx.push([S.barrel,'p_barrel']);S.muz=hold(S.barrel,-1.42,.04,3.35);S.eject=v3(-1.8,.3,-.4)}
  else if(w=='gat'){b=new B();b.cyl(.34,.34,.5,1.12,0,0,C.d,{ax:'x'}).box(.6,.58,1,1.42,0,-.02,C.a,{tx:.85}).cyl(.36,.36,.55,1.42,-.02,-.78,C.b,{ax:'z',k:1,seg:12}).box(.2,.5,.3,1.12,.3,-.5,0xb08a3e,{k:4,rz:.5}).cyl(.27,.27,.3,1.42,.02,.62,C.dk,{ax:'z',seg:12});
   const p=part(M,key,lb,110,30,par,b);M.blx.push([p.mesh,'p_gat']);
   b=new B();for(let i=0;i<6;i++){const a=i/6*PI*2;b.cyl(.052,.052,1.75,Math.cos(a)*.16,Math.sin(a)*.16,.85,i%2?C.m:C.dk,{ax:'z',seg:5,k:0})}for(const z of[.35,1,1.6])b.cyl(.24,.24,.09,0,0,z,C.dk,{ax:'z',seg:12,k:0});
   S.rot=b.mesh(p.m);S.rot.position.set(1.42,.02,.75);par.add(S.rot);p.meshes.push(S.rot);S.rot.userData.part=p;M.blx.push([S.rot,'p_rot']);S.muz=hold(par,1.42,.02,2.7);S.eject=v3(1.75,.1,-.1)}
  else if(ARM2[w]){const d=ARM2[w];S.lb=d.n;b=new B();d.b(b.cyl(.34,.34,.5,-1.12,0,0,C.d,{ax:'x'}),C);const p=part(M,key,(side=='R'?'右臂':'左臂')+d.n,d.hp,d.ar,par,b);M.blx.push([p.mesh,d.k]);
   b=new B();d.t(b,C);S.barrel=b.mesh(p.m);par.add(S.barrel);p.meshes.push(S.barrel);S.barrel.userData.part=p;M.blx.push([S.barrel,d.kt]);S.muz=hold(S.barrel,...d.muz);S.eject=d.ej?v3(...d.ej):null;
   if(d.r){b=new B();d.r(b,C);S.drum=b.mesh(p.m);S.drum.position.set(...d.ro);par.add(S.drum);p.meshes.push(S.drum);S.drum.userData.part=p;M.blx.push([S.drum,d.kr])}}
  else{const x=side=='R'?-1.42:1.42;b=new B();b.cyl(.3,.3,.5,x*.79,0,0,C.d,{ax:'x'});const p=part(M,key,lb,100,24,par,b);M.blx.push([p.mesh,'p_rkm'+side]);
   const g=hold(par,x,.05,.35);g.scale.setScalar(.85);b=new B();b.box(.64,.74,2.0,0,.03,.05,C.a,{tx:.92,tz:.95});for(let i=0;i<6;i++){const xx=(i%3-1)*.17,y=i<3?.2:-.15;b.cyl(.085,.085,.08,xx,y,1.06,C.dk,{ax:'z',seg:8,k:0});b.cyl(.06,.01,.16,xx,y,.98,i%2?0xe7604a:0xb08a3e,{ax:'z',seg:6,k:4})}b.box(.6,.6,.04,0,.02,-.99,C.b,{k:1});
   const pod=b.mesh(p.m);g.add(pod);p.meshes.push(pod);pod.userData.part=p;M.blx.push([pod,'u_pod']);S.muz=hold(g,0,.02,1.15);S.eject=null}
  // 砲耳軸：抬高砲管時整把武器沿著它往外滑，讓後膛、彈鼓避開大腿（Godot 版 scripts/units/gun_slide.gd；舊網頁版不會滑，軸藏在車體和臂座裡）
  {const s=side=='R'?-1:1,p=M.parts[key],g=new B().cyl(.2,.2,1.08,0,0,0,C.x,{ax:'x'}).mesh(p.m);g.position.x=s*.56;M.arm.add(g);p.meshes.push(g);g.userData.part=p;M.blx.push([g,'p_shaft'])}
  // 手臂種類（主人 2026-12-17）：重型臂多一組雙液壓俯仰缸與補強托架，輕型臂是打孔減重的細托架；算在該臂的武器部位上，一起被打掉
  const ak=at[side]||'std';if(ak!='std'){const s=side=='R'?-1:1,H=ak=='heavy',p=M.parts[key];b=new B();
   if(H){b.cyl(.5,.5,.26,s*.91,0,0,C.d,{ax:'x',seg:14}).box(.34,.22,1.1,s*.98,-.42,-.15,C.b,{k:1});for(const z of[-.45,.15])b.cyl(.07,.07,.75,s*1.1,-.4,z+.1,C.m,{ax:'z'})}
   else b.cyl(.33,.33,.16,s*.92,0,0,C.d,{ax:'x',seg:12}).box(.08,.2,.95,s*.92,-.32,-.05,C.a,{k:1});
   const g=b.mesh(p.m);M.arm.add(g);p.meshes.push(g);g.userData.part=p;M.blx.push([g,'p_sh'+(H?'H':'L')+side])}}
 // plates: the side shields bolt onto the arm receivers and go with them
 for(const s of[-1,1]){b=new B();b.box(.12,.85,1.15,0,0,0,s>0?C.c:C.a,{tz:.75}).box(.05,.5,.16,s*.08,.02,0,C.x,{k:0}).box(.3,.1,.8,-s*.12,.36,0,C.m,{k:2});
  const g=hold(M.arm,s*1.88,.13,-.15);g.rotation.z=s*.1;part(M,s>0?'plL':'plR',s>0?'左側裝甲':'右側裝甲',90,45,g,b,{kind:'plate',ax:'x'})}
 b=new B();b.box(1.35,.62,.12,0,0,0,C.c,{tx:.85}).box(.16,.5,.04,-.3,0,.08,C.x,{k:0}).box(.3,.12,.05,.35,.05,.08,C.x,{k:0});
 {const g=hold(M.tur,0,.28,1.5);g.rotation.x=-.3;part(M,'plF','前裝甲',120,80,g,b,{kind:'plate',ax:'z'})}
 // 加掛裝甲（主人 2026-12-17「只加在想防的方向，省重量」）：用支撐柱隔開的外層鋼板，算在該方向的裝甲板上
 const adP=(k,key,bb)=>{const p=M.parts[k],m=bb.mesh(p.m);p.mesh.parent.add(m);p.meshes.push(m);m.userData.part=p;M.blx.push([m,key]);p.ad=true};
 if(ad=='front'||ad=='both')adP('plF','p_adF',new B().box(1.5,.72,.09,0,0,.2,C.c,{k:1}).box(1.52,.08,.14,0,.36,.2,C.a));
 if(ad=='side'||ad=='both')for(const s of[-1,1])adP(s>0?'plL':'plR','p_adS'+(s>0?'L':'R'),new B().box(.08,.95,1.35,s*.17,0,0,s>0?C.c:C.a,{k:1}).box(.12,.08,1.37,s*.17,.47,0,C.b));
 // legs
 for(const s of[-1,1]){
  const up=new B();up.box(.46,1.35,.62,0,-.6,0,C.a,{tx:.9,tz:.75}).cyl(.3,.3,.56,0,0,0,C.m,{ax:'x'}).cyl(.09,.09,1,0,-.62,-.42,C.x,{k:2}).box(.14,.9,.2,s*.26,-.6,0,C.b);
  const lo=new B();lo.cyl(.27,.27,.6,0,0,0,C.dk,{ax:'x'}).box(.34,1.45,.36,0,-.74,0,C.b,{tx:1.1,tz:1.25}).box(.44,.8,.12,0,-.55,.24,C.c,{tx:1.1}).cyl(.07,.07,1,0,-.75,-.28,C.x);
  const ft=new B();ft.cyl(.2,.2,.5,0,.36,0,C.dk,{ax:'x'}).box(.6,.26,.7,0,.16,0,C.b,{tx:.7,tz:.6});for(const t of[-1,1])ft.box(.24,.2,.75,t*.2,.1,.55,C.m,{ry:t*.2,tz:.6,k:2});ft.box(.26,.2,.5,0,.1,-.5,C.m,{k:2});
  leg(M,scene,s>0?'legL':'legR',s>0?'左腿':'右腿',s,{up,lo,ft,hp:160,ar:45,hip:new T.Vector3(s*1.12,-.02,0),home:new T.Vector3(s*1.18,0,.05),l1:1.3,l2:1.5,ank:.36,pole:[0,.1,-1],grp:s>0?0:1})}
 if(back===true||back=='msl')podPair(M,C,M.tur,.6,1.5,-.6,70,'背部飛彈',true);
 if(back=='rep'||back=='amm'){const g=hold(M.tur,0,1.25,-.85),b=new B(),R=back=='rep';b.box(1.1,.62,.62,0,0,0,R?C.b:C.d,{tx:.92,tz:.9}).box(1.14,.08,.66,0,.33,0,C.dk,{k:0});for(const s of[-1,1])b.box(.06,.7,.68,s*.4,0,0,C.dk,{k:0}).box(.14,.1,.08,s*.25,.12,.33,C.m,{k:2});
  if(R)b.box(.3,.22,.04,0,.05,.32,C.x,{k:0}).box(.08,.18,.05,0,.05,.34,0xc0392b,{k:3}).box(.18,.06,.05,0,.05,.34,0xc0392b,{k:3});else b.box(.5,.1,.04,0,.08,.32,0xb08a3e,{k:4});
  part(M,'pack',R?'維修背包':'彈藥背包',60,15,g,b,{nobl:true})}
 if(back=='mrl'){const g=hold(M.tur,0,1.94,-.66);g.rotation.x=-.3;const b=new B();b.box(1.28,.82,1.3,0,0,0,C.b);part(M,'mrl','多管火箭',100,16,g,b,{bk:'p_mrl'});M.muzR=hold(g,0,0,.66);
  const p=M.parts.mrl,f=new B().box(1.2,.1,.12,0,1.42,-.6,C.d).box(.1,.5,.12,.7,1.1,-.7,C.d).box(.1,.5,.12,-.7,1.1,-.58,C.d).mesh(p.m);M.tur.add(f);p.meshes.push(f);f.userData.part=p;M.blx.push([f,'p_mrm']);
  const k=new B().box(1.1,.7,.1,0,0,.66,C.d).mesh(p.m);g.add(k);p.meshes.push(k);k.userData.part=p;M.blx.push([k,'p_mrr'])}
 if(back=='how'){const g=hold(M.tur,0,1.62,-.75);g.rotation.x=-.75;const b=new B();b.box(.7,.12,.6,0,-.28,-.1,C.d).cyl(.14,.14,2.1,0,.08,.55,C.b,{ax:'z',seg:10}).box(.26,.3,.5,.42,-.15,-.15,C.c);part(M,'how','背掛曲射砲',90,20,g,b,{bk:'p_how'});M.muzH=hold(g,0,.08,1.62)}
 return M}

/* enemy: four-legged siege crab */
export function enemy(scene,C,name,kind='',o={}){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:2.25,name,C,kind};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();
 b.box(2.7,.7,4.1,0,-.28,0,C.d,{tx:1.12,tz:1.05}).box(3.05,.62,4.2,0,.36,0,C.a,{tx:.82,tz:.9})
  .box(2.5,.5,.6,0,.2,2.2,C.a,{rx:-.5}).box(.5,.22,.3,.85,.48,2.15,C.m,{k:2}).box(.3,.1,.06,.85,.5,2.33,0xff3b28,{k:3})
  .box(1.1,.08,.7,-.5,.7,1.35,C.b).box(.5,.1,.5,.75,.72,1.35,C.c);
 for(const s of[-1,1]){b.box(.5,.34,2.4,s*1.36,.62,-.1,C.b,{tx:.8}).cyl(.17,.17,.16,s*1.1,.46,2.3,C.x,{ax:'z',k:0}).rod(s*1.3,.8,1.2,s*1.3,1.0,.9,.03,C.dk).rod(s*1.3,1.0,.9,s*1.3,1.0,-.9,.03,C.dk);
  for(const z of[-1.5,1.5])b.cyl(.5,.5,.5,s*1.5,-.2,z,C.m,{k:1,seg:10}).cyl(.3,.3,.7,s*1.5,-.15,z,C.dk)}
 b.box(.7,.26,.5,-1.36,.9,-.6,C.w,{k:6}).cyl(.15,.15,1,1.36,.92,-.3,0xb3a27e,{ax:'z',k:6}).box(.45,.3,.6,1.36,.9,.75,C.d);
 for(let i=0;i<4;i++)b.box(.3,.1,.34,-.45+i*.3,.42,2.36,C.m,{rx:-.5,k:2});
 const hull=part(M,'hull','車體',kind=='u'?430:620,kind=='u'?70:95,M.body,b,{main:true});
 // engine
 b=new B();const E=hold(M.body,0,.55,-1.85);
 b.cyl(.62,.62,1.9,0,.18,-.25,C.b,{ax:'x',k:1,seg:12}).cyl(.66,.66,.14,-.55,.18,-.25,C.m,{ax:'x',seg:12}).cyl(.66,.66,.14,.55,.18,-.25,C.m,{ax:'x',seg:12})
  .box(1.5,.6,.5,0,-.1,-.75,C.dk,{k:4}).cyl(.2,.2,.1,0,.2,-.9,0xd8c9a0,{ax:'z',k:0}).box(2.1,.2,.9,0,-.4,-.4,C.d);
 for(const s of[-1,1])b.cyl(.15,.2,1.5,s*.62,1.1,-.35,C.m,{rx:-.1}).cyl(.22,.22,.16,s*.62,1.82,-.42,C.dk,{rx:-.1}).cyl(.21,.21,.1,s*.62,1.25,-.37,0xb08a3e,{rx:-.1}).rod(s*.95,.2,-.25,s*.95,-.4,.4,.08,0x9a6b3c);
 part(M,'eng','引擎',120,18,E,b);
 // turret
 M.tur=hold(M.body,0,.72,.15);
 if(kind=='u'){undertaker(M,C);M.exh=[[.75,1.9,-2.3]]}else stdTurret(M,C);
 if(o.msl)podPair(M,C,M.tur,1.3,1.0,-.75,60,'肩飛彈');
 if(o.how){M.how=true;const g=hold(M.tur,0,1.25,-1.05);g.rotation.x=-.7;const b=new B();b.box(1.1,.18,1,0,-.35,-.2,C.d).box(.5,.42,1.2,0,.1,.1,C.b).cyl(.13,.16,2.0,0,.12,1.6,C.m,{ax:'z',seg:10}).box(.44,.4,.45,0,.12,-.6,C.dk);part(M,'how','背掛榴彈砲',110,25,g,b,{bk:'b_how'});M.muzH=hold(g,0,.12,2.9)}
 // hull mg
 M.mgH=hold(M.body,-.8,.42,2.25);b=new B();b.sph(.22,0,0,0,C.m,{k:2}).cyl(.05,.05,.7,0,0,.45,C.dk,{ax:'z',seg:6}).cyl(.08,.08,.3,0,0,.3,C.m,{ax:'z',seg:6});
 part(M,'mg','前機槍',35,15,M.mgH,b);M.muz2=hold(M.mgH,0,0,.85);
 // plates
 for(const s of[-1,1]){b=new B();b.box(.12,1.05,2.1,0,0,0,C.c,{tz:.9}).box(.04,.3,.3,s*.08,.1,.5,C.x,{k:0}).box(.04,.5,.1,s*.08,-.1,-.4,C.x,{k:0}).box(.04,.5,.1,s*.08,-.1,-.65,C.x,{k:0});
  const g=hold(M.body,s*1.85,.28,0);g.rotation.z=s*.12;part(M,s>0?'plL':'plR',s>0?'左側裙板':'右側裙板',80,40,g,b,{kind:'plate',ax:'x'})}
 b=new B();b.box(1.9,.75,.14,0,0,0,C.c,{tx:.85}).box(.5,.1,.04,-.5,.1,.09,C.x,{k:0}).box(.5,.1,.04,-.5,-.1,.09,C.x,{k:0}).box(.12,.12,.06,.7,.25,.09,C.m,{k:0}).box(.12,.12,.06,.7,-.25,.09,C.m,{k:0});
 {const g=hold(M.body,.25,.12,2.62);g.rotation.x=-.45;part(M,'plF','首上裝甲',130,90,g,b,{kind:'plate',ax:'z'})}
 // 第三代送葬者：新版中空涵道浮升扇＋獨立五葉旋轉槳盤取代四條腿
 if(kind=='u'){M.hover=true;M.bodyH=2.5;M.body.position.y=2.5;M.rots=[];const fn={'1,1':['LF','左前浮升扇'],'-1,1':['RF','右前浮升扇'],'1,-1':['LB','左後浮升扇'],'-1,-1':['RB','右後浮升扇']};
  for(const z of[1,-1])for(const s of[-1,1]){const[k,l]=fn[s+','+z],g=hold(M.body,s*2.43,-.58,z*1.66);b=new B();
   b.cyl(.66,.7,.46,0,0,0,C.d,{seg:14,k:1}).cyl(.72,.72,.08,0,.22,0,C.m,{seg:14,k:2});
   const p=part(M,'fan'+k,l,70,22,g,b,{kind:'fan',ax:'y',bk:s>0?'ub_fanL':'ub_fanR'});p.z=z;p.side=s;
   const rg=hold(g,0,0,0),rm=new T.Mesh(blGeo('ub_rot',C),p.m);rm.scale.setScalar(2);rm.layers.enable(1);rm.raycast=()=>{};rg.add(rm);p.meshes.push(rm);
   M.rots.push({g:rg,dir:s*z,p})}
  return M}
 // legs
 const nm={'1,1':['LF','左前腿'],'-1,1':['RF','右前腿'],'1,-1':['LB','左後腿'],'-1,-1':['RB','右後腿']};
 for(const z of[1,-1])for(const s of[-1,1]){const[k,l]=nm[s+','+z];
  const up=new B();up.cyl(.34,.34,.6,0,0,0,C.dk,{ax:'x'}).box(.55,1.35,.55,0,-.68,0,C.b,{tx:1.1}).cyl(.09,.09,1.1,.2,-.65,.36,C.x).box(.3,.5,.1,-.1,-.7,.32,C.d);
  const lo=new B();lo.cyl(.36,.36,.66,0,0,0,C.m,{ax:'x'}).box(.46,2,.46,0,-1,0,C.d,{tx:1.2,tz:1.3}).cyl(.08,.08,1.3,-.16,-.95,-.32,C.x).cyl(.2,.2,.3,0,-1.75,0,C.m);
  const ft=new B();ft.cyl(.45,.62,.28,0,.14,0,C.m,{seg:8}).cyl(.26,.3,.24,0,.36,0,C.dk);for(let i=0;i<3;i++)ft.box(.26,.16,.4,Math.sin(i*2.1)*.55,.08,Math.cos(i*2.1)*.55,C.dk,{ry:i*2.1,k:0});
  const L=leg(M,scene,'leg'+k,l,s,{up,lo,ft,hp:115,ar:20,hip:new T.Vector3(s*1.55,-.1,z*1.5),home:new T.Vector3(s*2.75,0,z*2.35),l1:1.45,l2:2.05,ank:.35,pole:[s*.75,1,z*.45],grp:s*z>0?0:1});L.z=z;
  b=new B();b.box(1.12,1.55,.13,0,0,0,C.a,{tx:.8}).box(.9,.4,.12,0,.88,-.14,C.c,{rx:-.5}).box(.4,.1,.04,0,.2,.08,C.x,{k:0}).box(.12,.3,.5,0,.2,-.22,C.m,{k:2});
  const g=hold(L.lo,0,-.72,.52);part(M,'sh'+k,l+'護盾',70,42,g,b,{kind:'plate',ax:'z'})}
 return M}

// AI 控制的痕跡：只放在合理的位置，少量。觀測鏡前端換成一顆紅色鏡片（原本是橫桿測距儀的已改成圓頂感測罩，自帶紅色鏡片窗，不另加）；守墓人砲塔頂一個小感測罩；碉堡屋頂一根通訊天線；四聯機槍不加
export function eyes(M){if(M.eyes||'szcem'.includes(M.kind||'-'))return;const R=0xff3b28,DK=0x23201c,b=new B(),kind=M.kind||'';
 const vs=p=>{const a=p.mesh.geometry.attributes.position.array,o=[];for(let i=0;i<a.length;i+=3)o.push([a[i],a[i+1],a[i+2]]);return o},q=(arr,t)=>{const s=[...arr].sort((x,y)=>x-y);return s[Math.min(s.length-1,Math.floor(t*s.length))]};
 let p;
 if(M.parts.opt&&!M.parts.opt.label.includes('圓頂')){p=M.parts.opt;const v=vs(p),zf=q(v.map(a=>a[2]),.97),fr=v.filter(a=>a[2]>zf-.12),y=q(fr.map(a=>a[1]),.5),x=q(fr.map(a=>a[0]),.5);
  b.cyl(.075,.075,.05,x,y,zf+.02,DK,{ax:'z',seg:10,k:2}).cyl(.055,.055,.05,x,y,zf+.04,R,{ax:'z',seg:10,k:3})}
 else if(kind=='t'&&M.parts.tur){p=M.parts.tur;const v=vs(p),Z=v.map(a=>a[2]),zc=q(Z,.6),top=q(v.filter(a=>a[2]>zc-.3&&a[2]<zc+.3&&a[0]>.2&&a[0]<.8).map(a=>a[1]),.9);
  const x=.5,z=zc;b.box(.34,.2,.4,x,top+.1,z,0x4a4740,{tz:.85,k:1}).box(.36,.05,.44,x,top+.21,z,DK,{k:2}).cyl(.055,.055,.04,x,top+.1,z+.21,R,{ax:'z',seg:10,k:3})}
 else if(kind=='g'&&M.parts.hull){p=M.parts.hull;const v=vs(p),Y=v.map(a=>a[1]),top=q(Y,.96),zb=q(v.map(a=>a[2]),.25);
  b.rod(-.9,top-.1,zb,-.9,top+1.9,zb,.035,DK,{k:2}).rod(-1.15,top+1.55,zb,-.65,top+1.55,zb,.02,DK,{k:2}).box(.16,.2,.16,-.9,top+.05,zb,0x4a453c,{k:2}).sph(.05,-.9,top+1.95,zb,R,{k:3})}
 if(!p)return;const m=b.mesh(mat(M.obj,M.flag));m.raycast=()=>{};p.mesh.add(m);M.eyes=m}

// 圓頂感測罩本體：另外烘成 *_eye，放在觀測部位的群組裡、以圓頂中心為軸轉，會轉過來盯著玩家（game.js eyeTrack）
function eyeOn(M,g,key){M.eye=hold(g,0,0,0);const p=M.parts.opt,eg=new T.BufferGeometry();eg.setAttribute('position',new T.Float32BufferAttribute([0,0,0],3));eg.computeBoundingBox();eg.computeBoundingSphere();const em=new T.Mesh(eg,p.m);em.layers.enable(1);em.raycast=()=>{};M.eye.add(em);p.meshes.push(em);(M.blx=M.blx||[]).push([em,key]);M.look=[M.eye];M.eyeP='opt'}
/* a pair of small missile pods (same shape as the rocket walker's), scaled down, for a shoulder or back mount */
export function podPair(M,C,par,x,y,z,hp,lab,player){M.muzP=M.muzP||{};for(const sd of[-1,1]){const b=new B();
  if(player){b.box(.48,.6,1.0,0,0,0,C.a,{tx:.9}).box(.5,.62,.04,0,0,-.54,C.m,{k:1}).box(.16,.18,.3,0,-.36,0,C.dk);for(const yy of[-.17,0,.17])b.cyl(.06,.06,.08,0,yy,.5,0xb08a3e,{ax:'z',seg:8,k:2})}
  else{b.box(.56,.56,1.2,0,0,0,C.a,{tx:.95}).box(.56,.05,.3,0,.36,.72,C.c,{rx:-.9}).box(.2,.22,.36,0,-.36,-.1,C.m);for(const xx of[-.11,.11])for(const yy of[-.11,.11])b.cyl(.08,.08,.08,xx,yy,.58,xx*yy>0?0xe7604a:0xb08a3e,{ax:'z',seg:8,k:4})}
  const g=hold(par,sd*x,y,z);g.rotation.x=-.22;const k=sd>0?'podL':'podR';part(M,k,(sd>0?'左':'右')+lab,hp,18,g,b,{pod:true,bk:player?'p_msl':'s_pod'});M.muzP[k]=hold(g,0,0,player?.6:.7)}}
/* the gun turret shared by the crab and the tank */
function stdTurret(M,C){let b;
 b=new B();
 b.cyl(.95,1.05,.2,0,.06,0,C.m,{seg:14}).box(1.95,.85,2,0,.55,-.05,C.a,{tx:.75,tz:.78,sz:-.05}).box(1.5,.55,.75,0,.55,-1.25,C.b,{tx:.85}).box(1.2,.1,.5,0,.86,-1.25,C.d,{k:6})
  .cyl(.34,.38,.26,.4,1.08,-.25,C.c,{seg:12,k:1}).cyl(.27,.27,.07,.4,1.24,-.25,C.b,{seg:12,k:1}).box(.5,.07,.5,-.4,1.0,-.35,C.b)
  .rod(-.6,.95,-.7,-.75,2.6,-.95,.028,C.dk).box(.14,.5,.6,1,.5,.1,C.d).box(.14,.5,.6,-1,.5,.1,C.d)
  .box(.5,.05,.14,-.15,1.0,.45,C.x,{k:0}).box(.5,.05,.14,-.15,1.0,.18,C.x,{k:0});
 const tur=part(M,'tur','砲塔',200,70,M.tur,b);
 b=new B();b.cyl(.11,.13,.5,0,.2,0,C.m).box(.5,.26,.3,0,.5,.02,C.dk,{k:0}).box(.16,.12,.06,-.13,.5,.19,0xe7604a,{k:3}).box(.16,.12,.06,.13,.5,.19,0xe7604a,{k:3});
 {const g=hold(M.tur,-.42,.92,.3);part(M,'opt','觀測鏡',35,8,g,b)}
 M.arm=hold(M.tur,0,.55,.85);
 b=new B();b.cyl(.36,.36,1.1,0,0,0,C.d,{ax:'x'}).box(1.15,.72,.3,0,0,.25,C.c,{tx:.85,rx:-.08}).cyl(.2,.26,.8,0,0,.75,C.b,{ax:'z',k:1})
  .cyl(.14,.18,1.9,0,0,2,C.m,{ax:'z'}).cyl(.22,.22,.3,0,0,1.9,C.b,{ax:'z',k:1}).cyl(.24,.24,.4,0,0,3.05,C.m,{ax:'z',seg:8}).box(.6,.16,.16,0,0,3.05,C.dk,{k:0});
 const gun=part(M,'gun','主砲',110,30,M.arm,b);M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,3.35);
}
/* rocket walker: low turret, two rocket pods on a cradle; no gun */
function undertaker(M,C){
 let b=new B();
 b.cyl(.95,1.05,.16,0,.06,-.1,C.m,{seg:14}).box(1.95,.6,2.7,0,.38,-.2,C.a,{tx:.8,tz:.8}).box(1.5,.3,.5,0,.5,-1.7,C.w,{k:6}).cyl(.3,.34,.22,.38,.72,-.55,C.c,{seg:12,k:1}).box(.5,.06,.5,-.4,.72,-.5,C.b)
  .rod(-.7,.6,-1.1,-.86,2.7,-1.3,.028,C.dk).cyl(.09,.09,1.64,0,.55,.85,C.dk,{ax:'x'});
 for(const s of[-1,1])b.box(.26,.6,.85,s*.66,.55,.78,C.b,{tx:.9}).cyl(.22,.22,.2,s*.8,.55,.85,C.m,{ax:'x'});
 for(let i=0;i<4;i++)b.cyl(.07,.02,.2,-.66+i*.24,.78,-1.68,0xb08a3e,{k:4,seg:6});
 part(M,'tur','砲塔',190,60,M.tur,b);
 b=new B();b.cyl(.15,.15,.4,0,.2,0,C.m).box(.5,.26,.3,0,.45,.02,C.dk,{k:0}).box(.16,.12,.06,-.13,.45,.19,0xe7604a,{k:3}).box(.16,.12,.06,.13,.45,.19,0xe7604a,{k:3});
 {const g=hold(M.tur,-.42,.776,.28);part(M,'opt','圓頂感測罩',35,8,g,b,{bk:'ub_eye'});M.eye=g;M.look=[g];M.eyeP='opt'}
 M.arm=hold(M.tur,0,.55,.85);M.barrel=new T.Group();M.muzP={};
 for(const s of[-1,1]){b=new B();b.box(.64,.74,2.0,0,.03,.05,C.a,{tx:.92,tz:.95});for(let i=0;i<6;i++){const x=(i%3-1)*.17,y=i<3?.2:-.15;b.cyl(.085,.085,.08,x,y,1.06,C.dk,{ax:'z',seg:8,k:0});if(i!=4)b.cyl(.06,.01,.16,x,y,.98,i%2?0xe7604a:0xb08a3e,{ax:'z',seg:6,k:4})}
  b.box(.6,.6,.04,0,.02,-.99,C.b,{k:1}).box(.03,.08,.5,s*.33,.1,.3,C.x,{k:0});
  const g=hold(M.arm,s*1.10,.1,0);const k=s>0?'podL':'podR';part(M,k,s>0?'左火箭莢艙':'右火箭莢艙',80,22,g,b,{pod:true});M.muzP[k]=hold(g,0,0,1.1)}
}

/* tracked tank: body origin on the ground; tracks can be broken but stay on */
export function tank(scene,C,name,o={}){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:.02,name,C,kind:'t',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(3.5,.6,5.9,0,1.2,-.05,C.a,{tx:.97,tz:.95}).box(2.6,.55,.9,0,.95,2.75,C.a,{rx:.9}).box(2.0,.6,5.4,0,.55,0,C.d).box(.6,.08,.6,-.62,1.53,1.55,C.b).box(.56,.08,.58,.62,1.53,1.55,C.b)
  .box(.5,.36,.9,1.55,1.68,-1.6,C.d,{k:1}).box(.5,.36,.9,-1.55,1.68,-1.6,C.b,{k:1}).cyl(.16,.16,1.2,.65,1.68,-1.55,C.w,{ax:'z',k:6});
 for(const s of[-1,1])b.cyl(.15,.15,.12,s*1.25,1.18,2.55,0xd8c9a0,{ax:'z',k:3});
 part(M,'hull','車體',680,100,M.body,b,{main:true});
 b=new B();b.box(2.4,.1,1.5,0,1.52,-2.2,C.b).box(2.1,.05,1.1,0,1.58,-2.2,C.dk,{k:4});for(const s of[-1,1])b.cyl(.17,.17,.9,s*.75,1.05,-3.15,C.m,{ax:'x'});
 part(M,'eng','引擎',130,20,M.body,b);M.exh=[[.75,1.25,-3.3],[-.75,1.25,-3.3]];M.fireP=[0,1.7,-2.2];
 for(const s of[-1,1]){const g=hold(M.body,s*1.55,0,0);b=new B();b.box(.62,.95,6.2,0,.55,0,C.dk,{k:0,tz:.92});for(let i=0;i<6;i++)b.cyl(.36,.36,.6,0,.4,-2.15+i*.85,C.m,{ax:'x'});b.cyl(.4,.4,.56,0,.62,2.85,C.d,{ax:'x'});
   part(M,s>0?'trkL':'trkR',s>0?'左履帶':'右履帶',130,35,g,b,{kind:'track'});
   const k=hold(M.body,s*1.87,0,0);if(s<0)k.scale.x=-1;b=new B();b.box(.05,.55,4.6,0,.83,-.3,C.c,{k:1});part(M,s>0?'plL':'plR',s>0?'左側裙板':'右側裙板',70,30,k,b,{kind:'plate',ax:'x'})}
 M.tur=hold(M.body,0,1.5,.15);stdTurret(M,C);M.parts.gun.hp=M.parts.gun.max=130;
 if(o.msl)podPair(M,C,M.tur,1.3,.95,-.85,65,'飛彈莢艙');
 M.mgH=hold(M.body,.62,1.02,2.85);b=new B();b.sph(.22,0,0,0,C.m,{k:2}).cyl(.05,.05,.7,0,0,.45,C.dk,{ax:'z',seg:6}).cyl(.08,.08,.3,0,0,.3,C.m,{ax:'z',seg:6});
 part(M,'mg','前機槍',35,15,M.mgH,b);M.muz2=hold(M.mgH,0,0,.85);
 return M}
/* heavy casemate tank destroyer: fixed superstructure, ball mantlet with narrow traverse, very long gun */
export function destroyer(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:.02,name,C,kind:'t',heavy:true,big:true,cas:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(3.3,.62,7.0,0,1.15,0,C.a,{tx:.97,tz:.95}).box(2.2,.6,6.4,0,.6,0,C.d).box(2.7,1.3,4.0,0,2.0,.5,C.a,{tx:.8,tz:.85}).box(2.2,.06,2.4,0,2.7,.3,C.b);
 for(const s of[-1,1])b.box(.5,.34,1.0,s*1.62,1.2,-2.4,C.d,{k:1});
 part(M,'hull','車體與戰鬥室',820,115,M.body,b,{main:true,bk:'h_hull'});
 b=new B();b.box(1.5,.4,1.0,0,2.9,-1.16,C.b);
 part(M,'feed','自動裝填尾艙',95,24,M.body,b,{kind:'feed',bk:'h_feed'});
 b=new B();b.box(2.5,.1,1.9,0,1.5,-2.55,C.b);for(const s of[-1,1])b.cyl(.13,.13,1,s,2.0,-3.3,C.m);
 part(M,'eng','引擎',140,22,M.body,b,{bk:'h_eng'});M.exh=[[1,2.6,-3.3],[-1,2.6,-3.3]];M.fireP=[0,1.7,-2.5];
 for(const s of[-1,1]){const g=hold(M.body,s*1.6,0,0);b=new B();b.box(.72,.95,7.2,0,.55,0,C.dk,{k:0,tz:.92});for(let i=0;i<8;i++)b.cyl(.33,.33,.32,0,.38,-2.75+i*.78,C.m,{ax:'x'});
   part(M,s>0?'trkL':'trkR',s>0?'左履帶':'右履帶',150,40,g,b,{kind:'track',bk:'h_trk'});
   const k=hold(M.body,s*1.98,0,0);if(s<0)k.scale.x=-1;b=new B();b.box(.05,.62,6.6,0,.81,0,C.c,{k:1});part(M,s>0?'plL':'plR',s>0?'左側裙板':'右側裙板',80,35,k,b,{kind:'plate',ax:'x',bk:'h_skirt'})}
 M.tur=hold(M.body,0,1.85,2.45);b=new B();b.sph(.56,0,0,0,C.d,{k:1}).cyl(.68,.68,.2,0,0,-.25,C.b,{ax:'z',seg:14}).cyl(.23,.23,.5,0,0,.7,C.m,{ax:'z'});
 part(M,'tur','砲盾',280,110,M.tur,b,{bk:'h_mant'});
 M.arm=hold(M.tur,0,0,0);b=new B();b.cyl(.15,.2,5.6,0,0,3.4,C.b,{ax:'z'}).cyl(.24,.24,.6,0,0,6.5,C.dk,{ax:'z',seg:10});
 const gun=part(M,'gun','長砲管',170,30,M.arm,b,{bk:'h_gun'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,6.85);
 b=new B();b.cyl(.36,.42,.5,0,.25,0,C.dk);{const g=hold(M.body,-.3,2.74,-.2);part(M,'opt','圓頂感測罩',40,10,g,b,{bk:'h_opt'});eyeOn(M,g,'h_eye')}
 return M}
/* 第三代・窺伺者 偵察型：氣墊偵察艇。楔形艇身坐在橡膠氣墊裙上、艇尾導管風扇推進（打掉就趴窩），
   中段三節伸縮感測桅（標定時升起，打掉就不能標定），艇首小砲塔雙聯 20 公釐機砲。全部是獨立模型（scout.py）。 */
export function spaeher(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:.55,name,C,kind:'s',heavy:false,hover:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(2.6,.95,4.9,0,0,0,C.a,{tx:.9}).box(1.6,.3,.6,0,.6,-.75,C.d);
 part(M,'hull','艇身',240,30,M.body,b,{main:true,bk:'s_hull'});M.exh=[[.45,.95,-1.62]];M.fireP=[0,.6,-.6];
 const fg=hold(M.body,0,1.15,-2.0);b=new B();b.cyl(.95,.95,.8,0,0,0,C.a,{ax:'z',seg:12});
 const fp=part(M,'fan','導管風扇',70,15,fg,b,{kind:'fan',bk:'s_fan',crash:true,z:-1,side:0,ax:'z'});
 const pr=new T.Mesh(blGeo('s_prop',C),fp.m);pr.layers.enable(1);pr.raycast=()=>{};fp.mesh.add(pr);M.prop=pr;
 M.tur=hold(M.body,0,.5,1.2);b=new B();b.cyl(.5,.5,.42,0,.12,0,C.a,{seg:10});part(M,'tur','砲塔',90,25,M.tur,b,{bk:'s_tur'});
 M.arm=hold(M.tur,0,.15,.5);b=new B();b.box(.45,.16,1.35,0,0,.62,C.m);const gun=part(M,'gun','雙聯 20 公釐機砲',50,12,M.arm,b,{bk:'s_gun'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,1.35);
 M.mastG=hold(M.body,0,.9,-.75);b=new B();b.cyl(.13,.13,3.4,0,1.7,0,C.m,{seg:8}).box(.5,.4,.45,0,3.58,0,C.d);part(M,'opt','伸縮感測桅',45,10,M.mastG,b,{bk:'s_mast'});
 M.mastU=0;M.mastG.position.y=-1.55;M.head=hold(M.mastG,0,3.58,.25);
 return M}
/* 第一代・刺蝟 小型履帶自爆車（雜魚）：外形就是史實的 Sd.Kfz. 303b「Goliath」V 型，履帶包住低矮的裝甲殼、斜面車頭、車頂突起的進氣罩，炸藥在車頭艙裡面。
   接管後只多了斜面上一顆小感測鏡、車頂一根短天線，尾艙的電纜捲盤拆掉封死。成群衝到身邊自爆；履帶被打斷就趴窩報廢（igel.py，2027-01-01 第三版） */
export function igel(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:.42,name,C,kind:'z',heavy:false};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 // 命中方塊照外形：中央車殼、圓收的車頭、尾艙、左右側箱、尾端鋼管架；原點離地 .42。天線太細，不算命中，鎖定點才會落在感測鏡上
 let b=new B();b.box(.57,.45,1.36,0,.01,-.13,C.a).box(.57,.34,.4,0,-.03,.74,C.a).box(.2,.33,.77,.39,-.055,-.15,C.b).box(.2,.33,.77,-.39,-.055,-.15,C.b).box(1.05,.1,.05,0,-.005,-1.01,C.m);
 part(M,'hull','車體（炸藥艙）',40,8,M.body,b,{main:true,bk:'z_hub'});M.exh=[[-.468,.097,-.29]];M.fireP=[0,.26,0];
 b=new B();b.box(.58,.03,.86,0,.25,.12,C.a).box(.46,.07,.52,0,.29,.27,C.c).box(.17,.15,.515,.43,.095,.04,C.c).box(.17,.15,.515,-.43,.095,.04,C.b);part(M,'eng','引擎艙',26,5,M.body,b,{bk:'z_eng'});
 for(const[k,l,s]of[['whlL','左履帶',1],['whlR','右履帶',-1]]){b=new B();b.box(.235,.62,.9,s*.4285,-.09,.04,C.dk).box(.235,.3,.36,s*.4285,-.03,.77,C.dk).box(.235,.34,.38,s*.4285,-.17,-.75,C.dk).box(.235,.2,.24,s*.4285,.07,-.5,C.dk);part(M,k,l,30,6,M.body,b,{bk:'z_'+k})}
 b=new B();b.box(.12,.1,.14,.115,.2,.72,C.c);part(M,'eye','感測鏡',12,2,M.body,b,{bk:'z_eye'});
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
/* 第三代・指揮者 三足指揮機：三條液壓腿撐起裝甲指揮艙（離地約 4 公尺），後段柴油發電機組供電，艙頂旋轉雷達陣列連結整個小隊，
   艙底吊自衛雙聯機槍塔。活著時小隊更準、射得更快；雷達被打掉就斷開指揮鏈；本體被擊毀小隊陷入混亂（commander.py）。 */
/* 第三代・胡蜂 共軸攻擊直升機（空中襲擊）：細長裝甲機身沒有座艙玻璃，機頂共軸雙層旋翼、機尾導管推進風扇，
   短翼掛兩具火箭莢艙，機鼻下方雙聯 30 公釐機砲塔；機鼻沒有往前伸的天線，敵我識別是背脊上兩片低矮的天線片。在 13 公尺高度繞著你飛、找機會低空掃射；打掉旋翼就墜毀（hornet.py）。 */
/* 導彈基地（第三代 AI 原生）：導彈井（井蓋翻開、導彈升起再發射，升起時打導彈會殉爆）與雷達站（旋轉天線，活著時導彈更準更快）（silo.py） */
export const MBASE=[140,140];
export function silo(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'o',heavy:true,loaded:true,dA:0,rise:0};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();b.cyl(3.4,3.4,.7,0,.35,0,C.c,{seg:16});part(M,'hull','導彈井',900,80,M.body,b,{main:true,bk:'o_silo'});M.exh=[];M.fireP=[0,.8,0];
 const hm=M.parts.hull.mesh,dg=blGeo('o_door',C);M.doors=[];for(const s of[1,-1]){const pv=new T.Group();pv.position.set(s*2.4,.85,0);pv.rotation.y=s>0?0:Math.PI;hm.add(pv);const d=new T.Mesh(dg,M.parts.hull.m);d.layers.enable(1);d.raycast=()=>{};pv.add(d);M.doors.push(d)}
 M.rk=hold(M.body,0,-5,0);b=new B();b.cyl(.75,.75,9,0,0,0,C.c,{seg:10});const p=part(M,'msl','彈道導彈',70,10,M.rk,b,{bk:'o_rkt',ammo:true});p.mesh.visible=false;p.mesh.raycast=()=>{};M.muzR=hold(p.mesh,0,4.7,0);
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
export function radar(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'j',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();b.box(2.6,6,2.6,0,3,0,C.d);part(M,'hull','雷達塔',380,35,M.body,b,{main:true,bk:'j_mast'});M.exh=[];M.fireP=[0,2,0];
 M.antG=hold(M.body,0,7.05,0);const ag=hold(M.antG,0,0,0);ag.rotation.x=-.3;b=new B();b.cyl(2.1,2.1,.8,0,0,.4,C.c,{ax:'z',seg:12});part(M,'ant','雷達天線',110,15,ag,b,{bk:'j_dish'});
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
/* 武裝導彈列車 Panzerzug（第一代・接管兵器改裝）：機關車、砲車、導彈車、防空車沿南部鐵道移動；車站旁兩座燃料庫（train.py） */
export const railZ=x=>-150+14*Math.sin(x*.011+.5);
export const RAIL=(()=>{const a=[];let s=0,px=-182,pz=railZ(-182);for(let x=-182;x<=182;x+=2){const z=railZ(x);s+=Math.hypot(x-px,z-pz);a.push([x,z,s]);px=x;pz=z}return a})(),RLEN=RAIL[RAIL.length-1][2];
export function railAt(s){s=Math.max(0,Math.min(RLEN,s));let i=Math.min(RAIL.length-2,Math.max(0,Math.floor(s/RLEN*(RAIL.length-1))));while(i>0&&RAIL[i][2]>s)i--;while(i<RAIL.length-2&&RAIL[i+1][2]<s)i++;const a=RAIL[i],b=RAIL[i+1],t=(s-a[2])/Math.max(1e-6,b[2]-a[2]);return[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,Math.atan2(b[0]-a[0],b[1]-a[1])]}
export function railProj(x,z){let b=0,bd=1e9;for(const p of RAIL){const d=(p[0]-x)**2+(p[1]-z)**2;if(d<bd){bd=d;b=p[2]}}return b}
export const DEPOT=[[6,-126],[32,-127]];
export function zugCar(scene,C,name,sub){                      // 模型在 pzug.py；exact＝Godot 版直接用模型本身判定命中，這裡的方塊只給舊網頁版用
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'r',sub,heavy:true,loaded:true,exact:true,bogie:sub=='L'?1.9:2.95};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);let b;
 if(sub=='L'){b=new B();b.box(2.9,1.6,9.4,0,1.15,0,C.a).box(2,1,4.1,0,2.4,2.4,C.a).box(2.8,1.7,3.4,0,2.75,-1.05,C.a).box(2,.7,1.8,0,2.25,-3.5,C.a);part(M,'hull','機關車',700,70,M.body,b,{main:true,bk:'r_loco'});M.exh=[[.42,3.8,1.18],[-.42,3.8,1.18]];M.fireP=[0,2.9,2.2];
  M.tur=hold(M.body,0,3.66,-1.3);b=new B();b.cyl(.6,.6,.55,0,.25,0,C.b,{seg:10});part(M,'tur','機槍塔',70,30,M.tur,b,{bk:'r_ltur'});
  M.arm=hold(M.tur,0,.26,.5);b=new B();b.box(.16,.16,.9,0,0,.45,C.dk);const g=part(M,'gun','機槍',30,10,M.arm,b,{bk:'r_lgun'});M.barrel=g.mesh;M.muz=hold(g.mesh,0,0,.98);return M}
 b=new B();if(sub=='G')b.box(3,1.7,9.5,0,1.25,0,C.a).box(2.2,.45,2.8,0,2.33,-.75,C.b).box(1.9,.4,1.6,0,2.32,-3.4,C.a);else if(sub=='F')b.box(2.8,1.2,9.5,0,1.05,0,C.a).cyl(1.5,1.55,.7,0,1.85,0,C.a,{seg:8}).box(1.9,.5,1.3,0,1.85,3.2,C.d).box(1.5,.6,1.3,0,1.9,-2.75,C.d);else b.box(2.8,.9,9.5,0,.9,0,C.a);
 part(M,'hull',{G:'砲車車體',M:'導彈車車體',F:'防空車車體'}[sub],380,40,M.body,b,{main:true,bk:{G:'r_gdeck',M:'r_mdeck',F:'r_fdeck'}[sub]});M.exh=[];M.fireP=[0,{G:2.4,M:1.6,F:2.1}[sub],{G:-3.3,M:-2.3,F:-2.7}[sub]];
 if(sub=='G'){M.tur=hold(M.body,0,2.57,-.75);b=new B();b.box(2.4,1,2.7,0,.52,0,C.a).box(1.3,.8,.95,0,.55,-1.6,C.b);part(M,'tur','砲塔與彈鼓',240,60,M.tur,b,{bk:'r_gtur'});
  M.arm=hold(M.tur,0,.6,1.12);b=new B();b.cyl(.17,.17,4.2,0,0,2.1,C.dk,{ax:'z',seg:8}).box(.9,.6,.4,0,0,.1,C.b);const g=part(M,'gun','長管砲',120,25,M.arm,b,{bk:'r_ggun'});M.barrel=g.mesh;M.muz=hold(g.mesh,0,0,4.18);return M}
 if(sub=='F'){M.tur=hold(M.body,0,1.66,0);b=new B();b.box(2.1,1.15,.2,0,.85,.45,C.a).box(1.1,.8,1.1,0,.45,-.1,C.d);part(M,'tur','砲座與防盾',150,30,M.tur,b,{bk:'r_ftur'});
  M.arm=hold(M.tur,0,.92,.05);b=new B();b.box(1.2,.5,1.9,0,0,.55,C.d);const g=part(M,'gun','四聯裝 2 公分機砲',70,15,M.arm,b,{bk:'r_fgun'});M.barrel=g.mesh;M.muzQ=[[.4,.15],[-.4,-.15],[-.4,.15],[.4,-.15]].map(([x,y])=>hold(g.mesh,x,y,1.64));M.muz=M.muzQ[0];return M}
 // 導彈車：豎起架以後端樞軸轉動，導彈本體是可被打爆的部位
 M.ersG=hold(M.body,0,1.62,-3.6);const fr=new T.Mesh(blGeo('r_ers',C),M.parts.hull.m);fr.layers.enable(1);fr.raycast=()=>{};M.ersG.add(fr);
 b=new B();b.cyl(.52,.52,7,0,.52,3.6,C.c,{ax:'z',seg:10});const p=part(M,'msl','導彈',80,12,M.ersG,b,{bk:'r_rkt',ammo:true});M.muzR=hold(p.mesh,0,.52,7.15);
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
export function depot(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'y',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 const b=new B();b.box(6.8,3.4,7.6,0,1.7,0,C.c);part(M,'hull','燃料庫',420,20,M.body,b,{main:true,bk:'y_dep',ammo:true});M.exh=[];M.fireP=[0,2.5,0];
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
/* 等級一戰區的設施目標（程式積木，不用 Blender 零件，所以每個部位都標 nobl）
   Flugzeughalle 機庫：接管的二戰機場混凝土拱頂機庫，前面兩扇大滑門，側邊附屬間裡是供暖與發電的柴油機（排氣管、散熱格柵）；
   裡面存著航空燃油與彈藥，被打爆會大爆炸。機場還有機庫或油庫，戰區其他區就會遭到空襲 */
export function hangar(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'y',sub:'H',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 const b=new B(),W=16,L=20,CON=C.c,CON2=C.d,DK=0x2a2a26,ST=0x5d5a52;
 b.box(W+1,.4,L+1,0,.2,0,CON2,{k:6});
 for(let i=0;i<9;i++){const a=-Math.PI/2+i/8*Math.PI,x=Math.sin(a)*W/2,y=Math.cos(a)*5.6+1.6,nx=Math.sin(a+Math.PI/8)*W/2,ny=Math.cos(a+Math.PI/8)*5.6+1.6;if(i==8)break;
  b.box(Math.hypot(nx-x,ny-y)+.1,.45,L,(x+nx)/2,(y+ny)/2,0,i%2?CON:CON2,{rz:-Math.atan2(ny-y,nx-x),k:6})}
 for(const sd of[-1,1])b.box(.5,1.8,L,sd*W/2,.9,0,CON,{k:6});
 b.box(W,7.2,.4,0,3.6,-L/2,CON2,{k:6});
 for(const sd of[-1,1])b.box(W/2-.3,5.6,.3,sd*W/4,2.8,L/2+.1,0x4f5342,{k:5}).box(W/2-.3,.25,.4,sd*W/4,5.7,L/2+.15,ST,{k:2});
 for(let i=0;i<6;i++)b.box(.12,5.4,.05,-W/2+1.4+i*2.6,2.8,L/2+.28,0x3f4236,{k:5});
 b.box(W+.6,.3,.8,0,.15,L/2+.4,ST,{k:2});
 // 側邊附屬間：柴油發電機、直立排氣管、散熱格柵
 b.box(4,3.2,6,W/2+2.2,1.6,-4,CON,{k:6}).box(.1,1.4,3.2,W/2+4.25,1.6,-4,DK,{k:0});for(let i=0;i<7;i++)b.box(.12,1.2,.1,W/2+4.3,1.6,-5.4+i*.46,ST,{k:2});
 b.rod(W/2+1.2,3.2,-6.2,W/2+1.2,7.4,-6.2,.22,0x3b3833,{k:2}).cyl(.3,.24,.4,W/2+1.2,7.5,-6.2,0x26282a,{k:2});
 part(M,'hull','機庫',760,40,M.body,b,{main:true,ammo:true,nobl:true});M.exh=[];M.fireP=[0,3.5,0];
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
/* Gefechtsstand 指揮所：AI 戰區指揮中樞的鋼筋混凝土指揮碉堡，屋頂有觀測潛望塔與無線電天線陣列，
   後面一間柴油發電機房（排氣管、散熱格柵）供電給無線電與雷達聯絡。它和雷達站都在時，整個戰區的敵人更準、增援更快 */
export function leitstand(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'y',sub:'L',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();const CON=C.c,CON2=C.d,DK=0x2a2a26,ST=0x5d5a52;
 b.box(12,4.2,9,0,2.1,0,CON,{k:6,tx:.94,tz:.92}).box(12.6,.6,9.6,0,4.4,0,CON2,{k:6});
 for(const x of[-3.5,0,3.5])b.box(1.4,.4,.1,x,2.8,4.25,DK,{k:0});
 b.box(2,2.6,.2,-4.6,1.3,4.45,0x4a3a2a,{k:5}).box(2.6,3,1.6,-4.6,1.5,5.2,CON2,{k:6});
 b.cyl(1,1.1,1.2,2.5,5.2,-1,CON2,{seg:10,k:6}).box(1.6,.25,.14,2.5,5.3,-.05,DK,{k:0});
 // 發電機房
 b.box(4,2.6,3.6,0,1.3,-6.4,CON2,{k:6}).box(3,1.2,.1,0,1.3,-8.22,DK,{k:0});for(let i=0;i<6;i++)b.box(2.8,.1,.12,0,.8+i*.2,-8.28,ST,{k:2});
 b.rod(1.4,2.6,-7.6,1.4,6.2,-7.6,.18,0x3b3833,{k:2}).cyl(.26,.2,.35,1.4,6.3,-7.6,0x26282a,{k:2});
 part(M,'hull','指揮碉堡',980,70,M.body,b,{main:true,nobl:true});M.exh=[];M.fireP=[0,3,0];
 b=new B();b.rod(-3.5,4.7,-2,-3.5,12,-2,.08,ST,{k:2}).rod(-4.5,10,-2,-2.5,10,-2,.05,ST,{k:2}).rod(-4.2,11.2,-2,-2.8,11.2,-2,.05,ST,{k:2});
 b.rod(4.5,4.7,2.6,4.5,10,2.6,.07,ST,{k:2});for(const a of[0,2.1,4.2])b.rod(4.5,9.6,2.6,4.5+Math.cos(a)*.9,9.6,2.6+Math.sin(a)*.9,.04,ST,{k:2});
 b.rod(-3.5,12,-2,-1,4.7,-4.2,.015,0x8a8478,{k:2}).rod(-3.5,12,-2,-6,4.7,-4.2,.015,0x8a8478,{k:2});
 part(M,'ant','無線電天線',120,8,M.body,b,{nobl:true});
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);return M}
/* 第三代・蜘蛛 四足機槍爬蟲（地面雜魚）：扁圓甲殼、四條細長腿、背上雙聯機槍；四台一群快速橫移繞著你打（spider.py） */
export function spinne(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:.95,name,C,kind:'n',lp:'n_',heavy:false,small:true,stepT:.2,lift:.3};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(1.1,.5,1.4,0,0,0,C.a);part(M,'hull','甲殼',45,8,M.body,b,{main:true,bk:'n_body'});M.exh=[[.16,.5,-.88]];M.fireP=[0,.2,0];
 M.tur=hold(M.body,0,.3,-.05);b=new B();b.cyl(.22,.24,.2,0,.06,0,C.b,{seg:10});part(M,'tur','砲塔',25,6,M.tur,b,{bk:'n_tur'});
 M.arm=hold(M.tur,0,.14,.05);b=new B();b.box(.24,.12,.7,0,0,.3,C.dk);const gun=part(M,'gun','雙聯機槍',16,4,M.arm,b,{bk:'n_gun'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,.7);
 const nm={'1,1':['LF','左前腿'],'-1,1':['RF','右前腿'],'1,-1':['LB','左後腿'],'-1,-1':['RB','右後腿']};
 for(const z of[1,-1])for(const s of[-1,1]){const[k,l]=nm[s+','+z];const up=new B();up.box(.14,.7,.14,0,-.35,0,C.b);const lo=new B();lo.box(.1,.9,.1,0,-.45,0,C.d);const ft=new B();ft.box(.1,.16,.12,0,.08,0,C.dk);
  const L=leg(M,scene,'leg'+k,l,s,{up,lo,ft,hp:14,ar:4,hip:new T.Vector3(s*.45,-.05,z*.4),home:new T.Vector3(s*1.15,0,z*.95),l1:.7,l2:.9,ank:.06,pole:[s*.8,1,z*.3],grp:s*z>0?0:1});L.z=z}
 return M}
/* 第四代・終焉世代 Götterdämmerung：核動力四足重型機（最終頭目）。車體後段一座小型核子反應爐，供電給車背軌道砲與機首光束砲；
   兩側電容組是軌道砲的儲能（全打掉就不能開火），背部散熱片打掉會過熱，反應爐被打穿整台爐心熔毀爆炸（gen4.py） */
export function goetter(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:6.0,name,C,kind:'i',lp:'g4_',heavy:true,stepT:.55,lift:1.1,boss:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(4.6,2.6,7.4,0,.1,.2,C.a);part(M,'hull','車體',2200,120,M.body,b,{main:true,bk:'g4_hull'});M.fireP=[0,1.4,-2.4];
 {const g=hold(M.body,0,1.2,-2.4);b=new B();b.cyl(1.7,1.7,1.9,0,.9,0,C.c,{seg:14});part(M,'core','反應爐',500,60,g,b,{bk:'g4_core',core:true})}
 M.tur=hold(M.body,0,1.45,.6);b=new B();b.cyl(1.05,1.05,1.1,0,.55,0,C.b,{seg:14});part(M,'tur','軌道砲座',600,110,M.tur,b,{bk:'g4_rtur'});
 M.arm=hold(M.tur,0,1.0,0);b=new B();b.box(.9,.9,8.4,0,0,2.6,C.dk);const gun=part(M,'gun','軌道砲',400,80,M.arm,b,{bk:'g4_rail'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,6.8);
 for(const[k,s,l]of[['capL',1,'左電容組'],['capR',-1,'右電容組']]){const g=hold(M.body,s*1.75,1.25,.9);if(s<0)g.rotation.y=Math.PI;b=new B();b.box(.9,1.0,2.0,0,0,0,C.d);part(M,k,l,160,20,g,b,{bk:'g4_cap',cap:true})}
 for(const[k,s,l]of[['radL',1,'左散熱片'],['radR',-1,'右散熱片']]){const g=hold(M.body,s*1.85,1.0,-2.3);if(s<0)g.rotation.y=Math.PI;b=new B();b.box(.5,1.2,3.4,0,.55,0,C.m);part(M,k,l,140,15,g,b,{bk:'g4_rad',rad:true})}
 {const g=hold(M.body,0,-1.0,3.2);M.beamG=g;b=new B();b.cyl(.6,.6,1.2,0,0,0,C.b,{seg:12}).box(.6,.6,1.6,0,0,.8,C.d);const bp=part(M,'beam','光束砲',220,60,g,b,{bk:'g4_beam'});M.bmuz=hold(bp.mesh,0,0,1.7)}
 M.exh=[];
 const nm={'1,1':['LF','左前腿'],'-1,1':['RF','右前腿'],'1,-1':['LB','左後腿'],'-1,-1':['RB','右後腿']};
 for(const z of[1,-1])for(const s of[-1,1]){const[k,l]=nm[s+','+z];const up=new B();up.box(1.1,3.2,1.1,0,-1.6,0,C.a);const lo=new B();lo.box(.8,3.6,.8,0,-1.8,0,C.b);const ft=new B();ft.box(1.6,.4,1.6,0,.2,0,C.d);
  const L=leg(M,scene,'leg'+k,l,s,{up,lo,ft,hp:700,ar:90,hip:new T.Vector3(s*2.1,-.5,z*2.0),home:new T.Vector3(s*3.6,0,z*3.3),l1:3.2,l2:3.6,ank:.55,pole:[s*.8,1,z*.4],grp:s*z>0?0:1});L.z=z}
 return M}
/* 第三代・禿鷲 雙尾桁俯衝轟炸無人機（空中轟炸）：高空繞圈，俯衝投下兩枚炸彈後拉起，返航補彈再回來；打斷任一側主翼就墜毀（bomber.py） */
export function geier(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:30,name,C,kind:'b',heavy:false,air:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 // 命中外形（方塊）照 bomber.py 的實際大小：短艙、背脊、艙尾、下垂的感測頭、機腹散熱器
 let b=new B();b.box(1.16,.56,2.6,0,0,.15,C.a).box(.82,1.2,2.6,0,.05,.15,C.a).box(.3,.24,2.4,0,.74,-.1,C.b).box(.66,.66,.85,0,.02,-1.55,C.b).box(.62,.6,.75,0,-.14,1.75,C.a).box(.62,.5,.75,0,-.36,2.5,C.a).box(.6,.36,1.45,0,-.68,-.28,C.a);
 part(M,'hull','機身',140,12,M.body,b,{main:true,bk:'b_hull'});M.exh=[[.62,.22,-1.35],[-.62,.22,-1.35]];M.fireP=[0,.5,-1.1];
 M.propM=new T.Mesh(blGeo('b_prop',C),M.parts.hull.m);M.propM.position.set(0,0,-2.13);M.propM.layers.enable(1);M.propM.raycast=()=>{};M.parts.hull.mesh.add(M.propM);
 M.bombM=new T.Mesh(blGeo('b_bomb',C),M.parts.hull.m);M.bombM.layers.enable(1);M.bombM.raycast=()=>{};M.parts.hull.mesh.add(M.bombM);
 M.bombQ=[hold(M.parts.hull.mesh,2.55,-.366,.06),hold(M.parts.hull.mesh,-2.55,-.366,.06)];      // 兩枚炸彈的彈體中心，投彈從這裡掉下去
 // 左右主翼各帶自己的尾桁、垂尾、半片安定面與掛架；外翼上反 4 度
 for(const[k,s,l]of[['wingL',1,'左主翼'],['wingR',-1,'右主翼']]){const g=hold(M.body,0,0,0);b=new B();
  b.box(.86,.2,1.5,s*1.03,.16,.1,C.a).box(3.4,.18,1.28,s*3.12,.28,.08,C.a,{rz:s*.0717}).box(.5,.1,.9,s*5.02,.44,.05,C.b).box(.48,.54,2.5,s*1.45,.12,.15,C.b).box(.26,.26,3.5,s*1.45,.16,-2.85,C.b)
   .box(.1,1.2,.85,s*1.45,.8,-4.62,C.b).box(.08,.4,.5,s*1.45,-.05,-4.55,C.b).box(1.4,.12,1.02,s*.72,.17,-4.48,C.b).box(.16,.34,1.2,s*2.55,.03,.1,C.d);
  const p=part(M,k,l,60,6,g,b,{kind:'fan',crash:true,bk:'b_'+k});p.z=0;p.side=s}
 M.tur=hold(M.body,0,0,0);M.arm=hold(M.tur,0,0,0);M.barrel=M.muz=hold(M.arm,0,0,0);
 return M}
/* 第三代・蚊蚋 四旋翼機槍無人機（空中雜魚）：蛋形機身、四具導管旋翼、機腹短機槍；成群低空繞著你打（drone.py） */
export function muecke(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:6,name,C,kind:'d',heavy:false,air:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(.5,.5,1,0,0,0,C.a).box(1.5,.15,1.3,0,.1,0,C.d);part(M,'hull','機身',32,6,M.body,b,{main:true,bk:'d_hull'});M.exh=[[.1,-.2,-1.02]];M.fireP=[0,.1,0];
 M.props=[];const g=blGeo('d_prop',C);for(const sx of[-1,1])for(const sz of[-1,1]){const m=new T.Mesh(g,M.parts.hull.m);m.position.set(sx*.62,.12,sz*.55);m.layers.enable(1);m.raycast=()=>{};M.parts.hull.mesh.add(m);M.props.push(m)}
 M.tur=hold(M.body,0,-.3,.1);M.arm=hold(M.tur,0,0,0);b=new B();b.box(.12,.12,.6,0,0,.2,C.dk);const gun=part(M,'gun','機槍',14,4,M.arm,b,{bk:'d_gun'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,.64);
 return M}
/* Dreizack：反關節兩足自走砲，車頂三根各自獨立的火砲共用一個搖架；開砲前停步蹲低架砲。左右腿的護甲與油管朝外、朝內不同，模型分 L／R（lr） */
export function dreizack(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:5.0,name,C,kind:'w',lp:'w_',lr:true,heavy:true,biped:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 // 命中外形：上半車體、車頭、骨盆、左右彈藥箱、髖軸
 let b=new B();b.box(2.64,.9,2.6,0,.32,.3,C.a).box(1.9,.6,.7,0,.02,1.9,C.a).box(1.4,.85,3.7,0,-.45,-.1,C.b).cyl(.5,.5,1.56,0,-.55,0,C.m,{ax:'x',seg:12}).box(.42,.62,1.58,1.52,.3,-.5,C.b).box(.42,.62,1.58,-1.52,.3,-.5,C.b);
 part(M,'hull','車體',480,55,M.body,b,{main:true,bk:'w_hull'});M.exh=[[1,.42,-3.02],[-1,.42,-3.02]];M.fireP=[0,.9,-1.5];
 b=new B();b.box(2.5,.86,1.25,0,.3,-1.65,C.b);for(const s of[-1,1])b.cyl(.15,.15,.6,s*.99,.32,-2.78,C.dk,{ax:'z',seg:8});part(M,'eng','引擎',90,20,M.body,b,{bk:'w_eng'});
 M.tur=hold(M.body,0,.8,.25);b=new B();b.box(2.4,.7,2.0,0,.35,-.5,C.a);for(const s of[-1,1])b.box(.36,.6,.86,s*1.0,.32,.92,C.a);part(M,'tur','砲塔',220,60,M.tur,b,{bk:'w_tur'});
 {const g=hold(M.tur,-.45,.68,-.55);b=new B();b.cyl(.4,.5,.75,0,.4,0,C.d);part(M,'opt','圓頂感測罩',35,8,g,b,{bk:'w_opt'});eyeOn(M,g,'w_eye')}
 {const g=hold(M.tur,0,.35,-1.5);b=new B();b.box(1.96,.66,.9,0,.06,-.5,C.b).box(.2,.2,2.1,.66,.47,.85,C.m).box(.28,.4,.68,.66,.5,-.51,C.m);part(M,'feed','自動裝填尾艙',90,24,g,b,{kind:'feed',bk:'w_feed'})}
 {const g=hold(M.tur,.27,.75,-.62);b=new B();b.box(.42,.3,.6,0,.15,0,C.b);part(M,'fcs','射控機匣',45,12,g,b,{bk:'w_fcs'})}
 // 搖架三根砲共用；每根砲＝會後座的砲身（閂體掛在上面）＋固定在搖架上的復進筒，可以一根一根打掉。gunR＝-x、gunL＝+x
 M.arm=hold(M.tur,0,.4,1.05);M.blx=M.blx||[];b=new B();b.box(1.5,.5,.72,0,0,.3,C.d).box(1.3,.3,.5,0,0,.95,C.d);part(M,'crd','搖架',110,35,M.arm,b,{bk:'w_crd'});
 // 裝填機構的活動件（scripts/units/triple_gun.gd 依這張表動）：sub＝只有模型、不擋砲彈；piece＝屬於某個部位、擋得到砲彈
 const sub=(par,k,x,y,z)=>{const m=new T.Mesh(blGeo(k,C),M.parts.tur.m);m.position.set(x,y,z);m.layers.enable(1);m.raycast=()=>{};par.add(m);return m},piece=(par,k,own,bx,x,y,z)=>{const m=bx.mesh(M.parts[own].m);m.position.set(x,y,z);m.userData.part=M.parts[own];M.parts[own].meshes.push(m);M.blx.push([m,k]);par.add(m);return m};
 const L3=M.load={guns:[]};M.muzW=[];
 for(const[k,l,x]of[['gunR','右砲身',-.45],['gunM','中砲身',0],['gunL','左砲身',.45]]){const g=hold(M.arm,x,0,0);
  b=new B();b.cyl(.11,.11,4.2,0,0,1.85,C.dk,{ax:'z',seg:8});const p=part(M,k,l,70,25,g,b,{bk:'w_brl'});M.muzW.push(hold(p.mesh,0,0,3.98));
  piece(g,'w_rec',k,new B().cyl(.09,.09,1.2,0,.275,.5,C.b,{ax:'z',seg:8}),0,0,0);
  L3.guns.push({key:k,brl:p.mesh,blk:sub(p.mesh,'w_blk',0,0,0),tray:piece(M.tur,'w_tray','tur',new B().box(.18,.14,.57,0,-.03,.135,C.d),x,.4,0),ram:sub(M.tur,'w_ram',x,.4,0),rnd:sub(M.tur,'w_rnd',x,.4,-.05),cas:sub(M.tur,'w_cas',x,.4,.8)})}
 for(const q of L3.guns)q.cas.visible=false;
 L3.trl=sub(M.tur,'w_trl',.66,.985,.13);L3.rop=sub(M.tur,'w_rop',.66,.93,.13);L3.rop.scale.y=.02;L3.grp=sub(M.tur,'w_grp',.66,.84,.13);L3.hst=sub(M.parts.feed.mesh,'w_hst',.66,.125,-.78);L3.hrn=sub(L3.hst,'w_rnd',0,0,0);
 M.barrel=M.parts.gunM.mesh;M.muz=M.muzW[1];
 for(const s of[1,-1]){const up=new B();up.box(.8,2.6,.7,0,-1.3,0,C.a);const lo=new B();lo.box(.5,2.9,.5,0,-1.45,0,C.b);const ft=new B();ft.box(.9,.22,1.3,0,.12,.2,C.d);
  leg(M,scene,s>0?'legL':'legR',s>0?'左腿':'右腿',s,{up,lo,ft,hp:170,ar:40,hip:new T.Vector3(s*1.25,-.55,0),home:new T.Vector3(s*1.45,0,.1),l1:2.6,l2:2.9,ank:.4,pole:[0,.1,-1],grp:s>0?0:1})}
 return M}
export function hornisse(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:13,name,C,kind:'v',heavy:false,air:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 // 命中外形：鼻帽、機鼻、主艙、兩肩引擎、背脊、短翼、腰與尾桁、導管、感測球、水平與 V 形尾翼、滑橇、排氣管、翼尖莢艙
 let b=new B();b.box(.54,.38,.5,0,-.14,3.44,C.a).box(1.0,.74,.72,0,-.11,2.88,C.a).box(1.75,1.3,2.0,0,-.12,1.6,C.a).box(1.85,1.5,1.7,0,.08,-.15,C.a).box(1.0,.8,.8,0,.16,-1.3,C.a);
 for(const s of[-1,1])b.box(.5,.6,1.0,s*.9,.1,1.85,C.b).box(.62,.68,2.4,s*.72,.84,-.1,C.b);
 b.box(.85,.9,2.2,0,.9,.1,C.b).box(4.9,.16,.85,0,-.14,.12,C.b).cyl(.26,.26,.7,0,.18,-2.0,C.d,{ax:'z',seg:8}).cyl(.36,.36,1.9,0,.28,-3.2,C.a,{ax:'z',seg:8}).cyl(.24,.3,1.1,0,.38,-4.7,C.a,{ax:'z',seg:8}).cyl(.82,.82,.72,0,.41,-5.58,C.a,{ax:'z',seg:12});
 b.box(.4,.42,.4,0,-.56,3.26,C.d).box(2.3,.08,.55,0,.22,-4.12,C.b);
 for(const s of[-1,1])b.box(.12,.12,2.6,s*1.05,-1.48,-.25,C.m).box(.1,1.0,.7,s*.5,1.02,-4.6,C.b,{rz:s*-.69}).cyl(.16,.16,.75,s*.87,1.02,-1.7,C.dk,{ax:'z',seg:8,rx:.18,ry:s*-.36}).cyl(.14,.14,1.4,s*2.42,-.24,.16,C.b,{ax:'z',seg:8});
 part(M,'hull','機身',230,18,M.body,b,{main:true,bk:'v_hull'});M.exh=[[1.0,1.1,-2.08],[-1.0,1.1,-2.08]];M.fireP=[0,.9,-.5];
 const rg=hold(M.body,0,1.46,.1);b=new B();b.cyl(.15,.2,1.6,0,.8,0,C.m,{seg:8}).cyl(.4,.4,.4,0,.5,0,C.d,{seg:10}).cyl(.4,.4,.4,0,1.3,0,C.d,{seg:10}).cyl(.24,.24,.2,0,1.7,0,C.b,{seg:10});
 const rp=part(M,'rot','共軸旋翼',75,8,rg,b,{kind:'fan',bk:'v_rot',crash:true,z:0,side:0,ax:'y'});
 // 兩層共用同一個模型：上層左右鏡射，反方向轉的時候才是前緣迎風
 const g=blGeo('v_blade',C);M.bladeA=new T.Mesh(g,rp.m);M.bladeB=new T.Mesh(g,rp.m);for(const[m,y]of[[M.bladeA,.62],[M.bladeB,1.42]]){m.position.y=y;m.layers.enable(1);m.raycast=()=>{};rp.mesh.add(m)}M.bladeB.scale.x=-1;M.bladeB.rotation.y=PI/3;
 M.fanP=new T.Mesh(blGeo('v_fan',C),M.parts.hull.m);M.fanP.position.set(0,.41,-5.55);M.fanP.layers.enable(1);M.fanP.raycast=()=>{};M.parts.hull.mesh.add(M.fanP);
 M.tur=hold(M.body,0,-.75,2.7);b=new B();b.cyl(.44,.4,.6,0,-.31,0,C.a,{seg:10});part(M,'tur','機砲塔',60,14,M.tur,b,{bk:'v_tur'});
 M.arm=hold(M.tur,0,-.42,.18);b=new B();b.box(.52,.22,.7,0,0,.16,C.d).box(.44,.16,1.1,0,0,1.05,C.m);const gun=part(M,'gun','雙聯 30 公釐機砲',40,10,M.arm,b,{bk:'v_gun'});M.barrel=gun.mesh;M.muzQ=[.145,-.145].map(x=>hold(gun.mesh,x,0,1.62));M.muz=M.muzQ[0];
 M.muzP={};for(const[k,s,l]of[['podL',1,'左火箭莢艙'],['podR',-1,'右火箭莢艙']]){const pg=hold(M.body,s*1.84,-.93,.06);b=new B();b.cyl(.31,.31,1.74,0,0,0,C.b,{ax:'z',seg:10});const pp=part(M,k,l,45,8,pg,b,{bk:'v_pod',pod:true});M.muzP[k]=hold(pp.mesh,0,0,.92)}
 return M}
export function dirigent(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:4.0,name,C,kind:'c',lp:'c_'};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,M.bodyH,0);
 let b=new B();b.box(2.5,1.6,3.6,0,.2,0,C.a);
 part(M,'hull','指揮艙',520,60,M.body,b,{main:true,bk:'c_hull'});M.exh=[[.75,2.25,-1.8],[-.75,2.25,-1.8]];M.fireP=[0,1,-1];
 M.antG=hold(M.body,0,1.12,.35);b=new B();b.cyl(.24,.24,.6,0,.3,0,C.m).box(2.2,.7,.3,0,.95,-.05,C.d);part(M,'ant','雷達陣列',70,15,M.antG,b,{bk:'c_ant'});
 M.tur=hold(M.body,0,-.62,.95);b=new B();b.cyl(.45,.3,.5,0,-.2,0,C.d,{seg:10});part(M,'tur','機槍塔',80,20,M.tur,b,{bk:'c_tur'});
 M.arm=hold(M.tur,0,-.28,.42);b=new B();b.box(.36,.18,1.1,0,0,.45,C.dk);const gun=part(M,'gun','雙聯機槍',45,10,M.arm,b,{bk:'c_gun'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,1.05);
 const nm=[['F','前腿',0],['L','左後腿',2*PI/3],['R','右後腿',-2*PI/3]];
 for(const[k,l,a]of nm){const sx=Math.sin(a),cz=Math.cos(a);
  const up=new B();up.box(.6,2.2,.6,0,-1.1,0,C.a);const lo=new B();lo.box(.46,2.5,.46,0,-1.25,0,C.b);const ft=new B();ft.cyl(.42,.42,.3,0,.15,0,C.d,{seg:8});
  const L=leg(M,scene,'leg'+k,l,k=='R'?-1:1,{up,lo,ft,hp:110,ar:22,hip:new T.Vector3(sx*1.15,-.62,cz*1.15),home:new T.Vector3(sx*3.0,0,cz*3.0),l1:2.2,l2:2.5,ank:.3,pole:[sx*1.2,1,cz*1.2],grp:k=='F'?0:1});L.z=cz}
 return M}
/* anti-tank gun: cruciform platform, long high-velocity tube, low split shield; never moves */
export function atgun(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'k',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();b.box(.34,.24,4.6,0,.2,0,C.a).box(4.3,.2,.3,0,.18,0,C.b).cyl(.46,.5,.55,0,.27,0,C.d,{seg:14});
 part(M,'hull','十字砲座',280,30,M.body,b,{main:true,bk:'k_base'});M.exh=[];M.fireP=[0,.8,0];
 M.tur=hold(M.body,0,.55,0);b=new B();b.cyl(.72,.72,.12,0,.04,0,C.m,{seg:16}).box(1.0,.14,1.3,0,.13,-.05,C.b);for(const s of[-1,1])b.box(.08,.75,1.0,s*.42,.55,-.05,C.a);
 part(M,'tur','旋轉座',160,25,M.tur,b,{bk:'k_tur'});
 M.arm=hold(M.tur,0,.78,.1);b=new B();b.cyl(.09,.16,5.0,0,0,2.5,C.b,{ax:'z'}).box(.38,.34,1.5,0,-.02,.25,C.d).box(.34,.34,.55,0,0,-.62,C.m).cyl(.16,.16,.45,0,0,5.28,C.dk,{ax:'z',seg:8});
 const gun=part(M,'gun','長砲管',110,20,M.arm,b,{bk:'k_gun'});M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,5.5);
 {const g=hold(M.tur,0,.45,.95);b=new B();b.box(1.6,.95,.05,0,.22,0,C.c,{k:1});for(const s of[-1,1])b.box(.5,.85,.05,s*1.05,.17,-.17,C.a,{ry:s*.6});part(M,'shd','防盾',100,40,g,b,{kind:'plate',ax:'z',bk:'k_shd'})}
 {const g=hold(M.body,1.9,0,-1.7);b=new B();b.box(.46,.3,1.15,0,.15,0,C.w,{k:5}).box(.46,.3,1.15,.5,.15,.1,C.w,{k:5});part(M,'amm','彈藥箱',40,4,g,b,{ammo:true,bk:'k_amm'})}
 {const g=hold(M.tur,-.62,.9,.3);b=new B();b.cyl(.06,.06,.55,0,.2,0,C.m,{ax:'z'}).box(.12,.2,.14,0,.08,0,C.dk);part(M,'opt','瞄準鏡',30,8,g,b,{bk:'k_opt'})}
 return M}
/* quad AA machine-gun mount: traverses 360 degrees, depresses to fire at the ground */
export function quadAA(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'q',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();b.cyl(.3,.36,.6,0,.3,0,C.d,{seg:12});for(let i=0;i<3;i++){const a=i*2.094+.3;b.box(.14,.12,1.5,Math.sin(a)*.8,.15,Math.cos(a)*.8,C.a,{ry:a})}b.box(.42,.3,.28,.9,.15,-.6,C.w,{k:5});
 part(M,'hull','三腳架座',220,25,M.body,b,{main:true,bk:'q_base'});M.exh=[];M.fireP=[0,.6,0];
 M.tur=hold(M.body,0,.62,0);b=new B();b.cyl(.5,.5,.1,0,.04,0,C.m,{seg:14});for(const s of[-1,1])b.box(.06,.7,.75,s*.42,.43,-.05,C.a);b.box(.34,.06,.3,0,.42,-.5,C.w,{k:6}).box(1.1,.45,.04,0,.57,.56,C.c,{k:1});
 part(M,'tur','旋轉座',130,20,M.tur,b,{bk:'q_tur'});
 M.arm=hold(M.tur,0,.78,.05);b=new B();b.box(.6,.34,.7,0,0,-.05,C.d);for(const x of[-.2,.2])for(const y of[-.12,.12])b.cyl(.04,.04,1.1,x,y,.85,C.dk,{ax:'z',seg:6});for(const s of[-1,1])b.cyl(.16,.16,.16,s*.42,0,-.05,C.b,{ax:'x',seg:10});
 const gun=part(M,'gun','四聯機槍',90,18,M.arm,b,{bk:'q_gun'});M.barrel=gun.mesh;M.muzQ=[-.2,.2].flatMap(x=>[-.12,.12].map(y=>hold(gun.mesh,x,y,1.45)));M.muz=M.muzQ[0];
 return M}
/* artillery emplacement: towed howitzer dug in; never moves */
export function artillery(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'a',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();b.cyl(1.3,1.3,.12,0,.06,0,C.d,{seg:14}).box(1.1,.3,1.2,0,.45,.1,C.b);for(const s of[-1,1])b.box(.22,.22,3.1,s*.85,.25,-1.55,C.a,{ry:s*.42}).cyl(.6,.6,.22,s*1.05,.62,.25,C.dk,{ax:'x',seg:12});
 part(M,'hull','砲架',300,30,M.body,b,{main:true});M.exh=[];M.fireP=[0,.8,0];
 M.tur=hold(M.body,0,0,0);b=new B();b.box(.84,.4,1.1,0,.7,.05,C.a).box(.1,.55,.9,.38,1,.15,C.b).box(.1,.55,.9,-.38,1,.15,C.b).cyl(.14,.14,.05,.56,1,-.05,0xe7604a,{ax:'x',k:3});
 part(M,'tur','上架',150,25,M.tur,b);
 M.arm=hold(M.tur,0,1.12,.3);b=new B();b.cyl(.2,.12,3.6,0,0,1.6,C.b,{ax:'z'}).box(.46,.44,.6,0,0,-.5,C.d).cyl(.2,.2,.42,0,0,3.78,C.dk,{ax:'z',seg:8}).cyl(.1,.1,1.3,0,.27,.35,C.m,{ax:'z'}).cyl(.1,.1,1.3,0,-.27,.35,C.m,{ax:'z'});
 const gun=part(M,'gun','榴彈砲管',120,20,M.arm,b);M.barrel=gun.mesh;M.muz=hold(gun.mesh,0,0,4.0);
 {const g=hold(M.tur,0,.9,.75);b=new B();b.box(1.9,1.15,.06,0,.22,.06,C.c,{k:1});part(M,'shd','防盾',90,35,g,b,{kind:'plate',ax:'z'})}
 {const g=hold(M.body,1.7,0,-1.3);b=new B();b.box(.5,.32,.8,0,.18,0,C.w,{k:5}).box(.5,.32,.8,.55,.18,.05,C.w,{k:5}).box(.5,.32,.8,.25,.5,0,C.w,{k:5});for(let i=0;i<4;i++)b.cyl(.085,.085,.7,-.55,.1,-.3+i*.2,0xb08a3e,{ax:'x',k:4});part(M,'amm','彈藥堆',40,4,g,b,{ammo:true})}
 {const g=hold(M.body,-1.7,0,-.8);b=new B();b.cyl(.15,.15,.75,0,.37,0,C.m).cyl(.22,.26,.3,0,.85,0,C.dk,{k:0});part(M,'opt','圓頂感測罩',35,8,g,b)}
 return M}

/* machine-gun bunker: concrete pillbox, the gun traverses inside the embrasure */
export function bunker(scene,C,name){
 const M={obj:nextObj(),flag:1,parts:{},legs:[],root:new T.Group(),bodyH:0,name,C,kind:'g',heavy:true};
 M.legsG=new T.Group();scene.add(M.root,M.legsG);M.body=hold(M.root,0,0,0);
 let b=new B();b.cyl(1.9,2,1.3,0,.65,0,C.c,{seg:8}).cyl(1.95,1.95,.35,0,1.45,0,C.c,{seg:8}).box(1.7,.36,.5,0,.95,1.75,0x2a2622,{k:0});for(let i=0;i<6;i++)b.box(.6,.5,.36,Math.sin(-1.4+i*.56)*2.35,.25,Math.cos(-1.4+i*.56)*2.35,0xbba87a,{ry:-1.4+i*.56,k:0});
 part(M,'hull','碉堡',520,120,M.body,b,{main:true});M.exh=[];M.fireP=[0,1.4,0];
 M.tur=hold(M.body,0,.85,1.15);M.arm=hold(M.tur,0,0,0);
 b=new B();b.cyl(.07,.07,.6,0,-.3,0,C.m).box(.22,.22,.75,0,.12,.05,C.d).cyl(.06,.05,1.1,0,.12,.95,C.m,{ax:'z'}).box(.9,.6,.04,0,.1,.47,C.b,{k:1}).box(.24,.2,.38,.26,-.02,0,C.d);
 part(M,'mg','重機槍',70,25,M.arm,b);M.muz2=hold(M.arm,0,.12,1.6);M.muz=M.muz2;M.mgH=M.tur;M.barrel=new T.Group();
 return M}

/* ---- scenery ---- */
export const BASE=[-140,-40],SWAMP_C=[-66,58],FORT=[84,-52];
// anti-tank guns: [x, z, facing]; the first sits on the mesa at the top of the ramp
export const ATP=[[108,-40,.2],[34,-80,-.51],[82,32,-2.36],[6,40,Math.PI],[70,-76,-2.07]];
// quad AA mounts inside the fort (absolute x, z), mines on the lower ramp (filled in by scenery)
export const AAP=[[68,-42],[68,-62],[108,-68]],MINES=[];
// 草叢：110 公尺見方的一塊跟著玩家移動；泥沼或河邊變成高的深色蘆葦
export function grassField(scene,rnd,props,ok){
 const g=new T.BufferGeometry(),P=[],Cc=[],I=[];for(let i=0;i<4;i++){const a=i*1.57+.4,r=.17*(i%2+.5),cx=Math.cos(a)*r,cz=Math.sin(a)*r,h=.42+i%3*.16;for(const q of[0,1.57]){const dx=Math.cos(a+q)*.13,dz=Math.sin(a+q)*.13;P.push(cx-dx,0,cz-dz,cx+dx,0,cz+dz,cx,h,cz)}}
 for(let i=0;i<P.length/3;i++){Cc.push(1,1,1);I.push(0,0)}g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('aCol',new T.Float32BufferAttribute(Cc,3));g.setAttribute('aInf',new T.Float32BufferAttribute(I,2));g.computeVertexNormals();
 const N=1300,tint=new Float32Array(N*3),gm=mat(0,0,{GRASS:1,TINT:1});gm.side=T.DoubleSide;const im=new T.InstancedMesh(g,gm,N),m=new T.Matrix4(),BX=new Float32Array(N*3);
 const cs=[[.60,.66,.36],[.50,.58,.33],[.72,.68,.42],[.76,.66,.42]];let cx=0,cz=0;
 for(let i=0;i<N;i++){if(i%6==0){cx=(rnd()-.5)*110;cz=(rnd()-.5)*110}BX[i*3]=cx+(rnd()-.5)*3;BX[i*3+1]=cz+(rnd()-.5)*3;BX[i*3+2]=rnd()*4|0}
 const ta=new T.InstancedBufferAttribute(tint,3);g.setAttribute('iTint',ta);im.frustumCulled=false;im.raycast=()=>{};scene.add(im);
 // grass lives in a 110 m tile that follows the player; in the swamp it turns into tall dark reeds
 props.grass=(px,pz)=>{for(let i=0;i<N;i++){const x=px+((BX[i*3]-px)%110+165)%110-55,z=pz+((BX[i*3+1]-pz)%110+165)%110-55,w=swamp(x,z),s=ok&&!ok(x,z)?0:(.7+(i%7)*.12)*(1+w*.9);m.makeScale(s,s*(1+w*.8),s);m.setPosition(x,height(x,z)-.02,z);im.setMatrixAt(i,m);const c=cs[BX[i*3+2]];tint.set(w>.5?[.42,.44,.28]:c,i*3)}im.instanceMatrix.needsUpdate=true;ta.needsUpdate=true};props.grass(0,0);
 props.grassMesh=im}
export function scenery(scene,rnd){
 const props=[];const add=(b,x,z,o={})=>{const m=mat();const k=b.mesh(m);k.position.set(x,height(x,z)+(o.y||0),z);k.rotation.y=o.ry||0;scene.add(k);const p={mesh:k,m,r:o.r??1,hp:o.hp??1e9,kind:o.kind||'solid',col:o.col||0x8a7a60,x,z};k.userData.prop=p;props.push(p);k.updateMatrixWorld();return p};
 // ruined farmhouse
 const house=(x,z,ry)=>{const b=new B(),st=0xb5a98c,st2=0x9f947c,w=7,d=9,h=3.2;
  for(const s of[-1,1])for(let i=0;i<9;i++){if(s>0&&i>5)continue;const hh=h*(s>0&&i>3?.55:1);b.box(.45,hh,1.02,s*w/2,hh/2,-d/2+.5+i,i%2?st:st2,{k:6})}
  for(const s of[-1,1])for(let i=0;i<7;i++){const t=1-Math.abs(i-3)/3.5;const hh=h+(s<0?t*2.2:t*.8);b.box(1.02,hh,.45,-w/2+.5+i,hh/2,s*d/2,i%2?st2:st,{k:6})}
  for(const i of[-2,1]){b.box(.1,1.1,.9,-w/2-.25,1.7,i*1.6,0x3a342c,{k:0}).box(.12,1.1,.42,-w/2-.3,1.7,i*1.6-.7,0x5f7a68,{k:4}).box(.12,1.1,.42,-w/2-.3,1.7,i*1.6+.7,0x5f7a68,{k:4})}
  const pl=[0xb59a68,0xa58b5c,0xc2a978,0x97804f];
  for(const s of[-1,1])for(let i=0;i<15;i++){if(s>0&&(i>8||i==4))continue;if(s<0&&(i==10||i==11))continue;const l=s>0&&i>5?2.6:4.4+rnd()*.4;b.box(l,.1,.62,s*(l/2)*.82,h+2.35-l*.29,-d/2+.2+i*.63,pl[(i*7+(s>0?1:0))%4],{rz:-s*.62,k:5})}
  b.rod(0,h+2.4,-d/2-.3,0,h+2.4,d/2+.2,.12,0x6d583a,{k:5}).box(.8,2.6,.8,-1.8,h+2.2,-2.4,0x9b5b48,{k:6}).box(1,.2,1,-1.8,h+3.5,-2.4,0x7d4a3c,{k:0});
  for(let i=0;i<16;i++)b.box(.4+rnd()*.5,.3+rnd()*.3,.4+rnd()*.4,w/2+(rnd()-.3)*2.6,.15,1+rnd()*4,rnd()>.5?st:st2,{ry:rnd()*3,rz:rnd(),k:6});
  return add(b,x,z,{ry,r:4.6,col:0xb5a98c})};
 house(-17,13,.5);house(19,-15,2.4);house(15,22,-.7);
 const wall=(x,z,ry,n)=>{for(let j=0;j<n;j++){const b=new B();const hh=[5,6,4,6,3,5][j%6];for(let r=0;r<hh;r++)for(let i=0;i<3;i++){if(r==hh-1&&rnd()<.4)continue;b.box(.52,.25,.42,(i-1)*.55+(r%2?.14:-.14),.13+r*.265,0,[0xa75c47,0x95503e,0xb56d55][(i+r*2+j)%3],{k:0})}
   add(b,x+Math.cos(ry)*j*1.66,z-Math.sin(ry)*j*1.66,{ry,r:.8,hp:40,kind:'brick',col:0xa75c47})}};
 wall(6,10,.4,6);wall(-12,-7,1.9,5);wall(-4,-20,.1,5);wall(20,3,1.5,4);
 const bags=(x,z,ry,n)=>{const b=new B();for(let r=0;r<3;r++)for(let i=0;i<n-r;i++){const a=(i+r*.5-n/2)*.24;b.sph(.4,Math.sin(a)*3.4,.2+r*.3,Math.cos(a)*3.4-3.4,[0xbba87a,0xa99669,0xc7b68a][(i+r)%3],{ex:1.05,ey:.48,ez:.62,ry:a,k:0})}add(b,x,z,{ry,r:1.5,hp:120,kind:'sand',col:0xbba87a})};
 bags(-6,4,.7,8);bags(9,-6,-2.2,8);bags(-9,-15,2.6,7);bags(2,19,3,7);
 const hog=(x,z)=>{const b=new B();b.box(.2,2.6,.2,0,.75,0,0x6d625a,{rx:.95,rz:.2,k:2}).box(.2,2.6,.2,0,.75,0,0x5b524c,{rx:-.95,rz:.2,k:2}).box(.2,2.6,.2,0,.75,0,0x7a6b60,{rz:1.05,k:2});add(b,x,z,{ry:x*3,r:.8,col:0x6d625a})};
 [[-14,1],[-15.5,-1.5],[13,7],[14.5,9.2],[4,-14],[6.5,-15],[-3,26],[0,27]].forEach(p=>hog(...p));
 const drum=(x,z,c)=>{const b=new B();b.cyl(.38,.38,1.05,0,.53,0,c,{seg:10,k:1});for(const y of[.2,.53,.86])b.cyl(.41,.41,.06,0,y,0,c,{seg:10,k:0});add(b,x,z,{r:.45,hp:15,kind:'drum',col:c})};
 [[-5,11,0x9a4f3d],[-4.1,11.4,0x6e7d58],[-5.2,12,0x9a4f3d],[10,1,0x9a4f3d],[10.8,.4,0x9a4f3d],[-11,8,0x6e7d58],[3,-9,0x9a4f3d],[-18,-6,0x9a4f3d]].forEach(p=>drum(...p));
 const crate=(x,z,ry)=>{const b=new B();b.box(1,.8,.8,0,.4,0,0xa98a58,{k:5}).box(1.06,.1,.86,0,.12,0,0x846a41,{k:0}).box(1.06,.1,.86,0,.7,0,0x846a41,{k:0});add(b,x,z,{ry,r:.6,hp:20,kind:'crate',col:0xa98a58})};
 [[-8,12,.3],[-7.6,13.1,1.2],[8.5,2.5,.8],[-13,-12,.5],[12,-9,2],[0,14,.2]].forEach(p=>crate(...p));
 const tree=(x,z,s)=>{const b=new B();b.rod(0,0,0,.1,2.2*s,0,.2*s,0x6b5540,{k:5}).rod(.1,2.2*s,0,-.5,4*s,.2,.12*s,0x6b5540,{k:5}).rod(.05,1.8*s,0,.9,3.2*s,-.2,.09*s,0x6b5540,{k:5});
  for(let i=0;i<7;i++){const a=i*2.4,r=i?1.0*s:0;b.add(new T.IcosahedronGeometry((.85+rnd()*.35)*s,0),[0x8d9b52,0xa3a65a,0x77884a,0xb9a456][i%4],Math.cos(a)*r,(3.4+rnd()*1.3)*s,Math.sin(a)*r,{rx:i,ry:i*2,k:0})}
  add(b,x,z,{r:.4,hp:60,kind:'tree',col:0x8d9b52})};
 [[-22,2],[-24,-9],[23,6],[11,15],[-9,22],[-13,-19],[8,-23],[25,-4],[-20,24],[24,14],[-2,-27],[-28,14],[28,-22],[14,29],[-24,-22],[6,33]].forEach((p,i)=>tree(p[0],p[1],.9+(i*37%10)/22));
 const pole=(x,z,r)=>{const b=new B();b.rod(0,0,0,.15,6,0,.12,0x6d583a,{k:5}).rod(-.9,5.3,0,1.1,5.4,0,.08,0x6d583a,{k:5});for(const i of[-.7,0,.8])b.cyl(.07,.07,.2,i,5.5,0,0xd8d2bd,{k:0,seg:6});add(b,x,z,{ry:r,r:.3,hp:30,kind:'tree',col:0x6d583a})};
 [[9,-18,.3],[4,-1.5,.3],[-1,15,.3],[-7,30,.3]].forEach(p=>pole(...p));
 // ---------------- the wider world ----------------
 // relay station (the player's base): sandbag ring with a gate, radio mast, fuel tanks, tent, repair gantry over the pad
 // continuous sandbag wall along an arc, cut into ~2 m props so it still blocks and can be shot apart; param angle a -> (cx+cos a*r, cz+sin a*r)
 const SAND=[0xbba87a,0xa99669,0xc7b68a];
 const bagArc=(cx,cz,r,a0,a1,h=3)=>{const L=Math.abs(a1-a0)*r,nc=Math.max(1,Math.round(L/2.1));for(let c=0;c<nc;c++){const ca=a0+(a1-a0)*(c+.5)/nc,px=cx+Math.cos(ca)*r,pz=cz+Math.sin(ca)*r,b=new B(),n=Math.max(2,Math.round(L/nc/.56)),h0=height(px,pz);
   for(let k=0;k<h;k++)for(let i=0;i<=n-(k%2?1:0);i++){const a=a0+(a1-a0)*(c+(i+(k%2)*.5)/n)/nc,x=cx+Math.cos(a)*r-px,z=cz+Math.sin(a)*r-pz;b.box(.6,.25,.38,x,height(px+x,pz+z)-h0+.13+k*.24,z,SAND[(i+k+c)%3],{ry:-a-Math.PI/2+(i%2?.04:-.04),k:0})}
   add(b,px,pz,{r:1.05,hp:220,kind:'sand',col:0xbba87a})}};
 // ruined town to the north-east
 house(52,48,.3);house(70,62,1.8);house(48,72,-.4);house(78,40,2.6);wall(58,58,.9,6);wall(40,60,2,4);wall(66,78,.2,5);bags(60,40,.4,8);bags(72,52,2.2,7);
 [[56,66,.5],[62,44,1]].forEach(p=>crate(...p));[[55,55,0x9a4f3d],[56,56,0x6e7d58],[68,70,0x9a4f3d]].forEach(p=>drum(...p));
 // dead trees and sunken drums in the swamp
 const snag=(x,z,s)=>{const b=new B();b.rod(0,-.3,0,.2,3.4*s,.1,.16*s,0x4f4336,{k:5}).rod(.1,2.2*s,0,1,3.1*s,.3,.07*s,0x4f4336,{k:5}).rod(.15,2.8*s,0,-.7,3.6*s,-.2,.06*s,0x4f4336,{k:5});add(b,x,z,{r:.4,hp:40,kind:'tree',col:0x4f4336})};
 for(let i=0;i<16;i++){const a=rnd()*6.28,r=Math.sqrt(rnd())*30;const x=SWAMP_C[0]+Math.cos(a)*r,z=SWAMP_C[1]+Math.sin(a)*r;if(i<11)snag(x,z,.8+rnd()*.6);else drum(x,z,0x6e7d58)}
 // rocks on the highland
 for(let i=0;i<14;i++){const a=rnd()*6.28,r=8+rnd()*24,x=68+Math.cos(a)*r/.8,z=-62+Math.sin(a)*r,b=new B(),s=.8+rnd()*1.4;if(Math.hypot(x-FORT[0],z-FORT[1])<50)continue;b.add(new T.IcosahedronGeometry(s,0),[0x8b8170,0x9a907c,0x7a7264][i%3],0,s*.4,0,{rx:rnd()*3,ry:rnd()*3,k:6});add(b,x,z,{r:s*.9,col:0x8b8170})}
 // scattered trees and obstacles across the plain, kept off the base, the town and the swamp
 for(let i=0,n=0;i<1200&&n<130;i++){const x=(rnd()-.5)*350,z=(rnd()-.5)*350;if(Math.hypot(x-BASE[0],z-BASE[1])<18||Math.hypot(x-60,z-58)<28||Math.hypot(x-FORT[0],z-FORT[1])<50||(()=>{const dx=x-FORT[0],dz=z-FORT[1],sv=dx*.2+dz*.98;return sv>0&&sv<90&&Math.abs(-dx*.98+dz*.2)<12})()||swamp(x,z)>.2||Math.hypot(x,z)<34||Math.abs(x*.45+z*.12-5+3*Math.sin(z*.07))<3||Math.abs(z-railZ(x))<8||Math.hypot(x-MBASE[0],z-MBASE[1])<46||Math.hypot(x-19,z+132)<22)continue;n++;if(n%5==0)hog(x,z);else tree(x,z,.85+rnd()*.5)}
 // field artillery position on a cliff-walled mesa, facing west; the only way up is the north ramp
 {const [fx,fz]=FORT;const sand=SAND;
  const bagrow=(x0,z0,x1,z1,h=2)=>{const L=Math.hypot(x1-x0,z1-z0),n=Math.max(1,Math.round(L/2.2)),ry=Math.atan2(x1-x0,z1-z0);for(let i=0;i<n;i++){const t=(i+.5)/n,b=new B();for(let r=0;r<h;r++)for(let k=-1;k<=1;k++)b.box(.62,.26,.36,0,.14+r*.25,k*.66+(r%2)*.2,sand[(i+r+k+3)%3],{ry:.05*k,k:0});add(b,x0+(x1-x0)*t,z0+(z1-z0)*t,{ry,r:1.1,hp:160,kind:'sand',col:0xbba87a})}};
  const floor=(x0,z0,x1,z1)=>{const L=Math.hypot(x1-x0,z1-z0),b=new B(),cx=(x0+x1)/2,cz=(z0+z1)/2,h0=height(cx,cz);for(let i=0;i<L/1.2;i++){const t=-L/2+.6+i*1.2,y=height(cx+(x1-x0)/L*t,cz+(z1-z0)/L*t)-h0;b.box(2.0,.06,1.25,0,y+.0,t,0x3e3226,{k:0}).box(1.5,.05,.12,0,y+.05,t,0x6b5540,{k:5})}add(b,(x0+x1)/2,(z0+z1)/2,{ry:Math.atan2(x1-x0,z1-z0),r:0,kind:'flat'})};
  const ring=(cx,cz,r,a0,a1,h=3)=>{const b=new B(),n=Math.max(2,Math.round(Math.abs(a1-a0)*r/.56)),h0=height(cx,cz);for(let k=0;k<h;k++)for(let i=0;i<=n-(k%2);i++){const a=a0+(a1-a0)*(i+(k%2)*.5)/n,x=Math.sin(a)*r,z=Math.cos(a)*r;b.box(.6,.25,.38,x,height(cx+x,cz+z)-h0+.13+k*.24,z,sand[(i+k)%3],{ry:a+(i%2?.04:-.04),k:0})}add(b,cx,cz,{r:0,kind:'solid',col:0xbba87a})};
  const pitFloor=(cx,cz,r)=>{const b=new B();b.cyl(r,r,.05,0,.03,0,0x5a4a36,{seg:18,k:0});add(b,cx,cz,{r:0,kind:'flat'})};
  const wire=(x,z,ry)=>{const b=new B();for(const s of[-1.4,0,1.4])b.rod(s-.5,0,-.4,s+.5,1.2,.4,.04,0x5d5a52,{k:2}).rod(s+.5,0,-.4,s-.5,1.2,.4,.04,0x5d5a52,{k:2});for(const y of[.35,.7,1.05])b.rod(-2,y,0,2,y+.05,0,.012,0x8a8478,{k:2});for(let i=0;i<5;i++)b.rod(-2+i*.8,.2,-.3,-1.6+i*.8,1.1,.3,.012,0x8a8478,{k:2});add(b,x,z,{ry,r:.8,hp:12,kind:'brick',col:0x5d5a52})};
  const trench=(pts,hi=1)=>{for(let i=0;i<pts.length-1;i++){const[a,c]=[pts[i],pts[i+1]],x0=fx+a[0],z0=fz+a[1],x1=fx+c[0],z1=fz+c[1],L=Math.hypot(x1-x0,z1-z0),nx=-(z1-z0)/L,nz=(x1-x0)/L;
   floor(x0,z0,x1,z1);bagrow(x0+nx*1.35*hi,z0+nz*1.35*hi,x1+nx*1.35*hi,z1+nz*1.35*hi,2);bagrow(x0-nx*1.35*hi,z0-nz*1.35*hi,x1-nx*1.35*hi,z1-nz*1.35*hi,1);
   const b=new B();for(let k=0;k<L/1.6;k++)b.rod(0,0,-L/2+k*1.6,0,.55,-L/2+k*1.6,.05,0x5d4a36,{k:5});add(b,(x0+x1)/2-nx*1.05*hi,(z0+z1)/2-nz*1.05*hi,{ry:Math.atan2(x1-x0,z1-z0),r:0,kind:'flat'})}};
  const stub=(a,c)=>floor(fx+a[0],fz+a[1],fx+c[0],fz+c[1]);
  // 1) fire trench behind the three west bunkers (doors open into it), arms running to the two flank bunkers
  trench([[-30,-27],[-31.2,-20],[-30.2,-16],[-31.4,-13],[-30,-6.5],[-31.4,0],[-30,6.5],[-31.4,13],[-30.2,16],[-31.2,20],[-30,27]],1);
  stub([-33.6,0],[-31.4,0]);trench([[-30,27],[-25,28.4],[-20,29]],-1);trench([[-30,-27],[-25,-28.4],[-20,-29]],1);
  // 2) communication trench forward-to-rear, passing between the middle gun pits, to the battery trench behind the guns
  trench([[-31.4,0],[-24,2],[-16,-1],[-8,1],[-3,0],[6,0]],-1);
  // 3) battery trench behind the four howitzer pits, a short stub into each pit's rear gap; command post off its middle
  trench([[6,-25],[7,-14],[6,0],[7,14],[6,25]],1);for(const z of[-21,-7,7,21])stub([6,z],[3.7,z]);trench([[6,0],[14.1,0]],1);
  // 4) arms to the two bunkers flanking the ramp top (doors face away from the ramp)
  trench([[6,25],[0,24.6],[-6,25.8],[-5.4,28.7]],-1);
  trench([[7,14],[12,16],[15.6,21.4],[16.2,24.3]],1);
  // 5) AA and AT positions tied in with short crawl trenches
  trench([[-8,1],[-14,8]],-1);trench([[-8,1],[-14,-8]],1);trench([[7,-14],[20,-15]],1);trench([[12,16],[20,13]],1);trench([[-20,-29],[-15,-24.5]],1);
  // howitzer pits: wall open at the muzzle (west) and at the rear (crew door); camouflage net on poles overhead
  for(const z of[-21,-7,7,21]){const cx=fx,cz=fz+z;ring(cx,cz,3.9,-Math.PI/2+.5,Math.PI/2-.45);ring(cx,cz,3.9,Math.PI/2+.45,3*Math.PI/2-.5);pitFloor(cx,cz,3.6);
   const b=new B();for(const[x,q]of[[-3.4,-3.4],[3.4,-3.4],[3.4,3.4],[-3.4,3.4]])b.rod(x,0,q,x,3.2,q,.06,0x6b5540,{k:5});b.rod(-3.4,3.2,-3.4,3.4,3.2,3.4,.02,0x4a453c,{k:2}).rod(3.4,3.2,-3.4,-3.4,3.2,3.4,.02,0x4a453c,{k:2});for(let i=0;i<9;i++)for(let j=0;j<9;j++){if((i*7+j*5)%10<3)continue;const sag=.35*(1-Math.hypot(i-4,j-4)/5.7);b.box(.7,.03,.55,-3.3+i*.82,3.2-sag,-3.3+j*.82,[0x6e7346,0x5b6139,0x7d7a4c,0x86754c][(i*3+j)%4],{ry:(i*j)%5*.4,k:6})}const p=add(b,cx,cz,{r:0,kind:'flat'});p.mesh.raycast=()=>{}}
  // quad AA pits: low round wall with a rear gap
  for(const[x,z]of AAP){ring(x,z,2.7,.45-Math.PI,Math.PI-.45);pitFloor(x,z,2.4)}
  // command post (rear door into the battery trench), two half-buried ammunition magazines, watchtower
  {const b=new B();b.box(5,2.2,3.6,0,1.1,0,0x9c968a,{k:6,tx:.92,tz:.92}).box(5.4,.4,4,0,2.35,0,0x8a857a,{k:6}).box(2.2,.22,.08,0,1.5,1.82,0x2a2622,{k:0}).box(.9,1.6,.1,1.6,.8,-1.82,0x5d5a52,{k:2}).rod(-1.8,2.5,-1,-1.9,5.5,-1.1,.03,0x34332f,{k:2});add(b,fx+16,fz,{ry:Math.PI/2,r:2.8,col:0x9c968a})}
  for(const[x,z]of[[12,-30],[26,4]]){const b=new B();b.box(4.4,1.6,3.2,0,.6,0,0x8a857a,{k:6,tx:.85,tz:.8}).box(4.8,.5,3.6,0,1.55,0,0x6b6a55,{k:6,tx:.9}).box(1.1,1.2,.08,0,.6,1.62,0x4a453c,{k:2});for(let i=0;i<8;i++)b.box(.62,.26,.36,-2.2+i*.62,.13,1.9,sand[i%3],{k:0});add(b,fx+x,fz+z,{r:2.5,col:0x8a857a});crate(fx+x+2.8,fz+z+1.6,.3);crate(fx+x-2.6,fz+z+2,.9)}
  {const b=new B();for(const [x,z] of[[-1,-1],[1,-1],[1,1],[-1,1]])b.rod(x,0,z,x*.7,6,z*.7,.1,0x6b5540,{k:5});b.box(2.2,.15,2.2,0,6,0,0x846a41,{k:5}).box(2.2,.8,.08,0,6.45,1.1,0x846a41,{k:5}).box(.08,.8,2.2,1.1,6.45,0,0x846a41,{k:5}).box(2.4,.1,2.4,0,7.6,0,0x5d5a52,{rx:.08}).rod(-1,6,-1,-1,7.6,-1,.05,0x6b5540,{k:5}).rod(1,6,1,1,7.6,1,.05,0x6b5540,{k:5});add(b,fx+22,fz-30,{r:1.2,hp:90,kind:'tree',col:0x6b5540})}
  // the ramp: dragon's teeth across the foot with a dog-leg gate, a minefield, staggered hedgehogs and two wire belts
  const RP=(sv,l)=>[fx+.2*sv-.98*l,fz+.98*sv+.2*l],rry=Math.atan2(.2,.98)+Math.PI/2;
  const tooth=(x,z)=>{const b=new B();b.box(1.1,1.2,1.1,0,.55,0,[0x9c968a,0x8a857a,0xa8a294][Math.abs(Math.round(x*7))%3],{tx:.35,tz:.35,k:6}).box(1.3,.2,1.3,0,.08,0,0x77736a,{k:6});add(b,x,z,{r:.75,col:0x9c968a})};
  for(let l=-7;l<=7;l+=1.6){if(l>1.2&&l<4.4)continue;tooth(...RP(66,l))}for(let l=-7;l<=7;l+=1.6){if(l>-4.6&&l<-1.4)continue;tooth(...RP(69.5,l))}
  for(const[sv,l]of[[40,-3],[43,2.5],[47,-1],[51,3],[54,-3.5]]){const[x,z]=RP(sv,l);hog(x,z)}
  for(const[sv,l]of[[37,-3.6],[37,.4],[49,3.6],[49,-.4]]){const[x,z]=RP(sv,l);wire(x,z,rry)}
  MINES.length=0;for(const[sv,l]of[[56,-4],[57,1],[58.5,4.5],[59,-1.5],[61,2.5],[61.5,-5],[63,0],[64,4],[58,6.2],[62.5,-3]]){const[x,z]=RP(sv,l);MINES.push([x,z]);const b=new B();b.cyl(.28,.32,.12,0,.03,0,0x4b4d50,{seg:10,k:2}).cyl(.04,.04,.12,0,.12,0,0x34332f,{k:2});const p=add(b,x,z,{r:0,kind:'flat'});p.mesh.raycast=()=>{}}
  // warning signs at the foot of the ramp
  for(const l of[-8.5,8.5]){const[x,z]=RP(71,l),b=new B();b.rod(0,0,0,0,1.6,0,.05,0x6b5540,{k:5}).box(.7,.6,.04,0,1.5,0,0xd8c24a,{rz:.785,k:3}).box(.4,.35,.05,0,1.5,0,0x9a4f3d,{rz:.785,k:3});add(b,x,z,{ry:rry,r:.2,hp:20,kind:'tree',col:0x6b5540})}
 }
 // anti-tank gun pits: continuous sandbag horseshoe, open to the rear, dug-earth floor
 {const sand=[0xbba87a,0xa99669,0xc7b68a];for(const[x,z,f]of ATP){const b=new B(),r=3.3,a0=f-2.05,a1=f+2.05,n=Math.round((a1-a0)*r/.56),h0=height(x,z);for(let k=0;k<3;k++)for(let i=0;i<=n-(k%2);i++){const a=a0+(a1-a0)*(i+(k%2)*.5)/n,px=Math.sin(a)*r,pz=Math.cos(a)*r;b.box(.6,.25,.38,px,height(x+px,z+pz)-h0+.13+k*.24,pz,sand[(i+k)%3],{ry:a+(i%2?.04:-.04),k:0})}
  b.cyl(r-.3,r-.3,.05,0,.03,0,0x5a4a36,{seg:18,k:0});add(b,x,z,{r:0,kind:'solid',col:0xbba87a})}}
 // 導彈基地：混凝土地坪與一圈鐵絲網圍籬（西南面留大門）
 {const[bx,bz]=MBASE;const b=new B();b.cyl(30,30,.08,0,.04,0,0x8a857a,{seg:28,k:6});for(let i=0;i<10;i++)b.box(.5,.02,4,Math.sin(i*.6)*18,.09,Math.cos(i*.6)*18,0xd8c24a,{ry:i*.6,k:3});const p=add(b,bx,bz,{r:0,kind:'flat'});p.mesh.raycast=()=>{};
  for(let i=0;i<36;i++){const a=i/36*Math.PI*2,c=Math.atan2(-1,-1);if(Math.abs(Math.atan2(Math.sin(a-c),Math.cos(a-c)))<.22)continue;const x=bx+Math.sin(a)*36,z=bz+Math.cos(a)*36,L=36*Math.PI*2/36,f=new B();
   f.rod(-L/2,0,0,-L/2,2.2,0,.06,0x5d5a52,{k:2});for(const y of[.5,1.1,1.7,2.15])f.rod(-L/2,y,0,L/2,y+.04,0,.015,0x8a8478,{k:2});f.rod(-L/2,2.2,0,-L/2,2.5,-.3,.03,0x5d5a52,{k:2});
   add(f,x,z,{ry:a+Math.PI/2,r:.9,hp:14,kind:'brick',col:0x5d5a52})}}
 // 南部鐵道：碎石道床、枕木、兩條鋼軌，每 20 公尺一段；車站月台
 {for(let i=0;i<RAIL.length-1;i+=10){const j=Math.min(RAIL.length-1,i+10),x0=RAIL[i][0],z0=RAIL[i][1],h0=height(x0,z0),b=new B();
   for(let k=i;k<j;k++){const[ax,az]=RAIL[k],[bx,bz]=RAIL[k+1],yw=Math.atan2(bx-ax,bz-az),L=Math.hypot(bx-ax,bz-az);
    b.box(3.4,.12,L+.05,(ax+bx)/2-x0,height((ax+bx)/2,(az+bz)/2)-h0+.04,(az+bz)/2-z0,0x6d665c,{ry:yw,k:6});
    for(let q=0;q<2;q++){const t=(q+.5)/2,x=ax+(bx-ax)*t,z=az+(bz-az)*t;b.box(2.5,.12,.24,x-x0,height(x,z)-h0+.14,z-z0,0x5d4a36,{ry:yw,k:5})}
    for(const s of[-.72,.72]){const ox=Math.cos(yw)*s,oz=-Math.sin(yw)*s;b.rod(ax+ox-x0,height(ax,az)-h0+.26,az+oz-z0,bx+ox-x0,height(bx,bz)-h0+.26,bz+oz-z0,.06,0x4a4640,{k:2})}}
   const p=add(b,x0,z0,{r:0,kind:'flat'});p.mesh.raycast=()=>{}}
  const sx=19,sz=railZ(19),yw=Math.atan2(2,railZ(20)-railZ(18)),b=new B();b.box(4,.7,26,0,.35,0,0x9c968a,{k:6}).box(4.1,.08,26.1,0,.72,0,0x8a857a,{k:6});for(const z of[-10,0,10])b.rod(-1.6,.7,z,-1.6,3.4,z,.08,0x6b5540,{k:5});b.box(.9,.6,.08,-1.6,3.1,0,0xd8d2bd,{k:3});
  const p=add(b,sx-Math.cos(yw)*4.2,sz+Math.sin(yw)*4.2,{ry:yw,r:0,kind:'flat'});p.mesh.raycast=()=>{}}
 grassField(scene,rnd,props);
 return props}

// ================= 等級一：布雷瓦勒樹籬區（架空地名；地形參考 1944 年諾曼第樹籬區）=================
// 田地四周是土堤加灌木的樹籬（擋路、擋視線，主砲可以轟開，硬擠很慢），主幹是兩條低窪小路，十字路口是石造的聖瓦勒村，
// 北邊一條河（只有一座石橋），東南是果園高地；AI 在河南岸沿樹籬築了一道碉堡線
export const B1=(()=>{let x=-25,z=20;for(let i=0;i<8;i++){x=BOC.lx(z);z=BOC.lz(x)}
 const line=[24,62,100,138].map(x=>[x,BOC.hz(2,x)+8]);
 return{vil:[x,z],church:[x+16,z+16],bridge:BOC.bridge,orchard:[BOC.hill[0],BOC.hill[1]],start:[BOC.lx(-150),-150],line,
  pak:[[42,BOC.hz(2,42)+10],[120,BOC.hz(2,120)+10]],flak:[82,BOC.hz(2,82)+16],bat:[[104,152],[126,147]],
  trap:{gate:[60,BOC.hz(0,60)],cell:[40,80,-40,0],amb:[[47,-31],[73,-29]]},ford:[96,BOC.rz(96)]}})();
// win：要生成的視窗（中心 ox、oz，半寬 half）。先用全域座標生成，最後把視窗外的拿掉、整批平移成本地座標；pits＝額外的砲坑（全域座標）
export function bocage(scene,rnd,win={}){const ox=win.ox||0,oz=win.oz||0,HF=win.half||180,K0=Math.floor((ox-HF)/40)-1,K1=Math.ceil((ox+HF)/40)+1,J0=Math.floor((oz-HF)/40)-1,J1=Math.ceil((oz+HF)/40)+1;
 const props=[];const add=(b,x,z,o={})=>{const m=mat();const k=b.mesh(m);k.position.set(x,height(x,z)+(o.y||0),z);k.rotation.y=o.ry||0;scene.add(k);const p={mesh:k,m,r:o.r??1,hp:o.hp??1e9,kind:o.kind||'solid',col:o.col||0x8a7a60,x,z};k.userData.prop=p;props.push(p);k.updateMatrixWorld();return p};
 const HG=[0x4d5f34,0x56683a,0x44552f,0x5f6e3e],BANK=[0x6b6046,0x625a40],LEAF=[0x55693a,0x4a5d33,0x627340];
 // 一段樹籬（約 10 公尺）：順著地面的土堤，上面長滿灌木，偶爾一棵老橡樹
 const hedge=(ax,az,bx,bz)=>{const cx=(ax+bx)/2,cz=(az+bz)/2,L=Math.hypot(bx-ax,bz-az),ry=Math.atan2(bx-ax,bz-az),h0=height(cx,cz),b=new B(),n=Math.max(2,Math.round(L/2.2)),sx=Math.sin(ry),sz=Math.cos(ry);
  for(let i=0;i<n;i++){const t=-L/2+(i+.5)*L/n,y=height(cx+sx*t,cz+sz*t)-h0;b.box(2.1,1.1,L/n+.12,0,y+.3,t,BANK[i%2],{tx:.55,tz:1,k:6});
   b.add(new T.IcosahedronGeometry(1.05+rnd()*.4,0),HG[(i+(rnd()*4|0))%4],(rnd()-.5)*.6,y+1.55+rnd()*.45,t,{rx:rnd()*3,ry:rnd()*3,k:0});
   if(rnd()<.55)b.add(new T.IcosahedronGeometry(.75+rnd()*.3,0),HG[(i+2)%4],(rnd()-.5)*.8,y+2.4+rnd()*.5,t+(rnd()-.5)*.8,{rx:rnd()*3,ry:rnd()*3,k:0})}
  if(rnd()<.25){const t=(rnd()-.5)*L*.5,y=height(cx+sx*t,cz+sz*t)-h0,s=.9+rnd()*.4;b.rod(0,y,t,.1,y+4.6*s,t,.28*s,0x5d4a36,{k:5}).rod(.1,y+3.4*s,t,1.2,y+5*s,t+.3,.12*s,0x5d4a36,{k:5});
   for(let i=0;i<6;i++){const a=i*1.9;b.add(new T.IcosahedronGeometry((1.3+rnd()*.5)*s,0),LEAF[i%3],Math.cos(a)*1.3*s,y+(5.2+rnd()*1.4)*s,t+Math.sin(a)*1.3*s,{rx:i,ry:i*2,k:0})}}
  const p=add(b,cx,cz,{ry,r:1.2,hp:520,kind:'hedge',col:0x4d5f34});p.seg=[ax,az,bx,bz];return p};
 const V=B1.vil,inVil=(x,z,r=40)=>Math.hypot(x-V[0],z-V[1])<r,[t0,t1,t2,t3]=B1.trap.cell,inTrap=(x,z)=>x>t0-3&&x<t1+3&&z>t2-3&&z<t3+3;
 const gap=(x,z)=>[...B1.line,...B1.pak].some(([bx])=>Math.hypot(x-bx,z-BOC.hz(2,bx))<7)||Math.hypot(x-B1.trap.gate[0],z-B1.trap.gate[1])<5;
 const CL=win.clear||[],skip=(x,z)=>CL.some(([a,b,c,d])=>x>a-5&&x<c+5&&z>b-5&&z<d+5)||Math.abs(x-ox)>HF+3||Math.abs(z-oz)>HF+3||Math.abs(z-BOC.rz(x))<12||inVil(x,z)||Math.hypot(x-B1.start[0],z-B1.start[1])<12;
 // 田埂樹籬：南北向與東西向的扭曲格線，每 10 公尺一段；每段有一成多機率是缺口（田門）；圈套那塊田只留北邊一個門
 for(let k=K0;k<=K1;k++)for(let z=oz-HF-4;z<oz+HF+4;z+=10){const ax=BOC.hx(k,z),bx=BOC.hx(k,z+10),mx=(ax+bx)/2,mz=z+5;
  if(skip(mx,mz)||Math.abs(mz-BOC.lz(mx))<7||Math.abs(mx-BOC.lx(mz))<10||gap(mx,mz))continue;if(!inTrap(mx,mz)&&rnd()<.14)continue;hedge(ax,z,bx,z+10)}
 for(let k=J0;k<=J1;k++)for(let x=ox-HF-4;x<ox+HF+4;x+=10){const az=BOC.hz(k,x),bz=BOC.hz(k,x+10),mx=x+5,mz=(az+bz)/2;
  if(skip(mx,mz)||Math.abs(mx-BOC.lx(mz))<7||Math.abs(mz-BOC.lz(mx))<10||gap(mx,mz))continue;if(!inTrap(mx,mz)&&rnd()<.14)continue;hedge(x,az,x+10,bz)}
 // 低窪小路兩側的樹籬（路面比田低 1.5 公尺，兩邊土堤加灌木，從路上看不到田裡）
 for(const s of[-5.6,5.6]){for(let z=oz-HF-4;z<oz+HF+4;z+=10){const ax=BOC.lx(z)+s,bx=BOC.lx(z+10)+s,mz=z+5;if(skip((ax+bx)/2,mz)||Math.abs(mz-BOC.lz(ax))<8||inVil(ax,mz,30)||rnd()<.12)continue;hedge(ax,z,bx,z+10)}
  for(let x=ox-HF-4;x<ox+HF+4;x+=10){const az=BOC.lz(x)+s,bz=BOC.lz(x+10)+s,mx=x+5;if(skip(mx,(az+bz)/2)||Math.abs(mx-BOC.lx(az))<8||inVil(mx,az,30)||rnd()<.12)continue;hedge(x,az,x+10,bz)}}
 // 石造房屋：石牆、石板瓦屋頂、煙囪；dmg 時屋頂塌一半、牆邊有碎石
 const ST=[0xb8ae98,0xa99f88,0xc2b8a0],SL=[0x5b5f66,0x50545b,0x666a70];
 const house=(x,z,ry,w,d,dmg)=>{const b=new B(),h=3.6;b.box(w,h,d,0,h/2,0,ST[0],{k:6}).box(w+.1,.3,d+.1,0,.15,0,ST[1],{k:6});
  for(let i=0;i<Math.floor(d/2.6);i++)for(const sd of[-1,1])b.box(.1,1,.8,sd*(w/2+.02),2.1,-d/2+1.6+i*2.6,0x2e2a25,{k:0}).box(.12,.12,1,sd*(w/2+.04),1.55,-d/2+1.6+i*2.6,ST[2],{k:6});
  b.box(1.1,2,.1,0,1,d/2+.02,0x4a3a2a,{k:5});
  for(const sd of[-1,1]){if(dmg&&sd>0)continue;b.box(w/2+.55,.22,d+.6,sd*w/4.2,h+1.15,0,SL[sd>0?0:1],{rz:-sd*.72,k:3})}
  b.box(.16,1.8,d,0,h+.9,0,ST[1],{k:6,tz:1}).box(.8,2.2,.8,w*.25,h+1.6,-d*.3,ST[2],{k:6}).box(.95,.15,.95,w*.25,h+2.75,-d*.3,0x5f5a52,{k:6});
  if(dmg){for(let i=0;i<14;i++)b.box(.4+rnd()*.5,.3+rnd()*.3,.4+rnd()*.4,w/2+(rnd()-.2)*2.4,.15,(rnd()-.5)*d,ST[i%3],{ry:rnd()*3,rz:rnd(),k:6});for(let i=0;i<5;i++)b.box(1.4,.1,.2,(rnd()-.2)*w/2,h+.2+rnd()*.6,(rnd()-.5)*d*.8,0x5d4a36,{rz:rnd()-.5,ry:rnd(),k:5})}
  return add(b,x,z,{ry,r:Math.max(w,d)*.5,col:ST[0]})};
 const wall=(x0,z0,x1,z1)=>{const L=Math.hypot(x1-x0,z1-z0),n=Math.max(1,Math.round(L/2.5));for(let i=0;i<n;i++){const t=(i+.5)/n,b=new B(),x=x0+(x1-x0)*t,z=z0+(z1-z0)*t;for(let r=0;r<4;r++)for(let j=0;j<4;j++){if(r==3&&rnd()<.35)continue;b.box(.62,.3,.5,(j-1.5)*.64+(r%2?.16:-.16),.15+r*.31,0,ST[(i+r+j)%3],{k:6})}add(b,x,z,{ry:Math.atan2(x1-x0,z1-z0)+Math.PI/2,r:1.1,hp:90,kind:'brick',col:ST[0]})}};
 // 聖瓦勒村：沿兩條路排的石屋，東北角是教堂（鐘樓是武裝偵察的觀測點）
 {const[vx,vz]=V;const hs=[[-13,14,0,7,9,0],[-25,12,1.57,6,9,1],[-13,-14,0,7,10,0],[-26,-12,1.57,6,8,1],[13,-15,0,6,10,1],[26,-12,1.57,6,9,0],[-12,30,0,6,8,1],[34,-11,1.57,6,8,0],[36,11,1.57,7,8,1],[-38,10,1.57,6,8,0],[-12,-30,0,6,8,0],[12,-30,0,7,9,1]];
  for(const[x,z,ry,w,d,dm]of hs)house(vx+x,vz+z,ry,w,d,dm);
  const[cx,cz]=B1.church;{const b=new B();b.box(9,7,16,0,3.5,0,ST[1],{k:6}).box(9.2,.4,16.2,0,.2,0,ST[0],{k:6});for(const sd of[-1,1])b.box(5.4,.24,16.6,sd*2.35,8.6,0,SL[0],{rz:-sd*.83,k:3});b.box(.2,3.4,16,0,8.5,0,ST[1],{k:6,tx:.1});
   for(let i=0;i<4;i++)for(const sd of[-1,1])b.box(.1,2.6,1,sd*4.52,4,-5.5+i*3.6,0x3a3a44,{k:0});b.box(2.2,3.2,.1,0,1.6,8.02,0x4a3a2a,{k:5});add(b,cx,cz,{r:6.5,col:ST[1]})}
  {const b=new B();b.box(4.4,15,4.4,0,7.5,0,ST[0],{k:6}).box(4.8,.4,4.8,0,15.1,0,ST[2],{k:6});for(const[x,z]of[[2.22,0],[-2.22,0],[0,2.22],[0,-2.22]])b.box(x?.1:1.3,2.2,x?1.3:.1,x,12.6,z,0x2a2622,{k:0});
   b.add(new T.ConeGeometry(3.1,6,4),SL[1],0,18.4,0,{ry:Math.PI/4,k:3}).rod(0,21.3,0,0,23,0,.05,0x34332f,{k:2}).rod(-.5,22.4,0,.5,22.4,0,.04,0x34332f,{k:2});add(b,cx,cz+10.2,{r:3,col:ST[0]})}
  wall(vx+8,vz+8,vx+8,vz+30);wall(vx-30,vz-20,vx-18,vz-24);wall(vx+18,vz-24,vx+30,vz-18);wall(vx-20,vz+22,vx-32,vz+26);
  {const b=new B();b.cyl(.9,.9,.9,0,.45,0,ST[1],{seg:10,k:6}).rod(-.8,.9,0,-.8,2.2,0,.06,0x5d4a36,{k:5}).rod(.8,.9,0,.8,2.2,0,.06,0x5d4a36,{k:5}).rod(-.8,2.2,0,.8,2.2,0,.06,0x5d4a36,{k:5});add(b,vx+6,vz+6,{r:1,col:ST[1]})}}
 // 果園高地：一排排矮蘋果樹（Spinne 爬蟲群躲在這裡）
 const apple=(x,z)=>{const b=new B(),s=.8+rnd()*.3;b.rod(0,0,0,.15,1.4*s,0,.16*s,0x5d4a36,{k:5});for(let i=0;i<4;i++){const a=i*1.6;b.add(new T.IcosahedronGeometry((.95+rnd()*.3)*s,0),LEAF[i%3],Math.cos(a)*.7*s,(2+rnd()*.6)*s,Math.sin(a)*.7*s,{rx:i,ry:i*2,k:0})}if(rnd()<.4)b.sph(.12,.6*s,1.7*s,.5*s,0xb0503a,{k:0});add(b,x,z,{r:.4,hp:50,kind:'tree',col:0x55693a})};
 {const[ox,oz]=B1.orchard;for(let i=-4;i<=4;i++)for(let j=-4;j<=4;j++){const x=ox+i*7+(j%2)*2,z=oz+j*7;if(Math.hypot(i,j)>4.3)continue;let near=false;for(let k=-4;k<=4;k++){if(Math.abs(x-BOC.hx(k,z))<4||Math.abs(z-BOC.hz(k,x))<4)near=true}if(!near)apple(x,z)}}
 // 河上的石拱橋（AI 在橋墩埋了炸藥，護送工兵要去拆）與河邊的柳樹、蘆葦
 {const[bx,bz]=B1.bridge,dy=BOC.deck-height(bx,bz),b=new B();for(let i=0;i<12;i++){const z=-11+i*2+1;b.box(6.4,.5,2.02,0,dy-.13,z,ST[i%2],{k:6})}for(const sd of[-1,1])b.box(.5,.9,23,sd*3.1,dy+.45,0,ST[2],{k:6});
  for(const z of[-3.5,3.5])b.box(5.6,dy+1.2,1.6,0,(dy-1.2)/2,z,ST[1],{k:6});for(let i=0;i<4;i++)b.box(.5,.4,.35,-1.5+i,dy-1.2,0,0x9a4f3d,{k:3});
  const p=add(b,bx,bz,{r:0,kind:'flat'});p.mesh.raycast=()=>{}}
 const willow=(x,z)=>{const b=new B(),s=.9+rnd()*.3;b.rod(0,0,0,.4,3*s,0,.3*s,0x5d4a36,{k:5});for(let i=0;i<7;i++){const a=i*.9;b.add(new T.IcosahedronGeometry((1+rnd()*.4)*s,0),[0x6d7a44,0x7a8650,0x5f6c3c][i%3],Math.cos(a)*1.6*s,(3.2+(i%3)*.5)*s,Math.sin(a)*1.6*s,{rx:i,ry:i*2,k:0})}add(b,x,z,{r:.5,hp:70,kind:'tree',col:0x6d7a44})};
 for(let x=ox-HF+4;x<ox+HF-4;x+=13+rnd()*10){if(Math.abs(x-B1.bridge[0])<14||skip(x,BOC.rz(x)+20))continue;const sd=rnd()<.5?-1:1;willow(x,BOC.rz(x)+sd*(7+rnd()*3))}
 // 碉堡線前的鐵絲網、地雷與警告牌（碉堡在樹籬後面，從開出的射界缺口往南打）
 const wire=(x,z,ry)=>{const b=new B();for(const s of[-1.4,0,1.4])b.rod(s-.5,0,-.4,s+.5,1.2,.4,.04,0x5d5a52,{k:2}).rod(s+.5,0,-.4,s-.5,1.2,.4,.04,0x5d5a52,{k:2});for(const y of[.35,.7,1.05])b.rod(-2,y,0,2,y+.05,0,.012,0x8a8478,{k:2});add(b,x,z,{ry,r:.8,hp:12,kind:'brick',col:0x5d5a52})};
 MINES.length=0;
 for(const[bx,bz]of B1.line){const hz=bz-8;wire(bx-4,hz-9,0);wire(bx+4,hz-10,0);for(const[dx,dz]of[[-2,-5],[2.5,-6.5],[0,-13]]){const x=bx+dx,z=hz+dz;MINES.push([x,z]);const b=new B();b.cyl(.28,.32,.12,0,.03,0,0x4b4d50,{seg:10,k:2}).cyl(.04,.04,.12,0,.12,0,0x34332f,{k:2});const p=add(b,x,z,{r:0,kind:'flat'});p.mesh.raycast=()=>{}}
  const b=new B();b.rod(0,0,0,0,1.6,0,.05,0x6b5540,{k:5}).box(.7,.6,.04,0,1.5,0,0xd8c24a,{rz:.785,k:3}).box(.4,.35,.05,0,1.5,0,0x9a4f3d,{rz:.785,k:3});add(b,bx+6.5,hz-4,{r:.2,hp:20,kind:'tree',col:0x6b5540})}
 // 榴彈砲陣地（河北岸）：沙包圍成的砲坑
 for(const[x,z]of[...B1.bat,...(win.pits||[])]){const b=new B(),r=3.6,h0=height(x,z);for(let k=0;k<3;k++)for(let i=0;i<34;i++){const a=.5+i/34*(Math.PI*2-1),px=Math.sin(a)*r,pz=Math.cos(a)*r;b.box(.6,.25,.38,px,height(x+px,z+pz)-h0+.13+k*.24,pz,[0xbba87a,0xa99669,0xc7b68a][(i+k)%3],{ry:a,k:0})}add(b,x,z,{r:0,kind:'solid',col:0xbba87a})}
 // 視窗外的拿掉，其餘平移成本地座標
 for(let i=props.length-1;i>=0;i--){const p=props[i];if(Math.abs(p.x-ox)>HF+8||Math.abs(p.z-oz)>HF+8){scene.remove(p.mesh);props.splice(i,1)}}
 if(ox||oz){for(const p of props){p.x-=ox;p.z-=oz;p.mesh.position.x-=ox;p.mesh.position.z-=oz;p.mesh.updateMatrixWorld();if(p.seg)p.seg=[p.seg[0]-ox,p.seg[1]-oz,p.seg[2]-ox,p.seg[3]-oz]}
  for(let i=MINES.length-1;i>=0;i--){const m=MINES[i];if(Math.abs(m[0]-ox)>HF||Math.abs(m[1]-oz)>HF)MINES.splice(i,1);else{m[0]-=ox;m[1]-=oz}}}
 grassField(scene,rnd,props,win.grassOk);
 return props}
// 聯軍工兵卡車（護送工兵任務）：長頭三軸卡車，柴油引擎（前置引擎蓋、右側直立排氣管），帆布車斗載著工兵、拆炸藥器材與架橋木料，
// 車頂有吊桿；車門漆白色的聯軍三角識別（自創，不是任何真實國家的標誌）
export function truck(scene){const b=new B(),O=[0x5f6646,0x535a3c,0x6c7350],DK=0x2a2a26,CV=0x7d7a5c;
 for(const z of[-2.4,-1.1,2.1])for(const sd of[-1,1])b.cyl(.55,.55,.38,sd*1.05,.55,z,DK,{ax:'x',seg:12,k:2}).cyl(.28,.28,.4,sd*1.07,.55,z,0x4a4a44,{ax:'x',seg:8,k:2});
 b.box(1.5,.25,6.2,0,.95,0,0x3a3a34,{k:2});
 b.box(2.1,1.1,1.9,0,1.5,2.35,O[0],{k:2,tx:.9}).box(1.5,.7,.1,0,1.45,3.31,0x3a3a34,{k:2});for(let i=0;i<6;i++)b.box(.06,.6,.06,-.6+i*.24,1.45,3.36,0x77775f,{k:2});
 for(const sd of[-1,1])b.box(.55,.25,1.6,sd*1.12,1.15,2.3,O[1],{k:2}).sph(.16,sd*.75,1.75,3.32,0xd8d2bd,{k:3});
 b.box(2.2,1.5,1.5,0,2.0,.75,O[0],{k:2}).box(2.0,.6,.08,0,2.35,1.51,0x2c3438,{k:0}).box(2.3,.12,1.6,0,2.8,.75,O[1],{k:2});
 for(const sd of[-1,1]){b.box(.04,.7,.8,sd*1.11,1.95,.75,O[2],{k:2});b.add(new T.CircleGeometry(.24,3),0xe8e2cc,sd*1.13,1.95,.75,{ry:sd*Math.PI/2,k:3})}
 b.cyl(.09,.09,1.9,1.18,2.7,1.45,0x34332f,{k:2,seg:6}).cyl(.12,.12,.2,1.18,3.62,1.45,0x26241f,{k:2,seg:6});
 b.box(2.3,.2,4.1,0,1.2,-1.6,O[1],{k:5});for(const sd of[-1,1])b.box(.08,.6,4.1,sd*1.12,1.5,-1.6,O[1],{k:5});
 for(let i=0;i<5;i++)b.box(2.36,.08,.1,0,2.8,-3.4+i*.9,0x5d4a36,{k:5});b.box(2.32,1.45,4,0,2.1,-1.65,CV,{k:6,tx:.92});b.box(2.2,.05,4.05,0,2.86,-1.65,0x6f6c50,{k:6});
 for(let i=0;i<4;i++)b.box(.22,.22,5.4,-.7+i*.46,3.0,-1.4,0x8a6f4c,{k:5});b.rod(-.9,3.1,.2,-.9,4.4,-.6,.07,0x4a4a44,{k:2}).rod(-.9,4.4,-.6,-.9,4.1,-2.6,.06,0x4a4a44,{k:2}).rod(-.9,4.1,-2.6,-.9,3.2,-2.9,.015,0x8a8478,{k:2});
 b.box(.9,.5,.6,.6,3.35,-.4,0x6a3a2c,{k:3}).box(.5,.4,.5,-.3,3.3,-3.6,0x4b4d50,{k:2});
 const m=mat();const k=b.mesh(m);scene.add(k);return k}
