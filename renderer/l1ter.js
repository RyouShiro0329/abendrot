// 等級一「布雷瓦勒戰區」合併大地圖的地形（主人 2026-12-18 定案：五區各 500 × 500 公尺，整張無縫重新設計）。
// 座標：X 往東、z 往北，地圖範圍 X −500～500、z −750～750。L1.s＝±1 是這次出擊的東西鏡像（世界 x＝s·X），讓配置每次不同。
// 版面（未鏡像）：
//   z  250～750：西＝勒弗雷後方機場　　　東＝聖阿芒核心區（鎮、聖阿芒嶺，嶺後反斜面是整張圖最後方的砲兵陣地）
//   z −250～250：西＝樹籬區（聖瓦勒村、勒韋丘）　東＝灰柳河谷（河由北往南流，石橋、淺灘）
//   z −750～−250：中＝瓦勒灘頭（潮間帶 137 公尺、卵石堤、堤後平地、30 公尺的崖、三條谷口＋F-1 式小徑），兩側是直落海裡的岬角（海岸砲台位置）
// 尺寸依主人的考據文件「1944 諾曼第戰場地形與尺寸考據」換算（docs/DESIGN.md「等級一地形依據」）：碰得到的東西 1:1，灘頭剖面水平 ×0.5。
// 灰柳河從北邊流進來，貫穿核心區與河谷，在東岬角切出河口；鐵路（後方運補線）從北邊進來，經過機場與核心區之間的補給站，
// 沿河谷西側台地一路通到灘頭後方的海岸補給站。
const sm=(a,b,x)=>{const t=Math.min(1,Math.max(0,(x-a)/(b-a)));return t*t*(3-2*t)};
const hyp=Math.hypot;
export const L1={s:1,X0:-500,X1:500,Z0:-750,Z1:750,ready:false};
// 五區（未鏡像 X）：[X0,z0,X1,z1]
L1.REG={beach:[-250,-750,250,-250],boc:[-500,-250,0,250],val:[0,-250,500,250],air:[-500,250,0,750],core:[0,250,500,750]};
L1.RN={beach:'瓦勒灘頭',boc:'樹籬區',val:'灰柳河谷',air:'勒弗雷機場',core:'聖阿芒核心區'};
// ---- 海岸 ----
// 低潮線（登陸艇搶灘點）；兩側往北彎進岬角
export const shoreX=X=>-665+7*Math.sin(X*.021+.4)+75*sm(215,330,Math.abs(X));
// 灘頭剖面（u＝離低潮線的距離，真實奧馬哈 ×0.5）：潮間帶 137 公尺（落差 2.7、兩道潮溝寬 4 深 1）→ 卵石堤 14 公尺（高 2.4，機甲過不去）→ 堤後平地 → 崖
L1.TIDE=137;L1.SHW=14;L1.RUN=[45,100];

