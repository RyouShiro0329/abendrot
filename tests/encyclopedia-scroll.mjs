import puppeteer from 'puppeteer-core';
// 百科：點清單裡的單位，清單不能被拉回最上面（主人 2026-12-19「每次點了頁面就被強制拉回最一開始的地方」）
// 手機橫拿、直拿、電腦三種尺寸：先把說明欄捲到底，再點一個清單下方的單位，捲動位置要保留；換篩選（世代、類型）才回到最上面
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const fail=[];
for(const [W,H,n] of [[800,360,'手機橫拿'],[360,760,'手機直拿'],[1280,720,'電腦']]){
 const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
 await p.setViewport({width:W,height:H,isMobile:W<1000,hasTouch:W<1000,deviceScaleFactor:1});
 await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
 await p.evaluate(()=>{g.stage(true,'e');g.step(2)});
 const r=await p.evaluate(()=>{const I=document.querySelector('#info'),res=[];
  I.scrollTop=1e5;const top0=I.scrollTop,max=I.scrollHeight-I.clientHeight;
  const bs=[...document.querySelectorAll('#who button[data-w]')],last=bs[bs.length-1],mid=bs[bs.length-3];
  last.click();g.step(1);res.push(['點最後一個',top0,I.scrollTop,g.show.who==last.dataset.w]);
  mid.click();g.step(1);res.push(['再點倒數第三個',top0,I.scrollTop,g.show.who==mid.dataset.w]);
  const pressed=document.querySelector('#who button[aria-pressed=true]');res.push(['選中的那顆有標示',!!pressed&&pressed.dataset.w==mid.dataset.w]);
  document.querySelectorAll('#wf1 button')[3]?.click();res.push(['換世代篩選回到最上面',I.scrollTop]);
  return{max,res}});
 const ok=r.max<=0||r.res[0][2]==r.res[0][1]&&r.res[1][2]==r.res[1][1]&&r.res[0][3]&&r.res[1][3]&&r.res[2][1]&&r.res[3][1]==0;
 if(!ok||errs.length)fail.push(n);
 console.log(n,'可捲動',r.max,JSON.stringify(r.res),ok?'ok':'FAIL',errs);await p.screenshot({path:`/tmp/encs_${W}x${H}.png`});await p.close()}
console.log(fail.length?'FAILED '+fail.join('、'):'ALL OK');await b.close();
