// 加掛裝甲（v0.61.0）：重量、前／側裝甲耐久與厚度、模型
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>localStorage.clear());await p.reload();await new Promise(r=>setTimeout(r,2500));await p.evaluate(()=>{g.hq();g.step(5)});
for(const ad of['none','front','side','both']){await p.evaluate(ad=>g.setMod({ad}),ad);console.log(ad,await p.evaluate(()=>{const P=g.pl(),q=P.parts,W=g.asm().W;return `總重${W.tot.toFixed(2)} 前甲${Math.round(q.plF.max)}/${q.plF.ar} 左甲${Math.round(q.plL.max)}/${q.plL.ar} 右甲${Math.round(q.plR.max)}/${q.plR.ar} 網格${q.plF.meshes.length}+${q.plL.meshes.length}`}))}
await p.evaluate(()=>{g.mod.ad='both';g.stage(true,'p')});await new Promise(r=>setTimeout(r,300));await p.evaluate(()=>{const b=document.querySelector('#who button[data-w="p"]');b&&b.click();g.step(40);g.draw()});await p.screenshot({path:'addon.png'});
console.log(errs);await b.close();
