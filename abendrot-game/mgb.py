# MG-Bunker 機槍碉堡（環形射口）重做（mb_*，主人 2026-12-27／28：舊的八角碉堡翻新；第一代接管兵器，寫實樸素）。
# 保留舊設計的特徵：八角形混凝土碉堡、有起伏的偽裝網和壓網的石頭、前半圈沙包、後方鐵門、通風管、一根天線、崩缺處的彎鋼筋。
# 新的地方：射口是繞一整圈的水平長縫。屋頂由室內中央粗柱托著往外懸挑（二戰的「蘑菇頂」機槍堡做法），
#   柱外一圈環形滑軌，雙聯 MG 42 的滑車沿軌道跑，整圈都打得到。
# AI 接管的痕跡只有三樣：滑車的伺服馬達、兩槍之間一顆小紅鏡片、接到屋外小發電機的電纜。
# 座標：x 左、y 上（地面 y=0）、z 前；原點＝碉堡中心、地面。單位公尺，存檔時縮一半。
# 零件：mb_shell mb_base mb_net mb_gen｜mb_ring（原點＝中心軸 y=1.10）｜mb_gun（原點＝俯仰軸，中心軸往前 1.80、y=1.49）
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(HERE,'..','blender'))
from rkit import *
random.seed(42)
RY=1.10;GY=1.49;GZ=1.80                    # 滑軌高、俯仰軸高、俯仰軸離中心
C8=math.cos(pi/8)
def octa(R,y):return [(math.sin(2*pi*(j+.5)/8)*R,y,math.cos(2*pi*(j+.5)/8)*R) for j in range(8)]
def oct_r(x,z):return max(x*math.sin(k*pi/4)+z*math.cos(k*pi/4) for k in range(8))/C8      # 這一點在多大的八角形上（外接圓半徑）
def place(n0,x,z,yaw=0,y=0):
    """把第 n0 個以後建的東西整組轉向、搬到定位。"""
    bpy.context.view_layer.update();M=Matrix.Translation(P(x,y,z))@Matrix.Rotation(yaw,4,'Z')
    for o in objs[n0:]:o.matrix_world=M@o.matrix_world
def rock(c,r,sc=(1,1,1),j=.25,sub=2):
    """不規則的石塊形狀（崩缺用的刀、壓網的石頭）。"""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1);o=bpy.context.object
    for v in o.data.vertices:
        k=r*(1+random.uniform(-j,j));v.co=V((v.co.x*k*sc[0]+c[0],v.co.y*k*sc[2]-c[2],v.co.z*k*sc[1]+c[1]))
    return o
def carve(o,cuts,key,key2,sm=30,kind=None,id=None,kind2=0,id2=None):
    """把崩缺挖出來；挖出來的斷面自己一種顏色（新鮮的碎石面比外皮深）。"""
    for m in(o,*cuts):
        while len(m.data.materials)<2:m.data.materials.append(bpy.data.materials.new('s'))
    for c in cuts:
        c.data.polygons.foreach_set('material_index',[1]*len(c.data.polygons));cut(o,c)
    bpy.context.view_layer.update();me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    for i,(k,kd,gd) in enumerate(((key,kind,id),(key2,kind2,id2))):
        b=bmesh.new();b.from_mesh(me);bmesh.ops.delete(b,geom=[f for f in b.faces if f.material_index!=i],context='FACES')
        m=bpy.data.meshes.new(o.name);b.to_mesh(m);b.free();q=bpy.data.objects.new(o.name,m);bpy.context.collection.objects.link(q)
        reg(q,k,sm if i==0 else 20,kd,gd)
    for m in(o,*cuts):bpy.data.objects.remove(m)
def rebar(pts,r=.016):reg(poly('reb',pts,r,n=4),'w',kind=2,id=33)
def quad(ps,key,kind=0,id=None):reg(mesh('q',[P(*p) for p in ps],[(0,1,2,3)]),key,30,kind,id)

