# 送葬者（火箭型）專用零件：低矮砲塔 u_tur、火箭莢艙 u_pod。車體、腿沿用掘墓者的 e_*。
# 執行：python undertaker.py（需先跑過 mechs.py 產生 bl.js；本檔把新零件加進 bl.js）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
# ---------- turret: low oval casting, cradle cheeks, rear reload rack ----------
cur[0]='u_tur'
# (z, half width, top, bottom, squareness)
TZ=[(-1.55,.55,.42,.1,2.4),(-1.45,.78,.55,.08,2.8),(-1.0,.95,.66,.06,3.2),(-.2,1.0,.7,.06,3.4),(.45,.95,.66,.06,3.2),(.9,.8,.56,.08,2.8),(1.12,.56,.42,.1,2.5),(1.2,.3,.3,.14,2.2)]
o=loft('cast',[sect(z,w,t,b,n,N=30) for z,w,t,b,n in TZ])
for c,r in(((.6,.62,.5),.12),((-.75,.5,-.3),.11),((.3,.66,-1.1),.1)):gouge(o,c,r)
reg(o,'a',50)
reg(lathe('ring',[(-.06,1.0),(.0,1.06),(.08,1.06),(.12,.96)],(0,0,-.1),'y',28),'m')
for j in range(18):a=2*pi*j/18;reg(lathe('rb',[(.07,.035),(.11,.035)],(math.sin(a)*1.0,0,math.cos(a)*1.0-.1),'y',6),'dk',id=5)
# cradle cheeks carrying the pod trunnions (arm pivot sits at y .55, z .85 in turret space)
for s in(-1,1):
    reg(loft('cheek',[sect(z,.13,t,.2,3,cx=s*.66,N=14) for z,t in((.35,.62),(.55,.86),(.95,.9),(1.2,.72))]),'b',45)
    reg(lathe('boss',[(-.1,.18),(-.06,.22),(.06,.22),(.1,.16)],(s*.8,.55,.85),'x',16),'m');ring((s*.9,.55,.85),.17,6,.028,'x','dk')
    reg(tube('feed',[(s*.55,.7,.2),(s*.72,.82,.45),(s*.86,.72,.7)],.04,6),'copper')
reg(lathe('shaft',[(-.82,.09),(.82,.09)],(0,.55,.85),'x',10),'dk')
# low commander dome off-centre, hatch, ventilator
cx,cz=.38,-.55
reg(lathe('dome',[(0,.36),(.08,.35),(.16,.28),(.22,.14),(.24,.02)],(cx,.66,cz),'y',16),'c')
for j in range(5):a=2*pi*j/5+.3;reg(box('vp',.13,.07,.08,(cx+math.sin(a)*.3,.78,cz+math.cos(a)*.3),(0,a,0),.012),'d',id=40+j*9);reg(box('vg',.09,.035,.03,(cx+math.sin(a)*.345,.785,cz+math.cos(a)*.345),(0,a,0),0),'red',id=41+j*9)
reg(box('hatch',.5,.05,.5,(-.4,.71,-.5),(0,.08,0),.022,2),'b');reg(tube('hh',[(-.52,.73,-.45),(-.5,.8,-.45),(-.3,.8,-.45),(-.28,.73,-.45)],.02,5),'dk')
reg(lathe('vent',[(0,.15),(.05,.17),(.1,.15),(.13,.07)],(0,.68,.15),'y',12),'c')
# rear reload rack: crate with brass rocket noses showing, rolled canvas, jerrycan
rk=[(-.85,.34,-1.4),(-.85,.34,-2.0),(.85,.34,-2.0),(.85,.34,-1.4)]
for y in(.34,.66):reg(poly('rack',[(x,y,z) for x,_,z in rk],.026),'dk',id=30)
for x,z in((-.85,-1.7),(-.85,-2.0),(0,-2.0),(.85,-2.0),(.85,-1.7)):reg(poly('rv',[(x,.34,z),(x,.66,z)],.024),'dk',id=30)
reg(box('crate',.95,.32,.5,(-.3,.52,-1.72),(0,.03,0),.025),'w',kind=5);reg(box('lid',.97,.04,.18,(-.3,.7,-1.88),(-.5,.03,0),.012),'w',kind=5)
for i in range(4):reg(lathe('nose',[(-.05,.075),(.08,.07),(.16,.04),(.2,.01)],(-.66+i*.24,.7,-1.68),'y',8),'brass',id=110+i)
reg(box('stn',.6,.05,.02,(-.3,.52,-1.465),b=0),'x')
def roll(L,r,c,key,yaw=0):
    R=[]
    for i in range(9):
        t=i/8-.5;k=r*(1-.13*(i in(2,6))+.05*math.sin(i*2.3))*(.5 if i in(0,8) else 1);g=[]
        for j in range(12):
            a=2*pi*j/12;q=k*(1+.07*math.sin(a*3+i));x=t*L;y=math.sin(a)*q*.92;z=math.cos(a)*q;g.append((c[0]+x*math.cos(yaw)+z*math.sin(yaw),c[1]+y,c[2]-x*math.sin(yaw)+z*math.cos(yaw)))
        R.append(g)
    reg(loft('roll',R),key,60)
    for t in(-.25,.25):reg(tube('strap',[(c[0]+t*L*math.cos(yaw)+math.cos(a)*r*.96*math.sin(yaw),c[1]+math.sin(a)*r*.93,c[2]-t*L*math.sin(yaw)+math.cos(a)*r*.96*math.cos(yaw)) for a in[2*pi*j/8 for j in range(8)]],.022,4,True,1),'dk')
