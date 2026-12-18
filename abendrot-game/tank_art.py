# 正規坦克（t_*）與火砲陣地（a_*）。砲塔與主砲沿用 turret.py 的 tur、gun；觀測鏡、機槍沿用 e_opt、e_mg。
# 執行：python tank_art.py（在 mechs.py、undertaker.py 之後；把新零件加進 bl.js）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
def roll(L,r,c,key,yaw=0):
    R=[]
    for i in range(9):
        t=i/8-.5;k=r*(1-.13*(i in(2,6))+.05*math.sin(i*2.3))*(.5 if i in(0,8) else 1);g=[]
        for j in range(12):
            a=2*pi*j/12;q=k*(1+.07*math.sin(a*3+i));x=t*L;y=math.sin(a)*q*.92;z=math.cos(a)*q;g.append((c[0]+x*math.cos(yaw)+z*math.sin(yaw),c[1]+y,c[2]-x*math.sin(yaw)+z*math.cos(yaw)))
        R.append(g)
    reg(loft('roll',R),key,60)
    for t in(-.25,.25):reg(tube('strap',[(c[0]+t*L*math.cos(yaw)+math.cos(a)*r*.96*math.sin(yaw),c[1]+math.sin(a)*r*.93,c[2]-t*L*math.sin(yaw)+math.cos(a)*r*.96*math.cos(yaw)) for a in[2*pi*j/8 for j in range(8)]],.022,4,True,1),'dk')
# ================= TANK hull (body space: ground at y=0, front +z) =================
cur[0]='t_hull'
HZ=[(3.12,1.25,.78,.46,2.6),(2.95,1.55,1.02,.42,3.2),(2.25,1.72,1.47,.42,3.6),(.6,1.78,1.52,.42,3.8),(-2.4,1.78,1.5,.42,3.8),(-2.92,1.7,1.36,.46,3.2),(-3.06,1.45,1.05,.5,2.6)]
o=loft('hull',[sect(z,w,t,b,n,N=28) for z,w,t,b,n in HZ])
for c,r in(((.7,1.2,2.6),.14),((-.9,1.4,1.6),.12),((1.75,1.0,-1.6),.13)):gouge(o,c,r)
reg(o,'a',50)
reg(loft('belly',[sect(z,1.0,.6,.3,3,N=14) for z in(2.6,-2.7)]),'d')
reg(lathe('ring',[(-.05,1.12),(.02,1.16),(.08,1.12)],(0,1.5,.15),'y',28),'m')
# driver's hatch and vision block, bow gunner's hatch
reg(box('dh',.6,.06,.62,(-.62,1.5,1.55),(0,.08,0),.025,2),'b');reg(box('dv',.42,.14,.12,(-.62,1.55,2.12),(-.3,0,0),.02),'d');reg(box('dvg',.32,.05,.03,(-.62,1.57,2.19),(-.3,0,0),0),'glass')
reg(box('gh',.56,.06,.58,(.62,1.5,1.55),(0,-.05,0),.025,2),'b');bolts([(x,1.54,z) for x in(-.86,-.38,.4,.86) for z in(1.3,1.8)],.03)
# glacis: spare track links, tow hooks, headlights with guards
for i,x in enumerate((-.75,-.3,.15)):reg(box('link',.4,.07,.26,(x,1.18,2.6),(.95,0,.04*i),.02),'m',id=90+i);reg(box('lg',.38,.04,.08,(x,1.2,2.66),(.95,0,0),0),'dk',id=93)
for s in(-1,1):
    reg(tube('hook',[(s*.85,.55,3.0),(s*.85,.62,3.25),(s*.85,.45,3.28),(s*.85,.4,3.05)],.055,7),'m')
    L=(s*1.25,1.18,2.55);reg(lathe('lamp',[(-.14,.07),(-.1,.13),(.06,.15),(.08,.15)],L,'z',12),'d');reg(lathe('lens',[(.05,.12),(.095,.11)],L,'z',12),'glass' if s<0 else 'dk')
    reg(poly('guard',[(L[0]-.16,L[1]-.05,L[2]+.05),(L[0]-.12,L[1]+.12,L[2]+.18),(L[0]+.12,L[1]+.12,L[2]+.18),(L[0]+.16,L[1]-.05,L[2]+.05)],.016),'dk',id=3)
