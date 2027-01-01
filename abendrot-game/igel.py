# 新單位：Igel 刺蝟 小型履帶自爆車（第一代・接管兵器改裝・雜魚）。2027-01-01 整台重做（前一版只有 1484 面，主人嫌太陽春）。
# 骨架借 Sd.Kfz. 303b「Goliath」汽油引擎型：全長 1.63、寬 .91、高 .62 公尺，離地 .168，裝藥 100 公斤，Zündapp SZ7 雙缸二行程引擎；
#   每側四個小路輪、兩個托帶輪、後方輻條誘導輪、前方主動輪，車頂有突起的進氣罩（V 型引擎型的特徵），尾艙原本是電纜捲盤。
#   尺寸與特徵見 wardrawings.be 的 SdKfz303-Goliath、panzernet.net 的 goliath。
# 取捨：放大到長 1.94（不含引信桿）、寬 1.27、高約 .9 公尺，手機上才看得到、打得到；炸藥改成露在外面的三桶錐形裝藥（借 Borgward IV「炸藥盒掛在車頭」的配置）；
#   接觸引信桿短而粗、直的、頂端是壓板，遠看是刺蝟的刺，不做成細長觸鬚；捲盤空著、留一截剪斷的線頭，AI 只加一顆紅色感測鏡和短天線。
#   桶徑、桶長、引信桿、油箱、消音器的尺寸都是自訂，不是史實。
# 模型鍵（各自獨立，原點都在車體中心、離地 .42）：z_hub 車體含炸藥艙、z_eng 引擎艙、z_whlL／z_whlR 左右履帶、z_eye 感測鏡與天線。單位公尺，不縮放。
# 省面：看不見的底面、被埋住的端面都不做。執行（cwd＝abendrot-game）：blender --background --python igel.py
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

