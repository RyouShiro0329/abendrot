# Geier 禿鷲：雙尾桁俯衝轟炸無人機（第三代 AI 原生・空中轟炸）。2026-12-27 翻新：設計照舊（中央短艙＋雙尾桁＋兩片垂尾、
# 尾端相連的安定面、艙尾推進槳、直翼、機首一顆紅色感測鏡、翼下兩枚炸彈），造型全部重做。
# 每個東西的用途：
#   機首＝低垂前伸的感測頭：可動感測球架在叉臂上，上面一片勾形遮罩；頸根一圈頸環是主進氣口（冷卻 AI 主機），短艙後半是引擎，
#   兩側排氣短管、機腹散熱器（前進氣、後出氣，出氣口有可動蓋板）、背脊前端化油器進氣口、後面一排散熱片。
#   尾桁前段是主輪艙（收起的輪子在兩片艙蓋後面），機首輪艙在機腹；左尾桁前端俯衝警報器、右尾桁前端空速管。
#   主翼後緣：內側襟翼、中段打洞的上下對開俯衝減速板、外側副翼（翼下伺服機＋連桿）；翼尖三片分叉的翼尖小翼。
#   外翼下 T 形天線＝無線電高度計，俯衝到設定高度自動拉起。
# 模型鍵（名稱固定）：b_hull 中央短艙；b_wingL／b_wingR 主翼＋尾桁＋垂尾＋半片安定面（兩半在中線用螺栓對接，
#   打掉一邊時另外半片還接在自己的尾桁上，不會懸空）＋炸彈掛架；b_prop 推進槳（原點＝槳轂，遊戲內繞 z 轉）；b_bomb 兩枚炸彈（投彈後隱藏）。
# 座標就是遊戲裡的公尺（不縮半）：x 左（L＝+x）、y 上、z 前，原點＝機身中心。命中外形與螺旋槳位置在 models.js 的 geier()。
# 執行：python bomber.py（在 drone.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from rkit import *
random.seed(23)
XB=1.45          # 尾桁中心線離機身中線
PZ=-2.13         # 槳轂（models.js 的 propM.position）

# ───────────── 造型工具 ─────────────
def lerp(T,x):
    """T＝[(x, a, b…)…]，照 x 內插。"""
    if x<=T[0][0]:return T[0][1:]
    for p,q in zip(T,T[1:]):
        if x<=q[0]:u=(x-p[0])/(q[0]-p[0]);return tuple(a+(b-a)*u for a,b in zip(p[1:],q[1:]))
    return T[-1][1:]
def halves(st,ku,kl,sm=38,cx=0):
    """有側稜線的艙殼：上下兩片在稜線對接。st＝[(z, 半寬, 頂, 底, 稜線高)…]，由前往後。"""
    U=[];L=[]
    for z,w,t,b,c in st:
        u=[(1,0),(.95,.42),(.70,.84),(.30,1)];l=[(1,0),(.90,.50),(.62,.90),(.26,1)]
        U.append([(cx+x*w,c+(t-c)*y,z) for x,y in u]+[(cx-x*w,c+(t-c)*y,z) for x,y in reversed(u)])
        L.append([(cx+x*w,c+(b-c)*y,z) for x,y in l]+[(cx-x*w,c+(b-c)*y,z) for x,y in reversed(l)])
    if ku:reg(loft('up',U),ku,sm)
    if kl:reg(loft('low',L),kl,sm)
def discs(ps,r,key,n=6,id=9):
    """貼在表面上的小圓片（孔、螺栓頭）：ps＝[(中心, 法線)…]，只有朝外的一面。"""
    vs=[];fs=[]
    for c,a in ps:
        a=V(a).normalized();u=a.orthogonal().normalized();v=a.cross(u);k=len(vs)
        vs+=[P(*(V(c)+(u*math.cos(2*pi*i/n)+v*math.sin(2*pi*i/n))*r)) for i in range(n)];fs.append(tuple(range(k,k+n)))
    reg(mesh('dsc',vs,fs),key,20,None,id)
def rod(a,b,r=.02,key='x'):reg(poly('rod',[a,b],r,n=6),key,kind=2 if key=='x' else None)
def slab(ring0,ring1,key,sm=30,id=None):return reg(loft('slab',[ring0,ring1]),key,sm,id=id)

# ════════════════ 中央短艙 b_hull ════════════════
cur[0]='b_hull'
BODY=[(1.40,.55,.56,-.52,-.04),(.95,.60,.66,-.57,-.03),(.1,.61,.70,-.58,-.02),(-.75,.56,.64,-.53,0),(-1.45,.42,.47,-.40,0),(-2.0,.27,.27,-.27,0)]
halves(BODY,'a','c')
BT=[(r[0],)+r[1:] for r in reversed(BODY)]
def bx(z,y):
    """短艙表面在高度 y 的半寬。"""
    w,t,b,c=lerp(BT,z);u=(y-c)/((t-c) if y>=c else (b-c));T=[(0,1),(.42,.95),(.84,.70),(1,.30)] if y>=c else [(0,1),(.50,.90),(.90,.62),(1,.26)]
    return w*lerp(T,u)[0]
