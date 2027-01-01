# 單位：Trauerbote 訃報使（第一代・接管兵器・輕中戰車，敵方三號戰車）。2027-01-01 整台重做：外形完全照史實的 Panzer III Ausf. M（5 cm KwK 39 L/60）。
#   主人定的規矩：「第一代世界接管的所有外型要符合史實 只有必需要的 ai 代管改造」。舊版的弧面鑄造車身、五個大輪、外露推彈缸、黃銅管、直立煙囪全部拿掉。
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
#   砲塔吊籃裡的東西、滅火器與帆布捲的位置、座圈周圍螺栓數、煞車冷卻罩的厚度。砲膛口徑放大約半成，手機上才看得到洞。
# AI 代管只留沒有就開不動的三樣，都是虛構：
#   1. 車長塔艙門拆掉，塔裡縮著一顆紅鏡頭感測鏡（p3_eye，會左右轉）。
#   2. 砲塔後的置物箱改成自動裝填的彈艙（p3_feed），大小外形照史實，只多兩片防爆板、後補彈小門、接到砲塔後壁的進彈口。打掉後砲塔後壁是一片鎖死的蓋板。
#   3. 駕駛觀察窗後面一小片紅鏡、砲塔頂一根短天線（右擋泥板的鞭形天線照原樣收在木槽裡，立起來會被主砲撞到）。車體機槍改遙控，外形不變。
# 零件（各自獨立，可以單獨打掉）：p3_hull 車體、p3_eng 引擎甲板與消音器、p3_trkL／p3_trkR 履帶與輪子、p3_tur 砲塔、p3_feed 裝填彈艙、p3_eye 感測鏡、p3_gun 主砲。
#   打掉 p3_eng 看得到引擎與散熱器，打掉 p3_tur 看得到彈架與砲手座椅，打掉 p3_gun 看得到搖架座。
# 轉軸（公尺，遊戲裡寫一半，改了要同步 vmodels.js）：p3_gun 砲耳 (0, 1.885, .963)、p3_eye 車長塔中心 (0, 2.396, -.366)；p3_tur、p3_feed 繞原點轉。
# 履帶要會轉：零件編號（履帶板 20、導齒 23、主動輪的齒 25）、輪子的位置與半徑抄在 abendrot-godot/tools/roll_mesh.gd 的 SPEC，這裡改了那邊要跟著改（執行時會印出來）。
# 執行（cwd＝abendrot-game）：blender --background --python pz3.py（加 -- --count 會印面數與材質比例）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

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
    for z0,z1,key,kd,id in((1.40,2.60,'b',0,1),(-.62,1.40,'a',0,2),(-2.60,-.62,'b',0,3)):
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
face([(-.917,1.285,1.66),(.917,1.285,1.66),(.917,1.155,2.20),(-.917,1.155,2.20)],(0,1,.3),'b',15,None,4,2)            # 傳動艙蓋板
bar((-.917,.985,2.48),(.917,.985,2.48),.030,.012,(0,.5,1),'a',13,0);bar((-.917,1.155,2.20),(.917,1.155,2.20),.022,.008,(0,1,.4),'a',14,0)
gn=V((0,.54,.13)).normalized();gl=lambda z,l=0:(1.285+(1.66-z)*.13/.54+l*gn.y,z+l*gn.z)
for s in(1,-1):
    y,z=gl(1.955);cushion((s*.475,y,z),gn,(0,0,1),.54,.33,.022,'c' if s<0 else 'a',16,0,.045,.012)                 # 左右檢修蓋：鉸鏈在前緣
    for dx in(-.16,.16):
        y,z=gl(2.125,.02);lat([(-.055,.018),(.055,.018)],(s*.475+dx,y,z),(1,0,0),6,'m',16,cap0=True,cap1=True)
        y,z=gl(2.085,.020);plate((s*.475+dx,y,z),gn,.10,.08,.008,'d',16,up=(0,0,1),kind=0)
    y,z=gl(1.80,.018);pipe([(s*.475-.08,y,z),(s*.475-.08,y+.030,z),(s*.475+.08,y+.030,z),(s*.475+.08,y,z)],.009,'m',16,4)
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
    # 側面觀察窗（駕駛、無線電手兩側都有）：厚蓋、縫、鉸鏈
    plate((x,1.445,Z(499)),(s,0,0),.30,.185,.020,'d',26,bev_=.05,kind=0);plate((x+s*.020,1.445,Z(499)),(s,0,0),.235,.13,.040,'c',26,bev_=.18,kind=0);plate((x+s*.060,1.465,Z(499)),(s,0,0),.15,.020,.004,'dk',26)
    for dz in(-.09,.09):lat([(-.03,.018),(.03,.018)],(x+s*.030,1.535,Z(499)+dz),(0,0,1),6,'m',26,cap0=True,cap1=True)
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
    away(vs,fs,(0,0,0),'b',27,kind=0)
