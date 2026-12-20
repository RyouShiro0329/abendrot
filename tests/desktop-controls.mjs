import assert from 'node:assert/strict';
import puppeteer from 'puppeteer-core';

const browser=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',
 args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
try{
 const page=await browser.newPage();
 const errors=[];
 page.on('pageerror',error=>errors.push(error.message));
 await page.setViewport({width:1200,height:720});
 await page.goto(process.env.GAME_URL||new URL('../abendrot-game/dev.html',import.meta.url).href,{timeout:120000});
 const step=n=>page.evaluate(n=>g.step(n),n);
 const pos=()=>page.evaluate(()=>g.P.pos.toArray());
 for(const key of ['w','a','s','d']){
  const before=await pos();
  await page.keyboard.down(key);await step(10);await page.keyboard.up(key);
  const after=await pos();
  assert.ok(Math.hypot(after[0]-before[0],after[2]-before[2])>.1,key);
 }
 await page.keyboard.press('f');
 await page.waitForFunction(()=>document.pointerLockElement!==null);
 const heading=()=>page.evaluate(()=>g.cam().quaternion.toArray());
 await step(1);const before=await heading();
 await page.mouse.move(400,200);await page.mouse.move(430,205,{steps:3});await step(1);
 assert.notDeepEqual(await heading(),before);
 const ammo=()=>page.evaluate(()=>g.P.slots.map(slot=>slot.ammo));
 const loaded=await ammo();
 await page.mouse.down({button:'left'});await page.mouse.up({button:'left'});await step(30);
 const fired=await ammo();
 assert.equal(fired[0],loaded[0]-1);assert.equal(fired[1],loaded[1]);
 await page.mouse.down({button:'right'});await step(30);
 assert.ok((await ammo())[1]<fired[1]);
 await page.keyboard.press('m');
 await page.waitForFunction(()=>!document.pointerLockElement&&!document.querySelector('#map').hidden);
 const stopped=await ammo();await step(30);assert.deepEqual(await ammo(),stopped);
 await page.mouse.up({button:'right'});await page.keyboard.press('m');
 assert.equal(await page.$eval('#map',el=>el.hidden),true);
 // 點回戰場的第一下只接手游標。
 await page.mouse.click(550,210);await page.waitForFunction(()=>document.pointerLockElement!==null);
 await step(30);assert.deepEqual(await ammo(),stopped);
 await page.keyboard.press('Escape');
 await page.waitForFunction(()=>!document.pointerLockElement);
 assert.deepEqual(errors,[]);
 console.log('WASD、滑鼠瞄準、左右臂獨立射擊、M 開關地圖、Esc 與接回游標均通過');
}finally{await browser.close()}
