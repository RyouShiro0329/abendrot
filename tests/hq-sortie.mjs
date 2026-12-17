import puppeteer from 'puppeteer-core';
// 基地主頁面 → 出擊 → 空投過場 → 撤離 → 任務結算。截圖寫到 /tmp
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>g.hq());await p.evaluate(()=>g.step(5));
const sh=async n=>{const u=await p.evaluate(()=>g.mode=='hq'?g.hqDraw():g.draw());await p.screenshot({path:'/tmp/'+n+'.png'})};
await sh('hq0');
await p.evaluate(()=>g.sortie(0,1));
for(const [n,t] of [['d1',1.5],['d2',4.6],['d3',6.5],['d4',8.5],['d5',9.6],['d6',10.6]]){await p.evaluate(t=>{while(g.dropS&&g.dropS.t<t)g.step(1)},t);await sh(n)}
await p.evaluate(()=>{let i=0;while(g.dropS&&i++<900)g.step(1)});
console.log('mode',await p.evaluate(()=>g.mode+' drop '+!!g.dropS+' '+document.querySelector('#obj').textContent+' P.y '+g.P.pos.y.toFixed(2)));
await p.evaluate(()=>g.step(10));await sh('f1');
await p.evaluate(()=>document.querySelector('#bb').click());await sh('f2');
await p.evaluate(()=>document.querySelector('#rest').click());await p.evaluate(()=>g.step(3));await sh('hq2');
console.log(errs);await b.close();
