import puppeteer from 'puppeteer-core';
// 等級一接管火砲與工事（v0.68.0）：數量、落地、側射砲廓開火、打掉觀測鏡只變不準、打掉砲身＝摧毀、迫擊砲、海岸砲與射擊指揮所、
// 嶺後砲兵「觀測所指揮」與發電機碉堡斷電、戰術圖分類名稱。截圖寫到 /tmp/em
import fs from 'fs';fs.mkdirSync('/tmp/em',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>{if(m.type()=='error')errs.push(m.text())});
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
await ev(`g.hq();g.map('l1n');g.step(2);g.sortie(2,1);let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);
 const E=g.foes.filter(M=>M.kind=='e'),c={};for(const M of E)c[M.eid]=(c[M.eid]||0)+1;
 const bad=E.filter(M=>!isFinite(M.pos.y)||Math.abs(M.pos.y-g.height(M.pos.x,M.pos.z))>.6);
 return '接管單位 '+E.length+' '+JSON.stringify(c)+' 沒落地 '+bad.length`);
// 把其他敵人都設成不會發現你，只測一個單位
const one=`const only=M=>{for(const X of g.foes)if(X!==M&&X.alive){X.grp.state='patrol';X.see=0}};`;
const hpP=`const hp=()=>Object.values(g.P.parts).reduce((a,q)=>a+(q.alive?q.hp:0),0);`;
await ev(`${one}${hpP}const s=g.L1s(),M=g.foes.find(X=>X.eid=='c677'&&X.pos.x*s<0);g.P.grace=0;g.P.pos.set(M.pos.x+s*90,0,M.pos.z-8);g.P.yaw=0;g.step(2);
 const h0=hp();let n=0,cd=M.cd;for(let i=0;i<600;i++){for(const X of g.foes)if(X!==M&&X.alive)X.see=0;g.step(1);if(M.cd>cd+1)n++;cd=M.cd}
 return '側射砲廓 狀態 '+M.grp.state+' 開火 '+n+' 次 座機耐久 '+h0.toFixed(0)+'→'+hp().toFixed(0)`);
// 平衡：站在中谷口前灘頭 20 秒（不動），誰開火、掉多少
await ev(`${hpP}const s=g.L1s();for(const k in g.P.parts){const q=g.P.parts[k];if(q.alive)q.hp=q.max}g.P.grace=0;g.P.pos.set(s*10,0,-505);g.step(2);const h0=hp(),E=g.foes.filter(X=>X.kind=='e'&&X.alive),cd=E.map(X=>X.cd),n={};
 for(let i=0;i<600;i++){g.step(1);E.forEach((X,j)=>{if(X.cd>cd[j]+1)n[X.eid]=(n[X.eid]||0)+1;cd[j]=X.cd})}return '灘頭中段 20 秒：開火 '+JSON.stringify(n)+' 座機耐久 '+h0.toFixed(0)+'→'+hp().toFixed(0)+' alive '+g.P.alive`);
await ev(`g.P.grace=1e9;return 1`);
await ev(`const s=g.L1s(),M=g.foes.find(X=>X.eid=='c677'&&X.pos.x*s<0);g.brkM(M,'peri');const a=M.alive;g.brkM(M,'gun');return '打掉觀測鏡還活著 '+a+'　打掉砲身後 alive '+M.alive`);
await ev(`g.P.parts.hull.hp=g.P.parts.hull.max;for(const k in g.P.parts){const q=g.P.parts[k];if(q.alive)q.hp=q.max}g.P.grace=1e9;return 1`);
// 迫擊砲：預先標定的谷口
await ev(`const s=g.L1s(),M=g.foes.find(X=>X.eid=='gw34'&&X.grp.n=='崖後迫擊砲');g.P.grace=0;g.P.pos.set(s*-140,0,-470);g.step(2);g.alert(M);let n=0,cd=M.cd;for(let i=0;i<450;i++){g.step(1);if(M.cd>cd+1)n++;cd=M.cd}g.P.grace=1e9;return '迫擊砲 開火 '+n+' 次 距離 '+M.pos.distanceTo(g.P.pos).toFixed(0)`);
// 海岸砲：射擊指揮所
await ev(`const F=g.foes.find(X=>X.eid=='fcp');g.brkM(F,'rf');g.brkM(F,'comp');const k=g.foes.filter(X=>X.eid=='m272'&&X.alive).length;return '射擊指揮所 alive '+F.alive+'　海岸砲還在 '+k`);
// 嶺後砲兵：觀測所看得到你才精準；發電機碉堡毀了就停擺
await ev(`const s=g.L1s(),O=g.foes.find(X=>X.eid=='ost'&&X.grp.n=='中谷口據點');g.P.grace=0;g.P.pos.set(O.pos.x+s*30,0,O.pos.z+30);g.step(2);g.alert(O);g.thL.artyT=0;g.step(30);
 const a=g.thL.st.arty;const B=g.foes.find(X=>X.eid=='battgen');g.brkM(B,'gen');g.brkM(B,'sw');g.step(20);g.P.grace=1e9;return '砲兵 '+a+' 門 → 發電機碉堡 alive '+B.alive+' 砲兵 '+g.thL.st.arty+' 門'`);
await ev(`return '戰術圖敵情 '+g.thInfo('l1n')`);
await ev(`document.querySelector('#mm').click();return 'map'`);await p.screenshot({path:'/tmp/em/tac.png'});
console.log(errs);await b.close();
