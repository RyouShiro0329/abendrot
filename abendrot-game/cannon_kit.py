# 座機史實主砲共用的造型工具與車尾自動供彈艙（T-048）。各門砲的腳本 from cannon_kit import *。
# 造型工具（弧面甲板、焊道、鏈節、油管）和三叉戟的 walker.py 同一套做法；那支一載入就會整台重建，所以這裡另放一份。
import os,sys,math
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
HD[0]=True

# 小零件不必跟著高面數模式細分：螺栓、細管、小圓柱照寫的分段數就好，面數留給看得清楚的大件
_lathe,_loft=lathe,loft
def lathe(name,prof,c=(0,0,0),ax='z',n=16):
    if max(r for t,r in prof)>.13:return _lathe(name,prof,c,ax,n)
    HD[0]=False;o=_lathe(name,prof,c,ax,min(n,16 if max(r for t,r in prof)>.05 else 10));HD[0]=True;return o
_box=box
def box(name,w,h,d,c,rot=(0,0,0),b=.02,seg=1,taper=1):
    if b>.0125:return _box(name,w,h,d,c,rot,b,seg,taper)
    HD[0]=False;o=_box(name,w,h,d,c,rot,b,1,taper);HD[0]=True;return o
def bolts(ps,r=.04,key='m',id=9):
    for p in ps:ico(p,r,key,1,id)
def frame3(d):
    d=V(d).normalized();u=V((0,1,0)) if abs(d.y)<.9 else V((1,0,0));a=u.cross(d).normalized();return a,d.cross(a),d
def olathe(prof,p,d,n,key,sm=35,kind=None,id=None):
    """任意方向的旋轉體：prof＝[(離 p 多遠, 半徑)…]。"""
    a,b,d=frame3(d);p=V(p);m=max(r for t,r in prof);n=min(n,8 if m<.025 else 12 if m<.05 else 16 if m<.09 else 28)
    return reg(loft('ol',[[tuple(p+d*t+a*math.cos(2*pi*(j+.5)/n)*r+b*math.sin(2*pi*(j+.5)/n)*r) for j in range(n)] for t,r in prof],smooth=False),key,sm,kind,id)
def link(p,d,w,h,l,key,id=None):
    a,b,d=frame3(d);p=V(p);vs=[P(*(p+a*x*w/2+b*y*h/2+d*z*l/2)) for y in(-1,1) for x,z in((-1,-1),(1,-1),(1,1),(-1,1))]
    return reg(fix(mesh('lk',vs,[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])),key,20,None,id)
def hose(pts,r=.016,key='copper'):return reg(tube('hose',pts,r,8,res=3),key,60,0)
def extr(pts,a,b,key,ax='x',bv=.008,id=None,kind=None,sm=30):
    """平板：輪廓 pts 沿 ax 從 a 拉到 b。ax='x' 時 pts＝(z,y)；ax='z' 時 pts＝(x,y)；ax='y' 時 pts＝(x,z)。"""
    f={'x':lambda p,t:(t,p[1],p[0]),'z':lambda p,t:(p[0],p[1],t),'y':lambda p,t:(p[0],t,p[1])}[ax]
    o=loft('ext',[[f(p,t) for p in pts] for t in(a,b)],smooth=False)
    if bv:HD[0]=False;bev(o,bv,1);HD[0]=True
    return reg(o,key,sm,kind,id)