# tools on the fenders: shovel, pick, crowbar; stowage bins, jerrycans, rolled tarp
for s in(-1,1):
    x=s*1.55;reg(box('fender',.62,.04,5.9,(x,1.0,-.05),b=.01),'b')
    reg(box('bin',.5,.36,.9,(x,1.2,-1.6),(0,0,0),.03,2),'d' if s>0 else 'b');reg(box('binl',.52,.04,.92,(x,1.39,-1.6),b=.01),'dk')
reg(poly('shovel',[(1.55,1.08,.2),(1.55,1.08,1.4)],.03),'w',kind=6);reg(box('blade',.22,.03,.3,(1.55,1.08,1.55),b=.01),'m')
reg(poly('pick',[(-1.55,1.08,.1),(-1.55,1.08,1.2)],.03),'w',kind=6);reg(poly('pickh',[(-1.72,1.08,1.2),(-1.38,1.08,1.2)],.035),'m')
for z,k in((-2.75,'d'),(-2.4,'b')):reg(box('jerry',.46,.36,.18,(-1.1,1.24,z),(0,pi/2,0),.035,2),k,id=100+int(z*10))
roll(1.2,.16,(.65,1.68,-1.55),'canvas',pi/2)
for z in(.3,.05):reg(box('num',.45,.015,.1,(1.0,1.522,z),b=0),'x')
reg(lathe('antb',[(0,.08),(.07,.08),(.09,.05),(.2,.045)],(-1.2,1.5,-2.0),'y',10),'m');reg(poly('ant',[(-1.2,1.7,-2.0),(-1.24,2.6,-2.06),(-1.36,3.6,-2.2)],.02),'dk')
# ================= TANK engine deck (rear) =================
cur[0]='t_eng'
reg(box('deck',2.4,.08,1.5,(0,1.5,-2.2),(-.03,0,0),.02),'b')
for i in range(7):reg(box('gr',2.1,.03,.07,(0,1.56,-1.65-i*.17),(.5,0,0),0),'dk' if i%2 else 'm',id=70+i%2)
for s in(-1,1):
    reg(lathe('muf',[(-.45,.1),(-.4,.17),(.4,.17),(.45,.1)],(s*.75,1.05,-3.15),'x',14),'m');reg(tube('ex',[(s*.4,1.05,-3.15),(s*.2,1.1,-3.25),(s*.1,1.25,-3.3)],.07,8),'dk')
    reg(box('hs',.95,.05,.38,(s*.75,1.05,-3.08),(-.2,0,0),0),'c')
# 看得到的動力源：兩個消音器各接一支直立排氣煙囪（隔熱護罩＋防雨帽），車尾兩角一對散熱器百葉箱
for s in(-1,1):
    reg(tube('stk',[(s*1.12,1.05,-3.15),(s*1.25,1.1,-3.2),(s*1.3,1.5,-3.22),(s*1.3,2.45,-3.22)],.08,10),'dk')
    reg(lathe('shd',[(1.55,.13),(2.15,.13)],(s*1.3,0,-3.22),'y',10),'m');reg(lathe('cap',[(2.43,.1),(2.48,.14),(2.53,.1)],(s*1.3,0,-3.22),'y',10),'d')
    reg(box('rad',.5,.32,.7,(s*1.0,1.68,-2.75),b=.02),'d')
    for i in range(5):reg(box('rl',.04,.24,.62,(s*(1.0+.26),1.68-.1+i*.05,-2.75),(0,0,s*.4),b=0),'dk',id=72)