// 崖腳線與崖頂（崖高 30 公尺、坡面 90 公尺，平均約 18 度）
export const cliffF=X=>-440+5*Math.sin(X*.031+.7)+3*Math.sin(X*.083);
L1.cliffF=cliffF;L1.CLH=90;
// 灘頭砲廓的土丘（考據：奧馬哈 WN61 的 8.8 公分砲廓蓋在離高潮線約 40 碼的小土丘上，WN72、WN65 的砲廓蓋在谷口口部，射口沿灘頭橫掃、厚牆朝海）。
// 卵石堤正後方的平地上整出高 6.8 公尺的平台（比堤後平地高 2.8、比卵石堤頂高 1.5），砲廓整座坐在平的地面上，射口越過卵石堤看得到潮間帶
L1.padZ=X=>shoreX(X)+L1.TIDE+L1.SHW+10;L1.PADH=6.8;
const aimG=(X,DX)=>Math.atan2(DX-X,shoreX(DX)+115-L1.padZ(X));// H669 射口朝自己谷口前的卵石堤缺口與缺口前的灘頭
// [X, 朝向, 平台在砲廓座標的範圍 左右、後、前]：平台前緣就在射口前 3～5 公尺，再往外 7 公尺順坡降回平地，射線才不會被自己的平台擋住
L1.CASE=[['c677',-196,Math.PI/2+.3,9,-12,9],['c677',224,-(Math.PI/2+.3),9,-12,9],['h669',-102,aimG(-102,-140),8,-10,6],['h669',54,aimG(54,10),8,-10,6],['h669',112,aimG(112,150),8,-10,6]];
// 其他灘頭工事的座位：坡上的機槍陣地、觀測所、托布魯克、海岸砲台，以中心點的地面高度整平（挖進坡裡），避免一邊埋進土裡、一邊懸空
L1.SEAT=[[70,-346,8],[-210,-346,7],[-80,-344,7],[84,-350,7],[-310,-532,16],[-292,-552,8],[168,-332,7],[-140,-330,7],[220,-40,7],[364,440,7]];
// 灘頭機槍陣地候選位置（主人 2026-12-19「灘頭的機槍碉堡呢」）：卵石堤頂的托布魯克坑（離低潮線 146 公尺）與崖坡半腰的野戰機槍（崖腳往上 42～44 公尺），每次出擊在遊戲裡隨機挑一部分出場
// 原本三座谷口機槍坑在 R667 與反戰車牆後方。挪到堤頂，保留每路一座固定機槍坑。
// 另五個隨機坑避開砲廓整平區，崖坡機槍提高到能越過堤頂的位置。
const crestSeat=X=>[X,shoreX(X)+L1.TIDE+9]
L1.BMG={
 fixed:[-111,32,172].map(crestSeat),
 crest:[-166,-62,-22,82,200].map(crestSeat),
 bluff:[[-179,44],[-93,43],[-49,42],[64,44],[98,42],[184,43]].map(([X,d])=>[X,cliffF(X)+d]),
 // 谷口內的野戰機槍只守近處道路，與迫擊砲錯開。
 road:[[-130,-428],[21,-427],[160,-429]]
}
for(const seats of Object.values(L1.BMG))for(const[X,z]of seats)L1.SEAT.push([X,z,6])
// 谷口：X、谷底半寬 w0、兩側崖坡頂半寬 w1（中谷口照 D-3 最寬，西谷口照 D-1 窄而陡，東谷口照 E-1）
L1.DR=[{X:-140,w0:7,w1:24,n:'西谷口'},{X:10,w0:14,w1:32,n:'中谷口'},{X:150,w0:9,w1:27,n:'東谷口'}];
L1.DRAWS=L1.DR.map(d=>d.X);
// 灘頭砲廓的朝向（主人 2026-12-19 兩次反映砲廓「橫著」、「沒有對準路口，打不到玩家」）：
// 原本照奧馬哈把 8.8 公分砲廓與 R667 擺成沿灘頭橫掃（射口朝側面），從登陸艇衝上來時看到的都是砲廓的側面，R667 更是幾乎打不到登陸路線。
// 改成每座都把射口對準「自己負責的那條登陸路線」：從登陸艇到谷口路口（卵石堤缺口）的灘頭路段。射口瞄準路線上離砲廓約六成射程的那一點，
// 衝灘的人一路都在射界裡，看到的是砲廓正面；厚牆與翼牆仍在朝海的一側。
L1.LAND=[-150,-40,110];// 三艘登陸艇靠岸的 X（game.js 的 dz 照這個）
const lane=i=>{const d=L1.DR[i],lx=L1.LAND[i],P=[];for(let k=0;k<=60;k++){const t=k/60;P.push([d.X+(lx-d.X)*t,-524-131*t])}return P};// 路口 → 登陸艇
const aimL=(X,z,i,r)=>{let b=null,bd=1e9;for(const[px,pz]of lane(i)){const e=Math.abs(Math.hypot(px-X,pz-z)-r);if(e<bd-1e-6){bd=e;b=[px,pz]}}return Math.atan2(b[0]-X,b[1]-z)};
L1.aimL=aimL;L1.lane=lane;
for(const c of L1.CASE){let i=0;L1.DR.forEach((d,k)=>{if(Math.abs(d.X-c[1])<Math.abs(L1.DR[i].X-c[1]))i=k});c[2]=aimL(c[1],L1.padZ(c[1]),i,(c[0]=='c677'?180:85)*.6)}
// R667 小砲廓：蓋在谷口路旁 14 公尺、反戰車牆海側 8 公尺（牆不擋自己），射口朝路口與登陸路線，正對衝上來的人。[X, z, 朝向]
L1.R667=L1.DR.map((d,i)=>{const X=d.X-14,z=cliffF(d.X)-20;return[X,z,aimL(X,z,i,39)]});
for(const[X,z]of L1.R667)L1.SEAT.push([X,z,7]);
// 中谷口的 R35 砲塔：原本在路東 60 公尺，射程 55 公尺搆不到路；改到路東 20 公尺、牆的海側
L1.R35=[30,cliffF(10)-26];L1.SEAT.push([...L1.R35,6]);
L1.F1X=195;// F-1 式陡小徑（東谷口再往東 45 公尺，機甲可以慢慢爬）
const drawK=X=>{let k=0;for(const d of L1.DR)k=Math.max(k,sm(d.w0+3,d.w0-1,Math.abs(X-d.X)));return k};
L1.drawK=drawK;
const headK=X=>sm(228,298,Math.abs(X));
// 海岸台地比內陸高：崖頂 30 公尺，往內陸 290 公尺慢慢降回樹籬台地的高度
const RISE=18,riseK=z=>sm(-40,-330,z);
// ---- 灰柳河：河道中心線 X(z)；谷底高度；淺灘與橋 ----
export const xr=z=>318+42*Math.sin(z*.0052+.9)+16*Math.sin(z*.019)+160*sm(480,700,z);// 北段往東彎，讓出嶺後的砲兵陣地
const floorH=z=>2.3+.0058*Math.max(0,z+640);
// 河谷南段的氾濫沼澤（德軍放水淹出來的，水深約 0.7 公尺，機甲只能走堤道）與堤道
L1.FL={z0:-245,z1:-55,hw:88};L1.CWZ=-150;
const floodK=(X,z)=>sm(-252,-228,z)*sm(-48,-72,z)*sm(L1.FL.hw+6,L1.FL.hw-10,Math.abs(X-xr(z))+9*Math.sin(z*.05+1)+5*Math.sin(z*.13));
L1.floodK=floodK;
L1.FORDS=[330];
// 村莊（不長樹籬、不挖排水溝）：[X, z, 半徑]
L1.VIL=[[-222,-40,46],[10,-284,40],[-150,-282,26],[176,-276,22],[xr(-20)-62,-26,30]];
L1.BR=[{z:-300,n:'河口橋',hl:15},{z:L1.CWZ,n:'堤道橋',hl:8,cw:1},{z:-20,n:'灰柳石橋',hl:14},{z:455,n:'聖阿芒橋',hl:13}];
L1.BROKE=150;// 被炸斷的舊橋（只剩橋墩）
const fordK=z=>{let k=0;for(const f of L1.FORDS)k=Math.max(k,sm(16,7,Math.abs(z-f)));return k};
const onBr=(X,z)=>{for(const b of L1.BR)if(Math.abs(z-b.z)<3.4&&Math.abs(X-xr(b.z))<b.hl)return b;return null};
const brH=b=>floorH(b.z)+(b.cw?2:.35);
// 聖阿芒嶺（核心區，鎮北）：稜線 z(X)，中間偏西一個山口給公路過
export const ridgeZ=X=>575+12*Math.sin(X*.02);
// ---- 台地（未加河谷與海岸）----
function plateau(X,z){let h=16+1.6*Math.sin(X*.011+.3)*Math.cos(z*.009)+.6*Math.sin(X*.043+z*.031)+.25*Math.sin(X*.13)*Math.cos(z*.11);
 h+=7*sm(1,.2,hyp((X+330)*.8,z-40)/95);// 勒韋丘（樹籬區西北的小丘，果園）
 const e=sm(-10,40,X);
 h+=13*sm(75,6,Math.abs(z-ridgeZ(X)))*e*(1-.75*sm(36,10,Math.abs(X-205)));// 聖阿芒嶺
 h+=6*sm(560,650,z)*e;// 嶺後反斜面（砲兵陣地）比鎮高
 h+=5*sm(-260,-200,z)*sm(260,200,z)*sm(30,80,X-xr(z))*sm(470,420,X)*.9;// 河谷東岸高地
 h+=RISE*riseK(z);// 海岸台地
 return h}
