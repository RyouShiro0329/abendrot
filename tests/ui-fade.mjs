// 主人 2026-12-18：過場時介面（含座機受損圖）全藏，能操作後介面慢慢淡入
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ui=()=>p.evaluate(()=>{const s=getComputedStyle(document.querySelector('#app')).getPropertyValue('--ui');return s===''?1:+s});const _u=()=>p.evaluate(()=>+getComputedStyle(document.querySelector('#app')).getPropertyValue('--ui'));
await p.evaluate(()=>{g.hq();g.step(5);g.sortie(0,1);g.step(30);g.draw()});
const mid=await p.evaluate(()=>({cine:document.querySelector('#app').classList.contains('cine'),pc:document.querySelector('#pc').hidden}));
const u0=await ui();
await p.evaluate(()=>{let i=0;while((g.dropS||g.landS)&&i++<3000)g.step(1);g.draw()});
const u1=await ui();
await p.evaluate(()=>{for(let i=0;i<20;i++)g.draw()});const u2=await ui();
await p.evaluate(()=>{for(let i=0;i<40;i++)g.draw()});const u3=await ui();
const op=await p.evaluate(()=>getComputedStyle(document.querySelector('#bc')).opacity);
console.log('過場中 cine',mid.cine,'受損圖隱藏',mid.pc,'--ui',u0,'→ 結束第一格',u1.toFixed(2),'→ 20 格',u2.toFixed(2),'→ 60 格',u3.toFixed(2),'開火鍵不透明度',op);
const ok=mid.cine&&u0===0&&u1<.2&&u2>u1&&u2<1&&u3===1;console.log(ok?'ok':'FAIL',errs);await b.close();