# ════════════════ 碉堡本體 ════════════════
cur[0]='mb_shell'
# 牆：底腳外張、牆面微微內傾、窗台往外斜（雨水流出去，槍口也壓得低）
wall=loft('wall',[octa(R,y) for R,y in((2.84,-.3),(2.84,.20),(2.75,.29),(2.70,1.27),(2.14,1.32),(2.14,-.3),(2.84,-.3))],cap=False)
bev(wall,.025,1,25)
cut(wall,box('cut',.92,1.12,.5,(0,.54,-2.50),b=0))                                   # 門洞（內凹，後面還有牆）
carve(wall,[rock((1.10,1.20,2.52),.30,(1.25,.62,.7)),rock((-2.62,1.16,.45),.24,(.7,.7,1.3)),rock((2.80,.18,-.75),.26,(.8,.8,1.1),sub=1)],'a','d',30,5,40,0,41)
reg(lathe('flr',[(-.3,2.2),(.03,2.2)],(0,0,0),'y',8),'d',30,0,42)
reg(lathe('col',[(0,.62),(.12,.50),(1.30,.50),(1.62,.86),(1.70,.9)],(0,0,0),'y',12),'b',30,id=43)       # 中央粗柱，柱頭往外撐開托住屋頂
# 屋頂：中間厚、越往外越薄的懸挑板，邊緣有滴水線
roof=loft('roof',[octa(R,y) for R,y in((.6,1.66),(2.14,1.70),(2.74,1.75),(2.76,1.79),(2.86,1.79),(2.88,2.07),(2.46,2.27),(1.5,2.36),(.5,2.40))])
bev(roof,.03,1,28)
carve(roof,[rock((-.62,1.98,2.72),.34,(1.35,.62,.62)),rock((2.74,1.98,-.50),.28,(.62,.66,1.25)),rock((-.70,1.97,-2.72),.24,(1.2,.7,.7),sub=1)],'c','d',30,7,44,0,45)
# 崩缺處的鋼筋：沿牆水平的一根斷掉翹起來，直的幾根歪出來
rebar([(-1.02,1.93,2.60),(-.70,1.93,2.63),(-.42,1.95,2.68),(-.28,2.03,2.80)]);rebar([(-.98,2.06,2.55),(-.64,2.06,2.58),(-.24,2.07,2.57)]);rebar([(-.78,2.14,2.45),(-.76,2.02,2.62),(-.80,1.88,2.78)])
rebar([(2.60,1.95,-.12),(2.62,1.95,-.50),(2.70,1.98,-.72),(2.84,2.06,-.84)]);rebar([(2.50,2.12,-.36),(2.64,2.02,-.36),(2.80,1.90,-.33)])
rebar([(.80,1.15,2.38),(1.10,1.14,2.40),(1.30,1.15,2.45),(1.42,1.17,2.58)]);rebar([(.95,.98,2.42),(.95,1.12,2.42),(.93,1.20,2.53)])
rebar([(-2.50,1.10,.70),(-2.49,1.11,.44),(-2.60,1.17,.24)]);rebar([(-2.47,.95,.48),(-2.48,1.10,.47),(-2.62,1.22,.50)])
# 環形滑軌：架在牆內側的托架上（固定不動）
reg(poly('rail',[(math.sin(i*pi/9)*1.56,RY-.06,math.cos(i*pi/9)*1.56) for i in range(18)],.035,cyc=True,n=4),'m',id=46)
for k in range(8):
    a=k*pi/4+pi/8;reg(box('brk',.06,.08,.62,(math.sin(a)*1.84,RY-.13,math.cos(a)*1.84),(0,a,0)),'dk',id=47)
