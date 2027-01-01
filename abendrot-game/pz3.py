# 單位：Trauerbote 訃報使（第一代・接管兵器・輕中戰車，敵方三號戰車）。2027-01-01 整台重做：底子照史實的 Panzer III Ausf. M（5 cm KwK 39 L/60）。
#   主人定的規矩：「第一代世界接管的所有外型要符合史實 只有必需要的 ai 代管改造」，敵方還要看得出改造成不靠人（docs/DESIGN.md）。舊版的弧面鑄造車身、五個大輪、外露推彈缸、黃銅管、直立煙囪全部拿掉。
# 尺寸（兩個以上來源對過）：車長 5.52～5.56（不含砲管；加上車尾的涉水消音器約 5.7）、含砲管 6.41、寬 2.95、高 2.50、離地約 .39～.41、履帶寬 .40 公尺，主砲俯仰 -10～+20 度。
#   historyofwar.org（weapons_panzer_III_ausf_M）、quartermastersection.com（PzIIIAsufM）、oocities.org/pentagon/2833（pziiidata）、en.wikipedia.org（Panzer III）；砲俯仰 il2sturmovik 寫 -8～+20，這裡照寬的那個檢查。
# 倍率 1.0，三個軸都不放大：實車 5.5 公尺，舊模型 5.2，雪曼也是照實車大小，放在一起剛好。碰撞、路寬不用重調。原點在砲塔座圈中心、地面高度。
# 位置直接從三面圖量（the-blueprints.com）：35148 Ausf. L 四面圖（俯視、正面、後面、車體側面；M 型的車體和砲塔跟 L 型同一套），35152 Ausf. M 側面圖（消音器、發煙罐、間隔裝甲），
#   35149 M 型砲塔、22590 M／N 五面圖。像素換公尺用下面的 Z()、Y()、ZM()、YM()。兩張側面圖用路輪間距對齊，俯視圖的寬、側面圖的長和高都對得回上面的尺寸。
# 照片對過的：worldwarphotos.info 的 Ausf. M 車尾（消音器靠左、排氣管在中間往下彎、拖纜繞過引擎甲板）與車首（備用履帶掛在車首下板）、Wikimedia Commons 的 Bovington 博物館 L 型。
# M 型的認法：抬高的涉水消音器（一具大橫筒、頂上單向排氣閥）、砲盾前和車首正面各加一片 20 公釐間隔裝甲、進氣口的涉水蓋、砲塔前角每側三管發煙罐、沒有車體側面逃生門。沒有側裙，和四號一眼分得出來。
# 走動裝置：每側 6 對路輪、3 個托帶輪、前主動輪、後誘導輪、扭力桿擺臂、頂止擋（中間四塊方的、兩端各一支尖的）、前後減震器。
#   履帶 Kgs 61/400/120：寬 40 公分、節距 12 公分，照側面圖繞一圈算出 94 節。
# 估計、不是量的：主動輪 21 齒（用節距反推，節圓半徑 .40 跟圖對得上）、內側輪盤、減震器與擺臂的厚度、引擎艙裡的配置（HL 120 TRM 十二缸 V 型、兩側散熱器、油箱，只求認得出來）、
#   座圈周圍螺栓數、煞車冷卻罩的厚度。砲膛口徑放大約半成，手機上才看得到洞。
# 第二版（主人看過第一版說「直接照著史實製作是人類方而已 ai接管後就是會改造成能不依賴人類的方式」）：底子照史實，給人用的東西全部封掉、拆掉或換成機器。
#   下面都是虛構的，每一樣都答得出「車上沒有人，這件事現在誰做」：
#   看外面、量距離（車長）：塔頂的半球圓頂感測罩 p3_eye（敵方統一的樣子，docs/DESIGN.md），正面一片紅色鏡片窗，罩內是會轉的光學頭與短基線雙鏡，量距離也靠它。車長塔五個觀察窗都補鋼板焊死。
#   裝填（裝填手）：砲塔後壁整個切掉，接一個封閉的裝甲尾艙 p3_feed；外面只有裝甲板、頂上兩片洩爆板、後面兩個有蓋的補彈口（補給車來補）和有活門的拋殼口。
#     裡面左右各一具六發旋轉彈鼓、中間一條彈槽與鏈條推彈機，前半截放在組員空出來的砲塔裡。一發怎麼從彈鼓走到砲膛、再怎麼把空彈殼送出去，寫在 p3_tin 那一段。
#     配置參考 AMX-13：砲塔尾艙左右兩具六發彈鼓共 12 發、夾著中間的裝填機構，打完要退下來從車外補，空彈殼從砲塔後方的小門拋出。
#     來源：wiki.warthunder.com/AMX-13（尾艙兩具六發）、tankmuseum.org/tank-nuts/tank-collection/amx-13（共 12 發、打完要退出戰鬥補彈）、forum.finescale.com 241971（後方小門拋殼，只有這一處提到）。
#     藥筒長 .419 公尺（50×419R）有出處；整發 .56、後座 .28 公尺是估的。半自動立楔砲閂、電擊發：en.wikipedia.org/wiki/5_cm_KwK_39 一系的條目，沒有第二個來源。
#   轉砲塔、俯仰、擊發（砲手）：砲塔裡的方向機咬座圈齒環、俯仰機咬砲尾的扇形齒板、電磁鐵擊發，都聽射控機櫃的；電與訊號從車體的旋轉接線柱上來。
#   開車（駕駛）：觀察窗裡換成鏡頭座，車首加一顆低矮的前視紅鏡；轉向與變速由左檢修蓋上的控制箱和兩支推桿做，鎧裝電纜沿車體左側到引擎艙。艙頂那片焊死的蓋板底下是控制機櫃。
#   車體機槍（機槍手）：遙控座，瞄準鏡頭跟槍身鎖在一起，右擋泥板的彈箱供彈。   通訊（無線電手）：砲塔頂的長天線與資料鏈天線。
#   修車：右後擋泥板一支折疊的維修機械臂，旁邊是備用履帶節與路輪架；引擎艙蓋的把手換成給夾爪夾的圓柱頭。手工具、木塊、千斤頂、拖纜、帆布全拿掉。
#   搖曲柄起動：左擋泥板兩支壓縮空氣瓶。熄火時的電：蓄電池箱與輔助發電機。滅火：自動滅火瓶接進引擎艙。加油、充電、冷卻：車尾三個口的補給面板。控制設備散熱：引擎甲板左半邊的散熱器。
#   艙門、射擊口、側面觀察窗、檢修蓋：整塊鋼板焊死，留著焊道與切掉鉸鏈的疤。
# 高度的限制：主砲壓到 -10 度轉一圈，擋泥板前後半段的東西最高只能到 1.5 公尺上下、引擎甲板前半只能到 1.61，所以機械臂折成並排、散熱器做得跟原廠艙蓋一樣薄。
# 零件（各自獨立，可以單獨打掉）：p3_hull 車體、p3_eng 引擎甲板與消音器、p3_trkL／p3_trkR 履帶與輪子、p3_tur 砲塔、p3_feed 裝填尾艙、p3_eye 圓頂感測罩、p3_gun 主砲。
#   另外兩份是裡面的機構，不是部位：p3_tin 砲塔內（跟著砲塔轉，命中算砲塔）、p3_hin 車內（命中算車體）。百科對焦切開外殼時它們留著（mobile.js 的 works）。
#   打掉 p3_eng 看得到引擎與散熱器，打掉 p3_tur 看得到控制機櫃與方向機，打掉 p3_eye 剩軸承環，打掉 p3_feed 從切開的砲塔後端看得到彈鼓與推彈機，打掉 p3_gun 看得到搖架座。
# 轉軸（公尺，遊戲裡寫一半，改了要同步 vmodels.js）：p3_gun 砲耳 (0, 1.885, .963)、p3_eye 車長塔中心 (0, 2.396, -.366)；p3_tur、p3_feed 繞原點轉。
# 履帶要會轉：零件編號（履帶板 20、導齒 23、主動輪的齒 25）、輪子的位置與半徑抄在 abendrot-godot/tools/roll_mesh.gd 的 SPEC，這裡改了那邊要跟著改（執行時會印出來）。
# 執行（cwd＝abendrot-game）：blender --background --python pz3.py（加 -- --count 會印面數與材質比例）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import dome

def put(o,key,id,sm=35,kind=None):
    if isinstance(key,tuple):key,kind=key
    return reg(o,key,sm,kind,id)
def frame(d):
    w=V(d).normalized();u=V((0,1,0)).cross(w)
    u=u.normalized() if u.length>.05 else V((1,0,0));return u,w.cross(u),w
def lat(prof,p,d,n,key,id,cap0=False,cap1=False,sm=40,kind=None,turn=.5):
    """沿 d 方向的旋轉體。prof＝[(沿軸距離, 半徑)…]，從背面走到正面，走向的右手邊是外面，所以凹進去的洞、錐面也能直接接著寫；兩端要不要封由 cap 決定"""
    u,v,w=frame(d);p=V(p);vs=[];fs=[];R=[]
    for t,r in prof:
        if r<1e-4:R.append([len(vs)]*n);vs.append(P(*(p+w*t)));continue
        R.append(list(range(len(vs),len(vs)+n)))
        for j in range(n):
            a=2*pi*(j+turn)/n;vs.append(P(*(p+w*t+u*math.cos(a)*r+v*math.sin(a)*r)))
    for a,b in zip(R,R[1:]):
        for j in range(n):
            q=[a[j],a[(j+1)%n],b[(j+1)%n],b[j]];f=[]
            for k in q:
                if k not in f:f.append(k)
            fs.append(tuple(f))
    if cap0:fs.append(tuple(reversed(R[0])))
    if cap1:fs.append(tuple(R[-1]))
    return put(mesh('lat',vs,fs),key,id,sm,kind)
def rod(a,b,r0,r1,key,id,n=6,cap0=False,cap1=True):
    a,b=V(a),V(b);return lat([(0,r0),((b-a).length,r1)],a,b-a,n,key,id,cap0,cap1,sm=50)
def pipe(pts,r,key,id,n=6,bore=0):
    """折彎的管子，轉角斜接。bore＞0＝最後一端是開口，往內凹這麼深"""
    pts=[V(p) for p in pts];vs=[];fs=[];u,v,_=frame(pts[1]-pts[0])
    for i,p in enumerate(pts):
        d=((pts[min(i+1,len(pts)-1)]-p).normalized()+(p-pts[max(i-1,0)]).normalized()).normalized()
        u=(u-d*u.dot(d)).normalized();v=d.cross(u)
        vs+=[P(*(p+u*math.cos(2*pi*j/n)*r+v*math.sin(2*pi*j/n)*r)) for j in range(n)]
    for i in range(len(pts)-1):
        for j in range(n):fs.append((i*n+j,i*n+(j+1)%n,i*n+n+(j+1)%n,i*n+n+j))
    if not bore:fs.append(tuple(range(len(vs)-n,len(vs))))
    put(mesh('pipe',vs,fs),key,id,50)
    if bore:
        d=(pts[-1]-pts[-2]).normalized();lat([(0,r),(0,r*.72),(-bore,r*.66),(-bore,0)],pts[-1],d,n,'dk',id+1,sm=30,kind=0)
def slab(poly2,x0,x1,key,id,skip=(),sm=30,kind=None):
    """側面圖（z,y）上的多邊形往左右長成一塊板；skip＝不做的邊（看不到的）"""
    A=sum(poly2[i-1][0]*poly2[i][1]-poly2[i][0]*poly2[i-1][1] for i in range(len(poly2)))
    if A>0:poly2=poly2[::-1]
    x0,x1=min(x0,x1),max(x0,x1);n=len(poly2);vs=[P(x0,y,z) for z,y in poly2]+[P(x1,y,z) for z,y in poly2]
    fs=[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n) if i not in skip]+[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    return put(outw(mesh('slab',vs,fs)),key,id,sm,kind)
def outw(o):
    """開口的凸形零件：每個面都朝外。blib 的 fix() 遇到沒有底的零件會有幾個翻到裡面去"""
    b=bmesh.new();b.from_mesh(o.data);c=sum((v.co for v in b.verts),V((0,0,0)))/len(b.verts);b.normal_update()
    for f in b.faces:
        if f.normal.dot(f.calc_center_median()-c)<0:f.normal_flip()
    b.to_mesh(o.data);b.free();return o
def block(w,h,d,c,key,id,rot=(0,0,0),taper=1,bottom=False):
    """方塊；底面貼在別的東西上，預設不做"""
    o=box('bx',w,h,d,c,rot,b=0,taper=taper)
    if not bottom:
        b=bmesh.new();b.from_mesh(o.data);b.faces.ensure_lookup_table();bmesh.ops.delete(b,geom=[b.faces[0]],context='FACES');b.to_mesh(o.data);b.free()
    return put(o,key,id)
def bolt(p,d,r=.0085,key='m',id=9,h=.006,n=4):lat([(0,r*1.15),(h*1.3,0)],p,d,n,key,id,sm=20)          # 遠看只有一個點：四片三角面就夠
def strip(prof,x0,x1,key,id,kind=None,sm=30):
    """側面圖上的折線往左右長成一片鐵皮；prof 從上往下、從後往前走時，外面在左手邊"""
    X_=[x0,x0+.04,x1-.04,x1];vs=[P(x,y,z) for z,y in prof for x in X_]                  # 兩側各多切一條：環境陰影只暗在牆角，不會整片變黑
    return put(mesh('strip',vs,[(i*4+j,i*4+j+4,i*4+j+5,i*4+j+1) for i in range(len(prof)-1) for j in range(3)]),key,id,sm,kind)
def plate(c,n,w,h,t,key,id,up=(0,1,0),bev_=.0,kind=None,corner=.0):
    """貼在面上的平板：中心 c、朝 n、寬 w（左右或前後）、高 h、厚 t；corner＝切角；背面不做"""
    n=V(n).normalized();u=V(up)-n*V(up).dot(n);u.normalize();r=u.cross(n);c=V(c);q=[]
    for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1)):
        a,b=sx*w/2,sy*h/2
        if corner:
            e=[(a-sx*corner,b),(a,b-sy*corner)];q+=e if sx*sy<0 else e[::-1]
        else:q.append((a,b))
    if corner:q=[q[1],q[0]]+[q[3],q[2]]+[q[5],q[4]]+[q[7],q[6]]
    m=len(q);f=lambda a,b,s,k:P(*(c+r*a*s+u*b*s+n*k));s=1-bev_
    q.sort(key=lambda v:math.atan2(v[1]/h,v[0]/w))
    vs=[f(a,b,1,-.002) for a,b in q]+[f(a,b,s,t) for a,b in q]
    return put(outw(mesh('plate',vs,[(i,(i+1)%m,(i+1)%m+m,i+m) for i in range(m)]+[tuple(range(m,2*m))])),key,id,25,kind)

# ---------------- 補幾個工具 ----------------
def face(q,out,key,id,kind=None,nx=1,ny=1,sm=30):
    """四個角圍成的一片面，朝 out。nx、ny＝切幾格：大片面多切幾刀，環境陰影只暗在牆角"""
    a,b,c,d=(V(p) for p in q)
    if (b-a).cross(d-a).dot(V(out))<0:b,d=d,b;nx,ny=ny,nx
    vs=[P(*(a.lerp(b,i/nx).lerp(d.lerp(c,i/nx),j/ny))) for j in range(ny+1) for i in range(nx+1)];w=nx+1
    return put(mesh('face',vs,[(j*w+i,j*w+i+1,(j+1)*w+i+1,(j+1)*w+i) for j in range(ny) for i in range(nx)]),key,id,sm,kind)
def away(vs,fs,c,key,id,sm=30,kind=None,inward=False):
    """開口的薄殼：每個面都背對 c（inward＝面向 c）"""
    o=mesh('away',[P(*p) for p in vs],fs);b=bmesh.new();b.from_mesh(o.data);b.normal_update();c=P(*c)
    for f in b.faces:
        if (f.normal.dot(f.calc_center_median()-c)<0)!=inward:f.normal_flip()
    b.to_mesh(o.data);b.free();return put(o,key,id,sm,kind)
