// 等級一戰區「布雷瓦勒戰區」的場景（主人 2026-12-18 定案：五大區，登陸艇搶灘一路打進內陸）。全部是程式積木，畫風同樹籬區。
// 灘頭用自己的地形（gfx.js 的 BCH）；河谷砲兵區、機場、指揮中樞是同一片樹籬地形上的不同視窗（bocage 的 ox、oz），
// 互相不重疊：樹籬區 (0,0)、河谷 (440,0)、機場 (0,440)、指揮中樞 (440,440)，每區半寬 250（約 500 公尺見方），樹籬區維持 180。
import * as T from 'three';
import {B,mat,height,BOC,BCH,flatZone,setTerrain,MZ} from '../renderer/gfx.js';
import {bocage,grassField,MINES} from './models.js';
const PI=Math.PI;
// 各區在樹籬地形上的視窗中心（全域座標）
export const WIN={l1c:[440,0],l1d:[0,440],l1e:[440,440]};
// 機場：東西向跑道與北側停機坪（全域座標），先整平
export const AF=(()=>{const[ox,oz]=WIN.l1d,run=[ox-210,oz-12,ox+170,oz+12],apr=[ox-130,oz+14,ox+110,oz+74];flatZone(...run);flatZone(...apr);
 return{run,apr,hg:[[ox-80,oz+52],[ox-40,oz+52]],fuel:[[ox+56,oz+58],[ox+80,oz+60]],tower:[ox+20,oz+34]}})();
// 指揮中樞：聖阿芒鎮，十字街口是廣場；指揮所在廣場東北，雷達站在鎮北的小丘
export const TN=(()=>{const[ox,oz]=WIN.l1e;return{c:[ox,oz+35],box:[ox-85,oz-35,ox+85,oz+115],cmd:[ox+16,oz+52],radar:[ox+40,oz+98]}})();
// 河谷砲兵陣地：河北岸四個砲坑（全域座標）
export const RV={pits:[[400,160],[424,156],[448,160],[472,156]],ford:[520,BOC.rz(520)]};

function adder(scene,props,ox=0,oz=0){return(b,x,z,o={})=>{const m=mat(),k=b.mesh(m);k.position.set(x-ox,height(x,z)+(o.y||0),z-oz);k.rotation.y=o.ry||0;scene.add(k);
 const p={mesh:k,m,r:o.r??1,hp:o.hp??1e9,kind:o.kind||'solid',col:o.col||0x8a7a60,x:x-ox,z:z-oz};k.userData.prop=p;props.push(p);k.updateMatrixWorld();if(o.flat)k.raycast=()=>{};return p}}
const ST=[0xb8ae98,0xa99f88,0xc2b8a0],SL=[0x5b5f66,0x50545b,0x666a70],STEEL=0x4b4a46,RUST=0x6e4a36,WOOD=0x6b5540,SAND=[0xbba87a,0xa99669,0xc7b68a];
// 石造房屋（鎮上是兩層樓），dmg 時屋頂塌一半
function house(add,rnd,x,z,ry,w,d,fl,dmg){const b=new B(),h=3.3*fl;b.box(w,h,d,0,h/2,0,ST[(rnd()*3)|0],{k:6}).box(w+.1,.3,d+.1,0,.15,0,ST[1],{k:6});
 for(let f=0;f<fl;f++)for(let i=0;i<Math.floor(d/2.6);i++)for(const sd of[-1,1])b.box(.1,1,.8,sd*(w/2+.02),1.9+f*3.3,-d/2+1.6+i*2.6,0x2e2a25,{k:0});
 b.box(1.1,2,.1,0,1,d/2+.02,0x4a3a2a,{k:5});
 for(const sd of[-1,1]){if(dmg&&sd>0)continue;b.box(w/2+.55,.22,d+.6,sd*w/4.2,h+1.15,0,SL[sd>0?0:1],{rz:-sd*.72,k:3})}
 b.box(.16,1.8,d,0,h+.9,0,ST[1],{k:6,tz:1}).box(.8,2.2,.8,w*.25,h+1.6,-d*.3,ST[2],{k:6});
 if(dmg)for(let i=0;i<12;i++)b.box(.4+rnd()*.5,.3+rnd()*.3,.4+rnd()*.4,w/2+(rnd()-.2)*2.4,.15,(rnd()-.5)*d,ST[i%3],{ry:rnd()*3,rz:rnd(),k:6});
 return add(b,x,z,{ry,r:Math.max(w,d)*.5,col:ST[0]})}