roof()
lat([(-.55,.62),(0,.62)][::-1],(0,RY,0),(0,1,0),20,'d',28,sm=40,kind=0)                                     # 座圈井（往裡看）
lat([(0,0),(0,.62)][::-1],(0,RY-.55,0),(0,1,0),20,'dk',28,sm=40)
away([(.62*math.cos(2*pi*(k+.5)/20),RY-.55,.62*math.sin(2*pi*(k+.5)/20)) for k in range(20)],[tuple(range(20))],(0,0,0),'dk',28)
lat([(0,.76),(.010,.76),(.014,.74),(.014,.62)],(0,RY,0),(0,1,0),24,'m',29,sm=30)                                                     # 座圈滾珠環
for i in range(12):a=pi/6*i;bolt((.69*math.cos(a),RY+.012,.69*math.sin(a)),(0,1,0),.016,'dk',29,.005)
block(.30,.10,.30,(.25,1.12,-.10),'canvas',30);block(.16,.42,.50,(-.42,1.26,.05),'w',30);rod((0,1.05,.05),(0,1.52,.05),.05,.05,'m',30,7)                 # 砲手座椅、彈架、旋轉接線柱
for i in range(4):rod((-.33,1.18+.0,-.12+.11*i),(-.33,1.44,-.12+.11*i),.032,.018,'brass',30,6)
# 裝在頂板前緣的導彈條（砲塔前面兩側的斜條）
for s in(1,-1):bar((s*.50,RY,1.44),(s*.90,RY,1.06),.060,.030,(0,1,0),'d',31,0)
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
bd=V((0,.05,1)).normalized();lat([(0,.030),(.10,.030),(.105,.024),(.25,.024),(.26,.018),(.33,.018),(.33,.009),(.27,.009),(.27,0)],B_+sn*.070,bd,8,'dk',37,sm=35,kind=2)
lat([(0,.016),(.02,.012)],B_+sn*.072+V((.045,.045,0)),sn,6,'dk',36,cap1=True)
# 左前：駕駛觀察窗。上下兩片厚裝甲，中間的縫後面是一小片紅鏡（接管後加的）
c=V(on(.474,.125));plate(c-sn*.052,sn,.44,.21,.004,'dk',38);plate(c-sn*.046+sd*.012,sn,.25,.042,.006,'red',38,kind=3)
def hood(v0,v1,d0,d1,w0,w1,key,kd=0):
    vs=[on(.474+x*w,v,l) for v,l,w in((v0,-.02,w0),(v0,d0,w0),(v1,d1,w1),(v1,-.02,w1)) for x in(-.5,.5)];away(vs,[(0,1,3,2),(2,3,5,4),(4,5,7,6),(0,2,4,6),(1,3,5,7)],on(.474,(v0+v1)/2,.01),key,39,kind=kd)
hood(.155,.250,.095,.050,.44,.40,'b');hood(.250,.290,.050,.020,.26,.20,'c');hood(.035,.108,.055,.070,.40,.40,'d')
for x in(-.19,.19):plate(on(.474+x,.130,.0),sn,.045,.07,.050,'c',39,kind=0)
for x in(.25,.70):pipe([on(x,.262,.03),on(x+(.03 if x<.5 else -.03),.275,.045),on(.474+(-.14 if x<.5 else .14),.275,.045)],.008,'m',39,4)

# ================= 擋泥板與車外工具 =================
FP=[(2.43,1.225),(1.454,1.300),(.63,1.338),(-.594,1.338),(-1.79,1.318),(-2.47,1.285)]
fy=lambda z:next(a[1]+(b[1]-a[1])*(z-a[0])/(b[0]-a[0]) for a,b in zip(FP,FP[1:]) if b[0]-1e-6<=z<=a[0]+1e-6)
for s in(1,-1):
    for i,(a,b) in enumerate(zip(FP,FP[1:])):
        up=(0,1,0);face([(s*FX0,a[1],a[0]),(s*FX1,a[1],a[0]),(s*FX1,b[1],b[0]),(s*FX0,b[1],b[0])],up,'bcabc'[i],41+i%2,7 if i in(1,3) else 0,2,3)
        face([(s*FX0,a[1]-.022,a[0]),(s*FX1,a[1]-.022,a[0]),(s*FX1,b[1]-.022,b[0]),(s*FX0,b[1]-.022,b[0])],(0,-1,0),'dk',41+i%2)
        face([(s*FX1,a[1]+.006,a[0]),(s*FX1,b[1]+.006,b[0]),(s*FX1,b[1]-.045,b[0]),(s*FX1,a[1]-.045,a[0])],(s,0,0),'c' if i%2 else 'a',43,0)
        if i:                                         # 防滑板接縫上的支架
            z,y=a;bar((s*(FX0+.01),y,z),(s*(FX1-.01),y,z),.045,.028,(0,1,0),'a',44,0)
            slab([(z+.03,1.16),(z+.03,y-.02),(z-.03,y-.02)],s*FX0,s*(FX0+.03),'d',44,kind=0)
            for x in(FX0+.12,FX1-.08):bolt((s*x,y+.028,z),(0,1,0),.016,'m',44,.008)
    for (z0,y0),(z1,y1),id in((FP[0],(2.67,1.045),45),(FP[-1],(-2.72,1.10),46)):         # 前後可掀的擋泥片、鉸鏈
        u=(0,1,.8 if z0>0 else -.8);face([(s*FX0,y0,z0),(s*FX1,y0,z0),(s*FX1,y1,z1),(s*FX0,y1,z1)],u,'b',id,7,2,3);face([(s*FX0,y0-.012,z0),(s*FX1,y0-.012,z0),(s*FX1,y1-.012,z1),(s*FX0,y1-.012,z1)],[-q for q in u],'dk',id)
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
# 左擋泥板：備用路輪兩只、木塊、工具箱、千斤頂、撬棒
for z in(.84,-2.10):
    y=fy(z)+.006                                     # 兩只疊緊一點：主砲往後壓到 -10 度才不會刮到
    for k,(h,key) in enumerate(((0,'dk'),(.112,'dk'))):
        lat([(h,.185),(h,.25),(h+.095,.25),(h+.102,.235),(h+.098,.190)]+([(h+.070,.17),(h+.064,.10),(h+.10,.075)] if k else []),(1.215,y,z),(0,1,0),12,key,49+k,cap1=bool(k),sm=30,kind=0)
        if k:lat([(h+.1005,.187),(h+.073,.172),(h+.068,.10),(h+.104,.077),(h+.108,.040)],(1.215,y,z),(0,1,0),12,'a',51,cap1=True,sm=28,kind=0)
    for j in range(8):a=pi/4*j;lat([(0,.020)],(1.215+.137*math.cos(a),y+.187,z+.137*math.sin(a)),(0,1,0),5,'dk',51,cap1=True,kind=0)
    rod((1.215,y-.02,z),(1.215,y+.226,z),.022,.022,'m',51,6);block(.10,.012,.04,(1.215,y+.222,z),'m',51)
