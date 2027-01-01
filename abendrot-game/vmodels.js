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
// 圓頂感測罩本體：放在以圓頂中心為軸的群組裡（x、z＝烘焙座標），檢視頁會讓它轉過來盯著鏡頭
function eyeG(root,add,k,C,x,z,par){const g=new T.Group();g.position.set(x,0,z);(par||root).add(g);const m=add(k,C,g);m.position.set(-x,0,-z);return[g,m]}
const EYE='胖墩墩的半球鑄鋼罩，正面一扇紅色鏡片窗，罩內是短基線雙鏡測距光學頭。它會一直轉過來盯著你。'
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
 const eye=new T.Group();eye.position.set(-.8,0,-.3);root.add(eye);M.eye=add('r667_eye',GUN,eye);M.eye.position.set(.8,0,.3);
 const car=new T.Group();root.add(car);M.car=add('r667_car',GUN,car);
 const gunG=new T.Group();gunG.position.set(0,.6,0);car.add(gunG);M.gun=add('r667_gun',GUN,gunG);
 return {M,look:[eye],tgt:[0,1.2,-2.5],dist:30,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['car','gun','mag','ctl'],
  anim:t=>{car.rotation.y=Math.sin(t*.55)*.5;gunG.rotation.x=-(.05+.06*Math.sin(t*.8))},
  INFO:[
 ['shell','砲廓本體（R667）','最小型的砲廓，2 公尺混凝土，砲室只有 3.4 公尺見方。射口階梯式往外變寬，射界 60°，守谷口的反戰車牆缺口。左後是彈藥間，右後是通往後門的窄通道。'],
 ['roof','屋頂','頂板，中央是輸送槽旋轉接頭的頂蓋，左後方是圓頂感測罩的座圈。'],
 ['car','砲座與待發彈槽','三號戰車的 5 公分砲整組搬來，架在錐形砲座上。原本的方向手輪換成伺服馬達咬住齒環，高低也是伺服。砲閂右側是五發待發彈槽，推彈爪把彈推入膛；彈槽上方接一段跟著砲轉的活動輸送槽。下面的帆布收殼袋是戰車原本就有的。【弱點】待發彈槽：輸送槽斷了只剩這五發。'],
 ['gun','砲身','KwK L/42，戰車砲本來就有半自動立楔砲閂（開火後自己退殼開閂）和電擊發，是最容易改的一門，約 3 秒一發。砲閂後面的擋框是防後座傷人的護框，原本保護車長，現在保護推彈爪。'],
 ['mag','循環彈庫與輸送槽','彈藥間裡一具直立的鏈式循環彈庫：兩條鏈條像電梯一樣轉，每格夾一發彈。最上面那發滑進天花板的輸送槽，經過砲座正上方的旋轉接頭（砲怎麼轉都接得上）垂到待發彈槽。【弱點】輸送槽或彈庫馬達：斷了只剩五發待發彈。'],
 ['ctl','控制櫃（大腦）','右前角的裝甲控制櫃與液壓蓄壓器。電纜分三路：地板接砲座中央的滑環、天花板接圓頂感測罩、後門通道接外面的發電機。【弱點】打掉就整門停擺。'],
 ['rf','感測罩座圈與旋轉環','屋頂左後一座鋼座圈（螺栓鎖在頂板上），上面是電動旋轉環與馬達，電纜往下接控制櫃。'],
 ['eye','圓頂感測罩（AI 的眼睛）','胖墩墩的半球鑄鋼罩，正面紅色鏡片窗，罩內是短基線測距光學頭。它會一直轉過來盯著你，量距離、找目標，再把座標送給控制櫃。【弱點】打掉圓頂，只能靠外部觀測所，準度下降。'],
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
 const[eg,em]=eyeG(root,add,'os_eye',PAL.slate,-.8,-.25);M.eye=em;
 return {M,look:[eg],tgt:[0,.6,-1.5],dist:22,grp:{roof:['roof'],earth:['earth'],cas:['shell','roof','earth']},inside:['comp','sch'],
  anim:t=>{g.rotation.y=Math.sin(t*.3)*.7},
  INFO:[['sch','電動剪式觀測鏡（AI 的眼睛）','原本是人貼著目鏡看的剪式望遠鏡，AI 改成電動：兩支鏡筒 V 形穿出屋頂，頂端各一片紅色鏡片（立體視覺量距離）；下面的光電轉換盒把影像變成訊號送給射擊計算機，底部馬達讓它左右掃視。【弱點】打掉觀測鏡＝砲兵失去精準（遊戲裡砲擊散布變大、間隔變長）。'],
  ['comp','射擊計算機與電話交換','室內原本的標圖桌換成齒輪式射擊計算機（頂上露出齒輪組、正面四個指針錶），算出座標後經右邊的電話交換繼電器架，沿一束電話線從後方交通壕送到砲兵陣地；左下是蓄電池。'],
  ['rf','感測罩座圈與無線電天線','屋頂左後原本是一具 1.25 公尺橫桿測距儀，AI 拆掉，改裝鋼座圈與電動旋轉環；後側一根無線電天線：電話線被炸斷時用無線電。【弱點】天線：打掉後只剩電話線一條路。'],
  ['eye','圓頂感測罩（備用量距）',EYE+'放在屋頂左後，比剪式鏡筒矮、離得夠遠，不擋鏡筒轉動。剪式鏡筒是主眼，它是備用的量距工具。'],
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
 const M={};for(const k of['shell','roof','yard'])M[k]=add('fc_'+k,PAL.conc);for(const k of['cool','rack','range','shut','comp','rf','box','gen','wtank'])M[k]=add('fc_'+k,PAL.slate);
 const[eg,em]=eyeG(root,add,'fc_eye',PAL.slate,-1.65,-1.275);M.eye=em;
 return {M,look:[eg],tgt:[0,1.6,0],dist:38,grp:{roof:['roof','cool','rack','range','rf','eye'],cas:['shell','roof','cool','rack','range','rf','eye']},inside:['comp'],
  INFO:[['comp','射擊計算機','整排齒輪與真空管計算機：各處的觀測點把你的位置報進來，它算出四門 15 公分砲各自的方位、仰角與擊發時刻。日夜不停地算，燙得受不了。【弱點】它在背後的散熱口裡，外面擋著裝甲百葉。'],
  ['shut','裝甲百葉','AI 把後牆切開一個大口散熱，再裝上電動的裝甲百葉：熱氣出得來，砲彈進不去。要用砲打，得繞到背後先把它轟開，再打裡面的計算機；貼牆裝炸藥快得多。'],
  ['cool','散熱風扇','後面平台上兩具大風扇，把計算機的熱氣從風管抽上來排掉。'],
  ['rf','感測罩座圈','鎖在頂板上的鋼座圈與電動旋轉環，電纜沿著頂板邊緣翻進二樓。'],
  ['eye','圓頂感測罩',EYE+'它看的是靠近的人，不是海。'],
  ['gen','柴油發電機與油箱','計算機、風扇、百葉的電都是它發的。打掉之後改吃室內的蓄電池，照樣算。'],
  ['wtank','冷卻水箱與幫浦','真空管太燙，光靠風扇不夠，再用一組循環水降溫。'],
  ['shell','算彈所本體','外殼是隆格砲台（Longues-sur-Mer）那座 M262 指揮所的樣子：前半截收成三面的厚鼻子，底下一道長縫原本能看 180 度的海，頂上的方洞是種偽裝植物用的。AI 接管後把長縫焊死，背後唯一的門也焊死：它不看海，也不讓人進出。兩側四條裝甲電纜管鑽進地裡，一門砲一條。'],
  ['roof','二樓與頂板','一塊厚頂板只用四根細鋼柱撐著，四面都是空的，原本放測距儀。現在頂板上立著交叉環形測向天線：岸上哪裡發報都聽得到。'],
  ['rack','接收機櫃','二樓塞滿了收報的機櫃，各處觀測點的回報先到這裡，再送進樓下的計算機。'],
  ['range','拆下來的測距儀','人用的光學測距儀，AI 拆下來就丟在屋頂上。'],
  ['box','配電櫃','發電機的電先送到這裡，再分給計算機、風扇和百葉。'],
  ['yard','兩邊的院子','發電機的擋牆、冷卻水管，還有拉電纜剩下的線盤。']]}}},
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
  INFO:[['car','四聯砲與旋轉換匣器','四門 2 公分砲上下左右排成方陣，每門插著一個 20 發彈匣，四門一起打幾秒就空了。兩片搖架之間架一根橫樑，樑中央是一顆小圓頂感測罩，跟著砲架一起轉。以前要兩個裝填手換匣；AI 在砲座左右各裝一個「旋轉換匣器」：6 個彈匣排成轉盤，擺臂拔掉空匣丟進下面的收匣籃，轉盤轉一格插上新的。反射瞄準鏡拿掉，改用兩片搖架間橫樑上的小圓頂感測罩；座椅拆掉，方向、高低都是伺服。【弱點】換匣轉盤（打光就停）、小圓頂。'],
  ['pos','陣地','三腳架底座放在圓形沙包牆裡，後方開口；接線盒的電纜沿地面接到機場的發電機。']]}}},
{id:'opel',n:'3.7 公分 FlaK 36（Opel 卡車）',build(root,add,PAL){
 const M={};M.truck=add('op_truck',PAL.air);const jack=new T.Group();root.add(jack);M.jack=add('op_jack',PAL.air,jack);
 for(const k of['amm','ctl'])M[k]=add('op_'+k,PAL.air);
 const car=new T.Group();car.position.set(0,.63,0);root.add(car);for(const k of['car','eye'])M[k]=add('op_'+k,PAL.air,car);
 const gun=new T.Group();gun.position.set(0,.62,0);car.add(gun);M.gun=add('op_gun',PAL.air,gun);gun.rotation.x=-.5;
 return {M,jack,tgt:[0,1,.8],dist:16,inside:[],anim:t=>{car.rotation.y=Math.sin(t*.5)*1.8;gun.rotation.x=-(.4+.3*Math.sin(t*.7))},
  INFO:[
 ['truck','Opel Blitz 卡車','三噸軍用卡車。車斗側板放平當平台，車窗用鋼板封死，只留觀察縫和一顆看路用的紅色小鏡片。引擎不熄火，變速箱取力軸帶動皮帶，轉動車斗前端的發電機，旁邊兩顆蓄電池撐住熄火時的電。原本要人搖手把的四支千斤頂換成油壓缸：車斗右後角的電動油壓泵把油送進沿車斗兩側的油管，停車就頂住地面，換位置時自己收起來。'],
 ['car','砲座與供彈盤','方向手輪換成右側的直立伺服馬達，小齒輪咬住車上固定的齒環，整圈都能轉；高低手輪換成側板外的伺服馬達，咬住砲身帶著的齒弧。砲手椅拆掉，只剩鋸斷的座管。電從轉盤中央的滑環上來，怎麼轉都不會絞線。左側是六面的彈夾輪，每面夾一夾八發，轉一格就有一夾和供彈盤對齊，橫樑上的推彈器把它推進去。退出來的彈殼和空彈夾掉在兩片側板中間的斜滑板，滑進後面的收殼籃。【弱點】伺服馬達、彈夾輪。'],
 ['gun','3.7 公分砲身','本來就會自己退殼、自己上下一發，最容易改。人要做的只剩兩件：拉上膛把手，換成機匣上方的上膛缸；踩擊發踏板，換成機匣右後方的電擊發盒。瞄準具拆掉了，瞄準交給測距感測罩。'],
 ['amm','彈夾庫與輸送鏈','取代抱著彈夾跑來跑去的裝填手。車斗左前方是鐵皮彈夾庫，鏈條輸送槽把彈夾一夾一夾送到砲座左邊。它固定在車上、不跟著砲轉，所以砲要回到正前方，彈夾輪才會停在輸送槽末端的正上方，讓頂桿缸把彈夾往上頂進空的那一面；砲轉到別的方向時，只用彈夾輪上的存量。【弱點】打掉它就補不上彈夾，射擊變慢。'],
 ['eye','測距感測罩（AI 的眼睛）','取代觀測手和測距手。防盾右上方的半球鋼罩，跟著砲座轉，直立的窗裡有一上一下兩顆物鏡，從兩個角度看同一個目標，由角度差算出距離，罩內的反射鏡負責往高處看。兩顆鏡片離得近，遠距離算不準。【弱點】打掉它，砲只能粗略瞄準，準度下降。'],
 ['ctl','控制櫃與駕駛伺服','取代砲長、駕駛和通信兵。駕駛室後面的裝甲櫃裡是真空管和繼電器電路，收測距感測罩與其他單位的座標，再沿電纜指揮砲座、油壓泵和輸送鏈。櫃子上方的馬達轉動橫軸，兩根曲柄把推桿推進駕駛室，一根帶方向盤、一根帶踏板。外側是收發用的鞭狀天線。【弱點】打掉控制櫃，砲和車都沒人指揮。']]}}},
