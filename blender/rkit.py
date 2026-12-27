# 鐵道車輛共用零件（2026-12-27 武裝列車重做時抽出來）：多角裝甲殼、側板、有輪緣的車輪、轉向架、緩衝器與連結器、車底、艙門、百葉窗。
# 用的腳本：abendrot-game/pzug.py（武裝列車各節）、tz.py（自走軌道車）。座標同 blib：x 左、y 上（軌面 0）、z 前，單位公尺；軌距中心 1.5 公尺。
from vkit import *

# ───────────── 造型工具 ─────────────
def shell(rings,key,b=.025,sm=18,id=None):
    """多角裝甲殼：rings＝[(z, [(x≥0, y)… 由下往上])…]，左右對稱。"""
    R=[[(x,y,z) for x,y in p]+[(-x,y,z) for x,y in reversed(p)] for z,p in rings]
    o=loft('shell',R)
    if b:bev(o,b,1,25)
    return reg(o,key,sm,id=id)
def tower(levels,key,c=(0,0,0),b=.025,sm=18,id=None):
    """由下往上疊的多角塔：levels＝[(y, [(x≥0, z)… 由前往後])…]，左右對稱。"""
    R=[[(c[0]+x,c[1]+y,c[2]+z) for x,z in p]+[(c[0]-x,c[1]+y,c[2]+z) for x,z in reversed(p)] for y,p in levels]
    o=loft('tower',R)
    if b:bev(o,b,1,25)
    return reg(o,key,sm,id=id)
def plate(pts,x0,x1,key,b=.012,id=None):
    """直立的側板：pts＝[(z, y)…]，從 x0 厚到 x1。"""
    o=loft('plate',[[(x0,y,z) for z,y in pts],[(x1,y,z) for z,y in pts]])
    if b:bev(o,b,1,30)
    return reg(o,key,18,id=id)
def bar(a,b,r,key='m',n=6):return reg(poly('bar',[a,b],r,n=n),key)
def seam(a,b):
    """一排鉚釘。"""
    n=max(3,int((V(a)-V(b)).length/.26));bolts([tuple(a[k]+(b[k]-a[k])*i/(n-1) for k in range(3)) for i in range(n)],.022)

# 鉚釘一排就是幾十顆：用八面體（8 個面）代替 vkit 的圓球（20 個面），像素畫面上看起來一樣
def bolts(ps,r=.04,key='m',id=9):
    D=[(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)];T=[(0,2,4),(2,1,4),(1,3,4),(3,0,4),(2,0,5),(1,2,5),(3,1,5),(0,3,5)]
    vs=[];fs=[]
    for p in ps:
        n=len(vs);vs+=[P(p[0]+d[0]*r,p[1]+d[1]*r,p[2]+d[2]*r) for d in D];fs+=[tuple(n+i for i in t) for t in T]
    if vs:reg(fix(mesh('bolts',vs,fs)),key,60,None,id)
def ring(c,R,n,r,ax,key='m',id=9):
    bolts([(c[0]+(math.cos(2*pi*i/n)*R if ax!='x' else 0),c[1]+(math.sin(2*pi*i/n)*R if ax!='y' else 0),c[2]+(0 if ax=='z' else (math.cos(2*pi*i/n) if ax=='x' else math.sin(2*pi*i/n))*R)) for i in range(n)],r,key,id)

_box=box
def box(name,w,h,d,c,rot=(0,0,0),b=.02,seg=1,taper=1):
    """薄板與小零件不倒角：一個倒角的方塊 44 個面，不倒角 12 個，這種大小在畫面上看不出差別。"""
    return _box(name,w,h,d,c,rot,0 if min(w,h,d)<.13 else b,seg,taper)

# ───────────── 走行部 ─────────────
def railwheel(s,y,z,R,spokes=False,key='d'):
    """有輪緣的車輪：s＝哪一側（±1）。踏面壓在鐵軌正上方，輪緣在內側。"""
    P_=[(.655,R*.3),(.655,R+.035),(.69,R+.035),(.70,R),(.815,R-.008),(.815,R*.84),(.77,R*.78),(.77,R*.4),(.835,R*.32),(.835,0)]
    reg(lathe('whl',[(s*x,r) for x,r in P_],(0,y,z),'x',18),key,30)
    if spokes:
        for i in range(8):
            a=2*pi*i/8;reg(box('spk',.05,R*.42,.09,(s*.79,y+math.cos(a)*R*.58,z+math.sin(a)*R*.58),(a,0,0),b=0),key)
