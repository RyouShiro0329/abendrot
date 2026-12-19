// 友軍基地（主頁面背景）、空投用的運輸機與降落傘。全部是程式積木，畫風同戰場場景。
import * as T from 'three';
import {B,mat} from '../renderer/gfx.js';
import {PAL,blMesh} from './models.js';
const PI=Math.PI;
// 單面幾何翻面：讓拱頂、傘面從裡面看也有東西
function flip(g){g=g.index?g.toNonIndexed():g;const a=g.attributes.position.array;for(let i=0;i<a.length;i+=9)for(let k=0;k<3;k++){const t=a[i+3+k];a[i+3+k]=a[i+6+k];a[i+6+k]=t}g.deleteAttribute('normal');g.deleteAttribute('uv');return g}
const put=(scene,b,x,z,ry=0,y=0)=>{const m=b.mesh(mat());m.position.set(x,y,z);m.rotation.y=ry;scene.add(m);m.updateMatrixWorld();return m};

// 前進基地「灰鴉」：機體站在停機坪中央 (0,0)，面向 +z；後方是半圓拱機庫
export function hqWorld(scene){
 const DIRT=0x8f7d58,CON=0x9d9785,CON2=0x8c8776,OL=0x6e7d58,OL2=0x58644a,RUST=0x7d4a3c,STEEL=0x5d5a52,DK=0x34332f,BR=0xb08a3e,SAND=[0xbba87a,0xa8966a,0xc4b386];
 let b=new B();
 // 地面：泥土、停機坪、黃色標線、輪胎痕
 b.box(220,.2,220,0,-.1,0,DIRT,{k:6});
 for(let i=0;i<4;i++)for(let j=0;j<4;j++)b.box(6.4,.12,5.4,-9.75+i*6.5,.02,-9.6+j*5.5,(i+j)%2?CON:CON2,{k:6});
 b.box(.25,.13,20,-12.6,.03,-1.5,0xd8c24a,{k:0}).box(.25,.13,20,12.6,.03,-1.5,0xd8c24a,{k:0});
 for(let i=0;i<5;i++)b.box(1.6,.13,.25,0,.03,4-i*3,0xd8c24a,{k:0});
 b.box(5.6,.13,.2,0,.03,2.6,0xd8c24a,{k:0}).box(5.6,.13,.2,0,.03,-2.6,0xd8c24a,{k:0});
 for(let i=0;i<14;i++)b.box(.5,.03,1.4,16+(i%2)*1.8,.01,-30+i*4,0x6b5c40,{ry:.08,k:0});
 put(scene,b,0,0);
 // 半圓拱機庫（開口朝向機體）
 const R=9.5,L=20,Z0=-6.5;b=new B();
 {const g=new T.CylinderGeometry(R,R,L,18,1,true,-PI/2,PI);g.rotateX(-PI/2);b.add(g,0x7c7a68,0,0,Z0-L/2,{k:6});b.add(flip(new T.CylinderGeometry(R-.15,R-.15,L,18,1,true,-PI/2,PI).rotateX(-PI/2)),0x4a473e,0,0,Z0-L/2,{k:6});
  for(let i=0;i<=6;i++){const z=Z0-i*L/6;for(let k=0;k<12;k++){const a1=k/12*PI,a2=(k+1)/12*PI;b.rod(Math.cos(a1)*(R+.08),Math.sin(a1)*(R+.08),z,Math.cos(a2)*(R+.08),Math.sin(a2)*(R+.08),z,.12,STEEL,{k:2})}}
  b.box(2*R,R,.3,0,R/2,Z0-L,0x5f5c50,{k:6});
  b.box(.5,.1,L,0,.06,Z0-L/2,0xd8c24a,{k:0}).box(2*R-1,.06,L,0,.01,Z0-L/2,0x6f6b5c,{k:6});
  // 機庫內：工作檯、吊車軌、備用零件
  b.box(1.2,R-.6,.4,-R+1.2,(R-.6)/2,Z0-L+1,STEEL,{k:2}).box(2*R-2,.5,.5,0,R-1.2,Z0-6,RUST,{k:0}).rod(0,R-1.4,Z0-6,0,R-4,Z0-6,.04,DK,{k:2}).box(.5,.4,.3,0,R-4.2,Z0-6,0xd8c24a,{k:0});
  b.box(3,1,1.2,-5.5,.5,Z0-L+2,0x6f6748,{k:5}).box(3,.1,1.4,-5.5,1.05,Z0-L+2,0x4a453c);
  b.cyl(.32,.36,5,5.5,.6,Z0-14,0x3b3833,{ax:'z',seg:10}).box(.6,.6,.6,5.5,.3,Z0-11.4,0x4a453c).box(.6,.6,.6,5.5,.3,Z0-16.6,0x4a453c);
  b.box(1.5,1.4,1.5,6,.7,Z0-4,0x6f6748,{ry:.3,k:5}).box(1,1,1,4.6,.5,Z0-3,0x8a7a50,{ry:-.2,k:5});}
 put(scene,b,0,0);
 // 整備架：四根立柱、頂樑、左側工作走道與梯子、吊鉤
 b=new B();
 for(const x of[-4.6,4.6])for(const z of[-3.4,-.4])b.box(.35,7.6,.35,x,3.8,z,STEEL,{k:2});
 b.box(9.6,.45,.45,0,7.6,-3.4,RUST,{k:0});b.box(.4,.4,3.4,-4.6,7.6,-1.9,RUST,{k:0}).box(.4,.4,3.4,4.6,7.6,-1.9,RUST,{k:0}).box(.45,.45,4.2,1.6,7.6,-1.3,RUST,{k:0});
 b.box(1.6,.15,3.4,-5.6,4.6,-1.9,0x6b6150,{k:2});for(let i=0;i<4;i++)b.rod(-6.4,4.6,-3.4+i,-6.4,5.6,-3.4+i,.04,0xd8c24a,{k:2});b.rod(-6.4,5.6,-3.4,-6.4,5.6,-.4,.05,0xd8c24a,{k:2});
 for(let i=0;i<9;i++)b.box(.5,.06,.08,-6.7,.4+i*.5,-.2,STEEL,{k:2});b.rod(-6.95,0,-.2,-6.95,4.7,-.2,.05,STEEL,{k:2}).rod(-6.45,0,-.2,-6.45,4.7,-.2,.05,STEEL,{k:2});
 b.rod(1.6,7.4,-1.3,1.6,5.6,-1.3,.04,DK,{k:2}).box(.5,.35,.35,1.6,5.4,-1.3,0xd8c24a,{k:0});
 put(scene,b,0,0);
 // 彈藥與補給：木箱堆、黃銅砲彈架、油桶
 const crate=(x,z,r,h=1)=>{const c=new B();c.box(1.2,.9*h,.9,0,.45*h,0,0x8a7a50,{k:5}).box(1.25,.08,.95,0,.9*h,0,0x6d5e3c,{k:5}).box(.06,.9*h,.95,-.3,.45*h,0,0x6d5e3c,{k:5}).box(.06,.9*h,.95,.3,.45*h,0,0x6d5e3c,{k:5}).box(.4,.2,.02,0,.5*h,.46,0xd8d2bd,{k:0});return put(scene,c,x,z,r)};
 [[8.5,4,.1],[9.8,4.2,-.05],[9.1,5.3,.3],[-9,6,.2],[-10.2,5.4,-.4]].forEach(p=>crate(...p));
 {const c=new B();c.box(1.25,.9,.95,0,1.35,0,0x8a7a50,{k:5});put(scene,c,9.15,4.1,.05)}
 b=new B();b.box(3.2,.12,1.2,0,.6,0,0x6d5e3c,{k:5}).box(3.2,.12,1.2,0,1.2,0,0x6d5e3c,{k:5});for(const x of[-1.5,1.5])b.box(.12,1.3,1.2,x,.65,0,0x6d5e3c,{k:5});
 for(let r=0;r<2;r++)for(let i=0;i<7;i++){b.cyl(.13,.13,1,-1.2+i*.4,.8+r*.6,0,BR,{ax:'z',seg:8,k:4}).cyl(.13,.04,.3,-1.2+i*.4,.8+r*.6,.62,0x9a6b3c,{ax:'z',seg:8,k:4});}
 put(scene,b,10.5,-1.5,-PI/2);
 b=new B();for(const[x,z,c]of[[0,0,RUST],[.75,.2,OL],[.3,.75,RUST],[-.6,.5,OL2],[1.2,1,0x9a4f3d]])b.cyl(.34,.34,1,x,.5,z,c,{seg:10,k:4}).cyl(.35,.35,.06,x,.3,z,DK,{seg:10}).cyl(.35,.35,.06,x,.75,z,DK,{seg:10});b.cyl(.34,.34,1,2.2,.34,.4,RUST,{ax:'x',seg:10,k:4});
 put(scene,b,-9.5,-1.5);
 // 補給卡車（帆布車斗）
 b=new B();b.box(2.3,.5,7,0,1,0,0x3b3833).box(2.4,1.9,2,0,2,2.6,0x5d6148,{k:1}).box(2.2,.8,.1,0,2.4,3.62,0x2a3036,{k:0}).box(2.5,2.2,4.6,0,2.4,-1.2,OL2,{tx:.92,k:5});
 for(const z of[2.6,-1.6,-3])for(const s of[-1,1])b.cyl(.55,.55,.4,s*1.15,.55,z,0x2a2826,{ax:'x',seg:12,k:2});b.box(2.2,.3,.3,0,.6,3.7,DK).box(.3,.25,.1,-.8,1.6,3.62,0xf3d98a,{k:3}).box(.3,.25,.1,.8,1.6,3.62,0xf3d98a,{k:3});
 put(scene,b,15,6,-.5);
 // 帳篷兩頂
 const tent=(x,z,r)=>{const t=new B();t.box(4,2.4,5.5,0,1.2,0,OL,{tx:.06,k:5}).box(.06,1.6,.9,0,.8,2.76,0x3a342c,{k:0}).rod(0,0,3.6,0,2.4,2.76,.04,DK,{k:2});return put(scene,t,x,z,r)};
 tent(-16,-6,.3);tent(-17,2,.1);
 // 沙包胸牆：連續弧形
 const bags=(cx,cz,r,a0,a1,h=3)=>{const s=new B();const n=Math.round((a1-a0)*r/.62);for(let k=0;k<h;k++)for(let i=0;i<=n;i++){const a=a0+(a1-a0)*(i+(k%2)*.5)/n,x=cx+Math.cos(a)*r,z=cz+Math.sin(a)*r;s.box(.6,.25,.38,x,.13+k*.24,z,SAND[(i+k)%3],{ry:-a-PI/2,k:0})}put(scene,s,0,0)};
 bags(0,0,19,.25,1.15);bags(0,0,19,1.95,2.9);bags(-13,10,3,0,PI*2,3);
 // 無線電塔、探照燈、風向袋
 b=new B();for(const[x,z]of[[-.8,-.8],[.8,-.8],[.8,.8],[-.8,.8]])b.rod(x,0,z,x*.25,13,z*.25,.07,STEEL,{k:2});for(let y=1.5;y<12;y+=2.2)b.rod(-.8+y*.045,y,-.8+y*.045,.8-y*.045,y+1.1,.8-y*.045,.04,STEEL,{k:2});b.box(.9,.5,.5,0,13.2,0,RUST,{k:0}).rod(0,13,0,0,16,0,.03,DK,{k:2}).cyl(.12,.12,.12,0,16.05,0,0xe7604a,{k:3});
 put(scene,b,-13,10);
 for(const[x,z,r]of[[12,-7,-.6],[-12,-7,.6],[-15,13,PI*.8]]){const f=new B();f.rod(0,0,0,0,6,0,.1,STEEL,{k:2}).box(1.4,.2,.2,0,6,0,DK).box(.5,.4,.3,-.4,6.3,.1,0x3b3833).box(.5,.4,.3,.4,6.3,.1,0x3b3833).box(.4,.3,.05,-.4,6.3,.27,0xf3d98a,{k:3}).box(.4,.3,.05,.4,6.3,.27,0xf3d98a,{k:3});put(scene,f,x,z,r)}
 b=new B();b.rod(0,0,0,0,5,0,.05,STEEL,{k:2}).cyl(.35,.12,1.8,.9,4.8,0,0xd8643c,{ax:'x',seg:8,k:0});put(scene,b,18,-12,.8);
 // 備用主砲管與腿部零件放在支架上
 b=new B();for(const x of[-1.6,1.6])b.box(.2,.9,1,x,.45,0,0x6d5e3c,{k:5});b.cyl(.22,.26,5,0,1.05,0,0x3b3833,{ax:'x',seg:10,k:2}).cyl(.34,.34,.6,2.3,1.05,0,0x4a453c,{ax:'x',seg:10});
 put(scene,b,-6.5,7.5,.2);
 // 遠方山脊與林線（地平線）
 b=new B();const rk=[0x6b5a52,0x77645a,0x5f5450];for(let i=0;i<16;i++){const a=-PI*.95+i/15*PI*1.9,r=80+(i%3)*10,s=12+(i*7%5)*4;const g=new T.IcosahedronGeometry(s,0);g.scale(1.6,.55,1);b.add(g,rk[i%3],Math.sin(a)*r,s*.12,-Math.cos(a)*r,{ry:i,k:6})}
 for(let i=0;i<40;i++){const a=-PI*.9+i/39*PI*1.8,r=48+(i*13%7);b.cyl(0,.9,3.4,Math.sin(a)*r,1.7,-Math.cos(a)*r,0x4f5a3e,{seg:5,k:5}).rod(Math.sin(a)*r,0,-Math.cos(a)*r,Math.sin(a)*r,.6,-Math.cos(a)*r,.12,0x4f4336,{k:5})}
 put(scene,b,0,0);
}

