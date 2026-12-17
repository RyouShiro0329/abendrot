import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:2});
await p.goto(new URL('../abendrot-game/index.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>document.querySelector('#g2').click());await new Promise(r=>setTimeout(r,1500));
await p.evaluate(()=>document.querySelector('#fp').click());await new Promise(r=>setTimeout(r,1500));
await p.screenshot({path:'fp0.png'});
// turn toward the east (fortress) by dragging
const c=await p.$('#cv');await p.mouse.move(400,150);await p.mouse.down();for(let i=0;i<10;i++){await p.mouse.move(400-i*12,150);await new Promise(r=>setTimeout(r,30))}await p.mouse.up();await new Promise(r=>setTimeout(r,800));
await p.screenshot({path:'fp1.png'});
await p.keyboard.down('KeyJ');await new Promise(r=>setTimeout(r,700));await p.screenshot({path:'fp2.png'});await p.keyboard.up('KeyJ');
console.log(await p.evaluate(()=>document.querySelector('#bc').textContent+' | '+document.querySelector('#xd').textContent),errs);await b.close();
