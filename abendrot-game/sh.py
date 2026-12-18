# 獨立新模型（示範）：Scheiterhaufen 火葬堆（sh_*），等級一中型近戰（樹籬區、村莊）
# 底子：接管的三號噴火戰車：主砲換成火焰噴射管。AI 改造：車內燃料只夠幾次噴射，
# 所以後面拖一台裝甲燃料拖車（泵浦與軟管接到砲塔），噴得更久；噴射管口有點火器。專門越過樹籬噴你。
# 動力：車尾引擎甲板、排氣管。【弱點】燃料拖車：打穿就整台著火。
# 座標：x 左、y 上、z 前。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
def pill(z0,z1,r0,r1,yc,N=26):
    R=[]
    for i in range(N):
        a=2*pi*i/N;c=math.cos(a)
        R.append(((z1+c*r1) if c>=0 else (z0+c*r0),yc+math.sin(a)*(r1 if c>=0 else r0)))
    return R
def belt(x,w,pr):reg(loft('belt',[[(x+dx,y,z) for z,y in pr] for dx in(-w/2,w/2)]),'dk')
def save():
    bpy.context.view_layer.update()
    for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
    out=bake()
    d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
    print({k:len(v) for k,v in out.items()})
random.seed(6)
cur[0]='sh_hull'
reg(loft('hull',[sect(z,w,t,.42,n=5) for z,w,t in((-2.5,1.0,1.6),(-2.3,1.05,1.75),(1.9,1.05,1.75),(2.4,1.0,1.15))]),'a')
reg(box('deck',2.95,.12,4.6,(0,1.78,-.1),b=.03),'b')
reg(box('front',2.0,.55,.12,(0,1.95,1.7),(.3,0,0),b=.03),'b')
reg(box('vis',.4,.12,.1,(.6,2.05,1.78),b=.02),'d');reg(lathe('vg',[(.05,.06),(.08,.05)],(.6,2.05,1.83),'z',10),'red',kind=3)
for i in range(5):reg(box('gr',1.6,.03,.08,(0,1.86,-1.3-i*.18),b=0),'dk',id=141)
reg(lathe('muf',[(-.6,.14),(.6,.14)],(0,1.3,-2.6),'x',12),'m')
reg(lathe('ex',[(1.4,.06),(2.0,.06)],(-.55,0,-2.65),'y',8),'m')
reg(box('hitch',.3,.2,.5,(0,.9,-2.75),b=.02),'m')
reg(tube('hose',[(.3,1.0,-2.7),(.6,1.9,-2.2),(.5,2.3,-1.2)],.07,6),'dk')    # 燃料軟管
cur[0]='sh_trk'
for s in(-1,1):
    belt(s*1.32,.45,pill(-2.2,2.0,.4,.45,.5))
    for z in(-1.6,-.95,-.3,.35,1.0,1.65):reg(lathe('rw',[(-.08,.35),(.08,.36),(.1,.15)],(s*1.58,.4,z),'x',14),'m',id=142)
cur[0]='sh_tur'
reg(loft('tur',[sect(y,w,t,-.9,n=5,ax='y') for y,w,t in((0,.95,.85),(.7,.85,.7),(.8,.78,.65))]),'a')
reg(lathe('cup',[(0,.3),(.3,.27),(.33,.2)],(0,.8,-.45),'y',14),'b')
reg(lathe('eye',[(-.1,.13),(.08,.15)],(0,1.2,-.4),'z',14),'d');reg(lathe('eg',[(.06,.1),(.1,.08)],(0,1.2,-.38),'z',12),'red',kind=3)
reg(box('pump',.6,.45,.6,(0,.35,-1.05),b=.04),'d')
cur[0]='sh_fl'     # 原點＝防盾
reg(box('mt',.6,.5,.3,(0,0,.1),b=.05),'b')
reg(lathe('fl',[(0,.16),(.4,.15),(2.2,.12),(2.3,.15),(2.5,.15)],(0,0,.2),'z',14),'m')   # 粗噴射管
reg(lathe('ign',[(0,.05),(.4,.05)],(0,.2,2.2),'z',8),'copper')
reg(lathe('ig2',[(0,.08),(.1,.06)],(0,.2,2.6),'z',8),'red',kind=3)
cur[0]='sh_trl'    # 拖車（原點＝拖鉤）
reg(box('bar',.12,.12,1.2,(0,0,-.6),b=.01),'m')
reg(loft('tank',[sect(z,w,t,-.4,n=2.6) for z,w,t in((-1.2,.6,.6),(-1.0,.8,.85),(-3.4,.8,.85),(-3.6,.6,.6))]),'a')
for s in(-1,1):
    reg(lathe('tw',[(-.12,.4),(.12,.4)],(s*1.05,-.5,-2.3),'x',14),'dk')
    reg(box('mud',.3,.05,1.0,(s*1.05,-.05,-2.3),b=.01),'b')
reg(lathe('cap',[(0,.15),(.12,.15)],(0,.9,-2.0),'y',12),'brass')
reg(box('pp',.5,.35,.4,(0,.95,-1.35),b=.03),'d')
reg(box('warn',.6,.3,.03,(0,.25,-3.63),b=0),'red',kind=3)
save()