// 灘頭剖面高度（u＝離低潮線的距離）
function beachBase(X,u){if(u<L1.TIDE){let h=.15+2.7*u/L1.TIDE;for(const r of L1.RUN)h-=sm(2.6,1,Math.abs(u-r));return h}
 const v=u-L1.TIDE,top=2.85+2.4;
 if(v<9)return 2.85+2.4*sm(0,9,v);if(v<L1.SHW)return top-1.25*sm(9,L1.SHW,v);
 return 4+.35*Math.sin(X*.09+u*.05)*sm(L1.SHW,L1.SHW+12,v)}// 堤後平地（沙丘起伏）
// 原始地形（台地＋河谷＋海岸），不含整平與溝渠
function raw(X,z){let h=plateau(X,z);
 const d=Math.abs(X-xr(z)),F=floorH(z);
 if(z>-760){const fz=sm(-270,-240,z)*sm(10,-30,z),k2=sm(-240,-290,z),v=(sm(118,34,d)*(1-fz)+sm(150,72,d)*fz)*(1-k2)+sm(78,30,d)*k2;// 南段兩岸是低平田；海岸段河谷較窄（切穿岬角的河口峽谷）
  h=h*(1-v)+F*v;
  const fk=floodK(X,z);if(fk>0)h=h*(1-fk)+(F+.05)*fk;
  // 外彎處的東岸峭壁（河谷北段）
  if(z>-60&&z<70){const c=sm(12,18,X-xr(z))*sm(30,22,X-xr(z))*sm(-60,-30,z)*sm(70,30,z);h+=7*c}
  const ch=sm(8.5,4.5,d)*(1-.75*fordK(z));h-=2.7*ch}
 // 海岸
 const u=z-shoreX(X);
 if(z<-200){const hk=headK(X),sea=Math.max(-1.6,-.15+u*.05);let cove=h,head=h;
  if(hk<1){if(u<0)cove=sea;else{const c=sm(cliffF(X),cliffF(X)+L1.CLH,z);cove=beachBase(X,u)*(1-c)+h*c;
    for(const g of L1.DR){const fl=4.2+(h-4.2)*sm(-455,-250,z);cove=Math.min(cove,fl+(h-fl)*sm(g.w0,g.w1,Math.abs(X-g.X)))}}}
  if(hk>0){const fh=sm(1,13,u);head=u<0?sea:Math.max(0,Math.min(1.3,u*.1))*(1-fh)+h*fh}
  h=cove*(1-hk)+head*hk}
 return h}
// ---- 整平與溝渠（2 公尺網格）：W 權重、T 目標高、D 加減（塹壕、反戰車壕、低窪小路）----
const GS=2,NX=(L1.X1-L1.X0)/GS+1,NZ=(L1.Z1-L1.Z0)/GS+1;let GW=null,GT=null,GD=null;
function gsamp(A,X,z){const fx=(X-L1.X0)/GS,fz=(z-L1.Z0)/GS;if(fx<0||fz<0||fx>=NX-1||fz>=NZ-1)return 0;const i=fx|0,j=fz|0,tx=fx-i,tz=fz-j,o=j*NX+i;
 return(A[o]*(1-tx)+A[o+1]*tx)*(1-tz)+(A[o+NX]*(1-tx)+A[o+NX+1]*tx)*tz}
export function hL(X,z){let h=raw(X,z);if(GW){const w=gsamp(GW,X,z);if(w>0)h=h*(1-w)+gsamp(GT,X,z);h+=gsamp(GD,X,z)}
 const b=onBr(X,z);if(b)h=Math.max(h,brH(b));return h}
// 線段工具
function segD(px,pz,ax,az,bx,bz){const dx=bx-ax,dz=bz-az,L2=dx*dx+dz*dz||1;let t=((px-ax)*dx+(pz-az)*dz)/L2;t=Math.max(0,Math.min(1,t));return[hyp(px-ax-dx*t,pz-az-dz*t),t]}
export function resample(pl,st=4){const o=[];for(let i=0;i<pl.length-1;i++){const[ax,az]=pl[i],[bx,bz]=pl[i+1],L=hyp(bx-ax,bz-az),n=Math.max(1,Math.round(L/st));for(let k=0;k<n;k++){const t=k/n;o.push([ax+(bx-ax)*t,az+(bz-az)*t])}}o.push(pl[pl.length-1].slice());
 // 圓滑轉角（Chaikin 兩次）
 let a=o;for(let r=0;r<2;r++){const b=[a[0]];for(let i=0;i<a.length-1;i++){const[p,q]=[a[i],a[i+1]];b.push([p[0]*.75+q[0]*.25,p[1]*.75+q[1]*.25],[p[0]*.25+q[0]*.75,p[1]*.25+q[1]*.75])}b.push(a[a.length-1]);a=b}return a}