# 後門：低矮的鋼門，彎腰進出。門框、兩片長鉸鏈、把手、關死的觀察縫
for s in(-1,1):reg(box('jmb',.10,1.16,.16,(s*.50,.50,-2.55),b=0),'d',id=50)
reg(box('ltl',1.10,.12,.18,(0,1.10,-2.55),b=0),'d',id=50);reg(box('sil',1.2,.12,.42,(0,.03,-2.72),b=.02),'b',kind=5,id=51)
reg(box('door',.88,1.0,.07,(0,.55,-2.53),b=0),'b',id=52)
for y in(.30,.82):reg(box('hng',.62,.07,.03,(-.13,y,-2.575)),'m',id=53);reg(lathe('hpn',[(-.07,.032),(.07,.032)],(-.45,y,-2.595),'y',6),'dk',id=53)
reg(box('vis',.30,.11,.04,(.06,.96,-2.575)),'dk',id=54);reg(poly('hdl',[(.33,.64,-2.56),(.33,.64,-2.64),(.33,.44,-2.64),(.33,.44,-2.56)],.018,n=4),'x',kind=2,id=55)
bolts([(s*.50,y,-2.64) for s in(-1,1) for y in(.14,.50,.86)],.026,'m')
# 屋頂上的通風管：穿過偽裝網的鑄鐵蘑菇管；四個吊環（當年拆模板、吊鋼樑用的）
reg(lathe('vnt',[(2.24,.17),(2.32,.17),(2.34,.11),(2.78,.105)],(-1.0,0,-.75),'y',8),'m',id=56);reg(lathe('vcp',[(2.74,.12),(2.76,.21),(2.84,.20),(2.92,0)],(-1.0,0,-.75),'y',9),'dk',id=57)
for x,z in((1.75,.9),(-1.75,.9),(1.75,-.9),(-1.75,-.9)):reg(poly('eye',[(x-.08,2.25,z),(x,2.34,z),(x+.08,2.25,z)],.02,n=4),'dk',id=58)
# 門邊磨掉一半的編號
for u,v,w,h in((-1.28,.86,.15,.03),(-1.15,.72,.03,.26),(-1.02,.86,.13,.03),(-.96,.79,.03,.14),(-1.02,.72,.10,.03),(-1.07,.64,.03,.12),(-1.0,.58,.12,.03)):
    a=pi+pi/4;d=-(u+1.14);cx,cz=math.sin(a),math.cos(a);tx,tz=-cz,cx;D=2.538-.012*(v-.6)/.3
    f=lambda s,t:(cx*D+tx*(d+s),v+t,cz*D+tz*(d+s));quad([f(-w/2,h/2),f(w/2,h/2),f(w/2,-h/2),f(-w/2,-h/2)],'x',0,59)

# ════════════════ 地面物：沙包、門口、彈藥箱 ════════════════
cur[0]='mb_base'
def bag(c,yaw,L=.62,H=.25,D=.40,key='canvas',id=60,tilt=0):
    """一個沙包：中間鼓、兩頭收、上面被壓平。靠牆的背面和底面看不到，不建。"""
    prof=[(-.5,.44),(.22,.48),(.48,.14),(.46,-.34),(.14,-.50)]             # (前後, 上下)
    R=[]
    for t,k,h in((-.5,.55,.60),(-.36,.96,.98),(.36,.96,.98),(.5,.55,.60)):R.append([(t*L,v*H*h,u*D*(k if u>0 else 1)) for u,v in prof])
    n=len(prof);vs=[p for r in R for p in r];fs=[(i*n+j,(i+1)*n+j,(i+1)*n+j+1,i*n+j+1) for i in range(3) for j in range(n-1)]+[tuple(range(n)),tuple(range(3*n,4*n))[::-1]]
    ca,sa=math.cos(yaw),math.sin(yaw);W=[]
    for x,y,z in vs:
        y+=x*tilt;W.append(P(c[0]+x*ca+z*sa,c[1]+y,c[2]-x*sa+z*ca))
    o=mesh('bag',W,fs);b=bmesh.new();b.from_mesh(o.data)
    ctr=P(*c)
    for f in b.faces:
        if f.normal.dot(f.calc_center_median()-ctr)<0:f.normal_flip()
    b.to_mesh(o.data);b.free();return reg(o,key,50,id=id)
