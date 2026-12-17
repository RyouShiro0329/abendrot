import puppeteer from 'puppeteer-core';
// 等級一新版戰區的介面：基地（地圖清單）、戰場、戰術圖、全區地圖，在手機橫拿／直拿、平板、電腦各截一張，截圖到 /tmp/ui2
import fs from 'fs';fs.mkdirSync('/tmp/ui2',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const VP=[['phoneL',{width:780,height:370,isMobile:true,hasTouch:true,deviceScaleFactor:1}],['phoneP',{width:412,height:780,isMobile:true,hasTouch:true,deviceScaleFactor:1},1],['tablet',{width:1180,height:820,isMobile:true,hasTouch:true,deviceScaleFactor:1}],['pc',{width:1366,height:768,deviceScaleFactor:1}]];
const errs=[];
for(const [n,vp,portrait] of VP){const p=await b.newPage();p.on('pageerror',e=>errs.push(n+': '+e.message));await p.setViewport(vp);
 await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);if(portrait){await p.evaluate(()=>localStorage.setItem('abendrot-wide','0'));await p.reload()}
 await new Promise(r=>setTimeout(r,2500));
 const shot=async tag=>{await p.evaluate(()=>{g.mode=='hq'?g.hqDraw():g.draw()});await p.screenshot({path:`/tmp/ui2/${n}-${tag}.png`})};
 await p.evaluate(()=>{g.hq();g.step(2);g.map('l1n');g.step(4)});await shot('hq');
 await p.evaluate(()=>{g.sortie(2,1);let i=0;while(g.landS&&i++<900)g.step(1);g.step(5)});await shot('field');
 await p.evaluate(()=>document.querySelector('#mm').click());await new Promise(r=>setTimeout(r,200));await p.screenshot({path:`/tmp/ui2/${n}-tac.png`});
 await p.evaluate(()=>document.querySelector('#mtg').click());await new Promise(r=>setTimeout(r,200));await p.screenshot({path:`/tmp/ui2/${n}-map.png`});
 console.log(n,'ok');await p.close()}
console.log(errs);await b.close();
