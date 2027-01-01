import {limits,supportLedger,aircraftSpecs,aaProfile} from './support.js'
import * as T from 'three';
import {B,mat,G,height,groundMat,Parts,Pipe,hex,swamp,rim,setTerrain,TER,BOC,BCH,deep,MZ} from '../renderer/gfx.js';
import {SB} from './snd.js';
import {bgmSys} from './bgm.js';
import {XR} from './xr.js';
import {hqWorld,transport,chute,bomberPlane,reconPlane,supplyCrate,dropBomb} from './hq.js';
import {beach,valley,airfield,town,merged,lcraft,gateMark,WIN,AF,TN,RV} from './theater.js';
import {build as l1Build,l1Mirror} from './l1n.js';
import {emplace,empArmed,EMP} from './emplace.js';
import {nameOf as nameOfPeer,hostDown,ev as mpEv,MP,initMP,seeded,reg,resetIds,mechs,alivePl,tgt as mpTgt,rndPl,startField,stopField,step as mpStep,tags as mpTags,clientFoes,shot as mpShot,rocket as mpRocket,hurtFoe,splFoe,hitRemote,splRemote,pb as mpPb,kl as mpKl,raid as mpRaid,hostEnd,bye as mpBye,hostGo,slotPos,slotOf,dirty as mpDirty,ui as mpUI,selChanged,modChanged} from './mp.js';
import {vehicle,MOB} from './mobile.js';
import {MODELS} from './vmodels.js';
import {L1,shoreX as shoreL,xr as xrL,ridgeZ as ridgeZL,regionOf,slowName,initL1,bakeL1} from '../renderer/l1ter.js';
import {goetter,silo,radar,MBASE,zugCar,depot,railAt,railProj,RLEN,DEPOT,spinne,geier,muecke,dreizack,hornisse,dirigent,igel,spaeher,hangar,leitstand,player,enemy,tank,artillery,bunker,destroyer,atgun,quadAA,scenery,bocage,B1,truck,PAL,useBlender,tris,BASE,FORT,ATP,AAP,MINES,eyes} from './models.js';
import {SK,NODE,SUB,SUBK,KITS,KIT_IDS,RANK_CAP,TREE_V,ico,nationalParts,fitParts,kitOf,kitCost,reqOk,prune,spentOf,migrateTree,rackChance,KIT_RANK,KIT_COST,MK_RANK,MK_COST,MK_SORT} from './prog.js';
import {initCloudSave,ghostLabel} from './cloud.js';
const $=s=>document.querySelector(s),app=document.querySelector('#app'),PI=Math.PI,clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),rand=(a=1,b)=>b===undefined?Math.random()*a:a+Math.random()*(b-a);
const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a)),turn=(a,b,m)=>a+clamp(wrap(b-a),-m,m);
const coarse=matchMedia('(pointer:coarse)').matches;let wide=true;try{wide=localStorage.getItem('abendrot-wide')!=='0'}catch(e){}
// phone held upright and landscape wanted: turn the whole page a quarter turn
let cut=0,auto=0;try{cut=+localStorage.getItem('abendrot-cut')||0}catch(e){}
// IH: usable height; leaves out what the surrounding app covers at the bottom (measured, or set by hand)
const IH=()=>Math.max(200,innerHeight-Math.max(cut,auto)),rot=()=>coarse&&wide&&innerWidth<IH(),VW=()=>rot()?IH():innerWidth,VH=()=>rot()?innerWidth:IH(),loc=e=>rot()?[e.clientY,innerWidth-e.clientX]:[e.clientX,e.clientY];
let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647;
const v=(x=0,y=0,z=0)=>new T.Vector3(x,y,z),q0=new T.Quaternion(),m4=new T.Matrix4();
const cv=$('#cv'),pipe=new Pipe(cv),scene=new T.Scene(),cam=new T.PerspectiveCamera(46,1,2,170);
scene.matrixAutoUpdate=true;
// ground
let groundG=new T.PlaneGeometry(400,400,220,220),groundM=null,groundS=400;groundG.rotateX(-PI/2);
// 地圖大小不同時換一張地面網格（格距維持約 1.8 公尺）
function groundSize(S,st=1.82,Sz=S){if(S+'/'+st+'/'+Sz==groundS)return;groundS=S+'/'+st+'/'+Sz;const n=Math.round(S/st),g=new T.PlaneGeometry(S,Sz,n,Math.round(Sz/st));g.rotateX(-PI/2);const c=g.attributes.position.count;g.setAttribute('aCol',new T.BufferAttribute(new Float32Array(c*3),3));g.setAttribute('aInf',new T.BufferAttribute(new Float32Array(c*2),2));groundG.dispose();groundG=g;groundM.geometry=g}
function groundH(){const g=groundG,a=g.attributes.position;for(let i=0;i<a.count;i++)a.setY(i,height(a.getX(i),a.getZ(i)));a.needsUpdate=true;g.computeVertexNormals();g.computeBoundingSphere()}groundH();
{const g=groundG,a=g.attributes.position;
 const n=a.count;g.setAttribute('aCol',new T.BufferAttribute(new Float32Array(n*3),3));g.setAttribute('aInf',new T.BufferAttribute(new Float32Array(n*2),2));const m=groundM=new T.Mesh(g,groundMat);m.raycast=()=>{};scene.add(m)}
let props=[];
// 基地主頁面用的另一個場景
const hqS=new T.Scene(),hqCam=new T.PerspectiveCamera(38,1,1,170),hqT=v(0,3.2,0);hqWorld(hqS);let hqM=null,hqA=0,hqSync=true,mode=DEV?'field':'hq',dropS=null;const cineO=[];
const decal=new Parts(260,true),fx=new Parts(1600,false);scene.add(decal.mesh,fx.mesh);
// chips: casings, splinters, bricks
const CN=260,chips=[];let cw=0;const cg=new B().box(1,1,1,0,0,0,0xffffff,{k:0,id:9}).geo();const tint=new T.InstancedBufferAttribute(new Float32Array(CN*3),3);cg.setAttribute('iTint',tint);
const cm=new T.InstancedMesh(cg,mat(251,0,{TINT:1}),CN);cm.frustumCulled=false;cm.raycast=()=>{};cm.layers.enable(1);scene.add(cm);for(let i=0;i<CN;i++)cm.setMatrixAt(i,m4.makeScale(0,0,0));
function chip(p,vel,sz,c){const i=cw++%CN;chips[i]={p:p.clone(),v:vel,s:sz,q:new T.Quaternion().random(),w:v(rand(-12,12),rand(-12,12),rand(-12,12)),on:true};tint.setXYZ(i,...c);tint.needsUpdate=true}
/* ---- sound ---- */
let AC,mute=false,nb;
const BGM=bgmSys();
const SBUF={};let sp=null;const att=()=>{if(!sp)return 1;const d=cam.position.distanceTo(sp);return Math.pow(clamp(1.12-d/170,0,1),1.5)};
function playS(k,vol=1,rate=1,dl=0){const L=SBUF[k];if(!AC||mute||!L||!L.length)return;const g0=vol*att();if(g0<.02)return;const s=AC.createBufferSource(),g=AC.createGain();s.buffer=L[Math.random()*L.length|0];s.playbackRate.value=rate*rand(.94,1.06);g.gain.value=g0;s.connect(g).connect(AC.out);s.start(AC.currentTime+dl)}
function bgmSync(){
 if(!started||mode!=='field'){BGM.toBase();return}
 if(!$('#over').hidden||(landS&&!landS.rampOpen)||(dropS&&!dropS.out)){BGM.fadeOut();return}
 BGM.toCombat()
}
function audio(){if(AC){if(AC.state=='suspended')AC.resume().catch(()=>{});BGM.unlock();bgmSync();return}try{AC=new(window.AudioContext||window.webkitAudioContext)();AC.out=AC.createGain();AC.out.gain.value=typeof setCur=='object'?setCur.vol:1;AC.out.connect(AC.destination);BGM.attach(AC);if(typeof setCur=='object')BGM.setMix(setCur.mus??1,setCur.vol,setCur.snd);for(const k in SB){SBUF[k]=[];for(const b of SB[k]){const u=Uint8Array.from(atob(b),c=>c.charCodeAt(0));AC.decodeAudioData(u.buffer).then(x=>SBUF[k].push(x)).catch(()=>{})}}nb=AC.createBuffer(1,AC.sampleRate*1.5,AC.sampleRate);const d=nb.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;BGM.unlock();bgmSync()}catch(e){}}
function noise(f,dur,vol,type='lowpass',f2){if(!AC||mute)return;const t=AC.currentTime,s=AC.createBufferSource(),fl=AC.createBiquadFilter(),g=AC.createGain();s.buffer=nb;s.loop=true;fl.type=type;fl.frequency.setValueAtTime(f,t);if(f2)fl.frequency.exponentialRampToValueAtTime(f2,t+dur);vol*=att();if(vol<.003)return;g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(.001,t+dur);s.connect(fl).connect(g).connect(AC.out);s.start(t,Math.random());s.stop(t+dur)}
function tone(f,f2,dur,vol,type='sine'){if(!AC||mute)return;const t=AC.currentTime,o=AC.createOscillator(),g=AC.createGain();o.type=type;o.frequency.setValueAtTime(f,t);o.frequency.exponentialRampToValueAtTime(f2,t+dur);vol*=att();if(vol<.003)return;g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(.001,t+dur);o.connect(g).connect(AC.out);o.start(t);o.stop(t+dur)}
const gatT=new Map();
const SND={boom:(k=1)=>{playS('xboom',.85*Math.min(1.5,.6+k*.5),1.12/Math.sqrt(Math.max(.6,k)));tone(110,30,.5*k,.35)},
 can:(k=1)=>{playS('rf',.9*Math.min(1.3,k),.95/Math.sqrt(k));tone(95,32,.35*k,.3);if(sp&&P&&sp.distanceTo(P.pos)<6)playS('shell',.25,1,.45)},
 gat:(pl)=>{const key=sp?Math.round(sp.x/3)+','+Math.round(sp.z/3):'',t=AC?AC.currentTime:0;if(t-(gatT.get(key)||0)<(pl?.28:.38))return;gatT.set(key,t);playS(pl?'mgP':'mgE',pl?.6:.65)},
 msl:()=>playS('msl',.7),
 // artillery report carries across the whole map: wide falloff, arrives late (sound at 343 m/s), the farther the duller
 arty:(at,k=1)=>{if(!AC||mute)return;const d=cam.position.distanceTo(at),dl=d/343,g=clamp(1.15-d/420,.18,1)*k;sp=null;playS('rf',.9*g,.62-Math.min(.12,d/2500),dl);playS('xboom',.55*g,.7,dl);const t=AC.currentTime+dl,o=AC.createOscillator(),gg=AC.createGain();o.type='sine';o.frequency.setValueAtTime(70,t);o.frequency.exponentialRampToValueAtTime(28,t+.9);gg.gain.setValueAtTime(.0001,AC.currentTime);gg.gain.setValueAtTime(.45*g,t);gg.gain.exponentialRampToValueAtTime(.001,t+1);o.connect(gg).connect(AC.out);o.start(t);o.stop(t+1.05)},whistle:()=>playS('whistle',.9),ping:()=>tone(rand(1800,2900),rand(700,1100),.22,.07,'triangle'),hit:()=>playS('hit',.75),step:(k=1)=>{playS('step',.42*k,.85/Math.sqrt(k))},tear:()=>{playS(brkS,1)}};
const BRKS=['pd_6','pd_7','pd_8','pd_9'];let brkS='pd_6';try{const v=localStorage.getItem('abendrot-brk');if(BRKS.includes(v))brkS=v}catch(e){}
/* ---- effects ---- */
let shake=0;
const SM=[.17,.15,.13],DU=[.72,.62,.44];
function smoke(p,n,s,o={}){for(let i=0;i<n;i++)fx.add({x:p.x+rand(-.2,.2),y:p.y+rand(-.1,.2),z:p.z+rand(-.2,.2),vx:rand(-.4,.4)+(o.vx||.5),vy:rand(.8,1.8)*(o.up??1),vz:rand(-.4,.4)+.3,s:s*rand(.7,1.2),gr:o.gr??1.6,life:rand(.8,1.3)*(o.life||1.5),a:o.a??.95,c:o.c||SM,dr:.5})}
function dust(p,n,s,c=DU){sp=p;for(let i=0;i<n;i++){const a=rand(6.28),r=rand(1,3);fx.add({x:p.x,y:p.y+.15,z:p.z,vx:Math.cos(a)*r,vy:rand(.3,1.2),vz:Math.sin(a)*r,s:s*rand(.6,1.1),gr:1.3,life:rand(.4,.9),a:.75,c,dr:2.5})}}
function sparks(p,n,dir,pow=9){sp=p;for(let i=0;i<n;i++){const d=v(rand(-1,1),rand(-.3,1.2),rand(-1,1)).normalize().addScaledVector(dir,rand(1.2)).multiplyScalar(pow*rand(.4,1.2));fx.add({x:p.x,y:p.y,z:p.z,vx:d.x,vy:d.y,vz:d.z,k:2,s:.11,st:rand(2.5,6),life:rand(.15,.5),a:1,c:[1,.66,.2],g:-18,dr:1})}}
function flash(p,s,w=3){if(!(isFinite(p.x)&&isFinite(p.y)&&isFinite(p.z)&&isFinite(w)))return;sp=p;fx.add({x:p.x,y:p.y,z:p.z,vx:0,vy:0,vz:0,k:1,s,life:.09,a:1,fade:0,c:[1,.6,.2]});G.uFlash.value.set(p.x,p.y+.4,p.z,w)}
function fire(p,s=.5){fx.add({x:p.x+rand(-.25,.25),y:p.y,z:p.z+rand(-.25,.25),vx:.2,vy:rand(1.2,2.2),vz:.1,k:3,s:s*rand(.7,1.3),gr:-.6,life:rand(.25,.5),a:1,c:[1,.5,.1]})}
function splinter(p,n,c,pow=5,sz=.16){for(let i=0;i<n;i++){const f=rand(.7,1.15);chip(p,v(rand(-1,1)*pow,rand(.5,1.4)*pow,rand(-1,1)*pow),v(rand(.4,1.4)*sz,rand(.3,.8)*sz,rand(.6,1.9)*sz),c.map(x=>x*f))}}
function scorch(p,s){decal.decal({x:p.x,y:height(p.x,p.z)+.05,z:p.z,s,c:[.22,.19,.15],a:.9,k:1,r:rand(6),sd:rand(90)})}
// 爆炸：閃光、分層火球（上升轉黑煙）、地面衝擊環、土柱與土塊、燃燒火星、蕈狀黑煙柱、彈坑殘煙與焦痕
function boom(p,s=1){sp=p;flash(p,3.6*s,7*s);const gy=height(p.x,p.z),gnd=p.y-gy<2,A=o=>fx.add(o),q=Math.min(s,2.8);
 for(let i=0;i<12*q;i++){const a=rand(6.283),r=rand(.3,1.4)*s;A({x:p.x+Math.cos(a)*r*.5,y:p.y+rand(0,.8)*s,z:p.z+Math.sin(a)*r*.5,vx:Math.cos(a)*r*2.2,vy:rand(1,4.5)*s,vz:Math.sin(a)*r*2.2,k:3,s:rand(.8,1.6)*s,gr:.7,life:rand(.25,.6),a:1,c:[1,.5,.1],dr:2.6})}
 for(let i=0;i<5*q;i++)A({x:p.x+rand(-.4,.4)*s,y:p.y+rand(.3,1.2)*s,z:p.z+rand(-.4,.4)*s,vx:rand(-.6,.6),vy:rand(2.5,4.5)*s,vz:rand(-.6,.6),k:3,s:rand(.6,1)*s,gr:.4,life:rand(.5,.85),a:1,c:[.95,.35,.08],dr:1.6});
 if(gnd){for(let i=0;i<26*q;i++){const a=i/(26*q)*6.283,v0=rand(14,20)*s;A({x:p.x,y:gy+.25,z:p.z,vx:Math.cos(a)*v0,vy:rand(.1,.5),vz:Math.sin(a)*v0,s:.55*s,gr:2.8,life:rand(.35,.55),a:.85,c:[.82,.76,.62],dr:5})}
  for(let i=0;i<16*q;i++){const a=rand(6.283),v0=rand(9,13)*s;A({x:p.x,y:gy+.2,z:p.z,vx:Math.cos(a)*v0,vy:rand(.2,.8),vz:Math.sin(a)*v0,s:.9*s,gr:2.2,life:rand(.6,1),a:.8,c:DU,dr:4})}
  for(let i=0;i<14*q;i++){const a=rand(6.283),r=rand(0,1.5);A({x:p.x+Math.cos(a)*r*.4,y:gy+.3,z:p.z+Math.sin(a)*r*.4,vx:Math.cos(a)*r*1.6,vy:rand(6,13)*s,vz:Math.sin(a)*r*1.6,s:rand(.5,.9)*s,gr:2.2,life:rand(1,1.7),a:.9,c:[.38,.31,.22],dr:2.2})}
  splinter(v(p.x,gy+.3,p.z),Math.round(12*q),[.42,.34,.24],8*s,.24);
  for(let i=0;i<6*q;i++)A({x:p.x+rand(-1,1)*s,y:gy+.3,z:p.z+rand(-1,1)*s,vx:rand(-.3,.3)+.3,vy:rand(.1,.4),vz:rand(-.3,.3)+.15,s:rand(.8,1.3)*s,gr:1.2,life:rand(4,6.5),a:.7,c:[.3,.28,.26],dr:.6,dl:rand(.5,1)})}
 for(let i=0;i<10*q;i++)A({x:p.x+rand(-.5,.5)*s,y:p.y+rand(.5,1.5)*s,z:p.z+rand(-.5,.5)*s,vx:rand(-.8,.8)+.4,vy:rand(2,4.2)*s,vz:rand(-.8,.8)+.2,s:rand(1,1.6)*s,gr:2.2,life:rand(2.6,4.2),a:.95,c:[.2,.19,.18],dr:1.1,dl:rand(.12,.3)});
 for(let i=0;i<5*q;i++)A({x:p.x,y:p.y+rand(2.5,4)*s,z:p.z,vx:rand(-1.5,1.5)*s,vy:rand(.6,1.4)*s,vz:rand(-1.5,1.5)*s,s:rand(1.2,1.8)*s,gr:2,life:rand(3,4.5),a:.85,c:[.26,.24,.22],dr:1,dl:rand(.25,.5)});
 smoke(p,5*q,1.1*s,{life:2});sparks(p,22*q,v(0,1,0),13);
 for(let i=0;i<8*q;i++){const d=v(rand(-1,1),rand(.6,1.6),rand(-1,1)).normalize().multiplyScalar(rand(8,15)*Math.sqrt(s));A({x:p.x,y:p.y+.3,z:p.z,vx:d.x,vy:d.y,vz:d.z,k:2,s:.13,st:4,life:rand(.8,1.4),a:1,c:[1,.6,.2],g:-14,dr:.3})}
 if(p.y-gy<1.6){scorch(p,3.8*s);scorch(p,2*s)}shake=Math.max(shake,.5*s);SND.boom(s)}
/* ---- debris ---- */
const debris=[];
function detach(mesh,vel,ax='x',mech){if(!mesh.parent)return;mesh.visible=true;const c=mesh.geometry.boundingBox.getCenter(v());const old=mesh;scene.attach(old);const m=old.material=old.material.clone();Object.assign(m.uniforms,{uTime:G.uTime,uShM:G.uShM,uSh:G.uSh,uFlash:G.uFlash,uDith:G.uDith,uBand:G.uBand});m.uniforms.uFlag.value=0;m.uniforms.uHit.value=0;m.uniforms.uBurn.value=.22;
 old.traverse(o=>{if(o!==old&&o.material){o.material.uniforms.uFlag.value=0;o.material.uniforms.uHit.value=0;o.material.uniforms.uBurn.value=.22}delete o.userData.part});
 // pivot about the centre
 const pv=new T.Group();pv.position.copy(old.localToWorld(c));scene.add(pv);pv.attach(old);const sz=old.geometry.boundingBox.getSize(v());const ext={x:sz.x,y:sz.y,z:sz.z};
 debris.push({g:pv,v:vel,w:v(rand(-5,5),rand(-4,4),rand(-5,5)),ax,h:ext[ax]/2,q:old.quaternion.clone(),rest:0});
 while(debris.length>64)scene.remove(debris.shift().g)}
function stepDebris(dt){for(const d of debris){if(d.rest>1.5)continue;d.v.y-=16*dt;d.g.position.addScaledVector(d.v,dt);const h=height(d.g.position.x,d.g.position.z)+d.h*.8;
  if(d.g.position.y<h){if(d.v.y<-3){dust(d.g.position,5,.7);sp=d.g.position;SND.step(.6)}d.g.position.y=h;d.v.y*=-.28;if(Math.abs(d.v.y)<.8)d.v.y=0;d.v.x*=.65;d.v.z*=.65;d.w.multiplyScalar(.5);d.rest+=dt;
   const w=d.g.children[0].getWorldQuaternion(q0.clone()),a=v(d.ax=='x'?1:0,d.ax=='y'?1:0,d.ax=='z'?1:0).applyQuaternion(w),u=v(0,a.y<0?-1:1,0);const r=new T.Quaternion().setFromUnitVectors(a,u);d.g.quaternion.premultiply(new T.Quaternion().slerp(r,Math.min(1,dt*9)))}
  else{const l=d.w.length();if(l>.01)d.g.quaternion.premultiply(new T.Quaternion().setFromAxisAngle(d.w.clone().divideScalar(l),l*dt))}}
 for(let i=0;i<chips.length;i++){const c=chips[i];if(!c.on)continue;c.v.y-=18*dt;c.p.addScaledVector(c.v,dt);const l=c.w.length();c.q.premultiply(q0.setFromAxisAngle(c.w.clone().divideScalar(l+1e-5),l*dt));const h=height(c.p.x,c.p.z)+.05;if(c.p.y<h){c.p.y=h;c.v.y*=-.35;c.v.x*=.55;c.v.z*=.55;c.w.multiplyScalar(.5);if(Math.abs(c.v.y)<.5){c.on=false}}cm.setMatrixAt(i,m4.compose(c.p,c.q,c.s))}cm.instanceMatrix.needsUpdate=true}
/* ---- mechs ---- */
function setup(M,x,z,yaw){Object.assign(M,{pos:v(x,0,z),vel:v(),yaw,ty:yaw,pitch:0,alive:true,drop:0,tilt:v(),tiltT:v(),lost:0,recoil:0,bob:0,burn:0,fireT:2});M.pos.y=height(x,z);for(const L of M.legs){home(M,L,L.foot);L.yaw=yaw;L.fy=yaw}pose(M,0);M.root.updateMatrixWorld(true)}
function home(M,L,o){const s=Math.sin(M.yaw),c=Math.cos(M.yaw),k=1+M.drop*.12;o.set(M.pos.x+(L.home.x*c+L.home.z*s)*k,0,M.pos.z+(-L.home.x*s+L.home.z*c)*k);o.y=height(o.x,o.z);return o}
const X=v(),Y=v(),Z=v(),MB=new T.Matrix4();
function orient(o,a,b,pole){Y.copy(a).sub(b).normalize();Z.copy(pole).addScaledVector(Y,-pole.dot(Y)).normalize();X.crossVectors(Y,Z);MB.makeBasis(X,Y,Z);o.quaternion.setFromRotationMatrix(MB);o.position.copy(a)}
// 腳步聲對齊落地：扣掉裝置的音訊輸出延遲（安卓常有 0.05～0.15 秒），提前一點播放，聽到的瞬間剛好踩地
const stepLead=()=>AC?Math.min(.15,(AC.outputLatency||AC.baseLatency||0)+.015):0;
function stepSnd(p,k){sp=p;SND.step(k)}
function gait(M,dt){const sp=M.vel.length();let moving=M.legs.filter(L=>L.t<1);
 for(const L of M.legs){if(!L.part.alive)continue;if(L.t<1){L.t=Math.min(1,L.t+dt/(M.player?LD.step:M.stepT||.36));const u=L.t,e=u*u*(3-2*u);home(M,L,L.to).addScaledVector(M.vel,M.player?.2:.24);L.to.y=height(L.to.x,L.to.z);L.foot.lerpVectors(L.from,L.to,e);L.foot.y+=Math.sin(u*PI)*(M.player?.62:M.lift||.75);L.yaw=turn(L.yaw,M.yaw,dt*6);
   if(!L.snd&&L.t>=1-stepLead()/(M.player?LD.step:M.stepT||.36)){L.snd=1;if(M.stepAt!==G.uTime.value&&!M.small){M.stepAt=G.uTime.value;stepSnd(L.to,M.player?1:1.25)}}
   if(L.t>=1&&M.small){dust(L.foot,1,.3)}else if(L.t>=1){dust(L.foot,M.player?4:6,M.player?.55:.8);shake=Math.max(shake,M.player?.035:.06);decal.decal({x:L.foot.x,y:L.foot.y+.04,z:L.foot.z,s:M.player?.7:1.15,st:M.player?1.6:1,c:[.5,.4,.28],a:.62,k:M.player?0:1,r:L.yaw,sd:rand(50)});M.bob=-.11}}}
 moving=M.legs.filter(L=>L.t<1);if(!M.mobile)return;
 const grp=moving.length?moving[0].grp:-1;let best=null,bd=sp>.3?(M.player?.55:M.small?.35:.7):.22;
 for(const L of M.legs){if(!L.part.alive||L.t<1)continue;const h=home(M,L,X.clone());const d=Math.hypot(h.x-L.foot.x,h.z-L.foot.z)+Math.abs(wrap(L.yaw-M.yaw))*.5;L.d=d;if(d>bd&&(grp<0||(!M.player&&L.grp==grp))){bd=d;best=L}}
 if(best){const go=M.player?[best]:M.legs.filter(L=>L.grp==best.grp&&L.part.alive&&L.t>=1&&L.d>.25);for(const L of go){L.from.copy(L.foot);L.t=0;L.snd=0}}}
function pose(M,dt){const h0=height(M.pos.x,M.pos.z);M.pos.y+=(h0-M.pos.y)*Math.min(1,dt*6);M.bob*=Math.exp(-dt*7);
 const st=M.legs.filter(L=>L.t<1).length?Math.sin(M.legs.reduce((a,L)=>L.t<1?Math.max(a,L.t):a,0)*PI)*.09:0;
 M.tilt.lerp(M.tiltT,Math.min(1,dt*5));M.root.position.copy(M.pos);M.root.rotation.y=M.yaw;
 M.body.position.y=M.bodyH-M.drop+M.bob+st+(M.alive?Math.sin(G.uTime.value*2)*.015+Math.sin(G.uTime.value*31)*.006:0)+(M.hover&&M.alive&&M.lost<2?Math.sin(G.uTime.value*1.7+M.obj)*.12:0);
 const f=M.vel.x*Math.sin(M.yaw)+M.vel.z*Math.cos(M.yaw);M.lean=(M.lean||0)+((M.kind=='b'?0:f*.018)-(M.lean||0))*Math.min(1,dt*4);
 M.body.rotation.set(M.tilt.x+M.lean-M.recoil*.07*Math.cos(wrap(M.ty-M.yaw)),0,M.tilt.z+M.recoil*.07*Math.sin(wrap(M.ty-M.yaw)));
 // 主人 2026-12-19：混凝土工事與火砲陣地不會晃、被擊毀也不會歪斜下沉（原本共用車輛的待機抖動、中彈彈跳與擊毀傾斜）
 if(M.kind=='e'||M.sp&&M.sp.stat){M.body.position.y=M.bodyH;M.body.rotation.set(0,0,0)}
 M.tur.rotation.y=wrap(M.ty-M.yaw);M.arm.rotation.x=-M.pitch;if(M.barrel.parent===M.arm)M.barrel.position.z=-M.recoil*.6;M.recoil*=Math.exp(-dt*6);
 M.root.updateMatrixWorld(true);
 const s=Math.sin(M.yaw),c=Math.cos(M.yaw);
 for(const L of M.legs){if(!L.part.alive)continue;const a=M.body.localToWorld(L.hip.clone()),e=L.foot.clone();e.y+=L.ank;const d=e.clone().sub(a);let l=d.length();d.divideScalar(l);const mx=L.l1+L.l2-.02;if(l>mx){l=mx}l=Math.max(l,Math.abs(L.l1-L.l2)+.1);
  const p=v(L.pole[0]*c+L.pole[2]*s,L.pole[1],-L.pole[0]*s+L.pole[2]*c);p.addScaledVector(d,-p.dot(d)).normalize();const ca=clamp((L.l1*L.l1+l*l-L.l2*L.l2)/(2*L.l1*l),-1,1),sa=Math.sqrt(1-ca*ca);
  const k=a.clone().addScaledVector(d,L.l1*ca).addScaledVector(p,L.l1*sa),an=a.clone().addScaledVector(d,l);orient(L.up,a,k,p);orient(L.lo,k,an,M.player?p.clone().negate():p);L.ft.position.copy(an);L.ft.position.y-=L.ank;const lift=L.t<1?Math.sin(L.t*PI):0;L.ft.rotation.set(M.player?lift*.5:0,L.yaw,0,'YXZ')}
 M.legsG.updateMatrixWorld(true);
 for(const k in M.parts){const u=M.parts[k].m.uniforms;u.uHit.value=Math.max(0,u.uHit.value-dt*9)}}
/* ---- labels ---- */
const lab=$('#lab'),labs=[];
// 主人 2026-12-18：只顯示重要的戰場提示（擊毀、喪失戰鬥能力、部位破壞、跳彈、傷害數字與自己的動作），敵人的動向、裝填、瞄準、落點都不顯示
const QUIET=/發現|伏擊|後撤|包抄|支援|瞄準|裝填|落點|升出坑口|換位置|換陣地|來襲|標定|俯衝|三聯砲|井開啟|豎起|充能|引信|返航|指揮鏈接|準備發射|收到座標|中了埋伏|砲擊　還有|門砲$|正在打登陸艇/;
// 主人 2026-12-19：「部分黃字可以加回來例如被直升機鎖定那些 不然有時候沒注意到」→ 衝著你來、來不及看就會吃大虧的威脅，不過濾，並且一律在受損圖上方的黃色戰場訊息再講一次（敵人在畫面外也看得到）
// 主人同日再收斂：「只需要提醒一些重要的 不用每個都提醒 例如被反戰車炮瞄準這些就不用」→ 只留空中攻擊、齊射與空襲、被標定（砲兵會變準）、頭目大招、中埋伏、灘頭火網
const WARN=/俯衝|低空掃射|空襲機隊來襲|火箭齊射來襲|座標標定完成|標定了你的位置|軌道砲充能|光束砲充能|準備發射|導彈井開啟|陵寢列車砲開火|中了埋伏|潮間帶/;let warnT={};
function warn(t){if(!WARN.test(t)||mode!='field'||P&&P.remote)return false;const now=G.uTime.value;if(now-(warnT[t]??-99)<4)return true;warnT[t]=now;$('#pcm').textContent=t;$('#pcm').hidden=false;msgT=3.2;return true}
function label(p,t,c=''){const w=WARN.test(t);if(w)warn(t);if(QUIET.test(t)&&!w)return;if(labs.length>9)labs.shift().e.remove();const e=document.createElement('b');e.textContent=t;e.className=c;lab.append(e);for(const l of labs)if(l.p.distanceToSquared(p)<3)l.o+=17;labs.push({e,p:p.clone(),t:0,o:0,life:c.includes('k')?2.4:1.15})}
const proj=p=>{const a=p.clone().project(cam);return[(a.x*.5+.5)*VW(),(-a.y*.5+.5)*VH()]};
function stepLabs(dt){for(let i=labs.length-1;i>=0;i--){const l=labs[i];l.t+=dt;if(l.t>l.life){l.e.remove();labs.splice(i,1);continue}const[x,y]=proj(l.p);l.e.style.transform=`translate(${clamp(x,50,VW()-50)|0}px,${(y-l.o-l.t*22)|0}px) translate(-50%,-50%)`}}
/* ---- damage ---- */
const E=()=>foe;let P,foe=null,foes=[],kills=0,wrecks=[],over=false,tgt='hull',bT=0;
const wp=p=>p.mesh.localToWorld(p.mesh.geometry.boundingBox.getCenter(v()));
function kill(M,ammo){if(!M.alive)return;if(MP.client&&M.nid!=null&&!MP.applying)return;if(M.kind=='z')return zDie(M,false);mpKl(M,ammo);M.alive=false;M.mobile=false;const c=wp(M.parts.hull);
 for(const k in M.parts){const p=M.parts[k];p.m.uniforms.uFlag.value=0;p.m.uniforms.uBurn.value=ammo?.8:.35}
 M.dropT=M.player?1.15:M.air?M.bodyH-.3:M.biped?2.4:M.legs.length?1.25:.04;M.tiltT.set(rand(-.14,.14),0,rand(-.14,.14));M.burn=ammo?30:12;if(!M.air)M.vel.set(0,0,0);
 if(!ammo&&!M.player){boom(c,1.15);splinter(c,14,hex(M.C.a),6,.3);smoke(c,6,1,{life:2.5});SND.boom(.7);shake=Math.max(shake,.2);setTimeout(()=>{const q=wp(M.parts.hull);boom(q,.8);sparks(q,18,v(0,1,0));SND.boom(.5)},rand(700,1500))}
 if(ammo){boom(c,2.2);smoke(c,10,1.4,{life:3});splinter(c,24,hex(M.C.a),8,.3);const t=M.parts.tur;if(t&&t.alive){const ms=[];M.tur.traverse(o=>{if(o.isMesh)ms.push(o)});const base=t.mesh;for(const o of ms)if(o!==base)base.attach(o);detach(base,v(rand(-3,3),13,rand(-3,3)),'y');base.traverse(o=>{if(o.material)o.material.uniforms.uBurn.value=.75});t.alive=false}
  else if(M.player)for(const k of['cannon','gat'])if(M.parts[k].alive)breakPart(M.parts[k],v(0,1,0),true)}
 if(!M.player){const hb=new T.Box3().setFromObject(M.root);label(v(c.x,hb.max.y+1.2,c.z),ammo?'擊毀':'喪失戰鬥能力','r k')}
 if(M.role=='cm'&&M.grp)cmdLost(M);
 if(M.player){if(M!==P)return;finishStore(false);over=true;if(msn.op&&!msn.done&&!msn.fail)msn.fail='座機被擊毀';fpvBody();setTimeout(()=>{if(mode!='field'||P.alive)return;if(MP.field&&mechs().some(M=>M.alive))specOn();else{$('#over').hidden=false;bgmSync()}},1500)}else{kills++;$('#k').textContent=kills;secDead(M);msnKill(M);const pts=M.kind=='d'||M.kind=='n'?(dK++%3==2?1:0):{t:2,h:3,a:2,k:2,w:3,b:2,r:3,y:2,o:4,j:3,i:20}[M.kind]||1;awardKillVouchers(pts);xpAdd(M.kind=='d'||M.kind=='n'?2:10+pts*2);total++;try{localStorage.setItem('abendrot-total',total)}catch(e){}banner(ammo?'敵機擊毀　彈藥殉爆':'敵機失去戰力');// 主人 2026-12-19：戰場上不顯示「補給券 +」（多餘），結算畫面照常列出
foes.splice(foes.indexOf(M),1);M.loot=true;wrecks.push(M);while(wrecks.length>10)drop(wrecks.shift());if(M===foe)setTimeout(()=>{if(foe===M)retarget(true)},1800)}}
// 換裝重建座機時，把上一場已壞的部位直接設成壞掉的樣子（主人 2026-12-19 兩次回報「改裝點了不同部位一直出現砲擊那些聲音」）。
// 不能借用 breakPart：它會重演破壞的經過（火箭莢艙 55% 殉爆、引擎爆炸、零件飛出、扣車體耐久，兩臂都壞還會判定擊毀），在基地裡就是一直爆炸
function restoreBroken(p,o){const M=p.mech;p.alive=false;p.hp=0;p.m.uniforms.uBurn.value=o.m.uniforms.uBurn.value;const gone=m=>{if(m&&m.parent)m.parent.remove(m)};
 if(M.player&&(p.key=='cannon'||p.key=='gat')){const q=M.parts[p.key=='cannon'?'plR':'plL'];if(q){q.alive=false;q.hp=0;for(const m of q.meshes||[q.mesh])gone(m)}}
 if(p.kind=='leg'){p.alive=true;p.hp=1;p.lame=true;p.m.uniforms.uBurn.value=.5;return}
 if(p.key=='eng'||p.kind=='track'||p.core||p.main)return;
 for(const m of p.meshes||[p.mesh])gone(m);gone(p.mesh)}
function breakPart(p,dir,quiet){if(!p.alive)return;if(MP.client&&p.mech.nid!=null&&!MP.applying){p.hp=Math.max(p.hp,1);return}mpPb(p,dir);p.alive=false;p.hp=0;const M=p.mech,c=wp(p);const out=c.clone().sub(M.pos);out.y=0;out.normalize();const vel=()=>out.clone().multiplyScalar(rand(2,5)).add(v(rand(-1,1),rand(4,7),rand(-1,1)));
 splinter(c,8,hex(M.C.b),5);sparks(c,14,out);smoke(c,3,.7);SND.tear();
 if(M.player&&(p.key=='cannon'||p.key=='gat')){const q=M.parts[p.key=='cannon'?'plR':'plL'];if(q&&q.alive){q.alive=false;q.hp=0;for(const m of (q.meshes||[q.mesh]).slice())if(m&&m.parent)detach(m,vel(),'x')}}
 if(p.kind=='leg'){const L=p.leg,sh=M.parts['sh'+p.key.slice(3)];if(M.player){p.alive=true;p.hp=1;p.lame=true;p.m.uniforms.uBurn.value=.5;if(!quiet)label(c,p.label+' 受損','r');return}
  if(sh&&sh.alive){sh.alive=false}detach(L.up,vel(),'x');detach(L.lo,vel(),'x');detach(L.ft,vel(),'y');M.lost++;M.tiltT.x+=L.home.z>0?.1:-.1;M.tiltT.z+=L.side>0?-.1:.1;M.dropT=M.biped?2.4:M.lost>1?1.35:.2;if(M.lost>1||M.biped){M.mobile=false;M.tiltT.multiplyScalar(.8);if(!quiet)setTimeout(()=>M.alive&&label(wp(M.parts.hull),'失去行動能力','r'),350)}
  shake=.4;if(!quiet)label(c,p.label+' 斷裂','r')}
 else if(p.kind=='fan'){detach(p.mesh,vel(),'y');M.lost++;M.tiltT.x+=p.z>0?.12:-.12;M.tiltT.z+=p.side>0?-.12:.12;shake=.35;if(!quiet)label(c,p.label+' 摧毀','r');if(M.lost>1||p.crash){M.mobile=false;M.dropT=p.crash?M.bodyH-.3:M.bodyH-.7;if(!quiet)setTimeout(()=>M.alive&&label(wp(M.parts.hull),'墜落　失去行動能力','r'),350)}}
 else if(p.kind=='track'){p.m.uniforms.uBurn.value=.7;M.mobile=false;M.lost=2;shake=.3;if(!quiet)label(c,p.label+' 斷裂　無法移動','r')}
 else if(p.ammo){detach(p.mesh,vel(),'x');boom(c,1.3);if(M.alive){label(c,'彈藥殉爆','r');kill(M,true);return}}
 else if(p.kind=='plate'){for(const m of (p.meshes||[p.mesh]).slice())if(m&&m.parent)detach(m,vel(),p.ax);if(!quiet)label(c,p.label+' 脫落','y')}
 else if(p.main){kill(M,true)}
 else if(p.core){p.m.uniforms.uBurn.value=.95;M.burn=99;if(M.alive&&!M.melt)meltdown(M,c)}
 else if(p.cap||p.rad){detach(p.mesh,vel(),'x');boom(c,p.cap?1.1:.6);sparks(c,30,out,16);if(!quiet)label(c,p.label+' 摧毀','r');if(p.cap&&M.alive){M.parts.hull.hp-=80;setTimeout(()=>M.alive&&label(c,'電容放電','y'),300)}}
 else if(p.key=='tur'){const veh=!M.player&&'utm'.includes(M.kind||'u'),am=M.parts.amm;
  // a turret holed through is the fighting compartment and its ready rounds: vehicles usually go up, gun pits only if the shells are hit
  if(M.alive&&!M.player&&(veh?Math.random()<.75:am&&am.alive&&Math.random()<.45)){if(am&&am.alive)am.alive=false;label(c,'彈藥殉爆','r');setTimeout(()=>M.alive&&kill(M,true),rand(150,450));p.m.uniforms.uBurn.value=.8;M.burn=Math.max(M.burn,10)}
  else{if(M.alive)label(c,'砲塔 癱瘓','r');p.m.uniforms.uBurn.value=.7;M.burn=Math.max(M.burn,6)}}
 else if(p.pod){detach(p.mesh,vel(),'z');if(!quiet)label(c,p.label+' 摧毀','r');if(M.alive&&!(M.player&&has('a4'))&&Math.random()<.55){boom(c,.8);M.parts.hull.hp-=70;setTimeout(()=>label(c,'火箭殉爆','r'),250);if(M.parts.hull.hp<=0){kill(M,true);return}}}
 else if(p.key=='eng'){p.m.uniforms.uBurn.value=.85;boom(c,.7);M.burn=99;if(!quiet)label(c,'引擎 摧毀','r');if(!M.player&&Math.random()<.45)setTimeout(()=>{if(M.alive){label(wp(M.parts.hull),'油料起火　殉爆','r');kill(M,true)}},rand(1800,3600))}
 else{const extra=p.meshes.filter(m=>m!==p.mesh&&m.parent);detach(p.mesh,vel(),'x');for(const m of extra)detach(m,vel(),'x');if(!quiet)label(c,p.label+' 摧毀','r')}
 if(!M.player&&M.alive){const a=M.parts;const armed=M.kind=='e'||M.kind=='m'?empArmed(M):'ryoji'.includes(M.kind)&&M.kind?true:M.kind=='n'?a.tur.alive&&a.gun.alive:M.kind=='b'?true:M.kind=='d'?a.gun.alive:M.kind=='w'?a.tur.alive&&(a.gunL.alive||a.gunM.alive||a.gunR.alive):M.kind=='v'?a.gun.alive||a.podL.alive||a.podR.alive:M.kind=='c'?a.gun.alive||a.ant.alive:M.kind=='z'?a.whl.alive:M.kind=='s'?a.gun.alive||a.opt.alive&&M.mobile:M.kind=='g'?a.mg.alive:a.tur.alive&&(M.kind=='u'?a.podL.alive||a.podR.alive:a.gun.alive||!!(a.podL&&(a.podL.alive||a.podR.alive))||!!(a.how&&a.how.alive));if(!armed&&(!(a.mg&&a.mg.alive)||!M.mobile))kill(M,false);if(M===foe&&!a[tgt]?.alive)pick()}
 if(M.player&&M.alive&&!M.parts.cannon.alive&&!M.parts.gat.alive)kill(M,false)}
let bt=0,pbt=0,pSum=0,pSumP=null,pSumAt=null;
// hit camera: a close-up of the enemy the player is shooting, top right
let hurtBy=null,hitc=null,hcF=0;const DST={},DSH={},IMP=[];let DSRC='?';// DEV 平衡統計：玩家受到的傷害、各單位開火數（依來源）
const xr=new XR();const cam2=new T.PerspectiveCamera(40,1.6,.5,140);
// 左上角：自己座機的即時模型，各部位依耐久由綠漸變到紅、打掉變黑；文字訊息顯示在模型上方
const xrP=new XR({grad:1,stat:1}),cam3=new T.PerspectiveCamera(34,1.6,.5,140);let msgT=0;
// 自己座機的平面受損圖（#dp，固定在畫面正下方中央、半透明、不隨機體移動，主人 2026-12-17）；左上依序排擊毀／設定／彈藥、任務、戰場訊息，小地圖在其下
// 主人 2026-12-18：過場（空投、搶灘、換區）時整個介面連座機受損圖都不顯示，能操作後介面約 1.2 秒慢慢淡入
let uiA=1;const insAt=(fn,...a)=>{const a0=pipe.insA;if(!fn)return;pipe.insA=(a0??.65)*uiA*fn;pipe.inset(...a);pipe.insA=a0};

const brief=$('#brief'),tape=$('#bearing div');
brief.onclick=()=>{brief.setAttribute('aria-expanded',brief.getAttribute('aria-expanded')!='true')};
function instruments(){
 const wide=VW()>VH();app.classList.toggle('ops',wide);
 if(!wide)return;
 const angle=Math.round((360-((cyaw+orb)*180/PI)%360)%360)%360,mid=Math.round(angle/15);
 if(tape.step!==mid){tape.step=mid;tape.innerHTML=Array.from({length:9},(_,i)=>{let n=((mid+i-4)*15+360)%360;return '<span>'+(['北','東北','東','東南','南','西南','西','西北'][n/45]??n)+'</span>'}).join('')}
 tape.style.transform='translateX('+((mid*15-angle)*2.4)+'px)';
 $('#bearing b').textContent=String(angle).padStart(3,'0')+'°';
 const pct=Math.ceil(100*P.parts.hull.hp/P.parts.hull.max),speed=Math.round(P.vel.length()*3.6),vital=$('#vitals');
 const status='<small>車體耐久</small><strong>'+pct+'<em> %</em></strong><i style="--hp:'+pct+'%"></i>';
 if(vital._last!==status){vital.innerHTML=status;vital._last=status}
 const ammo='<small>行進速度</small><strong>'+speed+'<em> km/h</em></strong><i style="--hp:'+Math.min(100,speed/20*100)+'%"></i>';
 const rack=$('#rounds');if(rack._last!==ammo){rack.innerHTML=ammo;rack._last=ammo}
 if(brief._ref===msn&&G.uTime.value-brief._at<.4)return;brief._at=G.uTime.value;brief._ref=msn;const goals=msn.op?opLeft():[];const title=msn.n+'<small>'+(msn.op?'作戰目標　'+goals.filter(o=>!o.n).length+' / '+msn.op.length:'任務詳情')+'</small>';
 if(brief._last!==title){brief.innerHTML=title;brief._last=title}
}
function meCam(dt){{const c=app.classList.contains('cine'),u=c?0:Math.min(1,uiA+dt/1.2);if(u!==uiA){uiA=u;app.style.setProperty('--ui',u.toFixed(3))}}const el=$('#pc');el.hidden=true;if(!started||show||!P||mode!='field'||uiA<.02){return}
 instruments();
 // 受損圖用一台站姿的座機複本建模（含腿），部位顏色對應到實際座機
 if(xrP.src!==P){xrP.src=P;const S=new T.Scene(),M2=player(S,PAL.tan,{R:mod.armR,L:mod.armL},mod.back);setup(M2,0,0,0);useBlender(M2,look.bl);M2.pos.set(0,0,0);M2.yaw=M2.ty=0;M2.pitch=0;for(const L of M2.legs){home(M2,L,L.foot);L.yaw=0;L.t=1}pose(M2,0);M2.root.updateMatrixWorld(true);M2.legsG.updateMatrixWorld(true);xrP.build(M2);for(const it of xrP.items)if(it.p)it.p=P.parts[it.p.key]||it.p;
  const b=new T.Box3();for(const it of xrP.items)b.expandByObject(it.src);const sz=b.getSize(v());xrP.R=clamp(Math.max(sz.x,sz.z,sz.y*.6)*.6,1.6,9);xrP.cy=(b.min.y+b.max.y)/2}xrP.step(dt);xrP.fade(dt);
 // 正上方俯視的半透明受損模型：固定在畫面正下方「正中央」（主人圈的位置，疊到座機也照放，不准挪），姿勢與方向都不動（車頭朝上）；戰場訊息（黃字）顯示在模型上方
 const W=cv.width,H=cv.height,Z=Math.round(Math.min(W*.135,H*.255)),{x,y,w,h,alpha}=layouts.inset('selfXR',(W-Z)/2,H*.01,Z,Z,W/VW()),D=xrP.R/Math.tan(5*PI/180);
 cam3.fov=10;cam3.aspect=1;cam3.near=Math.max(1,D-25);cam3.far=D+25;cam3.updateProjectionMatrix();cam3.position.set(0,xrP.cy+D*Math.cos(.5),-D*Math.sin(.5));cam3.up.set(0,1,0);cam3.lookAt(0,xrP.cy,0);cam3.updateMatrixWorld();insAt(alpha,xrP.s,cam3,x,y,w,h,false,2,'me');
 const k=VW()/W;$('#pcm').style.cssText=`left:${(x+w/2)*k}px;bottom:${(y+h)*k+4}px;top:auto;transform:translateX(-50%);text-align:center`;
 const ob=$('#obj'),my0=8+$('#top').offsetHeight+6;ob.style.top=my0+'px';const my1=my0+(ob.hidden?0:ob.offsetHeight+4);
 msgT-=dt;$('#pcm').hidden=msgT<=0;
 $('#top').style.cssText='';const mm=$('#mm'),my=Math.max(my1+6,VH()/2-mm.offsetHeight/2);mm.style.top=my+'px';mm.style.transform='none';$('#bb').style.top=my+mm.offsetHeight/2+'px'}
function hitCam(dt){const el=$('#hc');if(!started||show||!P||uiA<.02){el.hidden=true;return}
 if(hitc){hitc.t+=dt;if(hitc.t>2.5||!hitc.M.root.visible)hitc=null}
 const M=hitc?hitc.M:foe&&foe.root.visible&&foe.pos.distanceTo(P.pos)<170?foe:null;if(!M){el.hidden=true;return}el.hidden=false;
 if(xr.M!==M)xr.build(M);if(!xr.R){const b=new T.Box3();for(const it of xr.items)b.expandByObject(it.src);const sz=b.getSize(v());xr.R=clamp(Math.max(sz.x,sz.z,sz.y)*.62,2.4,9);xr.cy=(b.min.y+b.max.y)/2-M.pos.y}xr.step(dt);xr.fade(dt);
 const W=cv.width,H=cv.height,Z=Math.round(Math.min(W*.23,H*.405)),Y=Math.round(Z*.62),{x,y,w,h,alpha}=layouts.inset('enemyXR',W-Z-W*.012,H-Y-H*.035,Z,Y,W/VW());if(!alpha){el.hidden=true;return}
 // seen from the player's side, a little raised and turned, so the faces you can shoot are the ones shown
 const ce=v(M.pos.x,M.pos.y+xr.cy,M.pos.z),dx=P.pos.x-M.pos.x,dz=P.pos.z-M.pos.z,L=Math.hypot(dx,dz)||1,a=.55,c=Math.cos(a),s=Math.sin(a),R=xr.R*1.75;
 cam2.aspect=w/h;cam2.updateProjectionMatrix();cam2.position.set(ce.x+(dx*c-dz*s)/L*R,ce.y+xr.R*.95,ce.z+(dx*s+dz*c)/L*R);cam2.lookAt(ce);cam2.updateMatrixWorld();insAt(alpha,xr.s,cam2,x,y,w,h,false,true);
 const k=VW()/W;el.style.cssText=`left:${x*k}px;top:${(H-y-h)*k}px;width:${w*k}px;height:${h*k}px;opacity:calc(var(--ui,1)*${alpha})!important`;
 const tp=M===foe&&M.parts[tgt]?.alive?M.parts[tgt]:M.parts.hull,pc=Math.max(0,Math.round(tp.hp/tp.max*100)),cl=pc>60?'w':pc>30?'y':'r';
 const tx=`<p>${M.name}　${Math.round(L)} m</p>${hitc?`<b class="${hitc.c}">${hitc.txt}${hitc.dmg?' -'+hitc.dmg:''}</b>`:''}<i class="${cl}">${M===foe?'瞄準 ':''}${tp.label} ${pc}%</i>`;if(el._t!==tx){el.innerHTML=tx;el._t=tx}}
function hurt(p,pen,dmg,n,dir,at,big){const M=p.mech,by=hurtBy;hurtBy=null;hurt0.pl=by===P||!!(by&&by.player);if(by!==P||M.player||!M.alive)return hurt0(p,pen,dmg,n,dir,at,big);if(M===foe&&p.key===tgt&&has('f6'))dmg*=1.1;if(has('s4')&&M.trcT>G.uTime.value&&by&&by.player&&by!==P)dmg*=1.06;if(!big&&has('sX'))M.suppT=G.uTime.value+3;if(!big)M.trcT=G.uTime.value+4;
 const q=!p.alive&&M.alive?M.parts.hull:p,hp0=q.hp,wasA=q.alive;hurt0(p,pen,dmg,n,dir,at,big);const ric=hurt0.ric;if(big&&!ric&&has('fX')&&q.main&&M.alive&&q.alive&&Math.random()<rackChance([...TS])){q.hp=0;label(at.clone().add(v(0,1.5,0)),'彈藥架命中','r')}const dd=Math.max(0,Math.round(hp0-q.hp));
 xr.hit(M,at);xr.flashPart(q);if(!big&&ric)return;hitc={M,t:0,txt:ric?'跳彈':'擊穿',c:ric?'g':'y',dmg:ric?0:dd}}
function hurt0(p,pen,dmg,n,dir,at,big){{const pl=hurt0.pl;hurt0.pl=false;const M=p.mech;if(MP.field){if(M.remote){if(MP.host&&!pl)hitRemote(M,p,pen,dmg,n,dir,at,big);return}if(MP.client&&M.nid!=null&&!MP.applying)hurtFoe(p,pen,dmg,n,dir,at,big);if(MP.host)mpDirty(M)}}const M=p.mech,LB=!M.alive&&!M.player?()=>{}:label;if(!p.alive&&M.alive&&!M.player)p=M.parts.hull;let ar=p.ar;if(p.main&&!M.player&&!(M.kind&&'agkqryoj'.includes(M.kind))){const ln=n.clone().applyQuaternion(M.root.getWorldQuaternion(q0).invert()),t=M.kind=='t';ar=M.kind=='i'?(ln.z>.5?170:ln.z<-.5?60:Math.abs(ln.y)>.6?50:100):(ln.z>.5?(M.cas?165:t?120:75):ln.z<-.5?(t?35:25):Math.abs(ln.y)>.6?30:(t?60:45))*(M.hover?.75:1)}
 const ca=clamp(-n.dot(dir),.12,1),eff=ar/Math.max(ca,.3);const ric=pen<eff;let d=dmg*rand(.85,1.15);const cr=!ric&&big&&Math.random()<.12;if(M.player)DST[DSRC]=(DST[DSRC]||0)+(ric?d*(p.kind=='plate'?.5:.25):d);p.m.uniforms.uHit.value=big?1:.55;
 if(ric){d*=p.kind=='plate'?.5:.25;const r=dir.clone().addScaledVector(n,-2*dir.dot(n));sparks(at,big?20:4,r,13);SND.ping();if(big){flash(at,1.1,1.8);fx.add({x:at.x,y:at.y,z:at.z,vx:r.x*20,vy:r.y*20+2,vz:r.z*20,k:2,s:.12,st:7,life:.3,a:1,c:[1,.85,.5]});smoke(at,2,.45,{c:[.7,.68,.64],life:.8});fx.add({x:at.x,y:at.y,z:at.z,vx:r.x*26,vy:r.y*26+3,vz:r.z*26,k:2,s:.16,st:9,life:.4,a:1,c:[1,.7,.3]})}if(!M.player&&(big||bt<=0)){LB(at,'跳彈','g');bt=.3}}
 else{if(cr)d*=1.7;sparks(at,big?26:4,n);if(big){flash(at,1.9,3);fx.add({x:at.x,y:at.y,z:at.z,vx:0,vy:0,vz:0,k:1,s:1.5,life:.06,a:1,fade:0,c:[1,.9,.6]});for(let j=0;j<10;j++){const q=v(rand(-1,1),rand(-.2,1.2),rand(-1,1)).normalize().addScaledVector(n,1.2).normalize().multiplyScalar(rand(6,14));fx.add({x:at.x,y:at.y,z:at.z,vx:q.x,vy:q.y,vz:q.z,k:2,s:.1,st:5,life:rand(.4,.9),a:1,c:[1,.55,.2],g:-14,dr:.4})}for(let j=0;j<3;j++)fx.add({x:at.x,y:at.y,z:at.z,vx:n.x*1.2,vy:n.y*1.2+.4,vz:n.z*1.2,k:3,s:rand(.3,.5),gr:.6,life:rand(.15,.3),a:1,c:[1,.5,.12],dr:3});smoke(at,4,.75,{c:[.22,.21,.2],life:1.8});splinter(at,6,hex(M.C.b),4.5,.13);SND.hit();if(!M.player)LB(at,(cr?'致命一擊 -':'-')+Math.round(d),cr?'r':'w')}else if(!M.player&&bt<=0){LB(at,'-'+Math.round(d*3),'w');bt=.3}}
 if(M.player){P.hitT=G.uTime.value;if(!ric&&big&&P.era>0&&(p.main||p.kind=='plate')){d*=.2;P.era--;LB(at,'反應裝甲作動（剩 '+P.era+'）','y');flash(at,1.8,3);dia()}
  if(!ric&&big&&p.main&&Math.random()<(mod.breech=='rack'?.03:.08)){d+=28;LB(at,'彈架誘爆','r')}
  if(mod.kit=='uk'&&bag.kitOn!==0){P.kitHp=(P.kitHp??kf().kitHp)-d*.35;if(P.kitHp<=0){bag.kitOn=0;LB(at,'霍巴特套件被打掉','r');applyMod()}}
  if(mod.skirt=='mesh'&&(p.key=='plL'||p.key=='plR')){P.meshHp=(P.meshHp??40)-(big?6:10);if(!big)d*=.7;if(P.meshHp<=0){mod.skirt='none';LB(at,'側裙鐵絲網被打斷','r')}}
  const lp=at.clone().add(v(0,1.35,0));
  if(ric){const rd=Math.round(d);if(big||pbt<=0){label(lp,rd>0?'跳彈 -'+rd:'跳彈','g');if(!big)pbt=.3}}
  else{xrP.flashPart(p);if(big)label(lp,(cr?'致命一擊 ':'')+p.label+' -'+Math.round(d),'r');else{pSum+=d;pSumP=p;pSumAt=at.clone()}}}
 p.hp-=d;hurt0.ric=ric;if(!M.player&&M.alive)alert(M);if(M.alive&&!p.main&&!ric&&big)M.parts.hull.hp-=d*.12;
 const u=p.m.uniforms.uBurn;u.value=Math.max(u.value,(1-Math.max(p.hp,0)/p.max)*.5);
 if(M.alive){if(p.hp<=0&&p.alive)breakPart(p,dir,!M.alive&&!M.player);if(M.alive&&M.parts.hull.hp<=0)breakPart(M.parts.hull,dir)}else if(p.hp<=0&&p.kind)breakPart(p,dir,true);
 if(M.player){shake=Math.max(shake,big?.45:.06);dia()}else dia()}
// blast damage: every live part within R takes a share, thinned by its armour
function splash(T,at,R,dmg,skip){if(!T)return;if(MP.field){if(T.remote){if(MP.host)splRemote(T,at,R,dmg);return}if(MP.client&&T.nid!=null&&!MP.applying)splFoe(T,at,R,dmg,skip);if(MP.host)mpDirty(T)}let any=false,pTot=0,pTop=null,pTopX=0;if(T.player&&mod.skirt=='mesh'&&(P.meshHp??40)>0)dmg*=.7;for(const k in T.parts){const p=T.parts[k];if(!p.alive||p===skip)continue;const d=wp(p).distanceTo(at);if(d>R)continue;let x=dmg*(1-d/R)*60/(60+p.ar)*rand(.85,1.15);if(!T.player&&(p.kind=='leg'||p.kind=='track')&&kf().rkt)x*=kf().rkt;p.hp-=x;if(T.player){DST[DSRC]=(DST[DSRC]||0)+x;xrP.flashPart(p);pTot+=x;if(x>pTopX){pTopX=x;pTop=p}}any=true;const u=p.m.uniforms;u.uHit.value=Math.max(u.uHit.value,.6);u.uBurn.value=Math.max(u.uBurn.value,(1-Math.max(p.hp,0)/p.max)*.5);if(!p.main&&T.alive)T.parts.hull.hp-=x*.12;if(p.hp<=0&&T.alive){const o=wp(p).sub(T.pos);o.y=.4;breakPart(p,o.normalize())}}
 if(!any)return;if(T.player&&pTop&&pTot>=1)label(T.pos.clone().add(v(0,2.8,0)),'爆風 '+pTop.label+' -'+Math.round(pTot),pTot>=25?'r':'o');if(T.alive&&T.parts.hull.hp<=0)breakPart(T.parts.hull,v(0,1,0));if(T.player)shake=Math.max(shake,.4);dia()}
function hitProp(p,at,dmg,big,by){if(p.kind=='truck'){truckHit(p,at,dmg,big,by);return}if(p.kind=='hedge'&&big)dmg*=2.2;const c=hex(p.col);dust(at,big?6:1,big?.9:.4,c.map(x=>x*.95));if(big)splinter(at,5,c,4,.2);p.hp-=dmg;if(p.hp>0)return;
 const o=v(p.x,height(p.x,p.z)+.7,p.z);if(p.kind=='tree'){detach(p.mesh,v(rand(-1,1),2,rand(-1,1)),'x')}else scene.remove(p.mesh);props.splice(props.indexOf(p),1);
 if(p.kind=='drum'){boom(o,1.1);splinter(o,8,c,7,.25);for(const M of[P,...foes])if(M&&M.alive){const d=M.pos.distanceTo(o);if(d<4.5)for(const L of M.legs)if(L.part.alive)hurt(L.part,200,45*(1-d/6),v(0,1,0),v(0,-1,0),wp(L.part),true)}for(const z of[...props])if(z.kind!='solid'&&Math.hypot(z.x-p.x,z.z-p.z)<2.5)hitProp(z,v(z.x,.6,z.z),60,true)}
 else{splinter(o,p.kind=='brick'?30:16,c,4.5,p.kind=='brick'?.36:.28);dust(o,12,1.3,c);SND.tear()}}
/* ---- shots ---- */
const shots=[],ray=new T.Raycaster();
function muzzle(p,d,big){const n=big?8:3;for(let i=0;i<n;i++){const k=rand(.3,1);fx.add({x:p.x+d.x*k*(big?1.2:.4),y:p.y+d.y*k*(big?1.2:.4),z:p.z+d.z*k*(big?1.2:.4),vx:d.x*rand(4,16)*(big?1:.5)+rand(-1,1),vy:d.y*rand(4,16)*(big?1:.5)+rand(-.5,1),vz:d.z*rand(4,16)*(big?1:.5)+rand(-1,1),k:3,s:big?rand(.45,.9):rand(.14,.28),gr:1.8,life:rand(.05,.13),a:1,c:[1,.62,.2],dr:7})}
 if(!big&&Math.random()<.5)fx.add({x:p.x+d.x*.3,y:p.y+d.y*.3,z:p.z+d.z*.3,vx:0,vy:0,vz:0,k:1,s:rand(.4,.6),life:.04,a:1,fade:0,c:[1,.75,.35]});
 if(big){flash(p,2.2,3.5);fx.add({x:p.x+d.x*1.2,y:p.y+d.y*1.2,z:p.z+d.z*1.2,vx:0,vy:0,vz:0,k:1,s:1.6,life:.06,a:1,fade:0,c:[1,.7,.3]});
  for(let i=0;i<5;i++){const k=rand(.6,2.2),q=rand(1,3);fx.add({x:p.x+d.x*k,y:p.y+d.y*k,z:p.z+d.z*k,vx:d.x*q,vy:d.y*q,vz:d.z*q,k:3,s:rand(.6,1),gr:.8,life:rand(.08,.16),a:1,c:[1,.55,.15],dr:4})}
  for(let i=0;i<6;i++){const k=rand(.8,3),q=rand(1.5,4);fx.add({x:p.x+d.x*k,y:p.y+d.y*k,z:p.z+d.z*k,vx:d.x*q+rand(-.4,.4)+.3,vy:d.y*q+rand(0,.6),vz:d.z*q+rand(-.4,.4),s:rand(.7,1.1),gr:2.4,life:rand(1.4,2.4),a:.8,c:[.72,.69,.63],dr:1.2})}
  for(let i=0;i<8;i++){const q=rand(16,28);fx.add({x:p.x,y:p.y,z:p.z,vx:d.x*q+rand(-2,2),vy:d.y*q+rand(-1,2),vz:d.z*q+rand(-2,2),k:2,s:.08,st:4,life:rand(.15,.35),a:1,c:[1,.75,.35],g:-9})}
  const gy=height(p.x,p.z);if(p.y-gy<3.5)for(let i=0;i<14;i++){const a=i/14*6.283,q=rand(5,8);fx.add({x:p.x+d.x*1.5,y:gy+.15,z:p.z+d.z*1.5,vx:Math.cos(a)*q+d.x*4,vy:rand(.1,.5),vz:Math.sin(a)*q+d.z*4,s:.6,gr:2.2,life:rand(.5,.8),a:.75,c:DU,dr:3.5})}}
 if(big){const sx=-d.z,sz=d.x;for(const g of[-1,1])for(let i=0;i<3;i++)fx.add({x:p.x,y:p.y,z:p.z,vx:sx*g*rand(3,6)+d.x*2,vy:rand(.2,1),vz:sz*g*rand(3,6)+d.z*2,s:rand(.5,.8),gr:2.6,life:rand(.6,1.1),a:.85,c:[.7,.66,.58],dr:3})}}
// 火砲開火：砲口火球、制退器側噴、煙環、砲口煙團、火星、地面衝擊揚塵
function gunBlast(m,t,s=1){sp=m;const dx=t.x-m.x,dz=t.z-m.z,h=Math.hypot(dx,dz)||1,c=Math.cos(.85),d=v(dx/h*c,Math.sin(.85),dz/h*c),sd=v(dz/h,0,-dx/h),up=v().crossVectors(d,sd).normalize(),A=(p,o)=>fx.add({x:p.x,y:p.y,z:p.z,...o});
 flash(m,4.2*s,8*s);const f2=m.clone().addScaledVector(d,1.8*s);A(f2,{vx:0,vy:0,vz:0,k:1,s:2.4*s,life:.07,a:1,fade:0,c:[1,.7,.3]});
 for(let i=0;i<16*s;i++){const p=m.clone().addScaledVector(d,rand(0,2.6)*s),q=rand(6,24)*s;A(p,{vx:d.x*q+rand(-1.5,1.5),vy:d.y*q+rand(-1.5,1.5),vz:d.z*q+rand(-1.5,1.5),k:3,s:rand(.6,1.3)*s,gr:1.4,life:rand(.1,.32),a:1,c:[1,.55,.15],dr:6})}
 for(let i=0;i<7;i++){const p=m.clone().addScaledVector(d,rand(.8,3)*s),q=rand(1,4);A(p,{vx:d.x*q,vy:d.y*q+rand(0,1),vz:d.z*q,k:3,s:rand(1.3,2.1)*s,gr:.6,life:rand(.14,.3),a:1,c:[1,.5,.12],dr:4})}
 for(const g of[-1,1])for(let i=0;i<5;i++){const q=rand(6,12)*s;A(m,{vx:sd.x*g*q+d.x*3,vy:rand(-.5,1),vz:sd.z*g*q+d.z*3,k:3,s:rand(.4,.75)*s,gr:1.6,life:rand(.09,.18),a:1,c:[1,.6,.2],dr:7})}
 const rc=m.clone().addScaledVector(d,2*s);for(let i=0;i<18;i++){const a=i/18*6.283,r=v().addScaledVector(sd,Math.cos(a)).addScaledVector(up,Math.sin(a)),q=rand(2.6,3.6)*s,f=rand(4,6);A(rc,{vx:r.x*q+d.x*f,vy:r.y*q+d.y*f,vz:r.z*q+d.z*f,s:.85*s,gr:2.2,life:rand(1.6,2.4),a:.85,c:[.76,.72,.66],dr:1.3})}
 for(let i=0;i<11*s;i++){const p=m.clone().addScaledVector(d,rand(.5,6)*s),q=rand(2,8);A(p,{vx:d.x*q+rand(-.6,.6)+.4,vy:d.y*q+rand(0,.8),vz:d.z*q+rand(-.6,.6)+.2,s:rand(1.1,1.8)*s,gr:2.6,life:rand(2.6,4.2),a:.9,c:[.64,.6,.54],dr:.8})}
 for(let i=0;i<14*s;i++){const q=rand(14,30);A(m,{vx:d.x*q+rand(-3,3),vy:d.y*q+rand(-2,3),vz:d.z*q+rand(-3,3),k:2,s:.1,st:rand(3,6),life:rand(.3,.7),a:1,c:[1,.72,.3],g:-9,dr:.6})}
 const gy=height(m.x,m.z);if(m.y-gy<7){for(let i=0;i<22*s;i++){const a=i/(22*s)*6.283,q=rand(8,13)*s;fx.add({x:m.x,y:gy+.2,z:m.z,vx:Math.cos(a)*q,vy:rand(.2,.9),vz:Math.sin(a)*q,s:.85*s,gr:2.4,life:rand(.6,1.1),a:.8,c:DU,dr:3.5})}
  const fp=m.clone().addScaledVector(d,3*s);fp.y=height(fp.x,fp.z);dust(fp,10*s,1.3*s)}
 if(P)shake=Math.max(shake,clamp(1-P.pos.distanceTo(m)/70,0,1)*.6*s)}
function shoot(M,from,to,sp,spd,o){if(M&&!M.player){const k=M.eid||M.kind||'?';DSH[k]=(DSH[k]||0)+1}if(M&&!M.player&&M.suppT>G.uTime.value)sp*=2.5;if(M&&!M.player&&P&&P.smkT>G.uTime.value&&M.pos.distanceTo(P.pos)<28)sp*=1.8;if(M&&!M.player&&M.grp)sp*=cmdK(M)*c3K;const d=to.clone().sub(from);const L=d.length();d.normalize();d.x+=rand(-sp,sp);d.y+=rand(-sp,sp);d.z+=rand(-sp,sp);d.normalize();if(!(o&&o.nm))muzzle(from,d,o&&o.big);shots.push({M,p:from.clone(),d,spd,t:0,...o});if(MP.field)mpShot(M,from,d,spd,o)}
// 連線：別人開的一槍，只畫出來、會打壞場景物件，不傷機體
function ghostShot(M,from,d,spd,o){if(!o.nm)muzzle(from,d,o.big);shots.push({M,p:from.clone(),d,spd,t:0,gh:1,big:!!o.big,nm:!!o.nm,dmg:o.big?60:4});sp=from;if(o.big)SND.can(1.1);else if(Math.random()<.5)SND.gat()}
function ghostRocket(M,p,vv,o){rockets.push({M,p,v:vv,t:0,...o,gh:1});if(o.big){if(M&&M.nid!=null){sp=p;SND.arty(p,1.2)}return}flash(p,1.2,2);smoke(p,4,.6,{c:[.66,.62,.55],a:.8,life:.7});sp=p;SND.msl()}
function meshes(M){const a=[];for(const k in M.parts){const p=M.parts[k];if(p.alive||p.key=='tur'||p.key=='eng')for(const m of p.meshes)if(m.userData.part)a.push(m)}return a}
function stepShots(dt){const pm=props.filter(p=>p.mesh.visible).map(p=>p.mesh);const tg=new Map();const get=M=>{let a=tg.get(M);if(!a){a=[...pm];for(const X of[P,...foes,...wrecks,...mechs()])if(X&&X!==M&&X.pos.distanceTo(M.pos)<95)a.push(...meshes(X));tg.set(M,a)}return a},getLR=()=>{let a=tg.get('LR');if(!a){a=[...pm,...meshes(P)];tg.set('LR',a)}return a};// lr：灘頭預先標定的遠距機槍彈，只會打到自己的座機
 for(let i=shots.length-1;i>=0;i--){const s=shots[i];const L=s.spd*dt;ray.set(s.p,s.d);ray.near=0;ray.far=L;const h=ray.intersectObjects(s.lr?getLR():get(s.M),false)[0];s.t+=dt;let dead=s.t>(s.lr?3.5:1.6);
  if(h){dead=true;const n=h.face.normal.clone().transformDirection(h.object.matrixWorld);const u=h.object.userData;if(u.part){const hp=u.part;hurtBy=s.M;DSRC=s.M?s.M.eid||s.M.kind||'?':'?';fx.add({x:h.point.x,y:h.point.y,z:h.point.z,vx:0,vy:0,vz:0,k:1,s:s.big?1.3:.5,life:.07,a:1,fade:0,c:[1,.75,.35]});if(s.gh){sparks(h.point,s.big?8:2,n);if(s.big)boom(h.point,.5)}else{hurt(hp,s.pen,s.dmg,n,s.d,h.point,s.big);if(s.he){splash(hp.mech,h.point,(s.M===P&&has('fB')?3.9:3)*(s.M===P?(kf().heR||1):1),s.he,hp);boom(h.point,.6)}}tg.clear()}else if(u.prop){hitProp(u.prop,h.point,s.dmg,s.big,s.M);tg.clear();pm.length=0;for(const p of props)if(p.mesh.visible)pm.push(p.mesh)}}
  else{s.p.addScaledVector(s.d,L);const gh=height(s.p.x,s.p.z);if(s.p.y<gh){dead=true;s.p.y=gh+.1;dust(s.p,s.big?14:s.lr?6:3,s.big?1.2:s.lr?.8:.5,s.lr&&gh<.05?[.84,.9,.92]:DU);if(s.big){scorch(s.p,1.9);splinter(s.p,9,[.55,.43,.3],6,.2);flash(s.p,1,1.6);for(let j=0;j<8;j++)fx.add({x:s.p.x,y:s.p.y,z:s.p.z,vx:rand(-1,1)+s.d.x*2,vy:rand(5,10),vz:rand(-1,1)+s.d.z*2,s:rand(.35,.6),gr:2,life:rand(.7,1.2),a:.85,c:[.42,.35,.26],dr:2.4});SND.hit()}else for(let j=0;j<2;j++)fx.add({x:s.p.x,y:s.p.y,z:s.p.z,vx:rand(-.5,.5),vy:rand(2,4),vz:rand(-.5,.5),s:.22,gr:1.6,life:rand(.3,.5),a:.8,c:[.5,.42,.32],dr:3})}
   if(!s.nm){const B_=s.big;fx.add({x:s.p.x,y:s.p.y,z:s.p.z,vx:s.d.x,vy:s.d.y,vz:s.d.z,k:2,s:B_?.28:.1,st:B_?12:9,life:dt*1.01,a:1,fade:0,c:[1,.74,.3]});fx.add({x:s.p.x,y:s.p.y,z:s.p.z,vx:0,vy:0,vz:0,k:3,s:B_?.4:.16,life:dt*1.01,a:1,fade:0,c:[1,.85,.5]});if(B_||Math.random()<.5)fx.add({x:s.p.x-s.d.x*L*.5,y:s.p.y-s.d.y*L*.5,z:s.p.z-s.d.z*L*.5,vx:s.d.x*.01,vy:s.d.y*.01,vz:s.d.z*.01,k:2,s:B_?.14:.06,st:B_?16:14,life:B_?.16:.09,a:.9,c:[.95,.45,.14]});if(s.big)smoke(s.p,1,.32,{life:.9,a:.6,c:[.78,.75,.68],up:.15,vx:0})}}
  if(dead)shots.splice(i,1)}}
/* ---- rockets: ballistic, telegraphed, blast on impact ---- */
const rockets=[];
function launch(M,from,to,th=.55,o={}){if(!M||!M.player){const k=M?M.eid||M.kind||'?':'arty';DSH[k]=(DSH[k]||0)+1}if(M&&!M.player&&(has('mY')||MP.field&&mechs().some(X=>X.alive&&X!==P&&has('mY')&&X.pos.distanceTo(P.pos)<(mod.sup=='radio'?37.5:25)))){const a=Math.random()*6.283,r=has('mY')?rand(3,5):rand(1.5,2.5);to=to.clone();to.x+=Math.cos(a)*r;to.z+=Math.sin(a)*r;if(o.mark)o={...o,mark:to.clone()}}const dx=to.x-from.x,dz=to.z-from.z,d=Math.hypot(dx,dz),V=Math.sqrt(9.8*Math.max(d,6)/Math.sin(2*th));rockets.push({M,p:from.clone(),v:v(dx/d*Math.cos(th)*V,Math.sin(th)*V+(to.y-from.y)/Math.max(.5,d/V),dz/d*Math.cos(th)*V),t:0,...o});if(o.str){const r=rockets[rockets.length-1],L=to.clone().sub(from),tt=L.length()/o.str;r.v.copy(L.divideScalar(tt));r.v.y+=4.9*tt}if(MP.field)mpRocket(rockets[rockets.length-1]);if(o.big)return;flash(from,1.2,2);smoke(from,4,.6,{c:[.66,.62,.55],a:.8,life:.7});{const rv=rockets[rockets.length-1].v.clone().normalize();for(let i=0;i<7;i++){const q=rand(4,9);fx.add({x:from.x,y:from.y,z:from.z,vx:-rv.x*q+rand(-1,1),vy:-rv.y*q+rand(-.5,1),vz:-rv.z*q+rand(-1,1),s:rand(.4,.7),gr:2.4,life:rand(.6,1.1),a:.8,c:[.7,.67,.6],dr:3})}fx.add({x:from.x-rv.x*.6,y:from.y-rv.y*.6,z:from.z-rv.z*.6,vx:-rv.x*6,vy:-rv.y*6,vz:-rv.z*6,k:3,s:.55,life:.1,a:1,c:[1,.6,.2],dr:5})}sp=from;SND.msl();noise(1800,.3,.12,'bandpass',380)}
function stepRockets(dt){const pm=props.filter(p=>p.mesh.visible).map(p=>p.mesh);for(let i=rockets.length-1;i>=0;i--){const r=rockets[i];r.t+=dt;if(r.big&&!r.wh&&r.v.y<0&&P&&Math.hypot(r.p.x-P.pos.x,r.p.z-P.pos.z)<60&&(r.p.y-height(r.p.x,r.p.z))/-r.v.y<1.4){r.wh=1;sp=P.pos.clone();SND.whistle()}if(r.home&&r.t>.35&&r.home.alive&&r.home.mech.alive){const w=wp(r.home).sub(r.p).normalize().multiplyScalar(Math.max(34,r.v.length()));r.v.lerp(w,Math.min(1,dt*3.2))}else r.v.y-=9.8*dt;const L=r.v.length()*dt,dir=r.v.clone().normalize();ray.set(r.p,dir);ray.near=0;ray.far=L;
  const tg=[...pm];for(const X of[P,...foes,...wrecks,...mechs()])if(X&&X!==r.M&&(r.M===P||r.M&&r.M.player||X===P||X.remote||!X.alive)&&X.pos.distanceTo(r.p)<40)tg.push(...meshes(X));if(r.mark&&r.M===P&&Math.random()<.5)fx.add({x:r.mark.x,y:r.mark.y+.2,z:r.mark.z,vx:0,vy:0,vz:0,k:1,s:1.1,life:.07,a:1,fade:0,c:[1,.25,.15]});const h=ray.intersectObjects(tg,false)[0];let at=null;
  if(h){at=h.point;const u=h.object.userData;if(u.prop)hitProp(u.prop,at,40,true);else if(u.part){const n=h.face.normal.clone().transformDirection(h.object.matrixWorld);hurtBy=r.M;DSRC=r.M?r.M.eid||r.M.kind||'?':'arty';if(!r.gh)hurt(u.part,r.big?110:r.M===P?100:80,r.big?60:r.M===P?55:30,n,dir,at,true)}}else{r.p.addScaledVector(dir,L);if(r.p.y<height(r.p.x,r.p.z)){at=r.p.clone();at.y=height(at.x,at.z)+.1}}
  if(at||r.t>(r.big?25:6)){rockets.splice(i,1);if(at){if(r.M!==P&&P&&IMP.length<4000)IMP.push([G.uTime.value,Math.round(at.distanceTo(P.pos)),r.M?r.M.eid||r.M.kind||'?':'arty']);boom(at,r.sr?1.7:r.big?2.6:.85);DSRC=r.M?r.M.eid||r.M.kind||'?':'arty';if(!r.gh)for(const X of r.M===P?foes:alivePl(P))if(X.alive&&X.pos.distanceTo(at)<16)splash(X,at,(r.sr||(r.big?11:r.M===P?4.5:5))*(r.M===P&&has('fY')?1.25:1),r.sd||(r.big?75:r.M===P?55:40))}continue}
  if(r.big){shellFx(r,dir,L);continue}
  const bk=r.v.clone().multiplyScalar(-.25);fx.add({x:r.p.x,y:r.p.y,z:r.p.z,vx:bk.x,vy:bk.y,vz:bk.z,k:2,s:.2,st:4,life:dt*1.01,a:1,fade:0,c:[1,.8,.4]});fx.add({x:r.p.x-dir.x*.4,y:r.p.y-dir.y*.4,z:r.p.z-dir.z*.4,vx:0,vy:0,vz:0,k:3,s:rand(.3,.45),life:.07,a:1,c:[1,.6,.2]});
  for(let j=0;j<2;j++){const q=r.p.clone().addScaledVector(dir,-L*(j+.5)/2);fx.add({x:q.x,y:q.y,z:q.z,vx:rand(-.3,.3)+.2,vy:rand(0,.4),vz:rand(-.3,.3),s:rand(.28,.42),gr:2.6,life:rand(1.4,2.2),a:.7,c:[.74,.72,.67],dr:.6})}}}
// 曲射砲彈飛行：發光彈體拉線、連續的細尾煙（逐段補點不斷線）、下墜時彈底曳光轉紅
function shellFx(r,dir,L){const p=r.p,A=o=>fx.add(o);A({x:p.x,y:p.y,z:p.z,vx:r.v.x,vy:r.v.y,vz:r.v.z,k:2,s:.24,st:5,life:.05,a:1,c:r.v.y<0?[1,.55,.3]:[1,.85,.5]});
 A({x:p.x,y:p.y,z:p.z,vx:0,vy:0,vz:0,k:3,s:.22,life:.06,a:1,c:[1,.6,.2]});
 for(let j=0;j<2;j++){const q=p.clone().addScaledVector(dir,-L*j/2);A({x:q.x+rand(-.05,.05),y:q.y,z:q.z+rand(-.05,.05),vx:rand(-.15,.15)+.25,vy:rand(0,.25),vz:rand(-.15,.15)+.1,s:rand(.22,.36),gr:3.4,life:rand(1.4,2.2),a:.6,c:[.72,.7,.66],dr:.4})}
}
/* ---- input ---- */
const inp={x:0,y:0,can:false,gat:false},keys={};let looking=false;let orb=0,orbT=0,zoom=1,pitchO=0;
const mouseFire=[false,false],mouseOrders=new Set();
const mouseLocked=()=>document.pointerLockElement===cv;
function fieldControls(){
 return started&&mode==='field'&&P?.alive&&!over&&!show&&!spec&&!layouts.active&&
  !app.classList.contains('cine')&&!setOpen()&&!modOpen()&&$('#bp').hidden;
}
function combatControls(){return fieldControls()&&$('#map').hidden}
function clearMouseFire(){
 mouseFire.fill(false);
 for(const slot of mouseOrders)slot.want=0;
 mouseOrders.clear();
}
function releaseMouse(){
 clearMouseFire();
 if(mouseLocked())document.exitPointerLock();
}
function captureMouse(){
 if(!cv.requestPointerLock||mouseLocked())return;
 try{cv.requestPointerLock()?.catch(()=>{})}catch{}
}
document.addEventListener('pointerlockchange',()=>{
 if(!mouseLocked())clearMouseFire();
 else if(!free||!combatControls())releaseMouse();
});
addEventListener('blur',releaseMouse);
document.addEventListener('visibilitychange',()=>{if(document.hidden)releaseMouse()});
cv.addEventListener('mousemove',e=>{
 if(!mouseLocked()||!free||!combatControls())return;
 orb-=e.movementX*.004;
 frP=clamp(frP-e.movementY*.004,-.7,1.1);
 orbT=1e9;
});
cv.addEventListener('mousedown',e=>{
 if(!mouseLocked()||!free||!combatControls()||![0,2].includes(e.button))return;
 const side=e.button===0?0:1,slot=P.slots[side];
 mouseFire[side]=true;
 if(slot.w!=='gat'&&slot.cd<=0&&!slot.salvo){slot.want=1;mouseOrders.add(slot)}
 e.preventDefault();
});
addEventListener('mouseup',e=>{
 if(e.button===0||e.button===2)mouseFire[e.button===0?0:1]=false;
});
{const st=$('#st'),nub=$('#nub');let id=null;const mv=e=>{const r=st.getBoundingClientRect();if(r.width<4||r.height<4||app.classList.contains('cine')){inp.x=inp.y=0;return}let x=(e.clientX-r.x)/r.width*2-1,y=(e.clientY-r.y)/r.height*2-1;if(rot())[x,y]=[y,-x];const l=Math.hypot(x,y);if(l>1){x/=l;y/=l}if(!isFinite(x)||!isFinite(y)){x=y=0}inp.x=x;inp.y=-y;nub.style.transform=`translate(${x*36}px,${y*36}px)`};
 st.onpointerdown=e=>{audio();id=e.pointerId;try{st.setPointerCapture(id)}catch(_){}mv(e)};st.onpointermove=e=>{if(e.pointerId===id)mv(e)};st.onpointerup=st.onpointercancel=e=>{if(e.pointerId!==id)return;id=null;inp.x=inp.y=0;nub.style.transform=''};
 // fire button: press and drag to lay the guns, let go to fire; drag back onto the button's middle and let go to hold fire
 for(const [side,b] of [$('#bc'),$('#bg')].entries()){const CX=24;let id=null,lx=0,ly=0,sx=0,sy=0,mv=false;const cx=()=>mv&&Math.hypot(lx-sx,ly-sy)<CX;
  b.onpointerdown=e=>{audio();e.preventDefault();id=e.pointerId;try{b.setPointerCapture(id)}catch(_){}[lx,ly]=loc(e);sx=lx;sy=ly;mv=false;looking=true;b.classList.add('on');b.classList.remove('cx');if(P?.slots[side].w=='gat')P.slots[side].held=true};
  b.onpointermove=e=>{if(e.pointerId!==id)return;const[x,y]=loc(e),dx=x-lx,dy=y-ly;lx=x;ly=y;if(Math.hypot(x-sx,y-sy)>CX*1.4)mv=true;b.classList.toggle('cx',cx());// 主人 2026-12-18：鎖定時拖開火鍵會把鏡頭壓低、扯到側面 → 鎖定中（瞄準交給鎖定）拖開火鍵不動鏡頭；沒鎖定時只左右轉，俯角只在自由瞄準或拖畫面時改
if(fpv){orb-=dx*.006;fpP=clamp(fpP-dy*.004,-.42,.5)}else if(free){orb-=dx*.006;frP=clamp(frP-dy*.004,-.7,.5)}else if(!(foe&&foe.alive))orb-=dx*.006;orbT=free?1e9:2.5};
  const end=e=>{if(e.pointerId!==id)return;id=null;looking=false;if(P)P.slots[side].held=false;const c=cx()||e.type!='pointerup';b.classList.remove('on','cx');if(c){if(P)label(P.pos.clone().add(v(0,4,0)),'取消射擊','g');return}if(P){const S=P.slots[side];if(S.w!='gat'&&(S.cd>0||S.salvo)){label(P.pos.clone().add(v(0,4,0)),'裝填中','g');return}S.want=S.w=='gat'?(S.spin>.5?0:.21):1}};// 主人 2026-12-19「為什麼他現在會自己攻擊……是我指令輸入太多他直接不斷執行」：裝填中放開不再排隊等裝填好自己打，只等對準最多 1 秒
b.onpointerup=end;b.onpointercancel=end;b.onlostpointercapture=end;addEventListener('blur',()=>{if(id!==null)end({pointerId:id,type:'pointercancel'})})}
 for(const[i,k]of[['#bm','msl']]){const b=$(i);b.onpointerdown=e=>{audio();e.preventDefault();inp[k]=true;if(P?.ms&&['msl','how'].includes(P.ms.type))P.ms.pulse=true;b.classList.add('on')};for(const t of['pointerup','pointercancel','pointerleave'])b.addEventListener(t,()=>{inp[k]=false;b.classList.remove('on')})}
 const pt=new Map();let mvd=0,pd=0;cv.onpointerdown=e=>{audio();if(e.pointerType==='mouse'&&mouseLocked())return;pt.set(e.pointerId,loc(e));looking=true;mvd=0;pd=0;try{cv.setPointerCapture(e.pointerId)}catch(_){}};
 cv.onpointermove=e=>{const a=pt.get(e.pointerId);if(!a)return;const[lx,ly]=loc(e),dx=lx-a[0],dy=ly-a[1];a[0]=lx;a[1]=ly;mvd+=Math.abs(dx)+Math.abs(dy);if(pt.size==2){const[b,c]=[...pt.values()];const d=Math.hypot(b[0]-c[0],b[1]-c[1]);if(pd){if(show)show.z=clamp(show.z*pd/d,.3,2);else zoom=clamp(zoom*pd/d,.42,1.5)}pd=d}else if(show){show.a+=dx*.012;show.p=clamp(show.p+dy*.005,.12,1.3);show.v=0}else if(mvd>8){orb-=dx*.009;if(fpv)fpP=clamp(fpP-dy*.004,-.42,.5);else if(free)frP=clamp(frP-dy*.004,-.7,1.1);else pitchO=clamp(pitchO+dy*.004,-1.6,.6);orbT=free?1e9:2.5}};
 const up=e=>{if(!pt.size||pt.size==1)looking=false;if(pt.delete(e.pointerId)&&mvd<8&&e.type=='pointerup'){if(e.pointerType==='mouse'&&free&&combatControls()&&cv.requestPointerLock){if(e.button===0)captureMouse()}else tap(...loc(e))}};cv.onpointerup=up;cv.onpointercancel=up;cv.addEventListener('wheel',e=>{if(show)show.z=clamp(show.z*(1+e.deltaY*.001),.45,1.4);else if(free)frP=clamp(frP-e.deltaY*.001,-.7,1.1);else zoom=clamp(zoom*(1+e.deltaY*.001),.42,1.5);e.preventDefault()},{passive:false});
 addEventListener('keydown',e=>{
 if(e.ctrlKey||e.altKey||e.metaKey||e.target.isContentEditable||/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName))return;
 if(e.code==='Escape'&&mouseLocked()){releaseMouse();return}
 if(e.code==='KeyM'&&fieldControls()){e.preventDefault();if(!e.repeat){if($('#map').hidden)$('#mm').click();else $('#map').click()}return}
 if(!combatControls())return;
 if(e.target.tagName=='BUTTON'&&e.code=='Space')e.target.blur();keys[e.code]=1;audio();if(e.code=='Space')e.preventDefault();if(e.code=='KeyQ')pick(true);if(e.code=='KeyL'&&!e.repeat&&P?.ms)P.ms.pulse=true});addEventListener('keyup',e=>keys[e.code]=0);addEventListener('blur',()=>{for(const k in keys)keys[k]=0;inp.can=inp.gat=inp.msl=false})}
function tap(x,y){if(show)return;const ms=foes.filter(M=>M.root.visible).flatMap(M=>meshes(M)).filter(m=>m.userData.part.alive);if(!ms.length)return;for(const[dx,dy]of[[0,0],[12,0],[-12,0],[0,12],[0,-12],[24,0],[-24,0],[0,24],[0,-24]]){ray.setFromCamera(new T.Vector2((x+dx)/VW()*2-1,-((y+dy)/VH())*2+1),cam);ray.near=0;ray.far=200;const h=ray.intersectObjects(ms,false)[0];if(h){const p=h.object.userData.part;if(foe!==p.mech)foe=p.mech;tgt=p.key;dia();return}}}
function pick(next){if(!foe)return;const ks=Object.keys(foe.parts).filter(k=>foe.parts[k].alive);if(next)tgt=ks[(ks.indexOf(tgt)+1)%ks.length];else if(!foe.parts[tgt]?.alive){const sh=tgt.startsWith('sh')&&'leg'+tgt.slice(2);tgt=sh&&foe.parts[sh].alive?sh:ks.includes('hull')?'hull':ks[0]}dia()}
/* ---- HUD ---- */
const DE={plF:[30,2,40,7],hull:[28,11,44,66],legLF:[6,8,14,20],legRF:[80,8,14,20],legLB:[6,64,14,20],legRB:[80,64,14,20],shLF:[0,2,9,26],shRF:[91,2,9,26],shLB:[0,64,9,26],shRB:[91,64,9,26],plL:[20,32,6,28],plR:[74,32,6,28],eng:[32,80,36,12],tur:[36,32,28,30],gun:[46,6,8,26],opt:[38,34,9,7],mg:[60,11,9,8]};
const DEM=Object.assign({},DE,{podL:[28,50,8,14],podR:[64,50,8,14]}),DEHW=Object.assign({},DE,{how:[42,62,16,16]}),DETM={};const DEH={hull:[26,22,48,58],trkL:[6,6,14,84],trkR:[80,6,14,84],plL:[21,14,4,66],plR:[75,14,4,66],eng:[32,82,36,12],tur:[40,12,20,12],gun:[46,0,8,13],opt:[30,50,40,6]},DEQ={hull:[30,60,40,34],tur:[30,34,40,24],gun:[38,4,24,30]},DEK={hull:[44,40,12,56],tur:[34,40,32,24],gun:[47,0,6,40],shd:[22,34,56,7],amm:[80,74,14,18],opt:[20,50,10,8]};const DEU=Object.assign({},DE,{podL:[27,28,8,32],podR:[65,28,8,32],fanLF:[4,6,18,18],fanRF:[78,6,18,18],fanLB:[4,66,18,18],fanRB:[78,66,18,18]});for(const k of['gun','legLF','legRF','legLB','legRB','shLF','shRF','shLB','shRB'])delete DEU[k];
const DET={hull:[28,10,44,70],trkL:[8,6,14,84],trkR:[78,6,14,84],plL:[23,14,4,66],plR:[73,14,4,66],eng:[32,80,36,12],tur:[36,32,28,30],gun:[46,2,8,28],opt:[38,34,9,7],mg:[58,12,9,8]},DEG={hull:[18,24,64,60],mg:[42,6,16,24]},DEA={hull:[20,52,60,36],tur:[36,34,28,22],gun:[46,2,8,32],shd:[24,26,52,7],amm:[82,70,14,18],opt:[4,70,14,14]};
const DEO={msl:[40,0,20,46],hull:[12,48,76,50]},DEJ={ant:[22,0,56,34],hull:[30,38,40,60]},DER={gun:[44,0,12,26],tur:[34,20,32,22],msl:[38,6,24,60],hull:[24,30,52,64]},DEY={hull:[15,20,70,60],ant:[62,0,22,20]},DEI={gun:[44,0,12,30],tur:[36,24,28,14],beam:[42,40,16,8],hull:[24,40,52,40],capL:[12,30,12,20],capR:[76,30,12,20],core:[36,62,28,16],radL:[12,56,12,22],radR:[76,56,12,22],legLF:[0,20,12,18],legRF:[88,20,12,18],legLB:[0,80,12,18],legRB:[88,80,12,18]},DEN={gun:[44,0,12,22],tur:[38,22,24,14],hull:[28,36,44,34],legLF:[4,20,18,22],legRF:[78,20,18,22],legLB:[4,72,18,22],legRB:[78,72,18,22]},DEB={hull:[40,10,20,80],wingL:[2,30,38,16],wingR:[60,30,38,16]},DED={hull:[25,25,50,50],gun:[44,0,12,24]},DEW={gun:[34,0,32,16],opt:[8,16,84,6],tur:[30,16,40,20],hull:[26,38,48,30],legL:[6,60,16,38],legR:[78,60,16,38]},DEHO={gun:[45,0,10,12],tur:[40,12,20,10],hull:[32,22,36,70],rot:[6,46,88,8],podL:[10,58,14,14],podR:[76,58,14,14]},DES={hull:[22,22,56,54],tur:[36,8,28,16],gun:[45,0,10,10],opt:[42,44,16,26],fan:[30,80,40,18]},DEZ={whl:[25,4,50,92],hull:[36,36,28,28]},DEC={legF:[44,0,12,22],ant:[28,26,44,10],hull:[24,38,52,30],tur:[40,70,20,10],gun:[46,82,8,10],legL:[6,62,14,36],legR:[80,62,14,36]};
const DPB={podL:[33,63,10,8],podR:[57,63,10,8]},DPH={how:[42,63,16,9]},DP={plF:[34,8,32,7],hull:[32,18,36,44],legL:[14,66,16,26],legR:[70,66,16,26],plL:[24,24,6,32],plR:[70,24,6,32],gat:[10,12,12,38],cannon:[78,4,12,46]};
// schematics are drawn front-up; the viewer looks from behind, so left stays left
const col=p=>{if(!p.alive)return'#2a2722';const r=p.hp/p.max;return p.lame?'#b8402f':r>.66?'#b9b48c':r>.33?'#d79a3c':'#cf4a33'};
const svg=(el,D,M,t)=>{el.innerHTML=Object.entries(D).filter(([k])=>M.parts[k]).map(([k,[x,y,w,h]])=>{const p=M.parts[k];return`<rect data-k="${k}" x="${x}" y="${y}" width="${w}" height="${h}" fill="${col(p)}" stroke="${t==k?'#ff3b2a':p.alive?'#16130f':'#57503f'}" stroke-width="${t==k?3:1.5}" ${p.alive?'':'stroke-dasharray="3 2"'}/>`}).join('')};
let dirty=true;const dia=()=>{dirty=true};
function hud(){if(!dirty)return;dirty=false;svg($('#dp'),P.ms&&P.ms.type=='how'?Object.assign({},DP,DPH):P.ms&&P.ms.type=='msl'?Object.assign({},DP,DPB):DP,P,null);$('#em').hidden=!foe;$('#am').textContent=P.slots.map(S=>(S.side=='R'?'右':'左')+wn(S)+' '+(S.w=='can'?AT[P.at].s+' '+S.am[P.at]+'/'+S.ammo:S.ammo)).join('　')+(P.ms?'　'+MSN[P.ms.type]+' '+P.ms.ammo:'');{const e=$('#aa'),cs=canS();e.hidden=!cs.length;if(cs.length){const tx=AT[P.at].s+'彈';if(e._t!=tx){e.innerHTML=tx;e._t=tx}}}$('#hp').style.width=clamp(P.parts.hull.hp/P.parts.hull.max*100,0,100)+'%';if(foe){svg($('#de'),foe.cas?DEH:foe.how?DEHW:foe.kind=='q'?DEQ:foe.kind=='k'?DEK:foe.muzP&&foe.kind!='u'?(foe.kind=='t'?Object.assign(DETM,DET,{podL:[28,50,8,14],podR:[64,50,8,14]}):DEM):({u:DEU,t:DET,a:DEA,g:DEG,s:DES,z:DEZ,c:DEC,v:DEHO,w:DEW,d:DED,b:DEB,n:DEN,r:DER,y:DEY,o:DEO,j:DEJ,i:DEI})[foe.kind]||DE,foe,tgt);$('#eh').style.width=clamp(foe.parts.hull.hp/foe.parts.hull.max*100,0,100)+'%';$('#en').textContent=foe.name;const p=foe.parts[tgt];$('#tn').textContent=foe.alive?`${p.label} ${Math.max(0,Math.ceil(p.hp/p.max*100))}%`:'殘骸'}}
$('#de').onpointerdown=e=>{const k=e.target.dataset.k;if(k&&foe.alive&&foe.parts[k].alive){tgt=k;dia()}};
function banner(t){if(QUIET.test(t)&&!WARN.test(t))return;if(WARN.test(t)&&P&&P.remote)return;if(mode=='field'&&!show){$('#pcm').textContent=t;$('#pcm').hidden=false;msgT=3.2;return}const b=$('#ban');b.textContent=t;b.hidden=false;bT=2.6}
$('#next').onclick=()=>pick(true);$('#set').onclick=()=>setOpen()?setClose():openSet();
let show=null;
const look={bl:1,px:230,line:1,dith:1,raw:0};
function applyLook(){const u=pipe.q.material.uniforms;u.uLine.value=look.raw?0:look.line;u.uQ.value=look.raw?0:1;G.uDith.value=look.raw?0:look.dith;G.uBand.value=look.raw?0:1;resize()}
$('#again').onclick=()=>{$('#over').hidden=true;goHQ({h:'座機損毀　任務失敗',n:msn.n,k:kills,tk:tpEarn-msn.tp0,tm:0})};
function resize(){const d=Math.min(devicePixelRatio||1,4);const W=VW(),H=VH();document.documentElement.style.fontSize=12*Math.max(1,Math.round((Math.min(W,H)<520?11.5:Math.max(15.5,Math.min(W,H)/40))*d/12))/d+'px';app.style.cssText=`width:${W}px;height:${H}px;`+(rot()?`transform:translate(${innerWidth}px,0) rotate(90deg)`:'');app.classList.toggle('ls',W>H);app.classList.toggle('low',H<520);app.classList.toggle('nar',W<720);const s=Math.min(W,H)*d;const k=Math.max(1,Math.round(s/(look.raw?720:look.px*(W>H?1.25:1))));const w=Math.ceil(W*d/k),h=Math.ceil(H*d/k);pipe.size(w,h);cv.style.width=w*k/d+'px';cv.style.height=h*k/d+'px';cam.aspect=w/h;cam.near=2;cam.far=170;cam.fov=show?8:w<h?50:34;if(!show)cam.clearViewOffset();cam.updateProjectionMatrix()}
addEventListener('resize',resize);
// 介面按鈕聲（主人 2026-12-19「點擊介面的聲音全域都使用零號病例那個喀喀聲」）：任何按鈕點下去都「喀」一聲；戰鬥用的開火、副武器鍵不放
const uiClick=()=>{audio();sp=null;playS('click',.6)};addEventListener('click',e=>{const b=e.target.closest&&e.target.closest('button,[role=button],summary');if(!b||b.disabled||b.closest('#bc,#bg,#bm'))return;uiClick()});// 冒泡階段：拖曳捲動被吃掉的 click 不會響；按下就觸發的按鈕在下面按下時就響
// 觸控按下就觸發；同一次觸碰放開時瀏覽器補發的 click 要吃掉。主人 2026-12-19 回報「戰術地圖常常點了之後就被瞬間關掉」：
// 按下小地圖就打開了全螢幕的戰術圖，放開時那個 click 落在戰術圖上，於是又被關掉。改成依觸碰編號（pointerId）吃掉同一次觸碰的 click，不管它落在哪個元素上
{const sel='#brief,.fb,#bb,#mm,#mod,#set';let fast=null;document.addEventListener('pointerdown',e=>{if(e.pointerType=='mouse')return;const b=e.target.closest&&e.target.closest(sel);if(!b||!b.onclick||b.disabled)return;e.preventDefault();fast={id:e.pointerId,t:performance.now()};uiClick();b.onclick(e)},true);
 document.addEventListener('click',e=>{if(!fast)return;const same=e.pointerId!=null&&e.pointerId>=0?e.pointerId===fast.id:performance.now()-fast.t<900;if(same){e.stopPropagation();e.preventDefault()}fast=null},true)}
{const pr=document.createElement('div');pr.style.cssText='position:fixed;inset:0;pointer-events:none;visibility:hidden';document.body.append(pr);try{new IntersectionObserver(es=>{const e=es[es.length-1],r=e.intersectionRect;if(r.height<200)return;const c=Math.round(innerHeight-r.bottom),n=c>6&&c<innerHeight*.45?c:0;if(Math.abs(n-auto)>3){auto=n;resize()}},{threshold:Array.from({length:41},(_,i)=>i/40)}).observe(pr)}catch(e){}}
// panels are dragged by script: native scrolling is unreliable inside a page turned by 90 degrees
for(const ev of['contextmenu','selectstart','dragstart'])addEventListener(ev,e=>e.preventDefault(),{passive:false});
for(const q of['#wf1','#wf2','#load','#setb','#info','#pl','#parts','#mp','#ml','#ms','#sk','#hqd','#hqm','#hqr','#hqn','#deb']){const el=$(q);let id=null,l,s,v=[0,0],mv=0,t0=0,raf=0;const glide=()=>{v[0]*=.94;v[1]*=.94;el.scrollLeft-=v[0]*16;el.scrollTop-=v[1]*16;if(Math.abs(v[0])+Math.abs(v[1])>.03)raf=requestAnimationFrame(glide)};
 el.addEventListener('pointerdown',e=>{if(e.pointerType=='mouse'&&e.button)return;cancelAnimationFrame(raf);id=e.pointerId;l=loc(e);s=[el.scrollLeft,el.scrollTop,...l];v=[0,0];mv=0;t0=e.timeStamp});
 addEventListener('pointermove',e=>{if(e.pointerId!==id)return;const p=loc(e),dt=Math.max(1,e.timeStamp-t0);t0=e.timeStamp;v=[v[0]*.6+(p[0]-l[0])/dt*.4,v[1]*.6+(p[1]-l[1])/dt*.4];l=p;mv=Math.max(mv,Math.hypot(p[0]-s[2],p[1]-s[3]));if(mv>8){el.scrollLeft=s[0]-(p[0]-s[2]);el.scrollTop=s[1]-(p[1]-s[3])}},{passive:true});
 const end=e=>{if(e.pointerId!==id)return;id=null;if(mv>8&&e.timeStamp-t0<80)raf=requestAnimationFrame(glide);setTimeout(()=>{if(id===null)mv=0},60)};addEventListener('pointerup',end);addEventListener('pointercancel',end);
 el.addEventListener('click',e=>{if(mv>8){e.stopPropagation();e.preventDefault()}mv=0},true);
 setInterval(()=>el.classList.toggle('more',el.scrollHeight-el.clientHeight-el.scrollTop>10),300)}
/* ---- 整備：改裝 ---- */
// u: 累計擊毀幾台解鎖
const MODS=[
 {k:'armR',n:'右臂武器',arm:1,o:[{id:'can',n:'75 短砲管',u:0,d:'75 公釐主砲，重 4.5 噸。單發、高穿深，打裝甲的主力。每門 60 發。'},{id:'c88',n:'88 長砲管',u:0,d:'88 公釐長砲管，重 7.2 噸，標準臂扛不動，要裝重型臂。彈速快、穿深 +35%、傷害 +25%、散布較小；砲彈大，裝填慢 35%，每門只帶 20 發（每發 0.03 噸）。'},{id:'gat',n:'旋轉機砲',u:0,d:'重 2.4 噸。按住連射，壓制腿、觀測鏡和輕裝甲。'},{id:'rkt',n:'火箭莢艙',u:0,d:'重 3 噸。一按齊射 6 發，範圍傷害，適合打斷腿和履帶。共 24 發，裝填 6 秒。'}]},
 {k:'amR',n:'右臂',arm:1,o:[{id:'std',n:'標準臂',u:0,d:'重 2.4 噸，承重 5 噸。'},{id:'heavy',n:'重型臂',u:0,d:'重 3.6 噸，承重 7.5 噸，多一組雙液壓俯仰缸。手臂耐久 +30%；比較重，上半身轉動慢 15%。'},{id:'lite',n:'輕型臂',u:0,d:'重 1.6 噸，承重 4 噸，打孔減重的細托架。上半身轉動快 10%；手臂耐久 -20%。'}]},
 {k:'armL',n:'左臂武器',arm:1,o:[{id:'can',n:'75 短砲管',u:0,d:'75 公釐主砲，重 4.5 噸。單發、高穿深，打裝甲的主力。每門 60 發。'},{id:'c88',n:'88 長砲管',u:0,d:'88 公釐長砲管，重 7.2 噸，標準臂扛不動，要裝重型臂。彈速快、穿深 +35%、傷害 +25%、散布較小；砲彈大，裝填慢 35%，每門只帶 20 發（每發 0.03 噸）。'},{id:'gat',n:'旋轉機砲',u:0,d:'重 2.4 噸。按住連射，壓制腿、觀測鏡和輕裝甲。'},{id:'rkt',n:'火箭莢艙',u:0,d:'重 3 噸。一按齊射 6 發，範圍傷害，適合打斷腿和履帶。共 24 發，裝填 6 秒。'}]},
 {k:'amL',n:'左臂',arm:1,o:[{id:'std',n:'標準臂',u:0,d:'重 2.4 噸，承重 5 噸。'},{id:'heavy',n:'重型臂',u:0,d:'重 3.6 噸，承重 7.5 噸，多一組雙液壓俯仰缸。手臂耐久 +30%；比較重，上半身轉動慢 15%。'},{id:'lite',n:'輕型臂',u:0,d:'重 1.6 噸，承重 4 噸，打孔減重的細托架。上半身轉動快 10%；手臂耐久 -20%。'}]},
 {k:'back',n:'背部掛載',arm:1,o:[{id:'msl',n:'飛彈架',u:0,d:'背上兩具小型飛彈莢艙，一按齊射 4 發，會追蹤鎖定的部位（自由瞄準時追準星對到的部位）。共 12 發，裝填 9 秒；被打掉可能殉爆。'},{id:'how',n:'曲射砲',u:0,d:'背上一門後膛迫擊砲，朝鎖定目標（或自由瞄準的準星）曲射，落點範圍 11 公尺、能越過掩體。共 10 發，裝填 7 秒。'},{id:'rep',n:'維修背包',u:0,d:'背上一個工具箱，裝 3 組維修套件。停下來按「維修」鍵，原地不動 4 秒，所有還沒被摧毀的部位各回復 30% 耐久；移動就中斷。背包被打掉，裡面的套件也沒了。'},{id:'amm',n:'彈藥背包',u:0,d:'背上一個彈藥箱，裝 2 次補給。停下來按「補彈」鍵，原地不動 3 秒，雙臂武器補回出擊時的彈量；移動就中斷。'},{id:'none',n:'不掛',u:0,d:'背部不掛東西，不會被打爆。'}]},
 {k:'ammo',n:'主砲配彈',o:[{id:'ap',n:'穿甲彈',u:0,d:'標準彈。穿深 140，傷害 88，裝填 1.5 秒。'},{id:'he',n:'高爆彈',u:1,t:'fB',d:'穿深 80，傷害 68。命中點附近的零件一起受損，打腿、護盾和火箭莢艙好用；正面厚甲打不穿。'},{id:'apds',n:'脫殼穿甲彈',u:3,t:'fA',d:'穿深 185，傷害 78，彈速快、散布小，正面也打得穿。裝填 1.9 秒。'}]},
 {k:'gat',n:'機砲',o:[{id:'std',n:'標準',u:0,d:'每秒約 14 發，穿深 42。'},{id:'fast',n:'高射速',u:2,t:'sA',d:'每秒約 22 發，每發傷害較低，散布變大。適合壓制腿和觀測鏡。'},{id:'heavy',n:'重機砲',u:4,t:'sB',d:'每秒約 8 發，穿深 62，每發傷害高，打得穿側面裙板。'}]},
 {k:'arm',n:'車體裝甲',o:[{id:'std',n:'標準裝甲',u:0,d:'重 13.2 噸（不含手臂）。'},{id:'add',n:'重裝甲',u:1,t:'aA',d:'重 17.2 噸（不含手臂）。車體與裝甲板耐久 +35%、厚度 +12。'},{id:'lite',n:'輕裝甲',u:2,t:'aB',d:'重 10.2 噸（不含手臂）。裝甲板耐久 -30%、車體 -10%。'}]},
 {k:'leg',n:'腿部',o:[{id:'std',n:'標準腿',u:0,d:'重 8 噸，承載 46 噸。'},{id:'hyd',n:'重型液壓腿',u:2,t:'mA',d:'重 10 噸，承載 54 噸。腿耐久 +50%，腿受損時速度只掉 15%；步伐較慢（-8%）。'},{id:'servo',n:'輕型高速腿',u:3,t:'mB',d:'重 6.5 噸，承載 40 噸。步伐更快（+12%）；腿耐久 -20%。'}]},
 {k:'ad',n:'加掛裝甲',arm:1,o:[{id:'none',n:'不加掛',u:0,d:'不加重量。'},{id:'front',n:'正面',u:0,d:'重 1.8 噸。前裝甲外面再用支撐柱隔開掛一層鋼板：前裝甲耐久 +70%、厚度 +25。正面對敵時最有用。'},{id:'side',n:'兩側',u:0,d:'重 2.6 噸。左右側裝甲各掛一層間隙鋼板：側裝甲耐久 +70%、厚度 +20。防側翼包抄和砲擊破片。'},{id:'both',n:'正面加兩側',u:0,d:'重 4.4 噸。正面和兩側都加掛，最耐打也最重。'}]},
 {k:'eng',n:'引擎',arm:1,o:[{id:'std',n:'標準柴油',u:0,d:'重 3 噸，600 匹馬力，裝在車體後段。'},{id:'turbo',n:'增壓柴油',u:0,d:'重 4.2 噸，780 匹馬力，液壓多撐 5 噸承載。加裝的增壓器和中冷器佔掉背部空間，不能掛背部裝備；聲音較大，敵人較遠就會發現你（約 1.1 倍）。'},{id:'heavy',n:'重型柴油',u:0,d:'重 6 噸，960 匹馬力，液壓多撐 9 噸承載。整組引擎往上加高到背部，不能掛背部裝備；聲音很大，敵人較遠就會發現你（約 1.25 倍）。'}]},
 ...SUBK.map(k=>({k,n:SUB[k].n,sub:1,o:SUB[k].o.map(o=>({...o,buy:o.id==SUB[k].none||SUB[k].cost[o.id]===0?null:k+':'+o.id,icon:'sub-'+k+'-'+o.id}))})),
 {k:'kit',n:'野戰套件',kit:1,o:[{id:'none',n:KITS.none.n,ab:KITS.none.ab,d:KITS.none.d,icon:KITS.none.icon},...KIT_IDS.map(id=>({id,n:KITS[id].n,ab:KITS[id].ab,d:KITS[id].d[0],buy:'kit:'+id,icon:KITS[id].icon}))]}];
let total=0,mod={armR:'can',armL:'gat',amR:'std',amL:'std',ad:'none',back:'msl',ammo:'ap',gat:'std',arm:'std',leg:'std',eng:'std',muz:'none',breech:'none',skirt:'none',hyd:'none',sup:'none',fc:'none',kit:'none'},LD;try{total=+localStorage.getItem('abendrot-total')||0;Object.assign(mod,JSON.parse(localStorage.getItem('abendrot-mod')||'{}'))}catch(e){}
const RANKS=[['二等兵',0],['一等兵',60],['上等兵',150],['下士',300],['中士',500],['上士',800],['三等士官長',1150],['少尉',1600],['中尉',2200],['上尉',3000]];
let xp=0,xp0=0,clear=new Set();try{const x=localStorage.getItem('abendrot-xp');xp=x==null?total*10:+x||0;clear=new Set(JSON.parse(localStorage.getItem('abendrot-clear')||'[]'))}catch(e){}
const rankI=x=>{let i=0;while(i<RANKS.length-1&&x>=RANKS[i+1][1])i++;return i};
const tpCap=()=>RANK_CAP[rankI(xp)]||6;

// main-gun rounds: each cannon carries a mix chosen at the base; the loaded type is switched in battle (the breech is cleared and reloaded)
const AT={ap:{n:'穿甲彈',s:'穿甲',pen:140,dmg:88,cd:1.5,v:62,sp:.008},he:{n:'高爆彈',s:'高爆',pen:80,dmg:68,he:50,cd:1.5,v:55,sp:.01},apds:{n:'脫殼穿甲彈',s:'脫殼',pen:185,dmg:78,cd:1.9,v:90,sp:.004}},ATK=['ap','he','apds'];
let load={ap:60,he:0,apds:0};try{Object.assign(load,JSON.parse(localStorage.getItem('abendrot-load')||'{}'))}catch(e){}
function fixLoad(){const g=MODS.find(g=>g.k=='ammo');
 // 舊存檔依 30／36 發上限：若總數不超過舊上限，依比例換成目前上限，避免只帶一半彈
 let lv=2;try{lv=+localStorage.getItem('abendrot-load-v')||0}catch(e){}
 if(lv<2){const n0=ATK.reduce((a,k)=>a+Math.max(0,Math.round(+load[k]||0)),0),old=has('f4')?36:30;if(n0>0&&n0<=old){const to=Math.max(1,Math.round(n0*AM.can/old));let t=0;const m={};for(const k of ATK){m[k]=Math.floor(Math.max(0,Math.round(+load[k]||0))*to/n0);t+=m[k]}const top=ATK.filter(k=>(+load[k]||0)>0).sort((a,b)=>(+load[b]||0)-(+load[a]||0))[0]||'ap';m[top]+=Math.max(0,to-t);for(const k of ATK)load[k]=m[k]}try{localStorage.setItem('abendrot-load-v','2')}catch(e){}}
 let n=0;for(const k of ATK){const o=g.o.find(o=>o.id==k);if(locked(o)&&load[k]){load.ap+=load[k];load[k]=0}load[k]=clamp(Math.round(load[k]||0),0,AM.can-n);n+=load[k]}
 if(!n){load.ap=AM.can;load.he=0;load.apds=0}
 try{localStorage.setItem('abendrot-load',JSON.stringify(load))}catch(e){}}
const canS=()=>P?P.slots.filter(S=>S.w=='can'):[],atLeft=k=>canS().reduce((a,S)=>a+(P.parts[S.key].alive?S.am[k]:0),0);
function setAT(k,quiet){if(!P||P.at==k)return;P.at=k;for(const S of canS())S.cd=Math.max(S.cd,AT[k].cd);if(!quiet){label(P.pos.clone().add(v(0,4,0)),'換裝 '+AT[k].n,'y');tone(520,660,.08,.05,'square')}dia()}
function cycleAT(){if(!P)return;const i=ATK.indexOf(P.at);for(let j=1;j<=3;j++){const k=ATK[(i+j)%3];if(atLeft(k)>0){setAT(k);return}}}

// ---- 天賦：四條作戰路線。點數上限看軍階，不花補給券；基地可免費重置 ----
let TS=new Set(),tpEarn=0,tpSpentBuy=0,bag={own:{},kit:{},mk:{},sort:{},stock:{}};
try{const t=localStorage.getItem('abendrot-tp');tpEarn=t==null?(+localStorage.getItem('abendrot-total')||0):+t;tpSpentBuy=+localStorage.getItem('abendrot-buy')||0;
 const raw=localStorage.getItem('abendrot-tree'),tv=+localStorage.getItem('abendrot-tree-v')||0;
 TS=new Set(tv>=TREE_V?JSON.parse(raw||'[]').filter(k=>NODE[k]):migrateTree(raw,tpCap()));
 const b=JSON.parse(localStorage.getItem('abendrot-bag')||'{}');if(b&&typeof b=='object'){bag.stock=b.stock||{};bag.grades=b.grades||{};bag.own=b.own||{};bag.kit=b.kit||{};bag.mk=b.mk||{};bag.sort=b.sort||{}}
}catch(e){}
try{localStorage.setItem('abendrot-tree',JSON.stringify([...TS]));localStorage.setItem('abendrot-tree-v',String(TREE_V))}catch(e){}
const has=k=>TS.has(k),tpSpent=()=>spentOf([...TS]),tpLeft=()=>tpCap()-tpSpent(),tpAvail=()=>Math.max(0,tpEarn-tpSpentBuy-(bag.stock.spent||0));
const owned=k=>!k||!!bag.own[k]||(k.startsWith('kit:')&&!!bag.kit[k.slice(4)]);
const locked=o=>!!o.t&&!has(o.t)||!!o.buy&&!owned(o.buy);
const bagSave=()=>{try{localStorage.setItem('abendrot-bag',JSON.stringify(bag));localStorage.setItem('abendrot-buy',tpSpentBuy);localStorage.setItem('abendrot-tp',tpEarn)}catch(e){}};
const skSave=()=>{try{localStorage.setItem('abendrot-tree',JSON.stringify([...TS]));localStorage.setItem('abendrot-tree-v',String(TREE_V));localStorage.setItem('abendrot-tp',tpEarn)}catch(e){}};
const skCan=q=>!has(q.id)&&reqOk(q,TS)&&!(q.ex&&has(q.ex))&&tpLeft()>=q.c;
function skBuy(q){if(!skCan(q)||!atBase())return;TS.add(q.id);skSave();applyMod();if(P){if(q.id=='s3'&&P.ms&&(P.ms.type=='how'||P.ms.type=='msl')){P.ms.max=P.ms.type=='how'?14:18}if(q.id=='aX')P.era=3;fixLoad()}tone(660,990,.12,.06,'square');dia();skUI()}
function skDrop(id){if(!has(id)||!atBase())return;TS=new Set(prune([...TS].filter(k=>k!=id)));skSave();applyMod();fixLoad();skUI()}
function skReset(){if(!atBase())return;TS=new Set();skSave();applyMod();fixLoad();skUI()}
function kf(){const id=mod.kit||'none';return fitParts(kitOf(id,bag.mk[id]||1,id=='none'||bag.kitOn!==0),mod,bag.grades)}
function buyItem(key,cost,rank){if(!atBase()||owned(key)||rankI(xp)<rank||tpAvail()<cost)return false;tpSpentBuy+=cost;if(key.startsWith('kit:')){const id=key.slice(4);bag.kit[id]=1;bag.mk[id]=1;bag.sort[id]=bag.sort[id]||0}else bag.own[key]=1;bagSave();tone(660,990,.12,.06,'square');return true}
function upKit(id){const mk=bag.mk[id]||1;if(mk>=3||!bag.kit[id]||!atBase())return false;const n=mk+1;if(rankI(xp)<MK_RANK[n])return false;const cost=(bag.sort[id]||0)>=MK_SORT[n]?Math.round(MK_COST[n]*.5):MK_COST[n];if(tpAvail()<cost)return false;tpSpentBuy+=cost;bag.mk[id]=n;bagSave();return true}
let skB='f',skSel=null,mTab='mod';
function skUI(){const L=$('#sk');if(!L)return;L.replaceChildren();const base=atBase(),br=SK.find(b=>b.k==skB);
 const hd=document.createElement('p');hd.className='skh';hd.innerHTML=`投入 <b>${tpSpent()}</b>／<b>${tpCap()}</b>　剩 <b>${tpLeft()}</b><span>${RANKS[rankI(xp)][0]}${base?'　可重置':'　回基地調整'}</span>`;L.append(hd);
 const row=document.createElement('div');row.className='skb';for(const b of SK){const n=b.nodes.filter(q=>has(q.id)).length,x=document.createElement('button');x.innerHTML=`${ico('br-'+b.k)}${b.n.replace('與','<br>與')}<i>${n}/${b.nodes.length}</i>`;x.setAttribute('aria-pressed',b.k==skB);x.onclick=()=>{skB=b.k;skSel=null;skUI()};row.append(x)}L.append(row);
 const tr=document.createElement('div');tr.className='skt skl';
 for(const q of br.nodes){const b=document.createElement('button');b.className='skn'+(q.core?' core':'')+(q.ex?' ex':'')+(has(q.id)?' own':skCan(q)?' can':reqOk(q,TS)?' next':'');b.dataset.id=q.id;b.innerHTML=`${ico(q.icon)}<span>${q.ab}</span><em>${q.n}</em><i>${q.c} 點${q.ex?'　二選一':''}</i>`;b.setAttribute('aria-pressed',(skSel||br.nodes.find(x=>!has(x.id))?.id||br.nodes[0].id)==q.id);b.onclick=()=>{skSel=q.id;skUI()};tr.append(b)}L.append(tr);
 const q=NODE[skSel]||br.nodes.find(q=>!has(q.id))||br.nodes[0];const dt=document.createElement('div');dt.className='skd';
 const need=q.any?q.r.map(k=>NODE[k].n).join(' 或 '):q.r.filter(k=>!has(k)).map(k=>NODE[k].n).join('、');
 const st=has(q.id)?'已投入':!reqOk(q,TS)?'需要先投入：'+need:q.ex&&has(q.ex)?'與「'+NODE[q.ex].n+'」二選一，請先退還另一個':tpLeft()<q.c?`剩餘點數不足（需要 ${q.c}）`:!base?'回基地才能調整':'';
 dt.innerHTML=`<h3>${ico(q.icon)}${q.n}${q.core?'<small>核心天賦</small>':''}</h3><p>${q.d}</p><p class="md">花費 ${q.c} 點${st?'　'+st:''}</p>`;
 if(has(q.id)){const bb=document.createElement('button');bb.textContent='退還';bb.disabled=!base;bb.onclick=()=>skDrop(q.id);dt.append(bb)}
 else{const bb=document.createElement('button');bb.textContent=`投入（${q.c} 點）`;bb.disabled=!(skCan(q)&&base);bb.onclick=()=>skBuy(q);dt.append(bb)}
 const rs=document.createElement('button');rs.className='skrst';rs.textContent='全部重置';rs.disabled=!base||!TS.size;rs.onclick=()=>skReset();dt.append(rs);L.append(dt)}
function mTabSet(t){mTab=t;$('#parts').hidden=t!='mod';for(const b of document.querySelectorAll('#mtab button'))b.setAttribute('aria-pressed',b.dataset.t==t);$('#ml').hidden=t!='mod';$('#ms').hidden=t!='mod';$('#sk').hidden=t!='sk';if(t=='sk')skUI();else modUI()}
// 主砲目前的實際數值（彈種＋技能）
// 88 長砲管：穿深 ×1.35、傷害 ×1.25、彈速 ×1.3、散布 ×0.8、裝填 ×1.35；手臂扛得吃力時散布 ×1.6、裝填 ×1.15
function canStat(S){const A=AT[P.at],mv=P.vel.length()>1,L=S&&S.l,hv=S&&LD.armHeavy&&LD.armHeavy[S.side],K=kf();let sp=A.sp*(has('f3')?.8:1)*(mv&&has('m2')?.6:1)*(L?.8:1)*(hv?1.6:1);if(mod.muz=='flash')sp*=1.05;if(mod.fc=='stereo'&&!mv)sp*=.9;if(K.sp)sp*=K.sp;if(mv&&K.mvSp)sp*=K.mvSp;if(K.slope&&P){const sl=Math.abs(height(P.pos.x+2,P.pos.z)-height(P.pos.x-2,P.pos.z))+Math.abs(height(P.pos.x,P.pos.z+2)-height(P.pos.x,P.pos.z-2));if(sl>.35)sp*=1+(sl-0.35)*K.slope}if(has('m5')&&foe&&S)sp*=MP.field?.9:.95;if(P&&P.rcl)sp*=1+P.rcl*(mod.muz=='brake'?.03:.04)*(K.rcl||1);if(P&&P.smkT>G.uTime.value)sp*=1.15;let cd=A.cd*(has('f1')?.92:1)*(L?1.35:1)*(hv?1.15:1);if(mod.breech=='ram')cd*=.9;if(mod.breech=='rack')cd*=1.05;if(K.cd)cd*=K.cd;let pen=(A.pen+(has('f2')?10:0))*(L?1.35:1);if(K.pen)pen+=K.pen;let dmg=A.dmg*(has('f2')?1.08:1)*(L?1.25:1);if(K.dmg)dmg*=K.dmg;if(A.he&&K.heD)dmg*=K.heD;return {...A,cd,dmg,pen,v:A.v*(L?1.3:1),sp,he:A.he?(A.he*(K.heD||1)):A.he}}
const AM={can:60,c88:20,gat:1500,rkt:24},WN={can:'主砲',gat:'機砲',rkt:'火箭'},wn=(S,T=WN)=>S.l?'88砲':T[S.w];
function calcLD(){const A=AT.ap;
 const G={std:{pen:42,dmg:5.5,cd:.07,sp:.02},fast:{pen:38,dmg:4.3,cd:.045,sp:.028},heavy:{pen:62,dmg:10,cd:.125,sp:.016}}[mod.gat];
 const ar={std:[1.4,1.2,0,1],add:[1.8,1.6,12,1],lite:[1.25,.85,0,1]}[mod.arm],lg={std:[1.25,1,.27,.3],hyd:[1.8,.92,.27,.15],servo:[1,1.12,.22,.3]}[mod.leg];
 const W=wt(),aH={R:AHP[mod.amR],L:AHP[mod.amL]},K=kf();let turn=Math.min(ATURN[mod.amR],ATURN[mod.amL]);if(mod.hyd=='hi')turn*=1.12;if(mod.hyd==='quiet')turn*=.92;if(K.turn)turn*=K.turn;let hull=ar[0]*(has('a1')?1.1:1)*(K.hp||1),legHp=lg[0]*(K.id=='su'?K.hp:1)*(K.leg||1),sp=ar[3]*lg[1]*W.spW*(K.spd||1);if(mod.hyd=='seal')sp*=.97;let lame=lg[3];if(mod.hyd=='seal')lame*=.5;if(K.lame)lame*=K.lame;if(mod.skirt==='boots')legHp*=1.2;let loud=W.loud;if(mod.hyd==='quiet')loud*=.88;if(mod.hyd=='hi')loud*=1.08;if(mod.fc=='ir')loud*=1.1;if(mod.muz=='brake')loud*=1.1;if(K.loud)loud*=K.loud;let gat=G;if(K.gatCd)gat={...G,cd:G.cd*K.gatCd};return {armHp:aH,armHeavy:{R:W.A.R.heavy,L:W.A.L.heavy},turn,gatSp:{R:W.A.R.heavy?1.6:1,L:W.A.L.heavy?1.6:1},can:A,gat,hull,plate:ar[1]*(K.id=='su'?K.hp:1)*(K.plate||1),arAdd:ar[2]+(has('a2')?8:0)+(K.ar||0),legHp,sp,step:lg[2],lame,loud}}
// 重量與承載（主人 2026-12-17）：總重不能超過腿部承載＋引擎液壓加成，超重不能出擊；速度看功重比，但上限受腿的步伐限制
// 手臂從車體重量拆出來（v0.59.0）：車體 -4.8 噸＝兩支標準臂，預設總重不變
const WT={arm:{std:13.2,add:17.2,lite:10.2},am:{std:2.4,heavy:3.6,lite:1.6},ad:{none:0,front:1.8,side:2.6,both:4.4},leg:{std:8,hyd:10,servo:6.5},eng:{std:3,turbo:4.2,heavy:6},w:{can:4.5,c88:7.2,gat:2.4,rkt:3},back:{msl:2.6,how:3.4,rep:1.4,amm:1.9,none:0}},CAP={std:46,hyd:54,servo:40},ACAP={std:5,heavy:7.5,lite:4},ATURN={std:1,heavy:.85,lite:1.1},AHP={std:1,heavy:1.3,lite:.8},ENG={std:{hp:600,cap:0,loud:1},turbo:{hp:780,cap:5,loud:1.1},heavy:{hp:960,cap:9,loud:1.25}},PW0=15.2;
// 手臂承重（主人 2026-12-17）：武器超過手臂承重 25% 以內還能出擊，但後座大（散布 ×1.6、裝填 ×1.15）；超過 25% 扛不動，不能出擊
function wt(){const am=w=>w=='can'?AM.can*.02:w=='c88'?AM.c88*.03:w=='gat'?AM.gat*.0003:24*.035,K=kf(),xw=SUBK.reduce((a,k)=>a+(SUB[k].w[mod[k]]||0),0)+(K.w||0),L=[['車體',WT.arm[mod.arm]],['右臂',WT.am[mod.amR]],['左臂',WT.am[mod.amL]],['加掛裝甲',WT.ad[mod.ad]],['腿部',WT.leg[mod.leg]],['引擎',WT.eng[mod.eng]],['右臂武器',WT.w[mod.armR]],['左臂武器',WT.w[mod.armL]],['背部',WT.back[mod.back]],['彈藥',am(mod.armR)+am(mod.armL)],['細部改裝',xw]];
 const arm=s=>{const w=WT.w[mod['arm'+s]],c=ACAP[mod['am'+s]];return {w,c,r:w/c,heavy:w>c+1e-6&&w<=c*1.25+1e-6,no:w>c*1.25+1e-6}},A={R:arm('R'),L:arm('L')},noArm=A.R.no||A.L.no;
 const tot=L.reduce((a,x)=>a+x[1],0),E=ENG[mod.eng],cap=CAP[mod.leg]+E.cap+(K.cap||0),ow=tot>cap+1e-6;return {L,tot,cap,A,noArm,ow,over:ow||noArm,pw:E.hp/Math.max(tot,1),spW:Math.min(1.08,Math.pow(E.hp/Math.max(tot,1)/PW0,.7)),loud:E.loud}}
// 這門砲的裝彈量：75 短砲管照配彈；88 長砲管依同樣比例換算成 20 發
const capOf=S=>S.l?AM.c88:AM.can;
function mixOf(S){if(!S.l)return {...load};const n=ATK.reduce((a,k)=>a+load[k],0)||1,c=Math.round(AM.c88*Math.min(1,n/AM.can)),m={};let t=0;for(const k of ATK){m[k]=Math.floor(load[k]*c/n);t+=m[k]}const top=ATK.filter(k=>load[k]>0).sort((a,b)=>load[b]-load[a])[0]||'ap';m[top]+=Math.max(0,c-t);return m}
function fillCan(S){S.am=mixOf(S);S.ammo=ATK.reduce((a,k)=>a+S.am[k],0)}
function applyMod(){for(const g of MODS){if(mod[g.k]==null)mod[g.k]=g.o[0].id;const o=g.o.find(o=>o.id==mod[g.k]);if(!o||locked(o))mod[g.k]=g.o[0].id}if(mod.eng!='std')mod.back='none';const K=kf();AM.can=Math.max(8,Math.round(((has('f4')?66:60)+(mod.breech==='reserve'?8:mod.breech=='ram'?-4:0))*(K.ammo||1)));AM.c88=Math.max(6,Math.round(((has('f4')?24:20)+(mod.breech==='reserve'?4:mod.breech=='ram'?-2:0))*(K.ammo||1)));AM.gat=Math.round((has('s1')?2000:1500)*(K.gat||1)*(K.ammo||1)+(mod.sup==='belt'?300:0));LD=calcLD();try{localStorage.setItem('abendrot-mod',JSON.stringify(mod))}catch(e){}modChanged();if(!P)return;
 for(const k in P.parts){const p=P.parts[k];if(!p.base)p.base={hp:p.max,ar:p.ar};const back=k=='podL'||k=='podR'||k=='how'||k=='pack'||k=='msl';const f=(p.kind=='leg'?LD.legHp:p.kind=='plate'?LD.plate:p.main?LD.hull:k=='cannon'?LD.armHp.R:k=='gat'?LD.armHp.L:1)*(back&&mod.skirt=='cover'?1.4:1),r=p.max?p.hp/p.max:1;p.max=p.base.hp*f;p.hp=r*p.max;p.ar=p.base.ar+(p.kind=='plate'||p.main?LD.arAdd:0);if(p.ad){p.max*=1.7;p.hp=r*p.max;p.ar+=k=='plF'?25:20}if(k=='plF'&&K.ar)p.ar+=0}
 const th=mod.arm=='add'?1.6:1;for(const k of['plL','plR'])P.parts[k].mesh.scale.x=th;P.parts.plF.mesh.scale.z=th;dia()}
const modOpen=()=>!$('#mp').hidden;
function loadUI(L,g){const base=atBase(),h=document.createElement('p'),n=ATK.reduce((a,k)=>a+load[k],0);h.textContent=`主砲配彈（75 短砲管每門 ${n}/${AM.can} 發${mod.armR=='c88'||mod.armL=='c88'?`；88 長砲管照同樣比例帶 ${AM.c88} 發`:''}）`;L.append(h);
 for(const o of g.o){const row=document.createElement('div');row.className='ld';const lock=locked(o),nm=document.createElement('span');nm.textContent=o.n;const c=document.createElement('b');c.textContent=lock?'未解鎖':load[o.id];
  const bt=(t,d)=>{const b=document.createElement('button');b.textContent=t;const sw=o.id!='ap';b.disabled=lock||!base||(d<0?load[o.id]<=0:n>=AM.can&&!(sw&&load.ap>0));b.onclick=()=>{const free=AM.can-n+(sw?load.ap:0),dd=d>0?Math.min(d,free):Math.max(d,-load[o.id]);load[o.id]+=dd;if(sw){if(d>0)load.ap-=Math.max(0,dd-(AM.can-n));else load.ap+=-dd}fixLoad();if(P&&base){for(const S of canS())fillCan(S);if(!(load[P.at]>0))P.at=ATK.find(k=>load[k]>0)||'ap';dia()}modUI()};return b};
  row.append(nm,bt('－5',-5),bt('－',-1),c,bt('＋',1),bt('＋5',5));L.append(row);const d=document.createElement('p');d.className='md';d.textContent=o.d+(lock?`（天賦「${NODE[o.t].n}」解鎖）`:'');L.append(d)}
 if(!base){const d=document.createElement('p');d.className='md';d.textContent='（配彈只能在基地調整；戰鬥中按「彈種」鍵或 R 鍵切換）';L.append(d)}}
const stock=bag.stock
const stores={repair:'搶修備件',ammo:'預備彈箱'}
const storeCost={repair:10,ammo:12}
let carried=null,serviceTime=0
function drawStores(panel){
 const info=document.createElement('p')
 info.textContent='每次出擊可帶一件。移動會中斷作業；撤離可帶回未使用的物資。'
 panel.append(info)
 function button(text,disabled,action){
  const b=document.createElement('button');b.textContent=text;b.disabled=disabled
  b.onclick=()=>{action();bagSave();modUI()};panel.append(b)
 }
 for(const [key,name] of Object.entries(stores)){
  const count=stock[key]||0,cost=storeCost[key]
  button('兌換'+name+'（'+cost+' 券）　庫存 '+count,!atBase()||tpAvail()<cost,()=>{
   if(!atBase()||tpAvail()<cost)return
   stock.spent=(stock.spent||0)+cost;stock[key]=(stock[key]||0)+1
  })
 }
 for(const [key,name] of [['repair','搶修備件'],['L','左手彈箱'],['R','右手彈箱'],['','不攜帶']]){
  const type=key==='repair'?'repair':'ammo'
  button((key===(stock.selected||'')?'已選　':'')+name,!atBase()||(key&&!stock[type]),()=>stock.selected=key)
 }
}
function issueStore(){
 const key=stock.selected,type=key==='repair'?'repair':'ammo'
 if(!key||!stock[type])return
 stock[type]--;carried=key;serviceTime=0;bagSave()
}
function finishStore(refund){
 if(carried&&refund){const type=carried==='repair'?'repair':'ammo';stock[type]=(stock[type]||0)+1;bagSave()}
 carried=null;serviceTime=0;$('#useStore').hidden=true
}
function storeTarget(){
 if(carried==='repair')return Object.values(P.parts).filter(p=>p.kind==='leg'&&p.alive&&(p.lame||p.hp<p.max)).sort((a,b)=>a.hp/a.max-b.hp/b.max)[0]
 const w=P.slots.find(s=>s.side===carried)
 if(!w||!P.parts[w.key].alive)return
 const max=w.w==='can'?Object.values(mixOf(w)).reduce((a,b)=>a+b,0):AM[w.w]
 if(w.ammo<max)return w
}
$('#useStore').onclick=()=>{
 if(!carried||serviceTime||!P.alive||!storeTarget()||P.vel.length()>1)return
 serviceTime=3
}
function stepStore(dt){
 if(!carried)return
 const b=$('#useStore'),moving=P.vel.length()>1||Math.hypot(inp.x,inp.y)>.1
 b.hidden=!P.alive
 if(moving)serviceTime=0
 b.disabled=moving||!storeTarget()
 b.textContent=serviceTime?'作業中 '+Math.ceil(serviceTime):carried==='repair'?'搶修腿部':(carried==='L'?'左手':'右手')+'補彈'
 if(!serviceTime)return
 serviceTime=Math.max(0,serviceTime-dt)
 if(serviceTime)return
 const target=storeTarget()
 if(!target)return
 if(carried==='repair'){target.hp=Math.min(target.max,target.hp+.45*target.max);target.lame=false;target.m.uniforms.uBurn.value=0}
 else if(target.w==='can'){fillCan(target);if(atLeft(P.at)<=0)cycleAT()}
 else target.ammo=AM[target.w]
 banner(carried==='repair'?'腿部搶修完成':'指定武器已補彈');finishStore(false);dia()
}

let chosenPart='armR';
function modUI(){hqSync=true;const L=$('#ml');L.replaceChildren();
const parts=$('#parts');if(parts.childElementCount!=MODS.length+1){parts.replaceChildren();for(const g of [...MODS,{k:"stores",n:"任務物資"}]){
 const btn=document.createElement('button');btn.textContent=g.n;btn.dataset.part=g.k;
 btn.onclick=()=>{chosenPart=g.k;modUI();L.scrollTop=0};parts.append(btn)}}
for(const btn of parts.children)btn.setAttribute('aria-pressed',btn.dataset.part===chosenPart);
L.classList.toggle('ammo',chosenPart==='ammo');if(chosenPart==='stores')drawStores(L);
for(const g of MODS){if(g.k!==chosenPart)continue;if(g.k=='ammo'){loadUI(L,g);continue}const h=document.createElement('p');h.innerHTML=`${ico(g.kit?'kit-slot':g.sub?'sub-'+g.k:'mod-'+g.k)}${g.n}`;const row=document.createElement('div');
  for(const o of g.o){const b=document.createElement('button');const needBuy=!!o.buy&&!owned(o.buy),rankNeed=g.sub&&o.id!=SUB[g.k].none?SUB[g.k].rank[o.id]||0:g.kit&&o.id!='none'?KIT_RANK:0,rankLock=rankNeed>rankI(xp);const lock=locked(o)||needBuy||rankLock||g.arm&&!atBase()||g.k=='back'&&mod.eng!='std'&&o.id!='none';b.innerHTML=`${ico(o.icon||('opt-'+g.k+'-'+o.id))}${g.kit?(o.ab||o.n):o.n}`;b.title=o.n;b.disabled=lock&&mod[g.k]!=o.id&&!needBuy;b.setAttribute('aria-pressed',mod[g.k]==o.id);b.onclick=()=>{if(needBuy){const cost=g.kit?kitCost(o.id):SUB[g.k].cost[o.id];if(rankLock)return;if(buyItem(o.buy,cost,rankNeed)){mod[g.k]=o.id;applyMod();if((g.arm||g.sub||g.kit)&&P)buildP(P.pos.x,P.pos.z,P.yaw,true)}modUI();return}if(lock)return;mod[g.k]=o.id;applyMod();if((g.arm||g.sub||g.kit)&&P)buildP(P.pos.x,P.pos.z,P.yaw,true);modUI()};row.append(b)}
  if(g.kit)row.classList.add('kitg');
  const d=document.createElement('p');d.className='md';const o=g.o.find(o=>o.id==mod[g.k]);d.textContent=g.kit&&o.id!='none'?KITS[o.id].d[(bag.mk[o.id]||1)-1]:o.d;if(g.arm&&!atBase())d.textContent+='（武器只能在基地換裝）';if(g.k=='back'&&mod.eng!='std')d.textContent='大型引擎佔用背部空間，不能掛背部裝備。';if(g.k=='amR'||g.k=='amL'){const A=wt().A[g.k[2]];d.textContent+=`　這支手臂扛 ${A.w} 噸／承重 ${A.c} 噸`+(A.no?'（扛不動，不能出擊）':A.heavy?'（吃力：後座大，散布 ×1.6、裝填變慢）':'');if(A.no||A.heavy)d.classList.add('ov')}
  const national=nationalParts.find(part=>part.id===o.id)
  if(national){
   const upgraded=bag.grades?.[o.id]===2
   const factor=Object.values(national.effects)[0]
   const percent=Math.round(Math.abs(factor-1)*12500)/100
   d.textContent+='　'+(upgraded?'二型':'一型')+'。二型的首項效果為 '+percent+'%，重量與代價沿用一型。'
   if(!upgraded){
    const upgrade=document.createElement('button')
    upgrade.textContent='改造為二型（10 補給券）'
    upgrade.disabled=!atBase()||tpAvail()<10
    upgrade.onclick=()=>{
     if(!atBase()||bag.grades?.[o.id]===2||tpAvail()<10)return
     tpSpentBuy+=10;(bag.grades??={})[o.id]=2;bagSave();applyMod()
     if(P)buildP(P.pos.x,P.pos.z,P.yaw,true)
     modUI()
    }
    row.append(upgrade)
   }
  }
  const nx=g.o.filter(x=>locked(x)||x.buy&&!owned(x.buy));if(nx.length)d.textContent+='（'+nx.map(x=>{if(x.t)return x.n+'：天賦「'+NODE[x.t].n+'」解鎖';const rk=g.sub?SUB[g.k].rank[x.id]||0:KIT_RANK,cs=g.kit?kitCost(x.id):SUB[g.k].cost[x.id];return x.n+'：'+RANKS[rk][0]+'可買，'+cs+' 補給券'}).join('，')+'）';
  if(g.kit&&mod.kit!='none'&&bag.kit[mod.kit]){const mk=bag.mk[mod.kit]||1;d.textContent+=`　目前 ${['','一型','二型','三型'][mk]}，出擊熟練 ${bag.sort[mod.kit]||0} 場。`;if(mk<3){const n=mk+1,cost=(bag.sort[mod.kit]||0)>=MK_SORT[n]?Math.round(MK_COST[n]*.5):MK_COST[n];const ub=document.createElement('button');ub.textContent=`升級到${['','一型','二型','三型'][n]}（${cost} 補給券）`;ub.disabled=!atBase()||rankI(xp)<MK_RANK[n]||tpAvail()<cost;ub.onclick=()=>{if(upKit(mod.kit)){applyMod();if(P)buildP(P.pos.x,P.pos.z,P.yaw,true)}modUI()};L.append(h,row,d,ub);continue}}
  L.append(h,row,d)}
 const W=wt(),ms=$('#ms');ms.classList.toggle('ov',W.over);ms.textContent=`總重 ${W.tot.toFixed(1)}／承載 ${W.cap} 噸${W.ow?'（超重，不能出擊）':W.noArm?'（手臂扛不動武器，不能出擊）':''}　功重比 ${W.pw.toFixed(1)} 匹/噸　速度 ${Math.round(LD.sp*100)}%　車體耐久 ${Math.round(LD.hull*100)}%　補給券 ${tpAvail()}`;ms.innerHTML='<strong>'+ (W.ow?'超重，請減重':W.noArm?'手臂承重不足，無法出擊':'')+'</strong>'+[
 ['載重',W.tot.toFixed(1)+' / '+W.cap+' 噸'],['功重比',W.pw.toFixed(1)+' 匹/噸'],['速度',Math.round(LD.sp*100)+'%'],['車體耐久',Math.round(LD.hull*100)+'%'],['補給券',tpAvail()]].map(([k,v])=>'<span>'+k+'<b>'+v+'</b></span>').join('');ms.title=W.L.map(x=>x[0]+' '+x[1].toFixed(1)+' 噸').join('、')}
function openMod(on){hqStep.l=null;$('#mp').hidden=!on;$('#mok').textContent=mode=='hq'?'完成':'完成，繼續戰鬥';if(!on)hqUI();$('#mod').setAttribute('aria-expanded',on);if(on){setClose(true);inp.can=inp.gat=false;for(const k in keys)keys[k]=0;mTabSet(mTab)}}
for(const b of document.querySelectorAll('#mtab button'))b.onclick=()=>mTabSet(b.dataset.t);
$('#mod').onclick=()=>openMod(!modOpen());$('#mok').onclick=()=>openMod(false);addEventListener('keydown',e=>{if(e.code=='KeyM'&&started&&!show&&mode=='hq')openMod(!modOpen())});
applyMod();
/* ---- flow ---- */
// 檢閱清單：k 代號、n 名稱、m 取出要看的零件、t 外觀說明（舊積木版留下的文字，現在不顯示）、說明（百科顯示這一段；主人 2026-12-18 拿掉舊版／新版切換）
const LGM=(M,i)=>{const L=M.legs[i],A=[L.up,L.lo,L.ft];L.lo.traverse(o=>{if(o.isMesh&&o!==L.lo)A.push(o)});return A},PM=(M,...k)=>k.map(x=>M.parts[x].mesh);
const PT={i:[
 ['all','整台',null,'一台巨大的四足重型機，背上一根很長的軌道砲，車尾一座圓頂反應爐。','第四代・終焉世代的原型機。不燒柴油，車體後段裝一座小型核子反應爐，供電給背上的軌道砲和機首下方的光束砲，所以沒有排氣管，只有冷卻管和背部散熱片。車體正面極厚（170），側面約 100、後方 60、頂部 50。軌道砲充能約 3.5 秒，砲口和線圈發出青光、紅色雷射指向你，最後 0.6 秒鎖定方向，橫移就能閃開；一發穿深 420、傷害 150。光束砲充能 2 秒後左右橫掃。擊毀它是「終焉：Götterdämmerung」任務的目標。'],
 ['core','反應爐',M=>PM(M,'core'),'車尾那座圓頂、中間一圈青色發光帶的大圓桶。','加壓殼裝甲只有 60，是最大的弱點。打穿後爐心熔毀，約 2 秒後整台大爆炸，20 公尺內的東西都會被波及。'],
 ['gun','軌道砲',M=>PM(M,'gun'),'背上那根有銅色線圈的長砲管。','電磁軌道砲。打掉它就只剩光束砲。'],
 ['capL','電容組',M=>PM(M,'capL','capR'),'軌道砲座左右兩個方箱，頂上一排白色絕緣子。','軌道砲的儲能。打掉一組，充能間隔變長約六成；兩組都打掉，軌道砲就不能開火。爆掉時放電會傷到車體。'],
 ['radL','散熱片',M=>PM(M,'radL','radR'),'車尾左右兩排斜立的薄鰭片。','反應爐和光束砲的散熱。兩片都打掉後熱量排不掉：光束砲停擺，熱量一高就持續燒傷反應爐。'],
 ['beam','光束砲',M=>PM(M,'beam'),'機首下方的球形座和青色透鏡。','充能 2 秒後在你身邊左右橫掃約 2 秒，每一下傷害不高但很密。躲到掩體後面或拉開距離。']],
o:[
 ['all','整台',null,'地上一個圓形混凝土井口，兩片井蓋打開，中間豎著一枚大導彈。','導彈井：混凝土井口環和兩片厚重井蓋，井裡藏一枚彈道導彈。裝填好會翻開井蓋、把導彈升出井口（約 6 秒，頭上跳「導彈井開啟」），接著高拋發射，落點先在地上標紅，爆炸半徑 15 公尺。井口混凝土非常硬，正確打法是趁導彈露出來時打爆它，整座井一起殉爆。摧毀導彈基地任務的目標。'],
 ['msl','彈道導彈',M=>PM(M,'msl'),'井口中間那枚大導彈。','升出井口時才打得到的導彈本體，裝甲很薄。打爆它整座導彈井殉爆。']],
j:[
 ['all','整台',null,'一座鋼架高塔，頂上一個會轉的大碗形天線。','雷達站：四腳鋼構高塔，頂上的拋物面雷達一直旋轉，120 公尺內發現你就讓整個基地進入戰鬥。它活著時導彈井落點散布減半、裝填快約三成。摧毀導彈基地任務的目標。'],
 ['ant','雷達天線',M=>PM(M,'ant'),'塔頂會轉的碗形天線。','打掉天線，導彈井就失去雷達導引。']],
rl:[
 ['all','整台',null,'一節方方正正的裝甲火車頭，車頂一個小圓頂機槍塔。','武裝列車的柴油機關車，全身厚裝甲、兩端斜面，前方一道紅色感測縫，車頂小機槍塔對付靠近的人。它拖著整列車在南部鐵道上來回；交戰時會開到你附近的路段停下來讓各車廂開火。打掉機關車整列車就停駛。截擊導彈列車任務的目標之一。'],
 ['gun','機槍',M=>PM(M,'gun'),'車頂小圓頂的槍管。','車頂機槍塔，50 公尺內點放。']],
rg:[
 ['all','整台',null,'平板車上一座大砲塔，一根很長的砲管。','砲車：車廂上一座旋轉砲塔，長管列車砲穿深 180，120 公尺內都打得到你，開火前頭上跳「列車砲瞄準」。用地形或房子擋住它的視線再靠近。'],
 ['gun','列車砲',M=>PM(M,'gun'),'砲塔前的長砲管。','打掉砲管它就無法開火。']],
rm:[
 ['all','整台',null,'平板車上躺著一枚大導彈，會慢慢豎起來。','導彈車：後端樞軸的豎起架托著一枚大型導彈。裝填好會花約 5 秒豎起（頭上跳「導彈豎起」），接著高拋發射，落點先在地上標紅，爆炸半徑 13 公尺。導彈還在架上時打爆它，整節車廂連同導彈一起殉爆。截擊導彈列車任務的目標之一。'],
 ['msl','導彈',M=>PM(M,'msl'),'架上那枚大導彈。','裝甲很薄的導彈本體，豎起時最好打。打爆它整節導彈車殉爆。']],
rf:[
 ['all','整台',null,'平板車上一個圓形砲座，前面一片擋板，兩根細砲管。','防空車：開頂環形砲座架雙聯 20 公釐，原本打飛機，現在壓低砲管掃地面，75 公尺內連射。'],
 ['gun','雙聯 20 公釐',M=>PM(M,'gun'),'擋板後的兩根細砲管。','打掉砲管就不會再開火。']],
yf:[
 ['all','整台',null,'一座混凝土拱頂大棚，正面兩扇大滑門，側邊一間附屬小屋立著排氣管。','機庫：AI 接管的二戰機場機庫，拱頂是鋼筋混凝土，側邊附屬間的柴油發電機供電與暖氣。裡面存著航空燃油與彈藥，打爆會大爆炸。沒有武器。後方機場的機庫或油庫還在時，戰區其他區會遭到空襲；收復戰區任務要炸掉 2 座。']],
yl:[
 ['all','整台',null,'一座方正的混凝土碉堡，屋頂有圓形潛望塔和兩組天線，後面一間發電機房。','指揮所：AI 戰區指揮中樞的鋼筋混凝土指揮碉堡，非常硬（正面 70）。後面的柴油發電機房供電給無線電。它或雷達站還在時，整個戰區的敵人射擊更準、互相支援更快、砲擊與空襲更頻繁；收復戰區任務的目標。'],
 ['ant','無線電天線',M=>PM(M,'ant'),'屋頂的鋼桿天線。','天線陣列，打掉不影響指揮所本身，要摧毀碉堡才算數。']],
y:[
 ['all','整台',null,'兩個躺著的大油槽，旁邊一間小泵房。','車站燃料庫：兩具臥式油槽架在混凝土托座上，供導彈列車加注燃料。沒有武器，但被打爆會大爆炸。截擊導彈列車任務要炸掉 2 座。']],
n:[
 ['all','整台',null,'扁圓的小甲殼，四條細長腳，背上一小座雙槍管砲塔。','四足機槍爬蟲：扁圓甲殼身、四條細長多節腿，背上小砲塔架雙聯機槍，前方三顆紅色感測點。地面雜魚，四台一群，在 10 到 17 公尺內快速橫移繞著你，雙聯機槍短點放。甲殼很薄，旋轉機砲一掃就倒；只剩一條腿也會拖著走。每擊毀 3 台得 1 補給券（和空中無人機合計）。'],
 ['gun','雙聯機槍',M=>PM(M,'gun'),'砲塔前的兩根細槍管。','打掉機槍它就沒有武器，直接失去戰力。'],
 ['legLF','左前腿',M=>PM(M,'legLF'),'左前方的細腿。','細長多節腿，斷兩條就走不動。']],
b:[
 ['all','整台',null,'一根短機身、兩片長直翼，後面兩根細桿連著尾翼，機身尾巴一具螺旋槳。','雙尾桁俯衝轟炸無人機：中央短艙前端一顆紅色感測鏡，尾端推進螺旋槳，翼下兩枚炸彈。職能是空中轟炸：平常在 30 公尺高、離你約 85 公尺繞圈，時機一到拉警報、頭上跳「俯衝轟炸」，壓低到 10 公尺直衝過來投下兩枚炸彈，地上會先出現紅色落點，看到就橫移閃開。投完彈飛離戰場補彈，大約 25 秒後再回來。它飛得快，等它俯衝時最好打。'],
 ['wingL','左主翼',M=>PM(M,'wingL'),'左邊的長翅膀。','左主翼連同尾桁。裝甲很薄，打斷任何一邊的主翼它就失速墜毀。'],
 ['wingR','右主翼',M=>PM(M,'wingR'),'右邊的長翅膀。','同左主翼。']],
d:[
 ['all','整台',null,'一顆蛋形小機身，四角各一個圓框旋翼，肚子下一根短槍管。','四旋翼機槍無人機：蛋形機身、四具導管旋翼、機腹一挺短機槍，機首一顆紅色感測眼。空中雜魚，五台一群在 5 到 7 公尺低空各自繞著你飛，邊繞邊點放機槍，一台威脅不大，但一群圍著打會一直掉血。裝甲很薄，旋轉機砲一掃就掉，主砲打它太浪費。每擊落 3 台得 1 補給券。'],
 ['gun','機槍',M=>PM(M,'gun'),'機腹的短槍管。','機腹短機槍。打掉它無人機就沒有武器，直接失去戰力。']],
w:[
 ['all','整台',null,'兩條往後彎的鳥腳撐著一台方車，車頂三根並排的長砲管。','反關節兩足自走砲：兩條反關節長腿撐起鑄造車體，車頂扁平砲塔架三根各自獨立的火砲。職能是火力支援：保持 34 到 55 公尺邊退邊打。開砲前一定會停下來蹲低架砲，頭上會跳「停車架砲」，接著三發連射。你躲到牆、房子或地形後面平射打不到，它會自己算彈道把砲管抬到六十度改曲射（頭上跳「三聯砲 改曲射」，地上出現紅色落點）。架砲時不能走，是繞過去打它的好機會。'],
 ['tur','砲塔',M=>PM(M,'tur'),'車頂扁平的砲塔。','鑄造扁平砲塔，裝甲厚。打掉砲塔它就沒有武器。'],
 ['gunM','三根砲身',M=>PM(M,'gunL','gunM','gunR'),'三根並排的長砲管。','三根砲各自獨立，可以一根一根打掉，剩幾根就打幾發；平射穿深高，曲射落地有破片。三根都打掉它就失去戰力。'],
 ['crd','搖架',M=>PM(M,'crd'),'三根砲管根部共用的鑄造護罩。','三根砲都架在同一個搖架上。打掉搖架，三根砲會一起掉下來。'],
 ['fcs','射控機匣',M=>PM(M,'fcs'),'車頂圓頂旁邊的方匣，前面三個儀表。','算彈道的機器，整台的腦。打掉後散布變成大約兩倍半。'],
 ['feed','自動裝填尾艙',M=>PM(M,'feed'),'砲塔後面的方艙和車頂的供彈槽。','彈鼓、揚彈機與供彈槽。打掉後每根砲只剩膛裡那一發。'],
 ['opt','圓頂感測罩',M=>PM(M,'opt'),'車頂的圓頂，兩顆紅色鏡片。','車頂偏右的感測圓頂。打掉後散布變成大約三倍。'],
 ['legL','左腿',M=>PM(M,'legL'),'左邊那條往後彎的腿。','反關節長腿。兩足機只要斷一條腿就站不住，直接倒地失去行動能力。'],
 ['legR','右腿',M=>PM(M,'legR'),'右邊那條往後彎的腿。','同左腿。腿比車體好打，但砲塔還在的話它倒地後仍會開砲。']],
v:[
 ['all','整台',null,'細長機身頂上兩層旋翼，兩側短翼掛著火箭筒。','共軸攻擊直升機：上下兩組三葉旋翼反向旋轉，尾端一具涵道推進風扇，沒有駕駛艙玻璃，機鼻下的感測球只有一顆紅色鏡片。職能是空中襲擊：平常在十幾公尺高繞著你盤旋，每隔十幾秒壓低高度俯衝掃射，飛過頭頂再拉起繞回來。壕溝、泥沼、峭壁都擋不住它。座機手臂可以抬高對空射擊，旋轉機砲最好用。'],
 ['rot','共軸旋翼',M=>PM(M,'rot'),'機頂的旋翼軸和兩組槳葉。','旋翼主軸與上下兩組槳葉，裝甲薄但目標小。打斷旋翼它就失去升力，一邊打轉一邊墜毀，落地爆炸。'],
 ['tur','機砲塔',M=>PM(M,'tur'),'機鼻下方的小圓座。','機鼻下的旋轉砲塔，可以朝正下方射擊。'],
 ['gun','雙聯 30 公釐機砲',M=>PM(M,'gun'),'砲塔前伸出的短砲管。','雙聯 30 公釐機砲，6 發一組點放，從上方打你較薄的頂部。'],
 ['podL','左火箭莢艙',M=>PM(M,'podL'),'左短翼下的圓筒。','短翼掛架上的火箭莢艙。俯衝前頭上會跳「火箭鎖定」，接著齊射 6 發。'],
 ['podR','右火箭莢艙',M=>PM(M,'podR'),'右短翼下的圓筒。','同左側。機砲和兩具莢艙都打掉，它就沒有武器，直接失去戰力。']],
c:[
 ['all','整台',null,'三條粗壯的液壓腿撐著一個方形裝甲艙，後半段有兩根排氣管，頂上一塊會轉的雷達板。','三足指揮機：三條液壓腿撐起裝甲指揮艙，離地約 4 公尺，站得高看得遠；後段是柴油發電機組（散熱柵、兩根排氣管、油箱），供電給艙頂的相位陣列雷達。雷達一直旋轉，每隔幾秒發出紅色脈衝連結整個小隊：它活著時同小隊的敵人散布縮小、主砲裝填變快。職能是指揮：躲在隊伍後方 30 到 46 公尺邊退邊打，你逼近時會加速後退。把它擊毀，機器不會害怕，小隊反而失控暴走：全員不顧掩護直衝過來、射速加快，但準度變差、也不再包抄。'],,
 ['ant','雷達陣列',M=>PM(M,'ant'),'頂上一塊方板。','艙頂旋轉的相位陣列雷達，十格發射單元加兩側護翼。打掉它就切斷指揮鏈，小隊失去加成，但不會潰散。'],
 ['gun','雙聯機槍',M=>PM(M,'gun'),'底下兩根細管。','艙底吊掛的自衛機槍塔，45 公尺內會掃射。'],
 ['legF','前腿',M=>PM(M,'legF'),'一根長棍。','三條腿都是細長的高腳，大腿外側一根液壓缸、膝關節粗大、腳掌有三根爪。打斷兩條就站不起來。']],
z:[
 ['all','整台',null,'一台很矮的小履帶車，前面平平的，後面有一根小排氣管。','小型履帶自爆車：仿二戰遙控爆破車的低矮菱形車體，兩側包覆式履帶，前艙裝滿炸藥，中段一具小型二行程汽油引擎，排氣管會冒煙。原本拖在後面的控制電纜拆掉了，改裝短天線和一顆紅色感測鏡，由 AI 直接操控。六到八台一群，蛇行衝到你身邊 5 公尺內自爆，頭上跳「引信啟動」時就快到了。很脆，機砲掃一下就爆，主砲打它太浪費。被打爆時炸藥會殉爆，波及旁邊的同伴。'],
 ['whl','履帶',M=>PM(M,'whl'),'兩側的黑色履帶。','左右包覆式履帶。打斷履帶它就趴窩引爆不了，直接報廢。']],
s:[
 ['all','整台',null,'低矮楔形艇身坐在氣墊裙上，艇尾一個大圓環風扇，中間一根伸縮桅。','氣墊偵察艇：橡膠氣墊裙貼地滑行，泥沼不減速，是最快的敵人，但艇身裝甲很薄，機砲就打得穿。職能是偵察：保持 40 到 58 公尺，升起感測桅用紅色光束照著你，約 2.5 秒後「座標標定完成」，附近的砲兵、砲兵型掘墓者和送葬者會加入戰鬥，砲擊散布縮小約一半、裝填也變快。先拔掉它，砲兵就變瞎。'],
 ['opt','伸縮感測桅',M=>PM(M,'opt'),'一根柱子頂著方盒。','三節伸縮桅，平時收在艇身裡只露出感測頭，標定時升起約 3.6 公尺；頂端感測頭有紅色鏡片和一根鞭狀天線。打掉它就不能標定。'],
 ['fan','導管風扇',M=>PM(M,'fan'),'艇尾一個圓筒。','艇尾大型導管風扇，五片葉片會轉，後面兩片尾舵。打掉它偵察艇就趴在地上動不了。'],
 ['gun','雙聯 20 公釐機砲',M=>PM(M,'gun'),'砲塔前面兩根細管。','扁圓砲塔上的雙聯機砲，每次四發點放，穿深低，打不穿厚裝甲的部位。']],
r:[
 ['all','整台',null,'掘墓者的方塊車體，砲塔後面多一個方盒加斜管。','四腳車體和主砲砲塔不變，砲塔後方架一門背掛榴彈砲，砲管仰角固定朝天，會跟著砲塔轉向。保持 35 到 55 公尺距離曲射，落點有紅色預警。'],
 ['how','背掛榴彈砲',M=>PM(M,'how'),'方盒砲架加直筒砲管。','側板夾住搖架，上下兩根復進機、砲尾閂體、雙室制退器，底座旁的架子上插著三發砲彈。打掉它就不會再被曲射。']],
m:[
 ['all','整台',null,'掘墓者的方塊車體，兩肩各掛一個方盒。','四腳鑄造車體和主砲砲塔不變，砲塔後方兩側各架一具肩掛飛彈莢艙。遠看時肩上兩個方箱和紅黃彈頭最明顯。'],
 ['pod','肩掛飛彈莢艙',M=>PM(M,'podL','podR'),'方盒，前面四個圓點。','裝甲箱體裡是 2×2 發射管，前蓋往上掀開，有固定箍環、側軌、底部叉架和電纜；彈頭紅黃相間。被打掉可能殉爆。']],
h:[
 ['all','整台',null,'方盒車體加一個大方盒戰鬥室，砲管是直筒。','低矮長車體上蓋固定式戰鬥室，前面是球形砲盾，砲管又長又粗，雙室制退器；八個交錯小負重輪，整片側裙板。正面極厚，要繞側面打。職能是伏擊狙擊：車身笨重、砲只能左右小幅轉動，所以不追人，躲在 40～64 公尺外停車等你進入射界；發現你時頭上跳出「伏擊」，第一發來得特別快。你靠太近它會倒車拉開距離，砲口始終對著你。'],
 ['gun','砲盾與長砲管',M=>PM(M,'tur','gun'),'圓球加直筒。','鑄造球形砲盾嵌在環形座裡，左右只能轉約 11 度；砲管有抽煙器、擊殺環和雙室制退器。'],
 ['trk','履帶',M=>PM(M,'trkL','plL'),'方塊履帶和圓餅輪。','八個小負重輪交錯排列、四個托帶輪、前方主動輪，外側一整片側裙板掛著備用負重輪，後角被打凹。']],
k:[
 ['all','整門',null,'十字方塊底座、方盒上架、直筒砲管。','十字形砲座四角有調平千斤頂，旋轉座上有平衡機彈簧、高低機和方向機手輪，細長砲管配雙室制退器，低矮的分段防盾。遠看時長砲管和十字底座最明顯。'],
 ['gun','長砲管',M=>PM(M,'gun','shd'),'直筒砲管加一塊平板。','極長的高初速砲管，前段變細，砲尾閂體、上下復進機和三道擊殺環；防盾中間有砲管缺口，兩側斜翼和下擺。'],
 ['amm','彈藥箱',M=>PM(M,'amm'),'兩個長方箱。','打開的長木箱裡躺著黃銅長彈，旁邊散落空彈殼。打中會殉爆。']],
q:[
 ['all','整座',null,'方塊三腳架加四根細管。','低矮三腳架座，旋轉座上有射手座椅、踏板和薄防盾，搖架上四挺氣冷機槍排成 2×2，兩側彈鼓，環形照門。可以 360 度旋轉，也能壓低槍口打地面。'],
 ['gun','四聯機槍',M=>PM(M,'gun','tur'),'方盒加四根管子。','四挺機槍各有機匣、散熱套筒和槍口消焰器，兩側黃銅蓋彈鼓，後面雙握把。']],
g:[
 ['all','整座',null,'方塊碉堡加方塊機槍。','八角形混凝土碉堡，射口邊緣崩缺露出彎曲鋼筋，前半圈沙包，屋頂蓋偽裝網，後方鐵門和通風管。'],
 ['mg','機槍',M=>PM(M,'mg'),'方盒機匣加細管。','槍架、機匣、散熱片槍管和槍口制退器，前面有小防盾，旁邊是彈藥箱和黃銅彈鏈。']],
t:[
 ['all','整台',null,'方盒車體加履帶方塊。','傾斜前裝甲的鑄造車體，六對負重輪、主動輪和誘導輪，履帶有履齒，側裙板缺一片。專用的低矮焊接多面砲塔，長尾艙掛置物籃和帆布捲，車長塔有六個觀察窗，兩側煙幕彈發射器，方形鑄造砲盾和抽煙器。遠看時長砲管和履帶輪廓最明顯。'],
 ['trk','履帶',M=>PM(M,'trkL','plL'),'方塊履帶和圓餅輪子。','負重輪、托帶輪、主動輪、誘導輪，履帶繞成一圈並有履齒；外側是分片裙板，其中一片被打掉。打斷履帶後坦克就不能移動。']],
a:[
 ['all','整門',null,'方盒砲架加直筒砲管。','開腳式大架、輻條車輪、駐鋤，上架有高低機手輪和座椅，砲管有制退器和復進機，前面是有觀測窗的防盾，旁邊堆著彈藥箱和黃銅砲彈。遠看時長砲管和防盾最明顯。'],
 ['amm','彈藥堆',M=>PM(M,'amm'),'三個方箱。','木製彈藥箱和散放的黃銅、紅色彈頭砲彈。打中會殉爆，整門砲一起毀掉。']],
u:[
 ['all','整台',null,'方塊車體，四角各一個圓筒風扇，砲塔是方盒，兩側掛方形火箭箱。','AI 自己設計的第三代兵器，不用考慮人體限制：四條腿換成四具浮升扇，車體離地約兩公尺漂浮，能直接越過泥沼和壕溝，移動比掘墓者快。代價是裝甲薄。浮升扇打掉一具會傾斜變慢，打掉兩具就墜落、失去行動能力。觀測鏡是紅色鏡片。職能是獵殺：交戰時以最快速度繞到你的側翼或背後，再用火箭齊射打薄弱處，頭上跳出「側翼包抄」時要注意轉身。'],
 ['fan','浮升扇',M=>PM(M,'fanLF','fanRF','fanLB','fanRB'),'圓筒加十字葉片。','導風筒上下兩道箍環，中間五片斜葉，下方發出淡藍色的推力光，支架以黃銅油管接到車體。每具都能單獨打掉。'],
 ['tur','火箭砲塔',M=>PM(M,'tur','podL','podR','opt'),'方盒砲塔加兩個方盒火箭箱，管口是平的圓柱。','低矮鑄造砲塔，砲架兩側的耳軸座和銅管，火箭莢艙有分段箍環、半開的後蓋、捲起的帆布罩，六個管口裡露出黃銅和紅色彈頭，其中一管已經發射。遠看時彈頭和莢艙箍環看得出來。']],
e:[
 ['all','整台',null,'方塊拼成的車體，四條腿是直柱。','鑄造船形車體、圓形腿根、有粗細的腿和弧面護盾。遠看時輪廓變圓最明顯。'],
 ['tur','砲台',M=>PM(M,'tur','gun','opt'),'削角方盒、方形砲盾、直筒砲管，觀測鏡是方塊。','鑄造弧面砲塔和豬鼻形砲盾，外掛弧形裝甲，艙蓋打開，後面有置物架，砲管分節並有擊殺環。遠看時變圓的砲塔和車尾行李最明顯。'],
 ['hull','車體',M=>PM(M,'hull','eng','mg','plF','plL','plR'),'兩層方盒，後面接圓筒引擎，裝甲都是平板。','船形鑄造車體，鍋爐引擎有蒸汽包、銅管和彎管煙囪，前後側裝甲是有彈坑和破角的弧板。遠看時黃銅零件最醒目。'],
 ['leg','腿',M=>LGM(M,0),'直的方柱，護盾是平板，腳是圓餅。','中段鼓起的大腿、帶銅蓋的膝蓋、液壓桿和油管，弧面護盾有彈坑和捲起的破角，腳是三根爪子。遠看時粗細變化和爪子看得出來。']],
p:[
 ['all','整台',null,'方盒機身，腿是方柱。','圓滑鑄造機身，鳥腿和爪子，兩側武器都有完整機構。遠看時頭部弧度和鳥腿最明顯。'],
 ['body','機身',M=>[...PM(M,'hull','plL','plR','plF'),M.pel],'方盒駕駛艙，黃色窗縫，裝甲是平板。','蛋形鑄造駕駛艙，帽簷下有發光觀察窗，後面有引擎格柵、隔熱罩煙囪、油桶和銅管，裝甲是弧板。戰鬥時最常看到的就是後面這些。'],
 ['can','主砲',M=>[M.parts.cannon.mesh,M.barrel],'方盒砲身接直筒。','圓角機匣，上面露出四發黃銅砲彈，下面有復進機，砲管分節並有雙室制退器。遠看時黃銅砲彈看得到。'],
 ['gat','機砲',M=>[M.parts.gat.mesh,M.rot],'方盒加六根管子。','圓形彈鼓、黃銅彈鏈和馬達，六管有三道箍環。遠看時彈鼓看得出來。'],
 ['leg','腿',M=>LGM(M,0),'方柱大腿和小腿，方塊腳掌。','上粗下細的鳥腿，外側護板、前面護脛、後面液壓桿，腳是三趾加後爪。遠看時上粗下細的外形看得出來。']]};
PT.tm=[['all','整台',null,'方盒車體加履帶方塊，砲塔兩側各一個方盒。','守墓人主力戰車的車體和砲塔不變，砲塔兩側各架一具飛彈莢艙，能同時用主砲和飛彈攻擊。莢艙被打掉可能殉爆。'],PT.t[1],['pod','飛彈莢艙',M=>PM(M,'podL','podR'),'方盒，前面四個圓點。','裝甲箱體裡是 2×2 發射管，彈頭紅黃相間，箱體用箍環固定在砲塔側面。被打掉可能殉爆。']];
{const AI={t:'砲塔頂加裝一個紅色鏡片的感測罩。',tm:'砲塔頂加裝一個紅色鏡片的感測罩。',h:'測距儀換成紅色鏡片。',a:'測距儀換成紅色鏡片。',k:'瞄準鏡換成紅色鏡片。',q:'',g:'屋頂加裝一根通訊天線。'};for(const k in AI)if(PT[k])PT[k][0]=[...PT[k][0].slice(0,4),PT[k][0][4]+'AI 接管後改成無人操作'+(AI[k]?'，'+AI[k]:'。')]}
for(const k of['e','r','m'])if(PT[k])PT[k][0]=[...PT[k][0].slice(0,4),PT[k][0][4]+'由人造人駕駛的四足機甲，比兩足座機穩、能扛重砲，但轉向慢；觀測鏡是紅色鏡片。'];
// 百科: every unit, friendly and enemy. [short label, full name, builder, text key, side]
const WHO={p:['鐵鷲 二型','鐵鷲 二型（座機）',()=>player(scene,PAL.tan,{R:mod.armR,L:mod.armL},mod.back,mod.eng,{R:mod.amR,L:mod.amL},mod.ad),'p','f'],
 e:['Ausf.A','Totengräber Ausf.A',()=>enemy(scene,PAL.slate,''),'e','x'],e2:['Ausf.B','Totengräber Ausf.B',()=>enemy(scene,PAL.rust,''),'e','x'],m:['Ausf.C','Totengräber Ausf.C',()=>enemy(scene,PAL.rust,'','',{msl:1}),'m','x'],r:['Ausf.D','Totengräber Ausf.D',()=>enemy(scene,PAL.moss,'','',{how:1}),'r','x'],
 u:['Bestatter','Bestatter',()=>enemy(scene,PAL.moss,'','u'),'u','x'],s:['Späher','Späher',()=>{const M=spaeher(scene,PAL.moss,'');M.mastG.position.y=.9;return M},'s','x'],z:['Igel','Igel',()=>igel(scene,PAL.tan,''),'z','x'],c:['Dirigent','Dirigent',()=>dirigent(scene,PAL.slate,''),'c','x'],rl:['Panzerlok','Panzerzug Lok',()=>zugCar(scene,PAL.slate,'','L'),'rl','x'],rg:['Geschützwagen','Panzerzug Geschützwagen',()=>zugCar(scene,PAL.slate,'','G'),'rg','x'],rm:['Raketenwagen','Panzerzug Raketenwagen',()=>zugCar(scene,PAL.slate,'','M'),'rm','x'],rf:['Flakwagen','Panzerzug Flakwagen',()=>zugCar(scene,PAL.slate,'','F'),'rf','x'],o:['Raketensilo','Raketensilo',()=>{const M=silo(scene,PAL.conc,'');M.loaded=true;M.rise=1;M.dA=1.9;M.rk.position.y=4.8;M.parts.msl.mesh.visible=true;for(const d of M.doors)d.rotation.z=-1.9;return M},'o','x'],j:['Radarstation','Radarstation',()=>radar(scene,PAL.slate,''),'j','x'],i:['Götterdämmerung','Götterdämmerung',()=>goetter(scene,PAL.slate,''),'i','x'],y:['Treibstofflager','Treibstofflager',()=>depot(scene,PAL.conc,''),'y','x'],n:['Spinne','Spinne',()=>spinne(scene,PAL.moss,''),'n','x'],b:['Geier','Geier',()=>{const M=geier(scene,PAL.slate,'');M.bodyH=2.2;M.body.position.y=2.2;return M},'b','x'],d:['Mücke','Mücke',()=>{const M=muecke(scene,PAL.rust,'');M.bodyH=1.2;M.body.position.y=1.2;return M},'d','x'],w:['Dreizack','Dreizack',()=>dreizack(scene,PAL.moss,''),'w','x'],v:['Hornisse','Hornisse',()=>{const M=hornisse(scene,PAL.slate,'');M.bodyH=2.9;M.body.position.y=2.9;return M},'v','x'],t:['Grabwächter','Grabwächter',()=>tank(scene,PAL.slate,''),'t','x'],tm:['Ausf.R','Grabwächter Ausf.R',()=>tank(scene,PAL.slate,'',{msl:1}),'tm','x'],
 h:['Fallbeil','Fallbeil',()=>destroyer(scene,PAL.moss,''),'h','x'],a:['Totenglocke','Totenglocke',()=>artillery(scene,PAL.rust,''),'a','x'],k:['Pak 88','Pak 88',()=>atgun(scene,PAL.slate,''),'k','x'],
 q:['Flakvierling','Flakvierling',()=>quadAA(scene,PAL.slate,''),'q','x'],yf:['Flugzeughalle','Flugzeughalle',()=>hangar(scene,PAL.conc,''),'yf','x'],yl:['Gefechtsstand','Gefechtsstand',()=>leitstand(scene,PAL.conc,''),'yl','x'],g:['MG-Bunker','MG-Bunker',()=>bunker(scene,PAL.conc,''),'g','x']};
const ROLEW={yf:'任務目標（設施）',yl:'任務目標（設施）',i:'最終頭目',o:'任務目標（設施）',j:'任務目標（設施）',rl:'任務目標',rg:'列車火力',rm:'任務目標',rf:'列車防空',y:'任務目標（設施）',n:'雜魚',b:'空中轟炸',d:'雜魚',w:'火力支援',v:'空中襲擊',c:'指揮',z:'雜魚',s:'偵察',e:'突擊',e2:'突擊',m:'火力支援',r:'火力支援',u:'獵殺',t:'突擊',tm:'突擊',h:'伏擊狙擊',a:'陣地設施',k:'陣地設施',q:'陣地設施',g:'陣地設施'};
const GEN={yf:1,yl:3,i:4,o:3,j:3,rl:1,rg:1,rm:1,rf:1,y:1,n:3,b:3,d:3,w:2,v:3,c:3,z:1,s:3,e:2,e2:2,m:2,r:2,u:3,t:1,tm:1,h:1,a:1,k:1,q:1,g:1},GENL=['','第一代・接管兵器','第二代・人造人機甲','第三代・AI 原生兵器','第四代・終焉世代'],GENK={i:4,'':2,u:3,t:1,h:1,a:1,k:1,q:1,g:1};
let wSide='x';const ptOf=w=>{let k=WHO[w][3];while(typeof PT[k]=='string')k=PT[k];return k};
// 百科分類：上方橫列選陣營、世代、類型（主人 2026-12-17）
const WTYP={yf:'fix',yl:'fix',e:'leg',e2:'leg',m:'leg',r:'leg',c:'leg',w:'leg',n:'leg',i:'leg',t:'veh',tm:'veh',h:'veh',z:'veh',s:'veh',u:'veh',rl:'rail',rg:'rail',rm:'rail',rf:'rail',v:'air',b:'air',d:'air',a:'fix',k:'fix',q:'fix',g:'fix',o:'fix',j:'fix',y:'fix'},
 WTYN=[['','全部'],['leg','步行機甲'],['veh','車輛'],['rail','列車'],['air','飛行器'],['fix','陣地']],WGN=[[0,'全部'],[1,'一代'],[2,'二代'],[3,'三代'],[4,'四代']];

let wGen=0,wTyp='';
// keep：點清單裡的單位時保留說明欄捲動位置與篩選列橫捲位置，不要每點一次就被拉回最上面（主人 2026-12-19）
function whoUI(keep){const W=$('#who'),r1=$('#wf1'),r2=$('#wf2'),I=$('#info'),sv=[I.scrollTop,r1.scrollLeft,r2.scrollLeft];I.scrollTop=0;I.classList.remove('more');W.replaceChildren();r1.replaceChildren();r2.replaceChildren();
 const btn=(par,t,on,f)=>{const b=document.createElement('button');b.textContent=t;b.setAttribute('aria-pressed',on);b.onclick=f;par.append(b);return b},lab=(par,t)=>{const i=document.createElement('i');i.textContent=t;par.append(i)};
 for(const[sd,n]of[['f','友軍'],['x','敵軍']])btn(r1,n,wSide==sd,()=>{wSide=sd;whoUI()});
 if(wSide=='x'){lab(r1,'世代');for(const[g_,n]of WGN)btn(r1,n,wGen==g_,()=>{wGen=g_;whoUI()});lab(r2,'類型');for(const[t,n]of WTYN)btn(r2,n,wTyp==t,()=>{wTyp=t;whoUI()})}
 let n=0;for(const w in WHO){if(WHO[w][4]!=wSide)continue;if(wSide=='x'&&(wGen&&GEN[w]!=wGen||wTyp&&WTYP[w]!=wTyp))continue;n++;const b=btn(W,WHO[w][0],!!show&&show.who==w,()=>stage(true,w));b.dataset.w=w;b.title=WHO[w][1]}
 if(!n){const d=document.createElement('div');d.className='none';d.textContent='沒有符合的單位';W.append(d)}
 if(keep){I.scrollTop=sv[0];r1.scrollLeft=sv[1];r2.scrollLeft=sv[2]}}
const meshesOf=M=>{const L=[];for(const r of[M.root,M.legsG])r.traverse(o=>{if(o.isMesh)L.push(o)});return L};
const triN=L=>L.reduce((a,m)=>a+(m.geometry.index?m.geometry.index.count:m.geometry.attributes.position.count)/3,0);
let stagePad=null;
function stage(on,who){app.classList.toggle('cmp',on);app.classList.toggle('hq',!on&&mode=='hq');$('#hq').hidden=on||mode!='hq';$('#back').textContent=mode=='hq'?'回到基地':'回到戰鬥';if(show){for(const M of show.ms)scene.remove(M.root,M.legsG)}if(!on){if(stagePad)stagePad.visible=false;if(groundM)groundM.visible=true;for(const o of show.hid)o.visible=true;show=null;G.uFlash.value.w=0;resize();return}
 const hid=show?show.hid:scene.children.filter(o=>o.visible&&o.material!==groundMat&&o!==stagePad);for(const o of hid)o.visible=false;if(groundM)groundM.visible=false;if(!stagePad){const pg=new T.PlaneGeometry(240,240,1,1);pg.rotateX(-PI/2);const n=pg.attributes.position.count;pg.setAttribute('aCol',new T.BufferAttribute(new Float32Array(n*3),3));pg.setAttribute('aInf',new T.BufferAttribute(new Float32Array(n*2),2));stagePad=new T.Mesh(pg,groundMat);stagePad.raycast=()=>{};scene.add(stagePad)}stagePad.visible=true;setClose(true);
 const ms=[1].map(b=>{const M=WHO[who][2]();if(WHO[who][4]=='x')eyes(M);setup(M,0,0,0);useBlender(M,b);for(const k in M.parts)M.parts[k].m.uniforms.uFlag.value=0;if(M.eyes)M.eyes.material.uniforms.uFlag.value=0;return M});
 const bb=new T.Box3();for(const m of meshesOf(ms[0]))bb.expandByObject(m);stagePad.position.y=Math.min(0,bb.min.y)-.02;
 show={who,pk:ptOf(who),ms,hid,i:0,a:.6,v:.35,z:1,p:.42,far:false};const keep=wSide==WHO[who][4];wSide=WHO[who][4];whoUI(keep);
 $('#pl').replaceChildren(...PT[show.pk].map(q=>{const b=document.createElement('button');b.textContent=q[1];b.dataset.q=q[0];b.onclick=()=>part(q[0]);return b}));part('all');resize()}
function part(k){const s=show;s.q=PT[s.pk].find(x=>x[0]==k);s.z=1;for(const b of document.querySelectorAll('#pl button')){const on=b.dataset.q==k;b.setAttribute('aria-pressed',on);if(on)b.scrollIntoView({block:'nearest',inline:'nearest'})}
 s.sel=s.ms.map(M=>s.q[2]?s.q[2](M):meshesOf(M));vis()}
// 百科只放一台 Blender 精細模型（舊積木版不建）
function vis(){const s=show;s.ms.forEach((M,i)=>{for(const m of meshesOf(M)){if(i==s.i&&s.sel[i].includes(m)){m.layers.enable(0);m.layers.enable(1)}else m.layers.disableAll()}});$('#far').setAttribute('aria-pressed',s.far);
 $('#qt').textContent=WHO[s.who][1]+'　'+s.q[1];$('#q0').textContent=(s.q[0]=='all'&&GEN[s.who]?'【'+GENL[GEN[s.who]]+(ROLEW[s.who]?'・'+ROLEW[s.who]:'')+'】':'')+s.q[4];$('#dt').textContent=`三角面 ${triN(s.sel[s.i]).toLocaleString()}`}
const bs=new T.Sphere(),bx=new T.Box3(),bq=new T.Box3();
function bound(L){bx.makeEmpty();for(const m of L)bx.union(bq.copy(m.geometry.boundingBox).applyMatrix4(m.matrixWorld));return bx.getBoundingSphere(bs)}
function stepShow(dt){const s=show,W=VW(),H=VH(),port=W<H;G.uTime.value+=dt;s.a+=s.v*dt;const P0=(M,x,z)=>{M.pos.set(x,height(x,z),z);M.yaw=M.ty=s.a;M.pitch=0;for(const L of M.legs){home(M,L,L.foot);L.yaw=M.yaw;L.t=1}pose(M,0)};
 const mid=()=>{const M=s.ms[0];P0(M,0,0);return s.q[2]?bound(s.sel[0]).center.clone():v(0,M.pos.y+({p:2.35,t:1.1,h:1.4,a:1.1,k:.9,g:1.0,q:.8,z:.55,s:1.4,c:3.2,v:2.9,w:3.4,d:1.2,b:2.2,n:.8,rl:2.2,rg:2,rm:2,rf:1.8,y:1.8,o:3,j:4,i:5.5}[s.pk]??1.75),0)};
 if(s.rk!==s.q){s.rk=s.q;let r=0,h=0;const a=s.a;for(let k=0;k<8;k++){s.a=k*PI/4;const c=mid();P0(s.ms[0],0,0);for(const L of s.sel)for(const m of L){bq.copy(m.geometry.boundingBox).applyMatrix4(m.matrixWorld);r=Math.max(r,Math.hypot(Math.max(Math.abs(bq.min.x-c.x),Math.abs(bq.max.x-c.x)),0));h=Math.max(h,Math.abs(bq.min.y-c.y),Math.abs(bq.max.y-c.y))}}s.a=a;s.r=r;s.h=h}
 const c=mid(),M=s.ms[s.i];P0(M,-c.x,-c.z);if(M.rot)M.rot.rotation.z+=dt*.6;if(M.antG)M.antG.rotation.y+=dt*1.1;if(M.prop)M.prop.rotation.z+=dt*20;const cy=c.y;
 const iw=$('#info').offsetWidth,ih=$('#info').offsetHeight;$('#pl').style.bottom=port?ih+'px':'';const L=port?0:$('#pl').offsetWidth+8,R=port?0:iw+8,B=port?ih+$('#pl').offsetHeight:0,wf=$('#wf');wf.style.left=(port?W/2:L+(W-L-R)/2)+'px';wf.style.top=(port?56:6)+'px';wf.style.maxWidth=(port?W-16:W-L-R-8)+'px';const top=(port?56:6)+wf.offsetHeight+6,bot=64,aw=W-L-R,ah=H-B-top-bot;
 
 const tn=Math.tan(cam.fov*PI/360);let vh=s.h*Math.cos(s.p)+s.r*Math.sin(s.p)*.8;if(!s.q[2])vh*=.78;let D=s.far?9.8/tn*(port?1.37:1):Math.max(s.r*1.06/tn*H/aw,vh*1.06/tn*H/ah);D*=s.z;
 cam.setViewOffset(W,H,-((L-R)/2),-((top+ah/2)-H/2),W,H);camT.set(0,cy,0);cam.far=D+70;cam.near=Math.max(1,D-50);cam.position.set(0,cy+Math.sin(s.p)*D,-Math.cos(s.p)*D);cam.lookAt(camT);cam.updateProjectionMatrix();cam.updateMatrixWorld()}
$('#far').onclick=()=>{show.far=!show.far;show.z=1;vis()};$('#txt').onclick=()=>{const o=$('#info').classList.toggle('open');$('#txt').setAttribute('aria-pressed',o)};
whoUI();
const full=()=>document.fullscreenElement||document.webkitFullscreenElement;
async function goFull(on){try{if(on){const d=document.documentElement;await(d.requestFullscreen?d.requestFullscreen({navigationUI:'hide'}):d.webkitRequestFullscreen?.());if(wide)await screen.orientation?.lock?.('landscape')}else await(document.exitFullscreen?document.exitFullscreen():document.webkitExitFullscreen?.())}catch(e){}resize();if(on&&!full())setTimeout(()=>banner('這個視窗不允許全螢幕（Claude 程式內的作品視窗會擋）：用 Chrome 開作品網址才能全螢幕橫向'),600)}
for(const e of['fullscreenchange','webkitfullscreenchange'])document.addEventListener(e,()=>{if(setOpen())setDraw();resize()});
import {outpost} from './outpost.js'
let intro=null;let started=DEV;const start=f=>{audio();intro?.stop();intro=null;started=true;orb=0;app.classList.remove('pre');$('#load').remove();if(f)goFull(true);goHQ();bgmSync()};$('#g1').onclick=()=>start(true);$('#g2').onclick=()=>start(false);$('#g3').onclick=()=>{start(true);stage(true,'e')};
// 觸控裝置通常在放開手指後才授予播放權限。
for(const event of ['pointerdown','pointerup','click','keydown']){
 addEventListener(event,audio,{once:true,capture:true})
}
document.addEventListener('visibilitychange',()=>BGM.onHide(document.hidden));
$('#back').onclick=()=>stage(false);
/* ---- 設定預覽：用遊戲本身的渲染，在設定頁上方的透明窗裡循環播放座機、敵機、爆炸和煙，切換畫面選項時即時看到差別 ---- */
let pv=null;
function pvInit(){const S=new T.Scene(),X0=3000,Z0=3000;
 {const g=new T.PlaneGeometry(60,60,40,40);g.rotateX(-PI/2);g.translate(X0,0,Z0);const a=g.attributes.position;for(let i=0;i<a.count;i++)a.setY(i,height(a.getX(i),a.getZ(i)));g.computeVertexNormals();const n=a.count;g.setAttribute('aCol',new T.BufferAttribute(new Float32Array(n*3),3));g.setAttribute('aInf',new T.BufferAttribute(new Float32Array(n*2),2));S.add(new T.Mesh(g,groundMat))}
 const M=player(S,PAL.blk,{R:mod.armR,L:mod.armL},mod.back);setup(M,X0,Z0,.5);const E=enemy(S,PAL.slate,'');eyes(E);setup(E,X0+5,Z0+7.5,.6+PI);
 const F=new Parts(700,false);S.add(F.mesh);const c=new T.PerspectiveCamera(40,2,1,120);
 pv={S,M,E,F,c,X0,Z0,t:0,bt:.4,st:0,shk:0,bl:-1}}
function pvBoom(x,z){const F=pv.F,y=height(x,z),A=o=>F.add(o);A({x,y:y+.6,z,vx:0,vy:0,vz:0,k:1,s:4,life:.1,a:1,fade:0,c:[1,.6,.2]});
 for(let i=0;i<14;i++){const a=rand(6.283),r=rand(.3,1.4);A({x:x+Math.cos(a)*r*.5,y:y+rand(0,.8),z:z+Math.sin(a)*r*.5,vx:Math.cos(a)*r*2.2,vy:rand(1,4.5),vz:Math.sin(a)*r*2.2,k:3,s:rand(.8,1.6),gr:.7,life:rand(.25,.6),a:1,c:[1,.5,.1],dr:2.6})}
 for(let i=0;i<20;i++){const a=rand(6.283),v0=rand(9,13);A({x,y:y+.2,z,vx:Math.cos(a)*v0,vy:rand(.2,.8),vz:Math.sin(a)*v0,s:.9,gr:2.2,life:rand(.6,1),a:.8,c:DU,dr:4})}
 for(let i=0;i<14;i++){const a=rand(6.283),r=rand(0,1.5);A({x:x+Math.cos(a)*r*.4,y:y+.3,z:z+Math.sin(a)*r*.4,vx:Math.cos(a)*r*1.6,vy:rand(6,13),vz:Math.sin(a)*r*1.6,s:rand(.5,.9),gr:2.2,life:rand(1,1.7),a:.9,c:[.38,.31,.22],dr:2.2})}
 for(let i=0;i<10;i++){const a=rand(6.283),v0=rand(8,16);A({x,y:y+.4,z,vx:Math.cos(a)*v0,vy:rand(4,10),vz:Math.sin(a)*v0,k:2,s:.12,st:.6,life:rand(.3,.6),a:1,c:[1,.85,.5],g:-14})}
 for(let i=0;i<6;i++)A({x:x+rand(-1,1),y:y+.3,z:z+rand(-1,1),vx:rand(-.3,.3)+.3,vy:rand(.1,.4),vz:rand(-.3,.3)+.15,s:rand(.8,1.3),gr:1.2,life:rand(4,6.5),a:.7,c:[.3,.28,.26],dr:.6,dl:rand(.5,1)});
 G.uFlash.value.set(x,y+.4,z,7);pv.fl=.12;if(look.shk!==0)pv.shk=.35}
function pvRect(){const el=$('#setpw'),r=el.getBoundingClientRect(),c=cv.getBoundingClientRect();if(!r.width||!c.width)return null;
 let x,yT,w,h;if(rot()){x=(r.top-c.top)/c.height;yT=(c.right-r.right)/c.width;w=r.height/c.height;h=r.width/c.width}else{x=(r.left-c.left)/c.width;yT=(r.top-c.top)/c.height;w=r.width/c.width;h=r.height/c.height}
 const W=cv.width,H=cv.height,px=Math.round(x*W),pw=Math.round(w*W),ph=Math.round(h*H),py=Math.round(H-yT*H-ph);return pw>8&&ph>8?[px,py,pw,ph]:null}
function pvDraw(dt){if(!pv)pvInit();const R=pvRect();if(!R)return;
 if(pv.bl!==look.bl){pv.bl=look.bl;useBlender(pv.M,look.bl);useBlender(pv.E,look.bl)}
 pv.t+=dt;pv.bt-=dt;if(pv.bt<=0){pv.bt=2.6;const a=rand(6.283);pvBoom(pv.X0+2.5+Math.cos(a)*1.5,pv.Z0+4.5+Math.sin(a)*1.5)}
 pv.st-=dt;if(pv.st<=0){pv.st=.12;const x=pv.X0+7.5,z=pv.Z0+5.5,y=height(x,z)+.4;pv.F.add({x,y,z,vx:rand(-.3,.3)+.4,vy:rand(1,1.8),vz:rand(-.3,.3),s:rand(.7,1.1),gr:1.8,life:rand(2,2.8),a:.85,c:SM,dr:.4});if(Math.random()<.5)pv.F.add({x:x+rand(-.3,.3),y:y-.4,z:z+rand(-.3,.3),vx:0,vy:rand(1,2),vz:0,k:3,s:rand(.5,.8),gr:.3,life:rand(.3,.5),a:1,c:[1,.55,.15],dr:1})}
 pv.F.step(dt);pose(pv.M,dt);pose(pv.E,dt);pv.shk*=Math.exp(-dt*8);
 const c=pv.c,a=1.2+Math.sin(pv.t*.25)*.45,cx=pv.X0+2.5,cz=pv.Z0+3.8,cy=height(cx,cz)+1.8;c.aspect=R[2]/R[3];c.fov=Math.min(50,2*Math.atan(Math.tan(.68)/c.aspect)*180/PI);c.updateProjectionMatrix();
 c.position.set(cx-Math.sin(a)*13+rand(-pv.shk,pv.shk),cy+3.2+rand(-pv.shk,pv.shk),cz-Math.cos(a)*13);c.lookAt(cx,cy,cz);c.updateMatrixWorld();
 const f0=G.uFlash.value.clone();if(pv.fl>0)pv.fl-=dt;else G.uFlash.value.set(0,0,0,0);pipe.inset(pv.S,c,...R,false,false,'pv');G.uFlash.value.copy(f0)}
/* ---- 設定（整頁）：調整時即時套用，按「儲存」才寫入；沒儲存就離開會提醒 ---- */
let alock=false;
const SET_DEF={lk:1,px:230,dith:1,line:1,raw:0,bl:1,shk:1,snd:1,vol:1,mus:1,brk:'pd_6',wide:1,cut:0};
let setSaved={...SET_DEF};try{setSaved.wide=wide?1:0;setSaved.cut=cut;setSaved.brk=brkS;Object.assign(setSaved,JSON.parse(localStorage.getItem('abendrot-set')||'{}'));setSaved.wide=wide?1:0}catch(e){}
let setCur={...setSaved};
const SETS=[
 ['畫面',[
  {k:'px',n:'像素大小',d:'畫面切成多大的像素。細＝格子小、比較清楚，也比較吃效能。',o:[[320,'細'],[230,'中'],[150,'粗']]},
  {k:'dith',n:'抖色（網點）',d:'用交錯的小點模擬漸層、煙霧和火光的淡出。弱＝點比較少、比較淡；關＝改成平滑色階。',o:[[1,'原本'],[.4,'弱'],[0,'關']]},
  {k:'line',n:'描邊',d:'機體和物件外圍的深色輪廓線。',o:[[1,'開'],[0,'關']]},
  {k:'raw',n:'原始 3D',d:'關掉所有像素後製，看原本的 3D 畫面（測試用）。',o:[[0,'關'],[1,'開']]},
  {k:'bl',n:'機體模型',d:'敵機與座機用精細模型或簡易積木。',o:[[1,'Blender'],[0,'積木']]},
  {k:'shk',n:'畫面震動',d:'中彈、爆炸、開砲時鏡頭晃動。',o:[[1,'開'],[0,'關']]}]],
 ['音效',[
  {k:'snd',n:'音效',o:[[1,'開'],[0,'關']]},
  {k:'vol',n:'音量',d:'音效與音樂一起放大或縮小。',o:[[.25,'25%'],[.5,'50%'],[.75,'75%'],[1,'100%']]},
  {k:'mus',n:'音樂音量',d:'標題、基地與戰場的背景音樂。實際大小還會乘上『音量』。',o:[[0,'關'],[.25,'25%'],[.5,'50%'],[.75,'75%'],[1,'100%']]},
  {k:'brk',n:'部位破壞音',d:'打掉敵機部位時的聲音，點一下可試聽。',o:BRKS.map(b=>[b,b.replace('pd_','')])}]],
 ['介面與操作',[
  {k:'wide',n:'手機方向',d:'橫向＝固定橫拿；跟著手機＝直拿時整頁旋轉。',o:[[1,'橫向'],[0,'跟著手機']],touch:1},
  {k:'lk',n:'自動鎖定',d:'開＝一定範圍內的敵人自動鎖定、目標被擊毀自動換下一個（鏡頭平滑轉過去）；隨時可按「解除鎖定」關掉，再按「鎖定」打開。關＝出擊時預設不鎖定，要自己按。',o:[[1,'開'],[0,'關']]},
  {k:'cut',n:'底部留空',d:'瀏覽器底部工具列擋住按鈕時，把畫面往上留空。',o:[[0,'自動'],[40,'40'],[80,'80'],[120,'120'],[160,'160']]},
  {k:'fs',n:'全螢幕',act:1}]],
 ['其他',[{k:'who',n:'百科',d:'查看友軍與敵軍的機體說明。',act:1}]]];
const setDirty=()=>Object.keys(SET_DEF).some(k=>setCur[k]!==setSaved[k]);
function setApply(S){look.px=S.px;look.shk=S.shk;look.dith=S.dith;look.line=S.line;look.raw=S.raw;if(look.bl!==S.bl){look.bl=S.bl;for(const M of[P,...foes,...wrecks])if(M)useBlender(M,look.bl)}
 alock=!!S.lk;if(!alock&&foe&&!foe.alive)foe=null;mute=!S.snd;if(AC&&AC.out)AC.out.gain.value=S.vol;BGM.setMix(S.mus??1,S.vol,S.snd);brkS=S.brk;cut=S.cut;
 if(wide!==!!S.wide){wide=!!S.wide;if(!wide)try{screen.orientation?.unlock?.()}catch(e){}else if(full())screen.orientation?.lock?.('landscape').catch(()=>{})}applyLook()}
let cloudSt={user:null,isGhost:false,cloud:null,busy:false,msg:'',authReady:false};
const cloudAPI=initCloudSave(st=>{cloudSt=st;if(typeof setOpen=='function'&&setOpen())setDraw();titleCloudDraw()});
const cloudTime=ms=>{if(!ms)return'尚無';const d=new Date(ms),p=n=>String(n).padStart(2,'0');return`${d.getMonth()+1}/${d.getDate()} ${p(d.getHours())}:${p(d.getMinutes())}`};
function titleCloudDraw(){const el=$('#ldAcc');if(!el)return;const{user,isGhost,cloud,busy,msg}=cloudSt,dis=busy?' disabled':'';
 if(!user){el.innerHTML=`<p>${msg||'雲端存檔（也可直接開始，稍後在設定綁定）'}</p><div class="accb"><button data-a="cl_gh"${dis}>幽靈帳號開始</button><button class="pri" data-a="cl_in"${dis}>Google 登入</button></div>`;return}
 if(isGhost){el.innerHTML=`<p>${ghostLabel(user)}（尚未綁定）${msg?'　'+msg:''}</p><div class="accb"><button class="pri" data-a="cl_bind"${dis}>綁定 Google</button><button data-a="cl_out"${dis}>切換／登出</button></div>`;return}
 const nm=user.displayName||user.email||'Google 帳號',sum=cloud?`｜雲端 ${cloudTime(cloud.updatedAt)}`:'';
 el.innerHTML=`<p>已登入：${nm}${sum}${msg?'<br>'+msg:''}</p><div class="accb">${cloud?`<button data-a="cl_dn"${dis}>從雲端還原</button>`:''}<button data-a="cl_out"${dis}>登出</button></div>`}
$('#ldAcc')?.addEventListener('click',e=>{const t=e.target.closest('button');if(!t)return;const a=t.dataset.a;
 if(a=='cl_gh')cloudAPI.loginGhost();else if(a=='cl_in')cloudAPI.login();else if(a=='cl_bind')cloudAPI.bindGoogle();else if(a=='cl_dn')cloudAPI.download();else if(a=='cl_out')cloudAPI.logout()});
function cloudHTML(){const{user,isGhost,cloud,busy,msg}=cloudSt;const dis=busy?' disabled':'';
 if(!user)return`<h3>雲端存檔與帳號</h3><div class="sr"><p>尚未登入<small>可先建立「幽靈帳號」立即同步進度，或直接登入 Google 帳號跨裝置遊玩。${msg?`<br>${msg}`:''}</small></p><div><button data-a="cl_gh"${dis}>建立幽靈帳號</button><button data-a="cl_in"${dis}>Google 登入</button></div></div>`;
 const sum=cloud?`雲端備份：${cloudTime(cloud.updatedAt)}｜擊毀 ${cloud.total||0}｜功勳 ${cloud.xp||0}｜通關 ${cloud.clearCount||0}`:'雲端尚無存檔';
 if(isGhost)return`<h3>雲端存檔與帳號</h3><div class="sr"><p>${ghostLabel(user)}（未綁定 Google）<small>${sum}<br>建議綁定 Google，換手機或清除瀏覽器資料後仍可保留進度。${msg?`<br>${msg}`:''}</small></p><div><button data-a="cl_bind"${dis}>綁定 Google</button><button data-a="cl_up"${dis}>上傳至雲端</button><button data-a="cl_dn"${dis}${cloud?'':' disabled'}>從雲端還原</button><button data-a="cl_out"${dis}>登出</button></div></div>`;
 return`<h3>雲端存檔與帳號</h3><div class="sr"><p>${user.displayName||user.email||'已登入'}<small>${sum}${msg?`<br>${msg}`:''}</small></p><div><button data-a="cl_up"${dis}>上傳至雲端</button><button data-a="cl_dn"${dis}${cloud?'':' disabled'}>從雲端還原</button><button data-a="cl_out"${dis}>登出</button></div></div>`}
function setDraw(){const b=$('#setb');let h=cloudHTML();for(const[t,rows]of SETS){h+=`<h3>${t}</h3>`;for(const r of rows){if(r.touch&&!coarse)continue;
  h+=`<div class="sr"><p>${r.n}${r.d?`<small>${r.d}</small>`:''}</p><div>`+(r.act?`<button data-a="${r.k}">${r.k=='fs'?(full()?'離開全螢幕':'進入全螢幕'):'打開百科'}</button>`:r.o.map(([v,n],i)=>`<button data-k="${r.k}" data-i="${i}" aria-pressed="${setCur[r.k]===v}">${n}</button>`).join(''))+'</div></div>'}}
 b.innerHTML=h+'<p class="help">單指拖曳轉鏡頭，雙指縮放，點敵機或右上圖示鎖定部位。調整會馬上套用，按「儲存」才會記住；在戰場打開設定時戰鬥暫停。</p>';
 const d=setDirty();$('#setsv').disabled=!d;$('#setd').textContent=d?'有未儲存的變更':'已儲存';$('#setd').classList.toggle('dirty',d)}
$('#setb').addEventListener('click',e=>{const t=e.target.closest('button');if(!t)return;
 if(t.dataset.a=='cl_gh'){cloudAPI.loginGhost();return}if(t.dataset.a=='cl_bind'){cloudAPI.bindGoogle();return}
 if(t.dataset.a=='cl_in'){cloudAPI.login();return}if(t.dataset.a=='cl_out'){cloudAPI.logout();return}if(t.dataset.a=='cl_up'){cloudAPI.upload();return}if(t.dataset.a=='cl_dn'){cloudAPI.download();return}
 if(t.dataset.a=='fs'){goFull(!full());return}if(t.dataset.a=='who'){setClose(false,()=>stage(true,'e'));return}
 const r=SETS.flatMap(x=>x[1]).find(r=>r.k==t.dataset.k);setCur[r.k]=r.o[+t.dataset.i][0];setApply(setCur);if(r.k=='brk'){audio();sp=null;playS(brkS,1)}setDraw()});
const setOpen=()=>!$('#pan').hidden;
function openSet(){$('#layoutLaunch').hidden=!!show;$('#layoutLaunch').textContent=MP.field?'編輯配置（連線不中斷）':'編輯按鍵配置';setCur={...setSaved};$('#setq').hidden=true;$('#pan').hidden=false;$('#set').setAttribute('aria-expanded',true);inp.can=inp.gat=false;for(const k in keys)keys[k]=0;setDraw();$('#setb').scrollTop=0}
function setSave(){setSaved={...setCur};try{localStorage.setItem('abendrot-set',JSON.stringify(setSaved));localStorage.setItem('abendrot-wide',setSaved.wide);localStorage.setItem('abendrot-cut',setSaved.cut);localStorage.setItem('abendrot-brk',setSaved.brk)}catch(e){}setDraw()}
let setNext=null;
function setClose(force,then){if(!setOpen()){then&&then();return}if(setDirty()&&!force){setNext=then||null;$('#setq').hidden=false;return}
 if(setDirty()){setCur={...setSaved};setApply(setCur)}$('#setq').hidden=true;$('#pan').hidden=true;$('#set').setAttribute('aria-expanded',false);then&&then()}
$('#setsv').onclick=setSave;$('#setx').onclick=()=>setClose();$('#setdf').onclick=()=>{setCur={...SET_DEF};setApply(setCur);setDraw()};
$('#setq1').onclick=()=>{setSave();const n=setNext;setNext=null;setClose(true,n)};$('#setq2').onclick=()=>{const n=setNext;setNext=null;setClose(true,n)};$('#setq3').onclick=()=>{setNext=null;$('#setq').hidden=true};
addEventListener('keydown',e=>{if(e.code=='Escape'&&setOpen()){if(!$('#setq').hidden)$('#setq').hidden=true;else setClose()}});
setApply(setSaved);
const drop=M=>{if(M)scene.remove(M.root,M.legsG)};
const TY=[[PAL.slate,'Totengräber Ausf.A',''],[PAL.rust,'Totengräber Ausf.B',''],[PAL.moss,'Bestatter','u'],[PAL.slate,'Grabwächter','t'],[PAL.rust,'Totenglocke','a'],[PAL.conc,'MG-Bunker','g'],[PAL.rust,'Totengräber Ausf.C','',{msl:1}],[PAL.slate,'Grabwächter Ausf.R','t',{msl:1}],[PAL.moss,'Fallbeil','h'],[PAL.slate,'Pak 88','k'],[PAL.slate,'Flakvierling','q'],[PAL.moss,'Totengräber Ausf.D','',{how:1}],[PAL.moss,'Späher','s'],[PAL.tan,'Igel','z'],[PAL.slate,'Dirigent','c'],[PAL.slate,'Hornisse','v'],[PAL.moss,'Dreizack','w'],[PAL.rust,'Mücke','d'],[PAL.slate,'Geier','b'],[PAL.moss,'Spinne','n'],[PAL.slate,'Panzerlok','r',{sub:'L'}],[PAL.slate,'Geschützwagen','r',{sub:'G'}],[PAL.slate,'Raketenwagen','r',{sub:'M'}],[PAL.slate,'Flakwagen','r',{sub:'F'}],[PAL.conc,'Treibstofflager','y'],[PAL.conc,'Raketensilo','o'],[PAL.slate,'Radarstation','j'],[PAL.slate,'Götterdämmerung','i'],[PAL.conc,'Flugzeughalle','y',{sub:'H'}],[PAL.conc,'Gefechtsstand','y',{sub:'L'}],
 // 30～49：接管火砲與工事（emplace.js，kind 'e'），用 EI('id') 取序號
 [PAL.conc,'Kasematte R677','e',{id:'c677'}],[PAL.conc,'Kasematte H669','e',{id:'h669'}],[PAL.conc,'Kasematte R667','e',{id:'r667'}],[PAL.conc,'Tobruk MG','e',{id:'tbmg'}],[PAL.conc,'Tobruk Granatwerfer','e',{id:'tbmo'}],[PAL.conc,'Tobruk R35','e',{id:'tbr35'}],[PAL.conc,'MG-Stand','e',{id:'fmg'}],[PAL.conc,'Granatwerfer 34','e',{id:'gw34'}],[PAL.conc,'B-Stelle','e',{id:'ost'}],[PAL.conc,'Kuestenbatterie M272','e',{id:'m272'}],[PAL.conc,'Leitstand Batterie','e',{id:'fcp'}],[PAL.conc,'Pak 43','e',{id:'pak43'}],[PAL.conc,'Pak 40','e',{id:'pak40'}],[PAL.conc,'Nebelwerfer 41','e',{id:'nw41'}],[PAL.conc,'Flakvierling 38','e',{id:'fv38'}],[PAL.conc,'Flak 36 Opel','e',{id:'opel'}],[PAL.conc,'Flak 36 8,8','e',{id:'flak88'}],[PAL.conc,'leFH 18','e',{id:'lefh'}],[PAL.conc,'sFH 18','e',{id:'sfh'}],[PAL.conc,'Stromaggregat','e',{id:'battgen'}],
 // 50～：等級一機動部隊（mobile.js，kind 'm'），用 MI('id') 取序號
 ...Object.keys(MOB).map(id=>[PAL.slate,MOB[id].n.split(' ')[0],'m',{id}])];
const EI=id=>TY.findIndex(t=>t[2]=='e'&&t[3]&&t[3].id==id),MI=id=>TY.findIndex(t=>t[2]=='m'&&t[3].id==id);
// 接管火砲與工事（等級一）也放進百科：零件、部位效果照 emplace.js 的 EMP 自動產生
{const RD={hull:'結構本體（混凝土外殼、覆土或砲架底座）。很耐打，要拔掉它通常是打裡面的機構。',gun:'武器本身。打掉就失去戰鬥能力。',tur:'方向機構：伺服馬達接原本的齒弧。打掉就不能轉向，只能打原本對著的方向。',brain:'裝甲控制櫃，整座的大腦。打掉整座停擺。',eye:'紅色鏡片的觀測鏡或測距儀。打掉後散布變大約 3 倍。',pow:'發電機或蓄電池。打掉後只剩液壓蓄壓器裡的存量，再打幾發就停。',feed:'供彈機構。打掉後裝填慢約 2.5 倍。',key:'關鍵機構。打掉就整座失效。',deco:'附屬物，會擋子彈，打掉沒有額外效果。'},
 MD={gun:'直射',mg:'機槍掃射',mort:'迫擊砲曲射（谷口預先標定）',rock:'火箭齊射',coast:'海岸砲曲射（靠射擊指揮所才準）',auto:'速射',obs:'觀測與指揮',how:'榴彈砲（由觀測所指揮）'};
 for(const id in EMP)if(EI(id)>=0){const S=EMP[id],w='x_'+id,nm=TY[EI(id)][1],d='接管兵器：'+S.n+'。射擊方式：'+MD[S.mode]+(S.rng?'，射程約 '+S.rng+' 公尺':'')+(S.arc!=null?'，射界左右各約 '+Math.round(S.arc*57)+' 度':'')+'。';
  WHO[w]=[nm,nm+'（'+S.cat+'）',()=>emplace(scene,PAL.conc,'',id),w,'x'];GEN[w]=1;WTYP[w]='fix';ROLEW[w]='陣地設施';
  PT[w]=[['all','整座',null,d,d],...S.P.map(([k,l,hp,ar,r])=>[k,l,M=>M.parts[k]?M.parts[k].meshes:[],RD[r],RD[r]]),['hull',S.n.length>8?'結構本體':S.n,M=>M.parts.hull.meshes,RD.hull,RD.hull]]}}
// 等級一機動部隊也放進百科：部位說明直接用模型檢視頁的說明（vmodels.js 的 INFO）
{const RD={gun:'武器本身。打掉就失去戰鬥能力。',tur:'砲塔。打穿常會引爆裡面的彈藥。',eye:'感測器。打掉後散布變大約 3 倍。',feed:'供彈機構。打掉後裝填慢約 2.5 倍。',key:'觀測關鍵機構。打掉就報不出座標。',eng:'動力源。打掉會起火、開不動，可能延遲殉爆。',trk:'行走機構。打斷就原地趴窩。',plate:'薄裙板，打掉後側面更好打。',ammo:'彈藥。打中會殉爆。',mg:'近距離自衛機槍。',deco:'附屬物，會擋子彈。',hull:'主體。耐久歸零就擊毀。'},
 MD={gun:'直射',auto:'速射',mg:'機槍掃射',mort:'迫擊砲曲射',rock:'重型火箭齊射',flame:'火焰噴射',obs:'觀測與報座標'},MV={trk:'履帶',whl:'輪型',amph:'水陸兩用',air:'飛機',heli:'直升機',rail:'鐵道'};
 for(const id in MOB){const S=MOB[id],w='x_m_'+id,md=MODELS.find(m=>m.id==id),r=md.build(new T.Group(),()=>new T.Object3D(),PAL),IN={};for(const[k,,tx]of r.INFO)IN[k]=tx;const nm=S.n.split(' ')[0];
  const ds=(ks,rl)=>{for(const q of ks)if(IN[q])return IN[q];return RD[rl]},hk=S.P.reduce((o,x)=>(x[5]||[x[0]]).forEach(q=>o.add(q))||o,new Set()),hd=Object.keys(IN).find(k=>!hk.has(k)&&k!='rail')||'';
  const d=S.n+'：'+MV[S.mv]+'，'+MD[S.mode]+(S.rng?'，射程約 '+S.rng+' 公尺':'')+'。';
  WHO[w]=[nm,S.n+'（'+S.cat+'）',()=>{const M=vehicle(scene,PAL.slate,'',id);if(M.air){M.bodyH=0;M.body.position.y=0}return M},w,'x'];GEN[w]=1;WTYP[w]=S.mv=='air'||S.mv=='heli'?'air':S.mv=='rail'?'rail':'veh';ROLEW[w]={as:'突擊',fs:'火力支援',hu:'獵殺',sc:'偵察',zg:'雜魚',sn:'伏擊狙擊',ar:'空中襲擊'}[S.role];
  PT[w]=[['all','整台',null,d,d],...S.P.map(([k,l,,,rl,ks])=>{const x=ds(ks||[k],rl);return[k,l,M=>M.parts[k]?M.parts[k].meshes:[],x,x]}),['hull',S.H[0],M=>M.parts.hull.meshes,IN[hd]||RD.hull,IN[hd]||RD.hull]]}}
// 機動單位職能：as 突擊（正面壓上）、fs 火力支援（保持距離）、hu 獵殺（高速繞側翼，交給快的單位）、sn 伏擊狙擊（遠距離停車打）、sc 偵察、cm 指揮；陣地設施不填
const ROLE_T=['as','as','hu','as','','','fs','as','sn','','','fs','sc','zg','cm','ar','fs','zg','ar','zg','','','','','','','','bs'],ROLEN={bs:'最終頭目',ar:'空中襲擊',as:'突擊',fs:'火力支援',hu:'獵殺',sc:'偵察',cm:'指揮',zg:'雜魚',sn:'伏擊狙擊'};
// 各職能交戰距離（公尺）：太遠就靠近、太近就後退
function roleRng(M){const r=M.role;if(M.rr&&!(M.grp&&M.grp.broken))return M.rr;if(M.grp&&M.grp.broken)return r=='sn'?[18,30]:M.kind=='t'?[8,16]:[5,10];return r=='bs'?[30,52]:r=='sn'?[40,64]:r=='fs'?(M.kind=='u'?[19,27]:[34,55]):r=='sc'?[40,58]:r=='cm'?[30,46]:M.kind=='n'?[8,14]:M.kind=='t'?(M.big?[30,48]:[18,30]):[10,17]}
// 職能移動目標：回傳 [目標x, 目標z, 前進(1)/後退(-1)/停(0), 面向角]
function roleGoal(M,d,to){const GR=M.grp;if(M.det)return[M.det.x,M.det.z,1,Math.atan2(M.det.x-M.pos.x,M.det.z-M.pos.z)];if(GR.rout>0)return[M.pos.x*2-P.pos.x,M.pos.z*2-P.pos.z,1,Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)];
 // 誘餌：邊打邊退到圈套位置，退到了、被追上（12 公尺內）或退了 50 秒，才回頭正常交戰
 if(GR.lure&&!GR.lured){const t=G.uTime.value;GR.lt0??=t;const tx=GR.lure.to[0]+M.slot*5,tz=GR.lure.to[1],dg=Math.hypot(tx-M.pos.x,tz-M.pos.z);if(dg<6||d<12||t-GR.lt0>70)GR.lured=1;else return[tx,tz,1,Math.atan2(tx-M.pos.x,tz-M.pos.z)]}
 if(M.role=='hu'&&d>10&&!GR.broken){const ah=Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z),af=P.yaw+M.fl*1.8,df=wrap(af-ah),a=Math.abs(df)>.8?ah+Math.sign(df)*.8:af,R=Math.abs(df)>.8?Math.max(26,Math.min(d,40)):24,fx_=P.pos.x+Math.sin(a)*R,fz_=P.pos.z+Math.cos(a)*R,gd=Math.hypot(fx_-M.pos.x,fz_-M.pos.z);
  if(gd>5){if(!M.flk){M.flk=1;label(wp(M.parts.hull),'側翼包抄','r')}return[fx_,fz_,1,Math.atan2(fx_-M.pos.x,fz_-M.pos.z)]}M.flk=0;return[P.pos.x,P.pos.z,0,to]}
 const[a,b]=roleRng(M);return[P.pos.x,P.pos.z,d>b?1:d<a?-1:0,to]}
/* ---- free aim: drag to turn and to set the range, the guns fire at the screen centre ---- */
let free=false,aimD=40,frP=-.14;const aimPt=v(),aimRay=new T.Raycaster();
// 主人 2026-12-18：解除自由瞄準時不要跳成鳥瞰，俯角回到進入前的樣子，鏡頭從自由瞄準的位置平滑過渡回去（約 0.6 秒）
let frB=0,frPO=0,shSide=1,shCur=1,skyHide=false;const frP0=v(),frQ0=new T.Quaternion();
function swapShoulder(){shSide=-shSide;const b=$('#shb');if(b)b.textContent=(shSide>0?'右肩':'左肩')+' ⇄'}
function setFree(on){if(!on)releaseMouse();const was=free;free=on;$('#fa').textContent=free?'返回':'自由';$('#fa').setAttribute('aria-pressed',free);$('#xh').hidden=!free;const sb=$('#shb');if(sb){sb.hidden=!free||fpv;sb.textContent=(shSide>0?'右肩':'左肩')+' ⇄'}if(free&&!was){frPO=pitchO;orb=wrap(cyaw+orb);cyaw=0;pitchO=0;shCur=shSide}if(!free&&was&&!fpv){pitchO=frPO;frP0.copy(cam.position);frQ0.copy(cam.quaternion);frB=1;if(skyHide){skyHide=false;fpvBody()}}}
const armRocketSpread=1.3;
const spreadMuzzle=v();
function updateSpreadRing(){
 const slots=P.slots, left=mouseFire[1]||$('#bg').classList.contains('on')||keys.KeyK||keys.ShiftLeft||inp.gat||slots[1].want>0;
 const usable=S=>P.parts[S.key].alive&&(S.w=='can'?S.am[P.at]:S.ammo)>0;
 const preferred=slots[left?1:0], S=usable(preferred)?preferred:slots.find(usable);
 const ring=$('#xh i');
 ring.hidden=!S||!P.alive;
 if(ring.hidden)return;
 const depth=Math.max(cam.near,cam.position.distanceTo(aimPt));
 let radius;
 if(S.w=='rkt')radius=Math.SQRT2*armRocketSpread;
 else{
  const spread=S.w=='can'?canStat(S).sp:LD.gat.sp*LD.gatSp[S.side];
  radius=Math.sqrt(3)*spread*S.muz.getWorldPosition(spreadMuzzle).distanceTo(aimPt);
 }
 const pixels=radius*VH()*cam.projectionMatrix.elements[5]/(2*depth);
 $('#xh').style.setProperty('--spread-radius',Math.max(3,pixels).toFixed(2)+'px');
}
function camFree(dt){const a=cyaw+orb,f=v(Math.sin(a),0,Math.cos(a)),rt=v(-Math.cos(a),0,Math.sin(a)),port=cam.aspect<1,dir=v(Math.sin(a)*Math.cos(frP),Math.sin(frP),Math.cos(a)*Math.cos(frP));
 shCur+=(shSide-shCur)*Math.min(1,dt*10);const highK=clamp((frP-.2)/.35,0,1),side=shCur*((port?2.6:3.2)+highK*.8)*Math.max(.75,zoom);
 const back=(port?14:12)*zoom,up=((port?7.8:7.0)-highK*2.2)*zoom;shake*=look.shk===0?0:Math.exp(-dt*8);
 cam.position.set(P.pos.x-f.x*back+rt.x*side,P.pos.y+up,P.pos.z-f.z*back+rt.z*side);cam.position.y=Math.max(cam.position.y,height(cam.position.x,cam.position.z)+1.2);camT.copy(P.pos).addScaledVector(f,12);cam.lookAt(cam.position.clone().addScaledVector(dir,60));cam.position.x+=rand(-shake,shake);cam.position.y+=rand(-shake,shake);cam.updateMatrixWorld();
 const needHide=frP>.35&&P.alive;if(needHide!==skyHide){skyHide=needHide;fpvBody()}
 aimRay.set(cam.position,dir);aimRay.far=200;const ms=[...props.filter(p=>p.mesh.visible&&p.kind!='flat').map(p=>p.mesh)];for(const M of[...foes,...wrecks])if(M.root.visible)ms.push(...meshes(M));const h=aimRay.intersectObjects(ms,false)[0];aimPart=h&&h.object.userData.part&&!h.object.userData.part.mech.player?h.object.userData.part:null;
 if(h)aimPt.copy(h.point);else{const o=aimRay.ray.origin,d=aimRay.ray.direction;let t=2;for(;t<200;t+=1.5){const q=o.clone().addScaledVector(d,t);if(q.y<height(q.x,q.z))break}aimPt.copy(o).addScaledVector(d,t)}
 updateSpreadRing();
 $('#xd').textContent=Math.round(aimPt.distanceTo(P.pos))+' 公尺'+(h&&h.object.userData.part&&!h.object.userData.part.mech.player?'　'+h.object.userData.part.label:'')}
// first-person: eye on the cab roof, looks where the camera yaw points; guns aim at the centre of the screen
let fpv=false,fpP=0,assist=false;const ck=$('#ck'),ckx=ck.getContext('2d');
function setFPV(on){fpv=on;$('#fp').textContent=fpv?'第三人稱':'第一人稱';$('#fp').setAttribute('aria-pressed',fpv);setFree(on);document.body.classList.toggle('fpv',on);fpvBody();cam.near=on?.3:2;cam.fov=on?60:46;cam.updateProjectionMatrix();fpP=-.06}
$('#aa').onclick=()=>cycleAT();addEventListener('keydown',e=>{if(e.code=='KeyR'&&!e.repeat&&!e.ctrlKey&&!e.metaKey&&combatControls())cycleAT()});
// aim assist: a target part within ~7 degrees of the crosshair pulls the view onto itself (with lead); gentler while the player is steering
function assistAim(dt,eye){let best=null,bs=.13;const a=cyaw+orb;for(const M of foes){if(!M.alive||!M.root.visible)continue;const dd=M.pos.distanceTo(eye);if(dd>165)continue;for(const k in M.parts){const q=M.parts[k];if(!q.alive)continue;const w=wp(q).addScaledVector(M.vel,dd/62),dx=w.x-eye.x,dz=w.z-eye.z,yw=Math.atan2(dx,dz),pt=Math.atan2(w.y-eye.y,Math.hypot(dx,dz)),sc=Math.hypot(wrap(yw-a),pt-fpP)+(q.main?-.01:0);if(sc<bs){bs=sc;best=[yw,pt]}}}
 if(!best)return false;const k=Math.min(1,dt*(looking?1.6:5));orb+=wrap(best[0]-a)*k;fpP+=(best[1]-fpP)*k;return true}
function cockpit(lock){const W=Math.max(160,Math.round(VW()/3)),H=Math.max(90,Math.round(VH()/3)),x=ckx;if(ck.width!=W)ck.width=W;if(ck.height!=H)ck.height=H;x.clearRect(0,0,W,H);
 const poly=(pts,c)=>{x.fillStyle=c;x.beginPath();pts.forEach(([u,v],i)=>i?x.lineTo(u*W,v*H):x.moveTo(u*W,v*H));x.closePath();x.fill()};
 const D='#211c16',F='#3b3328',HL='#8f8459';
 // slim canopy frame: thin roof bar, narrow slanted pillars, low dash with a small centre hump
 poly([[0,0],[1,0],[1,.05],[.9,.075],[.1,.075],[0,.05]],F);poly([[.1,.075],[.9,.075],[.895,.085],[.105,.085]],D);
 poly([[0,.05],[.1,.075],[.05,.88],[0,.9]],F);poly([[1,.05],[.9,.075],[.95,.88],[1,.9]],F);poly([[.1,.075],[.11,.08],[.06,.875],[.05,.88]],D);poly([[.9,.075],[.89,.08],[.94,.875],[.95,.88]],D);
 poly([[0,.9],[.05,.88],[.3,.87],[.35,.8],[.65,.8],[.7,.87],[.95,.88],[1,.9],[1,1],[0,1]],F);poly([[.05,.88],[.3,.87],[.35,.8],[.65,.8],[.7,.87],[.95,.88],[.95,.888],[.7,.878],[.65,.81],[.35,.81],[.3,.878],[.05,.888]],HL);
 poly([[.355,.815],[.645,.815],[.655,1],[.345,1]],'#16130f');
 x.fillStyle='#16130f';for(let j=Math.round(.92*H);j<H;j++)for(let i=(j&1);i<W;i+=2)if((i<.34*W||i>.66*W)&&(i*7+j*3)%5<2)x.fillRect(i,j,1,1);
 x.fillStyle='#6f6748';for(let i=1;i<14;i++)x.fillRect(Math.round(i/14*W),Math.round(.025*H),1,1);
 for(let i=0;i<8;i++){x.fillStyle=i%2?'#16130f':'#b08a3e';x.fillRect(Math.round((.42+i*.02)*W),Math.round(.79*H),Math.max(1,Math.round(.02*W)),1)}
 if(lock){x.fillStyle='#e7604a';x.fillRect(Math.round(.495*W),Math.round(.805*H),2,2)}}
const WN2={can:'主砲',gat:'機砲',rkt:'火箭'},MSN={how:'曲射砲',msl:'飛彈',rep:'維修',amm:'補彈'};let ckT=0;
function ckDash(){if((ckT=(ckT+1)%6))return;const pp=P.parts,cell=(q,n)=>{if(!q)return'';const f=q.alive?clamp(q.hp/q.max,0,1):0,c=!q.alive?'r':q.lame||f<.5?'y':'g';return`<p class="${c}"><b>${n}</b><i><s style="width:${Math.round(f*100)}%"></s></i></p>`};
 const am=P.slots.map(S=>`<span class="${pp[S.key].alive&&S.ammo>0?'':'r'}">${S.side=='R'?'右':'左'}${wn(S,WN2)} ${pp[S.key].alive?(S.w=='can'?AT[P.at].s+' '+S.am[P.at]:S.ammo):'—'}</span>`).join('')+(P.ms?`<span class="${P.ms.ammo>0?'':'r'}">背${MSN[P.ms.type]} ${P.ms.ammo}</span>`:'');
 $('#ckd').innerHTML=`<div class="am">${am}</div><div class="hp">${cell(pp.hull,'車體')}${cell(pp.plF,'前甲')}${cell(pp.cannon,'右臂')}${cell(pp.gat,'左臂')}${cell(pp.plR,'右甲')}${cell(pp.plL,'左甲')}${cell(pp.legR,'右腿')}${cell(pp.legL,'左腿')}</div>`}
function fpvBody(){if(!P)return;const hide=(fpv||skyHide)&&P.alive;for(const k of['hull','plF','podL','podR','how']){const q=P.parts[k];if(q&&q.alive)for(const m of q.meshes)m.visible=!hide}if(P.pel)P.pel.visible=!hide;P.legsG.visible=!hide}
function camFPV(dt){if(assist&&P.alive)assistAim(dt,cam.position);const a=cyaw+orb,c=Math.cos(fpP),d=v(Math.sin(a)*c,Math.sin(fpP),Math.cos(a)*c),b=P.body.getWorldPosition(v());shake*=look.shk===0?0:Math.exp(-dt*8);
 const bob=Math.sin(performance.now()*.009)*.05*Math.min(1,P.vel.length()/5);cam.position.set(b.x+Math.sin(a)*.9,b.y+1.55+bob,b.z+Math.cos(a)*.9);camT.copy(cam.position).addScaledVector(d,30);cam.lookAt(camT);cam.position.x+=rand(-shake,shake)*.3;cam.position.y+=rand(-shake,shake)*.3;cam.updateMatrixWorld();
 aimRay.set(cam.position,d);aimRay.near=1.5;aimRay.far=170;const ms=[...props.filter(p=>p.mesh.visible&&p.kind!='flat').map(p=>p.mesh)];for(const M of[...foes,...wrecks])if(M.root.visible)ms.push(...meshes(M));const h=aimRay.intersectObjects(ms,false)[0];aimRay.near=0;aimPart=h&&h.object.userData.part&&!h.object.userData.part.mech.player?h.object.userData.part:null;
 if(h)aimPt.copy(h.point);else{let t=2;for(;t<170;t+=1.5){const q=cam.position.clone().addScaledVector(d,t);if(q.y<height(q.x,q.z))break}aimPt.copy(cam.position).addScaledVector(d,t)}
 $('#xd').textContent=Math.round(aimPt.distanceTo(P.pos))+' 公尺'+(aimPart?'　'+aimPart.label:'');cockpit(!!aimPart);ckDash();$('#ckh').textContent='方位 '+String(Math.round(((-a*180/PI)%360+360)%360)).padStart(3,'0')+'　俯仰 '+Math.round(fpP*180/PI)+'°'}
// 第一人稱已依主人要求拿掉（按鈕與 V 鍵停用）
$('#fa').onclick=e=>{if(fpv)setFPV(false);else setFree(!free);if(free&&e?.isTrusted&&(e.pointerType==='mouse'||matchMedia('(hover:hover)').matches))captureMouse()};if($('#shb'))$('#shb').onclick=()=>swapShoulder();addEventListener('keydown',e=>{if(e.repeat||!combatControls()||e.ctrlKey||e.altKey||e.metaKey)return;if(e.code=='KeyF'){setFree(!free);if(free)captureMouse()}if(e.code=='KeyC'&&free&&!fpv)swapShoulder()});
/* ---- world: patrols, base, exploration ---- */
// u: route waypoints; t: unit types (index into TY)
let PATROLS=[];
let groups=[];
// 敵人耐久（主人 2026-12-17「調回最一開始 1v1 那樣」）：最初版本玩家主砲傷害 72、爆擊 22%，打掘墓者車體 620 平均要 7.5 發；
// 現在主砲 88、爆擊 12%，所以所有敵方部位 ×1.15，並拿掉「車體剩 35% 以下被擊穿有 22% 直接擊毀」，命中幾發才倒回到最初的手感
const HPK=1.15;
// 各型射程（公尺）：[主砲, 飛彈或火箭, 背掛榴彈砲]；主人 2026-12-17「每一隻射程都要做出差異性」
const RNG={'':[50],'+m':[50,80],'+h':[50,0,120],u:[0,65],t:[70],'t+m':[70,90],h:[110]};
// 小隊出場條件：only＝只在指定任務出現（字串或陣列）；solo 任務（終焉）只出現指定給它的小隊
const grpOn=g=>{const o=g.only&&[].concat(g.only);return msn.solo?!!o&&o.includes(msn.id):!o||o.includes(msn.id)};
function spawnAll(){for(const M of foes)drop(M);foes=[];groups=PATROLS.filter(grpIn(mapK)).map(mkGroup);const dead=SEC[mapK];if(dead)for(const M of[...foes])if(dead.has(M.sid)){drop(M);foes.splice(foes.indexOf(M),1)}}
// 一個小隊出場（var＝這次出擊隨機選一種配置，raid＝空襲機隊這類中途加入的小隊）
function mkGroup(g,gi){if(g.var)g={...g,...g.var[thPick(mapK,g.n,()=>Math.random()*g.var.length|0)]};const GR={...g,i:gi,state:'patrol',wi:0,calm:0};if(g.train){GR.tr={s:RLEN*.42,dir:1,v:0};GR.cars=[]}g.t.forEach((ti,j)=>{const ty=TY[ti],[x,z]=g.p?g.p[j]:g.r[0],o=g.p?0:j;const M=ty[2]=='i'?goetter(scene,ty[0],ty[1]):ty[2]=='o'?silo(scene,ty[0],ty[1]):ty[2]=='j'?radar(scene,ty[0],ty[1]):ty[2]=='r'?zugCar(scene,ty[0],ty[1],ty[3].sub):ty[2]=='y'?(ty[3]&&ty[3].sub=='H'?hangar(scene,ty[0],ty[1]):ty[3]&&ty[3].sub=='L'?leitstand(scene,ty[0],ty[1]):depot(scene,ty[0],ty[1])):ty[2]=='n'?spinne(scene,ty[0],ty[1]):ty[2]=='b'?geier(scene,ty[0],ty[1]):ty[2]=='d'?muecke(scene,ty[0],ty[1]):ty[2]=='w'?dreizack(scene,ty[0],ty[1]):ty[2]=='v'?hornisse(scene,ty[0],ty[1]):ty[2]=='c'?dirigent(scene,ty[0],ty[1]):ty[2]=='z'?igel(scene,ty[0],ty[1]):ty[2]=='s'?spaeher(scene,ty[0],ty[1]):ty[2]=='q'?quadAA(scene,ty[0],ty[1]):ty[2]=='h'?destroyer(scene,ty[0],ty[1]):ty[2]=='k'?atgun(scene,ty[0],ty[1]):ty[2]=='t'?tank(scene,ty[0],ty[1],ty[3]):ty[2]=='a'?artillery(scene,ty[0],ty[1]):ty[2]=='g'?bunker(scene,ty[0],ty[1]):ty[2]=='e'?emplace(scene,ty[0],ty[1],ty[3].id,g.y?g.y[j]:0):ty[2]=='m'?vehicle(scene,ty[0],ty[1],ty[3].id):enemy(scene,ty[0],ty[1],ty[2],ty[3]);eyes(M);useBlender(M,look.bl);{const zz='zdn'.includes(ty[2])&&ty[2]||M.fod;setup(M,zz?x+(j%4)*2.4:x-o*7,zz?z+(j>>2)*2.4:z-o*5,g.y?g.y[j]:ty[2]=='a'||ty[2]=='g'||ty[2]=='k'?-PI/2:0)}for(const k in M.parts){const p=M.parts[k];p.max=p.hp=Math.round(p.max*HPK)}const R0=RNG[ty[2]+(ty[3]&&ty[3].msl?'+m':ty[3]&&ty[3].how?'+h':'')]||RNG[ty[2]];if(R0){M.rng=R0[0];M.prng=R0[1];M.hrng=R0[2]}
  Object.assign(M,{sid:gi+':'+j,role:ty[2]=='m'?MOB[ty[3].id].role:ROLE_T[ti]||'',fl:j%2?-1:1,mobile:(!'agkqyoje'.includes(ty[2])||!ty[2])&&!(ty[2]=='m'&&MOB[ty[3].id].stat),bt:0,cd:ty[2]=='a'?4:ty[2]?5:3,mcd:4,dir:1,dT:4,grp:GR,slot:j,rr:ty[2]=='m'?MOB[ty[3].id].rr:null,see:ty[2]=='m'?MOB[ty[3].id].see:ty[2]=='i'?120:ty[2]=='o'?0:ty[2]=='j'?120:ty[2]=='y'?0:ty[2]=='r'?110:ty[2]=='n'?42:ty[2]=='b'?110:ty[2]=='d'?55:ty[2]=='w'?70:ty[2]=='v'?85:ty[2]=='c'?70:ty[2]=='z'?45:ty[2]=='s'?75:ty[2]=='q'?65:ty[2]=='k'?60:M.big?72:ty[2]=='g'?50:ty[2]=='a'?55:ty[2]=='u'?40:32});foes.push(M);reg(M);if(M.role=='cm')GR.cmdr=M;if(GR.cars){M.off=j*10.2;GR.cars.push(M)}if('yoji'.includes(ty[2])&&ty[2]||ty[3]&&'LM'.includes(ty[3].sub)||g.goal)M.goal=1});if(GR.tr)trainStep(GR,0);return GR}
function alert(M,why){const GR=M.grp;if(!GR||GR.state=='fight')return;GR.state='fight';GR.calm=0;if(GR.amb){GR.sprung=1;banner('中了埋伏！'+GR.n+'開火');shake=Math.max(shake,.2)}for(const X of foes)if(X.grp===GR&&X.alive){label(wp(X.parts.hull),X.role=='sn'||GR.amb?'伏擊':GR.lure?'後撤':'發現目標',GR.lure?'y':'r');if(X.role=='sn'&&X.cd>1.6)X.cd=1.6}
 // 交戰的小隊會呼叫附近所有小隊：越近越快趕到（主人 2026-12-17：旁邊的小隊不能裝沒看到）
 for(const o of groups){if(o===GR||o.state=='fight'||o.fixed||o.amb)continue;const ds=foes.filter(X=>X.grp===o&&X.alive).map(X=>X.pos.distanceTo(M.pos));if(!ds.length)continue;const dm=Math.min(...ds);if(dm<60/c3K)setTimeout(()=>join(o,GR),(1200+dm*40)*c3K)}
 if(!foe||!foe.alive)retarget(true)}
function join(o,GR){if(over||o.state=='fight'||!P.alive||safe())return;o.state='fight';o.calm=0;o.help=1;for(const X of foes)if(X.grp===o&&X.alive)label(wp(X.parts.hull),'趕來支援','y');banner(o.n+'趕來支援'+GR.n)}
function patrol(M,dt){if('ryoj'.includes(M.kind)&&M.kind){if(M.kind=='j'&&M.parts.ant.alive)M.antG.rotation.y+=dt*.6;return}const GR=M.grp,r=GR.r,w=r[GR.wi%r.length],lead=foes.find(X=>X.grp===GR);if(M.kind=='b'){const t=G.uTime.value*.25+M.obj;fly(M,dt,w[0]+Math.sin(t)*45,w[1]+Math.cos(t)*45,32,22);if(M===lead&&Math.hypot(w[0]-M.pos.x,w[1]-M.pos.z)<50&&Math.random()<dt*.05)GR.wi++;return}if(M.kind=='m'&&mobIdle(M,dt))return;const zz='zdn'.includes(M.kind)&&!!M.kind||M.fod,ox=zz?(M.slot%4)*2.2:M.slot*-6,oz=zz?(M.slot>>2)*2.2:M.slot*-4;const tx=M.det?M.det.x:w[0]+ox,tz=M.det?M.det.z:w[1]+oz,dx=tx-M.pos.x,dz=tz-M.pos.z,d=Math.hypot(dx,dz);
 if(M===lead&&d<4&&!M.det)GR.wi++;if(M.air)(M.kind=='d'?props4:rotor)(M,dt);const sp=(M.air?7:M.lost?.8:1.5)*(M.hover?1.15:M.amph?1:1-.4*swamp(M.pos.x,M.pos.z));X.set(dx/d*sp,0,dz/d*sp);if(d<2)X.set(0,0,0);if(M.kind=='t'||M.trk){const hd=Math.atan2(dx,dz);M.yaw=turn(M.yaw,hd,.5*dt);const f=d<2?0:sp*1.5*Math.max(0,Math.cos(wrap(hd-M.yaw)));X.set(Math.sin(M.yaw)*f,0,Math.cos(M.yaw)*f)}M.vel.lerp(X,Math.min(1,dt*2));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;
 if(M.vel.length()>.3&&M.kind!='t'&&!M.trk)M.yaw=turn(M.yaw,Math.atan2(M.vel.x,M.vel.z),.6*dt);M.ty=turn(M.ty,M.yaw,.8*dt);M.pitch*=Math.exp(-dt);if(M.whlG)M.whlG.rotation.x+=M.vel.length()*dt/.58}
// 主人 2026-12-18：自動瞄準要能解除（按「解除鎖定」）、自動鎖定保留為預設。alock 關時不自己抓目標，目標被擊毀、跑出 140 公尺或看不到就解除
function retarget(force){if(!alock){if(foe&&(!foe.alive||!foe.root.visible||foe.pos.distanceTo(P.pos)>=140)){foe=null;tgt='hull';dia()}return}if(!force&&foe&&foe.alive&&foe.pos.distanceTo(P.pos)<140)return;const c=foes.filter(M=>M.alive&&M.root.visible&&M.pos.distanceTo(P.pos)<100&&(M.grp.state=='fight'||M.pos.distanceTo(P.pos)<70)).sort((a,b)=>aimScore(a)-aimScore(b));
 const n=c[0]||null;if(n!==foe){foe=n;tgt='hull';dia()}}
// 鎖定優先：鏡頭正前方（偏離角度小）優先，其次才看距離；鏡頭外的敵人排在最後
function aimScore(M){const d=M.pos.distanceTo(P.pos),off=Math.abs(wrap(Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)-(cyaw+orb)));return off*90+d*.35+(off>.75?400:0)}
function lockCand(){return foes.filter(M=>M.alive&&M.root.visible&&M.pos.distanceTo(P.pos)<120).sort((a,b)=>aimScore(a)-aimScore(b))}
// 鎖定鍵（主人 2026-12-18 定）：預設自動鎖定；按「解除鎖定」放開並關掉自動鎖定，按「鎖定」再打開（立刻鎖住鏡頭正前方最優先的敵人）
function toggleLock(){if(!P||!P.alive)return;if(foe||alock){alock=false;foe=null;tgt='hull';dia();return}alock=true;const c=lockCand();if(!c.length){dia();return}foe=c[0];tgt='hull';dia()}
function nextTarget(){const c=foes.filter(M=>M.alive&&M.root.visible&&M.pos.distanceTo(P.pos)<120).sort((a,b)=>aimScore(a)-aimScore(b));if(!c.length)return;foe=c[(c.indexOf(foe)+1)%c.length];tgt='hull';dia()}
// map: 64x64 explored cells over 240 m; terrain picture drawn once
let HALF=180,MW=370;const MC=96,seen=new Uint8Array(MC*MC);
const mbg=document.createElement('canvas');mbg.width=mbg.height=MC*2;
// 小地圖底圖：每張地圖各自的配色（灰燼平原：黃土、泥沼、道路；樹籬區：田地拼布、低窪小路、河），再畫上房屋與樹籬
const mapCol={ash:(x,z)=>{const w=swamp(x,z),h=height(x,z),rd=Math.abs(x*.45+z*.12-5+3*Math.sin(z*.07));let col=[176,156,110];if(rd<1.6)col=[128,102,76];col=col.map((v,k)=>v*(1-w)+[78,74,56][k]*w);return col.map(v=>v*(1+h*.05))},
 beach:(x,z)=>{const u=z-BCH.shore(x),h=height(x,z);if(u<0)return u>-3?[196,204,196]:[70,104,116];if(BCH.draws.some(d=>Math.abs(x-d-3*Math.sin(z*.05))<2.2)&&z>-70)return[124,100,76];if(z<-54)return u>44&&u<62?[150,146,138]:[186,170,124];return[116,136,80].map(v=>v*(1+(h-12)*.02))},
 bocage:(x,z)=>{const h=height(x,z);x+=TER.ox;z+=TER.oz;const cx=Math.floor((x+4*Math.sin(z*.045))/40),cz=Math.floor((z+4*Math.sin(x*.05))/40),hs=((Math.sin(cx*12.9898+cz*78.233)*43758.5453)%1+1)%1;let col=hs<.1?[176,160,104]:hs<.32?[146,126,88]:hs<.5?[136,150,90]:[116,136,80];
  if(Math.min(Math.abs(x-BOC.lx(z)),Math.abs(z-BOC.lz(x)))<2.2)col=[124,100,76];const dr=Math.abs(z-BOC.rz(x));if(dr<3.2)col=[88,112,122];else if(dr<6)col=[96,110,80];return col.map(v=>v*(1+h*.03))}};
mapCol.l1=(x,z)=>{const T=L1.TEX;if(!T)return[20,18,15];const X=L1.s*x,i=Math.floor((X+500)/2),j=Math.floor((z+750)/2);if(i<0||j<0||i>=T.W||j>=T.H)return[22,20,16];const o=(j*T.W+i)*4;return[T.a[o],T.a[o+1],T.a[o+2]]};
mapCol.merge=(x,z)=>z<MZ.seam?mapCol.beach(x,z+MZ.bz):mapCol.bocage(x,z);
function buildMbg(){const c=mbg.getContext('2d'),N=MC*2,im=c.createImageData(N,N),f=mapCol[TER.k];for(let j=0;j<N;j++)for(let i=0;i<N;i++){const x=(i+.5)/N*MW-MW/2,z=MW/2-(j+.5)/N*MW,col=f(x,z),o=(j*N+i)*4;im.data.set([col[0],col[1],col[2],255],o)}c.putImageData(im,0,0);
 c.strokeStyle='#2f3a22';c.lineWidth=1.5;for(const p of props)if(p.seg){const[a,b]=m2c(p.seg[0],p.seg[1],N),[e,f2]=m2c(p.seg[2],p.seg[3],N);c.beginPath();c.moveTo(a,b);c.lineTo(e,f2);c.stroke()}
 c.fillStyle='#3a342c';for(const p of props)if(p.r>1.5&&p.kind!='flat'&&!p.seg&&p.kind!='truck'){const[u,q]=m2c(p.x,p.z,N);c.fillRect(u-1.5,q-1.5,3,3)}}
function m2c(x,z,N){return[(x+MW/2)/MW*N,(MW/2-z)/MW*N]}
function reveal(){const R=(40+Math.max(0,P.pos.y)*4)*(has('m3')?1.4:1)*(mod.fc=='ir'?1.2:1)*(P.smkT>G.uTime.value?.7:1),c=MW/MC;let ch=false;for(let j=0;j<MC;j++)for(let i=0;i<MC;i++){const x=(i+.5)*c-MW/2,z=MW/2-(j+.5)*c;if(!seen[j*MC+i]&&Math.hypot(x-P.pos.x,z-P.pos.z)<R){seen[j*MC+i]=1;ch=true}}return ch}
function drawMap(cv,big){const x=cv.getContext('2d'),N=cv.width;x.imageSmoothingEnabled=false;x.drawImage(mbg,0,0,N,N);x.fillStyle='#16130f';const c=N/MC;for(let j=0;j<MC;j++)for(let i=0;i<MC;i++)if(!seen[j*MC+i])x.fillRect(i*c,j*c,Math.ceil(c),Math.ceil(c));
 msnMap(x,N);
 if(big&&MAP.th){x.strokeStyle='#efe6cc22';x.lineWidth=1;x.font=`${Math.round(N/40)}px Px,sans-serif`;x.fillStyle='#efe6cc88';const st=MAP.uni?100:50,H=MW/2;let i=0;for(let g=-Math.floor(H/st)*st;g<=H;g+=st,i++){const[u]=m2c(g,0,N),[,q]=m2c(0,g,N);x.beginPath();x.moveTo(u,0);x.lineTo(u,N);x.stroke();x.beginPath();x.moveTo(0,q);x.lineTo(N,q);x.stroke();x.fillText('ABCDEFGHJKLMN'[i]||'',u+2,N/38);x.fillText(String(i+1),2,q-2)}}
 for(const q of gates){const[u,w]=m2c(q.x,q.z,N),r=Math.max(4,N/30);x.fillStyle='#f0c04c';x.beginPath();x.moveTo(u,w-r);x.lineTo(u+r,w);x.lineTo(u,w+r);x.lineTo(u-r,w);x.fill();x.strokeStyle='#16130f';x.lineWidth=2;x.stroke();x.lineWidth=1;
  if(big){const t=q.n+'→'+MAPS[q.to].sn;x.font=`${Math.round(N/30)}px Px,sans-serif`;const tw=x.measureText(t).width,tu=clamp(u-tw/2,2,N-tw-2),tq=w>N/2?w-r-4:w+r+N/28;x.fillStyle='#16130f';x.fillText(t,tu+1,tq+1);x.fillStyle='#f0c04c';x.fillText(t,tu,tq)}}
 x.fillStyle='#8a8069';for(const W of wrecks){const[u,q]=m2c(W.pos.x,W.pos.z,N);x.fillRect(u-1,q-1,2,2)}
 x.fillStyle='#ff5a44';for(const M of foes)if(M.alive&&(big&&MAP.intel||M.pos.distanceTo(P.pos)<(M.grp.state=='fight'?75:46))){const[u,q]=m2c(M.pos.x,M.pos.z,N);x.fillRect(u-2,q-2,4,4)}
 for(const M of mechs()){const[u,q]=m2c(M.pos.x,M.pos.z,N);x.save();x.translate(u,q);x.rotate(M.yaw);x.fillStyle=M.alive?'#7fb4ff':'#5a6270';x.beginPath();x.moveTo(0,-5);x.lineTo(3.5,4);x.lineTo(-3.5,4);x.fill();x.restore()}
 const[px,pz]=m2c(P.pos.x,P.pos.z,N);x.save();x.translate(px,pz);x.rotate(P.yaw);x.fillStyle='#efe6cc';x.beginPath();x.moveTo(0,-5);x.lineTo(3.5,4);x.lineTo(-3.5,4);x.fill();x.restore();
 if(big){x.fillStyle='#efe6cc';x.font=`${Math.round(N/32)}px Px,sans-serif`;for(const[t,X,Z]of MAP.labels){const i=Math.floor((X+MW/2)/MW*MC),j=Math.floor((MW/2-Z)/MW*MC);if(seen[clamp(j,0,MC-1)*MC+clamp(i,0,MC-1)]){const[u,q]=m2c(X,Z,N);x.fillText(t,u-x.measureText(t).width/2,q)}}}}
// 戰術圖（主人 2026-12-18「地圖點開就是一格一格的戰略圖，標東南西北、各區入口與情報」）：戰區有幾區、各區的相對位置（每次出擊隨機）、入口、各區敵情與區域連動狀態。
// 等級一＝事前偵察完整，敵情正確；等級二起要靠偵察機等指令自己摸索（之後做）
let tac=true;
const supportNames={supply:'空投',recon:'偵察',bomb:'轟炸'}
let ledger=supportLedger(), selection=null, selectedCell=null, orderSeq=0, supportMessage=''
const flights=new Map(), supplies=[], reports=[], fallingBombs=[]
const flightView=$('#flightView')
let watchingFlight=false
flightView.onpointerdown=e=>{
 e.preventDefault();flightView.setPointerCapture(e.pointerId);watchingFlight=true
}
flightView.onpointerup=flightView.onlostpointercapture=flightView.onpointercancel=()=>{watchingFlight=false}
function watchSupport(){
 if(!watchingFlight||mode!=='field'||!flights.size)return
 let nearest=null
 for(const f of flights.values())if(!nearest||f.pl.position.distanceToSquared(P.pos)<nearest.pl.position.distanceToSquared(P.pos))nearest=f
 cam.position.copy(P.pos);cam.position.y+=8
 cam.lookAt(nearest.pl.position);cam.updateMatrixWorld()
}
function clearSupport(){
 watchingFlight=false;flightView.hidden=true
 for(const f of flights.values())scene.remove(f.pl)
 for(const crate of supplies)scene.remove(crate.mesh)
 for(const b of fallingBombs)scene.remove(b.mesh)
 flights.clear();supplies.length=reports.length=fallingBombs.length=0
 ledger=supportLedger();selection=selectedCell=null;supportMessage=''
}
function orderUI(){
 const bar=$('#orders'),zb=$('#mapZ')
 bar.hidden=!MAP.uni||!tac
 if(zb)zb.hidden=!MAP.uni||!tac
 for(const b of bar.querySelectorAll('[data-order]')){
  const k=b.dataset.order
  b.textContent=supportNames[k]+' '+ledger.remaining[k]+'/'+limits[k]
  b.disabled=!ledger.remaining[k]
 }
 $('#dispatch').hidden=!selectedCell
 $('#orderStatus').textContent=selection?(selectedCell?'已選 '+cellName(selectedCell):'點選'+(selection==='recon'?'偵察中心格':'目標格')):supportMessage
}
function cellName(c){return 'ABCDEFGHJK'[c.col]+(c.row+1)}
$('#orders').onclick=e=>{
 e.stopPropagation()
 const k=e.target.dataset.order
 if(k){selection=selection===k?null:k;selectedCell=null}
 if(e.target.id==='dispatch'&&selection&&selectedCell){
  const o={...selectedCell,type:selection,id:String(++orderSeq)}
  selection=selectedCell=null
  $('#map').hidden=true
  if(MP.client)MP.net.send(MP.net.hostId,{t:'supportReq',seed:MP.seed,o})
  else requestSupport(MP.net?.me||'solo',o)
  return
 }
 if(!$('#map').hidden)mapDraw()
}
// 戰術地圖縮放與平移狀態（tacZ 1～3.5 倍；tacX/tacY 為世界座標中心偏移）
let tacZ=1,tacX=0,tacY=0,tacMoved=false,tacDrag=null,tacPinch=null
const TAC_M0=26,TAC_HH=364,TAC_WM=TAC_HH*2/3
function clampTac(){
 tacZ=clamp(tacZ,1,3.5)
 const mx=500*(1-1/tacZ),my=750*(1-1/tacZ)
 tacX=clamp(tacX,-mx,mx);tacY=clamp(tacY,-my,my)
 const zr=$('#zReset');if(zr)zr.textContent=(tacZ%1?tacZ.toFixed(1):tacZ)+'×'
}
function tacM2(wx,wz){return[TAC_M0+TAC_WM*.5+(wx-tacX)/1000*TAC_WM*tacZ,TAC_M0+TAC_HH*.5+(tacY-wz)/1500*TAC_HH*tacZ]}
function tacC2W(cx,cy){return[tacX+(cx-(TAC_M0+TAC_WM*.5))/(TAC_WM*tacZ)*1000,tacY-(cy-(TAC_M0+TAC_HH*.5))/(TAC_HH*tacZ)*1500]}
function tacZoomBy(f,cx,cy){
 if(cx!==undefined&&cy!==undefined){
  const [wx,wz]=tacC2W(cx,cy);tacZ*=f;clampTac()
  const [nx,nz]=tacC2W(cx,cy);tacX+=wx-nx;tacY+=wz-nz;clampTac()
 }else{tacZ*=f;clampTac()}
 if(!$('#map').hidden)mapDraw()
}
$('#zIn').onclick=e=>{e.stopPropagation();tacZoomBy(1.4)}
$('#zOut').onclick=e=>{e.stopPropagation();tacZoomBy(1/1.4)}
$('#zReset').onclick=e=>{e.stopPropagation();tacZ=1;tacX=0;tacY=0;clampTac();if(!$('#map').hidden)mapDraw()}
$('#mbig').addEventListener('wheel',e=>{
 if(!tac||!MAP.uni)return
 e.preventDefault();e.stopPropagation()
 const cv=e.currentTarget,x=e.offsetX*cv.width/cv.clientWidth,y=e.offsetY*cv.height/cv.clientHeight
 tacZoomBy(e.deltaY<0?1.25:1/1.25,x,y)
},{passive:false})
$('#mbig').addEventListener('pointerdown',e=>{
 if(!tac||!MAP.uni||e.button>0)return
 tacMoved=false
 tacDrag={id:e.pointerId,x:e.clientX,y:e.clientY,tx:tacX,ty:tacY}
})
$('#mbig').addEventListener('pointermove',e=>{
 if(!tacDrag||tacDrag.id!==e.pointerId||!tac||!MAP.uni)return
 const cv=e.currentTarget,dx=e.clientX-tacDrag.x,dy=e.clientY-tacDrag.y
 if(Math.hypot(dx,dy)>5)tacMoved=true
 if(!tacMoved||tacZ<=1)return
 tacX=tacDrag.tx-(dx*cv.width/cv.clientWidth)/(TAC_WM*tacZ)*1000
 tacY=tacDrag.ty+(dy*cv.height/cv.clientHeight)/(TAC_HH*tacZ)*1500
 clampTac();mapDraw()
})
$('#mbig').addEventListener('pointerup',e=>{if(tacDrag&&tacDrag.id===e.pointerId)tacDrag=null})
$('#mbig').addEventListener('pointercancel',()=>{tacDrag=null})
$('#mbig').addEventListener('touchstart',e=>{
 if(!tac||!MAP.uni||e.touches.length!==2)return
 const [a,b]=e.touches;tacPinch={d:Math.hypot(b.clientX-a.clientX,b.clientY-a.clientY),z:tacZ};tacMoved=true
},{passive:true})
$('#mbig').addEventListener('touchmove',e=>{
 if(!tacPinch||e.touches.length!==2||!tac||!MAP.uni)return
 e.preventDefault()
 const [a,b]=e.touches,d=Math.hypot(b.clientX-a.clientX,b.clientY-a.clientY)
 if(d>10&&tacPinch.d>10){tacZ=tacPinch.z*d/tacPinch.d;clampTac();mapDraw()}
},{passive:false})
$('#mbig').addEventListener('touchend',e=>{if(e.touches.length<2)tacPinch=null})
$('#mbig').onclick=e=>{
 if(tacMoved){tacMoved=false;e.stopPropagation();return}
 if(!selection||!tac||!MAP.uni)return
 e.stopPropagation()
 const cv=e.currentTarget, x=e.offsetX*cv.width/cv.clientWidth,y=e.offsetY*cv.height/cv.clientHeight
 const [wx,wz]=tacC2W(x,y)
 const col=Math.floor((wx+500)/100),row=Math.floor((750-wz)/100)
 if(col>=0&&col<10&&row>=0&&row<15){
  selectedCell={col,row}
  if(selection==='supply'){
   const spot=supplySpot(col*100-450,700-row*100)
   if(spot)selectedCell.spot=spot
   else {selectedCell=null;supportMessage='這一格沒有可用的空投位置';selection=null}
  }
 }
 mapDraw()
}
function supplySpot(x,z){
 for(const offset of [0,12,-12,26,-26,40,-40])for(const lateral of [0,12,-12,26,-26,40,-40]){
  const a=x+lateral,b=z+offset,h=height(a,b)
  if(h<.8||Math.abs(height(a+3,b)-height(a-3,b))>2||Math.abs(height(a,b+3)-height(a,b-3))>2)continue
  if(props.some(p=>p.kind!=='flat'&&Math.hypot(a-p.x,b-p.z)<(p.r||2)+4)||foes.some(m=>m.alive&&Math.hypot(a-m.pos.x,b-m.pos.z)<12))continue
  return {x:a,z:b}
 }
}
function publishSupport(event){
 applySupport(event)
 if(MP.host&&MP.field)MP.net.bcast({t:'supportEvent',seed:MP.seed,event})
}
function requestSupport(from,o){
 if(mode!=='field'||!o||typeof o.id!=='string')return
 const id=from+'/'+o.id
 let mission
 if(!ledger.dispatch({...o,id},()=>{
  const x=o.col*100-450,z=700-o.row*100,target=o.type==='supply'?supplySpot(x,z):{x,z}
  if(!target)return false
  mission={entryX:DZ[dzI].p[0],id,type:o.type,col:o.col,row:o.row,...target};return true
 })){
  const msg='無法派機，請確認剩餘次數或另選目標格'
  if(MP.host&&from!==MP.net.me)MP.net.send(from,{t:'supportEvent',seed:MP.seed,event:{msg}})
  else applySupport({msg})
  return
 }
 publishSupport({launch:mission,remaining:{...ledger.remaining}})
}
 function updateFlightView(){
  if(!flights.size){flightView.hidden=true;return}
  let nearest=null
  for(const f of flights.values())if(!nearest||f.pl.position.distanceToSquared(P.pos)<nearest.pl.position.distanceToSquared(P.pos))nearest=f
  const r=nearest.maxHp?Math.max(0,nearest.hp)/nearest.maxHp:1
  flightView.textContent='按住看 '+supportNames[nearest.type]+' '+Math.max(0,Math.ceil(nearest.hp))+'/'+nearest.maxHp
  flightView.style.color=r<.3?'#ff7b66':r<.6?'#f0c04c':'#f0dfba'
 }
 function applySupport(e){
  if(e.remaining)Object.assign(ledger.remaining,e.remaining)
  if(e.launch){
   const m=e.launch,pl=m.type==='bomb'?bomberPlane(scene):m.type==='recon'?reconPlane(scene):transport(scene)
   const spec=aircraftSpecs[m.type]||aircraftSpecs.supply
   const startZ=-780,dx=m.x-m.entryX,dz=m.z-startZ
   const length=Math.hypot(dx,dz),dir=v(dx/length,0,dz/length)
   pl.position.set(m.entryX,32,startZ)
   pl.rotation.y=Math.atan2(dx,dz)
   flights.set(m.id,{...m,pl,dir,length,distance:0,hp:spec.hp,maxHp:spec.hp,speed:spec.speed,smokeT:0,aaCd:new Map()})
   flightView.hidden=false;updateFlightView()
   if(flights.size===1){cam.far=1400;cam.updateProjectionMatrix()}
   playS('plane',.8)
   supportMessage=supportNames[m.type]+'前往 '+cellName(m)
   if(m.id.startsWith((MP.net?.me||'solo')+'/'))$('#map').hidden=true
   banner(supportMessage)
  }
  if(e.hp!==undefined&&!e.result){
   const f=flights.get(e.id)
   if(f){f.hp=e.hp;if(e.maxHp)f.maxHp=e.maxHp;updateFlightView()}
  }
  if(e.result){
   const f=flights.get(e.id)
   if(!f)return
   const at=v(f.x,height(f.x,f.z),f.z)
   if(e.result==='lost'){
    f.hp=0;boom(f.pl.position.clone(),5.5);SND.boom(1.1);removeSupportPlane(f)
    supportMessage=supportNames[f.type]+'遭防空火力擊落 '+cellName(f)
    banner(supportMessage)
   }else{
    if(f.type==='supply'){
     const c=supplyCrate(scene)
     c.mesh.position.set(at.x,f.pl.position.y,at.z)
     supplies.push({mesh:c.mesh,chute:c.chute,y:at.y,t:0})
    }else if(f.type==='bomb'){
     const right=v(f.dir.z,0,-f.dir.x)
     for(let i=0;i<5;i++){
      const b=dropBomb(scene),delay=i*.22,lat=(i-2)*6
      b.visible=false
      fallingBombs.push({mesh:b,pos:v(f.pl.position.x,f.pl.position.y-1.8,f.pl.position.z).addScaledVector(right,lat),vx:f.dir.x*22,vy:0,vz:f.dir.z*22,delay,yaw:f.pl.rotation.y,tx:f.x,tz:f.z,hit:false,smk:0})
     }
    }else{
     reports.push({col:f.col,row:f.row,points:e.points||[]})
     if(e.points?.length){xpAdd(15);msn.reconMerit=(msn.reconMerit||0)+15}
    }
    f.done=true
    supportMessage=supportNames[f.type]+'已完成 '+cellName(f)
   }
  }
  if(e.msg)supportMessage=e.msg
  if(!$('#map').hidden)mapDraw()
 }
 function removeSupportPlane(f){
  scene.remove(f.pl);flights.delete(f.id)
  if(!flights.size){watchingFlight=false;flightView.hidden=true;cam.far=170;cam.updateProjectionMatrix()}
  else updateFlightView()
 }
 function supportStep(dt){
  for(const f of flights.values()){
   const pos=f.pl.position
   const advance=dt*(f.speed||36)
   f.distance+=advance;pos.addScaledVector(f.dir,advance)
   pos.y=Math.max(0,height(pos.x,pos.z))+32
   // 受損冒煙與起火表現（血量低於 65% 冒煙，低於 35% 濃煙＋火光）
   const r=f.maxHp?f.hp/f.maxHp:1
   if(r<.65){
    f.smokeT=(f.smokeT||0)+dt
    const gap=r<.35?.07:.12
    if(f.smokeT>=gap){
     f.smokeT=0
     smoke(pos.clone(),r<.35?2:1,r<.35?1.1:.7,{life:.7,a:.6,c:r<.35?[.22,.2,.18]:[.52,.5,.46]})
     if(r<.35&&Math.random()<.45)smoke(pos.clone(),1,.55,{life:.25,a:.85,c:[.95,.48,.16]})
    }
   }
   if(!MP.client){
    let shot=false
    for(const m of foes){
     if(!m.alive||(m.kind==='e'?!empArmed(m):m.parts.gun?.alive===false))continue
     const aa=aaProfile(m.eid,m.kind)
     if(!aa)continue
     if(Math.hypot(m.pos.x-pos.x,m.pos.z-pos.z)>=aa.range)continue
     // 讓防空砲轉向並抬高瞄準空中的支援機（視覺追蹤）
     if(m.tur)m.yaw=Math.atan2(pos.x-m.pos.x,pos.z-m.pos.z)
     const cd=(f.aaCd.get(m)||0)-dt
     if(cd>0){f.aaCd.set(m,cd);continue}
     f.aaCd.set(m,aa.cd)
     // 砲口閃光與飛機旁防空砲爆煙（88 重砲為大黑煙，輕砲為小團煙）
     if(m.muz)flash(m.muz.getWorldPosition(v()),aa.big?.9:.45,aa.big?1.1:.6)
     const puff=pos.clone().add(v((Math.random()-.5)*6,(Math.random()-.5)*3,(Math.random()-.5)*6))
     smoke(puff,aa.big?2:1,aa.big?2.2:.85,{life:aa.big?.85:.38,a:aa.big?.75:.55,c:aa.big?[.15,.14,.13]:[.72,.64,.42]})
     f.hp=Math.max(0,f.hp-aa.dmg);shot=true
     if(f.hp<=0){publishSupport({id:f.id,result:'lost',hp:0});break}
    }
    if(!flights.has(f.id))continue
    if(shot){
     updateFlightView()
     if(MP.host&&MP.field)MP.net.bcast({t:'supportEvent',seed:MP.seed,event:{id:f.id,hp:f.hp,maxHp:f.maxHp}})
    }
    if(!f.done&&f.distance>=f.length){
     const points=f.type==='recon'?foes.filter(m=>m.alive&&Math.abs(m.pos.x-f.x)<=150&&Math.abs(m.pos.z-f.z)<=150).map(m=>[m.pos.x,m.pos.z]):[]
     publishSupport({id:f.id,result:'done',points})
    }
   }
   if(f.done&&f.distance>f.length+260){removeSupportPlane(f)}
  }
  for(let i=fallingBombs.length-1;i>=0;i--){
   const b=fallingBombs[i]
   if(b.delay>0){b.delay-=dt;continue}
   b.mesh.visible=true
   b.vy-=22*dt
   b.pos.x+=b.vx*dt;b.pos.y+=b.vy*dt;b.pos.z+=b.vz*dt
   b.mesh.position.copy(b.pos)
   const vh=Math.hypot(b.vx,b.vz)
   b.mesh.rotation.order='YXZ'
   b.mesh.rotation.y=b.yaw
   b.mesh.rotation.x=Math.atan2(-b.vy,Math.max(1,vh))
   b.smk+=dt
   if(b.smk>.08){b.smk=0;smoke(b.pos.clone(),1,.38,{life:.45,a:.5,c:[.42,.38,.34]})}
   const gy=height(b.pos.x,b.pos.z)
   if(b.pos.y<=gy+.4){
    const at=v(b.pos.x,gy+.6,b.pos.z)
    boom(at,5.2);SND.boom(1.1);shake=Math.max(shake,.32)
    if(!MP.client)for(const m of foes)if(m.alive&&Math.hypot(m.pos.x-at.x,m.pos.z-at.z)<24)splash(m,at,16,95)
    scene.remove(b.mesh);fallingBombs.splice(i,1)
   }
  }
  for(const crate of supplies){
   const mesh=crate.mesh
   if(mesh.position.y>crate.y){
    crate.t=(crate.t||0)+dt
    mesh.position.y=Math.max(crate.y,mesh.position.y-10*dt)
    mesh.rotation.z=Math.sin(crate.t*2.4)*.08
    if(mesh.position.y<=crate.y){mesh.rotation.z=0;if(crate.chute)crate.chute.visible=false}
   }
   if(crate.used||mesh.position.y>crate.y||!P.alive||P.pos.distanceTo(mesh.position)>6)continue
   crate.used=true
   for(const w of P.slots)if(w.w==='can')fillCan(w);else w.ammo=AM[w.w]
   if(P.ms&&['msl','how'].includes(P.ms.type))P.ms.ammo=P.ms.max
   banner('空投補給已領取');dia()
  }
 }
 function supportOverlay(ctx,m2,clipRect){
  const cell=364/15*tacZ
  const box=(col,row,radius,color,dash)=>{
   const left=Math.max(0,col-radius),top=Math.max(0,row-radius)
   const [x,y]=m2(left*100-500,750-top*100)
   ctx.save();if(dash)ctx.setLineDash(dash)
   ctx.strokeStyle=color;ctx.lineWidth=1.5
   ctx.strokeRect(x+.5,y+.5,(Math.min(10,col+radius+1)-left)*cell-1,(Math.min(15,row+radius+1)-top)*cell-1)
   ctx.restore()
  }
  // 繪製仍存活且可開火的敵方防空火力圈（裁切在地圖框內，半徑隨縮放倍率變化）
  ctx.save()
  if(clipRect){ctx.beginPath();ctx.rect(...clipRect);ctx.clip()}
  const scale=364/1500*tacZ
  for(const m of foes){
   if(!m.alive||(m.kind==='e'?!empArmed(m):m.parts.gun?.alive===false))continue
   const aa=aaProfile(m.eid,m.kind);if(!aa)continue
   const [ax,ay]=m2(m.pos.x,m.pos.z),rr=aa.range*scale
   ctx.fillStyle=aa.big?'rgba(224,52,38,0.14)':'rgba(224,84,56,0.09)'
   ctx.beginPath();ctx.arc(ax,ay,rr,0,6.283);ctx.fill()
   ctx.setLineDash(aa.big?[5,3]:[3,3])
   ctx.strokeStyle=aa.big?'rgba(255,108,84,0.85)':'rgba(235,104,78,0.62)'
   ctx.lineWidth=aa.big?1.4:1
   ctx.beginPath();ctx.arc(ax,ay,rr,0,6.283);ctx.stroke()
   ctx.setLineDash([])
   // 中心防空砲十字準星圖示
   const cr=aa.big?4.5:3.5
   ctx.strokeStyle=aa.big?'#ff8b75':'#f2a584';ctx.lineWidth=1.2
   ctx.beginPath();ctx.moveTo(ax-cr,ay);ctx.lineTo(ax+cr,ay);ctx.moveTo(ax,ay-cr);ctx.lineTo(ax,ay+cr);ctx.stroke()
   ctx.beginPath();ctx.arc(ax,ay,cr*.6,0,6.283);ctx.stroke()
  }
  ctx.restore()
  for(const r of reports){box(r.col,r.row,1,'#8dbdb6',[4,3]);for(const p of r.points){const [x,y]=m2(...p);ctx.fillStyle='#ffc891';ctx.fillRect(x-2,y-2,4,4)}}
  // 選擇目標格時，預覽支援機從南側海面進場的航線
  if(selectedCell&&DZ&&DZ[dzI]){
   const tx=selectedCell.col*100-450,tz=700-selectedCell.row*100
   const [sx,sy]=m2(DZ[dzI].p[0],-750),[ex,ey]=m2(tx,tz)
   ctx.save();ctx.setLineDash([5,4]);ctx.strokeStyle='rgba(255,242,160,0.78)';ctx.lineWidth=1.5
   ctx.beginPath();ctx.moveTo(sx,sy);ctx.lineTo(ex,ey);ctx.stroke();ctx.restore()
  }
  for(const f of flights.values()){
   if(!f.done)box(f.col,f.row,f.type==='recon'?1:0,'#cbb483',[3,2])
   const [sx,sy]=m2(f.entryX,-750),[x,y]=m2(f.pl.position.x,f.pl.position.z)
   ctx.save();ctx.setLineDash([3,3]);ctx.strokeStyle='rgba(181,225,239,0.5)';ctx.lineWidth=1.2
   ctx.beginPath();ctx.moveTo(sx,sy);ctx.lineTo(x,y);ctx.stroke();ctx.restore()
   const [x2,y2]=m2(f.pl.position.x+f.dir.x*10,f.pl.position.z+f.dir.z*10)
   const ang=Math.atan2(y2-y,x2-x)
   ctx.save();ctx.translate(x,y);ctx.rotate(ang)
   ctx.fillStyle='#b5e1ef';ctx.strokeStyle='#16130f';ctx.lineWidth=1
   ctx.beginPath()
   ctx.moveTo(8,0);ctx.lineTo(2,2);ctx.lineTo(-1,8);ctx.lineTo(-3,8);ctx.lineTo(-2,2)
   ctx.lineTo(-6,1.5);ctx.lineTo(-8,4);ctx.lineTo(-9,4);ctx.lineTo(-7.5,0)
   ctx.lineTo(-9,-4);ctx.lineTo(-8,-4);ctx.lineTo(-6,-1.5)
   ctx.lineTo(-2,-2);ctx.lineTo(-3,-8);ctx.lineTo(-1,-8);ctx.lineTo(2,-2)
   ctx.closePath();ctx.fill();ctx.stroke()
   ctx.restore()
   // 戰術地圖上顯示支援機血條
   const r=f.maxHp?Math.max(0,f.hp)/f.maxHp:1
   ctx.fillStyle='#1d1a14';ctx.fillRect(x-11,y-15,22,4)
   ctx.fillStyle=r<.3?'#e7604a':r<.6?'#f0c04c':'#86d16a'
   ctx.fillRect(x-10,y-14,Math.round(20*r),2)
  }
  if(selectedCell?.spot){
   const [x,y]=m2(selectedCell.spot.x,selectedCell.spot.z)
   ctx.fillStyle='#fff2a0';ctx.fillRect(x-2,y-2,4,4)
  }
  if(selectedCell)box(selectedCell.col,selectedCell.row,selection==='recon'?1:0,'#fff2a0')
 }

function wrapT(x,t,w){const out=[];let l='';for(const ch of t){if(x.measureText(l+ch).width>w){out.push(l);l=ch}else l+=ch}if(l)out.push(l);return out}
function drawTac(cv){if(MAP.uni){drawTacU(cv);return}if(cv.width!=640){cv.width=640;cv.height=420}const x=cv.getContext('2d'),NW=cv.width,NH=cv.height,th=TH[MAP.th];x.imageSmoothingEnabled=false;x.fillStyle='#1d1a14';x.fillRect(0,0,NW,NH);if(!th||!thL)return;
 const M0=30,MB=30,W=NW-2*M0,Hh=NH-M0-MB,cw=W/2,ch=Hh/3,F=19;x.font=`${F}px Px,sans-serif`;
 x.strokeStyle='#2e291f';x.lineWidth=1;for(let i=0;i<=16;i++){const t=M0+i*W/16;x.beginPath();x.moveTo(t,M0);x.lineTo(t,M0+Hh);x.stroke()}for(let i=0;i<=9;i++){const t=M0+i*Hh/9;x.beginPath();x.moveTo(M0,t);x.lineTo(M0+W,t);x.stroke()}
 x.font=`${F-5}px Px,sans-serif`;x.fillStyle='#8a8069';for(let i=0;i<16;i++)x.fillText('ABCDEFGHJKLMNOPQ'[i],M0+i*W/16+W/32-4,M0-8);for(let i=0;i<9;i++)x.fillText(String(i+1),8,M0+i*Hh/9+Hh/18+5);x.font=`${F}px Px,sans-serif`;
 const rect=k=>{if(k=='l1a')return[M0,M0+2*ch,W,ch];const[c,r]=thL.pos[k];return[M0+c*cw,M0+r*ch,cw,ch]};
 const COL={l1a:'#5a5240',b1:'#3c4a2a',l1c:'#34452f',l1d:'#4a483e',l1e:'#4c4232'};
 for(const k of['l1a','b1','l1c','l1d','l1e']){const[a,b,w,h]=rect(k),cur=k==mapK;x.fillStyle=COL[k]+'d8';x.fillRect(a+3,b+3,w-6,h-6);if(k=='l1a'){x.fillStyle='#2f4a55e0';x.fillRect(a+3,b+h*.78,w-6,h*.22-3);x.fillStyle='#9ab4b8';x.fillText('海',a+w-F*2,b+h-8)}
  x.strokeStyle=cur?'#f0c04c':'#8a8069';x.lineWidth=cur?3:1.5;x.strokeRect(a+3,b+3,w-6,h-6);x.lineWidth=1;
  const lx=a+12,tw=k=='l1a'?w*.5:w-24;let y=b+F+10;x.fillStyle=cur?'#f0c04c':'#efe6cc';x.fillText(MAPS[k].n+(cur?'　◀ 你在這裡':''),lx,y);y+=F+4;
  const S=th.src.find(S=>S.sec==k);if(S){const n=thAlive(S);x.fillStyle=n?'#ff8a70':'#8a8069';x.fillText(n?(S.k=='arty'?'砲擊全戰區':S.k=='air'?'出動空襲':'敵人更準、支援更快')+'（剩 '+n+'）':'已摧毀，影響停止',lx,y);y+=F+4}
  x.fillStyle='#cfc6ad';for(const l of wrapT(x,'敵情：'+thInfo(k),tw).slice(0,2)){x.fillText(l,lx,y);y+=F+2}
  if(cur){const H=MAPS[k].half||180,u=a+w/2+P.pos.x/(2*H)*w,q=b+h/2-P.pos.z/(2*H)*h;x.save();x.translate(u,q);x.rotate(P.yaw);x.fillStyle='#efe6cc';x.strokeStyle='#16130f';x.beginPath();x.moveTo(0,-8);x.lineTo(6,7);x.lineTo(-6,7);x.closePath();x.fill();x.stroke();x.restore()}}
 // 入口：兩區交界上的黃色菱形與名稱（深色底）
 const chip=(u,q,t)=>{const r=8;x.fillStyle='#f0c04c';x.beginPath();x.moveTo(u,q-r);x.lineTo(u+r,q);x.lineTo(u,q+r);x.lineTo(u-r,q);x.fill();x.strokeStyle='#16130f';x.lineWidth=2;x.stroke();x.lineWidth=1;if(!t)return;x.font=`${F-4}px Px,sans-serif`;const tw=x.measureText(t).width;x.fillStyle='#16130fe0';x.fillRect(u+r+2,q-F/2,tw+6,F);x.fillStyle='#f0c04c';x.fillText(t,u+r+5,q+F/2-4);x.font=`${F}px Px,sans-serif`};
 for(const l of thL.L){const A=rect(l.a);if(l.sa[0]=='D'){const d=BCH.draws[+l.sa[1]];chip(A[0]+(d+220)/440*A[2],A[1]+3,l.na)}else if(l.sa=='E')chip(A[0]+A[2],A[1]+A[3]*.86,'');else chip(A[0]+A[2]*.85,A[1]+3,'')}
 // 方位
 {const cx=NW-16,cy=M0+Hh/2,r=11;x.strokeStyle='#efe6cc';x.beginPath();x.arc(cx,cy,r,0,6.283);x.stroke();x.fillStyle='#f0c04c';x.beginPath();x.moveTo(cx,cy-r-6);x.lineTo(cx+5,cy);x.lineTo(cx-5,cy);x.fill();x.fillStyle='#efe6cc';x.font=`${F-5}px Px,sans-serif`;x.fillText('北',cx-7,cy-r-9);x.fillText('南',cx-7,cy+r+16);x.font=`${F}px Px,sans-serif`}
 x.fillStyle='#efe6cc';x.fillText(th.n+'　戰術圖',M0,NH-9);x.fillStyle='#b9ad92';const nt='等級一：事前偵察完整，敵情正確';x.fillText(nt,NW-M0-x.measureText(nt).width,NH-9)}
function mapDraw(){orderUI();const m=$('#mbig');$('#map').classList.toggle('tac',!!(tac&&MAP.th&&thL));if(tac&&MAP.th&&thL){drawTac(m);$('#mtx').textContent=MAP.uni?'戰術圖：五個彩色框是各區，紅框是砲兵、機場、指揮所這些連動來源，紅點是敵人，黃色箭頭是你。點一下關閉。':'戰術圖：灰框是各區，黃色菱形是區與區之間的入口，各區位置每次出擊都不同。點一下關閉。';$('#mtg').textContent='看本區地圖'}else{if(m.width!=512){m.width=m.height=512}drawMap(m,true);$('#mtx').textContent=MAP.th?'格線每格 '+(MAP.uni?100:50)+' 公尺。黃色菱形是入口與目標，紅點是敵機，暗處是還沒去過的地方；等級一的敵人位置已經偵察清楚。點一下關閉。':'黃色菱形是觀測點，紅點是看得到的敵機，暗處是還沒去過的地方。點一下關閉。';$('#mtg').textContent='看戰術圖'}$('#mtg').hidden=!(MAP.th&&thL);const rem=parseFloat(getComputedStyle(document.documentElement).fontSize)||12,Hm=VH()-rem*(MAP.th&&thL?6.2:3.6)-16,Wm=VW()*.94;m.style.width=Math.max(120,Math.floor($('#map').classList.contains('tac')?Math.min(Hm*640/420,Wm,760):Math.min(Hm,Wm,512)))+'px'}
$('#mm').onclick=()=>{releaseMouse();for(const k in keys)keys[k]=0;for(const S of P?.slots||[])S.want=0;$('#map').hidden=false;tac=true;mapDraw()};$('#mtg').onclick=e=>{e.stopPropagation();tac=!tac;mapDraw()};$('#map').onclick=()=>{$('#map').hidden=true};
const atBase=()=>mode=='hq';
function hot(){return foes.some(M=>M.alive&&M.grp.state=='fight'&&M.pos.distanceTo(P.pos)<60)}
function rest(){if(hot()||over)return;if(MP.client&&MP.field&&hostDown()){mpEv();$('#bp').hidden=true;banner('隊長機已被擊毀，已通知全隊撤離');return}rest0()}
function rest0(){$('#bp').hidden=true;if(msn.op&&!msn.done&&!msn.fail)msn.fail='沒有完成全部作戰目標就撤離';const win=!!msn.done;const got=msn.done&&msn.tp?msn.tp:0;if(got){tpEarn+=got;skSave()}if(mod.kit&&mod.kit!='none'&&bag.kit[mod.kit]){bag.sort[mod.kit]=(bag.sort[mod.kit]||0)+1;bagSave()}bag.kitOn=1;const x0=xp0;let nu='';if(msn.done&&msn.id!='free'){const was=new Set(clear);xpAdd(msn.xp??msn.tp*20);clear.add(msn.id);try{localStorage.setItem('abendrot-clear',JSON.stringify([...clear]))}catch(e){}nu=MS.filter(m=>m.req==msn.id&&!was.has(msn.id)).map(m=>m.n).join('、')}save();if(cloudSt.user)cloudAPI.upload(true);if(win)BGM.playWin();goHQ({h:msn.op?(msn.done?'作戰勝利':'作戰失敗'):msn.done?'任務完成':msn.fail?'任務失敗':'提前撤離',n:msn.n,k:kills,tk:tpEarn-msn.tp0-got,tm:got,xp:xp-x0,nu})}
function save(){try{localStorage.setItem(MAP.fog,btoa(String.fromCharCode(...seen)))}catch(e){}}
$('#bb').onclick=()=>{if(dropS||over)return;const h=hot();$('#bp').hidden=false;$('#bt').textContent=h?'附近還有交戰中的敵人，回收機無法降落。先脫離接觸（60 公尺內沒有交戰中的敵人）。':msn.done?(msn.tp?`任務目標已達成。撤離後獲得任務獎勵 ${msn.tp} 補給券。`:'撤離後回到基地。'):msn.op?'作戰目標還沒全部完成（剩 '+opLeft().filter(x=>x.n).length+' 項）。現在撤離就是作戰失敗，拿不到作戰獎勵；擊毀取得的補給券會保留。':msn.id=='free'?'自由作戰沒有任務獎勵。撤離後回到基地，擊毀取得的補給券會保留。':'任務目標還沒完成，現在撤離拿不到任務獎勵；擊毀取得的補給券會保留。';$('#rest').disabled=h};$('#rest').onclick=rest;$('#bx').onclick=()=>{$('#bp').hidden=true};
$('#nt').onclick=toggleLock;if($('#bs'))$('#bs').onclick=()=>useSmoke();addEventListener('keydown',e=>{if(e.repeat||!combatControls()||e.ctrlKey||e.altKey||e.metaKey)return;if(e.code=='KeyE')toggleLock();if(e.code=='Tab'&&mode=='field'){e.preventDefault();nextTarget()}if(e.code=='KeyG')useSmoke()});
function buildP(x,z,yaw,keep){setTimeout(fpvBody,0);const old=keep?P:null;P=player(scene,PAL.blk,{R:mod.armR,L:mod.armL},mod.back,mod.eng,{R:mod.amR,L:mod.amL},mod.ad);useBlender(P,look.bl);setup(P,x,z,yaw);Object.assign(P,{mobile:true,noise:0});applyMod();fixLoad();for(const S of P.slots){S.ammo=AM[S.w];if(S.w=='can')fillCan(S)}P.at=ATK.find(k=>load[k]>0)||'ap';{const mm=has('s3')?18:12,hm=has('s3')?14:10,rk=has('aY')?4:3;P.ms=P.muzP?{type:'msl',ammo:mm,max:mm,cd:0,salvo:0}:P.muzH?{type:'how',ammo:hm,max:hm,cd:0}:P.parts.pack?{type:mod.back,ammo:mod.back=='rep'?rk:2,max:mod.back=='rep'?rk:2,cd:0,ch:0}:null}P.era=has('aX')?(old&&old.era!=null?old.era:3):0;P.meshHp=mod.skirt=='mesh'?40:0;P.kitHp=mod.kit=='uk'?kf().kitHp:0;P.smkN=mod.sup=='smoke'?2:0;P.smkT=0;P.rcl=0;if($('#bs'))$('#bs').hidden=mod.sup!='smoke';if(old&&old.ms&&P.ms&&old.ms.type==P.ms.type)P.ms.ammo=old.ms.ammo;$('#bm').hidden=!P.ms;if(P.ms)$('#bm').textContent=MSN[P.ms.type]+(P.ms.type=='rep'||P.ms.type=='amm'?' '+P.ms.ammo:'');
 if(old){for(const k in old.parts){const o=old.parts[k],p=P.parts[k];if(!p||(k=='cannon'||k=='gat')&&(old.slots.find(q=>q.key==k).w!=P.slots.find(q=>q.key==k).w||old.slots.find(q=>q.key==k).l!=P.slots.find(q=>q.key==k).l))continue;if(!o.alive)restoreBroken(p,o);else{p.hp=o.hp/o.max*p.max;p.lame=o.lame;p.m.uniforms.uBurn.value=o.m.uniforms.uBurn.value}}
  for(const S of P.slots){const O=old.slots.find(q=>q.side==S.side);if(O.w==S.w&&O.l==S.l){S.ammo=O.ammo;if(O.am)S.am={...O.am}}}if(old.at&&atLeft(old.at)>0)P.at=old.at;drop(old)}
 $('#bg')._html=null;dia()}
function reset(){drop(P);for(const M of foes)drop(M);wrecks.forEach(drop);wrecks=[];debris.splice(0).forEach(d=>scene.remove(d.g));shots.length=0;rockets.length=0;kills=0;$('#k').textContent=0;over=false;
 cineClear();escClear();const p0=DZ[dzI].p,q0=MP.on&&MP.going?slotPos(p0[0],p0[1],slotOf(MP.net.me)):p0;buildP(q0[0],q0[1],Math.atan2(-p0[0],-p0[1]));resetIds();if(MP.on&&MP.going)seeded(MP.seed,spawnAll);else spawnAll();if(msn.esc)escStart();foe=null;alock=!!setCur.lk;camT.copy(P.pos);cyaw=0;orb=0;props.grass(P.pos.x,P.pos.z);gx=P.pos.x;gz=P.pos.z;dia()}
let gx=0,gz=0,slowT=0,mapT=0;
function cliff(M){const lx=M.lx??M.pos.x,lz=M.lz??M.pos.z,d=Math.hypot(M.pos.x-lx,M.pos.z-lz);if(!M.air&&!M.amph&&deep(M.pos.x,M.pos.z)&&!deep(lx,lz)){M.pos.x=lx;M.pos.z=lz;M.vel.multiplyScalar(.3)}
 if(d>1e-4&&d<3&&rim(M.pos.x,M.pos.z)&&height(M.pos.x,M.pos.z)>height(lx,lz)+.005){M.pos.x=lx;M.pos.z=lz;M.vel.multiplyScalar(.3)}
 else if(d>1e-4&&d<3){const h0=height(lx,lz),up=(x,z)=>(height(x,z)-h0)/Math.max(1e-4,Math.hypot(x-lx,z-lz))>1.1;if(up(M.pos.x,M.pos.z)){if(!up(M.pos.x,lz))M.pos.z=lz;else if(!up(lx,M.pos.z))M.pos.x=lx;else{M.pos.x=lx;M.pos.z=lz}M.vel.multiplyScalar(.5)}}M.lx=M.pos.x;M.lz=M.pos.z}
// 樹籬（主人 2026-12-17 分級地圖：諾曼第樹籬區）：土堤加灌木，擋路也擋視線；機體硬擠會慢慢把它推倒（重型約 6 秒、其他約 9 秒），主砲轟兩三發就開一個缺口；Igel 與 Spinne 太小，從灌木底下鑽過去
let bdt=0;
function hedgeBlock(M,r,p){const[ax,az,bx,bz]=p.seg,ex=bx-ax,ez=bz-az,t=clamp(((M.pos.x-ax)*ex+(M.pos.z-az)*ez)/(ex*ex+ez*ez),0,1),qx=M.pos.x-ax-ex*t,qz=M.pos.z-az-ez*t,d=Math.hypot(qx,qz)||1e-3,m=r*.75+1;if(d>=m)return;
 M.pos.x+=qx/d*(m-d);M.pos.z+=qz/d*(m-d);if(p.hp>1e8)return;if(M.vel.length()>.5){p.hp-=(M.player||M.kind=='t'||M.kind=='h'||M.big?90:60)*bdt;if(Math.random()<bdt*4)dust(v(M.pos.x-qx/d*m,height(M.pos.x,M.pos.z)+1.4,M.pos.z-qz/d*m),2,.7,[.36,.42,.26]);if(p.hp<=0){hitProp(p,v(p.x,height(p.x,p.z)+1.2,p.z),1,true);if(M.player)label(P.pos.clone().add(v(0,3.5,0)),p.kind=='wire'?'壓垮鐵絲網':p.kind=='sand'?'推倒沙包牆':p.kind=='brick'?'推倒石牆':'推倒樹籬','y')}else if(M.player&&p.kind=='hedge'&&!(hedgeBlock.t>G.uTime.value)){hedgeBlock.t=G.uTime.value+6;label(P.pos.clone().add(v(0,3.5,0)),'硬擠樹籬中（主砲轟開比較快）','y')}}}
// 主人 2026-12-19：敵人常卡在建築物、不會繞開 → 撞到房子、油桶、卡車會沿邊緣滑開；1.2 秒內想走卻幾乎沒動，就判定卡住，
// 往左右兩側找一個 12 公尺外、沿路沒有房子和硬樹籬的繞行點，先開過去（最多 4 秒）再回原本的目標（roleGoal、patrol 都會先走繞行點）
function hardAt(x,z,r){for(const p of props){if(!p||p.kind=='flat')continue;const dx=x-p.x,dz=z-p.z;if(p.seg){if(Math.abs(dx)>14&&Math.abs(dz)>14)continue;if(p.hp<1e8)continue;const[ax,az,bx,bz]=p.seg,ex=bx-ax,ez=bz-az,t=clamp(((x-ax)*ex+(z-az)*ez)/(ex*ex+ez*ez||1),0,1);if(Math.hypot(x-ax-ex*t,z-az-ez*t)<r+1)return true;continue}
 if(p.kind!='solid'&&p.kind!='drum'&&p.kind!='truck')continue;if(Math.hypot(dx,dz)<r+p.r)return true}return deep(x,z)}
function unstick(M){const t=G.uTime.value;if(M.det&&(t>M.det.t||Math.hypot(M.det.x-M.pos.x,M.det.z-M.pos.z)<3))M.det=null;
 const b=M.bk||(M.bk={x:M.pos.x,z:M.pos.z,t});if(t-b.t<1.2)return;const mv=Math.hypot(M.pos.x-b.x,M.pos.z-b.z),want=M.vel.length();b.x=M.pos.x;b.z=M.pos.z;b.t=t;if(mv>3)M.stk=0;if(M.det&&mv>.6||mv>.6||want<.8||!M.mobile)return;
 // 連續卡住：換另一邊、繞得更遠（12→30 公尺）
 const n=M.stk=(M.stk||0)+1,L=Math.min(30,12+6*(n-1)),a0=Math.atan2(M.vel.x,M.vel.z),sd=(M.obj+n)%2?1:-1,r=M.fod?1:2.4;for(const da of[1.6,-1.6,2.3,-2.3,.8,-.8,3.1]){const a=a0+da*sd;let ok=true;for(let k=4;k<=L;k+=4)if(hardAt(M.pos.x+Math.sin(a)*k,M.pos.z+Math.cos(a)*k,r)){ok=false;break}
  if(ok){M.det={x:M.pos.x+Math.sin(a)*L,z:M.pos.z+Math.cos(a)*L,t:t+3+L/6};return}}}
function block(M,r){const HX=MAP.hx||HALF;M.pos.x=clamp(M.pos.x,-HX,HX);M.pos.z=clamp(M.pos.z,-HALF,HALF);for(let pi=props.length-1;pi>=0;pi--){const p=props[pi];if(!p)continue;if(p.kind=='flat')continue;const dx=M.pos.x-p.x,dz=M.pos.z-p.z;if(p.seg){if(Math.abs(dx)<9&&Math.abs(dz)<9&&M.kind!='z'&&M.kind!='n'&&!M.air)hedgeBlock(M,r,p);continue}if(Math.abs(dx)>8||Math.abs(dz)>8)continue;const d=Math.hypot(dx,dz)||1e-3,m=r*.75+p.r;if(d<m){if(p.kind!='solid'&&p.kind!='drum'&&p.kind!='truck'&&M.vel.length()>1){hitProp(p,v(p.x,.8,p.z),99,false);continue}M.pos.x+=dx/d*(m-d);M.pos.z+=dz/d*(m-d);if(!M.player){const tx=-dz/d,tz=dx/d,sd=(M.vel.x*tx+M.vel.z*tz)||(M.obj%2?1:-1);M.pos.x+=tx*Math.sign(sd)*bdt*2.2;M.pos.z+=tz*Math.sign(sd)*bdt*2.2}}}
 if(!M.player&&!M.air)unstick(M);
 for(const o of[P,...foes,...wrecks]){if(!o||o===M||o.air&&o.alive||M.air&&M.alive)continue;const dx=M.pos.x-o.pos.x,dz=M.pos.z-o.pos.z,d=Math.hypot(dx,dz)||1,m=r+(o.kind=="z"?.6:3.4);if(d<m){M.pos.x+=dx/d*(m-d);M.pos.z+=dz/d*(m-d)}}cliff(M)}
function aim(M,t,rt,dt){const a=M.arm.getWorldPosition(v()),dx=t.x-a.x,dz=t.z-a.z,want=Math.atan2(dx,dz);M.ty=turn(M.ty,want,rt*dt);M.pitch+=clamp(clamp(Math.atan2(t.y-a.y,Math.hypot(dx,dz)),-.45,M.player?.95:.5)-M.pitch,-dt,dt);return Math.abs(wrap(want-M.ty))}
let camYV=0,camE=false,cyaw=0,camD=30,airK=0,aimPart=null;const camT=v();
function stepPlayer(dt){if(!isFinite(inp.x)||!isFinite(inp.y))inp.x=inp.y=0;if(![P.pos.x,P.pos.y,P.pos.z,P.vel.x,P.vel.z,P.yaw].every(isFinite)){const g=P.good||[0,0,0];P.pos.set(g[0],height(g[0],g[2]),g[2]);P.vel.set(0,0,0);if(!isFinite(P.yaw))P.yaw=P.ty=0}else P.good=[P.pos.x,P.pos.y,P.pos.z];if(!P.alive){P.vel.multiplyScalar(.9);return}if(has('a3')){const h=P.parts.hull,rg=2*(kf().rg||1);if(G.uTime.value-(P.hitT||0)>5&&h.hp<h.max*.6){h.hp=Math.min(h.max*.6,h.hp+rg*dt);P.rgT=(P.rgT||0)+dt;if(P.rgT>1){P.rgT=0;dia()}}}P.rcl=Math.max(0,(P.rcl||0)-dt*1.4);if(P.smkT>G.uTime.value)smoke(P.pos.clone().add(v(0,1.2,0)),1,.8,{c:[.7,.7,.68],a:.7,life:1.2});let x=inp.x+(keys.KeyD||keys.ArrowRight?1:0)-(keys.KeyA||keys.ArrowLeft?1:0),y=inp.y+(keys.KeyW||keys.ArrowUp?1:0)-(keys.KeyS||keys.ArrowDown?1:0);const l=Math.hypot(x,y);if(l>1){x/=l;y/=l}
 const a=cyaw+orb,s=Math.sin(a),c=Math.cos(a);const lame=P.legs.filter(L=>L.part.lame).length,sp=5.4*(1-lame*(LD.lame??.3))*LD.sp*(1-(has('m1')?.21:.42)*swamp(P.pos.x,P.pos.z))*(has('mX')&&P.parts.hull.hp<P.parts.hull.max*.35?1.3:1);X.set((s*y-c*x)*sp,0,(c*y+s*x)*sp);P.vel.lerp(X,Math.min(1,dt*5));P.pos.x+=P.vel.x*dt;P.pos.z+=P.vel.z*dt;block(P,1.5);
 const live=!free&&foe&&foe.alive&&foe.parts[tgt];const t=free?aimPt.clone():live?wp(foe.parts[tgt]).addScaledVector(foe.vel,foe.pos.distanceTo(P.pos)/(has('f5')?AT[P.at].v:62)):P.pos.clone().add(v(Math.sin(cyaw+orb)*40,2.4,Math.cos(cyaw+orb)*40));const off=aim(P,t,2.6*(LD.turn||1),dt);
 const mvYaw=P.vel.length()>.8?Math.atan2(P.vel.x,P.vel.z):P.ty;let by=mvYaw;if(Math.abs(wrap(by-P.ty))>PI/2)by+=PI;by=P.ty+clamp(wrap(by-P.ty),-.9,.9);P.yaw=turn(P.yaw,by,2.4*dt);
 {const nt=$('#nt'),nx=alock||foe&&foe.alive?'解鎖':'鎖定';if(nt.textContent!=nx){nt.textContent=nx;nt.setAttribute('aria-pressed',nx=='解鎖')}}for(const [i,S] of P.slots.entries()){
 const key=$(i?'#bg':'#bc'),busy=S.w!='gat'&&S.cd>.06,amt=S.w=='can'?S.am[P.at]:S.ammo;
 const desc=key.classList.contains('cx')?'取消':!P.parts[S.key].alive?'損毀':!amt?'彈盡':busy?S.cd.toFixed(1)+' s':key.classList.contains('on')?(S.w=='gat'?'連射':'放開射擊'):wn(S);
 const html='<small>'+(i?'左臂':'右臂')+'</small><b>'+desc+'</b><span>'+amt+'</span>';
 if(key._html!==html){key.innerHTML=html;key._html=html}key.classList.toggle('busy',busy)
}
if(P.ms){const S=P.ms,el=$('#bm'),txt='<small>'+(S.type=='msl'||S.type=='how'?'副武器':'背包')+'</small><span>'+MSN[S.type]+'　'+(S.cd>0?S.cd.toFixed(1)+' s':S.ammo)+'</span>';if(el.innerHTML!==txt)el.innerHTML=txt}
const ok=off<.12,fire=inp.can||keys.KeyJ||keys.Space;for(const S of P.slots)S.want=Math.max(0,(S.want||0)-dt);fireSlot(P.slots[0],fire||(mouseFire[0]&&P.slots[0].w==='gat')||P.slots[0].held||P.slots[0].want>0,ok,t,dt,$('#bc'));fireSlot(P.slots[1],fire||(mouseFire[1]&&P.slots[1].w==='gat')||P.slots[1].held||P.slots[1].want>0||inp.gat||keys.KeyK||keys.ShiftLeft,ok,t,dt,$('#bg'));fireBack(P.ms&&(P.ms.type=='rep'||P.ms.type=='amm')?inp.msl||keys.KeyL||P.ms.pulse:P.ms?.pulse,t,dt);/* 飛彈與曲射砲：按一下打一輪，按住不會裝填好就自己再打；背包道具仍要按住 */if(P.ms)P.ms.pulse=false}
// back-mounted missile pack: 4-round salvo that homes on the locked part
function fireBack(on,t,dt){const S=P.ms;if(!S)return;if(S.type=='rep'||S.type=='amm'){useKit(S,on,dt);return}const rel=(has('fY')?.85:1)*(kf().rel||1);if(S.type=='how'){const p=P.parts.how,live=p.alive&&S.ammo>0,el=$('#bm'),cd=7*rel;S.cd-=dt;el.classList.toggle('off',!live);el.style.setProperty('--r',clamp(S.cd/cd,0,1));
  if(live&&on&&S.cd<=0){S.cd=cd;S.ammo--;P.noise=3;dia();const tt=t.clone();tt.x+=rand(-1.5,1.5);tt.z+=rand(-1.5,1.5);tt.y=height(tt.x,tt.z);const m=P.muzH.getWorldPosition(v());launch(P,m,tt,.85,{big:true,mark:tt.clone()});gunBlast(m,tt,.8);SND.can(1.1);shake=Math.max(shake,.25)}return}const ps=['podL','podR'].filter(k=>P.parts[k].alive),live=ps.length&&S.ammo>0,el=$('#bm'),cd=9*(kf().rel||1);S.cd-=dt;el.classList.toggle('off',!live);el.style.setProperty('--r',clamp(S.cd/cd,0,1));
 if(live&&on&&S.cd<=0&&!S.salvo){S.salvo=Math.min(4,S.ammo);S.st=0;S.cd=cd;S.tg=t.clone();S.home=free?aimPart:foe&&foe.alive?(foe.parts[tgt]?.alive?foe.parts[tgt]:foe.parts.hull):null}
 if(S.salvo&&ps.length){S.st-=dt;if(S.st<=0){S.st=.18;const k=ps[S.salvo%ps.length];S.salvo--;S.ammo--;P.noise=3;dia();const tt=S.tg.clone();tt.x+=rand(-1,1);tt.z+=rand(-1,1);launch(P,P.muzP[k].getWorldPosition(v()),tt,.5,{home:S.home&&S.home.alive?S.home:null});shake=Math.max(shake,.1)}}}
// 背包道具：停下來按住不動才會完成（維修 4 秒、補彈 3 秒），移動就中斷；背包被打掉就沒了
function useSmoke(){if(!P||!P.alive||mod.sup!='smoke'||!(P.smkN>0)||P.smkT>G.uTime.value)return;P.smkN--;P.smkT=G.uTime.value+8;label(P.pos.clone().add(v(0,4,0)),'煙幕　剩 '+P.smkN,'y');if($('#bs'))$('#bs').textContent='煙幕 '+P.smkN;tone(220,140,.2,.05,'sawtooth')}
function useKit(S,on,dt){const el=$('#bm'),p=P.parts.pack,live=p&&p.alive&&S.ammo>0,T0=(S.type=='rep'?(has('aY')?3:4):3)*(mod.sup==='tools'?.75:1);el.classList.toggle('off',!live);if(!live)S.ch=0;
 if(live&&on&&!S.ch&&S.cd<=0){S.ch=T0;label(P.pos.clone().add(v(0,4,0)),S.type=='rep'?'維修中，別移動':'補彈中，別移動','y')}
 if(S.ch>0){if(P.vel.length()>1.2){S.ch=0;S.cd=.6;label(P.pos.clone().add(v(0,4,0)),'中斷','r')}else{S.ch-=dt;if(S.ch<=0){S.ch=0;S.cd=.6;S.ammo--;
   if(S.type=='rep'){const rk=has('a5')?.38:.3;for(const k in P.parts){const q=P.parts[k];if(q.alive)q.hp=Math.min(q.max,q.hp+q.max*rk)}if(has('aY')&&MP.field)for(const X of mechs())if(X.alive&&X!==P&&X.pos.distanceTo(P.pos)<(mod.sup=='radio'?15:10))for(const k in X.parts){const q=X.parts[k];if(q.alive)q.hp=Math.min(q.max,q.hp+q.max*.15)}label(P.pos.clone().add(v(0,4,0)),'維修完成','y')}
   else{for(const W of P.slots){if(!P.parts[W.key].alive)continue;if(W.w=='can')fillCan(W);else W.ammo=AM[W.w]}if(!(atLeft(P.at)>0))P.at=ATK.find(k=>atLeft(k)>0)||P.at;label(P.pos.clone().add(v(0,4,0)),'補彈完成','y')}
   el.textContent=MSN[S.type]+' '+S.ammo;dia()}}}S.cd-=dt;el.style.setProperty('--r',S.ch>0?clamp(S.ch/T0,0,1):0)}
// one arm weapon: cannon (single shots), rotary (hold), rocket pod (6-round ripple, long reload)
function fireSlot(S,on,ok,t,dt,el){const p=P.parts[S.key],live=p.alive&&(S.w=='can'?S.am[P.at]>0:S.ammo>0),sg=S.side=='R'?-1:1;S.cd-=dt;S.recoil*=Math.exp(-dt*6);if(S.barrel&&S.barrel.parent===S.par)S.barrel.position.z=-S.recoil*.6;el.classList.toggle('off',!live);
 const ej=(sz,c,k)=>{if(S.eject)chip(S.par.localToWorld(S.eject.clone()),v(Math.cos(P.ty)*sg*rand(2,3.5)*k,rand(2.5,4),-Math.sin(P.ty)*sg*rand(2,3.5)*k),sz,c)};
 if(S.w=='can'){const C=canStat(S);el.style.setProperty('--r',clamp(S.cd/C.cd,0,1));if(live&&on&&S.cd<=0&&ok){S.cd=C.cd;S.want=0;S.ammo--;S.am[P.at]--;if(atLeft(P.at)<=0)setTimeout(cycleAT,50);if(mod.muz!='flash')P.noise=3;P.rcl=Math.min(4,(P.rcl||0)+1);dia();const m=S.muz.getWorldPosition(v());shoot(P,m,t,C.sp,C.v,{pen:C.pen,dmg:C.dmg,he:C.he,big:true});flash(m,S.l?2.8:2.3,S.l?5.5:4.5);smoke(m,5,.6,{c:[.62,.58,.5],a:.8,life:.8});dust(v(m.x,height(m.x,m.z),m.z),mod.muz=='brake'?12:9,1);S.recoil=1;P.recoil=S.l?.9:.7;shake=S.l?.36:.28;SND.can(S.l?1.15:1);ej(v(.16,.16,.5),[.85,.66,.3],1)}}
 else if(S.w=='gat'){const C=LD.gat,g=live&&on;el.style.setProperty('--r',0);S.spin+=((g?1:0)-S.spin)*Math.min(1,dt*5);if(p.alive)S.rot.rotation.z+=S.spin*dt*26;
  if(g&&S.spin>.5&&S.cd<=0&&ok){S.cd=C.cd;S.ammo=Math.max(0,S.ammo-2);P.gatN=(P.gatN||0)+1;P.noise=Math.max(P.noise,1.5);if(Math.random()<.2)dia();const m=S.muz.getWorldPosition(v());shoot(P,m,t,C.sp*LD.gatSp[S.side],75,{pen:C.pen+(has('sY')&&P.gatN%4==0?20:0),dmg:C.dmg});flash(m,.95,1.2);SND.gat(1);shake=Math.max(shake,.05);ej(v(.07,.07,.24),[.95,.76,.34],1)}}
 else{const RC=(has('s2')?4.5:6)*(has('fY')?.85:1)*(kf().rel||1);el.style.setProperty('--r',clamp(S.cd/RC,0,1));if(live&&on&&S.cd<=0&&ok&&!S.salvo){S.want=0;S.salvo=Math.min(6,S.ammo);S.st=0;S.cd=RC;S.tg=t.clone()}
  if(S.salvo&&p.alive){S.st-=dt;if(S.st<=0){S.st=.1;S.salvo--;S.ammo--;P.noise=3;dia();const tt=S.tg.clone();tt.x+=rand(-armRocketSpread,armRocketSpread);tt.z+=rand(-armRocketSpread,armRocketSpread);launch(P,S.muz.getWorldPosition(v()),tt,.1);S.recoil=.5;shake=Math.max(shake,.12)}}}}
function howAI(M,tp,d,dt){const p=M.parts.how;if(!p||!p.alive||safe())return;if(M.hcd==null)M.hcd=rand(4,8);M.hcd-=dt;if(M.hcd>0||d<16||d>(M.hrng||999))return;
 M.hcd=rand(11,14)*Math.sqrt(nFight)*(spotted()?.85:1);const sc=3*(1+d/90)*(spotted()?.65:1),t=tp.clone().addScaledVector(P.vel,rand(.4,1.4));t.x+=rand(-sc,sc);t.z+=rand(-sc,sc);t.y=height(t.x,t.z);const m=M.muzH.getWorldPosition(v());
 launch(M,m,t,.85,{big:true,mark:t.clone()});gunBlast(m,t,.85);M.recoil=.8;SND.arty(m,1.1);label(t.clone().add(v(0,1,0)),'砲擊落點','r')}
function podAI(M,tp,d,off,dt,n,cdR,lab,sc0){const a=M.parts,pods=['podL','podR'].filter(k=>a[k]&&a[k].alive);if(M.pcd==null)M.pcd=rand(2,5);M.pcd-=dt;if(!pods.length){M.salvo=0;M.pwarn=false;return}if(!M.salvo&&d>(M.prng||999)){M.pwarn=false;M.pcd=Math.max(M.pcd,1.6);return}
 if(M.pcd<1.5&&!M.pwarn&&!M.salvo&&d>10){M.pwarn=true;label(wp(a.hull),lab,'y')}
 if(M.pwarn&&Math.random()<.4){const m=M.muzP[pods[0]].getWorldPosition(v());fx.add({x:m.x,y:m.y,z:m.z,vx:0,vy:0,vz:0,k:1,s:.45,life:.06,a:1,fade:0,c:[1,.3,.2]})}
 if(M.pwarn&&M.pcd<=0&&off<.3&&!M.salvo){M.salvo=n;M.sT=0;M.pwarn=false;M.tgt=tp.clone().addScaledVector(P.vel,d/16*rand(.5,1.1))}
 if(M.salvo){M.sT-=dt;if(M.sT<=0){M.sT=.15;const k=pods[M.salvo%pods.length];M.salvo--;const sc=a.opt&&a.opt.alive?sc0:sc0*2.2,t=M.tgt.clone();t.x+=rand(-sc,sc);t.z+=rand(-sc,sc);t.y=height(t.x,t.z);launch(M,M.muzP[k].getWorldPosition(v()),t,.55,M.air?{str:62}:{});if(M.kind=='u')M.recoil=.4;if(!M.salvo)M.pcd=rand(...cdR)*Math.sqrt(nFight)}}}
const safe=()=>mode!='field'||!!dropS||!!P&&G.uTime.value<(P.grace||0);
// 圓頂感測罩（敵方統一的眼睛）：還沒發現你時慢慢左右掃視；一進入交戰就轉過來盯著你
function eyeTrack(M,dt,fight){const p=M.eyeP&&M.parts[M.eyeP];if(p&&!p.alive)return;const tp=v().set(P.pos.x,P.pos.y+2.5,P.pos.z);
 for(const g of M.look){if(!g.parent)continue;let w;if(fight&&P.alive){const l=g.parent.worldToLocal(tp.clone());w=Math.atan2(l.x-g.position.x,l.z-g.position.z)}else w=(g.userData.y0??(g.userData.y0=g.rotation.y))+Math.sin(G.uTime.value*.35+M.obj)*1.1;g.rotation.y=turn(g.rotation.y,w,(fight?2.4:.6)*dt)}}
function stepFoe(M,dt){if(!M.alive)return;const a=M.parts,eng=a.eng?a.eng.alive:true;const dx=P.pos.x-M.pos.x,dz=P.pos.z-M.pos.z,d=Math.hypot(dx,dz),to=Math.atan2(dx,dz);const GR=M.grp;
 if(M.look&&d<260)eyeTrack(M,dt,GR.state=='fight');
 if(M.kind=='e'){empAI(M,dt,d,to);return}
 if(M.kind=='m'&&M.sp.stat){if(!M.R)railInit(M);empAI(M,dt,d,to);return}
 if(GR.state!='fight'){if(P.alive&&!safe()&&(d<(GR.amb?50:M.see)*(swamp(P.pos.x,P.pos.z)>.5?.8:1)*(has('m4')?.8:1)*(LD.loud||1)||P.noise>0&&d<(GR.amb?35:70)))alert(M);else{if(M.mobile&&eng&&!GR.amb)patrol(M,dt);else M.vel.multiplyScalar(.9);return}}
 if(M===foes.find(X=>X.grp===GR)){if(safe())GR.calm+=dt*3;if((M.kind=='a'?d>130&&!groups.some(o=>o!==GR&&o.state=='fight'):d>(GR.help?150:85))||!P.alive){GR.calm+=dt;if(GR.calm>(M.kind=='a'?30:8)){GR.state='patrol';GR.help=0;GR.wi=0;GR.lured=0;GR.lt0=null;GR.sprung=0;M.warn=M.pwarn=false;M.salvo=0}}else GR.calm=0}
 if(a.eng&&!eng){a.hull.hp-=3*dt;dia();if(a.hull.hp<=0){breakPart(a.hull,v(0,1,0));return}}
 if(M.kind=='m'){mobAI(M,dt,d,to,eng);return}
 if(M.kind=='z'){swarmAI(M,dt,d,to);return}
 if(M.kind=='d'){droneAI(M,dt,d,to);return}
 if(M.kind=='b'){planeAI(M,dt,d,to);return}
 if(M.kind=='r'||M.kind=='y'){carAI(M,dt,d,to);return}
 if(M.kind=='o'){siloAI(M,dt,d,to);return}
 if(M.kind=='j'){M.antG.rotation.y+=dt*(M.parts.ant.alive?1.1:0);return}
 if(M.kind=='v'){airAI(M,dt,d,to);return}
 M.dT-=dt;if(M.dT<0){M.dT=rand(3,7);M.dir=Math.random()<.5?-1:1}
 let sp=0;X.set(0,0,0);const[gx,gz,k,face]=M.mobile&&eng?roleGoal(M,d,to):[0,0,0,to],gdx=gx-M.pos.x,gdz=gz-M.pos.z,gd=Math.hypot(gdx,gdz)||1,sup='fs cm sn bs'.includes(M.role||'x')&&k<0,lr=GR.lure&&!GR.lured,str=lr?.05:M.role=='hu'||GR.rout>0||sup||GR.broken&&k>0?.15:.6;
 if(M.mobile&&eng&&M.kind!='t'&&!M.br){sp=(M.lost?1:M.kind=='i'?1.3:M.kind=='n'?4.6:M.kind=='s'?4.4:M.kind=='u'?2.5:2.1)*(M.role=='hu'&&k>0?(M.kind=='u'?1.75:1.35):1)*(sup?1.3:GR.broken&&k>0?1.3:1)*(lr?1.5:1);X.set(gdx/gd*k+dz/d*M.dir*str,0,gdz/gd*k-dx/d*M.dir*str).normalize().multiplyScalar(sp);M.yaw=turn(M.yaw,face+M.dir*.25,(M.lost?.2:.45)*dt)}
 if(M.kind=='t'&&M.mobile&&eng){const kk=k<0?(sup?-.9:-.6):k,f=kk*(M.big?2.1:3.2)*(M.role=='hu'&&k>0?1.4:1)*(GR.broken&&k>0?1.25:1)*Math.max(0,Math.cos(wrap(face-M.yaw)));M.yaw=turn(M.yaw,face,.5*dt);X.set(Math.sin(M.yaw)*f,0,Math.cos(M.yaw)*f);sp=Math.abs(f);if(sp>1&&Math.random()<dt*8)dust(M.body.localToWorld(v(Math.random()<.5?1.55:-1.55,0,-2.9)),2,.8)}
 X.multiplyScalar(M.hover?1.15:1-.4*swamp(M.pos.x,M.pos.z));M.vel.lerp(X,Math.min(1,dt*2));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;if(sp)block(M,2.6);
 const tp=wp(P.parts[M.aimAt&&P.parts[M.aimAt].alive?M.aimAt:'hull']);if(!P.alive){M.vel.multiplyScalar(.9);return}
 if(M.kind=='g'){if(a.mg.alive&&d<45){aim(M,tp,1.4,dt);M.ty=M.yaw+clamp(wrap(M.ty-M.yaw),-1.05,1.05);const off=Math.abs(wrap(to-M.ty));M.bt-=dt;if(M.bt<-1.3)M.bt=rand(1.2,2);
   if(M.bt>0&&off<.2){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.09;const m=M.muz2.getWorldPosition(v());shoot(M,m,tp,.03,70,{pen:42,dmg:2.4});flash(m,.7,.9);SND.gat()}}}return}
 if(M.kind=='q'){if(a.tur.alive&&a.gun.alive&&d<60){aim(M,tp.clone().addScaledVector(P.vel,d/80),1.5,dt);M.pitch=Math.max(M.pitch,-.3);const off=Math.abs(wrap(to-M.ty));M.bt-=dt;if(M.bt<-1.6)M.bt=rand(1.4,2.4);
   if(M.bt>0&&off<.18){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.05;M.qi=((M.qi||0)+1)%4;const m=M.muzQ[M.qi].getWorldPosition(v());shoot(M,m,tp,.035,72,{pen:45,dmg:2.6});flash(m,.6,.8);if(M.qi%2)SND.gat()}}}return}
 if(M.kind=='k'){if(a.tur.alive&&d<105){const t=tp.clone().addScaledVector(P.vel,d/75*rand(.3,.9));aim(M,t,.55,dt);const off=Math.abs(wrap(Math.atan2(t.x-M.pos.x,t.z-M.pos.z)-M.ty));M.cd-=dt;
   if(a.gun.alive){if(M.cd<1.3&&!M.warn&&off<.4){M.warn=true;label(M.muz.getWorldPosition(v()),'反戰車砲瞄準','r')}
    if(M.cd<=0&&off<.06){M.cd=rand(5,6.5)*Math.sqrt(nFight);M.warn=false;const m=M.muz.getWorldPosition(v());shoot(M,m,t,a.opt.alive?.008:.035,75,{pen:205,dmg:120,big:true});flash(m,3.6,7);smoke(m,10,1.1,{c:[.64,.6,.52],a:.85,life:1.2});dust(v(m.x,height(m.x,m.z),m.z),18,1.5);M.recoil=1.5;SND.can(1.3);if(d<50)shake=Math.max(shake,.12)}}}return}
 if(M.kind=='a'){if(a.tur.alive&&!safe()){const pp=M.pitch;aim(M,tp,.35,dt);if(Math.abs(wrap(to-M.yaw))>.4)M.yaw=turn(M.yaw,to,.14*dt);M.ty=M.yaw+clamp(wrap(M.ty-M.yaw),-.45,.45);M.pitch=pp+clamp(.35+.45*clamp(d/120,0,1)-pp,-dt*.4,dt*.4);M.cd-=dt;
   if(a.gun.alive){if(M.cd<2.2&&!M.warn){M.warn=true;label(wp(a.hull),'砲兵裝填','y')}
    if(M.cd<=0&&Math.abs(wrap(to-M.ty))<.12){M.cd=rand(14,18)*Math.sqrt(nFight)*(spotted()?.8:1);M.warn=false;const sc=(a.opt.alive?6:11)*(1+d/200)*(spotted()?.55:1),t=tp.clone().addScaledVector(P.vel,rand(.5,1.6));t.x+=rand(-sc,sc);t.z+=rand(-sc,sc);t.y=height(t.x,t.z);const m=M.muz.getWorldPosition(v());
     launch(M,m,t,.85,{big:true,mark:t.clone()});gunBlast(m,t,1.2);M.recoil=1.4;SND.arty(m,1.4);label(t.clone().add(v(0,1,0)),'砲擊落點','r')}}}}
 else if(M.kind=='s')scoutAI(M,tp,d,to,dt);
 else if(M.kind=='c')cmdAI(M,tp,d,to,dt);
 else if(M.kind=='w')spgAI(M,tp,d,to,dt);
 else if(M.kind=='n')spiderAI(M,tp,d,to,dt);
 else if(M.kind=='i')bossAI(M,tp,d,to,dt);
 else if(M.kind=='u'){if(a.tur.alive){aim(M,tp,eng?.8:.3,dt);M.pitch+=clamp(.42-M.pitch,-dt,dt);podAI(M,tp,d,Math.abs(wrap(to-M.ty)),dt,6,[8,10],'火箭鎖定',2.2)}}
 else if(a.tur.alive){const lead=M.ld??.4,t=tp.clone().addScaledVector(P.vel,d/40*lead);let off=aim(M,t,eng?.9:.3,dt);if(M.cas){M.ty=M.yaw+clamp(wrap(M.ty-M.yaw),-.2,.2);off=Math.abs(wrap(Math.atan2(t.x-M.pos.x,t.z-M.pos.z)-M.ty))}M.cd-=dt;if(M.muzP)podAI(M,tp,d,off,dt,4,[9,12],'飛彈鎖定',2.6);if(M.how)howAI(M,tp,d,dt);if(a.gun.alive){const inR=d<=(M.rng||999);if(M.cd<(M.big?1.8:.9)&&!M.warn&&inR){M.warn=true;label(M.muz.getWorldPosition(v()),M.big?'重砲瞄準中':'瞄準中',M.big?'r':'y')}if(M.warn&&Math.random()<.4){const m=M.muz.getWorldPosition(v());fx.add({x:m.x,y:m.y,z:m.z,vx:0,vy:0,vz:0,k:1,s:.5,life:.06,a:1,fade:0,c:[1,.3,.2]})}
   if(M.cd<=0&&inR&&off<(M.big?.08:.15)){M.cd=(M.big?rand(6,7.2):rand(3.2,4.4))*Math.sqrt(nFight)*(cmdK(M)<1?.88:cmdK(M)>1?.75:1);M.warn=false;M.ld=rand(0,1);M.aimAt=['hull','plL','plR','legL','legR','gat','cannon','plF'][rand(8)|0];const m=M.muz.getWorldPosition(v());if(M.big){shoot(M,m,t,a.opt.alive?.012:.05,58,{pen:190,dmg:140,big:true});flash(m,4.2,8);smoke(m,14,1.3,{c:[.62,.58,.5],a:.85,life:1.5});dust(v(m.x,height(m.x,m.z),m.z),22,1.8);M.recoil=1.8;SND.can(1.5);if(d<60)shake=Math.max(shake,.15)}else{shoot(M,m,t,a.opt.alive?.02:.07,M.kind=='t'?48:40,{pen:M.kind=='t'?120:100,dmg:M.kind=='t'?68:55,big:true});flash(m,2.8,5);smoke(m,6,.75,{c:[.6,.56,.5],a:.8,life:.9});dust(v(m.x,height(m.x,m.z),m.z),10,1.1);M.recoil=1.1;SND.can(1.1)}}}}
 if(a.mg&&a.mg.alive){M.mcd-=dt;M.mgH.rotation.y=clamp(wrap(to-M.yaw),-.7,.7);if(M.mcd<0&&Math.abs(wrap(to-M.yaw))<.75&&d<22){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.11;const m=M.muz2.getWorldPosition(v());shoot(M,m,tp,.045,60,{pen:26,dmg:1.8});flash(m,.6,.7);SND.gat()}if(M.mcd<-1)M.mcd=rand(2.5,4.5)}}}
// ---- 接管火砲與工事（emplace.js，kind 'e'）：照 DESIGN「等級一德軍火砲與工事：遊戲數值」的射程、間隔、穿甲、高爆 ----
let PRE=[];// 迫擊砲預先標定點（世界座標，地圖建好時填）
const spotAny=()=>groups.some(o=>o.state=='fight'&&!o.raid);
// 接敵回報：交戰中的敵人真的看得到你（距離內、有視線），就把你當下的座標回報上去；回報立刻傳到砲兵（主人 2026-12-18：不用等五秒），10 秒沒新回報就失效
const REP={t:-1e9,t0:-1e9,p:new T.Vector3()};
function repStep(){const now=G.uTime.value;if(!P||!P.alive||safe())return;let by=spotted();
 if(!by){let n=0;const tp=wp(P.parts.hull);for(const M of foes){if(!M.alive||!M.grp||M.grp.state!='fight'||M.grp.raid)continue;const R=M.kind=='e'?(M.sp.see||0):(M.see||0),d=M.pos.distanceTo(P.pos);if(!R||d>R*1.1)continue;if(++n>8)break;
  const e=M.kind=='e'?M.muz.getWorldPosition(v()).add(v(0,.5,0)):wp(M.parts.hull).add(v(0,1.5,0));if(M.air||los(e,tp)){by=true;break}}}
 if(by){if(now-REP.t>15)REP.t0=now;REP.t=now;REP.p.copy(P.pos)}}
// 平衡比較（DEV）：artyMode 0＝現行（口徑裝填、發現才打）；1＝舊間隔、發現才打；2＝v0.68.1 原本（有小隊交戰就打、打你當下位置、舊間隔）
// 主人 2026-12-18 15:33：先照原本的（舊間隔），等全部單位完成再做平衡 → 預設 1＝舊間隔＋發現才打
let artyMode=1;const ARTY_CD=[{c677:7,pak43:7,tbmo:5,gw34:7,m272:24},{c677:6,pak43:6,tbmo:4,gw34:5,m272:9},{c677:6,pak43:6,tbmo:4,gw34:5,m272:9}];for(const k in ARTY_CD[artyMode])EMP[k].cd=ARTY_CD[artyMode][k];
const repOK=()=>artyMode==2?spotAny():G.uTime.value-REP.t<10;
const roleOK=(M,r)=>M.sp.P.every(x=>x[4]!=r||!M.parts[x[0]]||M.parts[x[0]].alive);
// 觀測所看得到你：150 公尺內、有視線（砲兵精準射擊的條件，DESIGN 第三節第 7 項）
function obsSees(id='ost',R=150){for(const M of foes){const mob=id=='ost'&&M.kind=='m'&&M.sp.spot&&M.up>.98;if(!M.alive||M.eid!==id&&!mob||!empArmed(M))continue;const d=M.pos.distanceTo(P.pos);if(d>(mob?M.sp.see:R))continue;const e=M.parts[mob?M.sp.spot:id=='ost'?'sch':'rf'];if(e&&los(wp(e),wp(P.parts.hull)))return M}return null}
function empAI(M,dt,d,to){const S=M.sp,a=M.parts,GR=M.grp;if(!P.alive)return;
 if(GR.state!='fight'&&S.see&&d<S.see*(swamp(P.pos.x,P.pos.z)>.5?.8:1)*(LD.loud||1)&&!safe())alert(M);
 const tr=roleOK(M,'tur')?S.tr:0,eye=roleOK(M,'eye'),fk=roleOK(M,'feed')?1:2.5,pw=roleOK(M,'pow'),tp=wp(P.parts[M.aimAt&&P.parts[M.aimAt].alive?M.aimAt:'hull']);
 const clampArc=()=>{if(S.arc!=null)M.ty=M.yaw+clamp(wrap(M.ty-M.yaw),-S.arc,S.arc)},inArc=()=>S.arc==null||Math.abs(wrap(to-M.yaw))<S.arc+.05;
 const used=()=>{if(!pw){M.res--;if(!empArmed(M))kill(M,false)}};
 if(!empArmed(M)||safe())return;
 const live=GR.state=='fight';
 // 托布魯克坑：坑頂齊地，武器裝在升降柱上，交戰時才升出坑口（升到頂才能射擊），平時縮回坑裡
 if(S.lift){const up=live&&d<S.rng+20||MAP.k=='l1n'&&beachSupport(M)&&P.pos.z<M.pos.z;M.lift=clamp(M.lift+(up?.7:-.4)*dt,0,1);M.tur.position.y=M.tur0.y+M.lift*S.lift/2;if(up&&M.lift<1){if(!M.liftL){M.liftL=1;label(M.muz.getWorldPosition(v()).add(v(0,1,0)),'升出坑口','y')}return}if(!up)M.liftL=0}
 // PaK 40：輪轂馬達自己換陣地，每打兩發往旁邊挪幾公尺（移動中不能開火）
 if(S.shift&&M.mv!=null){const st=Math.sign(M.mv-M.off)*Math.min(Math.abs(M.mv-M.off),1.2*dt);M.off+=st;M.tur.position.x=M.tur0.x+M.off/2;if(Math.abs(M.mv-M.off)<.05)M.mv=null;if(live&&tr)aim(M,tp,tr*.5,dt);return}
 // Opel 卡車：平時沿跑道邊來回開，交戰時停車射擊，打完一個彈夾就開到別處
 if(S.drive){if(!M.home){M.home=M.pos.clone();M.dv=null}
  if(M.dv==null&&(!live||d>S.rng+15)&&(M.dvT=(M.dvT??rand(3,8))-dt)<=0){M.dvT=rand(6,12);M.dv=v(M.home.x+rand(-30,30),0,M.home.z+rand(-6,6))}
  if(M.dv){const dx=M.dv.x-M.pos.x,dz=M.dv.z-M.pos.z,L=Math.hypot(dx,dz);if(L<1.5){M.dv=null;M.vel.set(0,0,0)}else{const hd=Math.atan2(dx,dz),oy=M.yaw;M.yaw=turn(M.yaw,hd,1.1*dt);M.ty+=M.yaw-oy;const f=Math.max(0,Math.cos(wrap(hd-M.yaw)))*4.5;M.vel.set(Math.sin(M.yaw)*f,0,Math.cos(M.yaw)*f);M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;if(Math.random()<dt*5)dust(v(M.pos.x,height(M.pos.x,M.pos.z),M.pos.z),2,.8);return}}}
 if(S.mode=='obs'){if(live&&d<S.see&&tr){aim(M,tp,tr,dt)}return}
 if(S.mode=='how'){if(repOK()&&tr){M.ty=turn(M.ty,to,tr*dt)}return}
 if(S.mode=='gun'||S.mode=='auto'){if(!live||d>S.rng+15||!inArc())return;const t=tp.clone().addScaledVector(P.vel,d/S.spd*rand(.3,.9));aim(M,t,tr,dt);clampArc();if(S.big||S.mode=='auto')M.pitch=Math.max(M.pitch,-.15);
  const off=Math.abs(wrap(Math.atan2(t.x-M.pos.x,t.z-M.pos.z)-M.ty));M.cd-=dt;if(d>S.rng)return;
  if(M.cd<1.3&&!M.warn&&off<.4){M.warn=true;label(M.muz.getWorldPosition(v()),S.big?'反戰車砲瞄準':'瞄準中',S.big?'r':'y')}
  if(S.mode=='auto'){if(M.cd>0||off>.12)return;M.mt=(M.mt||0)-dt;if(M.mt>0)return;M.mt=S.mt;M.cl=(M.cl??S.clip)-1;const m=M.muz.getWorldPosition(v());shoot(M,m,t,S.sp*(eye?1:3),S.spd,{pen:S.pen,dmg:S.dmg});flash(m,1.4,2.2);SND.can(.6);if(M.cl<=0){M.cl=S.clip;M.cd=S.cd*fk*Math.sqrt(nFight);M.warn=false;used();if(S.drive&&M.home){M.dv=v(M.home.x+rand(-30,30),0,M.home.z+rand(-6,6));label(M.muz.getWorldPosition(v()).add(v(0,1.5,0)),'換位置','y')}}return}
  if(M.cd<=0&&off<(S.big?.06:.1)){const m=M.muz.getWorldPosition(v());if((MAP.k=='l1n'&&M.pos.z<-300&&!beachClearLine(M,m,tp))||(d>60&&!los(m,tp))){M.cd=.8;return}
   M.cd=S.cd*fk*rand(.9,1.15)*Math.sqrt(nFight);M.warn=false;M.aimAt=['hull','plL','plR','legL','legR','gat','cannon','plF'][rand(8)|0];
   shoot(M,m,t,S.sp*(eye?1:3),S.spd,{pen:S.pen,dmg:S.dmg,big:true});flash(m,S.big?3.6:2.6,S.big?7:5);smoke(m,S.big?10:6,S.big?1.1:.75,{c:[.64,.6,.52],a:.85,life:1.2});dust(v(m.x,height(m.x,m.z),m.z),S.big?18:10,S.big?1.5:1.1);if(S.har<100)M.recoil=S.big?1.5:1.1;if(S.shift&&(M.sh=(M.sh||0)+1)%2==0){M.mv=clamp(M.off+(Math.random()<.5?-1:1)*rand(3,S.shift),-S.shift,S.shift);label(M.muz.getWorldPosition(v()).add(v(0,1.5,0)),'換陣地','y')}SND.can(S.big?1.3:1);if(d<50)shake=Math.max(shake,.1);used()}return}
 if(S.mode=='mg'){if(!live||d>S.rng||!inArc())return;aim(M,tp,tr,dt);clampArc();const off=Math.abs(wrap(to-M.ty));M.bt-=dt;if(M.bt<-1.3)M.bt=rand(1.2,2);
  if(M.bt>0&&off<.2){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=S.mt;const m=M.muz.getWorldPosition(v());if(MAP.k=='l1n'&&M.pos.z<-300&&!beachClearLine(M,m,tp))return;shoot(M,m,tp,S.sp*(eye?1:2),70,{pen:S.pen,dmg:S.dmg});flash(m,.6,.9);if((M.gs=(M.gs||0)+1)%2)SND.gat();if(M.gs%40==0)used()}}return}
 // 曲射：迫擊砲、火箭砲、海岸砲。只要你被發現（有小隊在交戰）就打；海岸砲還要射擊指揮所活著才準
 // 主人 2026-12-18：曲射火力要真的發現你才打：自己看得到你、觀測所／射擊指揮所看得到你（打你現在的位置），
 // 或別的部隊看到你、把座標回報上來（打回報時你所在的位置，你走開了就打空）
 if(d>S.rng||d<(S.min||0))return;if(S.mode=='coast'&&!inArc())return;
 const fcS=S.mode=='coast'&&!!obsSees('fcp',420),own=live&&d<(S.see||0)&&(M.losT=(M.losT||0)-dt)<=0&&(M.losT=.5,M.losV=los(M.muz.getWorldPosition(v()),tp),M.losV)||live&&M.losV&&d<(S.see||0),
  exact=own||fcS||!!obsSees()||artyMode==2&&spotAny(),rp=repOK();if(!exact&&!rp)return;const base=exact?tp:REP.p.clone().setY(height(REP.p.x,REP.p.z)+1);
 if(tr){M.ty=turn(M.ty,to,tr*dt);clampArc()}M.pitch=S.mode=='rock'?.7:S.mode=='coast'?.25:0;M.cd-=dt;
 const fire=sc=>{const t=exact?base.clone().addScaledVector(P.vel,rand(.4,1.4)):base.clone();const r=rand(0,sc),q=rand(6.283);t.x+=Math.cos(q)*r;t.z+=Math.sin(q)*r;t.y=height(t.x,t.z);const m=M.muz.getWorldPosition(v());return[m,t]};
 if(S.mode=='rock'){if(M.sl>0){M.st-=dt;if(M.st>0)return;M.st=S.st;M.sl--;const[m,t]=fire(S.sc*(eye?1:2));launch(M,m,t,.7,{sr:S.he[0],sd:S.he[1],mark:t.clone()});smoke(m,8,1.4,{c:[.8,.78,.72],a:.9,life:3});if(!M.sl){M.cd=roleOK(M,'feed')?S.cd*Math.sqrt(nFight):1e9;used()}return}
  if(M.cd<4&&!M.warn&&d<60){M.warn=true;label(M.muz.getWorldPosition(v()).add(v(0,2,0)),'火箭砲裝填完成','r')}
  if(M.cd<=0&&Math.abs(wrap(to-M.ty))<.15){M.sl=S.salvo;M.st=0;M.warn=false;banner('火箭齊射來襲');tone(300,140,.8,.06,'sawtooth')}return}
 if(M.cd<1.5&&!M.warn&&d<60){M.warn=true;label(M.muz.getWorldPosition(v()).add(v(0,1.5,0)),S.wl||(S.mode=='coast'?'海岸砲裝填':'迫擊砲裝填'),'y')}
 if(M.cd>0||Math.abs(wrap(to-M.ty))>.15)return;M.warn=false;
 if(S.mode=='mort'){const pre=PRE.some(([x,z])=>Math.hypot(base.x-x,base.z-z)<14);const[m,t]=fire((pre?3:S.sc)*(eye?1:2));M.cd=S.cd*fk*rand(.9,1.2)*Math.sqrt(nFight);launch(M,m,t,S.blast?.9:1.15,{big:true,sr:S.he[0],sd:S.he[1],mark:t.clone()});if(S.blast){gunBlast(m,t,2);SND.arty(m,2);shake=Math.max(shake,.1)}else{flash(m,1.2,2);smoke(m,4,.6);SND.can(.7)}label(t.clone().add(v(0,1,0)),S.lbl||(pre?'迫擊砲（預先標定）':'迫擊砲落點'),'r');if(S.blast)banner('陵寢列車砲開火：注意紅色落點');used();return}
 if(S.mode=='coast'){const fc=foes.some(X=>X.alive&&X.eid=='fcp'&&empArmed(X));const[m,t]=fire(S.sc*(fc?1:3)*(1+d/400));M.cd=S.cd*fk*rand(.95,1.25)*(artyMode?1.3:1);launch(M,m,t,.32,{big:true,sr:S.he[0],sd:S.he[1],mark:t.clone()});gunBlast(m,t,1.4);SND.arty(m,1.6);label(t.clone().add(v(0,1,0)),'海岸砲落點','r');used()}}
// ---- 灘頭預先標定火力（主人 2026-12-19：「最一開始登陸的地方有一段完全沒有敵人純走路……怎麼會沒有搶灘登陸時的感覺」）----
// 考據（奧馬哈）：守軍不必看到人才開火。機槍裝在 Lafette 34 三腳架上，照事先量好的固定射線掃整片潮間帶；迫擊砲與野砲把潮間帶預先標定成方格，
// 看到登陸艇靠岸就照方格落彈。卵石堤後面是死角，才有掩護。
// 做法：座機在低潮線到卵石堤後（離低潮線 -6～155 公尺）之間，灘頭還能打的機槍朝你周圍掃射、迫擊砲朝你周圍落彈（野砲砲廓與側射砲廓 v0.76.0 起擺在卵石堤頂，直接照射界打）；打掉一座就少一份火力。
// 只算自己的座機，不送給隊友（每位隊員各自在自己的畫面算，避免重複）；一進潮間帶就讓灘頭據點進入交戰，接著由一般 AI 接手。
const BF={sites:[],walls:[],on:0,mgT:2,moT:4,q:[],tip:0,st:{mg:0,mo:0}};
const BF_MG=['tbmg','fmg'],BF_MO=['tbmo','gw34'];
function bfSrc(ids,R){return foes.filter(M=>M.alive&&M.kind=='e'&&ids.includes(M.eid)&&empArmed(M)&&M.pos.z<-200&&Math.hypot(M.pos.x-P.pos.x,M.pos.z-P.pos.z)<R)}
// 視距外也可能有砲廓。依模型判斷遮擋，不依攝影機的顯示距離。
const beachRay=new T.Raycaster()
function beachClearLine(M,m,t){
 const d=t.clone().sub(m),len=d.length()
 if(len<.1)return false
 d.normalize()
 for(let k=1;k<len-.3;k+=1.5)if(m.y+d.y*k<height(m.x+d.x*k,m.z+d.z*k)+.08)return false
 beachRay.set(m,d);beachRay.far=len-.1
 for(const B of BF.sites){
  if(B===M||!B.root.parent)continue
  const along=(B.pos.x-m.x)*d.x+(B.pos.z-m.z)*d.z
  if(along< -15||along>len+15||Math.abs((B.pos.x-m.x)*d.z-(B.pos.z-m.z)*d.x)>15)continue
  if(beachRay.intersectObjects(B.parts.hull.meshes,false).length)return false
 }
 return !beachRay.intersectObjects(BF.walls,false).some(hit=>hit.object.parent)
}
function beachSupport(M){
 return M.eid==='tbmg'&&M.pos.z< -500&&Math.abs(M.pos.x)<215||M.eid==='fmg'&&M.grp.bluff
}
function beachAim(M,t){
 const dx=t.x-M.pos.x,dz=t.z-M.pos.z
 return dz<0&&Math.abs(dx)<=110&&Math.abs(wrap(Math.atan2(dx,dz)-M.yaw))<=(M.sp.arc??1.05)
}
function beachGuns(t){
 return BF.sites.filter(M=>{
  if(!M.alive||!beachSupport(M)||!empArmed(M)||M.lift<1&&M.sp.lift)return false
  return beachAim(M,t)&&beachClearLine(M,M.muz.getWorldPosition(v()),t)
 })
}
function bfQuiet(f){const a=MP.applying;MP.applying=true;try{f()}finally{MP.applying=a}}
function bfQ(dt){for(let i=BF.q.length-1;i>=0;i--){const b=BF.q[i];b.t-=dt;if(b.t>0)continue;BF.q.splice(i,1);if(!b.M.alive||!empArmed(b.M))continue;const m=b.M.muz.getWorldPosition(v());if(b.M.sp.lift&&b.M.lift<1||!beachAim(b.M,b.at)||!beachClearLine(b.M,m,b.at))continue;bfQuiet(()=>shoot(b.M,m,b.at,.003,180,{pen:15,dmg:b.dmg??2.4,lr:1}));flash(m,.6,.9);if(b.snd)SND.gat()}}
// 一串機槍彈：從 M 打向 c 周圍、橫掃 w 公尺
function bfBurst(M,c,r0,w,dmg){
 M.ty=Math.atan2(c.x-M.pos.x,c.z-M.pos.z);pose(M,0)
 const a0=rand(6.283),r=rand(0,r0),sw=Math.random()<.5?1:-1,n=8+(rand(6)|0);for(let i=0;i<n;i++){const k=i/(n-1)-.5,at=v(c.x+Math.cos(a0)*r+sw*k*w,0,c.z+Math.sin(a0)*r+k*3);at.y=Math.max(0,height(at.x,at.z))+rand(.5,2.4);BF.q.push({M,at,t:i*.055,snd:i%2==0,dmg})}}
function beachFire(dt){if(BF.off||MAP.k!='l1n'||mode!='field'||!P||!P.alive||over){BF.q.length=0;return}bfQ(dt);if(landS)return;
 const grace=safe();
 const u=P.pos.z-shoreL(L1.s*P.pos.x);if(u<-6||u>L1.TIDE+L1.SHW+4){BF.on=0;return}
 if(!BF.on&&!grace){BF.on=1;BF.mgT=rand(.6,1.4);BF.moT=rand(2,3.5);if(!MP.client)for(const M of bfSrc([...BF_MG,...BF_MO,'c677','r667'],300))alert(M);if(!BF.tip){BF.tip=1;banner('潮間帶在預先標定的火網裡：快衝到卵石堤後面')}}
 const cover=u>L1.TIDE+2;// 卵石堤背面：機槍的固定射線打不到，只剩曲射
 BF.mgT-=dt;if(BF.mgT<=0&&!cover){const S=beachGuns(v(P.pos.x,P.pos.y+1.6,P.pos.z));BF.mgT=S.length?rand(1.4,2.6)/Math.sqrt(S.length):3;if(S.length){BF.st.mg++;bfBurst(S[rand(S.length)|0],P.pos,grace?14:8,9,grace?0:2.4)}}
 BF.moT-=dt;if(BF.moT<=0&&!grace){const S=bfSrc(BF_MO,340);BF.moT=S.length?rand(3.5,6)/Math.sqrt(S.length):5;if(S.length){BF.st.mo++;const M=S[rand(S.length)|0],S2=M.sp,a=rand(6.283),r=rand(5,28),t=v(P.pos.x+Math.cos(a)*r,0,P.pos.z+Math.sin(a)*r+P.vel.z*rand(.5,1.5));t.y=Math.max(0,height(t.x,t.z));const m=M.muz.getWorldPosition(v()),he=S2.he||[7.1,48];
  bfQuiet(()=>launch(M,m,t,1.15,{big:true,sr:he[0],sd:he[1],mark:t.clone()}));flash(m,1.2,2);SND.can(.7)}}}
// ---- 灘頭的戰場氣氛（主人 2026-12-19「怎麼沒有下船就讓我感覺到烽火連天的感覺而是在散步」）----
// 座機在灘頭（崖腳以南）時才跑：
// 1. 整片灘頭的砲擊：守軍的迫擊砲、野砲、海岸砲、榴彈砲還在，就照預先標定的方格往整片灘頭落彈（不只打你），視野內離你 12～150 公尺每 0.5～1.3 秒一發；
//    水裡是水柱、沙上是土柱；偶爾落在你附近，6 公尺內才傷到你。打掉越多砲，落得越稀。
// 2. 燃燒的殘骸（BD.burn）持續冒火冒黑煙；崖坡草地被艦砲打著了，冒灰白濃煙（考據：奧馬哈崖上草火的煙遮住了崖頂）。
// 3. 後續波次的登陸艇：每 9～15 秒從海上開來一艘，靠岸放跳板，四成會被打中起火。
// 4. 每次出擊重新擺：擱淺燒毀的登陸艇、灘頭彈坑、崖坡草火的位置（beachDress）。連線時用同一個種子，大家看到的一樣。
const BD={props:[],burn:[],smk:[],lc:[],bT:1,lT:4,eT:0};
const BAR=['gw34','tbmo','h669','c677','m272','lefh','sfh','nw41'];
function bdRng(seed){let s=seed>>>0||1;return()=>{s=(s+0x6D2B79F5)>>>0;let t=s;t=Math.imul(t^(t>>>15),t|1);t^=t+Math.imul(t^(t>>>7),t|61);return((t^(t>>>14))>>>0)/4294967296}}
function beachClear(){BF.q.length=0;BF.on=BF.tip=BF.mgT=BF.moT=0;BF.sites=[];BF.walls=[];for(const p of BD.props){scene.remove(p.mesh);const i=props.indexOf(p);if(i>=0)props.splice(i,1)}for(const o of BD.lc)scene.remove(o.c.g);BD.props=[];BD.burn=[];BD.smk=[];BD.lc=[]}
function beachDress(seed){beachClear();if(MAP.k!='l1n')return;
 BF.sites=foes.filter(m=>m.kind==='e'&&m.pos.z<-300)
 BF.walls=props.filter(p=>p.z<-300&&(p.kind==='solid'||p.kind==='house')).map(p=>p.mesh)
 for(const mesh of BF.walls)mesh.updateWorldMatrix(true,true)
 const R=bdRng(seed),s=L1.s,rr=(a,b)=>a+R()*(b-a);
 // 擱淺燒毀的登陸艇：3～5 艘，散在低潮線到第一道障礙帶之間
 const n=3+(R()*3|0);for(let i=0;i<n;i++){const X=rr(-195,195),u=rr(-4,40),z=shoreL(X)+u,x=s*X,{g}=lcraft(scene,true);g.position.set(x,Math.max(-.6,height(x,z))-.35,z);g.rotation.set(rr(-.04,.08),rr(-.9,.9),rr(-.12,.12));g.updateMatrixWorld(true);
  const p={mesh:g,m:g.children[0].material,r:3,hp:1e9,kind:'solid',col:0x3a3833,x,z};g.userData.prop=p;g.traverse(c=>{c.userData.prop=p});props.push(p);BD.props.push(p);if(R()<.75)BD.burn.push(v(x,Math.max(0,height(x,z))+1.4,z))}
 // （v0.87.1 移除灘頭水平圓盤假彈坑：潮溝與坡面上會懸空穿模）
 // 崖坡草火：4～6 處
 const m2=4+(R()*3|0);for(let i=0;i<m2;i++){const X=rr(-200,200);if(L1.DR.some(d=>Math.abs(X-d.X)<d.w1))continue;const z=L1.cliffF(X)+rr(12,70),x=s*X;BD.smk.push(v(x,height(x,z)+.5,z))}}
function beachAmb(dt){if(MAP.k!='l1n'||mode!='field'||!P)return;const VP=spec||P,onB=VP.pos.z<L1.cliffF(L1.s*VP.pos.x)+30;
 BD.eT-=dt;if(BD.eT<=0){BD.eT=.12;for(const b of BD.burn){if(b.distanceTo(VP.pos)>220)continue;fire(b,1.4);if(Math.random()<.6)smoke(b,1,1.4,{c:[.16,.15,.14],a:.85,life:3.2,up:1.2,vx:.9})}
  for(const b of BD.smk){if(b.distanceTo(VP.pos)>320)continue;smoke(b.clone().add(v(rand(-6,6),0,rand(-6,6))),1,3.2,{c:[.62,.6,.56],a:.55,life:5,up:.7,vx:1.6});if(Math.random()<.35)fire(b.clone().add(v(rand(-4,4),0,rand(-4,4))),.9)}}
 stepLC(dt,onB);if(!onB||!P.alive||over)return;
 const nA=foes.filter(M=>M.alive&&BAR.includes(M.eid)&&M.pos.z<-200&&(M.kind!='e'||empArmed(M))).length;if(!nA)return;
 BD.bT-=dt;if(BD.bT>0)return;BD.bT=rand(.4,1)*Math.min(4,9/(nA+2));
 const s=L1.s,near=Math.random()<.12,a=rand(6.283),r=near?rand(4,10):Math.random()<.7?rand(10,55):rand(55,150),at=v(VP.pos.x+Math.cos(a)*r,0,VP.pos.z+Math.abs(Math.sin(a))*r*(Math.random()<.7?-1:1)*.6);
 const X=s*at.x;if(Math.abs(X)>210||at.z>L1.cliffF(X)+6)return;const u=at.z-shoreL(X);if(u<-60)return;at.y=Math.max(0,height(at.x,at.z));
 if(u<0){dust(at,30,2.6,[.84,.9,.92]);dust(at.clone().add(v(0,4,0)),14,1.9,[.9,.94,.95]);dust(at.clone().add(v(0,9,0)),6,1.3,[.92,.95,.96])}
 else{boom(at.clone().add(v(0,.3,0)),.9);dust(at,22,2.2,[.55,.47,.36]);dust(at.clone().add(v(0,5,0)),10,1.6,[.5,.44,.36])}
 SND.boom(r<40?.8:.45);if(r<30)shake=Math.max(shake,.25*(1-r/30));
 if(P.alive&&!safe()&&at.distanceTo(P.pos)<6){DSRC='beach';splash(P,at.clone().add(v(0,1,0)),6,44)}}
// 後續波次的登陸艇（只有畫面，不算單位）
function stepLC(dt,onB){const s=L1.s;BD.lT-=dt;if(onB&&BD.lT<=0&&BD.lc.length<3){BD.lT=rand(9,15);const X=rand(-195,195);if(Math.abs(s*X-P.pos.x)>25){const zs=shoreL(X)-1,c=lcraft(scene);c.g.position.set(s*X,-.35,zs-110);BD.lc.push({c,x:s*X,zs,t:0,st:0,hit:Math.random()<.4})}}
 for(let i=BD.lc.length-1;i>=0;i--){const o=BD.lc[i],g=o.c.g;o.t+=dt;
  if(o.st==0){g.position.z=Math.min(o.zs-7.5,g.position.z+7*dt);g.position.y=-.35+Math.sin(o.t*1.8)*.15;g.rotation.z=Math.sin(o.t*1.1)*.05;if(Math.random()<dt*8)dust(v(o.x+rand(-2.4,2.4),.1,g.position.z-7.5),2,.7,[.82,.86,.86]);
   if(o.hit&&!o.burn&&g.position.z>o.zs-40&&Math.random()<dt*.8){o.burn=1;const p=g.position.clone().add(v(0,1.5,3));boom(p,1.3);SND.boom(.6);o.bp=p}
   if(g.position.z>=o.zs-7.5){o.st=1;o.t=0}}
  else if(o.st==1){o.c.ramp.rotation.x=Math.min(.35,o.c.ramp.rotation.x+dt*1.6);if(o.t>28){o.st=2;o.t=0}}
  else{g.position.z-=4*dt;if(o.t>14){scene.remove(g);BD.lc.splice(i,1);continue}}
  if(o.burn){o.bp.set(g.position.x,1.6,g.position.z+2);if(Math.random()<dt*7){fire(o.bp,1.2);smoke(o.bp,1,1.3,{c:[.16,.15,.14],a:.85,life:3,up:1.2,vx:.9})}}
  g.updateMatrixWorld(true)}}
// 鐵道單位：沿 L1.RAIL（送葬列車）或 L1.SPUR（陵寢）移動，世界座標 x＝L1.s×X（出擊時東西鏡像）
function railInit(M){const L=M.sp.spur?L1.SPUR:L1.RAIL,s=L1.s;let acc=0;M.R=L.map(([X,z],i)=>{if(i){const[px,pz]=L[i-1];acc+=Math.hypot(s*(X-px),z-pz)}return[s*X,z,acc]});M.RL=acc;M.rs=M.sp.spur?acc-14:railProjS(M,M.pos.x,M.pos.z);M.rdir=Math.random()<.5?1:-1;railSet(M)}
function railProjS(M,x,z){let b=0,bd=1e18;for(const p of M.R){const q=(p[0]-x)**2+(p[1]-z)**2;if(q<bd){bd=q;b=p[2]}}return b}
function railSet(M){const R=M.R;let i=0;while(i<R.length-2&&R[i+1][2]<M.rs)i++;const a=R[i],b=R[i+1],f=clamp((M.rs-a[2])/(b[2]-a[2]||1),0,1);const ox=M.pos.x,oz=M.pos.z;M.pos.x=a[0]+(b[0]-a[0])*f;M.pos.z=a[1]+(b[1]-a[1])*f;M.pos.y=height(M.pos.x,M.pos.z);const ny=Math.atan2(b[0]-a[0],b[1]-a[1]);M.ty+=wrap(ny-M.yaw);M.yaw=ny;M.vel.set(0,0,0)}
function railMove(M,dt,ts,sp){const lo=20,hi=M.RL-20,go=clamp(ts,lo,hi)-M.rs;if(Math.abs(go)<1||!sp){if(Math.abs(go)<1&&M.grp.state!='fight')M.rdir*=-1;return}M.rs+=Math.sign(go)*Math.min(Math.abs(go),sp*dt);if(M.rs<=lo+.5)M.rdir=1;if(M.rs>=hi-.5)M.rdir=-1;railSet(M)}
// 飛機與直升機：螺旋槳、旋翼
function airSpin(M,dt){const a=M.parts;if(M.rotG){for(let i=0;i<2;i++)if(a['r'+(i+1)].alive)M.rotG[i].rotation.y+=dt*(i?-20:20);M.rT=(M.rT||0)-dt;const d=M.pos.distanceTo(P.pos);if(M.alive&&M.rT<=0&&d<100){M.rT=.13;sp=M.pos;tone(58,42,.08,.045*clamp(1.2-d/100,0,1),'triangle')}}}
function airIdle(M,dt){const S=M.sp,GR=M.grp,w=GR.r[GR.wi%GR.r.length],t=G.uTime.value*.2+M.obj;airSpin(M,dt);if(!M.mobile)return;
 if(S.mv=='air'){fly(M,dt,w[0]+Math.sin(t)*50,w[1]+Math.cos(t)*50,S.alt,S.v*.8);if(Math.random()<dt*.04)GR.wi++;return}
 heliTo(M,dt,w[0]+M.slot*8,w[1],S.alt,5);if(Math.hypot(w[0]-M.pos.x,w[1]-M.pos.z)<6)GR.wi++}
function heliTo(M,dt,gx,gz,alt,spd,face){const dx=gx-M.pos.x,dz=gz-M.pos.z,gd=Math.hypot(dx,dz)||1;X.set(dx/gd,0,dz/gd).multiplyScalar(spd*Math.min(1,gd/8));M.vel.lerp(X,Math.min(1,dt*1.2));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;M.bodyH+=(alt-M.bodyH)*Math.min(1,dt*.9);
 M.yaw=turn(M.yaw,face??Math.atan2(M.vel.x,M.vel.z),1.3*dt);M.ty=M.yaw;const f=M.vel.x*Math.sin(M.yaw)+M.vel.z*Math.cos(M.yaw),l=M.vel.x*Math.cos(M.yaw)-M.vel.z*Math.sin(M.yaw);M.tiltT.set(clamp(f*.03,-.3,.3),0,clamp(-l*.03,-.3,.3))}
// 報死鳥：慢慢繞圈，看得到你 2.5 秒就標定（砲兵變準、陵寢列車砲會開火）；渡鴉：盤旋→對準→俯衝打頂甲→拉起；鬼臉天蛾：低空繞著你、找機會衝過來掃射丟小炸彈
function mobAir(M,dt,d,to){const S=M.sp,a=M.parts,t=G.uTime.value;airSpin(M,dt);if(!M.mobile)return;if(!P.alive){airIdle(M,dt);return}const tp=wp(P.parts.hull);
 if(S.mode=='obs'){const ang=Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)+.5;fly(M,dt,P.pos.x+Math.sin(ang)*70,P.pos.z+Math.cos(ang)*70,S.alt,S.v,.5);
  M.losT=(M.losT||0)-dt;if(M.losT<=0){M.losT=.5;M.losV=d<S.see&&los(wp(a.hull),tp)}
  if(M.losV){M.mk=(M.mk||0)+dt;if(M.mk>2.5){spotT=t+2.5;if(!M.spot){M.spot=1;spotN++;label(wp(a.hull),'座標標定完成','r');banner('報死鳥在頭上盤旋，替砲兵報你的座標');tone(1200,900,.35,.07,'square')}}}else{M.mk=Math.max(0,(M.mk||0)-dt*2);if(!M.mk)M.spot=0}return}
 if(S.mode=='dive'){if(M.st==null){M.st='circ';M.rt=rand(5,9)}
  if(M.st=='circ'){M.rt-=dt;const ang=Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)+.7;fly(M,dt,P.pos.x+Math.sin(ang)*90,P.pos.z+Math.cos(ang)*90,S.alt,S.v);if(M.rt<=0&&!safe()&&a.gun.alive)M.st=d>100?'in':'out'}
  else if(M.st=='out'){fly(M,dt,P.pos.x+(M.pos.x-P.pos.x)/(d||1)*140,P.pos.z+(M.pos.z-P.pos.z)/(d||1)*140,S.alt,S.v+2,.9);if(d>110)M.st='in'}
  else if(M.st=='in'){fly(M,dt,P.pos.x,P.pos.z,S.alt,S.v+2,.9);if(Math.abs(wrap(to-M.yaw))<.25&&d<140){M.st='dive';label(wp(a.hull),'俯衝攻擊','r');banner('渡鴉俯衝：瞄準你的頂部裝甲');sp=M.pos;tone(520,1150,1.6,.07,'sawtooth');tone(530,1160,1.6,.05,'square')}}
  else if(M.st=='dive'){const q=tp.clone().addScaledVector(P.vel,.6);fly(M,dt,q.x,q.z,7,34,.45);
   if(a.gun.alive&&d<75&&d>14){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.32;M.side=-(M.side||1);const m=M.muz.getWorldPosition(v()).add(v(Math.cos(M.yaw)*1.6*M.side,0,-Math.sin(M.yaw)*1.6*M.side));shoot(M,m,q,.025,95,{pen:S.pen,dmg:S.dmg,big:true});flash(m,1.4,2);SND.can(.6)}}
   if(d<16||M.bodyH<9){M.st='climb';M.rt=4}}
  else if(M.st=='climb'){M.rt-=dt;fly(M,dt,M.pos.x+M.vel.x*5,M.pos.z+M.vel.z*5,S.alt+4,30);if(M.rt<=0){M.st='circ';M.rt=rand(6,10)*Math.sqrt(nFight)}}return}
 // 直升機
 M.runT=(M.runT??rand(5,9))-dt;let gx,gz,spd=8,alt=S.alt,face=to;
 if(M.run){gx=M.rx;gz=M.rz;spd=13;alt=S.alt-3;face=Math.atan2(gx-M.pos.x,gz-M.pos.z);if(Math.hypot(gx-M.pos.x,gz-M.pos.z)<6){M.run=0;M.runT=rand(9,13)*Math.sqrt(nFight)}
  if(!M.bomb&&d<7){M.bomb=1;for(const s of[1,-1]){const m=M.body.localToWorld(v(s*.8,-.4,0)),q=P.pos.clone();q.x+=rand(-3,3);q.z+=rand(-3,3);q.y=height(q.x,q.z);launch(M,m,q,.2,{big:true,mark:q.clone(),sr:5,sd:40})}label(tp.clone().add(v(0,2,0)),'炸彈','r')}}
 else{if(M.runT<=0&&d<70&&!safe()){M.run=1;M.bomb=0;const e=Math.atan2(P.pos.x-M.pos.x,P.pos.z-M.pos.z);M.rx=P.pos.x+Math.sin(e)*28;M.rz=P.pos.z+Math.cos(e)*28;label(wp(a.hull),'低空掃射','r')}
  const R=d>60?28:36,ang=Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)+M.dir*.5;gx=P.pos.x+Math.sin(ang)*R;gz=P.pos.z+Math.cos(ang)*R}
 for(const X2 of foes)if(X2!==M&&X2.air&&X2.alive){const ox=M.pos.x-X2.pos.x,oz=M.pos.z-X2.pos.z,q=Math.hypot(ox,oz);if(q<12&&q>.01){gx+=ox/q*8;gz+=oz/q*8}}
 heliTo(M,dt,gx,gz,alt,spd,face);M.pos.x=clamp(M.pos.x,-(MAP.hx||HALF),MAP.hx||HALF);M.pos.z=clamp(M.pos.z,-HALF,HALF);
 const off=Math.abs(wrap(to-M.yaw));M.cd-=dt;if(M.cd<=0&&d<55&&off<.3){M.bst=10;M.cd=rand(2.5,3.5)*Math.sqrt(nFight)*(M.run?.6:1)}
 if(M.bst>0){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.1;M.bst--;const m=M.muz.getWorldPosition(v());shoot(M,m,tp.clone().addScaledVector(P.vel,d/90*.5),.035,85,{pen:S.pen,dmg:S.dmg});flash(m,.7,.9);SND.gat()}}}
// ---- 等級一機動部隊（mobile.js，kind 'm'）：移動照職能（roleGoal、各自的交戰距離 rr），開火沿用 empAI 的直射／速射／機槍／迫擊砲／火箭 ----
// 報喪人：停車、放支腳、升雲梯（約 8 秒），梯頂觀測頭看得到你就把座標報給砲兵（和前沿觀測所一樣，obsSees 認得它）；梯子收好才開得走
function mobIdle(M,dt){const S=M.sp;if(M.air){airIdle(M,dt);return true}if(S.mv=='rail'){if(!M.R)railInit(M);const wl=M.parts.whl;if(M.mobile&&(!wl||wl.alive))railMove(M,dt,M.rs+M.rdir*50,S.v*.6);return true}if(M.sp.mode=='obs'&&M.up>0){M.up=Math.max(0,M.up-dt/8);M.anim(2+8*M.up)}if(M.rkF&&M.rka>0){M.rka=Math.max(0,M.rka-dt*.4);for(const g of M.rkF)g.rotation.x=-(.15+.5*M.rka)}}
function mobAI(M,dt,d,to,eng){const S=M.sp,a=M.parts,GR=M.grp,t=G.uTime.value;
 if(M.air){mobAir(M,dt,d,to);return}
 if(S.mv=='rail'){if(!M.R)railInit(M);if(M.mobile&&a.whl.alive){const ps=railProjS(M,P.pos.x,P.pos.z);railMove(M,dt,ps,d>S.rng*.8?S.v:0)}if(P.alive)empAI(M,dt,d,to);return}
 const obs=S.mode=='obs',stop=obs&&P.alive&&!safe()&&d<S.see&&roleOK(M,'key');
 if(obs){if(stop&&M.vel.length()<.4){if(M.up==0)label(wp(a.hull).add(v(0,3,0)),'放下支腳、升起雲梯','y');M.up=Math.min(1,M.up+dt/8)}else if(!stop)M.up=Math.max(0,M.up-dt/8);M.anim(2+8*M.up)}
 // 移動
 M.dT-=dt;if(M.dT<0){M.dT=rand(3,7);M.dir=Math.random()<.5?-1:1}
 let sp=0;X.set(0,0,0);const go=M.mobile&&eng&&!(obs&&(stop||M.up>0)),[gx,gz,k,face]=go?roleGoal(M,d,to):[0,0,0,to],gdx=gx-M.pos.x,gdz=gz-M.pos.z,gd=Math.hypot(gdx,gdz)||1,sup='fs cm sn sc'.includes(M.role||'x')&&k<0;
 if(go&&M.fod){const str=.7;sp=S.v*(GR.broken&&k>0?1.3:1);X.set(gdx/gd*k+(P.pos.z-M.pos.z)/d*M.dir*str,0,gdz/gd*k-(P.pos.x-M.pos.x)/d*M.dir*str).normalize().multiplyScalar(sp);if(M.vel.length()>.5)M.yaw=turn(M.yaw,Math.atan2(M.vel.x,M.vel.z),2.4*dt)}
 else if(M.mobile&&eng){const kk=k<0?(sup?-.9:-.6):k,f=kk*S.v*(M.role=='hu'&&k>0?1.3:1)*(GR.broken&&k>0?1.25:1)*Math.max(0,Math.cos(wrap(face-M.yaw)));M.yaw=turn(M.yaw,face,(M.trk?.5:.7)*dt);X.set(Math.sin(M.yaw)*f,0,Math.cos(M.yaw)*f);sp=Math.abs(f);if(sp>1&&M.trk&&Math.random()<dt*6)dust(M.body.localToWorld(v(rand(-1,1),0,M.fireP[2]-1.5)),2,.8)}
 X.multiplyScalar(M.amph?1:1-.4*swamp(M.pos.x,M.pos.z));M.vel.lerp(X,Math.min(1,dt*2));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;if(sp)block(M,M.fod?.9:2.6);
 if(!P.alive){M.vel.multiplyScalar(.9);return}
 // 梯頂觀測頭：看得到你 2.5 秒就算標定（砲擊變準，和偵察艇一樣）
 if(obs){if(M.up>.98&&a.head&&a.head.alive){const h=wp(a.head),tp=wp(P.parts.hull);M.losT=(M.losT||0)-dt;if(M.losT<=0){M.losT=.5;M.losV=los(h,tp)}
   if(M.losV){M.mk=(M.mk||0)+dt;if(M.mk>2.5){spotT=t+2.5;if(!M.spot){M.spot=1;spotN++;label(h,'座標標定完成','r');banner('報喪人從樹籬後升起雲梯，把你的座標報給砲兵');tone(1200,900,.35,.07,'square')}}}else M.mk=Math.max(0,(M.mk||0)-dt*2)}
  if(!M.mk)M.spot=0;return}
 // 火箭發射框：裝填好就抬起來，打完放下
 if(M.rkF){const up=GR.state=='fight'&&(M.sl>0||M.cd<5)?1:0;M.rka=clamp((M.rka||0)+(up?.5:-.4)*dt,0,1);for(const g of M.rkF)g.rotation.x=-(.15+.5*M.rka);if(up&&M.rka<.95&&!M.sl){M.cd=Math.max(M.cd,.01)}}
 // 噴火：30 公尺內越過樹籬往下噴，一直燒
 if(S.mode=='flame'){if(!empArmed(M)||safe()||GR.state!='fight')return;const tp=wp(P.parts.hull);const off=aim(M,tp,roleOK(M,'tur')?S.tr:0,dt);M.pitch=Math.max(M.pitch,.05);
  M.fb=(M.fb??2.5)-dt;if(M.fb<-2)M.fb=2.5;// 一次噴 2.5 秒、停 2 秒（泵浦補壓）
  if(d<S.rng&&off<.25&&M.fb>0){M.mt=(M.mt||0)-dt;const m=M.muz.getWorldPosition(v()),dr=tp.clone().sub(m);for(let i=0;i<3;i++){const q=m.clone().addScaledVector(dr,Math.random());q.y+=Math.sin(Math.PI*(q.distanceTo(m)/dr.length()))*1.2;fire(q,.9)}
   if(M.mt<=0){M.mt=.22;shoot(M,m,tp,.05,32,{pen:60,dmg:3,nm:1});noise(500,.3,.05,'lowpass',200);if(!M.fw){M.fw=1;label(m,'噴火','r')}}}else M.fw=0;return}
 empAI(M,dt,d,to);
 // 車體機槍：近距離另外掃射
 if(a.mg&&a.mg.alive&&S.mode!='mg'&&GR.state=='fight'&&d<28){M.mcd-=dt;if(M.mcd<0&&Math.abs(wrap(to-M.yaw))<.6){M.mt2=(M.mt2||0)-dt;if(M.mt2<=0){M.mt2=.11;const m=M.muz2.getWorldPosition(v());shoot(M,m,wp(P.parts.hull),.045,60,{pen:26,dmg:1.8});flash(m,.6,.7);SND.gat()}if(M.mcd<-1)M.mcd=rand(2.5,4.5)}}
 // 車體副砲（墓碑 7.5 公分短砲）：獨立裝填與開火
 if(S.sec&&a[S.sec.part]&&a[S.sec.part].alive&&M.muzH&&GR.state=='fight'&&!safe()&&d<S.sec.rng){const sc=S.sec;M.scd=(M.scd??rand(1,sc.cd))-dt;if(M.scd<=0&&Math.abs(wrap(to-M.yaw))<sc.arc){const m=M.muzH.getWorldPosition(v()),tp=wp(P.parts.hull),eye=!a.eye||a.eye.alive;shoot(M,m,tp,sc.sp*(eye?1:2),sc.spd,{pen:sc.pen,dmg:sc.dmg});flash(m,1.1,1.3);SND.cannon();M.scd=sc.cd*(roleOK(M,'feed')?1:2.5)}}}
// 偵察型：保持距離、升起感測桅標定玩家座標；標定期間全圖砲兵更準更快，打掉感測桅或偵察艇就解除
let spotT=0,spotN=0;const spotted=()=>G.uTime.value<spotT;
function scoutAI(M,tp,d,to,dt){const a=M.parts,t=G.uTime.value;if(M.prop&&a.fan.alive)M.prop.rotation.z+=dt*(M.vel.length()>.5?40:22);
 const up=a.opt.alive&&!safe()&&d<90;M.mastU=clamp(M.mastU+(up?.45:-.6)*dt,0,1);M.mastG.position.y=-1.55+2.45*M.mastU*M.mastU*(3-2*M.mastU);
 if(a.opt.alive&&M.mastU>.98&&d<90){M.mk=(M.mk||0)+dt;const h=M.head.getWorldPosition(v()),L=h.distanceTo(tp),dr=tp.clone().sub(h).normalize(),n=Math.min(10,Math.ceil(L/6));
  for(let i=0;i<n;i++){if((i+Math.floor(t*14))%2)continue;const q=h.clone().addScaledVector(dr,(i+.5)*L/n);fx.add({x:q.x,y:q.y,z:q.z,vx:dr.x,vy:dr.y,vz:dr.z,k:2,s:.05,st:L/n/.05*.8,life:dt*1.01,a:1,fade:0,c:[1,.2,.12]})}
  if(M.mk>2.5){spotT=t+2.5;if(!M.spot){M.spot=1;spotN++;label(h,'座標標定完成','r');banner('偵察艇標定了你的位置：砲擊會更準');tone(1200,900,.35,.07,'square');
   for(const GR of groups)if(GR.state!='fight'&&foes.some(X=>X.grp===GR&&X.alive&&(X.kind=='a'||X.how||X.kind=='u')&&X.pos.distanceTo(P.pos)<150)){GR.state='fight';GR.calm=0}}}
  else if(!M.mkL){M.mkL=1;label(h,'感測桅升起：標定中','y')}}
 else{M.mk=Math.max(0,(M.mk||0)-dt*2);if(M.mk==0){M.spot=0;M.mkL=0}}
 if(!a.tur.alive)return;aim(M,tp.clone().addScaledVector(P.vel,d/85*.6),1.6,dt);if(!a.gun.alive)return;const off=Math.abs(wrap(to-M.ty));M.cd-=dt;
 if(M.cd<=0&&d<62&&off<.14){M.bst=4;M.cd=rand(2.2,3.2)*Math.sqrt(nFight)}
 if(M.bst>0){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.11;M.bst--;M.mside=-(M.mside||1);const m=M.muz.getWorldPosition(v()).add(v(Math.cos(M.ty)*.12*M.mside,0,-Math.sin(M.ty)*.12*M.mside));shoot(M,m,tp,.03,85,{pen:38,dmg:9});flash(m,.8,1);SND.gat()}}}
// 空中襲擊 Hornisse：盤旋→俯衝掃射→拉起；旋翼被打斷就打轉墜毀
function rotor(M,dt){const a=M.parts;if(a.rot.alive){M.bladeA.rotation.y+=dt*24;M.bladeB.rotation.y-=dt*24}M.fanP.rotation.z+=dt*(M.alive?30:4);
 const f=M.vel.x*Math.sin(M.yaw)+M.vel.z*Math.cos(M.yaw),l=M.vel.x*Math.cos(M.yaw)-M.vel.z*Math.sin(M.yaw);if(M.alive&&a.rot.alive)M.tiltT.set(clamp(f*.028,-.3,.3),0,clamp(-l*.03,-.3,.3));
 if(!P)return;const d=M.pos.distanceTo(P.pos);M.rT=(M.rT||0)-dt;if(M.alive&&a.rot.alive&&M.rT<=0&&d<110){M.rT=.12;sp=M.pos;tone(64,44,.07,.05*clamp(1.2-d/110,0,1),'triangle')}
 if(M.bodyH<10&&Math.random()<dt*14)dust(v(M.pos.x+rand(-4,4),height(M.pos.x,M.pos.z),M.pos.z+rand(-4,4)),2,1)}
function airAI(M,dt,d,to){const a=M.parts,t=G.uTime.value;rotor(M,dt);if(!a.rot.alive){M.vel.multiplyScalar(Math.exp(-dt*.6));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;return}
 if(!P.alive){M.vel.multiplyScalar(.95);return}
 if(M.runT==null){M.runT=rand(6,10);M.oa=rand(-1,1)}
 M.runT-=dt;let gx,gz,spd,alt=13;
 if(M.run){gx=M.rx;gz=M.rz;spd=14;alt=8.5;if(Math.hypot(gx-M.pos.x,gz-M.pos.z)<6){M.run=0;M.runT=rand(11,15)*Math.sqrt(nFight)}}
 else{if(M.runT<=0&&d<75){M.run=1;const e=Math.atan2(P.pos.x-M.pos.x,P.pos.z-M.pos.z);M.rx=P.pos.x+Math.sin(e)*32;M.rz=P.pos.z+Math.cos(e)*32;label(wp(a.hull),'俯衝掃射','r');M.pcd=Math.min(M.pcd??9,1.6)}
  const R=d>70?30:42,ang=Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)+M.dir*.5;gx=P.pos.x+Math.sin(ang)*R;gz=P.pos.z+Math.cos(ang)*R;spd=d>70?12:8}
 for(const X of foes)if(X!==M&&X.air&&X.alive){const ox=M.pos.x-X.pos.x,oz=M.pos.z-X.pos.z,q=Math.hypot(ox,oz);if(q<14&&q>.01){gx+=ox/q*10;gz+=oz/q*10}}
 const gdx=gx-M.pos.x,gdz=gz-M.pos.z,gd=Math.hypot(gdx,gdz)||1;X.set(gdx/gd,0,gdz/gd).multiplyScalar(spd*Math.min(1,gd/8));M.vel.lerp(X,Math.min(1,dt*1.2));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;M.pos.x=clamp(M.pos.x,-(MAP.hx||HALF),MAP.hx||HALF);M.pos.z=clamp(M.pos.z,-HALF,HALF);
 M.bodyH+=(alt-M.bodyH)*Math.min(1,dt*.9);M.yaw=turn(M.yaw,M.run?Math.atan2(M.vel.x,M.vel.z):to,1.3*dt);
 const tp=wp(P.parts[M.aimAt&&P.parts[M.aimAt].alive?M.aimAt:'hull']);
 if(a.tur.alive){const m0=M.tur.getWorldPosition(v()),q=tp.clone().addScaledVector(P.vel,d/90*.5),hx=q.x-m0.x,hz=q.z-m0.z;M.ty=turn(M.ty,Math.atan2(hx,hz),2.2*dt);M.ty=M.yaw+clamp(wrap(M.ty-M.yaw),-1.9,1.9);M.pitch+=clamp(clamp(Math.atan2(q.y-m0.y,Math.hypot(hx,hz)),-1.3,.2)-M.pitch,-1.6*dt,1.6*dt);
  if(a.gun.alive){const off=Math.abs(wrap(Math.atan2(hx,hz)-M.ty));M.cd-=dt;if(M.cd<=0&&d<75&&off<.15){M.bst=6;M.cd=rand(2.5,3.5)*Math.sqrt(nFight)*(M.run?.55:1)}
   if(M.bst>0){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.12;M.bst--;const m=M.muz.getWorldPosition(v());shoot(M,m,q,.03,90,{pen:45,dmg:8});flash(m,.9,1.2);SND.gat()}}}}
 podAI(M,tp,d,Math.abs(wrap(to-M.yaw)),dt,6,[10,13],'火箭鎖定',2.6)}
// 兩足自走砲 Dreizack：開砲前停步蹲低；看得到你就平射三連發，被地形或掩體擋住就自己算彈道抬高砲管改曲射
function los(a,b){const d=b.clone().sub(a),L=d.length();for(let s=2;s<L-2;s+=2){const q=a.clone().addScaledVector(d,s/L);if(q.y<height(q.x,q.z)+.2)return false}ray.set(a,d.normalize());ray.near=0;ray.far=Math.max(.1,L-2);return!ray.intersectObjects(props.filter(p=>p.mesh.visible&&p.kind!='flat'&&p.r>.5).map(p=>p.mesh),false).length}
function spgAI(M,tp,d,to,dt){const a=M.parts,G=[a.gunR,a.gunM,a.gunL],sw=(a.opt.alive?1:3)*(a.fcs.alive?1:2.5);   // 三根砲一根一根打；散布看圓頂與射控機匣（和 Godot 版 triple_gun.gd 同一組數字）
 M.rk=(M.rk||[0,0,0]).map((q,i)=>{q*=Math.exp(-dt*6);G[i].mesh.position.z=-q*clamp(.3-.215*M.pitch,.06,.3);return q});   // 哪一根開火哪一根後座；抬得越高後座越短
 M.bodyH+=((M.br?3.8:5)-M.bodyH)*Math.min(1,dt*2.2);if(!a.tur.alive){M.br=0;return}const tw=Math.atan2(tp.x-M.pos.x,tp.z-M.pos.z);M.cd-=dt;
 if(!M.br){aim(M,tp,.5,dt);if(M.cd<2.4&&d<85&&!M.dry&&G.some(g=>g.alive)&&!safe()){M.br=1;M.bT=0;M.sv=0;M.ind=!los(M.muz.getWorldPosition(v()),tp);label(wp(a.hull),M.ind?'三聯砲 改曲射':'三聯砲 停車架砲',M.ind?'y':'r')}return}
 M.bT+=dt;M.yaw=turn(M.yaw,tw,.35*dt);M.ty=turn(M.ty,tw,.5*dt);const off=Math.abs(wrap(tw-M.ty)),dist=Math.hypot(tp.x-M.pos.x,tp.z-M.pos.z),m0=M.arm.getWorldPosition(v());
 const want=M.ind?(dist<40?1.2:1.05):clamp(Math.atan2(tp.y-m0.y,dist),-.3,.5);M.pitch+=clamp(want-M.pitch,-.55*dt,.55*dt);
 if(!M.sv&&M.cd<=0&&off<.05&&Math.abs(want-M.pitch)<.03&&M.bodyH<3.95&&!M.dry&&G.some(g=>g.alive)){M.sv=3;M.st=0;M.sT=tp.clone().addScaledVector(P.vel,M.ind?rand(.6,1.4):d/60*.5)}
 if(M.sv>0){M.st-=dt;if(M.st<=0){M.st=.4;let i=3-M.sv;M.sv--;if(!G[i].alive){M.st=0;if(M.sv)return}if(G[i].alive){const m=M.muzW[i].getWorldPosition(v());
   if(M.ind){const sc=3.2*Math.min(sw,4)*(1+d/120)*(spotted()?.6:1),t=M.sT.clone();t.x+=rand(-sc,sc);t.z+=rand(-sc,sc);t.y=height(t.x,t.z);launch(M,m,t,M.pitch,{big:true,mark:t.clone(),sr:6.5,sd:42});gunBlast(m,t,1);SND.arty(m,1.1);if(i==0)label(t.clone().add(v(0,1,0)),'砲擊落點','r')}
   else{shoot(M,m,M.sT,.016*sw,60,{pen:150,dmg:52,big:true});flash(m,3.2,6);smoke(m,10,1,{c:[.62,.58,.5],a:.85,life:1.2});dust(v(m.x,height(m.x,m.z),m.z),12,1.3);SND.can(1.3);if(d<50)shake=Math.max(shake,.1)}
   M.rk[i]=1}if(!M.sv){M.cd=rand(9,11)*Math.sqrt(nFight);M.hold=1.3;if(!a.feed.alive)M.dry=1}}}
 if(!M.sv&&M.hold!=null){M.hold-=dt;if(M.hold<=0){M.hold=null;M.br=0}}
 if(M.bT>9&&!M.sv&&M.hold==null){M.br=0;M.cd=1}}
// 導彈井：裝填好就翻開井蓋、把彈道導彈升出井口（約 6 秒，頭上跳「導彈井開啟」），高拋打向你、地上先標落點。導彈露出時被打爆整座井殉爆
function siloAI(M,dt,d,to){const a=M.parts,p=a.msl;if(!p.alive){if(!M.mb){M.mb=1;const c=M.pos.clone().add(v(0,2,0));boom(c,3.6);SND.boom(1.7);shake=Math.max(shake,.5);if(P.alive&&P.pos.distanceTo(c)<16)splash(P,c,14,95);kill(M,true)}return}
 const rad=foes.some(X=>X.kind=='j'&&X.alive&&X.parts.ant.alive);M.mt=(M.mt??rand(5,11))-dt;const open=M.loaded&&M.mt<7&&!safe()&&P.alive;
 M.dA=clamp(M.dA+((open||M.rise>.02)?.75:-.6)*dt,0,1.9);for(const dr of M.doors)dr.rotation.z=-M.dA;
 if(open&&!M.mw){M.mw=1;label(M.pos.clone().add(v(0,4,0)),'導彈井開啟','r');banner('導彈井開啟！打它露出來的導彈')}
 M.rise=open&&M.dA>1.7?Math.min(1,M.rise+dt/3.5):!M.loaded?Math.max(0,M.rise-dt/2):M.rise;M.rk.position.y=-5+9.8*M.rise;const show=M.loaded&&M.rise>.05;if(show!=p.mesh.visible){p.mesh.visible=show;if(show)delete p.mesh.raycast;else p.mesh.raycast=()=>{}}
 if(M.loaded&&M.rise>=1&&M.mt<=0&&P.alive){const m=M.muzR.getWorldPosition(v()),tp=P.pos.clone().addScaledVector(P.vel,3),sc=(rad?4:9)*(1+d/200);tp.x+=rand(-sc,sc);tp.z+=rand(-sc,sc);tp.y=height(tp.x,tp.z);launch(M,m,tp,1.42,{big:true,mark:tp.clone(),sr:15,sd:110});
  for(let i=0;i<4;i++)smoke(m.clone().add(v(0,-i*2,0)),8,1.8,{c:[.75,.72,.66],a:.85,life:3});flash(m,3,7);SND.msl();SND.arty(m,1.5);shake=Math.max(shake,d<80?.2:.05);label(tp.clone().add(v(0,1,0)),'導彈落點','r');M.loaded=false;M.mt=(rad?26:36)*Math.sqrt(nFight)}
 if(!M.loaded&&M.rise<=0&&M.dA<=0&&M.mt<14){M.loaded=true;M.mw=0}}
// 武裝導彈列車：機關車拖著整列車在南部鐵道來回；交戰時開到你附近的路段停下。機關車被打掉整列停駛（車廂殘骸仍掛在車上）
function trainStep(GR,dt){const S=GR.tr,L=GR.cars.find(c=>c.sub=='L'),go=L&&L.alive;let want=0;
 if(go){if(GR.state=='fight'&&P&&P.alive){const e=clamp(railProj(P.pos.x,P.pos.z)+14,40,RLEN-8)-S.s;want=Math.abs(e)<6?0:Math.sign(e)*6.5}else{want=S.dir*5;if(S.s>RLEN-14)S.dir=-1;if(S.s<44)S.dir=1}}
 S.v+=clamp(want-S.v,-1.3*dt,1.3*dt);S.s=clamp(S.s+S.v*dt,40,RLEN-8);
 for(const c of GR.cars){const[x,z,yw]=railAt(S.s-c.off);c.pos.x=x;c.pos.z=z;c.pos.y=height(x,z)+.26;c.yaw=yw;c.vel.set(Math.sin(yw)*S.v,0,Math.cos(yw)*S.v);if(!c.alive)c.ty=c.ty}
 if(go&&Math.abs(S.v)>.5&&P){S.ch=(S.ch||0)-dt*Math.abs(S.v)/3;if(S.ch<=0){S.ch=1;const d=L.pos.distanceTo(P.pos);if(d<150){sp=L.pos;tone(70,48,.16,.06*clamp(1.2-d/150,0,1),'triangle')}if(Math.random()<.6)smoke(L.body.localToWorld(v(.5,4,-2.6)),1,.9,{life:2.2,a:.7,c:[.3,.28,.26]})}}}
function carAI(M,dt,d,to){const a=M.parts;if(M.kind=='y'||!P.alive)return;const tp=wp(P.parts.hull);
 if(M.sub=='L'){if(a.tur.alive&&a.gun.alive&&d<50){aim(M,tp,1.4,dt);const off=Math.abs(wrap(to-M.ty));M.bt-=dt;if(M.bt<-1.2)M.bt=rand(1.2,2);if(M.bt>0&&off<.2){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.1;const m=M.muz.getWorldPosition(v());shoot(M,m,tp,.035,70,{pen:32,dmg:2.2});flash(m,.6,.8);SND.gat()}}}return}
 if(M.sub=='F'){if(a.tur.alive&&a.gun.alive&&d<75){aim(M,tp.clone().addScaledVector(P.vel,d/80),1.5,dt);const off=Math.abs(wrap(to-M.ty));M.bt-=dt;if(M.bt<-1.5)M.bt=rand(1.3,2.2);if(M.bt>0&&off<.18){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.08;M.qi=((M.qi||0)+1)%2;const m=M.muzQ[M.qi].getWorldPosition(v());shoot(M,m,tp,.035,75,{pen:42,dmg:2.6});flash(m,.6,.8);SND.gat()}}}return}
 if(M.sub=='G'){if(a.tur.alive&&d<120){const t=tp.clone().addScaledVector(P.vel,d/75*rand(.3,.9));aim(M,t,.5,dt);const off=Math.abs(wrap(Math.atan2(t.x-M.pos.x,t.z-M.pos.z)-M.ty));M.cd-=dt;
   if(a.gun.alive){if(M.cd<1.4&&!M.warn&&off<.4){M.warn=true;label(M.muz.getWorldPosition(v()),'列車砲瞄準','r')}
    if(M.cd<=0&&off<.06){M.cd=rand(6.5,8)*Math.sqrt(nFight);M.warn=false;const m=M.muz.getWorldPosition(v());shoot(M,m,t,.014,75,{pen:180,dmg:95,big:true});flash(m,4,7.5);smoke(m,12,1.2,{c:[.64,.6,.52],a:.85,life:1.3});M.recoil=1.5;SND.can(1.4);if(d<60)shake=Math.max(shake,.14)}}}return}
 // 導彈車：裝填好就豎起發射架（約 5 秒，頭上跳「導彈豎起」），發射一枚高拋導彈，地上先標落點；導彈還在架上時被打爆會整節殉爆
 const p=a.msl;if(!p.alive){if(!M.mb){M.mb=1;const c=wp(a.hull);boom(c,3.2);SND.boom(1.6);shake=Math.max(shake,.5);if(P.alive&&P.pos.distanceTo(c)<15)splash(P,c,13,90);kill(M,true)}return}
 M.mt=(M.mt??9)-dt;const up=M.loaded&&M.mt<5&&!safe()&&d<200;M.ea=clamp((M.ea||0)+(up?.26:-.3)*dt,0,1.2);M.ersG.rotation.x=-M.ea;
 if(up&&!M.mw){M.mw=1;label(wp(a.hull),'導彈豎起','r');banner('導彈列車準備發射！')}
 if(M.loaded&&M.mt<=0&&M.ea>1.15){const m=M.muzR.getWorldPosition(v()),t=tp.clone().addScaledVector(P.vel,2.5);t.x+=rand(-5,5);t.z+=rand(-5,5);t.y=height(t.x,t.z);launch(M,m,t,1.3,{big:true,mark:t.clone(),sr:13,sd:95});
  smoke(m,16,1.6,{c:[.7,.67,.6],a:.85,life:2.5});flash(m,3,6);SND.msl();SND.arty(m,1.3);label(t.clone().add(v(0,1,0)),'導彈落點','r');M.loaded=false;p.mesh.visible=false;p.mesh.raycast=()=>{};M.mt=22*Math.sqrt(nFight)}
 if(!M.loaded&&M.ea<.05&&M.mt<12){M.loaded=true;p.mesh.visible=true;delete p.mesh.raycast;M.mw=0}}
// 地面雜魚 Spinne：四台一群，保持 10～17 公尺快速橫移繞著你，雙聯機槍短點放
// 第四代 Götterdämmerung：反應爐供電給軌道砲與光束砲。軌道砲充能 3.5 秒（青光、紅色雷射），最後 0.6 秒鎖定方向；光束砲充能 2 秒後橫掃。
// 熱量靠背部散熱片排掉：兩片都沒了，光束砲停擺、熱量高時持續燒傷反應爐。電容組全毀就不能開軌道砲。
function beamFx(a,b,c,w,dt){const d=b.clone().sub(a),L=d.length(),n=Math.min(40,Math.ceil(L/2.5));d.normalize();for(let i=0;i<n;i++){const q=a.clone().addScaledVector(d,(i+.5)*L/n);fx.add({x:q.x,y:q.y,z:q.z,vx:d.x,vy:d.y,vz:d.z,k:2,s:w,st:L/n/w*.9,life:dt*1.01,a:1,fade:0,c})}}
function bossAI(M,tp,d,to,dt){const a=M.parts,t=G.uTime.value,caps=(a.capL.alive?1:0)+(a.capR.alive?1:0),rads=(a.radL.alive?1:0)+(a.radR.alive?1:0);
 M.heat=clamp((M.heat||0)-dt*rads*3.2,0,140);if(M.melt)return;
 if(!rads&&M.heat>50){a.core.hp-=dt*(M.heat-40)*.35;if(!M.ohL){M.ohL=1;label(wp(a.core),'反應爐過熱','r');banner('散熱片全毀：反應爐過熱中')}if(Math.random()<dt*6)smoke(wp(a.core).add(v(0,2,0)),1,.6,{c:[.85,.85,.82],a:.7,life:1.4,up:1.2});if(a.core.hp<=0&&a.core.alive){breakPart(a.core,v(0,1,0));return}}
 if(M.heat>30&&rads&&Math.random()<dt*M.heat/25)for(const k of['radL','radR'])if(a[k].alive)smoke(wp(a[k]).add(v(0,1.2,0)),1,.4,{c:[.8,.8,.78],a:.55,life:1,up:1})
 if(a.core.alive&&Math.random()<dt*3){const q=wp(a.core).add(v(rand(-1.2,1.2),rand(.6,1.4),rand(-1.2,1.2)));fx.add({x:q.x,y:q.y,z:q.z,vx:0,vy:.6,vz:0,k:3,s:.12,life:.3,a:1,c:[.4,1,.9]})}
 // 軌道砲
 if(a.tur.alive){if(M.rc>0){M.rc-=dt;if(!a.gun.alive||!caps){M.rc=0;M.cd=6;label(wp(a.tur),'充能中斷','y')}else{if(M.rc>.6)M.lk=tp.clone().addScaledVector(P.vel,.35);aim(M,M.lk,M.rc>.6?.6:.15,dt);const m=M.muz.getWorldPosition(v());
    if(Math.random()<dt*30){const q=M.barrel.localToWorld(v(rand(-.4,.4),rand(-.4,.4),rand(.3,6.4)));fx.add({x:q.x,y:q.y,z:q.z,vx:rand(-1,1),vy:rand(0,1.5),vz:rand(-1,1),k:3,s:rand(.1,.2),life:.2,a:1,c:[.5,1,.95]})}
    fx.add({x:m.x,y:m.y,z:m.z,vx:0,vy:0,vz:0,k:3,s:.3+(3.5-M.rc)*.25,life:dt*1.01,a:1,fade:0,c:[.55,1,.95]});const dr=M.barrel.localToWorld(v(0,0,60)).sub(m).normalize();if((t*10|0)%2||M.rc<.6)beamFx(m,m.clone().addScaledVector(dr,Math.min(90,d+6)),[1,.15,.1],.05,dt);
    M.rT=(M.rT||0)-dt;if(M.rT<=0){M.rT=.25;sp=m;tone(300+(3.5-M.rc)*260,320+(3.5-M.rc)*270,.2,.05,'sawtooth')}
    if(M.rc<=0){const dr2=M.barrel.localToWorld(v(0,0,60)).sub(m).normalize(),end=m.clone().addScaledVector(dr2,140);shoot(M,m,end,.002,420,{pen:420,dmg:150,big:true,nm:1});
     for(let i=0;i<4;i++)beamFx(m,m.clone().addScaledVector(dr2,Math.min(140,d+20)),[.75,1,1],.14,.18+i*.05);flash(m,6,12);smoke(m,16,1.4,{c:[.7,.72,.72],a:.85,life:1.6});muzzle(m,dr2,true);sparks(m,30,dr2,20);dust(v(M.pos.x,height(M.pos.x,M.pos.z),M.pos.z),30,2.4);M.recoil=2;SND.can(1.8);SND.boom(1.2);shake=Math.max(shake,d<60?.45:.25);
     M.heat+=30;M.cd=rand(9,11)*(caps<2?1.6:1);M.warn=false}}}
  else{aim(M,tp,.6,dt);if(a.gun.alive&&caps&&!safe()){M.cd-=dt;const off=Math.abs(wrap(to-M.ty));if(M.cd<=0&&off<.3&&d<130){M.rc=3.5;M.lk=tp.clone();label(M.muz.getWorldPosition(v()),'軌道砲充能','r');banner('軌道砲充能：準備橫移閃避')}}}}
 // 光束砲：裝在機首下方，只能打車頭前方約 ±50 度
 const b=a.beam;if(!b.alive){M.bs=0;M.bc=0;return}const fo=Math.abs(wrap(to-M.yaw));M.bcd=(M.bcd??5)-dt;
 if(M.bc>0){M.bc-=dt;const o=M.bmuz.getWorldPosition(v());fx.add({x:o.x,y:o.y,z:o.z,vx:0,vy:0,vz:0,k:3,s:.2+(2-M.bc)*.2,life:dt*1.01,a:1,fade:0,c:[.5,1,.95]});if(M.bc<=0){M.bs=2.2;M.bsd=Math.random()<.5?-1:1}}
 else if(M.bs>0){M.bs-=dt;const o=M.bmuz.getWorldPosition(v()),u=(1-M.bs/2.2)*2-1,px=Math.cos(M.yaw)*M.bsd,pz=-Math.sin(M.yaw)*M.bsd,q=v(P.pos.x+px*u*7,P.pos.y+.8,P.pos.z+pz*u*7);
  const dr=q.clone().sub(o).normalize();ray.set(o,dr);ray.near=0;ray.far=120;const hit=ray.intersectObjects(meshes(P).concat(props.filter(p=>p.mesh.visible&&p.r>.5).map(p=>p.mesh)),false)[0];let L=hit?hit.distance:o.distanceTo(q)+6;
  for(let s2=2;s2<L;s2+=1.5){const w=o.clone().addScaledVector(dr,s2);if(w.y<height(w.x,w.z)){L=s2;break}}const e=o.clone().addScaledVector(dr,L);
  beamFx(o,e,[.55,1,.95],.3,dt);beamFx(o,e,[1,1,1],.12,dt);fx.add({x:e.x,y:e.y,z:e.z,vx:0,vy:0,vz:0,k:1,s:1.1,life:dt*1.01,a:1,fade:0,c:[.7,1,1]});if(Math.random()<dt*20)sparks(e,3,v(0,1,0),8);if(Math.random()<dt*4)scorch(v(e.x,height(e.x,e.z),e.z),.7);
  M.bt2=(M.bt2||0)-dt;if(M.bt2<=0){M.bt2=.05;shoot(M,o,e.clone().addScaledVector(dr,2),.002,900,{pen:110,dmg:4,nm:1})}M.hm=(M.hm||0)-dt;if(M.hm<=0){M.hm=.09;sp=o;tone(880,860,.1,.035,'square')}}
 else if(M.bcd<=0&&fo<.85&&d<70&&!safe()&&(rads||M.heat<80)){M.bc=2;M.bcd=rand(7,9);M.heat+=22;label(M.bmuz.getWorldPosition(v()),'光束砲充能','r')}}
function meltdown(M,c){M.melt=1;label(c,'反應爐 擊穿','r');banner('反應爐擊穿：爐心熔毀，快離開！');tone(1400,700,1.2,.08,'square');
 const iv=setInterval(()=>{if(!M.alive){clearInterval(iv);return}const q=wp(M.parts.core);fx.add({x:q.x,y:q.y+1,z:q.z,vx:0,vy:0,vz:0,k:1,s:rand(3,6),life:.12,a:1,fade:0,c:[.6,1,.95]});sparks(q,10,v(0,1,0),14);smoke(q,2,1,{c:[.85,.88,.86],a:.8,life:1.5,up:2})},120);
 setTimeout(()=>{clearInterval(iv);if(!M.alive)return;const q=wp(M.parts.hull);boom(q,4);flash(q,16,40);shake=Math.max(shake,.9);SND.boom(2);for(let i=0;i<7;i++)setTimeout(()=>{boom(q.clone().add(v(rand(-7,7),rand(0,7),rand(-7,7))),rand(1.4,2.4));SND.boom(1)},120+i*170);
  if(P.alive&&P.pos.distanceTo(q)<22)splash(P,q,22,300);for(const X of foes)if(X!==M&&X.alive&&X.pos.distanceTo(q)<22)splash(X,q,22,300);kill(M,true)},2200)}
function spiderAI(M,tp,d,to,dt){const a=M.parts;if(!a.tur.alive)return;aim(M,tp.clone().addScaledVector(P.vel,d/70*.5),2.2,dt);if(!a.gun.alive)return;const off=Math.abs(wrap(to-M.ty));M.cd-=dt;
 if(M.cd<=0&&d<40&&off<.15){M.bst=6;M.cd=rand(1.6,2.6)*Math.sqrt(Math.max(1,nFight/2.5))}
 if(M.bst>0){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.09;M.bst--;M.mside=-(M.mside||1);const m=M.muz.getWorldPosition(v()).add(v(Math.cos(M.ty)*.07*M.mside,0,-Math.sin(M.ty)*.07*M.mside));shoot(M,m,tp,.035,70,{pen:22,dmg:2.6});flash(m,.45,.55);SND.gat()}}}
// 空中轟炸 Geier：高空繞圈→拉警報俯衝→投下兩枚炸彈→拉起；炸彈用完飛離戰場補彈約 25 秒再回來。任一側主翼被打斷就墜毀
function fly(M,dt,tx,tz,alt,spd,rate=.7){const want=Math.atan2(tx-M.pos.x,tz-M.pos.z),tr=clamp(wrap(want-M.yaw)*1.5,-rate,rate);M.yaw+=tr*dt;M.spd=(M.spd??spd)+(spd-(M.spd??spd))*Math.min(1,dt*.8);M.vel.set(Math.sin(M.yaw)*M.spd,0,Math.cos(M.yaw)*M.spd);M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;
 const dh=alt-M.bodyH;M.bodyH+=clamp(dh,-10*dt,6*dt);M.tiltT.set(clamp(-dh*.07,-.45,.55),0,clamp(-tr*.9,-.8,.8));M.ty=M.yaw;M.propM.rotation.z+=dt*45;
 if(P){const d=M.pos.distanceTo(P.pos);M.rT=(M.rT||0)-dt;if(M.rT<=0&&d<140){M.rT=.07;sp=M.pos;tone(rand(95,110),80,.06,.03*clamp(1.2-d/140,0,1),'sawtooth')}}}
function planeAI(M,dt,d,to){const a=M.parts;if(!M.mobile){M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;M.propM.rotation.z+=dt*8;return}
 if(M.st==null){M.st='circ';M.rt=rand(5,9);M.bombs=2}
 if(!P.alive&&M.st!='away'){M.st='circ'}
 if(M.st=='circ'){M.rt-=dt;const ang=Math.atan2(M.pos.x-P.pos.x,M.pos.z-P.pos.z)+.7;fly(M,dt,P.pos.x+Math.sin(ang)*85,P.pos.z+Math.cos(ang)*85,30,26);
  if(M.rt<=0&&P.alive&&!safe()&&M.bombs>0)M.st=d>95?'in':'out'}
 else if(M.st=='out'){const L=d||1;fly(M,dt,P.pos.x+(M.pos.x-P.pos.x)/L*130,P.pos.z+(M.pos.z-P.pos.z)/L*130,30,28,.9);if(d>105)M.st='in'}
 else if(M.st=='in'){fly(M,dt,P.pos.x,P.pos.z,30,28,.9);if(Math.abs(wrap(to-M.yaw))<.25&&d<130){M.st='dive';label(wp(a.hull),'俯衝轟炸','r');banner('Geier 俯衝轟炸！');sp=M.pos;tone(520,1150,1.6,.07,'sawtooth');tone(530,1160,1.6,.05,'square')}}
 else if(M.st=='dive'){const tp=P.pos.clone().addScaledVector(P.vel,1.1),hd=Math.hypot(tp.x-M.pos.x,tp.z-M.pos.z);fly(M,dt,tp.x,tp.z,10,32,.45);
  if(hd<30&&M.bodyH<15||hd<10){M.bombs=0;M.bombM.visible=false;for(const s of[1,-1]){const m=M.body.localToWorld(v(s*2.6,-.6,.15)),t=tp.clone();t.x+=rand(-4,4);t.z+=rand(-4,4);t.y=height(t.x,t.z);launch(M,m,t,.12,{big:true,mark:t.clone(),sr:7,sd:55})}label(tp.clone().add(v(0,1,0)),'炸彈落點','r');M.st='climb';M.rt=5}}
 else if(M.st=='climb'){M.rt-=dt;fly(M,dt,M.pos.x+M.vel.x*5,M.pos.z+M.vel.z*5,32,30);if(M.rt<=0){M.st='away';M.rt=25;label(wp(a.hull),'返航補彈','y')}}
 else if(M.st=='away'){M.rt-=dt;const L=Math.hypot(P.pos.x,P.pos.z)||1;fly(M,dt,-P.pos.x/L*170,-P.pos.z/L*170,40,30);if(M.rt<=0){M.bombs=2;M.bombM.visible=true;M.st='circ';M.rt=rand(4,7)*Math.sqrt(nFight)}}}
// 空中雜魚 Mücke：五台一群，在 5～7 公尺低空各自繞著你飛、短點放機槍；裝甲很薄，被打掉就掉下來
function props4(M,dt){for(const m of M.props)m.rotation.y+=dt*(M.alive?60:3);const f=M.vel.x*Math.sin(M.yaw)+M.vel.z*Math.cos(M.yaw),l=M.vel.x*Math.cos(M.yaw)-M.vel.z*Math.sin(M.yaw);if(M.alive)M.tiltT.set(clamp(f*.05,-.35,.35),0,clamp(-l*.05,-.35,.35));
 if(!P||!M.alive)return;const d=M.pos.distanceTo(P.pos);M.rT=(M.rT||0)-dt;if(M.rT<=0&&d<40){M.rT=.09+rand(.03);sp=M.pos;tone(rand(190,230),170,.05,.012*clamp(1.2-d/40,0,1),'sawtooth')}}
function droneAI(M,dt,d,to){const a=M.parts,t=G.uTime.value;props4(M,dt);if(!P.alive){M.vel.multiplyScalar(.95);return}
 if(M.oA==null){M.oA=rand(6.28);M.oR=rand(14,22);M.oS=(M.slot%2?1:-1)*rand(.35,.6);M.alt=rand(5,7)}
 M.oA+=M.oS*dt;if(Math.random()<dt*.25)M.oS*=-1;const R=M.oR+Math.sin(t*.7+M.obj)*4,gx=P.pos.x+Math.sin(M.oA)*R,gz=P.pos.z+Math.cos(M.oA)*R;
 let sx=0,sz=0;for(const X of foes)if(X!==M&&X.kind=='d'&&X.alive){const ox=M.pos.x-X.pos.x,oz=M.pos.z-X.pos.z,q=ox*ox+oz*oz;if(q<9&&q>1e-4){sx+=ox/q;sz+=oz/q}}
 const gdx=gx-M.pos.x,gdz=gz-M.pos.z,gd=Math.hypot(gdx,gdz)||1,spd=d>40?11:9;X.set(gdx/gd*spd*Math.min(1,gd/4)+sx*3,0,gdz/gd*spd*Math.min(1,gd/4)+sz*3);M.vel.lerp(X,Math.min(1,dt*2));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;
 M.bodyH+=(M.alt+Math.sin(t*1.3+M.obj)*.6-M.bodyH)*Math.min(1,dt);M.yaw=turn(M.yaw,to,2.5*dt);
 if(!a.gun.alive)return;const tp=wp(P.parts.hull),m0=M.tur.getWorldPosition(v()),hx=tp.x-m0.x,hz=tp.z-m0.z;M.ty=M.yaw;M.pitch=clamp(Math.atan2(tp.y-m0.y,Math.hypot(hx,hz)),-1.2,.3);
 M.cd-=dt;if(M.cd<=0&&d<45&&Math.abs(wrap(to-M.yaw))<.25){M.bst=8;M.cd=rand(1.8,2.8)*Math.sqrt(Math.max(1,nFight/2.5))}
 if(M.bst>0){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.08;M.bst--;const m=M.muz.getWorldPosition(v());shoot(M,m,tp,.045,70,{pen:24,dmg:2});flash(m,.5,.6);SND.gat()}}}
// 雜魚 刺蝟：成群蛇行衝向玩家，3 公尺內自爆；被打爆時炸藥殉爆，會波及 3.5 公尺內的同伴與玩家
let zK=0,dK=0;
function swarmAI(M,dt,d,to){if(!M.mobile||!P.alive){M.vel.multiplyScalar(.9);return}if(esc&&esc.p.hp>0){const tx=esc.p.x-M.pos.x,tz=esc.p.z-M.pos.z,dT=Math.hypot(tx,tz);if(dT<d&&dT<30){d=dT;to=Math.atan2(tx,tz)}}const t=G.uTime.value,w=d>9?Math.sin(t*2.3+M.obj*1.7)*.55:0,a=to+w;
 let sx=0,sz=0;for(const X of foes)if(X!==M&&X.kind=='z'&&X.alive){const ox=M.pos.x-X.pos.x,oz=M.pos.z-X.pos.z,q=ox*ox+oz*oz;if(q<2.6&&q>1e-4){sx+=ox/q;sz+=oz/q}}
 const sp=(d<14?6.2:5.2)*(1-.4*swamp(M.pos.x,M.pos.z));X.set(Math.sin(a)*sp+sx*1.5,0,Math.cos(a)*sp+sz*1.5);M.vel.lerp(X,Math.min(1,dt*3));M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;block(M,.8);
 const vl=M.vel.length();if(vl>.3)M.yaw=turn(M.yaw,Math.atan2(M.vel.x,M.vel.z),4*dt);M.ty=M.yaw;if(Math.random()<dt*5)smoke(M.body.localToWorld(v(.3,.4,-.78)),1,.22,{life:.8,a:.5,c:[.35,.33,.3]});
 if(vl>3&&Math.random()<dt*6)dust(v(M.pos.x,M.pos.y+.05,M.pos.z),1,.35);
 if(d<7&&!M.arm8){M.arm8=1;label(wp(M.parts.hull),'引信啟動','r');tone(1500,1500,.12,.05,'square')}
 if(d<4.8)zDie(M,true)}
function zDie(M,self){if(!M.alive)return;if(MP.client&&M.nid!=null&&!MP.applying)return;mpKl(M,false,self);M.alive=false;M.mobile=false;const c=wp(M.parts.hull);boom(c,.85);splinter(c,8,hex(M.C.a),6,.16);
 if(!MP.applying&&P.alive&&P.pos.distanceTo(c)<(self?8:5)){hurtBy=M;splash(P,c,self?8:5,self?70:30);P.hitT=G.uTime.value;dia()}
 if(esc&&esc.p.hp>0){const dT=Math.hypot(esc.p.x-c.x,esc.p.z-c.z);if(dT<7)truckHit(esc.p,c,(self?320:120)*(1-dT/8),true,M)}
 for(const X of[...foes])if(X!==M&&X.alive&&X.pos.distanceTo(c)<3.5){if(X.kind=='z')setTimeout(()=>X.alive&&zDie(X,false),rand(80,220));else splash(X,c,3.5,30)}
 foes.splice(foes.indexOf(M),1);setTimeout(()=>drop(M),60);
 secDead(M);if(!self){kills++;$('#k').textContent=kills;msnKill(M);xpAdd(2);zK++;if(zK%4==0)awardKillVouchers(1)}
 if(M===foe)setTimeout(()=>{if(foe===M)retarget(true)},300)}
// 指揮型：雷達連結小隊（散布 0.75 倍、主砲裝填 0.88 倍）；指揮者被擊毀小隊失控暴走（全員直衝、速度 1.3 倍、裝填 0.75 倍，但散布 1.45 倍、不再包抄）
const linked=GR=>GR.cmdr&&GR.cmdr.alive&&GR.cmdr.parts.ant.alive,cmdK=M=>M.grp.broken?1.45:linked(M.grp)&&M!==M.grp.cmdr?.75:1;
// 指揮者被擊毀：機器不會怕，失去協調後改成不顧掩護全員衝鋒、射速加快，但準度變差
function cmdLost(M){const GR=M.grp;if(GR.broken)return;GR.broken=true;GR.state='fight';GR.calm=0;banner(GR.n+'：指揮者被擊毀，小隊失控暴走');
 for(const X of foes)if(X.grp===GR&&X.alive&&X!==M){label(wp(X.parts.hull),'失控暴走','r');X.flk=0}}
function cmdAI(M,tp,d,to,dt){const a=M.parts,GR=M.grp,t=G.uTime.value;if(a.ant.alive){M.antG.rotation.y+=dt*1.3;M.pulse=(M.pulse||0)-dt;
  if(M.pulse<=0&&GR.state=='fight'){M.pulse=2.6;const h=M.antG.getWorldPosition(v());h.y+=1;for(let i=0;i<22;i++){const q=i/22*6.283;fx.add({x:h.x,y:h.y,z:h.z,vx:Math.cos(q)*14,vy:0,vz:Math.sin(q)*14,k:1,s:.28,life:.55,a:1,c:[1,.25,.15],dr:1.2})}
   for(const X of foes)if(X.grp===GR&&X.alive&&X!==M){const p=wp(X.parts.hull);fx.add({x:p.x,y:p.y+1.5,z:p.z,vx:0,vy:0,vz:0,k:1,s:.6,life:.12,a:1,fade:0,c:[1,.3,.2]})}
   if(!M.lk){M.lk=1;label(h,'指揮鏈接：小隊命中提升','r')}}}
 else if(!M.lkx){M.lkx=1;label(wp(M.parts.hull),'雷達摧毀　指揮鏈中斷','g');banner(GR.n+'的指揮鏈被切斷')}
 if(!a.tur.alive)return;aim(M,tp,1.2,dt);if(!a.gun.alive||d>45)return;const off=Math.abs(wrap(to-M.ty));M.cd-=dt;if(M.cd<=0&&off<.25){M.bst=14;M.cd=rand(3,4.5)*Math.sqrt(nFight)}
 if(M.bst>0){M.mt=(M.mt||0)-dt;if(M.mt<=0){M.mt=.08;M.bst--;const m=M.muz.getWorldPosition(v());shoot(M,m,tp,.04,70,{pen:28,dmg:2.4});flash(m,.6,.8);SND.gat()}}}
function hoverFx(M,dt){if(M.alive&&M.rots)for(const r of M.rots)if(!r.p||r.p.alive)r.g.rotation.y+=dt*11*r.dir;if(!M.alive||M.lost>1||Math.random()>dt*14)return;const f=['fanLF','fanRF','fanLB','fanRB'].map(k=>M.parts[k]).filter(q=>q&&q.alive);if(!f.length)return;const q=f[Math.random()*f.length|0],w=wp(q);w.y-=.35;
 fx.add({x:w.x+rand(-.25,.25),y:w.y,z:w.z+rand(-.25,.25),vx:0,vy:-3,vz:0,k:3,s:rand(.25,.4),life:.12,a:1,c:[.7,.95,1]});if(Math.random()<.35&&M.pos.distanceTo(P.pos)<60){const g=v(w.x,height(w.x,w.z)+.1,w.z);dust(g,1,.8)}}
function ambient(M,dt){M.fireT-=dt;if(M.fireT>0)return;const far=M.pos.distanceTo(P.pos)>45;M.fireT=M.alive?.16:.12;if(far)return;
 if(M.player){if(M.alive){const s=Math.random()<.5?-.6:.6,p=M.tur.localToWorld(v(s,1.8,-1.56));smoke(p,1,.26,{life:.8,a:.5,c:[.36,.33,.3]});if(M.parts.hull.hp<160)smoke(M.tur.localToWorld(v(0,1,-1)),1,.6)}else{smoke(M.tur.localToWorld(v(0,1,-.5)),1,1.1,{life:2.6});fire(M.tur.localToWorld(v(0,.9,-.6)),.8)}return}
 const E=M.body.localToWorld(v(...(M.fireP||[0,1,-2])));if(M.alive){const ex=M.exh||[[.62,2.5,-2.3],[-.62,2.5,-2.3]];if(!M.parts.eng||M.parts.eng.alive){if(ex.length)smoke(M.body.localToWorld(v(...ex[Math.random()*ex.length|0])),1,.34,{life:.9,a:.6,c:[.33,.31,.29]})}
  else{smoke(E,1,1.15,{life:2.4});fire(E,.9);if(Math.random()<.3)fire(E,.6)}if(M.parts.tur&&!M.parts.tur.alive)smoke(M.tur.localToWorld(v(0,1,0)),1,.6)}
 else if(M.burn>0){M.burn-=.12;const c=M.body.localToWorld(v(rand(-.6,.6),.9,rand(-1.4,.6)));smoke(c,1,1.3*Math.min(1,M.burn/8+.3),{life:2.8});if(M.burn>6){fire(c,.9);fire(c,.6)}}}
let nFight=1;
function step(dt){stepStore(dt);supportStep(dt);G.uTime.value+=dt;bdt=dt;bt-=dt;pbt-=dt;if(pbt<=0&&pSum>=1&&pSumP&&pSumAt){label(pSumAt.clone().add(v(0,1.35,0)),pSumP.label+' -'+Math.round(pSum),pSum>=15?'r':'o');pSum=0;pSumP=null;pSumAt=null;pbt=.28}stepPlayer(dt);beachFire(dt);beachAmb(dt);for(const GR of groups)if(GR.tr)trainStep(GR,dt);nFight=Math.max(1,foes.filter(M=>M.alive&&M.grp.state=='fight'&&M.pos.distanceTo(P.pos)<75).length);P.noise=Math.max(0,(P.noise||0)-dt);
 // 連線（mp.js）：隊員不算敵人 AI，照隊長送來的位置；隊長算 AI 時，每個敵人把「P」暫時換成它要打的那位玩家（最近的），打中隊員的代理座機再轉給那位隊員
 if(MP.client&&MP.field)clientFoes(dt);else{const P0=P;try{for(const M of[...foes]){if(MP.field)P=mpTgt(M,P0);const d=M.pos.distanceTo(P.pos);M.near=M.kind=='a'||M.kind=='b'||M.kind=='r'||M.kind=='o'||(M.kind=='e'?d<Math.max(105,M.sp.far):M.kind=='m'?M.air||d<Math.max(105,(M.sp.rng||0)+15,M.sp.see+10):d<105);if(M.near)stepFoe(M,dt);else if(M.alive&&M.mobile&&M.grp.state=='fight'&&!M.lost&&!M.R&&!(M.kind=='m'&&M.air)){const k=(M.air?9:M.kind=='z'?5:2.6)/d;M.pos.x+=(P.pos.x-M.pos.x)*k*dt;M.pos.z+=(P.pos.z-M.pos.z)*k*dt;M.yaw=Math.atan2(P.pos.x-M.pos.x,P.pos.z-M.pos.z);M.pos.y=height(M.pos.x,M.pos.z)}else if(M.grp.state!='fight'&&M.alive){M.mobile&&patrol(M,dt);M.pos.y=height(M.pos.x,M.pos.z)}}}finally{P=P0}}
 slowT-=dt;if(slowT<=0){slowT=.4;const VP=specStep();for(const p of props)p.mesh.visible=Math.hypot(p.x-VP.pos.x,p.z-VP.pos.z)<100;for(const M of[...foes,...wrecks]){const on=M.pos.distanceTo(VP.pos)<(M.air?190:100);M.root.visible=M.legsG.visible=on}for(const M of mechs()){const on=M.pos.distanceTo(VP.pos)<160;M.root.visible=M.legsG.visible=on}
  if(Math.hypot(VP.pos.x-gx,VP.pos.z-gz)>6){gx=VP.pos.x;gz=VP.pos.z;props.grass(gx,gz)}reveal();retarget(false);
  $('#bb').hidden=over;msnStep();if(MP.host&&MP.field){const P0=P;try{for(const X of alivePl(P0)){P=X;repStep()}}finally{P=P0}}else if(!MP.client)repStep();if(!MP.client)secStep();const sw=swamp(P.pos.x,P.pos.z)>.5;if(sw&&!step.sw)label(P.pos.clone().add(v(0,3.5,0)),TER.k=='l1'?slowName(P.pos.x,P.pos.z):TER.k=='bocage'?'涉水：移動變慢':'泥沼：移動變慢','y');step.sw=sw;
  for(const GR of groups)if(GR.rout>0){GR.rout-=dt;if(GR.rout<=0){GR.state='patrol';GR.wi=0;GR.calm=0}}
  if(!MP.client)for(const GR of groups)if(GR.fixed&&GR.state!='fight'&&P.alive){const A=foes.find(X=>X.grp===GR);if(A&&!safe()&&(A.kind=='a'||A.pos.distanceTo(P.pos)<125)&&groups.some(o=>o!==GR&&o.state=='fight'&&foes.some(X=>X.grp===o&&X.pos.distanceTo(P.pos)<60))){GR.state='fight';GR.calm=0;banner(GR.n+'收到座標')}}
  for(const m of MINES)if(!m.gone&&P.alive&&Math.hypot(P.pos.x-m[0],P.pos.z-m[1])<1.6){m.gone=true;const at=v(m[0],height(m[0],m[1])+.2,m[1]);boom(at,1.1);splash(P,at,3.6,80*(kf().mine||1));label(at.clone().add(v(0,3,0)),'踩到地雷','r')}
  for(const W of wrecks)if(W.loot&&W.pos.distanceTo(P.pos)<6&&P.alive){W.loot=false;for(const S of P.slots){if(S.w=='can'){const L0=mixOf(S);for(let i=0;i<(S.l?2:3)+(has('a5')?1:0)&&S.ammo<capOf(S);i++){const k=ATK.filter(k=>L0[k]>0).sort((a,b)=>(S.am[a]-L0[a])-(S.am[b]-L0[b]))[0]||'ap';S.am[k]++;S.ammo++}}else S.ammo=Math.min(AM[S.w],S.ammo+{can:3,gat:150,rkt:6}[S.w])}if(P.ms)P.ms.ammo=Math.min(P.ms.max,P.ms.ammo+(P.ms.type=='how'?3:4));label(W.pos.clone().add(v(0,3,0)),'回收彈藥','y');dia()}
  mapT++;if(mapT%2==0)drawMap($('#mm'),false);if(!$('#map').hidden)mapDraw()}
 for(const M of[P,...foes.filter(M=>M.root.visible||M.air),...wrecks.filter(w=>w.root.visible||w.air&&!w.landed),...mechs()]){if(M.dropT){M.vd=(M.vd||0)+14*dt;M.drop+=M.vd*dt;if(M.air&&M.drop<M.dropT){M.pos.x+=M.vel.x*dt;M.pos.z+=M.vel.z*dt;M.vel.multiplyScalar(Math.exp(-dt*.3));M.yaw+=dt*(M.kind=='b'?.8:2.6);if(Math.random()<dt*20)smoke(wp(M.parts.hull),1,.8,{life:1.6,a:.8,c:[.25,.23,.21]})}if(M.drop>=M.dropT){if(M.air&&!M.landed){M.landed=1;const q=v(M.pos.x,height(M.pos.x,M.pos.z)+.5,M.pos.z),big=M.kind=='v'||M.kind=='b';boom(q,big?2.4:.7);SND.boom(big?1.3:.5);shake=Math.max(shake,big?.4:.08);if(big&&P.alive&&P.pos.distanceTo(q)<9)splash(P,q,8,60);if(M.alive)kill(M,true)}if(M.vd>1.5&&M.dropT>1){dust(M.pos,16,1.3);shake=.35;SND.hit()}M.drop=M.dropT;M.vd=0;if(!M.alive||M.lost>1)M.dropT=M.drop}}gait(M,dt);pose(M,dt);ambient(M,dt);if(M.hover)hoverFx(M,dt)}
 mpStep(dt);escStep(dt);stepShots(dt);stepRockets(dt);stepDebris(dt);fx.step(dt);stepCine(dt);G.uFlash.value.w*=Math.exp(-dt*22);{const F=G.uFlash.value;if(!(isFinite(F.x)&&isFinite(F.y)&&isFinite(F.z)&&isFinite(F.w))||F.w<1e-3)F.set(0,0,0,0)}
 if(bT>0&&(bT-=dt)<=0)$('#ban').hidden=true;
 // camera
 if(free){(fpv?camFPV:camFree)(dt);stepLabs(dt);hud();$('#ret').hidden=true;return}
 // 主人指定的視角（2026-12-17 截圖）：走路和鎖定都用同一種高俯角、拉遠的框法；沒鎖定時假想前方 30 公尺有目標，鎖定後轉向目標
 // 主人 2026-12-18：鎖定時鏡頭轉向要平滑，不能跳來跳去 → 轉向用有加速度的角速度（起步、停下都慢慢來，最快每秒 1.5 弧度），交戰判定加回差（65 公尺進、72 公尺出），取景偏移跟著鏡頭方向走、不再直接切到目標方向
 // 主人 2026-12-18 再反映「視角莫名其妙被改橫向」：原因是自動鎖定抓到側面（側射砲廓）的敵人時鏡頭會轉過去。改成鏡頭完全不跟鎖定轉、也不因鎖定拉遠；瞄準照樣交給鎖定，鎖定的敵人在畫面外時準星停在畫面邊緣指出方向
 const fd=1e9,eng=false;camE=eng;const port=cam.aspect<1;{let want=0;if(eng){const e=foe.pos.clone().sub(P.pos);want=clamp(wrap(Math.atan2(e.x,e.z)-cyaw)*2.2,-1.5,1.5)}camYV+=(want-camYV)*Math.min(1,dt*3.5);cyaw+=camYV*dt}
 const fw=v(Math.sin(cyaw+orb),0,Math.cos(cyaw+orb));camD+=((eng?Math.max(30,fd):30)-camD)*Math.min(1,dt*1.2);const D=camD,d=fw.multiplyScalar(D);
 orbT-=dt;
 const mid=(spec&&spec.root?spec:P).pos.clone().addScaledVector(d,(port?.59:.5)*Math.min(1,24/Math.max(D,1))*clamp((zoom-.42)/.5,0,1));mid.y+=1.1+clamp(1-zoom,0,.5)*2;camT.lerp(mid,Math.min(1,dt*3));
 const dist=(port?17+D*.78:19+D*.85)*zoom,pt=clamp((port?.9:.8)+pitchO,.06,1.4),a=cyaw+orb;shake*=look.shk===0?0:Math.exp(-dt*8);
 const lowK=clamp((.55-pt)/.45,0,1),rx=Math.cos(a)*lowK*5.5*zoom,rz=-Math.sin(a)*lowK*5.5*zoom;cam.position.set(camT.x-Math.sin(a)*Math.cos(pt)*dist-rx,camT.y+Math.sin(pt)*dist+lowK*3,camT.z-Math.cos(a)*Math.cos(pt)*dist-rz);cam.position.y=Math.max(cam.position.y,height(cam.position.x,cam.position.z)+1.2);cam.lookAt(camT);
 // 主人 2026-12-19：鏡頭壓到最低後繼續往下拖＝抬頭往上看（看飛機用），最多約 30 度
 {const up=clamp((-.74-pitchO)*.65,0,.55);if(up)cam.rotateX(up)}if(frB>0){frB=Math.max(0,frB-dt/.6);const k=1-frB,e=k*k*(3-2*k);cam.position.lerpVectors(frP0,cam.position.clone(),e);cam.quaternion.slerpQuaternions(frQ0,cam.quaternion.clone(),e)}cam.position.x+=rand(-shake,shake);cam.position.y+=rand(-shake,shake);cam.updateMatrixWorld();
 stepLabs(dt);hud();const r=$('#ret');if(foe&&foe.alive&&foe.parts[tgt]){const q=wp(foe.parts[tgt]).project(cam),W0=VW(),H0=VH();let nx=q.x,ny=q.y;if(q.z>1){nx=-nx;ny=-ny}const off=q.z>1||Math.abs(nx)>.92||Math.abs(ny)>.88;if(off){const m=Math.max(Math.abs(nx)/.92,Math.abs(ny)/.88,1e-3);nx/=m;ny/=m}const x=(nx*.5+.5)*W0,y=(-ny*.5+.5)*H0;r.classList.toggle('off',off);r.hidden=false;r.style.transform=`translate(${x|0}px,${y|0}px)`;if(G.uTime.value>(hud.t||0)){hud.t=G.uTime.value+.25;dirty=true}}else r.hidden=true}
/* ---- 聯軍前進基地（主頁面）、任務、空投 ---- */
let MS=[];let DZ=[];

/* ---- 地圖資料表（主人 2026-12-17：分級地圖、逐關解鎖、軍階）。主人 2026-12-18：測試地圖、灰燼平原（聯合作戰）、舊的樹籬區與五區分區版都刪掉，只留布雷瓦勒戰區（之後的地圖都做專門的） ---- */
const LN=z=>[BOC.lx(z),z];
const MAPS={
 lv2:{k:'lv2',n:'施工中',lv:'等級二',soon:1},lv3:{k:'lv3',n:'施工中',lv:'等級三',soon:1}};
const FREE_T={id:'free',n:'自由作戰',th:'—',tp:0,xp:0,need:0};
const TH={};
// 換區入口旁清出一條通道（主人 2026-12-18「出生點會卡住，沒有連接起來的感覺」）：入口往區內 45 公尺、寬 20 公尺不長樹籬（全域座標）
function gClear(m){const H=m.half||180,o=[];for(const sd in m.sides)for(const[x,z]of m.sides[sd]){const gx=x+(m.ox||0),gz=z+(m.oz||0),ix=sd=='E'?-1:sd=='W'?1:0,iz=sd=='N'?-1:sd=='S'?1:0,ex=gx+ix*45,ez=gz+iz*45;o.push([Math.min(gx,ex)-10,Math.min(gz,ez)-10,Math.max(gx,ex)+10,Math.max(gz,ez)+10])}return o}
let thL=null,c3K=1,gates=[],gateP=[],gateS=null,landS=null;
// ---- 等級一 合併大地圖（主人 2026-12-18 定案重製，T-012）：五區各 500×500 無縫一整張，每次出擊東西隨機鏡像 ----
// 敵人第一步先用現有單位擺在合理位置（碉堡、砲都放在打得到玩家路線的地方）；第二步起逐批換成 1944 年德軍真實口徑的新單位
const XRz=z=>xrL(z);
// 灘頭砲廓（主人 2026-12-19：原本擺在崖腳射界被卵石堤擋住、沒對準谷口；第一次移到卵石堤頂又穿模）→ 照奧馬哈實際配置，蓋在卵石堤正後方整平的小土丘上（L1.CASE／L1.padZ，renderer/l1ter.js），
// 側射砲廓在灘頭兩端沿灘頭橫掃；H669 在谷口肩部，射口朝自己谷口前的卵石堤缺口與缺口前的灘頭（位置、朝向、平台都在 L1.CASE）
const SHZ=X=>L1.padZ(X),CY=X=>L1.CASE.find(c=>c[1]==X)[2];
const G1=[
 // 灘頭守軍照奧馬哈（DESIGN「等級一德軍火砲與工事」第三節）：兩端 R677 砲廓沿灘對射；每條谷口一個據點＝H669 野砲砲廓側射＋R667 守反戰車牆缺口（這 8 座是搶灘目標）
 {n:'灘頭砲廓群',fixed:1,goal:1,r:[[-166,-470]],p:[[-196,SHZ(-196)],[224,SHZ(224)],[-102,SHZ(-102)],L1.R667[0],[54,SHZ(54)],L1.R667[1],[112,SHZ(112)],L1.R667[2]],t:[EI('c677'),EI('c677'),EI('h669'),EI('r667'),EI('h669'),EI('r667'),EI('h669'),EI('r667')],y:[CY(-196),CY(224),CY(-102),L1.R667[0][2],CY(54),L1.R667[1][2],CY(112),L1.R667[2][2]]},
 // 灘頭機槍陣地（主人 2026-12-19）：卵石堤頂的托布魯克雙聯 MG 42 坑、崖坡半腰的野戰機槍；每座各自六成機率出場，每次出擊不同（候選位置與整平在 L1.BMG）
 ...L1.BMG.crest.map(([X,z],i)=>({n:'卵石堤機槍坑 '+(i+1),fixed:1,opt:.6,r:[[X,z]],p:[[X,z]],t:[EI('tbmg')],y:[PI]})),
 ...L1.BMG.bluff.map(([X,z],i)=>({n:'崖坡機槍 '+(i+1),bluff:true,fixed:1,opt:.6,r:[[X,z]],p:[[X,z]],t:[EI('fmg')],y:[PI]})),
 // 谷口據點的托布魯克坑與露天機槍（中谷口多一座 R35 砲塔與前沿觀測所）
 {n:'西谷口據點',fixed:1,r:[[-140,-450]],p:[L1.BMG.fixed[0],[-124,-444],L1.BMG.road[0]],t:[EI('tbmg'),EI('tbmo'),EI('fmg')],y:[PI,PI,PI]},
 {n:'中谷口據點',fixed:1,r:[[10,-450]],p:[L1.BMG.fixed[1],[28,-444],L1.R35,L1.BMG.road[1],[70,-346]],t:[EI('tbmg'),EI('tbmo'),EI('tbr35'),EI('fmg'),EI('ost')],y:[PI,PI,PI,PI,PI]},
 {n:'東谷口據點',fixed:1,r:[[150,-450]],p:[L1.BMG.fixed[2],[126,-448],L1.BMG.road[2]],t:[EI('tbmg'),EI('tbmo'),EI('fmg')],y:[PI,PI,PI]},
 // 據點之間：崖頂野戰機槍；崖頂後方迫擊砲坑預先標定谷口（PRE）
 {n:'崖頂機槍線',fixed:1,r:[[-80,-344]],p:[[-300,-350],[-210,-346],[-80,-344],[84,-350]],t:[EI('fmg'),EI('fmg'),EI('fmg'),EI('fmg')],y:[PI,PI,PI,PI]},
 {n:'崖後迫擊砲',fixed:1,r:[[0,-260]],p:[[-70,-280],[60,-236]],t:[EI('gw34'),EI('gw34')],y:[PI,PI]},
 // 前線防空（涵蓋三條登陸航線，需先推進壓制才能安全空投／轟炸）
 {n:'崖頂防空陣地',fixed:1,r:[[12,-330]],p:[[-140,-330],[12,-330],[168,-332]],t:[EI('opel'),EI('fv38'),EI('fv38')],y:[PI,PI,PI]},
 // 中段防空網（涵蓋樹籬區與河谷通道，銜接補給站與機場防空）
 {n:'中段防空網',fixed:1,r:[[-120,40]],p:[[-200,-105],[-120,40],[220,-40],[160,210]],t:[EI('fv38'),EI('opel'),EI('opel'),EI('fv38')],y:[PI,PI,PI,PI]},
 // 瓦勒岬砲台（隆格模型）：4 座 M272 射口朝海，射擊指揮所在崖邊，3 門四聯裝防空
 {n:'瓦勒岬砲台',fixed:1,r:[[-370,-540]],p:[[-430,-532],[-390,-536],[-350,-536],[-310,-532],[-370,-572],[-455,-520],[-292,-552],[-370,-512]],t:[EI('m272'),EI('m272'),EI('m272'),EI('m272'),EI('fcp'),EI('fv38'),EI('fv38'),EI('fv38')],y:[2.36,2.36,2.36,2.36,PI,PI,PI,PI]},
 {n:'觀測岬',fixed:1,r:[[430,-552]],p:[[430,-560],[450,-540],[410,-548]],t:[EI('ost'),EI('fv38'),EI('tbmg')],y:[-1.75,-1.75,-1.75]},
 // 主人 2026-12-19 嫌灘頭純走路：三段灘頭各有一群（原本三選一）
 {n:'灘頭鬼火群（西）',r:[[-170,-612],[-120,-608],[-80,-614]],t:[MI('ir'),MI('ir'),MI('ir')]},
 {n:'灘頭鬼火群（中）',r:[[-40,-612],[20,-608],[70,-614]],t:[MI('ir'),MI('ir'),MI('ir')]},
 {n:'灘頭鬼火群（東）',r:[[100,-612],[150,-608],[190,-614]],t:[MI('ir'),MI('ir'),MI('ir')]},
 {n:'台地哭喪婦群',opt:.7,r:[[-100,-320],[-60,-300],[-140,-290]],t:[MI('kw'),MI('kw'),MI('kw'),MI('kw')]},
 {n:'灘頭裝甲預備隊',r:[[-40,-300],[60,-290],[0,-240],[-80,-270]],t:[MI('gw4c'),MI('pz3')]},
 {n:'樹籬裝甲巡邏',r:[[-380,-150],[-250,-100],[-150,-180],[-250,-200]],t:[MI('gs'),MI('pz3')]},
 {n:'聖瓦勒守備',fixed:1,r:[[-222,-84]],p:[[-242,-76],[-200,-68],[-210,-56]],t:[EI('fmg'),EI('fmg'),EI('pak40')],y:[2.74,2.14,2.14]},// 射界照視線檢查調過（村裡房子會擋）
 {n:'樹籬機槍',fixed:1,r:[[-300,-200]],p:[[-330,-214],[-262,-186],[-140,-48]],t:[EI('fmg'),EI('fmg'),EI('fmg')],y:[PI,PI-.4,PI+.2]},
 {n:'樹籬迫擊砲',fixed:1,r:[[-280,-20]],p:[[-280,-20]],t:[EI('gw34')],y:[PI]},
 {n:'誘餌小隊',r:[[-130,-120],[-160,-90],[-110,-80]],t:[MI('gw4c'),MI('gw4c')],lure:{to:[-300,20]}},
 {n:'勒韋丘伏擊組',amb:1,r:[[-330,40]],p:[[-318,34],[-346,46]],t:[MI('gh'),MI('gh')],y:[PI-.4,PI-.4]},
 {n:'樹籬噴火組',r:[[-420,0],[-380,60],[-440,120]],t:[MI('sh'),MI('kw'),MI('kw'),MI('kw')]},
 {n:'樹籬觀測車',opt:.8,r:[[-300,150],[-200,120],[-150,200]],t:[MI('lb')]},
 {n:'樹籬哭喪婦群',opt:.6,r:[[-100,40],[-60,0],[-140,-10]],t:[MI('kw'),MI('kw'),MI('kw'),MI('kw')]},
 {n:'石橋守備',fixed:1,r:[[0,-6]],p:[[XRz(-20)+44,-6],[XRz(-20)+30,-46]],t:[EI('pak43'),EI('tbmg')],y:[-PI/2,-PI/2]},
 // 堤道東頭：一門反戰車砲加機槍碉堡就封得住堤道（考據：La Fière）
 {n:'堤道守備',fixed:1,r:[[XRz(-150)+116,-150]],p:[[XRz(-150)+130,-136],[XRz(-150)+110,-158]],t:[EI('pak40'),EI('tbmg')],y:[-PI/2,-PI/2]},
 {n:'聖阿芒橋守備',fixed:1,r:[[XRz(455)+40,440]],p:[[XRz(455)+40,440]],t:[EI('pak40')],y:[-PI/2]},
 // Nebelwerfer 41 一個連（3 具）在河谷東岸高地，射程 920 蓋住河谷與樹籬區東半
 {n:'東岸火箭砲連',fixed:1,r:[[474,-200]],p:[[470,-230],[478,-200],[470,-170]],t:[EI('nw41'),EI('nw41'),EI('nw41')],y:[-PI/2,-PI/2,-PI/2]},
 {n:'河谷東岸驅逐車',r:[[430,-100],[440,0],[430,100]],t:[MI('gf')]},
 {n:'河谷巡邏',r:[[-196+392,-200],[226,-70],[230,100],[200,200]],t:[MI('tm'),MI('fm')]},
 {n:'東岸火箭車',r:[[450,60],[460,150],[440,200]],t:[MI('tk'),MI('tk')]},
 {n:'砲兵觀測組',opt:.8,r:[[140,80],[100,-50],[180,-150]],t:[MI('lb')]},
 {n:'河谷鬼火群',opt:.6,r:[[260,40],[230,-20],[200,60]],t:[MI('ir'),MI('ir'),MI('ir'),MI('ir')]},
 {n:'機場設施',fixed:1,goal:1,r:[[-240,606]],p:[[-300,610],[-240,610],[-180,610],[-66,618],[-46,624]],t:[28,28,28,24,24],y:[PI,PI,PI,0,0]},
 // 考據：輕高砲放在跑道進場兩端、離起降區 30～100 公尺
 {n:'機場防空',fixed:1,r:[[-488,470]],p:[[-488,446],[-488,500],[-8,446],[-8,500],[-400,430],[-120,430]],t:[EI('fv38'),EI('fv38'),EI('fv38'),EI('fv38'),EI('opel'),EI('opel')],y:[PI,PI,PI,PI,PI,PI]},
 {n:'機場 88 高砲連',fixed:1,r:[[-300,680]],p:[[-300,700],[-320,680],[-300,660],[-280,680]],t:[EI('flak88'),EI('flak88'),EI('flak88'),EI('flak88')],y:[PI,PI,PI,PI]},
 {n:'跑道巡邏',r:[[-440,440],[-260,440],[-100,440],[-260,440]],t:[MI('tm'),MI('kw'),MI('kw')]},
 {n:'機場哭喪婦群',r:[[-240,540],[-180,560],[-300,560]],t:[MI('kw'),MI('kw'),MI('kw'),MI('kw')]},
 {n:'機場渡鴉',opt:.7,r:[[-240,500],[-120,560],[-360,560]],t:[MI('rb')]},
 {n:'林道伏擊組',amb:1,r:[[-250,300]],p:[[-262,306],[-236,310]],t:[EI('pak40'),MI('gh')],y:[PI,PI]},
 {n:'指揮中樞',fixed:1,goal:1,r:[[212,504]],p:[[212,504],[300,ridgeZL(300)+3]],t:[29,26],y:[PI,0]},
 // 三座獨立砲兵陣地：每區核心 3 門 15 公分 sFH 18 大口徑重砲，周圍配三層防空（88 高砲＋opel＋四聯裝 fv38）與機槍護衛
 {n:'甲砲兵陣地',fixed:1,goal:1,r:[[222,684]],p:[[186,678],[222,684],[258,678]],t:[EI('sfh'),EI('sfh'),EI('sfh')],y:[PI,PI,PI]},
 {n:'砲兵連發電機',fixed:1,r:[[140,666]],p:[[140,666]],t:[EI('battgen')],y:[PI]},
 {n:'甲砲兵陣地防空',fixed:1,r:[[222,712]],p:[[158,712],[286,712],[222,720],[138,652],[306,652],[222,648]],t:[EI('flak88'),EI('flak88'),EI('opel'),EI('fv38'),EI('fv38'),EI('tbmg')],y:[PI,PI,PI,PI,PI,PI]},
 {n:'乙砲兵陣地',fixed:1,goal:1,r:[[468,262]],p:[[468,232],[468,262],[468,292]],t:[EI('sfh'),EI('sfh'),EI('sfh')],y:[-PI/2,-PI/2,-PI/2]},
 {n:'乙砲兵陣地防空',fixed:1,r:[[454,262]],p:[[454,306],[444,244],[444,280],[484,218],[484,306],[446,220]],t:[EI('flak88'),EI('opel'),EI('opel'),EI('fv38'),EI('fv38'),EI('tbmg')],y:[-PI/2,-PI/2,-PI/2,-PI/2,-PI/2,-PI/2]},
 {n:'丙砲兵陣地',fixed:1,goal:1,r:[[-128,692]],p:[[-164,686],[-128,692],[-92,686]],t:[EI('sfh'),EI('sfh'),EI('sfh')],y:[PI,PI,PI]},
 {n:'丙砲兵陣地防空',fixed:1,r:[[-128,718]],p:[[-128,722],[-178,668],[-78,668],[-178,718],[-78,718],[-128,662]],t:[EI('flak88'),EI('opel'),EI('opel'),EI('fv38'),EI('fv38'),EI('tbmg')],y:[PI,PI,PI,PI,PI,PI]},
 {n:'鎮口碉堡',fixed:1,r:[[170,392]],p:[[164,384],[232,386],[196,372]],t:[EI('tbmg'),EI('tbmg'),EI('pak40')],y:[PI,PI,PI]},
 {n:'嶺上守備',fixed:1,r:[[190,560]],p:[[198,558],[232,553]],t:[EI('tbmg'),EI('tbmg')],y:[PI,PI]},
 {n:'鎮內裝甲連',r:[[200,440],[240,480],[200,520],[160,480]],t:[MI('tg'),MI('tm'),MI('gw4c')]},
 {n:'鎮內巡邏',r:[[140,420],[260,420],[260,520],[140,520]],t:[MI('gw4c'),MI('sh')]},
 {n:'核心鬼臉天蛾',opt:.7,r:[[100,380],[300,380],[200,560]],t:[MI('th')]},
 // 第二批（v0.72.1）：觀測機在河谷與樹籬上空繞圈報座標；送葬列車沿鐵路補給線巡邏；陵寢停在機場油庫支線，靠報喪人、報死鳥、觀測所報座標開砲
 {n:'砲兵觀測機',opt:.8,r:[[120,0],[200,200],[-60,120],[-200,-60]],t:[MI('tv')]},
 {n:'鐵道巡邏',r:[[124,10]],t:[MI('tz')]},
 {n:'陵寢列車砲',fixed:1,r:[[-60,606]],t:[MI('ms')]},
 {n:'補給站守備',fixed:1,r:[[60,400]],p:[[62,404],[-12,350]],t:[EI('fv38'),EI('tbmg')],y:[PI,PI]},
 {n:'補給站裝甲',r:[[10,330],[30,250],[60,200],[30,250]],t:[MI('gw4c'),MI('gs')]}];
const mirG=(gs,s)=>gs.map(g=>{const f=a=>a&&a.map(([x,z])=>[s*x,z]),o={...g,r:f(g.r)};if(g.p)o.p=f(g.p);if(g.y)o.y=g.y.map(y=>s*y);if(g.lure)o.lure={...g.lure,to:[s*g.lure.to[0],g.lure.to[1]]};if(g.var)o.var=g.var.map(v=>({...v,...(v.p?{p:f(v.p)}:{}),...(v.r?{r:f(v.r)}:{})}));return o});
// 接管火砲佔的地：砲位周圍的房屋、樹木、樹籬、鐵絲網拿掉（考據：只砍掉據點附近的樹籬清出射界），半徑照模型大小
const ER={c677:11,h669:10,r667:8,m272:12,fcp:8,battgen:7,ost:6,flak88:7,lefh:6,sfh:7.5,pak43:6,pak40:5,opel:5,nw41:4,fv38:4,tbmg:4,tbmo:4,tbr35:4,fmg:4,gw34:4};
function clearEmp(scene,ps,gs){const E2=[];for(const g of gs)g.t.forEach((ti,j)=>{const t=TY[ti];if(t&&t[2]=='e'&&g.p)E2.push([g.p[j][0],g.p[j][1],ER[t[3].id]||5])});
 for(let i=ps.length-1;i>=0;i--){const p=ps[i];let hit=false;for(const[x,z,R]of E2){let d;if(p.seg){const[ax,az,bx,bz]=p.seg,ex=bx-ax,ez=bz-az,t=clamp(((x-ax)*ex+(z-az)*ez)/(ex*ex+ez*ez||1),0,1);d=Math.hypot(x-ax-ex*t,z-az-ez*t)}else d=Math.hypot(x-p.x,z-p.z)-Math.min(p.r||0,5);if(d<R){hit=true;break}}
  if(hit){scene.remove(p.mesh);ps.splice(i,1)}}}
// 主人 2026-12-18：這張地圖的任務就是一開始定好的作戰目標，全部完成才算勝利，沒完成就是失敗；說明不寫會隨機的東西
const L1N_OP={id:'l1nop',n:'布雷瓦勒戰役',th:'高',tp:16,xp:450,dz:0,obj:'作戰目標',
 op:[{n:'灘頭砲廓',g:'灘頭砲廓群'},{n:'海岸砲台',g:'瓦勒岬砲台',e:'m272'},{n:'甲砲兵陣地',g:'甲砲兵陣地'},{n:'乙砲兵陣地',g:'乙砲兵陣地'},{n:'丙砲兵陣地',g:'丙砲兵陣地'},{n:'勒弗雷機場',g:'機場設施'},{n:'指揮中樞',g:'指揮中樞'}],
 d:'聯軍坐登陸艇衝上瓦勒灘頭，收復布雷瓦勒戰區。作戰目標一開始就定好，七項全部完成才是作戰勝利；沒有全部完成就撤離，或座機被擊毀，都是作戰失敗。\n'+
 '作戰目標：一、摧毀灘頭 8 座砲廓（灘頭兩端的 PaK 43/41 側射砲廓、三條谷口的 H669 野砲砲廓與 R667 小砲廓）。二、摧毀瓦勒岬 4 座 15 公分海岸砲廓。三、摧毀甲砲兵陣地（聖阿芒嶺後，3 門 15 公分 sFH 18 重砲，外圍設完整防空網）。四、摧毀乙砲兵陣地（灰柳河東岸高地，3 門 15 公分 sFH 18 重砲）。五、摧毀丙砲兵陣地（勒弗雷北嶺，3 門 15 公分 sFH 18 重砲）。六、摧毀勒弗雷機場的 3 座機庫與 2 座油庫。七、摧毀聖阿芒鎮的指揮所與嶺上雷達站。順序自己決定。\n'+
 '灘頭：退潮後的潮間帶有 137 公尺寬，中間兩道潮溝、四帶反登陸障礙（比利時門、綁地雷的木樁、斜坡障礙、捷克刺蝟）；卵石堤高 2.4 公尺，機甲爬不過，只能從三條谷口前的缺口過去。崖高 30 公尺，車輛只能走三條谷口，或靠河口那條谷口旁的 F-1 陡小徑慢慢爬。谷口有反戰車牆或反戰車壕；崖頂有機槍線，崖後迫擊砲預先標定了谷口。海岸砲廓靠崖邊的射擊指揮所瞄準，打掉指揮所就打不準。這些火砲都是被 AI 接管的無人兵器：打砲身、控制櫃、發電機、觀測鏡各有不同效果。\n'+
 '內陸：地形固定不翻轉，每次出擊會在戰場上隨機觸發不同戰術事件（敵軍增援車隊、低空空襲警報、突發濃霧、友軍補給空投、砲兵觀測機升空）。灰柳河谷南段被敵人放水淹成沼澤，只有一條堤道過得去。三座砲兵陣地每打掉一座就少 3 門重砲齊射；打掉甲陣地旁的發電機碉堡，可使甲陣地斷電停擺。機場在時會有空襲；指揮所與雷達站在時，敵人更準、支援更快。點開地圖看戰術圖。'};
MAPS.l1n={k:'l1n',sn:'布雷瓦勒戰區',n:'五區一體',thn:'布雷瓦勒戰區',lv:'等級一',ter:'l1',half:750,hx:500,grid:2.6,rank:0,seed:41,fog:'abendrot-fog-l1n',intel:1,uni:1,th:'L1U',mir:0,
 build:(scene,rnd)=>{const ps=l1Build(scene,rnd),s=L1.s,m=MAPS.l1n;m.patrols=mirG(G1,s);clearEmp(scene,ps,m.patrols);PRE=L1.DR.flatMap(d=>[[s*d.X,-470],[s*d.X,-440]]);// 迫擊砲預先標定：三條谷口口部與反戰車牆缺口
  const ew=X=>s*X<0?'西':'東';const[LW,LM,LE]=L1.LAND;m.dz=[{n:'灘頭'+ew(LW)+'段（登陸艇）',p:[s*LW,shoreL(LW)+4],land:1},{n:'灘頭中段（登陸艇）',p:[s*LM,shoreL(LM)+4],land:1},{n:'灘頭'+ew(LE)+'段（登陸艇）',p:[s*LE,shoreL(LE)+4],land:1}].sort((a,b)=>a.p[0]-b.p[0]);
  m.labels=[['瓦勒灘頭',0,-640],['瓦勒岬砲台',s*-370,-505],['觀測岬',s*430,-530],['科勒維',s*10,-262],['F-1 小徑',s*195,-470],['灰柳堤道',s*xrL(-150),-140],['聖瓦勒村',s*-222,-10],['勒韋丘',s*-330,90],['勒弗雷森林',s*-260,250],['灰柳河',s*xrL(80)+s*14,80],['石橋',s*xrL(-20),-6],['淺灘',s*xrL(330),342],['勒弗雷機場',s*-260,430],['補給站',s*30,460],['聖阿芒',s*196,540],['聖阿芒嶺',s*330,ridgeZL(330)+14],['甲砲兵陣地',s*222,728],['乙砲兵陣地',s*468,322],['丙砲兵陣地',s*-128,728]];
  m.boxes=[];return ps},
 patrols:[],ms:[L1N_OP],dz:[{n:'灘頭',p:[0,-600]}],labels:[],boxes:[],shore:x=>shoreL(L1.s*x)};
TH.L1U={n:'布雷瓦勒戰區',uni:1,src:[
 {k:'artyA',reg:'core',grp:'甲砲兵陣地',n:'甲砲兵陣地',s:'砲兵甲'},
 {k:'artyB',reg:'val',grp:'乙砲兵陣地',n:'乙砲兵陣地',s:'砲兵乙'},
 {k:'artyC',reg:'air',grp:'丙砲兵陣地',n:'丙砲兵陣地',s:'砲兵丙'},
 {k:'air',reg:'air',grp:'機場設施',n:'勒弗雷機場',s:'機場'},
 {k:'c3',reg:'core',grp:'指揮中樞',n:'聖阿芒指揮中樞',s:'指揮'}]};
// 合併大地圖的隨機事件（取代舊版地圖東西隨機鏡像）：每場出擊不重複抽 2 個事件，離開海灘後依序觸發
const EV_POOL=[
 {k:'reinf',n:'敵軍裝甲增援'},
 {k:'strafe',n:'低空空襲警報'},
 {k:'weather',n:'突發濃霧'},
 {k:'supply',n:'友軍補給空投'},
 {k:'spotter',n:'砲兵觀測機升空'}];
function evPick(){const pool=EV_POOL.slice(),out=[];for(let i=0;i<2&&pool.length;i++){const j=rand(pool.length)|0;out.push(pool.splice(j,1)[0])}return out.map((e,i)=>({k:e.k,n:e.n,t:i?rand(165,245):rand(48,96),done:0}))}
function evTrigger(ev){if(!P.alive||mode!='field')return;
 if(ev.k=='reinf'){const sx=204,sz=590,g={n:'增援車隊（隨機事件）',r:[[sx,sz],[P.pos.x,P.pos.z]],t:[MI('gw4c'),MI('pz3')]};const gi='EV'+(thL.rn++),GR=mkGroup(g,gi);GR.state='fight';GR.help=1;groups.push(GR);banner('【隨機事件】敵軍裝甲增援從聖阿芒北側出發');tone(520,260,.45,.06,'sawtooth');retarget(true);return}
 if(ev.k=='strafe'){if(!thL.st.air)return;const o=uSrc({grp:'機場設施'}),dx=o.x-P.pos.x,dz=o.z-P.pos.z,L=Math.hypot(dx,dz)||1,sx=P.pos.x+dx/L*210,sz=P.pos.z+dz/L*210,g={n:'突襲空襲機隊（隨機事件）',raid:1,r:[[sx,sz],[P.pos.x,P.pos.z]],t:[18,15]};const gi='EV'+(thL.rn++),GR=mkGroup(g,gi);GR.state='fight';GR.help=1;groups.push(GR);mpRaid(g,gi);banner('【隨機事件】低空空襲警報：敵機編隊突襲');tone(700,350,.6,.06,'square');retarget(true);return}
 if(ev.k=='weather'){if(!thL.fog0&&scene.fog){thL.fog0=[scene.fog.near,scene.fog.far]}if(scene.fog){scene.fog.near=24;scene.fog.far=88}thL.fogEnd=G.uTime.value+50;banner('【隨機事件】突發濃霧籠罩戰場　能見度大幅降低');tone(280,180,.5,.05,'sine');return}
 if(ev.k=='supply'){const a=rand(6.283),r=rand(75,115),x=clamp(P.pos.x+Math.cos(a)*r,-440,440),z=clamp(P.pos.z+Math.sin(a)*r,shoreL(L1.s*x)+45,700),y=height(x,z);const box=v(x,y,z);thL.sup=box;const m=new T.Mesh(new T.BoxGeometry(2.2,1.6,2.2),new T.MeshBasicMaterial({color:0xd8c24a}));m.position.set(x,y+.8,z);scene.add(m);thL.supM=m;banner('【隨機事件】友軍空投補給箱已降落　靠近即可回復耐久與彈藥');tone(440,660,.4,.06,'triangle');label(v(x,y+2.6,z),'補給空投','g');return}
 if(ev.k=='spotter'){const sx=-120,sz=710,g={n:'砲兵觀測機（隨機事件）',r:[[sx,sz],[P.pos.x,P.pos.z],[120,300]],t:[MI('tv')]};const gi='EV'+(thL.rn++),GR=mkGroup(g,gi);GR.state='fight';groups.push(GR);banner('【隨機事件】敵方砲兵觀測機升空　優先擊落以壓制砲火');tone(600,420,.45,.05,'triangle');return}}
// 合併大地圖的區域連動：三座獨立砲兵陣地各自計算存活火砲與開砲；同時推進隨機事件
const uAlive=S=>foes.filter(M=>M.alive&&M.grp&&M.grp.n==S.grp).length;
const uSrc=S=>{const g=foes.find(M=>M.grp&&M.grp.n==S.grp);return g?g.pos:v(0,0,0)};
function thStepU(th){const now=G.uTime.value;c3K=1;
 const gen=!groups.some(GR=>GR.n=='砲兵連發電機')||uAlive({grp:'砲兵連發電機'})>0;if(!gen&&!thL.genD){thL.genD=1;banner('砲兵連發電機碉堡已經摧毀　甲砲兵陣地斷電停擺')}
 for(const S of th.src){const n=S.k=='artyA'&&!gen?0:uAlive(S),was=thL.st[S.k];thL.st[S.k]=n;if(was>0&&n==0)banner(S.n+'已經摧毀　'+(S.k.startsWith('arty')?'少 3 門重砲火力':S.k=='air'?'不再有空襲':'敵人失去指揮與雷達'));if(n&&S.k=='c3')c3K=.8}
 // 濃霧恢復與空投補給拾取
 if(thL.fogEnd&&now>=thL.fogEnd){thL.fogEnd=0;if(thL.fog0&&scene.fog){scene.fog.near=thL.fog0[0];scene.fog.far=thL.fog0[1]}banner('濃霧逐漸散去　能見度恢復正常')}
 if(thL.sup&&Math.hypot(P.pos.x-thL.sup.x,P.pos.z-thL.sup.z)<10){for(const k in P.parts){const pt=P.parts[k];if(pt.alive)pt.hp=Math.min(pt.max,pt.hp+pt.max*.35)}for(const sl of P.slots||[])if(sl.am!=null&&sl.mx!=null)sl.am=Math.min(sl.mx,sl.am+Math.ceil(sl.mx*.4));if(thL.supM){scene.remove(thL.supM);thL.supM=null}thL.sup=null;banner('已回收友軍空投補給　耐久與彈藥補充');tone(520,780,.35,.06,'triangle')}
 if(safe()||P.pos.z<shoreL(L1.s*P.pos.x)+20)return;const fast=c3K<1?.8:1,spotted=foes.some(M=>M.alive&&M.grp&&M.grp.state=='fight');
 // 隨機事件計時
 if(thL.evs){thL.evT=(thL.evT||0)+.4;for(const ev of thL.evs)if(!ev.done&&thL.evT>=ev.t){ev.done=1;evTrigger(ev)}}
 // 三座砲兵陣地各自計算：至少還有一座活著就依序開砲（每座 3 門 15cm sFH 18）
 const activeArt=th.src.filter(S=>S.k.startsWith('arty')&&thL.st[S.k]>0);
 if(activeArt.length){const ob=obsSees();if(ob||repOK()){thL.artyT-=.4;if(thL.artyT<=0){
  const S=activeArt[(thL.mi=(thL.mi||0)+1)%activeArt.length],n=thL.st[S.k],o=uSrc(S),dist=Math.hypot(o.x-P.pos.x,o.z-P.pos.z);
  if(dist>=160){const fogP=thL.fogEnd?1.5:1;thL.artyT=(artyMode?rand(18,26):rand(26,34))*fast*(ob||artyMode==2?1:1.5);banner(S.n+'砲擊　還有 '+n+' 門重砲'+(ob?'（觀測所指揮）':'（小隊回報，散布大）'));const R1=(ob?6:15)*fogP,C0=ob||artyMode==2?P.pos.clone():REP.p.clone();
   for(let i=0;i<n;i++)setTimeout(()=>{if(!P.alive||mode!='field'||!thL)return;const a=rand(6.283),r=rand(R1*.3,R1),t=v(C0.x+Math.cos(a)*r,0,C0.z+Math.sin(a)*r);t.y=height(t.x,t.z);const dx=o.x-t.x,dz=o.z-t.z,L=Math.hypot(dx,dz)||1,f=v(t.x+dx/L*160,60,t.z+dz/L*160);launch(null,f,t,.85,{big:true,mark:t.clone(),sr:14.8,sd:98});label(t.clone().add(v(0,1,0)),'砲擊落點','r');SND.arty(t,.6)},i*900+rand(0,400))}}}}
 for(const S of th.src){const n=thL.st[S.k];if(!n||S.k!='air')continue;const o=uSrc(S),dist=Math.hypot(o.x-P.pos.x,o.z-P.pos.z);
  if(dist<220||foes.some(M=>M.alive&&M.grp&&M.grp.raid))continue;thL.airT-=.4;if(thL.airT>0)continue;thL.airT=rand(70,95)*fast;
  const dx=o.x-P.pos.x,dz=o.z-P.pos.z,L=Math.hypot(dx,dz)||1,sx=P.pos.x+dx/L*200,sz=P.pos.z+dz/L*200,g={n:'空襲機隊（'+S.n+'）',raid:1,r:[[sx,sz],[P.pos.x,P.pos.z]],t:n>=3?[18,15]:[18]};
  const gi='R'+(thL.rn++),GR=mkGroup(g,gi);GR.state='fight';GR.help=1;groups.push(GR);mpRaid(g,gi);banner(S.n+'起飛的空襲機隊來襲');tone(660,330,.6,.06,'square');retarget(true)}}
const KN=M=>{const ty=TY[M.grp.t[M.slot]]||[],kd=ty[2],sub=ty[3]&&ty[3].sub;return kd=='e'?EMP[ty[3].id].cat:kd=='m'?MOB[ty[3].id].cat:kd=='g'?'機槍碉堡':kd=='k'?'Pak 88':kd=='q'?'防空砲':kd=='a'?'榴彈砲':kd=='y'?(sub=='H'?'機庫':sub=='L'?'指揮所':'油庫'):kd=='j'?'雷達站':kd=='b'?'轟炸無人機':'zdn'.includes(kd)&&kd?'雜魚':kd=='v'?'攻擊直升機':kd=='c'?'指揮機':'裝甲'};
function regInfo(k){const c={};for(const M of foes){if(!M.alive||M.grp&&M.grp.raid)continue;if(regionOf(M.pos.x,M.pos.z)!=k)continue;const n=KN(M);c[n]=(c[n]||0)+1}return Object.entries(c).map(([n,x])=>n+' '+x).join('、')||'已肅清'}
let tacBg=null;
function tacImg(){const T=L1.TEX;if(tacBg&&tacBg.s==L1.s&&tacBg.T==T)return tacBg.c;const w=250,h=375,c=document.createElement('canvas');c.width=w;c.height=h;const x=c.getContext('2d'),im=x.createImageData(w,h);
 for(let j=0;j<h;j++)for(let i=0;i<w;i++){const X=L1.s*((i+.5)/w*1000-500),z=750-(j+.5)/h*1500,ti=Math.floor((X+500)/2),tj=Math.floor((z+750)/2),o=(tj*T.W+ti)*4,q=(j*w+i)*4;im.data[q]=T.a[o]*.8;im.data[q+1]=T.a[o+1]*.8;im.data[q+2]=T.a[o+2]*.8;im.data[q+3]=255}
 x.putImageData(im,0,0);tacBg={s:L1.s,T,c};return c}
function drawTacU(cv){if(cv.width!=640){cv.width=640;cv.height=420}const x=cv.getContext('2d'),NW=cv.width,NH=cv.height,th=TH[MAP.th];x.imageSmoothingEnabled=false;clampTac();
 // 背景底盤：深軍橄欖碳黑＋雙層黃銅細邊框
 x.fillStyle='#16140f';x.fillRect(0,0,NW,NH);
 x.strokeStyle='#6e6045';x.lineWidth=1.5;x.strokeRect(1.5,1.5,NW-3,NH-3);
 x.strokeStyle='#332d21';x.lineWidth=1;x.strokeRect(4.5,4.5,NW-9,NH-9);
 const M0=TAC_M0,Hh=TAC_HH,Wm=TAC_WM,m2=tacM2;
 // 地圖本體陰影底
 x.fillStyle='#0d0c09';x.fillRect(M0-2,M0-2,Wm+4,Hh+4);
 // 裁切地圖內部所有圖層（支援 1×～3.5× 縮放與拖曳）
 x.save();x.beginPath();x.rect(M0,M0,Wm,Hh);x.clip();
 const [bx0,by0]=m2(-500,750);
 x.drawImage(tacImg(),bx0,by0,Wm*tacZ,Hh*tacZ);
 // 細微暗角／復古戰術紙壓色
 const vg=x.createRadialGradient(M0+Wm*.5,M0+Hh*.5,Hh*.22,M0+Wm*.5,M0+Hh*.5,Hh*.72);
 vg.addColorStop(0,'rgba(24,20,12,0)');vg.addColorStop(1,'rgba(12,10,7,0.34)');
 x.fillStyle=vg;x.fillRect(M0,M0,Wm,Hh);
 // 動態座標格線
 x.strokeStyle='rgba(239,230,204,0.18)';x.lineWidth=1;
 for(let i=0;i<=10;i++){const [u]=m2(-500+i*100,0);if(u<M0||u>M0+Wm)continue;x.beginPath();x.moveTo(u,M0);x.lineTo(u,M0+Hh);x.stroke()}
 for(let j=0;j<=15;j++){const [,q]=m2(0,750-j*100);if(q<M0||q>M0+Hh)continue;x.beginPath();x.moveTo(M0,q);x.lineTo(M0+Wm,q);x.stroke()}
 // 戰區框線（目前所在區高亮）
 const RC={beach:'#d8c24a',boc:'#9fbf6a',val:'#7fb0c0',air:'#c8b8a0',core:'#e08a6a'};
 const cur=regionOf(P.pos.x,P.pos.z);
 for(const k in L1.REG){const[a,b,c,d]=L1.REG[k],xa=L1.s*a,xc=L1.s*c,[u0,q0]=m2(Math.min(xa,xc),d),[u1,q1]=m2(Math.max(xa,xc),b),act=cur==k;
  if(act){x.fillStyle=RC[k]+'14';x.fillRect(u0+1,q0+1,u1-u0-2,q1-q0-2)}
  x.strokeStyle=act?RC[k]:RC[k]+'b8';x.lineWidth=act?2.5:1.2;x.strokeRect(u0+1,q0+1,u1-u0-2,q1-q0-2)}
 x.lineWidth=1;
 // 防空火力圈、偵察報告、預覽航線與支援機
 supportOverlay(x,m2,[M0,M0,Wm,Hh]);
 // 核心設施徽章（紅橘方框＋內襯）
 for(const S of th.src){const n=uAlive(S);if(!n)continue;const o=uSrc(S),[u,q]=m2(o.x,o.z);
  x.fillStyle='rgba(255,107,74,0.22)';x.fillRect(u-7,q-7,14,14);
  x.strokeStyle='#ff6b4a';x.lineWidth=1.8;x.strokeRect(u-7,q-7,14,14)}
 x.lineWidth=1;
 // 一般敵軍紅點（防空砲已有準星圖示、任務目標另畫金菱形）
 for(const M of foes){if(!M.alive||(M.grp&&M.grp.raid))continue;
  const [u,q]=m2(M.pos.x,M.pos.z);
  if(opUnit(M)||M.goal){continue}
  if(aaProfile(M.eid,M.kind))continue;
  x.fillStyle='#ff5a44';x.fillRect(u-1.5,q-1.5,3,3)}
 // 任務目標：金色菱形＋深色外框＋亮核（最顯眼）
 for(const M of foes){if(!M.alive||(M.grp&&M.grp.raid))continue;if(!(opUnit(M)||M.goal))continue;
  const [u,q]=m2(M.pos.x,M.pos.z),r=tacZ>1.6?6.5:5.5;
  x.fillStyle='#f0c04c';x.strokeStyle='#16130f';x.lineWidth=1.4;
  x.beginPath();x.moveTo(u,q-r);x.lineTo(u+r,q);x.lineTo(u,q+r);x.lineTo(u-r,q);x.closePath();x.fill();x.stroke();
  x.fillStyle='#fff4c2';x.fillRect(u-1,q-1,2,2)}
 x.lineWidth=1;
 // 玩家座機指標
 {const[u,q]=m2(P.pos.x,P.pos.z);x.save();x.translate(u,q);x.rotate(P.yaw);x.fillStyle='#ffe169';x.strokeStyle='#16130f';x.lineWidth=1.3;x.beginPath();x.moveTo(0,-8.5);x.lineTo(5.5,6.5);x.lineTo(0,3.5);x.lineTo(-5.5,6.5);x.closePath();x.fill();x.stroke();x.restore()}
 // 放大倍率徽章（左下角）
 if(tacZ>1.02){x.fillStyle='rgba(22,20,15,0.78)';x.fillRect(M0+5,M0+Hh-20,44,15);x.strokeStyle='#8e7d5a';x.strokeRect(M0+5.5,M0+Hh-19.5,43,14);x.fillStyle='#f0dfba';x.font='11px Px,sans-serif';x.fillText(tacZ.toFixed(1)+'×',M0+11,M0+Hh-9)}
 x.restore();
 // 動態座標文字刻度（框外，不隨圖層裁切）
 x.font=`11px Px,sans-serif`;x.fillStyle='#a89b7e';
 for(let i=0;i<10;i++){const [u]=m2(-450+i*100,0);if(u<M0+4||u>M0+Wm-4)continue;const ch='ABCDEFGHJK'[i],cw=x.measureText(ch).width;x.fillText(ch,u-cw/2,M0-7)}
 for(let j=0;j<15;j++){const [,q]=m2(0,700-j*100);if(q<M0+6||q>M0+Hh-4)continue;const s=String(j+1),sw=x.measureText(s).width;x.fillText(s,M0-sw-5,q+4)}
 // 地圖外框與黃銅四角括號
 x.strokeStyle='#8e7d5a';x.lineWidth=1.2;x.strokeRect(M0-.5,M0-.5,Wm+1,Hh+1);
 x.strokeStyle='#d6be86';x.lineWidth=2;const bl=10;
 for(const[cx,cy,dx,dy]of[[M0,M0,1,1],[M0+Wm,M0,-1,1],[M0,M0+Hh,1,-1],[M0+Wm,M0+Hh,-1,-1]]){x.beginPath();x.moveTo(cx+dx*bl,cy);x.lineTo(cx,cy);x.lineTo(cx,cy+dy*bl);x.stroke()}
 x.lineWidth=1;
 // 羅盤方位標
 {const cx=M0+Wm-18,cy=M0+20,r=11;x.fillStyle='rgba(22,20,15,0.72)';x.beginPath();x.arc(cx,cy,r+3,0,6.283);x.fill();
  x.strokeStyle='#c9b27a';x.beginPath();x.arc(cx,cy,r,0,6.283);x.stroke();
  x.fillStyle='#f0c04c';x.beginPath();x.moveTo(cx,cy-r-2);x.lineTo(cx+3.5,cy+1);x.lineTo(cx,cy-1);x.lineTo(cx-3.5,cy+1);x.closePath();x.fill();
  x.fillStyle='#efe6cc';x.font='10px Px,sans-serif';x.fillText('北',cx-5,cy+r+12)}
 // 右側：軍用資訊面板
 const lx=M0+Wm+14,lw=NW-lx-10,ly=M0,lh=Hh;
 x.fillStyle='#1f1c15';x.fillRect(lx,ly,lw,lh);
 x.strokeStyle='#5a4f3a';x.lineWidth=1;x.strokeRect(lx+.5,ly+.5,lw-1,lh-1);
 x.fillStyle='#2a261c';x.fillRect(lx+1,ly+1,lw-2,24);
 x.font=`13px Px,sans-serif`;x.fillStyle='#e8d5a3';x.fillText('戰區情報與連動',lx+10,ly+17);
 x.fillStyle='#b5a684';x.font='11px Px,sans-serif';const aaN=foes.filter(m=>m.alive&&(m.kind==='e'?empArmed(m):m.parts.gun?.alive!==false)&&aaProfile(m.eid,m.kind)).length;
 const at='防空 '+aaN+' 門';x.fillText(at,lx+lw-x.measureText(at).width-10,ly+17);
 let y=ly+34;const px=lx+10,tw=lw-20;
 for(const k of['core','air','val','boc','beach']){const act=cur==k;
  if(act){x.fillStyle=RC[k]+'1a';x.fillRect(lx+4,y-4,lw-8,54);x.fillStyle=RC[k];x.fillRect(lx+4,y-4,3,54)}
  x.fillStyle=RC[k];x.fillRect(px,y,9,9);
  x.font=`14px Px,sans-serif`;x.fillStyle=act?'#f0c04c':'#efe6cc';x.fillText(L1.RN[k]+(act?' ◀':''),px+14,y+10);y+=15;
  const S=th.src.filter(S=>S.reg==k);x.font='12px Px,sans-serif';
  for(const s of S){const n=uAlive(s);x.fillStyle=n?'#ff8f75':'#7d7460';x.fillText(n?(s.k.startsWith('arty')?s.n+'砲擊':s.k=='air'?'出動空襲':'強化命中與支援')+'（剩 '+n+'）':s.n+'已摧毀',px+14,y+10);y+=14}
  x.fillStyle='#c4baa0';x.font='11px Px,sans-serif';
  for(const l of wrapT(x,regInfo(k),tw-14).slice(0,2)){x.fillText(l,px+14,y+9);y+=13}
  y+=8;
  if(k!='beach'){x.strokeStyle='rgba(201,178,122,0.16)';x.beginPath();x.moveTo(lx+10,y-4);x.lineTo(lx+lw-10,y-4);x.stroke()}}
 // 底部圖例與比例尺
 const by=NH-10;x.font='11px Px,sans-serif';x.fillStyle='#efe6cc';x.fillText(th.n+' 100m/格',M0,by);
 let gx=M0+136;
 // 金色菱形＝任務目標
 x.fillStyle='#f0c04c';x.beginPath();x.moveTo(gx+5,by-9);x.lineTo(gx+10,by-4);x.lineTo(gx+5,by+1);x.lineTo(gx,by-4);x.closePath();x.fill();x.fillStyle='#cfc4aa';x.fillText('目標',gx+13,by);gx+=52;
 // 紅圈＝防空射程
 x.fillStyle='rgba(224,52,38,0.45)';x.beginPath();x.arc(gx+5,by-4,5,0,6.283);x.fill();x.strokeStyle='#ff7b66';x.stroke();x.fillStyle='#cfc4aa';x.fillText('防空',gx+13,by);gx+=52;
 // 橘框＝核心設施
 x.strokeStyle='#ff6b4a';x.strokeRect(gx,by-8,8,8);x.fillStyle='#cfc4aa';x.fillText('設施',gx+12,by);gx+=50;
 // 淡藍＝友軍機
 x.fillStyle='#b5e1ef';x.fillRect(gx,by-6,8,4);x.fillStyle='#cfc4aa';x.fillText('友機',gx+12,by);
 x.fillStyle='#a89b7e';const nt='滾輪／雙指縮放，放大後拖曳移動';x.fillText(nt,NW-12-x.measureText(nt).width,by)}

// 這次出擊的隨機結果（配置、可選小隊有沒有出現），同一次出擊內固定
function thPick(k,n,gen){if(!thL)return gen();const key=k+'|'+n;if(!(key in thL.pick))thL.pick[key]=gen();return thL.pick[key]}
const grpIn=k=>g=>grpOn(g)&&(!g.opt||thPick(k,g.n+'?',()=>Math.random()<g.opt));
// 戰區配置：灘頭在最南（第 2 列，橫跨兩欄）；前排（第 1 列）是樹籬區與河谷，後排（第 0 列）是機場與指揮中樞，左右每次隨機
function thNew(){const sh=a=>Math.random()<.5?a:[a[1],a[0]],F=sh(['b1','l1c']),K=sh(['l1d','l1e']),pos={l1a:[.5,2]};F.forEach((k,i)=>pos[k]=[i,1]);K.forEach((k,i)=>pos[k]=[i,0]);
 const mid=Math.random()<.5?0:1,L=[];const link=(a,sa,b,sb,na,nb)=>L.push({a,sa,b,sb,na,nb});
 link('l1a','D0',F[0],'S','西谷口','南口（通灘頭西谷口）');link('l1a','D1',F[mid],'S','中谷口','南口（通灘頭中谷口）');link('l1a','D2',F[1],'S','東谷口','南口（通灘頭東谷口）');
 link(F[0],'E',F[1],'W','東口','西口');link(F[0],'N',K[0],'S','北口','南口');link(F[1],'N',K[1],'S','北口','南口');link(K[0],'E',K[1],'W','東口','西口');
 thL={pos,F,K,L,pick:{},st:{},artyT:14,airT:50,rn:0}}
// 一區的入口清單（本地座標）：{n 名稱, x, z, to 目的區, ax/az/ay 抵達點與朝向}
const DRAW=i=>[BCH.draws[i],70];
function sidePt(k,sd,i){if(sd[0]=='D')return DRAW(+sd[1]);const a=MAPS[k].sides[sd];return a[Math.min(i,a.length-1)]}
function gatesOf(k){if(!thL||thL.uni)return[];const out=[],used={};const pt=(kk,sd)=>{if(sd[0]=='D')return sidePt(kk,sd,0);const u=(used[kk+sd]=(used[kk+sd]||0)+1)-1;return sidePt(kk,sd,u)};
 const pts=thL.L.map(l=>({l,pa:pt(l.a,l.sa),pb:pt(l.b,l.sb)}));
 for(const{l,pa,pb}of pts){for(const[me,sm,pm,ot,so,po,nm]of[[l.a,l.sa,pa,l.b,l.sb,pb,l.na],[l.b,l.sb,pb,l.a,l.sa,pa,l.nb]]){if(me!=k)continue;
  const H=MAPS[ot].half||180,inw=so[0]=='D'?[0,-1]:so=='S'?[0,1]:so=='N'?[0,-1]:so=='E'?[-1,0]:[1,0],ax=po[0]+inw[0]*16,az=po[1]+inw[1]*16;
  out.push({n:nm,x:pm[0],z:pm[1],to:ot,ax:clamp(ax,-H+6,H-6),az:clamp(az,-H+6,H-6),ay:so[0]=='D'?PI:Math.atan2(inw[0],inw[1])})}}return out}
function placeGates(){for(const p of gateP){scene.remove(p.mesh);const i=props.indexOf(p);if(i>=0)props.splice(i,1)}gateP=[];gates=MAP.th&&mode=='field'?gatesOf(mapK):[];for(const q of gates)gateP.push(gateMark(scene,props,q.x,q.z))}
// 來源區的目標還剩幾個（依這次出擊的擊毀紀錄）
function thAlive(S){const src=MAPS[S.sec],dead=SEC[S.sec]||new Set();if(!thL)return 0;const gs=src.patrols.filter(grpIn(S.sec)),gi=gs.findIndex(g=>g.n==S.grp);return gi<0?0:gs[gi].t.filter((_,j)=>!dead.has(gi+':'+j)).length}
function thDir(fromK){const a=thL.pos[mapK],b=thL.pos[fromK],dx=b[0]-a[0],dz=a[1]-b[1],L=Math.hypot(dx,dz)||1;return[dx/L,dz/L]}
function thStep(){if(MP.client&&MP.field)return;const th=MAP.th&&TH[MAP.th];c3K=1;if(!th||!thL||!P.alive||over||mode!='field')return;if(th.uni){thStepU(th);return}const now=G.uTime.value;
 for(const S of th.src){const n=thAlive(S),was=thL.st[S.k];thL.st[S.k]=n;if(was>0&&n==0)banner(S.n+'已經摧毀　'+(S.k=='arty'?'戰區不再挨砲擊':S.k=='air'?'戰區不再有空襲':'敵人失去指揮與雷達'));if(n&&S.k=='c3')c3K=.8}
 if(safe())return;const fast=c3K<1?.8:1;
 for(const S of th.src){const n=thL.st[S.k];if(!n||S.sec==mapK)continue;const[dx,dz]=thDir(S.sec);
  if(S.k=='arty'){thL.artyT-=.4;if(thL.artyT>0)continue;thL.artyT=rand(20,28)*fast;banner(S.n+'砲擊　還有 '+n+' 門砲');
   for(let i=0;i<n;i++)setTimeout(()=>{if(!P||mode!='field'||MAP.k!=mapK||!thL)return;const Q=rndPl(P);if(!Q.alive)return;const a=rand(6.283),r=rand(5,16),t=v(Q.pos.x+Math.cos(a)*r,0,Q.pos.z+Math.sin(a)*r);t.y=height(t.x,t.z);const f=v(t.x+dx*(HALF+80),40,t.z+dz*(HALF+80));launch(null,f,t,.85,{big:true,mark:t.clone()});label(t.clone().add(v(0,1,0)),'砲擊落點','r');SND.arty(t,.6)},i*900+rand(0,400))}
  if(S.k=='air'){if(foes.some(M=>M.alive&&M.grp&&M.grp.raid))continue;thL.airT-=.4;if(thL.airT>0)continue;thL.airT=rand(70,95)*fast;
   const sx=clamp(P.pos.x+dx*HALF*.9,-HALF+5,HALF-5),sz=clamp(P.pos.z+dz*HALF*.9,-HALF+5,HALF-5),g={n:'空襲機隊（'+S.n+'）',raid:1,r:[[sx,sz],[P.pos.x,P.pos.z]],t:n>=3?[18,15]:[18]};
   const gi='R'+(thL.rn++),GR=mkGroup(g,gi);GR.state='fight';GR.help=1;groups.push(GR);mpRaid(g,gi);banner(S.n+'起飛的空襲機隊來襲');tone(660,330,.6,.06,'square');retarget(true)}}}
function thInfo(k){const src=MAPS[k],dead=SEC[k]||new Set(),c={};src.patrols.filter(grpIn(k)).forEach((g0,gi)=>{const g=g0.var?{...g0,...g0.var[thPick(k,g0.n,()=>Math.random()*g0.var.length|0)]}:g0;g.t.forEach((ti,j)=>{if(dead.has(gi+':'+j))return;const ty=TY[ti],kd=ty[2],n=kd=='e'?EMP[ty[3].id].cat:kd=='m'?MOB[ty[3].id].cat:kd=='g'?'機槍碉堡':kd=='k'?'Pak 88':kd=='q'?'防空砲':kd=='a'?'榴彈砲':kd=='y'?(ty[3]&&ty[3].sub=='H'?'機庫':ty[3]&&ty[3].sub=='L'?'指揮所':'油庫'):kd=='j'?'雷達站':'zndb'.includes(kd)&&kd?(kd=='b'?'轟炸無人機':'雜魚'):kd=='v'?'攻擊直升機':kd=='c'?'指揮機':'裝甲';c[n]=(c[n]||0)+1})});return Object.entries(c).map(([n,x])=>n+' '+x).join('、')||'已肅清'}
function thLine(){const th=MAP.th&&TH[MAP.th];if(!th||!thL)return'';return th.src.map(S=>{const n=thAlive(S);return S.n+(n?'：運作中（'+n+'）':'：已摧毀')}).join('　')}
// 換區過場：畫面轉黑、顯示目的區與戰區狀態，換好場景再淡入
function gateGo(q){inp.x=inp.y=0;P.vel.set(0,0,0);gateS={t:0,q,done:false};const d=MAPS[q.to];$('#xst').textContent='進入　'+d.n;$('#xss').textContent='穿越'+q.n;$('#xsl').textContent=thLine();$('#xs').hidden=false;$('#xs').style.opacity=0;app.classList.add('cine');sp=null;noise(1200,.9,.05,'lowpass',300)}
function gateStep(dt){const S=gateS;S.t+=dt;const o=S.t<.5?S.t/.5:S.t<2.8?1:Math.max(0,1-(S.t-2.8)/.5);$('#xs').style.opacity=o;if(!S.done&&S.t>=.5){S.done=true;secGo(S.q);$('#xsl').textContent=thLine()}if(S.t>=3.3)gateEnd()}
function gateEnd(){if(!gateS)return;if(!gateS.done)secGo(gateS.q);gateS=null;$('#xs').hidden=true;app.classList.remove('cine');if(mode=='field'){banner('進入　'+MAP.n);objHUD()}}
function secGo(q){for(const o of cineO.splice(0))scene.remove(o.m);fx.l.length=0;G.uFlash.value.set(0,0,0,0);for(const M of foes)drop(M);foes=[];wrecks.forEach(drop);wrecks=[];debris.splice(0).forEach(d=>scene.remove(d.g));shots.length=0;rockets.length=0;if(msn.esc&&!msn.done)msnFail('離開了護送區域');
 loadMap(q.to);placeGates();P.pos.set(q.ax,0,q.az);P.pos.y=height(q.ax,q.az);P.vel.set(0,0,0);P.yaw=P.ty=q.ay;for(const L of P.legs)home(P,L,L.foot);pose(P,0);spawnAll();foe=null;cyaw=q.ay;orb=0;camT.copy(P.pos);props.grass(P.pos.x,P.pos.z);gx=P.pos.x;gz=P.pos.z;
 for(const p of props)p.mesh.visible=Math.hypot(p.x-P.pos.x,p.z-P.pos.z)<100;P.grace=G.uTime.value+4;P.gateT=G.uTime.value+4;objHUD();dia()}
function gateStepF(){if(!gates.length||!P.alive||gateS||over)return;const now=G.uTime.value;for(const q of gates){const d=Math.hypot(P.pos.x-q.x,P.pos.z-q.z);
 if(d<8&&now>(P.gateT||0)){gateGo(q);return}if(d<45&&!(q.lt>now)){q.lt=now+7;label(v(q.x,height(q.x,q.z)+5,q.z),q.n+'　往'+MAPS[q.to].n,'y')}}}

const MAPO=['l1n','lv2','lv3'];
// 軍階（主人 2026-12-17）：擊毀與完成任務取得功勳，升軍階解鎖更高等級的作戰地圖；之後的友軍戰術指令也用軍階解鎖
function xpAdd(n){if(!n)return;const r0=rankI(xp);xp+=n;try{localStorage.setItem('abendrot-xp',xp)}catch(e){}const r=rankI(xp);if(r>r0){setTimeout(()=>banner('晉升　'+RANKS[r][0]),1200);for(const k of MAPO){const m=MAPS[k];if(!m.soon&&m.rank==r)setTimeout(()=>banner('解鎖作戰地圖　'+m.lv+' '+m.n),3600)}}}
const mapOpen=m=>!m.soon&&rankI(xp)>=m.rank,msOpen=m=>!m.req||clear.has(m.req);
let MAP=null,mapK=null,SEC={},artyT=20,artyN=-1;
const secDead=M=>{if(SEC[mapK]&&M.sid)SEC[mapK].add(M.sid)};
// 分區移動：走到有連接的邊界就換區（保留座機狀態，敵人依這次出擊的擊毀紀錄重新部署）
function secMove(dir){const to=MAP.link[dir],z=P.pos.z;for(const M of foes)drop(M);foes=[];wrecks.forEach(drop);wrecks=[];debris.splice(0).forEach(d=>scene.remove(d.g));shots.length=0;rockets.length=0;
 loadMap(to);P.pos.set(dir=='E'?-HALF+10:HALF-10,0,clamp(z,-HALF+10,HALF-10));P.pos.y=height(P.pos.x,P.pos.z);P.vel.set(0,0,0);spawnAll();foe=null;camT.copy(P.pos);props.grass(P.pos.x,P.pos.z);gx=P.pos.x;gz=P.pos.z;
 for(const p of props)p.mesh.visible=Math.hypot(p.x-P.pos.x,p.z-P.pos.z)<100;P.grace=G.uTime.value+4;banner('進入　'+MAP.n);objHUD()}
// 每 0.4 秒：邊界提示與換區、隔區砲擊（來源區的砲兵小隊還有幾門砲就打幾發）
function secStep(){gateStepF();thStep();const L=MAP.link;if(L&&P.alive){const e=L.E&&P.pos.x>HALF-3,w=L.W&&P.pos.x<-HALF+3;if(e||w){secMove(e?'E':'W');return}const n=L.E&&P.pos.x>HALF-25?'東':L.W&&P.pos.x<-HALF+25?'西':'';if(n&&G.uTime.value>(P.grace||0)&&!(secStep.t>G.uTime.value)){secStep.t=G.uTime.value+8;label(P.pos.clone().add(v(0,4,0)),'繼續往'+n+'走就進入'+n+'區','y')}}
 const A=MAP.arty;if(!A||!P.alive||over)return;const src=MAPS[A.from],gs=src.patrols.filter(grpOn),gi=gs.findIndex(g=>g.n==A.grp),dead=SEC[A.from]||new Set(),alive=gi<0?0:gs[gi].t.filter((_,j)=>!dead.has(gi+':'+j)).length;
 if(artyN>0&&alive==0)banner(src.n.replace('分區測試 ','')+'的砲兵陣地已經拆光　這一區不再挨砲');artyN=alive;if(!alive||safe())return;artyT-=.4;if(artyT>0)return;artyT=rand(20,28);
 banner(src.n.replace('分區測試 ','')+'砲兵陣地砲擊　還有 '+alive+' 門砲');for(let i=0;i<alive;i++)setTimeout(()=>{if(!P.alive||mode!='field'||MAP.arty!==A)return;const a=rand(6.283),r=rand(5,16),t=v(P.pos.x+Math.cos(a)*r,0,P.pos.z+Math.sin(a)*r);t.y=height(t.x,t.z);const f=v(HALF+80,40,t.z+rand(-30,30));launch(null,f,t,.85,{big:true,mark:t.clone()});label(t.clone().add(v(0,1,0)),'砲擊落點','r');SND.arty(t,.6)},i*900+rand(0,400))}
const disp=o=>o.traverse(c=>{if(c.isMesh){c.geometry&&c.geometry.dispose();c.material&&c.material.dispose&&c.material.dispose()}});
function loadMap(k){if(mapK==k)return;if(MAP)save();for(const p of props){scene.remove(p.mesh);disp(p.mesh)}if(props.grassMesh){scene.remove(props.grassMesh);disp(props.grassMesh)}G.uFlash.value.set(0,0,0,0);
 const m=MAPS[k];MAP=m;mapK=k;HALF=m.half||180;MW=2*HALF+10;groundSize(2*(m.hx||HALF)+40,m.grid||1.82,2*HALF+40);setTerrain(m.ter,0,0);seed=m.seed;props=m.build(scene,rnd,{ox:m.ox||0,oz:m.oz||0,half:HALF,pits:m.pits,clear:m.sides?gClear(m):[]});setTerrain(m.ter,m.ox||0,m.oz||0);groundH();PATROLS=m.patrols;MS=m.ms;DZ=m.dz;
 seen.fill(0);try{const f=localStorage.getItem(m.fog);if(f)seen.set(Uint8Array.from(atob(f),c=>c.charCodeAt(0)))}catch(e){}if(m.intel)seen.fill(1);buildMbg();if(esc){esc=null}}
let esc=null;
{let k='l1n';try{k=localStorage.getItem('abendrot-mapsel')||'l1n'}catch(e){}if(!MAPS[k]||!mapOpen(MAPS[k]))k='l1n';loadMap(k)}
let msI=0,dzI=0,msn={...MS.find(m=>m.id=='free'),c:0,got:new Set(),done:false,tp0:tpEarn};
const OBJ={rec:'觀測點',swp:'擊毀機動敵人',fort:'摧毀榴彈砲',train:'摧毀列車與燃料庫',msl:'摧毀導彈井與雷達',boss:'擊毀終焉兵器'};
const mmss=t=>{t=Math.max(0,Math.ceil(t));return Math.floor(t/60)+':'+String(t%60).padStart(2,'0')};
function objHUD(){const o=$('#obj');if(mode!='field'){o.hidden=true;return}o.hidden=false;const m=msn;if(m.done||m.fail)brief.setAttribute('aria-expanded','true');
 const lim=m.lim&&!m.done&&!m.fail?'　剩餘 '+mmss(m.lim-(G.uTime.value-m.t0)):'',ex=m.esc&&esc?(esc.phase=='work'?'　拆除炸藥 '+Math.floor(esc.work/45*100)+'%':esc.halt?'　卡車停車：'+esc.halt:'　卡車前進中')+'　卡車 '+Math.max(0,Math.ceil(esc.p.hp/esc.max*100))+'%':'';
 if(m.op){const L=opLeft();o.textContent=m.done?m.n+'　作戰勝利，按「撤離」返回基地':m.fail?m.n+'　'+m.fail:m.n+'　作戰目標 '+L.filter(x=>!x.n).length+'/'+L.length+'　'+L.filter(x=>x.n).map(x=>x.o.n+' 剩 '+x.n).join('、');return}
 o.textContent=m.id=='free'?'自由作戰　隨時可以撤離':m.fail?m.n+'　'+m.fail+'　撤離後可以重新出擊':m.done?m.n+'　目標達成，按「撤離」返回基地':m.n+'　'+(m.obj||OBJ[m.id])+(m.esc?'':' '+m.c+'/'+m.need)+lim+ex+(m.id=='l1all'&&thL?'　（'+TH.L1.src.map(S=>S.s+' 剩 '+thAlive(S)).join('、')+'）':'')}
// 作戰目標：每一項是一個小隊（可再限定單位種類），裡面的目標單位全滅就完成
const opUnit=M=>!!msn.op&&!!M.grp&&msn.op.some(o=>M.grp.n==o.g&&(!o.e||M.eid==o.e));
function opLeft(){return msn.op.map(o=>({o,n:foes.filter(M=>M.alive&&M.grp&&M.grp.n==o.g&&(!o.e||M.eid==o.e)&&!(M.grp.raid)).length}))}
function awardKillVouchers(points){
 const award=msn.op?Math.min(points,Math.max(0,8-(msn.killVouchers||0))):points
 msn.killVouchers=(msn.killVouchers||0)+award
 tpEarn+=award;skSave()
}
function opCheck(){if(!msn.op||msn.done||msn.fail||mode!='field')return;const L=opLeft();msn.opd=msn.opd||new Set();for(const x of L)if(!x.n&&!msn.opd.has(x.o.n)){msn.opd.add(x.o.n);tpEarn+=10;skSave();xpAdd(40);banner('作戰目標完成：'+x.o.n+'　（'+msn.opd.size+'/'+L.length+'）');tone(523,784,.25,.07,'square')}
 objHUD();if(L.every(x=>!x.n)){msn.done=true;banner('作戰勝利　五項作戰目標全部完成　可以撤離');setTimeout(()=>tone(784,1046,.3,.07,'square'),220);objHUD()}}
function msnDone(){if(msn.done||msn.fail||msn.c<msn.need)return;msn.done=true;banner('任務目標達成　可以撤離');tone(523,784,.25,.07,'square');setTimeout(()=>tone(784,1046,.3,.07,'square'),220)}
function msnFail(why){if(msn.done||msn.fail)return;msn.fail=why;banner('任務失敗　'+why);tone(392,196,.5,.08,'square');objHUD()}
const goalMs=()=>msn.kg||msn.id=='train'||msn.id=='msl'||msn.id=='boss';
const gkOk=M=>!msn.gk||!!M.grp&&msn.gk.includes(M.grp.n);
function msnKill(M){if(msn.done||msn.fail)return;if(msn.op){setTimeout(opCheck,0);return}if(msn.id=='swp'&&M.mobile||msn.id=='fort'&&M.kind=='a'||goalMs()&&M.goal&&gkOk(M)){msn.c++;objHUD();msnDone()}}
// 每 0.4 秒：觀測點（hold＝要停留幾秒，附近 30 公尺有交戰中的敵人就中斷）、時限
function msnStep(){if(msn.done||msn.fail||!P.alive)return;if(msn.op)opCheck();
 if(msn.lim){if(G.uTime.value-msn.t0>msn.lim)msnFail('時限已過');objHUD()}
 if(!msn.pts||msn.sec&&msn.sec!=mapK)return;for(const[x,z,n]of msn.pts){if(msn.got.has(n))continue;if(Math.hypot(P.pos.x-x,P.pos.z-z)<12){
  if(msn.hold){const busy=foes.some(M=>M.alive&&M.grp.state=='fight'&&M.pos.distanceTo(P.pos)<30);msn.ht??={};if(busy){if(msn.ht[n]>0)label(P.pos.clone().add(v(0,4,0)),'觀測點'+n+'　附近有敵人，觀測中斷','r');msn.ht[n]=0;continue}
   msn.ht[n]=(msn.ht[n]||0)+.4;if(msn.ht[n]<msn.hold){if(Math.abs(msn.ht[n]%1.2)<.41)label(P.pos.clone().add(v(0,4,0)),'觀測點'+n+'　觀測中 '+Math.min(99,Math.floor(msn.ht[n]/msn.hold*100))+'%','y');continue}}
  msn.got.add(n);msn.c=msn.got.size;label(P.pos.clone().add(v(0,4,0)),'觀測點'+n+'　回報完成','y');objHUD();msnDone()}else if(msn.ht&&msn.ht[n])msn.ht[n]=0}}
function msnMap(x,N){const dia_=(X,Z,c)=>{const[u,q]=m2c(X,Z,N),r=Math.max(3,N/40);x.fillStyle=c;x.beginPath();x.moveTo(u,q-r);x.lineTo(u+r,q);x.lineTo(u,q+r);x.lineTo(u-r,q);x.fill();x.strokeStyle='#16130f';x.stroke()};
 if(mode!='field')return;if(msn.op){for(const M of foes)if(M.alive&&opUnit(M))dia_(M.pos.x,M.pos.z,'#f0c04c')}else if(goalMs())for(const M of foes)if(M.goal&&M.alive&&gkOk(M))dia_(M.pos.x,M.pos.z,'#f0c04c');
 if(msn.pts&&!(msn.sec&&msn.sec!=mapK))for(const[X,Z,n]of msn.pts)dia_(X,Z,msn.got.has(n)?'#8a8069':'#f0c04c');
 if(esc&&esc.p.hp>0){const[u,q]=m2c(esc.p.x,esc.p.z,N);x.fillStyle='#7fd0ff';x.fillRect(u-3,q-3,6,6);x.strokeStyle='#16130f';x.strokeRect(u-3,q-3,6,6);const[bx,bz]=B1.bridge;dia_(bx,bz,'#f0c04c')}}
/* ---- 護送工兵：卡車是會移動的場景物件（可以被打），沿低窪小路開到石橋南端，再拆 45 秒炸藥；拆的時候北岸反擊部隊出動 ---- */
function escStart(){const mk=truck(scene),wp=[];for(let z=-150;z<B1.bridge[1]-12;z+=8)wp.push(LN(z));wp.push([B1.bridge[0],B1.bridge[1]-13]);
 const p={mesh:mk,m:mk.material,r:2.3,hp:900,kind:'truck',col:0x5f6646,x:wp[0][0],z:wp[0][1]};mk.userData.prop=p;props.push(p);
 esc={p,max:900,wp,i:1,phase:'drive',work:0,halt:'',yaw:0,spd:0};escPlace(0)}
function escPlace(){const p=esc.p,k=p.mesh;k.position.set(p.x,height(p.x,p.z),p.z);k.rotation.y=esc.yaw;k.updateMatrixWorld()}
function escClear(){if(!esc)return;scene.remove(esc.p.mesh);const i=props.indexOf(esc.p);if(i>=0)props.splice(i,1);esc=null}
function truckHit(p,at,dmg,big,by){if(!esc||p.hp<=0)return;if(by===P)dmg*=.35;p.hp-=dmg;dust(at,big?5:1,big?.8:.3,[.4,.42,.3]);if(big)sparks(at,6,v(0,1,0));objHUD();
 if(p.hp<=0){const o=v(p.x,height(p.x,p.z)+1.5,p.z);boom(o,1.8);fire(o,3);SND.boom(1.2);detach(p.mesh,v(rand(-1,1),3,rand(-1,1)),'x');const i=props.indexOf(p);if(i>=0)props.splice(i,1);msnFail('工兵卡車被擊毀')}
 else if(!(truckHit.t>G.uTime.value)){truckHit.t=G.uTime.value+4;label(o2(p),'工兵卡車中彈 '+Math.ceil(p.hp/esc.max*100)+'%','r')}}
const o2=p=>v(p.x,height(p.x,p.z)+4,p.z);
function escStep(dt){if(!esc||esc.p.hp<=0||msn.done||msn.fail)return;const p=esc.p,tp=v(p.x,height(p.x,p.z)+1.6,p.z);
 // 敵人：比你更靠近卡車、卡車在射程內又看得到，就改打卡車；Igel 會直接衝卡車（swarmAI）
 for(const M of foes){if(!M.alive||!M.near||!M.muz||'zndbvarjoyq'.includes(M.kind||'-')&&M.kind||M.grp.state!='fight')continue;const dT=Math.hypot(M.pos.x-p.x,M.pos.z-p.z),dP=M.pos.distanceTo(P.pos);if(dT>Math.min(M.rng||55,70)||dT>dP*.85)continue;
  M.tcd=(M.tcd??rand(2,4))-dt;if(M.tcd>0)continue;M.tcd=rand(5,8);const m=M.muz.getWorldPosition(v());if(!los(m,tp))continue;shoot(M,m,tp,.02,75,{pen:90,dmg:M.kind=='g'?14:55,big:M.kind!='g'});if(M.kind!='g'){flash(m,3,6);SND.can(1)}else SND.gat()}
 if(esc.phase=='drive'){const thr=foes.find(M=>M.alive&&!'aq'.includes(M.kind||'-')&&Math.hypot(M.pos.x-p.x,M.pos.z-p.z)<45),far=P.pos.distanceTo(tp)>60;const h=thr?'前方有敵人':far?'等待護衛跟上':'';
  if(h!=esc.halt){esc.halt=h;if(h)label(o2(p),'工兵卡車：'+h+'，停車','y');objHUD()}
  const[wx,wz]=esc.wp[esc.i],dx=wx-p.x,dz=wz-p.z,d=Math.hypot(dx,dz);esc.spd+=((h?0:3.2)-esc.spd)*Math.min(1,dt*1.5);if(esc.spd>.05){esc.yaw=turn(esc.yaw,Math.atan2(dx,dz),.9*dt);const st=Math.min(d,esc.spd*dt);p.x+=Math.sin(esc.yaw)*st;p.z+=Math.cos(esc.yaw)*st;if(Math.random()<dt*3)smoke(p.mesh.localToWorld(v(1.18,3.7,1.45)),1,.35,{life:1.2,a:.5,c:[.3,.29,.27]});if(Math.random()<dt*4)dust(v(p.x,height(p.x,p.z)+.1,p.z),1,.6)}
  if(d<2.5){esc.i++;if(esc.i>=esc.wp.length){esc.phase='work';esc.spd=0;banner('卡車抵達石橋　工兵開始拆除炸藥，守住 45 秒');for(const GR of groups)if(GR.wave){GR.state='fight';GR.help=1;GR.calm=0}setTimeout(()=>banner('北岸出現 AI 反擊部隊'),2600);objHUD()}}escPlace();return}
 if(esc.phase=='work'){const busy=foes.some(M=>M.alive&&!'aq'.includes(M.kind||'-')&&Math.hypot(M.pos.x-p.x,M.pos.z-p.z)<22);if(busy!=!!esc.sup){esc.sup=busy;label(o2(p),busy?'工兵被壓制　暫停作業':'工兵恢復作業',busy?'r':'y')}
  if(!busy)esc.work+=dt;if(Math.floor(esc.work)!=Math.floor(esc.work-dt)&&Math.floor(esc.work)%5==0)objHUD();if(esc.work>=45){msn.c=1;banner('炸藥拆除完成　石橋保住了');msnDone();objHUD()}}}
// 主頁面
function hqLay(){if(!$('#hqr').hidden)return {x:-VW()*.008,y:0};if(!$('#mp').hidden&&VW()>VH())return {x:VW()*.018,y:VH()*.035};const W=VW(),H=VH(),port=W<H,m=$('#hqm'),n=$('#hqn');return port?{x:0,y:m.hidden?0:m.offsetHeight/2}:{x:-((n.offsetWidth+8)-(m.hidden?0:m.offsetWidth+8))/2,y:0}}
function hangarUnit(mod,x=0,yaw=0){
 const hqM=player(hqS,PAL.blk,{R:mod.armR,L:mod.armL},mod.back,mod.eng);useBlender(hqM,look.bl);setup(hqM,x,0,yaw);hqM.pos.y=0;for(const L of hqM.legs)L.foot.y=0;
  const k=mod.arm=='add'?1.6:1;for(const a of['plL','plR'])if(hqM.parts[a])hqM.parts[a].mesh.scale.x=k;if(hqM.parts.plF)hqM.parts.plF.mesh.scale.z=k
 return hqM
}
const bays=[]
function hqStep(dt){G.uTime.value+=dt;hqA+=dt;
 if(hqSync){hqSync=false;if(hqM)hqS.remove(hqM.root,hqM.legsG);hqM=hangarUnit(mod)}
 const room=MP.on&&!$('#hqr').hidden&&$('#mp').hidden
 hqM.root.visible=hqM.legsG.visible=!room
 const ratio=VW()/VH(),distance=Math.max(20.5,34/ratio)
 for(let i=0;i<4;i++){
  const m=room&&MP.roster[i]?.mod,old=bays[i]
  if(!m){if(old)old.unit.root.visible=old.unit.legsG.visible=false;continue}
  const gap=.23*ratio*distance*.688,key=[gap,m.armR,m.armL,m.back,m.eng,m.arm,look.bl].join('|')
  if(old?.key!==key){
   if(old)hqS.remove(old.unit.root,old.unit.legsG)
   bays[i]={key,unit:hangarUnit(m,(i-1.5)*gap,(1.5-i)*.34-.25)}
  }
  const u=bays[i].unit
  u.root.visible=u.legsG.visible=true
  pose(u,0);u.tur.rotation.y=.12*Math.sin(hqA*.28+i);u.root.updateMatrixWorld(true)
 }
 if(room){
  const w=VW(),h=VH()
  hqCam.aspect=ratio;hqCam.position.set(0,4.4,distance);hqCam.lookAt(hqT)
  hqCam.setViewOffset(w,h,0,h*.08,w,h);hqCam.updateProjectionMatrix();hqCam.updateMatrixWorld();return
 }
 pose(hqM,0);hqM.tur.rotation.y=Math.sin(hqA*.23)*.25;hqM.arm.rotation.x=-.05-Math.sin(hqA*.31)*.06;hqM.root.updateMatrixWorld(true);
 const W=VW(),H=VH(),a=.62+Math.sin(hqA*.06)*.32,D=W<H?19:!$('#mp').hidden?14.6:13.6;hqCam.aspect=W/H;hqCam.position.set(Math.sin(a)*D,4.4,Math.cos(a)*D);hqCam.lookAt(hqT);
 if(!(hqA%.5<dt))hqStep.l=hqStep.l||hqLay();else hqStep.l=hqLay();const l=hqStep.l;hqCam.setViewOffset(W,H,l.x,l.y,W,H);hqCam.updateProjectionMatrix();hqCam.updateMatrixWorld()}
function hqUI(){if(mode!='hq')return;const ri=rankI(xp),nx=RANKS[ri+1];$('#hqs').innerHTML=`軍階 <b>${RANKS[ri][0]}</b><br>功勳 ${xp}${nx?'／'+nx[1]:''}<i>補給券 <b>${tpAvail()}</b></i>`;if(dzI>=DZ.length)dzI=0;{const zs=DZ[dzI].sec;if(zs&&zs!=mapK&&MAPS[zs])loadMap(zs)}
 $('#hqm .c2 h2').textContent=DZ[0].land?'登陸地點':'空降地點';const MP=$('#hqmp');MP.replaceChildren();for(const k of MAPO){const m=MAPS[k],b=document.createElement('button'),op=mapOpen(m);b.setAttribute('aria-pressed',k==mapK||MAP.tab==k);b.disabled=!op;b.innerHTML=`<span>${m.lv}</span><i>${m.soon?'施工中':op?m.thn||m.n:'需要 '+RANKS[m.rank][0]}</i>`;b.onclick=()=>{if(k==mapK||MAP.tab==k)return;loadMap(k);try{localStorage.setItem('abendrot-mapsel',k)}catch(e){}msI=Math.max(0,MS.findIndex(msOpen));dzI=MS[msI].dz||0;hqUI()};MP.append(b)}
 $('#hqmt').textContent=`作戰地圖　${MAP.th?MAPS[MAP.tab||mapK].thn+'・'+MAP.n:MAP.n}`;if(!msOpen(MS[msI]))msI=Math.max(0,MS.findIndex(msOpen));
 const L=$('#hql');L.replaceChildren();MS.forEach((m,i)=>{const b=document.createElement('button'),op=msOpen(m);b.className='msb';b.setAttribute('aria-pressed',i==msI);b.disabled=!op;const rq=!op&&MS.find(x=>x.id==m.req);b.innerHTML=`<span>${m.n}${clear.has(m.id)?'（已完成）':''}</span><i>${op?`威脅 ${m.th}　獎勵 ${m.tp?m.tp+' 點':'無'}${m.lim?'　限時 '+m.lim/60+' 分':''}`:'完成「'+rq.n+'」後開放'}</i>`;b.onclick=()=>{msI=i;if(m.dz!=null)dzI=m.dz;hqUI()};L.append(b)});
 $('#hqd').textContent=MS[msI].d;{const W=wt(),g=$('#go');g.disabled=W.over;g.textContent=W.noArm?`${W.A.R.no?'右':'左'}臂扛不動 ${(W.A.R.no?W.A.R:W.A.L).w} 噸的武器，先到整備換重型臂`:W.ow?`超重 ${W.tot.toFixed(1)}／${W.cap} 噸，先到整備減重`:'出擊'}const Z=$('#hqz');Z.replaceChildren();DZ.forEach((z,i)=>{const b=document.createElement('button');b.textContent=z.land?z.n.split('（')[0]:z.n;b.setAttribute('aria-pressed',i==dzI);b.onclick=()=>{dzI=i;hqUI()};Z.append(b)});drawDZ();mpLock()}
function drawDZ(){const c=$('#dzm'),x=c.getContext('2d'),N=c.width;x.imageSmoothingEnabled=false;x.drawImage(mbg,0,0,N,N);x.fillStyle='#16130f8c';const cs=N/MC;for(let j=0;j<MC;j++)for(let i=0;i<MC;i++)if(!seen[j*MC+i])x.fillRect(i*cs,j*cs,Math.ceil(cs),Math.ceil(cs));
 x.font=`${Math.round(N/18)}px Px,sans-serif`;const tx=(t,u,q,c)=>{const hw=x.measureText(t).width/2;u=clamp(u,hw+2,N-hw-2);q=Math.min(q,N-3);x.fillStyle='#16130f';x.fillText(t,u-x.measureText(t).width/2+1,q+1);x.fillStyle=c;x.fillText(t,u-x.measureText(t).width/2,q)};
 for(const[t,X,Z,R0]of MAP.boxes){const[u,q]=m2c(X,Z,N),r=N*R0/MW;x.strokeStyle='#e0412e';x.lineWidth=2;x.strokeRect(u-r,q-r,2*r,2*r);tx(t,u,q-r-4,'#ff8a70')}
 const m=MS[msI];if(m.pts)for(const[X,Z,n]of m.pts){const[u,q]=m2c(X,Z,N),r=N/34;x.fillStyle='#f0c04c';x.beginPath();x.moveTo(u,q-r);x.lineTo(u+r,q);x.lineTo(u,q+r);x.lineTo(u-r,q);x.fill();tx(n,u,q-r-3,'#f0c04c')}
 DZ.forEach((z,i)=>{if(z.sec&&z.sec!=mapK)return;const[u,q]=m2c(z.p[0],z.p[1],N),s=i==dzI,r=N/22;x.lineWidth=s?3:1.5;x.strokeStyle=s?'#f0c04c':'#efe6cc';x.beginPath();x.arc(u,q,r,0,6.283);x.stroke();if(s){x.beginPath();x.moveTo(u-r*1.6,q);x.lineTo(u+r*1.6,q);x.moveTo(u,q-r*1.6);x.lineTo(u,q+r*1.6);x.stroke();
  const yw=Math.atan2(-z.p[0],-z.p[1]),dx=Math.sin(yw),dz=-Math.cos(yw);x.setLineDash([4,4]);x.beginPath();x.moveTo(u-dx*N*.5,q-dz*N*.5);x.lineTo(u,q);x.stroke();x.setLineDash([])}if(!z.land||!MAP.uni)tx(z.n,u,q+r+N/16,s?'#f0c04c':'#efe6cc')});x.lineWidth=1}
$('#dzm').onclick=e=>{if(MP.client)return;const c=$('#dzm'),r=c.getBoundingClientRect(),N=c.width;let px=(e.clientX-r.left)/r.width*N,py=(e.clientY-r.top)/r.height*N;if(rot()){px=(e.clientY-r.top)/r.height*N;py=(1-(e.clientX-r.left)/r.width)*N}let b=-1,bd=N/8;DZ.forEach((z,i)=>{if(z.sec&&z.sec!=mapK)return;const[u,q]=m2c(z.p[0],z.p[1],N),d=Math.hypot(u-px,q-py);if(d<bd){bd=d;b=i}});if(b>=0){dzI=b;hqUI()}};
function hqPage(p){$('#hqm').hidden=p!='sortie';$('#hqr').hidden=p!='mp';if(p=='mp')mpUI();for(const b of document.querySelectorAll('#hqn button'))b.setAttribute('aria-pressed',b.dataset.h==p);hqStep.l=null}
for(const b of document.querySelectorAll('#hqn button'))b.onclick=()=>{const h=b.dataset.h;if(h!='set')setClose(true);if(h=='sortie')hqPage($('#hqm').hidden?'sortie':'');else if(h=='mp')hqPage($('#hqr').hidden?'mp':'');else if(h=='mod'||h=='sk'){mTab=h;openMod(true)}else if(h=='who')stage(true,'e');else if(h=='set'){setOpen()?setClose():openSet()}};
$('#go').onclick=()=>sortie();$('#debok').onclick=()=>{$('#deb').hidden=true};
function goHQ(r){finishStore(mode==="field"&&P?.alive);clearSupport();if(layouts.active){layouts.cancel();setClose(true)}specOff();beachClear();if(MP.field){if(MP.host)hostEnd(msn);else mpBye();stopField()}mode='hq';if(dropS)dropEnd(true);if(landS)landEnd(true);if(gateS)gateEnd();$('#xs').hidden=true;placeGates();cineClear();if(fpv)setFPV(false);if(free)setFree(false);app.classList.add('hq');app.classList.remove('cine');for(const id of['#bp','#map','#over','#cine','#ban'])$(id).hidden=true;
 $('#mp').hidden=true;$('#hq').hidden=false;hqSync=true;hqStep.l=null;objHUD();hqPage('');hqUI();if(MP.on)modChanged();
 if(r){$('#deb').hidden=false;$('#debh').textContent=r.h;$('#debt').innerHTML=`任務：${r.n}<br>擊毀：${r.k}<br>補給券：+${r.tk+r.tm}（戰場目標 ${10*(msn.opd?.size||0)}、擊毀 ${r.tk-10*(msn.opd?.size||0)}${r.tm?'＋任務獎勵 '+r.tm:''}）<br>目前可用：<b>${tpAvail()}</b><br>功勳：+${r.xp??(xp-xp0)}（目標 ${40*(msn.opd?.size||0)}、偵察 ${msn.reconMerit||0}）　軍階 ${RANKS[rankI(xp)][0]}${r.nu?'<br>解鎖任務：'+r.nu:''}`}else $('#deb').hidden=true;bgmSync()}
function sortie(){brief.setAttribute('aria-expanded','false');if(MP.client&&!MP.going)return;if(wt().over){if(MP.going){MP.going=false;banner('超重不能出擊，先到整備減重');return}mTab='mod';openMod(true);return}if(MP.host){const d=hostGo();MP.mir=1;MP.going=true}$('#hq').hidden=true;$('#deb').hidden=true;setClose(true);app.classList.remove('hq');mode='field';issueStore();msn={...MS[msI],c:0,got:new Set(),done:false,fail:'',tp0:tpEarn,t0:G.uTime.value};xp0=xp;SEC={};if(thL&&thL.fog0&&scene.fog){scene.fog.near=thL.fog0[0];scene.fog.far=thL.fog0[1]}if(thL&&thL.supM)scene.remove(thL.supM);thL=null;if(L1.s!=1){l1Mirror(1);const k0=mapK;mapK=null;loadMap(k0)}if(MAP.uni){thL={uni:1,pick:{},st:{},artyT:14,airT:50,rn:0,evs:evPick(),evT:0}}else if(MAP.th){const zs=DZ[dzI]&&DZ[dzI].sec;if(zs&&zs!=mapK)loadMap(zs);thNew();for(const k in MAPS)if(MAPS[k].th==MAP.th)SEC[k]=new Set()}if(MAP.link){if(mapK!=(MAP.tab||mapK))loadMap(MAP.tab);for(const k in MAPS)if(MAPS[k].link)SEC[k]=new Set();artyT=12;artyN=-1}reset();beachDress(MP.going?MP.seed^0x5eed:(Math.random()*4294967296)>>>0);if(MP.going){startField(DZ[dzI].p);MP.going=false}placeGates();objHUD();DZ[dzI].land?landStart():dropStart();bgmSync()}
// 空投：運輸機飛過投放點，機體出艙、開三具主傘，離地 9 公尺點燃制退火箭著陸
function cineClear(){for(const o of cineO.splice(0))scene.remove(o.m);if(dropS){scene.remove(dropS.pl);for(const c of dropS.ch)scene.remove(c)}}
function stepCine(dt){for(let i=cineO.length-1;i>=0;i--){const o=cineO[i];o.t+=dt;o.m.position.addScaledVector(o.v,dt);if(o.k=='ch'){o.v.y=Math.max(o.v.y-dt*1.5,-1.6);o.m.scale.y=Math.max(.12,o.m.scale.y-dt*.3);o.m.rotation.x+=dt*.25}o.m.updateMatrixWorld();if(o.t>o.life){scene.remove(o.m);cineO.splice(i,1)}}}
function dropStart(){const yaw=P.yaw,dir=v(Math.sin(yaw),0,Math.cos(yaw)),x=P.pos.x,z=P.pos.z,gy=height(x,z),A=78;
 dropS={t:0,x,z,gy,yaw,dir,A,rel:v(x-dir.x*10,gy+A+6,z-dir.z*10),pl:transport(scene),ch:[],out:false,land:-1,vy:0,h:v(),side:v(dir.z,0,-dir.x)};
 P.root.visible=P.legsG.visible=false;P.vel.set(0,0,0);cam.far=320;app.classList.add('cine');$('#cine').hidden=false;$('#cnt').textContent='空降　'+DZ[dzI].n;$('#cns').textContent=msn.n;$('#ban').hidden=true;
 for(const p of props)p.mesh.visible=Math.hypot(p.x-x,p.z-z)<100;for(const M of foes){const on=M.pos.distanceTo(P.pos)<100;M.root.visible=M.legsG.visible=on}props.grass(x,z);gx=x;gz=z;
 sp=null;playS('plane',1.1)}
function dropStep(dt){const S=dropS;S.t+=dt;G.uTime.value+=dt;fx.step(dt);stepDebris(dt);stepCine(dt);
 const pp=S.rel.clone().addScaledVector(S.dir,-170+50*S.t);S.pl.position.copy(pp);S.pl.rotation.set(0,S.yaw,Math.sin(S.t*.7)*.03);S.pl.updateMatrixWorld();
 if(!S.out&&S.t>=3.4){S.out=true;bgmSync();S.tc=S.t;P.pos.copy(pp).addScaledVector(S.dir,-15);P.pos.y-=2.6;S.h.copy(S.dir).multiplyScalar(11);S.vy=2;P.root.visible=P.legsG.visible=true;sp=null;noise(900,.6,.08,'bandpass',300)}
 const gh=height(P.pos.x,P.pos.z);
 if(S.out&&S.land<0){const tt=S.t-S.tc,alt=P.pos.y-gh;
  if(tt>.6&&!S.ch.length){for(let i=0;i<3;i++){const c=chute(scene,4.4,7.5);c.rotation.order='YXZ';c.userData.a=S.yaw+i*2.094;S.ch.push(c)}sp=null;noise(1600,.5,.07,'highpass',600)}
  const open=S.ch.length>0,tv=open?(alt<9?2.4:16):60;S.vy+=open?(tv-S.vy)*Math.min(1,dt*(alt<9?3.2:1.5)):9.8*dt;
  if(open&&alt<9){if(!S.retro){S.retro=true;flash(P.pos.clone().add(v(0,1,0)),2.4,4);sp=null;noise(700,1.4,.12,'lowpass',200)}for(const s of[-1,1]){const e=P.body.localToWorld(v(s*1.1,.4,-.6));fire(e,.7);if(Math.random()<.5)smoke(e,1,.5,{life:1,c:[.6,.56,.5]})}}
  S.h.multiplyScalar(Math.exp(-dt*1.1));P.pos.addScaledVector(S.h,dt);P.pos.y-=S.vy*dt;P.yaw=P.ty=S.yaw;P.pitch=0;
  for(const L of P.legs){home(P,L,L.foot);L.foot.y=P.pos.y-.6}pose(P,0);
  const k=clamp((tt-.6)/.55,0,1),sc=k<1?k*(1+.3*Math.sin(k*PI)):1;S.ch.forEach((c,i)=>{c.position.copy(P.pos).add(v(0,(P.bodyH||2.6)+1.4,0));c.rotation.set(.36+Math.sin(S.t*1.3+i)*.04,c.userData.a,0);c.scale.set(sc,sc*(.4+.6*k),sc);c.updateMatrixWorld()});
  if(P.pos.y<=gh+.02){S.land=S.t;P.pos.y=gh;for(const L of P.legs)home(P,L,L.foot);pose(P,0);dust(P.pos,36,2.2);dust(P.pos,14,1.2);sp=P.pos.clone();SND.hit();SND.boom(.45);shake=.9;
   for(const c of S.ch)cineO.push({m:c,t:0,life:6,k:'ch',v:v(rand(1.5,3),-.4,rand(-1,1))});S.ch=[]}}
 if(S.land>=0)pose(P,dt);
 // 鏡頭：先在地面仰看運輸機，出艙後跟著機體，著地後接回遊戲鏡頭
 const c0=v(S.x,S.gy,S.z);shake*=Math.exp(-dt*6);
 if(!S.out){cam.position.copy(c0).addScaledVector(S.side,18).addScaledVector(S.dir,-6);cam.position.y=S.gy+2.4;cam.lookAt(pp);camT.copy(c0)}
 else if(S.land<0){const c=P.pos.clone().add(v(0,3,0)),oa=S.yaw+PI*.55+(S.t-S.tc)*.13,cd=S.ch.length?28:17;cam.position.set(c.x+Math.sin(oa)*cd,Math.max(c.y+1,gh+8),c.z+Math.cos(oa)*cd);cam.lookAt(c.x,c.y+(S.ch.length?4.6:1.5),c.z);camT.copy(P.pos)}
 else{const u=clamp((S.t-S.land)/1.5,0,1),e=u*u*(3-2*u),a=S.yaw,dist=19*zoom,pt=.8,tgt=P.pos.clone().add(v(0,1.1,0)),gp=v(tgt.x-Math.sin(a)*Math.cos(pt)*dist,tgt.y+Math.sin(pt)*dist,tgt.z-Math.cos(a)*Math.cos(pt)*dist);
  if(!S.cp){S.cp=cam.position.clone();S.cl=P.pos.clone().add(v(0,5.5,0))}cam.position.lerpVectors(S.cp,gp,e);cam.lookAt(S.cl.clone().lerp(tgt,e));camT.copy(P.pos);if(u>=1)dropEnd()}
 cam.position.x+=rand(-shake,shake);cam.position.y+=rand(-shake,shake);cam.updateProjectionMatrix();cam.updateMatrixWorld();stepLabs(dt)}
function dropEnd(skip){const S=dropS;if(!S)return;dropS=null;if(skip&&S.land<0){P.pos.set(S.x,S.gy,S.z);P.yaw=P.ty=S.yaw;P.root.visible=P.legsG.visible=true;for(const L of P.legs)home(P,L,L.foot);pose(P,0);for(const c of S.ch)scene.remove(c);dust(P.pos,20,1.6)}
 cineO.push({m:S.pl,t:0,life:skip?0:5,k:'pl',v:S.dir.clone().multiplyScalar(50)});if(skip)scene.remove(S.pl);
 cam.far=170;cam.updateProjectionMatrix();app.classList.remove('cine');$('#cine').hidden=true;cyaw=S.yaw;orb=0;pitchO=-.3;camT.copy(P.pos);P.grace=G.uTime.value+6;
 if(mode=='field'){bgmSync();banner(msn.n+'　'+(msn.id=='free'?'自由作戰':'開始'));objHUD();dia()}}
// 登陸艇搶灘（主人 2026-12-18「最一開始的登陸艇」）：登陸艇從外海衝向灘頭，四周落彈激起水柱；擱淺後放下跳板，座機走下灘頭
function landStart(){const x=P.pos.x,zs=MAP.shore?MAP.shore(x):BCH.shore(x)-(MAP.bz||0);P.yaw=P.ty=0;P.pos.set(x,0,zs-100);landS={t:0,x,zb:zs-1,c:lcraft(scene),out:false,end:-1,wk:0,sp:0,cs:[]};
 // 連線：幾個人出擊就幾艘登陸艇，並排在自己那艘旁邊（位置照 slotPos，和隊友的座機一樣），一起衝灘（主人 2026-12-19）
 if(MP.on&&MP.field&&MP.roster.length>1){const me=slotOf(MP.net.me),x0=x-slotPos(0,0,me)[0];MP.roster.forEach((r,i)=>{if(i==me)return;const xi=x0+slotPos(0,0,i)[0],zi=(MAP.shore?MAP.shore(xi):BCH.shore(xi)-(MAP.bz||0))-1;landS.cs.push({c:lcraft(scene),dx:xi-x,dz:zi-landS.zb,lag:rand(-.35,.35)})})}
 cam.far=320;app.classList.add('cine');$('#cine').hidden=false;$('#cnt').textContent='搶灘登陸　'+DZ[dzI].n;$('#cns').textContent=msn.n;$('#ban').hidden=true;
 for(const p of props)p.mesh.visible=Math.abs(p.x-x)<120&&p.z<zs+120;for(const M of foes){const on=Math.abs(M.pos.x-x)<120;M.root.visible=M.legsG.visible=on}props.grass(x,zs+40);gx=x;gz=zs+40;sp=null;noise(140,6,.05,'lowpass',90)}
function landStep(dt){const S=landS,c=S.c;S.t+=dt;G.uTime.value+=dt;fx.step(dt);stepDebris(dt);stepCine(dt);const T1=7.5,k=Math.min(1,S.t/T1),cz=S.zb-7.5-100*Math.pow(1-k,1.7),calm=k<1?1:Math.max(0,1-(S.t-T1)*2);
 c.g.position.set(S.x,-.35+Math.sin(S.t*1.8)*.15*calm,cz);c.g.rotation.set(Math.sin(S.t*1.3)*.035*calm-(k>=1?.02:0),0,Math.sin(S.t*1.1)*.05*calm);c.g.updateMatrixWorld(true);
 for(const o of S.cs){const k2=Math.min(1,Math.max(0,(S.t+o.lag)/T1)),cz2=S.zb+o.dz-7.5-100*Math.pow(1-k2,1.7),t2=S.t+o.dx;o.c.g.position.set(S.x+o.dx,-.35+Math.sin(t2*1.8)*.15*calm,cz2);o.c.g.rotation.set(Math.sin(t2*1.3)*.035*calm-(k2>=1?.02:0),0,Math.sin(t2*1.1)*.05*calm);if(k2<1&&Math.random()<dt*8)dust(v(S.x+o.dx+rand(-2.4,2.4),.1,cz2-7.5),2,.7,[.82,.86,.86]);if(k2>=1&&o.c.ramp.rotation.x<.35)o.c.ramp.rotation.x=Math.min(.35,o.c.ramp.rotation.x+dt*1.6);o.c.g.updateMatrixWorld(true)}
 if(k<1&&Math.random()<dt*8)dust(v(S.x+rand(-2.4,2.4),.1,cz-7.5),2,.7,[.82,.86,.86]);
 S.sp-=dt;if(k<1&&S.sp<0){S.sp=rand(.4,.9);const at=v(S.x+rand(-34,34),0,cz+rand(-8,46));if(Math.abs(at.x-S.x)>5||at.z>cz+12){at.y=Math.max(0,height(at.x,at.z));dust(at,18,1.8,[.82,.88,.9]);dust(at.clone().add(v(0,2.5,0)),8,1.2,[.9,.93,.94]);SND.boom(.35)}}
 // 瓦勒岬海岸砲（M272）朝登陸艇航道開火：水柱，近失彈讓登陸艇中彈、座機掉血（打掉射擊指揮所後散布大）
 if(k<1&&MAP.k=='l1n'){S.cg=(S.cg??2)-dt;S.sh=S.sh||[];if(S.cg<0){S.cg=rand(1.8,3.2);const C=foes.filter(X=>X.alive&&X.eid=='m272'&&empArmed(X));if(C.length){const M=C[rand(C.length)|0],m=M.muz.getWorldPosition(v()),fc=foes.some(X=>X.alive&&X.eid=='fcp'&&empArmed(X)),r=rand(fc?2:7,fc?24:40),q=rand(6.283),at=v(S.x+Math.cos(q)*r*.7,0,cz+6+Math.sin(q)*r);S.sh.push({t:S.t+Math.min(2.4,m.distanceTo(at)/300),at});SND.arty(m,.5);if(!S.cgB){S.cgB=1;banner('瓦勒岬海岸砲正在打登陸艇')}}}}
 if(S.sh)for(let i=S.sh.length-1;i>=0;i--){const h=S.sh[i];if(S.t<h.t)continue;S.sh.splice(i,1);const at=h.at;dust(at,34,2.8,[.84,.9,.92]);dust(at.clone().add(v(0,5,0)),16,2,[.9,.94,.95]);dust(at.clone().add(v(0,10,0)),8,1.4,[.92,.95,.96]);SND.boom(.7);shake=Math.max(shake,.25);
  if(Math.hypot(at.x-S.x,at.z-(c.g.position.z))<5){shake=.7;flash(at.clone().add(v(0,1.5,0)),3,6);const hp=P.parts.hull;if(hp&&hp.alive)hp.hp=Math.max(hp.max*.3,hp.hp-48);label(P.pos.clone().add(v(0,3,0)),'登陸艇中彈','r');SND.hit()}}
 // 跳板一放下，灘頭機槍照固定射線掃登陸艇艇首與水面（彈著激起水花）
 if(MAP.k==='l1n'&&!BF.off){
  // 過場不執行一般 AI，機槍必須先升出坑口，彈串也要在過場內逐發處理。
  for(const M of BF.sites)if(M.sp.lift&&beachSupport(M)&&M.alive&&M.lift<1&&S.t>T1-2){
   M.lift=Math.min(1,M.lift+dt*.7);M.tur.position.y=M.tur0.y+M.lift*M.sp.lift/2;pose(M,0)
  }
  bfQ(dt);if(shots.length)stepShots(dt)
 }
 if(!BF.off&&MAP.k=='l1n'&&k>=1&&S.t<T1+5){S.mg=(S.mg??.3)-dt;if(S.mg<0){S.mg=rand(.5,1.1);const at=c.g.localToWorld(v(0,1,9)),Q=beachGuns(at);if(Q.length)bfBurst(Q[rand(Q.length)|0],at,5,8,.6)}}
 if(k>=1&&c.ramp.rotation.x<.35){if(!S.rampOpen){S.rampOpen=true;bgmSync()}c.ramp.rotation.x=Math.min(.35,c.ramp.rotation.x+dt*1.6);if(c.ramp.rotation.x>=.35){shake=.4;dust(v(S.x,.2,S.zb+2),24,1.6,[.82,.86,.86]);SND.hit()}}
 if(!S.out){const d=c.g.localToWorld(v(0,1.05,0));P.pos.copy(d);P.yaw=P.ty=0;P.pitch=0;for(const L of P.legs){home(P,L,L.foot);L.foot.y=P.pos.y}pose(P,0);if(c.ramp.rotation.x>=.35&&S.t>T1+1.2){S.out=true;S.wt=S.t}}
 else{P.vel.set(0,0,3.6);P.pos.z+=3.6*dt;gait(P,dt);pose(P,dt);const deck=P.pos.z<S.zb+3?(P.pos.z<S.zb?1.05:1.05*(1-(P.pos.z-S.zb)/3)):0;P.pos.y=Math.max(P.pos.y,deck-.35);if(Math.random()<dt*6)dust(v(P.pos.x,Math.max(0,height(P.pos.x,P.pos.z)),P.pos.z),3,.8,[.82,.86,.86]);if(S.end<0&&P.pos.z>S.zb+9)S.end=S.t}
 // 鏡頭：在登陸艇右後方低空跟著，擱淺放跳板後接回遊戲鏡頭
 shake*=Math.exp(-dt*6);if(S.end<0){const w=c.g.localToWorld(v(9,5.2,-19));cam.position.copy(w);cam.lookAt(c.g.localToWorld(v(0,2.2,8)));camT.copy(P.pos)}
 else{const u=clamp((S.t-S.end)/1.5,0,1),e=u*u*(3-2*u),dist=19*zoom,pt=.8,tgt=P.pos.clone().add(v(0,1.1,0)),gp=v(tgt.x,tgt.y+Math.sin(pt)*dist,tgt.z-Math.cos(pt)*dist);if(!S.cp){S.cp=cam.position.clone();S.cl=c.g.localToWorld(v(0,2.2,8))}cam.position.lerpVectors(S.cp,gp,e);cam.lookAt(S.cl.clone().lerp(tgt,e));camT.copy(P.pos);if(u>=1)landEnd()}
 cam.position.x+=rand(-shake,shake);cam.position.y+=rand(-shake,shake);cam.updateProjectionMatrix();cam.updateMatrixWorld();stepLabs(dt)}
function landEnd(skip){const S=landS;if(!S)return;landS=null;
 if(skip&&MAP.k==='l1n'){
  BF.q.length=0
  for(const M of BF.sites)if(M.sp.lift&&beachSupport(M)&&M.alive){M.lift=1;M.tur.position.y=M.tur0.y+M.sp.lift/2;pose(M,0)}
 }
if(skip&&!(S.end>=0)){const z=S.zb+10;S.c.g.position.set(S.x,-.35,S.zb-7.5);S.c.g.rotation.set(-.02,0,0);S.c.ramp.rotation.x=.35;S.c.g.updateMatrixWorld(true);P.pos.set(S.x,height(S.x,z),z);P.yaw=P.ty=0;P.vel.set(0,0,0);for(const L of P.legs)home(P,L,L.foot);pose(P,0)}
 P.vel.set(0,0,0);cineO.push({m:S.c.g,t:0,life:mode=='field'?40:0,k:'lc',v:v(0,0,0)});for(const o of S.cs){o.c.g.position.set(S.x+o.dx,-.35,S.zb+o.dz-7.5);o.c.g.rotation.set(-.02,0,0);o.c.ramp.rotation.x=.35;o.c.g.updateMatrixWorld(true);cineO.push({m:o.c.g,t:0,life:mode=='field'?40:0,k:'lc',v:v(0,0,0)})}cam.far=170;cam.updateProjectionMatrix();app.classList.remove('cine');$('#cine').hidden=true;cyaw=0;orb=0;pitchO=-.3;camT.copy(P.pos);P.grace=G.uTime.value+6;
 for(const p of props)p.mesh.visible=Math.hypot(p.x-P.pos.x,p.z-P.pos.z)<100;props.grass(P.pos.x,P.pos.z);gx=P.pos.x;gz=P.pos.z;
 if(mode=='field'){bgmSync();banner(msn.n+'　'+(msn.id=='free'?'自由作戰':'開始'));objHUD();dia()}}
$('#skip').onclick=()=>dropS?dropEnd(true):landEnd(true);
import {layoutTools} from './layouts.js'
const layouts=layoutTools({app,$,loc,VW,VH,rot,open(){
 const base=mode==='hq',was=app.classList.contains('ops'),prevUI=app.style.getPropertyValue('--ui')
 const items=['bc','bg','bm','aa','brief','bearing','rounds','vitals','bb','mm','nt','fa','next'],old=items.map(k=>{const e=$('#'+k);return [e,e.hidden,e.innerHTML]})
 const wasHQ=$('#hq').hidden
 $('#pan').hidden=true;$('#hq').hidden=true;app.classList.toggle('liveEdit',!base);app.classList.remove('hq');app.classList.toggle('ops',VW()>VH());app.style.setProperty('--ui','1')
 for(const [e] of old)e.hidden=false
 const sample={bc:'<small>右臂</small><b>主砲</b><span>60</span>',bg:'<small>左臂</small><b>機砲</b><span>1500</span>',bm:'<small>副武器</small><span>飛彈　12</span>',aa:'穿甲彈',brief:'布雷瓦勒戰役<small>作戰目標　0 / 5</small>',vitals:'<small>車體耐久</small><strong>100%</strong>',rounds:'<small>行進速度</small><strong>0 km/h</strong>'}
 for(const [el,hidden] of old)if((base||hidden)&&sample[el.id])el.innerHTML=sample[el.id]
 if(base){$('#mm').style.transform='none';drawMap($('#mm'),false);$('#bearing b').textContent='000°'}
 for(const a of P.slots){a.held=false;a.want=0}
 inp.x=inp.y=0;inp.msl=false;$('#nub').style.transform=''
 return ()=>{app.classList.remove('liveEdit');for(const [e,h,t] of old){e.hidden=h;if((base||h)&&e.id!=='bearing'&&e.id!=='mm')e.innerHTML=t}
 app.classList.toggle('hq',base);app.classList.toggle('ops',was);app.style.setProperty('--ui',prevUI);$('#hq').hidden=wasHQ;$('#pan').hidden=false;dia()}
},close(){setDraw()}})
$('#layoutLaunch').onclick=()=>{if(!show)layouts.start()}
applyLook();reset();camT.copy(P.pos);if(mode=='hq')app.classList.add('hq');


// 連線時座機被擊毀：觀戰還活著的隊友（主人 2026-12-19「要可以觀戰」）。全隊都被擊毀時由隊長宣告作戰失敗；隊長被擊毀後，隊員撤離＝全隊撤離
let spec=null,allDeadT=0;
function specOn(){if(layouts.active){layouts.cancel();setClose(true)}spec=null;specNext();$('#spec').hidden=!spec;if(!spec){$('#over').hidden=false;bgmSync()}}
function specNext(){const a=mechs().filter(M=>M.alive);if(!a.length){spec=null;return}spec=a[(a.indexOf(spec)+1)%a.length];$('#spect').textContent='觀戰中：'+(MP.R.get(spec.peer)?nameOfPeer(spec.peer):'隊友');$('#specx').textContent=MP.host?'結束作戰（全隊返回）':'返回基地'}
function specOff(){spec=null;$('#spec').hidden=true}
function specStep(){if(spec&&(!spec.alive||spec.gone||!MP.field)){specNext();if(!spec){$('#spec').hidden=true;if(mode=='field'&&!P.alive){$('#over').hidden=false;bgmSync()}}}
 if(MP.host&&MP.field&&mode=='field'&&!P.alive&&!mechs().some(M=>M.alive)){allDeadT+=.4;if(allDeadT>3){allDeadT=0;msn.fail=msn.fail||'全隊被擊毀';specOff();$('#over').hidden=true;over=false;rest0()}}else allDeadT=0;
 return spec&&spec.root?spec:P}
$('#specn').onclick=()=>{specNext()};$('#specx').onclick=()=>{specOff();$('#again').onclick()};
/* ---- 連線合作（mp.js）用到的遊戲內部 ---- */
function mpLock(){if(MP.host)selChanged();const c=MP.client;if(c)for(const b of document.querySelectorAll('#hqmp button,#hql button,#hqz button'))b.disabled=true;const g=$('#go');if(c){g.disabled=true;g.textContent='等待隊長出擊'}else if(MP.host&&!g.disabled)g.textContent='全隊出擊（'+MP.roster.length+' 人）'}
const getSel=()=>({k:MAP.tab||mapK,ms:msI,dz:dzI}),selText=()=>`${MAP.lv} ${MAP.n}・${MS[msI]?MS[msI].n:''}・${DZ[dzI]?DZ[dzI].n:''}`;
function setSel(o){if(!o)return;if(o.k&&o.k!=mapK&&o.k!=MAP.tab&&MAPS[o.k]&&mode=='hq')loadMap(o.k);msI=o.ms|0;dzI=o.dz|0;if(mode=='hq')hqUI()}
// 隊員離開戰場（隊長結束、隊長斷線、自己離開房間）：照隊長的結果結算
function endField(m,mine){if(mine){if(MP.host)hostEnd({done:msn.done,fail:m.fail});else mpBye()}MP.field=false;stopField();if(mode!='field')return;if(m.done){msn.done=true;msn.fail=''}else if(m.fail&&!msn.done)msn.fail=m.fail;$('#over').hidden=true;over=false;rest0()}
function clientGo(o){if(layouts.active)layouts.cancel();if(mode!='hq')return;if(setOpen())setClose(true);if(!$('#mp').hidden)openMod(false);if(app.classList.contains('cmp'))stage(false);setSel(o.s);MP.mir=o.mir;MP.going=true;sortie();MP.going=false}
initMP({requestSupport,applySupport,rank:()=>RANKS[rankI(xp)][0],rest0:()=>{if(mode=='field'){specOff();$('#over').hidden=true;over=false;rest0()}},zDie,P:()=>P,foes:()=>foes,groups:()=>groups,now:()=>G.uTime.value,v,dia,banner,breakPart,kill,splash,drop,ghostShot,ghostRocket,endField,getSel,setSel,selText,clientGo,hqUI:()=>{if(mode=='hq')hqUI()},goBtn:()=>{if(mode=='hq')mpLock()},mod:()=>({...mod}),
 mkPlayer:(m,x,z,yaw)=>{const M=player(scene,PAL.blk,{R:m.armR,L:m.armL},m.back,m.eng,{R:m.amR,L:m.amL},m.ad);useBlender(M,look.bl);setup(M,x,z,yaw);M.mobile=true;return M},
 hurtFrom:(p,...a)=>{hurt0.pl=true;hurt0(p,...a)},hurtMe:(p,...a)=>{hurtBy=null;hurt(p,...a)},
 raid:(g,gi)=>{const GR=mkGroup(g,gi);GR.state='fight';GR.help=1;groups.push(GR);banner(g.n+'來襲')},
 proj2:q=>{const a=q.clone().project(cam);return[(a.x*.5+.5)*VW(),(-a.y*.5+.5)*VH(),a.z<1&&Math.abs(a.x)<1.05&&Math.abs(a.y)<1.05]}});
let last=0;function loop(t){requestAnimationFrame(loop);const dt=Math.min(.05,(t-last)/1000||.016);last=t;if(mouseLocked()&&!combatControls())releaseMouse();if(document.hidden)return;if(intro){intro.tick(t);return}
 if(layouts.active){
  if(mode==='hq')pipe.draw(hqS,hqCam,hqT);
  else{if(MP.field)step(dt);watchSupport();pipe.draw(scene,cam,camT);hitCam(0);meCam(0)}
  return
 }
 layouts.update(mode==='field'&&started&&!show&&!app.classList.contains('cine'))
 if(show)stepShow(dt);else if(mode=='hq'){hqStep(dt);pipe.draw(hqS,hqCam,hqT);if(setOpen())pvDraw(dt);return}else if(dropS)dropStep(dt);else if(landS)landStep(dt);else if(gateS){gateStep(dt);step(0)}else started?step(modOpen()||setOpen()?0:dt):(orb+=dt*.12,step(0));watchSupport();pipe.draw(scene,cam,camT);if(mode=='field')mpTags();hitCam(dt);meCam(dt);if(setOpen())pvDraw(dt)}
if(DEV)window.g={MP,mechs,kill,get spec(){return spec},get over(){return over},rest0,asm:()=>({mod:{...mod},W:wt(),sp:LD.sp,ms:P&&P.ms&&{...P.ms},pack:!!(P&&P.parts.pack),go:$("#go").textContent}),setMod:o=>{Object.assign(mod,o);applyMod();if(P)buildP(P.pos.x,P.pos.z,P.yaw,true);hqUI()},pl:()=>P,pvf:()=>{pv.c.aspect=cv.width/cv.height;pv.c.updateProjectionMatrix();pipe.draw(pv.S,pv.c,v(3003,0,3005))},pvi:()=>pv,pvx:(R,re)=>{watchSupport();pipe.draw(scene,cam,camT);pipe.inset(pv.S,pv.c,...R,false,false,'pv')},pvy:()=>pipe.draw(pv.S,pv.c,v(3000,0,3000)),pvr:()=>[pvRect(),pipe.r.getDrawingBufferSize(v()),pipe.r.getSize(v()),pipe.rt.width,pipe.rt.height],pvd:(n=1,dt=1/30)=>{for(let i=0;i<n;i++){mode=='hq'?pipe.draw(hqS,hqCam,hqT):watchSupport();pipe.draw(scene,cam,camT);pvDraw(dt)}},grps:()=>groups,fxt:(k,a,b,s)=>({blast:gunBlast,boom,launch:(m,t)=>launch(null,m,t,.85,{big:true,mark:t.clone()}),shoot:(m,t)=>shoot(P,m,t,0,220,{big:true,pen:100,dmg:60}),mg:(m,t)=>{for(let i=0;i<6;i++)shoot(P,m,t,.01,260,{pen:20,dmg:4})},msl:(m,t)=>launch(P,m,t,.5)})[k](a,b,s),V:(x,y,z)=>v(x,y,z),cam:()=>cam,fx:()=>fx,camT:()=>camT,step:(n,dt=1/30)=>{for(let i=0;i<n;i++)show?stepShow(dt):mode=='hq'?hqStep(dt):dropS?dropStep(dt):landS?landStep(dt):gateS?(gateStep(dt),step(0)):step(dt)},hq:r=>goHQ(r),sortie:(m,d)=>{msI=m??msI;dzI=d??dzI;sortie()},get mode(){return mode},get dropS(){return dropS},get landS(){return landS},get gateS(){return gateS},get gates(){return gates},get thL(){return thL},set bfOff(x){BF.off=x},beachClearLine,beachGuns,get BF(){return BF},thAlive,thInfo,TH,gateGo,landSkip:()=>landEnd(true),get c3K(){return c3K},G,dropSkip:()=>dropEnd(true),get msn(){return msn},map:k=>{loadMap(k);hqUI()},get SEC(){return SEC},get HALF(){return HALF},get MAP(){return MAP},secStep,get mapK(){return mapK},get MS(){return MS},get DZ(){return DZ},get esc(){return esc},get xp(){return xp},setXp:n=>{xp=n},clear,B1,BOC,height,get props(){return props},get groups(){return groups},rankI,hqDraw:()=>{hqStep(1/30);pipe.draw(hqS,hqCam,hqT);return cv.toDataURL('image/png')},get kills(){return kills},tp:()=>tpAvail(),part,stage,get show(){return show},draw:()=>{watchSupport();pipe.draw(scene,cam,camT);hitCam(1/30);meCam(1/30);return cv.toDataURL('image/png')},get P(){return P},get foe(){return foe},setFree:o=>setFree(o),get pitchO(){return pitchO},get cyaw(){return cyaw},set pitchO(x){pitchO=x},set foe(x){foe=x},lock:()=>toggleLock(),get alock(){return alock},set alock(x){alock=!!x},say:(t,c)=>label(P.pos.clone(),t,c),shout:t=>banner(t),buildP,mod,get foes(){return foes},alert,rest,atBase,inp,brk:k=>breakPart(foe.parts[k],v(0,0,1)),brkM:(M,k)=>breakPart(M.parts[k],v(0,0,1)),brkP:k=>breakPart(P.parts[k],v(0,0,1)),sb:()=>{audio();return Object.entries(SBUF).map(([k,v])=>k+v.length).join(" ")},bgm:()=>BGM.state(),bgmSync,set tgt(k){tgt=k;dia()},orb:(a,z,p)=>{orb=a;zoom=z;pitchO=p||0;orbT=99},look,applyLook,info:()=>pipe.r.info.render,reset,L1s:()=>L1.s,L1:()=>L1,los,REP,DST,DSH,IMP,EMP,get artyMode(){return artyMode},set artyMode(x){artyMode=x;for(const k in ARTY_CD[x])EMP[k].cd=ARTY_CD[x][k]},repOK:()=>repOK(),setCy:a=>{cyaw=a;orb=0},sk:{get TS(){return[...TS]},buy:id=>skBuy(NODE[id]),drop:id=>skDrop(id),reset:()=>skReset(),cap:()=>tpCap(),left:()=>tpLeft(),spent:()=>tpSpent()},bag:()=>({...bag,tp:tpAvail(),spent:tpSpentBuy}),buy:(k,c,r)=>buyItem(k,c,r),upKit,giveTp:n=>{tpEarn+=n;skSave()},ownAll:()=>{for(const k of SUBK)for(const o of SUB[k].o)if(o.id!=SUB[k].none)bag.own[k+':'+o.id]=1;for(const id of KIT_IDS){bag.kit[id]=1;bag.mk[id]=1}bagSave()},useSmoke,kits:()=>KIT_IDS.slice()};
else requestAnimationFrame(loop);
async function bootPreload(){
 const ld=$('#load'),msg=$('#ldMsg'),bar=$('#ldBar i');
 const setP=(p,t)=>{if(msg)msg.textContent=`${t} ${p}%`;if(bar)bar.style.width=`${p}%`};
 const tick=()=>new Promise(r=>requestAnimationFrame(()=>setTimeout(r,40)));
 setP(15,'載入核心資源…');await tick();
 intro=outpost(ld,setCur.vol,setCur.snd);audio();
 setP(40,'初始化標題場景…');await tick();
 try{await document.fonts?.ready}catch(e){}
 setP(65,'預熱戰場地形與紋理…');await tick();
 try{initL1();bakeL1()}catch(e){console.warn('preload L1:',e)}
 setP(88,'連線雲端帳號狀態…');await tick();
 try{await cloudAPI.waitReady(2500)}catch(e){}
 titleCloudDraw();
 setP(100,'載入完成');await tick();
 ld.classList.add('ok');
}
if(DEV){$('#load').remove();app.classList.remove('pre')}else bootPreload();
