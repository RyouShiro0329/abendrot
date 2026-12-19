/* 背景音樂：標題與基地循環 base-home，出擊循環 combat。檔案在 bgm/，由網頁以相對路徑串流載入，不塞進單檔 HTML。 */
const SRC={base:'bgm/base-home.ogg',combat:'bgm/combat.ogg',win:'bgm/victory-return.ogg'};
const FADE=1.35;

export function bgmSys(){
 let AC=null,unlocked=false,want='base',mus=1,master=1,sfxOn=true,tick=0,last=0;
 const voices={};let winEl=null,winGain=null,winWired=false;

 const bgmOut=()=>AC&&AC.bgm?AC.bgm:AC&&AC.out?AC.out:AC&&AC.destination;
 const sfxOut=()=>AC&&AC.out?AC.out:AC&&AC.destination;

 function apply(v){
  const g=Math.max(0,v.g);
  if(v.gain)v.gain.gain.value=g;
  else v.el.volume=Math.min(1,g*mus*master);
 }
 function wire(v){
  if(!AC||v.src)return;
  try{v.src=AC.createMediaElementSource(v.el);v.gain=AC.createGain();v.gain.gain.value=0;v.src.connect(v.gain).connect(bgmOut());v.el.volume=1}catch(e){v.src=null;v.gain=null}
 }
 function voice(key){
  if(voices[key]){wire(voices[key]);return voices[key]}
  const el=new Audio(SRC[key]);el.loop=key!='win';el.preload='auto';el.playsInline=true;
  const v=voices[key]={el,src:null,gain:null,g:0,target:0};wire(v);return v;
 }
 function play(el){const p=el.play();if(p&&p.catch)p.catch(()=>{})}
 function pauseSoon(v,ms){setTimeout(()=>{if(v.target<=0&&v.g<=0.02)try{v.el.pause()}catch(e){}},ms)}

 function stepFade(dt){
  for(const k of['base','combat']){const v=voices[k];if(!v)continue;
   if(Math.abs(v.g-v.target)>0.001){const d=Math.sign(v.target-v.g);v.g+=d*dt/FADE;if(d>0&&v.g>v.target||d<0&&v.g<v.target)v.g=v.target;apply(v)}
   else if(v.g!==v.target){v.g=v.target;apply(v)}
   if(v.target<=0&&v.g<=0.02&&!v.el.paused){try{v.el.pause()}catch(e){}}
  }
 }
 function loop(t){tick=requestAnimationFrame(loop);const dt=Math.min(.05,(t-last)/1000||.016);last=t;if(!document.hidden)stepFade(dt)}
 function ensureTick(){if(!tick){last=performance.now();tick=requestAnimationFrame(loop)}}

 function setWant(next){
  const switched=next!==want;
  want=next;ensureTick();
  if(next=='base'||next=='combat'){
   const v=voice(next);
   // 同一首已在播或正在載入時不重頭；只有從另一首／淡出切過來才從頭。
   if(switched&&next=='combat')try{v.el.currentTime=0}catch(e){}
   v.target=1;apply(v);if(unlocked)play(v.el);
   for(const k of['base','combat'])if(k!=next&&voices[k]){voices[k].target=0;pauseSoon(voices[k],FADE*1000+80)}
  }else{
   for(const k of['base','combat'])if(voices[k]){voices[k].target=0;pauseSoon(voices[k],FADE*1000+80)}
  }
 }

 function wireWin(){
  if(!winEl){winEl=new Audio(SRC.win);winEl.preload='auto';winEl.playsInline=true;winEl.loop=false}
  if(!AC||winWired)return;
  try{const src=AC.createMediaElementSource(winEl);winGain=AC.createGain();winGain.gain.value=sfxOn?1:0;src.connect(winGain).connect(sfxOut());winEl.volume=1;winWired=true}catch(e){winWired=false}
 }

 return{
  attach(ac){
   AC=ac;
   if(!AC.bgm){AC.bgm=AC.createGain();AC.bgm.gain.value=mus;AC.bgm.connect(AC.out||AC.destination)}
   for(const k in voices)wire(voices[k]);
   wireWin();
  },
  setMix(m,vol,snd){
   mus=m==null?1:+m;master=vol==null?1:+vol;sfxOn=!!snd;
   if(AC&&AC.bgm)AC.bgm.gain.value=mus;
   for(const k in voices)apply(voices[k]);
   if(winGain)winGain.gain.value=sfxOn?1:0;
   else if(winEl)winEl.volume=sfxOn?master:0;
  },
  unlock(){
   unlocked=true;
   if(AC&&AC.state=='suspended')AC.resume().catch(()=>{});
   setWant(want);
  },
  onHide(hid){
   if(hid){for(const k of['base','combat'])if(voices[k]&&!voices[k].el.paused)try{voices[k].el.pause()}catch(e){}if(winEl&&!winEl.paused)try{winEl.pause()}catch(e){}}
   else if(unlocked){if(AC&&AC.state=='suspended')AC.resume().catch(()=>{});setWant(want)}
  },
  toBase(){if(want=='base'&&voices.base&&voices.base.target==1&&(!unlocked||!voices.base.el.paused))return;setWant('base')},
  toCombat(){if(want=='combat'&&voices.combat&&voices.combat.target==1&&(!unlocked||!voices.combat.el.paused))return;setWant('combat')},
  fadeOut(){setWant('none')},
  playWin(){
   if(!unlocked||!sfxOn)return;
   wireWin();
   try{winEl.currentTime=0}catch(e){}
   if(winGain)winGain.gain.value=1;
   else winEl.volume=master;
   play(winEl);
  },
  state(){
   const pack=k=>{const v=voices[k];return v?{t:+v.el.currentTime.toFixed(3),paused:v.el.paused,g:+v.g.toFixed(3),target:v.target,src:v.el.currentSrc||v.el.src}:null};
   return{want,unlocked,mus,master,base:pack('base'),combat:pack('combat'),win:winEl?{t:+winEl.currentTime.toFixed(3),paused:winEl.paused}:null};
  }
 };
}
