// 等級一「布雷瓦勒戰區」合併大地圖的地形（主人 2026-12-18 定案：五區各 500 × 500 公尺，整張無縫重新設計）。
// 座標：X 往東、z 往北，地圖範圍 X −500～500、z −750～750。L1.s＝±1 是這次出擊的東西鏡像（世界 x＝s·X），讓配置每次不同。
// 版面（未鏡像）：
//   z  250～750：西＝勒弗雷後方機場　　　東＝聖阿芒核心區（鎮、聖阿芒嶺，嶺後反斜面是整張圖最後方的砲兵陣地）
//   z −250～250：西＝樹籬區（聖瓦勒村、勒韋丘）　東＝灰柳河谷（河由北往南流，石橋、淺灘）
//   z −750～−250：中＝瓦勒灘頭（沙灘、卵石堤、14～16 公尺的崖、三條谷口），兩側是直落海裡的岬角（海岸砲台位置）
// 灰柳河從北邊流進來，貫穿核心區與河谷，在東岬角切出河口；鐵路（後方運補線）從北邊進來，經過機場與核心區之間的補給站，
// 沿河谷西側台地一路通到灘頭後方的海岸補給站。
const sm=(a,b,x)=>{const t=Math.min(1,Math.max(0,(x-a)/(b-a)));return t*t*(3-2*t)};
const hyp=Math.hypot;
export const L1={s:1,X0:-500,X1:500,Z0:-750,Z1:750,ready:false};
// 五區（未鏡像 X）：[X0,z0,X1,z1]
L1.REG={beach:[-250,-750,250,-250],boc:[-500,-250,0,250],val:[0,-250,500,250],air:[-500,250,0,750],core:[0,250,500,750]};
L1.RN={beach:'瓦勒灘頭',boc:'樹籬區',val:'灰柳河谷',air:'勒弗雷機場',core:'聖阿芒核心區'};
// ---- 海岸 ----
export const shoreX=X=>-665+7*Math.sin(X*.021+.4)+75*sm(215,330,Math.abs(X));
L1.DRAWS=[-140,10,150];
const drawK=X=>{let k=0;for(const d of L1.DRAWS)k=Math.max(k,sm(22,9,Math.abs(X-d)));return k};
const headK=X=>sm(228,298,Math.abs(X));
// ---- 灰柳河：河道中心線 X(z)；谷底高度；淺灘與橋 ----
export const xr=z=>318+42*Math.sin(z*.0052+.9)+16*Math.sin(z*.019)+160*sm(480,700,z);// 北段往東彎，讓出嶺後的砲兵陣地
const floorH=z=>2.3+.0058*Math.max(0,z+640);
L1.FORDS=[-150,330];
L1.BR=[{z:-470,n:'河口橋',hl:15},{z:-20,n:'灰柳石橋',hl:14},{z:455,n:'聖阿芒橋',hl:13}];
L1.BROKE=150;// 被炸斷的舊橋（只剩橋墩）
const fordK=z=>{let k=0;for(const f of L1.FORDS)k=Math.max(k,sm(16,7,Math.abs(z-f)));return k};
const onBr=(X,z)=>{for(const b of L1.BR)if(Math.abs(z-b.z)<3.4&&Math.abs(X-xr(b.z))<b.hl)return b;return null};
// 聖阿芒嶺（核心區，鎮北）：稜線 z(X)，中間偏西一個山口給公路過
export const ridgeZ=X=>575+12*Math.sin(X*.02);
// ---- 台地（未加河谷與海岸）----
function plateau(X,z){let h=16+1.6*Math.sin(X*.011+.3)*Math.cos(z*.009)+.6*Math.sin(X*.043+z*.031)+.25*Math.sin(X*.13)*Math.cos(z*.11);
 h+=7*sm(1,.2,hyp((X+330)*.8,z-40)/95);// 勒韋丘（樹籬區西北的小丘，果園）
 const e=sm(-10,40,X);
 h+=13*sm(75,6,Math.abs(z-ridgeZ(X)))*e*(1-.75*sm(36,10,Math.abs(X-205)));// 聖阿芒嶺
 h+=6*sm(560,650,z)*e;// 嶺後反斜面（砲兵陣地）比鎮高
 h+=5*sm(-260,-200,z)*sm(260,200,z)*sm(30,80,X-xr(z))*sm(470,420,X)*.9;// 河谷東岸高地
 return h}