def holed(a,b,d,cuts,out,key,id,kind=None):
    """從 a 往 b（u）、往 d（v）的長方板，挖掉幾個方孔 (u0,u1,v0,v1)，單位公尺"""
    a,b,d=V(a),V(b),V(d);U,W=(b-a).normalized(),(d-a).normalized();L,H=(b-a).length,(d-a).length
    us=sorted({0,L,*(x for c in cuts for x in c[:2])});ws=sorted({0,H,*(x for c in cuts for x in c[2:])});ix={};vs=[];fs=[]
    def at(u,w):
        if (u,w) not in ix:ix[u,w]=len(vs);vs.append(P(*(a+U*u+W*w)))
        return ix[u,w]
    for u0,u1 in zip(us,us[1:]):
        for w0,w1 in zip(ws,ws[1:]):
            m=((u0+u1)/2,(w0+w1)/2)
            if not any(c[0]<m[0]<c[1] and c[2]<m[1]<c[3] for c in cuts):fs.append((at(u0,w0),at(u1,w0),at(u1,w1),at(u0,w1)))
    if U.cross(W).dot(V(out))<0:fs=[f[::-1] for f in fs]
    return put(mesh('holed',vs,fs),key,id,25,kind)
def bar(a,b,w,h,n,key,id,kind=None,ends=True):
    """貼在面上的長條：從 a 到 b、寬 w、往 n 方向凸出 h；貼面的那一邊不做"""
    a,b,n=V(a),V(b),V(n).normalized();d=(b-a).normalized();r=d.cross(n).normalized()*(w/2)
    R=[[p-r-n*.002,p-r+n*h,p+r+n*h,p+r-n*.002] for p in(a,b)];m=[*R[0],*R[1]]
    return away(m,[(0,1,5,4),(1,2,6,5),(2,3,7,6)]+([(0,1,2,3),(4,5,6,7)] if ends else []),(a+b)/2,key,id,20,kind)
def cushion(c,n,up,w,h,t,key,id,kind=None,corner=.05,lip=.02):
    """艙蓋：圓角、邊緣往中間收一圈的厚蓋子。c 在貼合面上"""
    n,up=V(n).normalized(),V(up);u=(up-n*up.dot(n)).normalized();r=u.cross(n);c=V(c);R=[]
    for k,z in((0,-.002),(0,t*.55),(lip,t)):
        a,b=w/2-k,h/2-k;q=[(a-corner,-b),(a,-b+corner),(a,b-corner),(a-corner,b),(-a+corner,b),(-a,b-corner),(-a,-b+corner),(-a+corner,-b)]
        R.append([c+r*x+u*y+n*z for x,y in q])
    return away(sum(R,[]),[(k*8+i,k*8+(i+1)%8,k*8+8+(i+1)%8,k*8+8+i) for k in range(2) for i in range(8)]+[tuple(range(16,24))],c-n*.05,key,id,35,kind)

def patch(c,n,w,h,t,key,id,up=(0,1,0),kind=0,corner=.0,cuts=()):
    """戰場上補焊的鋼板：四邊一圈粗焊道；cuts＝板邊外面留下的切痕（原本鉸鏈、把手被切掉的地方）[(往右, 往上)…]"""
    n=V(n).normalized();c=V(c);u=(V(up)-n*V(up).dot(n)).normalized();r=u.cross(n);plate(c,n,w,h,t,key,id,up=up,kind=kind,corner=corner)
    for sg in(1,-1):
        bar(c+u*(sg*h/2)-r*(w/2+.008),c+u*(sg*h/2)+r*(w/2+.008),.026,t*.75,n,'m',id,2,False);bar(c+r*(sg*w/2)-u*(h/2),c+r*(sg*w/2)+u*(h/2),.026,t*.75,n,'m',id,2,False)
    for x,y in cuts:plate(c+r*x+u*y,n,.070,.048,.009,'dk',id,up=up,kind=0);plate(c+r*x+u*y+n*.008,n,.046,.020,.006,'copper',id,up=up,kind=0)
def lens(c,n,r,id,key='red',body='dk'):
    """一顆鏡頭：座圈往外凸、玻璃縮在裡面"""
    lat([(-.004,r*1.30),(.020,r*1.30),(.026,r*1.18),(.026,r),(.008,r*.94)],c,n,10,body,id,sm=35,kind=0);lat([(.008,r*.95),(.016,r*.55),(.019,0)],c,n,8,key,id,sm=50,kind=None if key=='red' else 0)

# ---------------- 圖上的座標 → 公尺 ----------------
K=.00515                                            # L 型四面圖：側面圖一像素。用路輪直徑 .52 校正，全長 1074 像素＝5.53、全高 480 像素＝2.47、俯視圖寬 571 像素＝2.94，三個方向都對得上
Z=lambda px:(722-px)*K                              # 722＝砲塔座圈中心
Y=lambda py:(533-py)*K                              # 533＝地面
KM=K*110.6/106.8                                    # M 型側面圖（35152）：用路輪間距和上面那張對齊
ZM=lambda px:(688-px)*KM
YM=lambda py:(474-py)*KM
HW=.947                                             # 車身側板外面的半寬（正面圖）
TX,LW=1.254,.20                                     # 履帶中心離中線、履帶板半寬（Kgs 61/400：寬 40 公分）
FX0,FX1=HW,1.475                                    # 擋泥板的內外緣：全寬 2.95

# ================= 履帶與輪子 =================
BT,LH=.012,.044                                     # 帶身厚、履帶板高
RW=.26                                              # 路輪直徑 .52
YW=RW+BT+LH
ROAD=[(round(Z(a),4),round(YW,4),RW) for a in(465,575.6,686.2,796.8,907.4,1018)]
RET=[(round(Z(a),4),1.0,.155) for a in(491,738,936)]
SP0=(round(Z(309),4),round(Y(396),4));IDL=(round(Z(1146),4),round(Y(385),4),.385)
NT=21
def route(SPR):
    pts=sorted({(round(z+math.cos(pi*k/h)*r,6),round(y+math.sin(pi*k/h)*r,6)) for L,h in((ROAD,7),(RET,6),([SPR,IDL],14)) for z,y,r in L for k in range(2*h)})
    cr=lambda o,a,b:(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    def half(ps):
        h=[]
        for p in ps:
            while len(h)>1 and cr(h[-2],h[-1],p)<=1e-5:h.pop()
            h.append(p)
        return h[:-1]
    return half(pts)+half(pts[::-1])
def grow(pl,o):
    out=[];n=len(pl)
    for i in range(n):
        a,b,c=V(pl[i-1]),V(pl[i]),V(pl[(i+1)%n]);p=(b-a).normalized();q=(c-b).normalized();m=V((p.y+q.y,-p.x-q.x)).normalized()
        out.append(tuple(b+m*(o/max(.5,m.dot(V((p.y,-p.x)))))))
    return out
def stations(pl,n):                      # 沿外緣等距 n 點：(z, y, 走向)
    L=[math.dist(pl[i],pl[(i+1)%len(pl)]) for i in range(len(pl))];T=sum(L);out=[]
    for k in range(n):
        s=(k+.5)*T/n;i=0
        while s>L[i]:s-=L[i];i+=1
        a,b=V(pl[i]),V(pl[(i+1)%len(pl)]);q=a.lerp(b,s/L[i]);out.append((q.x,q.y,(b-a).normalized()))
    return out,T/n
r_=.385;NL=round(sum(math.dist(a,b) for a,b in(lambda p:zip(p,p[1:]+p[:1]))(grow(route((*SP0,r_)),BT)))/.12)        # 節距 12 公分
for _ in range(20):r_=stations(grow(route((*SP0,r_)),BT),NL)[1]*NT/2/pi-BT*.5
SPR=(*SP0,round(r_,4));inner=route(SPR);outer=grow(inner,BT);ST,PITCH=stations(outer,NL)
print('履帶',NL,'節，一節',round(PITCH,4),'公尺，roll_mesh 的 w：',[list(q) for q in ROAD+RET+[SPR,IDL]])
GAPS=sorted(((math.atan2(b[1]-SPR[1],b[0]-SPR[0])+math.atan2(a[1]-SPR[1],a[0]-SPR[0]))/2 for a,b in zip(ST,ST[1:]+ST[:1]) if a[0]>SPR[0]+.25 and b[0]>SPR[0]+.25),key=abs);GAP=GAPS[0]
def solid(vs,fd,key,id,sm=20,kind=None):
    """fd＝[(頂點序號, 該朝哪邊)…]"""
    fs=[]
    for f,d in fd:
        a,b,c=(V(vs[i]) for i in f[:3]);fs.append(f if (b-a).cross(c-a).dot(V(d))>0 else f[::-1])
    return put(mesh('solid',[P(*v) for v in vs],fs),key,id,sm,kind)
def link(zz,yy,d,cx,w=LW):
    """一節 Kgs 61/400：全寬的橫樑，後面接一塊窄一點的板身，兩邊露出來的帶身就是鑄件上的開口"""
    n=V((0,-d.x,d.y));t_=V((0,d.y,d.x));o=V((cx,yy,zz));Q=lambda t,h,x:o+t_*t+n*h+V((x,0,0));X=V((1,0,0));b=w*.60;f0,f1,g=-.012,.040,-.050
    vs=[Q(f0,-.002,-w),Q(f0,-.002,-b),Q(f0,-.002,b),Q(f0,-.002,w),Q(f0+.008,LH,w),Q(f0+.008,LH,-w),Q(f1,-.002,w),Q(f1,-.002,-w),Q(f1-.010,LH,w),Q(f1-.010,LH,-w),Q(f0+.004,.024,-b),Q(f0+.004,.024,b),Q(g,-.002,-b),Q(g,-.002,b),Q(g,.018,-b),Q(g,.018,b)]
    solid(vs,[((5,4,8,9),n),((6,8,9,7),t_),((0,1,2,3,4,5),-t_),((3,6,8,4),X),((0,7,9,5),-X),((10,11,15,14),n),((1,10,14,12),-X),((2,11,15,13),X),((12,13,15,14),-t_)],'m',20,20,2)
def horn(zz,yy,d,cx):
    n=V((0,-d.x,d.y));t_=V((0,d.y,d.x));o=V((cx,yy,zz));Q=lambda t,h,x:o+t_*t+n*h+V((x,0,0));X=V((1,0,0))
    vs=[Q(t,h,x) for h,e,u in((-BT+.004,.040,.028),(-BT-.075,.014,.014)) for t,x in((-e,-u),(e,-u),(e,u),(-e,u))]
    solid(vs,[((4,5,6,7),-n),((0,1,5,4),-X),((1,2,6,5),t_),((2,3,7,6),X),((3,0,4,7),-t_)],'m',23,20,2)
def trk(s):
    cur[0]='p3_trk'+('L' if s>0 else 'R');o=(s,0,0);X=lambda d:s*(TX+d)
    def L(prof,z,y,n,key,id,**k):return lat(prof,(s*TX,y,z),o,n,key,id,**k)
    for i,(z,y,r) in enumerate(ROAD):              # 路輪一對兩片：橡膠胎緣＋淺碟鋼盤，導齒從中間過
        L([(-.135,r*.72),(-.135,r),(-.040,r)],z,y,9,'dk',40+i,sm=40,kind=0)
        L([(-.060,r*.74),(-.060,r*.16)],z,y,7,'d',40+i,sm=30,kind=0)
        L([(.040,r*.80),(.040,r),(.137,r),(.142,r*.765)],z,y,12,'dk',40+i,sm=40,kind=0)
        L([(.142,r*.765),(.124,r*.72),(.112,r*.46),(.126,r*.32),(.168,r*.27),(.174,r*.16)],z,y,12,'a' if i%3 else 'c',48+i,cap1=True,sm=28,kind=0 if i%3 else 7)
        for j in range(6):                         # 盤面上一圈減重孔
            a=pi/3*j+.3*i;lat([(0,.021)],(X(.1215),y+r*.605*math.sin(a),z+r*.605*math.cos(a)),o,5,'dk',48+i,cap1=True,kind=0)
    for i,(z,y,r) in enumerate(RET):               # 托帶輪：雙片、橡膠胎緣
        L([(-.120,r*.6),(-.120,r),(-.040,r),(-.040,r*.6)],z,y,7,'dk',54+i,sm=45,kind=0);L([(-.070,r*.62),(-.070,r*.2)],z,y,8,'d',57,sm=30,kind=0);L([(.040,r*.6),(.040,r),(.118,r),(.122,r*.70)],z,y,10,'dk',54+i,sm=30,kind=0)
        L([(.122,r*.70),(.108,r*.66),(.108,r*.34),(.142,r*.30),(.146,r*.15)],z,y,8,'b',57,cap1=True,sm=30,kind=0)
    z,y,r=SPR                                      # 主動輪：後期型，盤面一圈加強肋；21 齒穿過履帶的節縫
    L([(-.135,r*.80),(-.135,r*.965),(-.095,r*.965),(-.095,r*.80)],z,y,11,'d',58,sm=30,kind=0)
    L([(-.115,r*.84),(.07,r*.50)],z,y,10,'d',59,sm=40,kind=0)
    L([(.062,r*.80),(.062,r*.965),(.120,r*.965),(.128,r*.90),(.120,r*.80),(.082,r*.74),(.098,r*.42),(.150,r*.37),(.158,r*.22),(.196,r*.20),(.202,r*.10)],z,y,14,'b',58,cap1=True,sm=28)
    for i in range(10):
        a=2*pi*i/10+.1;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:(X(x),y+R*si+t*c,z+R*c-t*si);e=.011
        vs=[Q(r*.44,-e,.094),Q(r*.44,e,.094),Q(r*.79,e,.104),Q(r*.79,-e,.104),Q(r*.79,0,.126)];R_=V((0,si,c));T_=V((0,c,-si));O=V(o)
        solid(vs,[((0,3,4),O-T_),((1,2,4),O+T_),((2,3,4),R_)],'c',60,kind=0)
    for xa,xb in((.082,.104),):
        for i in range(NT):
            a=GAP+2*pi*i/NT;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:(X(x),y+R*si+t*c,z+R*c-t*si);R_=V((0,si,c));T_=V((0,c,-si));O=V(o)
            vs=[Q(R,t,x) for x in(xa,xb) for R,t in((r*.955,-.026),(r*1.125,-.010),(r*1.125,.010),(r*.955,.026))]
            fd=[((4,5,6,7),O),((0,1,5,4),-T_),((1,2,6,5),R_),((2,3,7,6),T_)];solid(vs,fd if xa>0 else fd[1:],'m',25,kind=2)
    z,y,r=IDL                                      # 誘導輪：八根輻條
    for x0,x1 in((-.135,-.055),(.055,.135)):L([(x0,r*.86),(x0,r),(x1,r),(x1+.006,r*.93),(x1,r*.86),(x0,r*.86)],z,y,14 if x0>0 else 10,'b' if x0>0 else 'd',61,sm=30,kind=0)
    L([(-.12,r*.22),(.128,r*.22),(.150,r*.17),(.186,r*.15),(.192,r*.08)],z,y,10,'a',62,cap1=True,sm=30,kind=0)
    for i in range(8):
        a=pi/4*i+.2;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:(X(x),y+R*si+t*c,z+R*c-t*si);T_=V((0,c,-si));O=V(o)
        vs=[Q(R,t,x) for R,w,x1 in((r*.19,.040,.128),(r*.87,.016,.122)) for t,x in((-w,-.05),(-w*.5,x1),(w*.5,x1),(w,-.05))]
        solid(vs,[((1,2,6,5),O),((0,1,5,4),-T_),((2,3,7,6),T_)],'c' if i%2 else 'a',63,kind=0)
    R=[[(X(dx),yy,zz) for zz,yy in pl] for dx,pl in((-LW*.96,outer),(LW*.96,outer),(LW*.96,inner),(-LW*.96,inner),(-LW*.96,outer))]
    o_=loft('belt',R,cap=False);b=bmesh.new();b.from_mesh(o_.data);bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-6);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o_.data);b.free();put(o_,'dk',38)
    for zz,yy,d in ST:link(zz,yy,d,s*TX)
    for zz,yy,d in ST:horn(zz,yy,d,s*TX)
