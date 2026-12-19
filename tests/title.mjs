import puppeteer from 'puppeteer-core';
import http from 'node:http';import fs from 'node:fs';import path from 'node:path';
// 標題畫面：截圖、環境音效預設開啟、自動播放與第一次操作、進基地不重播基地曲
const root=path.resolve(new URL('..',import.meta.url).pathname);
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript','.ogg':'audio/ogg','.txt':'text/plain; charset=utf-8','.webp':'image/webp','.woff2':'font/woff2'};
const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(root)||!fs.existsSync(f)||fs.statSync(f).isDirectory()){r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(0);
const port=srv.address().port;
const chrome=process.env.CHROME||'/usr/bin/google-chrome';
const gfx=['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'];
const fail=[];
const ok=(c,m)=>{console.log((c?'ok   ':'FAIL ')+m);if(!c)fail.push(m)};
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const storm=p=>p.$eval('#load audio',el=>({paused:el.paused,t:el.currentTime,pressed:document.querySelector('#stormSound').getAttribute('aria-pressed')}));

async function openTitle(b,saved){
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
 const b=await puppeteer.launch({executablePath:chrome,args:[...gfx,'--autoplay-policy=no-user-gesture-required']});
 const {p,errs}=await openTitle(b);
 await p.screenshot({path:'title.png'});
 ok(await p.$eval('#stormSound',el=>el.getAttribute('aria-pressed')==='true'),'新鮮載入時標題環境音效預設開啟');
 await p.waitForFunction(()=>{
  const storm=document.querySelector('#load audio');
  return storm&&!storm.paused&&storm.currentTime>0;
 },{timeout:8000});
 ok(true,'允許自動播放時標題環境音效載入後就開始播');
 await p.mouse.click(40,40);
 await p.waitForFunction(()=>tracks.some(a=>(a.src||'').includes('base-home')&&!a.paused&&a.currentTime>0),{timeout:8000});
 ok(true,'第一次操作後基地曲開始播');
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
 ok(after.stormGone,'離開標題後環境音效節點已移除');
 await p.evaluate(()=>document.querySelector('#hqn [data-h=set]').click());
 await sleep(200);
 ok(await p.evaluate(()=>document.querySelector('#setb button[data-k=snd][aria-pressed=true]')?.textContent=='開'),'設定頁音效預設為開');
 ok(errs.length==0,'標題畫面沒有執行錯誤');
 if(errs.length)console.log(errs);
 await p.close();
 await b.close();
}

{
 const b=await puppeteer.launch({executablePath:chrome,args:[...gfx,'--autoplay-policy=user-gesture-required']});
 {
  const {p,errs}=await openTitle(b);
  const idle=await storm(p);
  ok(idle.pressed==='true'&&idle.paused,'擋住自動播放時標題環境音效先保持靜音、按鈕仍顯示開');
  await p.mouse.click(40,40);
  await p.waitForFunction(()=>{
   const a=document.querySelector('#load audio');
   return a&&!a.paused&&a.currentTime>0;
  },{timeout:8000});
  ok(true,'擋住自動播放時第一次點標題畫面就開始播環境音效');
  ok(errs.length==0,'第一次點擊後標題畫面沒有執行錯誤');
  await p.close();
 }
 {
  const {p,errs}=await openTitle(b);
  await p.keyboard.press('Space');
  await p.waitForFunction(()=>{
   const a=document.querySelector('#load audio');
   return a&&!a.paused&&a.currentTime>0;
  },{timeout:8000});
  ok(true,'擋住自動播放時第一次按鍵就開始播環境音效');
  ok(errs.length==0,'第一次按鍵後標題畫面沒有執行錯誤');
  await p.close();
 }
 {
  const {p,errs}=await openTitle(b);
  await p.click('#stormSound');
  await sleep(400);
  let s=await storm(p);
  ok(s.pressed==='true'&&!s.paused&&s.t>0,'環境音效尚未出聲時第一次按按鈕會開始播、維持開啟');
  await p.click('#stormSound');
  await sleep(250);
  s=await storm(p);
  ok(s.pressed==='false'&&s.paused,'再按一次環境音效鈕會關閉並靜音');
  await p.mouse.click(40,40);
  await p.keyboard.press('Space');
  await sleep(400);
  s=await storm(p);
  ok(s.pressed==='false'&&s.paused,'手動關閉後之後的點擊與按鍵不會自己打開環境音效');
  ok(errs.length==0,'環境音效開關操作沒有執行錯誤');
  await p.close();
 }
 {
  const {p,errs}=await openTitle(b,{snd:0,vol:1,mus:1});
  ok(await p.$eval('#stormSound',el=>el.getAttribute('aria-pressed')==='false'),'設定裡關過音效時標題環境音效維持關閉');
  await p.mouse.click(40,40);await p.keyboard.press('Space');await sleep(500);
  ok(await p.$eval('#load audio',el=>el.paused),'關過音效時第一次操作也不播標題環境音效');
  ok(errs.length==0,'關閉音效的標題畫面沒有執行錯誤');
  await p.close();
 }
 await b.close();
}

console.log(fail.length?fail:'ALL OK');
srv.close();
if(fail.length)process.exit(1);