// 原始地形（台地＋河谷＋海岸），不含整平與溝渠
function raw(X,z){let h=plateau(X,z);
 const d=Math.abs(X-xr(z)),F=floorH(z);
 if(z>-760){const v=sm(118,34,d);h=h*(1-v)+F*v;
  // 外彎處的東岸峭壁（河谷段）
  if(z>-240&&z<70){const c=sm(12,18,X-xr(z))*sm(30,22,X-xr(z))*sm(-240,-200,z)*sm(70,30,z);h+=7*c}
  const ch=sm(8.5,4.5,d)*(1-.75*fordK(z));h-=2.7*ch}
 // 海岸
 const u=z-shoreX(X);
 if(u<240){const hk=headK(X);let sea=Math.max(-1.6,-.15+u*.05);
  const sand=Math.min(1.3,u*.028)+.55*sm(48,56,u)*(1-sm(62,70,u)),k=drawK(X);
  const fc=sm(-594,-566,z)*(1-k)+sm(-612,-470,z)*k,fh=sm(1,13,u),f=fc*(1-hk)+fh*hk;
  const land=sand*(1-f)+h*f;h=u<0?Math.min(sea,land):land;if(u<0&&hk>.5)h=Math.min(h,sea+Math.max(0,u+3)*3)}
 return h}
// ---- 整平與溝渠（2 公尺網格）：W 權重、T 目標高、D 加減（塹壕、反戰車壕、低窪小路）----
const GS=2,NX=(L1.X1-L1.X0)/GS+1,NZ=(L1.Z1-L1.Z0)/GS+1;let GW=null,GT=null,GD=null;
function gsamp(A,X,z){const fx=(X-L1.X0)/GS,fz=(z-L1.Z0)/GS;if(fx<0||fz<0||fx>=NX-1||fz>=NZ-1)return 0;const i=fx|0,j=fz|0,tx=fx-i,tz=fz-j,o=j*NX+i;
 return(A[o]*(1-tx)+A[o+1]*tx)*(1-tz)+(A[o+NX]*(1-tx)+A[o+NX+1]*tx)*tz}
