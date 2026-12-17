# 空投運輸機（獨立模型）：高單翼四發動機貨機，機尾貨艙門放下。x_plane 機身、x_prop 螺旋槳（遊戲內轉動）。
# 量化上限是 ±8.19，所以用 1/5 比例建模，遊戲內放大 5 倍（機身約 28 公尺、翼展約 41 公尺）。
# 執行：python plane.py（在 backgun.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
NS=3.0
F=[(2.64,.05,.05,-.1),(2.52,.24,.2,-.3),(2.34,.36,.34,-.40),(2.1,.44,.46,-.45),(1.8,.48,.53,-.47),
   (-1.0,.48,.53,-.47),(-1.6,.45,.54,-.33),(-2.2,.33,.55,-.07),(-2.7,.2,.55,.2),(-3.05,.06,.53,.42)]
def fz(z):
    for a,b in zip(F,F[1:]):
        if b[0]<=z<=a[0]:t=(a[0]-z)/(a[0]-b[0]);return [a[i]+(b[i]-a[i])*t for i in(1,2,3)]
    return F[-1][1:]
def surf(z,x,side=-1):
    w,top,bot=fz(z);c=(top+bot)/2;h=(top-bot)/2;r=min(abs(x)/w,.999);return c+side*(1-r**NS)**(1/NS)*h
cur[0]='x_plane'
# 機身分三段（段與段之間出現接縫線）
for a,b in((0,4),(4,5),(5,9)):reg(loft('fus',[sect(*f,n=NS,N=28) for f in F[a:b+1]]),'a',40)
# 駕駛艙
CP=[(2.3,.2,.36,.1),(2.05,.34,.66,.2),(1.65,.38,.68,.2),(1.25,.3,.57,.2),(1.0,.18,.5,.2)]
reg(loft('cpt',[sect(*f,n=NS,N=24) for f in CP]),'c',40)
th=math.radians(50)
for s in(-1,1):
    reg(box('ws',.2,.014,.29,(s*.11,.51+.643*.008,2.175+.766*.008),rot=(th,0,0),b=.004),'teal')
    for z in(1.9,1.62):reg(box('sw',.014,.1,.22,(s*.362,.5,z),b=.003),'teal')
ico((0,.63,1.45),.055,'teal',2,sc=(1,.55,1))
# 機鼻灰帽、機身白色識別帶
reg(loft('cap',[sect(z,w*1.01,t+.004,b-.004,n=NS,N=28) for z,w,t,b in F[:2]]),'d',40)
reg(loft('band',[sect(z,.486,.538,-.478,n=NS,N=28) for z in(-.5,-.72)]),'x',40)
# 客艙窗、側門、傘兵門
for s in(-1,1):
    for i in range(7):reg(box('win',.03,.08,.09,(s*.48,.13,1.15-i*.3),b=.008),'dk',id=60)
reg(box('door',.02,.44,.42,(.48,-.06,-1.25),b=.006),'b');reg(box('door2',.02,.36,.26,(-.48,-.02,-.4),b=.006),'b')
# 起落架整流艙（收起的主輪）
for s in(-1,1):reg(box('spon',.22,.24,1.25,(s*.47,-.3,.15),b=.07,seg=3,taper=.85),'b')
# 機尾貨艙門已開：內部暗色＋放下的跳板
def opening(u,v):
    z=-1.08-v*1.5;w=fz(z)[0];x=(u-.5)*2*min(.3,.8*w);return (x,surf(z,x)-.014,z)
sheet(opening,6,12,.012,'dk',b=0,id=70)
reg(box('ramp',.6,.035,.7,(0,-.6,-1.4),rot=(-.42,0,0),b=.01),'b')
for s in(-1,1):reg(box('rib',.03,.05,.66,(s*.26,-.57,-1.4),rot=(-.42,0,0),b=.008),'d',id=71)
# 翼型
def yt(s,t):return 5*t*(.2969*math.sqrt(s)-.126*s-.3516*s*s+.2843*s**3-.1036*s**4)
def foil(s0,s1,N=9):
    up=[s0+(s1-s0)*(1-math.cos(pi*i/(N-1)))/2 for i in range(N)];up[0]=max(up[0],.003)
    return [(s,1) for s in up]+[(s,-1) for s in reversed(up)]