def run(ap,y,s0,s1,step=.60,jit=0,**kw):
    """沿著牆排一排：ap＝沙包中心離碉堡中心多遠（邊心距），s0～s1＝從正前方往左右量的弧長。"""
    side=2*ap*math.tan(pi/8);n=max(1,round((s1-s0)/step));st=(s1-s0)/n
    def at(s):
        k=math.floor((s+side/2)/side);t=s-k*side;a=k*pi/4;return V((math.sin(a)*ap+math.cos(a)*t,math.cos(a)*ap-math.sin(a)*t))
    for i in range(n):
        s=s0+(i+.5)*st;p=(at(s-.2)+at(s+.2))/2;d=at(s+.2)-at(s-.2);yw=math.atan2(-d.y,d.x)
        r=random.random();bag((p.x+random.uniform(-.02,.02),y+random.uniform(-.012,.012),p.y+random.uniform(-.02,.02)),yw+random.uniform(-.06,.06),L=st*1.06,key='w' if r<.32 else 'canvas',id=60+(i*3+int(y*9))%7,tilt=random.uniform(-.05,.05),**kw)
run(3.24,.09,-4.8,4.8,.80,H=.31,D=.48)                # 外面一排墊底
run(2.82,.14,-5.55,5.55,.74,H=.31,D=.42)
run(2.81,.41,-5.18,5.18,.79,H=.30,D=.42)
run(2.76,.68,-4.07,4.81,.74,H=.30,D=.42)
run(2.73,.93,-2.0,3.18,.74,H=.27,D=.40)               # 最上面一排只剩正面這一段
# 門口兩側的小擋土牆：往後斜下去，牆頭各壓兩個沙包
for s in(-1,1):
    o=loft('rw',[[(s*x,-.3,-2.60),(s*x,.92,-2.60),(s*x,.92,-3.05),(s*x,.42,-3.75),(s*x,-.3,-3.75)] for x in(.72,.96)]);reg(bev(o,.02,1),'b',30,5,70)
bag((.84,1.00,-2.80),pi/2,.5,.2,.32,'canvas',62);bag((-.84,.76,-3.42),pi/2+.05,.52,.2,.32,'w',64,tilt=-.72);bag((-.84,1.0,-2.80),pi/2,.5,.2,.32,'canvas',61)
reg(box('pav',1.36,.08,1.15,(0,-.01,-3.25),b=0),'d',30,0,71)                        # 門口的水泥地坪
# 彈藥箱：門邊兩個木箱、一個開蓋的鐵彈鏈盒
for x,y,z,a in((-1.55,.17,-2.95,.75),(-1.50,.47,-2.98,.60)):
    n0=len(objs);reg(box('crt',.72,.29,.40,(0,0,0),b=.015),'w',kind=5,id=72)
    for k in(-.22,.22):reg(box('btn',.06,.31,.43,(k,0,0)),'w',kind=0,id=73)
    reg(poly('rop',[(.36,.04,-.08),(.43,.0,0),(.36,.04,.08)],.014,n=4),'dk',id=74);place(n0,x,z,a,y)
n0=len(objs);reg(box('can',.17,.27,.36,(0,.135,0),b=0),'d',id=75);reg(box('cln',.19,.03,.38,(0,.28,0)),'m',id=76);place(n0,-2.05,-2.62,.95)

# ════════════════ 偽裝網與天線 ════════════════
cur[0]='mb_net'
PR=[(0,2.40),(.5,2.40),(1.5,2.36),(2.46,2.27),(2.88,2.07),(2.93,1.70)]
def roof_y(r):
    for(a,p),(b,q) in zip(PR,PR[1:]):
        if r<=b:return p+(q-p)*(r-a)/(b-a)
    return PR[-1][1]