export function hL(X,z){let h=raw(X,z);if(GW){const w=gsamp(GW,X,z);if(w>0)h=h*(1-w)+gsamp(GT,X,z);h+=gsamp(GD,X,z)}
 const b=onBr(X,z);if(b)h=Math.max(h,floorH(b.z)+.35);return h}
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
function flat(X0,z0,X1,z1,fe,t){for(let j=0;j<NZ;j++){const z=L1.Z0+j*GS;if(z<z0-fe||z>z1+fe)continue;for(let k=0;k<NX;k++){const X=L1.X0+k*GS;if(X<X0-fe||X>X1+fe)continue;const dx=Math.max(X0-X,0,X-X1),dz=Math.max(z0-z,0,z-z1);putW(j*NX+k,sm(fe,0,hyp(dx,dz)),t)}}}
// ---- 地物（未鏡像座標，初始化時生成）----
const BRX=b=>xr(b.z);
function feats(){const F={};
 const bx=i=>xr(L1.BR[i].z);
 F.roads=[
  {n:'中谷口公路',w:3.2,pv:1,p:[[10,-640],[10,-560],[4,-470],[-6,-380],[-4,-300],[22,-160],[58,-30],[106,110],[150,250],[182,360],[196,430],[200,470],[204,540],[205,600],[222,660],[236,760]]},
  {n:'西谷口路',w:2.6,p:[[-140,-640],[-142,-560],[-150,-470],[-170,-380],[-196,-260],[-212,-130],[-222,-40],[-236,60],[-248,180],[-252,300],[-246,400],[-236,450]]},
  {n:'東谷口路',w:2.6,p:[[150,-640],[150,-560],[162,-500],[bx(0)-40,-472],[bx(0)+40,-470],[420,-500],[470,-540]]},
  {n:'河谷路',w:2.6,p:[[162,-500],[196,-380],[236,-250],[262,-120],[bx(1)-60,-30],[bx(1)+40,-18],[420,40],[438,180],[424,300],[bx(2)+70,430],[bx(2)+30,456],[bx(2)-40,456],[250,462],[200,470]]},
  {n:'村道',w:2.4,sk:1,p:[[-222,-40],[-150,-34],[-70,-44],[0,-40],[58,-30]]},
  {n:'機場聯絡道',w:2.8,p:[[-236,450],[-150,520],[-60,505],[0,494],[100,474],[200,470]]},
  {n:'低窪小路（南）',w:2.2,sk:1,p:[[-470,-200],[-360,-150],[-280,-90],[-222,-40]]},
  {n:'低窪小路（丘）',w:2.2,sk:1,p:[[-222,-40],[-290,20],[-350,90],[-440,170]]},
  {n:'低窪小路（東）',w:2.2,sk:1,p:[[-90,-240],[-80,-140],[-110,-60],[-150,-34]]},
  {n:'嶺後道',w:2.4,p:[[205,600],[230,640],[110,690],[60,700]]},
  {n:'嶺後道東',w:2.4,p:[[230,640],[330,676]]},
  {n:'南淺灘便道',w:2,p:[[262,-120],[xr(-150)-40,-150],[xr(-150)+40,-150],[440,-140]]},
  {n:'北淺灘便道',w:2,p:[[250,330],[xr(330)-40,330],[xr(330)+40,330],[440,320]]},
  {n:'西岬道',w:2.2,p:[[-6,-470],[-120,-490],[-260,-500],[-380,-540],[-440,-560]]},
  {n:'鎮內東西街',w:3,pv:1,p:[[120,462],[200,470],[bx(2)-40,456]]}];
 F.rail=[[-15,760],[-15,650],[-8,560],[10,470],[18,400],[22,330],[40,250],[86,130],[124,10],[146,-110],[158,-230],[164,-320],[166,-350]];
 F.spur=[[-6,590],[-30,584],[-60,580],[-86,578]];// 機場油庫支線
 F.yard=[2,330,48,450];// 鐵路補給站（終點站側線）
 F.ditch=[ // 反戰車壕
  [[-246,-412],[-200,-420],[-178,-418]],[[-140,-424],[-80,-430],[-24,-428]],[[18,-430],[90,-424],[150,-432],[176,-428]],
  [[86,352],[140,344],[168,342]],[[196,344],[250,352],[282,356]]];
 const wob=(a,b,z,amp=3)=>{const o=[];for(let X=a;X<=b;X+=6)o.push([X,z+amp*Math.sin(X*.07)+1.4*Math.sin(X*.23)]);return o};
 F.trench=[wob(-238,-160,-548),wob(-118,-14,-548),wob(32,128,-548),wob(170,238,-548),
  wob(-240,-176,-404,2),wob(-132,-30,-410,2),wob(26,150,-410,2),
  [[208,-80],[214,-40],[226,0],[240,40]],[[394,-210],[404,-150],[412,-90],[420,-30]],
  wob(40,186,ridgeZ(110)-8,2).map(([X,z])=>[X,ridgeZ(X)-6]),wob(226,318,0,2).map(([X,z])=>[X,ridgeZ(X)-6]),
  [[90,640],[90,730]],[[90,730],[356,734]],[[356,734],[356,640]],
  [[-470,-560],[-420,-600],[-350,-610],[-300,-592]],[[340,-600],[400,-612],[470,-598]]];
 F.wire=F.trench.slice(0,7).map(t=>t.map(([X,z])=>[X,z-12]));
 F.wire.push([[120,340],[260,348]],[[-470,-570],[-300,-603]].map(([X,z])=>[X,z-10]),[[340,-612],[470,-610]]);
 return F}
