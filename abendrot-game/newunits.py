# 獨立新模型：八八型反戰車砲（k_*）、斷頭台重型驅逐車（h_*）、肩掛飛彈莢艙（s_pod）、座機背部飛彈架（p_msl）。
# 執行：python newunits.py（在 fort.py 之後；把新零件加進 bl.js）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
# ================= ANTI-TANK GUN (body: ground y=0, muzzle +z) =================
cur[0]='k_base'
# cruciform platform: long beam fore-aft, two folding outriggers, levelling jacks at the four ends
reg(box('beam',.34,.24,4.6,(0,.2,0),b=.03,seg=2),'a',45)
for s in(-1,1):reg(box('out',2.1,.2,.3,(s*1.1,.18,0),b=.03,seg=2,taper=.85),'b',45)
for x,z in((0,2.3),(0,-2.3),(2.15,0),(-2.15,0)):
    reg(lathe('jack',[(0,.22),(.06,.24),(.08,.14),(.32,.1),(.36,.06)],(x,0,z),'y',12),'m')
    reg(tube('jh',[(x-.12,.42,z),(x,.47,z),(x+.12,.42,z)],.018,4),'dk',id=21)
reg(lathe('ped',[(.2,.5),(.25,.46),(.5,.42),(.55,.38)],(0,0,0),'y',20),'d')
ring((0,.53,0),.36,10,.03,'y')
# stowed wheel bogie lying beside the trail, tool box, crank
reg(box('tb',.5,.26,.32,(.3,.38,-1.6),b=.025,seg=2),'w',kind=6);reg(box('tbl',.52,.04,.34,(.3,.52,-1.6),b=.01),'dk')
reg(poly('crank',[(-.25,.34,1.6),(-.45,.5,1.6),(-.45,.5,1.4)],.025),'dk')
cur[0]='k_tur'
reg(lathe('tt',[(-.02,.72),(.04,.74),(.1,.66)],(0,0,0),'y',24),'m')
reg(box('floor',1.0,.14,1.3,(0,.13,-.05),b=.03),'b')
for s in(-1,1):
    reg(sheet(lambda u,v,s=s:(s*.42,.18+.75*v-.2*u*v,-.55+1.1*u-.2*v),4,3,.06,'a'),'a')
    reg(lathe('tru',[(-.07,.13),(.07,.13)],(s*.48,.78,.1),'x',14),'m')
# equilibrator springs either side of the cradle
for s in(-1,1):piston((s*.62,.25,-.35),(s*.6,.78,.45),.07,'d')
# layer's seat and elevating handwheel on the left, traverse wheel on the right
reg(box('seat',.3,.06,.28,(-.75,.48,-.55),b=.02),'w',kind=6);reg(poly('sp',[(-.75,.15,-.5),(-.75,.45,-.55)],.03),'dk')
for s,y,z in((-1,.62,-.2),(1,.5,-.3)):
    W=[(s*.66,y+.15*math.cos(a),z+.15*math.sin(a)) for a in[2*pi*i/8 for i in range(8)]];reg(tube('hw',W,.018,4,True),'red',kind=2);reg(poly('hs',[(s*.48,y,z),(s*.66,y,z)],.02),'dk')