# 稜線飾條與框線
for s in(-1,1):
    reg(loft('chn',[[(s*(w-.02),c-.03,z),(s*(w+.035),c,z),(s*(w-.02),c+.03,z)] for z,w,t,b,c in BODY[:5]]),'b',id=40)
# 頸環：主進氣口，喉部是暗的，裡面有導流片
def oval(z,k,o=0):
    w,t,b,c=lerp(BT,z);R=[]
    for x,y in[(1,0),(.95,.42),(.70,.84),(.30,1)]:R.append((x*(w*k+o),c+(t-c)*y*k+o*y,z))
    R+=[(-x,y,z) for x,y,z in reversed(R)]
    for x,y in[(-1,0),(-.90,.50),(-.62,.90),(-.26,1),(.26,1),(.62,.90),(.90,.50),(1,0)][1:-1]:R.append((x*(w*k+o),c+(b-c)*y*k-o*y,z))
    return R
def at(R,z):return [(x,y,z) for x,y,_ in R]
_r=[at(oval(1.34,1,.0),1.30),at(oval(1.4,1,.05),1.38),at(oval(1.4,1,.045),1.50),at(oval(1.4,.97,.0),1.60),at(oval(1.4,.90,.0),1.57),at(oval(1.4,.88,.0),1.38)]
reg(loft('ruff',_r+[_r[0]],cap=False),'b',40)
reg(loft('thr',[at(oval(1.4,.93,0),1.39),at(oval(1.4,.93,0),1.425)]),'dk')
for a in(35,90,145,205,335):
    c,q=math.cos(math.radians(a)),math.sin(math.radians(a));reg(box('van',.24,.022,.12,(c*.42,.02+q*.42,1.47),(0,0,math.radians(a)),b=0),'m',id=41)
# 脖子：由頸環裡伸出來往前下垂
NECK=[(1.25,.40,.40,-.40,-.02),(1.62,.345,.28,-.45,-.09),(2.0,.30,.09,-.53,-.23),(2.34,.285,-.065,-.595,-.335)]
halves(NECK,'a','b')
NT=[(r[0],)+r[1:] for r in reversed(NECK)]
for z,g in((1.78,.026),(2.10,.040)):                                        # 頸部隔框（後面那圈撐著遮罩）
    w,t,b,c=lerp(NT,z);halves([(z+.035,w+g,t+g,b-.022,c),(z-.035,w+g,t+g,b-.02,c)],'b','b')
# 感測頭：後隔板、叉臂、球、遮罩
reg(box('bkh',.54,.50,.06,(0,-.345,2.35),b=.02),'d')
BC=(0,-.445,2.68);BR=.255
def ballsec(y0,y1,key,n=16,rr=BR,id=None):
    reg(lathe('ball',[(rr*math.sin(a),max(.002,rr*math.cos(a))) for a in [y0+(y1-y0)*i/5 for i in range(6)]],BC,'x',n),key,40,id=id)
ballsec(-pi/2,pi/2,'d',id=50)
for x in(-.10,.10):reg(lathe('bgr',[(x-.012,math.sqrt(BR*BR-x*x)+.006),(x+.012,math.sqrt(BR*BR-x*x)+.006)],BC,'x',16),'dk',id=51)
reg(lathe('brl',[(.15,.170),(.275,.170),(.315,.152),(.315,.130),(.27,.12)],BC,'z',14),'dk',30,id=52)
reg(lathe('eye',[(.255,.132),(.288,.115),(.306,.06),(.310,.001)],BC,'z',12),'red',40,id=11)
for s in(-1,1):
    plate([(2.30,-.185),(2.60,-.265),(2.80,-.385),(2.80,-.505),(2.62,-.585),(2.30,-.585)],s*.275,s*.335,'a')     # 叉臂
    reg(lathe('trn',[(s*.33,.095),(s*.37,.095),(s*.385,.05),(s*.39,.001)],BC,'x',10),'m')
    rod((s*.36,-.47,2.16),(s*.385,-.545,2.66),.020,'m');reg(box('srv',.11,.12,.34,(s*.335,-.43,2.0),(.20,0,0),b=.02),'d')   # 轉球的伺服機與推桿
# 勾形遮罩（像喙）：從頸背蓋過球頂，前端下鉤
HOOD=[(2.02,.360,.150,-.20),(2.34,.375,.045,-.275),(2.66,.345,-.055,-.305),(2.92,.23,-.170,-.325),(3.08,.085,-.300,-.405)]
R=[]
for z,w,t,b in HOOD:
    o=[(1,0),(.97,.45),(.70,.86),(.24,1)];h=t-b;q=min(.05,h*.35)
    out=[(x*w,b+h*y,z) for x,y in o];inn=[(x*(w-q*.8),b+(h-q)*y,z) for x,y in o]
    R.append(out+[(-x,y,z) for x,y,z in reversed(out)]+[(-x,y,z) for x,y,z in inn]+[(x,y,z) for x,y,z in reversed(inn)])
