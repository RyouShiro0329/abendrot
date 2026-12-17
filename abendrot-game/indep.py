# 拆掉共用：坦克專用砲塔與主砲（t_tur、t_gun、t_opt、t_mg）、榴彈砲測距儀（a_opt）、送葬者專用車體與腿（u_*）。
# 執行：python indep.py（在 quad.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
def oct_ring(z,w,top,bot,ch=.28,cx=0):   # chamfered rectangle section (welded slab look)
    c=ch*min(w,(top-bot)/2);return [(cx+x,y,z) for x,y in((-w+c,bot),(w-c,bot),(w,bot+c),(w,top-c),(w-c,top),(-w+c,top),(-w,top-c),(-w,bot+c))]
# ================= TANK TURRET (local: on the turret ring, gun trunnion at (0,.55,.85)) =================
cur[0]='t_tur'
# low faceted welded turret, wide at the cheeks, long bustle with a stowage basket
R=[oct_ring(z,w,t,.08,.35) for z,w,t in((1.15,.7,.62),(.95,1.0,.92),(.3,1.08,1.02),(-.6,1.02,1.0),(-1.2,.86,.92),(-1.6,.7,.8))]
o=loft('tt',R);cut(o,box('gap',.9,.6,.6,(0,.55,1.2),b=0))
for c,r in(((.9,.7,.5),.1),((-.7,.85,-.5),.09)):gouge(o,c,r)
reg(o,'a',30)
reg(lathe('ring',[(-.02,1.0),(.06,1.04),(.1,.98)],(0,0,0),'y',24),'m')
reg(lathe('cup',[(0,.3),(.22,.3),(.24,.26),(.3,.24)],(.42,.98,-.3),'y',16),'c');
for i in range(6):a=i*pi/3;reg(box('vb',.09,.07,.04,(.42+math.sin(a)*.29,1.12,-.3+math.cos(a)*.29),(0,a,0),0),'glass',id=60)
reg(box('lh',.5,.05,.5,(-.42,1.04,-.4),(0,.1,0),.02),'b');reg(tube('lhh',[(-.6,1.06,-.4),(-.6,1.12,-.4),(-.24,1.12,-.4),(-.24,1.06,-.4)],.018,4),'dk')
# basket on the bustle with a tarp roll and track links hung on the sides
for x in(-.75,.75):reg(poly('bp',[(x,.9,-1.6),(x,.9,-2.15),(x,1.25,-2.15)],.025),'dk',id=61)
reg(poly('bt',[(-.75,1.25,-2.15),(.75,1.25,-2.15)],.025),'dk',id=61);reg(poly('bb',[(-.75,.9,-2.15),(.75,.9,-2.15)],.025),'dk',id=61)
reg(box('tarp',1.3,.28,.36,(0,1.05,-1.9),b=.12,seg=3),'canvas',60)
for s in(-1,1):
    for z in(-.2,.15):reg(box('lk',.06,.24,.32,(s*1.1,.6,z),(0,0,s*.1),.015),'m',id=62)
    for i in range(3):reg(lathe('sd',[(0,.06),(.24,.06)],(s*.98,.78+i*.09,.65),'z',8),'dk',id=63)
