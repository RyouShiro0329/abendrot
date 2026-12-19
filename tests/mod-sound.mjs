// 主人 2026-12-19「改裝那裡點了不同部位一直出現砲擊那些聲音」：上一場有部位被打壞，回基地在改裝頁換部位不能再播部位破壞音；按鈕要有介面喀聲
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.evaluateOnNewDocument(()=>{window.__s=[];for(const C of [AudioBufferSourceNode,OscillatorNode]){const o=C.prototype.start;C.prototype.start=function(...a){window.__s.push(C.name+' '+new Error().stack.split('\n').slice(2,6).map(x=>x.trim()).join(' < '));return o.apply(this,a)}}});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>{g.hq();g.step(5);g.sb();g.map('l1n');g.step(2);g.sortie(0,1);g.landSkip();g.P.grace=0;window.__s.length=0;g.inp.y=1;g.step(300);g.inp.y=0;window.__f=window.__s.length;g.brkP('plL');g.brkP('legL');g.hq();g.step(5)});await new Promise(r=>setTimeout(r,1500));
await p.evaluate(()=>document.querySelector('#mod').onclick());await p.evaluate(()=>{window.__s.length=0});await new Promise(r=>setTimeout(r,500));
console.log('field',await p.evaluate(()=>window.__f));console.log('sanity',await p.evaluate(()=>{window.__s.length=0;const a=g.sb();return [a,window.__s.length,JSON.stringify(g.bgm())]}));const n=await p.evaluate(()=>document.querySelectorAll('#parts button').length);console.log('parts',n);
let bad=0,clk=0;for(let i=0;i<n;i++){await p.evaluate(()=>{window.__s.length=0});const bb=await p.$$('#parts button');await bb[i].tap();await p.evaluate(()=>{for(let k=0;k<20;k++)g.step(1)});await new Promise(r=>setTimeout(r,600));
 const s=await p.evaluate(()=>window.__s.slice());const mb=await p.$$('#ml button');for(const x of mb){await x.tap().catch(()=>{});await new Promise(r=>setTimeout(r,250))}const o=mb.length;const s2=await p.evaluate(()=>window.__s.slice());const tr=s2.filter(x=>x.includes("tear")).length;bad+=tr;clk+=s2.length-tr;console.log(i,o,s2.length,tr)}
console.log(!bad&&clk>0&&!errs.length?'ALL OK':'FAIL',{bad,clk});console.log(errs);await b.close();