// 把一條折線畫進網格：cb(d, t索引, 該點) 回傳 [w, target] 或 dh
function rasterLine(pl,R,fn){for(let i=0;i<pl.length-1;i++){const[ax,az]=pl[i],[bx,bz]=pl[i+1];const x0=Math.min(ax,bx)-R,x1=Math.max(ax,bx)+R,z0=Math.min(az,bz)-R,z1=Math.max(az,bz)+R;
 for(let j=Math.max(0,Math.floor((z0-L1.Z0)/GS));j<=Math.min(NZ-1,Math.ceil((z1-L1.Z0)/GS));j++)for(let k=Math.max(0,Math.floor((x0-L1.X0)/GS));k<=Math.min(NX-1,Math.ceil((x1-L1.X0)/GS));k++){
  const X=L1.X0+k*GS,z=L1.Z0+j*GS,[d,t]=segD(X,z,ax,az,bx,bz);if(d<R)fn(j*NX+k,d,i+t)}}}
let WA=null,TA=null;function putW(o,w,t){if(w>WA[o]){WA[o]=w;TA[o]=t*w}}
// 依朝向 a 轉過的長方形平台：側向 ±hw、前後 zb～zf（前方＝(sin a, cos a)）
function flatR(cx,cz,a,hw,zb,zf,fe,t){const S=Math.sin(a),C=Math.cos(a),R=Math.max(hw,-zb,zf)*1.5+fe;for(let j=0;j<NZ;j++){const z=L1.Z0+j*GS;if(Math.abs(z-cz)>R)continue;for(let k=0;k<NX;k++){const X=L1.X0+k*GS;if(Math.abs(X-cx)>R)continue;const f=(X-cx)*S+(z-cz)*C,l=(X-cx)*C-(z-cz)*S,dx=Math.max(Math.abs(l)-hw,0),dz=Math.max(zb-f,0,f-zf);putW(j*NX+k,sm(fe,0,hyp(dx,dz)),t)}}}
function flat(X0,z0,X1,z1,fe,t){for(let j=0;j<NZ;j++){const z=L1.Z0+j*GS;if(z<z0-fe||z>z1+fe)continue;for(let k=0;k<NX;k++){const X=L1.X0+k*GS;if(X<X0-fe||X>X1+fe)continue;const dx=Math.max(X0-X,0,X-X1),dz=Math.max(z0-z,0,z-z1);putW(j*NX+k,sm(fe,0,hyp(dx,dz)),t)}}}
// ---- 地物（未鏡像座標，初始化時生成）----
const BRX=b=>xr(b.z);
function feats(){const F={};
 const bx=i=>xr(L1.BR[i].z),cw=xr(L1.CWZ);
 F.roads=[
  {n:'中谷口公路',w:3.2,pv:1,p:[[10,-524],[10,-470],[9,-400],[6,-330],[4,-290],[-4,-250],[22,-160],[58,-30],[106,110],[150,250],[182,360],[196,430],[200,470],[204,540],[205,600],[222,660],[236,760]]},
  {n:'西谷口路',w:2.6,p:[[-140,-524],[-140,-470],[-141,-400],[-146,-320],[-160,-280],[-196,-240],[-212,-130],[-222,-40],[-236,60],[-248,180],[-252,300],[-246,400],[-236,450]]},
  {n:'東谷口路',w:2.6,p:[[150,-524],[150,-470],[151,-400],[154,-330],[162,-290],[176,-264]]},
  {n:'濱海公路',w:2.3,pv:1,p:[[-262,-252],[-196,-240],[-150,-262],[-60,-260],[-4,-250],[60,-262],[120,-266],[176,-264],[230,-276],[bx(0)-40,-300],[bx(0)+40,-300],[430,-318],[480,-340]]},
  {n:'F-1 小徑',w:1.2,p:[[L1.F1X,-470],[L1.F1X,-440],[L1.F1X+2,-400],[L1.F1X-2,-360],[L1.F1X+4,-330],[L1.F1X,-300],[L1.F1X-6,-268]]},
  {n:'河谷路',w:2.6,p:[[230,-276],[204,-210],[208,-150],[222,-90],[282,-32],[bx(2)-60,-30],[bx(2)+40,-18],[420,40],[438,180],[424,300],[bx(3)+70,430],[bx(3)+30,456],[bx(3)-40,456],[250,462],[200,470]]},
  {n:'村道',w:2.4,sk:1,p:[[-222,-40],[-150,-34],[-70,-44],[0,-40],[58,-30]]},
  {n:'機場聯絡道',w:2.8,p:[[-236,450],[-200,430],[-150,410],[-40,420],[0,440],[100,474],[200,470]]},
  {n:'低窪小路（南）',w:1.5,sk:1,p:[[-470,-200],[-360,-150],[-280,-90],[-222,-40]]},
  {n:'低窪小路（丘）',w:1.5,sk:1,p:[[-222,-40],[-290,20],[-350,90],[-440,170]]},
  {n:'低窪小路（東）',w:1.5,sk:1,p:[[-90,-240],[-80,-140],[-110,-60],[-150,-34]]},
  {n:'嶺後道',w:2.4,p:[[205,600],[230,640],[110,690],[60,700]]},
  {n:'嶺後道東',w:2.4,p:[[230,640],[330,676]]},
  {n:'灰柳堤道',w:2,cw:1,p:[[208,-150],[cw-60,L1.CWZ],[cw+60,L1.CWZ],[cw+112,L1.CWZ],[440,-140]]},
  {n:'北淺灘便道',w:2,p:[[250,330],[xr(330)-40,330],[xr(330)+40,330],[440,320]]},
  {n:'西岬道',w:2.2,p:[[-160,-280],[-230,-330],[-290,-400],[-340,-470],[-380,-508],[-440,-512]]},
  {n:'鎮內東西街',w:3,pv:1,p:[[120,462],[200,470],[bx(3)-40,456]]}];
 F.rail=[[-15,760],[-15,650],[-8,560],[10,470],[18,400],[22,330],[40,250],[86,130],[124,10],[140,-110],[136,-200],[118,-262],[104,-300]];
 F.spur=[[-6,590],[-30,600],[-60,606],[-86,606]];// 機場油庫支線
 F.yard=[2,330,48,450];// 鐵路補給站（終點站側線）
 F.ditch=[ // 反戰車壕：中谷口崖頂一條 180 公尺（真實 549 公尺 ÷3，公路留缺口）、東谷口谷口一道、鎮南兩段
  [[-80,-316],[-40,-322],[-10,-322]],[[20,-322],[60,-320],[100,-314]],[[136,-450],[150,-452],[164,-450]],
  [[86,352],[140,344],[168,342]],[[196,344],[250,352],[282,356]]];
 const wob=(a,b,z,amp=3)=>{const o=[];for(let X=a;X<=b;X+=6)o.push([X,z+amp*Math.sin(X*.07)+1.4*Math.sin(X*.23)]);return o};
 const top=(a,b,dz)=>{const o=[];for(let X=a;X<=b;X+=6)o.push([X,cliffF(X)+L1.CLH+dz+1.5*Math.sin(X*.11)]);return o};
 // 塹壕：f＝胸牆朝向（未鏡像向量，null＝兩側），w＝前方鐵絲網距離
 const S=[0,-1],N=[0,1],E=[1,0],Wd=[-1,0];
 F.trench=[
  // 崖頂第一線（崖緣，俯瞰海灘；谷口與 F-1 小徑斷開）
  {p:top(-236,-170,6),f:S},{p:top(-112,-28,6),f:S},{p:top(46,118,6),f:S},{p:top(202,238,6),f:S},
  // 第二線（崖頂後 50 公尺）
  {p:wob(-236,-168,-300,2),f:S,w:12},{p:wob(-118,-36,-292,2),f:S,w:12},{p:wob(130,236,-300,2),f:S,w:12},
  // 河谷：西岸台地（朝東）與東岸高地（朝西，俯瞰石橋與堤道）
  {p:[[208,-60],[214,-30],[226,0],[240,40]],f:E},{p:[[426,-210],[432,-150],[436,-90],[440,-30]],f:Wd},
  // 聖阿芒嶺稜線的觀測塹壕（朝南）
  {p:wob(40,186,0,2).map(([X])=>[X,ridgeZ(X)-6]),f:S},{p:wob(226,318,0,2).map(([X])=>[X,ridgeZ(X)-6]),f:S},
  // 嶺後砲兵陣地外圍（三面）
  {p:[[90,640],[90,730]],f:null},{p:[[90,730],[356,734]],f:null},{p:[[356,734],[356,640]],f:null},
  // 瓦勒岬砲台：陸側（朝北、朝東）；觀測岬：朝西
  {p:[[-470,-500],[-410,-494],[-350,-498],[-292,-505]],f:N},{p:[[-284,-560],[-282,-530],[-286,-508]],f:E},{p:[[392,-572],[396,-540],[402,-506]],f:Wd}];
 F.wire=F.trench.filter(t=>t.w).map(t=>t.p.map(([X,z])=>[X+t.f[0]*t.w,z+t.f[1]*t.w]));
 F.wire.push([[120,340],[260,348]],[[-470,-488],[-292,-493]],[[-272,-560],[-274,-506]],[[382,-572],[390,-506]]);
 // 樹籬區的田（主人考據文件：北半照 St-Lô 實測每 71 公尺一道樹籬；靠海那半是 150 公尺的大田；每塊田只有一個開口）
 const BX=[[-429,-358,-287,-216,-145,-74],[-350,-200,-50]],BZ=[[0,71,142,213],[-250,-100]],ZR=[[0,250],[-250,0]];
 const hxw=(X0,z)=>X0-4*Math.sin(z*.045),hzw=(Z0,X)=>Z0-4*Math.sin(X*.05);
 F.hedges=[];F.hlines=[];const gap=new Set(),isH=(t,v)=>t=='x'?BX.some(a=>a.includes(v)):BZ.some(a=>a.includes(v));
 // 每塊田抽一邊開口（10 公尺）；只抽有樹籬的邊
 for(let q=0;q<2;q++){const xs=[-500,...BX[q],0],zs=[...new Set([ZR[q][0],...BZ[q],ZR[q][1]])].sort((a,b)=>a-b);
  for(let i=0;i<xs.length-1;i++)for(let j=0;j<zs.length-1;j++){const xm=(xs[i]+xs[i+1])/2,zm=(zs[j]+zs[j+1])/2,sides=[['x',xs[i],zm],['x',xs[i+1],zm],['z',zs[j],xm],['z',zs[j+1],xm]].filter(([t,v])=>isH(t,v));
   if(!sides.length)continue;const[t,v,m]=sides[Math.floor(H32(i+q*13,j+7)*sides.length)];gap.add(t+v+':'+Math.floor(((t=='x'?m+750:m+500))/10))}}
 for(let q=0;q<2;q++){for(const X0 of BX[q]){const L=[];for(let z=ZR[q][0];z<ZR[q][1];z+=10){const sg=[hxw(X0,z),z,hxw(X0,z+10),z+10];L.push(sg);if(!gap.has('x'+X0+':'+Math.floor((z+5+750)/10)))F.hedges.push(sg)}F.hlines.push(L)}
  for(const Z0 of BZ[q]){const L=[];for(let X=-500;X<0;X+=10){const sg=[X,hzw(Z0,X),X+10,hzw(Z0,X+10)];L.push(sg);if(!gap.has('z'+Z0+':'+Math.floor((X+5+500)/10)))F.hedges.push(sg)}F.hlines.push(L)}}
 // 道路穿過樹籬的地方開口（主人 2026-12-18：路被樹籬擋住看起來奇怪）：樹籬段離路中線小於半路寬＋3 公尺就拿掉
 const dSeg=(px,pz,ax,az,bx,bz)=>{const ex=bx-ax,ez=bz-az,t=Math.max(0,Math.min(1,((px-ax)*ex+(pz-az)*ez)/(ex*ex+ez*ez||1)));return Math.hypot(px-ax-ex*t,pz-az-ez*t)};
 const onRoad=(X,z)=>F.roads.some(r=>{for(let i=0;i<r.p.length-1;i++)if(dSeg(X,z,...r.p[i],...r.p[i+1])<r.w/2+3)return true;return false});
 F.hedges=F.hedges.filter(([ax,az,bx,bz])=>![0,.25,.5,.75,1].some(t=>onRoad(ax+(bx-ax)*t,az+(bz-az)*t)));
 return F}