cur[0]='k_gun'
c=(0,0,0)
# very long, thin tube with a step at the jacket, two-baffle muzzle brake
reg(lathe('brl',[(-.1,.17),(.9,.16),(1.4,.13),(1.45,.11),(4.6,.095),(5.1,.09)],c,n=14),'b')
mz=lathe('mz',[(5.05,.12),(5.1,.16),(5.45,.16),(5.5,.12)],c,n=12);cut(mz,box('sl',.5,.1,.14,(0,0,5.28),b=0));cut(mz,lathe('bo',[(4.9,.075),(5.7,.075)],c,n=10));reg(mz,'dk',35,2)
reg(box('cradle',.38,.34,1.5,(0,-.02,.25),b=.03,seg=2),'d')
reg(box('breech',.34,.34,.55,(0,0,-.62),b=.04,seg=2),'m');reg(poly('blh',[(.18,.05,-.75),(.3,.12,-.8),(.3,.2,-.9)],.025),'dk')
for y in(.22,-.2):reg(lathe('rc',[(-.4,.07),(-.35,.09),(1.0,.09),(1.05,.06)],(0,y,0),n=10),'m')
for z in(3.1,3.2,3.3):reg(lathe('kl',[(z-.015,.105),(z+.015,.105)],c,n=12),'x',id=22)
cur[0]='k_shd'
# low split shield: centre plate with a barrel notch, angled wings, bottom apron
o=sheet(lambda u,v:((u-.5)*1.6,-.25+.95*v,.06*(2*u-1)**2),8,4,.05,'c');cut(o,box('notch',.34,.36,.4,(0,.35,0),b=0));cut(o,box('win',.18,.12,.4,(-.45,.45,0),b=0));gouge(o,(.4,.1,.03),.09,(1.1,1,.8))
for s in(-1,1):reg(sheet(lambda u,v,s=s:(s*(.8+.5*u),-.25+.85*v-.1*u,.06-.35*u),3,3,.05,'a'),'a')
reg(sheet(lambda u,v:((u-.5)*1.5,-.6+.35*v,.08+.05*v),5,1,.04,'b'),'b')
bolts([((u-.5)*1.4,y,.06*(2*u-1)**2+.035) for u in(.06,.94) for y in(-.15,.55)],.03)
reg(box('st',.04,.35,.02,(.55,.2,.06),b=0),'x');reg(box('st',.04,.35,.02,(.63,.2,.06),b=0),'x')
cur[0]='k_amm'
# long brass rounds in open crates, empty cases scattered
for i,(x,z,ry) in enumerate(((0,0,.05),(.5,.1,-.08))):
    reg(box('cr',.46,.3,1.15,(x,.15,z),(0,ry,0),.02),'w',kind=5,id=140+i)
    for j in range(3):reg(lathe('rd',[(-.5,.06),(.25,.06),(.42,.045),(.55,.012)],(x-.13+j*.13,.32,z),'z',10),'brass' if j!=1 else 'red',id=143+j)
for x,z,a in((-.5,.4,.4),(-.65,-.2,1.3),(.9,-.5,2.1)):reg(lathe('cs',[(-.25,.06),(.25,.06)],(x,.06,z),'x',10),'brass',id=147)
cur[0]='k_opt'
reg(lathe('tel',[(-.25,.05),(-.2,.065),(.25,.065),(.3,.05)],(0,.2,0),n=10),'m');reg(box('bk',.12,.2,.14,(0,.08,0),b=.015),'dk');reg(lathe('lens',[(.29,.045),(.31,.04)],(0,.2,0),n=10),'glass')
# ================= HEAVY CASEMATE DESTROYER (body: ground y=0, front +z) =================
cur[0]='h_hull'
HZ=[(3.6,1.32,.78,.42,2.6),(3.4,1.58,1.0,.4,3.2),(2.8,1.75,1.4,.4,3.6),(-2.8,1.78,1.45,.4,3.8),(-3.5,1.7,1.3,.46,3.2),(-3.62,1.5,1.0,.5,2.6)]
reg(loft('hull',[sect(z,w,t,b,n,N=28) for z,w,t,b,n in HZ]),'a',50)
# fixed casemate: thick sloped plates, flat roof, front face carries the gun ball
CZ=[(2.6,1.15,2.35,1.3,2.4),(2.25,1.38,2.62,1.3,2.6),(-.6,1.42,2.7,1.3,2.6),(-1.5,1.35,2.6,1.3,2.5)]
o=loft('cas',[sect(z,w,t,b,n,N=24) for z,w,t,b,n in CZ]);cut(o,lathe('port',[(2.0,.5),(2.9,.5)],(0,1.85,0),n=18))
for c,r in(((1.1,2.2,1.6),.13),((-1.2,2.0,.4),.12),((.7,2.6,-.9),.11)):gouge(o,c,r)
reg(o,'a',45)
reg(box('roof',2.2,.06,2.4,(0,2.72,.3),b=.02),'b')
for x in(-.55,.55):reg(lathe('hat',[(0,.3),(.04,.32),(.1,.26)],(x,2.72,-.6),'y',14),'m')
reg(box('cv',.4,.16,.12,(.7,2.42,2.38),(-.5,0,0),.02),'d');reg(box('cvg',.3,.05,.03,(.7,2.44,2.44),(-.5,0,0),0),'glass')
for s in(-1,1):
    reg(box('fender',.62,.04,6.9,(s*1.62,1.0,0),b=.01),'b')
    reg(box('bin',.5,.34,1.0,(s*1.62,1.2,-2.4),b=.03,seg=2),'d' if s>0 else 'b')