for s in(1,-1):trk(s)

# ================= 車體 =================
cur[0]='p3_hull'
RY=1.600                                            # 戰鬥室頂
SF,SB=1.52,-.655                                    # 戰鬥室側板上緣的前、後端
DK=[(SB,1.572),(-1.735,1.555),(-2.55,1.405)]        # 引擎甲板的折線（z,y）
# 下車身側板：看得到的是路輪與托帶輪中間那一長條。分成三塊不同深淺的板，接縫燒焊
low=[(2.48,.985),(2.35,.60),(2.05,.385),(-2.25,.385),(-2.50,.64),(-2.50,1.40),(1.62,1.40),(1.72,1.27),(2.20,1.155)]
def clip(poly_,z0,z1):
    for k,sg in((z0,1),(z1,-1)):
        out=[]
        for a,b in zip(poly_,poly_[1:]+poly_[:1]):
            ia,ib=(a[0]-k)*sg>=0,(b[0]-k)*sg>=0
            if ia:out.append(a)
            if ia!=ib:t=(k-a[0])/(b[0]-a[0]);out.append((k,a[1]+(b[1]-a[1])*t))
        poly_=out
    return poly_
for s in(1,-1):
    for z0,z1,key,kd,id in((1.40,2.60,'a',0,1),(-.62,1.40,'c',0,2),(-2.60,-.62,'a',0,3)):
        q=clip(low,z0,z1);away([(s*(HW-.030),y,z) for z,y in q],[tuple(range(len(q)))],(0,.8,(z0+z1)/2),key,id,kind=kd)
    for z in(1.40,-.62):bar((s*(HW-.030),.40,z),(s*(HW-.030),1.28,z),.030,.010,(s,0,0),'c',2,0,False)           # 焊道
    bar((s*(HW-.030),.47,1.95),(s*(HW-.030),.47,-2.22),.13,.012,(s,0,0),'a',4,0)                                      # 扭力桿座的加強條
    # 最終減速箱：主動輪軸從這裡出來
    lat([(0,.33),(.030,.33),(.045,.29),(.060,.18),(.085,.16)],(s*(HW-.030),SPR[1],SPR[0]),(s,0,0),14,'a',5,cap1=True,sm=30,kind=0)
    for i in range(8):a=pi/4*i+.2;bolt((s*HW,SPR[1]+.305*math.sin(a),SPR[0]+.305*math.cos(a)),(s,0,0),.016,'m',5,.012)
    lat([(0,.15),(.025,.14),(.040,.08),(.14,.075)],(s*(HW-.030),IDL[1],IDL[0]),(s,0,0),10,'a',6,cap1=True,sm=30,kind=0)                # 誘導輪軸與調整座
    slab([(-2.06,.70),(-1.72,.55),(-1.70,.60),(-2.06,.80)],s*(HW-.03),s*(HW+.035),'m',6,kind=0)
    for i,(z,y,r) in enumerate(ROAD):                # 扭力桿擺臂（拖在後面）、軸承座、頂止擋
        pz,py=z+.36,.475;x0=s*(HW-.030)
        lat([(0,.085),(.030,.080),(.050,.050)],(x0,py,pz),(s,0,0),7,'m',7,cap1=True,sm=30)
        slab([(pz+.045,py+.045),(pz-.02,py+.062),(z-.05,y+.045),(z-.05,y-.045),(pz+.02,py-.055)],s*(HW+.005),s*(HW+.050),'dk',8,sm=40,kind=0)
        rod((s*(HW+.0),y,z),(s*(TX-.05),y,z),.045,.040,'m',8,7,cap1=True)
        if 0<i<5:slab([(z+.135,.655),(z+.030,.655),(z+.030,.745),(z+.120,.745)],x0,s*(HW+.060),'d',9,kind=0);bolt((s*(HW+.060),.70,z+.08),(s,0,0),.018,'m',9,.010)
        else:put(outw(mesh('stop',[P(x,yy,zz) for x,w in((x0,.05),(s*(HW+.065),.022)) for zz,yy in((z-w-.02,.64),(z+w-.02,.64),(z-.02+w*.5,.80),(z-.02-w*.5,.80))],[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])),'d',9,kind=0)
    for z in(Z(425),Z(983)):                          # 前後兩支減震器
        x=s*(HW+.045);rod((x,.53,z),(x,.80,z),.060,.060,'m',10,7);rod((x,.79,z),(x,1.02,z),.045,.045,'x',10,8,cap1=False);lat([(-.012,.064),(.012,.064)],(x,.80,z),(0,1,0),7,'dk',10)
        for yy in(.53,1.03):slab([(z+.055,yy-.045),(z-.055,yy-.045),(z-.055,yy+.045),(z+.055,yy+.045)],s*(HW-.030),s*(HW+.085),'a',10,kind=0)
    for z,y,r in RET:                                 # 托帶輪軸座
        lat([(0,.085),(.030,.075),(.14,.040)],(s*(HW-.030),y,z),(s,0,0),7,'a',11,cap1=True,sm=30,kind=0)
    for z in(.95,.45,-.35):bolt((s*(HW-.030),.90,z),(s,0,0),.018,'m',2,.010)
# 車底、車首
strip([(2.35,.60),(2.05,.385),(-2.25,.385),(-2.50,.64)],-(HW-.03),HW-.03,'dk',12)
face([(-.917,.985,2.48),(.917,.985,2.48),(.917,.60,2.35),(-.917,.60,2.35)],(0,-.3,1),'b',13,0,4,2)                     # 車首下板
face([(-.917,1.155,2.20),(.917,1.155,2.20),(.917,.985,2.48),(-.917,.985,2.48)],(0,1,.6),'c',14,0,4,1)                 # 車首上板（進氣口、前燈座這一段）
face([(-.917,1.285,1.66),(.917,1.285,1.66),(.917,1.155,2.20),(-.917,1.155,2.20)],(0,1,.3),'a',15,None,4,2)            # 傳動艙蓋板
bar((-.917,.985,2.48),(.917,.985,2.48),.030,.012,(0,.5,1),'a',13,0);bar((-.917,1.155,2.20),(.917,1.155,2.20),.022,.008,(0,1,.4),'a',14,0)
gn=V((0,.54,.13)).normalized();gl=lambda z,l=0:(1.285+(1.66-z)*.13/.54+l*gn.y,z+l*gn.z)
for s in(1,-1):
    y,z=gl(1.955)
    if s<0:patch((s*.475,y,z),gn,.58,.35,.020,'c',16,up=(0,0,1),kind=7,cuts=((-.17,.205),(.17,.205)))           # 右檢修蓋：沒有人會再從這裡進出，鋼板蓋過去焊死
    # 煞車冷卻的鑄造進氣罩：開口朝後
    x=s*.58
    vs=[(x+dx,yy,zz) for zz,yy,w in((2.465,.995,.12),(2.28,1.105,.12),(2.42,1.085,.085),(2.29,1.215,.085)) for dx in(-w,w)]
    away(vs,[(0,1,5,4),(4,5,7,6),(0,4,6,2),(1,5,7,3)],(x,1.05,2.35),'a',17,40,0);away(vs,[(2,3,7,6)],(x,1.1,2.40),'dk',17)
    for dx in(-.13,.13):
        for zz,yy in((2.45,1.004),(2.29,1.101)):bolt((x+dx,yy,zz),(0,.28,.17),.016,'m',17,.012)
    # 拖鉤：側板往前伸出來的耳板加一支插銷
    slab([(2.44,.98),(2.34,.70),(2.52,.74),(2.625,.80),(2.625,.88),(2.55,.95)],s*.905,s*.945,'a',18,kind=0);slab([(2.42,.95),(2.36,.74),(2.50,.76),(2.61,.81),(2.61,.87),(2.53,.93)],s*.825,s*.855,'a',18,kind=0)
    rod((s*.80,.84,2.565),(s*.97,.84,2.565),.026,.026,'m',18,7,cap0=True)
# 備用履帶：十節掛在車首下板，下面一根托架（博物館實車與 1943 年照片都這樣掛）
nn=V((0,-.13,.385)).normalized();fb=lambda y,l=0:V((0,y+l*nn.y,2.35+(y-.60)*.13/.385+l*nn.z))
for i in range(11):
    x=-.66+.132*i;c=fb(.80,.004)
    away([(x+a*.060,*(c+V((0,b*.19*.95,b*.19*.32))+nn*h).yz) for h in(0,.030) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))],[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],(x,*fb(.80,.01).yz),'m',19,20,2)
    bar((x-.032,*fb(.63,.030).yz),(x-.032,*fb(.97,.030).yz),.026,.020,nn,'dk',19,0);bar((x+.012,*fb(.72,.030).yz),(x+.012,*fb(.88,.030).yz),.040,.032,nn,'x' if i%4==1 else 'm',19,2)
c=fb(.625,.0);bar((-.90,c.y,c.z),(.90,c.y,c.z),.055,.050,nn,'a',20,0);c=fb(.945,.0);bar((-.74,c.y,c.z+.012),(.74,c.y,c.z+.012),.030,.052,nn,'d',20,0)

# 戰鬥室：側板、後段引擎艙側板（打掉引擎甲板還留著）、頂板（座圈開洞）
for s in(1,-1):
    x=s*HW
    face([(x,1.30,1.60),(x,1.30,.43),(x,RY,.43),(x,RY,SF)],(s,0,0),'a',21,None,4,2);face([(x,1.30,.43),(x,1.30,SB),(x,RY,SB),(x,RY,.43)],(s,0,0),'b' if s>0 else 'c',22,0,4,2)
    away([(x,1.30,SB),(x,DK[0][1],SB),(x,DK[1][1],DK[1][0]),(x,DK[2][1],DK[2][0]),(x,1.30,-2.58)],[(0,1,2),(0,2,3,4)],(0,1.4,-1.6),'d',23,kind=0)
    away([(s*.90,.62,SB-.02),(s*.90,DK[0][1]-.03,SB-.02),(s*.90,DK[1][1]-.03,DK[1][0]),(s*.90,DK[2][1]-.03,DK[2][0]),(s*.90,.62,-2.50)],[(0,1,2,3,4)],(0,1.1,-1.6),'d',24,kind=0,inward=True)                # 引擎艙內壁
    for a,b in zip(DK,DK[1:]):face([(s*.90,a[1]-.03,a[0]),(x,a[1]-.004,a[0]),(x,b[1]-.004,b[0]),(s*.90,b[1]-.03,b[0])],(0,1,0),'c',23,0)
    bar((x,1.545,1.50),(x,1.545,SB),.020,.008,(s,0,0),'c',21,0)                                                     # 頂板與側板的焊道
    bar((x,1.325,1.56),(x,1.325,-2.52),.055,.014,(s,0,0),'d',25,0)
    for i in range(8):bolt((x+s*.014,1.325,1.40-.28*i),(s,0,0),.015,'m',25,.010)
    bar((x,1.34,.43),(x,RY-.01,.43),.022,.009,(s,0,0),'c',21,0)
    patch((x,1.445,Z(499)),(s,0,0),.34,.20,.022,'a' if s<0 else 'c',26,kind=7 if s>0 else 0)                       # 側面觀察窗（駕駛、無線電手各一）：整塊鋼板焊死
# 頂板：圓孔到長方形邊界
def roof():
    n=28;R=.62;vs=[];fs=[]
    for k in range(n):
        a=2*pi*(k+.5)/n;c,si=math.cos(a),math.sin(a);vs.append((c*R,RY,si*R))
    for k in range(n):
        a=2*pi*(k+.5)/n;c,si=math.cos(a),math.sin(a);t=min(HW/abs(c) if abs(c)>1e-6 else 9,(SF if si>0 else -SB)/abs(si) if abs(si)>1e-6 else 9);vs.append((c*t,RY,si*t))
    co=[(HW,SF),(-HW,SF),(-HW,SB),(HW,SB)];m=len(vs);vs+=[(x,RY,z) for x,z in co]
    for k in range(n):
        j=(k+1)%n;a,b=vs[n+k],vs[n+j];f=[k,j,n+j,n+k]
        if abs(a[0]-b[0])>1e-6 and abs(a[2]-b[2])>1e-6:                              # 跨過轉角
            q=min(range(4),key=lambda q:math.dist((a[0],a[2]),co[q])+math.dist((b[0],b[2]),co[q]));f=[k,j,n+j,m+q,n+k]
        fs.append(tuple(f))
    away(vs,fs,(0,0,0),'a',27,kind=0)
roof()
lat([(-.55,.62),(0,.62)][::-1],(0,RY,0),(0,1,0),20,'d',28,sm=40,kind=0)                                     # 座圈井（往裡看）
lat([(0,0),(0,.62)][::-1],(0,RY-.55,0),(0,1,0),20,'dk',28,sm=40)
away([(.62*math.cos(2*pi*(k+.5)/20),RY-.55,.62*math.sin(2*pi*(k+.5)/20)) for k in range(20)],[tuple(range(20))],(0,0,0),'dk',28)
lat([(0,.76),(.010,.76),(.014,.74),(.014,.62)],(0,RY,0),(0,1,0),24,'m',29,sm=30)                                                     # 座圈滾珠環
for i in range(12):a=pi/6*i;bolt((.69*math.cos(a),RY+.012,.69*math.sin(a)),(0,1,0),.016,'dk',29,.005)
cur[0]='p3_hin'                                       # 車裡的機構自成一份網格：百科切開車體時不切它，命中算車體
lat([(0,.620),(.0,.596),(-.030,.596)],(0,RY-.022,0),(0,1,0),28,'x',30,sm=25,kind=2)                                      # 座圈裡面的齒環：方向機的小齒輪咬著它走
for i in range(28):a=2*pi*i/28;c_,s_=math.cos(a),math.sin(a);bar((.597*c_,RY-.050,.597*s_),(.597*c_,RY-.024,.597*s_),.050,.016,(-c_,0,-s_),'m',31,2,False)
block(.30,.34,.34,(.30,1.22,-.20),'b',30);plate((.30,1.39,-.20),(0,1,0),.22,.26,.012,'m',30,up=(0,0,1))                           # 配電箱：引擎帶的發電機、蓄電池的電都先到這裡
block(.20,.40,.46,(-.40,1.25,.05),'c',30);face([(-.299,1.08,-.14),(-.299,1.08,.24),(-.299,1.42,.24),(-.299,1.42,-.14)],(1,0,0),'dk',30)              # 駕駛機櫃：看路、走路、跟其他車對話
for i in range(4):bar((-.299,1.12+.085*i,-.12),(-.299,1.12+.085*i,.22),.044,.010,(1,0,0),'copper' if i%2 else 'm',30,2)
rod((0,1.05,.05),(0,1.52,.05),.05,.05,'m',30,8)                                                            # 旋轉接線柱：電與訊號從車體上砲塔，砲塔轉幾圈都不會絞線
for y in(1.44,1.48):lat([(0,.062),(.018,.062)],(0,y,.05),(0,1,0),9,'copper',30,cap0=True,cap1=True,sm=30)
for i in range(3):pipe([(-.30,1.38,-.08+.12*i),(-.16,1.40,-.04+.08*i),(-.04,1.36,.03+.02*i)],.014,'brass',30,5)
pipe([(.15,1.30,-.20),(.08,1.25,-.08),(.04,1.22,.03)],.016,'brass',30,5);pipe([(.30,1.30,-.37),(.30,1.34,-.55),(.34,1.30,-.72),(.36,1.06,-.80)],.016,'brass',30,5)
pipe([(-.40,1.10,.28),(-.40,1.08,.70),(-.20,1.05,1.20)],.016,'brass',30,5)                                         # 往前接轉向與變速的推桿
cur[0]='p3_hull'
# 駕駛艙頂：轉向與變速的控制箱沉在艙裡，頂上露出一片焊死的蓋板（主砲壓到最低會從這裡掃過，所以只能這麼高）
patch((.66,RY,1.22),(0,1,0),.46,.36,.018,'c',31,up=(0,0,1),kind=7);plate((.66,RY+.018,1.22),(0,1,0),.26,.16,.008,'d',31,up=(0,0,1),kind=0)
patch((-.66,RY,1.22),(0,1,0),.40,.34,.016,'a',31,up=(0,0,1))
# 正面：50 公釐主裝甲，前面隔一道空隙再加 20 公釐附加板（兩個開口各讓給機槍與觀察窗）
face([(-HW,1.285,1.60),(HW,1.285,1.60),(HW,RY,SF),(-HW,RY,SF)],(0,.2,1),'dk',32,None,4,1)
SA,SBt=V((0,1.285,Z(385)+.005)),V((0,1.642,Z(399)));sd=(SBt-SA).normalized();sn=V((0,-sd.z,sd.y));H_=(SBt-SA).length
on=lambda x,v,l=0:tuple(V((x,0,0))+SA+sd*v+sn*l)
HC=[(.97-.653-.120,.97-.653+.120,.13-.120+.005,.13+.125),(.97+.474-.150,.97+.474+.150,.05,.205)]
holed(on(-.97,0),on(.97,0),on(-.97,H_),HC,sn,'a',33)
holed(on(-.97,0,-.020),on(.97,0,-.020),on(-.97,H_,-.020),HC,-sn,'dk',33)
q=[on(x,v,l) for l in(0,-.020) for x,v in((-.97,0),(.97,0),(.97,H_),(-.97,H_))];away(q,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],on(0,.17,-.01),'c',33,kind=0)
for v in(.022,H_-.025):
    for x in(-.90,-.62,-.37,-.12,.17,.42,.67,.90):bolt(on(x,v),sn,.019,'m',33,.014)