def arc(c,r,a0,a1,n):
    """(x,y) 平面上的圓弧點，角度用度：0＝+x、90＝上。"""
    return [(c[0]+r*math.cos(math.radians(a0+(a1-a0)*i/n)),c[1]+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
def cup(c,r,a0,a1,th,z0,z1,key,n=12,id=None,bv=.004):
    """托砲彈的弧形槽：內半徑 r、厚 th，從 a0 度到 a1 度。"""
    return extr(arc(c,r,a0,a1,n)+arc(c,r+th,a1,a0,n),z0,z1,key,'z',bv,id)
def rows(a,b,n):return [a+(b-a)*i/(n-1) for i in range(n)]
def motor(p,d,r,l,key='b',id=None):
    """電動機：帶散熱環的圓筒、端蓋、接線盒。"""
    olathe([(0,r*.55),(.012,r),(l-.02,r),(l,r*.6)],p,d,20,key,35,0,id)
    for t in(.25,.45,.65):olathe([(l*t-.006,r*1.05),(l*t+.006,r*1.05)],p,d,20,'dk')
    q=V(p)+V(d).normalized()*l*.5;reg(box('jb',.045,.04,.05,tuple(q+V((0,r*1.05,0))),b=.006),'d')
def cyl(p,q,r,key='b',f=.6):
    """液壓缸：缸身、端蓋、亮面動桿。"""
    p,q=V(p),V(q);d=q-p;L=d.length
    olathe([(0,r*.6),(.01,r),(L*f,r),(L*f+.01,r*1.15),(L*f+.04,r*1.15),(L*f+.045,r*.6)],p,d,16,key,35,0);olathe([(L*f,r*.45),(L,r*.45)],p,d,12,'x',35,2)
    for c in(p,q):olathe([(-r*.7,r*.8),(r*.7,r*.8)],tuple(c),(1,0,0) if abs(d.x)<abs(d.y)+abs(d.z) else (0,0,1),12,'m')

def extrude4(a,b,w,t,z,l):
    """從 a 到 b 的扁條：寬 t（沿 w），前後長 l，中心在 z。"""
    a,b,w=V(a),V(b),V(w);h=w*t/2;vs=[(a-h),(b-h),(b+h),(a+h)];o=loft('e4',[[(p.x,p.y,zz) for p in vs] for zz in(z-l/2,z+l/2)],smooth=False);bev(o,.004,1);return o

# ───────── 車尾供彈艙（M.tur 座標系），各門砲共用同一套，彈鼓裡的砲彈跟著砲換 ─────────
# 掛在車體右後方外側、砲的正後面（車體後段 x 到 -.70、z 到 -2.24 都是引擎，不能佔）：
# 10 格彈鼓轉一格 → 升降叉把最上面那一發沿半徑抬 .125 公尺到送彈線 → 送彈橋往前伸過空隙 → 推彈鏈把彈直直推進砲上的轉輪
# 平常送彈橋收著，砲管俯仰時砲尾掃過的空間（z > -1.56）不會碰到任何東西。
F=(-1.43,.98);LA=108;DR=.345;UP=.125       # 送彈線、升降的方向（度）、彈在彈鼓裡離中心多遠、抬多高
_u=(math.cos(math.radians(LA)),math.sin(math.radians(LA)))
DC=(F[0]-_u[0]*(DR+UP),F[1]-_u[1]*(DR+UP))  # 彈鼓中心，約 (-1.285,.533)
Z0=-2.32;NS=10                             # 彈鼓裡彈底的位置、格數
def bay(L,r,round_):
    """L＝砲彈全長、r＝最粗的半徑、round_(x,y,z)＝畫一發彈底在 z 的砲彈。"""
    u=V((*_u,0));w=V((-u.y,u.x,0));c=V((*DC,0));f=V((*F,0));z1=Z0+L+.02;ro=DR+r+.018
    cur[0]='p_bay'
    for i,(a0,a1) in enumerate(((LA+26,LA+92),(LA+95,LA+161),(LA+164,LA+230),(LA+233,LA+334))):     # 彈鼓的裝甲外殼，最上面留給升降叉
        n=max(4,int((a1-a0)/10));extr(arc(DC,ro,a0,a1,n)+arc(DC,ro+.032,a1,a0,n),Z0-.02,z1-.03,'acba'[i],'z',.01,60+i)
        for z in(Z0+.06,z1-.12):bolts([(x,y,z) for x,y in arc(DC,ro+.034,a0+7,a1-7,3 if i==3 else 2)],.014)
    extr(arc(DC,ro+.030,LA+120,LA+150,4)+arc(DC,ro+.050,LA+150,LA+120,4),Z0+.16,Z0+.44,'d','z',.008,64)                       # 外側的檢修蓋
    for z0,z1_ in((Z0-.055,Z0-.005),(z1-.045,z1+.005)):extr(arc(DC,ro-.005,LA+22,LA+338,30)+arc(DC,ro+.048,LA+338,LA+22,30),z0,z1_,'d','z',.01,65)
    extr(arc(DC,ro-.002,0,350,28),z1-.012,z1+.006,'dk','z',0,66)                                                                # 前隔板
    for a in(LA+72,LA+144,LA+216,LA+288):                                                                                        # 後面只有輻條，看得到每一發的彈底
        q=V((math.cos(math.radians(a)),math.sin(math.radians(a)),0));reg(extrude4(c+q*.06,c+q*(ro+.02),V((-q.y,q.x,0)),.040,Z0-.040,.022),'m',id=67)
    olathe([(0,.095),(.02,.095),(.035,.075),(.10,.06),(.20,.06),(.21,.03)],(DC[0],DC[1],Z0-.030),(0,0,-1),22,'b',35,None,68)     # 轉彈鼓的馬達
    for a in range(0,360,60):x,y=arc(DC,.080,a,a,1)[0];ico((x,y,Z0-.056),.010,'x')
    for t in(.13,.155,.18):olathe([(t-.005,.064),(t+.005,.064)],(DC[0],DC[1],Z0-.03),(0,0,-1),16,'dk')
    # 掛架：兩支橫樑插進車體側面，下面再斜撐
    for z in(Z0+.14,z1-.16):
        reg(box('hb',.30,.09,.10,(-.75,.66,z),b=.014,seg=2),'m',id=69);reg(box('hp',.03,.20,.18,(-.715,.66,z),b=.012,seg=2),'d',id=69);bolts([(-.733,.66+a*.075,z+b*.065) for a in(-1,1) for b in(-1,1)],.014)
        cyl((-.72,.20,z),(-.93,.33,z),.030,'c')
    # 升降叉的導軌、鏈條、馬達
    for z in(Z0-.005,Z0+.53*L):
        for q in(-1,1):reg(extrude4(c+u*(ro+.01)+w*q*(r+.020),f+u*.02+w*q*(r+.020),w,.014,z,.034),'m',id=80)
    for q in(-1,1):reg(extrude4(c+u*(ro-.004)+w*q*(r+.050),f+w*q*(r+.038)-u*.03,w,.012,Z0+.28*L,.42*L),'b' if q>0 else 'a',id=81)
    motor(tuple(c+u*(ro+.05)+w*(r+.070)+V((0,0,Z0+.02))),(0,0,1),.036,.16,'d')
    # 送彈線：兩支導桿、推彈鏈的鏈輪座與馬達
    for q in(-1,1):
        olathe([(0,.012),(L+.16,.012)],(F[0]+q*(r+.036),F[1]+.030,Z0-.12),(0,0,1),10,'x',35,2)
        extr([(z,y) for z,y in((Z0-.24,F[1]+.03),(Z0-.24,F[1]+.17),(Z0-.10,F[1]+.17),(Z0-.06,F[1]+.06),(Z0-.06,F[1]-.07),(Z0-.14,F[1]-.07))],F[0]+q*.058-.008,F[0]+q*.058+.008,'c','x',.006,82)
        reg(box('gb',.05,.05,.03,(F[0]+q*(r+.036),F[1]+.030,z1-.02),b=.008),'m')
        reg(poly('gs',[(F[0]+q*(r+.036),F[1]+.02,z1-.02),tuple(c+u*(ro+.03)+w*-q*(r+.10)+V((0,0,z1-.02)))],.014,n=8),'d')
    reg(box('wb',.19,.03,.16,(F[0],F[1]-.075,Z0-.13),b=.008),'m')
    reg(extrude4(c+u*(ro-.05),c+u*(ro-.012),w,.15,Z0-.09,.12),'d')
    motor((F[0]-.068,F[1]+.125,Z0-.17),(-1,0,0),.055,.17,'b',83);olathe([(0,.030),(.03,.030)],(F[0]+.066,F[1]+.125,Z0-.17),(1,0,0),14,'brass')
    extr(arc((Z0-.17,F[1]+.125),.150,-10,165,10)+arc((Z0-.17,F[1]+.125),.135,165,-10,10),F[0]-.066,F[0]+.066,'a','x',.006,84)       # 鏈輪的裝甲罩
    bolts([(F[0]+a*.045,F[1]+.278,Z0-.17+b*.03) for a in(-1,1) for b in(-1,1)],.010)
    hose([(-.70,.82,Z0+.12),(-.82,.95,Z0+.02),(-1.10,1.06,Z0-.10),(F[0]+.07,F[1]+.16,Z0-.18)],.014);hose([(-.70,.76,Z0+.16),(-.84,.82,Z0-.02),(-1.02,.70,Z0-.10),(DC[0]+.06,DC[1]+.04,Z0-.16)],.014,'dk')
    reg(box('tl',.09,.07,.05,(-1.02,.20,Z0-.05),b=.012,seg=2),'dk');reg(box('tm',.055,.035,.014,(-1.02,.20,Z0-.08),b=.005),'red')
    # 彈鼓（原點＝軸心）：撥彈輪夾著 9 發，升降叉那一格平常空著
    cur[0]='p_bay_drm'
    for z in(Z0+.055,Z0+L*.60):
        pts=[]
        for k in range(NS):
            a=LA+k*360/NS;pts+=arc((math.cos(math.radians(a))*DR,math.sin(math.radians(a))*DR),r+.008,a+100,a+260,8)
        extr(pts,z-.014,z+.014,'m','z',0,90)
    olathe([(0,.075),(L-.02,.075)],(0,0,Z0+.01),(0,0,1),20,'d');olathe([(-.018,.19),(-.008,.20),(.0,.20),(.006,.18)],(0,0,Z0),(0,0,1),28,'b',35,None,91)
    for k in range(5):x,y=arc((0,0),.14,k*72,k*72,1)[0];olathe([(0,.028),(.006,.028)],(x,y,Z0-.017),(0,0,-1),12,'dk')
    for k in range(1,NS):a=math.radians(LA+k*360/NS);round_(math.cos(a)*DR,math.sin(a)*DR,Z0)
    # 升降叉（原點＝彈軸）：平常往圓心縮 .066，彈鼓轉動時砲彈才過得去
    cur[0]='p_bay_lft'
    for z in(Z0+.13,Z0+.36):cup((0,0),r+.003,LA+95,LA+265,.012,z-.018,z+.018,'x',10,92)
    reg(extrude4(-u*(r+.022)-w*.02,-u*(r+.022)+w*.02,u,.016,Z0+.245,.266),'m');reg(extrude4(-u*(r+.028),-u*(r+.085),w,.03,Z0+.245,.05),'x')
    # 送彈橋（畫在伸出去的位置，收回時整支往後 .30）
    cur[0]='p_bay_brg'
    cup(F,r+.004,212,328,.012,-1.615,-1.325,'m',10,94)
    for q in(-1,1):
        reg(box('br',.020,.030,.27,(F[0]+q*(r+.014),F[1]-.022,-1.475),b=.005),'b',id=95);reg(box('be',.05,.045,.05,(F[0]+q*(r+.036),F[1]+.030,-1.585),b=.008),'m');reg(box('bf',.016,.05,.04,(F[0]+q*(r+.018),F[1]+.005,-1.585),b=.004),'m')
    for z in(-1.56,-1.47,-1.38):olathe([(-.035,.010),(.035,.010)],(F[0],F[1]-r-.022,z),(1,0,0),10,'brass')
