import puppeteer from 'puppeteer-core';
// 等級一新版：三個灘頭登陸點都能從谷口一路走上崖頂（主人 2026-12-18 回報谷口太陡上不去）；只剩登陸艇登陸點。
// 依考據修正後（潮間帶 137 公尺、卵石堤只在谷口前有缺口、崖高 30 公尺）要走約 330 公尺，終點在崖頂 z 約 −280、y 約 28～32。
// 另外測：卵石堤沒有缺口的地方走不過去、F-1 小徑爬得上去但比較慢
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
for(const d of [0,1,2])await ev(`g.hq();g.step(2);g.map('l1n');g.step(2);g.sortie(0,${d});let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);g.P.grace=1e9;for(const M of g.foes)M.grp.state='patrol';g.P.parts&&0;const s=g.L1s(),X=[-140,10,150][${d}];g.P.pos.set(s*X,0,-615);g.P.yaw=0;const out=[];for(let t=0;t<2400;t++){g.setCy(0);g.inp.x=0;g.inp.y=1;g.step(1);if(t%60==0)out.push(g.P.pos.z.toFixed(0))}g.inp.y=0;return 'dz${d} DZ '+g.DZ.length+' walk z '+out.filter((_,i)=>i%5==0).join(',')+' end y '+g.P.pos.y.toFixed(1)`);
for(const[X,z0,n]of[[-70,-600,'shingle'],[-70,-500,'cliff'],[195,-500,'f1']])await ev(`const s=g.L1s();g.P.pos.set(s*${X},0,${z0});g.P.yaw=0;g.step(3);const out=[];let t0=0;for(let t=0;t<2400;t++){g.setCy(0);g.inp.x=0;g.inp.y=1;g.step(1);if(!t0&&g.P.pos.z>-420)t0=t;if(t%240==0)out.push(g.P.pos.z.toFixed(0))}g.inp.y=0;return '${n} walk z '+out.join(',')+' end y '+g.P.pos.y.toFixed(1)+' cliff t '+t0`);
await ev(`g.P.pos.set(g.L1s()*10,0,-590);g.P.yaw=0;g.step(5);g.setCy(0);g.step(3);return 1`);await p.evaluate(()=>g.draw());await p.screenshot({path:'/tmp/ln/draw.png'});console.log(errs);await b.close();
