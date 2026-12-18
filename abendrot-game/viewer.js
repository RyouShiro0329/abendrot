// 模型檢視頁：AI 改造的德軍火砲與工事樣品（清單在 vmodels.js）。拖曳旋轉、雙指或滾輪縮放、點部位看說明。
import * as T from 'three';
import {Pipe} from '../renderer/gfx.js';
import {PAL,blMesh} from './models.js';
import {MODELS} from './vmodels.js';
const $=s=>document.querySelector(s),cv=$('#cv'),pipe=new Pipe(cv),scene=new T.Scene(),cam=new T.PerspectiveCamera(34,1,1,200),tgt=new T.Vector3();
let root,cur,sel=null,blink=0,anim=false,yaw=2.4,pit=.55,dist=38;const show={roof:true,earth:true,cas:true};
const add=(k,C,par=root)=>{const m=blMesh(k,C);par.add(m);m.updateMatrixWorld();return m};
const sw=document.createElement('select');sw.id='sel';sw.setAttribute('aria-label','選擇模型');for(const m of MODELS){const o=document.createElement('option');o.value=m.id;o.textContent=m.n;sw.append(o)}
if(MODELS.length>1)$('#ttl').replaceWith(sw);
function load(id){if(root)scene.remove(root);root=new T.Group();root.scale.setScalar(2);scene.add(root);   // 模型以 1/2 比例烘焙
 const D=MODELS.find(m=>m.id==id)||MODELS[0];cur=D.build(root,add,PAL);tgt.set(...cur.tgt);dist=cur.dist;sel=null;show.roof=show.earth=show.cas=true;
 if($('#tn'))$('#tn').textContent=D.n;sw.value=D.id;history.replaceState(null,'','#'+D.id);
 for(const[k,b]of[['roof','#broof'],['earth','#bearth'],['cas','#bcas']])$(b).hidden=!(cur.grp&&cur.grp[k]);const LB={roof:'拿掉屋頂',earth:'拿掉覆土',cas:'只看機構',...cur.lbl};for(const[k,b]of[['roof','#broof'],['earth','#bearth'],['cas','#bcas']])$(b).textContent=LB[k];$('#banim').hidden=!cur.anim;
 const list=$('#list');list.textContent='';for(const[k,n]of cur.INFO){const b=document.createElement('button');b.textContent=n;b.dataset.k=k;b.onclick=()=>pick(k);list.append(b)}$('#desc').hidden=true;vis()}
function vis(){const M=cur.M,g=cur.grp||{};for(const k in M)M[k].visible=true;for(const k of['roof','earth','cas'])if(!show[k])for(const q of g[k]||[])M[q].visible=false;
 $('#bcas').setAttribute('aria-pressed',!show.cas);$('#broof').setAttribute('aria-pressed',!show.roof);$('#bearth').setAttribute('aria-pressed',!show.earth)}
function pick(k){sel=sel===k?null:k;blink=0;for(const b of $('#list').children)b.setAttribute('aria-pressed',b.dataset.k===sel);const it=cur.INFO.find(x=>x[0]===sel);$('#desc').hidden=!it;if(it){$('#dn').textContent=it[1];$('#dd').textContent=it[2];if((cur.inside||[]).includes(k)&&show.roof){show.roof=false;vis()}}}
sw.onchange=()=>load(sw.value);
$('#dx').onclick=()=>pick(sel);
$('#bcas').onclick=()=>{show.cas=!show.cas;vis()};$('#broof').onclick=()=>{show.roof=!show.roof;vis()};$('#bearth').onclick=()=>{show.earth=!show.earth;vis()};
$('#banim').onclick=()=>{anim=!anim;$('#banim').setAttribute('aria-pressed',anim)};
$('#bpanel').onclick=()=>{const p=$('#panel');p.hidden=!p.hidden;$('#bpanel').setAttribute('aria-pressed',!p.hidden)};
// 視角：拖曳轉、雙指或滾輪縮放
// 橫向全螢幕：先試瀏覽器全螢幕＋鎖橫向；做不到（例如 Claude 程式裡的作品視窗）或手機還是直的，就把整頁轉 90 度
let rot=false;const app=$('#app'),VW=()=>rot?innerHeight:innerWidth,VH=()=>rot?innerWidth:innerHeight;
async function full(){if(rot||document.fullscreenElement){rot=false;try{if(document.fullscreenElement)await document.exitFullscreen()}catch(e){}}
 else{try{await document.documentElement.requestFullscreen({navigationUI:'hide'});await screen.orientation.lock('landscape')}catch(e){}
  await new Promise(r=>setTimeout(r,350));rot=innerWidth<innerHeight}
 $('#bfull').setAttribute('aria-pressed',rot||!!document.fullscreenElement);$('#bfull').textContent=rot||document.fullscreenElement?'還原':'橫向全螢幕';resize()}