y=fy(.19);block(.33,.10,.36,(1.19,y+.05,.215),('w',5),53);bar((1.025,y+.10,.215),(1.355,y+.10,.215),.040,.008,(0,1,0),'m',53);bar((1.355,y+.02,.215),(1.355,y+.10,.215),.040,.008,(1,0,0),'m',53)
for dz in(-.12,.12):bar((1.03,y+.1005,.215+dz),(1.35,y+.1005,.215+dz),.008,.001,(0,1,0),'dk',53,0)
y=fy(-.25);block(.36,.115,.54,(1.19,y+.058,-.255),('c',0),54);cushion((1.19,y+.115,-.255),(0,1,0),(0,0,1),.375,.555,.018,'a',54,0,.02,.008)
for dz in(-.16,.16):plate((1.37,y+.085,-.255+dz),(1,0,0),.05,.07,.012,'m',54)
# 千斤頂（橫放，兩道箍）與底座
z0=-1.14;y=fy(z0)+.090;lat([(0,.030),(.03,.062),(.10,.066),(.12,.085),(.36,.085),(.38,.062),(.50,.062),(.52,.045),(.60,.045)],(1.315,y,z0),(0,0,-1),10,'m',55,cap0=True,cap1=True,sm=35)
for dz in(.05,.44):bar((1.315-.09,y-.09,z0-dz),(1.315-.09,y+.07,z0-dz),.035,.012,(-1,0,0),'d',55,0);bar((1.315+.09,y-.09,z0-dz),(1.315+.09,y+.07,z0-dz),.035,.012,(1,0,0),'d',55,0);bar((1.315-.10,y+.066,z0-dz),(1.315+.10,y+.066,z0-dz),.035,.022,(0,1,0),'d',55,0)
rod((1.315,y+.05,z0-.24),(1.20,y+.11,z0-.24),.022,.022,'m',55,6)
for x,z0,z1,key in((1.435,.48,-.56,'m'),(1.435,-.64,-1.72,'w')):                   # 撬棒與千斤頂桿
    y=max(fy(z0),fy(z1))+.045;rod((x,y,z0),(x,y,z1),.015,.015,key,56,6,cap0=True)
    for t in(.15,.85):z=z0+(z1-z0)*t;block(.045,y+.020-fy(z),.035,(x,(y+.020+fy(z))/2,z),'d',56)
# 右擋泥板：扁箱、斧頭、鋼纜剪、天線槽、鏟子、滅火器、帆布捲
y=fy(1.66);block(.43,.10,.27,(-1.20,y+.045,1.665),('d',0),57);cushion((-1.20,y+.095,1.665),(0,1,0),(0,0,1),.445,.285,.014,'c',57,0,.015,.006)
for dx in(-.13,.13):plate((-1.20+dx,y+.06,1.80),(0,0,1),.045,.06,.010,'m',57)
def tool(x,z0,z1,key,r=.018,l=.035):rod(onf(x,z0,l),onf(x,z1,l),r,r,key,58,6,cap0=True)
def clampf(x,z,h=.055):block(.055,h,.035,(x,fy(z)+h/2,z),'d',58)
tool(-1.40,1.36,.76,'w');clampf(-1.40,1.25);clampf(-1.40,.92);slab([(.83,fy(.8)+.016),(.69,fy(.8)+.016),(.69,fy(.8)+.050),(.83,fy(.8)+.050)],-1.42,-1.23,'m',58,kind=2)       # 斧頭
for dx,t in((0,.055),(0,-.055)):rod(onf(-1.12+t,1.36,.035),onf(-1.12+t*.15,.95,.035),.014,.014,'m',59,5,cap0=True)                                                # 鋼纜剪
plate(onf(-1.12,.87,.035),(0,1,0),.075,.16,.022,'dk',59,up=(0,0,1),corner=.02);clampf(-1.12,1.10)
y=fy(-1.2)
for x,w in((-1.225,.020),(-1.285,.020)):bar((x,fy(-.35),-.35),(x,fy(-2.28)+.02,-2.28),w,.075,(0,1,0),'w',60,5)                         # 天線槽：接管後沒有用，鞭形天線收在裡面
bar((-1.255,fy(-.35),-.35),(-1.255,fy(-2.28)+.02,-2.28),.045,.030,(0,1,0),'dk',60,0)
lat([(0,.055),(.05,.050),(.06,.032),(.11,.030),(.13,.018)],onf(-1.255,-.22),(0,1,0),8,'dk',61,cap1=True,sm=35);rod(onf(-1.255,-.22,.10),onf(-1.255,-.50,.055),.012,.010,'dk',61,5);rod(onf(-1.255,-.50,.055),onf(-1.255,-2.20,.055),.009,.006,'dk',61,4)
slab([(-.02,fy(-.1)),(-.24,fy(-.1)),(-.18,fy(-.1)+.10),(-.07,fy(-.1)+.10)],-HW,-1.07,'b',61,kind=0)
tool(-1.40,-.72,-1.42,'w');clampf(-1.40,-.95);clampf(-1.40,-1.30)                                                                  # 鏟子
vs=[onf(x,z,l) for z,l,w in((-.74,.030,.05),(-.62,.030,.10),(-.38,.022,.095),(-.34,.020,.05)) for x in(-1.40-w*.85,-1.40+w*.55)];away(vs,[(0,1,3,2),(2,3,5,4),(4,5,7,6)],(-1.4,0,-.5),'m',62,kind=2)
away([(p[0],p[1]-.012,p[2]) for p in vs],[(0,1,3,2),(2,3,5,4),(4,5,7,6),(0,2,4,6),(1,3,5,7)],(-1.4,3,-.5),'dk',62)
z0=.52;y=fy(.3)+.068;lat([(0,.030),(.02,.058),(.06,.066),(.38,.066),(.43,.045),(.45,.022),(.50,.022)],(-1.22,y,z0),(0,0,-1),9,'m',63,cap0=True,cap1=True,sm=40,kind=0);lat([(.16,.070),(.25,.070)],(-1.22,y,z0),(0,0,-1),9,'red',63,cap0=True,cap1=True,sm=40,kind=0)         # 滅火器：鋼瓶，中間一圈紅標籤
for dz in(.10,.32):bar((-1.30,y+.055,z0-dz),(-1.14,y+.055,z0-dz),.030,.016,(0,1,0),'d',63,0);block(.20,.05,.03,(-1.22,fy(.3)+.02,z0-dz),'d',63)
rod((-1.22,y,z0-.46),(-1.13,y+.03,z0-.47),.014,.014,'brass',63,5)
def roll(c,r,L,key,id):                              # 帆布捲：中間兩道皮帶勒進去
    lat([(-L/2,r*.55),(-L/2+.02,r*.95),(-L*.30,r),(-L*.25,r*.86),(-L*.20,r),(0,r*1.04),(L*.20,r),(L*.25,r*.86),(L*.30,r),(L/2-.02,r*.95),(L/2,r*.55)],c,(0,0,1),9,key,id,cap0=True,cap1=True,sm=50)
    for t in(-.25,.25):lat([(-.018,r*.97),(.018,r*.97)],(c[0],c[1],c[2]+L*t),(0,0,1),9,'dk',id,sm=50)
