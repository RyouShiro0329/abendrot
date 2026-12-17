import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
for(const [W,H,n] of [[800,360,'bk_l'],[360,760,'bk_p']]){
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:W,height:H,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>document.querySelector('#cmp').click());await new Promise(r=>setTimeout(r,300));
const ws=await p.evaluate(()=>[...document.querySelectorAll('#who button[data-w]')].map(b=>b.dataset.w));
for(const w of ws){await p.evaluate(w=>document.querySelector(`#who button[data-w="${w}"]`).click(),w);await p.evaluate(()=>g.step(2))}
await p.evaluate(()=>document.querySelector(`#who button[data-w="tm"]`).click());await p.evaluate(()=>{g.step(3);g.draw()});
await p.screenshot({path:n+'.png'});
await p.evaluate(()=>document.querySelector('#who .tabs button').click());const fw=await p.evaluate(()=>[...document.querySelectorAll('#who button')].map(b=>b.textContent).join('|'));
console.log(n,ws.join(','),'| friendly tab:',fw,errs);await p.close()}
await b.close();