def bogie(zc,R=.46,base=1.0):
    """二軸轉向架：板框、軸箱、疊板彈簧、承樑、煞車塊與拉桿。"""
    for z in(zc-base,zc+base):
        reg(lathe('axle',[(-.98,.075),(.98,.075)],(0,R,z),'x',8),'m')
        for s in(-1,1):
            railwheel(s,R,z,R)
            reg(box('axb',.17,.27,.30,(s*.985,R,z),b=.03),'m');reg(lathe('axl',[(s*0,.1),(s*.04,.09)],(s*1.07,R,z),'x',10),'dk')
            for i in range(4):reg(box('lf',.09,.032,.74-.15*i,(s*.985,R+.17+.034*i,z),b=0),'dk',id=71)
            reg(box('buk',.13,.17,.09,(s*.985,R+.22,z),b=.01),'m')
            f=1 if z>zc else -1                                             # 煞車塊貼在踏面內側
            reg(box('shoe',.11,.34,.07,(s*.755,R+.02,z-f*(R+.05)),(-f*.12,0,0),b=.01),'dk');bar((s*.755,R+.18,z-f*(R+.07)),(s*.755,R+.52,z-f*(R+.02)),.022)
    for s in(-1,1):
        t=base+.46
        plate([(zc-t,R+.30),(zc-t,R+.44),(zc-base-.1,R+.50),(zc-.55,R+.44),(zc+.55,R+.44),(zc+base+.1,R+.50),(zc+t,R+.44),(zc+t,R+.30),(zc+base+.24,R+.33),(zc+base-.3,R+.30),(zc+.42,R-.10),(zc-.42,R-.10),(zc-base+.3,R+.30),(zc-base-.24,R+.33)],s*.90,s*.955,'d')
        for i in range(3):reg(lathe('coil',[(R-.06+i*.12,.085),(R+i*.12,.085)],(s*.99,0,zc-.17),'y',8),'dk');reg(lathe('coil',[(R-.06+i*.12,.085),(R+i*.12,.085)],(s*.99,0,zc+.17),'y',8),'dk')
        reg(box('sill',.2,.07,.62,(s*.985,R-.10,zc),b=.01),'m')
    reg(box('bols',1.95,.2,.5,(0,R+.26,zc),b=.02),'d');reg(lathe('piv',[(R+.3,.32),(R+.55,.32)],(0,0,zc),'y',12),'m')
    for z in(zc-base-.42,zc+base+.42):reg(box('hstk',1.86,.12,.09,(0,R+.37,z),b=.01),'d')
def ends(L,y=1.05,f=(1,-1)):
    """兩端：緩衝樑、圓盤緩衝器、螺旋連結器、煞車氣管、排障板。L＝緩衝樑外面的 z；緩衝器再往外 0.45。"""
    for d in f:
        reg(box('beam',2.55,.36,.12,(0,y,d*(L-.06)),b=.02),'d')
        for s in(-1,1):
            x=s*.875
            reg(box('bfp',.36,.36,.05,(x,y,d*(L+.02)),b=.02),'m');bolts([(x+a*.13,y+b_*.13,d*(L+.05)) for a in(-1,1) for b_ in(-1,1)],.022)
            reg(lathe('bfh',[(d*.03,.15),(d*.24,.125),(d*.25,.085),(d*.38,.08)],(x,y,d*L),'z',14),'d')
            reg(lathe('bfd',[(d*.37,.09),(d*.385,.215),(d*.425,.215),(d*.45,.12)],(x,y,d*L),'z',18),'m')
            reg(poly('hose',[(s*.42,y-.12,d*L),(s*.42,y-.14,d*(L+.16)),(s*.40,y-.42,d*(L+.2)),(s*.34,y-.5,d*(L+.1))],.032,n=6),'dk')
            plate([(d*(L-.22),y-.2),(d*(L+.02),y-.2),(d*(L+.1),.12),(d*(L-.02),.12)],s*.62,s*.90,'b')       # 排障板，離軌面 12 公分
            bar((s*.75,y-.15,d*(L-.5)),(s*.75,.36,d*(L-.02)),.03)
        reg(box('hkp',.2,.24,.08,(0,y,d*(L+.02)),b=.02),'m');reg(poly('hk',[(0,y,d*L),(0,y,d*(L+.24)),(0,y+.1,d*(L+.29)),(0,y+.13,d*(L+.2))],.04,n=6),'m')
        for s in(-1,1):bar((s*.06,y,d*(L+.2)),(s*.06,y-.3,d*(L+.27)),.02)
        reg(lathe('scr',[(-.1,.035),(.1,.035)],(0,y-.31,d*(L+.27)),'x',8),'m')