function wire(add,x,z,ry){const b=new B();for(const s of[-1.4,0,1.4])b.rod(s-.5,0,-.4,s+.5,1.2,.4,.04,0x5d5a52,{k:2}).rod(s+.5,0,-.4,s-.5,1.2,.4,.04,0x5d5a52,{k:2});for(const y of[.35,.7,1.05])b.rod(-2,y,0,2,y+.05,0,.012,0x8a8478,{k:2});add(b,x,z,{ry,r:.8,hp:12,kind:'brick',col:0x5d5a52})}
function sandbags(add,x,z,r,a0=.5,a1=PI*2-1){const b=new B(),h0=height(x,z);for(let k=0;k<3;k++)for(let i=0;i<30;i++){const a=a0+i/30*(a1-a0),px=Math.sin(a)*r,pz=Math.cos(a)*r;b.box(.6,.25,.38,px,height(x+px,z+pz)-h0+.13+k*.24,pz,SAND[(i+k)%3],{ry:a,k:0})}add(b,x,z,{r:0,col:SAND[0]})}

// ---------- 登陸艇（盟軍，程式積木）：平底鋼殼、船艏跳板、艉部駕駛艙，兩具柴油機的排氣管與進氣格柵在駕駛艙兩側 ----------
export function lcraft(scene,wreck){const g=new T.Group(),O=wreck?[0x3a3833,0x2f2d29,0x45423c]:[0x5d6148,0x4f5342,0x6c705a],DK=0x26282a,b=new B();
 b.box(5.4,1.5,15,0,.2,0,O[1],{k:6,tx:.92}).box(5.6,.25,15.2,0,1,0,O[0],{k:6});
 b.box(4.4,.15,11,0,.8,.6,O[2],{k:6});
 for(const sd of[-1,1])b.box(.3,2.4,12.4,sd*2.65,2.1,.4,O[0],{k:6}).box(.36,.12,12.6,sd*2.65,3.32,.4,O[2],{k:6});
 for(const sd of[-1,1])b.box(.05,.9,.9,sd*2.82,2.3,2,0xe8e2cc,{rz:sd*.785,k:0});
 b.box(5,2.6,2.6,0,2.4,-6.2,O[0],{k:6}).box(3.2,.5,.08,0,3.1,-4.88,0x1c1c1a,{k:0}).box(2.6,1.2,1.4,0,4.3,-6.5,O[2],{k:6});
 for(const sd of[-1,1])b.rod(sd*1.9,3.6,-7.2,sd*1.9,5.6,-7.2,.16,0x3b3833,{k:2}).cyl(.22,.18,.3,sd*1.9,5.7,-7.2,DK,{k:2}).box(.08,.9,1.6,sd*2.5,2.4,-6.6,DK,{k:0});
 const m=b.mesh(mat());g.add(m);
 const ramp=new T.Group();ramp.position.set(0,.9,7.4);g.add(ramp);const r=new B();r.box(4.6,.25,3.6,0,0,1.8,O[1],{k:6});for(let i=0;i<6;i++)r.box(4.4,.08,.12,0,.16,.4+i*.55,O[2],{k:6});for(const sd of[-1,1])r.box(.2,.6,3.6,sd*2.2,.3,1.8,O[0],{k:6});
 const rm=r.mesh(mat());ramp.add(rm);ramp.rotation.x=wreck?.9:-1.45;scene.add(g);g.updateMatrixWorld(true);return{g,ramp}}

// 入口標示：木桿上一塊黃黑斜紋的路牌（換區入口），旁邊一枚黃色煙幕罐
export function gateMark(scene,props,x,z){const b=new B();b.rod(0,0,0,0,3.4,0,.09,WOOD,{k:5});b.box(1.6,.7,.08,0,3,0,0xd8c24a,{k:3});for(let i=0;i<3;i++)b.box(.22,.72,.09,-.5+i*.5,3,0,0x26282a,{rz:.6,k:0});b.cyl(.14,.14,.4,.6,.2,.3,0xd8c24a,{k:2});
 return adder(scene,props)(b,x,z,{r:.3,col:0xd8c24a})}