YEL,RED=('glow',7),('red',7)             # 警示漆：黃、紅（借發光件的色鍵，材質改成一般漆面才不會發光）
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
def slab(poly2,x0,x1,key,id,skip=(),sm=30):
    """側面圖（z,y）上的多邊形往左右長成一塊板；skip＝不做的邊（看不到的）"""
    A=sum(poly2[i-1][0]*poly2[i][1]-poly2[i][0]*poly2[i-1][1] for i in range(len(poly2)))
    if A>0:poly2=poly2[::-1]
    x0,x1=min(x0,x1),max(x0,x1);n=len(poly2);vs=[P(x0,y,z) for z,y in poly2]+[P(x1,y,z) for z,y in poly2]
    fs=[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n) if i not in skip]+[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    return put(outw(mesh('slab',vs,fs)),key,id,sm)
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

# ---------------- 履帶 ----------------
SPR=(.745,-.03,.165);IDL=(-.745,-.045,.160);ROAD=[(z,-.235,.125) for z in(.51,.17,-.17,-.51)];RET=[(.29,.098,.055),(-.27,.095,.055)]   # (z, y, 半徑)；tools/roll_mesh.gd 的 SPEC 要跟著改
BT,TX,TW,NL=.018,.53,.20,32              # 帶身厚、履帶中心離中線、寬、一圈幾節
def route():
    from functools import cmp_to_key
    pts=sorted({(round(z+math.cos(pi*k/7)*r,6),round(y+math.sin(pi*k/7)*r,6)) for z,y,r in [SPR,IDL]+ROAD+RET for k in range(14)})
    cr=lambda o,a,b:(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    def half(ps):
        h=[]
        for p in ps:
            while len(h)>1 and cr(h[-2],h[-1],p)<=1e-5:h.pop()
            h.append(p)
        return h[:-1]
    return half(pts)+half(pts[::-1])     # (z,y) 逆時針
inner=route()
def grow(pl,o):
    out=[];n=len(pl)
    for i in range(n):
        a,b,c=V(pl[i-1]),V(pl[i]),V(pl[(i+1)%n]);p=(b-a).normalized();q=(c-b).normalized();m=V((p.y+q.y,-p.x-q.x)).normalized()
        out.append(tuple(b+m*(o/max(.5,m.dot(V((p.y,-p.x)))))))
    return out
outer=grow(inner,BT)
def stations(pl,n):                      # 沿外緣等距 n 點：(z, y, 走向)
    L=[math.dist(pl[i],pl[(i+1)%len(pl)]) for i in range(len(pl))];T=sum(L);out=[]
    for k in range(n):
        s=(k+.5)*T/n;i=0
        while s>L[i]:s-=L[i];i+=1
        a,b=V(pl[i]),V(pl[(i+1)%len(pl)]);q=a.lerp(b,s/L[i]);out.append((q.x,q.y,(b-a).normalized()))
    return out,T/n
ST,PITCH=stations(outer,NL);print('履帶一節',round(PITCH,4),'公尺')
def whl(s):
    cur[0]='z_whl'+('L' if s>0 else 'R');o=(s,0,0);X=lambda d:s*(TX+d)
    def disc(z,y,r,n,t0,t1,key,id):lat([(t0,r),(t1,r)],(s*TX,y,z),o,n,key,id,cap0=True)          # 內側那一片輪子，導齒從兩片中間過
    for i,(z,y,r) in enumerate(ROAD):
        disc(z,y,r,7,-.07,-.014,'dk',40+i)
        lat([(.014,r),(.068,r),(.072,r*.78)],(s*TX,y,z),o,11,'dk',40+i)            # 膠圈
        lat([(.066,r*.78),(.034,r*.40),(.074,r*.34)],(s*TX,y,z),o,11,'c' if i!=2 else 'd',50+i,cap1=True)      # 壓成碟形的鋼輪盤、輪轂（第三個是換過的備品，顏色不同）
    for i,(z,y,r) in enumerate(RET):
        lat([(-.06,r),(.062,r),(.070,r*.5)],(s*TX,y,z),o,7,'m',44+i,cap1=True)
    z,y,r=SPR                                     # 主動輪：九齒
    disc(z,y,r*.97,8,-.07,-.014,'m',46)
    lat([(.014,r),(.056,r),(.040,r*.74),(.040,r*.44),(.078,r*.36)],(s*TX,y,z),o,12,'m',46,cap1=True,sm=30)
    for i in range(9):
        a=2*pi*i/9;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:P(X(x),y+R*si+t*c,z+R*c-t*si)
        vs=[Q(r*.96,-.026,.020),Q(r*.96,.026,.020),Q(r*1.19,0,.026),Q(r*.96,-.026,.052),Q(r*.96,.026,.052),Q(r*1.19,0,.046)]
        put(mesh('th',vs,[(5,4,3)[::s],(0,2,5,3)[::s],(2,1,4,5)[::s]]),'c',25)
    for i in range(5):
        a=2*pi*(i+.5)/5;lat([(0,.026)],(X(.0405),y+r*.59*math.sin(a),z+r*.59*math.cos(a)),o,5,'dk',47,cap1=True)
    z,y,r=IDL                                     # 誘導輪：輻條式
    lat([(-.066,r*.80),(-.066,r),(.064,r),(.064,r*.80),(-.066,r*.80)],(s*TX,y,z),o,12,'c',48,sm=30)
    lat([(-.05,r*.27),(.078,r*.22)],(s*TX,y,z),o,6,'m',49,cap1=True)
    for i in range(5):
        a=2*pi*i/5;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:P(X(x),y+R*si+t*c,z+R*c-t*si)
        vs=[Q(R,t,x) for R,w in((r*.2,.021),(r*.84,.014)) for t,x in((-w,.012),(w,.012),(w,.048),(-w,.048))]
        put(mesh('sp',vs,[(0,1,5,4)[::-s],(2,3,7,6)[::-s],(1,2,6,5)[::-s],(3,0,4,7)[::-s]]),'d',39)
    R=[[(X(dx),yy,zz) for zz,yy in pl] for dx,pl in((-TW/2,outer),(TW/2,outer),(TW/2,inner),(-TW/2,inner),(-TW/2,outer))]
    o_=loft('belt',R,cap=False);b=bmesh.new();b.from_mesh(o_.data);bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-6);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o_.data);b.free();put(o_,'dk',38)
    a=PITCH*.43
    for zz,yy,d in ST:                            # 每一塊履帶板：平板加一道偏後的抓地稜；貼著帶身的底面不做
        nz,ny=d.y,-d.x;Q=lambda t,h,x:P(X(x),yy+d.y*t+ny*h,zz+d.x*t+nz*h)
        sec=[(-a,-.004),(-a*.35,.042),(a*.15,.042),(a,.012),(a,-.004)];w=TW/2+.006
        vs=[Q(t,h,x) for x in(-w,w) for t,h in sec];fs=[(i,i+1,i+6,i+5) for i in range(4)]+[tuple(range(5)),tuple(range(5,10))]
        put(outw(mesh('link',vs,fs)),'m',20,25)
    a=PITCH*.24
    for zz,yy,d in ST:                            # 導齒：朝內的小楔子，走兩片輪子中間
        nz,ny=d.y,-d.x;Q=lambda t,h,x:P(X(x),yy+d.y*t+ny*h,zz+d.x*t+nz*h);h=-BT+.003
        vs=[Q(-a,h,-.012),Q(a,h,-.012),Q(a,h,.010),Q(-a,h,.010),Q(0,-BT-.045,-.001)]
        f=[(0,4,1),(2,4,3),(0,3,4),(1,4,2)]
        put(mesh('horn',vs,[q if s<0 else q[::-1] for q in f]),'m',23)