HUMP=[(-.35,1.15,.55,.20),(1.25,.35,.60,.17),(.2,-1.25,.65,.21),(-1.75,.15,.45,.13),(1.55,-1.35,.5,.12),(-1.35,1.6,.4,.12)]      # 網子底下撐起來的地方
def net(u,v):
    u,v=2*u-1,2*v-1;k=1/math.sqrt(1+.62*u*u*v*v);sc=1+.045*math.sin(7*u+2.1)*(abs(v)>.8)+.05*math.sin(6*v+.7)*(abs(u)>.8)
    x,z=u*k*2.58*sc,v*k*2.50*sc;a=.16;x,z=x*math.cos(a)+z*math.sin(a),-x*math.sin(a)+z*math.cos(a)
    e=max(abs(u),abs(v));r=oct_r(x,z);y=roof_y(r)+.05+.05*min(1,max(0,(r-2.2)/.5))
    lift=sum(h*math.exp(-((x-p)**2+(z-q)**2)/w**2) for p,q,w,h in HUMP)+.045*math.sin(x*3.3+1.2)*math.cos(z*2.9)+.03*math.sin(x*1.7-z*2.6)
    y+=max(.0,lift)*(1 if r<2.6 else max(.25,1-(r-2.6)*2.2))
    return (x,max(y,1.90),z)
N=13;W=[[net(i/N,j/N) for i in range(N+1)] for j in range(N+1)]
# 屋頂的稜角不能從網子戳出來：從上往下量，哪裡貼太近就把那一格往上抬
for _ in range(12):
    fs=[]
    for j in range(N):
        for i in range(N):
            q=((j,i),(j,i+1),(j+1,i+1),(j+1,i));fs+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])] if (i+j)%2 else [(q[0],q[1],q[3]),(q[1],q[2],q[3])]
    tr=BVHTree.FromPolygons([V(W[j][i]) for t in fs for j,i in t],[(3*k,3*k+1,3*k+2) for k in range(len(fs))]);up={}
    for R in(1.5,1.9,2.2,2.36,2.46,2.55,2.65,2.75,2.80,2.84,2.88):
        for k in range(144):
            a=k*pi/72+pi/8;c=math.cos((a%(pi/4))-pi/8)
            q=R*C8/c;x,z=math.sin(a)*q,math.cos(a)*q;h=tr.ray_cast(V((x,6,z)),V((0,-1,0)))
            if h[0] is not None:
                d=roof_y(oct_r(x,z))+.045-h[0].y
                if d>0:
                    for v in fs[h[2]]:up[v]=max(up.get(v,0),d)
    if not up:break
    for (j,i),d in up.items():x,y,z=W[j][i];W[j][i]=(x,y+d*1.05,z)
F={'canvas':[],'a':[],'w':[]}
def patch(p):                                                                       # 織上去的布條：三種顏色一塊一塊流過去
    n=math.sin(p[0]*1.9+1.3*math.sin(p[2]*1.4)+.6)+.8*math.sin(p[2]*2.3-p[0]*.9)
    return 'canvas' if n>-.15 else 'a' if n>-1.0 else 'w'
for j in range(N):
    for i in range(N):
        a,b,c,d=W[j][i],W[j][i+1],W[j+1][i+1],W[j+1][i]
        for t in(((a,b,c),(a,c,d)) if (i+j)%2 else ((a,b,d),(b,c,d))):
            m=[sum(q[k] for q in t)/3 for k in range(3)];F[patch(m)].append(t)
# 網邊：往下折一道，底面往回收一小段，翹起來的地方從低處看也不會破
E=[(0,i) for i in range(N)]+[(j,N) for j in range(N)]+[(N,N-i) for i in range(N)]+[(N-j,0) for j in range(N)]
for n,(j,i) in enumerate(E):
    j2,i2=E[(n+1)%len(E)];p,q=W[j][i],W[j2][i2];lo=lambda s,h,k:(s[0]*k,s[1]-h,s[2]*k)
    for t in((p,q,lo(q,.055,1)),(p,lo(q,.055,1),lo(p,.055,1)),(lo(p,.055,1),lo(q,.055,1),lo(q,.06,.88)),(lo(p,.055,1),lo(q,.06,.88),lo(p,.06,.88))):F['w' if n%3 else 'a'].append(('E',)+t)