// 第三代的觀測機與攻擊直升機（主人 2026-12-28：先放百科，之後的地圖用）
{id:'tvp',n:'報死鳥（試做版本）（第三代觀測機）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['body','wingL','wingR','eye'])M[k]=add('tvp_'+k,C);
 const pr=new T.Group();pr.position.set(0,1.0,1.36);root.add(pr);M.prop=add('tvp_prop',C,pr);
 return {M,tgt:[0,1,-.5],dist:26,inside:[],anim:t=>{pr.rotation.z=t*25},
  INFO:[['eye','機腹感測吊艙','吊在機腹轉盤下的光學球，直徑一公尺出頭。正面紅色主鏡頭朝斜前下方，外面有上下兩片護眼甲片，像半睜的眼皮，擋破片也擋日光。球兩側伸出測距鏡臂，兩個朝前的物鏡相距 2.3 公尺，靠夾角算距離；臂端再各有一顆朝外的側視鏡，它繞著你盤旋時，對著你的就是這一顆。算好的座標由後方電纜送進機身，再發給砲兵和列車砲。【弱點】打掉吊艙，它就報不出座標，機腹只剩一塊鎖著螺栓的圓蓋板。'],
  ['body','機身、引擎、尾翼與起落架','AI 照報死鳥的飛行紀錄自己重新設計的觀測機，慢慢飛就能待在天上，一塊田就能起降。機上從來沒有留座位，原本該是座艙的地方是一整塊鋼板；背上隆起的艙裝感測與通訊設備，兩側是散熱百葉窗，頂上的圓環是測向天線，轉動它就能找出誰在發報，桅桿拉一條天線到垂直尾翼。機頭是倒 V 八缸氣冷引擎：冷卻風從下巴的進氣口進來，穿過兩排汽缸往兩側吹出去，廢氣由兩根集氣管往外下方排，燻不到機腹的鏡頭。後機身是鋼管框架繃布，框與框之間凹下去，像一排肋骨；尾端兩具伺服機直接拉升降舵和方向舵。起落架又長又開，亮面的活塞桿行程很長，才能在坑洞田裡落地。【弱點】引擎；機身其餘部分只是鋼管和布，機砲一串就掉。'],
  ['wingL','左翼','內段微微上揚、外段往下垂，翼尖再折下去。前緣整條是固定張開的縫翼，後緣是放下的開縫襟翼和副翼，所以能飛得很慢還不失速。翼下看得到翼肋、襟翼鉸鏈、V 形斜撐、一具副油箱和一根刀形天線，外段有一塊後來補的布，翼尖三根細桿是放電刷，也拿來收訊號。斜撐跟機翼是一體的，機翼斷了會一起掉。打斷一邊機翼，它就會墜落。'],
  ['wingR','右翼','構造和左翼相同，翼下漆著磨舊的機號 13。打斷一邊機翼，它就會墜落。'],
  ['prop','螺旋槳','雙葉木槳，直徑 2.6 公尺，槳尖包黃銅。打掉它就沒有拉力，會往下掉。']]}}},
{id:'thp',n:'鬼臉天蛾（試做版本）（第三代交叉雙旋翼攻擊直升機）',build(root,add,PAL){
 const C=PAL.slate,M={};M.body=add('thp_body',C);M.eng=add('thp_eng',C);
 const gt=new T.Group();gt.position.set(0,.4,.85);root.add(gt);M.gunb=add('thp_gunb',C,gt);const gp=new T.Group();gp.position.set(0,-.165,.02);gt.add(gp);M.gun=add('thp_gun',C,gp);   // 下巴的槍塔：方向群組 → 俯仰群組
 const r1=new T.Group();r1.position.set(.275,1.53,-.275);r1.rotation.set(.05,0,-.253);root.add(r1);const a=new T.Group();r1.add(a);M.r1=add('thp_r1',C,a);          // r1＝左旋翼（+x 是飛機的左邊）。旋翼桅外傾 14.5 度、前傾 3 度；數值要和 thp.py 的 HUB、TAU、PHI 一致（tests/check-heli.py 會核對）
 const r2=new T.Group();r2.position.set(-.275,1.53,-.275);r2.rotation.set(.05,0,.253);root.add(r2);const b=new T.Group();r2.add(b);M.r2=add('thp_r2',C,b);b.rotation.y=Math.PI/2;
 return {M,tgt:[0,.85,-.7],dist:30,inside:[],anim:t=>{a.rotation.y=t*9;b.rotation.y=-t*9+Math.PI/2;root.position.y=Math.max(0,Math.sin(t*.4))*1.5},
  INFO:[
 ['body','裝甲機身、短翼與尾桁','交叉旋翼的做法沿用第一代，機身是 AI 自己重新設計的攻擊直升機，沒有座艙。機頭壓低，整個包在鋼板裡；正前方一顆大紅鏡頭，上下兩片裝甲快門半瞇著，左右臉頰再各一顆小鏡頭，三顆湊起來算距離。額頭兩支像蛾觸角的偶極天線測地面高度，貼著樹梢衝過來才不會撞地。前機身和後機身之間靠上面的變速箱脊背、四根鋼管縱樑和底下一根龍骨連著，中間整段空出來放引擎。短翼下左右各掛一枚小炸彈，低空衝過你頭上時丟；機腹後面那顆紅鏡頭就是投彈瞄準鏡。主輪在前、尾輪在尾撐下面，機頭底下才空得出來給槍塔轉。'],
 ['eng','雙排星形引擎','十四個汽缸前後兩排錯開，沒有外殼，四面都看得到。前面的風扇從機身和罩環之間的縫吸風進來吹汽缸（直升機懸停時沒有迎面風，非靠風扇不可），後面一圈銅色集氣管把廢氣收到兩側的排氣管。【弱點】露在外面，從側面或下面掃最好打；打壞就起火，機身會一直燒，也可能直接殉爆。'],
 ['gunb','下巴槍塔','電動旋轉座掛在機頭正下方，前面和兩側都沒有東西擋，左右各轉得開 70 度。子彈從前機身腹下的固定彈箱出來，沿黃黑相間的給彈軌送進槍塔座圈，再往下轉進機槍。'],
 ['gun','13 公釐航空機槍','套著散熱套筒的重機槍，俯 45 度、仰 20 度，一串一串點射。打掉槍塔它就只剩炸彈。'],
 ['r1','左旋翼','兩支旋翼桅往左右各斜 14.5 度，兩副直徑 11.6 公尺的旋翼交錯著反向轉，扭力互相抵消，所以不需要尾旋翼。每副兩葉，葉柄下的連桿接到傾斜盤，推拉它改變槳葉角度來轉向和升降。【弱點】打斷任一副就會打轉墜落。'],
 ['r2','右旋翼','和左旋翼差 90 度同步轉：一副的槳葉橫著掃過對方轂頂上時，對方的槳葉正好前後擺，兩邊最近也留著 10 公分。齒輪鎖死，不會打到。【弱點】和另一副一樣，斷一副就墜落。']]}}},
{id:'wach',n:'哨站（MG 42 與探照燈）',build(root,add,PAL){
 const M={};M.tower=add('wt_tower',PAL.air);M.base=add('wt_base',PAL.conc);M.gen=add('wt_gen',PAL.slate);M.ctl=add('wt_ctl',PAL.slate);M.amm=add('wt_amm',PAL.slate);
 const car=new T.Group();car.position.set(0,2.5,0);root.add(car);M.car=add('wt_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.76,.14);car.add(gun);M.gun=add('wt_gun',PAL.slate,gun);
 const pan=new T.Group();pan.position.set(0,3.8,0);root.add(pan);M.yoke=add('wt_yoke',PAL.slate,pan);const tilt=new T.Group();tilt.position.set(0,.25,0);pan.add(tilt);M.lamp=add('wt_lamp',PAL.slate,tilt);const eye=new T.Object3D();eye.position.set(0,0,.1);tilt.add(eye);
 return {M,lamp:{pan,tilt,eye},tgt:[0,2,0],dist:20,inside:[],anim:t=>{car.rotation.y=t*.5;pan.rotation.y=-t*.4;tilt.rotation.x=.35},
  INFO:[['tower','木造瞭望塔','路口、機場門口、司令部外圍常見的高腳木塔：四根原木柱往內收，中段釘交叉斜撐，平台離地 5 公尺，四面護板加一塊薄鋼板。平台中央是一根加粗的鋼立柱，柱腳四片加強板，底下另外墊兩根大樑，後座力直接傳到塔身；柱頂那圈粗齒是方向齒環，槍架自己咬著它轉。背面的梯子只剩維修時才用。【弱點】木板幾乎擋不住砲彈，打爆塔身，整座哨站就垮了。'],
   ['base','塔腳','混凝土墩座、正面半圈沙包、柱腳旁的補給木箱，旁邊一座空的條紋崗亭。站崗的人已經不在了，補給車來的時候才有東西會靠近這裡。'],
   ['car','旋轉槍架','頂替射手和副射手。座椅和三腳架都沒了，槍架坐在立柱頂端：後面的馬達用小齒輪咬著齒環轉方向，右邊的馬達咬著槍上的齒弧管高低。防盾上的感測罩有兩顆並排的紅色鏡片，靠兩邊看到的角度差算距離。左邊的提彈臂從環形彈盤夾起彈箱，把新彈鏈接上舊彈鏈；槍身下的帆布袋接空殼。MG 42 打久了要換槍管，這裡沒有人換，改用右邊的鼓風機往散熱筒吹風，打一陣、停一陣。【弱點】打掉槍架，機槍就不能轉向。'],
   ['gun','MG 42 機槍','7.92 公厘通用機槍，射速每分鐘約 1,200 發，彈鏈從左邊的彈箱抽上來。握把和扳機的位置換成電磁擊發盒，右側多了一片高低齒弧和一根冷卻風管。【弱點】打掉機槍，哨站就沒有火力。'],
   ['lamp','60 公分探照燈','原本要兩三個人伺候：一個轉方向、一個調俯仰，還要有人盯著電弧、換碳棒。現在底盤的馬達咬著齒環轉方向，左邊的馬達咬著齒弧管俯仰；燈尾像左輪彈巢的圓匣裝六根碳棒，燒短了自動往前送，燒完就轉一格換新的；燈口的百葉快門由右側的電磁鐵開關，要藏起來時不必熄弧。平常自己慢慢左右掃，照到目標就停住不放。【弱點】燈殼很薄，打掉就照不到人。'],
   ['gen','柴油發電機','塔腳的小型柴油發電機，引擎、散熱器、油桶、排氣管裝在一個橇架上，電線先進塔柱的接線箱，再分給探照燈、控制櫃和升降機。以前要有人搖手把發動、看油量，現在由控制櫃用電瓶啟動。【弱點】打掉發電機，探照燈就熄了，槍架只剩蓄電池的電，再打一陣子就停。'],
   ['ctl','控制櫃與無線電','頂替指揮的班長和報務兵。塔底正中央的裝甲櫃，正面是散熱百葉，背面兩扇門留給維修；左右掛著無線電收發機和兩顆備用蓄電池。電纜分三路：一路走中央鋼管直上，經平台底下的滑環接到會轉的槍架；一路進塔柱接線箱，管探照燈和發電機；一路沿塔柱爬到塔角的星形天線，把看到的目標座標報給後方的砲兵。【弱點】整座的大腦，打掉就全部停擺，也沒有人替砲兵報座標了。'],
   ['amm','彈藥升降機','頂替搬彈的人。塔側地面是裝甲彈藥箱，頂端的馬達帶動鏈條，托盤把彈鏈箱一箱一箱吊上平台，空托盤從內側下來。彈箱從護板的缺口滑進平台，落在繞著立柱的環形彈盤上；彈盤自己會轉，槍架上的提彈臂跟著槍架轉，所以槍口朝哪一邊都夾得到下一箱。【弱點】打掉之後只剩槍架上和彈盤裡的存量慢慢撥，裝填要慢兩倍半。']]}}},
{id:'wachp',n:'哨站（2.8 公分反坦克槍與探照燈）',build(root,add,PAL){
 const M={};M.tower=add('wt_tower',PAL.air);M.base=add('wt_base',PAL.conc);M.gen=add('wt_gen',PAL.slate);M.ctl=add('wt_ctl',PAL.slate);M.amm=add('wt_amm',PAL.slate);
 const car=new T.Group();car.position.set(0,2.5,0);root.add(car);M.car=add('wp_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.76,.05);car.add(gun);M.gun=add('wp_gun',PAL.slate,gun);
 const pan=new T.Group();pan.position.set(0,3.8,0);root.add(pan);M.yoke=add('wt_yoke',PAL.slate,pan);const tilt=new T.Group();tilt.position.set(0,.25,0);pan.add(tilt);M.lamp=add('wt_lamp',PAL.slate,tilt);const eye=new T.Object3D();eye.position.set(0,0,.1);tilt.add(eye);
 return {M,lamp:{pan,tilt,eye},tgt:[0,2,0],dist:20,inside:[],anim:t=>{car.rotation.y=t*.5;pan.rotation.y=-t*.4;tilt.rotation.x=.35},
  INFO:[['tower','木造瞭望塔','路口、機場門口、司令部外圍常見的高腳木塔：四根原木柱往內收，中段釘交叉斜撐，平台離地 5 公尺，四面護板加一塊薄鋼板。平台中央是一根加粗的鋼立柱，柱腳四片加強板，底下另外墊兩根大樑，後座力直接傳到塔身；柱頂那圈粗齒是方向齒環，槍架自己咬著它轉。背面的梯子只剩維修時才用。【弱點】木板幾乎擋不住砲彈，打爆塔身，整座哨站就垮了。'],
   ['base','塔腳','混凝土墩座、正面半圈沙包、柱腳旁的補給木箱，旁邊一座空的條紋崗亭。站崗的人已經不在了，補給車來的時候才有東西會靠近這裡。'],
   ['car','旋轉砲架','頂替瞄準手和裝填手。鑄鋼轉座、加厚的托架側板，前面是兩層薄鋼板隔開的弧形小防盾。後面的馬達用小齒輪咬著立柱的齒環轉方向，右邊的馬達咬著砲上的齒弧管高低；防盾上的感測罩有兩顆並排的紅色鏡片，靠兩邊看到的角度差算距離。左邊的提彈臂從環形彈盤夾起彈箱，送到撥彈口，砲放平時一發一發補進彈鼓；砲尾下的帆布袋接空殼。【弱點】打掉砲架，砲就不能轉向。'],
   ['gun','2.8 公分反坦克槍（sPzB 41）','錐膛砲：砲管往前越來越細，口徑從 28 公厘收到 20 公厘，彈頭被擠小，速度特別快，近距離能打穿不薄的裝甲；彈頭輕，遠了威力掉得也快。它夠輕，才放得上木塔。原本要有人裝彈、關閂、扣扳機，現在左邊的八發旋轉彈鼓跟著砲身俯仰，擺臂把一發送到砲尾正後方，上面的推彈臂往前一拉就進膛；右側的電動推缸開閉砲閂，擊發改成電擊發盒。【弱點】打掉砲，哨站就沒有火力。'],
   ['lamp','60 公分探照燈','原本要兩三個人伺候：一個轉方向、一個調俯仰，還要有人盯著電弧、換碳棒。現在底盤的馬達咬著齒環轉方向，左邊的馬達咬著齒弧管俯仰；燈尾像左輪彈巢的圓匣裝六根碳棒，燒短了自動往前送，燒完就轉一格換新的；燈口的百葉快門由右側的電磁鐵開關，要藏起來時不必熄弧。平常自己慢慢左右掃，照到目標就停住不放。【弱點】燈殼很薄，打掉就照不到人。'],
   ['gen','柴油發電機','塔腳的小型柴油發電機，引擎、散熱器、油桶、排氣管裝在一個橇架上，電線先進塔柱的接線箱，再分給探照燈、控制櫃和升降機。以前要有人搖手把發動、看油量，現在由控制櫃用電瓶啟動。【弱點】打掉發電機，探照燈就熄了，槍架只剩蓄電池的電，再打一陣子就停。'],
   ['ctl','控制櫃與無線電','頂替指揮的班長和報務兵。塔底正中央的裝甲櫃，正面是散熱百葉，背面兩扇門留給維修；左右掛著無線電收發機和兩顆備用蓄電池。電纜分三路：一路走中央鋼管直上，經平台底下的滑環接到會轉的槍架；一路進塔柱接線箱，管探照燈和發電機；一路沿塔柱爬到塔角的星形天線，把看到的目標座標報給後方的砲兵。【弱點】整座的大腦，打掉就全部停擺，也沒有人替砲兵報座標了。'],
   ['amm','彈藥升降機','頂替搬彈的人。塔側地面是裝甲彈藥箱，頂端的馬達帶動鏈條，托盤把彈箱一箱一箱吊上平台，空托盤從內側下來。彈箱從護板的缺口滑進平台，落在繞著立柱的環形彈盤上；彈盤自己會轉，槍架上的提彈臂跟著槍架轉，所以槍口朝哪一邊都夾得到下一箱。【弱點】打掉之後只剩彈鼓和彈盤裡的存量，裝填要慢兩倍半。']]}}},
{id:'mgb',n:'MG-Bunker 機槍碉堡（環形射口）',build(root,add,PAL){
 const M={};M.shell=add('mb_shell',PAL.conc);M.base=add('mb_base',PAL.conc);M.net=add('mb_net',PAL.moss);M.gen=add('mb_gen',PAL.slate);
 const car=new T.Group();car.position.set(0,.55,0);root.add(car);M.ring=add('mb_ring',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.195,.9);car.add(gun);M.gun=add('mb_gun',PAL.slate,gun);
 return {M,tgt:[0,.7,0],dist:10,inside:[],anim:t=>{car.rotation.y=t*.5;gun.rotation.x=-.02+.12*Math.sin(t*.9)},
  INFO:[['shell','八角形碉堡','鋼筋混凝土的八角形碉堡，高 2.4 公尺。射口是繞牆一整圈的水平長縫，中間沒有柱子擋著：屋頂由室內一根粗柱托住，往外懸挑，柱外裝一圈固定的滑軌。牆角和屋簷有幾處炸崩，露出彎掉的鋼筋。後面是一扇要彎腰才進得去的鐵門。'],
   ['ring','環形滑軌與槍架','套在中央柱上的軸環伸出兩根臂，外端的滾輪壓在滑軌上，伺服馬達帶著整組繞圈，機槍可以轉 360 度。兩個彈鏈箱跟著一起轉。打掉後槍架卡住，只能打原本對著的方向。'],
   ['gun','雙聯 MG 42','兩挺 MG 42 左右並排，槍托拆掉，改用電磁擊發。槍管從長縫伸出來，俯仰大約 10 度。小防盾擋在縫後面，兩槍之間有一顆小紅鏡片負責瞄準。打掉後碉堡就沒有武器了。'],
   ['gen','發電機與配電箱','牆外一台單缸汽油發電機，電纜先接到牆上的配電箱，再穿過鋼管進屋，供電給伺服馬達和擊發器。它露在外面，從側後方打得到。打掉後只剩存電，再打幾發就停。'],
   ['net','偽裝網與天線','屋頂披一張織了布條的偽裝網，用石頭壓住，網邊垂過屋簷；旁邊立一根通訊天線。打掉只會露出屋頂，不影響射擊。'],
   ['base','沙包與門口','前半圈沙包疊到射口下面，高度留給機槍掃射。後門兩側各一道矮擋土牆，旁邊放著彈藥箱。']]}}},
{id:'q151',n:'Flakvierling 151 四聯機槍',build(root,add,PAL){
 const M={};M.pos=add('qv_pos',PAL.slate);const car=new T.Group();root.add(car);M.car=add('qv_car',PAL.slate,car);M.amm=add('qv_amm',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.65,0);car.add(gun);M.gun=add('qv_gun',PAL.slate,gun);M.sig=add('qv_sig',PAL.slate,gun);
 return {M,tgt:[0,.55,0],dist:7.5,inside:[],anim:t=>{car.rotation.y=t*.5;gun.rotation.x=-.45-.45*Math.sin(t*.8)},
  INFO:[['car','旋轉砲座','兩片鋼板搖架座立在轉盤上，前面左右各一片薄防盾，只擋得住破片。高低和方向各有一具伺服馬達，方向轉 360 度，槍口從低於水平 8 度抬到 75 度。射手的椅子還留在後面，空著。打掉後不能轉向。'],
   ['gun','四挺 MG 151 與搖架','四挺氣冷的 MG 151 排成 2×2，夾在同一個箱形搖架上，前面用一道槍管夾固定。四挺一起上下，飛機和地面目標都打。打掉後就沒有武器了。'],
   ['amm','彈鏈箱','兩側各一個鐵皮彈鏈箱，彈鏈沿軟式供彈槽彎到俯仰軸，從空心的軸裡送進槍機，槍抬高時不會扯到。打掉後裝填變慢。'],
   ['sig','環形照門與感測鏡','射手原本用的環形照門還在，下面加裝一顆小紅鏡片，跟著槍一起上下，AI 靠它瞄準。打掉後射擊散布變大。'],
   ['pos','三腳座架與陣地','三隻外張的腳架各用一根螺桿調平，站在木板上，中間是錐形底座。旁邊有彈藥箱、備用槍管箱，電纜接到後面的接線盒。']]}}},
{id:'flak88',n:'8.8 公分 FlaK 36＋射擊指揮儀',build(root,add,PAL){
 const M={};M.pit=add('f88_pit',PAL.conc);M.kg_base=add('kg_base',PAL.slate);const car=new T.Group();root.add(car);M.car=add('f88_car',PAL.slate,car);const gun=new T.Group();gun.position.set(0,.375,0);car.add(gun);M.gun=add('f88_gun',PAL.slate,gun);gun.rotation.x=-.6;
 const kg=new T.Group();kg.position.set(4,0,-4);root.add(kg);M.kg_top=add('kg_top',PAL.slate,kg);
 return {M,look:[kg],eyeP:'kg_top',tgt:[2,0,-2],dist:30,inside:[],anim:t=>{const y=Math.sin(t*.3)*1.5;car.rotation.y=y;gun.rotation.x=-(.5+.35*Math.sin(t*.45))},
  INFO:[['car','上砲架、伺服與自動裝填','真實的 Flak 88 砲手是照「指針對指針」轉手輪：左邊的接收器管方向、右邊管仰角，指揮儀送來的指針和砲的指針對齊就好。AI 把手輪直接換成伺服馬達，自己對指針（接收器上一黑一紅兩支指針）。砲閂後方是推彈盤和推彈器，右邊是自動引信設定機（彈頭插進去轉一下，設好幾秒後爆炸），左後是待發彈架。座椅全拆。【弱點】推彈盤、引信設定機；防盾後的機構從側面打得到。'],
  ['gun','砲身','8.8 公分 L/56，兩側平衡機，橫楔砲閂。可以平射打地面目標，也可以打飛機。'],
  ['kg_top','射擊指揮儀與大圓頂（AI 的眼睛）','連部一台 Kommandogerät：原本頂上那支 4 公尺立體測距儀拆掉，改成一座大圓頂感測罩（罩內雙物鏡兼測距），整台會轉過來盯著你；下面的箱子是機械式計算機，算出四門砲的方向、仰角、引信秒數，沿埋在地面的同步電纜送出去。【弱點】打掉它，四門砲只能各自瞄準，準度大降。'],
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
{id:'dz',n:'三叉戟 Dreizack（兩足自走砲，遊戲內單位）',build(root,add,PAL){
 const C=PAL.moss,M={};const g=new T.Group();g.scale.setScalar(.5);root.add(g);   // walker.py 是原尺寸烘焙
 const body=new T.Group();body.position.set(0,5.0,0);g.add(body);M.hull=add('w_hull',C,body);M.eng=add('w_eng',C,body);
 const tu=new T.Group();tu.position.set(0,.8,.25);body.add(tu);M.tur=add('w_tur',C,tu);const fe=new T.Group();fe.position.set(0,.35,-1.5);tu.add(fe);M.feed=add('w_feed',C,fe);
 const op=new T.Group();op.position.set(-.45,.68,-.55);tu.add(op);M.opt=add('w_opt',C,op);const eye=new T.Group();op.add(eye);M.eye=add('w_eye',C,eye);
 const ar=new T.Group();ar.position.set(0,.4,1.05);tu.add(ar);M.gun=add('w_gun',C,ar);
 const legs=[];for(const s of[1,-1]){const up=new T.Group();up.position.set(s*1.25,-.55,0);body.add(up);const sd=s>0?'L':'R',bk=(k,g)=>{const q=new T.Group();q.rotation.y=Math.PI;g.add(q);add(k,C,q)};bk('w_up'+sd,up);
  const lo=new T.Group();lo.position.set(0,-2.6,0);up.add(lo);bk('w_lo'+sd,lo);const ft=new T.Group();ft.position.set(0,-2.9,0);lo.add(ft);add('w_ft'+sd,C,ft);legs.push([up,lo,ft])}
 const pose=c=>{for(const[up,lo,ft]of legs){up.rotation.x=.72+c*.12;lo.rotation.x=-1.42-c*.25;ft.rotation.x=.70+c*.13}body.position.y=4.55-c*.35};pose(0);
 return {M,look:[eye],tgt:[0,2.6,0],dist:22,inside:[],
  anim:t=>{tu.rotation.y=Math.sin(t*.4)*.9;ar.rotation.x=-.6+.6*Math.sin(t*.6);pose(.5+.5*Math.sin(t*.5))},
  INFO:[['opt','感測罩頸座','砲塔頂後方左側（右側是檢修艙蓋）加高一段鑄造頸座，離三聯砲搖架、砲管後座和抬高曲射的範圍都遠，視線又能越過砲塔前緣。座圈上是電動旋轉環，後方一條裝甲電纜套管接回砲塔。'],
  ['eye','圓頂感測罩（AI 的眼睛）','胖墩墩的半球鑄鋼罩，正面一扇紅色鏡片窗，不管砲塔朝哪，它都會轉過來盯著你。罩內是短基線雙鏡測距光學頭。看得到你就平射三連發；被地形擋住時，就用它量好的座標算彈道改曲射。【弱點】打掉它只能靠友軍回報座標，準度大降。'],
  ['tur','扁平砲塔','前寬後窄的低矮鑄造砲塔，兩側厚頰甲之間的開槽裝搖架。原本車長坐的地方換成射控計算機和一具旋轉潛望鏡，裡面沒有人。'],
  ['feed','自動裝填尾艙','三具彈鼓、兩支推彈液壓缸，三條裝甲供彈槽越過砲塔頂接到三根砲管後面；艙頂三片洩壓板，殉爆時往上洩。【弱點】打掉它，裝填時間變成兩倍半。'],
  ['gun','三聯裝火砲','共用搖架的三根膛線砲管，各有復進筒與雙室制退器，開砲前停步蹲低架砲。'],
  ['eng','引擎艙','柴油引擎、散熱格柵與風扇、左右各一個油箱蓋，兩支排氣管裝消焰筒。排氣管往後平伸，砲塔才能轉一整圈。【弱點】打掉它就走不動，還可能油料起火。'],
  ['hull','鑄造車體與動力','上寬下窄的兩件式鑄造車體，外面一片片弧面甲板，兩側各三格彈藥箱。柴油引擎驅動液壓泵，供骨盆兩側的髖關節液壓馬達與腿上的作動筒。']]}}},
{id:'lb',n:'報喪人 Leichenbitter（雲梯觀測車）',build(root,add,PAL){
 const C=PAL.slate,M={};M.body=add('lb_body',C);M.jack=add('lb_jack',C);const jack=new T.Group();root.add(jack);M.pad=add('lb_pad',C,jack);
 const tg=new T.Group();tg.position.set(0,.86,-.94);root.add(tg);M.turn=add('lb_turn',C,tg);
 const el=new T.Group();el.position.set(0,.55,-.35);tg.add(el);M.l1=add('lb_l1',C,el);
 const g2=new T.Group();el.add(g2);M.l2=add('lb_l2',C,g2);const g3=new T.Group();g2.add(g3);M.l3=add('lb_l3',C,g3);
 const hd=new T.Group();hd.position.set(0,.135,2.25);g3.add(hd);M.head=add('lb_head',C,hd);
 const S=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};
 const pose=t=>{const c=t%18,up=S(2,3.5,c)-S(15.5,17,c),el2=S(3.5,6,c)-S(13.5,15.5,c),ex=S(6,8.5,c)-S(12,14,c);
  jack.position.y=.15*(1-up);tg.rotation.y=.7*el2;el.rotation.x=-.12-1.03*el2;g2.position.z=2.0*ex;g3.position.z=1.95*ex;
  hd.rotation.x=-el.rotation.x;hd.rotation.y=ex>.99?Math.sin(c*1.3)*.6:0};
 pose(10);
 return {M,tgt:[0,4.2,.6],dist:44,inside:[],anim:pose,
  INFO:[['l1','雲梯（三節）','原本是消防隊的轉盤雲梯車。AI 留下整套雲梯：轉盤左右轉、一支油缸把梯子抬到約 65°、絞盤拉鋼索把第二、三節伸出去，觀測頭最高約 14 公尺。布雷瓦勒的樹籬連灌木高約 5 公尺，地面上的敵我都看不到隔壁田；它停在樹籬後面，只把梯子伸出去越過樹籬看你。【弱點】梯子：主砲或機砲打斷就整節垮下來，報喪人變瞎。伸起來時你也看得到它冒出樹籬，那就是「要挨砲了」的訊號。'],
  ['head','梯頂觀測頭（自動保持水平）','梯子怎麼抬，頭都保持水平（原本梯頂救援籃就有這套連桿）。裝甲殼頂上一顆圓頂感測罩（罩內是會轉的光學頭，負責測距）、正面一顆大紅鏡片主鏡，右邊是無線電發報機箱，頭頂一支星形天線，用無線電發報給後方砲兵報座標（敵方的語言是摩斯密碼，你的無線電會收到一串嗶嗶聲，那就是它在報你的位置）。【弱點】觀測頭與星形天線：打掉後梯子還在，但報不出座標。'],
  ['turn','轉盤、升梯油缸、伸梯絞盤','轉盤上的控制櫃是大腦（側面散熱百葉），接收梯頂觀測頭的影像與測距，算好座標再交給梯頂的發報機。下方一支粗油缸抬梯、前面的絞盤拉鋼索伸梯；控制櫃旁一支短天線是備援無線電（梯子被打斷時改用它發報，但看不到樹籬另一邊）。【弱點】控制櫃。'],
  ['body','車體與動力','底盤原本是中型消防車：車頭柴油引擎（正面格柵、兩側散熱百葉），駕駛室右後方一支直立排氣管，工作時會冒煙。取力器把引擎動力分給車身中段的液壓泵，轉盤、油缸、支腳全靠它；旁邊是油箱和蓄壓器。駕駛室的窗全部焊上鋼板，只留觀察縫與一顆行車用紅眼，方向盤柱接著轉向伺服。後段兩側是原本的器材箱，車尾一捲電話線（被干擾時改拉有線）。【弱點】引擎與液壓泵：打掉就收不回梯子、也開不走。整台幾乎沒有裝甲，機砲就打得穿。'],
  ['jack','四支支腳','伸梯前一定要先放下四支支腳（不然 14 公尺的梯子一伸就翻車），所以它要先停好、放腳、才升梯，整套約 8 秒：這段時間最好打。收梯也要一樣久，所以被你逼近時它逃不快。']]}}},
{id:'gs',n:'墓碑 Grabstein（破籬重戰車）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','hgun','eng','trkL','trkR','rad'])M[k]=add('gs_'+k,C);
 const pl=new T.Group();pl.position.set(0,.4,1.34);root.add(pl);const plow=add('gs_plow',C,pl);plow.position.set(0,-.4,-1.34);M.plow=plow;
 const tu=new T.Group();tu.position.set(0,1.01,.15);root.add(tu);M.tur=add('gs_tur',C,tu);M.feed=add('gs_feed',C,tu);M.eye=add('gs_eye',C,tu);
 const gn=new T.Group();gn.position.set(0,.19,.225);tu.add(gn);M.tgun=add('gs_tgun',C,gn);
 return {M,tgt:[0,1,0],dist:22,inside:[],
  anim:t=>{pl.rotation.x=-.16*Math.max(0,Math.sin(t*.8));tu.rotation.y=Math.sin(t*.45)*.9;gn.rotation.x=-.08*Math.sin(t*.7)},
  INFO:[['hull','鑄造車體（Char B1 bis）','高厚圓肩的「墓碑」鑄造車體，保留正面厚重剪影、駕駛橫縫紅鏡與出廠規格遮光前燈；右側有車門與抓手。'],
  ['hgun','車體 7.5 公分短砲（獨立副砲）','獨立拆件的 7.5 公分短砲（空心膛線砲膛＋黃銅高低伺服＋裝甲頂蓋自動推彈器），與砲塔 4.7 公分砲同時獨立開火，專打前方目標。【弱點】打掉後車體短砲啞火。'],
  ['eng','車尾引擎與雙煙囪','圓潤引擎龜背、散熱百葉與車尾橫置消音器，接雙不對稱直立排氣煙囪。【弱點】打掉引擎起火、不能移動。'],
  ['plow','液壓破籬耙','車頭一整排鍛造鋼齒，兩支加粗液壓缸抬放（帶黃銅密封環）。墓碑不走樹籬缺口，直接撞穿土堤衝進你這塊田。【弱點】液壓缸。'],
  ['rad','左側散熱格柵','史實最大弱點：繞到左邊打這片格柵，一穿就讓引擎起火。'],
  ['trkL','左履帶與裙板','環繞車體的厚履帶與外露小路輪，裙板保留經典三個排泥槽。【弱點】打斷趴窩。'],
  ['trkR','右履帶與裙板','環繞車體的厚履帶與外露小路輪，裙板保留經典三個排泥槽。【弱點】打斷趴窩。'],
  ['tur','鑄造單人砲塔','圓肩鑄造單人砲塔，拆除人員改為旋轉伺服，頂部車長塔加裝圓頂底座。'],
  ['feed','自動裝填尾艙','砲塔後方外掛裝填尾艙，含防爆洩壓板、外露液壓推彈缸與黃銅進彈管。【弱點】打掉後裝填 ×2.5。'],
  ['eye','圓頂感測罩','車長塔頂獨立可轉向圓頂感測罩。【弱點】打掉後散布變大。'],
  ['tgun','砲塔 4.7 公分砲（主砲）','空心膛線 4.7 公分反戰車砲，附同軸機槍與黃銅高低伺服，360° 旋轉射擊。']]}}},
{id:'fm',n:'擺渡人 Fährmann（水陸迫擊砲車）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','eng','eye','trkL','trkR','prop'])M[k]=add('fm_'+k,C);
 const mo=new T.Group();mo.position.set(0,1.01,-.925);root.add(mo);M.mort=add('fm_mort',C,mo);M.feed=add('fm_feed',C,mo);
 const tb=new T.Group();tb.position.set(0,.375,.05);tb.rotation.x=-1.0;mo.add(tb);M.tube=add('fm_tube',C,tb);
 return {M,tgt:[0,1.2,-.3],dist:24,inside:[],
  anim:t=>{mo.rotation.y=Math.sin(t*.3)*1.2;const k=(t*.5)%1;tb.position.z=.05-.06*Math.max(0,1-k*8);tb.rotation.x=-1.0-.15*Math.sin(t*.3)},
  INFO:[['hull','圓肩船形車體','水陸兩用船形車體，保留護舷木、纜繩、船錨與出廠規格遮光船頭紅眼。'],
  ['eng','中段引擎與涉水煙囪','中段柴油引擎散熱格柵、兩支加高涉水排氣煙囪與呼吸管。【弱點】打掉趴窩。'],
  ['eye','圓頂感測罩','車頂獨立可轉向圓頂感測罩，替迫擊砲測距。【弱點】打掉散布變大。'],
  ['mort','12 公分重迫擊砲轉盤','後甲板轉盤、耳軸叉架與射控櫃。'],
  ['feed','8 發黃銅彈鼓與投彈臂','獨立可破壞的 8 發黃銅彈鼓與液壓投彈臂。【弱點】打掉後裝填 ×2.5。'],
  ['tube','12 公分空心迫擊砲管','滑膛空心砲口高仰角曲射砲管。'],
  ['prop','雙螺旋槳與舵','車尾兩具導流罩黃銅螺旋槳、雙舵與液壓缸。【弱點】打掉水中無法移動。'],
  ['trkL','左履帶','船底左側履帶。【弱點】打斷趴窩。'],
  ['trkR','右履帶','船底右側履帶。【弱點】打斷趴窩。']]}}},
{id:'ir',n:'鬼火 Irrlicht（水陸小車，雜魚）',build(root,add,PAL){
 const C=PAL.slate,M={};M.body=add('ir_body',C);M.eng=add('ir_eng',C);M.eye=add('ir_eye',C);
 const pg=new T.Group();pg.position.set(0,.375,-.925);root.add(pg);M.prop=add('ir_prop',C,pg);pg.rotation.x=-.55;
 const mg=new T.Group();mg.position.set(0,.41,.08);root.add(mg);M.mg=add('ir_mg',C,mg);
 return {M,tgt:[0,.55,0],dist:12,inside:[],
  anim:t=>{const c=t%10,dn=c<5?1:0;pg.rotation.x+=((dn?-.55:1.2)-pg.rotation.x)*.05;mg.rotation.y=Math.sin(t*1.7)*.85},
  INFO:[['body','開放式浴缸船體','全新重做的水陸兩用小車（VW 166 構型）：真正的凹陷開放式座艙（兩側厚船舷＋防撞護邊）、流線前鼻蓋、獨立斜架備胎（不穿模、不擋前燈）、對稱新版前燈護罩、立體輪框與船槳。'],
  ['eye','擋風框紅眼','擋風鋼框右上方獨立的紅眼感測器。【弱點】打掉後散布變大。'],
  ['eng','後置氣冷引擎與涉水排氣','封閉後置引擎蓋、散熱百葉與加高涉水直立排氣煙囪。【弱點】打掉後起火趴窩。'],
  ['mg','座艙中央伺服 MG 34','立柱從開放座艙地板強化座圈穩穩升起，架著 MG 34、75 發雙彈鼓與前防盾，避開備胎與擋風板。'],
  ['prop','可放下的螺旋槳','車尾鉸鏈法蘭座＋護環保護的三葉黃銅螺旋槳，下水放下、上岸翻收。【弱點】螺旋槳臂。']]}}},
{id:'kw',n:'哭喪婦 Klageweib（半履帶機車，雜魚）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['body','eng','eye','trkL','trkR'])M[k]=add('kw_'+k,C);
 const mg=new T.Group();mg.position.set(0,.5,-.3);root.add(mg);M.mg=add('kw_mg',C,mg);
 return {M,tgt:[0,.5,0],dist:10,inside:[],anim:t=>{mg.rotation.y=Math.sin(t*1.4)*1.3},
  INFO:[['body','半履帶機車車體、控制箱與線束','前引擎發電線拉往中央 AI 控制箱（ctl），再分送龍頭轉向伺服、左後天線與後座機槍轉座；右履帶罩前端附低姿備用彈箱。'],
  ['eng','前格柵與排氣管','車頭散熱格柵與左後防燙直立排氣管，提供行走與全車電控／供彈動力。【弱點】打掉起火趴窩。'],
  ['eye','龍頭紅眼','裝在龍頭轉向伺服支架上的獨立紅眼感測器，控制線回傳中央控制箱。【弱點】打掉散布變大。'],
  ['mg','伺服 MG 42 與電動供彈','後座圓環轉座架著 MG 42，側掛托架載大型圓筒彈鼓＋電動拉彈機（黃銅馬達蓋）＋連續黃銅彈帶直入機匣，360° 旋轉掃射無穿模。'],
  ['trkL','左履帶','左側交錯路輪小履帶。【弱點】打斷趴窩。'],
  ['trkR','右履帶','右側交錯路輪小履帶。【弱點】打斷趴窩。']]}}},
{id:'tz',n:'送葬列車 Trauerzug（鐵道裝甲軌道車）',build(root,add,PAL){
 const C=PAL.slate,M={};M.rail=add('tz_rail',PAL.conc);const car=new T.Group();root.add(car);M.body=add('tz_body',C,car);M.whl=add('tz_whl',C,car);
 const tu=new T.Group();tu.position.set(0,1.225,.4);car.add(tu);M.tur=add('tz_tur',C,tu);
 const gn=new T.Group();gn.position.set(0,.175,.275);tu.add(gn);M.gun=add('tz_gun',C,gn);
 return {M,tgt:[0,1.2,0],dist:26,grp:{cas:['rail']},inside:[],
  anim:t=>{car.position.z=Math.sin(t*.25)*1.2;tu.rotation.y=Math.sin(t*.5)*1.4;gn.rotation.x=-.1-.1*Math.sin(t*.8)},
  INFO:[['body','裝甲車體與引擎','單節的鐵道裝甲軌道車，自己有柴油引擎（後端車頂一排散熱格柵、消音器與排氣管），不用火車頭。兩端各一顆紅眼和一道觀察縫，兩個方向都能開，不必掉頭。車底一具黃銅色的軌道測量輪：鐵軌被炸斷它就會停車，不會衝出去。它沿著後方鐵路補給線來回巡邏，看到你就停下來開火。'],
  ['tur','2 公分機砲砲塔','車頂砲塔，右後方加了換匣臂和三個 20 發彈匣，打空一匣自動換下一匣。左前方一支紅鏡潛望鏡。【弱點】換匣臂：打掉後每打完一匣要停很久。'],
  ['gun','2 公分機砲與同軸機槍','對地對空都能打，在開闊的鐵道沿線射程很遠。'],
  ['whl','鐵道車輪','兩軸四個有輪緣的鐵輪。【弱點】炸斷前方鐵軌，它就被困在那一段；打斷車軸它就不能動。'],
  ['rail','鐵軌（場景）','標準軌距鐵軌、枕木與道碴，只是展示用。可以用「拿掉」鍵隱藏。']]}}},
{id:'gf',n:'墓穴 Gruft（象式重驅逐車）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','gen','cas','feed','eye','mast','trkL','trkR'])M[k]=add('gf_'+k,C);
 const gn=new T.Group();gn.position.set(0,1.225,-.05);root.add(gn);M.gun=add('gf_gun',C,gn);
 return {M,tgt:[0,1,0],dist:26,inside:[],anim:t=>{gn.rotation.y=Math.sin(t*.4)*.2;gn.rotation.x=-.04*Math.sin(t*.6)},
  INFO:[['hull','鑄造車體與加掛裝甲','接管的象式重驅逐戰車：正面 200 公釐（兩排大螺栓頭加掛裝甲），升級為圓肩鑄造底盤與出廠規格前燈。兩側粗電纜導管連往車尾電動馬達。'],
  ['gun','8.8 公分 L/71 長砲','球形防盾＋空心膛線長砲與黃銅高低伺服，左右只能轉 ±14°。穿甲力等級一最強。'],
  ['cas','後方鑄造戰鬥室','圓肩厚重固定戰鬥室，車尾兩具電動驅動馬達。'],
  ['feed','自動推彈機構','戰鬥室頂後獨立自動推彈機構與液壓缸，含黃銅管路。【弱點】打掉後裝填 ×2.5。'],
  ['eye','大型圓頂感測罩','屋頂獨立可轉向圓頂感測罩。【弱點】打掉後散布變大。'],
  ['mast','伸縮感測桅','戰鬥室頂三節伸縮桅，伏擊時升起越過樹籬看你。【弱點】感測桅。'],
  ['gen','中段引擎與發電機（弱點）','雙引擎＋發電機甲板，兩片大格柵和兩支直立排氣煙囪。【弱點】打穿發電機停擺。'],
  ['trkL','左履帶與轉向架','三組大轉向架、六個大路輪。【弱點】打斷趴窩。'],
  ['trkR','右履帶與轉向架','三組大轉向架、六個大路輪。【弱點】打斷趴窩。']]}}},
{id:'ms',n:'陵寢 Mausoleum（28 公分列車砲）',build(root,add,PAL){
 const C=PAL.slate,M={};M.rail=add('ms_rail',PAL.conc);const car=new T.Group();root.add(car);M.bog=add('ms_bog',C,car);M.car=add('ms_car',C,car);
 const gn=new T.Group();gn.position.set(0,2.0,0);car.add(gn);M.gun=add('ms_gun',C,gn);gn.rotation.x=-.3;
 return {M,tgt:[0,2,0],dist:60,grp:{cas:['rail']},inside:[],anim:t=>{const k=(t*.12)%1,a=.1+.3*Math.min(1,k*3)*(k<.8?1:Math.max(0,(1-k)*5)),d=.25*Math.max(0,1-Math.abs(k-.4)*20);gn.rotation.x=-a;gn.position.z=-d*Math.cos(a);gn.position.y=2.0-d*Math.sin(a)},
  INFO:[['gun','28 公分 K5 砲身','整張地圖最大的砲：砲管加上搖架二十多公尺長，兩支復進機。它自己沒有眼睛，只能靠前沿觀測所或報喪人報座標；一旦被標定，一發就能把一整塊樹籬田炸平。打出去的砲彈要飛很久，落點有大範圍紅色預警。'],
  ['car','車架、裝填平台與發電機','長長的箱形車架，中段凹下去是砲井，仰角拉高時砲尾沉進井裡。砲尾後方是裝填平台：原本要十幾個砲兵用吊車吊彈、人力推彈，AI 換成門形天車吊起 28 公分彈（黃銅色那顆），再用砲尾後方的液壓推彈器推進膛。車架前段是柴油發電機（側面格柵、直立排氣管），給天車、推彈器、高低機供電；平台旁是控制櫃和收報天線。【弱點】發電機、天車、控制櫃：打掉任一個就裝不了彈。'],
  ['bog','前後轉向架','兩組多軸轉向架承重。它只能在鐵軌上前後移動：炸斷鐵路，它就被困在原地。'],
  ['rail','鐵軌（場景）','後方鐵路補給線。可以用「拿掉」鍵隱藏。']]}}},
{id:'gh',n:'墳丘 Grabhügel（突擊砲）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','eng','feed','eye','skirt','trkL','trkR'])M[k]=add('gh_'+k,C);
 const gn=new T.Group();gn.position.set(0,.78,.62);root.add(gn);M.gun=add('gh_gun',C,gn);
 return {M,tgt:[0,.6,0],dist:18,inside:[],anim:t=>{gn.rotation.y=Math.sin(t*.5)*.14;gn.rotation.x=-.04-.03*Math.sin(t*.4)},
  INFO:[['hull','低矮斜角裝甲車身','接管的三號突擊砲：多面傾斜裝甲戰鬥室配低姿前裝甲護盾座，裝填手位改遙控機槍＋防盾，駕駛橫縫紅鏡與出廠規格前燈。'],
  ['eye','圓頂感測罩','車長塔頂獨立可轉向圓頂感測罩。【弱點】打掉後散布變大。'],
  ['feed','自動裝填機構','戰鬥室頂後外露自動裝填與液壓推彈缸，含黃銅管路。【弱點】打掉後裝填 ×2.5。'],
  ['eng','車尾引擎甲板與雙煙囪','圓潤引擎甲板、兩片格柵艙蓋、側面進氣口與雙不對稱直立排氣煙囪。【弱點】打掉起火趴窩。'],
  ['gun','7.5 公分 L/48 與豬頭防盾','鑄造「豬頭」防盾＋空心膛線長砲與雙室制退器，黃銅高低伺服。'],
  ['skirt','側裙板','五段掛板側裙，擋火箭與反戰車步槍。【弱點】打掉後側面易穿。'],
  ['trkL','左履帶','六對雙輪路輪與三個托帶輪。【弱點】打斷趴窩。'],
  ['trkR','右履帶','六對雙輪路輪與三個托帶輪。【弱點】打斷趴窩。']]}}},
{id:'tm',n:'安魂彌撒 Totenmesse（豹式戰車）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','eng','trk'])M[k]=add('tm2_'+k,C);
 const tu=new T.Group();tu.position.set(0,.86,-.11);root.add(tu);M.tur=add('tm2_tur',C,tu);
 const eye=new T.Group();eye.position.set(.19,.4695,-.12);tu.add(eye);M.eye=add('tm2_eye',C,eye);
 const gn=new T.Group();gn.position.set(0,.18,.44);tu.add(gn);M.gun=add('tm2_gun',C,gn);
 return {M,look:[eye],tgt:[0,.9,0],dist:24,inside:[],anim:t=>{tu.rotation.y=Math.sin(t*.4)*1.0;gn.rotation.x=-.05*Math.sin(t*.7)},
  INFO:[['hull','低伏傾斜車體與前斜甲','壓低 23 公分的一體成型傾斜車體（無穿模），搭 4 段傾斜裝甲側裙板、遙控車體機槍與精巧駕駛潛望鏡；車尾甲板裝有紅外線高壓電源箱。'],
  ['tur','低矮楔形砲塔與長尾裝填艙','窄臉內傾砲塔，後方延伸長尾裝甲自動裝填艙（兩片洩壓蓋板＋雙液壓推彈缸）；頂部裝甲遮光罩裡包著紅外線探照燈，粗高壓電纜一路拉回車尾電源箱。【弱點】紅外線燈與尾艙。'],
  ['eye','圓頂感測罩','左側帶電動旋轉座環的半球形圓頂感測罩，會轉過來盯著目標。【弱點】打掉後散布變大。'],
  ['gun','7.5 公分 L/70 長砲','防跳彈下巴防盾配修長 L/70 高速砲，穿甲強、遠距準。'],
  ['eng','車尾引擎甲板','雙圓形散熱風扇格柵、後進氣百葉與雙直立防雨帽排氣煙囪。【弱點】後面裝甲最薄。'],
  ['trk','交錯路輪','每邊八個大路輪、四排交錯，跑得快、轉向靈活。']]}}},
{id:'sh',n:'火葬堆 Scheiterhaufen（噴火戰車）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','eng','trkL','trkR'])M[k]=add('sh_'+k,C);
 const tu=new T.Group();tu.position.set(0,.875,0);root.add(tu);M.tur=add('sh_tur',C,tu);M.eye=add('sh_eye',C,tu);
 const fl=new T.Group();fl.position.set(0,.2,.4);tu.add(fl);M.fl=add('sh_fl',C,fl);
 const tr=new T.Group();tr.position.set(0,.45,-1.375);root.add(tr);M.trl=add('sh_trl',C,tr);
 return {M,tgt:[0,.8,-.8],dist:24,inside:[],anim:t=>{tu.rotation.y=Math.sin(t*.6)*.9;fl.rotation.x=-.15-.1*Math.sin(t*.9);tr.rotation.y=-Math.sin(t*.6)*.08},
  INFO:[['fl','空心火焰噴射管','鑄造防盾＋空心內凹粗噴射管與電熱點火管（紅點），越過樹籬土堤噴火。'],
  ['trl','裝甲燃料拖車（最大弱點）','斜面裝甲油槽、小柴油泵浦機、壓力錶與軟管接車尾黃銅進油口。【弱點】打穿整台起火殉爆。'],
  ['tur','圓肩鑄造砲塔與泵浦艙','砲塔後方加壓燃料泵浦艙＋壓力錶與黃銅輸油管。'],
  ['eye','圓頂感測罩','車長塔頂獨立可轉向圓頂感測罩。【弱點】打掉散布變大。'],
  ['eng','車尾引擎甲板與雙煙囪','雙層散熱風扇引擎甲板（後段隆起雙圓形風扇井）＋車尾雙不對稱直立防燙煙囪。【弱點】打掉起火趴窩。'],
  ['hull','圓肩鑄造車體與進油口','圓肩鑄造車體、遙控球座機槍、橫縫紅鏡與出廠規格遮光前燈；車尾黃銅進油口。'],
  ['trkL','左履帶','六對雙輪路輪、三個托帶輪。【弱點】打斷趴窩。'],
  ['trkR','右履帶','六對雙輪路輪、三個托帶輪。【弱點】打斷趴窩。']]}}},
{id:'tk',n:'輓歌 Totenklage（半履帶重型火箭車）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['hull','eng','eye','feed','trkL','trkR'])M[k]=add('tk_'+k,C);
 const rk=new T.Group();root.add(rk);M.rk=rk;const fr=[];
 for(const s of[-1,1])for(const z of[-1.15,-.625,-.1]){const g=new T.Group();g.position.set(s*.7,.61,z);rk.add(g);add('tk_rk',C,g);fr.push(g)}
 return {M,tgt:[0,.8,0],dist:18,inside:[],anim:t=>{const a=.15+.5*(.5+.5*Math.sin(t*.4));for(const g of fr)g.rotation.x=-a},
  INFO:[['rk','六具重型火箭發射框','車身兩側各三具鋼框夾著木製包裝箱與 28／32 公分重型火箭，附黃銅樞軸仰角伺服。【弱點】打中未射火箭會殉爆。'],
  ['feed','自動裝填吊臂與備彈架','車廂中央液壓關節吊臂、抓箱夾具與右側 3 枚備用火箭彈藥架（AI 接管後取代人力掛彈）。【弱點】打掉後裝填 ×2.5。'],
  ['hull','半履帶車體與電擊發箱','斜裝甲半履帶車身、雙開後門、電擊發箱與電纜、出廠規格遮光前燈。'],
  ['eng','車頭散熱與直立煙囪','車頭裝甲散熱口、左側消音器與直立排氣煙囪。【弱點】打掉起火趴窩。'],
  ['eye','圓頂感測罩','駕駛艙旁獨立可轉向圓頂感測罩。【弱點】打掉散布變大。'],
  ['trkL','左履帶與前輪','左側交錯路輪履帶與前輪。【弱點】打斷趴窩。'],
  ['trkR','右履帶與前輪','右側交錯路輪履帶與前輪。【弱點】打斷趴窩。']]}}},
{id:'tv',n:'報死鳥 Totenvogel（觀測機）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['body','wingL','wingR','eye'])M[k]=add('tv_'+k,C);
 const pr=new T.Group();pr.position.set(0,.875,1.35);root.add(pr);M.prop=add('tv_prop',C,pr);
 return {M,tgt:[0,1,-.5],dist:26,inside:[],anim:t=>{pr.rotation.z=t*25},
  INFO:[['body','機身與引擎','接管的鸛式輕型觀測機：飛得非常慢（幾乎能在空中停住），一塊樹籬田就能起降。原本是大玻璃座艙，AI 全部焊上鋼板，窗框還在，只留觀察縫和機頭一顆紅眼。座艙頂拉一條收發天線到垂直尾翼，用無線電發報（摩斯密碼）替地面砲兵報座標。機頭是倒 V8 氣冷引擎（前方進氣口、整流罩散熱縫、汽缸朝下所以排氣短管在兩側下方）。長長的油壓緩衝起落架，能在坑坑疤疤的田裡落地。它在你頭上慢慢繞圈，替砲兵和陵寢列車砲報座標：它在天上，砲彈就準。【弱點】引擎；機身只是鋼管和布，機砲一串就掉。'],
  ['wingL','左翼','又長又寬的高翼，整條前緣都是縫翼、後緣是開縫襟翼和副翼（所以才能飛那麼慢），布蒙皮底下看得出一根根翼肋。V 形斜撐桿撐在機身下緣，和機翼是一體的，機翼斷了會一起掉。【弱點】打斷一邊就墜落。'],
  ['wingR','右翼','和左翼相同。【弱點】打斷一邊就墜落。'],
  ['eye','機腹感測吊艙','吊在座艙正下方的小吊艙，底下倒掛一顆小圓頂感測罩，罩內光學頭往下轉著看、替砲兵測距。'],
  ['prop','螺旋槳','雙葉木槳。']]}}},
{id:'rb',n:'渡鴉 Rabe（反戰車俯衝機）',build(root,add,PAL){
 const C=PAL.slate,M={};for(const k of['body','wingL','wingR','gunL','gunR'])M[k]=add('rb_'+k,C);
 const pr=new T.Group();pr.position.set(0,1.1,1.68);root.add(pr);M.prop=add('rb_prop',C,pr);   // 槳轂：rb.py 的 HY、HZ 的一半
 return {M,tgt:[0,1.1,-.6],dist:27,inside:[],anim:t=>{pr.rotation.z=t*25},
  INFO:[['gun','兩門 3.7 公分機砲莢艙','兩翼下各吊一個莢艙，裡面是一門長管 3.7 公分機砲：砲管根部是制退彈簧和開孔散熱套，前端是雙室砲口制退器。莢艙用一根流線派龍架和四根撐桿鎖在機翼的加強板上。原本要靠地勤裝彈，AI 在外側加了一具自動換彈夾架：三夾、每夾 6 發的黃銅砲彈疊在開放式彈架裡，後面的馬達把最下面一夾推進砲膛，空夾從莢艙底下的斜槽掉出去。它從高空俯衝下來，兩門輪流開火，專打你頭頂最薄的裝甲。【弱點】莢艙：打掉一邊就只剩另一邊能開火。'],
  ['body','機身、引擎與尾翼','接管的俯衝攻擊機，機首像鳥喙：尖長的槳轂罩下面張著一個大進氣口，直立的散熱片後面是水箱和油冷器，熱氣從機腹三片調節門排出去。引擎是液冷倒 V12，兩側各六根排氣短管，右側多一個增壓器進氣口。座艙罩整個換成焊死的多角鋼板，用四道箍壓住；正面一顆主鏡頭，兩邊兩道斜的測距窗，機腹原本給俯衝瞄準用的觀測窗也換成一顆往前下方看的鏡頭。後段是無線電：天線桿、環形定向天線，和一顆往後看的小鏡頭。背脊一片疊一片的鋼板蓋住通往尾翼的鋼索與電纜，機腹後面的腹鰭同時是尾輪架。【弱點】引擎：打穿進氣口和排氣管那一段，它就掉下來。'],
  ['wing','倒鷗翼與起落架','招牌的倒鷗翼：內翼往下折、外翼往上翹，起落架就裝在最低的轉折處，所以輪腿可以做得又短又粗。後緣外掛五片小翼（襟翼與副翼），往翼尖一片比一片長，張開時像撥風羽。外翼下兩片柵條式俯衝減速板，用油壓桿頂住。內翼下各一具水冷散熱器，前面進氣、後面開門出氣。輪子包在前緣帶刃的整流罩裡，腿上一具木槳的俯衝汽笛，俯衝時被風帶著轉，那聲尖嘯就是它要來了的警報。【弱點】任一片主翼打斷，它就翻滾墜落，掛在那片翼下的機砲也跟著掉。'],
  ['prop','螺旋槳','三葉寬槳，槳葉有扭角，槳尖漆成黃色。機砲裝在槳盤外面，不用等槳葉轉開就能開火。【弱點】打壞就沒有動力。']]}}},
{id:'th',n:'鬼臉天蛾 Totenkopfschwärmer（雙旋翼直升機）',build(root,add,PAL){
 const C=PAL.slate,M={};M.body=add('th_body',C);M.eng=add('th_eng',C);
 const gt=new T.Group();gt.position.set(0,.3,.9);root.add(gt);M.gunb=add('th_gunb',C,gt);const gp=new T.Group();gp.position.set(0,-.065,.075);gt.add(gp);M.gun=add('th_gun',C,gp);   // 機頭槍塔：方向群組 → 俯仰群組。支點要和 th.py 的 GT、GP、HUB、TAU 一致（tests/check-heli.py 會核對）
 const r1=new T.Group();r1.position.set(-.175,1.375,-.35);r1.rotation.z=.22;root.add(r1);const a=new T.Group();r1.add(a);M.r1=add('th_r1',C,a);
 const r2=new T.Group();r2.position.set(.175,1.375,-.35);r2.rotation.z=-.22;root.add(r2);const b=new T.Group();r2.add(b);M.r2=add('th_r2',C,b);b.rotation.y=Math.PI/2;
 return {M,tgt:[0,1.2,-.5],dist:30,inside:[],anim:t=>{a.rotation.y=t*9;b.rotation.y=-t*9+Math.PI/2;root.position.y=Math.max(0,Math.sin(t*.4))*1.5},
  INFO:[
 ['body','鋼管機身與感測罩','接管的蜂鳥式直升機，二戰時德國真的有在用。前段是蛋形的金屬蒙皮機身，中段引擎艙只有焊接的鋼管框架、兩側開放，後面的尾桁是繃在隔框上的布。原本的座位拆掉換成感測罩：窗框還在，玻璃換成焊死的鋼板，兩側各留一條觀察縫，前面一顆紅眼。機身下掛兩枚 10 公斤小炸彈。它平常在低空繞著你飛、一串一串點射，抓到機會就直直衝過來，從你頭上丟下兩枚炸彈。'],
 ['eng','七缸星形引擎','氣冷引擎，汽缸外面一圈圈的散熱片直接吹風。直升機懸停時沒有迎面風，所以前方裝了一具罩著的風扇；廢氣收進後方的銅色集氣環，從左側一根排氣管排掉。引擎出力往上傳進變速箱，再分給兩支旋翼桅。【弱點】沒有外殼，兩側都露在外面；打壞就起火，機身會一直燒，也可能直接殉爆。'],
 ['gunb','伺服槍架','AI 加裝的電動槍架，掛在機頭底下、前輪的前面，左右各轉得開 70 度。'],
 ['gun','MG 15 機槍','7.92 公釐航空機槍，左右各一個彈鼓，俯 45 度、仰 20 度。打掉它就只剩炸彈。'],
 ['r1','右旋翼','兩支旋翼桅各向外傾約 12 度，兩副直徑約 12 公尺的旋翼互相交錯、同步反轉（這是它的招牌，不需要尾旋翼）。每副兩片木槳，槳根包鋼套；下面的連桿接到傾斜盤，推拉它改變槳葉角度來轉向和升降。【弱點】任一支旋翼打斷，它就打轉墜落。'],
 ['r2','左旋翼','和右旋翼差 90° 同步轉，兩支槳葉剛好錯開不會打到。【弱點】和另一副一樣，斷一副就墜落。']]}}},
{id:'gw4c',n:'Trauergast 弔唁者（原創四號骨幹戰車）',build(root,add,PAL){
 const A=PAL.slate,M={};
 for(const k of['hull','eng','trkL','trkR'])M[k]=add('p4_'+k,A);
 const tu=new T.Group();root.add(tu);M.tur=add('p4_tur',A,tu);M.feed=add('p4_feed',A,tu);
 const eye=new T.Group();eye.position.set(.16,1.265,-.13);tu.add(eye);M.eye=add('p4_eye',A,eye);
 const gn=new T.Group();gn.position.set(0,1.005,.42);tu.add(gn);M.gun=add('p4_gun',A,gn);
 return {M,tgt:[0,1.05,.15],dist:21,inside:[],
  anim:t=>{tu.rotation.y=Math.sin(t*.35)*.65;eye.rotation.y=t*.9;gn.rotation.x=-.04-.05*Math.sin(t*.5)},
  INFO:[
 ['hull','寬厚圓肩鑄造車體','原創鑄造弧面工業風，借四號骨幹戰車的靈魂：寬長車體、三段式重型裝甲側裙、遮光帽簷前燈、高於下車體的獨立球座機槍、橫縫紅鏡駕駛觀察窗、前甲板備用履帶片與縱向帆布捲。'],
 ['eng','引擎龜背與不對稱煙囪','寬大微隆引擎龜背、雙圓形散熱格柵、粗壯橫置消音器與雙不對稱直立排氣煙囪。'],
 ['trkL','左履帶與 6 顆大路輪','比三號多一對路輪，厚實凸包履帶。【弱點】打斷即趴窩。'],
 ['trkR','右履帶與 6 顆大路輪','厚實凸包履帶。【弱點】打斷即趴窩。'],
 ['tur','鑄造砲塔與環抱側裙','招牌環抱式間隔砲塔側裙，以黃銅雙排支架固定；打掉尾艙後砲塔後壁仍保持封閉。'],
 ['feed','自動裝填尾艙與雙推彈缸','獨立可破壞弱點：大容量傾斜彈藥艙、防爆洩壓板、雙並排外露液壓推彈缸與黃銅進彈管、後補充艙門。【弱點】打掉後裝填時間 ×2.5。'],
 ['eye','圓頂感測罩','取代原本橫向雙鏡測距儀的獨立可轉向感測罩。'],
 ['gun','7.5 公分 L/48 膛線主砲','空心內凹砲口＋螺旋膛線＋雙室砲口制退器（附深色排氣槽），左下外露黃銅高低伺服馬達。']]}}},
{id:'pz3',n:'Trauerbote 訃報使（三號戰車 M 型）',build(root,add,PAL){
 const A=PAL.slate,M={};
 for(const k of['hull','eng','trkL','trkR'])M[k]=add('p3_'+k,A);
 const tu=new T.Group();root.add(tu);M.tur=add('p3_tur',A,tu);M.feed=add('p3_feed',A,tu);add('p3_tin',A,tu);add('p3_hin',A);      // tin、hin＝砲塔裡、車裡的機構，不是部位
 const eye=new T.Group();eye.position.set(0,1.198,-.18285);tu.add(eye);M.eye=add('p3_eye',A,eye);
 const gn=new T.Group();gn.position.set(0,.94245,.4815);tu.add(gn);M.gun=add('p3_gun',A,gn);
 return {M,tgt:[0,1.0,.1],dist:19,inside:[],
  anim:t=>{tu.rotation.y=Math.sin(t*.42)*.7;eye.rotation.y=t*1.1;gn.rotation.x=-.04-.05*Math.sin(t*.6)},
  INFO:[
 ['hull','無人車體','駕駛窗裡換成鏡頭，車首多一顆低矮的紅鏡看路。機槍改遙控，旁邊有自己的彈箱。右後方折著一支維修機械臂，換履帶、換路輪都靠它。'],
 ['eng','引擎艙與涉水消音器','十二缸汽油引擎在甲板底下，左半邊的散熱器冷卻控制設備。車尾大橫筒是涉水消音器，旁邊三個口接油、電、冷卻液。'],
 ['trkL','左履帶與 6 對路輪','每側六對掛膠路輪、三個托帶輪，主動輪在前。履帶一圈 94 節，打斷就走不動。【弱點】打斷即趴窩。'],
 ['trkR','右履帶與 6 對路輪','每側六對掛膠路輪、三個托帶輪，主動輪在前。履帶一圈 94 節，打斷就走不動。【弱點】打斷即趴窩。'],
 ['tur','焊死的砲塔','側門、射擊口、車長塔的觀察窗都用鋼板焊死，邊上還留著切掉鉸鏈的疤。砲手、裝填手的位置都是機器：轉砲塔的馬達、射控機櫃、彈鼓。'],
 ['feed','裝填尾艙','接在砲塔後面的封閉裝甲尾艙。裡面左右各一具六發彈鼓，中間的鏈條推彈機把砲彈一路送進砲膛。頂上是洩爆板，補給車從後面的補彈口裝彈。【弱點】打掉後裝填時間 ×2.5。'],
 ['eye','圓頂感測罩','裝在車長塔頂的半球圓頂，會自己轉過來盯著你。正面一片紅鏡片，找目標、量距離都靠它。'],
 ['gun','5 公分 L/60 快砲','60 倍徑的細長快砲，沒有砲口制退器。砲管右邊並排一挺機槍。砲尾在砲塔裡，用電磁鐵擊發，空彈殼從尾艙後面的活門掉出去。']]}}},
{id:'tg',n:'Gevatter Tod 死神教父（原創虎式重戰車）',build(root,add,PAL){
 const A=PAL.slate,M={};
 for(const k of['hull','eng','trkL','trkR'])M[k]=add('tg_'+k,A);
 const tu=new T.Group();root.add(tu);M.tur=add('tg_tur',A,tu);M.feed=add('tg_feed',A,tu);
 const eye=new T.Group();eye.position.set(.21,1.61,-.14);tu.add(eye);M.eye=add('tg_eye',A,eye);
 const gn=new T.Group();gn.position.set(0,1.19,.475);tu.add(gn);M.gun=add('tg_gun',A,gn);
 return {M,tgt:[0,1.25,.15],dist:25,inside:[],
  anim:t=>{tu.rotation.y=Math.sin(t*.28)*.55;eye.rotation.y=t*.7;gn.rotation.x=-.03-.04*Math.sin(t*.4)},
  INFO:[
 ['hull','寬平厚重鐵堡車體','借虎式重戰車的移動鐵堡靈魂：陡峭正面裝甲、前護樑與 4 片直立備用履帶、遮光帽簷前燈、高於下車體的獨立球座機槍、橫縫紅鏡駕駛窗、左側工具長櫃與牽引鋼纜、右側平躺備用路輪與繞行外側的黃銅主幹管。'],
 ['eng','百葉散熱甲板與鼓狀空濾罐','矩形縱向四片百葉散熱窗、車尾兩具橫臥鼓狀增壓空濾罐與矮粗雙裝甲排氣罩。'],
 ['trkL','左超寬履帶與交錯路輪','0.72 公尺超寬履帶與外 4 內 3 交錯重疊大路輪。【弱點】打斷即趴窩。'],
 ['trkR','右超寬履帶與交錯路輪','0.72 公尺超寬履帶與外 4 內 3 交錯重疊大路輪。【弱點】打斷即趴窩。'],
 ['tur','高厚圓柱馬蹄重砲塔','兩側外掛備用履帶與頂部指揮領圈；打掉尾艙後砲塔後壁仍保持封閉。'],
 ['feed','方肩彈藥庫與單主推彈軌道','獨立可破壞弱點：大容量方肩彈藥尾艙、雙格防爆洩壓蓋、單一巨型中央液壓推彈軌道與黃銅供油管、後雙扇門。【弱點】打掉後裝填時間 ×2.5。'],
 ['eye','圓頂感測罩','取代原本橫向雙鏡測距儀的獨立可轉向重型感測罩。'],
 ['gun','8.8 公分 L/56 膛線巨砲','整片橫寬厚重鑄造主防盾、空心內凹砲口＋螺旋膛線＋巨型雙室制退器（附深色排氣槽），左下外露黃銅高低齒弧鼓。']]}}},
{id:'fb',n:'斷頭台 Fallbeil（重型驅逐車）',build(root,add,PAL){
 const C=PAL.slate,M={};
 const sc=new T.Group();sc.scale.setScalar(.5);root.add(sc);
 M.hull=add('h_hull',C,sc);M.feed=add('h_feed',C,sc);M.eng=add('h_eng',C,sc);
 for(const s of[1,-1]){const tg=new T.Group();tg.position.x=s*1.6;sc.add(tg);const t=add('h_trk',C,tg);if(s>0)M.trkL=t;else M.trkR=t;
  const sg=new T.Group();sg.position.x=s*1.98;if(s<0)sg.scale.x=-1;sc.add(sg);const sk=add('h_skirt',C,sg);if(s>0)M.plL=sk;else M.plR=sk;}
 const tu=new T.Group();tu.position.set(0,1.85,2.45);sc.add(tu);M.mant=add('h_mant',C,tu);M.gun=add('h_gun',C,tu);
 const og=new T.Group();og.position.set(-.3,2.74,-.2);sc.add(og);M.opt=add('h_opt',C,og);M.eye=add('h_eye',C,og);
 return {M,tgt:[0,1.2,0],dist:28,inside:[],anim:t=>{tu.rotation.y=Math.sin(t*.4)*.15},
  INFO:[['hull','重型鑄造車體與戰鬥室','從零重做的斷頭台：雙段斜角重裝甲堡壘戰鬥室、螺栓加掛前甲、駕駛橫縫紅鏡、中央射控接線箱與線束。'],
  ['feed','自動裝填尾艙與雙推彈缸','獨立可破壞的裝甲自動裝填尾艙（洩壓蓋板＋雙液壓推彈缸＋黃銅液壓管）。【弱點】打掉後裝填 ×2.5。'],
  ['eng','車尾引擎與雙煙囪','雙圓形散熱風扇井、斜百葉進氣、發電機黃銅接頭與雙不對稱直立防燙煙囪。'],
  ['mant','重型球形防盾','鑄造裝甲護領與巨型球形防盾。'],
  ['gun','12.8 公分空心膛線巨砲','抽煙筒、雙室制退器與空心內凹膛線砲口。'],
  ['opt','圓頂感測罩底座','低姿嵌入式底座。'],
  ['eye','圓頂感測罩','獨立可轉向圓頂感測罩。'],
  ['trkL','左履帶','交錯大路輪與寬履帶。'],
  ['trkR','右履帶','交錯大路輪與寬履帶。'],
  ['plL','左側裙板','六段獨立斜角加強筋裙板。'],
  ['plR','右側裙板','六段獨立斜角加強筋裙板。']]}}}
];