for s in(1,-1):whl(s)

# ---------------- 車體 ----------------
cur[0]='z_hub'
def hullsec(z,w,t,b,n,N=10):return sect(z,w,t,b,n,N=N)
put(loft('tub',[hullsec(*q,n=3.2) for q in[(-.70,.33,-.03,-.19),(-.56,.375,-.03,-.25),(.22,.375,-.03,-.26),(.34,.375,-.12,-.26),(.66,.375,-.12,-.25),(.84,.345,-.13,-.20)]]),'a',61,40)      # 船形下車體：後段頂面就是引擎艙地板，前段是炸藥桶的托床
for s in(1,-1):
    slab([(-.69,-.08),(-.69,.165),(.22,.165),(.56,.06),(.83,-.05),(.83,-.16)],s*.345,s*.392,'b',62+(s>0),skip=(5,))          # 側板
    slab([(-.62,-.15),(-.66,-.20),(-.62,-.285),(.62,-.285),(.67,-.22),(.62,-.15)],s*.392,s*.425,'d',64)           # 懸吊縱樑：路輪都掛在這根樑上
    for z,y,r in ROAD:rod((s*.42,y,z),(s*(TX+.02),y,z),.032,.024,'m',65,5)                         # 路輪輪軸
    for z in(.34,-.34):lat([(-.05,.036),(.0,.036),(.01,.024)],(s*.418,-.10,z),(0,1,0),5,'dk',66,cap1=True);rod((s*.418,-.09,z),(s*.418,-.015,z),.024,.024,'m',66,3,cap1=False)     # 螺旋彈簧筒
    for z in(.17,-.20):block(.016,.15,.25,(s*.392,.055,z),'a',67,bottom=True)                         # 側面兩個儲物格的蓋子（史實：路輪做小，側邊空出兩格）
    lat([(0,.115),(.06,.075)],(s*.385,SPR[1],SPR[0]),(s,0,0),8,'d',68,cap1=True)            # 最終減速箱
    slab([(-.60,-.01),(-.60,-.085),(-.79,-.085),(-.79,-.01)],s*.385,s*.44,'d',69)                       # 誘導輪拉桿座（鎖在側板後端）
    rod((s*.43,IDL[1],IDL[0]),(s*.55,IDL[1],IDL[0]),.024,.024,'m',65,5,cap1=False)
    for z in RET:rod((s*.38,z[1],z[0]),(s*.50,z[1],z[0]),.02,.02,'m',65,4,cap1=False)