// 鐵路縱斷面：沿線取原始地形、前後 60 公尺平均（坡度平緩，經過低處填路堤、高處挖路塹）
function prof(pl,win=15){const h=pl.map(([X,z])=>hL(X,z)),o=[];for(let i=0;i<pl.length;i++){let s=0,n=0;for(let k=-win;k<=win;k++){const j=i+k;if(j<0||j>=pl.length)continue;s+=h[j];n++}o.push(s/n)}return o}
export function initL1(){if(L1.ready)return L1;GW=null;const F=L1.F=feats();
 const W=new Float32Array(NX*NZ),T=new Float32Array(NX*NZ),D=new Float32Array(NX*NZ);
 // 整平：機場、補給站、海岸補給站、鎮、嶺後砲兵陣地的砲坑區
 WA=W;TA=T;GT=T;GD=D;
 // 機場（考據：跑道寬 36 公尺，截真實約 777 公尺的一段做 450 公尺；兩側整平帶各 80 公尺）
 const air=raw(-260,520);flat(-482,370,-22,640,16,air);
 L1.AIR={run:[-475,452,-25,488],clr:[-482,372,-22,568],apr:[-330,568,-150,590],hg:[[-300,606],[-240,606],[-180,606]],fuel:[-80,592,-36,630],tower:[-118,598],h:air,
  bigS:[[-430,610],[-385,612]],smS:[[-440,346],[-385,344],[-330,346],[-140,346]],tpit:[[-270,352],[-215,352]],flt:[[-492,430],[-16,420]]};
 const yd=F.yard;flat(yd[0]-4,yd[1],yd[2],yd[3],14,raw(25,390));
 L1.DEP=[78,-322,124,-272];flat(...L1.DEP,12,raw(100,-296));
 flat(120,396,276,526,18,raw(196,462));L1.TOWN=[120,396,276,526];
 flat(100,640,350,728,10,raw(220,690));L1.ART=[100,640,350,728];
 flat(442,210,492,314,10,raw(468,262));L1.ART_E=[442,210,492,314];
 flat(-192,656,-66,734,10,raw(-128,690));L1.ART_W=[-192,656,-66,734];
 for(const[,X,a,hw,zb,zf]of L1.CASE)flatR(X,L1.padZ(X),a,hw,zb,zf,7,L1.PADH);
 for(const[X,z,r]of L1.SEAT)flat(X-r-1,z-r-1,X+r+1,z+r+1,6,raw(X,z));
 GW=W;GT=T;
 // 鐵路（含機場支線）：路基寬 5 公尺，兩側 7 公尺漸變
 L1.RAIL=resample(F.rail,4);const rp=prof(L1.RAIL,15);L1.RAILH=rp;
 rasterLine(L1.RAIL,12,(o,d,ti)=>{const i=Math.min(rp.length-2,ti|0),f=ti-i;putW(o,sm(12,2.6,d),rp[i]*(1-f)+rp[i+1]*f)});
 L1.SPUR=resample(F.spur,4);const sp=prof(L1.SPUR,6);rasterLine(L1.SPUR,10,(o,d,ti)=>{const i=Math.min(sp.length-2,ti|0);putW(o,sm(10,2.4,d),sp[i])});
 // 灰柳堤道：高出氾濫沼澤 2 公尺、路面寬 4 公尺，兩側 4 公尺土坡（考據：La Fière 堤道縮短成 200 公尺）
 {const cx=xr(L1.CWZ),cH=floorH(L1.CWZ)+2;rasterLine([[cx-118,L1.CWZ],[cx+118,L1.CWZ]],6.5,(o,d)=>{const X=L1.X0+(o%NX)*GS,w=sm(6.5,2.2,d)*sm(118,96,Math.abs(X-cx));if(w>0)putW(o,w,Math.max(cH,raw(X,L1.CWZ)))});L1.CW=[cx-110,cx+110,cH]}
 // 道路：一般道路微微整平；低窪小路比兩側田低 1.5 公尺（路面寬 3 公尺）
 L1.ROADS=F.roads.map(r=>({...r,q:resample(r.p,5)}));
 GD=D;for(const r of L1.ROADS){if(r.sk)rasterLine(r.q,r.w+3,(o,d)=>{D[o]=Math.min(D[o],-1.5*sm(r.w+3,r.w*.8,d))})}
 // 塹壕（深 1.3、寬約 2 公尺）與反戰車壕（深 2.6、寬 6 公尺）
 L1.TR=F.trench.map(t=>resample(t.p,3));L1.TRF=F.trench.map(t=>t.f);for(const t of L1.TR)rasterLine(t,2.4,(o,d)=>{D[o]=Math.min(D[o],-1.3*sm(2.4,.8,d))});
 L1.DITCH=F.ditch.map(t=>resample(t,3));for(const t of L1.DITCH)rasterLine(t,5,(o,d)=>{D[o]=Math.min(D[o],-2.6*sm(5,2,d))});
 // 工事座位與砲廓土丘上不挖壕（塹壕、反戰車壕繞過工事本身）
 {const Q=[...L1.SEAT.map(([X,z,r])=>[X,z,r+2]),...L1.CASE.map(c=>[c[1],L1.padZ(c[1]),17])];for(let j=0;j<NZ;j++){const z=L1.Z0+j*GS;for(let k=0;k<NX;k++){const X=L1.X0+k*GS;for(const[qx,qz,r]of Q)if(Math.abs(X-qx)<r&&Math.abs(z-qz)<r){D[j*NX+k]=0;break}}}}
 // 機場的 T 形停機坑（深 2.7 公尺）
 for(const[X,z]of L1.AIR.tpit){rasterLine([[X-12,z],[X+12,z]],5,(o,d)=>{D[o]=Math.min(D[o],-2.7*sm(5,3,d))});rasterLine([[X,z],[X,z+16]],4,(o,d)=>{D[o]=Math.min(D[o],-2.7*sm(4,2.2,d))})}
 // 樹籬旁的排水溝（寬約 1、深 0.6 公尺；道路、村莊、森林處不挖）
 const nearRoad=(X,z)=>L1.ROADS.some(r=>r.q.some(([a,b])=>Math.abs(a-X)<r.w+8&&Math.abs(b-z)<r.w+8));
 for(const L of F.hlines)for(const[ax,az,bx,bz]of L){const mx=(ax+bx)/2,mz=(az+bz)/2;if(inForest(mx,mz)||L1.VIL.some(([x,z,r])=>hyp(mx-x,mz-z)<r)||nearRoad(mx,mz))continue;
  const l=hyp(bx-ax,bz-az)||1,nx=(bz-az)/l*2.3,nz=-(bx-ax)/l*2.3;rasterLine([[ax+nx,az+nz],[bx+nx,bz+nz]],1.6,(o,d)=>{D[o]=Math.min(D[o],-.6*sm(1.6,.5,d))})}
 L1.WIRE=F.wire.map(t=>resample(t,4));
 L1.ready=true;return L1}