reg(lathe('antb',[(0,.07),(.08,.07),(.1,.04)],(-.6,.98,-1.1),'y',8),'m');reg(poly('ant',[(-.6,1.05,-1.1),(-.66,2.0,-1.2),(-.8,2.9,-1.35)],.018),'dk')
cur[0]='t_gun'
c=(0,0,0)
# blocky cast mantlet, thick tube with bore evacuator, single-baffle brake (muzzle at z=3.35)
reg(box('mant',1.05,.62,.46,(0,0,.22),b=.08,seg=3,taper=.9),'b',45)
reg(lathe('tr',[(-.55,.2),(.55,.2)],(0,0,0),'x',14),'d')
reg(lathe('brl',[(.4,.18),(1.0,.16),(3.05,.13),(3.1,.12)],c,n=14),'m')
reg(lathe('ev',[(1.5,.13),(1.6,.18),(2.05,.18),(2.15,.13)],c,n=14),'d')
mz=lathe('mz',[(3.05,.16),(3.1,.2),(3.35,.2),(3.4,.15)],c,n=12);cut(mz,box('sl',.5,.12,.14,(0,0,3.22),b=0));cut(mz,lathe('bo',[(2.9,.08),(3.6,.08)],c,n=10));reg(mz,'dk',35,2)
for z in(2.5,2.6):reg(lathe('kl',[(z-.015,.14),(z+.015,.14)],c,n=12),'x',id=64)
reg(box('cg',.12,.12,.4,(.32,.2,.25),b=.02),'dk')
cur[0]='t_opt'
reg(box('hood',.36,.24,.32,(0,.2,0),b=.03,seg=2),'d');reg(box('win',.26,.08,.04,(0,.22,.17),b=0),'glass');reg(box('lid',.4,.04,.2,(0,.34,.12),(-.3,0,0),.01),'dk')
cur[0]='t_mg'
reg(lathe('ball',[(-.2,.1),(-.12,.22),(0,.25),(.12,.22),(.18,.12)],(0,0,0),'z',16),'b')
reg(lathe('ring',[(-.04,.3),(.04,.3)],(0,0,-.05),'z',16),'m')
reg(lathe('jk',[(.15,.06),(.6,.06),(.62,.04),(.8,.035)],c,n=10),'dk')
for z in(.25,.35,.45):reg(lathe('h',[(z-.01,.075),(z+.01,.075)],c,n=10),'m',id=65)
# ================= HOWITZER RANGEFINDER (local: on the ground) =================
cur[0]='a_opt'
for i in range(3):a=i*2*pi/3+.5;reg(poly('leg',[(0,.75,0),(math.sin(a)*.45,0,math.cos(a)*.45)],.022),'w',kind=6,id=66)
reg(lathe('hd',[(.7,.06),(.8,.08),(.86,.06)],(0,0,0),'y',10),'m')
reg(lathe('tube',[(-.62,.055),(-.58,.07),(.58,.07),(.62,.055)],(0,.95,0),'x',12),'d')
for s in(-1,1):reg(lathe('end',[(-.06,.09),(.06,.09)],(s*.62,.95,0),'x',12),'m');reg(lathe('ln',[(.0,.05),(.03,.05)],(s*.62,.95,.08),'z',10),'glass')
reg(box('ey',.18,.1,.12,(0,.95,-.12),b=.02),'dk');reg(box('case',.4,.2,.14,(.35,.1,.3),(0,.4,0),.02),'w',kind=5)
# ================= UNDERTAKER CHASSIS (body space: hips at (+-1.55,-.1,+-1.5), turret ring at (0,.72,.15)) =================
cur[0]='u_hull'
# angular welded hull: flat deck, sharp chines, steep glacis; reload rack on the rear deck
R=[oct_ring(z,w,t,b,.3) for z,w,t,b in((2.55,.7,.12,-.3),(2.2,1.2,.5,-.5),(1.6,1.45,.68,-.62),(-1.4,1.45,.68,-.62),(-2.0,1.3,.6,-.52),(-2.2,1.0,.45,-.4))]
o=loft('uh',R)
for c,r in(((1.0,.4,1.8),.14),((-1.45,.1,-.7),.13),((.6,.7,-1.4),.1)):gouge(o,c,r)
reg(o,'a',30)
reg(box('belly',1.6,.3,3.4,(0,-.7,0),b=.05),'d')
for s in(-1,1):
    for z in(-1.5,1.5):
        reg(box('hipb',.5,.7,.9,(s*1.4,-.12,z),b=.06,seg=2),'b');reg(lathe('hipc',[(-.06,.32),(.06,.32)],(s*1.68,-.12,z),'x',14),'m');bolts([(s*1.66,-.12+.22*math.cos(a),z+.22*math.sin(a)) for a in(0,2.1,4.2)],.04)
    reg(box('bin',.36,.34,1.1,(s*1.28,.84,.3),b=.03,seg=2),'d' if s>0 else 'b');reg(box('binl',.38,.04,1.12,(s*1.28,1.02,.3),b=.01),'dk')
    reg(box('step',.3,.05,.25,(s*1.5,.35,2.0),b=.01),'m')
