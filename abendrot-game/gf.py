# 獨立新模型（示範）：Gruft 墓穴（gf_*），等級一重型反戰車（機場開闊地遠距狙擊）
# 底子：接管的象式重驅逐戰車（保時捷汽油電力傳動：兩具引擎各帶一台發電機，電動馬達驅動履帶）。
# 原本就是「引擎發電、馬達開車」，AI 只要接上電腦就能控制，非常適合接管。後方戰鬥室加自動推彈、紅鏡測距儀。
# 動力：車身中段引擎與發電機甲板（散熱格柵、排氣管）＝弱點；車尾兩具電動馬達。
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
random.seed(71)
cur[0]='gf_hull'
reg(loft('hull',[sect(z,w,t,.5,n=5) for z,w,t in((-3.1,1.05,1.7),(-2.9,1.1,1.85),(2.5,1.1,1.85),(3.0,1.05,1.3),(3.15,1.0,.8))]),'a')
reg(box('deck',3.3,.14,6.1,(0,1.88,-.05),b=.04),'b')
reg(box('glac',3.2,.9,.16,(0,1.45,2.95),(.25,0,0),b=.03),'b')
reg(box('add',2.8,.55,.12,(0,1.6,3.05),(.25,0,0),b=.02),'d')               # 加掛 100 公釐正面裝甲（螺栓固定）
bolts([(-1.2+i*.3,1.82,2.98) for i in range(9)]+[(-1.2+i*.3,1.38,3.1) for i in range(9)],.05)
reg(box('vis',.4,.15,.12,(.8,1.95,2.6),b=.02),'d');reg(lathe('vg',[(.06,.07),(.09,.06)],(.8,1.95,2.68),'z',10),'red',kind=3)
for s in(-1,1):reg(box('fen',.45,.05,6.2,(s*1.55,1.9,0),b=.01),'b')
cur[0]='gf_gen'   # 中段引擎＋發電機甲板（弱點）
for s in(-1,1):
    reg(box('hatch',1.2,.18,2.0,(s*.65,1.98,1.15),b=.03),'b')
    for i in range(7):reg(box('g',.9,.03,.06,(s*.65,2.08,.35+i*.25),b=0),'dk',id=101)
    reg(lathe('ex',[(0,.08),(.8,.08),(.85,.11)],(s*1.2,1.95,.2),'y',8),'m')
reg(box('cable',.2,.1,1.6,(0,1.98,-.8),b=.02),'dk')
cur[0]='gf_cas'   # 後方戰鬥室
reg(loft('cas',[sect(y,w,t,-2.95,n=6,ax='y') for y,w,t in((1.9,1.6,-.25),(2.9,1.35,-.45),(3.05,1.3,-.5))]),'a')
reg(box('roof',2.6,.1,2.4,(0,3.06,-1.7),b=.03),'b')
reg(lathe('rf',[(-.7,.08),(.7,.08)],(0,3.25,-1.0),'x',12),'d')
for s in(-1,1):reg(lathe('rfg',[(-.04,.11),(.04,.11)],(s*.74,3.25,-.95),'z',10),'red',kind=3)
reg(box('ldr',.8,.45,.9,(.5,3.25,-2.2),b=.04),'d')                         # 推彈器頂蓋
reg(lathe('ant',[(0,.03),(1.6,.012)],(-1.1,3.1,-2.6),'y',6),'dk')
for s in(-1,1):reg(lathe('mot',[(-.25,.32),(.25,.32)],(s*1.2,1.1,-3.0),'x',14),'m')  # 車尾電動馬達
cur[0]='gf_trk'
for s in(-1,1):
    belt(s*1.45,.6,pill(-2.85,2.75,.5,.5,.6))
    for z in(-2.0,-1.3,-.3,.4,1.4,2.1):reg(lathe('rw',[(-.08,.44),(.08,.46),(.1,.2)],(s*1.8,.5,z),'x',16),'m',id=102)
    for z in(-1.65,.05,1.75):reg(box('bg',.12,.3,.9,(s*1.85,.55,z),b=.03),'d',id=103)
cur[0]='gf_gun'   # 原點＝球形防盾中心
ico((0,0,0),.48,'b',2)
reg(lathe('brl',[(0,.14),(.6,.12),(5.6,.09),(5.65,.11)],(0,0,.3),'z',14),'m')
reg(lathe('mb',[(5.6,.15),(5.65,.19),(5.95,.19),(6.0,.15)],(0,0,.3),'z',12),'dk')
save()
