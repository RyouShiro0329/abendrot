import puppeteer from 'puppeteer-core';import fs from 'fs';
const [W,H,name,fp,who]=[+process.argv[2]||800,+process.argv[3]||360,process.argv[4]||'xr',process.argv[5]=='fp',process.argv[6]||'Grabwächter'];
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:W,height:H,isMobile:true,hasTouch:true,deviceScaleFactor:2});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>localStorage.clear());await p.reload();await new Promise(r=>setTimeout(r,2500));
await p.evaluate((who,fp)=>{const T=g.foes.find(f=>f.name==who);for(const f of g.foes)if(f!==T){f.alive=false;f.root.visible=false}g.P.pos.set(T.pos.x+25,0,T.pos.z-15);window.T=T;g.step(60);g.lock();if(fp)document.querySelector('#fp').onclick()},who,fp);
await p.evaluate(()=>{g.inp.can=true});
for(let i=0;i<40;i++){await p.evaluate(()=>g.step(2));const t=await p.evaluate(()=>document.querySelector('#hc').textContent);if(/擊穿|跳彈/.test(t))break}
await p.evaluate(()=>{g.inp.can=false});
let k=0;for(const n of [4,8,14,26,50]){let d;while(k<n){d=await p.evaluate(()=>g.draw());k++}fs.writeFileSync(`${name}${n}.png`,Buffer.from(d.split(',')[1],'base64'))}
await p.screenshot({path:name+'_s.png'});
console.log(await p.evaluate(()=>document.querySelector('#hc').textContent+' | labels:'+[...document.querySelectorAll('#lab b')].map(e=>e.textContent).join(',')),errs);await b.close();