reg(loft('hood',R),'c',32,id=60)
reg(loft('hrb',[[(.028,t+dy,z),(.028,t-.03,z),(-.028,t-.03,z),(-.028,t+dy,z)] for (z,w,t,b),dy in zip(HOOD,(.01,.05,.05,.04,.012))]),'b',30,id=61)     # 遮罩中央補強筋
bolts([(s*w*.86,b+(t-b)*.70,z) for z,w,t,b in HOOD[:3] for s in(-1,1)],.02)
# 背脊：前端化油器進氣口、中段檢修蓋、後段 AI 主機散熱片
SP=[(1.06,.155,.86),(.92,.17,.875),(.2,.17,.885),(-.9,.15,.80),(-1.6,.10,.58),(-1.95,.04,.36)]
reg(loft('spn',[[(w,t-.34,z),(w,t-.10,z),(w*.62,t,z),(-w*.62,t,z),(-w,t-.10,z),(-w,t-.34,z)] for z,w,t in SP]),'b',25)
reg(box('ci',.23,.13,.03,(0,.775,1.062),b=0),'dk');reg(box('cil',.36,.03,.09,(0,.872,1.08),b=0),'c');reg(box('cis',.02,.13,.05,(0,.775,1.07),b=0),'m')
for i in range(6):reg(box('fin',.40-.022*i,.13,.022,(0,.83-.020*i,-.30-.13*i),b=0),'m',id=42)
hatch((0,.875,.44),.24,.42,'c')
reg(loft('mst',[[(x,y,z) for x,z in((.0,.72-d),(.022,.66-d),(.018,.50-d),(-.018,.50-d),(-.022,.66-d))] for y,d in((.86,0),(1.24,.16))]),'d');bar((0,1.22,.44),(0,1.62,.32),.012,'dk')     # 指揮鏈路天線
# 引擎：排氣短管（往後外側吹）、隔熱板、槳前環
EX=[-.93,-1.13,-1.33,-1.53]
for s in(-1,1):
    reg(loft('shd',[[(s*(bx(z,y)+o),y,z) for y,o in((.06,-.01),(.06,.014),(.34,.014),(.34,-.02))] for z in(-.82,-1.2,-1.66)]),'dk',25)
    for i,z in enumerate(EX):
        x=bx(z,.2);reg(poly('exh',[(s*(x-.05),.2,z+.03),(s*(x+.07),.21,z-.01),(s*(x+.15),.22,z-.13)],.052,n=6),'copper',50,7,id=16)
        discs([((s*(x+.1535),.2205,z-.136),(s*.55,.06,-.83))],.036,'dk')
reg(lathe('cwr',[(-2.03,.255),(-2.03,.285),(-1.93,.305),(-1.90,.30)],(0,0,0),'z',16),'m',id=13)
for s in(-1,1):                                                             # 下側機油冷卻百葉
    for i in range(4):y=-.13-.055*i;reg(box('lv',.05,.018,.46,(s*(bx(-.2,y)+.012),y,-.20),(0,0,s*-.5),b=0),'d',id=43)
    reg(box('lvb',.02,.25,.52,(s*(bx(-.2,-.21)-.004),-.21,-.20),(0,0,s*.13),b=0),'dk')
# 機腹散熱器：前進氣、後出氣，出氣蓋板用致動桿撐開
RAD=[(.42,.29,-.86,-.40),(.30,.32,-.88,-.38),(-.35,.33,-.88,-.36),(-1.02,.27,-.74,-.26)]
reg(loft('rad',[[(w,t,z+f),(w,b+.12,z+f*.4),(w*.70,b,z),(-w*.70,b,z),(-w,b+.12,z+f*.4),(-w,t,z+f)] for (z,w,b,t),f in zip(RAD,(.14,.05,0,0))]),'a',30)
reg(loft('rin',[[(x*.88,y,z+.006) for x,y,z in((.29,-.60,.52),(.29,-.755,.475),(.2,-.835,.43),(-.2,-.835,.43),(-.29,-.755,.475),(-.29,-.60,.52))],[(x*.88,y,z-.03) for x,y,z in((.29,-.60,.52),(.29,-.755,.475),(.2,-.835,.43),(-.2,-.835,.43),(-.29,-.755,.475),(-.29,-.60,.52))]]),'dk')
for i in range(5):reg(box('rgl',.018,.26,.03,(-.18+.09*i,-.71,.487),(.36,0,0),b=0),'m',id=18)
reg(box('rex',.44,.27,.03,(0,-.55,-1.025),b=0),'dk')
reg(box('rfl',.46,.025,.42,(0,-.775,-1.20),(-.16,0,0),b=0),'c')
for s in(-1,1):rod((s*.17,-.50,-1.02),(s*.17,-.785,-1.30),.018)
reg(box('rcv',.34,.02,.52,(0,-.885,-.04),b=0),'c');bolts([(s*.14,-.898,z) for s in(-1,1) for z in(.18,-.26)],.016)
# 機腹前輪艙：兩片蓋、中縫、鉸鏈
for s in(-1,1):
    reg(box('ngd',.145,.022,.62,(s*.082,-.578,.96),(.035,0,s*-.06),b=0),'b');[reg(box('ngh',.05,.03,.07,(s*.165,-.572,z),b=0),'m',id=44) for z in(.74,1.18)]
