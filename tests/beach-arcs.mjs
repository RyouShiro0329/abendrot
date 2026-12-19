// 灘頭工事射界檢查（主人 2026-12-19「三個登陸點都檢查好，橫著的到底是怎樣」）：每座直射工事對三條登陸路線（登陸艇→谷口路口→谷口路）的射程、射界、視線；
// 砲廓與 R35 砲塔每座至少要打得到 15 個路線取樣點。資料寫到 /tmp/audit.json，畫俯視圖：python3 tests/beach-arcs-plot.py /tmp/audit.json 輸出.png 標題
import puppeteer from 'puppeteer-core';import fs from 'fs';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const r=await p.evaluate(()=>{g.hq();g.map('l1n');g.step(2);g.sortie(0,1);g.landSkip();g.step(3);
 const s=g.L1s(),L1=g.L1(),T=g.P.pos.constructor;const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
 const R=[];const roads=L1.ROADS.filter(r=>/谷口|F-1/.test(r.n));
 for(const rd of roads)for(const[X,z]of rd.q)if(z<-400)R.push({rd:rd.n,X,z});
 // 灘頭：每條谷口路往海延伸到低潮線
 const LP=[[-150,L1.DR[0]],[-40,L1.DR[1]],[110,L1.DR[2]]];for(const[lx,d]of LP){const z0=-655;for(let k=0;k<=30;k++){const t=k/30;R.push({rd:d.n+'灘頭',X:lx+(d.X-lx)*t,z:z0+(-524-z0)*t})}}
 const out=[];for(const M of g.foes){if(M.kind!='e'||!M.sp||!M.sp.rng)continue;if(!/gun|mg|auto/.test(M.sp.mode))continue;if(M.pos.z>-300)continue;
  const muz0=M.muz?M.muz.getWorldPosition(new T()):M.pos.clone().add(new T(0,2,0));if(M.sp.lift)muz0.y+=(1-M.lift)*M.sp.lift;
  const off=new T(muz0.x-M.pos.x,0,muz0.z-M.pos.z),fr=Math.hypot(off.x,off.z),fa=Math.atan2(off.x,off.z)-M.yaw,mh=muz0.y;
  const score=(yaw,arc)=>{const muz=new T(M.pos.x+Math.sin(yaw+fa)*fr,mh,M.pos.z+Math.cos(yaw+fa)*fr);let inR=0,ok=0,arcFail=0,losFail=0;const per={};
  for(const q of R){const x=s*q.X,y=g.height(x,q.z)+2.2,t=new T(x,y,q.z);const d=Math.hypot(x-M.pos.x,q.z-M.pos.z);if(d>M.sp.rng)continue;inR++;
   const a=Math.atan2(x-M.pos.x,q.z-M.pos.z),ia=arc==null||Math.abs(wrap(a-yaw))<arc+.05;if(!ia){arcFail++;continue}
   if(!g.los(muz,t)||!g.beachClearLine(M,muz,t)){losFail++;continue}ok++;per[q.rd]=(per[q.rd]||0)+1}return{inR,ok,arcFail,losFail,per}};
  const cur=score(M.yaw,M.sp.arc);let best=null;if(M.sp.arc!=null&&/c677|h669|r667|pak40|fmg/.test(M.eid)){const sc=[];for(let k=0;k<180;k++){const y=k/180*2*Math.PI;sc.push([y,score(y,M.sp.arc).ok])}const mx=Math.max(...sc.map(x=>x[1]));const good=sc.filter(x=>x[1]>=mx*.97).map(x=>x[0]);best={mx,yaws:good.map(y=>+(wrap(y)*s).toFixed(2))}}
  const {inR,ok,arcFail,losFail,per}=cur;
  out.push({id:M.eid,n:M.sp.n,X:+(M.pos.x*s).toFixed(1),z:+M.pos.z.toFixed(1),yaw:+(M.yaw*s).toFixed(2),arc:M.sp.arc,rng:M.sp.rng,inR,ok,arcFail,losFail,per,best})}
 const pits=g.BF.sites.filter(M=>M.eid==='tbmg'&&L1.BMG.fixed.some(([X,z])=>Math.hypot(M.pos.x-X*s,M.pos.z-z)<.1));
 const coverage=L1.LAND.map((X,i)=>{
  const t=new T(X*s,2.2,-655),pit=pits.find(M=>Math.abs(M.pos.x*s-L1.BMG.fixed[i][0])<.1);
  if(!pit)return false;
  const covers=(id,[x,z])=>out.some(o=>o.id===id&&Math.hypot(o.X-x,o.z-z)<.1&&o.ok>0);
  if(!covers('tbmg',L1.BMG.fixed[i])||!covers('fmg',L1.BMG.road[i]))return false;
  pit.lift=0;if(g.beachGuns(t).includes(pit))return false;
  pit.lift=1;pit.tur.position.y=pit.tur0.y+pit.sp.lift/2;
  return g.beachGuns(t).includes(pit);
 });
 return {coverage,s,out,R:R.map(q=>[q.X,q.z]),DR:L1.DR,walls:null}});
fs.writeFileSync('/tmp/audit.json',JSON.stringify(r));
for(const o of r.out)console.log(o.id.padEnd(6),String(o.X).padStart(7),String(o.z).padStart(7),'yaw',String(o.yaw).padStart(5),'rng',o.rng,'範圍內',o.inR,'打得到',o.ok,'射界外',o.arcFail,'被擋',o.losFail,JSON.stringify(o.per),o.best?'最佳 '+o.best.mx+' @'+o.best.yaws.join(','):'');
console.log("固定機槍坑",r.coverage);if(!r.coverage.every(Boolean))errs.push("坑口遮蔽或射線錯誤");const bad=r.out.filter(o=>/c677|h669|r667|tbr35/.test(o.id)&&o.ok<15);console.log(bad.length||errs.length?'FAIL '+bad.map(o=>o.id+'@'+o.X).join(','):'ALL OK');console.log(errs);await b.close();if(bad.length||errs.length)process.exitCode=1;
