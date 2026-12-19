import puppeteer from 'puppeteer-core';
// 搶灘：主人 2026-12-19「最一開始登陸的地方有一段完全沒有敵人純走路……怎麼會沒有搶灘登陸時的感覺」。
// 三個登陸點各自搶灘，無敵機甲從低潮線直直往卵石堤走，記錄：上岸後第一次受傷要幾秒、走過潮間帶時各來源打中你的傷害（DST）、走到卵石堤後的累計傷害。參數 off＝把灘頭預先標定火力關掉當對照組。截圖 /tmp/beach
import fs from 'fs';fs.mkdirSync('/tmp/beach',{recursive:true});
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await new Promise(r=>setTimeout(r,2500));
const OFF=process.argv[2]=='off';const out=[];
for(const dz of [0,1,2]){
 const r=await p.evaluate(async(dz,OFF)=>{g.hq();g.step(2);g.map('l1n');g.step(2);g.sortie(0,dz);g.BF.st={mg:0,mo:0};const nC=1+g.landS.cs.length;let i=0;while(g.landS&&i++<900)g.step(1);
  if(OFF)g.bfOff=1;else g.bfOff=0;
  const s=g.L1s(),X=g.P.pos.x,heal=()=>{for(const k in g.P.parts){const q=g.P.parts[k];if(!q.alive&&q.kind!='leg')continue;q.hp=q.max}g.P.alive=true};
  const D0={...g.DST},snap=()=>{const d={};for(const k in g.DST){const n=g.DST[k]-(D0[k]||0);if(n>.5)d[k]=Math.round(n)}return d};
  let t=0,first=-1,tide=null,dmg=0,mid=null;const shore=g.MAP.shore(X);
  while(t<30*75){const u=g.P.pos.z-shore;g.setCy(0);g.inp.x=0;g.inp.y=u<150?1:0;let h0=0;for(const k in g.P.parts)h0+=g.P.parts[k].hp;g.step(1/30);let h1=0;for(const k in g.P.parts)h1+=g.P.parts[k].hp;dmg+=Math.max(0,h0-h1);heal();t++;
   if(first<0&&Object.keys(snap()).length)first=t/30;
   if(!mid&&u>60)mid=g.draw();if(!tide&&u>137){tide={t:(t/30).toFixed(1),src:snap()}}
   if(u>=150&&t>30*60)break}
  g.inp.y=0;g.draw();return{mid,bf:{...g.BF.st},nC,first,tide,end:snap(),dmg:Math.round(dmg),z:g.P.pos.z.toFixed(0),sh:shore.toFixed(0)}},dz,OFF);
 fs.writeFileSync(`/tmp/beach/dz${dz}${OFF?'_off':''}.png`,Buffer.from(r.mid.split(',')[1],'base64'));delete r.mid;
 console.log('登陸點',dz,JSON.stringify(r));out.push(r)}
console.log(errs);await b.close();