reg(box('ngs',.03,.012,.64,(0,-.576,.96),(.035,0,0),b=0),'dk')
# 側面：檢修蓋、加油口、往感測頭的電纜
for s in(-1,1):
    x=bx(.98,.30);reg(box('acv',.022,.20,.30,(s*(x+.003),.30,1.06),(0,s*-.09,s*.14),b=0),'c');bolts([(s*(bx(1.06+dz,.30+dy)+.016),.30+dy,1.06+dz) for dy in(-.07,.07) for dz in(-.12,.12)],.015)
    cable([(s*.27,.33,1.50),(s*.285,.215,1.72),(s*.25,.08,2.02)],.022)
reg(lathe('ful',[(0,.075),(.03,.075),(.035,.05),(.06,.05)],(-.30,.590,-.35),'y',10),'brass')

# ════════════════ 主翼 ════════════════
WT=[(.36,1.86,1.00,.30,.16),(.60,1.60,.87,.225,.16),(1.45,1.52,.83,.215,.16),(3.40,1.40,.77,.185,.30),(4.72,1.10,.62,.13,.395)]      # x, 弦長, 前緣 z, 厚, 弦線高
AU=[(0,0),(.02,.30),(.09,.68),(.28,1),(.50,.92),(.73,.56),(1,.03)];AL=[(0,0),(.02,-.24),(.09,-.48),(.28,-.66),(.50,-.60),(.73,-.36),(1,-.03)]
HG=.73                                                                       # 後緣活動面的鉸鏈線（弦長比例）
def wp(s,x,f,up,off=0,k=1):
    """機翼表面上一點：f＝弦長比例，up＝上表面或下表面，off＝離表面多遠。"""
    c,zl,t,y=lerp(WT,x);h=lerp(AU if up else AL,f)[0]*t*k/1.66
    return (s*x,y+h+(off if up else -off),zl-f*c)
def skin(s,xs,f0,f1,up,key,off=.012,m=3,id=None):
    """貼著翼面的薄板（檢修蓋、翼肋條、縫翼）。"""
    fs=[f0+(f1-f0)*i/m for i in range(m+1)]
    return reg(loft('skn',[[wp(s,x,f,up,off) for f in fs]+[wp(s,x,f,up,-.02) for f in reversed(fs)] for x in xs]),key,40,id=id)
def hinge(x):c,zl,t,y=lerp(WT,x);return y+(lerp(AU,HG)[0]+lerp(AL,HG)[0])*t/3.32,zl-HG*c,c,t
def rot(dz,dy,a):return dz*math.cos(a)-dy*math.sin(a),dy*math.cos(a)+dz*math.sin(a)      # a＞0 後緣往下
def surf(s,x0,x1,a,key):
    """襟翼、副翼：圓頭、後緣收尖，繞鉸鏈線偏轉 a（弧度，正＝往下）。"""
    R=[]
    for x in(x0,x1):
        y,z,c,t=hinge(x);h=t*.30;q=[(-.012,0),(-.05,h*.92),(-.27*c,.008),(-.27*c,-.008),(-.05,-h*.86)]
        R.append([(s*x,y+rot(dz,dy,a)[1],z+rot(dz,dy,a)[0]) for dz,dy in q])
    reg(loft('srf',R),key,30)
def brake(s,x0,x1,a,up,key):
    """打洞的俯衝減速板：上下對開，a＝張開角度。"""
    g=1 if up else -1;R=[];H=[]
    for x in(x0,x1):
        y,z,c,t=hinge(x);y+=g*t*.20;L=.285*c;q=[(-.01,.014),(-L,.010),(-L,-.010),(-.01,-.014)]
        R.append([(s*x,y+rot(dz,dy,-g*a)[1],z+rot(dz,dy,-g*a)[0]) for dz,dy in q])
    reg(loft('brk',R),key,20)
    n=max(4,int((x1-x0)/.185))
    for i in range(n):
        x=x0+(x1-x0)*(i+.5)/n;y,z,c,t=hinge(x);y+=g*t*.20
        for f in(.36,.72):
            for k in(1,-1):
                dz,dy=rot(-.285*c*f,k*.017,-g*a);nz,ny=rot(0,k,-g*a);H.append(((s*x,y+dy,z+dz),(0,ny,nz)))
    discs(H,.052,'dk')