export const resetL1=()=>{L1.ready=false;GW=GT=GD=null};
// ---- 給遊戲用的分派函式（世界座標）----
export const heightW=(x,z)=>hL(L1.s*x,z);
export function deepW(x,z){const X=L1.s*x;if(z-shoreX(X)<-18)return true;const d=Math.abs(X-xr(z));return z>shoreX(X)-6&&d<5.6&&fordK(z)<.5&&!onBr(X,z)}
// 減速權重：遊戲裡座機速度 ×(1−0.42w)。泥沼、潮溝 0.5～0.7；氾濫沼澤 1.55（約 ×0.35）；F-1 小徑的崖坡 1.43（×0.4）
const onCW=(X,z)=>{const c=L1.CW;return c&&Math.abs(z-L1.CWZ)<2.6&&X>c[0]-10&&X<c[1]+10};
export function slowW(X,z){const u=z-shoreX(X);if(u<1.5)return[sm(1.5,-3,u),'涉水'];
 if(z<-200&&headK(X)<.5){if(u<L1.TIDE){let k=0;for(const r of L1.RUN)k=Math.max(k,sm(2.6,1,Math.abs(u-r)));if(k>0)return[.55*k,'潮溝：移動變慢']}
  const zf=cliffF(X);if(Math.abs(X-L1.F1X)<4&&z>zf+2&&z<zf+L1.CLH)return[1.43,'F-1 小徑：慢慢爬'];
  if(z>zf-26&&z<zf+3&&drawK(X)<.5)return[.7*sm(zf-26,zf-18,z),'崖腳沼澤：移動變慢']}
 const fk=floodK(X,z);if(fk>.05&&!onCW(X,z)&&!onBr(X,z))return[1.55*fk,'氾濫沼澤：移動很慢，走堤道'];
 const d=Math.abs(X-xr(z));if(z<-250&&d<44&&!onBr(X,z))return[Math.max(.75*sm(44,30,d),sm(9,5,d)),'河口鹽沼：移動變慢'];const w=sm(9,5,d)*(onBr(X,z)?0:1);return[w,'涉水：移動變慢']}