// ---------- 1. 瓦勒灘頭 ----------
export function beach(scene,rnd){const props=[],add=adder(scene,props);MINES.length=0;
 const sh=BCH.shore,inDraw=x=>BCH.draws.some(d=>Math.abs(x-d)<12);
 // 反登陸障礙：低潮線附近三排。外排：比利時門；中排：木樁頂上綁反戰車地雷；內排：捷克刺蝟
 for(let x=-206;x<206;x+=15+rnd()*4){if(rnd()<.22)continue;const z=sh(x)+30+rnd()*4,b=new B();
  for(const sd of[-1,1])b.box(.18,3,.18,sd*1.5,1.5,0,STEEL,{k:2}).rod(sd*1.5,2.9,0,sd*1.5,0,-2.6,.08,STEEL,{k:2});b.box(3.2,.16,.16,0,2.9,0,STEEL,{k:2}).box(3.2,.16,.16,0,1.5,0,STEEL,{k:2}).rod(-1.5,.2,0,1.5,2.8,0,.06,STEEL,{k:2}).rod(1.5,.2,0,-1.5,2.8,0,.06,STEEL,{k:2});
  add(b,x,z,{ry:(rnd()-.5)*.2,r:1.6,hp:160,kind:'brick',col:STEEL})}
 for(let x=-208;x<208;x+=7+rnd()*5){if(rnd()<.25)continue;const z=sh(x)+20+rnd()*6,b=new B();b.rod(0,0,0,0,2.4,-1.4,.14,WOOD,{k:5});const mine=rnd()<.45;if(mine)b.cyl(.32,.32,.12,0,2.45,-1.42,0x4b4d50,{seg:10,rx:-.52,k:2});
  const p=add(b,x,z,{r:.3,hp:30,kind:'tree',col:WOOD});if(mine&&!inDraw(x))MINES.push([x,z])}
 for(let x=-210;x<210;x+=6+rnd()*4){if(rnd()<.3)continue;const z=sh(x)+38+rnd()*5,b=new B();for(const[rx,ry]of[[0,0],[0,1.57],[1.57,.78]])b.box(.2,.2,2.6,0,.95,0,STEEL,{rx:rx+.6,ry,k:2});add(b,x,z,{ry:rnd()*3,r:.9,hp:90,kind:'brick',col:STEEL})}
 // 上次搶灘失敗、擱淺燒毀的登陸艇
 for(const[x,dz,ry]of[[-62,6,.4],[150,10,-.3]]){const{g}=lcraft(scene,true);g.position.set(x,height(x,sh(x)+dz)-.3,sh(x)+dz);g.rotation.set(.05,ry,.08);g.updateMatrixWorld(true);const p={mesh:g,m:g.children[0].material,r:3,hp:1e9,kind:'solid',col:0x3a3833,x,z:sh(x)+dz};g.userData.prop=p;g.traverse(c=>{c.userData.prop=p});props.push(p)}
 // 崖腳的鐵絲網；谷口的反戰車牆（中間留 8 公尺缺口）
 for(let x=-206;x<206;x+=6){if(inDraw(x)&&rnd()<.7)continue;wire(add,x+rnd()*2,-60+rnd()*3,0)}
 for(const d of BCH.draws)for(const sd of[-1,1]){const b=new B();for(let i=0;i<5;i++)b.box(1.4,2.2,1.2,(i-2)*1.45,1.1,0,[0x9d9785,0x8c8776][i%2],{k:6});add(b,d+sd*8.6,-64,{r:3.4,hp:600,kind:'brick',col:0x9d9785})}
 // 崖頂的交通壕（沙包胸牆）與谷口路邊的警告牌
 for(let x=-196;x<196;x+=9){if(inDraw(x))continue;const z=-22+3*Math.sin(x*.05),b=new B(),h0=height(x,z);for(let i=0;i<6;i++)b.box(1.6,.32,.5,-3.6+i*1.5,height(x-3.6+i*1.5,z-1.2)-h0+.16,-1.2,SAND[i%3],{k:0});add(b,x,z,{r:0,col:SAND[0],flat:1})}
 for(const d of BCH.draws){const b=new B();b.rod(0,0,0,0,1.6,0,.05,WOOD,{k:5}).box(.7,.6,.04,0,1.5,0,0xd8c24a,{rz:.785,k:3}).box(.4,.35,.05,0,1.5,0,0x9a4f3d,{rz:.785,k:3});add(b,d+7,-48,{r:.2,hp:20,kind:'tree',col:WOOD})}
 // 台地：被砲擊過的海邊小村、幾排灌木樹籬與樹
 for(const[x,z,ry,w,d,dm]of[[-40,30,0,7,9,1],[-26,44,1.57,6,8,0],[-52,52,0,6,9,1],[30,40,1.57,7,9,0],[48,30,0,6,8,1],[36,58,0,6,8,0],[150,48,1.2,7,8,1],[-150,46,.3,6,9,1]])house(add,rnd,x,z,ry,w,d,1,dm);
 const HG=[0x4d5f34,0x56683a,0x44552f];
 for(let i=0;i<9;i++){const z=80+i*14+rnd()*6,x0=-200+rnd()*60;for(let x=x0;x<200;x+=10){if(rnd()<.25||inDraw(x)&&z<100)continue;const b=new B();for(let k=0;k<4;k++)b.add(new T.IcosahedronGeometry(1.1+rnd()*.4,0),HG[(k+i)%3],-3.6+k*2.4,1.3+rnd()*.5,0,{rx:rnd()*3,ry:rnd()*3,k:0});b.box(10,1,2,0,.4,0,0x6b6046,{k:6});add(b,x+5,z,{r:1.2,hp:420,kind:'brick',col:HG[0]})}}
 grassField(scene,rnd,props,(x,z)=>z>-54);return props}