for x in(-.80,-.40,-.08,.30,.80):                     # 附加板與車體之間的固定條
    vs=[on(x+d,H_-.004,-.004) for d in(-.035,.035)]+[(x-.035,RY+.008,SF-.06),(x+.035,RY+.008,SF-.06)];away(vs,[(0,1,3,2)],(x,1,1.5),'d',34,kind=0)
    rod(on(x,.10,-.02),(x,1.38,1.57),.022,.022,'m',34,5,cap1=False)
# 右前：球座機槍（遙控，外形不變）
B_=V(on(-.653,.135));lat([(-.030,.128),(.004,.172),(.022,.166),(.026,.125),(-.050,.100)],B_,sn,16,'d',35,sm=30,kind=0)
lat([(-.075,.095),(-.02,.118),(.030,.108),(.066,.070),(.080,.040)],B_,sn,13,'b',36,cap1=True,sm=50,kind=0)
q=B_+V((-.155,.060,0));plate(q,sn,.13,.19,.090,'c',36,kind=0,bev_=.10);lens(q+sn*.088+V((0,.030,0)),sn,.030,36);plate(q+sn*.085+V((0,-.055,0)),sn,.075,.030,.006,'dk',36)          # 遙控座：瞄準鏡頭和槍身鎖在一起，代替機槍手的眼睛
bd=V((0,.05,1)).normalized();lat([(0,.030),(.10,.030),(.105,.024),(.25,.024),(.26,.018),(.33,.018),(.33,.009),(.27,.009),(.27,0)],B_+sn*.070,bd,8,'dk',37,sm=35,kind=2)
# 左前：駕駛觀察窗改成感測窗。上下兩片厚裝甲是原廠的，中間塞一塊焊上去的鏡頭座：紅色主鏡頭、旁邊一顆測距的
c=V(on(.474,.131));plate(c-sn*.052,sn,.44,.21,.004,'dk',38);plate(c-sn*.046,sn,.34,.105,.062,'b',38,kind=0);lens(c+sn*.014+V((.085,0,0)),sn,.036,38);lens(c+sn*.014+V((-.020,0,0)),sn,.022,38,'glass');plate(c+sn*.014+V((-.110,0,0)),sn,.075,.030,.006,'dk',38)
def hood(v0,v1,d0,d1,w0,w1,key,kd=0):
    vs=[on(.474+x*w,v,l) for v,l,w in((v0,-.02,w0),(v0,d0,w0),(v1,d1,w1),(v1,-.02,w1)) for x in(-.5,.5)];away(vs,[(0,1,3,2),(2,3,5,4),(4,5,7,6),(0,2,4,6),(1,3,5,7)],on(.474,(v0+v1)/2,.01),key,39,kind=kd)
hood(.155,.250,.095,.050,.44,.40,'b');hood(.250,.290,.050,.020,.26,.20,'c');hood(.035,.108,.055,.070,.40,.40,'d')
for x in(-.19,.19):plate(on(.474+x,.130,.0),sn,.045,.07,.050,'c',39,kind=0)
# 轉向與變速致動器：壓在左檢修蓋上的控制箱，兩支推桿直接插進底下的變速箱；鎧裝電纜沿車體左側走到引擎艙
slab([(2.10,1.170),(1.79,1.246),(1.79,1.350),(2.02,1.325),(2.10,1.270)],.245,.715,'c',63,kind=7)
slab([(2.085,1.265),(2.02,1.312),(1.80,1.337),(1.80,1.362),(2.03,1.338),(2.105,1.275)],.225,.735,'a',63,kind=0)
for x in(.30,.66):
    for z in(1.86,1.99):bolt((x,1.357-(z-1.80)*.11,z),(0,1,.1),.018,'m',63,.012)
for x in(.34,.47):rod((x,1.225,2.09),(x,1.185,2.20),.036,.036,'m',63,7);rod((x,1.187,2.19),(x,1.120,2.35),.018,.018,'x',63,6,cap1=False);lat([(-.004,.045),(.016,.040)],(x,1.090,2.315),(0,.55,.32),7,'dk',63,cap1=True)
CAB=[(.715,1.29,1.90),(.80,1.30,1.86),(.990,1.345,1.80),(.998,1.40,1.70),(.985,1.500,1.52),(.976,1.512,1.30),(.976,1.512,-.50),(.985,1.50,-.64)]
pipe(CAB,.022,'brass',63,6)
for z in(1.15,.62,.08,-.40):slab([(z-.022,1.478),(z+.022,1.478),(z+.022,1.545),(z-.022,1.545)],HW,1.003,'m',63,kind=2)
# 車首前視鏡頭：低矮的裝甲盒，裡面單獨一顆紅鏡看路
slab([(2.462,.995),(2.215,1.148),(2.215,1.205),(2.33,1.205),(2.462,1.135)],-.155,.155,'a',62,kind=7)
slab([(2.480,1.130),(2.335,1.208),(2.20,1.208),(2.20,1.222),(2.34,1.224),(2.495,1.140)],-.170,.170,'c',62,kind=0)
lens((0,1.066,2.462),(0,0,1),.044,62)
for x in(-.13,.13):bolt((x,1.217,2.27),(0,1,0),.018,'m',62,.012)

# ================= 擋泥板與車外工具 =================
FP=[(2.43,1.225),(1.454,1.300),(.63,1.338),(-.594,1.338),(-1.79,1.318),(-2.47,1.285)]
fy=lambda z:next(a[1]+(b[1]-a[1])*(z-a[0])/(b[0]-a[0]) for a,b in zip(FP,FP[1:]) if b[0]-1e-6<=z<=a[0]+1e-6)
for s in(1,-1):
    for i,(a,b) in enumerate(zip(FP,FP[1:])):
        up=(0,1,0);face([(s*FX0,a[1],a[0]),(s*FX1,a[1],a[0]),(s*FX1,b[1],b[0]),(s*FX0,b[1],b[0])],up,'acaca'[i],41+i%2,7 if i in(1,3) else 0,2,3)
        face([(s*FX0,a[1]-.022,a[0]),(s*FX1,a[1]-.022,a[0]),(s*FX1,b[1]-.022,b[0]),(s*FX0,b[1]-.022,b[0])],(0,-1,0),'dk',41+i%2)
        face([(s*FX1,a[1]+.006,a[0]),(s*FX1,b[1]+.006,b[0]),(s*FX1,b[1]-.045,b[0]),(s*FX1,a[1]-.045,a[0])],(s,0,0),'c' if i%2 else 'a',43,0)
        if i:                                         # 防滑板接縫上的支架
            z,y=a;bar((s*(FX0+.01),y,z),(s*(FX1-.01),y,z),.045,.028,(0,1,0),'a',44,0)
            slab([(z+.03,1.16),(z+.03,y-.02),(z-.03,y-.02)],s*FX0,s*(FX0+.03),'d',44,kind=0)
            for x in(FX0+.12,FX1-.08):bolt((s*x,y+.028,z),(0,1,0),.016,'m',44,.008)
    for (z0,y0),(z1,y1),id in((FP[0],(2.67,1.045),45),(FP[-1],(-2.72,1.10),46)):         # 前後可掀的擋泥片、鉸鏈
        u=(0,1,.8 if z0>0 else -.8);face([(s*FX0,y0,z0),(s*FX1,y0,z0),(s*FX1,y1,z1),(s*FX0,y1,z1)],u,'a',id,7,2,3);face([(s*FX0,y0-.012,z0),(s*FX1,y0-.012,z0),(s*FX1,y1-.012,z1),(s*FX0,y1-.012,z1)],[-q for q in u],'dk',id)
        bar((s*(FX0+.02),y0,z0),(s*(FX1-.02),y0,z0),.030,.018,(0,1,0),'m',id,2)
        bar((s*FX0,y1,z1),(s*FX1,y1,z1),.022,.010,u,'c',id,0)
def onf(x,z,l=0):return (x,fy(z)+l,z)
# 前燈（Bosch 遮光燈）：左右各一盞，立在擋泥板上，電線沿著板走回車體
for s in(1,-1):
    x,z=s*1.19,1.95;y=fy(z);lat([(0,.055),(.012,.055),(.016,.028),(.075,.024)],(x,y,z),(0,1,0),6,'m',47,sm=30);yc=y+.15
    lat([(-.105,.030),(-.085,.062),(-.02,.088),(.045,.094),(.050,.100),(.072,.100),(.076,.088)],(x,yc,z),(0,0,1),10,'d',47,cap0=True,cap1=True,sm=45,kind=0)
    lat([(0,.064),(.006,.050)],(x,yc-.02,z+.075),(0,0,1),10,'c',48,cap1=True,sm=30,kind=0);plate((x,yc-.012,z+.081),(0,0,1),.085,.020,.004,'glass',48,kind=0)
    away([(x+.098*math.cos(a),yc+.098*math.sin(a),zz) for zz in(z+.07,z+.135) for a in(.25,.9,pi/2,pi-.9,pi-.25)],[(i,i+1,i+6,i+5) for i in range(4)],(x,yc,z+.1),'b',48,40,0)          # 遮光罩上半圈
    pipe([(x,y+.03,z-.02),(x-s*.03,y+.014,z-.20),(s*1.00,y+.02,z-.24),(s*.955,y+.06,z-.30)],.009,'dk',47,4)
# 左擋泥板：沒有人搖曲柄，改用兩支壓縮空氣瓶起動引擎
for x in(1.11,1.31):
    y=max(fy(1.30),fy(.50))+.095;lat([(0,.030),(.03,.062),(.075,.082),(.76,.082),(.80,.066),(.83,.030),(.87,.030)],(x,y,1.34),(0,0,-1),11,'c' if x<1.2 else 'a',53,cap0=True,cap1=True,sm=45,kind=7 if x<1.2 else 0)
    lat([(.10,.084),(.145,.084)],(x,y,1.34),(0,0,-1),11,'brass',53,sm=45)
    rod((x,y+.02,.48),(x,y+.07,.48),.020,.020,'m',53,5)
for z in(1.17,.68):
    y=fy(z);block(.46,.10,.050,(1.21,y+.050,z),('d',0),53)
    for a,b in(((.985,y+.095),(1.11,y+.196)),((1.11,y+.196),(1.31,y+.196)),((1.31,y+.196),(1.435,y+.095))):bar((a[0],a[1],z),(b[0],b[1],z),.045,.012,(a[1]-b[1],b[0]-a[0],0),'d',53,0,False)
pipe([(1.31,fy(.5)+.168,.48),(1.20,fy(.5)+.178,.46),(1.11,fy(.5)+.168,.48),(1.03,fy(.4)+.16,.40),(.955,fy(.4)+.12,.36)],.014,'brass',53,5)
# 蓄電池箱：熄火時供電給感測與控制設備
y=fy(-.14)-.006;block(.43,.20,.80,(1.20,y+.10,-.135),('a',7),54);cushion((1.20,y+.20,-.135),(0,1,0),(0,0,1),.455,.825,.022,'c',54,0,.03,.012)
for z in(.10,-.37):
    bar((1.20-.235,y+.222,z),(1.20+.235,y+.222,z),.050,.010,(0,1,0),'d',54,0);bar((1.415,y+.01,z),(1.415,y+.20,z),.050,.012,(1,0,0),'d',54,0)
plate((1.415,y+.10,-.135),(1,0,0),.28,.10,.010,'dk',54);[bar((1.424,y+.066+.034*i,-.265),(1.424,y+.066+.034*i,-.005),.014,.010,(1,.5,0),'c',54,0,False) for i in range(3)]
pipe([(1.02,y+.13,-.53),(1.02,y+.13,-.60),(.985,y+.17,-.64),(.945,y+.17,-.645)],.022,'brass',54,6)
# 自動滅火瓶：管子通進引擎艙
y=fy(-1.2)+.080;lat([(0,.025),(.02,.055),(.07,.070),(.44,.070),(.48,.040),(.53,.028)],(1.325,y,-.78),(0,0,-1),9,'m',55,cap0=True,cap1=True,sm=45,kind=0);lat([(.20,.073),(.30,.073)],(1.325,y,-.78),(0,0,-1),9,'x',55,sm=45,kind=0)
for z in(-.90,-1.16):block(.16,.07,.035,(1.325,fy(z)+.030,z),('d',0),55);bar((1.24,y+.064,z),(1.41,y+.064,z),.030,.014,(0,1,0),'d',55,0)
pipe([(1.325,y,-1.30),(1.325,y+.01,-1.38),(1.24,y+.03,-1.42),(1.135,y+.03,-1.42)],.014,'brass',55,5)
# 輔助發電機：引擎不轉也有電；短排氣管朝後
y=fy(-2.05)-.010;block(.42,.205,.50,(1.20,y+.1025,-2.05),('c',0),59);cushion((1.20,y+.205,-2.05),(0,1,0),(0,0,1),.44,.52,.016,'a',59,7,.03,.010)
lat([(0,.135),(.018,.135),(.018,.115),(.004,.110)],(1.20,y+.220,-2.05),(0,1,0),12,'m',59,sm=30);lat([(.004,.112),(.005,0)],(1.20,y+.220,-2.05),(0,1,0),12,'dk',59)
for a in(0,pi/3,2*pi/3):bar((1.20-.115*math.cos(a),y+.226,-2.05-.115*math.sin(a)),(1.20+.115*math.cos(a),y+.226,-2.05+.115*math.sin(a)),.020,.008,(0,1,0),'m',59,2,False)
plate((1.41,y+.105,-2.05),(1,0,0),.36,.13,.008,'dk',59);[bar((1.417,y+.058+.032*i,-2.22),(1.417,y+.058+.032*i,-1.88),.016,.012,(1,.5,0),'a',59,0,False) for i in range(4)]
pipe([(1.06,y+.13,-2.29),(1.06,y+.13,-2.37),(1.06,y+.135,-2.50)],.036,'dk',59,8,bore=.03)
# 右擋泥板：遙控機槍的彈箱，供彈槽繞過車首接到槍座
y=fy(1.45);block(.36,.17,.38,(-1.20,y+.080,1.44),('a',0),57);cushion((-1.20,y+.165,1.44),(0,1,0),(0,0,1),.38,.40,.018,'c',57,7,.02,.008)
for x in(-1.31,-1.09):bar((x,y+.02,1.63),(x,y+.165,1.63),.040,.010,(0,0,1),'m',57,2)
ch=[(-1.05,1.425,1.60),(-1.05,1.435,1.755),(-.985,1.440,1.815),(-.84,1.430,1.830)]
for a,b in zip(ch,ch[1:]):bar((a[0],a[1]-.035,a[2]),(b[0],b[1]-.035,b[2]),.050,.075,(0,1,0),'m',57,2)
# 備用履帶節一排、備用路輪架：維修機械臂自己拿自己換
y=fy(.55);block(.42,.030,.74,(-1.21,y+.012,.58),('d',0),58)
for i in range(8):
    z=.265+.090*i;away([(-1.21+a*.19,y+.026+(h if h else 0),z+b) for h in(0,.125) for a,b in((-1,-.030),(1,-.030),(1,.010),(-1,.010))],[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],(-1.21,y+.09,z-.01),'m',58,20,2);bar((-1.25,y+.150,z-.010),(-1.17,y+.150,z-.010),.030,.030,(0,1,0),'x' if i in(2,5) else 'm',58,2)
