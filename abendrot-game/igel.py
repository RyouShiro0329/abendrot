# 單位：Igel 刺蝟 小型履帶自爆車（第一代・接管兵器・雜魚）。2027-01-01 第三版：外形完全照史實的 Sd.Kfz. 303b「Goliath」V 型（汽油引擎型）。
#   主人看過第二版（車頭外露三桶炸藥、引信刺、外掛油箱）後說「太詭異」「第一代世界接管的所有外型要符合史實 只有必需要的 ai 代管改造」。
# 尺寸：實車長 1.69、寬 .91、高 .62 公尺，離地約 .17，裝藥 100 公斤，Zündapp SZ7 雙缸二行程 703 cc（Jentz／Doyle《Panzer Tracts》14，轉引自 valka.cz topic 10468）；
#   303a 是 1.62 × .84 × .60、裝藥 75 公斤。V 型的特徵：車頂有突起的進氣罩、輻條誘導輪、兩個托帶輪。
# 放大倍率 1.2（手機上才看得到），長寬高同一個倍率：目標 2.03 × 1.09 × .74。
# 側面的每個位置直接從三面圖量（the-blueprints.com 的 Sd.Kfz. 303 Ausf.B 側視圖，放大到 1791×699 的像素座標），用下面的 Z()、Y() 換成公尺；車頭在右邊。
#   每側四個落地的路輪，前面多一個抬高的小路輪；前主動輪、後誘導輪、兩個托帶輪。
#   側視圖沒有的（寬度方向的分配、車內配置、側箱的蓋子、尾端的鋼管架）看照片估：armorylife（拆開的車內、尾艙）、historyofwar（博物館實車）、valka.cz（戰時側面、俯視）。
# 車內：前段炸藥艙、中段引擎、後段電纜捲盤，中間各有一道隔板。炸藥全在車頭艙裡，外面看不到。
# AI 代管只留沒有就開不動的三樣：斜面車頭上一顆小裝甲座感測鏡、車頂後段一根短天線、捲盤拆掉後用鋼板封住的尾艙（蓋子加兩道壓條、出線口鎖一片蓋板）。
# 估計、不是史實：感測鏡與天線、封板、排氣口的確切位置（側視圖看得到側面罩子底下三道排風縫，尾管的樣子沒有查到）、引擎周邊的管線。履帶一圈的節數照側視圖的節距抓，為了和主動輪的齒對得上差一點點。
# 模型鍵（各自獨立，原點都在車體中心、離地 .42，不縮放）：z_hub 車體（含炸藥艙、側箱、尾艙）、z_eng 引擎艙（車頂大蓋、進氣罩、兩側排風罩、排氣口）、
#   z_whlL／z_whlR 左右履帶與輪子、z_eye 感測鏡與天線。打掉 z_eng 看得到引擎、隔板、炸藥艙的內蓋。
# 履帶要會轉：零件編號（履帶板 20、導齒 23、主動輪的齒 25）、輪子的位置與半徑抄在 abendrot-godot/tools/roll_mesh.gd 的 SPEC，這裡改了那邊要跟著改。
# 執行（cwd＝abendrot-game）：blender --background --python igel.py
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


# ---------------- 側視圖座標 ----------------
K=.62/643*1.2                            # 側視圖 643 像素＝實車高 .62 公尺，再放大 1.2 倍
Z=lambda px:(px-905)*K
Y=lambda py:(668-py)*K-.42               # 668＝地面
Q_=lambda *ps:[(Z(a),Y(b)) for a,b in ps]
HW=.285                                  # 中央車殼的半寬
TX,TW,LW=.4285,.205,.1175                # 履帶中心離中線、帶身寬、履帶板半寬：外緣 .546（全寬 1.09）
def bolt(p,d,r=.0085,key='m',id=9,h=.006,n=4):lat([(0,r),(h,r*.8)],p,d,n,key,id,cap1=True,sm=20)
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