// ---------- 2. 河谷砲兵區（樹籬地形視窗，河從中間流過，北岸是 AI 的砲兵陣地）----------
export function valley(scene,rnd,win){const[ox,oz]=WIN.l1c,props=bocage(scene,rnd,{...win,ox,oz,half:250,pits:RV.pits,clear:[[385,140,490,176],...(win.clear||[])]}),add=adder(scene,props,ox,oz);
 // 偽裝網（砲坑上方的支架與網）、彈藥堆、北岸的鐵絲網
 for(const[x,z]of RV.pits){const b=new B();for(const[dx,dz]of[[-3,-3],[3,-3],[-3,3],[3,3]])b.rod(dx,0,dz,dx,3.2,dz,.06,WOOD,{k:5});b.box(7.4,.08,7.4,0,3.25,0,0x5a6640,{k:0});for(let i=0;i<10;i++)b.box(1.2,.12,.9,(rnd()-.5)*6.6,3.32,(rnd()-.5)*6.6,[0x4d5f34,0x6b6046][i%2],{ry:rnd()*3,k:0});add(b,x,z,{r:0,kind:'flat',flat:1})}
 for(let i=0;i<4;i++){const x=398+i*26,z=172,b=new B();for(let k=0;k<8;k++)b.box(.5,.32,1.1,(k%4)*.55,.16+(k>>2)*.33,0,0x6e6a4e,{k:2});add(b,x,z,{r:1,hp:40,kind:'brick',col:0x6e6a4e})}
 for(let x=390;x<490;x+=6)wire(add,x,BOC.rz(x)+11,0);
 return props}

