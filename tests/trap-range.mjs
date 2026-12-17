// 敵人耐久、射程差異、誘敵圈套（v0.60.0）
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>localStorage.clear());await p.reload();await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>{g.hq();g.step(5);g.sortie(0,0)});await p.evaluate(()=>{let i=0;while(g.dropS&&i++<900)g.step(1);g.step(30)});
console.log('耐久與射程',await p.evaluate(()=>{const o={};for(const M of g.foes){const k=M.name;if(o[k])continue;o[k]=`車體${M.parts.hull.max} 射程${M.rng??'-'}/${M.prng??'-'}/${M.hrng??'-'}`}return JSON.stringify(o,null,0)}));
// 把玩家放到誘餌小隊旁邊，讓它們發現玩家
const r=await p.evaluate(()=>{const gs=g.grps(),L=gs.find(x=>x.n=='誘餌小隊'),A=gs.find(x=>x.n=='北側要道伏擊組'),lm=g.foes.filter(M=>M.grp===L),am=g.foes.filter(M=>M.grp===A);const P=g.pl();P.pos.set(lm[0].pos.x-25,P.pos.y,lm[0].pos.z);P.parts.hull.hp=P.parts.hull.max=1e6;
 const out=[];for(let i=0;i<80;i++){g.step(30);// 玩家跟在誘餌後面 22 公尺
  const c=lm.filter(M=>M.alive)[0];if(c){const dx=c.pos.x-P.pos.x,dz=c.pos.z-P.pos.z,d=Math.hypot(dx,dz);if(d>22){P.pos.x+=dx/d*(d-22);P.pos.z+=dz/d*(d-22)}}
  out.push(`${i}s 誘餌${L.state}${L.lured?'/已退到':''} 位置${c?Math.round(c.pos.x)+','+Math.round(c.pos.z):'-'} 伏擊${A.state}${A.sprung?'/已觸發':''}`);if(A.sprung)break}
 return out.filter((x,i,a)=>i%5==0||i==a.length-1)});
console.log(r.join('\n'));await p.evaluate(()=>g.draw());await p.screenshot({path:'trap.png'});
console.log(errs);await b.close();
