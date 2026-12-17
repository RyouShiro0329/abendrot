import puppeteer from 'puppeteer-core';
// 合併測試圖（五區一整張）＋換區入口的通道。截圖寫到 /tmp/mg
import fs from 'fs';fs.mkdirSync('/tmp/mg',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
const sh=async n=>{await p.evaluate(()=>g.mode=='hq'?g.hqDraw():g.draw());await p.screenshot({path:'/tmp/mg/'+n+'.png'})};
await ev(`g.hq();const t=performance.now();g.map('l1m');g.step(2);return 'merged half '+g.HALF+' props '+g.props.length+' hedges '+g.props.filter(p=>p.kind=='hedge').length+' build ms '+(performance.now()-t).toFixed(0)`);
await sh('hq');
await ev(`g.sortie(0,0);g.step(60);return 'landing '+!!g.landS+' P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)`);await sh('landing');
await ev(`let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);return 'landed P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' y '+g.P.pos.y.toFixed(1)+' foes '+g.foes.length`);await sh('beach');
const go=async(x,z,n)=>{await ev(`g.P.grace=1e9;for(const M of g.foes)M.grp.state='patrol';g.P.pos.set(${x},0,${z});g.P.yaw=0;g.step(20);g.orb(0,1.6,.35);g.step(2);return '${n} y '+g.P.pos.y.toFixed(1)+' fin '+isFinite(g.P.pos.y)`);await sh(n)};
await go(0,-290,'seam');await go(-200,0,'b1');await go(220,120,'valley');await go(-220,400,'air');await go(220,470,'town');
await ev(`g.orb(0,1,0);const t=performance.now();g.step(60);return 'merged 60 steps ms '+(performance.now()-t).toFixed(0)`);
await ev(`document.querySelector('#mm').click();return 'map'`);await p.screenshot({path:'/tmp/mg/map.png'});await ev(`document.querySelector('#map').click();return 1`);
// 入口通道：戰區的樹籬區南口附近沒有樹籬
await ev(`g.hq();g.step(2);g.map('b1');g.step(2);g.sortie(5,0);g.landSkip();g.step(3);const q=g.gates.find(q=>q.to=='b1');g.gateGo(q);let i=0;while(g.gateS&&i++<300)g.step(1);const P=g.P.pos;const near=g.props.filter(p=>p.kind=='hedge'&&Math.hypot(p.x-P.x,p.z-P.z)<9).length;g.orb(0,1.4,.4);g.step(3);return 'arrive '+g.mapK+' '+P.x.toFixed(0)+','+P.z.toFixed(0)+' hedges within 9m '+near`);
await sh('arrive');
console.log(errs);await b.close();