// 運輸機（機首朝 +z）：高翼四發、尾部跳板放下
// 空投運輸機：Blender 模型（plane.py），1/5 比例建模、放大 5 倍；四具螺旋槳依時間轉動
export function transport(scene){const g=new T.Group(),C=PAL.air,body=blMesh('x_plane',C),pr=[];g.add(body);
 for(const x of[-2.3,-1.15,1.15,2.3]){const p=blMesh('x_prop',C);p.position.set(x,.42+Math.abs(x)*.025,1.05);g.add(p);pr.push(p)}
 body.onBeforeRender=()=>{const t=performance.now()*.031;pr.forEach((p,i)=>p.rotation.z=t+i*1.3)};
 g.scale.setScalar(5);scene.add(g);return g}

// 一具降落傘：原點在吊帶匯合點，傘面在上方
export function chute(scene,r=5.2,L=10){const b=new B();
 for(let k=0;k<8;k++){const g=new T.SphereGeometry(r,3,5,k*PI/4,PI/4,0,PI*.42);g.translate(0,L-r*Math.cos(PI*.42),0);b.add(g,k%2?0xc9b98a:0x9a8a5c,0,0,0,{k:5,id:40+k});b.add(flip(new T.SphereGeometry(r*.98,3,5,k*PI/4,PI/4,0,PI*.42).translate(0,L-r*Math.cos(PI*.42),0)),k%2?0x8f8159:0x6e6342,0,0,0,{k:5,id:40+k})}
 const rr=r*Math.sin(PI*.42),yr=L;for(let k=0;k<8;k++){const a=k*PI/4;b.rod(0,0,0,Math.cos(a)*rr,yr,Math.sin(a)*rr,.03,0x3b3833,{k:2})}
 const m=b.mesh(mat());scene.add(m);return m}