ctr=(0,1.2,0)
for key,L in F.items():
    vs=[];fs=[];ix={}
    for t in L:
        e=t[0]=='E';t=t[1:] if e else t;f=[]
        for p in t:
            kk=(round(p[0],4),round(p[1],4),round(p[2],4))
            if kk not in ix:ix[kk]=len(vs);vs.append(P(*p))
            f.append(ix[kk])
        a,b,c=(V(p) for p in t);nrm=(b-a).cross(c-a);mid=(a+b+c)/3
        out=nrm.dot(mid-V(ctr))>0 if not(e and mid.length and abs(nrm.normalized().y)>.75) else nrm.y<0
        fs.append(tuple(f) if out else tuple(f[::-1]))                               # P() 是旋轉不是鏡像，繞向不變
    if fs:reg(mesh('net',vs,fs),key,75,6,80)
# 網邊垂下來的布條、壓網的石頭
for n in range(0,len(E),3):
    j,i=E[n];p=W[j][i];r=math.hypot(p[0],p[2]);t=(p[2]/r*.07,-p[0]/r*.07);h=random.uniform(.10,.17)
    if p[1]-h<1.86:h=max(.04,p[1]-1.86)
    o=1.012;A=(p[0]*o-t[0],p[1]+.01,p[2]*o-t[1]);B=(p[0]*o+t[0],p[1]+.01,p[2]*o+t[1]);C=(p[0]*o+t[0]*.6,p[1]-h,p[2]*o+t[1]*.6);D=(p[0]*o-t[0]*.7,p[1]-h*.85,p[2]*o-t[1]*.7)
    vs=[P(*q) for q in(A,B,C,D)];reg(mesh('stp',vs,[(0,1,2,3),(3,2,1,0)]),'a' if n%2 else 'canvas',30,6,81)
for x,z,r in((-1.55,1.35,.17),(1.55,1.35,.19),(.35,2.05,.15),(-1.95,-.75,.16),(1.95,-.35,.17),(-.35,-2.0,.18),(1.15,-1.85,.14)):
    y=roof_y(oct_r(x,z))+.09;reg(rock((x,y,z),r,(1.25,.62,1.0),.14,1),'c',35,0,82)
# 天線：可以拆的分節桿，頂上幾根短短的放射桿（德軍無線電車常見的星形天線）
AX,AZ=.55,-.75;ay=roof_y(oct_r(AX,AZ))
reg(lathe('abs',[(ay-.04,.15),(ay+.10,.14),(ay+.12,.075),(ay+.30,.06)],(AX,0,AZ),'y',8),'dk',id=84);reg(lathe('ains',[(ay+.30,.045),(ay+.42,.045)],(AX,0,AZ),'y',8),'w',kind=0,id=85)
reg(lathe('apl',[(ay+.42,.030),(ay+1.25,.026),(ay+1.26,.036),(ay+1.32,.036),(ay+1.33,.020),(ay+2.05,.014)],(AX,0,AZ),'y',6),'dk',id=86)
for k in range(5):
    a=k*2*pi/5+.3;bar((AX,ay+2.03,AZ),(AX+math.sin(a)*.34,ay+2.16,AZ+math.cos(a)*.34),.010,'dk',4)