def digit(s,ch,x,y,u,h,key='x'):
    """垂尾外側的機號（漏板噴字）。"""
    w=h*.52;th=h*.17;seg={'t':(0,h/2,w,th),'m':(0,0,w,th),'b':(0,-h/2,w,th),'tl':(-w/2,h/4,th,h/2),'tr':(w/2,h/4,th,h/2),'bl':(-w/2,-h/4,th,h/2),'br':(w/2,-h/4,th,h/2)}
    for k in {'0':'t b tl tr bl br','7':'t tr br','3':'t m b tr br','4':'tl tr m br'}[ch].split():
        a,b,p,q=seg[k];reg(box('num',.012,q*.86,p*.86,(s*x,y+b,u-s*a),b=0),key,id=70)

for key,s in(('b_wingL',1),('b_wingR',-1)):
    # 翼根整流（屬於短艙：主翼被打掉時留下斷面）
    cur[0]='b_hull'
    fs=[f for f,_ in AU];TH=[(.34,1.9),(.46,1.5),(.585,1.16)]
    reg(loft('rtf',[[wp(s,x,f,True,.0,k) for f in fs]+[wp(s,x,f,False,.0,k) for f in reversed(fs[1:])] for x,k in TH]),'b',40)
    reg(loft('rtc',[[wp(s,x,f,True,-.012,1.08) for f in(.03,.09,.28,.5,.73,.95)]+[wp(s,x,f,False,-.012,1.08) for f in(.95,.73,.5,.28,.09,.03)] for x in(.57,.597)]),'dk',id=45)
    for f in(.26,.62):reg(box('spr',.10,.13,.07,(s*.62,.17,lerp(WT,.6)[1]-f*1.6),b=0),'m')            # 翼樑接頭（平常藏在主翼裡）
    cur[0]=key
    # 主翼盒：上下蒙皮在弦線對接；後緣留給活動面
    X=[.605,1.45,3.40,4.72];F=[0,.02,.09,.28,.50,HG]
    for up,k in((True,'a'),(False,'c')):
        R=[]
        for x in X:
            c,zl,t,y=lerp(WT,x);R.append([wp(s,x,f,up) if f else (s*x,y,zl) for f in F]+[(s*x,y,zl-HG*c)])
        reg(loft('wng',R),k,40,id=30 if up else 31)
    # 翼尖：收尾翼肋＋三片分叉小翼（前片上翹、後片下壓）
    c,zl,t,y=lerp(WT,4.72)
    reg(loft('tip',[[(s*x,y+(lerp(A,f)[0])*t*k/1.66,zl-.5*c+(.5-f)*c*k) for A,f in[(AU,f) for f in(0,.02,.09,.28,.5,.73,1)]+[(AL,f) for f in(1,.73,.5,.28,.09,.02)]] for x,k in((4.70,1.06),(4.80,1.03),(4.88,.86))]),'b',40)
    for u,dy,L,cc in((.16,.13,.50,.36),(.48,.05,.47,.35),(.79,-.03,.42,.33)):
        R=[]
        for q,kc,sw in((0,1,0),(.62,.96,.05),(1,.66,.13)):
            x=4.82+L*q;z=zl-u*c+.02-sw;yy=y+.01+dy*q;w=cc*kc/2;h=.036*(1.15-.55*q)
            R.append([(s*x,yy,z+w),(s*x,yy+h,z+w*.45),(s*x,yy+h*.6,z-w*.3),(s*x,yy,z-w),(s*x,yy-h*.6,z-w*.3),(s*x,yy-h,z+w*.45)])
        reg(loft('fgr',R),'b',40)
    # 後緣活動面
    surf(s,.68,1.17,.10,'b');brake(s,1.74,3.36,.20,True,'b');brake(s,1.74,3.36,.42,False,'b');surf(s,3.46,4.68,.06,'b')
    for x in(3.41,):skin(s,(x-.028,x+.028),.0,.97,True,'b',.010,5,46);skin(s,(x-.028,x+.028),.0,.97,False,'b',.010,5,31)
    # 前緣自動縫翼、檢修蓋、翼肋條
    skin(s,(3.55,4.62),.004,.13,True,'b',.016,3);skin(s,(3.55,4.62),.004,.05,False,'b',.014,2,31)
    skin(s,(1.90,2.30),.16,.46,True,'c',.010,2);skin(s,(2.72,3.22),.30,.62,True,'c',.010,2);skin(s,(3.70,4.30),.30,.60,True,'c',.010,2)
    skin(s,(2.90,3.26),.14,.56,False,'b',.010,2,31);skin(s,(3.62,3.98),.20,.62,False,'b',.010,2,31);skin(s,(.72,1.10),.18,.60,False,'b',.010,2,31)
    for x in(2.40,):skin(s,(x-.018,x+.018),.02,.70,True,'b',.007,4,47)
    for x in(2.02,3.12+.24,4.36):skin(s,(x-.018,x+.018),.02,.70,False,'b',.007,4,31)
    bolts([wp(s,x,f,False,.012) for x,f in((2.94,.18),(3.22,.18),(2.94,.52),(3.22,.52),(3.66,.24),(3.94,.24),(3.66,.58),(3.94,.58))],.016,'m',31)
    # 致動機構：副翼伺服機＋連桿＋鉸鏈臂，減速板液壓桿
    def under(x,f,o=0):return wp(s,x,f,False,o)
    for x in(4.12,):
        p=under(x,.50,.03);reg(box('sva',.12,.09,.30,(p[0],p[1]-.0,p[2]),b=.02),'d');hy,hz,c,t=hinge(x)
        reg(loft('hrn',[[(s*(x+dx),hy-.03,hz-.05),(s*(x+dx),hy-.17,hz-.07),(s*(x+dx),hy-.17,hz-.11),(s*(x+dx),hy-.03,hz-.22)] for dx in(-.015,.015)]),'m')
        rod((s*x,p[1]-.02,p[2]-.12),(s*x,hy-.15,hz-.09),.016)
    for x in(3.62,4.55):hy,hz,c,t=hinge(x);reg(loft('hgb',[[(s*(x+dx),hy-.02,hz+.20),(s*(x+dx),hy-.11,hz+.02),(s*(x+dx),hy-.09,hz-.06),(s*(x+dx),hy-.0,hz-.10)] for dx in(-.018,.018)]),'m')
    for x in(1.95,3.10):
        hy,hz,c,t=hinge(x);p=under(x,.56,.0);dz,dy=rot(-.16*c,-.02,.42);rod((p[0],p[1],p[2]),(p[0],hy-t*.20+dy,hz+dz),.024);reg(box('bph',.09,.06,.14,(p[0],p[1]-.02,p[2]+.02),b=0),'m')
        p=wp(s,x,.60,True);dz,dy=rot(-.13*c,.02,-.20);rod(p,(p[0],hy+t*.20+dy,hz+dz),.018)
    # 無線電高度計天線（外翼下）、前緣電纜整流條、空速管
    p=under(3.80,.33);bar(p,(p[0],p[1]-.20,p[2]),.018,'d');bar((p[0],p[1]-.20,p[2]+.24),(p[0],p[1]-.20,p[2]-.24),.014,'dk')
    skin(s,(1.62,3.36),.60,.645,True,'d',.026,1);skin(s,(1.60,2.50),.60,.64,False,'d',.024,1,31)
    # ─── 尾桁：前段粗的是主輪艙，後段收細 ───
    NB=[(1.52,.05,.05,-.05,.13),(1.42,.13,.13,-.14,.13),(1.15,.205,.22,-.25,.13),(.55,.255,.30,-.33,.13),(-.35,.265,.30,-.34,.13),(-1.10,.215,.22,-.25,.14),(-2.0,.150,.145,-.155,.15),(-3.4,.115,.115,-.120,.16),(-4.55,.085,.10,-.095,.17)]
    def ring_(z,w,t,b,y,g=0):return sect(z,w+g,y+t+g,y+b-g,2.5,s*XB,14)
    reg(loft('boom',[ring_(*r) for r in NB]),'a',40,id=33)
    NBT=[(r[0],)+r[1:] for r in reversed(NB)]
    for z,h,g,k in((1.05,.05,.012,'b'),(-1.22,.05,.014,'b'),(-2.45,.045,.012,'b'),(-3.55,.045,.012,'b')):
        reg(loft('bnd',[ring_(z+h,*lerp(NBT,z+h),g),ring_(z-h,*lerp(NBT,z-h),g)]),k,40,id=33)
    reg(loft('bnc',[ring_(z,*lerp(NBT,z),.012) for z in(1.52,1.42,1.30,1.17)]),'b',40)
    # 尾桁與機翼的接合整流
    for q in(-1,1):
        R=[]
        for d,k in((.20,2.35),(.30,1.55),(.42,1.03)):
            x=XB+q*d;f2=[0,.02,.09,.28,.5,HG];R.append([wp(s,x,f,True,0,k) for f in f2]+[wp(s,x,f,False,0,k) for f in reversed(f2[1:])])
        reg(loft('flt',R),'b',40)
    # 主輪艙蓋：兩片、中縫、鉸鏈、輪子頂出來的鼓包
    for q in(-1,1):
        reg(loft('mgd',[[(s*(XB+q*a),lerp(NBT,z)[3]+lerp(NBT,z)[2]+h,z) for a,h in((.014,-.022),(.10,-.014),(.190,.045),(.190,.085),(.014,.02))] for z in(.52,.05,-.45,-.90)]),'c',30)
        for z in(.34,-.70):reg(box('mgh',.05,.05,.09,(s*(XB+q*.205),-.135+(.03 if z<0 else 0),z),b=0),'m',id=49)
    reg(loft('mgs',[[(s*XB+a,lerp(NBT,z)[3]+lerp(NBT,z)[2]+h,z) for a,h in((.018,-.010),(-.018,-.010),(-.018,.02),(.018,.02))] for z in(.54,.05,-.45,-.92)]),'dk')
    # 尾桁背上的電纜槽與天線、腹下刀形天線
    reg(loft('rcw',[[(s*XB+a,lerp(NBT,z)[3]+lerp(NBT,z)[1]+h,z) for a,h in((.035,-.03),(.035,.016),(-.035,.016),(-.035,-.03))] for z in(-.75,-1.10,-2.0,-3.4,-3.9)]),'d',20)
    reg(loft('bla',[[(s*XB+a,y,z) for a,z in((0,-2.62+d),(.014,-2.72+d),(0,-2.92+d),(-.014,-2.72+d))] for y,d in((.04,0),(-.20,-.10))]),'d')
    # ─── 垂尾、方向舵、腹鰭 ───
    def fin(lv,key,sm=30,tail=False):
        R=[]
        for y,z0,z1,h in lv:
            m=z0-(z0-z1)*.35;R.append([(s*XB,y,z0),(s*XB+h,y,m),(s*XB+(.008 if tail else h*.8),y,z1),(s*XB-(.008 if tail else h*.8),y,z1),(s*XB-h,y,m)])
        return reg(loft('fin',R),key,sm)
    fin([(.20,-3.62,-4.62,.030),(.38,-3.98,-4.63,.050),(1.36,-4.32,-4.70,.034),(1.46,-4.44,-4.70,.018)],'a')
    fin([(.14,-4.645,-5.16,.042),(1.28,-4.725,-5.05,.028),(1.40,-4.72,-4.96,.016)],'b',30,True)                    # 方向舵
    fin([(.12,-4.20,-4.72,.036),(-.20,-4.42,-4.80,.024),(-.27,-4.52,-4.78,.012)],'b')                               # 腹鰭（兼尾部防撞）
    reg(box('tab',.035,.34,.07,(s*XB,.56,-5.12),(.03,0,0),b=0),'m');rod((s*(XB+.07),.46,-4.60),(s*(XB+.07),.50,-5.04),.012);reg(box('rsv',.05,.10,.16,(s*(XB+.055),.45,-4.52),b=0),'d')
    for y in(.42,1.14):reg(box('rhg',.09,.05,.12,(s*XB,y,-4.70),b=0),'m')
    digit(s,'0',XB+.046,.86,-4.40+s*.10,.25);digit(s,'7',XB+.046,.86,-4.40-s*.10,.25)
    # ─── 半片水平安定面＋升降舵：到中線用法蘭和另一半對接 ───
    HF=[(0,0),(.05,.55),(.30,1),(.66,.75)]
    def hs(x,y,z0,c,h):return [(s*x,y+a*h,z0-f*c) for f,a in HF]+[(s*x,y-a*h,z0-f*c) for f,a in reversed(HF[1:])]
    reg(loft('hst',[hs(.03,.17,-3.98,.98,.050),hs(1.30,.17,-3.94,1.02,.056),hs(1.42,.17,-3.80,1.24,.085)]),'c',35)
    e=-.07;R=[]
    for x in(.05,1.24):
        q=[(0,.034),(-.36,.007),(-.36,-.007),(0,-.034)];R.append([(s*x,.17+rot(dz,dy,e)[1],-4.655+rot(dz,dy,e)[0]) for dz,dy in q])
    reg(loft('elv',R),'b')
    reg(box('etb',.42,.022,.08,(s*.60,.17+.028,-5.03),(e,0,0),b=0),'m')
    reg(box('flg',.030,.16,.62,(s*.017,.17,-4.30),b=0),'m');bolts([(s*.040,.17+a,-4.30+b) for a in(-.055,.055) for b in(-.24,0,.24)],.020,'x')
    reg(box('esv',.13,.07,.20,(s*.86,.115,-4.46),b=0),'d');rod((s*.86,.10,-4.55),(s*.86,.10,-4.82),.013);reg(box('ehn',.02,.10,.07,(s*.86,.13,-4.82),b=0),'m')
    # ─── 炸彈掛架：流線掛架、掛鉤、前後防晃撐桿、引信電纜 ───
    XP=2.55;yb=lerp(WT,XP)[3];y0=yb-.05;y1=yb-.325
    tower([(y1,[(.010,.70),(.052,.52),(.058,-.10),(.010,-.44)]),(y1+.06,[(.010,.76),(.070,.54),(.075,-.12),(.010,-.52)]),(y0,[(.010,.80),(.085,.56),(.090,-.14),(.010,-.58)])],'d',(s*XP,0,0),0,30)
    BY=y1-.045-.235;BZ=.06
    for z in(.42,-.16):
        for q in(-1,1):
            a=math.radians(42);px,py=XP+q*math.sin(a)*.245,BY+math.cos(a)*.245
            reg(poly('swy',[(s*(XP+q*.04),y1+.05,z),(s*(XP+q*.17),y1+.03,z),(s*(px+q*.012),py+.02,z)],.020,n=6),'m',id=53);reg(box('pad',.075,.022,.11,(s*px,py,z),(0,0,-s*q*a),b=0),'dk')
    for z in(.24,.02):reg(box('hkk',.035,.06,.05,(s*XP,y1-.02,z),b=0),'m')
    # ─── 尾桁前端：左邊俯衝警報器、右邊空速管 ───
    if s>0:
        reg(lathe('sir',[(1.46,.085),(1.60,.085),(1.635,.06),(1.66,.045),(1.69,.03),(1.70,.001)],(XB,.13,0),'z',10),'d')
        for q in(-1,1):reg(box('sbl',.045,.17,.02,(XB+q*.050,.13+q*.080,1.655),(0,q*.35,-.575),b=0),'w',id=54)
    else:
        reg(poly('pit',[(-XB,.13,1.46),(-XB,.13,1.98)],.020,n=6),'m');reg(poly('pit',[(-XB,.13,1.96),(-XB,.13,2.12)],.011,n=6),'x',kind=2)