$('#bfull').onclick=full;
// 清單與說明的拖曳捲動：自己算（瀏覽器原生捲動在整頁轉 90 度時方向會錯、手機上常常滑不動）
for(const el of[$('#list'),$('#desc')]){let id=null,ly=0,mv=0,vel=0,lt=0;
 const Y=e=>rot?-e.clientX:e.clientY;
 el.addEventListener('pointerdown',e=>{id=e.pointerId;ly=Y(e);mv=0;vel=0;lt=performance.now()});
 el.addEventListener('pointermove',e=>{if(e.pointerId!==id)return;const y=Y(e),d=y-ly;ly=y;mv+=Math.abs(d);if(mv>6){if(!el.hasPointerCapture(id))el.setPointerCapture(id);el.scrollTop-=d;const n=performance.now();vel=d/Math.max(1,n-lt);lt=n}});
 const end=e=>{if(e.pointerId!==id)return;id=null;if(mv>6){let v=vel*16;const f=()=>{if(Math.abs(v)<.5)return;el.scrollTop-=v;v*=.92;requestAnimationFrame(f)};requestAnimationFrame(f)}};
 el.addEventListener('pointerup',end);el.addEventListener('pointercancel',end);
 el.addEventListener('click',e=>{if(mv>6){e.stopPropagation();e.preventDefault()}},true);
 el.addEventListener('wheel',e=>{el.scrollTop+=e.deltaY;e.preventDefault()},{passive:false})}

const ptr=new Map();let pd=0;const Z=d=>Math.min(90,Math.max(5,d));
cv.addEventListener('pointerdown',e=>{cv.setPointerCapture(e.pointerId);ptr.set(e.pointerId,[e.clientX,e.clientY]);if(ptr.size==2){const[a,b]=[...ptr.values()];pd=Math.hypot(a[0]-b[0],a[1]-b[1])}});
cv.addEventListener('pointermove',e=>{const o=ptr.get(e.pointerId);if(!o)return;if(ptr.size==1){const dx=rot?e.clientY-o[1]:e.clientX-o[0],dy=rot?o[0]-e.clientX:e.clientY-o[1];yaw-=dx*.008;pit=Math.min(1.45,Math.max(-.05,pit+dy*.006))}ptr.set(e.pointerId,[e.clientX,e.clientY]);if(ptr.size==2){const[a,b]=[...ptr.values()],d=Math.hypot(a[0]-b[0],a[1]-b[1]);if(pd)dist=Z(dist*pd/d);pd=d}});
const up=e=>{ptr.delete(e.pointerId);pd=0};cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
cv.addEventListener('wheel',e=>{e.preventDefault();dist=Z(dist*Math.exp(e.deltaY*.001))},{passive:false});
$('#zin').onclick=()=>dist=Z(dist*.8);$('#zout').onclick=()=>dist=Z(dist*1.25);
addEventListener('contextmenu',e=>e.preventDefault());
function resize(){const W=VW(),H=VH();app.style.cssText=`width:${W}px;height:${H}px;`+(rot?`transform:translate(${innerWidth}px,0) rotate(90deg)`:'');const d=Math.min(devicePixelRatio||1,4),k=Math.max(1,Math.round(Math.min(W,H)*d/340));const w=Math.ceil(W*d/k),h=Math.ceil(H*d/k);pipe.size(w,h);cv.style.width=w*k/d+'px';cv.style.height=h*k/d+'px';cam.aspect=w/h;cam.fov=w<h?52:34;cam.updateProjectionMatrix();document.body.classList.toggle('port',W<H);document.body.classList.toggle('low',H<520);const bar=$('#bar'),pn=$('#panel');pn.style.top=W<H?'':(bar.offsetTop+bar.offsetHeight+6)+'px'}
addEventListener('resize',resize);document.addEventListener('fullscreenchange',()=>{if(!document.fullscreenElement&&!rot){$('#bfull').textContent='橫向全螢幕';$('#bfull').setAttribute('aria-pressed',false)}resize()});resize();load(location.hash.slice(1));
let t=0,last=performance.now();
function frame(now){const dt=Math.min(.05,(now-last)/1000);last=now;t+=dt;
 if(anim&&cur.anim)cur.anim(t);
 if(cur.look)for(const g of cur.look){g.parent.updateMatrixWorld();const l=g.parent.worldToLocal(cam.position.clone()),w=Math.atan2(l.x-g.position.x,l.z-g.position.z),d=Math.atan2(Math.sin(w-g.rotation.y),Math.cos(w-g.rotation.y));g.rotation.y+=d*.08}   // 圓頂感測罩盯著鏡頭（像 AI 在看你）
 if(sel&&blink<2.2){blink+=dt;cur.M[sel].visible=(blink*4|0)%2==0;if(blink>=2.2)vis()}
 cam.position.set(tgt.x+Math.sin(yaw)*Math.cos(pit)*dist,tgt.y+Math.sin(pit)*dist,tgt.z+Math.cos(yaw)*Math.cos(pit)*dist);cam.lookAt(tgt);cam.updateMatrixWorld();
 pipe.draw(scene,cam,tgt);requestAnimationFrame(frame)}
requestAnimationFrame(frame);
window.V={pose:x=>cur.anim&&cur.anim(x),full,tgt:(x,y,z)=>tgt.set(x,y,z),get dist0(){return cur.dist},get rot(){return rot},get M(){return cur.M},set:(y,p,d)=>{yaw=y;pit=p;dist=d},pick,show,vis,load};