# ════════════════ 屋外的小發電機與電纜 ════════════════
cur[0]='mb_gen'
n0=len(objs)
for z in(-.26,.26):reg(box('slp',1.30,.14,.16,(0,.05,z),b=0),'w',kind=5,id=90)               # 墊木
for z in(-.20,.20):reg(box('skd',1.16,.07,.06,(0,.155,z)),'dk',id=91)
reg(box('eng',.44,.34,.36,(-.20,.36,0),b=.03),'a',id=92)                                     # 單缸汽油機
reg(lathe('cyl',[(.52,.115),(.80,.115)],(-.20,0,0),'y',10),'d',id=93)
for i in range(3):reg(lathe('fin',[(.58+i*.085,.155),(.605+i*.085,.155)],(-.20,0,0),'y',8),'m',id=94)
reg(lathe('fly',[(-.05,.20),(-.03,.23),(.04,.23)],(-.50,.40,0),'x',12),'dk',id=95);reg(lathe('fhb',[(-.08,.06),(.0,.06)],(-.54,.40,0),'x',8),'m',id=96)
reg(lathe('alt',[(-.24,.13),(-.22,.17),(.20,.17),(.23,.12)],(.28,.37,0),'x',12),'b',id=97);reg(box('alf',.34,.06,.30,(.28,.20,0)),'d',id=97)
reg(lathe('tnk',[(-.25,.08),(-.22,.115),(.22,.115),(.25,.08)],(.16,.72,0),'x',10),'d',id=98);reg(lathe('tcp',[(.10,.035),(.15,.035)],(.16,.72,0),'y',6),'brass',id=99)
for x in(0,.32):bar((x,.5,.0),(x,.63,0),.03,'dk',4)
reg(poly('exh',[(-.20,.70,.10),(-.20,.70,.26),(-.40,.60,.34)],.032,n=4),'dk',id=100);reg(lathe('muf',[(-.15,.03),(-.13,.075),(.13,.075),(.15,.03)],(-.48,.60,.34),'x',8),'m',id=101)
reg(box('pnl',.22,.40,.12,(.60,.42,0),b=.015),'b',id=102);reg(box('pnf',.02,.26,.09,(.715,.45,0)),'dk',id=103);bolts([(.73,.52,-.02),(.73,.52,.03)],.018,'brass')
yw=pi-pi/4;gx,gz=math.sin(yw)*3.22,math.cos(yw)*3.22;place(n0,gx,gz,yw+pi)
# 牆上的配電箱：電纜從發電機過來，沿牆往上，從窗台下面的鋼管進屋
n0=len(objs)
reg(box('swb',.40,.46,.17,(0,.82,2.59),b=.02),'a',id=104);reg(box('swd',.32,.36,.03,(0,.82,2.685)),'b',id=105);reg(box('swh',.04,.10,.04,(.11,.82,2.71)),'dk',id=106);reg(box('swr',.46,.03,.24,(0,1.065,2.60)),'d',id=104)
reg(poly('cnd',[(.20,.86,2.60),(.46,.86,2.60),(.46,.86,2.42)],.035,n=4),'m',id=107);reg(box('cnf',.14,.14,.04,(.46,.86,2.515)),'d',id=107)
reg(poly('cab',[(.06,.60,2.62),(.10,.28,2.74),(.24,.06,2.88),(.44,.10,3.0),(.60,.32,3.16)],.028,n=4),'dk',id=108)
place(n0,0,0,yw)

# ════════════════ 環形滑車與槍架（原點＝中心軸、滑軌高） ════════════════
cur[0]='mb_ring'
def tubering(name,r0,r1,y0,y1,n):return loft(name,[[(math.cos(2*pi*j/n)*r,y,math.sin(2*pi*j/n)*r) for j in range(n)] for r,y in((r0,y0),(r1,y0),(r1,y1),(r0,y1),(r0,y0))],cap=False)
reg(tubering('clr',.545,.64,-.09,.07,14),'m',id=110)                                         # 套在中央柱上的軸環
for s in(-1,1):
    reg(box('bm',.07,.12,1.16,(s*.27,.06,1.12)),'a',id=111)                                 # 兩根伸臂，從軸環一路伸到滑軌外面
    reg(lathe('rol',[(-.035,.055),(.035,.055)],(s*.40,.030,1.498),'z',8),'dk',id=112);reg(box('rbk',.13,.12,.05,(s*.36,.07,1.44)),'d',id=112)      # 壓在滑軌上的滾輪
    reg(box('can',.25,.27,.46,(s*.26,.25,1.08),b=.02),'b',id=113);reg(box('cnl',.27,.03,.48,(s*.26,.395,1.08)),'d',id=114);reg(box('ltc',.05,.09,.03,(s*.26,.34,1.32)),'dk',id=115)
