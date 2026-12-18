import puppeteer from 'puppeteer-core';
// 等級一接管火砲與工事（v0.68.0）：數量、落地、側射砲廓開火、打掉觀測鏡只變不準、打掉砲身＝摧毀、迫擊砲、海岸砲與射擊指揮所、
// 嶺後砲兵「觀測所指揮」與發電機碉堡斷電、戰術圖分類名稱。截圖寫到 /tmp/em
import fs from 'fs';fs.mkdirSync('/tmp/em',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>{if(m.type()=='error')errs.push(m.text())});
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
// 登陸：瓦勒岬海岸砲打登陸艇（水柱、近失彈掉血）
await ev(`g.hq();g.map('l1n');g.step(2);g.sortie(0,1);let i=0,n=0,last=0;const h0=g.P.parts.hull.hp;while(g.landS&&i++<900){g.step(1);const L=g.landS&&g.landS.sh?g.landS.sh.length:0;if(L>last)n+=L-last;last=L}return '登陸途中海岸砲彈 '+n+' 發 座機車體 '+h0.toFixed(0)+'→'+g.P.parts.hull.hp.toFixed(0)`);
await ev(`g.step(3);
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
// 砲兵平衡：沒被看到就不開砲；被看到時兩輪間隔約 30 秒（小隊回報＝舊間隔 20～28 秒 ×1.5）
const heal=`for(const k in g.P.parts){const q=g.P.parts[k];q.alive=true;q.hp=q.max}g.P.alive=true;`;
await ev(`const s=g.L1s();g.REP.t=-1e9;for(const X of g.foes)if(!X.see)X.see=40;g.P.grace=0;g.P.pos.set(s*-460,0,240);for(const X of g.foes){X.grp.state='patrol'}g.thL.artyT=0;let n=0,a=g.thL.artyT;for(let i=0;i<1800;i++){${heal}g.step(1);if(g.thL.artyT>a+5)n++;a=g.thL.artyT}return '沒被發現 60 秒：嶺後砲兵開砲 '+n+' 輪'`);
await ev(`const s=g.L1s(),M=g.foes.find(X=>X.alive&&X.grp.n=='樹籬裝甲巡邏');g.P.grace=0;g.P.pos.set(M.pos.x+8,0,M.pos.z+8);g.step(2);g.alert(M);g.thL.artyT=0;const T=[];let a=g.thL.artyT;for(let i=0;i<3600;i++){${heal}for(const X of g.foes)if(X.grp===M.grp&&X.alive){X.cd=99}g.step(1);if(g.thL.artyT>a+5)T.push((i/30).toFixed(0));a=g.thL.artyT}g.P.grace=1e9;return '被發現 120 秒：嶺後砲兵開砲時間 '+T.join('、')+' 秒'`);
// 嶺後砲兵：觀測所看得到你才精準；發電機碉堡毀了就停擺
await ev(`const s=g.L1s(),O=g.foes.find(X=>X.eid=='ost'&&X.grp.n=='中谷口據點');g.P.grace=0;g.P.pos.set(O.pos.x+s*30,0,O.pos.z+30);g.step(2);g.alert(O);g.thL.artyT=0;g.step(30);
 const a=g.thL.st.arty;const B=g.foes.find(X=>X.eid=='battgen');g.brkM(B,'gen');g.brkM(B,'sw');g.step(20);g.P.grace=1e9;return '砲兵 '+a+' 門 → 發電機碉堡 alive '+B.alive+' 砲兵 '+g.thL.st.arty+' 門'`);
await ev(`return '戰術圖敵情 '+g.thInfo('l1n')`);
await ev(`document.querySelector('#mm').click();return 'map'`);await p.screenshot({path:'/tmp/em/tac.png'});
// 側射砲廓、野砲砲廓的翼牆一定朝海（-z）：砲口朝東打的那座左右鏡像
await ev(`return '翼牆朝海 '+g.foes.filter(M=>M.wing!==0&&(M.eid=='c677'||M.eid=='h669')).map(M=>{const w=M.mir?1:-1,c=Math.cos(M.yaw),sn=Math.sin(M.yaw),z=-sn*w;return M.eid+(z<0?'✓':'✗')}).join(' ')`);
// 托布魯克坑升降柱：交戰時升出坑口，砲口在地面以上
await ev(`${one}const M=g.foes.find(X=>X.eid=='tbmg'&&X.alive),s=g.L1s();g.P.grace=0;for(const k in g.P.parts){const q=g.P.parts[k];q.alive=true;q.hp=q.max}g.P.pos.set(M.pos.x+Math.sin(M.yaw)*25,0,M.pos.z+Math.cos(M.yaw)*25);g.step(2);g.alert(M);for(let i=0;i<120;i++){only(M);M.grp.state='fight';g.step(1)}const m=M.muz.getWorldPosition(g.V());g.P.grace=1e9;return '托布魯克升起 '+M.lift.toFixed(2)+' 砲口離地 '+(m.y-g.height(m.x,m.z)).toFixed(2)`);
// PaK 40 打兩發換陣地、Opel 卡車會開動
await ev(`${one}const M=g.foes.find(X=>X.eid=='pak40'&&X.grp.n=='聖阿芒橋守備');g.P.grace=0;g.P.pos.set(M.pos.x+Math.sin(M.yaw)*50,0,M.pos.z+Math.cos(M.yaw)*50);g.step(2);g.alert(M);let mx=0;for(let i=0;i<900;i++){only(M);M.grp.state='fight';for(const k in g.P.parts){const q=g.P.parts[k];q.alive=true;q.hp=q.max}g.step(1);mx=Math.max(mx,Math.abs(M.off))}g.P.grace=1e9;return 'PaK 40 換陣地 最大位移 '+mx.toFixed(1)+' 公尺'`);
await ev(`const M=g.foes.find(X=>X.eid=='opel'),p0=M.pos.clone();g.P.grace=0;g.P.pos.set(M.pos.x,0,M.pos.z-112);for(let i=0;i<600;i++){for(const X of g.foes){X.grp.state='patrol';X.see=0}g.step(1)}g.P.grace=1e9;return 'Opel 卡車移動 '+M.pos.distanceTo(p0).toFixed(1)+' 公尺'`);
// 樹籬不擋路：樹籬段中點離路中線的最近距離
await ev(`const L=g.L1(),s=L.s,R=L.ROADS;let bad=0,n=0;for(const p of g.props){if(p.kind!='hedge'||!p.seg)continue;n++;const X=(p.seg[0]+p.seg[2])/2*s,z=(p.seg[1]+p.seg[3])/2;if(R.some(r=>r.q.some(([x,q])=>Math.hypot(X-x,z-q)<r.w/2+.5)))bad++}return '樹籬段 '+n+' 壓在路上 '+bad`);
console.log(errs);await b.close();
