// 主人 2026-12-19 兩次回報「改裝那裡點了不同部位一直出現砲擊那些聲音」：上一場有部位被打壞（含火箭莢艙、引擎、裝甲板），
// 回基地在改裝頁換裝時，只能有介面喀聲；不能播部位破壞音、爆炸，不能扣車體耐久或判定擊毀，壞掉的部位仍然是壞的
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
// 記下每個聲音的長度：介面喀聲是 0.35 秒的 click，其他（部位破壞音 2 秒多、爆炸 1.95 秒、合成低頻）都算錯
await p.evaluateOnNewDocument(()=>{window.__s=[];for(const C of [AudioBufferSourceNode,OscillatorNode]){const o=C.prototype.start;C.prototype.start=function(...a){window.__s.push({c:C.name,d:this.buffer?+this.buffer.duration.toFixed(2):0,st:new Error().stack.split('\n').slice(2,6).map(x=>x.trim()).join(' < ')});return o.apply(this,a)}}});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const CLICK=await p.evaluate(()=>{window.__s.length=0;document.querySelector('#hqn button')?.click();const s=window.__s.slice();return s.length?s[0].d:0.35});
const broke=await p.evaluate(()=>{g.hq();g.step(5);g.sb();g.map('l1n');g.step(2);g.sortie(0,1);g.landSkip();g.P.grace=0;g.step(30);const ks=Object.keys(g.P.parts).filter(k=>!/^(hull|leg|sh)/.test(k)&&k!='cannon'&&k!='gat');for(const k of ks)g.brkP(k);g.step(10);g.hq();g.step(5);return ks});
await new Promise(r=>setTimeout(r,1500));console.log('click',CLICK,'broken',broke.join(','));
await p.evaluate(()=>document.querySelector('#mod').onclick());await new Promise(r=>setTimeout(r,600));
const st0=await p.evaluate(()=>({hull:g.P.parts.hull.hp,alive:g.P.alive}));
const n=await p.evaluate(()=>document.querySelectorAll('#parts button').length);console.log('parts',n);
let bad=[],clk=0,taps=0;for(let i=0;i<n;i++){const bb=await p.$$('#parts button');await bb[i].tap();await new Promise(r=>setTimeout(r,300));
 const m=await p.$$eval('#ml button',a=>a.length);for(let j=0;j<m;j++){const x=(await p.$$('#ml button'))[j];if(!x)continue;await p.evaluate(()=>{window.__s.length=0});const en=await x.evaluate(e=>!e.disabled);await x.tap().catch(()=>{});await p.evaluate(()=>{for(let k=0;k<20;k++)g.step(1)});await new Promise(r=>setTimeout(r,250));if(en)taps++;
  const s=await p.evaluate(()=>window.__s.slice());for(const q of s){if(q.c=='AudioBufferSourceNode'&&q.d==CLICK)clk++;else bad.push(q.c+' '+q.d+' '+q.st)}}}
const st1=await p.evaluate(()=>({hull:g.P.parts.hull.hp,alive:g.P.alive,still:Object.keys(g.P.parts).filter(k=>!g.P.parts[k].alive)}));
console.log('taps',taps,'clicks',clk,'other sounds',bad.length);for(const x of bad.slice(0,8))console.log('  ',x.slice(0,240));
console.log('hull',st0.hull,'->',st1.hull,'alive',st1.alive,'still broken',st1.still.join(','));
const ok=!bad.length&&clk>0&&st1.alive&&st1.hull>=st0.hull-1e-6&&st1.still.length>0&&!errs.length;
console.log(ok?'ALL OK':'FAIL');console.log(errs);await b.close();