reg(lathe('fil',[(-.1,.16),(.12,.16),(.15,.1)],(.7,1.6,-2.6),'y',12),'brass');reg(tube('pipe',[(.7,1.62,-2.45),(.5,1.65,-2.1),(.2,1.6,-1.9)],.04,6),'copper')
# ================= TANK track unit (local x=0, mirrored for the other side) =================
cur[0]='t_trk'
WR=.36;WY=.4
for z in(-2.15,-1.3,-.45,.4,1.25,2.1):reg(lathe('rw',[(-.3,.1),(-.27,.34),(-.05,.36),(.05,.36),(.27,.34),(.3,.1)],(0,WY,z),'x',16),'m');reg(lathe('hub',[(-.34,.1),(.34,.1)],(0,WY,z),'x',8),'dk',id=11)
reg(lathe('spr',[(-.28,.2),(-.25,.4),(.25,.4),(.28,.2)],(0,.62,2.85),'x',18),'d');ring((.3,.62,2.85),.3,6,.035,'x','dk');reg(lathe('idl',[(-.26,.2),(-.23,.36),(.23,.36),(.26,.2)],(0,.58,-2.88),'x',16),'m')
for z in(-1.5,0,1.5):reg(lathe('ret',[(-.18,.1),(.18,.1)],(0,.98,z),'x',10),'dk',id=12)
# belt: rounded path around sprocket, wheels and idler; rectangular section
path=[]
def arc(cz,cy,r,a0,a1,n):
    for i in range(n):a=a0+(a1-a0)*i/n;path.append((cy+math.sin(a)*r,cz+math.cos(a)*r))
arc(2.85,.62,.46,pi/2,-pi/2+.7,7);path.append((WY-WR-.06,2.1));path.append((WY-WR-.06,-2.15));arc(-2.88,.58,.44,-pi/2-.6,-3*pi/2,7);path.append((1.1,-1.5));path.append((1.1,1.5))
R=[];w=.31
for y,z in path:
    R.append([(-w,y-.045,z),(w,y-.045,z),(w,y+.045,z),(-w,y+.045,z)])
vs=[P(*p) for r in R for p in r];n=len(R);fs=[]
for i in range(n):
    for j in range(4):a=i*4+j;b=i*4+(j+1)%4;c=((i+1)%n)*4+(j+1)%4;d=((i+1)%n)*4+j;fs.append((a,b,c,d))
reg(fix(mesh('belt',vs,fs)),'dk',40)
for k in range(len(path)):
    y,z=path[k];y2,z2=path[(k+1)%len(path)];L=math.hypot(y2-y,z2-z);m=max(1,int(L/.3))
    for i in range(m):
        t=(i+.5)/m;yy=y+(y2-y)*t;zz=z+(z2-z)*t;ang=math.atan2(y2-y,z2-z)
        if yy>.95 or yy<.1:reg(box('gro',.6,.05,.08,(0,yy+(.06 if yy>.95 else -.06),zz),(ang,0,0),0),'m',id=13)
# ================= TANK side skirt (local, outer face +x) =================
cur[0]='t_skirt'
for i in range(5):
    if i==3:continue
    z=-2.4+i*1.2;o=sheet(lambda u,v,z=z,i=i:(.0+.03*math.sin(v*pi),.55+.55*v+(.12*(1-u)*(1-v) if i==4 else 0),z-.56+1.12*u),3,3,.04,'c' if i%2 else 'a');bolts([(.03,1.02,z-.4),(.03,1.02,z+.4)],.03)
reg(poly('rail',[(0,1.12,-3.0),(0,1.12,3.0)],.03),'dk')
# ================= ARTILLERY (ground at y=0, muzzle +z) =================
cur[0]='a_base'
reg(lathe('plat',[(0,1.3),(.06,1.32),(.12,1.25)],(0,0,0),'y',22),'d')
for s in(-1,1):
    a=s*.42;dz=-math.cos(a);dx=math.sin(a)
    ex,ez=s*.25+dx*3.0,-.2+dz*3.0;reg(poly('trail',[(s*.25,.34,-.2),(s*.25+dx*1.5,.26,-.2+dz*1.5),(ex,.14,ez)],.12),'a')
    reg(box('spade',.6,.45,.08,(ex,.1,ez),(.3,a,0),.02),'m');reg(tube('hand',[(ex-.2,.32,ez+.2),(ex,.45,ez+.25),(ex+.2,.32,ez+.2)],.025,5),'dk')
for s in(-1,1):
    c=(s*1.05,.62,.25);reg(lathe('tyre',[(-.12,.42),(-.14,.55),(-.1,.62),(.1,.62),(.14,.55),(.12,.42)],c,'x',20),'dk');reg(lathe('rim',[(-.08,.2),(-.08,.42),(.08,.42),(.08,.2)],c,'x',16),'b');reg(lathe('hb',[(-.16,.09),(.16,.09)],c,'x',8),'m')
    for i in range(8):a=i*pi/4;reg(poly('sp',[(c[0],c[1]+math.sin(a)*.1,c[2]+math.cos(a)*.1),(c[0],c[1]+math.sin(a)*.4,c[2]+math.cos(a)*.4)],.025),'b',id=14)