# ---------------- 履帶 ----------------
RR=.054                                  # 路輪：側視圖 57 像素＝.066，扣掉履帶厚度
ROAD=[(round(Z(a),4),round(Y(b),4),RR) for a,b in((1261,605),(1009,605),(757,605),(505,605),(1418,533))]      # 最後一個是前面抬高的小路輪
RET=[(round(Z(a),4),round(Y(148),4),.047) for a in(1250,635)]
IDL=(round(Z(227),4),round(Y(455),4),.131)
SP0=(round(Z(1586),4),round(Y(327),4));NT=11
BT=.006
def route(SPR):
    pts=sorted({(round(z+math.cos(pi*k/h)*r,6),round(y+math.sin(pi*k/h)*r,6)) for L,h in((ROAD+RET,6),([SPR,IDL],11)) for z,y,r in L for k in range(2*h)})
    cr=lambda o,a,b:(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    def half(ps):
        h=[]
        for p in ps:
            while len(h)>1 and cr(h[-2],h[-1],p)<=1e-5:h.pop()
            h.append(p)
        return h[:-1]
    return half(pts)+half(pts[::-1])     # (z,y) 逆時針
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
# 節數取到主動輪每轉一齒剛好走一節，轉起來齒才會一直落在兩節中間
NL=round(sum(math.dist(a,b) for a,b in(lambda p:zip(p,p[1:]+p[:1]))(grow(route((*SP0,.139)),BT)))/(.139*2*pi/NT))
r_=.139
for _ in range(20):r_=stations(grow(route((*SP0,r_)),BT),NL)[1]*NT/2/pi
SPR=(*SP0,round(r_,4));inner=route(SPR);outer=grow(inner,BT);ST,PITCH=stations(outer,NL)
print('履帶',NL,'節，一節',round(PITCH,4),'公尺，roll_mesh 的 w：',[list(q) for q in ROAD+RET+[SPR,IDL]])
GAPS=sorted(((math.atan2(b[1]-SPR[1],b[0]-SPR[0])+math.atan2(a[1]-SPR[1],a[0]-SPR[0]))/2 for a,b in zip(ST,ST[1:]+ST[:1]) if a[0]>SPR[0]+.1 and b[0]>SPR[0]+.1),key=abs);GAP=GAPS[0]
def whl(s):
    cur[0]='z_whl'+('L' if s>0 else 'R');o=(s,0,0);X=lambda d:s*(TX+d)
    def disc(z,y,r,n,t0,t1,key,id):lat([(t0,r),(t1,r)],(s*TX,y,z),o,n,key,id,cap0=True)          # 內側那一片輪子，導齒從兩片中間過
    for i,(z,y,r) in enumerate(ROAD):             # 路輪：壓成淺碟的鋼盤
        disc(z,y,r,7,-.072,-.013,'dk',40+i)
        lat([(.013,r),(.068,r),(.072,r*.82),(.060,r*.40),(.082,r*.26)],(s*TX,y,z),o,11,'m' if i!=2 else 'd',40+i,cap1=True,sm=30)
    for i,(z,y,r) in enumerate(RET):
        lat([(-.066,r),(.066,r),(.072,r*.8),(.062,r*.62),(.078,r*.3)],(s*TX,y,z),o,10,'d',46+i,cap1=True,sm=30)
    z,y,r=SPR                                     # 主動輪：兩片圓盤，六個減重孔、六道加強肋，齒穿過履帶的節縫
    disc(z,y,r*.80,12,-.062,-.014,'d',48)
    lat([(.012,r*.80),(.040,r*.80),(.044,r*.74),(.038,r*.28),(.070,r*.22),(.076,r*.12)],(s*TX,y,z),o,14,'c',48,cap1=True,sm=30)
    for i in range(6):
        a=pi/3*i+.3;lat([(0,r*.155)],(X(.0425),y+r*.54*math.sin(a),z+r*.54*math.cos(a)),o,7,'dk',49,cap1=True)
        a+=pi/6;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:P(X(x),y+R*si+t*c,z+R*c-t*si);e=.0045
        put(outw(mesh('rib',[Q(r*.2,-e,.040),Q(r*.2,e,.040),Q(r*.76,e,.040),Q(r*.76,-e,.040),Q(r*.2,-e,.060),Q(r*.2,e,.060),Q(r*.74,e,.050),Q(r*.74,-e,.050)],[(4,5,6,7),(0,4,7,3),(1,5,6,2),(2,6,7,3)])),'a',50,kind=0)
    for i in range(NT):
        a=GAP+2*pi*i/NT;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:P(X(x),y+R*si+t*c,z+R*c-t*si)
        vs=[Q(R,t,x) for x in(.014,.036) for R,t in((r*.77,-.026),(r*1.0,-.016),(r*1.20,-.008),(r*1.20,.008),(r*1.0,.016),(r*.77,.026))]
        put(outw(mesh('th',vs,[tuple(range(6)),tuple(range(6,12))]+[(j,j+1,j+7,j+6) for j in range(5)])),'m',25,kind=2)
    z,y,r=IDL                                     # 誘導輪：六根輻條（V 型的特徵）
    lat([(-.070,r*.82),(-.070,r),(-.013,r),(-.013,r*.82),(-.070,r*.82)],(s*TX,y,z),o,14,'d',51,sm=30)
    lat([(.013,r*.82),(.013,r),(.070,r),(.074,r*.93),(.070,r*.82),(.013,r*.82)],(s*TX,y,z),o,16,'c',51,sm=30)
    lat([(-.05,r*.24),(.070,r*.24),(.084,r*.17)],(s*TX,y,z),o,9,'m',52,cap1=True,sm=30)
    for i in range(6):
        a=pi/3*i+.12;c,si=math.cos(a),math.sin(a);Q=lambda R,t,x:P(X(x),y+R*si+t*c,z+R*c-t*si)
        vs=[Q(R,t,x) for R,w in((r*.2,.013),(r*.85,.010)) for t,x in((-w,.026),(w,.026),(w*.6,.062),(-w*.6,.062))]
        put(mesh('sp',vs,[(0,1,5,4)[::-s],(2,3,7,6)[::-s],(1,2,6,5)[::-s],(3,0,4,7)[::-s]]),'c',53,kind=0)
    R=[[(X(dx),yy,zz) for zz,yy in pl] for dx,pl in((-TW/2,outer),(TW/2,outer),(TW/2,inner),(-TW/2,inner),(-TW/2,outer))]
    o_=loft('belt',R,cap=False);b=bmesh.new();b.from_mesh(o_.data);bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-6);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o_.data);b.free();put(o_,'dk',38)
    a=PITCH*.455
    for zz,yy,d in ST:                            # 履帶板：薄鋼板，前後緣各捲成一道銷管，遠看就是照片裡一條一條的橫槓
        nz,ny=d.y,-d.x;Q=lambda t,h,x:P(X(x),yy+d.y*t+ny*h,zz+d.x*t+nz*h)
        sec=[(-a,-.003),(-a*.96,.013),(-a*.45,.004),(a*.45,.004),(a*.96,.013),(a,-.003)];m=len(sec)
        vs=[Q(t,h,x) for x in(-LW,LW) for t,h in sec];put(fix_(mesh('link',vs,[(i,i+1,i+1+m,i+m) for i in range(m-1)]+[tuple(range(m)),tuple(range(m,2*m))]),s),'m',20,25)
    for zz,yy,d in ST:                            # 導齒：穿過板子中央的長孔，外面看得到一小塊，裡面走兩片輪子中間
        nz,ny=d.y,-d.x;Q=lambda t,h,x:P(X(x),yy+d.y*t+ny*h,zz+d.x*t+nz*h)
        R=[[Q(t,h,x) for t,x in((-e,-w),(e,-w),(e,w),(-e,w))] for e,h,w in((.019,.0075,.024),(.010,-BT-.036,.010))]
        vs=R[0]+R[1];put(outw(mesh('horn',vs,[(0,1,2,3)]+[(k+j,k+(j+1)%4,k+4+(j+1)%4,k+4+j) for k in(0,) for j in range(4)]+[(4,5,6,7)])),'dk',23,25)