// 鐵路縱斷面：沿線取原始地形、前後 60 公尺平均（坡度平緩，經過低處填路堤、高處挖路塹）
function prof(pl,win=15){const h=pl.map(([X,z])=>hL(X,z)),o=[];for(let i=0;i<pl.length;i++){let s=0,n=0;for(let k=-win;k<=win;k++){const j=i+k;if(j<0||j>=pl.length)continue;s+=h[j];n++}o.push(s/n)}return o}
export function initL1(){if(L1.ready)return L1;GW=null;const F=L1.F=feats();
 const W=new Float32Array(NX*NZ),T=new Float32Array(NX*NZ),D=new Float32Array(NX*NZ);
 // 整平：機場、補給站、海岸補給站、鎮、嶺後砲兵陣地的砲坑區
 WA=W;TA=T;GT=T;GD=D;
 const air=raw(-270,520);flat(-455,440,-82,606,16,air);
 L1.AIR={run:[-450,458,-96,486],apr:[-330,500,-150,556],hg:[[-300,584],[-240,584],[-180,584]],fuel:[-80,540,-40,600],tower:[-120,512],h:air};
 const yd=F.yard;flat(yd[0]-4,yd[1],yd[2],yd[3],14,raw(25,390));
 flat(142,-362,196,-308,12,raw(170,-335));L1.DEP=[142,-362,196,-308];
 flat(120,396,276,526,18,raw(196,462));L1.TOWN=[120,396,276,526];
 flat(100,640,350,728,10,raw(220,690));L1.ART=[100,640,350,728];
 GW=W;GT=T;
 // 鐵路（含機場支線）：路基寬 5 公尺，兩側 7 公尺漸變
 L1.RAIL=resample(F.rail,4);const rp=prof(L1.RAIL,15);L1.RAILH=rp;
 rasterLine(L1.RAIL,12,(o,d,ti)=>{const i=Math.min(rp.length-2,ti|0),f=ti-i;putW(o,sm(12,2.6,d),rp[i]*(1-f)+rp[i+1]*f)});
 L1.SPUR=resample(F.spur,4);const sp=prof(L1.SPUR,6);rasterLine(L1.SPUR,10,(o,d,ti)=>{const i=Math.min(sp.length-2,ti|0);putW(o,sm(10,2.4,d),sp[i])});
 // 道路：一般道路微微整平；低窪小路比田低 1.3 公尺
 L1.ROADS=F.roads.map(r=>({...r,q:resample(r.p,5)}));
 GD=D;for(const r of L1.ROADS){if(r.sk)rasterLine(r.q,r.w+3,(o,d)=>{D[o]=Math.min(D[o],-1.3*sm(r.w+3,r.w*.6,d))})}
 // 塹壕（深 1.3、寬約 2 公尺）與反戰車壕（深 2.6、寬 6 公尺）
 L1.TR=F.trench.map(t=>resample(t,3));for(const t of L1.TR)rasterLine(t,2.4,(o,d)=>{D[o]=Math.min(D[o],-1.3*sm(2.4,.8,d))});
 L1.DITCH=F.ditch.map(t=>resample(t,3));for(const t of L1.DITCH)rasterLine(t,5,(o,d)=>{D[o]=Math.min(D[o],-2.6*sm(5,2,d))});
 L1.WIRE=F.wire.map(t=>resample(t,4));
 L1.ready=true;return L1}