for x in(-1.425,-.995):bar((x,y+.085,.20),(x,y+.085,.96),.045,.014,(-1 if x<-1.2 else 1,0,0),'c',58,0)
z=-.27;y=fy(z)+.006
for k,h in enumerate((0,.112)):lat([(h,.185),(h,.25),(h+.095,.25),(h+.102,.235),(h+.098,.190)]+([(h+.070,.17),(h+.064,.10),(h+.10,.075)] if k else []),(-1.215,y,z),(0,1,0),12,'dk',49+k,cap1=bool(k),sm=30,kind=0)
h=.112;lat([(h+.1005,.187),(h+.073,.172),(h+.068,.10),(h+.104,.077),(h+.108,.040)],(-1.215,y,z),(0,1,0),12,'c',51,cap1=True,sm=28,kind=0);rod((-1.215,y-.02,z),(-1.215,y+.232,z),.022,.022,'m',51,6)
for x,dz in((-.255,0),(.24,.085),(.24,-.085)):xx=-1.215+x;bar((xx,y-.006,z+dz),(xx,y+.215,z+dz),.050,.016,(x,0,0),'a',51,0)                                      # 路輪架的三根立柱
# 維修機械臂：沒有人下車修理，換履帶板、換路輪、開引擎蓋都靠它。平常折起來貼在右後擋泥板上，比引擎甲板還低
F_=fy(-2.28);lat([(0,.135),(.030,.135),(.034,.115),(.070,.115)],(-1.345,F_,-2.27),(0,1,0),14,'m',60,cap1=True,sm=30)                    # 迴轉座
for i in range(6):a=pi/3*i;bolt((-1.345+.124*math.cos(a),F_+.030,-2.27+.124*math.sin(a)),(0,1,0),.014,'dk',60,.010)
block(.17,.075,.19,(-1.35,F_+.100,-2.27),('b',0),60)
ay=F_+.155                                            # 兩節臂桿的高度：肩、肘同一條水平線
def joint(x0,x1,y,z,r,key='m'):lat([(0,r*.72),(0,r),(x1-x0,r),(x1-x0+.008,r*.70),(x1-x0+.008,r*.30)],(x0,y,z),(1,0,0),11,key,60,cap0=True,cap1=True,sm=35);lat([(-.006,r*.45),(0,r*.55)],(x0,y,z),(1,0,0),8,'brass',60,cap0=True,sm=30)
joint(-1.442,-1.262,ay,-2.27,.088);joint(-1.442,-1.192,ay+.008,-1.25,.088)                                                                 # 肩關節、肘關節
slab([(-2.25,ay-.060),(-2.25,ay+.070),(-1.95,ay+.066),(-1.30,ay+.050),(-1.25,ay+.045),(-1.25,ay-.045),(-1.60,ay-.060)],-1.425,-1.322,'c',61,kind=0)               # 大臂
slab([(-1.27,ay-.050),(-1.27,ay+.065),(-1.50,ay+.066),(-1.83,ay+.045),(-1.83,ay-.045),(-1.55,ay-.055)],-1.300,-1.202,'c',61,kind=0)                                 # 小臂：往回折，跟大臂並排
plate((-1.425,ay,-1.78),(-1,0,0),.44,.060,.006,'d',61,kind=0)
for x,a,b in((-1.373,-2.08,-1.42),(-1.251,-1.36,-1.72)):                                                                                # 液壓缸
    t=a+(b-a)*.58;yy=ay+.086;rod((x,yy,a),(x,yy-.006,t),.028,.028,'dk',60,7,cap0=True);rod((x,yy-.006,t),(x,yy-.014,b),.015,.015,'x',60,6);block(.045,.055,.050,(x,yy-.024,a),'m',60);block(.045,.050,.045,(x,yy-.030,b),'m',60)
lat([(0,.050),(.02,.060),(.09,.060),(.10,.048),(.135,.048)],(-1.251,ay,-1.82),(0,0,-1),9,'m',60,cap1=True,sm=35)                            # 腕
block(.120,.090,.050,(-1.251,ay,-1.975),('d',0),60)
for e in(1,-1):slab([(-1.985,ay-.030),(-1.985,ay+.030),(-2.06,ay+.034),(-2.145,ay+.014),(-2.145,ay-.014),(-2.06,ay-.034)],-1.251+e*.022,-1.251+e*.054,'m',60,kind=2)      # 夾爪
pipe([(-1.445,ay-.03,-2.22),(-1.452,ay+.02,-2.05),(-1.448,ay+.03,-1.60),(-1.452,ay+.02,-1.33)],.013,'brass',60,5)
for z,x in((-1.56,-1.373),(-1.70,-1.251)):y=fy(z);block(.13,ay-.048-y,.060,(x,(y+ay-.048)/2,z),('d',0),59)                                     # 收臂時的墊座
lat([(0,.040),(.05,.045),(.09,.040)],onf(-1.06,-2.42,.060),(0,0,-1),8,'dk',46,cap0=True,cap1=True);lat([(.09,.030),(.094,.020)],onf(-1.06,-2.42,.060),(0,0,-1),7,'red',46,cap1=True,kind=0);block(.05,.05,.05,onf(-1.06,-2.44,.025),'m',46)      # 尾燈

# ================= 引擎艙裡面（打掉引擎甲板才看得到） =================
face([(-.90,.62,SB-.02),(.90,.62,SB-.02),(.90,1.56,SB-.02),(-.90,1.56,SB-.02)],(0,0,-1),'d',65,0,3,1);face([(-.90,.62,SB-.02),(.90,.62,SB-.02),(.90,.62,-2.50),(-.90,.62,-2.50)],(0,1,0),'dk',66)
face([(-.90,.62,-2.50),(.90,.62,-2.50),(.90,1.36,-2.50),(-.90,1.36,-2.50)],(0,0,1),'d',65,0,3,1)
strip([(SB,RY),(SB,1.56),(SB-.02,1.56)],-HW,HW,'c',65,0)
cur[0]='p3_hin'
lat([(0,.085),(.20,.085),(.21,.05)],(.36,.98,-.90),(0,0,1),9,'b',72,cap0=True,cap1=True,sm=35);block(.07,.16,.12,(.36,.86,-.80),'d',72)                    # 引擎帶的發電機
EZ=-1.30                                              # HL 120 TRM：十二缸 V 型汽油引擎
block(.50,.42,1.04,(0,.82,EZ),'m',67)
for s in(1,-1):
    M=V((s*.24,.50,0)).normalized();c0=V((s*.16,1.02,EZ))
    for h0,h1,w,key,kd in((0,.24,.12,'m',2),(.24,.31,.145,'d',0)):
        r=V((M.y,-M.x,0));vs=[c0+M*h+r*(x*w)+V((0,0,z*(.50 if key=='m' else .47))) for h in(h0,h1) for z in(-1,1) for x in(-1,1)];away(vs,[(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6),(4,5,7,6)],c0+M*(h0+h1)/2,key,68,kind=kd)
    for i in range(6):rod(c0+M*.20+V((s*.10,0,-.40+.16*i)),c0+M*.06+V((s*.26,-.02,-.40+.16*i)),.030,.034,'copper',69,5,cap1=False)
    rod(c0+M*.06+V((s*.27,-.03,-.46)),c0+M*.06+V((s*.27,-.03,.46)),.045,.045,'copper',69,6,cap0=True)
    block(.26,.58,.66,(s*.72,.90,-2.02),'d',70);plate((s*.72,1.19,-2.02),(0,1,0),.22,.60,.006,'dk',70,up=(0,0,1))          # 兩側散熱器
    lat([(0,.13),(.02,.13)],(s*.72,1.20,-2.02),(0,1,0),9,'m',70,cap1=True)
    block(.24,.51,.62,(s*.74,.865,-1.05),'a' if s>0 else 'dk',71)                                              # 油箱、電瓶
for z in(EZ-.28,EZ+.02,EZ+.30):lat([(0,.055),(.05,.055),(.055,.095),(.13,.095),(.14,.07)],(0,1.20,z),(0,1,0),8,'dk',72,cap1=True,sm=35)          # 化油器上的空氣濾清器
lat([(0,.22),(.05,.22),(.06,.10),(.12,.09)],(0,.98,EZ-.54),(0,0,-1),10,'m',73,cap1=True,sm=30);rod((-.50,1.02,EZ-.60),(.50,1.02,EZ-.60),.04,.04,'dk',73,6,cap0=True)

cur[0]='p3_hull'
# 車尾下板與排風口（上面那片往後伸的尾板屬於引擎艙）
face([(-.917,.40,-2.265),(.917,.40,-2.265),(.917,.64,-2.50),(-.917,.64,-2.50)],(0,-.6,-1),'b',74,0,3,1);face([(-.917,.64,-2.50),(.917,.64,-2.50),(.917,1.36,-2.50),(-.917,1.36,-2.50)],(0,0,-1),'d',75,0,4,2)
bar((-.917,1.345,-2.50),(.917,1.345,-2.50),.030,.012,(0,0,-1),'b',75,0)
for s in(1,-1):
    plate((s*.46,1.13,-2.50),(0,0,-1),.56,.25,.014,'b',75,corner=.04,kind=0)                     # 後壁檢修板：引擎甲板打掉才看得到
    for x in(.25,.67):bolt((s*x,1.13,-2.514),(0,0,-1),.018,'m',75,.012)
for i in range(7):x=-.78+.26*i;bar((x,.68,-2.50),(x,.93,-2.50),.030,.030,(0,0,-1),'d',75,0)
n_=V((0,-.235,-.24)).normalized();patch((-.12,.52,-2.382),n_,.28,.24,.020,'a',76)            # 起動曲柄口：焊死
for s in(1,-1):
    slab([(-2.42,.62),(-2.50,.62),(-2.68,.66),(-2.70,.74),(-2.60,.80),(-2.48,.80)],s*.80,s*.84,'a',77,kind=0);slab([(-2.42,.62),(-2.50,.62),(-2.68,.66),(-2.70,.74),(-2.60,.80),(-2.48,.80)],s*.90,s*.94,'a',77,kind=0);rod((s*.77,.71,-2.645),(s*.965,.71,-2.645),.024,.024,'m',77,7,cap0=True)
slab([(-2.47,.66),(-2.60,.68),(-2.70,.72),(-2.70,.78),(-2.60,.82),(-2.50,.84)],-.06,.06,'m',77)                                          # 中央拖車鉤

# ================= 引擎艙：甲板、艙蓋、兩側進氣口、尾板、涉水消音器 =================
cur[0]='p3_eng'
d1,d2=DK[:2],DK[1:]
face([(-HW,d1[0][1],d1[0][0]),(HW,d1[0][1],d1[0][0]),(HW,d1[1][1],d1[1][0]),(-HW,d1[1][1],d1[1][0])],(0,1,0),'a',1,None,6,3);face([(-HW,d2[0][1],d2[0][0]),(HW,d2[0][1],d2[0][0]),(HW,d2[1][1],d2[1][0]),(-HW,d2[1][1],d2[1][0])],(0,1,0),'c',2,0,6,3)
bar((-HW,DK[1][1],DK[1][0]),(HW,DK[1][1],DK[1][0]),.030,.010,(0,1,0),'a',2,0);bar((-HW,DK[0][1],DK[0][0]-.02),(HW,DK[0][1],DK[0][0]-.02),.040,.016,(0,1,0),'d',1,0)
def ondk(z,l=0):
    a,b=(DK[0],DK[1]) if z>DK[1][0] else (DK[1],DK[2]);t=(z-a[0])/(b[0]-a[0]);n=V((0,a[0]-b[0],a[1]-b[1])).normalized();n=V((0,abs(n.y),-abs(n.z)));return V((0,a[1]+(b[1]-a[1])*t,z))+n*l,n
def lid(x,z,w,d,t,key,id,kd,hx=()):
    p,n=ondk(z);cushion((x,p.y,p.z),n,(0,0,1),w,d,t,key,id,kd,.055,.022);q,_=ondk(z,t)
    plate((x,q.y,q.z),n,w*.62,d*.60,.006,'d' if key!='d' else 'b',id,up=(0,0,1),corner=.03,kind=0)
    for dx in hx:                                     # 原本的鉸鏈與把手換成圓柱把頭：給機械臂夾的
        q,_=ondk(z-d*.36,t);lat([(0,.030),(.022,.030),(.024,.018),(.030,.018)],(x+dx,q.y,q.z),n,8,'brass',id,cap1=True,sm=30)
# 前段三片檢修蓋、後段兩片大蓋（M 型的防彈進氣蓋，涉水時關死）
lid(-.492,-1.265,.72,.74,.040,'a',3,7,(.24,));
# 左半邊兩片檢修蓋的位置改成散熱器：冷卻控制設備，兩具風扇把熱風往上吹。砲塔底和壓低的砲盾會從上面掃過，所以做得跟原廠艙蓋一樣薄
p,n=ondk(-1.265);cushion((.475,p.y,p.z),n,(0,0,1),.74,.76,.030,'a',4,7,.05,.016)
for z in(-1.085,-1.445):
    q,_=ondk(z,.030);lat([(0,.168),(.011,.168),(.012,.145),(.002,.140)],(.475,q.y,q.z),n,14,'m',5,sm=30);lat([(.002,.142),(.003,.05),(.009,.045),(.010,0)],(.475,q.y,q.z),n,12,'dk',5,sm=30)
    for a in(.3,.3+pi/3,.3+2*pi/3):e=V((math.cos(a)*.148,0,math.sin(a)*.148));bar(V((.475,q.y,q.z))+n*.005-e,V((.475,q.y,q.z))+n*.005+e,.022,.007,n,'c',5,0,False)
for x in(.155,.795):
    for z in(-1.02,-1.50):q,_=ondk(z,.030);bolt((x,q.y,q.z),n,.018,'m',4,.008)