// 支援指令・雙發中型戰術轟炸機（歷史原型：B-25 米契爾式，1/5 比例烘焙、放大 5 倍）
export function bomberPlane(scene){const g=new T.Group(),C=PAL.air,body=blMesh('xb_hull',C),pr=[];g.add(body);
 for(const x of[-.88,.88]){const p=blMesh('xb_prop',C);p.position.set(x,.07,.96);g.add(p);pr.push(p)}
 body.onBeforeRender=()=>{const t=performance.now()*.034;pr.forEach((p,i)=>p.rotation.z=t+i*1.7)};
 g.scale.setScalar(5);scene.add(g);return g}

// 支援指令・單發高空照相偵察機（歷史原型：F-6D 野馬偵察型，1/5 比例烘焙、放大 5 倍）
export function reconPlane(scene){const g=new T.Group(),C=PAL.air,body=blMesh('xr_hull',C),pr=blMesh('xr_prop',C);g.add(body);
 pr.position.set(0,0,1.20);g.add(pr);
 body.onBeforeRender=()=>{pr.rotation.z=performance.now()*.038};
 g.scale.setScalar(5);scene.add(g);return g}

// 支援指令・獨立 500 磅航空炸彈（投彈時實際從機腹彈艙落下，1/2 比例烘焙、放大 2 倍）
export function dropBomb(scene){const m=blMesh('xb_bomb',PAL.air);m.scale.setScalar(2);scene.add(m);return m}

// 支援指令・空投物資托盤與降落傘（獨立模型 sup_crate.py，1/2 比例烘焙、放大 2 倍）
export function supplyCrate(scene){const g=new T.Group(),C=PAL.air,crate=blMesh('xc_crate',C),ch=blMesh('xc_chute',C);
 ch.position.set(0,.88,0);g.add(crate,ch);
 g.scale.setScalar(2);scene.add(g);return {mesh:g,chute:ch}}