def fix_(o,s):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.holes_fill(bm,edges=bm.edges,sides=0);n0=len(bm.faces);bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for f in [f for f in bm.faces if len(f.verts)==4 and {v.index%6 for v in f.verts}=={0,5}]:bm.faces.remove(f)      # 底面貼著帶身，不做
    bm.to_mesh(o.data);bm.free();return o
for s in(1,-1):whl(s)

# ---------------- 車體 ----------------
cur[0]='z_hub'
CZ,CY=SP0
CR=150*K                                 # 車頭圓頰的半徑（以主動輪軸為圓心）
def arc(r,a0,a1,n):return [(CZ+math.cos(math.radians(a0+(a1-a0)*i/n))*r,CY+math.sin(math.radians(a0+(a1-a0)*i/n))*r) for i in range(n+1)]
def tang(pz,py,r,up):                    # 從一點到圓頰的切點角度
    dz,dy=pz-CZ,py-CY;return math.degrees(math.atan2(dy,dz))+(-1 if up else 1)*math.degrees(math.acos(r/math.hypot(dz,dy)))
RF=(Z(1384),Y(97));FL=(Z(1500),Y(495))
t0,t1=tang(*RF,CR,True),tang(*FL,CR,False)
if t1>t0:t1-=360
cheek=arc(CR,t0,t1,9)
wall=Q_((188,495),(188,222),(437,97))+[RF]+cheek+[FL]
for s in(1,-1):
    slab(wall,s*(HW-.018),s*HW,'a',61 if s>0 else 62)                    # 兩側裝甲板：直接圍出尾艙、車頂線、車頭圓頰
    lat([(0,CR-.004),(.012,CR-.010),(.012,CR*.80),(.005,CR*.76)],(s*HW,CY,CZ),(s,0,0),16,'b',63,cap1=True,sm=25,kind=0)          # 圓頰外面的鑄造凸緣
    lat([(0,CR*.52),(.045,CR*.42),(.045,CR*.26),(.080,CR*.22)],(s*(HW+.004),CY,CZ),(s,0,0),10,'d',64,sm=30)                 # 最終減速箱與主動輪軸
    for i in range(8):
        a=2*pi*(i+.5)/8;bolt((s*(HW+.012),CY+math.sin(a)*CR*.88,CZ+math.cos(a)*CR*.88),(s,0,0),.009)
# 車頭：一片斜鋼板從車頂折下來、在下緣收圓，接一片往後縮的下板；左右夾在圓頰中間
ri=CR-.014;up_=arc(ri,tang(RF[0],RF[1]-.010,ri,True),-4,6)
strip([(RF[0]-.004,RF[1]-.010)]+up_,-(HW-.018),HW-.018,'a',65,sm=40)
e=up_[-1];lip=[(e[0]+.008,e[1]+.002),(e[0]+.008,e[1]-.020)]
strip([e]+lip+[(lip[1][0]-.018,lip[1][1]-.004)],-(HW-.018),HW-.018,'c',66,0)                                    # 上下兩片相接的折邊
low=[(lip[1][0]-.018,lip[1][1]-.004)]+arc(ri-.010,-38,-62,2)+[(FL[0],FL[1]+.004)]
strip(low,-(HW-.018),HW-.018,'b',67,0)
def onfront(t,lift=0):                    # 斜面上的一點（t＝0 車頂折角～1 收圓的地方）與法線
    a=V((RF[0]-.004,RF[1]-.010));b=V(up_[0]);d=(b-a).normalized();p=a.lerp(b,t);n=V((-d.y,d.x));return p.x+n.x*lift,p.y+n.y*lift,(0,n.y,n.x)