def frame(L,w=2.5,gear=True):
    """車底：兩根工字縱樑、橫樑、煞車風缸與桁條。"""
    for s in(-1,1):
        reg(box('sill',.12,.3,2*L-.1,(s*.62,1.05,0),b=0),'d');reg(box('sfl',.26,.04,2*L-.1,(s*.62,.89,0),b=0),'d')
        if gear:reg(poly('truss',[(s*.62,.88,-1.7),(s*.62,.5,-.75),(s*.62,.5,.75),(s*.62,.88,1.7)],.035,n=6),'m')
    if gear:
        reg(lathe('cyl',[(-.55,.001),(-.5,.17),(.5,.17),(.55,.001)],(0,.62,-.35),'z',12),'d');reg(lathe('cyb',[(-.2,.19),(-.14,.19)],(0,.62,-.35),'z',12),'m');reg(lathe('cyb',[(.12,.19),(.18,.19)],(0,.62,-.35),'z',12),'m')
        for z in(-.52,-.2,.75):reg(box('hgr',1.24,.1,.08,(0,.86,z)),'dk')                     # 吊住風缸與蓄電池箱的橫樑
        bar((0,.62,.2),(0,.62,1.5),.03);reg(box('btb',.5,.34,.8,(.0,.66,.75),b=.03),'dk')
def steps(s,z,y0=.45,y1=1.15,x=1.5):
    for zz in(z-.2,z+.2):bar((s*x,y1,zz),(s*x,y0,zz),.02)
    for y in(y0,(y0+y1)/2):reg(box('stp',.2,.03,.42,(s*(x-.02),y,z),b=0),'m')
def side_door(s,x,y,z,w=.62,h=.95,lean=0,key='b'):
    """側門：外掛的裝甲門板、三個鉸鏈、門閂、電焊封死的斜角鋼。lean＝牆往內斜的角度（弧度）。"""
    M=Euler((0,0,s*lean),'YXZ').to_matrix()
    def at(dx,dy,dz):p=M@V((s*dx,dy,dz));return (s*x+p.x,y+p.y,z+p.z)
    r=(0,0,s*lean)
    reg(box('dr',.06,h,w,at(.02,0,0),r,b=.03),key)
    for dy in(-h*.32,h*.32):reg(box('hg',.07,.09,.16,at(.05,dy,-w*.45),r,b=.01),'m')
    reg(box('lat',.05,.05,.2,at(.07,0,w*.32),r,b=0),'m')
    reg(box('vis',.07,.1,.26,at(.045,h*.3,.04),r,b=.015),'d');reg(box('slit',.03,.025,.18,at(.09,h*.3,.04),r,b=0),'dk')
def cover(s,x,y,z,w,h,lean=0,key='b'):
    """用螺栓鎖上去的檢修蓋。"""
    M=Euler((0,0,s*lean),'YXZ').to_matrix();r=(0,0,s*lean)
    def at(dx,dy,dz):p=M@V((s*dx,dy,dz));return (s*x+p.x,y+p.y,z+p.z)
    reg(box('cv',.03,h,w,at(.01,0,0),r,b=.01),key);bolts([at(.035,a*(h/2-.05),b_*(w/2-.05)) for a in(-1,1) for b_ in(-1,1)],.022)
def louvre(c,w,h,n,ax='x',s=1,lean=0):
    """裝甲百葉窗：外框＋斜葉片。ax＝朝哪個方向（x 或 z）。"""
    x,y,z=c;M=Euler((0,0,s*lean) if ax=='x' else (-s*lean,0,0),'YXZ').to_matrix();r=(0,0,s*lean) if ax=='x' else (-s*lean,0,0)
    def at(o,u,v):p=M@(V((s*o,v,u)) if ax=='x' else V((u,v,s*o)));return (x+p.x,y+p.y,z+p.z)
    reg(box('lvb',.02 if ax=='x' else w,h,w if ax=='x' else .02,at(0,0,0),r,b=0),'dk')
    for v in(-h/2,h/2):reg(box('lvf',.08 if ax=='x' else w+.1,.05,w+.1 if ax=='x' else .08,at(.02,0,v),r,b=0),'b')
    for u in(-w/2,w/2):reg(box('lvf',.08 if ax=='x' else .05,h,.05 if ax=='x' else .08,at(.02,u,0),r,b=0),'b')
    for i in range(n):
        v=-h/2+h*(i+.5)/n;q=(0,0,s*(lean+.6)) if ax=='x' else (-s*(lean+.6),0,0)
        reg(box('lv',.09 if ax=='x' else w-.03,.02,w-.03 if ax=='x' else .09,at(.03,0,v),q,b=0),'d')
def vent(x,z,y,r=.2):
    reg(lathe('vn',[(0,r*.7),(.12,r*.7),(.13,r),(.2,r),(.27,r*.55),(.29,0)],(x,y,z),'y',14),'b')