reg(box('xb',.62,.10,.10,(0,.06,1.62)),'a',id=111);reg(box('xb2',.62,.10,.12,(0,.05,.64)),'a',id=111)
for s in(-1,1):plate([(1.58,.09),(1.69,.09),(GZ+.05,GY-RY+.045),(GZ-.05,GY-RY+.045)],s*.235,s*.275,'d',b=0);reg(lathe('brg',[(s*.225,.055),(s*.295,.055)],(0,GY-RY,GZ),'x',8),'m',id=116)
reg(lathe('mot',[(-.14,.085),(.10,.085),(.12,.05)],(-.52,.14,1.28),'z',10),'dk',id=117);reg(box('gbx',.15,.17,.12,(-.52,.115,1.45)),'m',id=118);reg(box('mbk',.24,.05,.16,(-.40,.05,1.30)),'d',id=118)      # 沿滑軌走的伺服
for s in(-1,1):reg(poly('blt',[(s*.26,.40,1.20),(s*.27,.47,1.34),(s*.23,.46,1.50),(s*.20,.41,1.62)],.030,n=4),'brass',id=119)      # 彈鏈
reg(poly('cab',[(-.52,.21,1.22),(-.44,.15,.95),(-.36,.08,.56)],.018,n=4),'dk')

# ════════════════ 雙聯 MG 42（原點＝俯仰軸） ════════════════
cur[0]='mb_gun'
reg(lathe('shf',[(-.232,.038),(.232,.038)],(0,0,0),'x',8),'m',id=120)
reg(box('crd',.30,.03,.56,(0,-.074,.20)),'d',id=121);reg(box('crv',.05,.10,.40,(0,-.04,.14)),'d',id=121)
for s in(-1,1):
    x=s*.13
    reg(box('rcv',.075,.115,.56,(x,.0,.22),b=0),'dk',id=122);reg(box('cov',.085,.04,.30,(x,.065,.14)),'m',id=123)              # 機匣、上蓋
    reg(lathe('buf',[(-.10,.034),(.0,.036)],(x,0,-.06),'z',6),'m',id=124)                                         # 槍托拆掉，剩緩衝筒
    reg(box('trg',.045,.07,.10,(x,-.085,-.0)),'b',id=125)                                                                     # 電磁擊發盒
    reg(box('jkt',.072,.080,.56,(x,.005,.78),b=0),'m',id=126)                                                                 # 方形散熱套
    for i in range(5):                                                                                                        # 散熱套的長孔（貼上去的深色片）
        z0=.55+i*.10;z1=z0+.066
        for f in(-1,1):X=x+f*.0375;q=[(X,-.010,z0),(X,-.010,z1),(X,.028,z1),(X,.028,z0)];quad(q[::-1] if f>0 else q,'dk',0,127)
        quad([(x-.018,.0465,z0),(x-.018,.0465,z1),(x+.018,.0465,z1),(x+.018,.0465,z0)],'dk',0,127)
    reg(lathe('brl',[(1.04,.020),(1.12,.020),(1.13,.034),(1.24,.044),(1.28,.044)],(x,.005,0),'z',8),'dk',id=128)              # 槍口助退器
    reg(box('fst',.012,.03,.02,(x,.055,1.03)),'dk',id=128)
reg(box('yk',.36,.05,.04,(0,-.045,.90)),'d',id=121)
# 小防盾：中間平、兩側往後折，槍管從缺口穿出去
for s in(-1,1):
    for pts,k in(([(.035,-.20,.115),(.26,-.20,.115),(.26,.155,.090),(.035,.155,.090)],0),([(.26,-.20,.115),(.41,-.14,.03),(.41,.12,.01),(.26,.155,.090)],1)):
        o=loft('shd',[[(s*x,y,z) for x,y,z in pts],[(s*x,y,z-.022) for x,y,z in pts]]);reg(o,'c' if not k else 'a',15,id=130+k)
reg(box('shc',.10,.09,.022,(0,-.15,.102)),'c',id=130)
reg(box('len',.085,.085,.16,(0,.045,.30)),'d',id=132);reg(lathe('lns',[(.0,.034),(.022,.034)],(0,.045,.38),'z',10),'red',kind=3,id=133)                                                  # 小紅鏡片

if __name__=='__main__':save()
