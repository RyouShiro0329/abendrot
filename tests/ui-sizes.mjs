import puppeteer from 'puppeteer-core';
// 介面尺寸巡檢：手機橫拿（含整頁旋轉）、手機直拿、平板、電腦，各開基地、整備、技能樹、百科、戰場、撤離面板，截圖到 /tmp/ui，並列出超出畫面或被裁掉的元素
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const VP=[['phoneL',{width:780,height:370,isMobile:true,hasTouch:true,deviceScaleFactor:2.625}],['phoneRot',{width:412,height:780,isMobile:true,hasTouch:true,deviceScaleFactor:2.625}],['phoneP',{width:412,height:780,isMobile:true,hasTouch:true,deviceScaleFactor:2.625},1],['tablet',{width:1180,height:820,isMobile:true,hasTouch:true,deviceScaleFactor:2}],['pc',{width:1366,height:768,deviceScaleFactor:1}],['pcS',{width:1024,height:600,deviceScaleFactor:1}]];
const errs=[];
for(const [n,vp,portrait] of VP){const p=await b.newPage();p.on('pageerror',e=>errs.push(n+': '+e.message));await p.setViewport(vp);
 await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);if(portrait){await p.evaluate(()=>localStorage.setItem('abendrot-wide','0'));await p.reload()}
 await new Promise(r=>setTimeout(r,2500));
 const chk=async tag=>{const r=await p.evaluate(()=>{const W=innerWidth,H=innerHeight,out=[];for(const e of document.querySelectorAll('#app button,#app canvas,#app h2,#app p')){if(!e.offsetParent&&getComputedStyle(e).position!='fixed')continue;const s=getComputedStyle(e);if(s.display=='none'||s.visibility=='hidden')continue;const r=e.getBoundingClientRect();if(!r.width||!r.height)continue;
   // 被可捲動的祖先裁掉不算（可以捲到）；直接超出視窗才算
   let sc=e.parentElement,scroll=false;while(sc&&sc.id!='app'){const o=getComputedStyle(sc);if(/(auto|scroll)/.test(o.overflowY)&&sc.scrollHeight>sc.clientHeight+2){scroll=true;break}sc=sc.parentElement}
   if(!scroll&&(r.right>W+1||r.bottom>H+1||r.left<-1||r.top<-1))out.push((e.id||e.className||e.tagName)+':'+e.textContent.slice(0,8))}return out.join(' | ')});console.log(n,tag,r||'ok')};
 const shot=async tag=>{await p.evaluate(()=>{g.mode=='hq'?g.hqDraw():g.draw()});await p.screenshot({path:`/tmp/ui/${n}-${tag}.png`});await chk(tag)};
 await p.evaluate(()=>g.hq());await p.evaluate(()=>g.step(4));await shot('hq');
 await p.evaluate(()=>document.querySelector('#hqn [data-h=mod]').click());await new Promise(r=>setTimeout(r,300));await shot('mod');
 await p.evaluate(()=>document.querySelector('#mtab [data-t=sk]').click());await new Promise(r=>setTimeout(r,300));await shot('sk');
 await p.evaluate(()=>document.querySelector('#mok').click());
 await p.evaluate(()=>document.querySelector('#hqn [data-h=set]').click());await shot('set');await p.evaluate(()=>document.querySelector('#hqn [data-h=set]').click());
 await p.evaluate(()=>document.querySelector('#hqn [data-h=who]').click());await new Promise(r=>setTimeout(r,800));await p.evaluate(()=>g.step(3));await shot('who');await p.evaluate(()=>document.querySelector('#back').click());
 await p.evaluate(()=>g.hq({h:'任務完成',n:'武裝偵察',k:3,tk:3,tm:3}));await p.evaluate(()=>g.step(2));await shot('deb');await p.evaluate(()=>document.querySelector('#debok').click());
 await p.evaluate(()=>{g.sortie(0,0);g.dropSkip();g.step(20)});await shot('field');
 await p.evaluate(()=>document.querySelector('#bb').click());await shot('bp');
 // 等級一戰區：戰術圖、本區地圖、換區過場（v0.64.0）
 await p.evaluate(()=>{document.querySelector('#bx').click();g.hq();g.step(2);g.map('b1');g.step(2);g.sortie(5,0);g.landSkip();g.step(5);document.querySelector('#mm').click()});await shot('tac');
 await p.evaluate(()=>document.querySelector('#mtg').click());await shot('secmap');
 await p.evaluate(()=>{document.querySelector('#map').click();const q=g.gates[0];g.gateGo(q);g.step(30)});await p.screenshot({path:`/tmp/ui/${n}-gate.png`});await chk('gate');
 await p.evaluate(()=>{g.step(100)});
 await p.close()}
console.log(errs);await b.close();