export const resetL1=()=>{L1.ready=false;GW=GT=GD=null};
// ---- 給遊戲用的分派函式（世界座標）----
export const heightW=(x,z)=>hL(L1.s*x,z);
export function deepW(x,z){const X=L1.s*x;if(z-shoreX(X)<-18)return true;const d=Math.abs(X-xr(z));return z>shoreX(X)-6&&d<5.6&&fordK(z)<.5&&!onBr(X,z)}
export function swampW(x,z){const X=L1.s*x,u=z-shoreX(X);if(u<1.5)return sm(1.5,-3,u);const d=Math.abs(X-xr(z));return sm(9,5,d)*(onBr(X,z)?0:1)}
export function rimW(x,z){const X=L1.s*x,u=z-shoreX(X),hk=headK(X);
 if(hk<.5)return drawK(X)<.4&&z>-598&&z<-560&&!(Math.abs(X-xr(z))<40);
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
 const sandZ=u<70&&headK(X)<.6&&z<-560;
 if(sandZ){if(u<6)c=[150,140,110];else if(u>48&&u<66)c=[150,146,138],m=10;else c=[188,172,126];m=m||2}
 else{const hs=cellHash(X,z);const reg=regionOf(L1.s*X,z);
  c=[118,138,82];
  if(reg=='boc'&&!inForest(X,z)){if(hs<.12)c=[178,160,104],m=1;else if(hs<.34)c=[148,128,88],m=1;else if(hs<.5)c=[136,152,92]}
  else if(reg=='val'||reg=='core'){if(hs<.18)c=[170,154,102],m=1;else if(hs<.3)c=[142,124,86],m=1}
  else if(reg=='beach'){if(hs<.15)c=[164,150,100],m=1}
  if(d<16)c=[100,116,78];
  if(inForest(X,z))c=[74,88,58],m=11;
  c=c.map(v=>v*(1+(h-16)*.012))}
 // 整平區
 const A=L1.AIR;if(A){const inR=(r,x,y,mg=0)=>x>r[0]-mg&&x<r[2]+mg&&y>r[1]-mg&&y<r[3]+mg;
  if(inR(A.run,X,z))c=[146,142,132],m=7;else if(inR(A.apr,X,z))c=[138,134,124],m=7;else if(inR([-455,440,-82,606],X,z)&&m!=7)c=[124,140,86];
  if(inR(L1.TOWN,X,z,0)&&!(m==4)){const cx=(X-120)%26,cz=(z-396)%26;if(cx<6||cz<6)c=[118,112,100],m=9}}
 return[c,m]}
// 地面貼圖：每 2 公尺一格（未鏡像），之後在著色器裡加雜訊細節
export function bakeL1(){const W=(L1.X1-L1.X0)/2,H=(L1.Z1-L1.Z0)/2,a=new Uint8Array(W*H*4);
 const lines=[];for(const r of L1.ROADS)lines.push([r.q,r.w,r.pv?[122,116,104]:[128,104,78],5]);lines.push([L1.RAIL,2.6,[96,88,80],6],[L1.SPUR,2.4,[96,88,80],6]);for(const t of L1.TR)lines.push([t,1.4,[92,76,58],8]);for(const t of L1.DITCH)lines.push([t,3.6,[104,86,64],8]);
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){const X=L1.X0+(i+.5)*2,z=L1.Z0+(j+.5)*2,[c,m]=groundCol(X,z),o=(j*W+i)*4;a[o]=c[0];a[o+1]=c[1];a[o+2]=c[2];a[o+3]=m}
 // 道路、鐵道、壕溝蓋上去
 for(const[pl,w,c,m]of lines)for(let s=0;s<pl.length-1;s++){const[ax,az]=pl[s],[bx,bz]=pl[s+1],R=w+1;
  for(let j=Math.max(0,Math.floor((Math.min(az,bz)-R-L1.Z0)/2));j<=Math.min(H-1,Math.ceil((Math.max(az,bz)+R-L1.Z0)/2));j++)for(let i=Math.max(0,Math.floor((Math.min(ax,bx)-R-L1.X0)/2));i<=Math.min(W-1,Math.ceil((Math.max(ax,bx)+R-L1.X0)/2));i++){
   const X=L1.X0+(i+.5)*2,z=L1.Z0+(j+.5)*2,[d]=segD(X,z,ax,az,bx,bz);if(d>w)continue;const o=(j*W+i)*4;if(a[o+3]==3||a[o+3]==4&&!onBr(X,z))continue;
   a[o]=c[0];a[o+1]=c[1];a[o+2]=c[2];a[o+3]=m}}
 L1.TEX={a,W,H};return L1.TEX}