for s in(1,-1):                           # 斜面與圓頰之間的焊道、折角的鉸鏈
    pipe([(s*(HW-.020),y,z) for z,y in [(RF[0]-.004,RF[1]-.010)]+up_[::2]],.005,'c',68,4)
    lat([(-.045,.011),(.045,.011)],(s*.165,RF[1]-.002,RF[0]+.006),(1,0,0),6,'m',69,cap0=True,cap1=True)
    z,y,n=onfront(.34,0);plate((s*.165,y,z),n,.075,.055,.006,'b',69,up=(0,-1,0),corner=.012,kind=0)
    for dx in(-.022,.022):bolt((s*.165+dx,y+n[1]*.006,z+n[2]*.006),n,.007)
for s in(1,-1):
    for t in(.12,.50,.88):y_=onfront(t);bolt((s*.245,y_[1],y_[0]),y_[2],.008)
z,y,n=onfront(.97);plate((0,y,z),n,HW*2-.05,.010,.003,'c',66,up=(0,-1,0),kind=0)
a=math.radians(2);zz,yy=CZ+math.cos(a)*ri,CY+math.sin(a)*ri                                 # 下緣中間的三角拖鉤（照片裡最顯眼的小零件）
put(outw(mesh('hook',[P(x,y,z) for x in(-.011,.011) for z,y in((zz-.004,yy-.006),(zz+.040,yy-.002),(zz-.030,yy+.088))],[(0,1,2),(3,4,5),(0,1,4,3),(1,2,5,4)])),'m',70)
# 車底：兩片檢修蓋
strip(Q_((1500,495),(188,495))[::1],-HW,HW,'b',72)
for a,b in((620,300),(1180,330)):
    plate((0,Y(495),Z(a)),(0,-1,0),.36,b*K*.8,.008,'d',73,up=(0,0,1),corner=.02)

# 車內（打掉引擎艙才看得到）：炸藥艙內蓋、兩道隔板、引擎
B0,B1=Z(1140),Z(640)                                                                 # 炸藥艙隔板、尾艙隔板
IW=HW-.018
strip([(B0,Y(118)),((B0+RF[0])/2,Y(118)),(RF[0],Y(118))],-IW,IW,'c',74,0)                      # 炸藥艙的內蓋：封死，不露炸藥
for s in(1,-1):
    plate((s*.15,Y(118)+.006,(B0+RF[0])/2),(0,1,0),.05,.20,.008,'b',75,up=(0,0,1),kind=0)
    for z in(B0+.03,RF[0]-.03):bolt((s*.22,Y(118)+.006,z),(0,1,0),.010)
pipe([(-.05,Y(118)+.004,Z(1262)),(-.05,Y(118)+.022,Z(1262)),(.05,Y(118)+.022,Z(1262)),(.05,Y(118)+.004,Z(1262))],.006,'m',76,4)
for z,d in((B0,-1),(B1,1)):
    strip([(z+d*.008,Y(b)) for b in(96,150,340,484)][::d],-IW,IW,'b',77,0);strip([(z+d*.008,Y(96)),(z-d*.006,Y(96))][::d],-IW,IW,'c',77,0)
    for i in range(5):bolt((-.20+.10*i,Y(118),z+d*.008),(0,0,d),.008)
strip([(B1,Y(484)),(B0,Y(484))],-IW,IW,'dk',78)
FZ,TZ=Z(1020),Z(800)
lat([(-.13,.088),(-.10,.112),(.118,.112),(.124,.118),(.130,.112),(.118,.104),(-.02,.100),(-.02,0)],(0,Y(330),FZ),(0,1,0),16,'m',80,sm=35)            # 冷卻風扇的圓筒，上面開口（進氣罩正好在它上方）
lat([(-.02,.036),(.085,.032),(.095,.018)],(0,Y(330),FZ),(0,1,0),9,'c',81,cap1=True)
for i in range(6):                         # 風扇葉片
    a=2*pi*i/6;Q=lambda R,t,h:P(R*math.cos(a)-t*math.sin(a),Y(330)+h,FZ+R*math.sin(a)+t*math.cos(a))
    put(mesh('fan',[Q(.028,-.014,.030),Q(.028,.014,.066),Q(.098,.030,.070),Q(.098,-.030,.022)],[(0,1,2,3)]),'c',82+i%2,kind=2);put(mesh('fan',[Q(.028,-.014,.029),Q(.028,.014,.065),Q(.098,.030,.069),Q(.098,-.030,.021)],[(3,2,1,0)]),'d',82+i%2,kind=2)
lat([(-.02,.108),(.075,.110),(.082,.114),(.090,.110),(.120,.090),(.138,.050),(.142,0)],(0,Y(330),TZ),(0,1,0),14,'d',84,sm=45)                       # 後面那顆圓頂（飛輪與點火機構的罩子）
lat([(0,.020),(.022,.018),(.026,.030),(.036,.030)],(.03,Y(330)+.138,TZ),(0,1,0),8,'brass',85,cap1=True)
block(.24,.13,.36,(0,Y(430),(FZ+TZ)/2),'m',86);block(.17,.10,.10,(0,Y(345),(FZ+TZ)/2),'dk',87)                                               # 曲軸箱
for s in(1,-1):                            # 左右兩缸：散熱片、排氣管往側面走
    f=[(.02,.040)]
    for k in range(3):f+=[(.03+k*.028,.056),(.042+k*.028,.056),(.043+k*.028,.040)]
    lat(f,(s*.10,Y(400),(FZ+TZ)/2),(s,0,0),7,'m',88,cap1=True,sm=25)
    pipe([(s*.17,Y(385),(FZ+TZ)/2),(s*.20,Y(300),(FZ+TZ)/2-.02),(s*.235,Y(235),(FZ+TZ)/2-.02),(s*IW,Y(230),(FZ+TZ)/2-.02)],.017,'copper',89,6)
