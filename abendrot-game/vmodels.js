// 模型檢視頁的模型清單：每個新單位一筆。build(root,add,PAL) 回傳
// {M:部位網格, INFO:[[鍵,名稱,說明]], grp:{roof:[鍵],earth:[鍵],cas:[鍵]}（可拿掉的群組，沒有就不顯示按鈕）, inside:[點了要拿掉屋頂的鍵], tgt:[x,y,z], dist, anim(t)}
import * as T from 'three';
// 托布魯克坑三型共用的坑體、頂板、地面、電力
function tbPit(add,PAL,M){for(const k of['pit','top','earth'])M[k]=add('tb_'+k,PAL.conc);M.pow=add('tb_pow',PAL.slate)}
const TBI=[['pit','坑體（58c 型）','整個坑體埋在地下，頂面和地面齊平，從外面只看得到一個直徑 1.1 公尺的圓口：目標很小。後面一條有台階的斜坑道下到坑門，接交通壕；左邊是彈藥龕。'],
 ['top','頂板與圓口','圓口有鋼緣。可以用上方「拿掉屋頂」鍵看坑內。'],
 ['pow','電力：電纜、蓄電池、控制箱','坑太小放不下發電機：電纜從交通壕的接線盒拉進坑裡，先接到三顆蓄電池，再接控制箱（大腦）。電纜被炸斷時，蓄電池還能撐一陣子。【弱點】坑道裡的接線盒與電纜。'],
 ['earth','地面與坑道','坑道兩側用木板護牆，坑口前堆偽裝草皮。']];

function fh(root,add,PAL,p,o,info,mn,md){
 const M={};M.pit=add(p+'_pit',PAL.conc);const car=new T.Group();root.add(car);M.car=add(p+'_car',PAL.slate,car);
 const gun=new T.Group();gun.position.set(0,o.gy,0);car.add(gun);M.gun=add(p+'_gun',PAL.slate,gun);M.mag=add(p+'_mag',PAL.slate,car);
 const ram=new T.Group();ram.position.set(...o.ram);car.add(ram);M.ram=add(p+'_ram',PAL.slate,ram);
 let cr=null;if(o.crane){cr=new T.Group();cr.position.set(...o.crane);car.add(cr);M.crane=add(p+'_crane',PAL.slate,cr)}
 const sm=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};
 return {M,tgt:o.tgt,dist:o.dist,inside:[],
  anim:t=>{const c=t%9;car.rotation.y=Math.sin(t*.12)*.8;
   const el=sm(3,4.5,c)-sm(6.5,8,c);gun.rotation.x=-.7*el;gun.position.z=c>5&&c<5.6?-(1-(c-5)/.6)*.15:0;
   ram.rotation.y=Math.PI/2*(1-sm(0,1,c)+sm(1.8,2.8,c));
   if(cr)cr.rotation.y=Math.sin(c*.7)*.9},
  INFO:[...info,['mag',mn,md]]}}
