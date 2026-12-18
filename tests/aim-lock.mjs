// 鎖定（主人 2026-12-18：自動鎖定保留為預設、要能解除；鎖定換視角要平滑）、精簡戰場提示、解除自由瞄準平滑過渡
import puppeteer from 'puppeteer-core';
const b=await puppeteer.launch({executablePath:process.env.CHROME||'/usr/bin/google-chrome',args:['--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
await p.setViewport({width:800,height:360,isMobile:true,hasTouch:true,deviceScaleFactor:1});
await p.goto(new URL('../abendrot-game/dev.html',import.meta.url).href);await p.evaluate(()=>localStorage.clear());await p.reload();await new Promise(r=>setTimeout(r,2500));
const ev=s=>p.evaluate(new Function(s));const out=[];const ok=(n,c)=>{out.push((c?'ok ':'FAIL ')+n);if(!c)errs.push('fail '+n)};
await ev(`const M=g.foes.filter(f=>f.mobile&&f.kind!='z')[0];window.M=M;g.P.grace=0;g.P.pos.set(M.pos.x-20,0,M.pos.z-20);g.alert(M);g.step(60)`);
ok('預設：交戰中自動鎖定',await ev(`return !!g.foe&&g.alock`));
ok('鎖定鍵文字＝解除鎖定',await ev(`return document.querySelector('#nt').textContent=='解除鎖定'`));
await ev(`document.querySelector('#nt').click();g.step(60)`);
ok('按解除後不再被自動抓回',await ev(`return !g.foe&&!g.alock`));
ok('鎖定鍵文字＝鎖定',await ev(`return document.querySelector('#nt').textContent=='鎖定'`));
await ev(`document.querySelector('#nt').click();g.step(2)`);
ok('再按一次鎖定，立刻有目標',await ev(`return !!g.foe&&g.foe.alive&&g.alock`));
// 主人 2026-12-18：鎖定不准扯鏡頭 → 鎖定背後的目標，鏡頭方向不變
const sm=await ev(`const P=g.P,F=g.foes.filter(X=>X.alive&&X.root.visible&&X.pos.distanceTo(P.pos)<60);F.sort((a,b)=>Math.abs(Math.atan2(b.pos.x-P.pos.x,b.pos.z-P.pos.z)-g.cyaw)-Math.abs(Math.atan2(a.pos.x-P.pos.x,a.pos.z-P.pos.z)-g.cyaw));g.foe=F[0];let y=g.cyaw,d=[];for(let i=0;i<60;i++){g.step(1);let dd=g.cyaw-y;dd=Math.atan2(Math.sin(dd),Math.cos(dd));d.push(Math.abs(dd));y=g.cyaw}return [d[0],Math.max(...d)]`);
ok('鎖定背後的目標鏡頭不跟著轉（最多一格 '+sm[1].toFixed(4)+' 弧度）',sm[1]<1e-6);
ok('鎖定的目標在畫面外時準星停在邊緣',await ev(`g.step(1);const r=document.querySelector('#ret');return !r.hidden&&r.classList.contains('off')`));
await ev(`window.F=g.foe;for(const k in F.parts){F.parts[k].hp=1}g.brkM(F,'hull');g.step(150)`);
ok('自動鎖定：目標被擊毀後換下一個或沒有目標',await ev(`return !F.alive&&g.foe!==F`));
await ev(`document.querySelector('#nt').click();g.step(2);const X=g.foes.find(X=>X.alive&&X.root.visible);g.foe=X;window.F=X;for(const k in X.parts){X.parts[k].hp=1}g.brkM(X,'hull');g.step(150)`);
ok('手動點選的目標被擊毀後解除、不跳到別的敵人',await ev(`return !F.alive&&!g.foe`));
await ev(`for(const e of document.querySelectorAll('#lab b'))e.remove();g.say('砲擊落點','r');g.say('砲兵裝填','y');g.say('發現目標','r');g.say('擊毀','r k');g.say('跳彈','');g.say('-88','')`);
const labs=await ev(`return [...document.querySelectorAll('#lab b')].map(e=>e.textContent).join(',')`);
ok('只留擊毀、跳彈、傷害數字：'+labs,labs=='擊毀,跳彈,-88');
await ev(`const e=document.querySelector('#pcm');e.textContent='';g.shout('巡邏隊發現你');g.shout('喪鐘砲兵陣地砲擊　還有 2 門砲')`);
ok('敵人動向的橫幅不顯示',await ev(`return document.querySelector('#pcm').textContent==''`));
await ev(`g.shout('敵機擊毀　彈藥殉爆')`);
ok('擊毀橫幅照常',await ev(`return document.querySelector('#pcm').textContent.includes('擊毀')`));
// 解除自由瞄準：俯角回到進入前、鏡頭平滑過渡（不瞬間跳成鳥瞰）
await ev(`g.foe=null;g.pitchO=-.3;g.step(30);g.setFree(true);g.step(30)`);
const jump=await ev(`const c=g.cam(),p=c.position.clone();g.setFree(false);g.step(1);return c.position.distanceTo(p)`);
ok('解除自由瞄準第一格鏡頭只移動 '+jump.toFixed(2)+' 公尺',jump<3);
ok('俯角回到進入自由瞄準前',await ev(`g.step(40);return Math.abs(g.pitchO+.3)<1e-6`));
console.log(out.join('\n'));console.log(errs);await b.close();