export function swampW(x,z){return slowW(L1.s*x,z)[0]}
export const slowName=(x,z)=>slowW(L1.s*x,z)[1];
// 機甲爬不上去的地方（只擋往上走）：卵石堤（谷口前的缺口除外）、崖坡（谷口谷底與 F-1 小徑除外）、岬角海崖
export function rimW(x,z){const X=L1.s*x,u=z-shoreX(X),hk=headK(X);
 if(hk<.5){if(z>-200)return false;const v=u-L1.TIDE;if(v>-1&&v<L1.SHW&&drawK(X)<.5)return true;
  const zf=cliffF(X);return z>zf+6&&z<zf+L1.CLH-2&&drawK(X)<.5&&Math.abs(X-L1.F1X)>4}
 if(Math.abs(X-xr(z))<60)return false;return u>-1&&u<15;}
// 哪一區（未鏡像 X）
export function regionOf(x,z){const X=L1.s*x;if(z<-250)return'beach';if(z<250)return X<0?'boc':'val';return X<0?'air':'core'}
// ---- 地面著色：每 2 公尺一格的顏色＋材質代碼（a）：0 草、1 田、2 沙、3 海、4 河、5 路、6 鐵道、7 混凝土、8 壕溝、9 石板、10 卵石、11 森林地 ----
const H32=(a,b)=>{const s=Math.sin(a*12.9898+b*78.233)*43758.5453;return s-Math.floor(s)};
export function cellHash(X,z){const cx=Math.floor((X+4*Math.sin(z*.045))/40),cz=Math.floor((z+4*Math.sin(X*.05))/40);return H32(cx,cz)}
export const inForest=(X,z)=>{// 勒弗雷森林：樹籬區與機場之間的林帶（公路穿過處留空）
 const fz=262+10*Math.sin(X*.031);return X<-30&&Math.abs(z-fz)<30+6*Math.sin(X*.07)};