def wsec(x,s0,s1,t=.15):
    ax=abs(x);c=1.2 if ax<.6 else 1.2-(ax-.6)*.13;zl=.6-ax*.04;y0=.47+ax*.025
    if ax>4.01:c,zl=.42,zl-.2
    return [(x,y0+.08*c*s*(1-s)+d*yt(s,t)*c,zl-s*c) for s,d in foil(s0,s1)]
XS=[-4.08,-4.0,-3.4,-2.6,-1.6,-.6,.6,1.6,2.6,3.4,4.0,4.08]
reg(loft('wing',[wsec(x,0,.75) for x in XS]),'a',40)
for seg in([-3.98,-3.4,-2.62],[-2.58,-1.6,-.62],[-.58,.58],[.62,1.6,2.58],[2.62,3.4,3.98]):
    reg(loft('flap',[wsec(x,.74,1) for x in seg]),'b' if abs(seg[0])>2.6 else 'a',40)
ico((4.07,.57,.32),.035,'red',1,id=72);ico((-4.07,.57,.32),.035,'teal',1,id=72)
# 尾翼：垂直尾翼＋方向舵、水平尾翼＋升降舵
def fsec(y,s0,s1):
    k=(y-.5)/1.05;c=1.0-.55*k;zl=-1.85-.8*k
    if y>1.56:c,zl=.22,-2.72
    return [(d*yt(s,.11)*c,y,zl-s*c) for s,d in foil(s0,s1)]
YS=[.45,.9,1.3,1.55,1.6]
reg(loft('fin',[fsec(y,0,.7) for y in YS]),'a',40);reg(loft('rud',[fsec(y,.69,1) for y in YS[:-1]]),'b',40)
def hsec(x,s0,s1):
    ax=abs(x);c=.68-ax*.22;zl=-2.3-ax*.22
    if ax>1.42:c,zl=.22,zl-.1
    return [(x,.52+.06*s*(1-s)*c+d*yt(s,.1)*c,zl-s*c) for s,d in foil(s0,s1)]
HX=[-1.48,-1.4,-.8,0,.8,1.4,1.48]
reg(loft('hst',[hsec(x,0,.7) for x in HX]),'a',40)
for seg in([-1.38,-.8,-.04],[.04,.8,1.38]):reg(loft('elv',[hsec(x,.69,1) for x in seg]),'b',40)
# 發動機艙（星型引擎）
for x in(-2.3,-1.15,1.15,2.3):
    ax=abs(x);y=.47+ax*.025-.05;s=1 if x>0 else -1
    reg(lathe('nac',[(-1.0,.02),(-.8,.11),(-.35,.18),(.5,.19),(.74,.19)],(x,y,0),'z',16),'a',40)
    reg(lathe('cowl',[(.72,.205),(.8,.222),(1.0,.215),(1.05,.19)],(x,y,0),'z',18),'d',40)
    reg(lathe('in',[(1.0,.17),(1.04,.17)],(x,y,0),'z',14),'dk',id=74)
    ring((x,y,1.045),.12,9,.032,'z','m',id=75)
    for i in range(2):reg(poly('exh',[(x+s*.16,y-.05-i*.06,.62),(x+s*.2,y-.06-i*.06,.34)],.022,n=5),'dk',id=76)
    reg(box('stain',.1,.006,.4,(x,y+.17,-.62),b=0),'dk',id=77)
# 天線桿與尾燈
reg(poly('mast',[(0,.5,.85),(0,.76,.72)],.012,n=4),'m',id=78)
ico((0,.54,-3.06),.03,'x',1,id=79)
cur[0]='x_prop'
reg(lathe('sp',[(-.03,.085),(.03,.08),(.09,.055),(.14,.012)],(0,0,0),'z',12),'m')
for i in range(3):
    a=2*pi*i/3;sn,cs=math.sin(a),math.cos(a)
    reg(box('bl',.1,.44,.025,(-sn*.3,cs*.3,0),rot=(0,0,a),b=.006,taper=.75),'dk',id=90)
    reg(box('tip',.075,.05,.026,(-sn*.53,cs*.53,0),rot=(0,0,a),b=.004),'brass',id=91)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
