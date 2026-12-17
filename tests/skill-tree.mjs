import puppeteer from 'puppeteer-core';
// 技能樹：五大分支、前置條件、技術點、核心能力效果
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:2});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>{localStorage.clear();localStorage.setItem('abendrot-tp','40')});await p.reload();await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>document.querySelector('#mod').onclick());await new Promise(r=>setTimeout(r,200));
await p.evaluate(()=>document.querySelector('#mtab [data-t=sk]').click());
const st=()=>p.evaluate(()=>[document.querySelector('#sk .skh b').textContent,[...document.querySelectorAll('#sk .skn')].map(e=>e.className.replace('skn','').trim()||'-').join(',')].join(' | '));
console.log('分支數',await p.evaluate(()=>document.querySelectorAll('#sk .skb button').length),await st());
// 前置未滿：直接點核心，按鈕應停用
await p.evaluate(()=>[...document.querySelectorAll('#sk .skn')][5].click());
console.log('核心可解鎖?',await p.evaluate(()=>!document.querySelector('#sk .skd button').disabled));
const buy=async i=>{await p.evaluate(i=>[...document.querySelectorAll('#sk .skn')][i].click(),i);await p.evaluate(()=>document.querySelector('#sk .skd button')?.click())};
for(const i of[0,1,2,3,4,5])await buy(i);
console.log('火力全開',await st());
await p.screenshot({path:'sk0.png'});
// 裝甲分支
await p.evaluate(()=>[...document.querySelectorAll('#sk .skb button')][2].click());
for(const i of[0,1,2])await buy(i);
console.log('裝甲',await st());
await p.screenshot({path:'sk1.png'});
console.log(await p.evaluate(()=>localStorage.getItem('abendrot-tree')+' tp='+localStorage.getItem('abendrot-tp')));
// 改裝頁：高爆彈應已解鎖（f_he），加掛裝甲已解鎖（a_add）
await p.evaluate(()=>document.querySelector('#mtab [data-t=mod]').click());
console.log('改裝頁',await p.evaluate(()=>[...document.querySelectorAll('#ml button')].filter(b=>b.disabled).map(b=>b.textContent).join(',')));
await p.evaluate(()=>document.querySelector('#mok').onclick());
console.log('彈艙',await p.evaluate(()=>document.querySelector('#am').textContent));
// 核心：彈藥架瞄準效果存在
console.log(errs);await b.close();