reg(lathe('axle',[(-1.0,.07),(1.0,.07)],(0,.62,.25),'x',8),'dk');reg(box('bot',1.1,.3,1.2,(0,.45,.1),b=.03),'b')
cur[0]='a_tur'
reg(loft('saddle',[sect(z,.42,.85,.5,3,N=16) for z in(-.55,-.3,.4,.6)]),'a',45)
for s in(-1,1):reg(box('cheek',.1,.55,.9,(s*.38,1.0,.15),b=.02),'b');reg(lathe('tr',[(-.06,.12),(.06,.12)],(s*.44,1.12,.3),'x',12),'m')
reg(sheet(lambda u,v:(-.46,.7+.5*v,-.25+.9*u+.0*v),4,3,.03,'m'),'m')
for s in(-1,1):W=[(s*.56,1.0+.14*math.cos(a),-.05+.14*math.sin(a)) for a in[2*pi*i/8 for i in range(8)]];reg(tube('wh',W,.02,5,True),'red',kind=2);reg(poly('ws',[(s*.46,1.0,-.05),(s*.56,1.0,-.05)],.02),'dk')
reg(box('seat',.3,.06,.3,(-.62,.85,-.4),b=.02),'w',kind=6);reg(poly('sp',[(-.62,.5,-.4),(-.62,.82,-.4)],.03),'dk')
cur[0]='a_gun'
c=(0,0,0)
reg(lathe('brl',[(-.2,.2),(.6,.19),(1.2,.16),(1.25,.14),(3.2,.12),(3.6,.115)],c,n=16),'b')
mz=lathe('mz',[(3.55,.13),(3.6,.2),(3.95,.2),(4.0,.14)],c,n=14);cut(mz,box('sl',.6,.12,.18,(0,0,3.78),b=0));cut(mz,lathe('bo',[(3.4,.09),(4.2,.09)],c,n=10));reg(mz,'dk',35,2)
reg(box('breech',.46,.44,.6,(0,0,-.5),b=.04,seg=2),'d');reg(poly('blh',[(.24,.05,-.6),(.36,.15,-.6),(.36,.25,-.7)],.03),'dk')
for y in(.27,-.27):reg(lathe('rc',[(-.3,.08),(-.25,.11),(1.0,.11),(1.05,.07)],(0,y,0),n=10),'m')
reg(lathe('rr',[(1.0,.05),(1.5,.05)],(0,.27,0),n=8),'x',kind=2)
for z in(2.6,2.7):reg(lathe('kl',[(z-.02,.125),(z+.02,.125)],c,n=12),'x',id=22)
cur[0]='a_shd'
o=sheet(lambda u,v:((u-.5)*1.9,-.35+1.15*v+(.1*abs(u-.5) if v>.99 else 0),.12*(2*u-1)**2),10,5,.06,'c');cut(o,box('win',.22,.18,.5,(-.3,.35,0),b=0));gouge(o,(.5,.1,.05),.1,(1.1,1,.8))
bolts([((u-.5)*1.7,y,.12*(2*u-1)**2+.04) for u in(.05,.5,.95) for y in(-.25,.6)],.035)
reg(box('st',.04,.45,.02,(.62,.2,.18),b=0),'x');reg(box('st',.04,.45,.02,(.72,.2,.2),b=0),'x')
cur[0]='a_amm'
for i,(x,z,ry) in enumerate(((0,0,.1),(.55,.05,-.05),(.25,.0,.05))):
    y=.18 if i<2 else .5;reg(box('cr',.5,.32,.8,(x,y,z),(0,ry,0),.02),'w',kind=5,id=120+i);reg(box('crl',.52,.04,.82,(x,y+.17,z),(0,ry,0),.01),'d',id=123)
for i in range(4):reg(lathe('sh',[(-.3,.085),(.15,.085),(.3,.05),(.4,.01)],(-.55,.1+(i%2)*.0,-.3+i*.2),'x',10),'brass' if i%3 else 'red',id=130+i)
reg(lathe('cs',[(-.1,.09),(.25,.09)],(.75,.1,.6),'y',10),'brass');reg(lathe('cs',[(-.1,.09),(.25,.09)],(.9,.1,.45),'y',10),'brass')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