for s in(1,-1):
    lid(s*.525,-2.205,.64,.445,.052,'a' if s>0 else 'c',6 if s>0 else 7,0 if s>0 else 7,(-.16,.16))
    for x,z in((.885,-1.80),(.885,-2.47),(.15,-2.47)):p,n=ondk(z);block(.06,.030,.05,(s*x,p.y+.012,p.z),'m',2)                    # 吊環座
    p,n=ondk(-2.0);block(.05,.05,.10,(s*.085,p.y+.02,p.z),'m',2);p,n=ondk(-1.82);rod((s*.45,p.y+.016,p.z+.05),(s*.45,p.y+.016,p.z-.05),.014,.014,'m',2,5,cap0=True)
    for z in(-.70,-1.68):p,n=ondk(z);block(.055,.026,.055,(s*.87,p.y+.010,p.z),'m',1)
    # 兩側進氣口：箱形外罩、外面一層鐵絲網、上面壓一片涉水蓋
    x0,x1=s*HW,s*1.140;za,zb=-.675,-1.690;yb=1.385
    vs=[(x0,yb,za),(x1,yb,za),(x1,1.52,za),(x0,1.565,za),(x0,yb,zb),(x1,yb,zb),(x1,1.52,zb),(x0,1.545,zb)]
    away(vs,[(0,1,2,3),(4,5,6,7),(0,1,5,4)],(s*1.0,1.45,-1.18),'b' if s>0 else 'a',8,kind=0);face([vs[2],vs[3],vs[7],vs[6]],(0,1,0),'dk',9,4,8,1);face([vs[1],vs[2],vs[6],vs[5]],(s,0,0),'dk',10,4,8,1)
    for i in range(9):z=za+(zb-za)*i/8;k=i%4==0;bar((x1,yb+.008,z),(x1,1.515,z),.034 if k else .012,.010 if k else .006,(s,0,0),'c' if k else 'm',10,0);bar((x1,1.52,z),(x0,1.56-.002*i,z),.034 if k else .012,.008 if k else .005,(0,1,0),'c' if k else 'm',9,0)
    for yy in(yb+.010,1.510):bar((x1,yy,za),(x1,yy,zb),.022,.012,(s,0,0),'a',10,0)
    bar((x0+s*.018,1.562,za),(x0+s*.018,1.546,zb),.030,.012,(0,1,0),'a',9,0)
    rod((s*1.155,1.50,za+.03),(s*1.155,1.50,zb-.03),.016,.016,'m',10,6,cap0=True)
    lv=[(x,y,z) for z in(za-.02,zb+.02) for x,y in((s*.965,1.600-.02*(z<-1)),(s*1.085,1.600-.02*(z<-1)))];face([lv[0],lv[1],lv[3],lv[2]],(0,1,0),'a' if s>0 else 'c',11,7,3,2);face([(x,y-.014,z) for x,y,z in(lv[0],lv[1],lv[3],lv[2])],(0,-1,0),'dk',11)      # 涉水蓋：撐開著，下水前才壓下去
    bar((s*1.085,1.594,za-.02),(s*1.085,1.574,zb+.02),.020,.008,(s,0,0),'d',11,0)
    for z in(-.80,-1.18,-1.56):rod((s*.985,1.555,z),(s*.985,1.586,z),.016,.016,'m',11,5,cap1=False)
    for z in(-.95,-1.42):slab([(z+.03,1.325),(z-.03,1.325),(z-.03,1.388),(z+.03,1.388)],s*HW,s*1.10,'d',8,kind=0)
# 尾板：甲板後緣折下來兩段，往後撐出去，底下是排風口
T0,T1,T2=(-2.55,1.405),(-2.645,1.225),(-2.84,.925)
face([(-.97,T0[1],T0[0]),(.97,T0[1],T0[0]),(.97,T1[1],T1[0]),(-.97,T1[1],T1[0])],(0,1,-1),'a',11,None,4,1);face([(-.97,T1[1],T1[0]),(.97,T1[1],T1[0]),(.97,T2[1],T2[0]),(-.97,T2[1],T2[0])],(0,.6,-1),'b',12,0,5,2)
bar((-.97,T1[1],T1[0]),(.97,T1[1],T1[0]),.030,.010,(0,.8,-1),'c',12,0);bar((-.97,T2[1]+.01,T2[0]+.006),(.97,T2[1]+.01,T2[0]+.006),.030,.010,(0,.5,-1),'c',12,0)
face([(-.97,T2[1],T2[0]),(.97,T2[1],T2[0]),(.97,T2[1],-2.50),(-.97,T2[1],-2.50)],(0,-1,0),'dk',13)
tn=V((0,(T1[0]-T2[0]),-(T1[1]-T2[1]))).normalized();tail=lambda v,l=0:V((0,T1[1]+(T2[1]-T1[1])*v,T1[0]+(T2[0]-T1[0])*v))+tn*l
for s in(1,-1):
    away([(s*.97,y,z) for z,y in((-2.50,1.395),T0,T1,T2,(-2.50,T2[1]))],[(0,1,2,3,4)],(0,1.1,-2.6),'d',14,kind=0)
    for v in(.2,.5,.8):
        for x in(.70,.30):
            if s<0:q=tail(v);bolt((s*x,q.y,q.z),tn,.020,'m',12,.014)
    # 尾拖鉤與掛鉤
    q=tail(.42);block(.10,.05,.06,(s*.86,q.y,q.z-.02),'m',14);pipe([(s*.86,q.y+.0,q.z-.03),(s*.86,q.y-.02,q.z-.10),(s*.86,q.y+.06,q.z-.12)],.018,'m',14,5)
# 涉水消音器：M 型的招牌。一具大橫筒架高在尾板左半邊，頂上一個單向排氣閥，兩支排氣管從底下的排風口繞上來
MY,MZ,MR=YM(232),ZM(1243),.128
lat([(-.36,.060),(-.35,.108),(-.335,.124),(-.20,MR),(-.19,MR+.007),(-.165,MR+.007),(-.155,MR),(.155,MR),(.165,MR+.007),(.19,MR+.007),(.20,MR),(.335,.124),(.35,.108),(.36,.060)],(.605,MY,MZ),(1,0,0),13,'m',16,cap0=True,cap1=True,sm=40,kind=7)
for x in(.43,.78):                                    # 兩道箍帶與托架
    q=tail(.06);slab([(q.z+.01,q.y+.02),(q.z+.0,q.y-.14),(MZ+.03,MY-MR-.022),(MZ-.06,MY-MR-.006),(MZ+.03,MY-MR+.004)],x-.022,x+.022,'d',17,kind=0);q2=tail(0);slab([(q2.z+.01,q2.y+.03),(q2.z+.01,q2.y-.03),(MZ+MR-.01,MY-.02),(MZ+MR-.01,MY+.03)],x-.022,x+.022,'d',17,kind=0)
    lat([(-.024,MR+.010),(.024,MR+.010)],(x,MY,MZ),(1,0,0),14,'d',17,cap0=True,cap1=True,sm=40,kind=0)
VX=.86                                                # 排氣閥：短管、一圈開縫的圓筒、平頂蓋（浮球閥在裡面，廢氣從側面的縫出去）
lat([(MR-.02,.052),(.165,.052),(.170,.068),(.190,.068),(.192,.050),(.272,.050),(.274,.070),(.300,.070),(.306,.050),(.335,.046)],(VX,MY,MZ),(0,1,0),11,'m',18,cap1=True,sm=30)
for i in range(6):a=pi/3*i;c,si=math.cos(a),math.sin(a);bar((VX+.049*c,MY+.190,MZ+.049*si),(VX+.049*c,MY+.274,MZ+.049*si),.016,.016,(c,0,si),'dk',18,0,False)
def elbow(x0,x1,key):
    zi,yo=-2.60,.80;pipe([(x0,MY-.01,MZ),(x1+.05,MY-.01,MZ),(x1+.012,MY-.028,MZ),(x1,MY-.08,MZ),(x1,yo+.10,MZ),(x1,yo+.02,MZ+.035),(x1,yo-.01,MZ+.11),(x1,yo+.02,zi),(x1,yo+.06,zi+.10)],.046,(key,7),19,7)
    for yy in(1.02,):lat([(-.014,.066),(.014,.066)],(x1,yy,MZ),(0,1,0),9,'m',19,cap0=True,cap1=True,sm=30)
elbow(.26,-.16,'m');pipe([(.03,MY-.03,MZ),(.03,.90,MZ),(.03,.82,MZ+.035),(.03,.79,MZ+.11),(.03,.82,-2.60),(.03,.86,-2.50)],.046,('m',7),19,7);lat([(-.014,.066),(.014,.066)],(.03,1.02,MZ),(0,1,0),9,'m',19,cap0=True,cap1=True,sm=30)
lat([(-.014,.072),(.014,.072)],(.225,MY-.01,MZ),(1,0,0),9,'m',19,cap0=True,cap1=True,sm=30)
# 車尾補給接頭：沒有人拿加油槍，補給車倒車就能對上。一塊面板三個口：油、電、冷卻
q=tail(.42);patch((-.53,q.y,q.z),tn,.60,.24,.022,'c',12,kind=7)
for x,key in((-.72,'brass'),(-.53,'dk'),(-.34,'glass')):
    c=V((x,q.y,q.z))+tn*.020;lat([(0,.078),(.030,.078),(.034,.066),(.070,.066),(.074,.056),(.074,.044),(.030,.040)],c,tn,11,'m',20,sm=30);lat([(.030,.042),(.034,0)],c,tn,8,'dk',20);lat([(.040,.070),(.062,.070)],c,tn,11,key,20,cap0=True,cap1=False,sm=40,kind=0)
for x in(-.80,-.26):rod(V((x,q.y+.02,q.z))+tn*.01,V((x,q.y+.02,q.z))+tn*.13,.020,.010,'x',21,6)                                            # 對接用的導銷

# ================= 砲塔 =================
cur[0]='p3_tur'
TB=1.627
roofp=[(.642,2.092,.915),(.645,2.168,.18),(.45,2.168,-.55)]                      # 頂板外緣：左半邊。原廠後面還有一段收角的後壁，改裝時整塊切掉，接上裝填尾艙
basep=[(.745,1.665,1.030),(.877,TB,.636),(.906,TB,.18),(.70,TB,-.54)]               # 底緣；第一點在正面框板的下角
lat([(0,.755),(.010,.755)],(0,TB-.010,0),(0,1,0),24,'dk',22,sm=30)                              # 座圈上環
for s in(1,-1):face_=[(s*.30,TB,1.030)]+[(s*x,TB,z) for x,_,z in basep]+[(s*.30,TB,-.54)];away(face_,[tuple(range(len(face_)))],(0,3,0),'dk',22)         # 塔底：左右兩片加前後橫樑，中間開口讓砲尾仰起來往下沉
for z0,z1 in((1.030,.70),(-.20,-.54)):face([(-.30,TB,z0),(.30,TB,z0),(.30,TB,z1),(-.30,TB,z1)],(0,-1,0),'dk',22)
def wall(a,b,c,d,key,id,kd,s,nx=2,ny=2):
    m=lambda p:(s*p[0],p[1],p[2]);return face([m(a),m(b),m(c),m(d)],(s,.35,-.2),key,id,kd,nx,ny)
for s in(1,-1):
    wall(roofp[0],roofp[1],basep[2],basep[1],'a',23,7,s,3,3)                                                        # 前半側板
    m=lambda p:(s*p[0],p[1],p[2]);away([m(roofp[0]),m(basep[0]),m(basep[1])],[(0,1,2)],(0,1.9,.5),'d',24,kind=0)        # 側板下緣往內折的三角
    wall(roofp[1],roofp[2],basep[3],basep[2],'a',25,0,s,3,2)
    for a,b in((roofp[1],basep[2]),(roofp[2],basep[3]),(roofp[0],roofp[1]),(roofp[1],roofp[2])):bar(m(a),m(b),.022,.008,(s,.6,-.1),'c',23,0,False)        # 焊道
away([(x,y,z) for x,y,z in roofp]+[(-x,y,z) for x,y,z in roofp[::-1]],[(0,1,4,5),(1,2,3,4)],(0,0,0),'a',28,25)             # 頂板
slab([(-.545,2.148),(-.545,2.167),(-.79,2.167),(-.79,2.148)],-.37,.37,'b',28,kind=0)                              # 車長塔底下的托板：後壁切掉以後，塔的後半圈靠它撐
# 切開的後端：一圈焊接加強框。尾艙打掉就從這裡看進去
for a,b in(((.44,2.150,-.55),(.685,1.650,-.545)),((-.44,2.150,-.55),(-.685,1.650,-.545)),((-.69,1.645,-.545),(.69,1.645,-.545)),((-.44,2.145,-.55),(.44,2.145,-.55))):bar(a,b,.050,.016,(0,0,-1),'m',27,2)
# 砲塔裡襯：百科切開、或尾艙打掉時看到的是塗底漆的內壁
i3=.030
away([(s*(x-i3),y+d,z) for s in(1,-1) for (x,y,z),d in((roofp[0],-.02),(roofp[1],-.02),(roofp[2],-.02),(basep[1],.02),(basep[2],.02),(basep[3],.02))],[(0,1,4,3),(1,2,5,4),(6,7,10,9),(7,8,11,10)],(0,1.9,0),'d',29,kind=0,inward=True)
away([(s*(x-i3),y-.02,z) for s in(1,-1) for x,y,z in roofp],[(0,1,4,3),(1,2,5,4)],(0,1.0,0),'dk',29,inward=True)
# 正面框板：砲盾的開口
a,b=V((0,2.092,.915)),V((0,1.665,1.030));fd_=(b-a).normalized();fn=V((0,-fd_.z,fd_.y));fn=fn if fn.z>0 else -fn;FL=(b-a).length
fr=lambda x,v,l=0:tuple(V((x,0,0))+a+fd_*v+fn*l)
OP=(.033,.402)                                       # 開口的上下緣（沿板面）
holed(fr(-.66,0,.03),fr(.66,0,.03),fr(-.66,FL,.03),[(.66-.612,.66+.612,*OP)],fn,'b',30,0)
for s in(1,-1):away([fr(s*.66,0,.03),fr(s*.66,FL,.03),fr(s*.745,FL,.03)],[(0,1,2)],(0,1.9,0),'b',30,kind=0);face([fr(s*.66,0,.03),fr(s*.642,0,-.005),fr(s*.745,FL,-.005),fr(s*.745,FL,.03)],(s,.2,0),'c',30,0)
face([fr(-.66,0,.03),fr(.66,0,.03),fr(.642,0,-.005),fr(-.642,0,-.005)],(0,1,0),'c',30,0,2);face([fr(-.745,FL,.03),fr(.745,FL,.03),fr(.745,FL,-.005),fr(-.745,FL,-.005)],(0,-1,0),'dk',30,0)
# 開口裡面：四壁與後擋板，主砲打掉時看到的是搖架座，不會穿幫
q=[fr(x,v,l) for l in(.030,-.160) for x,v in((-.612,OP[0]),(.612,OP[0]),(.612,OP[1]),(-.612,OP[1]))];away(q,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],fr(0,.2,-.08),'dk',31,inward=True)
for s in(1,-1):
    for o_ in(1,-1):face([fr(s*.26,OP[0],-.160),fr(s*.612,OP[0],-.160),fr(s*.612,OP[1],-.160),fr(s*.26,OP[1],-.160)],fn*o_,'dk',31)             # 後擋板只剩左右兩片，中間讓砲尾通過
for s in(1,-1):plate(fr(s*.50,.21,-.157),fn,.12,.30,.008,'m',31);plate(fr(s*.315,.21,-.157),fn,.09,.34,.006,'d',31,kind=0)
# 側面雙扇艙門、後側手槍射擊口：全部焊死
def wallp(s,i):
    A,B,C,D=(V((s*p[0],p[1],p[2])) for p in(roofp[i],roofp[i+1],basep[i+2],basep[i+1]));n=(B-A).cross(D-A).normalized();n=n if n.x*s>0 else -n
    return lambda u,v,l=0:A.lerp(B,u).lerp(D.lerp(C,u),v)+n*l,n,(A-D).normalized(),(B-A).length,(D-A).length
def door(s):
    at,n,up,lu,lv=wallp(s,1)
    plate(at(.50,.455),n,lu*.94,lv*.82,.010,'d',32,up=up,corner=.05,kind=0)                                 # 原本的門框還看得到
    patch(at(.46,.47,.010),n,lu*.74,lv*.62,.024,'c' if s>0 else 'a',33,up=up,kind=7,cuts=[(sx*lu*.425,sy) for sx in(-1,1) for sy in(-.13,.02,.15)])           # 一整塊鋼板蓋過兩扇門，兩側是切掉鉸鏈的疤
    patch(at(.67,.60,.034),n,lu*.30,lv*.30,.018,'d' if s>0 else 'b',34,up=(up+V((0,0,.14))).normalized())                                          # 後來又補的一小塊，沒對齊
    for u in(.17,.75):
        for v in(.24,.70):
            if not(u>.5 and v>.5):bolt(at(u,v,.034),n,.018,'m',33,.012)
    q=at(-.05,.84,.0);block(.07,.10,.09,q+n*.03,'m',23)                                                        # 側板下角的吊鉤座
for s in(1,-1):door(s)
# 發煙罐發射器：砲塔前角每側三管，往前外方斜
for s in(1,-1):
    d=V((s*.34,.42,1)).normalized()
    for i,(z,y,x) in enumerate(((.80,2.075,.715),(.715,1.965,.790),(.63,1.855,.845))):
        c=V((s*(x+.045),y,z));lat([(-.075,.040),(.070,.047),(.076,.051),(.090,.051),(.090,.040),(.02,.038),(.02,0)],c,d,6,'d' if i!=1 else 'm',38,cap0=True,sm=35,kind=0);rod((s*(x-.055),y-.01,z-.01),tuple(c-d*.03),.018,.018,'m',38,5)
    bar((s*.690,2.10,.74),(s*.845,1.80,.60),.050,.018,(s,.3,0),'c',38,0)
