// 等級一「布雷瓦勒戰區」合併大地圖的場景（主人 2026-12-18：五區各 500×500，整張重新設計；沙包、胸牆、鐵絲網要連續成形；
// 主人追加：後方運補的鐵路、各種軟硬防禦設施，讓地圖像真的活起來）。全部是程式積木，畫風同樹籬區。
// 地形與地物的座標在 renderer/l1ter.js（未鏡像 X），這裡一律換成世界座標 x＝L1.s·X 再擺。
import * as T from 'three';
import {B,mat,height,G} from '../renderer/gfx.js';
import {L1,xr,shoreX,ridgeZ,cellHash,inForest,initL1,bakeL1,resetL1} from '../renderer/l1ter.js';
import {grassField,MINES} from './models.js';
import {lcraft} from './theater.js';
const PI=Math.PI,hyp=Math.hypot;
const ST=[0xb8ae98,0xa99f88,0xc2b8a0,0xb0a48a],SL=[0x5b5f66,0x50545b,0x666a70],TILE=[0x8a5a44,0x7d4f3c],STEEL=0x4b4a46,WOOD=0x6b5540,DKW=0x4a3a2a,
 SAND=[0xbba87a,0xa99669,0xc7b68a,0xb19f72],CON=[0x9d9785,0x8c8776,0xa8a290],EARTH=[0x6b6046,0x625a40,0x74684a],HG=[0x4d5f34,0x56683a,0x44552f,0x5f6e3e],LEAF=[0x55693a,0x4a5d33,0x627340,0x4f6236];
