import puppeteer from 'puppeteer-core';
// 等級一機動部隊（v0.72.0，mobile.js kind 'm'）：每一種都要生成、落地、會動、會開火（或報座標），部位打掉有效果。截圖寫到 /tmp/mob
import fs from 'fs';fs.mkdirSync('/tmp/mob',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>{if(m.type()=='error')errs.push(m.text())});
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
// 機場渡鴉、砲兵觀測機是隨機出現的小隊：重新出擊直到都在場（最多 6 次）
await ev(`for(let k=0;k<6;k++){g.hq();g.map('l1n');g.step(2);g.sortie(0,1);let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);if(['rb','tv','lb'].every(id=>g.foes.some(M=>M.mid==id)))break}
 const E=g.foes.filter(M=>M.kind=='m'),c={};for(const M of E)c[M.mid]=(c[M.mid]||0)+1;
 const bad=E.filter(M=>!isFinite(M.pos.y)||Math.abs(M.pos.y-g.height(M.pos.x,M.pos.z))>.6);
 const old=g.foes.filter(M=>'tznwds'.includes(M.kind)&&M.kind&&M.kind!='m').map(M=>M.name||M.kind);
 return '機動部隊 '+E.length+' '+JSON.stringify(c)+' 沒落地 '+bad.length+' 舊借用單位 '+old.length`);
// 一台一台測：其他人不會發現你，玩家無敵，放在交戰距離內 25 秒
const ids=['gw4c','tm','gs','gh','gf','sh','fm','tk','lb','kw','ir','tv','rb','th','tz','ms'];
for(const id of ids){await ev(`const M=g.foes.find(X=>X.mid=='${id}'&&X.alive);if(!M)return '${id} 找不到';for(const X of g.foes)if(X!==M&&X.alive&&X.grp!==M.grp){X.grp.state='patrol';X.see=0}
 g.P.grace=0;const R=M.sp.stat?300:M.air?40:M.sp.mode=='mort'||M.sp.mode=='rock'?90:M.sp.mode=='obs'?60:M.sp.mode=='flame'?20:Math.min(M.sp.rng*.6,45);const a=M.sp.stat?Math.atan2(-M.pos.x,-M.pos.z):Math.random()*6.28;
 g.P.pos.set(M.pos.x+Math.sin(a)*R,0,M.pos.z+Math.cos(a)*R);g.P.pos.y=g.height(g.P.pos.x,g.P.pos.z);g.step(2);g.alert(M);const p0=M.pos.clone(),k0=g.DSH[M.eid]||0;let up=0,spot=0;
 const air=M.air;for(let i=0;i<(M.sp.stat?1800:750);i++){for(const k in g.P.parts){const q=g.P.parts[k];q.alive=true;q.hp=q.max}if(M.sp.stat||M.sp.mode=='mort'){g.REP.t=g.G.uTime.value;g.REP.p.copy(g.P.pos)}g.step(1);if(M.up>.98)up=1;if(M.spot)spot=1}
 return '${id} '+M.name+' 職能 '+M.role+' 狀態 '+M.grp.state+' 移動 '+p0.distanceTo(M.pos).toFixed(1)+' 公尺 開火 '+((g.DSH[M.eid]||0)-k0)+' 發'+(M.sp.mode=='obs'?' 雲梯 '+up+' 標定 '+spot:'')+(air?' 高度 '+M.bodyH.toFixed(1):'')+(M.R?' 鐵道 '+M.rs.toFixed(0)+'/'+M.RL.toFixed(0):'')+' 距離 '+M.pos.distanceTo(g.P.pos).toFixed(0)`)}
// 部位：打斷履帶不能動、打掉武器就擊毀、打砲塔、引擎
await ev(`const r=[];for(const id of ['gw4c','tm','gs','gh','gf','sh','fm','tk','lb','kw','ir','tv','rb','th','tz','ms']){const M=g.foes.find(X=>X.mid==id&&X.alive);if(!M)continue;const k=Object.keys(M.parts).find(k=>M.parts[k].kind=='track'||M.parts[k].kind=='fan');if(k){g.brkM(M,k);r.push(id+' '+k+'→mobile '+M.mobile)}if(M.air){g.step(150);r.push(id+' 墜落 alive '+M.alive);continue}const w=Object.keys(M.parts).find(k=>M.parts[k].role=='gun'||M.parts[k].role=='key');g.brkM(M,w);g.step(5);r.push(id+' '+w+'→alive '+M.alive)}return r.join('；')`);
await ev(`return '戰術圖敵情 '+g.thInfo('l1n')`);
// 外觀：各型擺一排拍照
await ev(`const L=g.foes.filter(X=>X.kind=='m');const seen=new Set(),row=[];for(const M of g.foes.filter(X=>X.kind=='m'&&X.mid)){if(seen.has(M.mid))continue;seen.add(M.mid);row.push(M)}g.P.pos.set(0,0,-200);row.forEach((M,i)=>{M.pos.set(-40+i*8,0,-180);M.pos.y=g.height(M.pos.x,M.pos.z);M.yaw=-0.6;M.alive&&(M.grp.state='patrol');M.mobile=false});g.step(2);return row.length`);
await ev(`const c=g.cam(),t=g.camT();c.position.set(0,12,-150);t.set(0,0,-180);c.lookAt(t);window._img=g.draw();return 1`);
const img=await p.evaluate('window._img');fs.writeFileSync('/tmp/mob/row.png',Buffer.from(img.split(',')[1],'base64'));
console.log(JSON.stringify(errs.slice(0,8)));await b.close();
