import puppeteer from 'puppeteer-core';
import http from 'node:http';import fs from 'node:fs';import path from 'node:path';
// 標題畫面：截圖、環境音效預設開啟、進基地不重播基地曲
const root=path.resolve(new URL('..',import.meta.url).pathname);
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript','.ogg':'audio/ogg','.txt':'text/plain; charset=utf-8','.webp':'image/webp','.woff2':'font/woff2'};
const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(root)||!fs.existsSync(f)||fs.statSync(f).isDirectory()){r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(0);
const port=srv.address().port;
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--autoplay-policy=no-user-gesture-required','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const fail=[];
const ok=(c,m)=>{console.log((c?'ok   ':'FAIL ')+m);if(!c)fail.push(m)};
const sleep=ms=>new Promise(r=>setTimeout(r,ms));

async function openTitle(saved){
 const p=await b.newPage();
 const errs=[];p.on('pageerror',e=>errs.push(e.message));
 await p.evaluateOnNewDocument(s=>{
  window.tracks=[];
  window.Audio=new Proxy(Audio,{construct(C,args){const a=new C(...args);tracks.push(a);return a}});
  try{if(s)localStorage.setItem('abendrot-set',JSON.stringify(s));
  else localStorage.removeItem('abendrot-set')}catch(e){}
 },saved||null);
 await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
 await p.goto(`http://127.0.0.1:${port}/abendrot-game/index.html`);
 await p.waitForSelector('#load.ok');
 await sleep(800);
 return {p,errs};
}

{
 const {p,errs}=await openTitle();
 await p.screenshot({path:'title.png'});
 ok(await p.$eval('#stormSound',el=>el.getAttribute('aria-pressed')==='true'),'新鮮載入時標題環境音效預設開啟');
 await p.mouse.click(40,40);
 await p.waitForFunction(()=>{
  const storm=document.querySelector('#load audio');
  return storm&&!storm.paused&&storm.currentTime>0&&tracks.some(a=>(a.src||'').includes('base-home')&&!a.paused&&a.currentTime>0);
 },{timeout:8000});
 ok(true,'第一次操作後標題環境音效與基地曲開始播');
 await sleep(600);
 const before=await p.evaluate(()=>tracks.find(a=>(a.src||'').includes('base-home')).currentTime);
 await p.click('#g2');
 await p.waitForFunction(()=>!document.querySelector('#load')&&!document.querySelector('#hq').hidden);
 await sleep(400);
 const after=await p.evaluate(()=>{
  const a=tracks.find(x=>(x.src||'').includes('base-home'));
  return {t:a.currentTime,paused:a.paused,stormGone:!document.querySelector('#load audio')};
 });
 ok(!after.paused&&after.t+0.04>=before,'標題進基地後基地曲接著播、不重頭');
 await p.evaluate(()=>document.querySelector('#hqn [data-h=set]').click());
 await sleep(200);
 ok(await p.evaluate(()=>document.querySelector('#setb button[data-k=snd][aria-pressed=true]')?.textContent=='開'),'設定頁音效預設為開');
 ok(errs.length==0,'標題畫面沒有執行錯誤');
 if(errs.length)console.log(errs);
 await p.close();
}

{
 const {p,errs}=await openTitle({snd:0,vol:1,mus:1});
 ok(await p.$eval('#stormSound',el=>el.getAttribute('aria-pressed')==='false'),'設定裡關過音效時標題環境音效維持關閉');
 await p.mouse.click(40,40);await sleep(500);
 ok(await p.$eval('#load audio',el=>el.paused),'關過音效時第一次操作也不播標題環境音效');
 ok(errs.length==0,'關閉音效的標題畫面沒有執行錯誤');
 await p.close();
}

console.log(fail.length?fail:'ALL OK');
srv.close();await b.close();
if(fail.length)process.exit(1);