let TEXO=null;
export function l1Tex(){if(!L1.TEX)bakeL1();const{a,W,H}=L1.TEX;if(!TEXO){TEXO=new T.DataTexture(a,W,H,T.RGBAFormat,T.UnsignedByteType);TEXO.magFilter=TEXO.minFilter=T.NearestFilter;TEXO.generateMipmaps=false}TEXO.image.data=a;TEXO.needsUpdate=true;G.uGT.value=TEXO;G.uMir.value=L1.s;return TEXO}
// 換一次鏡像（每次出擊）：地形網格只算一次，鏡像只影響世界座標
export function l1Mirror(s){L1.s=s;G.uMir.value=s}
export function build(scene,rnd){initL1();l1Tex();const s=L1.s,props=[];MINES.length=0;
 const W=(X,z)=>[s*X,z],Wp=pl=>pl.map(([X,z])=>[s*X,z]);
 const add=(b,x,z,o={})=>{const m=mat(),k=b.mesh(m);k.position.set(x,(o.yA??height(x,z))+(o.y||0),z);k.rotation.y=o.ry||0;scene.add(k);
  const p={mesh:k,m,r:o.r??1,hp:o.hp??1e9,kind:o.kind||'solid',col:o.col||0x8a7a60,x,z};if(o.seg)p.seg=o.seg;k.userData.prop=p;props.push(p);k.updateMatrixWorld();if(o.flat)k.raycast=()=>{};return p};
 // ---- 佔用格（4 公尺）：道路、鐵路、河、整平區、村鎮不長樹籬與樹 ----
 const CS=4,CW=Math.ceil(1000/CS)+1,CH=Math.ceil(1500/CS)+1,occ=new Uint8Array(CW*CH);
 const ci=(X,z)=>{const i=Math.floor((X+500)/CS),j=Math.floor((z+750)/CS);return i<0||j<0||i>=CW||j>=CH?-1:j*CW+i};
 const mark=(X,z,r)=>{for(let dz=-r;dz<=r;dz+=CS)for(let dx=-r;dx<=r;dx+=CS){if(dx*dx+dz*dz>r*r+8)continue;const o=ci(X+dx,z+dz);if(o>=0)occ[o]=1}};
 const markL=(pl,r)=>{for(let i=0;i<pl.length-1;i++){const[ax,az]=pl[i],[bx,bz]=pl[i+1],n=Math.ceil(hyp(bx-ax,bz-az)/2);for(let k=0;k<=n;k++)mark(ax+(bx-ax)*k/n,az+(bz-az)*k/n,r)}};
 const markR=(r,m=0)=>{for(let z=r[1]-m;z<=r[3]+m;z+=CS)for(let X=r[0]-m;X<=r[2]+m;X+=CS){const o=ci(X,z);if(o>=0)occ[o]=1}};
 const free=(X,z)=>{const o=ci(X,z);return o>=0&&!occ[o]};
 for(const r of L1.ROADS)markL(r.q,r.w+5);markL(L1.RAIL,8);markL(L1.SPUR,7);for(const t of L1.TR)markL(t,5);for(const t of L1.DITCH)markL(t,7);
 markR([-484,336,-20,644]);markR([L1.F.yard[0]-6,320,L1.F.yard[2]+16,456]);markR(L1.TOWN,6);markR(L1.ART,6);markR(L1.DEP,6);
 for(let z=-740;z<750;z+=4){const X=xr(z);for(let d=-16;d<=16;d+=4){const o=ci(X+d,z);if(o>=0)occ[o]=1}}
 const VIL=L1.VIL;for(const[x,z,r]of VIL)mark(x,z,r);
 // ================= 地物積木 =================
 // 樹籬（10 公尺一段，土堤上長灌木，偶爾一棵老橡樹）
 const hedge=(ax,az,bx,bz)=>{const cx=(ax+bx)/2,cz=(az+bz)/2,L=hyp(bx-ax,bz-az),ry=Math.atan2(bx-ax,bz-az),h0=height(cx,cz),b=new B(),n=Math.max(2,Math.round(L/2.2)),sx=Math.sin(ry),sz=Math.cos(ry);
  for(let i=0;i<n;i++){const t=-L/2+(i+.5)*L/n,y=height(cx+sx*t,cz+sz*t)-h0;b.box(2.7,1.8,L/n+.12,0,y+.6,t,EARTH[i%2],{tx:.5,tz:1,k:6});// 土堤：底寬 2.7、高 1.5（考據 2.4～3 × 1.2～1.8）
   b.add(new T.IcosahedronGeometry(1.05+rnd()*.4,0),HG[(i+(rnd()*4|0))%4],(rnd()-.5)*.6,y+2.3+rnd()*.4,t,{rx:rnd()*3,ry:rnd()*3,k:0});
   b.add(new T.IcosahedronGeometry(.8+rnd()*.3,0),HG[(i+2)%4],(rnd()-.5)*.8,y+3.4+rnd()*.5,t+(rnd()-.5)*.8,{rx:rnd()*3,ry:rnd()*3,k:0})}// 連灌木總高約 4.6～5 公尺
  if(rnd()<.22){const t=(rnd()-.5)*L*.5,y=height(cx+sx*t,cz+sz*t)-h0,q=.9+rnd()*.4;b.rod(0,y,t,.1,y+4.6*q,t,.28*q,0x5d4a36,{k:5}).rod(.1,y+3.4*q,t,1.2,y+5*q,t+.3,.12*q,0x5d4a36,{k:5});
   for(let i=0;i<6;i++){const a=i*1.9;b.add(new T.IcosahedronGeometry((1.3+rnd()*.5)*q,0),LEAF[i%3],Math.cos(a)*1.3*q,y+(5.2+rnd()*1.4)*q,t+Math.sin(a)*1.3*q,{rx:i,ry:i*2,k:0})}}
  return add(b,cx,cz,{ry,r:1.2,hp:520,kind:'hedge',col:0x4d5f34,seg:[ax,az,bx,bz]})};
 // 樹：橡樹、白楊（河邊）、蘋果樹（果園）
 const tree=(b,x,y,z,kind)=>{if(kind=='pop'){const q=.9+rnd()*.3;b.rod(x,y,z,x,y+8*q,z,.2,0x5d4a36,{k:5});for(let i=0;i<5;i++)b.add(new T.IcosahedronGeometry((1.3-i*.16)*q,0),LEAF[i%4],x+(rnd()-.5)*.4,y+(3.2+i*1.5)*q,z+(rnd()-.5)*.4,{rx:i,ry:i,k:0});return}
  if(kind=='app'){b.rod(x,y,z,x+.2,y+1.6,z,.14,0x5d4a36,{k:5});for(let i=0;i<4;i++){const a=i*1.6;b.add(new T.IcosahedronGeometry(1+rnd()*.3,0),LEAF[(i+1)%4],x+Math.cos(a)*.8,y+2.2+rnd()*.5,z+Math.sin(a)*.8,{rx:i,ry:i*2,k:0})}return}
  const q=.8+rnd()*.5;b.rod(x,y,z,x+.1,y+4.2*q,z,.3*q,0x5d4a36,{k:5});for(let i=0;i<6;i++){const a=i*1.05+rnd();b.add(new T.IcosahedronGeometry((1.4+rnd()*.6)*q,0),LEAF[i%4],x+Math.cos(a)*1.5*q,y+(4.4+rnd()*1.6)*q,z+Math.sin(a)*1.5*q,{rx:i,ry:i*2,k:0})}};
 const tree1=(x,z,kind)=>{const b=new B();tree(b,0,0,0,kind);return add(b,x,z,{r:.5,hp:60,kind:'tree',col:LEAF[0]})};
 // 石屋：牆、石板瓦或紅瓦屋頂、煙囪；部分有木構架；dmg 時屋頂塌一半
 const house=(x,z,ry,w,d,fl,dmg,o={})=>{const b=new B(),h=3.3*fl,wc=ST[(rnd()*4)|0],rf=o.tile?TILE:SL;b.box(w,h,d,0,h/2,0,wc,{k:6}).box(w+.1,.3,d+.1,0,.15,0,ST[1],{k:6});
  for(let f=0;f<fl;f++)for(let i=0;i<Math.floor(d/2.6);i++)for(const sd of[-1,1])b.box(.1,1,.8,sd*(w/2+.02),1.9+f*3.3,-d/2+1.6+i*2.6,0x2e2a25,{k:0}).box(.12,1.1,.12,sd*(w/2+.05),1.9+f*3.3,-d/2+1.15+i*2.6,0x4f6a5c,{k:4});
  if(o.tim)for(let i=0;i<=Math.floor(d/1.6);i++)for(const sd of[-1,1])b.box(.06,h,.16,sd*(w/2+.04),h/2,-d/2+i*1.6,DKW,{k:5});
  b.box(1.1,2,.1,0,1,d/2+.02,0x4a3a2a,{k:5});
  for(const sd of[-1,1]){if(dmg&&sd>0)continue;b.box(w/2+.55,.22,d+.6,sd*w/4.2,h+1.15,0,rf[sd>0?0:1],{rz:-sd*.72,k:3})}
  b.box(.16,1.8,d,0,h+.9,0,ST[1],{k:6,tz:1}).box(.8,2.2,.8,w*.25,h+1.6,-d*.3,ST[2],{k:6});
  if(dmg){for(let i=0;i<12;i++)b.box(.4+rnd()*.5,.3+rnd()*.3,.4+rnd()*.4,w/2+(rnd()-.2)*2.4,.15,(rnd()-.5)*d,ST[i%3],{ry:rnd()*3,rz:rnd(),k:6});for(let i=0;i<4;i++)b.box(1.4,.1,.2,(rnd()-.2)*w/2,h+.2+rnd()*.6,(rnd()-.5)*d*.8,0x5d4a36,{rz:rnd()-.5,ry:rnd(),k:5})}
  return add(b,x,z,{ry,r:Math.max(w,d)*.5,col:wc})};
 const church=(x,z,ry,big)=>{const b=new B(),L=big?22:16,Wd=big?10:9;b.box(Wd,7,L,0,3.5,0,ST[1],{k:6}).box(Wd+.2,.4,L+.2,0,.2,0,ST[0],{k:6});for(const sd of[-1,1])b.box(Wd*.6,.24,L+.6,sd*Wd*.26,8.6,0,SL[0],{rz:-sd*.83,k:3});
  for(let i=0;i<Math.floor(L/3.6);i++)for(const sd of[-1,1])b.box(.1,2.6,1,sd*(Wd/2+.02),4,-L/2+2+i*3.6,0x3a3a44,{k:0});
  const th=big?19:15;b.box(4.6,th,4.6,0,th/2,L/2+2.2,ST[0],{k:6}).cyl(0,3.4,big?11:8,0,th+(big?5.5:4),L/2+2.2,SL[1],{seg:8,k:3});for(const sd of[-1,1])b.box(.1,2.2,1.3,sd*2.32,th-2.4,L/2+2.2,0x2a2622,{k:0});
  return add(b,x,z,{ry,r:Wd*.6,col:ST[1]})};
 const stoneWall=(x0,z0,x1,z1)=>{const L=hyp(x1-x0,z1-z0),n=Math.max(1,Math.round(L/10));for(let i=0;i<n;i++){const ax=x0+(x1-x0)*i/n,az=z0+(z1-z0)*i/n,bx=x0+(x1-x0)*(i+1)/n,bz=z0+(z1-z0)*(i+1)/n,cx=(ax+bx)/2,cz=(az+bz)/2,ry=Math.atan2(bx-ax,bz-az),h0=height(cx,cz),b=new B(),m=Math.round(hyp(bx-ax,bz-az)/1.3);
  for(let k=0;k<m;k++){const t=-hyp(bx-ax,bz-az)/2+(k+.5)*1.3,y=height(cx+Math.sin(ry)*t,cz+Math.cos(ry)*t)-h0;for(let r=0;r<3;r++)b.box(.6,.34,1.3,0,y+.17+r*.34,t+(r%2?.3:-.3),ST[(k+r)%4],{k:6})}
  add(b,cx,cz,{ry,r:.6,hp:260,kind:'brick',col:ST[0],seg:[ax,az,bx,bz]})}};
 // ---- 連續工事：一條折線切成約 12 公尺一段，每段一個物件（主人：沙包不要再一顆一顆擺）----
 const chunks=(pl,len=12)=>{const out=[];let cur=[pl[0]],acc=0;for(let i=1;i<pl.length;i++){acc+=hyp(pl[i][0]-pl[i-1][0],pl[i][1]-pl[i-1][1]);cur.push(pl[i]);if(acc>=len||i==pl.length-1){if(cur.length>1)out.push(cur);cur=[pl[i]];acc=0}}return out};
 // 沿線堆疊：每 step 公尺放一個，cb(b, 局部x, 局部y(地面), 局部z, 方向角, 側向單位向量)
 const along=(pts,step,cb,cx,cz,h0)=>{for(let i=0;i<pts.length-1;i++){const[ax,az]=pts[i],[bx,bz]=pts[i+1],L=hyp(bx-ax,bz-az),ry=Math.atan2(bx-ax,bz-az),n=Math.max(1,Math.round(L/step));for(let k=0;k<n;k++){const t=(k+.5)/n,x=ax+(bx-ax)*t,z=az+(bz-az)*t;cb(x-cx,height(x,z)-h0,z-cz,ry,[Math.cos(ry),-Math.sin(ry)],k)}}};
 // 沙包胸牆：三層交錯的沙包貼著地面連續堆，front＝擺在折線的哪一側（世界向量，朝敵）
 const parapet=(pl,front,o={})=>{for(const c of chunks(pl,12)){const a=c[0],e=c[c.length-1],cx=(a[0]+e[0])/2,cz=(a[1]+e[1])/2,h0=height(cx,cz),b=new B(),off=o.off??1.6,ly=o.layers||3;
  along(c,.62,(x,y,z,ry,[nx,nz],k)=>{const sd=nx*front[0]+nz*front[1]>0?1:-1,ox=nx*sd*off,oz=nz*sd*off;for(let r=0;r<ly;r++){const sh=(r%2?.31:0);b.box(.62,.27,.42,x+ox+Math.sin(ry)*sh,y+.14+r*.26-(r?0:.02),z+oz+Math.cos(ry)*sh,SAND[(k+r)%4],{ry,k:0})}
   if(o.berm)b.box(1.6,.55,.66,x-ox*.9,y+.2,z-oz*.9,EARTH[k%3],{ry,tx:.5,k:6})},cx,cz,h0);
  const gx=e[0]-a[0],gz=e[1]-a[1],gl=hyp(gx,gz)||1,nx=gz/gl,nz=-gx/gl,sd=nx*front[0]+nz*front[1]>0?1:-1,of2=off*sd;
  add(b,cx,cz,{r:0,hp:o.hp??240,kind:'sand',col:SAND[0],seg:[a[0]+nx*of2,a[1]+nz*of2,e[0]+nx*of2,e[1]+nz*of2]})}};
 // 塹壕底的踏板與壕壁木板（地形已經挖下 1.3 公尺）
 const duck=pl=>{for(const c of chunks(pl,14)){const a=c[0],e=c[c.length-1],cx=(a[0]+e[0])/2,cz=(a[1]+e[1])/2,h0=height(cx,cz),b=new B();along(c,1.1,(x,y,z,ry,[nx,nz],k)=>{b.box(.9,.06,1,x,y+.04,z,0x7a6446,{ry,k:5});if(k%2==0)for(const sd of[-1,1])b.box(.08,1.1,1.05,x+nx*sd*.85,y+.45,z+nz*sd*.85,DKW,{ry,k:5})},cx,cz,h0);add(b,cx,cz,{r:0,kind:'flat',flat:1})}};
 // 鐵絲網帶：木樁＋三股鐵絲＋蛇腹鐵絲，12 公尺一段，被機體壓過就倒
 const wireBelt=pl=>{for(const c of chunks(pl,12)){const a=c[0],e=c[c.length-1],cx=(a[0]+e[0])/2,cz=(a[1]+e[1])/2,h0=height(cx,cz),b=new B();
  along(c,3,(x,y,z,ry,[nx,nz],k)=>{for(const sd of[-1,1])b.rod(x+nx*sd*.6,y,z+nz*sd*.6,x+nx*sd*.3,y+1.25,z+nz*sd*.3,.045,0x5d5a52,{k:2});
   const dx=Math.sin(ry)*1.5,dz=Math.cos(ry)*1.5;for(const yy of[.4,.8,1.15])b.rod(x-dx,y+yy,z-dz,x+dx,y+yy+.04,z+dz,.012,0x8a8478,{k:2});
   for(let q=0;q<4;q++){const t0=-1.5+q*.75,t1=t0+.75,u0=(q%2?.45:-.45);b.rod(x+Math.sin(ry)*t0+nx*u0,y+.3+(q%2)*.45,z+Math.cos(ry)*t0+nz*u0,x+Math.sin(ry)*t1-nx*u0,y+.75-(q%2)*.45,z+Math.cos(ry)*t1-nz*u0,.014,0x9a9488,{k:2})}},cx,cz,h0);
  add(b,cx,cz,{r:0,hp:35,kind:'wire',col:0x5d5a52,seg:[a[0],a[1],e[0],e[1]]})}};
 // 混凝土牆（海堤、谷口反戰車牆）
 const cwall=(pl,hh,th,col=CON)=>{for(const c of chunks(pl,10)){const a=c[0],e=c[c.length-1],cx=(a[0]+e[0])/2,cz=(a[1]+e[1])/2,h0=height(cx,cz),b=new B();along(c,1.9,(x,y,z,ry,_,k)=>{b.box(th,hh+.6,2,x,y+hh/2-.3,z,col[k%col.length],{ry,tx:.8,k:6})},cx,cz,h0);
  add(b,cx,cz,{r:0,kind:'solid',col:col[0],seg:[a[0],a[1],e[0],e[1]]})}};
 // ================= 1. 瓦勒灘頭（尺寸依主人的考據文件換算，見 docs/DESIGN.md「等級一地形依據」）=================
 const south=[0,-1],cove=X=>Math.abs(X)<205,TD=L1.TIDE,zU=(X,u)=>shoreX(X)+u,zf=L1.cliffF;
 const inDraw=(X,m=0)=>L1.DR.some(d=>Math.abs(X-d.X)<d.w0+m);
 // 反登陸障礙四帶（照奧馬哈，由海往岸）：比利時門 → 木樁（每三根一根綁地雷）→ 斜坡障礙（掛地雷）→ 捷克刺蝟；避開兩道潮溝
 for(let X=-200;X<200;X+=15+rnd()*4){if(rnd()<.2)continue;const z=zU(X,24+rnd()*6),[x]=W(X,z),b=new B();
  for(const sd of[-1,1])b.box(.18,3,.18,sd*1.5,1.5,0,STEEL,{k:2}).rod(sd*1.5,2.9,0,sd*1.5,0,-2.6,.08,STEEL,{k:2});b.box(3.2,.16,.16,0,2.9,0,STEEL,{k:2}).box(3.2,.16,.16,0,1.5,0,STEEL,{k:2}).rod(-1.5,.2,0,1.5,2.8,0,.06,STEEL,{k:2}).rod(1.5,.2,0,-1.5,2.8,0,.06,STEEL,{k:2});
  add(b,x,z,{ry:(rnd()-.5)*.2,r:1.6,hp:160,kind:'brick',col:STEEL})}
 for(let X=-202;X<202;X+=7+rnd()*5){if(rnd()<.22)continue;const z=zU(X,58+rnd()*8),[x]=W(X,z),b=new B();b.rod(0,0,0,0,2.4,-1.4,.14,WOOD,{k:5});const mine=rnd()<.33;if(mine)b.cyl(.32,.32,.12,0,2.45,-1.42,0x4b4d50,{seg:10,rx:-.52,k:2});
  add(b,x,z,{r:.3,hp:30,kind:'tree',col:WOOD});if(mine&&!inDraw(X))MINES.push([x,z-1.2])}
 for(let X=-198;X<198;X+=12+rnd()*6){if(rnd()<.3)continue;const z=zU(X,76+rnd()*8),[x]=W(X,z),b=new B();// 斜坡障礙：兩根斜木朝海，頂端掛地雷
  b.rod(0,0,-3.2,0,2.6,0,.16,WOOD,{k:5}).rod(0,0,0,0,2.5,-.2,.14,WOOD,{k:5}).rod(-.5,0,-1.2,.5,1.6,-1.1,.08,WOOD,{k:5}).cyl(.3,.3,.12,0,2.75,.05,0x4b4d50,{seg:10,k:2});
  add(b,x,z,{ry:(rnd()-.5)*.3,r:.5,hp:40,kind:'tree',col:WOOD});if(!inDraw(X))MINES.push([x,z])}
 for(let X=-204;X<204;X+=6+rnd()*4){if(rnd()<.28)continue;const z=zU(X,112+rnd()*14),[x]=W(X,z),b=new B();for(const[rx,ry]of[[0,0],[0,1.57],[1.57,.78]])b.box(.2,.2,2.6,0,.95,0,STEEL,{rx:rx+.6,ry,k:2});add(b,x,z,{ry:rnd()*3,r:.9,hp:90,kind:'brick',col:STEEL})}
 // 擱淺燒毀的登陸艇（上一波搶灘失敗）
 for(const[X,u,ry]of[[-80,10,.4],[118,30,-.3],[40,4,.15],[-160,70,.6]]){const z=zU(X,u),[x]=W(X,z),{g}=lcraft(scene,true);g.position.set(x,height(x,z)-.3,z);g.rotation.set(.05,s*ry,.08);g.updateMatrixWorld(true);const p={mesh:g,m:g.children[0].material,r:3,hp:1e9,kind:'solid',col:0x3a3833,x,z};g.userData.prop=p;g.traverse(c=>{c.userData.prop=p});props.push(p)}
 // 海堤（只有西半段：卵石堤後，石砌轉木造，高 1.5～2.5 公尺，兩個缺口）與堤後一排濱海別墅
 {let seg=[];const out=()=>{if(seg.length>1){const wood=seg[0][0]>-100;cwall(Wp(seg),wood?1.6:2.4,wood?.5:.9,wood?[0x6b5540,0x5d4a36,0x74604a]:[0x9a9282,0xa8a090,0x8d8676])}seg=[]};
  for(let X=-205;X<=0;X+=4){if(inDraw(X,5)||Math.abs(X+62)<6||Math.abs(X+100)<2){out();continue}seg.push([X,zU(X,TD+L1.SHW+1.5)])}out()}
 for(let X=-196;X<-10;X+=21){if(inDraw(X,8)||Math.abs(X+62)<10)continue;const z=zU(X,TD+L1.SHW+20),[x]=W(X,z);house(x,z,s*PI,8,10,2,rnd()<.5,{tim:rnd()<.3})}
 // 崖腳鐵絲網（谷口谷底與 F-1 小徑斷開）
 {let seg=[];const out=()=>{if(seg.length>1)wireBelt(Wp(seg));seg=[]};for(let X=-204;X<=204;X+=4){if(inDraw(X,2)||Math.abs(X-L1.F1X)<4){out();continue}seg.push([X,zf(X)-8+1.5*Math.sin(X*.1)])}out()}
 // 崖腳雷區：一排代表，每 5 公尺一顆，留 8 公尺寬的雷區通道
 for(let X=-200;X<200;X+=5){if(inDraw(X,3)||((X+400)%48)<8)continue;const[x]=W(X,0);MINES.push([x,zf(X)-16+(rnd()-.5)*4])}
 // 谷口：西谷口兩道反戰車牆（各 38 × 2.7 × 1.8 公尺，中間 13 公尺缺口）、中谷口兩道短牆、東谷口一道反戰車壕（地形已挖）；牆前地雷
 for(const d of L1.DR){const zw=zf(d.X)-12;if(d.X==150){for(let i=0;i<6;i++){const X=d.X+(rnd()-.5)*30,z=zw-6-rnd()*8;if(Math.abs(X-d.X)<4)continue;const[x]=W(X,z);MINES.push([x,z])}continue}
  const L=d.X<0?38:22;for(const sd of[-1,1])cwall(Wp([[d.X+sd*6.5,zw],[d.X+sd*(6.5+L),zw-1]]),2.7,1.8);
  for(let i=0;i<8;i++){const X=d.X+(rnd()-.5)*(2*L+13),z=zw-5-rnd()*9;if(Math.abs(X-d.X)<4)continue;const[x]=W(X,z);MINES.push([x,z])}}
 // 谷口路邊的雷區三角牌
 const sign=(x,z,ry)=>{const b=new B();b.rod(0,0,0,0,1.6,0,.05,WOOD,{k:5}).box(.7,.6,.04,0,1.5,0,0xd8c24a,{rz:.785,k:3}).box(.4,.35,.05,0,1.5,0,0x9a4f3d,{rz:.785,k:3});return add(b,x,z,{ry,r:.2,hp:20,kind:'tree',col:WOOD})};
 for(const d of L1.DR){const[x]=W(d.X+d.w0+2,0);sign(x,zf(d.X)-4,0)}
 // 崖坡灌叢（東谷口以東較密，給步兵掩蔽）
 for(let i=0;i<150;i++){const X=-200+rnd()*400,z=zf(X)+10+rnd()*70;if(inDraw(X,6)||Math.abs(X-L1.F1X)<5)continue;if(X<130&&rnd()<.55)continue;const[x]=W(X,z),b=new B();for(let k=0;k<3;k++)b.add(new T.IcosahedronGeometry(.8+rnd()*.5,0),HG[(k+i)%4],(rnd()-.5)*1.6,.5+rnd()*.4,(rnd()-.5)*1.6,{rx:k,ry:i,k:0});add(b,x,z,{r:.8,hp:40,kind:'tree',col:HG[0]})}
 // F-1 小徑：沿路的木樁與繩索
 for(let z=zf(L1.F1X)+4;z<zf(L1.F1X)+86;z+=7){for(const sd of[-1,1]){const[x]=W(L1.F1X+sd*2.4,0),b=new B();b.rod(0,0,0,0,1.1,0,.06,WOOD,{k:5});add(b,x,z,{r:.1,hp:10,kind:'tree',col:WOOD})}}
 // 塹壕（踏板與壕壁木板）、胸牆（照各段朝向）、鐵絲網
 for(let i=0;i<L1.TR.length;i++){const pl=Wp(L1.TR[i]),f=L1.TRF[i];duck(pl);if(f)parapet(pl,[s*f[0],f[1]],{berm:1});else parapet(pl,[0,0],{layers:2,off:1.4})}
 for(const t of L1.WIRE)wireBelt(Wp(t));
 // 反戰車壕後方的胸牆（中谷口崖頂兩段與鎮南兩段，朝南）
 for(const i of[0,1,3,4]){const pl=Wp(L1.DITCH[i]).map(([x,z])=>[x,z+5]);parapet(pl,south,{off:0,layers:2,hp:300})}
 // 谷頂三個村：科勒維（中谷口）、勒穆蘭（西谷口）、聖洛朗（東谷口），被艦砲轟過
 {const H=[[-22,-12,0,7,9,1],[-24,10,PI/2,6,8,0],[24,-14,0,6,9,1],[26,8,PI/2,7,9,0],[-32,28,0,6,8,1],[30,26,0,6,8,0],[44,-6,PI/2,6,8,0],[-46,4,PI/2,7,8,1]];
  for(const[X,z,ry,w,d,dm]of H){const[x]=W(10+X,0);house(x,-284+z,s*ry,w,d,1,dm)}const[cx]=W(56,0);church(cx,-270,0,false)}
 for(const[X,z,ry,dm]of[[-166,-290,0,1],[-128,-292,PI/2,0],[-170,-268,PI/2,1],[-124,-270,0,1]]){const[x]=W(X,0);house(x,z,s*ry,6,8,1,dm,{tim:rnd()<.5})}
 for(const[X,z,ry,dm]of[[166,-282,0,1],[190,-286,PI/2,0],[186,-262,0,1]]){const[x]=W(X,0);house(x,z,s*ry,6,8,1,dm)}
 // 西岬角：海岸砲台（4 座砲位一字排開、間距 40 公尺，照 Azeville；射擊指揮所在前方 40 公尺崖邊，照 Longues）。砲之後換成 M272 砲廓
 L1.BAT={pits:[[-430,-532],[-390,-536],[-350,-536],[-310,-532]],cmd:[-370,-572]};
 for(const[X,z]of L1.BAT.pits){const[x]=W(X,z),b=new B(),h0=height(x,z);for(let i=0;i<14;i++){const a=i/14*PI*2;b.box(2.2,1.2,2.6,Math.sin(a)*7.2,height(x+Math.sin(a)*7.2,z+Math.cos(a)*7.2)-h0+.4,Math.cos(a)*7.2,CON[i%3],{ry:a,tx:.7,k:6})}b.cyl(6,6,.12,0,.06,0,0x7d786c,{seg:16,k:6});add(b,x,z,{r:0,kind:'flat',flat:1})}
 {const[x,z]=W(...L1.BAT.cmd),b=new B();b.box(10,3,8,0,1.2,0,CON[0],{k:6}).box(10.6,.5,8.6,0,2.9,0,CON[1],{k:6}).box(4,.8,.2,0,2,-4.05,0x1c1c1a,{k:0});for(let i=0;i<10;i++)b.box(2,1.4,2,(rnd()-.5)*9,3.4,(rnd()-.5)*7,EARTH[i%3],{ry:rnd()*3,tx:.6,tz:.6,k:6});add(b,x,z,{r:4.6,col:CON[0]})}
 // 東岬角：河口東邊的觀測所
 {const[x,z]=W(430,-560),b=new B();b.box(6,2.6,6,0,1.1,0,CON[0],{k:6}).box(3,1,3,0,3,0,CON[1],{k:6}).box(2.6,.3,.1,0,3,-1.55,0x1c1c1a,{k:0});add(b,x,z,{r:3,col:CON[0]})}
 // 隆美爾蘆筍（反空降木樁，考據：內陸開闊地、間距 8～10 公尺）：機場北邊、核心區南邊的田、河谷北段西岸草地
 const asp=(r,step)=>{for(let z=r[1];z<r[3];z+=step)for(let X=r[0];X<r[2];X+=step){const XX=X+(rnd()-.5)*3,zz=z+(rnd()-.5)*3;if(!free(XX,zz)||rnd()<.25)continue;const[x]=W(XX,zz),b=new B();b.rod(0,0,0,.2,3.4,.1,.13,0x6d583a,{k:5});add(b,x,zz,{r:.25,hp:25,kind:'tree',col:0x6d583a})}};
 asp([60,290,200,330],10);asp([-470,650,-260,700],10);asp([300,120,336,190],10);
 // 被炸過的彈坑
 const crater=(x,z,r)=>{const b=new B();b.cyl(r,r*1.1,.06,0,.04,0,0x4e4334,{seg:12,k:0});for(let i=0;i<8;i++){const a=i*.8+rnd();b.box(.9,.3,.6,Math.cos(a)*(r+.3),.1,Math.sin(a)*(r+.3),0x6b5a44,{ry:a,k:6})}add(b,x,z,{r:0,kind:'flat',flat:1})};
 for(let i=0;i<80;i++){const X=-230+rnd()*460,z=-520+rnd()*280;if(!free(X,z)||Math.abs(z-zf(X)-45)<44)continue;const[x]=W(X,z);crater(x,z,1.2+rnd()*1.4)}
 // ================= 2. 樹籬區 =================
 // 田塊：北半每 71 公尺一道樹籬、南半 150 公尺的大田，每塊田一個開口（l1ter.js 的 F.hedges）
 const BOCR=L1.REG.boc;
 const inBoc=(X,z)=>X>BOCR[0]+4&&X<BOCR[2]-6&&z>BOCR[1]+2&&z<BOCR[3]-4&&!inForest(X,z);
 for(const[ax,az,bx,bz]of L1.F.hedges){const mx=(ax+bx)/2,mz=(az+bz)/2;if(!inBoc(mx,mz)||!free(mx,mz))continue;const[a]=W(ax,0),[c]=W(bx,0);hedge(a,az,c,bz)}
 // 低窪小路兩側的樹籬
 for(const r of L1.ROADS)if(r.sk)for(let i=0;i<r.q.length-2;i+=2){const[ax,az]=r.q[i],[bx,bz]=r.q[i+2],L=hyp(bx-ax,bz-az)||1,nx=(bz-az)/L,nz=-(bx-ax)/L;for(const sd of[-1,1]){const o=r.w+3.2,mx=(ax+bx)/2+nx*sd*o,mz=(az+bz)/2+nz*sd*o;if(VIL.some(([x,z,rr])=>hyp(mx-x,mz-z)<rr)||rnd()<.12||mz>240)continue;const[a]=W(ax+nx*sd*o,0),[c]=W(bx+nx*sd*o,0);hedge(a,az+nz*sd*o,c,bz+nz*sd*o)}}
 // 聖瓦勒村：沿路的石屋、教堂、石牆圍的院子
 {const[vx,vz]=[-222,-40],H=[[-14,16,0,7,9,1],[-26,10,PI/2,6,9,0],[-14,-14,0,7,10,0],[-28,-12,PI/2,6,8,1],[14,-16,0,6,10,1],[28,-12,PI/2,6,9,0],[-12,32,0,6,8,1],[36,-10,PI/2,6,8,0],[36,12,PI/2,7,8,1],[-40,10,PI/2,6,8,0],[-12,-32,0,6,8,0],[12,-32,0,7,9,1],[18,30,0,6,8,0]];
  for(const[X,z,ry,w,d,dm]of H){const[x]=W(vx+X,0);house(x,vz+z,s*ry,w,d,1+(rnd()<.3),dm,{tim:rnd()<.4})}
  const[cx]=W(vx+22,0);church(cx,vz+18,s*PI/2,false);
  for(const[a,b,c,d]of[[-48,-26,-48,26],[-48,26,-20,40],[30,30,48,24]]){const[x0]=W(vx+a,0),[x1]=W(vx+c,0);stoneWall(x0,vz+b,x1,vz+d)}}
 // 農莊：石屋＋穀倉＋乾草堆
 const farm=(X,z,ry)=>{const[x]=W(X,z);house(x,z,s*ry,7,10,1,rnd()<.4,{tim:1});const[x2]=W(X+12*Math.cos(ry),0);house(x2,z-12*Math.sin(ry),s*ry+PI/2,6,12,1,0,{tile:1});
  for(let i=0;i<3;i++){const[x3]=W(X-10+i*4,0),b=new B();b.cyl(1.5,1.7,2.4,0,1.2,0,0xb59a5a,{seg:9,k:6}).cyl(.2,1.5,1,0,2.9,0,0xa58b4c,{seg:9,k:6});add(b,x3,z+14,{r:1.5,hp:60,kind:'tree',col:0xb59a5a})}};
 for(const[X,z,ry]of[[-410,-130,.3],[-120,150,0],[-430,90,-.4],[-80,-180,.8],[-300,190,1.2],[-360,-220,0]])if(free(X,z))farm(X,z,ry);
 // 勒韋丘的果園
 for(let z=10;z<90;z+=9)for(let X=-380;X<-280;X+=9){if(!free(X,z)||rnd()<.2)continue;const[x]=W(X+(rnd()-.5)*2,0);tree1(x,z+(rnd()-.5)*2,'app')}
 // ================= 勒弗雷森林（樹籬區與機場之間）=================
 for(let z=220;z<300;z+=12)for(let X=-496;X<-30;X+=12){if(!inForest(X+6,z+6))continue;const XX=X+6,zz=z+6;if(!free(XX,zz))continue;const[x]=W(XX,zz),b=new B(),h0=height(x,zz);
  for(let i=0;i<4;i++){const dx=(rnd()-.5)*10,dz=(rnd()-.5)*10;tree(b,dx,height(x+dx,zz+dz)-h0,dz,'oak')}add(b,x,zz,{r:3.2,hp:300,kind:'solid',col:LEAF[0]})}
 // ================= 3. 灰柳河谷 =================
 // 河岸的白楊
 for(let z=-560;z<740;z+=14+rnd()*10){for(const sd of[-1,1]){if(rnd()<.45)continue;const X=xr(z)+sd*(12+rnd()*6);if(L1.BR.some(b=>Math.abs(z-b.z)<14)||L1.FORDS.some(f=>Math.abs(z-f)<16))continue;if(z>396&&z<530&&sd<0)continue;if(L1.floodK(X,z)>.3)continue;const[x]=W(X,z);tree1(x,z,'pop')}}
 // 橋：河口鋼樑橋、堤道石橋（跨 16 公尺）、灰柳石橋、聖阿芒石橋；舊鐵橋只剩橋墩
 const bridge=(bz,hl,steel)=>{const X0=xr(bz),[x]=W(X0,bz),y0=height(x,bz),b=new B(),wd=7;b.box(hl*2,.5,wd,0,-.1,0,steel?0x6b665c:CON[1],{k:6});
  for(const sd of[-1,1]){if(steel){for(let i=-hl;i<hl;i+=2.4)b.rod(i,.2,sd*wd/2,i+1.2,2.4,sd*wd/2,.06,0x55524a,{k:2}).rod(i+1.2,2.4,sd*wd/2,i+2.4,.2,sd*wd/2,.06,0x55524a,{k:2});b.box(hl*2,.16,.16,0,2.4,sd*wd/2,0x55524a,{k:2})}
   else b.box(hl*2,.9,.5,0,.5,sd*(wd/2-.25),ST[1],{k:6})}
  for(const px of[-5,5])b.box(1.6,4.6,wd-.6,px,-2.6,0,steel?CON[2]:ST[3],{k:6});return add(b,x,bz,{yA:y0,r:0,kind:'flat',flat:1})};
 for(const g of L1.BR)bridge(g.z,g.hl,g.n=='河口橋');
 // 灰柳堤道：兩側路緣石樁，堤上燒毀的車輛（考據：La Fière 堤道一門反戰車砲就封得住）
 {const[c0,c1]=L1.CW;for(let X=c0;X<c1;X+=8){if(Math.abs(X-xr(L1.CWZ))<10)continue;for(const sd of[-1,1]){const[x]=W(X,0),b=new B();b.box(.3,.5,.3,0,.25,0,ST[(X/8|0)%4],{k:6});add(b,x,L1.CWZ+sd*2.4,{r:.15,hp:40,kind:'brick',col:ST[0]})}}
  for(const[X,dz,ry]of[[c0+40,.8,1.4],[c1-30,-.6,1.9]]){const[x]=W(X,0),z=L1.CWZ+dz,b=new B();b.box(2.2,1.2,5,0,.8,0,0x3a3833,{k:1}).box(2,1,2.2,0,1.8,-1,0x33312c,{k:1});add(b,x,z,{ry:s*ry,r:2,col:0x3a3833})}
  for(let i=0;i<26;i++){const X=c0+20+rnd()*(c1-c0-40),z=L1.CWZ+(rnd()<.5?-1:1)*(12+rnd()*70);if(L1.floodK(X,z)<.6)continue;const[x]=W(X,z),b=new B();b.rod(0,-.6,0,.1,2.6+rnd()*2,0,.12,0x4a3e30,{k:5}).rod(0,1.8,0,.8,2.6,.3,.06,0x4a3e30,{k:5});add(b,x,z,{r:.2,hp:20,kind:'tree',col:0x4a3e30})}}
 {const X0=xr(L1.BROKE),[x]=W(X0,L1.BROKE),b=new B(),y0=height(x,L1.BROKE);for(const px of[-7,0,7])b.box(1.8,6,6,px,0,0,ST[3],{k:6});b.box(9,.6,6.4,-9,1.6,0,ST[1],{rz:.25,k:6}).box(8,.6,6.4,9,1.2,.4,ST[1],{rz:-.35,k:6});for(let i=0;i<10;i++)b.box(1+rnd(),.6,1+rnd(),(rnd()-.5)*12,-1.6,(rnd()-.5)*6,ST[i%3],{ry:rnd()*3,k:6});add(b,x,L1.BROKE,{yA:y0,r:0,kind:'flat',flat:1})}
 // 淺灘：兩岸的木樁標示
 for(const f of L1.FORDS)for(const sd of[-1,1])for(const dz of[-7,7]){const[x]=W(xr(f)+sd*9,0),b=new B();b.rod(0,-.6,0,0,1.4,0,.08,WOOD,{k:5}).box(.12,.3,.12,0,1.4,0,0xd8d2bd,{k:0});add(b,x,f+dz,{r:.15,hp:20,kind:'tree',col:WOOD})}
 // 石橋西頭的小村（磨坊與幾間屋）
 {const bx=xr(-20)-60,H=[[-10,-14,0,7,9,0],[10,-16,0,6,8,1],[-12,12,PI/2,6,9,1],[12,14,PI/2,7,8,0],[-28,0,0,6,8,0]];for(const[X,z,ry,w,d,dm]of H){const[x]=W(bx+X,0);house(x,-20+z,s*ry,w,d,1,dm,{tile:rnd()<.5})}
  const[mx]=W(xr(-20)-24,0),b=new B();b.box(8,7,10,0,3.5,0,ST[0],{k:6}).box(8.6,.24,10.6,0,7.3,0,SL[0],{k:3}).cyl(3,3,.5,s*4.5,3,0,DKW,{ax:'x',seg:12,k:5});add(b,mx,6,{r:5,col:ST[0]})}
 // ================= 4. 勒弗雷機場 =================
 {const A=L1.AIR,run=A.run,apr=A.apr,cz=(run[1]+run[3])/2;
  for(let X=run[0];X<run[2];X+=20){const b=new B(),bad=rnd()<.15;b.box(19.8,.2,36,0,.1,0,(X/20&1)?0x8e8a80:0x9a968a,{k:6});if(!bad)b.box(8,.04,.5,0,.22,0,0xe0dccd,{k:0});else for(let i=0;i<6;i++)b.box(1.2+rnd(),.3,1+rnd(),(rnd()-.5)*12,.22,(rnd()-.5)*14,0x6f6b62,{ry:rnd()*3,k:6});const[x]=W(X+10,0);add(b,x,cz,{r:0,kind:'flat',flat:1,ry:0})}
  for(const X of[run[0]+6,run[2]-6]){const b=new B();for(let i=0;i<12;i++)b.box(5,.04,1.4,0,.23,-15.4+i*2.8,0xe0dccd,{k:0});const[x]=W(X,0);add(b,x,cz,{r:0,kind:'flat',flat:1})}
  for(let X=apr[0];X<apr[2];X+=24)for(let z=apr[1];z<apr[3];z+=19){const b=new B();b.box(23.8,.16,18.8,0,.08,0,((X+z)/4&1)?0x8a867c:0x96928a,{k:6});const[x]=W(X+12,0);add(b,x,z+9.5,{r:0,kind:'flat',flat:1})}
  // 滑行道：停機坪到跑道兩條
  for(const X of[-300,-180])for(let z=run[3];z<apr[1];z+=7){const b=new B();b.box(12,.14,7,0,.07,0,0x8e8a80,{k:6});const[x]=W(X,0);add(b,x,z+3.5,{r:0,kind:'flat',flat:1})}
  // 塔台
  {const[x,z]=W(...A.tower),b=new B();b.box(8,6.4,6,0,3.2,0,0xb9ad92,{k:6}).box(5,2.4,4.4,0,7.6,0,0xa99f88,{k:6});for(const sd of[-1,1])b.box(4.6,1.2,.08,0,7.9,sd*2.24,0x3a4a52,{k:0});b.box(5.6,.3,5,0,8.9,0,0x5b5f66,{k:3});
   b.rod(5,0,2,5,7,2,.06,STEEL,{k:2}).cyl(.35,.12,1.6,5.8,6.8,2,0xd87a3a,{ax:'x',k:3});add(b,x,z,{r:5,col:0xb9ad92})}
  // 有頂 U 形混凝土機堡（大 30 × 25、牆高 4；小 18 × 15、牆高 3），頂上偽裝網；開口朝跑道
  const shel=(X,z,big,face)=>{const[x]=W(X,z),b=new B(),w=big?30:18,d=big?25:15,hh=big?4:3,t=.8;
   for(const sd of[-1,1])b.box(t,hh,d,sd*(w/2-t/2),hh/2,0,CON[(sd+1)/2],{k:6});b.box(w,hh,t,0,hh/2,-d/2+t/2,CON[2],{k:6});b.box(w+.4,.5,d+.2,0,hh+.25,0,CON[1],{k:6});
   b.box(w+2,.06,d+2,0,hh+.56,0,0x5a6640,{k:0});for(let i=0;i<14;i++)b.box(2+rnd()*2,.12,1.6,(rnd()-.5)*w,hh+.62,(rnd()-.5)*d,[0x4d5f34,0x6b6046,0x5a6640][i%3],{ry:rnd()*3,k:0});
   for(const sd of[-1,1])b.box(t+.2,hh+.6,t+.4,sd*(w/2-t/2),(hh+.6)/2,d/2-.2,CON[0],{k:6});
   return add(b,x,z,{ry:face,r:0,col:CON[0],seg:[x-s*w/2*Math.cos(face),z+w/2*Math.sin(face)*s,x+s*w/2*Math.cos(face),z-w/2*Math.sin(face)*s]})};
  for(const[X,z]of A.bigS)shel(X,z,1,0);for(const[X,z]of A.smS)shel(X,z,0,PI);
  // T 形停機坑（深 2.7 公尺，地形已挖）邊上的沙包
  for(const[X,z]of A.tpit)parapet(Wp([[X-13,z-5.5],[X+13,z-5.5]]),south,{off:0,layers:2});
  // 高砲塔（高 9.1、寬 3.7 公尺）：跑道進場兩端
  for(const[X,z]of A.flt){const[x]=W(X,z),b=new B();for(const[dx,dz]of[[-1.6,-1.6],[1.6,-1.6],[-1.6,1.6],[1.6,1.6]])b.rod(dx,0,dz,dx*.8,8.6,dz*.8,.2,WOOD,{k:5});for(const y of[3,6])b.box(3.6,.15,.15,0,y,1.4,WOOD,{k:5}).box(3.6,.15,.15,0,y,-1.4,WOOD,{k:5});
   b.box(3.7,.4,3.7,0,8.9,0,DKW,{k:5});for(let i=0;i<4;i++){const a=i*PI/2;b.box(3.7,.9,.25,Math.sin(a)*1.75,9.5,Math.cos(a)*1.75,SAND[i],{ry:a,k:0})}add(b,x,z,{r:2.4,col:WOOD})}
  // 營房（整平帶外）與油桶
  for(const[X,z]of[[-470,616],[-470,640],[-440,656]]){const[x]=W(X,z),b=new B();b.box(16,3.2,7,0,1.6,0,0x7a7262,{k:5}).box(16.4,.2,7.6,0,3.5,0,0x5b5f66,{k:3,rz:0});add(b,x,z,{r:4,col:0x7a7262,ry:PI/2})}
  for(const[X,z]of[[-150,598],[-330,598],[-100,612]]){const[x]=W(X,z),b=new B();for(let i=0;i<9;i++)b.cyl(.3,.3,.9,(i%3)*.64,.45,((i/3)|0)*.64,[0x5f6646,0x7d4a3c][i%2],{seg:8,k:2});add(b,x,z,{r:1.2,hp:30,kind:'drum',col:0x5f6646})}
  // 機場外圍鐵絲網
  wireBelt(Wp([[-478,364],[-300,362],[-160,364],[-28,364]]))}
 // ================= 5. 聖阿芒核心區 =================
 {const[t0,z0,t1,z1]=L1.TOWN,cx=196,cz=462;
  for(let z=z0+8;z<z1-6;z+=12)for(let X=t0+8;X<t1-6;X+=13){const lx=(X-120)%26,lz=(z-396)%26;if(lx<8||lz<8)continue;if(Math.abs(X-cx)<18&&Math.abs(z-cz)<18)continue;if(rnd()<.1)continue;const[x]=W(X,z);house(x,z,s*(rnd()<.5?0:PI/2),7,9,2,rnd()<.3,{tile:rnd()<.5,tim:rnd()<.25})}
  const[x]=W(cx+24,0);church(x,cz+24,0,true);
  {const[x2]=W(cx,0),b=new B();b.box(2.4,1,2.4,0,.5,0,ST[1],{k:6}).box(1.2,4,1.2,0,3,0,ST[0],{k:6});add(b,x2,cz,{r:1.6,col:ST[0]})}}
 // 聖阿芒嶺：稜線上的觀測塹壕（朝南），嶺後的砲兵陣地：砲坑、彈藥掩體、偽裝網
 // 考據：砲間距 27～46 公尺；西側 4 門 10.5 公分 leFH 18（砲坑直徑 9）、東側 2 門 15 公分 sFH 18（砲坑直徑 12）
 L1.PITS=[[120,664,4.5],[156,668,4.5],[192,664,4.5],[228,668,4.5],[290,664,6],[334,668,6]];
 for(const[X,z,R]of L1.PITS){const rr=R+1.2,nn=Math.round(rr*3);const[x]=W(X,z),b=new B(),h0=height(x,z);for(let i=0;i<nn;i++){const a=i/nn*PI*2;if(Math.abs(Math.cos(a)+1)<.15)continue;b.box(1.6,1.3,1.4,Math.sin(a)*rr,height(x+Math.sin(a)*rr,z+Math.cos(a)*rr)-h0+.45,Math.cos(a)*rr,EARTH[i%3],{ry:a,tx:.6,k:6})}
  for(const[dx,dz]of[[-R+.5,-R+.5],[R-.5,-R+.5],[-R+.5,R-.5],[R-.5,R-.5]])b.rod(dx,0,dz,dx,3.4,dz,.06,WOOD,{k:5});b.box(R*2,.08,R*2,0,3.45,0,0x5a6640,{k:0});for(let i=0;i<10;i++)b.box(1.4,.12,1,(rnd()-.5)*R*1.8,3.52,(rnd()-.5)*R*1.8,[0x4d5f34,0x6b6046][i%2],{ry:rnd()*3,k:0});add(b,x,z,{r:0,kind:'flat',flat:1})}
 const bunk=(X,z,ry,w,d)=>{const[x]=W(X,z),b=new B();b.box(w,2.4,d,0,1,0,CON[0],{k:6}).box(w*.5,1.6,.3,0,.8,d/2+.1,0x2a2622,{k:0});for(let i=0;i<8;i++)b.box(w*.4,1.2,d*.4,(rnd()-.5)*w*.7,2.4,(rnd()-.5)*d*.7,EARTH[i%3],{ry:rnd()*3,tx:.5,tz:.5,k:6});return add(b,x,z,{ry:s*ry,r:Math.max(w,d)*.45,col:CON[0]})};
 for(const[X,z]of[[150,702],[230,704],[310,702],[118,640],[338,642]])bunk(X,z,PI,8,6);
 // ================= 鐵路（後方運補線）=================
 const RAILC=0x5c5a56,SLP=0x4a3c2c,BAL=0x7a7268;
 const track=(pl,flat=true)=>{for(const c of chunks(pl,16)){const a=c[0],e=c[c.length-1],cx=(a[0]+e[0])/2,cz=(a[1]+e[1])/2,h0=height(cx,cz),b=new B();
  for(let i=0;i<c.length-1;i++){const[ax,az]=c[i],[bx,bz]=c[i+1],L=hyp(bx-ax,bz-az),ry=Math.atan2(bx-ax,bz-az),mx=(ax+bx)/2-cx,mz=(az+bz)/2-cz,y=height((ax+bx)/2,(az+bz)/2)-h0;
   b.box(3.4,.32,L+.05,mx,y+.08,mz,BAL,{ry,tx:.75,k:6});for(const sd of[-.72,.72])b.box(.09,.14,L+.05,mx+Math.cos(ry)*sd,y+.36,mz-Math.sin(ry)*sd,RAILC,{ry,k:2});
   const n=Math.round(L/.8);for(let k=0;k<n;k++){const t=(k+.5)/n-.5;b.box(2.5,.12,.24,mx+Math.sin(ry)*t*L,y+.26,mz+Math.cos(ry)*t*L,SLP,{ry,k:5})}}
  add(b,cx,cz,{r:0,kind:'flat',flat:1})}};
 track(Wp(L1.RAIL));track(Wp(L1.SPUR));
 // 補給站：兩條側線、月台、站房、水塔、裝卸平台、停著的貨車
 track(Wp([[30,334],[30,446]]));track(Wp([[40,344],[40,436]]));
 {const[x]=W(8,392),b=new B();b.box(4,1.1,60,0,.55,0,CON[1],{k:6});add(b,x,392,{r:0,kind:'flat',flat:1});
  const[x2]=W(-4,392),b2=new B();b2.box(8,4.4,16,0,2.2,0,0xb9ad92,{k:6});for(const sd of[-1,1])b2.box(4.6,.22,17,sd*2.1,5.2,0,TILE[0],{rz:-sd*.55,k:3});for(let i=0;i<5;i++)b2.box(.1,1.2,1,4.02,2.2,-6+i*3,0x2e2a25,{k:0});add(b2,x2,392,{r:5,col:0xb9ad92});
  const[x3]=W(48,452),b3=new B();for(const[dx,dz]of[[-1.6,-1.6],[1.6,-1.6],[-1.6,1.6],[1.6,1.6]])b3.rod(dx,0,dz,dx*.7,7,dz*.7,.16,STEEL,{k:2});b3.cyl(2.4,2.4,3,0,8.4,0,0x6e5040,{seg:12,k:1}).cyl(2.5,2.5,.3,0,10,0,0x4a3a2a,{seg:12,k:2});add(b3,x3,452,{r:2.2,col:0x6e5040});
  const[x4]=W(52,370),b4=new B();b4.box(8,1.3,24,0,.65,0,CON[0],{k:6});for(let i=0;i<10;i++)b4.box(1.2,1,1.4,(rnd()-.5)*6,1.8,(rnd()-.5)*20,i%2?0x6e6a4e:0x7a6446,{ry:rnd()*.3,k:6});add(b4,x4,370,{r:0,kind:'flat',flat:1})}
 // 貨車：有篷貨車、油罐車、平板車（裝箱子）；停在側線上，可以當掩體
 const wagon=(x,z,ry,kind)=>{const b=new B(),L=9.6;b.box(2.6,.4,L,0,1.1,0,0x3a3833,{k:2});for(const zz of[-3.2,3.2])for(const sd of[-.72,.72])b.cyl(.46,.46,.14,sd,.5,zz,0x2a2a28,{ax:'x',seg:10,k:2});
  if(kind==0){b.box(2.7,2.4,L-.4,0,2.5,0,0x6e4a36,{k:5}).box(2.9,.2,L-.2,0,3.75,0,0x4a4740,{k:2}).box(.06,1.9,2,1.38,2.4,0,0x3a2a1e,{k:5})}
  else if(kind==1){b.cyl(1.25,1.25,L-1.4,0,2.55,0,0x3c3d3a,{ax:'z',seg:12,k:1}).cyl(.4,.4,.5,0,3.85,0,0x2c2c2a,{seg:8,k:2})}
  else{for(let i=0;i<5;i++)b.box(1.6+rnd()*.6,.8+rnd()*.6,1.4,(rnd()-.5)*.6,1.75,-3.6+i*1.8,i%2?0x6e6a4e:0x7a6446,{k:6});b.box(2.5,.05,L-1,0,2.6,0,0x5a6640,{k:6})}
  const sx=Math.sin(ry)*L/2,sz=Math.cos(ry)*L/2;return add(b,x,z,{ry,r:0,col:0x3a3833,seg:[x-sx,z-sz,x+sx,z+sz]})};
 {let k=0;for(const[X,z0,z1]of[[30,350,430],[40,356,424]])for(let z=z0;z<z1;z+=10.4){if(rnd()<.3)continue;const[x]=W(X,0);wagon(x,z,0,(k++)%3)}}
 // 海岸補給站（鐵路終點，運補灘頭守軍）：月台與倉庫
 {const[x0,z0,x1,z1]=L1.DEP;for(const[X,z,w,d]of[[86,-306,10,14],[122,-284,8,12],[88,-284,9,10]]){const[x]=W(X,0),b=new B();b.box(w,4,d,0,2,0,0x8a7e68,{k:5}).box(w+.6,.2,d+.6,0,4.3,0,SL[1],{k:3});add(b,x,z,{r:Math.max(w,d)*.45,col:0x8a7e68})}
  for(let i=0;i<5;i++){const[x]=W(88+rnd()*10,0),b=new B();for(let k=0;k<6;k++)b.box(.55,.35,1.1,(k%3)*.6,.18+(k>2)*.36,0,0x6e6a4e,{k:2});add(b,x,-320+rnd()*8,{r:1,hp:40,kind:'brick',col:0x6e6a4e})}}
 // 鐵路與幹道旁的電線桿
 const pole=(x,z,ry)=>{const b=new B();b.rod(0,0,0,0,6.4,0,.12,0x6d583a,{k:5}).rod(-.9,5.8,0,.9,5.8,0,.08,0x6d583a,{k:5});for(const i of[-.7,0,.7])b.cyl(.07,.07,.2,i,5.95,0,0xd8d2bd,{k:0,seg:6});return add(b,x,z,{ry,r:.3,hp:30,kind:'tree',col:0x6d583a})};
 {const R=Wp(L1.RAIL);for(let i=0;i<R.length-1;i+=12){const[ax,az]=R[i],[bx,bz]=R[i+1],ry=Math.atan2(bx-ax,bz-az);pole(ax+Math.cos(ry)*5,az-Math.sin(ry)*5,ry)}}
 {const R=Wp(L1.ROADS[0].q);for(let i=0;i<R.length-1;i+=10){const[ax,az]=R[i],[bx,bz]=R[i+1],ry=Math.atan2(bx-ax,bz-az);if(az<-470)continue;pole(ax-Math.cos(ry)*6,az+Math.sin(ry)*6,ry)}}
 // 零星的樹與灌木叢（田角、路邊），讓台地不那麼空
 for(let i=0;i<260;i++){const X=-490+rnd()*980,z=-540+rnd()*1280;if(!free(X,z)||inForest(X,z))continue;const r=L1.REG.boc;if(X>r[0]&&X<r[2]&&z>r[1]&&z<r[3])continue;if(Math.abs(X)<262&&z<L1.cliffF(X)+L1.CLH+8)continue;if(L1.floodK(X,z)>.2)continue;const[x]=W(X,z);tree1(x,z,rnd()<.15?'pop':'oak')}
 // 撞毀的車輛（路邊）
 for(const[X,z,ry]of[[4,-430,.4],[-210,-150,1.2],[120,60,-.3],[-120,700,.2],[250,330,.9],[200,610,-.5]]){const[x]=W(X,z),b=new B();b.box(2.2,1.2,5,0,.8,0,0x3a3833,{k:1}).box(2,1,2.2,0,1.8,-1,0x33312c,{k:1});for(const zz of[-1.6,1.6])for(const sd of[-1,1])b.cyl(.45,.45,.3,sd*1.1,.45,zz,0x222220,{ax:'x',seg:8,k:2});add(b,x,z,{ry:s*ry+.2,r:2,col:0x3a3833})}
 grassField(scene,rnd,props,(x,z)=>{const X=L1.s*x,i=Math.floor((X+500)/2),j=Math.floor((z+750)/2),T=L1.TEX;if(i<0||j<0||i>=T.W||j>=T.H)return false;const m=T.a[(j*T.W+i)*4+3];return m==0||m==1||m==11});
 return props}
export {resetL1};
