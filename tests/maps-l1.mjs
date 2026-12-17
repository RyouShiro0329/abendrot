import puppeteer from 'puppeteer-core';
// 等級一戰區（五大區）：登陸艇搶灘、入口換區、戰區隨機配置、隔區砲擊／空襲／指揮加成、戰術圖。截圖寫到 /tmp/l1
import fs from 'fs';fs.mkdirSync('/tmp/l1',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const ev=async c=>{const r=await p.evaluate(`(()=>{try{${c}}catch(e){return 'ERR '+e.stack}})()`);console.log(r);return r};
const sh=async n=>{await p.evaluate(()=>g.mode=='hq'?g.hqDraw():g.draw());await p.screenshot({path:'/tmp/l1/'+n+'.png'})};
await ev(`g.hq();g.map('b1');g.step(2);return 'hq '+g.mapK+' missions '+g.MS.map(m=>m.id).join(',')+' dz '+g.DZ.length+' tabs '+[...document.querySelectorAll('#hqmp button')].map(b=>b.textContent).join('|')+' | '+document.querySelector('#hqmt').textContent`);
await sh('hq-l1');
// 搶灘
await ev(`g.sortie(0,1);g.step(60);return 'landing t '+g.landS.t.toFixed(1)+' map '+g.mapK+' P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(1)`);
await sh('land-mid');
await ev(`g.step(150);return 'ramp '+(g.landS?g.landS.c.ramp.rotation.x.toFixed(2):'done')+' P z '+g.P.pos.z.toFixed(1)`);
await sh('land-ramp');
await ev(`let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);return 'landed '+!g.landS+' P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' y '+g.P.pos.y.toFixed(2)+' foes '+g.foes.length+' goals '+g.foes.filter(M=>M.goal).length+' gates '+g.gates.map(q=>q.n+'>'+q.to).join(' ')+' obj '+document.querySelector('#obj').textContent`);
await sh('beach');
await ev(`g.orb(0,1.6,.5);g.P.pos.set(-40,0,-40);g.step(3);return 'cliff view'`);await sh('beach-cliff');g=>0;
await ev(`g.orb(0,1,0);return 'layout '+JSON.stringify(g.thL.pos)+' links '+g.thL.L.map(l=>l.a+l.sa+'-'+l.b+l.sb).join(' ')`);
await ev(`document.querySelector('#mm').click();return 'map open '+!document.querySelector('#map').hidden+' btn '+document.querySelector('#mtg').textContent`);
await p.screenshot({path:'/tmp/l1/tac.png'});
await ev(`document.querySelector('#mtg').click();return 'toggle '+document.querySelector('#mtg').textContent`);
await p.screenshot({path:'/tmp/l1/sector-map.png'});
await ev(`document.querySelector('#map').click();return 'closed'`);
// 深水擋住
await ev(`const sz=-110+6*Math.sin(0.4);g.P.pos.set(0,0,sz-10);g.P.yaw=Math.PI;g.inp.y=1;g.step(120);g.inp.y=0;return 'deep stop z '+g.P.pos.z.toFixed(1)+' (shore '+sz.toFixed(1)+')'`);
// 崖擋路：在崖下往北走
await ev(`g.P.pos.set(-60,0,-60);g.P.yaw=0;g.inp.y=1;g.step(200);g.inp.y=0;return 'cliff block z '+g.P.pos.z.toFixed(1)+' h '+g.P.pos.y.toFixed(1)`);
await ev(`g.P.pos.set(0,0,-70);g.P.yaw=0;g.inp.y=1;g.step(400);g.inp.y=0;return 'draw climb z '+g.P.pos.z.toFixed(1)+' h '+g.P.pos.y.toFixed(1)`);
// 走到入口換區
await ev(`const q=g.gates[0];g.P.pos.set(q.x,0,q.z-12);g.P.grace=0;g.P.gateT=0;g.P.pos.set(q.x,0,q.z);for(let i=0;i<20;i++)g.step(1);return 'gate fade '+!!g.gateS+' xs '+document.querySelector('#xst').textContent+' / '+document.querySelector('#xsl').textContent`);
await p.screenshot({path:'/tmp/l1/gate-cut.png'});
await ev(`let i=0;while(g.gateS&&i++<300)g.step(1);return 'after gate '+g.mapK+' P '+g.P.pos.x.toFixed(0)+','+g.P.pos.z.toFixed(0)+' foes '+g.foes.length+' gates '+g.gates.map(q=>q.n+'>'+q.to).join(' ')`);
await sh('front1');
// 其他區的砲擊、空襲、指揮加成
await ev(`const r=[];const o=document.querySelector('#pcm');for(let i=0;i<220;i++){g.step(10);if(!o.hidden&&!r.includes(o.textContent))r.push(o.textContent)}return 'theater banners: '+r.join(' / ')+' | c3K '+g.c3K+' raid foes '+g.foes.filter(M=>M.grp&&M.grp.raid).length`);
await sh('raid');
await ev(`for(const S of g.TH.L1.src)g.thL.st[S.k]=g.thAlive(S);for(let j=0;j<4;j++)g.SEC.l1c.add('0:'+j);for(let j=0;j<4;j++)g.SEC.l1d.add('0:'+j);g.SEC.l1e.add('0:0');g.SEC.l1e.add('0:1');const r=[];const o=document.querySelector('#pcm');for(let i=0;i<30;i++){g.step(10);if(!o.hidden&&!r.includes(o.textContent))r.push(o.textContent)}return 'after targets dead: '+r.join(' / ')+' | c3K '+g.c3K+' alive '+g.TH.L1.src.map(S=>g.thAlive(S)).join()`);
// 每一區都走一遍（直接換區），截圖
for(const k of ['l1c','l1d','l1e','b1']){await ev(`g.gateGo({n:'測試',to:'${k}',x:0,z:0,ax:0,az:${k=='l1d'?-60:-150},ay:0});let i=0;while(g.gateS&&i++<300)g.step(1);g.orb(0,1.4,.45);g.step(5);return '${k} foes '+g.foes.length+' props '+g.props.length+' gates '+g.gates.map(q=>q.n+'>'+q.to).join(' ')+' info '+g.thInfo('${k}')`);await sh('sec-'+k);}
await ev(`g.orb(0,1,0);const t=performance.now();g.step(60);return 'l1 60 steps ms '+(performance.now()-t).toFixed(0)`);
// 收復戰區
await ev(`g.hq();g.step(2);g.clear.add('l1land');g.hq();g.step(2);g.sortie(4,0);let i=0;while(g.landS&&i++<900)g.step(1);g.step(3);return 'all: '+g.msn.id+' '+document.querySelector('#obj').textContent`);
await ev(`g.hq();g.step(2);return 'back hq gates '+g.gates.length+' map '+g.mapK`);
// 手指按住搖桿走進入口（v0.64.1 修：過場時搖桿被隱藏，寬度 0 讓座機位置變成無效值，手機換區後畫面全黑或只剩天空）
await ev(`g.hq();g.step(2);g.sortie(5,0);g.landSkip();g.step(3);g.P.grace=1e9;const q=g.gates[0];g.P.pos.set(q.x,0,q.z-10);g.P.yaw=0;g.P.gateT=0;window._f=(t,x,y)=>document.querySelector('#st').dispatchEvent(new PointerEvent(t,{pointerId:7,clientX:x,clientY:y,bubbles:true}));return 'hold stick '+document.querySelector('#app').className+' '+g.mode+' '+!!g.landS+' '+!!g.gateS`);
{const bb=await (await p.$('#st')).boundingBox();const cx=bb.x+bb.width/2,cy=bb.y+bb.height/2;await p.evaluate(`_f('pointerdown',${cx},${cy-30})`);for(let i=0;i<60;i++)await p.evaluate(`_f('pointermove',${cx},${cy-30+(i%3)});g.step(3)`);await p.evaluate(`_f('pointerup',${cx},${cy})`);}
await ev(`g.step(10);const P=g.P.pos;return 'stick through gate: '+g.mapK+' P finite '+[P.x,P.y,P.z].every(isFinite)`);
console.log(errs);await b.close();
