import puppeteer from 'puppeteer-core';
// 天賦：四條路線、前置、二選一、軍階點數上限、免費重置、舊存檔移轉
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);
await p.evaluate(()=>{localStorage.clear();localStorage.setItem('abendrot-xp','0')});await p.reload();await new Promise(r=>setTimeout(r,2500));
await p.evaluate(()=>g.hq());await p.evaluate(()=>document.querySelector('#hqn [data-h=sk]').click());await new Promise(r=>setTimeout(r,200));

const snap=()=>p.evaluate(()=>({br:document.querySelectorAll('#sk .skb button').length,cap:g.sk.cap(),left:g.sk.left(),spent:g.sk.spent(),ts:g.sk.TS,icons:[...document.querySelectorAll('#sk .ico')].map(e=>e.dataset.icon).filter(Boolean).length}));
const s0=await snap();
if(s0.br!==4)errs.push('應有 4 條路線，實際 '+s0.br);
if(s0.cap!==6)errs.push('二等兵上限應為 6，實際 '+s0.cap);
if(!s0.icons)errs.push('天賦節點應有 data-icon');

// 前置未滿：核心不能投入
await p.evaluate(()=>g.sk.buy('fX'));
if((await p.evaluate(()=>g.sk.TS)).includes('fX'))errs.push('前置未滿不該投入彈藥架獵手');

await p.evaluate(()=>{g.sk.buy('f1');g.sk.buy('f2');g.sk.buy('fA')});
let ts=await p.evaluate(()=>g.sk.TS);
if(!ts.includes('fA'))errs.push('應能投入脫殼穿甲彈教範');
await p.evaluate(()=>g.sk.buy('fB'));
ts=await p.evaluate(()=>g.sk.TS);
if(ts.includes('fB'))errs.push('高爆彈教範應與脫殼二選一');

// 點數上限：二等兵 6 點，f1+f2+fA=4，再投 f3+f4=3 會超過
await p.evaluate(()=>{g.sk.buy('f3');g.sk.buy('f4')});
const spent=await p.evaluate(()=>g.sk.spent());
if(spent>6)errs.push('二等兵投入超過上限：'+spent);

await p.evaluate(()=>g.sk.reset());
if((await p.evaluate(()=>g.sk.TS)).length)errs.push('免費重置後應清空');
if((await p.evaluate(()=>g.sk.left()))!==6)errs.push('重置後剩餘點數應回到上限');

// 上尉上限 32
await p.evaluate(()=>{g.setXp(3000);g.sk.reset()});
if((await p.evaluate(()=>g.sk.cap()))!==32)errs.push('上尉上限應為 32');

// 舊存檔移轉：舊節點對應、互斥只留一邊、超過上限會裁掉
await p.evaluate(()=>{localStorage.clear();localStorage.setItem('abendrot-xp','0');localStorage.setItem('abendrot-tp','40');localStorage.setItem('abendrot-tree',JSON.stringify(['f1','f2','f_he','f_apds','e1','a1','a_add','m_lite']))});
await p.reload();await new Promise(r=>setTimeout(r,2500));
const mig=await p.evaluate(()=>({ts:JSON.parse(localStorage.getItem('abendrot-tree')||'[]'),v:localStorage.getItem('abendrot-tree-v'),tp:localStorage.getItem('abendrot-tp'),spent:g.sk.spent(),cap:g.sk.cap()}));
if(mig.v!=='2')errs.push('移轉後應寫入 tree-v=2');
if(mig.tp!=='40')errs.push('技術點應保留，實際 '+mig.tp);
if(mig.ts.includes('fA')&&mig.ts.includes('fB'))errs.push('移轉後不該同時保留兩條互斥教範');
if(mig.ts.includes('aA')&&mig.ts.includes('aB'))errs.push('移轉後不該同時保留重裝與輕甲');
if(mig.spent>mig.cap)errs.push('移轉後投入超過軍階上限');
if(!mig.ts.includes('f1')&&!mig.ts.includes('a1'))errs.push('移轉後應留下能對應的舊節點');

await p.evaluate(()=>g.hq());await p.evaluate(()=>document.querySelector('#hqn [data-h=sk]').click());
await p.screenshot({path:'sk0.png'});
console.log(JSON.stringify(await snap()),JSON.stringify(mig),errs);await b.close();
if(errs.length)process.exit(1);