roll((-1.385,fy(-2.0)+.082,-2.00),.085,.62,'canvas',64)
lat([(0,.040),(.05,.045),(.09,.040)],onf(-1.20,-2.42,.060),(0,0,-1),8,'dk',46,cap0=True,cap1=True);lat([(.09,.030),(.094,.020)],onf(-1.20,-2.42,.060),(0,0,-1),7,'red',46,cap1=True,kind=0);block(.05,.05,.05,onf(-1.20,-2.44,.025),'m',46)      # 尾燈

# ================= 引擎艙裡面（打掉引擎甲板才看得到） =================
face([(-.90,.62,SB-.02),(.90,.62,SB-.02),(.90,1.56,SB-.02),(-.90,1.56,SB-.02)],(0,0,-1),'d',65,0,3,1);face([(-.90,.62,SB-.02),(.90,.62,SB-.02),(.90,.62,-2.50),(-.90,.62,-2.50)],(0,1,0),'dk',66)
face([(-.90,.62,-2.50),(.90,.62,-2.50),(.90,1.36,-2.50),(-.90,1.36,-2.50)],(0,0,1),'d',65,0,3,1)
strip([(SB,RY),(SB,1.56),(SB-.02,1.56)],-HW,HW,'c',65,0)
EZ=-1.30                                              # HL 120 TRM：十二缸 V 型汽油引擎
block(.50,.34,1.04,(0,.86,EZ),'m',67)
for s in(1,-1):
    M=V((s*.24,.50,0)).normalized();c0=V((s*.16,1.02,EZ))
    for h0,h1,w,key,kd in((0,.24,.12,'m',2),(.24,.31,.145,'d',0)):
        r=V((M.y,-M.x,0));vs=[c0+M*h+r*(x*w)+V((0,0,z*(.50 if key=='m' else .47))) for h in(h0,h1) for z in(-1,1) for x in(-1,1)];away(vs,[(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6),(4,5,7,6)],c0+M*(h0+h1)/2,key,68,kind=kd)
    for i in range(6):rod(c0+M*.20+V((s*.10,0,-.40+.16*i)),c0+M*.06+V((s*.26,-.02,-.40+.16*i)),.030,.034,'copper',69,5,cap1=False)
    rod(c0+M*.06+V((s*.27,-.03,-.46)),c0+M*.06+V((s*.27,-.03,.46)),.045,.045,'copper',69,6,cap0=True)
    block(.26,.50,.66,(s*.72,.94,-2.02),'d',70);plate((s*.72,1.19,-2.02),(0,1,0),.22,.60,.006,'dk',70,up=(0,0,1))          # 兩側散熱器
    lat([(0,.13),(.02,.13)],(s*.72,1.20,-2.02),(0,1,0),9,'m',70,cap1=True)
    block(.24,.44,.62,(s*.74,.90,-1.05),'a' if s>0 else 'dk',71)                                              # 油箱、電瓶
for z in(EZ-.28,EZ+.02,EZ+.30):lat([(0,.055),(.05,.055),(.055,.095),(.13,.095),(.14,.07)],(0,1.20,z),(0,1,0),8,'dk',72,cap1=True,sm=35)          # 化油器上的空氣濾清器
lat([(0,.22),(.05,.22),(.06,.10),(.12,.09)],(0,.98,EZ-.54),(0,0,-1),10,'m',73,cap1=True,sm=30);rod((-.50,1.02,EZ-.60),(.50,1.02,EZ-.60),.04,.04,'dk',73,6,cap0=True)

# 車尾下板與排風口（上面那片往後伸的尾板屬於引擎艙）
face([(-.917,.40,-2.265),(.917,.40,-2.265),(.917,.64,-2.50),(-.917,.64,-2.50)],(0,-.6,-1),'b',74,0,3,1);face([(-.917,.64,-2.50),(.917,.64,-2.50),(.917,1.36,-2.50),(-.917,1.36,-2.50)],(0,0,-1),'d',75,0,4,2)
bar((-.917,1.345,-2.50),(.917,1.345,-2.50),.030,.012,(0,0,-1),'b',75,0)
for s in(1,-1):
    plate((s*.46,1.13,-2.50),(0,0,-1),.56,.25,.014,'b',75,corner=.04,kind=0)                     # 後壁檢修板：引擎甲板打掉才看得到
    for x in(.25,.67):bolt((s*x,1.13,-2.514),(0,0,-1),.018,'m',75,.012)
