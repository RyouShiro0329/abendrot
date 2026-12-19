import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>{localStorage.clear();localStorage.setItem('abendrot-xp','3000');localStorage.setItem('abendrot-tree-v','2');localStorage.setItem('abendrot-tree','["a1","aA","m1","mA","mB"]');localStorage.setItem('abendrot-tp','80')});await p.reload();await new Promise(r=>setTimeout(r,2500));await p.evaluate(()=>{g.hq();g.step(5)});

try {
 const result=await p.evaluate(()=>{
  document.querySelector('#hqn [data-h=mod]').click()
  function equip(slot,name){
   document.querySelector('[data-part="'+slot+'"]').click()
   document.querySelector('#ml button[title="'+name+'"]').click()
   return g.asm().mod[slot]
  }
  const t=Number(localStorage.getItem('abendrot-buy')||0)
  const items=[equip('hyd','低噪音液壓泵'),equip('skirt','腿部護套'),equip('sup','快拆工具架'),equip('sup','備用彈鏈箱'),equip('breech','備用主砲彈架')]
  document.querySelector('#mok').click();g.sortie(0,0);g.landSkip()
  return {items,cost:Number(localStorage.getItem('abendrot-buy'))-t,ammo:g.P.slots.find(w=>w.w==='gat').ammo}
 })
 if(result.items.join()!=='quiet,boots,tools,belt,reserve'||result.cost!==32||result.ammo!==1800||errs.length)throw Error(JSON.stringify({result,errs}))
 console.log('五件裝備可從整備頁裝上，採購扣點與出擊彈量正確')
}finally{await b.close()}
