import puppeteer from 'puppeteer-core';
// 平衡機甲（主人 2026-12-18）：用一般耐久、不無敵、不還手的標準座機，從三個登陸點沿實走路線一路往內陸走，
// 比較三種砲兵設定：原本＝v0.68.1（有小隊交戰就打、舊間隔）；舊間隔＝發現才打但用舊間隔；現行＝發現才打＋口徑裝填。
// 兩種走法：一路走（walk）、走走停停（每到一個內陸路點停 10 秒，模擬停下來打陣地）。
// 記錄撐多久、走到第幾個路點、各來源造成的傷害與開火數。用法：node tests/balance-arty.mjs [每種設定跑幾次，預設 2]
const N=+process.argv[2]||2;
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const UP=X=>[[X,-560],[X,-524],[X,-470],[X,-430],[X,-400]];
const R=[
 {n:'西段',dz:0,w:[...UP(-140),[-146,-320],[-160,-280],[-230,-330],[-290,-400],[-340,-470],[-370,-505],[-290,-400],[-196,-240],[-212,-130],[-222,-40],[-236,60],[-248,180]]},
 {n:'中段',dz:1,w:[...UP(10),[6,-330],[4,-290],[-4,-250],[22,-160],[58,-30],[106,110],[150,250],[182,360],[196,430],[200,470],[204,540],[205,600]]},
 {n:'東段',dz:2,w:[...UP(150),[154,-330],[162,-290],[176,-264],[230,-276],[204,-210],[208,-150],[222,-90],[282,-32],[330,-26],[420,40],[438,180]]}];
const MODE=['現行口徑裝填','舊間隔＋發現才打','原本 v0.68.1'],out=[];
for(const st of [0,10])for(const mo of [2,1,0])for(const r of R)for(let k=0;k<N;k++){
 await p.evaluate((mo,dz)=>{g.hq();g.step(2);g.map('l1n');g.step(2);g.artyMode=mo;g.sortie(0,dz);let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);for(const k in g.DST)delete g.DST[k];for(const k in g.DSH)delete g.DSH[k];g.IMP.length=0},mo,r.dz);
 const res=await p.evaluate(async(W,st)=>{const s=g.L1s(),t0=g.G.uTime.value;let hold=0,wi=0,last=g.P.pos.clone(),lt=0,t=0;g.P.grace=0;const H0=Object.values(g.P.parts).reduce((a,q)=>a+q.max,0);
  while(wi<W.length&&t<30*300&&g.P.alive){const[X,Z]=W[wi],x=s*X,dx=x-g.P.pos.x,dz=Z-g.P.pos.z,d=Math.hypot(dx,dz);if(d<6){wi++;if(wi>5)hold=st*30;continue}if(hold>0){hold--;g.inp.y=0;g.step(1/30);t++;lt=t;last=g.P.pos.clone();continue}
   g.setCy(Math.atan2(dx,dz));g.inp.x=0;g.inp.y=1;g.step(1/30);t++;if(t-lt>=300){if(g.P.pos.distanceTo(last)<3)wi++;last=g.P.pos.clone();lt=t}}
  g.inp.y=0;const D={},S={};for(const k in g.DST)D[k]=Math.round(g.DST[k]);for(const k in g.DSH)S[k]=g.DSH[k];
  return{t:+(t/30).toFixed(0),wi,alive:g.P.alive,hull:Math.round(Math.max(0,g.P.parts.hull.hp)),D,S,I:g.IMP.map(([a,b,c])=>[+(a-t0).toFixed(1),b,c])}},r.w,st);
 res.st=st;
 res.mo=mo;res.r=r.n;out.push(res);{const{I,...o}=res;console.log(st?'走走停停':'一路走',MODE[mo],r.n,JSON.stringify(o))}
}
const INDK=['gw34','tbmo','m272','nw41','arty'],avg=a=>a.length?Math.round(a.reduce((x,y)=>x+y,0)/a.length):0;
const ind=o=>Object.entries(o.D).filter(([k])=>INDK.includes(k)).reduce((a,[,x])=>a+x,0),all=o=>Object.values(o.D).reduce((a,x)=>a+x,0);
// 落在身邊 15 公尺內的曲射彈；相隔 4 秒以上算新的一波，波與波之間的間隔＝喘息時間
const near=o=>o.I.filter(([,d,k])=>d<=15&&INDK.includes(k)).map(x=>x[0]).sort((a,b)=>a-b);
const waves=o=>{const n=near(o),w=[];for(const t of n)if(!w.length||t-w[w.length-1].e>4)w.push({s:t,e:t});else w[w.length-1].e=t;return w};
console.log('\n===== 統計 =====');
for(const st of [0,10]){console.log(st?'【走走停停：每個內陸路點停 10 秒】':'【一路走】');
for(const mo of [2,1,0]){const A=out.filter(o=>o.mo==mo&&o.st==st),dead=A.filter(o=>!o.alive);
 const W=A.map(waves),gaps=W.flatMap(w=>w.slice(1).map((x,i)=>x.s-w[i].e)),nn=A.map(o=>near(o).length),mins=A.reduce((a,o)=>a+o.t,0)/60;
 console.log(`${MODE[mo]}：被擊毀 ${dead.length}/${A.length}，平均撐 ${avg(A.map(o=>o.t))} 秒；身邊 15 m 內曲射彈 ${(nn.reduce((a,b)=>a+b,0)/mins).toFixed(1)} 發／分鐘，${(W.reduce((a,w)=>a+w.length,0)/mins).toFixed(1)} 波／分鐘，波間喘息中位數 ${gaps.length?gaps.sort((a,b)=>a-b)[gaps.length>>1].toFixed(0):'—'} 秒；曲射傷害平均 ${avg(A.map(ind))}（佔總傷害 ${Math.round(100*A.reduce((a,o)=>a+ind(o),0)/Math.max(1,A.reduce((a,o)=>a+all(o),0)))}%）`);
 for(const r of R){const B=A.filter(o=>o.r==r.n);console.log('  '+r.n+'：'+B.map(o=>`${o.alive?'存活':'擊毀'} ${o.t}s 路點${o.wi} 曲射${Object.entries(o.D).filter(([k])=>INDK.includes(k)).map(([k,x])=>k+' '+x).join('/')||'0'}`).join('；'))}}}
const top={};for(const o of out)for(const[k,x]of Object.entries(o.D))top[k]=(top[k]||0)+x;console.log('全部傷害來源：',Object.entries(top).sort((a,b)=>b[1]-a[1]).map(([k,x])=>k+' '+Math.round(x/out.length)).join('、'),'（每次平均）');
console.log(errs);await b.close();
