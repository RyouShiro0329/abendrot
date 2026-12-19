import puppeteer from 'puppeteer-core';
import http from 'node:http';import fs from 'node:fs';import path from 'node:path';
// 連線合作（?net=bc：同一個瀏覽器的分頁互連，不連正式 Firebase）：開房、加入、全隊出擊、敵人配置一致、隊員打敵人由隊長結算、敵人打隊員、隊長撤離全隊結算
// 用法：node mp-coop.mjs [人數 2～4]（預設 2）
const N=+(process.argv[2]||2);
const root=path.resolve(new URL('..',import.meta.url).pathname);
const srv=http.createServer((q,r)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(root)||!fs.existsSync(f)){r.writeHead(404);r.end();return}r.writeHead(200,{'content-type':f.endsWith('.html')?'text/html; charset=utf-8':'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(0);
const port=srv.address().port,url=`http://127.0.0.1:${port}/abendrot-game/dev.html?net=bc`;
const b=await puppeteer.launch({protocolTimeout:600000,executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-background-timer-throttling','--disable-renderer-backgrounding','--disable-backgrounding-occluded-windows']});
const errs=[],fail=[];const ok=(c,m)=>{if(!c)fail.push(m);console.log((c?'ok   ':'FAIL ')+m)};
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const P=[];for(let i=0;i<N;i++){const p=await b.newPage();p.on('pageerror',e=>errs.push(i+': '+e.message));p.on('console',m=>{if(m.type()=='error'&&!m.text().includes('Failed to load resource'))errs.push(i+' console: '+m.text().slice(0,200))});await p.setViewport({width:800,height:360,deviceScaleFactor:1});await p.goto(url);P.push(p)}
await sleep(3000);console.log('loaded');
for(const p of P)await p.evaluate(()=>{g.hq();g.step(3)});
const [H,...C]=P;
const clk=(p,s)=>p.evaluate(s=>document.querySelector(s).click(),s);
const shot=async(p,n)=>{await p.bringToFront();await p.screenshot({path:n})};
const until=async(p,f,ms=15000,a)=>{const t0=Date.now();while(Date.now()-t0<ms){if(await p.evaluate(f,a))return true;await sleep(200)}return false};
// 開房
await clk(H,'#hqn button[data-h=mp]');await clk(H,'#mpo');
ok(await until(H,()=>!!g.MP.net),'隊長開房');
const code=await H.evaluate(()=>g.MP.net.code);console.log('房號',code);
for(const p of C){await clk(p,'#hqn button[data-h=mp]');for(const d of code)await clk(p,`.kp button[data-k="${d}"]`);await clk(p,'#mpj')}
for(const [i,p] of C.entries())ok(await until(p,()=>g.MP.ok),`隊員 ${i+2} 加入`);
ok(await until(H,n=>g.MP.roster.length==n,15000,N),'名單人數');
ok(await H.evaluate(n=>g.MP.roster.length==n,N),`隊長名單 ${N} 人`);
ok(await H.evaluate(()=>document.querySelectorAll('#hqr .bay').length===4),'指揮室有四個機位');
await clk(C[0],'#briefing');
ok(await until(H,()=>!!document.querySelector('#hqr .bay .ready')),'隊長看見隊員已準備');
await shot(H,'mp_room_host.png');await shot(C[0],'mp_room_crew.png');
await clk(C[0],'#briefing');
ok(await until(H,()=>!document.querySelector('#hqr .bay .ready')),'隊員取消準備');
// 隊長換登陸點，隊員跟著變；隊員的出擊鈕鎖住
await H.evaluate(()=>{document.querySelector('#briefing').click();document.querySelectorAll('#hqz button')[1].click()});
ok(await until(C[0],()=>g.dzI==1||document.querySelector('#hqz button[aria-pressed=true]')?.textContent==document.querySelectorAll('#hqz button')[1].textContent),'登陸點同步');
ok(await C[0].evaluate(()=>{document.querySelector('#hqn button[data-h=sortie]').click();const g0=document.querySelector('#go');return g0.disabled&&g0.textContent.includes('隊長')}),'隊員出擊鈕鎖住');
await shot(C[0],'mp_crew_sortie.png');
// 出擊
await H.evaluate(()=>document.querySelector('#go').click());
for(const [i,p] of C.entries())ok(await until(p,()=>g.mode=='field'),`隊員 ${i+2} 一起出擊`);
for(const [i,p] of P.entries())ok(await p.evaluate(()=>g.landS?1+g.landS.cs.length:0)==N,`登陸艇 ${N} 艘（第 ${i+1} 人的畫面）`);
for(const p of P)await p.evaluate(()=>{if(g.landS)g.landSkip();if(g.dropS)g.dropSkip()});
// 同場兩人同時確認唯一一次轟炸，房主必須只接受一次。
await Promise.all([H,C[0]].map(p=>p.evaluate(()=>{
 document.querySelector('#mm').click()
 document.querySelector('[data-order=bomb]').click()
 const canvas=document.querySelector('#mbig'),e=new MouseEvent('click',{bubbles:true})
 Object.defineProperties(e,{offsetX:{value:135*canvas.clientWidth/canvas.width},offsetY:{value:330*canvas.clientHeight/canvas.height}})
 canvas.dispatchEvent(e)
 document.querySelector('#dispatch').click()
})))
for(const p of P){
 await clk(p,'#mm')
 ok(await until(p,()=>document.querySelector('[data-order=bomb]').textContent==='轟炸 0/1'),'隊伍共用最後一次轟炸')
 await clk(p,'#map')
}
const sig=()=>g.foes.map(M=>M.nid+(M.eid||M.kind)+Math.round(M.pos.x)+','+Math.round(M.pos.z)).join('|');
const s0=await H.evaluate(sig);for(const [i,p] of C.entries())ok(await p.evaluate(sig)==s0,`敵人配置一致（隊員 ${i+2}，${s0.split('|').length} 個）`);
ok(await H.evaluate(n=>g.mechs().length==n-1,N),'隊長畫面有隊友座機');
ok(await C[0].evaluate(n=>g.mechs().length==n-1,N),'隊員畫面有隊友座機');
const run=async(n,dt=1/30)=>{for(let k=0;k<n;k++){for(const p of P)await p.evaluate(dt=>g.step(3,dt),dt);await sleep(15)}};
await run(20);
// 隊員走動，隊長畫面的代理座機跟上
await C[0].evaluate(()=>{g.inp.y=1});await run(30);await C[0].evaluate(()=>{g.inp.y=0});await run(10);
const cp=await C[0].evaluate(()=>[g.P.pos.x,g.P.pos.z]);
const hp_=await H.evaluate(id=>{const R=g.MP.R.get(id);return R&&[R.M.pos.x,R.M.pos.z]},await C[0].evaluate(()=>g.MP.net.me));
ok(hp_&&Math.hypot(cp[0]-hp_[0],cp[1]-hp_[1])<2,`隊員位置同步（差 ${hp_?Math.hypot(cp[0]-hp_[0],cp[1]-hp_[1]).toFixed(2):'?'} 公尺）`);
await H.evaluate(()=>g.draw());await shot(H,'mp_field_host.png');
await C[0].evaluate(()=>g.draw());await shot(C[0],'mp_field_crew.png');
// 隊員打一個敵人：隊長結算、擊毀同步
const tg=await H.evaluate(()=>{const M=g.foes.filter(M=>M.alive&&M.kind!='e'&&M.kind!='z'&&!M.air&&M.mobile).sort((a,b)=>a.pos.z-b.pos.z)[0]||g.foes.find(M=>M.alive);return M.nid});
const hp0=await H.evaluate(n=>{const M=g.MP.NID.get(n);return M.parts.hull.hp},tg);
await C[0].evaluate(n=>{const M=g.MP.NID.get(n);g.P.pos.set(M.pos.x-14,g.P.pos.y,M.pos.z-14);g.P.grace=1e9},tg);
await run(5);
let killed=false;
for(let k=0;k<100&&!killed;k++){await C[0].evaluate(n=>{const M=g.MP.NID.get(n);if(!M.alive)return;const t=M.parts.hull.mesh.getWorldPosition(M.pos.clone());const f=g.P.pos.clone();f.y+=3;f.add(t.clone().sub(f).normalize().multiplyScalar(2));g.fxt('shoot',f,t)},tg);await run(2);killed=!await H.evaluate(n=>g.MP.NID.get(n).alive,tg)}
const hp1=await H.evaluate(n=>{const M=g.MP.NID.get(n);return M.alive?M.parts.hull.hp:0},tg);
ok(hp1<hp0,`隊員命中由隊長結算（車體 ${Math.round(hp0)} → ${Math.round(hp1)}）`);
ok(killed,'隊員打到隊長畫面擊毀');
await run(5);
console.log('目標',await C[0].evaluate(n=>{const M=g.MP.NID.get(n);return [M.kind,M.eid,M.alive,M.parts.hull.hp,M.parts.hull.alive]},tg));ok(await C[0].evaluate(n=>!g.MP.NID.get(n).alive,tg),'隊員畫面也擊毀');
// 敵人打隊員：隊員站到交戰中的敵人前面（隊長留在登陸點），隊員自己的耐久要掉
const hit0=await C[0].evaluate(()=>{let s=0;for(const k in g.P.parts)s+=g.P.parts[k].hp;g.P.grace=0;return s});
const near=await H.evaluate(()=>{const M=g.foes.filter(M=>M.alive&&M.kind=='e'&&(M.eid=='fmg'||M.eid=='r667')).sort((a,b)=>a.pos.z-b.pos.z)[0];return M&&[M.pos.x+Math.sin(M.yaw)*28,M.pos.z+Math.cos(M.yaw)*28,M.eid]});
console.log('敵人',near);
await C[0].evaluate(q=>{g.P.pos.set(q[0],g.P.pos.y,q[1])},near);
for(let k=0;k<40;k++){await run(3);const d=await C[0].evaluate(h=>{let s=0;for(const k in g.P.parts)s+=g.P.parts[k].hp;return h-s},hit0);if(d>5)break}
const hit1=await C[0].evaluate(()=>{let s=0;for(const k in g.P.parts)s+=g.P.parts[k].hp;return s});
ok(hit1<hit0,`敵人打中隊員（總耐久 ${Math.round(hit0)} → ${Math.round(hit1)}）`);
// 觀戰：隊長機被擊毀 → 觀戰隊員；隊員撤離 → 全隊回基地
await H.evaluate(()=>{g.P.grace=0;g.kill(g.P,false)});await sleep(2200);await run(10);
ok(await H.evaluate(()=>!!g.spec&&!document.querySelector('#spec').hidden),'隊長陣亡後觀戰隊員');
await H.evaluate(()=>g.draw());await shot(H,'mp_spec_host.png');
ok(await C[0].evaluate(()=>g.mode=='field'),'隊長陣亡後隊員還在作戰');
await H.evaluate(()=>{for(const M of g.foes)M.grp.state='patrol'});await run(3);await C[0].evaluate(()=>{for(const M of g.foes)M.grp.state='patrol';const P0=g.P;P0.pos.set(P0.pos.x,P0.pos.y,P0.pos.z);document.querySelector('#bb').click();document.querySelector('#rest').click()});
ok(await until(H,()=>g.mode=='hq'),'隊長陣亡後隊員撤離＝全隊撤離');
// 隊長撤離 → 全隊回基地結算
await H.evaluate(()=>{if(g.mode=='field'){for(const M of g.foes)M.grp.state='patrol';g.rest0()}});
for(const [i,p] of C.entries())ok(await until(p,()=>g.mode=='hq'),`隊員 ${i+2} 跟著回基地`);
console.log('隊員結算',await C[0].evaluate(()=>document.querySelector('#debh').textContent+' / '+document.querySelector('#debt').textContent.slice(0,40)));
ok(await H.evaluate(()=>g.mechs().length==0&&!g.MP.field),'隊長清掉代理座機');
// 隊員離開房間
await C[0].evaluate(()=>{document.querySelector('#hqn button[data-h=mp]').click();document.querySelector('#mpx').click()});
ok(await until(H,n=>g.MP.roster.length==n-1,15000,N),'隊員離開後名單少一人');
console.log('errors',errs);if(errs.length)fail.push('errors');
console.log(fail.length?'FAILED '+fail.length:'ALL OK');
await b.close();srv.close();process.exit(fail.length?1:0);
