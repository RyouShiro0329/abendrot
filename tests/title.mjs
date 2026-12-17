import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:2});
await p.goto(new URL('../abendrot-game/index.html',import.meta.url).href);await new Promise(r=>setTimeout(r,3000));await p.screenshot({path:'title.png'});await b.close();
