# 獨立新模型（示範）：Gevatter Tod 死神教父（gt_*），等級一重戰車（一張圖只有一台）
# 底子：接管的虎式重戰車。AI 改造：砲塔後加裝甲彈匣與自動推彈（裝填比人快），車長塔換成紅鏡全周觀測頭，
# 砲塔兩側伺服、駕駛座換轉向伺服。動力：車尾 V12 引擎艙、兩個散熱風扇格柵、兩支加護罩排氣管。
# 座標：x 左、y 上（地面 0）、z 前。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
random.seed(88)
def pill(z0,z1,r0,r1,yc,N=28):
    return [((z1+math.cos(a)*r1) if math.cos(a)>=0 else (z0+math.cos(a)*r0),yc+math.sin(a)*(r1 if math.cos(a)>=0 else r0)) for a in [2*pi*i/N for i in range(N)]]
cur[0]='gt_hull'
reg(loft('hull',[sect(z,w,t,.45,n=5) for z,w,t in((-2.85,1.05,1.75),(-2.6,1.1,1.95),(2.2,1.1,1.95),(2.75,1.05,1.3),(2.95,1.0,.75))]),'a')
reg(box('sup',3.5,.75,4.9,(0,1.62,-.15),b=.06,seg=2),'a')                   # 跨履帶的上車體
reg(box('glacis',3.3,.85,.12,(0,1.55,2.45),(.15,0,0),b=.04),'b')
reg(box('visor',.45,.18,.12,(.75,1.75,2.52),b=.02),'d');reg(lathe('vg',[(.06,.07),(.09,.06)],(.75,1.75,2.6),'z',10),'red',kind=3)
reg(lathe('bmg',[(0,.1),(.2,.08),(.6,.03)],(-.75,1.62,2.48),'z',10),'d')   # 車體機槍球座
for s in(-1,1):
    reg(box('fender',.5,.05,5.3,(s*1.55,2.02,-.1),b=.01),'b')
    reg(box('tool',.12,.12,1.6,(s*1.8,1.85,.4),b=.02),'w',id=91)
reg(lathe('ck',[(-.15,.5),(.15,.5)],(-1.3,2.0,-2.5),'y',12),'dk') if False else None
cur[0]='gt_eng'    # 車尾引擎甲板：弱點
reg(box('deck',2.2,.12,1.7,(0,2.02,-2.0),b=.03),'b')
for s in(-1,1):
    reg(lathe('fan',[(-.04,.42),(.04,.42)],(s*.68,2.08,-1.85),'y',18),'dk')
    for i in range(6):reg(box('fg',.8,.03,.04,(s*.68,2.13,-2.2+i*.14),b=0),'m',id=92)
    reg(lathe('ex',[(.0,.1),(.7,.1),(.75,.13)],(s*.6,1.55,-2.95),'y',10),'m')
    reg(lathe('exg',[(.1,.17),(.6,.17)],(s*.6,1.55,-2.98),'y',10),'d')
reg(box('grill',1.2,.4,.08,(0,1.55,-2.9),b=.02),'dk')
cur[0]='gt_trk'
for s in(-1,1):
    reg(loft('belt',[[(s*1.42+dx,y,z) for z,y in pill(-2.35,2.15,.55,.6,.65)] for dx in(-.35,.35)]),'dk')
    for k,z in enumerate((-1.75,-1.12,-.5,.12,.75,1.38)):                    # 大交錯路輪
        dx=.36 if k%2 else .5
        reg(lathe('rw',[(-.08,.46),(.08,.48),(.1,.2)],(s*(1.42+dx),.6,z+(.3 if k%2 else 0)),'x',18),'m',id=93)
    reg(lathe('spr',[(-.3,.5),(.3,.5)],(s*1.6,.75,2.15),'x',14),'m')
    reg(lathe('idl',[(-.3,.45),(.3,.45)],(s*1.6,.75,-2.35),'x',14),'m')
cur[0]='gt_tur'    # 原點＝砲塔中心、上車體頂
reg(loft('tur',[sect(y,w,.95,-1.05,n=2.2,ax='y') for y,w in((0,1.1),(.8,1.08),(.95,.98))]),'a')
reg(box('mant',1.0,.75,.3,(0,.45,1.05),b=.06,seg=2),'b')
reg(box('bus',1.4,.7,.8,(0,.45,-1.4),b=.05,seg=2),'a')                     # 裝甲彈匣（AI 加裝）
for s in(-1,1):reg(box('srv',.25,.35,.45,(s*1.1,.4,-.2),b=.03),'m')
reg(lathe('cup',[(0,.34),(.32,.3),(.36,.22)],(-.5,.95,-.45),'y',14),'b')
reg(lathe('eye',[(-.15,.17),(.1,.19)],(-.5,1.45,-.35),'z',14),'d');reg(lathe('eg',[(.08,.14),(.12,.11)],(-.5,1.45,-.33),'z',12),'red',kind=3)
reg(box('eyest',.12,.25,.12,(-.5,1.3,-.4),b=.01),'m')
for s in(-1,1):
    for i in range(3):reg(lathe('smk',[(-.12,.06),(.12,.06)],(s*.85,.75,.75-i*.12),'x',8),'m',id=94)
reg(lathe('ant',[(0,.03),(1.8,.012)],(.6,.95,-1.6),'y',6),'dk')
cur[0]='gt_gun'
reg(lathe('brl',[(0,.13),(.6,.12),(4.2,.09),(4.25,.11)],(0,0,0),'z',14),'m')
reg(lathe('mb',[(4.2,.15),(4.25,.2),(4.55,.2),(4.6,.15)],(0,0,0),'z',12),'dk')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
