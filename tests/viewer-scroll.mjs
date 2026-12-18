import puppeteer from 'puppeteer-core';
// 模型檢視頁：手機橫拿、直拿按「橫向全螢幕」（整頁轉 90 度）時，右側部位清單用手指拖得動，輕點仍能選部位
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const errs=[];
for(const[n,w,h,rot]of[['phoneL',800,360,0],['phoneP-rot',360,760,1],['phoneP',360,760,0]]){
 const p=await b.newPage();p.on('pageerror',e=>errs.push(n+' '+e.message));await p.setViewport({width:w,height:h,isMobile:true,hasTouch:true,deviceScaleFactor:1});
 await p.goto(new URL('../abendrot-game/viewer.html#h669',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
 if(rot){await p.tap('#bfull');await new Promise(r=>setTimeout(r,1200))}
 const L=await p.evaluate(()=>{const l=document.querySelector('#list');const r=l.getBoundingClientRect();return{x:r.x+r.width/2,y:r.y+r.height/2,w:r.width,h:r.height,sh:l.scrollHeight,ch:l.clientHeight}});
 // 沿清單的「上下」方向拖（轉 90 度時清單的上下＝螢幕的左右）
 const[dx,dy]=rot?[60,0]:[0,-60];
 await p.touchscreen.touchStart(L.x,L.y);for(let i=1;i<=8;i++)await p.touchscreen.touchMove(L.x+dx*i/8,L.y+dy*i/8);await p.touchscreen.touchEnd();
 await new Promise(r=>setTimeout(r,800));
 const st=await p.evaluate(()=>document.querySelector('#list').scrollTop);
 const b0=await p.evaluate(()=>{const l=document.querySelector('#list').getBoundingClientRect();const e=[...document.querySelectorAll('#list button')].map(x=>x.getBoundingClientRect()).find(r=>r.top>=l.top&&r.bottom<=l.bottom&&r.left>=l.left&&r.right<=l.right);return[e.x+e.width/2,e.y+e.height/2]});
 await p.touchscreen.tap(b0[0],b0[1]);await new Promise(r=>setTimeout(r,300));
 const picked=await p.evaluate(()=>!document.querySelector('#desc').hidden);
 console.log(n,'list',L.ch+'/'+L.sh,'scrollTop',st,'tap picks',picked);await p.close()}
console.log(errs);await b.close();
