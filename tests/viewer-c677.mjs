import puppeteer from 'puppeteer-core';
// 模型檢視頁（R677 側射砲廓樣品）：各尺寸版面、拿掉屋頂看內部、點部位說明（截圖 /tmp/vw）
import fs from 'fs';fs.mkdirSync('/tmp/vw',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const errs=[];
for(const[n,w,h,mob]of[['phoneL',800,360,1],['phoneP',360,760,1],['tablet',1024,768,1],['pc',1440,900,0]]){
 const p=await b.newPage();p.on('pageerror',e=>errs.push(n+' '+e.message));await p.setViewport({width:w,height:h,isMobile:!!mob,hasTouch:!!mob,deviceScaleFactor:1});
 await p.goto(new URL('../abendrot-game/viewer.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
 const ov=await p.evaluate(()=>{const R=[...document.querySelectorAll('#bar button,#ttl,#desc,#panel')].filter(e=>e.offsetParent).map(e=>e.getBoundingClientRect());return R.filter(r=>r.right>innerWidth+1||r.bottom>innerHeight+1||r.left<-1||r.top<-1).length});
 await p.screenshot({path:`/tmp/vw/${n}.png`});
 await p.evaluate(()=>{V.show.roof=false;V.vis();V.pick('car')});await new Promise(r=>setTimeout(r,2800));await p.screenshot({path:`/tmp/vw/${n}-in.png`});
 console.log(n,'overflow',ov);await p.close()}
const p=await b.newPage();await p.setViewport({width:1200,height:800,deviceScaleFactor:1});await p.goto(new URL('../abendrot-game/viewer.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
for(const[k,y,pi,d]of[['front',0.5,.25,30],['rear',3.6,.45,34],['top',2.4,1.2,34],['close',2.6,.7,16]]){await p.evaluate((y,pi,d,k)=>{V.set(y,pi,d);if(k=='close'){V.show.roof=false;V.vis()}document.querySelector('#panel').hidden=true},y,pi,d,k);await new Promise(r=>setTimeout(r,600));await p.screenshot({path:`/tmp/vw/${k}.png`})}
console.log(errs);await b.close();
