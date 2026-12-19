import puppeteer from 'puppeteer-core';
// 戰術圖（主人 2026-12-19「戰術地圖常常點了之後就被瞬間關掉」）：觸控輕點小地圖、走路中點、手指抖一下，戰術圖都要留著；之後再點一下戰術圖才關掉
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
let bad=0;for(const[W,H] of[[800,360],[360,760]]){const p=await b.newPage();await p.setViewport({width:W,height:H,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>{g.hq();g.step(2);g.map('l1n');g.step(2);g.sortie(0,1);g.landSkip();g.step(5)});
const r=await p.evaluate(()=>{const e=document.querySelector('#mm').getBoundingClientRect();return[e.x+e.width/2,e.y+e.height/2]});
const res=[];
// 1 一般輕點
await p.touchscreen.tap(r[0],r[1]);await new Promise(x=>setTimeout(x,400));res.push(['tap',await p.evaluate(()=>document.querySelector('#map').hidden)]);
await p.evaluate(()=>{document.querySelector('#map').hidden=true});
// 2 走路時（搖桿按住）點小地圖
const st=await p.evaluate(()=>{const e=document.querySelector('#st').getBoundingClientRect();return[e.x+e.width/2,e.y+e.height/2]});
const c=await p.createCDPSession();
const tp=(type,pts)=>c.send('Input.dispatchTouchEvent',{type,touchPoints:pts});
await tp('touchStart',[{x:st[0],y:st[1],id:1}]);await tp('touchMove',[{x:st[0],y:st[1]-30,id:1}]);
for(let i=0;i<5;i++){await p.evaluate(()=>g.step(1))}
await tp('touchStart',[{x:st[0],y:st[1]-30,id:1},{x:r[0],y:r[1],id:2}]);await tp('touchEnd',[{x:st[0],y:st[1]-30,id:1}]);
await new Promise(x=>setTimeout(x,300));res.push(['walk+tap',await p.evaluate(()=>document.querySelector('#map').hidden)]);
await tp('touchEnd',[]);await new Promise(x=>setTimeout(x,300));res.push(['after release',await p.evaluate(()=>document.querySelector('#map').hidden)]);
// 3 點開後手指稍微移動再放開
await p.evaluate(()=>{document.querySelector('#map').hidden=true});
await tp('touchStart',[{x:r[0],y:r[1],id:3}]);await tp('touchMove',[{x:r[0]+6,y:r[1]+4,id:3}]);await tp('touchEnd',[]);await new Promise(x=>setTimeout(x,300));res.push(['tap jitter',await p.evaluate(()=>document.querySelector('#map').hidden)]);
await p.touchscreen.tap(W/2,H/2);await new Promise(x=>setTimeout(x,300));res.push(['tap map closes',await p.evaluate(()=>document.querySelector('#map').hidden)]);
const ok=res[0][1]===false&&res[1][1]===false&&res[2][1]===false&&res[3][1]===false&&res[4][1]===true;if(!ok)bad++;console.log(W,H,JSON.stringify(res),ok?'ok':'FAIL');await p.close()}
console.log(bad?'FAILED':'ALL OK');await b.close();
