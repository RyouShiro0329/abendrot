import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();
const file=process.argv[2]||'index.html';
for(const [w,h,n] of [[800,360,'land'],[360,740,'port']]){
await p.setViewport({width:w,height:h,isMobile:true,hasTouch:true,deviceScaleFactor:2.75});
await p.goto(new URL('../abendrot-game/'+file,import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>document.querySelector('#g2').click());await new Promise(r=>setTimeout(r,800));
await p.evaluate(()=>{const b=document.querySelector('#ban');b.textContent='喪鐘要塞發現你';b.hidden=false});
await p.screenshot({path:'ph_'+n+'.png'});}
await b.close();