export const MODELS=[
{id:'c677',n:'R677 側射砲廓＋8.8 公分 PaK 43/41',build(root,add,PAL){
 const CON=PAL.conc,GUN=PAL.slate,M={};
 for(const k of['shell','roof','earth','exh'])M[k]=add('c677_'+k,CON);
 for(const k of['gen','mag','ctl','peri'])M[k]=add('c677_'+k,GUN);
 const car=new T.Group();root.add(car);M.car=add('c677_car',GUN,car);
 const gunG=new T.Group();gunG.position.set(0,.65,.1);car.add(gunG);M.gun=add('c677_gun',GUN,gunG);
 return {M,tgt:[0,1.6,-1.5],dist:38,grp:{roof:['roof','exh'],earth:['earth'],cas:['shell','roof','exh','earth']},inside:['gen','mag','ctl','car','gun'],
  anim:t=>{car.rotation.y=Math.sin(t*.5)*.49;gunG.rotation.x=-(.12+.1*Math.sin(t*.37))},
  INFO:[
 ['shell','砲廓本體（R677）','2 公尺鋼筋混凝土。射口做成階梯狀往外變寬，給砲 56° 的射界；左側翼牆往前伸，擋住從海上打來的直射，所以只能沿著海灘側射。後面有鋼門和擋爆短牆。'],
 ['roof','屋頂','2 公尺厚的頂板，上面有觀測鏡、排氣管、進氣口。可以用上方「拿掉屋頂」鍵看內部。'],
 ['car','砲架與自動裝填','PaK 43/41 原本的開腳砲架，輪子拆掉只剩輪轂。砲手座位和手輪都拆了：左邊換成方向伺服馬達＋齒輪箱，小齒輪咬著地板上的弧軌；右邊是高低伺服。砲閂右後方是彈盤與擺臂，後面一支長液壓缸是推彈器；砲閂下方的滑槽把彈殼送進收殼籃。【弱點】推彈器、伺服馬達。'],
 ['gun','砲身','8.8 公分 L/71 長砲管、雙孔砲口制退器、半自動橫楔式砲閂（開火後自己退殼，原本就是這樣）。拉火繩換成砲閂右側的電擊發盒。'],
 ['mag','彈藥室與輸送槽','後室右半是三層彈架。鏈條輸送槽從彈架沿地板穿過隔牆門，送到砲架中央的直立升降井，再頂上彈盤。升降井在旋轉中心，砲怎麼轉都接得到彈。【弱點】輸送槽斷了，只剩彈盤上那一發。'],
 ['gen','柴油發電機組','後室左半：六缸柴油引擎、飛輪、發電機、散熱器、燃油桶。所有伺服、推彈器油壓泵、控制櫃都靠它供電。排氣管穿過屋頂。【弱點】打掉發電機（或屋頂排氣管），砲停在原本方向，只能打蓄壓器裡剩下的幾發。'],
 ['exh','排氣管與進氣口','屋頂上唯一看得到的動力痕跡：排氣管會冒煙，旁邊是發電機室的蘑菇形進氣口。從後方或上方打得到。'],
 ['ctl','控制櫃（大腦）與蓄壓器','砲室右後角的裝甲控制櫃：真空管與繼電器的控制電路，有散熱百葉。收觀測鏡與外部觀測所的座標，驅動伺服、推彈器、擊發。旁邊兩支高壓瓶是液壓蓄壓器。電纜分別接到發電機、砲架中心、牆上電纜架。【弱點】打掉控制櫃整門停擺。'],
 ['peri','觀測鏡（AI 的眼睛）','從屋頂伸出的潛望式觀測鏡，紅色鏡片朝射口方向；另一個紅色鏡片是砲架上的瞄準鏡。這是全模型唯二的紅眼。【弱點】打掉觀測鏡，散布變大，只能靠外部觀測所。'],
 ['earth','覆土','兩側與後面堆土，只留射口和翼牆，海上看不到射口。']]}}},
{id:'h669',n:'H669 野砲砲廓＋7.5 公分 FK 235(b)',build(root,add,PAL){
 const CON=PAL.conc,GUN=PAL.air,M={};
 for(const k of['shell','roof','earth','annex','aroof'])M[k]=add('h669_'+k,CON);
 for(const k of['exh','gen','ctl','mag','peri','floor'])M[k]=add('h669_'+k,GUN);
 const car=new T.Group();root.add(car);M.car=add('h669_car',GUN,car);
 const drum=new T.Group();drum.position.set(-.235,.56,-.525);car.add(drum);M.drum=add('h669_drum',GUN,drum);
 const gunG=new T.Group();gunG.position.set(0,.475,-.075);car.add(gunG);M.gun=add('h669_gun',GUN,gunG);
 return {M,tgt:[0,1.4,-1],dist:34,grp:{roof:['roof','aroof'],earth:['earth'],cas:['shell','roof','earth','annex','aroof','exh']},inside:['car','drum','gun','mag','ctl','gen'],
  anim:t=>{car.rotation.y=Math.sin(t*.4)*.5;gunG.rotation.x=-(.06+.05*Math.sin(t*.6));drum.rotation.z=Math.floor(t/2)*Math.PI/3},
  INFO:[
 ['shell','砲廓本體（H669）','2 公尺鋼筋混凝土的野砲砲廓，比 R677 小。射口階梯式往外變寬，射界 60°；左側翼牆朝海，擋住海上直射，只能沿海灘側射。原本後牆有一個運砲進出的大口，AI 用鋼門封成小門。'],
 ['roof','屋頂','頂板與觀測鏡孔。拿掉看內部。'],
 ['car','砲架與方向機構','擄獲的比利時 7.5 公分野砲原本只能左右轉幾度，靠人抬砲尾換方向。AI 拆掉車輪，把車軸架在地板中央的樞軸座上；砲尾駐鋤換成「尾輪台車」，台車上的伺服馬達用小齒輪咬著地板弧軌，把整門砲左右推，射界 ±30°。台車旁邊是高低伺服（原本的搖手輪位置）、防盾左上的紅色瞄準鏡、砲閂下的退殼滑槽與收殼箱。【弱點】尾輪台車的馬達：打壞就固定在原方向。'],
 ['drum','六發旋轉彈鼓','裝在砲架左側，每次轉 60° 送一發到擺臂，擺臂再把彈放上砲尾托盤。一鼓只有 6 發，打完砲要回到正中，讓天花板的單軌吊車從鼓頂漏斗補彈，這段時間砲不能轉也不能開火（遊戲裡的「換彈空檔」）。【弱點】彈鼓。'],
 ['gun','砲身與開閂臂','L/30 舊式野砲，砲閂原本要人扳把手開關。AI 在右側裝一組四連桿「開閂臂」：液壓缸推連桿，夾住原本的開閂把手開閂、退殼，托盤上的短推彈器推彈入膛，再關閂，一循環約 6 秒，比 88 慢。左側是電擊發器。整組托盤、推彈器跟著砲身俯仰，所以每發都要回到裝填角度。【弱點】開閂臂：壞了只能很慢地單發。'],
 ['floor','地板樞軸與弧軌','地板中央的樞軸座（含電纜滑環）和半徑 3 公尺的雙軌弧軌、齒條，給尾輪台車推砲用。'],
 ['mag','彈架與單軌吊車','左牆三層彈架。天花板一支工字樑單軌，吊車用夾爪一發一發把彈吊到彈鼓上方。【弱點】吊車：打掉後彈鼓打完就沒彈了。'],
 ['ctl','控制櫃（大腦）與蓄壓器','右後角的裝甲控制櫃，真空管與繼電器電路，收觀測鏡與外部觀測所的座標，驅動伺服、開閂臂、推彈器與擊發。旁邊兩支蓄壓器供液壓。電纜經過地板中央的滑環接到會轉的砲架。【弱點】打掉控制櫃整門停擺。'],
 ['annex','發電機附屋','原本的 H669 沒有發電機室，AI 在右後方（陸側）用薄殼混凝土加蓋了一間，只有 0.4 公尺厚，有散熱百葉與側門。比砲廓本體好打得多。'],
 ['aroof','附屋屋頂','附屋的薄頂板，上面是排氣管。'],
 ['gen','柴油發電機組','四缸柴油引擎、飛輪、發電機、散熱器、燃油桶，電纜穿過砲廓右牆送電。【弱點】打掉發電機：伺服、開閂臂都停，只剩蓄壓器裡的幾發。'],
 ['exh','排氣管','附屋屋頂的排氣管，會冒煙，從後方遠遠就看得到：這是找到發電機的線索。'],
 ['peri','觀測鏡（AI 的眼睛）','從屋頂伸出的潛望式觀測鏡，紅色鏡片朝射界方向；另一個紅眼是砲上的瞄準鏡。【弱點】打掉觀測鏡，散布變大，只能靠外部觀測所。'],
 ['earth','覆土','左側與後面堆土，右後方讓給發電機附屋。']]}}},
{id:'r667',n:'R667 小砲廓＋5 公分 KwK L/42',build(root,add,PAL){
 const CON=PAL.conc,GUN=PAL.slate,M={};
 for(const k of['shell','roof','earth'])M[k]=add('r667_'+k,CON);
 for(const k of['rf','gen','mag','ctl'])M[k]=add('r667_'+k,GUN);
 const car=new T.Group();root.add(car);M.car=add('r667_car',GUN,car);
 const gunG=new T.Group();gunG.position.set(0,.6,0);car.add(gunG);M.gun=add('r667_gun',GUN,gunG);
 return {M,tgt:[0,1.2,-2.5],dist:30,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['car','gun','mag','ctl'],
  anim:t=>{car.rotation.y=Math.sin(t*.55)*.5;gunG.rotation.x=-(.05+.06*Math.sin(t*.8))},
  INFO:[
 ['shell','砲廓本體（R667）','最小型的砲廓，2 公尺混凝土，砲室只有 3.4 公尺見方。射口階梯式往外變寬，射界 60°，守谷口的反戰車牆缺口。左後是彈藥間，右後是通往後門的窄通道。'],
 ['roof','屋頂','頂板，中央是輸送槽旋轉接頭的頂蓋，左後方是測距儀座。'],
 ['car','砲座與待發彈槽','三號戰車的 5 公分砲整組搬來，架在錐形砲座上。原本的方向手輪換成伺服馬達咬住齒環，高低也是伺服。砲閂右側是五發待發彈槽，推彈爪把彈推入膛；彈槽上方接一段跟著砲轉的活動輸送槽。下面的帆布收殼袋是戰車原本就有的。【弱點】待發彈槽：輸送槽斷了只剩這五發。'],
 ['gun','砲身','KwK L/42，戰車砲本來就有半自動立楔砲閂（開火後自己退殼開閂）和電擊發，是最容易改的一門，約 3 秒一發。砲閂後面的擋框是防後座傷人的護框，原本保護車長，現在保護推彈爪。'],
 ['mag','循環彈庫與輸送槽','彈藥間裡一具直立的鏈式循環彈庫：兩條鏈條像電梯一樣轉，每格夾一發彈。最上面那發滑進天花板的輸送槽，經過砲座正上方的旋轉接頭（砲怎麼轉都接得上）垂到待發彈槽。【弱點】輸送槽或彈庫馬達：斷了只剩五發待發彈。'],
 ['ctl','控制櫃（大腦）','右前角的裝甲控制櫃與液壓蓄壓器。電纜分三路：地板接砲座中央的滑環、天花板接測距儀、後門通道接外面的發電機。【弱點】打掉就整門停擺。'],
 ['rf','測距儀（AI 的眼睛）','屋頂一具小型立體測距儀，半圓形裝甲罩擋正面，兩端紅色鏡片。它量距離、找目標，再把座標送給控制櫃。【弱點】打掉測距儀，只能靠外部觀測所，準度下降。'],
 ['gen','發電機箱（外面）','砲廓太小放不下發電機，AI 把柴油發電機裝在鋼板箱裡，放在後方 5 公尺的沙包圍牆內；側面百葉散熱、前面散熱器、排氣管冒煙，兩桶燃油在旁邊。電纜沿淺溝接到後門。【弱點】箱子只是薄鋼板，比打砲廓容易得多：打掉就停電。'],
 ['earth','覆土','三面堆土，後門與後方的發電機箱露在外面。']]}}},
{id:'tbmg',n:'托布魯克坑（甲）雙聯 MG 42',build(root,add,PAL){
 const M={};tbPit(add,PAL,M);M.mgf=add('tb_mgf',PAL.slate);const g=new T.Group();root.add(g);M.mg=add('tb_mg',PAL.slate,g);
 return {M,tgt:[0,-.4,-1],dist:13,grp:{roof:['top'],earth:['earth'],cas:['pit','top','earth']},inside:['mg','mgf','pow'],
  anim:t=>{g.rotation.y=Math.sin(t*.7)*1.6},
  INFO:[['mg','雙聯 MG 42 與旋轉柱','MG 42 射速很快，槍管打一兩百發就要換，以前是副射手換。AI 沒人換槍管，所以裝兩挺上下並排：一挺打、另一挺散熱，輪流射擊，火力不斷。兩挺都架在一根從坑底升上來的旋轉柱上，柱底是大彈藥箱，兩條帆布軟式供彈槽沿著柱子往上送彈鏈；扳機換成電磁扳機。槍架旁一支小觀測鏡，紅色鏡片。【弱點】機槍本體、觀測鏡（打掉後只能朝最後的方向盲射）。'],
  ['mgf','環形軌道與柱底齒環','圓口內一圈環形軌道（原本給人推槍架轉的），現在只當穩定用的滾輪軌。真正的轉向在坑底：伺服馬達咬住柱底的齒環，360° 轉。'],...TBI]}}},
{id:'tbmo',n:'托布魯克坑（乙）5 公分迫擊砲',build(root,add,PAL){
 const M={};tbPit(add,PAL,M);M.mof=add('tb_mof',PAL.slate);const g=new T.Group();root.add(g);M.mo=add('tb_mo',PAL.slate,g);
 const arm=new T.Group();arm.position.set(-.07,.15,-.01);g.add(arm);M.moarm=add('tb_moarm',PAL.slate,arm);arm.rotation.y=.69;
 return {M,tgt:[0,-.3,-.8],dist:12,grp:{roof:['top'],earth:['earth'],cas:['pit','top','earth']},inside:['mo','moarm','mof','pow'],
  anim:t=>{g.rotation.y=Math.sin(t*.25)*1.2;const c=(t%4)/4,k=c<.5?c*2:2-c*2;arm.rotation.y=.69-3.17*(k*k*(3-2*k))},
  INFO:[['mo','迫擊砲與彈鼓','5 公分 GrW 36 輕迫擊砲裝在坑底轉盤上，360° 轉，高低用小伺服馬達。前裝迫擊砲原本要人把彈丟進砲口，AI 在旁邊放一個 12 發的直立彈鼓，每次轉一格。【弱點】彈鼓。'],
  ['moarm','投彈臂','立柱頂上一支會擺的臂，末端垂著夾爪：轉到彈鼓夾一發，擺 180° 到砲口上方放開，彈滑進砲管發射。擺臂在坑口擺動，從外面看得到，這就是開火預警。【弱點】打掉投彈臂就停火。'],
  ['mof','轉盤座與彈架','坑底的轉盤座和彈藥龕裡的備用彈架。'],...TBI]}}},
{id:'tbr35',n:'托布魯克坑（丙）R35 戰車砲塔',build(root,add,PAL){
 const M={};tbPit(add,PAL,M);M.r35f=add('tb_r35f',PAL.slate);const g=new T.Group();root.add(g);M.r35=add('tb_r35',PAL.tan,g);
 const gun=new T.Group();gun.position.set(0,.275,.27);g.add(gun);M.r35g=add('tb_r35g',PAL.tan,gun);
 return {M,tgt:[0,0,-.8],dist:13,grp:{earth:['earth'],cas:['pit','top','earth']},inside:['r35f','pow'],
  anim:t=>{g.rotation.y=Math.sin(t*.45)*1.4;gun.rotation.x=-(.04+.05*Math.sin(t*.9))},
  INFO:[['r35','R35 砲塔（擄獲的法國戰車）','整個法國 R35 戰車的鑄造砲塔裝在坑口上，最接近原貌。原本是一人砲塔，車長要自己裝彈、瞄準、開火；AI 在砲塔籃裡加了 12 發旋轉彈盤與塔內推彈器，方向用伺服馬達咬塔環。車長塔原本的觀測縫還在，前面多一個紅色鏡片觀測鏡。後艙門焊死。【弱點】紅色觀測鏡、砲。砲塔本身裝甲 40。'],
  ['r35g','3.7 公分短砲','SA18 短砲管，旁邊的同軸機槍換成德軍的。擊發改成電擊發。'],
  ['r35f','塔環與提彈井','坑口的塔環座，中央一根提彈井從坑底的彈架把彈往上送進砲塔籃。'],...TBI]}}},
{id:'fmg',n:'野戰機槍陣地（雙聯 MG 42 伺服台）',build(root,add,PAL){
 const M={};M.wall=add('fm_wall',PAL.conc);for(const k of['tri','gen'])M[k]=add('fm_'+k,PAL.slate);const g=new T.Group();root.add(g);M.head=add('fm_head',PAL.slate,g);
 return {M,tgt:[1,.6,-1.8],dist:15,grp:{cas:['wall']},inside:[],
  anim:t=>{g.rotation.y=Math.sin(t*.8)*.95},
  INFO:[['head','伺服槍架頭與雙聯 MG 42','原本 MG 42 三腳架的槍架頭換成伺服轉台與高低搖架，上下兩挺 MG 42 輪流射擊（一挺打、一挺散熱）。兩個彈藥箱掛在跟著轉的托架上，經帆布軟式供彈槽送彈鏈；扳機換成電磁扳機；槍架左邊一支小觀測鏡，紅色鏡片。【弱點】觀測鏡、伺服轉台（打壞就只能朝一個方向）。'],
  ['tri','三腳架與拖地電纜','Lafette 34 三腳架原樣保留，後腳綁著接線盒，一條電纜拖在地上蜿蜒接到後方的發電機。這是和托布魯克坑最大的不同：露天、搬得動，但電纜沒有任何保護。【弱點】電纜：踩斷或炸斷就整座停擺（沒有蓄電池）。'],
  ['gen','小發電機拖車','後方 5 公尺淺坑裡的雙輪小拖車：汽油小引擎、發電機、散熱器、油罐，排氣管冒煙，外面圍一圈矮沙包。【弱點】打掉就停電。'],
  ['wall','胸牆','沙包疊成的弧形胸牆，正面 ±60°，高約 0.9 公尺，槍從牆上方射擊。後面是挖出來的土。高爆一發可以掀掉一段。']]}}},
{id:'gw34',n:'8 公分 GrW 34 迫擊砲坑',build(root,add,PAL){
 const M={};M.pit=add('gw_pit',PAL.conc);for(const k of['base','gen','feed'])M[k]=add('gw_'+k,PAL.slate);
 const g=new T.Group();root.add(g);M.tt=add('gw_tt',PAL.slate,g);const arm=new T.Group();arm.position.set(-.15,.25,.075);g.add(arm);M.arm=add('gw_arm',PAL.slate,arm);arm.rotation.y=1.05;
 return {M,tgt:[0,-.5,-1],dist:15,grp:{cas:['pit']},inside:[],
  anim:t=>{g.rotation.y=Math.sin(t*.2)*.8;const c=(t%5)/5,k=c<.5?c*2:2-c*2;arm.rotation.y=1.05-3.6*(k*k*(3-2*k))},
  INFO:[['tt','轉盤、迫擊砲與彈盤','原本 GrW 34 靠兩腳架上的螺桿轉幾度，AI 把底板裝在坑底轉盤上，360° 都能打；高低螺桿換成伺服馬達。旁邊立著 12 發旋轉彈盤，每發一格。【弱點】彈盤、轉盤伺服。'],
  ['arm','投彈臂','立柱頂上的擺臂，末端夾爪從彈盤夾起一發，擺到砲口上方放開，再擺回去，每 5 秒一發。坑口外看得到擺臂在晃：開火預警。【弱點】打掉就停火。'],
  ['feed','彈藥掩體與斜滾輪輸送槽','坑後方一個木頂掩體堆著彈藥箱，斜滾輪輸送槽伸進坑裡；轉盤轉回原位時，輸送槽把彈補進彈盤。【弱點】輸送槽：斷了打完彈盤 12 發就沒了。'],
  ['base','轉盤座、控制箱與蓄電池','坑底的轉盤座與齒環；坑壁上的控制箱（大腦）收前沿觀測所送來的座標。'],
  ['gen','發電機龕','坑壁挖一個小龕放汽油小發電機，排氣管沿坑壁伸出地面冒煙。【弱點】排氣管是從外面找到它的線索。'],
  ['pit','迫擊砲坑','直徑 3.5 公尺、深 1 公尺的圓坑，坑壁打木樁，坑緣一圈沙包，後方有坡道出入。']]}}},
{id:'ost',n:'前沿觀測所（B-Stelle）',build(root,add,PAL){
 const CON=PAL.conc,M={};for(const k of['shell','roof','earth'])M[k]=add('os_'+k,CON);for(const k of['rf','comp','gen'])M[k]=add('os_'+k,PAL.slate);
 const g=new T.Group();g.position.set(0,0,.15);root.add(g);M.sch=add('os_sch',PAL.slate,g);M.sch.position.z=-.15;
 return {M,tgt:[0,.6,-1.5],dist:22,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['comp','sch'],
  anim:t=>{g.rotation.y=Math.sin(t*.3)*.7},
  INFO:[['sch','電動剪式觀測鏡（AI 的眼睛）','原本是人貼著目鏡看的剪式望遠鏡，AI 改成電動：兩支鏡筒 V 形穿出屋頂，頂端各一片紅色鏡片（立體視覺量距離）；下面的光電轉換盒把影像變成訊號送給射擊計算機，底部馬達讓它左右掃視。【弱點】打掉觀測鏡＝砲兵失去精準（遊戲裡砲擊散布變大、間隔變長）。'],
  ['comp','射擊計算機與電話交換','室內原本的標圖桌換成齒輪式射擊計算機（頂上露出齒輪組、正面四個指針錶），算出座標後經右邊的電話交換繼電器架，沿一束電話線從後方交通壕送到砲兵陣地；左下是蓄電池。'],
  ['rf','測距儀與無線電天線','屋頂一具 1.25 公尺測距儀（備用的量距工具），後側一根無線電天線：電話線被炸斷時用無線電。【弱點】天線：打掉後只剩電話線一條路。'],
  ['gen','偽裝網下的發電機','後方 5 公尺一台小發電機，蓋在偽裝網下，排氣管穿出網子。'],
  ['shell','觀測所本體','牆厚 1.2 公尺的鋼筋混凝土（遊戲裝甲 180），半埋地下，正面一道寬而扁的觀測窗，有撐開的鋼遮板；後方有台階坑道下到門口。'],
  ['roof','屋頂','頂上鋪偽裝草皮。可以拿掉看內部。'],
  ['earth','覆土','兩側與後面堆土，只露觀測窗與屋頂的鏡筒。']]}}},
{id:'m272',n:'瓦勒岬海岸砲台 M272 砲廓＋15 公分 TbtsK C/36',build(root,add,PAL){
 const CON=PAL.conc,M={};for(const k of['shell','roof','earth'])M[k]=add('m272_'+k,CON);M.ring=add('m272_ring',PAL.slate);
 const car=new T.Group();root.add(car);M.car=add('m272_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.875,0);car.add(gun);M.gun=add('m272_gun',PAL.slate,gun);
 const tr=new T.Group();root.add(tr);M.trol=add('m272_trol',PAL.slate,tr);tr.rotation.y=-2.2;
 return {M,tgt:[0,1.8,-1.5],dist:46,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['car','gun','ring','trol'],
  anim:t=>{car.rotation.y=Math.sin(t*.3)*.9;gun.rotation.x=-(.1+.08*Math.sin(t*.5));tr.rotation.y=-2.2+Math.sin(t*.6)*1.2},
  INFO:[['car','艦砲台座','底子是驅逐艦主砲，台座、前半片防盾原樣保留。艦砲本來就有電力伺服，AI 只把指針換成「同步接收器」：左邊管方向、右邊管仰角，直接照射擊指揮所送來的數值轉。【重點】這門砲沒有任何觀測鏡或紅眼：眼睛全在崖邊的射擊指揮所。後面是裝填托盤和艦砲式鏈式推彈器（可撓的鏈條推桿，先推彈頭、再推藥筒），右後是控制櫃。【弱點】推彈器、控制櫃。'],
  ['gun','砲身','15 公分 L/48，分裝彈（45 公斤彈頭＋藥筒），橫楔砲閂，電擊發。約 9 秒一發。'],
  ['trol','環形天車','天花板一圈軌道繞著砲的旋轉中心，吊車在上面跑：到後方彈藥室吊起彈頭或藥筒，再轉到砲尾托盤上方放下。砲轉到哪都接得上。【弱點】打掉吊車只剩托盤上那一發。'],
  ['ring','地板、天車軌道、彈藥室、油壓泵與配電箱','左後是油壓泵組，右後是配電箱；電纜從後方出去接四門共用的發電機碉堡與崖邊的射擊指揮所。後面左右兩間彈藥室：左邊放彈頭、右邊放藥筒。'],
  ['shell','M272 砲廓','2 公尺以上的鋼筋混凝土，圓形砲室，正面 120° 的寬射口，上方有遮簷擋從上面掉下來的砲彈；後面敞開通往兩間彈藥室。從海上打只會打到厚牆和遮簷。'],
  ['roof','屋頂','可以拿掉看內部。'],['earth','覆土','兩側堆土。']]}}},
{id:'fcp',n:'瓦勒岬砲台射擊指揮所',build(root,add,PAL){
 const M={};for(const k of['shell','roof','earth'])M[k]=add('fc_'+k,PAL.conc);M.comp=add('fc_comp',PAL.slate);
 const g=new T.Group();g.position.set(0,0,.6);root.add(g);M.rf=add('fc_rf',PAL.slate,g);M.rf.position.z=-.6;
 return {M,tgt:[0,1.5,0],dist:28,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['rf','comp'],
  anim:t=>{g.rotation.y=Math.sin(t*.25)*.5},
  INFO:[['rf','4 公尺立體測距儀（AI 的眼睛）','上層測距室裡一具兩端各一片紅色鏡片的大型立體測距儀，透過橫向長窗掃視海面與灘頭，底座馬達讓它左右轉。四門 15 公分砲自己沒有眼睛，全靠它。【弱點】從長窗打進去打掉測距儀＝四門砲散布 ×3。'],
  ['comp','射擊計算機與同步發送器','下層：大型齒輪射擊計算機算出方向、距離與提前量，右牆四個同步發送器各對應一門砲，電纜束從後門沿交通壕送到砲廓；左邊蓄電池，前面一支備用觀測鏡（一般玻璃鏡片）。'],
  ['shell','指揮所本體','照隆格砲台的兩層指揮所：下層半埋，有觀測縫；上層測距室有橫向長窗與遮簷，蓋在崖邊、砲台前方 40 公尺（真實 300 公尺 ÷ 7.5）。'],
  ['roof','屋頂','可以拿掉看測距室。'],['earth','地面與崖邊','前方就是崖邊，兩側堆土。']]}}},
{id:'pak43',n:'8.8 公分 PaK 43 十字砲架＋彈藥拖車',build(root,add,PAL){
 const M={};M.pos=add('p43_pos',PAL.conc);const car=new T.Group();root.add(car);M.car=add('p43_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.6,0);car.add(gun);M.gun=add('p43_gun',PAL.slate,gun);
 return {M,tgt:[0,1,-1],dist:30,inside:[],
  anim:t=>{car.rotation.y=Math.sin(t*.35)*2.2;gun.rotation.x=-(.04+.04*Math.sin(t*.7))},
  INFO:[['car','十字砲架與彈藥拖車','PaK 43 的十字砲架本來就能 360° 轉，砲手座椅與手輪拆掉換成伺服馬達。真正的改造在後面：砲尾用拉桿拖著一台「彈藥拖車」，車上有柴油發電機（排氣管朝後冒煙）和彈架，鏈條輸送槽把彈送到砲閂右後方的彈盤，液壓推彈器推彈入膛。拖車的輪子跑在外圈的環形軌道上，砲轉，拖車跟著繞。防盾左上是紅色瞄準鏡。【弱點】防盾後的推彈器、拖車發電機（停轉）、輸送槽。從側面或後面打最好打。'],
  ['gun','砲身','8.8 公分 L/71，雙孔砲口制退器，半自動橫楔砲閂，電擊發。整個灰柳河谷最兇的反戰車砲。'],
  ['pos','砲位','圓形淺砲位：外圈一道低土堤，裡面一圈雙軌環形軌道給拖車跑；中央滑環座把電訊號接上會轉的砲架；土堤內側的控制櫃是大腦。']]}}},
{id:'pak40',n:'7.5 公分 PaK 40（露天，輪轂馬達）',build(root,add,PAL){
 const M={};M.pos=add('p40_pos',PAL.conc);const car=new T.Group();root.add(car);M.car=add('p40_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.475,0);car.add(gun);M.gun=add('p40_gun',PAL.slate,gun);
 return {M,tgt:[0,.8,-.8],dist:16,grp:{cas:['pos']},inside:[],
  anim:t=>{car.rotation.y=Math.sin(t*.4)*.5;gun.rotation.x=-(.03+.03*Math.sin(t*.9))},
  INFO:[['car','砲架、輪轂馬達與動力腳輪','PaK 40 是拖曳砲，砲架上只能轉 65°。AI 保留車輪，在輪轂裡塞進馬達，兩支駐鋤換成有馬達的腳輪：整門砲可以自己原地轉向，打完一輪還會往旁邊挪幾公尺（史實砲組也會換陣地）。右腳架綁著小發電機（排氣管）、蓄電池與控制盒；左腳架上一條斜彈槽，6 發靠重力滑到砲閂旁的托盤，短推彈器推彈入膛。【弱點】露天：高爆彈或機砲打得到發電機、彈槽、輪子；打掉發電機就不能轉也不能移動。'],
  ['gun','砲身','7.5 公分 L/46，砲口制退器，半自動砲閂，電擊發，約 3.4 秒一發。'],
  ['pos','陣地','前方一道低沙包弧牆，插著偽裝樹枝。']]}}},
{id:'nw41',n:'15 公分 Nebelwerfer 41 六管火箭砲',build(root,add,PAL){
 const M={};M.pos=add('nw_pos',PAL.conc);const l=new T.Group();root.add(l);M.l=add('nw_l',PAL.slate,l);const tb=new T.Group();tb.position.set(0,.225,-.05);tb.rotation.x=-.7;l.add(tb);M.tubes=add('nw_tubes',PAL.slate,tb);
 const jib=new T.Group();jib.position.set(-.8,.95,-.1);root.add(jib);M.jib=add('nw_jib',PAL.slate,jib);jib.rotation.y=.9;
 return {M,tgt:[0,0,-1],dist:18,inside:[],
  anim:t=>{l.rotation.y=Math.sin(t*.2)*.6;tb.rotation.x=-(.6+.15*Math.sin(t*.4));jib.rotation.y=.9+Math.sin(t*.7)*1.3},
  INFO:[['tubes','六管發射管束','六支 15.8 公分發射管排成六角形，電擊發原本就有（真實的砲組躲在十幾公尺外按鈕）。六發在 10 秒內射完，尾焰與煙非常大：一開火位置就暴露（史實弱點），後方地面被燒焦。【弱點】發射管。'],
  ['l','轉盤與砲架','雙輪砲架原樣保留，輪子墊木頭固定在轉盤上：原本只能轉 30°，現在整台跟著轉盤轉。高低用伺服馬達。'],
  ['jib','懸臂吊架','立柱上一支會轉的懸臂，吊車與夾爪從左邊的彈箱夾起一發火箭，轉過去塞進一管，一管一管裝，六管裝完約 72 秒。【弱點】打掉吊架就裝不了彈，只剩已經裝好的那一輪。'],
  ['pos','陣地與掩體坑','圓形淺坑、土牆前方開口；右後方的掩體坑裡有擊發箱（紅燈）、控制箱、蓄電池和小發電機，排氣管伸出地面，電纜接到轉盤中心。']]}}},
{id:'fv38',n:'2 公分 Flakvierling 38 四聯裝',build(root,add,PAL){
 const M={};M.pos=add('fv_pos',PAL.conc);const car=new T.Group();root.add(car);M.car=add('fv_car',PAL.slate,car);
 return {M,tgt:[0,.9,0],dist:12,inside:[],anim:t=>{car.rotation.y=t*.5},
  INFO:[['car','四聯砲與旋轉換匣器','四門 2 公分砲上下左右排成方陣，每門插著一個 20 發彈匣，四門一起打幾秒就空了。以前要兩個裝填手換匣；AI 在砲座左右各裝一個「旋轉換匣器」：6 個彈匣排成轉盤，擺臂拔掉空匣丟進下面的收匣籃，轉盤轉一格插上新的。反射瞄準鏡換成紅色鏡片的觀測鏡加一支小測距儀；座椅拆掉，方向、高低都是伺服。【弱點】換匣轉盤（打光就停）、觀測鏡。'],
  ['pos','陣地','三腳架底座放在圓形沙包牆裡，後方開口；接線盒的電纜沿地面接到機場的發電機。']]}}},
{id:'opel',n:'3.7 公分 FlaK 36 Opel 卡車無人載台',build(root,add,PAL){
 const M={};M.truck=add('op_truck',PAL.air);const car=new T.Group();root.add(car);M.car=add('op_car',PAL.air,car);const gun=new T.Group();gun.position.set(0,1.05,0);car.add(gun);M.gun=add('op_gun',PAL.air,gun);gun.rotation.x=-.5;
 return {M,tgt:[0,1,.8],dist:16,inside:[],anim:t=>{car.rotation.y=Math.sin(t*.5)*1.8;gun.rotation.x=-(.4+.3*Math.sin(t*.7))},
  INFO:[['truck','Opel Blitz 卡車（無人載台）','三噸卡車原樣保留引擎、散熱格柵、排氣管（看得到的動力源）。駕駛換成伺服：駕駛室後方的連桿箱伸出連桿，控制方向盤與踏板；車窗與擋風玻璃用裝甲板封起來，只留一道觀測縫和一顆紅色鏡片。車斗前端加一台從引擎取力的發電機，後面堆彈夾箱。它會在機場裡移動換位置。【弱點】引擎（打壞就不能動）、輪胎、伺服連桿箱。'],
  ['car','砲座與彈夾漏斗','3.7 公分砲用 8 發彈夾，原本要人一夾一夾塞。AI 在砲左側裝一個直立「彈夾漏斗」，車斗彈藥箱裡的彈夾由鏈條輸送槽一夾一夾往上推進漏斗。防盾右上是紅色瞄準鏡。【弱點】彈夾漏斗。'],
  ['gun','砲身','3.7 公分 FlaK 36，全自動，每分鐘 150～180 發。']]}}},
{id:'flak88',n:'8.8 公分 FlaK 36＋射擊指揮儀',build(root,add,PAL){
 const M={};M.pit=add('f88_pit',PAL.conc);M.kg_base=add('kg_base',PAL.slate);const car=new T.Group();root.add(car);M.car=add('f88_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.375,0);car.add(gun);M.gun=add('f88_gun',PAL.slate,gun);gun.rotation.x=-.6;
 const kg=new T.Group();kg.position.set(4,0,-4);root.add(kg);M.kg_top=add('kg_top',PAL.slate,kg);
 return {M,tgt:[2,0,-2],dist:30,inside:[],anim:t=>{const y=Math.sin(t*.3)*1.5;car.rotation.y=y;kg.rotation.y=y;gun.rotation.x=-(.5+.35*Math.sin(t*.45))},
  INFO:[['car','上砲架、伺服與自動裝填','真實的 Flak 88 砲手是照「指針對指針」轉手輪：左邊的接收器管方向、右邊管仰角，指揮儀送來的指針和砲的指針對齊就好。AI 把手輪直接換成伺服馬達，自己對指針（接收器上一黑一紅兩支指針）。砲閂後方是推彈盤和推彈器，右邊是自動引信設定機（彈頭插進去轉一下，設好幾秒後爆炸），左後是待發彈架。座椅全拆。【弱點】推彈盤、引信設定機；防盾後的機構從側面打得到。'],
  ['gun','砲身','8.8 公分 L/56，兩側平衡機，橫楔砲閂。可以平射打地面目標，也可以打飛機。'],
  ['kg_top','射擊指揮儀（AI 的眼睛）','連部一台 Kommandogerät：上面一支 4 公尺立體測距儀，兩端紅色鏡片；下面的箱子是機械式計算機，算出四門砲的方向、仰角、引信秒數，沿埋在地面的同步電纜送出去。指揮儀跟著目標轉，四門砲跟著指揮儀轉。【弱點】打掉指揮儀＝四門 88 一起變不準。'],
  ['kg_base','指揮儀底座','十字腳架與沙包圍牆，在砲位右後方。'],
  ['pit','八角形砲坑','十字砲架放在八角形砲坑裡，坑壁有彈藥龕，後方有出入口；同步電纜從坑底拉到指揮儀。']]}}},
{id:'lefh',n:'10.5 公分 leFH 18 輕榴彈砲',build(root,add,PAL){return fh(root,add,PAL,'lf',{gy:.575,ram:[.5,.525,-1.1],dist:22,tgt:[0,.4,-.6]},[
  ['car','砲架、中央頂柱與動力滾輪車','原本兩支大架腳張開後只能轉 56°，大角度要好幾個人抬架腳。AI 在車軸正下方焊一支液壓「中央頂柱」，把整門砲頂起來（輪子離地），兩支架腳尾端各裝一台「動力滾輪車」，跑在砲坑周圍的環形軌道上：整門砲可以 360° 轉。頂柱上的大齒輪管細調方向。【弱點】滾輪車（打掉一台就轉不動）、頂柱。'],
  ['gun','砲身與砲閂','10.5 公分 L/28，加砲口制退器（18M 型）。橫楔砲閂由液壓開閂器開關，擊發改成電擊發。左邊是高低齒弧與伺服馬達。'],
  ['ram','兩段推彈器','分裝彈：彈頭和藥筒分開裝。擺臂平常擺在右邊，接住斜槽滑下來的彈頭與藥筒；裝填時擺到砲閂正後方，液壓推彈桿先推彈頭、再推藥筒，關閂、擊發。每發都要把砲身放回水平的裝填角再裝，所以射速受限（真實分裝彈榴彈砲的毛病）。【弱點】擺臂與推彈桿：打掉就不能裝彈。'],
  ['pit','砲坑、控制櫃與電話箱','直徑約 9 公尺的圓形砲坑，前方土堤壓低讓出射界，兩側土堤裡挖彈藥龕。左後方的裝甲控制櫃是這門砲的大腦，旁邊的電話／無線電箱接收觀測所算好的射擊諸元。這門砲「沒有眼睛」：它本來就是嶺後間接射擊，看不到目標。沒有發電機：電從砲兵連的發電機碉堡經地下電纜送來。【弱點】控制櫃。']],
 '裝藥選擇架','架在兩支架腳之間、跟著砲轉。上層放彈頭；下層的藥筒依裝藥號數 1～6 分欄預先裝好，每個藥筒上的布帶數就是號數。上面的選擇台車依觀測所算的距離挑一欄，彈頭和藥筒經斜槽滑到推彈器托盤。近距離用小號數、遠距離用大號數，彈道才不會太平或太高。')}},
{id:'sfh',n:'15 公分 sFH 18 重榴彈砲',build(root,add,PAL){return fh(root,add,PAL,'sf',{gy:.75,ram:[.65,.686,-1.425],crane:[.845,1.0725,-1.755],dist:28,tgt:[0,.5,-.9]},[
  ['car','砲架、中央頂柱與動力滾輪車','和 leFH 18 同一套改法，但大一號：架腳約 5 公尺，砲坑直徑約 12 公尺。原本沒有防盾，AI 也沒加（嶺後的砲不會被直射）。滾輪車的馬達更大，轉一圈比 leFH 慢。【弱點】滾輪車、頂柱。'],
  ['gun','砲身與砲閂','15 公分 L/29.5，彈頭 43.5 公斤。液壓開閂器、電擊發、高低齒弧伺服。'],
  ['ram','兩段推彈器','同樣先推彈頭再推藥筒，但彈頭太重，斜槽滑不下來，要靠右後方的液壓吊臂放上托盤。每發都要回到水平裝填角，射速比 leFH 更慢。【弱點】推彈桿。'],
  ['crane','液壓吊臂','立在裝藥選擇架右後方的立柱上，夾爪從架上夾起 43.5 公斤的彈頭，轉過去放到推彈器托盤。原本這是兩個裝填手用抬彈架抬的。【弱點】打掉吊臂，這門砲就只能用剩下托盤上那一發。'],
  ['pit','砲坑、控制櫃與電話箱','直徑約 12 公尺的大砲坑，結構同 leFH：控制櫃（大腦）、電話／無線電箱、彈藥龕；沒有眼睛也沒有發電機。【弱點】控制櫃。']],
 '裝藥選擇架','上層彈頭、下層藥筒依裝藥號數 1～8 分欄，布帶數＝號數；選擇台車挑好藥筒走斜槽，彈頭交給吊臂。')}},
{id:'battgen',n:'砲兵連發電機碉堡',build(root,add,PAL){
 const M={};for(const k of['shell','roof','earth'])M[k]=add('gb_'+k,PAL.conc);for(const k of['gen','sw','ext'])M[k]=add('gb_'+k,PAL.slate);
 return {M,tgt:[0,0,0],dist:22,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['gen','sw'],anim:()=>{},
  INFO:[['gen','兩台柴油發電機','砲兵連的伺服、推彈器、滾輪車全都靠電。AI 不在每門砲旁放發電機（太吵、太好找），而是集中在這座半埋碉堡：兩台柴油發電機輪流運轉，一台壞了另一台接手；左邊是油槽，右後是蓄電池組（停電後只撐約 1 分鐘）。排氣管從屋頂穿出覆土。'],
  ['sw','配電盤與無線電','六個斷路器各管一門砲（上面的紅燈亮＝那門砲有電）。右邊的無線電收下前沿觀測所算好的射擊諸元，轉到各砲的電話線。【弱點】炸掉配電盤，整個砲兵連一起停。'],
  ['ext','天線桿與地下電纜','碉堡旁一支 7.5 公尺的天線桿（拉線三條），收觀測所的無線電。前方交通壕裡有接線箱，六條電纜從這裡分到各砲坑。【弱點】天線桿：打斷就只剩電話線，觀測所被拔掉後砲兵就瞎了。'],
  ['shell','碉堡本體','半埋的混凝土掩蔽部，原本是砲兵連的連部。後方有坡道與鋼門，左後方開散熱進氣口（裝百葉）。'],
  ['roof','屋頂','70 公分厚的混凝土屋頂，四周覆土堆到和屋頂齊平，只露出排氣煙囪。'],
  ['earth','覆土與坡道','碉堡四周堆土蓋住，只露出排氣煙囪、進氣百葉和天線。從外面看得到的就是煙囪冒煙：這是找到它的線索。【弱點】排氣煙囪與散熱百葉。']]}}},
{id:'gw4h',n:'弔唁者 A 版：遊戲造型＋四號招牌',build(root,add,PAL){
 const A=PAL.slate,M={},TR=.135;M.gnd=add('tga_gnd',PAL.conc);
 for(const k of['hull','hmg','sup','drv','ctl','eng','aux','run','skirt'])M[k]=add('tga_'+k,A);
 const tp=new T.Group();tp.position.set(0,0,TR);root.add(tp);const tu=new T.Group();tu.position.set(0,0,-TR);tp.add(tu);   // 砲塔繞座圈中心轉
 for(const k of['tur','tskirt','load'])M[k]=add('tga_'+k,A,tu);
 const dp=new T.Group();dp.position.set(0,0,-.475);tu.add(dp);const dm=new T.Group();dm.position.set(0,0,.475);dp.add(dm);M.dome=add('tga_dome',A,dm);
 const dr=new T.Group();dr.position.set(0,.66,TR);tu.add(dr);M.drum=add('tga_drum',A,dr);
 const rm=new T.Group();rm.position.set(.06,1.065,-.14);tu.add(rm);M.ram=add('tga_ram',A,rm);
 const gn=new T.Group();gn.position.set(0,1.1,.5);tu.add(gn);M.gun=add('tga_gun',A,gn);
 const sm=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};
 return {M,tgt:[0,1.1,.3],dist:20,lbl:{roof:'拿掉車頂與砲塔殼',earth:'拿掉側裙'},
  grp:{roof:['sup','tur','tskirt','dome'],earth:['skirt','tskirt'],cas:['hull','sup','tur','tskirt','skirt','run','gnd','hmg']},inside:['ctl','eng','load','drum','ram'],
  anim:t=>{const c=t%6;tp.rotation.y=Math.sin(t*.35)*.7;dp.rotation.y=t*.9;
   const ld=sm(0,.8,c)-sm(2.2,3,c);gn.rotation.x=-.04-.06*Math.sin(t*.5)*(1-ld)+.0*ld;
   rm.position.z=-.14+.2*(sm(.9,1.4,c)-sm(1.5,2.1,c));dr.rotation.y=Math.floor(t/6)*Math.PI/8+sm(2.4,3,c)*Math.PI/8;
   gn.position.z=.5-(c>3.2&&c<3.6?(1-(c-3.2)/.4)*.06:0)},
  INFO:[
 ['hull','車體（四號戰車 H 型）','比例照遊戲原本的守墓人做得矮胖一點，車身前後稍微縮短。四號的特徵都保留：上車體比履帶窄、擋泥板往外伸，車鼻掛一排備用履帶片，斜甲上兩片煞車檢修蓋，擋泥板上有工具箱。原車下車體：正面 80 公釐、側面 30 公釐、後面 20 公釐。車尾左邊是主引擎的消音器與排氣管，右後角是原本的無線電天線座，現在接摩斯密碼收發機。拖鉤、擋泥板都照原車。'],
 ['sup','上車體與引擎蓋','駕駛與無線電手的兩個艙蓋已經焊死（看得到焊道）：裡面沒有人要進出。後面兩片引擎蓋下是散熱格柵。可以用上方「拿掉車頂與砲塔殼」鍵看內部。'],
 ['drv','駕駛機構','駕駛觀察窗換成一對並排的紅色鏡頭，兩顆鏡頭的視差算距離（立體視覺）。車內兩支液壓缸直接拉原本的兩根轉向桿，另一個致動器踩油門與離合器。左前擋泥板上的裝甲盒裝兩支液壓蓄壓器，供所有液壓缸用油壓。【弱點】打碎鏡頭，它只能直線前進、撞到東西才轉；打掉蓄壓器盒，慢慢停車。'],
 ['hmg','車體機槍（伺服球座）','原本無線電手用的 MG 34 球座，旁邊加一個小伺服馬達箱帶動，電纜從球座下面進車內。'],
 ['ctl','控制櫃（大腦）','無線電手的座位拆掉，換成裝甲控制櫃：真空管與繼電器的控制電路，有散熱百葉。收所有鏡頭與測距儀的資料，驅動駕駛、砲塔、裝填、射擊，用摩斯密碼和小隊通訊。電纜沿車內地板接到砲塔座圈。【弱點】擊穿車體正面右側，整台停擺。'],
 ['eng','主引擎與散熱器（動力源）','原車的 Maybach HL 120 V12 汽油引擎保留，兩側是散熱器，後面是風扇。只負責讓車跑。'],
 ['aux','DKW 輔助發電機（伺服電源）','四號 H 型原本就在引擎室裝了一具小型二行程發電機，專門給電動砲塔迴轉用。AI 把它搬到車尾右側的裝甲盒裡，當成全車伺服、裝填、電台的電源，盒頂有散熱格柵，旁邊一支小排氣管會冒煙。【弱點】打掉它，砲塔就轉不動，只能整台車轉向瞄準（史實的四號 J 型就是拿掉了它，改成手搖）。'],
 ['run','行走機構與履帶','每側 8 個小路輪兩兩一組、板片彈簧，驅動輪在前、惰輪在後，4 個托帶輪。【弱點】打斷履帶就原地趴窩，只剩砲塔能轉。'],
 ['skirt','車體側裙','5 公釐的薄鋼板，掛在側面的吊軌上，用來提早引爆反戰車火箭彈。只蓋上半截，露出路輪；左邊少一片，是在樹籬裡扯掉的。可以用上方「拿掉側裙」鍵看行走機構。'],
 ['tur','砲塔','四號特有的砲塔：比車體窄、前後長，前板兩側各一個觀察窗（封死），兩頰斜切、側面往上明顯內收，感測罩在砲塔後緣。原車砲塔，正面 50 公釐、側面與後面 30 公釐。兩側的乘員側門焊死。後面原本的雜物箱改成拋殼口，開火後黃銅彈殼從這裡掉出來。'],
['tskirt','砲塔側裙','四號 H 型的招牌：沿著砲塔外圍一圈的薄鋼板，前面開口，兩側各有兩扇小門（原本給乘員進出，現在不用了）。和車體側裙一樣用來提早引爆火箭彈。'],
 ['dome','感測罩（原車長塔）','車長塔拆掉，換成會一直轉的圓頂感測罩，前方一顆紅色鏡片，負責四周警戒。測距不另外加測距儀：感測罩的鏡片和防盾上的瞄準鏡相隔一公尺多，兩隻眼睛看同一個目標，用夾角算出距離。【弱點】打掉感測罩，視野變窄、比較晚發現主人，遠距離也量不準、散布變大。'],
 ['load','提彈臂與砲尾托盤','砲塔籃地板上一支提彈臂，用液壓缸把彈從彈盤抬到砲尾後的托盤。砲要回到接近水平的裝填角度才能接彈。'],
 ['drum','旋轉彈盤（16 發）','砲塔籃底部的旋轉彈盤，16 發直立放，每打一發轉一格把下一發送到提彈臂。已經打掉兩發。【弱點】砲塔被擊穿時彈盤可能殉爆。'],
 ['ram','液壓推彈器','砲尾正後方的液壓缸，把托盤上的彈推進砲膛，取代裝填手。【弱點】推彈器壞了只剩很慢的備用裝填。'],
 ['gun','7.5 公分 KwK 40 L/48 與防盾','原車主砲與防盾、同軸機槍。砲閂是半自動，開火後自己退殼。左下是高低伺服馬達，咬著原本的高低機齒弧；拉火換成電擊發盒；防盾右上的瞄準鏡換紅色鏡片。']]}}},
{id:'gw4b',n:'弔唁者 B 版：完全原創造型（四號只當內在邏輯）',build(root,add,PAL){
 const A=PAL.slate,M={},TR=.135;M.gnd=add('tgb_gnd',PAL.conc);
 for(const k of['hull','hmg','sup','drv','ctl','eng','aux','run'])M[k]=add('tgb_'+k,A);
 const tp=new T.Group();tp.position.set(0,0,TR);root.add(tp);const tu=new T.Group();tu.position.set(0,0,-TR);tp.add(tu);   // 砲塔繞座圈中心轉
 for(const k of['tur','load'])M[k]=add('tgb_'+k,A,tu);
 const dp=new T.Group();dp.position.set(0,0,-.275);tu.add(dp);const dm=new T.Group();dm.position.set(0,0,.275);dp.add(dm);M.dome=add('tgb_dome',A,dm);
 const dr=new T.Group();dr.position.set(0,1.15,-.8);tu.add(dr);M.drum=add('tgb_drum',A,dr);
 const rm=new T.Group();rm.position.set(.06,1.065,-.14);tu.add(rm);M.ram=add('tgb_ram',A,rm);
 const gn=new T.Group();gn.position.set(0,1.1,.5);tu.add(gn);M.gun=add('tgb_gun',A,gn);
 const sm=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};
 return {M,tgt:[0,1.1,.3],dist:20,lbl:{roof:'拿掉車頂與砲塔殼'},
  grp:{roof:['sup','tur','dome'],cas:['hull','sup','tur','run','gnd','hmg']},inside:['ctl','eng','load','ram'],
  anim:t=>{const c=t%6;tp.rotation.y=Math.sin(t*.35)*.7;dp.rotation.y=t*.9;
   const ld=sm(0,.8,c)-sm(2.2,3,c);gn.rotation.x=-.04-.06*Math.sin(t*.5)*(1-ld)+.0*ld;
   rm.position.z=-.14+.2*(sm(.9,1.4,c)-sm(1.5,2.1,c));dr.rotation.z=Math.floor(t/6)*Math.PI/4+sm(2.4,3,c)*Math.PI/4;
   gn.position.z=.5-(c>3.2&&c<3.6?(1-(c-3.2)/.4)*.06:0)},
  INFO:[
 ['hull','車體（原創造型）','B 版不照四號的外形，只照守墓人的做法：圓胖的曲面車體一體成形。四號只決定它的身分：中型戰車、7.5 公分砲、汽油引擎、DKW 輔助發電機這些內在邏輯。前斜甲掛備用履帶片，擋泥板上有工具箱、油桶、車燈，引擎蓋上綁帆布捲。'],
 ['sup','上車體與引擎蓋','駕駛與無線電手的兩個艙蓋已經焊死（看得到焊道）：裡面沒有人要進出。後面兩片引擎蓋下是散熱格柵。可以用上方「拿掉車頂與砲塔殼」鍵看內部。'],
 ['drv','駕駛機構','駕駛觀察窗換成一對並排的紅色鏡頭，兩顆鏡頭的視差算距離（立體視覺）。車內兩支液壓缸直接拉原本的兩根轉向桿，另一個致動器踩油門與離合器。左前擋泥板上的裝甲盒裝兩支液壓蓄壓器，供所有液壓缸用油壓。【弱點】打碎鏡頭，它只能直線前進、撞到東西才轉；打掉蓄壓器盒，慢慢停車。'],
 ['hmg','車體機槍（伺服球座）','原本無線電手用的 MG 34 球座，旁邊加一個小伺服馬達箱帶動，電纜從球座下面進車內。'],
 ['ctl','控制櫃（大腦）','無線電手的座位拆掉，換成裝甲控制櫃：真空管與繼電器的控制電路，有散熱百葉。收所有鏡頭與測距儀的資料，驅動駕駛、砲塔、裝填、射擊，用摩斯密碼和小隊通訊。電纜沿車內地板接到砲塔座圈。【弱點】擊穿車體正面右側，整台停擺。'],
 ['eng','主引擎與排氣煙囪（動力源）','汽油引擎在車尾，兩側散熱器。排氣接到車尾兩支直立的煙囪，遠遠就看得到冒煙，是這台的招牌輪廓之一。'],
 ['aux','DKW 輔助發電機（伺服電源）','四號 H 型原本就在引擎室裝了一具小型二行程發電機，專門給電動砲塔迴轉用。AI 把它搬到車尾右側的裝甲盒裡，當成全車伺服、裝填、電台的電源，盒頂有散熱格柵，旁邊一支小排氣管會冒煙。【弱點】打掉它，砲塔就轉不動，只能整台車轉向瞄準（史實的四號 J 型就是拿掉了它，改成手搖）。'],
 ['run','行走機構與履帶','每側 5 個大路輪，用扭力臂懸吊，不掛側裙，大輪子直接露出來。【弱點】打斷履帶就原地趴窩。'],
 ['tur','砲塔','圓胖的曲面砲塔，兩側的乘員側門焊死。右後方開了一個拋殼口，開火後黃銅彈殼從這裡掉出來。'],
 ['dome','感測罩（原車長塔）','車長塔拆掉，換成會一直轉的圓頂感測罩，前方一顆紅色鏡片，負責四周警戒。測距不另外加測距儀：感測罩的鏡片和防盾上的瞄準鏡相隔一公尺多，兩隻眼睛看同一個目標，用夾角算出距離。【弱點】打掉感測罩，視野變窄、比較晚發現主人，遠距離也量不準、散布變大。'],
 ['load','砲尾托盤與推彈器導軌','B 版沒有砲塔籃彈盤，彈從後面的彈鼓直接往前推進砲膛。'],
 ['drum','外掛左輪彈鼓（8 發）','裝填機構不藏在車裡，直接做成砲塔後面一個像左輪手槍的彈鼓：8 發橫放，每打一發轉 45 度，把下一發對準砲膛，推彈器從後面推進去。這是 B 版最好認的輪廓。【弱點】彈鼓整個露在外面，打中可能殉爆，打歪了就卡彈。'],
 ['ram','液壓推彈器','從彈鼓後方把彈往前推進砲膛，取代裝填手。【弱點】推彈器壞了只剩很慢的備用裝填。'],
 ['gun','7.5 公分 KwK 40 L/48 與防盾','原車主砲與防盾、同軸機槍。砲閂是半自動，開火後自己退殼。左下是高低伺服馬達，咬著原本的高低機齒弧；拉火換成電擊發盒；防盾右上的瞄準鏡換紅色鏡片。']]}}},
{id:'gw4c',n:'弔唁者 C 版：原創造型＋四號的砲、機槍、側裙',build(root,add,PAL){
 const A=PAL.slate,M={},TR=.135;M.gnd=add('tgc_gnd',PAL.conc);
 for(const k of['hull','hmg','sup','drv','ctl','eng','aux','run','skirt'])M[k]=add('tgc_'+k,A);
 const tp=new T.Group();tp.position.set(0,0,TR);root.add(tp);const tu=new T.Group();tu.position.set(0,0,-TR);tp.add(tu);   // 砲塔繞座圈中心轉
 for(const k of['tur','tskirt','load'])M[k]=add('tgc_'+k,A,tu);
 const dp=new T.Group();dp.position.set(0,0,-.275);tu.add(dp);const dm=new T.Group();dm.position.set(0,0,.275);dp.add(dm);M.dome=add('tgc_dome',A,dm);
 const dr=new T.Group();dr.position.set(0,.66,TR);tu.add(dr);M.drum=add('tgc_drum',A,dr);
 const rm=new T.Group();rm.position.set(.06,1.065,-.14);tu.add(rm);M.ram=add('tgc_ram',A,rm);
 const gn=new T.Group();gn.position.set(0,1.1,.5);tu.add(gn);M.gun=add('tgc_gun',A,gn);
 const sm=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};
 return {M,tgt:[0,1.1,.3],dist:20,lbl:{roof:'拿掉車頂與砲塔殼',earth:'拿掉側裙'},
  grp:{roof:['sup','tur','tskirt','dome'],earth:['skirt','tskirt'],cas:['hull','sup','tur','tskirt','skirt','run','gnd','hmg']},inside:['ctl','eng','load','drum','ram'],
  anim:t=>{const c=t%6;tp.rotation.y=Math.sin(t*.35)*.7;dp.rotation.y=t*.9;
   const ld=sm(0,.8,c)-sm(2.2,3,c);gn.rotation.x=-.04-.06*Math.sin(t*.5)*(1-ld)+.0*ld;
   rm.position.z=-.14+.2*(sm(.9,1.4,c)-sm(1.5,2.1,c));dr.rotation.y=Math.floor(t/6)*Math.PI/8+sm(2.4,3,c)*Math.PI/8;
   gn.position.z=.5-(c>3.2&&c<3.6?(1-(c-3.2)/.4)*.06:0)},
  INFO:[
 ['hull','車體（原創造型）','外形是遊戲自己的：圓胖的曲面車體一體成形，照原本守墓人的做法。保留四號的身分：中型戰車、7.5 公分砲、汽油引擎、DKW 輔助發電機、車體機槍與側裙。前斜甲掛備用履帶片，擋泥板上有工具箱、油桶、車燈，引擎蓋上綁帆布捲。'],
 ['sup','上車體與引擎蓋','駕駛與無線電手的兩個艙蓋已經焊死（看得到焊道）：裡面沒有人要進出。後面兩片引擎蓋下是散熱格柵。可以用上方「拿掉車頂與砲塔殼」鍵看內部。'],
 ['drv','駕駛機構','駕駛觀察窗換成一對並排的紅色鏡頭，兩顆鏡頭的視差算距離（立體視覺）。車內兩支液壓缸直接拉原本的兩根轉向桿，另一個致動器踩油門與離合器。左前擋泥板上的裝甲盒裝兩支液壓蓄壓器，供所有液壓缸用油壓。【弱點】打碎鏡頭，它只能直線前進、撞到東西才轉；打掉蓄壓器盒，慢慢停車。'],
 ['hmg','車體機槍（伺服球座）','原本無線電手用的 MG 34 球座，旁邊加一個小伺服馬達箱帶動，電纜從球座下面進車內。'],
 ['ctl','控制櫃（大腦）','無線電手的座位拆掉，換成裝甲控制櫃：真空管與繼電器的控制電路，有散熱百葉。收所有鏡頭與測距儀的資料，驅動駕駛、砲塔、裝填、射擊，用摩斯密碼和小隊通訊。電纜沿車內地板接到砲塔座圈。【弱點】擊穿車體正面右側，整台停擺。'],
 ['eng','主引擎與排氣煙囪（動力源）','汽油引擎在車尾，兩側散熱器。排氣接到車尾兩支直立的煙囪，遠遠就看得到冒煙，是這台的招牌輪廓之一。'],
 ['aux','DKW 輔助發電機（伺服電源）','四號 H 型原本就在引擎室裝了一具小型二行程發電機，專門給電動砲塔迴轉用。AI 把它搬到車尾右側的裝甲盒裡，當成全車伺服、裝填、電台的電源，盒頂有散熱格柵，旁邊一支小排氣管會冒煙。【弱點】打掉它，砲塔就轉不動，只能整台車轉向瞄準（史實的四號 J 型就是拿掉了它，改成手搖）。'],
 ['run','行走機構與履帶','每側 5 個大路輪，用扭力臂懸吊，側裙只蓋上半截，大輪子看得到。【弱點】打斷履帶就原地趴窩，只剩砲塔能轉。'],
 ['skirt','車體側裙','5 公釐的薄鋼板，掛在側面的吊軌上，用來提早引爆反戰車火箭彈。只蓋上半截，露出路輪；左邊少一片，是在樹籬裡扯掉的。可以用上方「拿掉側裙」鍵看行走機構。'],
 ['tur','砲塔','圓胖的曲面砲塔，兩側的乘員側門焊死；右後方開了一個拋殼口，開火後黃銅彈殼從這裡掉出來。後面掛著雜物箱。'],
 ['tskirt','砲塔側裙','保留四號 H 型的招牌：沿著砲塔外圍一圈的薄鋼板，前面開口，兩側各有兩扇小門。和車體側裙一樣用來提早引爆火箭彈。'],
 ['dome','感測罩（原車長塔）','車長塔拆掉，換成會一直轉的圓頂感測罩，前方一顆紅色鏡片，負責四周警戒。測距不另外加測距儀：感測罩的鏡片和防盾上的瞄準鏡相隔一公尺多，兩隻眼睛看同一個目標，用夾角算出距離。【弱點】打掉感測罩，視野變窄、比較晚發現主人，遠距離也量不準、散布變大。'],
 ['load','提彈臂與砲尾托盤','砲塔籃地板上一支提彈臂，用液壓缸把彈從彈盤抬到砲尾後的托盤。砲要回到接近水平的裝填角度才能接彈。'],
 ['drum','旋轉彈盤（16 發）','砲塔籃底部的旋轉彈盤，16 發直立放，每打一發轉一格把下一發送到提彈臂。已經打掉兩發。【弱點】砲塔被擊穿時彈盤可能殉爆。'],
 ['ram','液壓推彈器','砲尾正後方的液壓缸，把托盤上的彈推進砲膛，取代裝填手。【弱點】推彈器壞了只剩很慢的備用裝填。'],
 ['gun','7.5 公分 KwK 40 L/48 與防盾','保留四號 H 型的主砲：L/48 長砲管、雙孔砲口制退器、同軸機槍。砲閂是半自動，開火後自己退殼。左下是高低伺服馬達，咬著原本的高低機齒弧；拉火換成電擊發盒；防盾右上的瞄準鏡換紅色鏡片。']]}}},
{id:'gw4d',n:'弔唁者 D 版：原創量產中戰車（剪影優先）',build(root,add,PAL){
 const A=PAL.slate,M={},TR=.135;M.gnd=add('tgd_gnd',PAL.conc);
 for(const k of['hull','hmg','sup','drv','ctl','eng','aux','run','skirt'])M[k]=add('tgd_'+k,A);
 const tp=new T.Group();tp.position.set(0,0,TR);root.add(tp);const tu=new T.Group();tu.position.set(0,0,-TR);tp.add(tu);   // 砲塔繞座圈中心轉
 for(const k of['tur','load'])M[k]=add('tgd_'+k,A,tu);
 const dp=new T.Group();dp.position.set(0,0,-.275);tu.add(dp);const dm=new T.Group();dm.position.set(0,0,.275);dp.add(dm);M.dome=add('tgd_dome',A,dm);
 const dr=new T.Group();dr.position.set(0,.55,TR);tu.add(dr);M.drum=add('tgd_drum',A,dr);
 const rm=new T.Group();rm.position.set(.06,.955,-.14);tu.add(rm);M.ram=add('tgd_ram',A,rm);
 const gn=new T.Group();gn.position.set(0,.99,.5);tu.add(gn);M.gun=add('tgd_gun',A,gn);
 const sm=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};
 return {M,tgt:[0,1.0,.3],dist:21,lbl:{roof:'拿掉車頂與砲塔殼',earth:'拿掉鏈條帷幕'},
  grp:{roof:['sup','tur','dome'],earth:['skirt'],cas:['hull','sup','tur','skirt','run','gnd','hmg']},inside:['ctl','eng','load','drum','ram'],
  anim:t=>{const c=t%6;tp.rotation.y=Math.sin(t*.35)*.7;dp.rotation.y=t*.9;
   const ld=sm(0,.8,c)-sm(2.2,3,c);gn.rotation.x=-.04-.06*Math.sin(t*.5)*(1-ld)+.0*ld;
   rm.position.z=-.14+.2*(sm(.9,1.4,c)-sm(1.5,2.1,c));dr.rotation.y=Math.floor(t/6)*Math.PI/8+sm(2.4,3,c)*Math.PI/8;
   gn.position.z=.5-(c>3.2&&c<3.6?(1-(c-3.2)/.4)*.06:0)},
  INFO:[
 ['hull','車體','AI 陣營數量最多的量產中戰車。設計目標是好造、好修、到處都有：車身低、長、寬，上車體整片蓋過履帶，零件少而粗壯。前斜甲掛備用履帶片，兩側有車燈。'],
 ['sup','上車體與引擎蓋','前方兩個乘員艙蓋都焊死（看得到焊道），車內已經沒有人要進出。後半段是引擎蓋與散熱格柵。可以用上方「拿掉車頂與砲塔殼」看裡面。'],
 ['drv','駕駛機構','駕駛觀察窗換成一對並排的紅色鏡頭，用兩顆鏡頭的視差算距離。車內兩支液壓缸直接拉轉向桿，另一個致動器踩油門與離合器。'],
 ['hmg','車體機槍（伺服球座）','前右的機槍球座，旁邊一個小伺服馬達箱帶動，負責掃掉靠近的步兵和小型目標。'],
 ['ctl','控制櫃（大腦）','原本無線電手的位置換成裝甲控制櫃：真空管與繼電器組成的控制電路，收所有鏡頭的資料，驅動駕駛、砲塔與裝填。【弱點】被擊穿時整台當機。'],
 ['eng','主引擎與散熱器（動力源）','車尾的汽油引擎，兩側散熱器、後面風扇，排氣接到車尾橫放的大消音器，從兩支短管往下排。'],
 ['aux','輔助發電機（伺服電源）','車尾右側裝甲盒裡的小型發電機，專門供電給砲塔迴轉、裝填與感測器。【弱點】打掉後砲塔只能用很慢的備用馬達轉。'],
 ['run','行走機構與履帶','每側 5 個大路輪，用扭力臂懸吊，驅動輪在前、惰輪在後。【弱點】打斷履帶就原地趴窩，只剩砲塔能轉。'],
 ['skirt','鏈條帷幕（招牌）','兩側吊軌上垂下一整排鐵鏈，末端掛小配重，走起來會晃，像弔唁者的面紗。用途和側裙一樣：讓火箭彈先撞到鏈條提早引爆。鏈條打斷了也很好補，符合量產車的邏輯。'],
 ['tur','砲塔與後彈藥艙（招牌）','圓胖的鑄造砲塔，後面拖著一個大彈藥艙，砲塔的剪影因此特別長。彈藥艙頂上有兩片洩壓板：彈藥被打爆時往上噴，不會炸進車體。右側有拋殼口，開火後黃銅彈殼從這裡掉出來。'],
 ['dome','感測罩','砲塔頂上會一直轉的圓頂感測罩，前方一顆紅色鏡片，負責四周警戒。測距靠感測罩和砲旁瞄準鏡兩隻眼睛的夾角。【弱點】打掉後視野變窄、較晚發現主人，遠距離也打不準。'],
 ['load','提彈臂與砲尾托盤','砲塔籃地板上的提彈臂，用液壓缸把彈從彈盤抬到砲尾後的托盤。砲要回到接近水平才能接彈。'],
 ['drum','旋轉彈盤（16 發）','砲塔籃底部的旋轉彈盤，16 發直立放，每打一發轉一格。已經打掉兩發。【弱點】砲塔被擊穿時可能殉爆。'],
 ['ram','液壓推彈器','砲尾正後方的液壓缸，把托盤上的彈推進砲膛，取代裝填手。【弱點】壞了只剩很慢的備用裝填。'],
 ['gun','長管主砲與防盾','中口徑長管砲，前端一個大砲口制退器，防盾左側有同軸機槍。砲閂半自動，開火後自己退殼。左下是高低伺服馬達；擊發改成電擊發；右上的瞄準鏡換成紅色鏡片。']]}}},
];
