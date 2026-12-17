import puppeteer from 'puppeteer-core';
// 兩張測試地圖：無縫大地圖（±300 公尺）與分區移動（西區↔東區、擊毀紀錄保留、隔區砲擊）。截圖寫到 /tmp/mt
import fs from 'fs';fs.mkdirSync('/tmp/mt',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
const sh=async n=>{await p.evaluate(()=>g.mode=='hq'?g.hqDraw():g.draw());await p.screenshot({path:'/tmp/mt/'+n+'.png'})};
const land=`let i=0;while(g.dropS&&i++<900)g.step(1);g.step(3);`;
// 無縫
await ev(`g.hq();g.map('big');g.step(2);return 'big half '+g.HALF+' props '+g.props.length+' hedges '+g.props.filter(p=>p.kind=='hedge').length+' tabs '+[...document.querySelectorAll('#hqmp button')].map(b=>b.textContent).join('|')`);
await sh('hq-big');
await ev(`g.sortie(0,0);${land}return 'big land '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' foes '+g.foes.length`);
await sh('big-land');
await ev(`g.P.pos.set(290,0,0);g.inp.x=1;g.step(90);g.inp.x=0;return 'east edge x '+g.P.pos.x.toFixed(1)`);
await ev(`const t=performance.now();g.step(60);return 'big 60 steps ms '+(performance.now()-t).toFixed(0)`);
// 分區
await ev(`g.hq();g.step(2);g.map('sW');g.sortie(0,0);${land}return 'sW '+g.mapK+' foes '+g.foes.length`);
await ev(`const M=g.foes.find(M=>M.kind=='g');g.SEC.sW.add(M.sid);return 'mark bunker dead '+M.sid`);
await ev(`g.P.pos.set(178.5,0,-40);g.step(20);return 'after edge: '+g.mapK+' P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' foes '+g.foes.length+' arty '+g.foes.filter(M=>M.kind=='a').length`);
await sh('sE-enter');
await ev(`const A=g.foes.filter(M=>M.kind=='a');for(const M of A.slice(0,2)){M.grp&&0;g.SEC.sE.add(M.sid)}return 'marked 2 arty dead (sim) '+[...g.SEC.sE].join()`);
await ev(`g.P.pos.set(-178.5,0,-40);g.step(20);return 'back: '+g.mapK+' foes '+g.foes.length`);
await ev(`const r=[];const o=document.querySelector('#pcm');for(let i=0;i<120;i++){g.step(10);if(!o.hidden&&!r.includes(o.textContent))r.push(o.textContent)}return 'banners '+r.join(' / ')`);
await sh('sW-arty');
await ev(`g.SEC.sE.add('0:2');const r=[];const o=document.querySelector('#pcm');for(let i=0;i<60;i++){g.step(10);if(!o.hidden&&!r.includes(o.textContent))r.push(o.textContent)}return 'after all arty dead: '+r.join(' / ')`);
await ev(`g.P.pos.set(178.5,0,-40);g.step(20);return 'east again arty alive '+g.foes.filter(M=>M.kind=='a').length`);
console.log(errs);await b.close();
