import puppeteer from 'puppeteer-core';
// 等級一（v0.64.0 起是布雷瓦勒戰區的一區：任務清單第一關是搶灘登陸，空降點前三個是灘頭）
// 等級一地圖「布雷瓦勒樹籬區」：地圖切換、樹籬擋路、三個關卡的機制（觀測停留、限時、護送卡車）、逐關解鎖與軍階。截圖寫到 /tmp/b1
import fs from 'fs';fs.mkdirSync('/tmp/b1',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
const sh=async n=>{await p.evaluate(()=>g.mode=='hq'?g.hqDraw():g.draw());await p.screenshot({path:'/tmp/b1/'+n+'.png'})};
const land=`let i=0;while(g.dropS&&i++<900)g.step(1);g.step(3);`;
// 1) 地圖資料表：切到樹籬區
await ev(`g.hq();g.map('b1');g.step(3);const h=g.props.filter(p=>p.kind=='hedge').length;return 'map '+g.mapK+' hedges '+h+' props '+g.props.length+' missions '+g.MS.map(m=>m.id).join(',')+' dz '+g.DZ.map(d=>d.n).join(',')`);
await sh('hq-b1');
// 2) 鎖定：第二、三關還沒開放；軍階
await ev(`return 'open '+[...document.querySelectorAll('#hql button')].map(b=>b.disabled?'鎖':'開').join('')+' maps '+[...document.querySelectorAll('#hqmp button')].map(b=>(b.disabled?'鎖':'開')+b.textContent).join(' | ')+' rank '+document.querySelector('#hqs').textContent`);
// 3) 武裝偵察：觀測點要停 5 秒
await ev(`g.clear.add('l1land');g.hq();g.step(2);g.sortie(1,3);${land}return 'rec '+document.querySelector('#obj').textContent`);
await sh('rec-land');
await ev(`for(const M of g.foes)M.alive&&(M.pos.x+=400);const m=g.msn;const [x,z]=m.pts[0];g.P.pos.set(x,0,z);g.step(30);const a=m.c;g.step(150);return 'hold '+a+' -> '+m.c+' '+document.querySelector('#obj').textContent`);
await sh('rec-church');
await ev(`const m=g.msn;const o=[];for(const [x,z] of m.pts.slice(1)){g.P.pos.set(x,0,z);g.step(180);o.push(g.P.alive+' '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' ht '+JSON.stringify(m.ht)+' fight '+g.foes.filter(M=>M.alive&&M.grp.state=='fight').map(M=>M.kind+':'+M.pos.distanceTo(g.P.pos).toFixed(0)).join(' '))}return 'rec done '+m.done+' '+m.c+' '+o.join(' || ')`);
await ev(`g.P.alive=true;for(const M of g.foes)M.grp.state='patrol';document.querySelector('#rest')?.click();g.step(3);return 'after rec: mode '+g.mode+' xp '+g.xp+' clear '+[...g.clear].join()+' '+document.querySelector('#debt').textContent`);
// 4) 突破碉堡線：限時
await ev(`return 'open now '+[...document.querySelectorAll('#hql button')].map(b=>b.disabled?'鎖':'開').join('')`);
await ev(`g.sortie(2,5);${land}const m=g.msn;return 'brk '+document.querySelector('#obj').textContent+' goals '+g.foes.filter(M=>M.goal).length`);
await ev(`const M=g.foes.find(M=>M.kind=='g');g.P.pos.set(M.pos.x+6,0,M.pos.z-26);g.P.yaw=Math.PI;g.step(20);return 'at bunker'`);
await sh('brk-line');
await ev(`const m=g.msn;m.t0-=479;g.step(15);return 'timeout '+m.fail+' | '+document.querySelector('#obj').textContent`);
// 5) 護送工兵
await ev(`g.clear.add('b1brk');g.hq();g.step(2);g.sortie(3,3);${land}const e=g.esc;return 'esc '+!!e+' truck at '+e.p.x.toFixed(1)+','+e.p.z.toFixed(1)+' '+document.querySelector('#obj').textContent`);
await sh('esc-start');
await ev(`for(const M of g.foes)if(M.alive){M.pos.x+=600;M.grp.state='patrol'}const e=g.esc,z0=e.p.z;for(let i=0;i<60;i++){g.P.pos.set(e.p.x+4,0,e.p.z-8);g.step(30)}return 'truck moved '+z0.toFixed(0)+' -> '+e.p.z.toFixed(0)+' hp '+e.p.hp+' halt '+e.halt`);
await sh('esc-lane');
await ev(`const e=g.esc;for(let i=0;i<80&&e.phase=='drive';i++){g.P.pos.set(e.p.x+4,0,e.p.z-8);g.step(30)}return 'phase '+e.phase+' at '+e.p.x.toFixed(1)+','+e.p.z.toFixed(1)+' bridge '+g.B1.bridge.map(v=>v.toFixed(1))+' waves '+g.groups.filter(G=>G.wave).map(G=>G.state).join()`);
await sh('esc-bridge');
await ev(`for(const M of g.foes)if(M.alive)M.pos.x+=600;const e=g.esc;for(let i=0;i<60&&!g.msn.done;i++){g.P.pos.set(e.p.x+4,0,e.p.z-8);for(const M of g.foes)if(M.alive&&Math.hypot(M.pos.x-e.p.x,M.pos.z-e.p.z)<60)M.pos.x+=600;g.step(30)}return 'esc work '+e.work.toFixed(1)+' done '+g.msn.done`);
// 6) 卡車被打爆就失敗：Igel 自爆
await ev(`g.hq();g.step(2);g.sortie(3,3);${land}const e=g.esc;e.p.hp=60;const Z=g.foes.find(M=>M.kind=='z');Z.grp.state='fight';Z.pos.set(e.p.x+6,0,e.p.z);g.P.pos.set(e.p.x-40,0,e.p.z-30);for(let i=0;i<60&&e.p.hp>0;i++)g.step(2);return 'truck hp '+e.p.hp.toFixed(0)+' fail '+g.msn.fail+' | '+document.querySelector('#obj').textContent`);
await sh('esc-fail');
// 7) 樹籬擋路：朝一段樹籬走
await ev(`g.hq();g.step(2);g.sortie(5,4);${land}const H=g.props.find(p=>p.kind=='hedge'&&Math.hypot(p.x+150,p.z+30)<60);const[ax,az,bx,bz]=H.seg;const nx=-(bz-az),nz=bx-ax,L=Math.hypot(nx,nz);g.P.pos.set(H.x+nx/L*6,0,H.z+nz/L*6);g.P.yaw=Math.atan2(-nx,-nz);g.step(5);const d0=Math.hypot(g.P.pos.x-H.x,g.P.pos.z-H.z);g.inp.y=1;g.step(30);const d1=Math.hypot(g.P.pos.x-H.x,g.P.pos.z-H.z);g.step(300);g.inp.y=0;return 'hedge blocks: dist '+d0.toFixed(1)+' -> '+d1.toFixed(1)+' hedge hp '+H.hp.toFixed(0)+' still '+g.props.includes(H)`);
await sh('hedge');
// 8) 軍階：經驗加到 500 解鎖灰燼平原
await ev(`g.hq();g.setXp(520);g.step(2);g.map('b1');return 'rank '+g.rankI(g.xp)+' maps '+[...document.querySelectorAll('#hqmp button')].map(b=>(b.disabled?'鎖':'開')).join('')`);
await ev(`g.map('ash');return 'ash map '+g.mapK+' props '+g.props.length+' hedges '+g.props.filter(p=>p.kind=='hedge').length`);
await sh('hq-ash');
console.log(errs);await b.close();