lat([(0,.020),(.10,.020),(.10,.034),(.135,.034),(.14,.022),(.20,.016),(.20,.036),(.212,.036)],(.185,Y(390),Z(700)),(0,1,0),8,'m',90,cap1=True,sm=30)          # 化油器與手油門柱（照片裡最高的那根）
block(.12,.15,.10,(-.185,Y(390),Z(712)),'w',91);block(.11,.015,.09,(-.185,Y(390)+.0825,Z(712)),'dk',92)
for dx in(-.03,.03):bolt((-.185+dx,Y(390)+.09,Z(712)),(0,1,0),.009,'copper',92,.012)
pipe([(-.16,Y(310),Z(712)),(-.13,Y(255),Z(745)),(-.06,Y(262),Z(770))],.007,'dk',93,4);pipe([(.17,Y(300),Z(705)),(.12,Y(250),Z(735)),(.07,Y(275),Z(770))],.008,'copper',93,4)

# 尾艙：車頂後段固定板、斜蓋、尾板。電纜捲盤拆掉了，蓋子用兩道壓條封死，出線口鎖一片蓋板
ZR0,ZR1=Z(637),Z(437)
plate((0,Y(97),(ZR0+ZR1)/2),(0,1,0),HW*2+.004,ZR0-ZR1,.008,'b',100,up=(0,0,1))
A_,B_=V((Z(437),Y(97))),V((Z(188),Y(222)));dd=(B_-A_).normalized();nn=V((dd.y,-dd.x));nn=nn if nn.y>0 else -nn;LN=(B_-A_).length
def onlid(t,l=0):p=A_.lerp(B_,t)+nn*l;return p.y,p.x
n3=(0,nn.y,nn.x)
y,z=onlid(.5);plate((0,y,z),n3,HW*2+.010,LN+.004,.012,'a',101,up=(0,0,1),bev_=.012)
plate((0,Y(247),Z(188)),(0,0,-1),HW*2+.010,60*K,.012,'c',102,kind=0)      # 蓋子往下折的後緣
for s in(1,-1):
    y,z=onlid(.02,.012);lat([(-.04,.011),(.04,.011)],(s*.16,y,z),(1,0,0),6,'m',103,cap0=True,cap1=True)
    y,z=onlid(.5,.012);plate((s*.135,y,z),n3,.040,LN*.94,.008,'d',104,up=(0,0,1),kind=0)                                # 封艙壓條
    for t in(.10,.36,.64,.90):y,z=onlid(t,.020);bolt((s*.135,y,z),n3,.010,h=.008)
    plate((s*.135,Y(262),Z(188)-.012),(0,0,-1),.040,.075,.008,'d',104,kind=0);bolt((s*.135,Y(262),Z(188)-.020),(0,0,-1),.010,h=.008)
y,z=onlid(.5,.012);plate((0,y,z),n3,.15,LN*.62,.005,'b',105,up=(0,0,1),corner=.015,kind=0)
plate((0,(Y(277)+Y(495))/2,Z(188)),(0,0,-1),HW*2,Y(277)-Y(495),.003,'a',106)                                        # 尾板
plate((0,Y(385),Z(188)-.003),(0,0,-1),.30,.135,.010,'d',107,corner=.018,kind=0)                                       # 出線口的封板
for i in range(4):
    for sy in(1,-1):bolt((-.12+.08*i,Y(385)+sy*.052,Z(188)-.013),(0,0,-1),.009)
for s in(1,-1):plate((s*.225,Y(395),Z(188)-.003),(0,0,-1),.05,.10,.012,'b',108,kind=0);bolt((s*.225,Y(380),Z(188)-.015),(0,0,-1),.013,h=.012)
# 尾端的鋼管架：原廠的，用來把電纜撐離履帶（上下兩根、兩端彎成環）
ZB=Z(14)
for py in(276,344):pipe([(-.44,Y(py),Z(75)),(-.525,Y(py),Z(62)),(-.515,Y(py),ZB+.028),(-.44,Y(py),ZB),(0,Y(py),ZB-.004),(.44,Y(py),ZB),(.515,Y(py),ZB+.028),(.525,Y(py),Z(62)),(.44,Y(py),Z(75))],.0105,'m',110,5)
for s in(1,-1):
    pipe([(s*.443,Y(276),Z(75)),(s*.425,Y(310),Z(75)),(s*.443,Y(344),Z(75))],.0105,'m',111,5)
    for py in(276,344):pipe([(s*.235,Y(py),Z(190)),(s*.275,Y(py),Z(80)),(s*.36,Y(py),ZB)],.0095,'m',112,5)
    pipe([(s*.36,Y(276),ZB),(s*.36,Y(344),ZB)],.008,'m',113,4);pipe([(s*.12,Y(276),ZB),(s*.12,Y(344),ZB)],.008,'m',113,4)

# 側箱（履帶圈裡面的裝甲箱）：上緣斜切；前後兩段有接縫，後面再接一個矮的小箱
def crate(s,a,b,x,top,key,id,cut=.055,kind=None):
    z0,z1=Z(a),Z(b);yb=Y(495)
    ring=lambda z,i:[(s*(HW-.002),yb,z),(s*(x-i),yb,z),(s*(x-i),Y(top)-.088*(cut>.04)-.03*(cut<=.04),z),(s*(x-i-cut),Y(top),z),(s*(HW-.002),Y(top)+.006,z)]
    return put(loft('crate',[ring(z0,0),ring(z1,0)]),key,id,20,kind)