# ════════════════ 推進槳 b_prop（原點＝槳轂） ════════════════
cur[0]='b_prop'
reg(lathe('spk',[(.10,.262),(-.10,.262),(-.22,.225),(-.36,.14),(-.46,.05),(-.48,.001)],(0,0,0),'z',16),'b',40,id=20)
reg(lathe('spr',[(-.095,.27),(-.13,.262)],(0,0,0),'z',16),'c',40)
for i in range(3):
    a=i*2*pi/3;M=Matrix.Rotation(-a,3,'Z')
    R=[]
    for r,w,h,tw in((.20,.055,.050,.95),(.34,.075,.040,.85),(.52,.125,.026,.66),(.80,.140,.018,.46),(.95,.130,.014,.38)):
        q=[(w,0),(w*.35,h),(-w*.6,h*.6),(-w,0),(-w*.6,-h*.35),(w*.35,-h*.5)];R.append([tuple(M@V((x*math.cos(tw)-z*math.sin(tw),r,x*math.sin(tw)+z*math.cos(tw)))) for x,z in q])
    reg(loft('bl',R),'dk',40,id=21)
    R=[]
    for r,w,h,tw in((.952,.131,.016,.38),(1.05,.105,.012,.34),(1.10,.055,.008,.32)):
        q=[(w,0),(w*.35,h),(-w*.6,h*.6),(-w,0),(-w*.6,-h*.35),(w*.35,-h*.5)];R.append([tuple(M@V((x*math.cos(tw)-z*math.sin(tw),r,x*math.sin(tw)+z*math.cos(tw)))) for x,z in q])
    reg(loft('blt',R),'brass',40,id=22)
    R=[]
    for r,h in((.17,.088),(.27,.080)):R.append([tuple(M@V((math.cos(2*pi*j/8)*h,r,math.sin(2*pi*j/8)*h))) for j in range(8)])
    reg(loft('cuf',R),'m',40)

