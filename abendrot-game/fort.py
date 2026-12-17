# 機槍碉堡：g_hull（混凝土碉堡＋沙包），g_mg（重機槍、防盾、彈藥箱）。槍口朝 +z。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='g_hull'
# octagonal concrete casting, slightly battered walls, thick roof slab with chamfer
R=[]
for y,r in((0,2.0),(.15,2.0),(1.25,1.82),(1.3,1.95),(1.62,1.95),(1.75,1.7)):
    R.append([(math.sin(2*pi*(j+.5)/8)*r,y,math.cos(2*pi*(j+.5)/8)*r) for j in range(8)])
o=loft('pill',R)
cut(o,box('slot',1.7,.36,1.4,(0,.95,1.7),b=0))                     # embrasure
for c,r in(((1.2,1.2,1.3),.2),((-1.5,.5,.6),.16),((.6,1.5,-1.6),.18),((-1.0,1.7,1.0),.15)):gouge(o,c,r)
reg(bev(o,.04,1,40),'c',40)
reg(box('lip',1.9,.1,.2,(0,1.17,1.72),b=.02),'d')
for x in(-.7,.7):reg(poly('reb',[(x,1.15,1.78),(x+.08,1.05,1.9),(x+.02,.98,1.95)],.018),'m')   # bent rebar in a chipped edge
# sandbag skirt around the front half
for i in range(13):
    a=-1.7+i*.283;r=2.35
    for k in range(2):reg(box('bag',.62,.26,.36,(math.sin(a+k*.14)*r,.14+k*.25,math.cos(a+k*.14)*r),(0,a+k*.14,0),.09,2),['canvas','w','canvas'][(i+k)%3],id=60+(i+k)%3)
# rear steel door, vent pipe, camouflage net draped on the roof
reg(box('door',.8,1.1,.08,(0,.6,-1.92),b=.02),'m');reg(box('dh',.1,.06,.12,(.25,.6,-1.98),b=.01),'dk')
reg(lathe('vent',[(0,.09),(.5,.09),(.55,.13),(.62,.13)],(-.8,1.75,-.6),'y',8),'m')
reg(sheet(lambda u,v:((u-.5)*3.2,1.8+.12*math.sin(u*7)*math.cos(v*5)+.04,(v-.5)*3.0-.2),10,10,.03,'canvas',b=0,sm=60),'canvas',60)
for x,z in((-1.2,.8),(1.0,-.6),(.2,1.1),(-.4,-1.2)):ico((x,1.92,z),.18,'d',1,id=70,sc=(1.4,.5,1.2))
reg(box('num',.6,.015,.12,(.5,1.76,.4),b=0),'x')
cur[0]='g_mg'
# pintle, cradle, receiver, finned barrel, shield, ammo box with belt (local origin on the pintle head)
reg(lathe('pin',[(-.6,.07),(-.05,.06),(0,.1),(.06,.1)],ax='y',n=10),'m')
reg(box('rec',.22,.22,.75,(0,.12,.05),b=.025,seg=2),'d');reg(box('cov',.2,.05,.5,(0,.25,.08),b=.015),'b')
reg(lathe('brl',[(.4,.06),(1.45,.05)],(0,.12,0),n=10),'m');reg(lathe('jk',[(.42,.08),(.9,.08)],(0,.12,0),n=12),'dk')
for z in(.48,.58,.68,.78,.88):reg(lathe('fin',[(z-.015,.1),(z+.015,.1)],(0,.12,0),n=12),'m',id=31)
reg(lathe('fh',[(1.4,.07),(1.55,.075),(1.58,.05)],(0,.12,0),n=10),'dk')
reg(poly('grip',[(-.08,.05,-.35),(-.1,.0,-.45)],.03),'dk');reg(poly('grip',[(.08,.05,-.35),(.1,.0,-.45)],.03),'dk')
reg(sheet(lambda u,v:((u-.5)*.9,-.2+.6*v,.45+.06*(2*u-1)**2),6,3,.03,'b'),'b');reg(box('slit',.16,.1,.05,(0,.2,.48),b=0),'dk')
reg(box('can',.24,.2,.38,(.26,-.02,.0),b=.02),'d');reg(box('canl',.26,.03,.4,(.26,.09,.0),b=.01),'dk')
for i in range(5):t=i/4;reg(box('belt',.05,.05,.03,(.24-.2*t,.1+.06*math.sin(t*pi),.05+.02*t),(0,0,.5),0),'brass',id=40+i%2)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