for z,w,d in((-.33,.5,.34),(.28,.44,.42)):block(w,.014,d,(0,-.262,z),'b',77,(pi,0,0))                     # 車底兩片檢修蓋
# 起爆艙：鑄造圓肩，後壁就是引擎艙隔板
put(loft('hump',[hullsec(z,w,t,-.10,3.0,12) for z,w,t in[(-.25,.372,.325),(-.19,.385,.365),(.10,.385,.375),(.22,.365,.345),(.27,.31,.28)]]),'c',70,42)
lat([(-.01,.125),(.022,.125),(.03,.095),(.042,.088)],(.0,.372,-.075),(0,1,0),10,'b',71,cap1=True,sm=30)        # 引信裝填蓋
block(.07,.05,.05,(0,.385,-.205),'m',72);pipe([(-.07,.40,-.03),(-.05,.445,-.03),(.05,.445,-.03),(.07,.40,-.03)],.011,'m',73,3)
# 三桶錐形裝藥：兩下一上疊在托床上，口往前張開
BR,TILT=.150,math.radians(4);ax=V((0,math.sin(TILT),math.cos(TILT)));up=V((0,math.cos(TILT),-math.sin(TILT)))
def barrel(c,i,long):
    c=V(c);z1=long;r=BR
    seg=[(0,.15,'d' if i else 'b'),(.15,.25,YEL),(.25,.35,RED),(.35,.45,YEL)];N=12
    for k,(a,b,key) in enumerate(seg):lat([(a,r),(b,r)],c,ax,N,key,80+i*8+k)
    lat([(.45,r),(.452,r+.014),(z1,r+.014),(z1-.006,r-.022)],c,ax,N,RED if i==2 else YEL,85+i*8,sm=30)      # 桶口法蘭：正面看只剩這一圈，漆警示色，遠處才認得出來
    lat([(z1-.006,r-.022),(z1-.15,.030)],c,ax,N,'copper',86+i*8)                       # 銅藥型罩：往內凹的錐面
    lat([(z1-.15,.033),(z1-.04,0)],c,ax,4,'dk',87+i*8)                            # 起爆管
base=V((0,.035,.22))
for i,(x,h,l) in enumerate([(.158,0,.60),(-.158,0,.60),(0,.262,.545)]):barrel(base+V((x,0,0))+up*h,i,l)
# 綁帶：繞三桶一圈的鋼帶，下緣鎖在托床
def strap(t,r,w):
    C=[(.158,0),(-.158,0),(0,.262)];pts=[]
    for k in range(15):
        a=2*pi*(k+.5)/15;q=max(C,key=lambda c:c[0]*math.cos(a)+c[1]*math.sin(a));pts.append((q[0]+math.cos(a)*r,q[1]+math.sin(a)*r))
    R=[[tuple(base+V((x*f,0,0))+up*(y*f)+ax*(t+d)) for x,y in pts] for d,f in((-w/2,1),(w/2,1),(w/2,.985))]
    put(outw(loft('strap',R,cap=False)),'m',110,35)
strap(.30,BR+.014,.045)
block(.05,.05,.07,(0,.455,.515),'dk',111,(-TILT,0,0))
# 車頭下緣：紅黃斜紋防撞板（不用白色），後面接著托床
E_=[(-.40+.1*i) for i in range(9)]
def nose(u,v):                                 # u＝左右，v＝0 下緣～1 上緣；中間往前鼓
    return (u,-.275+.175*v,.865+.05*(1-(u/.4)**2)-.05*(1-v)**2)
for i in range(8):
    a,b=E_[i],E_[i+1];sl=.06
    q=[nose(max(-.4,min(.4,a+sl*(v-.5)*(1 if 0<i else 0))),v) for v in(0,1)]+[nose(max(-.4,min(.4,b+sl*(v-.5)*(1 if i<7 else 0))),v) for v in(1,0)]
    vs=[P(*p) for p in q]+[P(p[0],p[1],p[2]-.03) for p in q];fs=[(0,1,2,3),(4,7,6,5),(1,5,6,2),(0,3,7,4)]+([(0,4,5,1)] if i==0 else [])+([(3,2,6,7)] if i==7 else [])
    put(outw(mesh('hz',vs,fs)),RED if i%2 else YEL,112+i%2)
for s in(1,-1):block(.06,.09,.09,(s*.22,-.17,.80),'m',114)
# 接觸引信桿：往前斜伸的尖刺。粗短、直的、一路收尖，前段漆警示色——像刺蝟的刺，不像觸鬚
def quill(a,d,L,key=YEL):
    a=V(a);d=V(d).normalized()
    lat([(-.03,.046),(.04,.034)],a,d,5,'m',120,cap1=True)
    lat([(.03,.027),(L*.55,.019)],a,d,5,'dk',121,kind=2);lat([(L*.55,.0195),(L,0)],a,d,5,key,122)
for s in(1,-1):
    quill((s*.345,.245,.19),(s*.45,.34,.9),.42,RED);quill((s*.365,.24,-.02),(s*.62,.50,.75),.34)
    quill((s*.18,.35,.17),(s*.34,.75,.75),.33,RED)
    quill((s*.33,-.14,.86),(s*.30,.16,1),.27,RED)
