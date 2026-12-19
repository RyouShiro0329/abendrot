export function layoutTools({app,$,loc,VW,VH,rot,open,close}){
 const names={bc:'右臂武器',bg:'左臂武器',bm:'副武器／背包',aa:'切換彈種',st:'移動搖桿',nt:'鎖定',next:'切換部位',fa:'自由瞄準',mm:'小地圖',brief:'作戰任務',bb:'撤離',set:'設定',kills:'擊毀數',bearing:'方位尺',vitals:'車體耐久',rounds:'行進速度',selfXR:'座機受損圖',enemyXR:'敵機受損圖'};
 const keys=Object.keys(names),btn=keys.slice(0,12),types=['雙指','三指','四指','左撇子','自訂一','自訂二','自訂三'],storeKey='abendrot-layout-1'
 const copy=x=>JSON.parse(JSON.stringify(x)),limit=(x,l,h)=>Math.min(h,Math.max(l,x))
 let saved={active:0,slots:[null,null,null]},active=false,work,sel='bc',past=[],future=[],drag,measure={},boxes={},signature='',restore=()=>{},message=''
 try{let v=JSON.parse(localStorage.getItem(storeKey));if(v&&types[v.active]&&v.slots?.length===3)saved=v}catch{}
 const panel=document.createElement('section')
 panel.id='layoutEdit';panel.hidden=true;app.append(panel)
 panel.innerHTML='<div id="handles"></div><div id="tools"><header>按鍵配置<button id="fold">收合</button><button id="side">換邊</button></header><div id="options"><div class="pair"><select aria-label="套用配置" id="profile">'+types.map((n,i)=>'<option value="'+i+'">'+n+'</option>').join('')+'</select><select aria-label="儲存位置" id="dest"><option value="4">存至自訂一</option><option value="5">存至自訂二</option><option value="6">存至自訂三</option></select></div><div class="pair"><select aria-label="編輯項目" id="which">'+keys.map(k=>'<option value="'+k+'">'+names[k]+'</option>').join('')+'</select><button id="hideKey"></button></div>'+[['size','外觀大小',50],['hit','觸控範圍',50],['alpha','不透明度',10]].map(([k,n,min])=>'<label>'+n+'<input type="range" id="'+k+'" min="'+min+'" max="'+(k==='alpha'?100:200)+'" step="5"><output></output></label>').join('')+'<div class="pair"><button id="undo">復原</button><button id="redo">重做</button><button id="grid">格線</button><button id="resetUI">重設</button></div><div id="note"></div><div class="pair"><button id="discard">取消</button><button id="commit">儲存並套用</button></div></div></div>'
 const tools=$('#tools'),layer=$('#handles'),css=document.createElement('style')
 document.head.append(css)
 const nodes={},pads={}
 for(const k of keys){
  const el=document.createElement('div');el.dataset.key=k;el.className='handle';el.innerHTML='<i></i><span></span>';nodes[k]=el;layer.append(el)
 }
 for(const k of btn){
  const el=$('#'+k),pad=document.createElement('div')
  pad.className='touchPad';pad.hidden=true;app.append(pad);pads[k]=pad
  pad.onpointerdown=e=>{
   if(el.disabled||el.hidden||!el.offsetWidth)return
   e.preventDefault()
   if(el.onclick)el.onclick(e)
   else{el.onpointerdown?.(e);if(k==='bm')pad.setPointerCapture(e.pointerId)}
  }
  for(const ev of ['pointerup','pointercancel'])pad.addEventListener(ev,e=>{if(k==='bm')el.dispatchEvent(new PointerEvent(ev,{pointerId:e.pointerId}))})
 }
 function preset(i){
  const move=(x,y)=>({x,y}),layout={}
  if(i===1||i===2){layout.bg=move(.075,.145);layout.mm={x:.074,y:.46,size:85,hit:85};layout.bb=move(.225,.305)}
  if(i===2){layout.bc=move(.922,.145);layout.enemyXR={x:.718,y:.19,size:80}}
  if(i===3)for(const k of ['st','fa','next','nt','bc','bg','aa','bm'])layout[k]={mirror:true}
  return layout
 }
 function get(v){return v.active<4?preset(v.active):v.slots[v.active-4]||{}}
 function rect(el){
  const r=el.getBoundingClientRect(),p=loc({clientX:r.left+r.width/2,clientY:r.top+r.height/2})
  return {x:p[0],y:p[1],w:rot()?r.height:r.width,h:rot()?r.width:r.height}
 }
 function base(){
  css.textContent=''
  measure={}
  for(const k of keys){
   if(k.endsWith('XR'))continue
   const el=$('#'+k),d=rect(el);if(d.w&&d.h)measure[k]=d
  }
  const W=VW(),H=VH(),m=Math.min(.135*W,.255*H),n=Math.min(.23*W,.405*H)
  measure.selfXR={x:W/2,y:H*.99-m/2,w:m,h:m}
  measure.enemyXR={x:W*.988-n/2,y:H*.035+n*.31,w:n,h:n*.62}
 }
 function calc(k,c={}){
  const d=measure[k];if(!d)return null
  let size=(c.size||100)/100,hit=btn.includes(k)?(c.hit||100)/100:size
  const W=VW(),H=VH(),cap=Math.min((W-4)/d.w,(H-(k==='enemyXR'?24:4))/d.h)
  size=Math.min(size,cap);hit=Math.min(hit,cap)
  const w=d.w*Math.max(size,hit),h=d.h*Math.max(size,hit)
  let x=c.x!=null?c.x*W:c.mirror?W-d.x:d.x,y=c.y!=null?c.y*H:d.y
  x=limit(x,w/2+1,W-w/2-1);y=limit(y,h/2+1,H-h/2-(k==='enemyXR'?21:1))
  return {x,y,w,h,size,hit,alpha:(c.alpha||100)/100,hide:c.hide}
 }
 function place(el,x,y,w,h){Object.assign(el.style,{left:x-w/2+'px',top:y-h/2+'px',width:w+'px',height:h+'px'})}
 function render(){
  const map=active?work.data:get(saved);boxes={};let rules=''
  for(const k of keys){
   const d=measure[k],c=map[k]||{},b=calc(k,c),node=nodes[k],pad=pads[k]
   if(pad)pad.hidden=true
   node.hidden=!b;if(!b)continue
   boxes[k]=b
   const {x,y,size,alpha,hit,hide}=b,proxy=!active&&!hide&&pad&&hit!==size
   if(!k.endsWith('XR')&&(map[k]||active)){
    rules+='#app #'+k+'{translate:'+(x-d.x)+'px '+(y-d.y)+'px!important;scale:'+size+'!important;opacity:calc('+alpha+' * var(--ui,1))!important;'+(hide?'visibility:hidden!important;':'')+(proxy?'pointer-events:none!important;':'')+'}'
   }
   if(proxy){place(pad,x,y,d.w*hit,d.h*hit);pad.hidden=false}
   if(!active)continue
   place(node,x,y,b.w,b.h)
   node.className='handle'+(k===sel?' chosen':'')+(hide?' muted':'')+(k.endsWith('XR')?' schematic':'')
   place(node.firstChild,b.w/2,b.h/2,d.w*hit,d.h*hit)
   node.lastChild.textContent=hide||k.endsWith('XR')?names[k]:''
   node.style.opacity=k.endsWith('XR')?alpha:1
  }
  css.textContent=rules
  if(!active)return
  const warnings=new Set()
  for(const a of keys)for(const b of keys){
   if(a===b||(!btn.includes(a)&&!btn.includes(b)))continue
   const A=boxes[a],B=boxes[b];if(!A||!B||A.hide||B.hide||(!map[a]&&!map[b]))continue
   if(Math.abs(A.x-B.x)<(A.hit*measure[a].w+B.hit*measure[b].w)/2-2&&Math.abs(A.y-B.y)<(A.hit*measure[a].h+B.hit*measure[b].h)/2-2){warnings.add(a);warnings.add(b)}
  }
  for(const k of warnings)nodes[k].classList.add('warn')
  const cur=map[sel]||{}
  $('#which').value=sel;$('#profile').value=work.profile;$('#dest').value=work.dest
  $('#hideKey').textContent=cur.hide?'顯示':'隱藏';$('#undo').disabled=!past.length;$('#redo').disabled=!future.length
  for(const k of ['size','hit','alpha']){
   const e=$('#'+k);e.value=cur[k]||100;e.disabled=k==='hit'&&!btn.includes(sel);e.nextSibling.textContent=e.disabled?'—':e.value+'%'
  }
  $('#note').textContent=message||(warnings.size?'觸控重疊　'+[...warnings].map(k=>names[k]).join('、'):cur.hide?'可從清單選取隱藏項目':'拖曳定位　虛線為觸控範圍')
 }
 function record(){past.push(copy(work));if(past.length>80)past.shift();future=[];message=''}
 function modify(){work.dirty=true;return work.data[sel]??={}}
 function select(k){sel=k;message='';render()}
 $('#which').onchange=e=>select(e.target.value)
 $('#profile').onchange=e=>{record();const i=+e.target.value;work={profile:i,dest:i>=4?i:work.dest,data:copy(get({...saved,active:i})),dirty:false};render()}
 $('#dest').onchange=e=>{record();work.dest=+e.target.value;work.dirty=true;render()}
 $('#undo').onclick=()=>{if(past.length){future.push(work);work=past.pop();message='';render()}}
 $('#redo').onclick=()=>{if(future.length){past.push(work);work=future.pop();message='';render()}}
 $('#resetUI').onclick=()=>{record();work.data={};work.dirty=true;render()}
 $('#hideKey').onclick=()=>{record();const c=modify();c.hide=!c.hide;render()}
 $('#grid').onclick=e=>e.target.setAttribute('aria-pressed',panel.classList.toggle('lines'))
 $('#fold').onclick=e=>{const off=tools.classList.toggle('folded');e.target.textContent=off?'展開':'收合'}
 $('#side').onclick=()=>tools.classList.toggle('reverse')
 for(const k of ['size','hit','alpha']){
  const el=$('#'+k)
  el.onpointerdown=record;el.onkeydown=record
  el.oninput=()=>{modify()[k]=+el.value;render()}
 }
 layer.onpointerdown=e=>{
  const k=e.target.closest('.handle')?.dataset.key;if(!k||drag)return
  e.preventDefault();select(k);const [x,y]=loc(e);drag={id:e.pointerId,x,y,b:boxes[k]};layer.setPointerCapture(e.pointerId)
 }
 layer.onpointermove=e=>{
  if(!drag||e.pointerId!==drag.id||!drag.b)return
  const [x,y]=loc(e),dx=x-drag.x,dy=y-drag.y
  if(!drag.moved){if(Math.hypot(dx,dy)<3)return;record();drag.moved=true}
  const c=modify(),snap=t=>panel.classList.contains('lines')?Math.round(t*20)/20:t
  c.x=snap((drag.b.x+dx)/VW());c.y=snap((drag.b.y+dy)/VH());render()
  c.x=boxes[sel].x/VW();c.y=boxes[sel].y/VH()
 }
 layer.onpointercancel=layer.onpointerup=layer.onlostpointercapture=()=>drag=null
 function end(){
  active=false;panel.hidden=true;app.classList.remove('editing');restore();clear();close()
 }
 $('#discard').onclick=end
 $('#commit').onclick=()=>{
  const next=copy(saved);next.active=work.profile
  if(work.dirty&&work.dest!==work.profile&&saved.slots[work.dest-4]&&message!=='再次按儲存，覆蓋'+types[work.dest]){message='再次按儲存，覆蓋'+types[work.dest];render();return}
  if(work.dirty){next.active=work.dest;next.slots[work.dest-4]=work.data}
  try{localStorage.setItem(storeKey,JSON.stringify(next))}catch{message='無法儲存，請確認瀏覽器允許本機儲存';render();return}
  saved=next;end()
 }
 function clear(){signature='';css.textContent='';boxes={};for(const p of Object.values(pads))p.hidden=true}
 function start(){
  if(active)return
  active=true;clear();past=[];future=[];message='';sel='bc'
  work={profile:saved.active,dest:saved.active>=4?saved.active:4,data:copy(get(saved)),dirty:false}
  restore=open();app.classList.add('editing');panel.hidden=false;tools.classList.remove('folded','reverse');$('#fold').textContent='收合'
  base();render()
 }
 function update(playing){
  if(active)return
  if(!playing){if(signature)clear();return}
  const s=[VW(),VH(),$('#aa').hidden,$('#bm').hidden,app.classList.contains('ops')].join(':')
  if(signature!==s){signature=s;base();render()}
 }
 function inset(k,x,y,w,h,ratio){
  const b=boxes[k];if(!b)return {x,y,w,h,alpha:1}
  w=Math.round(w*b.size);h=Math.round(h*b.size)
  return {x:Math.round(b.x*ratio-w/2),y:Math.round((VH()-b.y)*ratio-h/2),w,h,alpha:b.hide?0:b.alpha}
 }
 addEventListener('resize',()=>requestAnimationFrame(()=>{signature='';if(active){app.classList.toggle('ops',VW()>VH());base();render()}}))
 addEventListener('keydown',e=>{if(active){if(e.key==='Escape')end();e.stopImmediatePropagation()}},true)
 return {start,update,inset,cancel:end,get active(){return active}}
}
