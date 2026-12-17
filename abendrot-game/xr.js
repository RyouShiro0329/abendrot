// armour damage diagram for the top-right inset: the locked enemy alone on a dark grid,
// every part coloured by what is left of it (green, yellow, red; ghosted once gone), the last hit flashing.
import * as T from 'three';
import {B,mat} from '../renderer/gfx.js';

const ghost=mat(0,0,{GHOST:1});ghost.transparent=true;ghost.depthWrite=false;ghost.side=T.DoubleSide;
const glow=mat(240,0),flashG=new B().sph(1,0,0,0,0xfff6d8,{k:3,id:15}).geo(),ringG=new B().cyl(1,1,.05,0,0,0,0xffd24a,{k:3,id:17,seg:16}).geo();
const GRN=new T.Color(.42,.78,.36),YEL=new T.Color(.95,.78,.25),RED=new T.Color(.92,.24,.16);
const mI=new T.Matrix4(),mA=new T.Matrix4();

export class XR{
 constructor(o={}){this.o=o;this.s=new T.Scene();this.M=null;this.items=[];this.mats=new Map();
  this.fl=new T.Mesh(flashG,glow);this.fl.frustumCulled=false;this.fl.visible=false;this.ring=new T.Mesh(ringG,glow);this.ring.frustumCulled=false;this.ring.visible=false;this.hitT=9}
 clear(){for(const m of this.mats.values())m.dispose();this.mats.clear();this.items=[];this.s.clear();this.s.add(this.fl,this.ring)}
 build(M){this.clear();this.M=M;this.R=0;M.root.updateMatrixWorld(true);mI.copy(M.root.matrixWorld).invert();
  for(const Rt of this.o.stat&&M.legsG?[M.root,M.legsG]:[M.root])Rt.traverse(o=>{if(!o.isMesh||!o.visible||o.isInstancedMesh||!o.material?.uniforms?.uObj)return;let q=o,vis=true;while(q&&q!==M.root&&q!==M.legsG){if(!q.visible)vis=false;q=q.parent}if(!vis)return;
   const p=o.userData.part||null;let m=this.mats.get(p);if(!m){m=mat(200+this.mats.size,0,{XMOD:1});m.uniforms.uRed={value:.85};m.uniforms.uCol={value:new T.Color()};this.mats.set(p,m)}
   const me=new T.Mesh(o.geometry,m);me.matrixAutoUpdate=false;me.frustumCulled=false;this.s.add(me);
   this.items.push({src:o,p,me,m,loc:mA.multiplyMatrices(mI,o.matrixWorld).clone()})})}
 hit(M,at){if(M!==this.M)this.build(M);this.hitL=at.clone().applyMatrix4(mI.copy(M.root.matrixWorld).invert());this.hitT=0}
 // place everything as the enemy stands now; parts torn off stay where they were, as a see-through ghost
 step(dt){const M=this.M;if(!M)return;M.root.updateMatrixWorld(true);const R=M.root.matrixWorld;mI.copy(R).invert();
  for(const it of this.items){const p=it.p,on=!p||p.alive,attached=on&&it.src.parent&&isUnder(it.src,M.root);
   // stat：固定姿勢、放在原點，不跟著機體走動或轉向（座機受損圖用）
   if(this.o.stat)it.me.matrix.copy(it.loc);else{if(attached){it.loc.multiplyMatrices(mI,it.src.matrixWorld)}it.me.matrix.multiplyMatrices(R,it.loc)}it.me.matrixWorld.copy(it.me.matrix);
   if(this.o.grad){it.me.material=it.m;const f=p?Math.max(0,p.hp/p.max):1;if(!on)it.m.uniforms.uCol.value.setRGB(.07,.06,.06);else it.m.uniforms.uCol.value.copy(f>.5?YEL.clone().lerp(GRN,(f-.5)*2):RED.clone().lerp(YEL,f*2))}
   else{it.me.material=on?it.m:ghost;if(on&&p){const f=Math.max(0,p.hp/p.max);it.m.uniforms.uCol.value.copy(f>.6?GRN:f>.3?YEL:RED)}else if(on)it.m.uniforms.uCol.value.copy(GRN)}}
  const t=this.hitT+=dt;this.fl.visible=this.ring.visible=t<.7;if(t<.7){const w=this.hitL.clone().applyMatrix4(R);this.fl.position.copy(w);this.fl.scale.setScalar(.45*(1-t/.7)+.12);this.fl.updateMatrixWorld();
   this.ring.position.copy(w);this.ring.scale.set(.3+t*1.5,1,.3+t*1.5);this.ring.updateMatrixWorld()}}
 flashPart(p){for(const it of this.items)if(it.p===p)it.m.uniforms.uHit.value=1}
 fade(dt){for(const m of this.mats.values())m.uniforms.uHit.value=Math.max(0,m.uniforms.uHit.value-dt*4)}
}
function isUnder(o,root){for(let q=o.parent;q;q=q.parent)if(q===root)return true;return false}