// ---------- 3. 勒弗雷後方機場（樹籬地形視窗，整平的跑道與停機坪）----------
export function airfield(scene,rnd,win){const[ox,oz]=WIN.l1d,{run,apr}=AF,inR=(x,z,r,m=0)=>x>r[0]-m&&x<r[2]+m&&z>r[1]-m&&z<r[3]+m;
 const props=bocage(scene,rnd,{...win,ox,oz,half:250,clear:[run,apr,...(win.clear||[])],grassOk:(x,z)=>!inR(x+ox,z+oz,run,3)&&!inR(x+ox,z+oz,apr,3)}),add=adder(scene,props,ox,oz);
 // 跑道：20 公尺一塊的混凝土板、白色中線、兩端的跑道頭標線；幾塊被炸過
 for(let x=run[0];x<run[2];x+=20){const b=new B(),bad=rnd()<.15;b.box(19.8,.2,24,0,.1,0,(x/20&1)?0x8e8a80:0x9a968a,{k:6});if(!bad)b.box(8,.04,.5,0,.22,0,0xe0dccd,{k:0});else for(let i=0;i<6;i++)b.box(1.2+rnd(),.3,1+rnd(),(rnd()-.5)*12,.22,(rnd()-.5)*14,0x6f6b62,{ry:rnd()*3,k:6});add(b,x+10,(run[1]+run[3])/2,{r:0,kind:'flat',flat:1})}
 for(const x of[run[0]+6,run[2]-6]){const b=new B();for(let i=0;i<8;i++)b.box(5,.04,1.4,0,.23,-9.8+i*2.8,0xe0dccd,{k:0});add(b,x,(run[1]+run[3])/2,{r:0,kind:'flat',flat:1})}
 // 停機坪混凝土與滑行道
 for(let x=apr[0];x<apr[2];x+=24)for(let z=apr[1];z<apr[3];z+=20){const b=new B();b.box(23.8,.16,19.8,0,.08,0,((x+z)/4&1)?0x8a867c:0x96928a,{k:6});add(b,x+12,z+10,{r:0,kind:'flat',flat:1})}
 // 塔台：兩層磚房，頂上玻璃觀測室與風向袋
 {const[x,z]=AF.tower,b=new B();b.box(8,6.4,6,0,3.2,0,0xb9ad92,{k:6}).box(5,2.4,4.4,0,7.6,0,0xa99f88,{k:6});for(const sd of[-1,1])b.box(4.6,1.2,.08,0,7.9,sd*2.24,0x3a4a52,{k:0});b.box(5.6,.3,5,0,8.9,0,0x5b5f66,{k:3});
  b.rod(5,0,2,5,7,2,.06,STEEL,{k:2}).cyl(.35,.12,1.6,5.8,6.8,2,0xd87a3a,{ax:'x',k:3});for(const x2 of[-2,0,2])b.box(1,1.1,.1,x2,1.6,3.02,0x2e2a25,{k:0}).box(1,1.1,.1,x2,4.6,3.02,0x2e2a25,{k:0});add(b,x,z,{r:5,col:0xb9ad92})}
 // 跑道南側的土堤掩體（U 字形），停機坪邊的油桶堆
 for(const x of[ox-160,ox-100,ox-40,ox+20,ox+80]){const z=oz-34,b=new B(),h0=height(x,z);for(const[dx,dz,w,d]of[[-8,0,2.5,14],[8,0,2.5,14],[0,-7,18,2.5]])b.box(w,2.2,d,dx,height(x+dx,z+dz)-h0+.8,dz,0x6b6046,{tx:.6,tz:.8,k:6});add(b,x,z,{r:0,col:0x6b6046})}
 for(const[x,z]of[[ox+40,oz+70],[ox-110,oz+66],[ox+96,oz+40]]){const b=new B();for(let i=0;i<9;i++)b.cyl(.3,.3,.9,(i%3)*.64,.45,((i/3)|0)*.64,[0x5f6646,0x7d4a3c][i%2],{seg:8,k:2});add(b,x,z,{r:1.2,hp:30,kind:'brick',col:0x5f6646})}
 for(const[x,z]of AF.fuel)sandbags(add,x,z,7.2);
 return props}