quill((0,-.17,.905),(0,.14,1),.25,RED)
# 右肩：定時引信盒與接到桶底的電線；左肩：感測鏡座
block(.15,.085,.13,(-.245,.375,.02),'d',130,(0,.1,.15),.85);lat([(0,.042),(.018,.038)],(-.245,.415,.02),(-.15,1,0),8,'brass',131,cap1=True)
pipe([(-.20,.36,.08),(-.20,.33,.235),(-.13,.27,.30)],.013,'dk',132,4)
lat([(-.03,.088),(.016,.082)],(.235,.362,.03),(.12,1,0),10,'m',133,cap1=True)
rod((.235,.37,.03),(.215,.415,.045),.014,.014,'copper',134,4)            # 感測鏡打掉之後露出來的電纜頭
# 引擎艙（拿掉 z_eng 才看得到）：後板、引擎座樑、隔板上的管路接頭
put(box('rear',.70,.25,.035,(0,.040,-.69),b=0),'b',140)
for s in(1,-1):
    block(.06,.06,.36,(s*.15,-.01,-.46),'d',141);
    rod((s*.15,.0,-.34),(s*.15,.05,-.34),.018,.018,'m',142,5)
block(.34,.02,.30,(0,-.02,-.46),'dk',143)                                    # 積油的底板
put(box('fw',.50,.22,.02,(0,.11,-.258),b=0),'d',144)
rod((.05,.08,-.266),(.05,.08,-.31),.055,.045,'m',145,7);rod((-.14,.15,-.26),(-.14,.15,-.33),.018,.018,'copper',146,6);rod((-.19,.06,-.26),(-.19,.06,-.31),.014,.014,'dk',146,5)
# 空捲盤：電纜拆掉了，只剩芯子和一截剪斷的線頭
RZ,RY=-.835,.055
for s in(1,-1):
    slab([(-.70,-.06),(-.70,.11),(RZ-.03,RY+.035),(RZ-.03,RY-.035)],s*.285,s*.305,'m',150)
    lat([(0,.05),(0,.135),(.014,.135),(.014,0)],(s*.225,RY,RZ),(s,0,0),10,'c',151,sm=30)
    for i in range(3):
        a=pi/1.5*i+.5;lat([(0,.026)],(s*.2405,RY+.085*math.sin(a),RZ+.085*math.cos(a)),(s,0,0),5,'dk',152,cap1=True)
rod((-.31,RY,RZ),(.31,RY,RZ),.018,.018,'m',153,6,cap0=True);rod((-.226,RY,RZ),(.226,RY,RZ),.055,.055,'w',154,7,cap1=False)
pipe([(.06,RY+.05,RZ),(.07,RY+.02,RZ-.06),(.085,RY-.055,RZ-.085),(.10,RY-.13,RZ-.07)],.012,'dk',155,4)
pipe([(-.10,-.13,-.70),(-.10,-.13,-.77),(.10,-.13,-.77),(.10,-.13,-.70)],.018,'m',156,5)        # 拖環

# ---------------- 引擎艙 ----------------
cur[0]='z_eng'
put(loft('hood',[hullsec(z,w,t,.02 if z<-.3 else .0,3.0,12) for z,w,t in[(-.275,.335,.30),(-.32,.342,.325),(-.60,.342,.30),(-.655,.31,.25)]]),'a',160,40)
block(.16,.05,.2,(0,.325,-.50),'b',161,(.05,0,0),.8)
# 突起的進氣罩：口朝前，裡面凹進去
I=[(-.085,.30),(-.085,.375),(-.05,.405),(.05,.405),(.085,.375),(.085,.30)];put(fix(loft('cowl',[[(x,y-.02,-.41) for x,y in I],[(x,y,-.335) for x,y in I]],cap=False)),'c',162)
C_=(0,.35)
def rim(z,f):return [(x*f,C_[1]+(y-C_[1])*f,z) for x,y in I]
vs=[P(*p) for r in(rim(-.335,1),rim(-.335,.8),rim(-.385,.75)) for p in r];put(mesh('cowlin',vs,[(i+6*k,i+6*k+6,(i+1)%6+6*k+6,(i+1)%6+6*k) for k in(0,1) for i in range(6)]+[tuple(range(17,11,-1))]),'dk',163)
put(loft('cowlb',[[(x,y-.02,-.41) for x,y in I],[(x*.6,.30+(y-.30)*.35,-.47) for x,y in I]]),'c',162)
# 雙缸：兩顆氣冷汽缸頭左右伸出引擎蓋
for s in(1,-1):
    d=(s,.95,0);p=(s*.19,.235,-.53);f=[(.03,.045)]
    for k in range(3):f+=[(.055+k*.032,.067),(.071+k*.032,.046)]
    lat(f,p,d,6,'m',164,sm=25);lat([(.135,.060),(.165,.050)],p,d,6,'d',165,cap0=True,cap1=True)
    lat([(.16,.018),(.20,.012)],p,d,5,'copper',166,cap1=True)
