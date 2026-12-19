import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>{localStorage.clear();localStorage.setItem('abendrot-xp','3000');localStorage.setItem('abendrot-tree-v','2');localStorage.setItem('abendrot-tree','["a1","aA","m1","mA","mB"]');localStorage.setItem('abendrot-tp','180')});await p.reload();await new Promise(r=>setTimeout(r,2500));await p.evaluate(()=>{g.hq();g.step(5)});


try {
 const result=await p.evaluate(()=>{
  const q=s=>document.querySelector(s),stock=()=>JSON.parse(localStorage.getItem('abendrot-bag')).stock
  const click=text=>{const b=[...q('#ml').querySelectorAll('button')].find(b=>b.textContent.includes(text));if(!b||b.disabled)throw Error(text);b.click()}
  q('#hqn [data-h=mod]').click()
  for(const [slot,name] of [['fc','德系校準鏡座'],['skirt','蘇系加強骨架'],['breech','美系供彈盤'],['hyd','英系工兵步行架'],['skirt','法系鑄造護板'],['fc','瑞系行進瞄具'],['hyd','日系靜音傳動'],['hyd','義系快速傳動'],['hyd','捷系強化懸吊']]){
   q('[data-part='+slot+']').click();click(name)
  }
  click('改造為二型');if(JSON.parse(localStorage.getItem('abendrot-bag')).grades.field_cz!==2)throw Error('二型存檔')
  q('[data-part=stores]').click();click('兌換搶修');click('兌換預備');click('右手彈箱')
  const balance=g.tp()
  q('#mok').click();g.sortie(0,0);g.landSkip()
  const w=g.P.slots.find(w=>w.side==='R');w.am.ap-=4;w.ammo-=4
  const before=w.ammo;g.step(1);q('#useStore').click();g.inp.x=1;g.step(1);g.inp.x=0;g.step(100)
  if(w.ammo!==before)throw Error('移動中斷')
  q('#useStore').click();g.step(100)
  if(w.ammo!==before+4||!q('#useStore').hidden)throw Error('指定武器補彈')
  g.rest0()
  const prepare=()=>{if(!q('#deb').hidden)q('#debok').click();q('#hqn [data-h=mod]').click();q('[data-part=stores]').click();click('不攜帶');[...q('#ml').querySelectorAll('button')].find(b=>b.textContent==='搶修備件').click();q('#mok').click();g.sortie(0,0);g.landSkip()}
  prepare();g.rest0();if(stock().repair!==1)throw Error('撤離返還')
  prepare()
  const leg=g.P.legs[0].part
  leg.hp=1;leg.lame=true;g.step(1);q('#useStore').click();g.step(100)
  if(leg.lame||leg.hp<leg.max*.4||!q('#useStore').hidden)throw Error('腿部搶修')
  g.rest0();q('#debok').click();q('#hqn [data-h=mod]').click();q('[data-part=stores]').click();click('兌換搶修');q('#mok').click()
  prepare();g.kill(g.P);g.hq();if(stock().repair!==0)throw Error('座機損失')
  return {balance,ammo:stock().ammo,spent:stock().spent}
 })
 if(result.balance!==22||result.ammo!==0||result.spent!==32||errs.length)throw Error(JSON.stringify({result,errs}))
 console.log('九國零件採購、混裝、舊券額、彈箱中斷與使用、撤離返庫及損失均通過')
}finally{await b.close()}
