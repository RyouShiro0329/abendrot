import puppeteer from 'puppeteer-core';
import http from 'node:http';import fs from 'node:fs';import path from 'node:path';
// 背景音樂：標題／基地循環、分頁不重播、出擊交叉淡化、勝利返回音、全滅戰敗不播運輸機、音樂音量
const root=path.resolve(new URL('..',import.meta.url).pathname);
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript','.ogg':'audio/ogg','.txt':'text/plain; charset=utf-8'};
const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(root)||!fs.existsSync(f)||fs.statSync(f).isDirectory()){r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(0);
const port=srv.address().port;
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--autoplay-policy=no-user-gesture-required','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));p.on('response',r=>{if(r.status()>=400&&!r.url().endsWith('/favicon.ico'))errs.push(r.status()+' '+r.url())});
p.on('console',m=>{if(m.type()=='error'&&!m.text().includes('Failed to load resource'))errs.push('console: '+m.text().slice(0,180))});
await p.setViewport({width:900,height:420});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const ok=(c,m)=>{console.log((c?'ok   ':'FAIL ')+m);if(!c)fail.push(m)};
const fail=[];
const bgm=()=>p.evaluate(()=>g.bgm());
const click=sel=>p.evaluate(s=>document.querySelector(s).click(),sel);

await p.goto(`http://127.0.0.1:${port}/abendrot-game/dev.html`);await sleep(2500);
await p.evaluate(()=>{g.hq();g.sb()});await sleep(600);
let s=await bgm();
ok(s.unlocked&&s.want=='base'&&s.base&&!s.base.paused,'基地開始播基地曲');
ok(s.base&&/base-home\.ogg/.test(s.base.src),'基地曲檔名正確');
const t0=s.base.t;await sleep(700);s=await bgm();
ok(s.base.t>t0+0.3,'基地曲持續前進');

let last=s.base.t;
const keep=async(name)=>{
 await sleep(220);s=await bgm();
 ok(s.want=='base'&&s.base&&!s.base.paused,name+' 仍播基地曲');
 ok(s.base.t+0.04>=last,name+' 沒有重頭或倒退');
 ok(s.base.g>0.7,name+' 沒有淡出再淡入');
 last=s.base.t;
};
await click('#hqn [data-h=sortie]');await keep('出擊準備');
await click('#hqn [data-h=mp]');await keep('連線大廳');
await click('#hqn [data-h=mod]');await keep('整備改裝');
await click('#mtab [data-t=sk]');await keep('整備裡的技能樹分頁');
await click('#mtab [data-t=mod]');await keep('整備裡的改裝分頁');
await click('#mok');await keep('離開整備');
await click('#hqn [data-h=sk]');await keep('技能樹');
await click('#mok');await keep('離開技能樹');
await click('#hqn [data-h=who]');await keep('戰地百科');
await click('#back');await keep('離開百科');
await click('#hqn [data-h=set]');await keep('系統設定');
ok(s.base.t>t0+0.8,'各基地分頁切換後基地曲進度仍持續前進');
const hasMus=await p.evaluate(()=>[...document.querySelectorAll('#setb button[data-k=mus]')].map(b=>b.textContent).join(','));
ok(hasMus.includes('音樂')||hasMus=='關,25%,50%,75%,100%','設定頁有音樂音量');
ok(await p.evaluate(()=>document.querySelector('#setb').textContent.includes('音樂音量')),'設定頁看得到「音樂音量」');
ok(await p.evaluate(()=>document.querySelector('#setb button[data-k=snd][aria-pressed=true]')?.textContent=='開'),'設定頁音效預設為開');
await p.evaluate(()=>{const b=[...document.querySelectorAll('#setb button[data-k=mus]')].find(x=>x.textContent=='50%');b.click()});
s=await bgm();ok(s.base.t>=last-0.05&&s.mus==0.5,'音樂音量調到 50% 立即套用且不重播');
last=s.base.t;
await p.evaluate(()=>document.querySelector('#setsv').click());
ok(await p.evaluate(()=>JSON.parse(localStorage.getItem('abendrot-set')||'{}').mus==0.5),'音樂音量寫入設定儲存');
await p.evaluate(()=>document.querySelector('#setx').click());await keep('關閉設定');
ok(last>t0+0.8,'基地分頁切換後基地曲仍未重頭');
const preSortieT=last;

await p.evaluate(()=>{g.map('l1n');g.sortie(0,0);g.step(210)});
ok((await bgm()).want==='none','登陸艇接近岸邊時保留海浪與砲聲');
await p.evaluate(()=>g.step(18));
s=await bgm();
ok(s.want==='combat','開始放下跳板時進戰鬥曲');
ok(s.combat&&s.combat.t<1.2,'離開基地進入戰鬥曲時從頭播');
await p.evaluate(()=>g.landSkip());await sleep(900);
s=await bgm();
ok(s.want=='combat'&&s.combat&&!s.combat.paused,'出擊後改播戰場曲');
ok(s.combat&&/combat\.ogg/.test(s.combat.src),'戰場曲檔名正確');
await sleep(1600);s=await bgm();
ok(s.combat.g>0.8,'戰場曲已淡入');
ok(!s.base||s.base.paused||s.base.g<0.2,'基地曲已淡出');

// 勝利：戰報回基地時播運輸機音，並回到基地曲
await p.evaluate(()=>{g.msn.done=true;g.msn.fail='';g.rest0()});await sleep(500);
s=await bgm();
ok(s.want=='base','勝利返回後要播基地曲');
ok(s.base&&s.base.t<preSortieT&&s.base.t<1.5,'從戰場回基地時基地曲從頭播，不接出擊前進度');
ok(s.win&&!s.win.paused,'勝利返回有播運輸機過場音');
await sleep(1600);s=await bgm();
ok(s.base&&s.base.g>0.7,'勝利返回後基地曲淡入');
last=s.base.t;
ok(await p.evaluate(()=>!document.querySelector('#deb').hidden),'勝利返回出現戰報');
await click('#debok');await keep('戰報確認回基地');
await sleep(9000);
s=await bgm();ok(!s.win||s.win.paused,'勝利過場音播完會停');

// 單人全滅：戰敗畫面改播基地曲，返回基地不播運輸機、也不重頭
await p.evaluate(()=>{g.sortie(0,0);g.landSkip();g.sb()});await sleep(800);
s=await bgm();ok(s.want==='combat'&&s.combat.t<1.7,'略過過場立即從頭播戰鬥曲');
await p.evaluate(()=>{g.kill(g.P)});
await p.waitForFunction(()=>!document.querySelector('#over').hidden,{timeout:4000});
ok(await p.evaluate(()=>!document.querySelector('#over').hidden),'單人座機被擊毀出現戰敗畫面');
s=await bgm();ok(s.want=='base','全滅戰敗改播基地曲');
ok(s.base&&s.base.t<1.2,'全滅戰敗切回基地曲時從頭播');
await sleep(500);s=await bgm();const defeatT=s.base.t;
await p.evaluate(()=>document.querySelector('#again').click());await sleep(400);
s=await bgm();
ok(s.want=='base'&&s.base&&!s.base.paused&&s.base.t+0.04>=defeatT,'戰敗返回基地後基地曲繼續播');
ok(!s.win||s.win.paused,'戰敗返回不播運輸機過場音');

ok(errs.length==0,'沒有執行錯誤');
console.log(errs);console.log(fail.length?fail:'ALL OK');
srv.close();await b.close();
if(fail.length)process.exit(1);