# 後面散熱柵
put(box('gr',.46,.17,.02,(0,.15,-.655),b=0),'dk',168)
for k in range(3):block(.45,.018,.028,(0,.095+k*.055,-.668),'m',169,(-.5,0,0),bottom=True)
# 右側消音器：排氣管從兩缸匯進來，尾管斜向後上方開口
MX,MY=-.475,.305
lat([(-.40,.035),(-.385,.066),(-.07,.066),(-.055,.035)],(MX,MY,-.30),(0,0,1),8,'m',170,cap0=True,cap1=True,sm=45)
for z in(-.62,-.44):
    lat([(-.014,.0725),(.014,.0725)],(MX,MY,z),(0,0,1),8,'d',171);block(.11,.02,.03,(-.375,.265,z),'d',172,(0,0,.1),bottom=True)
pipe([(-.285,.30,-.53),(-.36,.335,-.53),(MX+.03,MY+.03,-.53)],.022,'dk',173,5)
pipe([(.27,.315,-.565),(.20,.335,-.615),(-.28,.335,-.615),(MX+.02,MY+.03,-.61)],.020,'dk',174,5)
pipe([(MX,MY+.005,-.69),(MX,MY+.03,-.75),(MX,MY+.115,-.82)],.030,'dk',175,7,bore=.07)
# 左側圓筒油箱：黃銅油箱蓋、綁帶、油管
TXX,TY=.475,.305
lat([(-.40,.0),(-.385,.045),(-.365,.07),(-.075,.07),(-.055,.045),(-.04,.0)],(TXX,TY,-.30),(0,0,1),8,'b',176,sm=50)
for z in(-.60,-.42):lat([(-.014,.0765),(.014,.0765)],(TXX,TY,z),(0,0,1),8,'m',177);block(.11,.02,.03,(.375,.265,z),'d',178,(0,0,-.1),bottom=True)
lat([(-.02,.034),(.022,.034),(.028,.02)],(TXX,TY+.066,-.51),(0,1,0),6,'brass',179,cap1=True)
pipe([(TXX-.03,TY-.01,-.35),(.38,.25,-.31),(.30,.22,-.33)],.012,'copper',180,3)

# ---------------- 感測鏡與天線 ----------------
cur[0]='z_eye'
EX,EY,EZ=.235,.378,.03
lat([(-.004,.074),(.055,.078),(.10,.066),(.135,.030)],(EX,EY,EZ),(0,1,0),10,'c',190,cap1=True,sm=45)
lat([(-.06,.056),(.045,.056),(.045,.044),(.015,.042)],(EX,EY+.062,EZ+.045),(0,0,1),9,'dk',191,sm=30)
lat([(.014,.046),(.034,.034),(.042,0)],(EX,EY+.062,EZ+.045),(0,0,1),9,'red',192,kind=3)
block(.13,.016,.085,(EX,EY+.126,EZ+.06),'d',193,(.12,0,0),.85,bottom=True)
lat([(-.02,.026),(.03,.026),(.045,.014)],(EX+.05,EY+.05,EZ-.085),(0,1,0),6,'m',194,cap0=True,cap1=True)
block(.05,.03,.06,(EX+.03,EY+.045,EZ-.065),'d',195,bottom=True)
rod((EX+.05,EY+.09,EZ-.085),(EX+.06,EY+.40,EZ-.15),.010,.006,'m',196,4)
lat([(0,.016),(.03,.016)],(EX+.06,EY+.39,EZ-.148),(0,1,0),5,'brass',197,cap0=True,cap1=True)
import collections;cnt=collections.Counter()
for q in objs:
    q.data.calc_loop_triangles() if hasattr(q.data,'calc_loop_triangles') else None
    if '--count' in sys.argv:cnt[(q['part'],q['gid'])]+=len(q.data.loop_triangles)
if cnt:print(sorted(cnt.items(),key=lambda x:-x[1])[:60])
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.pop('z_whl',None);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
