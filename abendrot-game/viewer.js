// 模型檢視頁（樣品）：R677 側射砲廓＋AI 改造的 8.8 公分 PaK 43/41。拖曳旋轉、雙指或滾輪縮放、點部位看說明。
import * as T from 'three';
import {Pipe} from '../renderer/gfx.js';
import {PAL,blMesh} from './models.js';
const $=s=>document.querySelector(s),cv=$('#cv'),pipe=new Pipe(cv),scene=new T.Scene(),cam=new T.PerspectiveCamera(34,1,1,200),tgt=new T.Vector3(0,1.6,-1.5);
const root=new T.Group();root.scale.setScalar(2);scene.add(root);   // 模型以 1/2 比例烘焙
const add=(k,C,par=root)=>{const m=blMesh(k,C);par.add(m);m.updateMatrixWorld();return m};
const CON=PAL.conc,GUN=PAL.slate;
const M={};
for(const k of['shell','roof','earth','exh'])M[k]=add('c677_'+k,CON);
for(const k of['gen','mag','ctl','peri'])M[k]=add('c677_'+k,GUN);
const car=new T.Group();root.add(car);M.car=add('c677_car',GUN,car);
const gunG=new T.Group();gunG.position.set(0,.65,.1);car.add(gunG);M.gun=add('c677_gun',GUN,gunG);
// 部位說明（依改造構想文件）
const INFO=[
 ['shell','砲廓本體（R677）','2 公尺鋼筋混凝土。射口做成階梯狀往外變寬，給砲 56° 的射界；左側翼牆往前伸，擋住從海上打來的直射，所以只能沿著海灘側射。後面有鋼門和擋爆短牆。'],
 ['roof','屋頂','2 公尺厚的頂板，上面有觀測鏡、排氣管、進氣口。可以用上方「屋頂」鍵拿掉看內部。'],
 ['car','砲架與自動裝填','PaK 43/41 原本的開腳砲架，輪子拆掉只剩輪轂。砲手座位和手輪都拆了：左邊換成方向伺服馬達＋齒輪箱，小齒輪咬著地板上的弧軌；右邊是高低伺服。砲閂右後方是彈盤與擺臂，後面一支長液壓缸是推彈器；砲閂下方的滑槽把彈殼送進收殼籃。【弱點】推彈器、伺服馬達。'],
 ['gun','砲身','8.8 公分 L/71 長砲管、雙孔砲口制退器、半自動橫楔式砲閂（開火後自己退殼，原本就是這樣）。拉火繩換成砲閂右側的電擊發盒。'],
 ['mag','彈藥室與輸送槽','後室右半是三層彈架。鏈條輸送槽從彈架沿地板穿過隔牆門，送到砲架中央的直立升降井，再頂上彈盤。升降井在旋轉中心，砲怎麼轉都接得到彈。【弱點】輸送槽斷了，只剩彈盤上那一發。'],
 ['gen','柴油發電機組','後室左半：六缸柴油引擎、飛輪、發電機、散熱器、燃油桶。所有伺服、推彈器油壓泵、控制櫃都靠它供電。排氣管穿過屋頂。【弱點】打掉發電機（或屋頂排氣管），砲停在原本方向，只能打蓄壓器裡剩下的幾發。'],
 ['exh','排氣管與進氣口','屋頂上唯一看得到的動力痕跡：排氣管會冒煙，旁邊是發電機室的蘑菇形進氣口。從後方或上方打得到。'],
 ['ctl','控制櫃（大腦）與蓄壓器','砲室右後角的裝甲控制櫃：真空管與繼電器的控制電路，有散熱百葉。收觀測鏡與外部觀測所的座標，驅動伺服、推彈器、擊發。旁邊兩支高壓瓶是液壓蓄壓器。電纜分別接到發電機、砲架中心、牆上電纜架。【弱點】打掉控制櫃整門停擺。'],
 ['peri','觀測鏡（AI 的眼睛）','從屋頂伸出的潛望式觀測鏡，紅色鏡片朝射口方向；另一個紅色鏡片是砲架上的瞄準鏡。這是全模型唯二的紅眼。【弱點】打掉觀測鏡，散布變大，只能靠外部觀測所。'],
 ['earth','覆土','兩側與後面堆土植草，只留射口和翼牆，海上看不到射口。'],
];
const show={roof:true,earth:true,cas:true};
function vis(){for(const k in M)M[k].visible=true;M.roof.visible=show.roof;M.exh.visible=show.roof;M.peri.visible=true;M.earth.visible=show.earth&&show.cas;if(!show.cas){M.shell.visible=M.roof.visible=M.exh.visible=false}$('#bcas').setAttribute('aria-pressed',!show.cas);$('#broof').setAttribute('aria-pressed',!show.roof);$('#bearth').setAttribute('aria-pressed',!show.earth)}
// 介面
const list=$('#list');
for(const[k,n,d]of INFO){const b=document.createElement('button');b.textContent=n;b.dataset.k=k;b.onclick=()=>pick(k);list.append(b)}
let sel=null,blink=0;
function pick(k){sel=sel===k?null:k;blink=0;for(const b of list.children)b.setAttribute('aria-pressed',b.dataset.k===sel);const it=INFO.find(x=>x[0]===sel);$('#desc').hidden=!it;if(it){$('#dn').textContent=it[1];$('#dd').textContent=it[2];if(['gen','mag','ctl','car','gun'].includes(k)&&show.roof){show.roof=false;vis()}}}
$('#dx').onclick=()=>pick(sel);
$('#bcas').onclick=()=>{show.cas=!show.cas;vis()};$('#broof').onclick=()=>{show.roof=!show.roof;vis()};$('#bearth').onclick=()=>{show.earth=!show.earth;vis()};
let anim=false;$('#banim').onclick=()=>{anim=!anim;$('#banim').setAttribute('aria-pressed',anim)};
$('#bpanel').onclick=()=>{const p=$('#panel');p.hidden=!p.hidden;$('#bpanel').setAttribute('aria-pressed',!p.hidden)};
// 視角：拖曳轉、雙指或滾輪縮放
let yaw=2.4,pit=.55,dist=38;const ptr=new Map();let pd=0;
cv.addEventListener('pointerdown',e=>{cv.setPointerCapture(e.pointerId);ptr.set(e.pointerId,[e.clientX,e.clientY]);if(ptr.size==2){const[a,b]=[...ptr.values()];pd=Math.hypot(a[0]-b[0],a[1]-b[1])}});
cv.addEventListener('pointermove',e=>{const o=ptr.get(e.pointerId);if(!o)return;if(ptr.size==1){yaw-=(e.clientX-o[0])*.008;pit=Math.min(1.45,Math.max(-.05,pit+(e.clientY-o[1])*.006))}ptr.set(e.pointerId,[e.clientX,e.clientY]);if(ptr.size==2){const[a,b]=[...ptr.values()],d=Math.hypot(a[0]-b[0],a[1]-b[1]);if(pd)dist=Math.min(70,Math.max(9,dist*pd/d));pd=d}});
const up=e=>{ptr.delete(e.pointerId);pd=0};cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
cv.addEventListener('wheel',e=>{e.preventDefault();dist=Math.min(70,Math.max(9,dist*Math.exp(e.deltaY*.001)))},{passive:false});
$('#zin').onclick=()=>dist=Math.max(9,dist*.8);$('#zout').onclick=()=>dist=Math.min(70,dist*1.25);
addEventListener('contextmenu',e=>e.preventDefault());
function resize(){const W=innerWidth,H=innerHeight,d=Math.min(devicePixelRatio||1,4),k=Math.max(1,Math.round(Math.min(W,H)*d/340));const w=Math.ceil(W*d/k),h=Math.ceil(H*d/k);pipe.size(w,h);cv.style.width=w*k/d+'px';cv.style.height=h*k/d+'px';cam.aspect=w/h;cam.fov=w<h?52:34;cam.updateProjectionMatrix();document.body.classList.toggle('port',W<H)}
addEventListener('resize',resize);resize();vis();
let t=0,last=performance.now();
function frame(now){const dt=Math.min(.05,(now-last)/1000);last=now;t+=dt;
 if(anim){car.rotation.y=Math.sin(t*.5)*.49;gunG.rotation.x=-(.12+.1*Math.sin(t*.37))}
 if(sel&&blink<2.2){blink+=dt;M[sel].visible=(blink*4|0)%2==0;if(blink>=2.2)vis()}
 cam.position.set(tgt.x+Math.sin(yaw)*Math.cos(pit)*dist,tgt.y+Math.sin(pit)*dist,tgt.z+Math.cos(yaw)*Math.cos(pit)*dist);cam.lookAt(tgt);cam.updateMatrixWorld();
 pipe.draw(scene,cam,tgt);requestAnimationFrame(frame)}
requestAnimationFrame(frame);
window.V={M,car,gunG,set:(y,p,d)=>{yaw=y;pit=p;dist=d},pick,show,vis};
