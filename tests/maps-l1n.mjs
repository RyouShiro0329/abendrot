import puppeteer from 'puppeteer-core';
// 等級一合併大地圖（新版 l1n）：建圖時間、物件數、登陸、各區截圖、戰術圖、鏡像、連動。截圖寫到 /tmp/ln（灘頭、卵石堤、崖頂、F-1 小徑、西谷口、堤道等依考據修正後的定點）
import fs from 'fs';fs.mkdirSync('/tmp/ln',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>{if(m.type()=='error')errs.push(m.text())});
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
const sh=async n=>{await p.evaluate(()=>g.mode=='hq'?g.hqDraw():g.draw());await p.screenshot({path:'/tmp/ln/'+n+'.png'})};
await ev(`g.hq();const t=performance.now();g.map('l1n');g.step(2);const k={};for(const q of g.props)k[q.kind]=(k[q.kind]||0)+1;return 'l1n props '+g.props.length+' '+JSON.stringify(k)+' build ms '+(performance.now()-t).toFixed(0)`);
await sh('hq');
await ev(`g.sortie(0,1);g.step(60);return 'landing '+!!g.landS+' s '+g.L1s()+' P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)`);await sh('landing');
await ev(`let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);return 'landed P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' y '+g.P.pos.y.toFixed(1)+' foes '+g.foes.length+' msn '+g.msn.id`);await sh('beach');
const go=async(X,z,n,yaw=0)=>{await ev(`const s=g.L1s();g.P.grace=1e9;for(const M of g.foes)M.grp.state='patrol';g.P.pos.set(s*${X},0,${z});g.P.yaw=${yaw};g.step(20);g.orb(0,1.6,.35);g.step(2);return '${n} y '+g.P.pos.y.toFixed(1)+' fin '+isFinite(g.P.pos.y)`);await sh(n)};
await go(-100,-560,'tideflat');await go(-100,-505,'shingle',Math.PI);await go(-80,-345,'bluff',Math.PI);await go(10,-284,'village');await go(195,-460,'f1');await go(-140,-470,'westdraw');await go(-380,-520,'battery',1.6);await go(-222,-70,'boc');await go(-250,240,'forest');
await go(286,-20,'bridge',1.57);await go(200,-150,'causeway',1.57);await go(-250,440,'air');await go(20,370,'yard');await go(196,430,'town');await go(205,560,'ridge');await go(240,640,'arty');await go(420,-520,'estuary',-1.2);
await ev(`g.orb(0,1,0);const t=performance.now();g.step(60);return '60 steps ms '+(performance.now()-t).toFixed(0)+' draw calls '+g.info().calls`);
await ev(`document.querySelector('#mm').click();return 'map'`);await p.screenshot({path:'/tmp/ln/tac.png'});
await ev(`document.querySelector('#mtg').click();return 1`);await p.screenshot({path:'/tmp/ln/map.png'});await ev(`document.querySelector('#map').click();return 1`);
// 連動：被發現時砲兵打過來
await ev(`g.P.grace=0;g.P.pos.set(g.L1s()*-222,0,-70);g.step(5);const gr=g.foes.find(M=>M.alive&&M.grp.n=='樹籬裝甲巡邏').grp;g.alert(g.foes.find(M=>M.grp===gr));g.thL.artyT=0;let n=0;for(let i=0;i<60;i++){g.step(1);}return 'spotted, arty alive '+g.thL.st.arty+' air '+g.thL.st.air+' c3K '+g.c3K`);
// 第二次出擊鏡像可能不同
await ev(`g.hq();g.step(2);const r=[];for(let i=0;i<4;i++){g.sortie(0,2);g.step(2);r.push(g.L1s()+':'+g.P.pos.x.toFixed(0));g.hq();g.step(2)}return 'mirror '+r.join(' ')`);
console.log(errs);await b.close();