for i in range(7):x=-.78+.26*i;bar((x,.68,-2.50),(x,.93,-2.50),.030,.030,(0,0,-1),'d',75,0)
n_=V((0,-.235,-.24)).normalized();lat([(0,.12),(.020,.12),(.030,.09),(.034,.03)],(-.12,.52,-2.382),n_,12,'a',76,cap1=True,sm=30,kind=0)            # 起動曲柄口蓋
for s in(1,-1):
    slab([(-2.42,.62),(-2.50,.62),(-2.68,.66),(-2.70,.74),(-2.60,.80),(-2.48,.80)],s*.80,s*.84,'a',77,kind=0);slab([(-2.42,.62),(-2.50,.62),(-2.68,.66),(-2.70,.74),(-2.60,.80),(-2.48,.80)],s*.90,s*.94,'a',77,kind=0);rod((s*.77,.71,-2.645),(s*.965,.71,-2.645),.024,.024,'m',77,7,cap0=True)
slab([(-2.47,.66),(-2.60,.68),(-2.70,.72),(-2.70,.78),(-2.60,.82),(-2.50,.84)],-.06,.06,'m',77)                                          # 中央拖車鉤

# ================= 引擎艙：甲板、艙蓋、兩側進氣口、尾板、涉水消音器 =================
cur[0]='p3_eng'
d1,d2=DK[:2],DK[1:]
face([(-HW,d1[0][1],d1[0][0]),(HW,d1[0][1],d1[0][0]),(HW,d1[1][1],d1[1][0]),(-HW,d1[1][1],d1[1][0])],(0,1,0),'b',1,None,6,3);face([(-HW,d2[0][1],d2[0][0]),(HW,d2[0][1],d2[0][0]),(HW,d2[1][1],d2[1][0]),(-HW,d2[1][1],d2[1][0])],(0,1,0),'c',2,0,6,3)
bar((-HW,DK[1][1],DK[1][0]),(HW,DK[1][1],DK[1][0]),.030,.010,(0,1,0),'a',2,0);bar((-HW,DK[0][1],DK[0][0]-.02),(HW,DK[0][1],DK[0][0]-.02),.040,.016,(0,1,0),'d',1,0)
def ondk(z,l=0):
    a,b=(DK[0],DK[1]) if z>DK[1][0] else (DK[1],DK[2]);t=(z-a[0])/(b[0]-a[0]);n=V((0,a[0]-b[0],a[1]-b[1])).normalized();n=V((0,abs(n.y),-abs(n.z)));return V((0,a[1]+(b[1]-a[1])*t,z))+n*l,n
def lid(x,z,w,d,t,key,id,kd,hx=()):
    p,n=ondk(z);cushion((x,p.y,p.z),n,(0,0,1),w,d,t,key,id,kd,.055,.022);q,_=ondk(z,t)
    plate((x,q.y,q.z),n,w*.62,d*.60,.006,'d' if key!='d' else 'b',id,up=(0,0,1),corner=.03,kind=0)
    for dx in hx:
        q,_=ondk(z+d/2+.02,.018);lat([(-.050,.018),(.050,.018)],(x+dx,q.y,q.z),(1,0,0),6,'m',id,cap0=True,cap1=True);q,_=ondk(z+d/2-.03,t*.55);plate((x+dx,q.y,q.z),n,.10,.075,.012,'m',id,up=(0,0,1))
# 前段三片檢修蓋、後段兩片大蓋（M 型的防彈進氣蓋，涉水時關死）
lid(-.492,-1.265,.72,.74,.040,'a',3,7,(.24,));lid(.262,-1.41,.34,.43,.040,'c',4,0);lid(.648,-1.265,.35,.74,.040,'b',5,0,(-.06,))
for s in(1,-1):
    lid(s*.525,-2.205,.64,.445,.052,'a' if s>0 else 'd',6 if s>0 else 7,0,(-.20,.20))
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
# 發煙罐架（右半邊尾板）的位置 M 型改成空的，只剩安裝座；左右各一條拖纜跨過甲板，扣在尾鉤上
q=tail(.35);plate((-.50,q.y,q.z),tn,.34,.16,.014,'c',12,corner=.02,kind=0)
def cable_(pts,id,r=.017):
    pipe(pts,r,'m',id,6)
p=lambda z,l=.022:ondk(z,l)[0]
q0,q1=p(-1.76),p(-2.50)
cable_([(.86,tail(.35).y,tail(.35).z-.05),(.80,1.30,-2.655),(.60,1.44,-2.53),(.20,p(-2.47).y,-2.47),(.02,p(-2.36).y,-2.36),(.0,p(-2.05).y,-2.05),(.02,q0.y,q0.z),(.06,p(-1.45).y,-1.45),(.05,p(-.98).y,-.98),(-.02,p(-.84).y,-.84),(-.10,p(-.80).y,-.80)],20)
cable_([(-.10,p(-.80).y,-.80),(-.40,p(-.80).y,-.80),(-.84,p(-.81).y,-.81),(-.895,p(-.90).y,-.90),(-.895,p(-1.62).y,-1.62),(-.90,p(-2.02).y,-2.02),(-.90,p(-2.42).y,-2.42),(-.89,1.36,-2.60),(-.86,tail(.35).y,tail(.35).z-.05)],20)
for s in(1,-1):
    q=tail(.35);c=(s*.86,q.y-.03,q.z-.075);lat([(-.022,.030),(.022,.030)],c,(1,0,0),7,'x',21,cap0=True,cap1=True,sm=40)

