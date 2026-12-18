import puppeteer from 'puppeteer-core';import fs from 'fs';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:2});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>localStorage.clear());await p.reload();await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>{const T=g.foes.find(f=>f.name=='Totengräber Ausf.A');for(const f of g.foes)if(f!==T){f.alive=false;f.root.visible=false}g.P.pos.set(T.pos.x+20,0,T.pos.z-12);window.T=T;g.step(60);g.lock();for(const k in T.parts)T.parts[k].hp=Math.min(T.parts[k].hp,5)});
await p.evaluate(()=>{g.inp.can=true});
for(let i=0;i<60;i++){await p.evaluate(()=>g.step(2));if(!(await p.evaluate(()=>T.alive)))break}
await p.evaluate(()=>{g.inp.can=false;g.step(8)});for(let i=0;i<20;i++)await p.evaluate(()=>g.draw());
await p.screenshot({path:'kl.png'});
console.log(await p.evaluate(()=>T.alive+' '+document.querySelector('#hc').textContent+' | labels:'+[...document.querySelectorAll('#lab b')].map(e=>e.textContent+':'+e.className).join(',')),errs);await b.close();
