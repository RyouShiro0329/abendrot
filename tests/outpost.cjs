// 先在 abendrot-game 執行 python3 -m http.server 4129 --bind 127.0.0.1，再執行 node tests/outpost.cjs
const puppeteer=require('puppeteer-core'), assert=require('node:assert/strict')
;(async()=>{
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox',process.env.BLOCK_AUTOPLAY?'--autoplay-policy=document-user-activation-required':'--autoplay-policy=no-user-gesture-required','--use-angle=swiftshader','--enable-unsafe-swiftshader']})
try{
const p=await b.newPage(),errs=[]
p.on('pageerror',e=>errs.push(e.message))
await p.evaluateOnNewDocument(()=>{
 window.tracks=[]
 window.Audio=new Proxy(Audio,{construct(C,args){const a=new C(...args);tracks.push(a);return a}})
})
await p.setViewport({width:844,height:390,isMobile:true,hasTouch:true,deviceScaleFactor:1})
await p.goto('http://127.0.0.1:4129/',{timeout:90000})
await p.waitForSelector('#load.ok')
assert.equal(await p.$eval('.release',el=>el.textContent.trim()),require('fs').readFileSync(require('path').join(__dirname,'..','更新說明.txt'),'utf8').split('\n')[0].split(' ').pop())
assert.equal(await p.$eval('#stormSound',el=>el.getAttribute('aria-pressed')),'true')
await p.evaluate(()=>{window.storm=document.querySelector('#load audio')})
if(process.env.BLOCK_AUTOPLAY)await p.touchscreen.tap(30,30)
await p.waitForFunction(()=>storm.currentTime>0&&!storm.paused&&tracks.some(a=>a.src.includes('base-home')&&!a.paused&&a.currentTime>0))
await p.screenshot({path:'outpost.png'})
await p.waitForFunction(()=>tracks.find(a=>a.src.includes('base-home')).currentTime>2)
const before=await p.evaluate(()=>tracks.find(a=>a.src.includes('base-home')).currentTime)
await p.tap('#g2')
await p.waitForFunction(t=>!document.querySelector('#load')&&storm.paused&&!document.querySelector('#hq').hidden&&tracks.find(a=>a.src.includes('base-home')).currentTime+0.04>=t,{},before)
assert.deepEqual(errs,[])
console.log('開場版本號、環境音效預設開啟與進基地不重播正常')
}finally{await b.close()}
})()