SX=.495
for s in(1,-1):
    crate(s,619,944,SX,212,'a',120);crate(s,948,1284,SX,212,'b' if s>0 else 'a',121);crate(s,940,952,SX-.004,214,'dk',122,kind=0)
    crate(s,447,614,SX-.035,240,'a' if s<0 else 'b',123,.02,0)
    o_=(s,0,0);f=lambda x,py,px:(s*x,Y(py),Z(px))
    for px in(640,1262):                       # 前後緣的鉚釘
        for py in(316,390,470):bolt(f(SX,py,px),o_,.0075)
    for px in(465,597):
        for py in(300,470):bolt(f(SX-.035,py,px),o_,.0075)
    def cap(px,py,r,key='d'):lat([(0,r),(.007,r),(.010,r*.86),(.010,r*.2),(.018,r*.16)],f(SX,py,px),o_,14,key,125,cap1=True,sm=25,kind=0)
    cap(1061,362,.066)                          # 前面那個圓蓋，兩側都有
    lat([(.0,.024),(.012,.024),(.012,.014),(-.01,.013),(-.01,0)],f(SX,384,979),o_,10,'m',126,sm=25)                    # 圓蓋旁的小孔
    plate(f(SX,392,780),o_,302*K,186*K,.007,'b',127,corner=.022,kind=0)             # 後面的檢修門，八顆螺絲
    for px,py in((642,330),(642,455),(706,310),(852,310),(918,330),(918,455),(706,476),(852,476)):bolt(f(SX+.007,py,px),o_,.0075)
    if s<0:lat([(0,.066),(.007,.066),(.010,.057),(.010,.013),(.018,.010)],f(SX+.007,422,764),o_,14,'d',128,cap1=True,sm=25,kind=0)        # 右側的門上多一個圓蓋（照側視圖）
    else:
        for py in(345,440):plate(f(SX+.007,py,780),o_,.25,.016,.006,'d',128,kind=0)                                       # 左側的門是平的，壓兩道筋
    # 側箱頂上的消音器：平常蓋在排風罩底下，罩子打掉才看得到
    lat([(-.20,.016),(-.19,.034),(.19,.034),(.20,.016)],(s*.428,Y(200),Z(938)),(0,0,1),9,'m',130,cap0=True,cap1=True,sm=45)
    for px in(820,1050):lat([(-.008,.038),(.008,.038)],(s*.428,Y(200),Z(px)),(0,0,1),9,'d',131);pipe([(s*.428,Y(232),Z(px)),(s*.428,Y(215),Z(px))],.010,'d',131,4)
    pipe([(s*HW,Y(230),(FZ+TZ)/2-.02),(s*.36,Y(212),(FZ+TZ)/2-.02),(s*.41,Y(200),(FZ+TZ)/2-.02)],.017,'copper',132,6)
    # 下緣的懸吊縱樑：前端翹起來托住小路輪；每個路輪一支拖臂加一根彈簧
    slab(Q_((508,497),(1290,497),(1414,424),(1434,456),(1310,532),(575,532)),s*.335,s*.478,'d',140,kind=0)
    for px,py in((668,536),(928,536),(1188,536),(1410,455)):
        lat([(0,.013),(.008,.013)],f(.478,py if py<500 else 522,px),o_,5,'m',141,cap1=True)
    for i,(w,piv) in enumerate(((ROAD[3],(668,536)),(ROAD[2],(928,536)),(ROAD[1],(1188,536)),(ROAD[0],(1300,520)),(ROAD[4],(1420,448)))):
        pz,py=Z(piv[0]),Y(piv[1]);x=s*.352
        if i<4:
            q=V((w[0]-pz,w[1]-py)) ;m=(pz+q.x*.45,py+q.y*.85)
            pipe([(x,py+.006,pz),(x,m[1],m[0]),(x,w[1],w[0])],.013,'m',142,5)
        else:rod((x,py,pz),(x,w[1],w[0]),.016,.014,'m',142,6)
        rod((s*.335,w[1],w[0]),(s*(TX+.01),w[1],w[0]),.017,.017,'m',143,6,cap0=True,cap1=False)
        sz=w[0]+(.082 if i<3 else -.075 if i==3 else -.085);sy=Y(532) if i<4 else Y(505);ln=.050 if i<4 else .046              # 螺旋彈簧：一圈一圈的寬窄
        pf=[];k_=3
        for k in range(k_):pf+=[(-ln*k/k_,.021),(-ln*(k+.5)/k_,.014)]
        lat([(-ln,.018)]+pf[::-1]+[(.004,.021)],(s*.425,sy,sz),(0,1,0),6,'dk',144,cap0=True,sm=20)
        if i<4:rod((s*.352,sy-ln,sz),(s*.44,sy-ln,sz),.010,.010,'m',145,4)
    # 誘導輪軸與拉緊臂、托帶輪架
    lat([(0,.050),(.018,.050),(.03,.030),(.11,.026)],(s*HW,IDL[1],IDL[0]),o_,9,'d',146,sm=30)
    slab([(IDL[0]-.01,IDL[1]+.020),(IDL[0]-.01,IDL[1]-.020),(IDL[0]+.17,IDL[1]-.012),(IDL[0]+.17,IDL[1]+.012)],s*HW,s*(HW+.016),'m',147)
    bolt((s*(HW+.016),IDL[1],IDL[0]+.15),o_,.012)
    for z,y,r in RET:
        rod((s*HW,y,z),(s*(TX-.03),y,z),.016,.016,'m',148,6,cap1=False);lat([(0,.034),(.010,.030)],(s*HW,y,z),o_,8,'d',149,cap1=True)
    # 側板後段露出來的地方：鉚釘線
    for px,py in((215,250),(215,330),(215,470),(300,205),(390,160),(430,430),(430,300)):bolt((s*HW,Y(py),Z(px)),o_,.0075)
