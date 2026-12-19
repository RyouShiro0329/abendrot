// 座標沿用前線哨所封面的 1774 × 887 畫布
export function outpost(root,volume=1,snd=1){
 const canvas=root.querySelector('canvas'),ctx=canvas.getContext('2d')
 const sound=root.querySelector('audio'),button=root.querySelector('#stormSound')
 const reduced=matchMedia('(prefers-reduced-motion: reduce)')
 const front=root.querySelector('.front'),roman=root.querySelector('.roman'),title=root.querySelector('h1'),launch=root.querySelector('.launch')
 let elapsed=0,last=0,skip=false,audible=!!snd,playStarted=false,btnIdleAtGesture=false
 button.setAttribute('aria-pressed',String(audible))
 const clamp=x=>Math.max(0,Math.min(1,x)),ease=x=>clamp(x)**2*(3-2*clamp(x))
 const sin=Math.sin,cos=Math.cos
 const motes=Array.from({length:1550},()=>[Math.random(),Math.random(),Math.random(),Math.random()])
 const roof=[[653,158],[767,112],[867,77],[1040,69],[1083,133],[1178,81],[1234,69],[1303,82],[1375,95],[1428,73],[1579,49],[1665,59]]
 const fires=[[1050,394],[1091,391],[1170,391],[1209,384],[1241,390],[1401,380],[1428,378]]
 const mask=new Path2D('M633 166 L827 75 994 59 1215 68 1400 92 1550 57 1774 65 1774 402 1647 449 1630 370 1560 331 1489 387 1460 511 1290 554 1153 557 1000 569 768 577 683 545Z')
 // 依封面亮度產生受光圖。天空透光，濕網繩邊緣反光，暗部保留陰影。
 let exposure
 const source=new Image()
 source.onload=()=>{
  if(!root.isConnected)return
  const layer=document.createElement('canvas')
  layer.width=1774;layer.height=580
  const c=layer.getContext('2d')
  c.drawImage(source,0,0)
  const pixels=c.getImageData(0,0,layer.width,layer.height),data=pixels.data
  for(let y=0;y<layer.height;y++)for(let x=470;x<layer.width;x++){
   const i=(y*layer.width+x)*4
   const light=data[i+1],edge=Math.max(0,light-data[i-7])
   const sky=ease((light-12)/96)
   const scatter=.045+.94*sky+Math.min(.52,edge/130)
   const reach=ease((x-470)/380)*(1-ease((y-360)/220))
   const distance=Math.exp(-(((x-1270)/610)**2+((y-151)/313)**2))
   const f=scatter*reach*distance
   data[i]=111;data[i+1]=165;data[i+2]=226;data[i+3]=255*clamp(f)
  }
  c.putImageData(pixels,0,0);c.clearRect(0,0,470,layer.height)
  exposure=layer
 }
 if(!reduced.matches)source.src=getComputedStyle(root).getPropertyValue('--outpost').match(/data:image[^")]+/)[0]
 const sprites={}
 function glow(x,y,w,h,rgb,a){
  if(a<.002)return
  if(!sprites[rgb]){
   const s=document.createElement('canvas');s.width=s.height=160
   const c=s.getContext('2d'),g=c.createRadialGradient(80,80,0,80,80,80)
   for(const [at,alpha] of [[0,1],[.22,.68],[.56,.22],[1,0]])g.addColorStop(at,'rgba('+rgb+','+alpha+')')
   c.fillStyle=g;c.fillRect(0,0,160,160);sprites[rgb]=s
  }
  ctx.globalAlpha=clamp(a);ctx.drawImage(sprites[rgb],x-w,y-h,w*2,h*2)
 }
 function weather(t){
  const W=root.clientWidth,H=root.clientHeight
  if(!W||!H)return
  const d=Math.min(devicePixelRatio,1600/W,900/H)
  if(canvas.width!==Math.round(W*d)||canvas.height!==Math.round(H*d)){
   canvas.width=Math.round(W*d);canvas.height=Math.round(H*d)
  }
  const z=Math.max(W/1774,H/887)
  ctx.resetTransform();ctx.clearRect(0,0,canvas.width,canvas.height)
  ctx.setTransform(d*z,0,0,d*z,(W-1774*z)*.75*d,(H-887*z)*.48*d)
  const pulse=(at,decay)=>t<at?0:Math.exp((at-t)/decay)*ease((t-at)*35)
  const flash=pulse(1.74,.26)+.38*pulse(1.95,.27)+.86*pulse(14.68,.38)
  ctx.save()
  ctx.globalCompositeOperation='lighter'
  if(flash>.002){
   if(exposure){ctx.globalAlpha=flash*.88;ctx.drawImage(exposure,0,0)}
   else glow(1260,145,810,480,'164,203,255',flash*.48)
   glow(1400,241,340,104,'252,246,218',flash*.52)
   for(const [x,y] of roof)glow(x,y,6,10,'177,213,255',flash*.82)
  }
  ctx.clip(mask)
  for(const [i,[x,y]] of fires.entries()){
   const a=.55+.2*sin(t*7+i)+.18*cos(13*t+i*7)+.1*sin(28*t+i)
   glow(x,y,39,34,'255,89,15',a*.46)
   glow(x,y-3,7,10*a,'255,162,41',a*.92)
   glow(x,y+78,7,15,'240,118,38',a*.16)
  }
  for(const [at,x,y] of [[4.28,1115,389],[7.92,1430,378],[8.22,1406,379],[19.6,1238,384]]){
   const a=pulse(at,.39)
   glow(x,y,120,77,'247,100,28',a*.83);glow(x,y-4,26,20,'255,217,141',a*1.6)
   glow(x,y+70,13,29,'255,147,58',a*.48)
  }
  ctx.globalCompositeOperation='source-over'
  for(const [x,y] of [[1210,385],[1427,375],[1092,387]]){
   for(let i=0;i<21;i++){
    const u=(t*.082+i/21+x*.13)%1,r=12+u*71
    glow(x+u*73+sin(u*9+i)*u*23,y-179*u,r,r*.89,'20,26,32',.13*sin(Math.PI*u))
   }
  }
  const wind=.033+.027*sin(t*.85)
  ctx.lineCap='round'
  for(let layer=0;layer<3;layer++){
   ctx.lineWidth=[.78,1.32,1.94][layer];ctx.strokeStyle='#d6e5ed';ctx.globalAlpha=[.21,.31,.39][layer]+flash*.14
   ctx.beginPath()
   for(let i=0;i<[990,450,110][layer];i++){
    const [a,b,c,e]=motes[i+[0,990,1440][layer]]
    const h=(b+t*(.78+.48*c+layer*.58))%1
    const y=660*h,x=630+a*1230-h*wind*660+7*sin(t*.9+e*7)
    const len=(5+layer*10)*(.52+e)
    ctx.moveTo(x,y);ctx.lineTo(x-len*wind,y+len)
   }
   ctx.stroke()
  }
  for(let i=0;i<85;i++){
   const [a,b,c]=motes[i],u=(t*3+c)%1
   ctx.globalAlpha=(1-u)*.37;ctx.lineWidth=1
   ctx.beginPath();ctx.ellipse(760+a*655,438+b*106,1+u*8,.4+u*1.4,0,0,Math.PI*2);ctx.stroke()
  }
  ctx.restore()
  ctx.globalCompositeOperation='lighter'
  for(let i=0;i<roof.length;i++){
   const [x,y]=roof[i],u=(t*(.49+i%4*.12)+i*.347)%1
   const fall=Math.max(0,u-.56)*2.3,yy=y+fall*fall*620
   glow(x-3*fall,yy,4,3+u*7+fall*15,'190,219,241',(.68+flash*.48)*ease(u*4)*(1-ease((yy-445)/125)))
  }
  const flicker=.55+.23*sin(t*6)+.12*sin(t*17.5)+.09*sin(t*25)+.11*cos(t*3)
  glow(1563,580,184,190,'255,122,32',.14+.24*flicker)
  glow(1562+sin(8*t)*2,583-5*flicker,12,20+13*flicker,'255,196,98',flicker)
  glow(1480,798,258,59,'255,126,41',.2*flicker)
  glow(1548,781,34,8,'255,172,63',.45*flicker)
  glow(1182,700,540,240,'138,180,240',flash*.16)
  ctx.globalAlpha=1;ctx.globalCompositeOperation='source-over'
 }
 function reveal(time){
  const t=skip||reduced.matches?9:time
  root.style.opacity=.03+.97*ease(t/1.65)
  roman.style.opacity=ease((t-1.65)/1.28)
  title.style.opacity=ease((t-2.56)/1.44)
  launch.style.opacity=ease((t-3.56)/1.21)
  launch.style.setProperty('--spread',ease((t-3.56)/1.14))
 }
 const playStorm=()=>{
  if(!audible)return
  sound.volume=.62*volume
  const p=sound.play()
  if(p&&p.then)p.then(()=>{if(audible&&!sound.paused)playStarted=true}).catch(()=>{})
 }
 const unlock=()=>{skip=true;reveal(9);playStorm()}
 const onBtnGesture=()=>{btnIdleAtGesture=audible&&sound.paused}
 root.addEventListener('pointerdown',unlock);root.addEventListener('pointerup',unlock);front.addEventListener('focusin',unlock)
 addEventListener('keydown',unlock);addEventListener('touchstart',unlock,{passive:true})
 button.addEventListener('pointerdown',onBtnGesture);button.addEventListener('keydown',onBtnGesture)
 playStorm()
 button.onclick=async e=>{
  e.stopPropagation()
  skip=true;reveal(9)
  if(audible&&(btnIdleAtGesture||(sound.paused&&!playStarted))){
   btnIdleAtGesture=false
   playStorm()
   button.setAttribute('aria-pressed','true')
   return
  }
  btnIdleAtGesture=false
  audible=!audible
  if(audible){try{sound.currentTime=0;sound.volume=.62*volume;await sound.play();playStarted=true}catch{}}
  else{sound.pause();playStarted=false}
  button.setAttribute('aria-pressed',String(audible))
 }
 function visibility(){
  last=0
  if(document.hidden)sound.pause()
  else playStorm()
 }
 document.addEventListener('visibilitychange',visibility)
 reveal(0)
 return {
  tick(now){
   if(!ctx||reduced.matches){unlock();canvas.hidden=true;return}
   canvas.hidden=false
   if(last&&now-last<32)return
   if(last)elapsed+=(now-last)/1000
   last=now
   reveal(elapsed);weather(audible&&!sound.paused?sound.currentTime:elapsed%24)
  },
  stop(){sound.pause();document.removeEventListener('visibilitychange',visibility);removeEventListener('keydown',unlock);removeEventListener('touchstart',unlock)}
 }
}