# ================= 砲塔 =================
cur[0]='p3_tur'
TB=1.627
roofp=[(.642,2.092,.915),(.645,2.168,.18),(.45,2.168,-.55),(.30,2.160,-.62)]                      # 頂板外緣：左半邊
basep=[(.745,1.665,1.030),(.877,TB,.636),(.906,TB,.18),(.70,TB,-.54),(.42,TB,-.70)]               # 底緣；第一點在正面框板的下角
lat([(0,.755),(.010,.755)],(0,TB-.010,0),(0,1,0),24,'dk',22,sm=30)                              # 座圈上環
ring_=[(x,y,z) for x,y,z in basep]+[(-x,y,z) for x,y,z in basep[::-1]];away(ring_,[(1,2,3,4,5,6,7,8),(0,1,8,9)],(0,3,0),'dk',22)
def wall(a,b,c,d,key,id,kd,s,nx=2,ny=2):
    m=lambda p:(s*p[0],p[1],p[2]);return face([m(a),m(b),m(c),m(d)],(s,.35,-.2),key,id,kd,nx,ny)
for s in(1,-1):
    wall(roofp[0],roofp[1],basep[2],basep[1],'a',23,7,s,3,3)                                                        # 前半側板
    m=lambda p:(s*p[0],p[1],p[2]);away([m(roofp[0]),m(basep[0]),m(basep[1])],[(0,1,2)],(0,1.9,.5),'d',24,kind=0)        # 側板下緣往內折的三角
    wall(roofp[1],roofp[2],basep[3],basep[2],'b',25,0,s,3,2);wall(roofp[2],roofp[3],basep[4],basep[3],'c',26,0,s,1,2)
    for a,b in((roofp[1],basep[2]),(roofp[2],basep[3]),(roofp[0],roofp[1]),(roofp[1],roofp[2])):bar(m(a),m(b),.022,.008,(s,.6,-.1),'c',23,0,False)        # 焊道
away([(s*x,y,z) for s in(1,-1) for x,y,z in(roofp[3],basep[4])],[(0,1,3,2)],(0,1.9,0),'d',27,kind=0)                              # 後壁：裝填彈艙打掉也是封死的
away([(x,y,z) for x,y,z in roofp]+[(-x,y,z) for x,y,z in roofp[::-1]],[(0,1,6,7),(1,2,5,6),(2,3,4,5)],(0,0,0),'a',28,25)             # 頂板
# 進彈口法蘭：接在後壁上，彈艙打掉時剩一塊鎖死的蓋板
wn=V((0,.13,-1)).normalized();wp=lambda y,l=0:V((0,y,-.62-.08*(2.16-y)/(2.16-TB)))+wn*l
plate((0,*wp(1.955).yz),wn,.46,.28,.016,'c',29,kind=0);plate((0,*wp(1.955,.016).yz),wn,.34,.18,.010,'dk',29,kind=0)
for x in(-.20,0,.20):
    for y in(1.835,2.075):bolt((x,*wp(y,.016).yz),wn,.014,'m',29,.010)
# 正面框板：砲盾的開口
a,b=V((0,2.092,.915)),V((0,1.665,1.030));fd_=(b-a).normalized();fn=V((0,-fd_.z,fd_.y));fn=fn if fn.z>0 else -fn;FL=(b-a).length
fr=lambda x,v,l=0:tuple(V((x,0,0))+a+fd_*v+fn*l)
OP=(.033,.402)                                       # 開口的上下緣（沿板面）
holed(fr(-.66,0,.03),fr(.66,0,.03),fr(-.66,FL,.03),[(.66-.612,.66+.612,*OP)],fn,'b',30,0)
for s in(1,-1):away([fr(s*.66,0,.03),fr(s*.66,FL,.03),fr(s*.745,FL,.03)],[(0,1,2)],(0,1.9,0),'b',30,kind=0);face([fr(s*.66,0,.03),fr(s*.642,0,-.005),fr(s*.745,FL,-.005),fr(s*.745,FL,.03)],(s,.2,0),'c',30,0)
face([fr(-.66,0,.03),fr(.66,0,.03),fr(.642,0,-.005),fr(-.642,0,-.005)],(0,1,0),'c',30,0,2);face([fr(-.745,FL,.03),fr(.745,FL,.03),fr(.745,FL,-.005),fr(-.745,FL,-.005)],(0,-1,0),'dk',30,0)
# 開口裡面：四壁與後擋板，主砲打掉時看到的是搖架座，不會穿幫
q=[fr(x,v,l) for l in(.030,-.235) for x,v in((-.612,OP[0]),(.612,OP[0]),(.612,OP[1]),(-.612,OP[1]))];away(q,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],fr(0,.2,-.08),'dk',31,inward=True)
for s in(1,-1):plate(fr(s*.50,.21,-.232),fn,.12,.30,.030,'m',31);plate(fr(s*.20,.21,-.232),fn,.10,.34,.020,'d',31,kind=0)
plate(fr(0,.21,-.232),fn,.26,.22,.026,'c',31,kind=0)
# 側面雙扇艙門
def door(s):
    A,B,C,D=(V((s*p[0],p[1],p[2])) for p in(roofp[1],roofp[2],basep[3],basep[2]));n=(B-A).cross(D-A).normalized();n=n if n.x*s>0 else -n
    at=lambda u,v,l=0:A.lerp(B,u).lerp(D.lerp(C,u),v)+n*l;up=(A-D).normalized();lu=(B-A).length;lv=(D-A).length
    plate(at(.50,.455),n,lu*.90,lv*.80,.012,'d',32,up=up,corner=.05,kind=0)                                 # 門框
    for u,w,key,kd,id in((.285,.395,'a',7,33),(.715,.395,'c',0,34)):plate(at(u,.455,.010),n,lu*w,lv*.70,.022,key,id,up=up,corner=.04,kind=kd)
    for u in(.055,.945):                              # 鉸鏈：門的前後兩側各三只
        for v in(.20,.45,.70):q=at(u,v,.016);h=up*.040;lat([(-.045,.022),(.045,.022)],q,up,6,'m',33 if u<.5 else 34,cap0=True,cap1=True);plate(at(u+(.045 if u<.5 else -.045),v,.030),n,.075,.055,.010,'m',33 if u<.5 else 34,up=up)
    plate(at(.285,.44,.030),n,.185,.135,.045,'d',35,up=up,bev_=.20,kind=0);plate(at(.285,.44,.075),n,.11,.020,.004,'dk',35,up=up)                  # 前扇：觀察窗
    plate(at(.715,.44,.030),n,.120,.155,.022,'b',36,up=up,corner=.025,kind=0);lat([(0,.034),(.022,.030)],at(.715,.44,.050),n,8,'dk',36,cap1=True)     # 後扇：手槍射擊口
    for u,v in((.46,.74),(.54,.15)):q=at(u,v,.030);rod(q,q+n*.030,.014,.014,'m',34,5);rod(q+n*.028-up*.03,q+n*.028+up*.05,.012,.012,'m',34,5,cap0=True)
    q0,q1=at(.06,-.0,.010),at(.94,-.0,.010);bar(q0,q1,.030,.045,n*.8+V((0,.6,0)),'c',32,0)                                        # 門上的擋雨條
    q=at(-.05,.84,.0);block(.07,.10,.09,q+n*.03,'m',23)                                                        # 側板下角的吊鉤座
    a_,b_=(V((s*x,2.168,z)) for x,z in((.56,.10),(.45,-.30)));pipe([a_,a_+V((0,.045,0)),b_+V((0,.045,0)),b_],.011,'m',28,4)                       # 頂上的扶手
    # 後側板：手槍射擊口的圓錐塞
    A,B,C,D=(V((s*p[0],p[1],p[2])) for p in(roofp[2],roofp[3],basep[4],basep[3]));n=(B-A).cross(D-A).normalized();n=n if n.x*s>0 else -n;c=A.lerp(B,.5).lerp(D.lerp(C,.5),.52)
    lat([(0,.085),(.018,.080),(.030,.045),(.065,.030)],c,n,9,'d',37,cap1=True,sm=30,kind=0)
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
for i in range(5):                                    # 觀察窗：上下兩片滑動護蓋，中間一道黑縫
    a=2*pi*i/5+pi/2;c,si=math.cos(a),math.sin(a);n=V((c,0,si));q=lambda r,y:V((0,CY+y,CZ))+n*r+V((0,0,0))
    plate(q(.370,.098),n,.23,.066,.022,'d',42,kind=0);plate(q(.352,.186),n,.23,.062,.034,'d',42,kind=0);plate(q(.352,.142),n,.19,.020,.020,'dk',42)