# 感測鏡、天線打掉之後露出來的底座與線頭
EX=.115;z,y,n=onfront(.62,0);EZ,EY=z,y
plate((EX,y,z),n,.125,.115,.005,'d',155,up=(0,-1,0),corner=.015,kind=0);z,y,_=onfront(.62,.005);rod((EX,y,z),(EX+.01,y+.022,z+.014),.010,.008,'copper',156,5)
AX,AZ=-.185,Z(535);lat([(0,.034),(.006,.034),(.006,.016),(-.01,.015),(-.01,0)],(AX,Y(97)+.008,AZ),(0,1,0),9,'d',157,sm=25)
lat([(0,.026),(.010,.026),(.016,.018)],(.17,Y(97)+.008,Z(545)),(0,1,0),9,'m',158,cap1=True,sm=30)                                    # 車頂後段原本的圓旋鈕（1943 年照片）
pipe([(.02,Y(97)+.006,Z(545)),(.02,Y(97)+.028,Z(545)),(.09,Y(97)+.028,Z(545)),(.09,Y(97)+.006,Z(545))],.006,'m',159,4)
for px in(455,620):
    for i in range(6):bolt((-.25+.10*i,Y(97)+.008,Z(px)),(0,1,0),.0075)

# ---------------- 引擎艙：車頂大蓋、進氣罩、兩側排風罩 ----------------
cur[0]='z_eng'
E0,E1,YT=Z(641),RF[0]-.004,Y(97)
plate((0,YT,(E0+Z(884))/2),(0,1,0),HW*2+.006,Z(884)-E0,.010,'a',160,up=(0,0,1),bev_=.008)                         # 後半片：加油口、把手
plate((0,YT,(E1+Z(886))/2),(0,1,0),HW*2+.006,E1-Z(886),.010,'b',161,up=(0,0,1),bev_=.006,kind=0)                    # 前半片：進氣罩坐在上面
strip([(E1,YT-.006),(E0,YT-.006)],-IW,IW,'dk',162)                                                     # 背面
for s in(1,-1):
    for i in range(3):bolt((s*(HW-.018),YT+.010,E0+.025+i*.115),(0,1,0),.0075)
    for px in(925,1060,1195,1330):bolt((s*(HW-.018),YT+.010,Z(px)),(0,1,0),.0075)
    lat([(-.05,.012),(.05,.012)],(s*.165,YT+.006,E0+.004),(1,0,0),6,'m',163,cap0=True,cap1=True)                         # 後緣鉸鏈
    plate((s*.165,YT+.010,E0+.045),(0,1,0),.085,.050,.005,'a',163,up=(0,0,1),corner=.01,kind=0)
    block(.03,.016,.05,(s*.262,YT+.016,Z(900)),'m',164)
lat([(0,.040),(.008,.040),(.010,.034),(.022,.034),(.026,.022)],(.12,YT+.010,Z(790)),(0,1,0),9,'b',165,cap1=True,sm=30)               # 油箱蓋（油箱六公升）
block(.060,.008,.012,(.12,YT+.038,Z(790)),'m',165)
plate((-.10,YT+.010,Z(790)),(0,1,0),.20,.10,.006,'a',166,up=(0,0,1),corner=.012,kind=0)
for dx in(-.085,.085):
    for dz in(-.035,.035):bolt((-.10+dx,YT+.016,Z(790)+dz),(0,1,0),.007)
# 進氣罩：後面斜、兩側收邊，口朝前、裝鐵絲網
H=Y(25)-YT-.008;yb=YT+.008
def hood(z,h,w=.232,c=.030):h=max(h,.004);c=min(c,h*.8);return [(w,yb,z),(w-.006,yb+h-c,z),(w-.006-c,yb+h,z),(-(w-.006-c),yb+h,z),(-(w-.006),yb+h-c,z),(-w,yb,z)]
def shell(a,b,key,id,kind=None):
    vs=[P(*p) for p in a+b];c=V((0,0,0))
    o=mesh('hood',vs,[(i,i+1,i+7,i+6) for i in range(5)]);return put(outw_(o),key,id,25,kind)
def outw_(o):
    b=bmesh.new();b.from_mesh(o.data);c=P(0,yb-.05,Z(1130));b.normal_update()
    for f in b.faces:
        if f.normal.dot(f.calc_center_median()-c)<0:f.normal_flip()
    b.to_mesh(o.data);b.free();return o