# ════════════════ 炸彈 b_bomb ════════════════
cur[0]='b_bomb'
XP=2.55;BY=lerp(WT,XP)[3]-.325-.045-.235;BZ=.06
for s in(-1,1):
    c=(s*XP,BY,BZ)
    reg(lathe('bomb',[(1.00,.055),(.93,.115),(.80,.175),(.62,.218),(.42,.235),(-.26,.235),(-.50,.200),(-.78,.115),(-1.00,.060),(-1.02,.001)],c,'z',14),'dk',40,id=35)
    reg(lathe('bnd',[(.36,.2415),(.28,.2415)],c,'z',14),'brass',id=36);reg(lathe('wld',[(-.20,.242),(-.24,.242)],c,'z',14),'m',id=37)
    reg(lathe('fuz',[(.98,.058),(1.04,.058),(1.10,.040),(1.15,.034),(1.17,.001)],c,'z',10),'brass')
    for k in range(4):a=k*pi/2+.3;reg(box('vne',.020,.085,.022,(c[0]+math.sin(a)*.065,c[1]+math.cos(a)*.065,BZ+1.125),(0,0,-a),b=0),'x',id=38)
    for k in range(4):                                                      # 四片尾翼＋外圈環
        a=k*pi/2+pi/4;M=Matrix.Rotation(-a,3,'Z')
        reg(loft('bfn',[[tuple(M@V((d,r,z))+V(c)) for r,z in((.10,-.52),(.265,-.74),(.265,-1.06),(.05,-1.06))] for d in(-.010,.010)]),'m',id=39)
    R=[[(c[0]+math.cos(2*pi*j/14)*r,c[1]+math.sin(2*pi*j/14)*r,BZ+z) for j in range(14)] for r,z in((.268,-.82),(.268,-1.08),(.252,-1.08),(.252,-.82))]
    reg(loft('brg',R+[R[0]],cap=False),'m',30,id=34)
    for z in(.24,.02):reg(box('lug',.05,.08,.09,(c[0],BY+.255,z),b=0),'m')

out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