# 車長塔：下座、五個觀察窗的鑄造環、頂圈。艙門拆掉，中間縮著感測鏡
CZ=Z(793);CY=2.160
lat([(0,.400),(.035,.400),(.050,.375),(.058,.362)],(0,CY,CZ),(0,1,0),20,'b',39,sm=30,kind=0)
lat([(.058,.362),(.066,.378),(.126,.378),(.134,.366),(.200,.360),(.225,.345)],(0,CY,CZ),(0,1,0),20,'a',40,sm=30)
lat([(.225,.345),(.228,.335),(.290,.335),(.296,.325),(.296,.262),(.18,.255),(.10,.255)],(0,CY,CZ),(0,1,0),20,'c',41,sm=30,kind=0)
away([(.256*math.cos(2*pi*(k+.5)/20),CY+.10,CZ+.256*math.sin(2*pi*(k+.5)/20)) for k in range(20)],[tuple(range(20))],(0,0,CZ),'dk',41)           # 塔底：感測鏡打掉時看到的黑洞有底
lat([(0,.10),(.012,.10),(.016,.06)],(0,CY+.10,CZ),(0,1,0),8,'m',41,cap1=True);rod((.03,CY+.11,CZ),(.08,CY+.17,CZ+.05),.012,.010,'copper',41,5)
for i in range(5):                                    # 五個觀察窗：一塊塊鋼板蓋上去燒死，焊道沿著塔身走
    a=2*pi*i/5+pi/2;c,si=math.cos(a),math.sin(a);n=V((c,0,si));q=lambda r,y:V((0,CY+y,CZ))+n*r
    patch(q(.350,.146),n,.235,.120,.030,'bdcbd'[i],42)
lat([(.290,.330),(.306,.318),(.306,.225)],(0,CY,CZ),(0,1,0),20,'m',41,sm=30)                                          # 塔蓋拆掉，換成感測罩的軸承環
for i in range(8):a=pi/4*i+.2;bolt((.285*math.cos(a),CY+.306,CZ+.285*math.sin(a)),(0,1,0),.016,'dk',41,.012)
# 頂板：通風罩沒有用了，蓋板焊死；信號孔改裝資料鏈天線；長天線收在左後
ry=lambda z:2.168 if z<.18 else 2.168+(2.092-2.168)*(z-.18)/(.915-.18)
patch((-.25,ry(.40),.40),(0,1,.10),.30,.30,.018,'c',43,up=(0,0,1),kind=7)
patch((.22,ry(.56),.56),(0,1,.10),.42,.26,.014,'d',45,up=(.12,0,1))
for s in(1,-1):pipe([(s*.56,ry(.80)-.005,.80),(s*.56,ry(.80)+.055,.80),(s*.56,ry(.80)+.055,.72),(s*.56,ry(.72)-.005,.72)],.014,'m',28,5)
block(.15,.060,.15,(.44,ry(.10)+.028,.10),('d',0),44);lat([(0,.030),(.05,.030),(.055,.070),(.190,.070),(.215,.045)],(.44,ry(.10)+.055,.10),(0,1,0),10,'c',44,cap1=True,sm=35,kind=0);lat([(.095,.073),(.125,.073)],(.44,ry(.10)+.055,.10),(0,1,0),10,'dk',44,sm=35)          # 資料鏈：跟其他機器交換目標
AX,AZ=-.47,.02;lat([(0,.060),(.020,.060),(.026,.040),(.10,.036),(.115,.020)],(AX,2.166,AZ),(0,1,0),8,'dk',46,cap1=True,sm=30);rod((AX,2.27,AZ),(AX,3.25,AZ),.013,.007,'dk',46,5)
pipe([(.44,ry(.10)+.02,.02),(.44,ry(.0)+.02,-.10),(.395,2.20,-.20),(.36,2.20,-.235)],.014,'brass',44,5)

# ================= 裝填尾艙：封閉的裝甲殼 =================
cur[0]='p3_feed'
# 接著砲塔側板往後長：前緣包住切開的砲塔後端、焊死，側面同一個斜度，後面照原廠後壁的樣子收角，底面往上收，讓開引擎甲板。
# 外面只有裝甲板、頂上兩片洩爆板、後面的補彈口與拋殼口；彈鼓和推彈機在 p3_tin
tw=lambda y:.45+.25*(2.168-y)/(2.168-TB)             # 砲塔側板在高度 y 的半寬
F0,F1,F2=[(tw(2.182)+.012,2.182,-.536),(tw(1.690)+.012,1.690,-.536)],[(.415,2.158,-1.110),(.570,1.735,-1.110)],[(.300,2.150,-1.195),(.435,1.770,-1.235)]
sec=[[(p[0],p[1],p[2]),(b[0],b[1],b[2]),(-b[0],b[1],b[2]),(-p[0],p[1],p[2])] for p,b in(F0,F1,F2)]
for i in(0,2):A,B=sec[0],sec[1];k=(i+1)%4;face([A[i],B[i],B[k],A[k]],(1 if i==0 else -1,.3,0),'a',51,7,3,2)            # 兩片側板
for i in(0,2):A,B=sec[1],sec[2];k=(i+1)%4;face([A[i],B[i],B[k],A[k]],(1 if i==0 else -1,.3,-1),'c',52,0,1,2)             # 後角
face([sec[0][3],sec[0][0],sec[1][0],sec[1][3]],(0,1,0),'a',53,7,3,2);face([sec[1][3],sec[1][0],sec[2][0],sec[2][3]],(0,1,0),'a',53,7,3,1)                 # 頂板
face([sec[0][1],sec[0][2],sec[1][2],sec[1][1]],(0,-1,0),'dk',54,0);face([sec[1][1],sec[1][2],sec[2][2],sec[2][1]],(0,-1,-.3),'dk',54,0)
RN=V((0,.040,-.380)).normalized();face(sec[2],RN,'b',55,0,2,2)                                                        # 後板
inn=[[(x*.965,1.95+(y-1.95)*.94,z+(.02 if i==2 else 0)) for x,y,z in S] for i,S in enumerate(sec)];away(inn[0]+inn[1]+inn[2],[(i*4+a,i*4+(a+1)%4,i*4+4+(a+1)%4,i*4+4+a) for i in(0,1) for a in range(4)]+[(8,9,10,11)],(0,1.95,-.85),'d',56,kind=0,inward=True)     # 裡襯
for s in(1,-1):                                       # 焊道：前緣包在砲塔側板外面燒死，後角兩道
    e=lambda p,d=0:(s*(p[0]+d),p[1],p[2]);bar(e(F0[0],-.012),e(F0[1],-.012),.034,.016,(s,.45,.2),'m',51,2)
    bar(e(F1[0]),e(F1[1]),.022,.008,(s,.3,-.5),'c',51,0,False);bar(e(F2[0]),e(F2[1]),.020,.007,(s*.4,.2,-1),'c',55,0,False)
bar((-F0[0][0],2.170,-.536),(F0[0][0],2.170,-.536),.034,.016,(0,1,0),'m',53,2)
rf=lambda z:2.182-.024*(z+.536)/(-1.110+.536);ru=V((0,1,-.042)).normalized()                                       # 頂板高度
for s in(1,-1):                                       # 洩爆板：彈鼓正上方，裡面殉爆時往上掀，不往砲塔裡灌。外側鉸鏈、內側兩顆斷螺栓
    c=V((s*.200,rf(-.955),-.955));plate(c,ru,.322,.270,.006,'dk',57,up=(0,0,1),corner=.03);plate(c+ru*.006,ru,.292,.240,.016,'c' if s>0 else 'b',57,up=(0,0,1),corner=.025,kind=0)
    for z in(-.085,.085):rod(c+ru*.018+V((s*.148,0,z-.03)),c+ru*.018+V((s*.148,0,z+.03)),.013,.013,'m',57,6,True);bolt(c+ru*.022+V((-s*.114,0,z)),ru,.016,'m',57,.009)
    pipe([(s*.405,rf(-.72)-.005,-.69),(s*.405,rf(-.72)+.045,-.69),(s*.405,rf(-.72)+.045,-.76),(s*.405,rf(-.72)-.005,-.76)],.013,'m',53,5)           # 吊環
rp=lambda x,y,l=0:V((x,y,-1.195-.040*(2.150-y)/.380))+RN*l
# 補彈口：左右各一，正對彈鼓最外側那一格。補給車倒車對上，夾爪擰開鎖、把砲彈一發發推進去
for s in(1,-1):
    plate(rp(s*.236,1.955),RN,.196,.250,.012,'dk',58,corner=.025);plate(rp(s*.236,1.955,.012),RN,.172,.226,.022,'c',58,corner=.030,kind=7)
    rod(rp(s*.236-.05,2.076,.026),rp(s*.236+.05,2.076,.026),.016,.016,'m',58,6,True);lat([(0,.032),(.012,.032),(.016,.018),(.036,.018)],rp(s*.236,1.925,.034),RN,6,'m',58,cap1=True,sm=30)
# 拋殼口：正對推彈機的彈槽。空彈殼退出來往後拉，從這裡掉出去，彈簧活門自己關上
c=rp(0,1.895);plate(c,RN,.190,.200,.034,'d',59,kind=0);plate(c+RN*.034,RN,.136,.146,.004,'dk',59)
slab([(c.z-.036,1.982),(c.z-.048,1.982),(c.z-.080,1.836),(c.z-.068,1.834)],-.062,.062,'c',59,kind=0);rod((-.078,1.984,c.z-.042),(.078,1.984,c.z-.042),.013,.013,'m',59,6,True)
patch((-.543,1.945,-.86),(-1,.42,-.20),.26,.19,.018,'b',51,corner=.03)                                          # 右側補過一塊

# ================= 砲塔裡的機構：平時全被裝甲蓋住 =================
# 這一份網格不屬於任何外殼（百科切開時不切它），命中算砲塔。看得到的時候：尾艙打掉、砲打掉、百科對焦切開與透視
# 一發的流程：彈鼓轉到內側那一格 → 撥桿把砲彈撥進中央彈槽 → 砲管回到水平，鏈條推彈機沿彈槽把砲彈往前送 1.25 公尺進砲膛 → 立楔砲閂自己關上 → 電磁鐵擊發
#   → 砲閂後座 .28 公尺，空彈殼退回彈槽 → 鏈條勾住彈殼往後拉，從尾艙後面的活門掉出去
# 尺寸對過：藥筒長 .419（50×419R），整發 .56；砲尾面在 z .49，後座到底 .21，彈槽前端 .17，不會撞；砲彈前端離開彈槽要懸空 .32，後面還有 .24 在槽裡，掉不下來
cur[0]='p3_tin'
for s in(1,-1):slab([(-.16,TB+.004),(.62,TB+.004),(.62,TB+.022),(-.16,TB+.022)],s*.30,s*.70 if s>0 else -.70,'dk',60)          # 砲塔地板：中間讓給砲尾，左右各一片
DX,DY,DR=.236,1.915,.160;S0,S1=-.800,-.240                   # 彈鼓軸心、半徑；彈底、彈尖
slab([(-.16,TB+.02),(-.20,1.715),(-.20,1.733),(-.88,1.733),(-.88,1.708),(-.24,1.708),(-.20,TB+.02)],-.43,.43,'d',60,kind=0)        # 彈鼓底板：從砲塔地板往後托
def shell(c,r=.038):
    lat([(0,r*1.06),(.014,r*1.06),(.016,r*.97),(.340,r*.95),(.380,r*.68),(.419,r*.66)],c,(0,0,1),7,'brass',62,cap0=True,sm=50);lat([(.419,r*.63),(.470,r*.58),(.560,r*.12)],c,(0,0,1),6,'dk',62,cap1=True,sm=50);lat([(-.003,r*.45)],c,(0,0,-1),5,'copper',62,cap1=True)
for s in(1,-1):
    for zf in(-.355,-.720):lat([(0,.05),(0,DR),(.018,DR),(.018,.05)],(s*DX,DY,zf),(0,0,-1),16,'m',61,sm=30)                 # 前後兩片鼓盤
    rod((s*DX,DY,-.215),(s*DX,DY,-.875),.044,.044,'m',61,8,cap0=True)
    for j in range(6):a=pi/3*j;shell((s*DX+.112*math.cos(a),DY+.112*math.sin(a),S0))
    for z in(-.215,-.845):slab([(z-.010,1.733),(z+.010,1.733),(z+.010,DY+.05),(z-.010,DY+.05)],s*(DX-.055),s*(DX+.055),'d',60,kind=0)   # 前後軸承座
    lat([(0,.075),(.022,.075),(.022,.03)],(s*DX,DY,-.878),(0,0,-1),10,'x',61,sm=30,kind=2)                                     # 棘輪
    block(.090,.085,.130,(s*.375,1.776,-.930),'b',63);rod((s*.375,1.800,-.872),(s*.300,1.868,-.885),.016,.016,'m',63,5)               # 轉鼓馬達
    bar((s*.066,1.862,-.34),(s*.135,1.862,-.34),.050,.012,(0,-1,0),'x',63,2);bar((s*.066,1.862,-.70),(s*.135,1.862,-.70),.050,.012,(0,-1,0),'x',63,2)         # 撥桿：把內側那一格的砲彈撥進彈槽