shell(hood(Z(885),.0),hood(Z(953),H),'c',170,0);shell(hood(Z(953),H),hood(Z(1066),H),'a',171);shell(hood(Z(1066),H-.003),hood(Z(1365),H-.003),'a',172)
fr=hood(Z(1365),H-.003);fi=[(x*.93,yb+(y-yb)*.84+.004,Z(1365)) for x,y,z in fr];fb=[(x*.93,yb+(y-yb)*.84+.004,Z(1365)-.055) for x,y,z in fr]
put(outw_(mesh('hoodf',[P(*p) for p in fr+fi],[(i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6)])),'c',173,kind=0)
put(mesh('hoodr',[P(*p) for p in fi+fb],[(i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6)]+[tuple(range(6,12))]),'dk',174,sm=10)
for i in range(13):x=-.18+.03*i;put(box('wire',.0045,H*.80,.004,(x,yb+H*.44,Z(1365)-.006),b=0),'m',175,kind=0)
for i in range(2):put(box('wire',.41,.0045,.004,(0,yb+H*(.30+.28*i),Z(1365)-.005),b=0),'m',175,kind=0)
for s in(1,-1):
    for px in(980,1090,1215,1340):bolt((s*.229,yb+.018,Z(px)),(s,.1,0),.0075)
    for px in(1078,1352):
        for k in range(2):bolt((s*(.065+.11*k),yb+H-.003,Z(px)),(0,1,0),.0075)
plate((0,yb+H-.003,Z(1215)),(0,1,0),.24,.19,.004,'b',176,up=(0,0,1),corner=.02,kind=0)                         # 罩頂加焊的補強板
# 兩側排風罩：貼著側箱斜切的上緣，底下三道排風縫
def cowl(s,z,i):return [(s*.345,Y(212)+.004,z),(s*(.365+i),Y(160)-i,z),(s*(.455-i),Y(158)-i,z),(s*(.511-i),Y(200)-i,z),(s*(.511-i),Y(290),z),(s*.493,Y(290),z)]
for s in(1,-1):
    put(fix(loft('cowl',[cowl(s,Z(716),.004),cowl(s,Z(1160),.004)])),'c' if s>0 else 'b',180,25)
    put(box('lip',.008,.010,442*K,(s*.511,Y(205),Z(938)),b=0),'d',181,kind=0)
    for a,b in((722,846),(876,1002),(1030,1154)):plate((s*.507,Y(272),Z((a+b)/2)),(s,0,0),(b-a)*K,.016,.0025,'dk',182)
    for px in(735,860,1016,1140):bolt((s*.507,Y(238),Z(px)),(s,0,0),.0075)
# 排氣口：右側排風罩的後端伸出一小截尾管，往後下方開口
pipe([(-.440,Y(212),Z(735)),(-.440,Y(212),Z(690)),(-.468,Y(222),Z(655))],.018,'dk',185,8,bore=.05)

# ---------------- 感測鏡與天線 ----------------
cur[0]='z_eye'
# 小裝甲座：坐在斜面上的鑄件，鏡頭縮在帽簷底下
zf,yc=EZ+.050,EY+.030
R=[sect(z_,w,t,b,2.8,cx=EX,N=12) for z_,w,t,b in((EZ-.055,.030,EY+.036,EY+.010),(EZ-.035,.046,EY+.056,EY-.000),(EZ+.030,.050,EY+.064,EY-.020),(zf,.046,EY+.060,EY-.026))]
put(loft('pod',R),'b',190,45,0)
lat([(-.002,.034),(.010,.032),(.010,.023),(-.006,.022)],(EX,yc-.006,zf),(0,0,1),12,'dk',191,sm=25)
lat([(-.004,.023),(.005,.017),(.009,0)],(EX,yc-.006,zf),(0,0,1),12,'red',192,kind=3)
put(fix(loft('brow',[[(EX-.046,EY+.040,zf-.004),(EX-.030,EY+.062,zf-.004),(EX+.030,EY+.062,zf-.004),(EX+.046,EY+.040,zf-.004),(EX+.040,EY+.036,zf-.004),(EX+.026,EY+.055,zf-.004),(EX-.026,EY+.055,zf-.004),(EX-.040,EY+.036,zf-.004)],
  [(EX-.044,EY+.038,zf+.020),(EX-.029,EY+.058,zf+.024),(EX+.029,EY+.058,zf+.024),(EX+.044,EY+.038,zf+.020),(EX+.039,EY+.036,zf+.020),(EX+.026,EY+.053,zf+.024),(EX-.026,EY+.053,zf+.024),(EX-.039,EY+.036,zf+.020)]])),'d',193,kind=0)
for s in(1,-1):bolt((EX+s*.047,EY+.018,EZ+.005),(s,.2,0),.0075,id=194)
# 短天線
lat([(0,.030),(.010,.030),(.014,.020),(.045,.014),(.050,.008)],(AX,Y(97)+.012,AZ),(0,1,0),9,'dk',195,cap1=True,sm=35)
rod((AX,Y(97)+.055,AZ),(AX-.004,Y(97)+.24,AZ-.020),.0075,.0050,'m',196,5)
import collections;cnt=collections.Counter()
for q in objs:
    q.data.calc_loop_triangles() if hasattr(q.data,'calc_loop_triangles') else None
    if '--count' in sys.argv:cnt[(q['part'],q['gid'])]+=len(q.data.loop_triangles)
if cnt:print(sorted(cnt.items(),key=lambda x:-x[1])[:60])
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.pop('z_whl',None);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
