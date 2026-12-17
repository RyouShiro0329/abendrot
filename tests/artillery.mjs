import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();await p.setViewport({width:900,height:420});
const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2000));
const r=await p.evaluate(()=>{for(const f of g.foes)if(!f.name.includes('喪鐘 榴彈砲'))f.alive=false;g.P.pos.set(-100,0,40);const A=g.foes.find(f=>f.name.includes('喪鐘 榴彈砲'));g.alert(A);const h0=g.P.parts.hull.hp;let t=0;while(t<1800&&g.P.alive){g.step(15);t+=15}return 'dist '+A.pos.distanceTo(g.P.pos).toFixed(0)+' state '+A.grp.state+' hull '+h0+'->'+Math.round(g.P.parts.hull.hp)+' legs '+g.P.legs.map(L=>Math.round(L.part.hp)).join('/')});
console.log(r,'errors',errs);await b.close();