for i,x in enumerate((-.8,-.35,.1,.55)):reg(box('link',.42,.07,.26,(x,1.12,3.1),(1.0,0,.03*i),.02),'m',id=95+i%2)
reg(poly('cable',[(-1.2,2.0,2.0),(-1.36,1.7,1.0),(-1.36,1.7,-1.0),(-1.2,2.0,-1.6)],.035,n=5),'dk')
for s in(-1,1):reg(tube('hook',[(s*.9,.55,3.55),(s*.9,.62,3.8),(s*.9,.45,3.82),(s*.9,.4,3.6)],.055,7),'m')
reg(box('num',.5,.015,.1,(-.6,2.74,1.1),b=0),'x')
cur[0]='h_eng'
reg(box('deck',2.5,.08,1.9,(0,1.48,-2.55),(-.03,0,0),.02),'b')
for i in range(8):reg(box('gr',2.2,.03,.07,(0,1.54,-1.85-i*.17),(.5,0,0),0),'dk' if i%2 else 'm',id=72+i%2)
for s in(-1,1):
    reg(lathe('stk',[(0,.13),(.9,.12),(.95,.16),(1.05,.16)],(s*1.0,1.5,-3.3),'y',12),'m');reg(box('hs',.36,.8,.05,(s*1.0,1.95,-3.12),b=.01),'c')
reg(lathe('fil',[(-.1,.16),(.12,.16),(.15,.1)],(-.6,1.58,-2.9),'y',12),'brass');reg(tube('pipe',[(-.6,1.6,-2.75),(-.4,1.62,-2.4),(-.1,1.6,-2.2)],.04,6),'copper')
cur[0]='h_trk'
# interleaved small road wheels, front sprocket, rear idler, four return rollers
WY=.38
for i in range(8):
    z=-2.75+i*.78;x=.08 if i%2 else -.08
    reg(lathe('rw',[(-.16,.1),(-.14,.33),(.14,.33),(.16,.1)],(x,WY,z),'x',16),'m',id=24+i%2)
    reg(lathe('hub',[(-.2,.09),(.2,.09)],(x,WY,z),'x',8),'dk',id=11)
reg(lathe('spr',[(-.28,.2),(-.25,.4),(.25,.4),(.28,.2)],(0,.66,3.35),'x',18),'d');ring((.3,.66,3.35),.3,6,.035,'x','dk')
reg(lathe('idl',[(-.26,.2),(-.23,.36),(.23,.36),(.26,.2)],(0,.6,-3.38),'x',16),'m')
for z in(-2.0,-.7,.6,1.9):reg(lathe('ret',[(-.16,.09),(.16,.09)],(0,.98,z),'x',10),'dk',id=12)
path=[]
def arc(cz,cy,r,a0,a1,n):
    for i in range(n):a=a0+(a1-a0)*i/n;path.append((cy+math.sin(a)*r,cz+math.cos(a)*r))
arc(3.35,.66,.46,pi/2,-pi/2+.7,7);path.append((WY-.39,2.7));path.append((WY-.39,-2.75));arc(-3.38,.6,.44,-pi/2-.6,-3*pi/2,7);path.append((1.1,-2.0));path.append((1.1,1.9))
R=[];w=.36
for y,z in path:R.append([(-w,y-.045,z),(w,y-.045,z),(w,y+.045,z),(-w,y+.045,z)])
vs=[P(*p) for r in R for p in r];n=len(R);fs=[]
for i in range(n):
    for j in range(4):a=i*4+j;b=i*4+(j+1)%4;c=((i+1)%n)*4+(j+1)%4;d=((i+1)%n)*4+j;fs.append((a,b,c,d))
reg(fix(mesh('belt',vs,fs)),'dk',40)
for k in range(len(path)):
    y,z=path[k];y2,z2=path[(k+1)%len(path)];L=math.hypot(y2-y,z2-z);m=max(1,int(L/.28))
    for i in range(m):
        t=(i+.5)/m;yy=y+(y2-y)*t;zz=z+(z2-z)*t;ang=math.atan2(y2-y,z2-z)
        if yy>.95 or yy<.1:reg(box('gro',.7,.05,.07,(0,yy+(.06 if yy>.95 else -.06),zz),(ang,0,0),0),'m',id=13)
