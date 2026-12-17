import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();await p.setViewport({width:900,height:420});
const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2000));
const T=async f=>{const r=await p.evaluate(f);return r};
const ev=async(code)=>{const r=await p.evaluate(`(()=>{try{${code}}catch(e){return 'ERR '+e.stack}})()`);if(r)console.log(r)};
await ev(`g.step(30);return [g.P.pos.x.toFixed(1),g.P.pos.z.toFixed(1),g.atBase(),g.foes.length].join(' ')`);
await p.evaluate(()=>g.draw());await p.screenshot({path:'w0.png'});
// walk north toward the town
await ev(`g.inp.y=1;g.step(240);g.inp.y=0;return [g.P.pos.x.toFixed(1),g.P.pos.z.toFixed(1),g.foe&&g.foe.name, g.foes.map(f=>f.grp.state).join()].join(' ')`);
await p.evaluate(()=>g.draw());await p.screenshot({path:'w1.png'});
// teleport near the town patrol and fight
await ev(`const M=g.foes[0];g.P.pos.set(M.pos.x-20,0,M.pos.z-20);g.step(120);return [g.foe&&g.foe.name,g.foes.map(f=>f.grp.state).join(),Math.round(g.P.parts.hull.hp)].join(' ')`);
await p.evaluate(()=>g.draw());await p.screenshot({path:'w2.png'});
await ev(`g.P.pos.set(-66,0,58);g.step(60);return 'swamp '+g.P.pos.y.toFixed(2)`);
await p.evaluate(()=>g.draw());await p.screenshot({path:'w3.png'});
await ev(`g.P.pos.set(68,0,-62);g.step(60);return 'hill '+g.P.pos.y.toFixed(2)`);
await p.evaluate(()=>g.draw());await p.screenshot({path:'w4.png'});
await p.click('#mm');await new Promise(r=>setTimeout(r,500));await p.screenshot({path:'w5.png'});await p.click('#map');
await ev(`g.P.pos.set(-11,0,-35);g.step(20);return 'atbase '+g.atBase()`);
const t0=Date.now();await ev(`g.step(30)`);console.log('30 steps ms',Date.now()-t0);
console.log(await p.evaluate(()=>JSON.stringify(g.info())));
console.log('errors',errs);await b.close();
