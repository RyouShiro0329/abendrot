// 主人 2026-12-19「為什麼他現在會自己攻擊……是我指令輸入太多他直接不斷執行」：按住副武器鍵只打一輪；主砲裝填中連點不會排隊等裝填好自己開火
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>{g.hq();g.step(2);g.setMod({back:'msl'});g.map('l1n');g.step(2);g.sortie(0,1);g.landSkip();g.P.grace=0;g.step(3)});
const c=await p.target().createCDPSession();
const st=()=>p.evaluate(()=>({ms:g.P.ms.ammo,can:g.P.slots.map(S=>S.ammo).join('/')}));
const ctr=s=>p.evaluate(s=>{const R=document.querySelector(s).getBoundingClientRect();return[R.x+R.width/2,R.y+R.height/2]},s);
const down=async(xy,id=1)=>c.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:xy[0],y:xy[1],id}]});
const up=async()=>c.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
const step=n=>p.evaluate(n=>g.step(n,1/30),n);
// 1) 按住飛彈鍵 20 秒：只能打一輪
await down(await ctr('#bm'));await step(600);await up();await step(30);
const h=await st();console.log('hold bm 20s',h,'(start 12, one salvo -> 8)');
// 2) 主砲：先開一砲，裝填中連點 5 下，之後等 10 秒看會不會自己再開
const before=await st();const bc=await ctr('#bc');
await down(bc);await step(2);await up();await step(10);const a1=await st();
for(let k=0;k<5;k++){await down(bc);await step(2);await up();await step(3)}
await step(300);const a2=await st();console.log('cannon',before,a1,a2);
const ok=h.ms==8&&a1.can.split('/')[0]==59&&a2.can.split('/')[0]==59;console.log(ok&&!errs.length?'ALL OK':'FAIL');
console.log(errs);await b.close();
