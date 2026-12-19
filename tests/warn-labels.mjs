import puppeteer from 'puppeteer-core';
// 威脅警告（主人 2026-12-19「部分黃字可以加回來例如被直升機鎖定那些」）：衝著你來的威脅要出現在黃色戰場訊息（#pcm），一般敵情仍然過濾
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const r=await p.evaluate(()=>{g.hq();g.step(2);g.map('l1n');g.step(2);g.sortie(0,1);g.landSkip();g.step(3);const out=[];
 const pcm=()=>{const e=document.querySelector('#pcm');return e.hidden?'':e.textContent};
 for(const[t,c] of[['俯衝掃射','r'],['渡鴉俯衝：瞄準你的頂部裝甲',''],['反戰車砲瞄準','r'],['低空掃射','r'],['發現目標','r'],['迫擊砲裝填','y'],['側翼包抄','r']]){document.querySelector('#pcm').hidden=true;document.querySelector('#pcm').textContent='';const n0=document.querySelectorAll('#lab b').length;if(c||t.includes('：')&&!t.includes('渡鴉'))g.say(t,c);else g.shout(t);out.push([t,pcm()==t,document.querySelectorAll('#lab b').length>n0]);g.step(1)}
 return out});
const want={'俯衝掃射':true,'渡鴉俯衝：瞄準你的頂部裝甲':true,'反戰車砲瞄準':false,'低空掃射':true,'發現目標':false,'迫擊砲裝填':false,'側翼包抄':false};
let bad=r.filter(([t,shown])=>shown!==want[t]);console.log(JSON.stringify(r));console.log(bad.length?'FAIL '+JSON.stringify(bad):'ALL OK',errs);await b.close();