cur[0]='h_skirt'
# one long bolted plate with a torn rear corner and a hanging spare wheel
reg(sheet(lambda u,v:(.03*math.sin(v*pi),.5+.62*v-(.18*u*u*(1-v) if u>.8 else 0),-3.3+6.6*u),8,3,.045,'c'),'c')
bolts([(.04,1.06,-3.0+i*1.2) for i in range(6)],.03)
reg(lathe('spw',[(-.12,.1),(-.1,.3),(.1,.3),(.12,.1)],(.18,.75,1.6),'x',14),'m');reg(poly('rail',[(0,1.14,-3.4),(0,1.14,3.4)],.03),'dk')
cur[0]='h_mant'
# heavy ball mantlet in a cast collar (local origin at the ball centre)
reg(lathe('ball',[(-.42,.2),(-.35,.42),(-.15,.55),(.1,.56),(.3,.48),(.45,.3),(.5,.2)],(0,0,0),'z',20),'d',50)
reg(lathe('col',[(-.1,.66),(0,.7),(.12,.66),(.16,.58)],(0,0,-.25),'z',20),'b')
reg(lathe('sl',[(.45,.24),(.9,.22),(.95,.18)],(0,0,0),'z',14),'m')
gouge(objs[-3],(.25,.3,.4),.09,(1.2,1,.8))
cur[0]='h_gun'
c=(0,0,0)
reg(lathe('brl',[(.6,.21),(1.6,.19),(1.7,.16),(5.6,.135),(6.2,.13)],c,n=16),'b')
mz=lathe('mz',[(6.15,.17),(6.2,.24),(6.75,.24),(6.8,.18)],c,n=14)
for z in(6.36,6.6):cut(mz,box('sl',.7,.15,.15,(0,0,z),b=0))
cut(mz,lathe('bo',[(6.0,.11),(7.0,.11)],c,n=10));reg(mz,'dk',35,2)
for z in(3.6,3.72,3.84,3.96):reg(lathe('kl',[(z-.015,.15),(z+.015,.15)],c,n=12),'x',id=22)
reg(lathe('ev',[(2.4,.15),(2.5,.19),(3.0,.19),(3.1,.15)],c,n=14),'m')
cur[0]='h_opt'
reg(box('rf',1.4,.18,.24,(0,.16,0),b=.04,seg=2),'m');reg(box('rfh',.3,.2,.3,(0,.0,0),b=.02),'dk')
for s in(-1,1):reg(lathe('eye',[(-.02,.08),(.02,.08)],(s*.7,.16,0),'x',10),'glass')
# ================= SHOULDER MISSILE POD (local: origin on the mount, muzzles +z) =================
cur[0]='s_pod'
# armoured box with a 2x2 tube matrix, hinged front lid swung up, mounting yoke and cable
o=box('shell',.56,.56,1.2,(0,0,0),b=.05,seg=2);cut(o,box('mouth',.44,.44,.3,(0,0,.6),b=0));reg(o,'a',40)
for x in(-.11,.11):
    for y in(-.11,.11):reg(lathe('tb',[(.3,.09),(.5,.09)],(x,y,0),n=10),'dk',id=150);reg(lathe('hd',[(.36,.06),(.46,.06),(.52,.01)],(x,y,0),n=8),'red' if x*y>0 else 'brass',id=151)
reg(sheet(lambda u,v:((u-.5)*.56,.3+.05*v,.6+.28*v),3,2,.03,'c'),'c')
reg(box('yoke',.2,.22,.36,(0,-.36,-.1),b=.02),'m');reg(box('rail',.04,.06,1.0,(.29,.05,0),b=0),'x')
reg(tube('cab',[(-.2,-.28,-.6),(-.26,-.4,-.4),(-.15,-.45,-.15)],.03,4),'dk')
for z in(-.4,0,.35):reg(box('band',.6,.6,.05,(0,0,z),b=.015),'m',id=152)
# ================= PLAYER BACK LAUNCHER (local: origin on the mount, muzzles +z) =================
cur[0]='p_msl'
# slim three-cell launcher with a rounded spine cover, blast shield at the rear, brass caps
o=loft('cell',[sect(z,.24,.3,-.3,3.0,N=18) for z in(-.5,-.42,.42,.5)]);reg(o,'a',45)
for y in(-.17,0,.17):reg(lathe('tb',[(.44,.07),(.52,.07)],(0,y,0),n=10),'dk',id=160);reg(lathe('cap',[(.5,.05),(.54,.035)],(0,y,0),n=8),'brass',id=161)
reg(sheet(lambda u,v:((u-.5)*.5,.3+.04*math.sin(u*pi),-.48+.9*v),4,2,.03,'c'),'c')
reg(box('blast',.5,.62,.04,(0,0,-.54),b=.01),'m');reg(box('mt',.16,.18,.3,(0,-.36,0),b=.02),'dk')
for z in(-.25,.25):reg(box('band',.52,.64,.04,(0,0,z),b=.01),'m',id=162)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
