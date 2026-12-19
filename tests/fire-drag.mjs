import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>localStorage.clear());await p.reload();await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>{g.hq();g.step(2);g.map('l1n');g.sortie(0,1);g.landSkip();g.P.grace=0;const T=g.foes.find(f=>f.alive&&f.name=='Grabwächter')||g.foes.find(f=>f.alive);for(const f of g.foes)if(f!==T){f.alive=false;f.root.visible=false}g.P.pos.set(T.pos.x+25,0,T.pos.z-15);window.T=T;g.step(60);g.foe=T});
const r=await p.evaluate(()=>{const e=document.querySelector('#bc').getBoundingClientRect();return [e.x+e.width/2,e.y+e.height/2]});
const am=()=>p.evaluate(()=>g.P.slots[0].ammo);const st=n=>p.evaluate(n=>g.step(n),n);
const ts=p.touchscreen;
const a0=await am();console.log('start',a0);if(a0!==60)errs.push('start ammo '+a0);
// 1 tap
await ts.touchStart(r[0],r[1]);await st(3);await ts.touchEnd();await st(60);console.log('tap',await am());
// 2 drag and release away
await ts.touchStart(r[0],r[1]);for(let i=1;i<=6;i++){await ts.touchMove(r[0]-i*12,r[1]);await st(2)}await p.screenshot({path:'dr_on.png'});const hold=await am();await ts.touchEnd();await st(60);console.log('drag held',hold,'released',await am());
// 3 drag and come back
await ts.touchStart(r[0],r[1]);for(let i=1;i<=6;i++){await ts.touchMove(r[0]-i*12,r[1]);await st(2)}for(let i=5;i>=0;i--){await ts.touchMove(r[0]-i*12,r[1]);await st(1)}
const cls=await p.evaluate(()=>{window._ev=[];const b=document.querySelector('#bc');for(const t of ['pointerup','pointercancel','click','pointerdown'])b.addEventListener(t,e=>_ev.push(t+':'+g.P.slots[0].want+':'+g.P.slots[0].ammo),true);return b.className});await p.screenshot({path:'dr_cx.png'});await ts.touchEnd();console.log('imm',await p.evaluate(()=>[...document.querySelectorAll('#lab b')].map(e=>e.textContent).join(',')+' want '+g.P.slots.map(S=>S.want)));await st(60);console.log('cancel cls',cls,'after',await am(),await p.evaluate(()=>[...document.querySelectorAll('#lab b')].map(e=>e.textContent).join(',')));
console.log(await p.evaluate(()=>_ev.join(' ')),errs);await b.close();