for i in range(8):a=pi/4*i+.2;bolt((.298*math.cos(a),CY+.296,CZ+.298*math.sin(a)),(0,1,0),.015,'m',41,.010)
# 頂板上的通風罩、信號孔、吊鉤、短天線（接管後加的；鞭形天線原本在右擋泥板，主砲轉過去會撞到，所以改裝在砲塔上）
ry=lambda z:2.168 if z<.18 else 2.168+(2.092-2.168)*(z-.18)/(.915-.18)
lat([(0,.110),(.030,.110),(.034,.125),(.050,.125),(.066,.075)],(-.25,ry(.36)-.004,.36),(0,1,0),12,'d',43,cap1=True,sm=30,kind=0)
lat([(0,.085),(.022,.085),(.030,.060)],(.40,ry(.12)-.002,.12),(0,1,0),11,'c',44,cap1=True,sm=30,kind=0);block(.07,.03,.05,(.40,ry(.12)+.026,.02),'m',44)
for s in(1,-1):pipe([(s*.56,ry(.80)-.005,.80),(s*.56,ry(.80)+.055,.80),(s*.56,ry(.80)+.055,.72),(s*.56,ry(.72)-.005,.72)],.014,'m',28,5)
plate((.02,ry(.50),.50),(0,1,.10),.34,.30,.008,'b',45,up=(0,0,1),corner=.03,kind=0)
for x in(-.12,.16):
    for z in(.39,.61):bolt((x,ry(z)+.008,z),(0,1,0),.013,'m',45,.008)
AX,AZ=-.33,-.02+.0;lat([(0,.050),(.014,.050),(.020,.030),(.075,.026),(.085,.016)],(AX-.10,2.166,AZ+.02),(0,1,0),8,'dk',46,cap1=True,sm=30);rod((AX-.10,2.24,AZ+.02),(AX-.10,2.95,AZ+.02),.011,.007,'dk',46,5)

