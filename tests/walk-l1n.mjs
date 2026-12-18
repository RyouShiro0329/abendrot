import puppeteer from 'puppeteer-core';
// 主人 2026-12-18：「每次地圖設計完之後，從不同登陸點用無敵的機甲實際走一趟」。
// 三個登陸點各自搶灘、走自己那條谷口上崖，再沿路走到不同的作戰目標；機甲每格補滿耐久（無敵），敵人照常開火。
// 10 秒內前進不到 3 公尺就記為卡住（印出位置、截圖到 /tmp/walk），然後跳到下一個路點繼續。最後印出每條路線的卡住點，沒有卡住＝「卡住 0」
import fs from 'fs';fs.mkdirSync('/tmp/walk',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
// 未鏡像座標（程式會乘上這次出擊的鏡像）
const UP=X=>[[X,-560],[X,-524],[X,-470],[X,-430],[X,-400]];
const R=[
 {n:'西段登陸→西谷口→瓦勒岬砲台→聖瓦勒村→勒弗雷機場',dz:0,w:[...UP(-140),[-146,-320],[-160,-280],[-230,-330],[-290,-400],[-340,-470],[-370,-505],[-340,-470],[-290,-400],[-230,-330],[-196,-240],[-212,-130],[-222,-40],[-236,60],[-248,180],[-252,300],[-246,400],[-236,450],[-260,600]]},
 {n:'中段登陸→中谷口→科勒維→灰柳石橋→聖阿芒鎮→嶺後砲兵',dz:1,w:[...UP(10),[6,-330],[4,-290],[-4,-250],[22,-160],[58,-30],[106,110],[150,250],[182,360],[196,430],[200,470],[204,540],[205,600],[222,660],[200,690]]},
 {n:'東段登陸→東谷口→河谷路→堤道→石橋→淺灘→指揮中樞',dz:2,w:[...UP(150),[154,-330],[162,-290],[176,-264],[230,-276],[204,-210],[208,-150],[260,-150],[208,-150],[222,-90],[282,-32],[330,-26],[420,40],[438,180],[424,300],[380,330],[300,330],[250,330],[200,470],[212,504]]}];
const sum=[];
for(const r of R){
 await ev(`g.hq();g.step(2);g.map('l1n');g.step(2);g.sortie(0,${r.dz});let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);return 'landed '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)`);
 const res=await p.evaluate(async(W,name)=>{const s=g.L1s(),out=[],stuck=[];let wi=0,last=g.P.pos.clone(),lt=0,t=0;
  const heal=()=>{for(const k in g.P.parts){const q=g.P.parts[k];if(!q.alive&&q.kind!='leg')continue;q.hp=q.max}g.P.alive=true;g.P.grace=0};
  while(wi<W.length&&t<30*60*12){const[X,Z]=W[wi],x=s*X,dx=x-g.P.pos.x,dz=Z-g.P.pos.z,d=Math.hypot(dx,dz);if(d<6){wi++;continue}
   g.setCy(Math.atan2(dx,dz));g.inp.x=0;g.inp.y=1;heal();g.step(1/30);t++;
   if(t-lt>=300){if(g.P.pos.distanceTo(last)<3){stuck.push(`(${(g.P.pos.x*s).toFixed(0)},${g.P.pos.z.toFixed(0)}) 往路點 ${wi}`);wi++}last=g.P.pos.clone();lt=t}}
  g.inp.y=0;return{stuck,t:(t/30).toFixed(0),wi,n:W.length,end:(g.P.pos.x*s).toFixed(0)+','+g.P.pos.z.toFixed(0)+' y '+g.P.pos.y.toFixed(1),alive:g.P.alive}},r.w,r.n);
 await p.evaluate(()=>g.draw());await p.screenshot({path:`/tmp/walk/route${r.dz}.png`});
 console.log(r.n,JSON.stringify(res));sum.push(r.n+'：卡住 '+res.stuck.length+(res.stuck.length?'（'+res.stuck.join('、')+'）':'')+'，走完 '+res.wi+'/'+res.n+' 路點，'+res.t+' 秒');
}
console.log(sum.join('\n'));console.log(errs);await b.close();