# reload rack: frame with four spare rockets
for x in(-.55,.55):reg(poly('rf',[(x,.68,-1.25),(x,1.05,-1.3),(x,1.05,-2.0),(x,.68,-2.05)],.03),'dk',id=67)
for i in range(4):reg(lathe('rk',[(-.4,.07),(.25,.07),(.38,.05),(.46,.01)],(-.36+i*.24,.95,-1.62),'z',10),'red' if i%2 else 'brass',id=68)
reg(box('dhatch',.6,.05,.55,(-.55,.7,1.35),b=.02),'b');reg(box('dv',.5,.12,.08,(-.55,.62,2.05),(-.6,0,0),.02),'dk');reg(box('dvg',.4,.04,.03,(-.55,.64,2.1),(-.6,0,0),0),'glass')
for s in(-1,1):reg(lathe('lamp',[(-.12,.06),(-.08,.12),(.06,.12)],(s*.9,.45,2.35),'z',12),'d');reg(lathe('ln',[(.05,.1),(.08,.09)],(s*.9,.45,2.35),'z',12),'glass' if s>0 else 'dk')
reg(box('num',.4,.015,.1,(.6,.7,.8),b=0),'x')
cur[0]='u_eng'
# diesel pack: louvred box, two air cleaners, single muffler and stack on the right (local origin (0,.55,-1.85))
reg(box('pack',1.9,.75,1.2,(0,.12,-.3),b=.05,seg=2),'b')
for i in range(7):reg(box('lv',1.6,.03,.08,(0,.52,-.75+i*.15),(.4,0,0),0),'dk' if i%2 else 'm',id=69)
for x in(-.55,-.15):reg(lathe('ac',[(0,.17),(.3,.17),(.34,.12)],(x,.5,.15),'y',12),'d');reg(lathe('acl',[(.3,.19),(.36,.19)],(x,.5,.15),'y',12),'m',id=70)
reg(lathe('muf',[(-.35,.12),(-.3,.18),(.3,.18),(.35,.12)],(.75,.55,-.45),'z',12),'m');reg(tube('st',[(.75,.6,-.75),(.75,.9,-.8),(.75,1.35,-.45)],.08,8),'dk');reg(box('hs',.06,.5,.5,(.88,.7,-.45),b=.01),'c')
reg(box('rad',1.5,.5,.06,(0,.05,-.92),b=.01),'dk');reg(box('jerry',.18,.46,.34,(-.8,.5,-.6),b=.03,seg=2),'d')
cur[0]='u_mg'
reg(box('mant',.42,.36,.3,(0,0,0),b=.05,seg=2,taper=.85),'b');reg(lathe('jk',[(.12,.06),(.55,.06),(.58,.045),(.8,.04)],(0,0,0),n=10),'dk')
cur[0]='u_plF'
reg(sheet(lambda u,v:((u-.5)*1.9,-.38+.76*v,.0),6,3,.1,'c'),'c');reg(sheet(lambda u,v:((u-.5)*1.5,-.3+.5*v,.14),5,2,.05,'b'),'b')
bolts([((u-.5)*1.7,y,.1) for u in(0,.33,.66,1) for y in(-.3,.3)],.04)
for x in(-.6,0,.6):reg(box('sp',.08,.4,.14,(x,-.05,.07),b=.01),'m',id=71)
for s,k in((1,'u_plL'),(-1,'u_plR')):
    cur[0]=k
    # slat armour cage: horizontal flat bars on posts, standing off the hull side
    for i in range(6):reg(box('slat',.04,.08,2.1,(s*.02,-.45+i*.18,0),b=0),'c' if i%2 else 'a',id=72+i%2)
    for z in(-1.0,-.35,.35,1.0):reg(box('post',.05,1.05,.06,(s*.0,0,z),b=0),'dk',id=74);reg(box('arm',.3,.06,.06,(-s*.15,.35,z),b=0),'m',id=75)
cur[0]='u_up'
reg(lathe('hp',[(-.34,.2),(-.28,.32),(.28,.32),(.34,.2)],ax='x',n=12),'m')
o=legloft([(-.1,.22,.25,-.25),(-.4,.27,.28,-.28),(-1.0,.25,.24,-.26),(-1.38,.19,.2,-.2)],N=12,n=1.5);reg(o,'b',30)
reg(tube('spring',[(.32,-.2+.08*math.sin(i*1.2),.0+.12*math.cos(i*1.2)) if False else (.33,-.2-i*.09,.12*math.sin(i*1.6)) for i in range(12)],.03,4),'x',kind=2)
piston((.33,-.15,0),(.3,-1.25,0),.06,'d');reg(box('pl',.08,.7,.4,(-.27,-.6,0),b=.015),'c')
cur[0]='u_lo'
reg(lathe('kn',[(-.36,.18),(-.3,.3),(.3,.3),(.36,.18)],ax='x',n=12),'m')
o=legloft([(-.1,.21,.22,-.24),(-.5,.25,.24,-.3),(-1.1,.2,.2,-.24),(-1.6,.16,.16,-.17),(-1.9,.15,.15,-.15)],N=12,n=1.5);reg(o,'d',30)
reg(box('slv',.36,.5,.38,(0,-1.35,0),b=.03),'m');piston((0,-.3,-.34),(0,-1.75,-.2),.07,'b')
cur[0]='u_ft'
# flat paddle with four short spiked toes
reg(box('pad',.8,.14,.8,(0,.07,0),b=.04,seg=2,taper=.85),'m');reg(lathe('ank',[(.12,.18),(.4,.15)],ax='y',n=10),'dk')
for i in range(4):
    a=i*pi/2+pi/4;reg(box('toe',.2,.12,.42,(math.sin(a)*.5,.06,math.cos(a)*.5),(0,a,0),.02),'d',id=76);reg(poly('spk',[(math.sin(a)*.7,.05,math.cos(a)*.7),(math.sin(a)*.74,-.08,math.cos(a)*.74)],.025),'dk',id=77)
cur[0]='u_sh'
reg(sheet(lambda u,v:((u-.5)*1.1,-.78+1.56*v,-.12*abs(2*u-1)),4,4,.08,'a'),'a')
for y in(-.5,0,.5):reg(box('bar',1.0,.07,.06,(0,y,.06),b=.01),'b',id=78)
reg(box('st',.36,.1,.02,(.2,.25,.1),b=0),'x')
for y in(.3,-.3):reg(box('arm',.14,.12,.4,(0,y,-.22),b=.02),'m')
cur[0]='u_opt'
reg(lathe('mast',[(-.05,.13),(.05,.12),(.3,.09)],n=10),'m');reg(box('hd',.46,.22,.3,(0,.42,0),b=.03,seg=2),'d')
for s in(-1,1):reg(lathe('ear',[(-.05,.07),(.05,.07)],(s*.28,.42,0),'x',10),'m');reg(lathe('ln',[(.0,.05),(.03,.05)],(s*.28,.42,.1),'z',8),'red')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