export function groundCol(X,z){const u=z-shoreX(X),h=hL(X,z);
 if(u<0)return[u>-2.5?[200,206,196]:u>-20?[104,136,134]:[60,92,108],3];
 const d=Math.abs(X-xr(z));
 if(d<6.8&&z>shoreX(X)-6&&!onBr(X,z)){const fk=fordK(z);return[fk>.5?[112,122,110]:[86,112,124],4]}
 let c,m=0;
 const cove=headK(X)<.6&&z<-380,zf=cliffF(X);
 if(cove&&u<L1.TIDE){let k=0;for(const r of L1.RUN)k=Math.max(k,sm(2.6,1,Math.abs(u-r)));if(u<4)c=[150,140,110];else{const t=sm(4,90,u);c=[150+30*t,140+26*t,110+14*t]}m=2;if(k>.5)c=[118,132,124],m=4}
 else if(cove&&u<L1.TIDE+L1.SHW&&drawK(X)<.6)c=[150,146,138],m=10;
 else if(cove&&z<zf-26)c=[188,172,126],m=2;
 else if(cove&&z<zf+4)c=z<zf-18?[150,150,98]:[104,116,72];
 else{const hs=cellHash(X,z);const reg=regionOf(L1.s*X,z);
  c=[118,138,82];
  if(reg=='boc'&&!inForest(X,z)){if(hs<.12)c=[178,160,104],m=1;else if(hs<.34)c=[148,128,88],m=1;else if(hs<.5)c=[136,152,92]}
  else if(reg=='val'||reg=='core'){if(hs<.18)c=[170,154,102],m=1;else if(hs<.3)c=[142,124,86],m=1}
  else if(reg=='beach'){if(cove&&z<zf+L1.CLH)c=X>140?[96,112,66]:[112,126,76];else if(hs<.15)c=[164,150,100],m=1}
  if(d<16)c=[100,116,78];
  if(inForest(X,z))c=[74,88,58],m=11;
  c=c.map(v=>v*(1+(h-16)*.012))}
 // 氾濫沼澤：水面與蘆葦
 const fk=floodK(X,z);if(fk>.2){const cw=L1.CW&&Math.abs(z-L1.CWZ)<3&&X>L1.CW[0]-12&&X<L1.CW[1]+12;if(!cw){if(fk>.55)c=[92,114,110],m=4;else c=[108,122,80],m=0}}
 // 整平區
 const A=L1.AIR;if(A){const inR=(r,x,y,mg=0)=>x>r[0]-mg&&x<r[2]+mg&&y>r[1]-mg&&y<r[3]+mg;
  if(inR(A.run,X,z))c=[146,142,132],m=7;else if(inR(A.apr,X,z))c=[138,134,124],m=7;else if(inR(A.clr,X,z)&&m!=7)c=[124,140,86];
  if(inR(L1.TOWN,X,z,0)&&!(m==4)){const cx=(X-120)%26,cz=(z-396)%26;if(cx<6||cz<6)c=[118,112,100],m=9}}
 return[c,m]}
// 地面貼圖：每 2 公尺一格（未鏡像），之後在著色器裡加雜訊細節
export function bakeL1(){const W=(L1.X1-L1.X0)/2,H=(L1.Z1-L1.Z0)/2,a=new Uint8Array(W*H*4);
 const lines=[];for(const r of L1.ROADS)lines.push([r.q,r.w,r.pv?[122,116,104]:[128,104,78],5]);lines.push([L1.RAIL,2.6,[96,88,80],6],[L1.SPUR,2.4,[96,88,80],6]);for(const t of L1.TR)lines.push([t,1.4,[92,76,58],8]);for(const t of L1.DITCH)lines.push([t,3.6,[104,86,64],8]);
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){const X=L1.X0+(i+.5)*2,z=L1.Z0+(j+.5)*2,[c,m]=groundCol(X,z),o=(j*W+i)*4;a[o]=c[0];a[o+1]=c[1];a[o+2]=c[2];a[o+3]=m}
 // 道路、鐵道、壕溝蓋上去
 for(const[pl,w,c,m]of lines)for(let s=0;s<pl.length-1;s++){const[ax,az]=pl[s],[bx,bz]=pl[s+1],R=w+1;
  for(let j=Math.max(0,Math.floor((Math.min(az,bz)-R-L1.Z0)/2));j<=Math.min(H-1,Math.ceil((Math.max(az,bz)+R-L1.Z0)/2));j++)for(let i=Math.max(0,Math.floor((Math.min(ax,bx)-R-L1.X0)/2));i<=Math.min(W-1,Math.ceil((Math.max(ax,bx)+R-L1.X0)/2));i++){
   const X=L1.X0+(i+.5)*2,z=L1.Z0+(j+.5)*2,[d]=segD(X,z,ax,az,bx,bz);if(d>w)continue;const o=(j*W+i)*4;if(a[o+3]==3||a[o+3]==4&&Math.abs(X-xr(z))<6.8&&!onBr(X,z))continue;
   a[o]=c[0];a[o+1]=c[1];a[o+2]=c[2];a[o+3]=m}}
 L1.TEX={a,W,H};return L1.TEX}
