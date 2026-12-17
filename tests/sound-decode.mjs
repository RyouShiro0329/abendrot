import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--autoplay-policy=no-user-gesture-required','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();await p.setViewport({width:900,height:420});const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2000));
await p.evaluate(()=>g.sb());await new Promise(r=>setTimeout(r,1500));console.log(await p.evaluate(()=>g.sb()));
await p.evaluate(()=>{g.inp.can=true;g.step(120);g.inp.can=false});console.log(errs);await b.close();