# ================= 裝填彈艙：外形大小就是史實的砲塔置物箱 =================
cur[0]='p3_feed'
top=[(.497,-.775),(.497,-1.10),(.455,-1.235),(.33,-1.330),(.12,-1.382)];bot=[(.314,-.775),(.314,-1.19),(.300,-1.300),(.21,-1.372),(.08,-1.392)]
full=lambda L:[(x,z) for x,z in L]+[(-x,z) for x,z in L[::-1]]
yt=lambda z:2.235+(z+.775)*.10                        # 蓋子往後斜下去
def ringy(L,f):return [(x,f(z),z) for x,z in full(L)]
def belt_(A,B,key,id,kd,sm=35):n=len(A);return away(A+B,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],(0,1.98,-1.05),key,id,sm,kd)
Ru=ringy(top,lambda z:yt(z)-.030);Rm=ringy(top,lambda z:1.985);Rs=ringy(bot,lambda z:1.930);Rb=ringy(bot,lambda z:1.757)
belt_(Ru,Rm,'a',47,7);belt_(Rm,Rs,'d',48,0);belt_(Rs,Rb,'b',49,0);away(Rb,[tuple(range(10))],(0,3,-1),'dk',49)
lp=[(x*1.014,z-.008*(z<-.8)) for x,z in top];Lb=[(x,yt(z)-.040,z) for x,z in full(lp)];Lt=[(x,yt(z),z) for x,z in full(lp)];belt_(Lb,Lt,'c',50,0)          # 蓋子的折邊
away(Lt,[(0,1,8,9),(1,2,3,4,5,6,7,8)],(0,0,-1),'c',50,kind=0)
tl=lambda z,l=0:V((0,yt(z)+l,z))
un=V((0,1,-.10)).normalized()
for s in(1,-1):                                       # 兩片防爆板：四周一道接縫，螺栓鎖住，裡面炸開時往上掀
    plate((s*.235,*tl(-.995).yz),un,.40,.36,.004,'dk',51,up=(0,0,1),corner=.03);plate((s*.235,*tl(-.995,.003).yz),un,.365,.325,.012,'a' if s>0 else 'b',52 if s>0 else 53,up=(0,0,1),corner=.025,kind=0)
    for dx in(-.145,.145):
        for dz in(-.13,.13):bolt((s*.235+dx,*tl(-.995+dz,.015).yz),un,.015,'m',52 if s>0 else 53,.008)
    bar((s*.10,*tl(-1.20).yz),(s*.10,*tl(-1.36).yz),.040,.012,un,'m',50)
    # 上緣一排鉚釘、兩側往前伸的耳板（包住車長塔後面）
    for z in(-.85,-1.02):bolt((s*.497,2.14,z),(s,0,0),.014,'m',47,.008)
    face([(s*.497,2.215,-.775),(s*.497,2.00,-.775),(s*.497,2.00,-.70),(s*.480,2.205,-.64)],(s,0,0),'b',54,0);face([(s*.485,2.215,-.775),(s*.485,2.00,-.775),(s*.485,2.00,-.70),(s*.470,2.205,-.64)],(-s,0,0),'dk',54)
    slab([(-.70,1.82),(-.79,1.80),(-.79,1.86),(-.70,1.88)],s*.20,s*.25,'m',55)                                      # 托架：鎖在砲塔後壁
# 進彈口：彈艙前壁到砲塔後壁的護套（比法蘭小一圈，鎖在上面）
b0=[(x,y,-.78) for x,y in((-.20,1.845),(.20,1.845),(.20,2.065),(-.20,2.065))];b1=[(x,y,wp(y,.018).z) for x,y,_ in b0];away(b0+b1,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],(0,1.955,-.72),'canvas',56,20,6)
for y in(1.845,2.065):bar((-.21,y,-.745),(.21,y,-.745),.030,.010,(0,1 if y>2 else -1,0),'dk',56,0)
# 後補彈小門：往下開，兩只鉸鏈、一支把手
c=V((0,1.855,-1.392));plate(c,(0,0,-1),.20,.16,.006,'dk',57,corner=.02);plate(c+V((0,0,-.005)),(0,0,-1),.175,.135,.016,'c',57,corner=.018,kind=0)
for x in(-.055,.055):lat([(-.025,.013),(.025,.013)],(x,1.785,-1.408),(1,0,0),6,'m',57,cap0=True,cap1=True)
pipe([(-.035,1.895,-1.408),(-.035,1.895,-1.435),(.035,1.895,-1.435),(.035,1.895,-1.408)],.008,'m',57,4)
for s in(1,-1):bar((s*.32,2.10,-1.337),(s*.32,2.02,-1.337),.05,.014,(s*.35,0,-1),'m',47,2)

# ================= 感測鏡 =================
cur[0]='p3_eye'
EY=CY+.236
lat([(-.118,.10),(-.110,.215),(-.02,.235),(.030,.235),(.052,.215),(.058,.14)],(0,EY,CZ),(0,1,0),18,'m',58,cap0=True,cap1=True,sm=30)                     # 轉盤：縮在塔口裡，比塔口小一圈
for i in range(6):a=pi/3*i+.3;bolt((.186*math.cos(a),EY+.054,CZ+.186*math.sin(a)),(0,1,0),.013,'dk',58,.008)
R=[sect(z_,w,t,b,3.0,N=12) for z_,w,t,b in((-.115,.060,EY+.110,EY+.045),(-.07,.085,EY+.140,EY+.045),(.075,.095,EY+.150,EY+.045),(.110,.092,EY+.146,EY+.045))]
put(loft('pod',[[(x,y,z+CZ) for x,y,z in r] for r in R]),'b',59,45,0)
lat([(-.004,.040),(.014,.040),(.018,.046),(.030,.046),(.030,.036),(.010,.034)],(0,EY+.095,CZ+.108),(0,0,1),12,'dk',60,sm=30)
lat([(.008,.036),(.016,.026),(.020,0)],(0,EY+.095,CZ+.108),(0,0,1),10,'red',61,sm=50)
away([(x,EY+y,CZ+z) for x,y,z in((-.095,.150,.105),(.095,.150,.105),(.085,.145,.165),(-.085,.145,.165))],[(0,1,2,3)],(0,0,CZ),'c',59,kind=0);away([(x,EY+y-.006,CZ+z) for x,y,z in((-.095,.150,.105),(.095,.150,.105),(.085,.145,.165),(-.085,.145,.165))],[(0,1,2,3)],(0,9,CZ),'dk',59)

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
SAME={'p3_hull':{**dict.fromkeys((42,43,44,45,46,56,58,59,60,61,62),41),**dict.fromkeys((1,3,4,7,9,10,11),2),**dict.fromkeys((22,23,25,26),21),**dict.fromkeys((16,17,14),15),39:33,34:33,36:35,37:35,51:49,50:49,48:47,20:19},
      'p3_tur':{**dict.fromkeys((33,34,35,36,37),32),**dict.fromkeys((24,25,26),23),**dict.fromkeys((43,44,45),28),42:40},
      'p3_eng':{10:8,9:8,11:8,18:16,17:16,20:2,21:12,14:12},'p3_feed':{52:51,53:51,50:51,48:47,49:47,57:47,54:47}}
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
