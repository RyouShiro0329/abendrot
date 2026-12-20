import assert from 'node:assert/strict';
import puppeteer from 'puppeteer-core';

const browser=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',
 args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
try {
 const page=await browser.newPage();
 for(const [width,height] of [[800,360],[360,800],[1024,768],[1366,768]]){
  await page.setViewport({width,height,isMobile:width<=800,hasTouch:width<=800});
  await page.goto(process.env.GAME_URL||new URL('../abendrot-game/dev.html',import.meta.url).href,{timeout:120000});
  await page.waitForFunction(()=>window.g?.P);
  const sizes=await page.evaluate(()=>{
   g.setFree(true);
   const ring=document.querySelector('#xh i');
   const size=()=>{g.step(1,0);return ring.getBoundingClientRect().width};
   const rest=size();
   g.P.rcl=4;
   const recoil=size();
   g.P.rcl=0;
   const settled=size();
   document.querySelector('#bg').classList.add('on');
   const left=size();
   document.querySelector('#bg').classList.remove('on');
   size();
   return {rest,recoil,settled,left};
  });
  assert.ok(sizes.rest>0&&sizes.recoil>sizes.rest,JSON.stringify(sizes));
  assert.equal(sizes.rest,sizes.settled);
  assert.ok(sizes.left>sizes.rest);
  const centered=await page.evaluate(()=>{
   document.querySelector('#shb').click();
   g.step(20);
   const ring=document.querySelector('#xh i').getBoundingClientRect();
   const app=document.querySelector('#app').getBoundingClientRect();
   return Math.abs(ring.left+ring.right-app.left-app.right)<2 &&
    Math.abs(ring.top+ring.bottom-app.top-app.bottom)<2;
  });
  assert.ok(centered,'換肩後散布圈應留在畫面中央');
  if(process.env.SHOT_DIR){
   await page.evaluate(()=>{g.draw()});
   await page.screenshot({path:process.env.SHOT_DIR+'/spread-'+width+'.png'});
  }
  await page.evaluate(()=>g.setFree(false));
  assert.equal(await page.$eval('#xh',el=>el.hidden),true);
  console.log(width,height,sizes);
 }
}finally{await browser.close()}