# 中央彈槽：V 形，軸線對準水平的砲膛
GY_=Y(167)
away([(x,y,z) for z in(.170,-1.150) for x,y in((-.060,GY_-.012),(-.030,GY_-.044),(.030,GY_-.044),(.060,GY_-.012))],[(0,1,5,4),(1,2,6,5),(2,3,7,6)],(0,GY_+.1,-.5),'x',64,kind=2,inward=True)
away([(x,y,z) for z in(.170,-1.150) for x,y in((-.064,GY_-.012),(-.032,GY_-.050),(.032,GY_-.050),(.064,GY_-.012))],[(0,1,5,4),(1,2,6,5),(2,3,7,6)],(0,GY_+.0,-.5),'m',64)
for z in(.10,-.16,-.86):slab([(z-.012,1.733 if z<-.2 else 1.70),(z+.012,1.733 if z<-.2 else 1.70),(z+.012,GY_-.048),(z-.012,GY_-.048)],-.040,.040,'d',64,kind=0)
slab([(.14,1.690),(.14,1.706),(-.21,1.712),(-.21,1.690)],-.045,.045,'d',64,kind=0)                                       # 彈槽前半的托樑
# 推彈機：鏈條捲在彈槽底下的鏈盒裡，從後端翻上來推彈底；鏈條推得動、捲得起來，不必有一支跟砲彈一樣長的推彈缸
block(.060,.095,.240,(0,1.781,-1.000),'b',65);rod((.03,1.785,-1.03),(.140,1.785,-1.03),.045,.045,'dk',65,9);lat([(0,.030),(.018,.030)],(.140,1.785,-1.03),(1,0,0),7,'copper',65,cap1=True)
for s in(1,-1):lat([(-.006,.050),(.006,.050)],(s*.036,GY_-.040,-1.115),(1,0,0),9,'m',65,cap0=True,cap1=True,sm=30)               # 後端的鏈輪
for i in range(9):block(.022,.014,.024,(0,GY_-.034,-1.08+.030*i),'dk',65)
block(.040,.056,.022,(0,GY_-.006,-.822),'copper',65)                                                          # 推頭：頂著彈底，也勾得住空彈殼
# 方向機：砲塔裡的馬達咬座圈裡面的齒環（齒環在車體，不動）
block(.20,.16,.20,(-.47,TB+.10,.33),'b',66);lat([(0,.070),(.13,.070),(.14,.05)],(-.47,TB+.18,.33),(0,1,0),9,'m',66,cap1=True,sm=35)
rod((-.436,TB+.02,.305),(-.436,RY-.060,.305),.020,.020,'m',66,6);lat([(-.030,.045),(.0,.045)],(-.436,RY-.030,.305),(0,1,0),9,'x',66,cap0=True,cap1=True,sm=25,kind=2)
# 俯仰機：小齒輪咬砲身左側的扇形齒板
block(.12,.13,.15,(.365,GY_-.01,.640),'b',67);rod((.305,GY_,.625),(.150,GY_,.625),.016,.016,'m',67,6);lat([(0,.034),(.032,.034)],(.150,GY_,.625),(1,0,0),9,'x',67,cap0=True,cap1=True,sm=25,kind=2);slab([(.60,TB+.02),(.66,TB+.02),(.68,GY_-.07),(.60,GY_-.07)],.335,.395,'d',67,kind=0)
# 射控機櫃：收圓頂感測罩的方位與距離，算提前量，下令轉塔、俯仰、裝填、擊發
block(.20,.37,.34,(.450,TB+.205,.290),'c',68);face([(.349,TB+.05,.15),(.349,TB+.05,.43),(.349,TB+.36,.43),(.349,TB+.36,.15)],(-1,0,0),'dk',68)
for i in range(4):bar((.349,TB+.10+.070*i,.17),(.349,TB+.10+.070*i,.41),.040,.010,(-1,0,0),'m' if i%2 else 'copper',68,2)
for i in range(4):bar((.550,TB+.12+.055*i,.17),(.550,TB+.12+.055*i,.41),.022,.008,(1,0,0),'dk',68,2)
# 資料鏈與無線電機：在兩支天線底下
block(.16,.12,.20,(-.47,2.065,.02),'c',69);block(.05,.06,.17,(-.40,2.00,.02),'d',69);slab([(-.10,TB+.02),(-.07,TB+.02),(-.05,2.006),(-.08,2.006)],-.53,-.41,'d',69,kind=0)
# 同軸機槍的彈箱與供彈槽
block(.17,.20,.24,(-.40,TB+.12,.60),'a',69);pipe([(-.36,TB+.20,.60),(-.33,TB+.27,.62),(-.315,GY_,.745)],.028,'brass',69,4)
# 線路：接線柱 → 射控機櫃 → 各具馬達、感測罩、擊發電磁鐵
for pts in([(.02,1.535,.05),(.16,1.545,.05),(.33,TB+.03,.10),(.42,TB+.06,.14)],[(-.02,1.535,.05),(-.18,1.545,.08),(-.36,TB+.04,.18),(-.44,TB+.06,.24)],[(.45,TB+.38,.22),(.42,2.09,.02),(.30,2.12,-.12),(.24,2.20,-.28)],[(.42,TB+.37,.42),(.38,2.05,.50),(.37,GY_+.04,.58)],[(.37,TB+.36,.44),(.30,2.02,.56),(.200,GY_+.150,.700)],
           [(.47,TB+.05,.13),(.47,1.76,-.10),(.455,1.755,-.60),(.40,1.79,-.88)],[(.41,1.755,-.93),(.20,1.752,-.97),(.13,1.775,-1.00)],[(-.47,2.13,.02),(-.47,2.15,.02)],[(-.45,2.02,.10),(-.52,1.93,.18),(-.50,TB+.19,.27)],[(-.47,TB+.06,.24),(-.47,1.76,-.10),(-.455,1.755,-.60),(-.40,1.79,-.88)]):pipe(pts,.013,'brass',70,5)

# ================= 圓頂感測罩：代替車長 =================
cur[0]='p3_eye'
EY=CY+.236                                           # 轉軸高度
ET=CY+.306                                           # 軸承環的頂面：感測罩坐在這裡
lat([(-.070,.10),(-.066,.215),(.002,.215),(.002,.312),(.016,.316),(.030,.300)],(0,ET,CZ),(0,1,0),18,'m',58,cap0=True,sm=30)                     # 旋轉環：下半截插在軸承環裡，車長塔不動、罩子整個轉
n0=len(objs);DM=.295;dome((0,ET+.028,CZ),DM,1,1,'a',True)                                                        # 敵方統一的半球圓頂（vkit.py）：比車長塔窄一圈，正面一片紅色鏡片窗
for o in objs[n0:]:o['gid']=59
# 罩內光學頭的短基線雙鏡：縮在同一個鏡片窗裡、紅鏡片兩旁，靠兩邊的角度差量距離，不另外伸橫桿
for s in(1,-1):lat([(-.004,.019),(.006,.019),(.007,.013),(.003,0)],(s*.072,ET+.028+.68*DM-.012,CZ+.95*DM),(0,0,1),7,'m',59,sm=35)
for s in(1,-1):bar((s*.205,ET+.11,CZ-.205),(s*.10,ET+.345,CZ-.085),.030,.014,(s*.6,.5,-.6),'d',59,0)                       # 罩背兩條加強筋

# ================= 主砲 =================
cur[0]='p3_gun'
GY,GZ=Y(167),Z(535)                                  # 砲耳＝主砲軸線；火線高 1.885
GR=.168
# 內砲盾：繞砲耳轉的圓筒，只做前面看得到的那一段
n=9;arc_=[(GY+GR*math.sin(a),GZ+GR*math.cos(a)) for a in(math.radians(-112+224*i/n) for i in range(n+1))]
away([(x,y,z) for y,z in arc_ for x in(-.600,.600)],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(n)],(0,GY,GZ),'d',48,35,0)
for s in(1,-1):away([(s*.600,y,z) for y,z in arc_],[tuple(range(n+1))],(0,GY,GZ),'b',48,kind=0)
away([(x,y,z) for y,z in(arc_[0],arc_[-1]) for x in(-.600,.600)],[(0,1,3,2)],(0,GY,GZ+.05),'dk',48)
# 砲盾前的 20 公釐附加板：前板、上下折邊，左右開口看得到空隙
SZ,SX=.345,.727;sh=[(.115,.205),(.300,.205),(.345,.182),(.360,.06),(.352,-.13),(.325,-.190),(.290,-.205),(.170,-.205)]                      # (離砲耳的 z, y)；上緣比圖上低 2.7 公分，跟下緣對稱：遊戲拿外框中心當砲口高度
g=lambda x,p,l=0:(x,GY+p[1],GZ+p[0])
m=len(sh);away([g(x,p) for p in sh for x in(-SX,-SX*.5,0,SX*.5,SX)],[(5*i+j,5*i+j+1,5*i+j+6,5*i+j+5) for i in range(m-1) for j in range(4)],(0,GY,GZ+.05),'a',50,25)
si_=[(.115,.187),(.290,.187),(.326,.166),(.340,.055),(.332,-.125),(.308,-.175),(.282,-.187),(.170,-.187)]
away([g(x,p) for p in si_ for x in(-SX,SX)],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(m-1)],(0,GY,GZ+.05),'d',50,25,0,inward=True)
for s in(1,-1):
    away([g(s*SX,p) for p in sh]+[g(s*SX,p) for p in si_],[(i,i+1,i+1+m,i+m) for i in range(m-1)],(0,GY,GZ+.2),'c',50,kind=0)
    rod((s*.45,GY+.05,GZ+.16),(s*.45,GY+.05,GZ+.345),.030,.030,'m',50,6,cap1=False);rod((s*.45,GY-.08,GZ+.14),(s*.45,GY-.08,GZ+.34),.030,.030,'m',50,6,cap1=False)
for e in(0,m-1):
    p,q=sh[e],si_[e];away([g(x,r) for r in(p,q) for x in(-SX,SX)],[(0,1,3,2)],(0,GY,GZ+.3),'c',50,kind=0)
for x in(-.60,-.43,-.26,0,.26,.43,.60):bolt(g(x,(.346,.160)),(0,.25,1),.018,'m',50,.014);bolt(g(x,(.340,-.155)),(0,-.3,1),.018,'m',50,.014)
fz=.358
# 搖架護套、方形座板、砲管
plate(g(0,(fz-.002,.03-.03)),(0,0,1),.47,.25,.024,'b',51,corner=.05,kind=0)
for x in(-.19,.19):
    for y in(-.085,.085):bolt(g(x,(fz+.022,y)),(0,0,1),.020,'m',51,.012)
TIP=Z(17)-GZ
# 砲尾：平時在砲塔裡。半自動立楔砲閂（原廠就是打完自己開、裝進去自己關）；拿掉的是裝填手的護欄坐墊與手動擊發，換成導彈板與電磁鐵
lat([(-.27,.082),(-.02,.082),(.10,.100)],(0,GY,GZ),(0,0,1),12,'d',55,sm=35,kind=0);block(.240,.230,.200,(0,GY,GZ-.370),'m',55,bottom=True)
plate(g(0,(-.471,0)),(0,0,-1),.100,.226,.006,'d',55,kind=0);lat([(0,.050),(.008,.050),(.008,.041),(.001,.041)],g(0,(-.477,0)),(0,0,-1),12,"x",55,sm=30,kind=2);lat([(.002,.042)],g(0,(-.477,0)),(0,0,-1),8,'dk',55,cap1=True)
# 砲閂楔塊在砲尾裡面往下滑 .08 公尺就讓開砲膛，不會掉出底面，所以大仰角不會撞座圈
for s in(1,-1):slab([(GZ-.300,GY-.100),(GZ-.755,GY-.090),(GZ-.755,GY+.090),(GZ-.300,GY+.100)],s*.128,s*.140,'d',58,kind=0)                         # 導彈板：後座行程的兩側，也把空彈殼導回彈槽
slab([(GZ-.60,GY-.100),(GZ-.64,GY-.100),(GZ-.64,GY-.086),(GZ-.60,GY-.086)],-.13,.13,'d',58,kind=0)
pts_=[(GZ-.300*math.cos(a),GY+.300*math.sin(a)) for a in(math.radians(-13+34*i/6) for i in range(7))];slab(pts_+[(GZ-.07,GY+.030),(GZ-.07,GY-.045)],.152,.176,'m',59)          # 俯仰的扇形齒板
rod(g(.06,(-.12,0)),g(.180,(-.12,0)),.034,.034,'m',59,7)
block(.056,.070,.110,g(.170,(-.430,.020)),'copper',57);pipe([g(.170,(-.41,.050)),g(.110,(-.37,.122)),g(.150,(-.24,.122))],.011,'brass',57,5)                            # 電擊發的電磁鐵：壓砲閂側面的擊發桿
lat([(fz,.150),(fz+.050,.150),(fz+.062,.128),(fz+.080,.108),(fz+.095,.097),(.750,.097),(.755,.103),(.795,.103),(.800,.086)],(0,GY,GZ),(0,0,1),16,'d',52,cap1=True,sm=30,kind=0)                       # 駐退筒護套
for i in range(8):a=pi/4*i+.2;bolt((.128*math.cos(a),GY+.128*math.sin(a),GZ+fz+.05),(0,0,1),.013,'m',52,.010)
RO,RI=.044,.0265                                     # 砲口外半徑、口徑一半（放大一點點，手機上看得到洞）
lat([(.795,.084),(1.04,.060),(1.06,.055),(1.9,.049),(TIP-.10,RO),(TIP-.008,RO),(TIP,RO*.90)],(0,GY,GZ),(0,0,1),14,'dk',53,sm=40,kind=2)
nr=16;prof=[];vs=[];R=[]                              # 砲膛：真的挖進去 .32 公尺，一凹一凸的膛線跟著轉
for k,(t,tw,amp) in enumerate(((TIP,0,0),(TIP-.010,0,.0),(TIP-.014,0,.0028),(TIP-.11,.25,.0028),(TIP-.21,.5,.0028),(TIP-.32,.75,.0028))):
    for j in range(nr):
        a=2*pi*(j+.5)/nr+tw;r=(RO*.90 if k==0 else RI)+(amp if j%2 else -amp);vs.append((r*math.cos(a),GY+r*math.sin(a),GZ+t))
o_=mesh('bore',[P(*p) for p in vs],[(k*nr+j,k*nr+(j+1)%nr,(k+1)*nr+(j+1)%nr,(k+1)*nr+j) for k in range(5) for j in range(nr)]+[tuple(range(5*nr,6*nr))])
b=bmesh.new();b.from_mesh(o_.data);b.normal_update()
for f in b.faces:
    d_=f.calc_center_median()
    side=f.normal.dot(V((-d_.x,0,GY-d_.z)))+f.normal.dot(V((0,-1,0)))*.2
    if side<0:f.normal_flip()
b.to_mesh(o_.data);b.free();put(o_,'dk',54,20,0)
# 同軸機槍（砲右側）、瞄準鏡孔（砲左側）
lat([(0,.052),(.012,.050),(.016,.032)],g(-.30,(fz-.012,.035)),(0,0,1),10,'m',55,cap1=True,sm=30);lat([(0,.022),(.14,.022),(.15,.016),(.22,.016),(.22,.008),(.16,.008),(.16,0)],g(-.30,(fz,.035)),(0,0,1),8,'dk',55,sm=35,kind=2)
lat([(0,.040),(.014,.040),(.014,.028),(.002,.026)],g(.345,(fz-.010,.02)),(0,0,1),10,'c',56,sm=30,kind=0);lat([(.003,.027),(.005,0)],g(.345,(fz-.010,.02)),(0,0,1),8,'glass',56,sm=40,kind=0)
plate(g(.475,(fz-.010,.005)),(0,0,1),.095,.080,.010,'d',56,corner=.012,kind=0);plate(g(.475,(fz,.005)),(0,0,1),.055,.030,.004,'dk',56)

# 描線：貼在大件上的細碎東西跟著大件的編號走，遠看才不會糊成黑線（履帶的編號 roll_mesh.gd 要用，不動）
SAME={'p3_hull':{**dict.fromkeys((42,43,44,45,46),41),**dict.fromkeys((1,3,4,7,9,10,11),2),**dict.fromkeys((22,23,25,26),21),**dict.fromkeys((16,17,14),15),39:33,34:33,36:35,37:35,51:49,50:49,48:47,20:19,61:60,31:27,62:15,63:15},
      'p3_tur':{**dict.fromkeys((33,34,35,36,37),32),**dict.fromkeys((24,25,26),23),**dict.fromkeys((43,45),28),42:40},
      'p3_eng':{**dict.fromkeys((1,3,5,6,7),2),10:8,9:8,11:8,18:16,17:16,21:20,14:12},'p3_feed':{52:51,59:58,56:54},'p3_eye':{60:59}}
for o in objs:o['gid']=SAME.get(o['part'],{}).get(o['gid'],o['gid'])

# 面數與材質比例（看得到的面積）
import collections
if '--count' in sys.argv:
    cnt,ar,kd=collections.Counter(),collections.Counter(),collections.Counter()
    for q in objs:
        q.data.calc_loop_triangles();n=len(q.data.loop_triangles);cnt[q['part']]+=n;w=sum(f.area for f in q.data.polygons);kd[q['kind']]+=w;ar[q['part'],q['gid']]+=n
    print('面數',sum(cnt.values()),dict(cnt));t=sum(kd.values());print('材質面積比例',{k:round(v/t,3) for k,v in kd.items()});print(ar.most_common(25))
# 砲身、感測鏡的原點移到轉軸上（遊戲裡掛在各自的轉軸節點）
PIV={'p3_gun':(0,GY,GZ),'p3_eye':(0,EY,CZ)}
def shift(k,sg):
    for o in objs:
        if o['part']==k:o.matrix_world=Matrix.Translation(P(*PIV[k])*sg)@o.matrix_world
for k in PIV:shift(k,-1)
print('轉軸（公尺，遊戲裡寫一半）：',{k:[round(x,4) for x in v] for k,v in PIV.items()},'砲口離砲耳',round(TIP,3))
bpy.context.view_layer.update()
for o in objs:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake();HERE=os.path.dirname(os.path.abspath(__file__))
d=json.loads(open(os.path.join(HERE,'bl.js')).read().split('=',1)[1]);d.update(out);open(os.path.join(HERE,'bl.js'),'w').write('export const BL='+json.dumps(d))
for k in PIV:                                         # 裝回原位：tests/check-floating.py 量的是最後的樣子
    for o in objs:
        if o['part']==k:o.matrix_world=Matrix.Translation(P(*PIV[k])*.5)@o.matrix_world