roll(1.3,.16,(0,.82,-1.42),'canvas')
reg(box('jerry',.18,.46,.34,(.6,.6,-1.75),(0,0,0),.035,2),'d',id=140);reg(tube('jh',[(.6,.83,-1.85),(.6,.9,-1.83),(.6,.9,-1.67),(.6,.83,-1.65)],.02,5),'dk')
# whip antenna with spring base, armoured lamp
reg(lathe('antb',[(0,.08),(.07,.08),(.09,.05),(.2,.045)],(-.7,.5,-1.1),'y',10),'m');reg(poly('ant',[(-.7,.7,-1.1),(-.74,1.6,-1.16),(-.86,2.7,-1.3)],.02),'dk')
L=(-.62,.5,.95);reg(lathe('lamp',[(-.14,.06),(-.1,.12),(.06,.14),(.08,.14)],L,'z',12),'d');reg(lathe('lens',[(.05,.11),(.095,.1)],L,'z',12),'glass')
for z in(.1,-.15):reg(box('num',.5,.015,.1,(-.2,.705,z),(0,0,0),0),'x')
# ---------- rocket pod (one mesh for both sides; local origin on the trunnion) ----------
cur[0]='u_pod'
PZ=[(-.95,.24,.3,-.26,2.6),(-.88,.3,.37,-.33,3.2),(.7,.32,.4,-.35,3.6),(1.0,.32,.4,-.35,3.6),(1.06,.29,.36,-.31,3)]
o=loft('pod',[sect(z,w,t,b,n,N=24) for z,w,t,b,n in PZ])
for (x,y),i in zip([(x,y) for y in(.2,-.15) for x in(-.17,0,.17)],range(6)):
    cut(o,lathe('bore',[(.8,.085),(1.2,.085)],(x,y,0),'z',10))
gouge(o,(.3,.4,.2),.1,(1.3,.8,1));gouge(o,(-.32,-.1,-.4),.09,(.8,1,1.2))
reg(o,'a',50)
for i,(x,y) in enumerate([(x,y) for y in(.2,-.15) for x in(-.17,0,.17)]):
    if i!=4:reg(lathe('rk',[(.72,.07),(.86,.07),(.95,.045),(.99,.012)],(x,y,0),'z',8),'brass' if i%2==0 else 'red',kind=9,id=150+i)
    reg(lathe('lip',[(1.02,.09),(1.02,.105),(1.07,.105),(1.07,.09)],(x,y,0),'z',10),'dk',id=160)
for z in(-.5,.15,.75):reg(loft('band',[sect(zz,.335,.415,-.365,3.4,N=20) for zz in(z-.04,z+.04)]),'m',id=170)
# rear blast cover, hanging slightly open
reg(sheet(lambda u,v:((u-.5)*.56,.32-.62*v,-.98-.12*v*v),5,4,.03,'b'),'b')
for x in(-.2,.2):reg(lathe('hg',[(-.04,.035),(.04,.035)],(x,.33,-.98),'x',6),'m',id=171)
# canvas cover rolled on top, lifting eye, stencil stripes, side rib
roll(.62,.09,(0,.47,-.15),'canvas')
reg(tube('eye',[(0,.4,.45),(0,.5,.48),(0,.5,.62),(0,.4,.65)],.025,5),'m')
reg(box('st',.03,.08,.5,(.335,.1,.3),b=0),'x');reg(box('st',.03,.08,.5,(-.335,.1,.3),b=0),'x')
reg(poly('rib',[(.33,-.3,-.85),(.34,-.36,0),(.33,-.3,.85)],.03),'dk',id=172);reg(poly('rib',[(-.33,-.3,-.85),(-.34,-.36,0),(-.33,-.3,.85)],.03),'dk',id=172)
reg(tube('cab',[(0,-.35,-.6),(0,-.45,-.3),(0,-.38,.1)],.035,6),'copper')
bolts([(x,.41,z) for x in(-.22,.22) for z in(-.75,.6)],.032)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
