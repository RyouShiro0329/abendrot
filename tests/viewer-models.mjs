import puppeteer from 'puppeteer-core';
// 模型檢視頁：清單裡每個模型都能載入、部位說明都對得到零件、無執行錯誤；每個模型四個角度＋內部截圖（/tmp/vm）
// 只看某幾個：node viewer-models.mjs h669 r667
import fs from 'fs';fs.mkdirSync('/tmp/vm',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:1200,height:800,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/viewer.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ids=await p.evaluate(()=>[...document.querySelectorAll('#sel option')].map(o=>o.value));
const want=process.argv.slice(2);console.log('models',ids.join(' '));
for(const id of ids){if(want.length&&!want.includes(id))continue;
 const r=await p.evaluate(id=>{V.load(id);const M=V.M;const keys=[...document.querySelectorAll('#list button')].map(b=>b.dataset.k);return{miss:keys.filter(k=>!M[k]),parts:Object.keys(M).length}},id);
 console.log(id,JSON.stringify(r));
 for(const[k,y,pi,d,roof]of[['a',2.4,.55,0,1],['front',0.5,.25,.8,1],['rear',3.6,.45,.9,1],['in',2.6,.9,.55,0],['in2',-.8,.6,.45,0]]){
  await p.evaluate((y,pi,d,roof)=>{V.show.roof=!!roof;V.show.earth=true;V.vis();document.querySelector('#panel').hidden=true;V.set(y,pi,d?V.dist0*d:V.dist0)},y,pi,d,roof);
  await new Promise(r=>setTimeout(r,500));await p.screenshot({path:`/tmp/vm/${id}-${k}.png`})}}
console.log(errs);await b.close();