// ---------- 4. 聖阿芒鎮 指揮中樞（樹籬地形視窗，鎮上沒有樹籬，石造兩層樓沿十字街排列）----------
export function town(scene,rnd,win){const[ox,oz]=WIN.l1e,bx=TN.box,props=bocage(scene,rnd,{...win,ox,oz,half:250,clear:[bx,...(win.clear||[])]}),add=adder(scene,props,ox,oz),[cx,cz]=TN.c;
 // 街道石板與兩排房屋（主街南北向、橫街東西向），廣場留空
 for(let z=bx[1];z<bx[3];z+=10){const b=new B();b.box(8,.1,9.9,0,.05,0,0x6f6b62,{k:6});add(b,cx,z+5,{r:0,kind:'flat',flat:1})}
 for(let x=bx[0];x<bx[2];x+=10){if(Math.abs(x+5-cx)<5)continue;const b=new B();b.box(9.9,.1,8,0,.05,0,0x6f6b62,{k:6});add(b,x+5,cz,{r:0,kind:'flat',flat:1})}
 const sq=(x,z)=>Math.abs(x-cx)<22&&Math.abs(z-cz)<22;
 for(let z=bx[1]+8;z<bx[3]-6;z+=11)for(const sd of[-1,1]){const x=cx+sd*(9+rnd()*2);if(sq(x,z)||Math.abs(z-cz)<9||rnd()<.12)continue;house(add,rnd,x,z,0,7,9,2,rnd()<.35)}
 for(let x=bx[0]+8;x<bx[2]-6;x+=11)for(const sd of[-1,1]){const z=cz+sd*(9+rnd()*2);if(sq(x,z)||Math.abs(x-cx)<9||rnd()<.12)continue;house(add,rnd,x,z,1.57,7,9,2,rnd()<.35)}
 for(let i=0;i<14;i++){const x=bx[0]+12+rnd()*(bx[2]-bx[0]-24),z=bx[1]+12+rnd()*(bx[3]-bx[1]-24);if(Math.abs(x-cx)<16||Math.abs(z-cz)<16)continue;house(add,rnd,x,z,rnd()<.5?0:1.57,6,8,1+(rnd()<.5),rnd()<.4)}
 // 廣場：紀念碑、指揮所四周的沙包與鐵絲網
 {const b=new B();b.box(2.4,1,2.4,0,.5,0,ST[1],{k:6}).box(1.2,4,1.2,0,3,0,ST[0],{k:6});add(b,cx,cz,{r:1.6,col:ST[0]})}
 sandbags(add,...TN.cmd,10,-2.2,2.2);
 for(let i=0;i<8;i++){const a=i/8*PI*2;wire(add,TN.cmd[0]+Math.cos(a)*14,TN.cmd[1]+Math.sin(a)*14,-a)}
 sandbags(add,...TN.radar,7);
 return props}

// ---------- 合併測試圖（主人 2026-12-18「給我一個測試版同樣地圖，但全部合併、不分區的」）----------
// 五區照同一套場景函式各自生成，再搬到一張大圖上：本地 x＝樹籬全域 x−220；灘頭在最南（灘頭本地 z−470）。
// 樹籬區的四個視窗有重疊，重疊處依所屬區域只留一份。草只生成一份
const OWN=(gx,gz)=>gx>=185?(gz<220?'l1c':'l1e'):(gz<185?'b1':'l1d');
export function merged(scene,rnd){const out=[],mines=[];
 const take=(ps,k,dx,dz,native)=>{if(ps.grassMesh){scene.remove(ps.grassMesh);ps.grassMesh.geometry.dispose();ps.grassMesh.material.dispose()}
  for(const p of ps){const h0=native(p.x,p.z);if(k&&OWN(p.x+dx+MZ.ox,p.z+dz)!=k){scene.remove(p.mesh);continue}p.h0=h0;p.x+=dx;p.z+=dz;p.mesh.position.x+=dx;p.mesh.position.z+=dz;if(p.seg)p.seg=[p.seg[0]+dx,p.seg[1]+dz,p.seg[2]+dx,p.seg[3]+dz];out.push(p)}
  for(const m of MINES)mines.push([m[0]+dx,m[1]+dz])};
 setTerrain('beach');take(beach(scene,rnd),'',0,-MZ.bz,(x,z)=>height(x,z));
 setTerrain('bocage');
 take(bocage(scene,rnd,{}),'b1',-MZ.ox,0,(x,z)=>height(x,z));
 for(const[k,f]of[['l1c',valley],['l1d',airfield],['l1e',town]]){const[ox,oz]=WIN[k];take(f(scene,rnd,{}),k,ox-MZ.ox,oz,(x,z)=>height(x+ox,z+oz))}
 setTerrain('merge',MZ.ox,0);for(const p of out){p.mesh.position.y+=height(p.x,p.z)-p.h0;p.mesh.updateMatrixWorld(true)}
 MINES.length=0;MINES.push(...mines);
 const inR=(x,z,r,m)=>x>r[0]-m&&x<r[2]+m&&z>r[1]-m&&z<r[3]+m;
 grassField(scene,rnd,out,(x,z)=>z>-54-MZ.bz&&!inR(x+MZ.ox,z,AF.run,3)&&!inR(x+MZ.ox,z,AF.apr,3));return out}
