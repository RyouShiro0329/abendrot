# 獨立新模型（示範）：Mausoleum 陵寢（ms_*），等級一超重型列車砲（後方鐵路，整張圖的大砲）
# 底子：接管的 28 公分 K5 列車砲。AI 改造：砲尾一具液壓推彈器＋天車吊彈（原本要十幾個砲兵）、
# 車架上一台柴油發電機（給推彈器、高低機、方向機的伺服）；自己沒有眼睛，要靠觀測所或報喪人報座標。
# 座標：x 左、y 上（軌面 0）、z 前（砲口方向）。1/2 比例烘進 bl.js，使用時 scale 2。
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
random.seed(28)
G=.72
cur[0]='ms_rail'
for s in(-1,1):reg(box('rail',.07,.15,30,(s*G,.075,0),b=0),'m')
for i in range(48):reg(box('sl',2.6,.14,.25,(0,-.07,-14.4+i*.6),b=.01),'w',id=111)
reg(box('bal',3.8,.3,30,(0,-.28,0),b=.1),'d',kind=0)
cur[0]='ms_bog'
for zc in(-7.5,7.5):
    reg(box('bf',2.4,.7,5.4,(0,1.0,zc),b=.05),'d')
    for k in range(5):
        z=zc-2.0+k
        reg(lathe('ax',[(-G-.12,.07),(G+.12,.07)],(0,.45,z),'x',8),'m')
        for s in(-1,1):reg(lathe('wh',[(-.07,.42),(0,.48),(.07,.45)],(s*G,.45,z),'x',16),'dk',id=112)
    for s in(-1,1):reg(box('spr',.15,.25,4.6,(s*1.25,.75,zc),b=.02),'m')
cur[0]='ms_car'
reg(loft('car',[sect(z,w,t,1.35,n=5) for z,w,t in((-10.5,1.0,2.4),(-9.5,1.25,2.9),(9.0,1.25,2.9),(10.5,1.0,2.4))]),'a')
for s in(-1,1):
    for i in range(12):reg(box('rib',.06,1.2,.12,(s*1.27,2.1,-8.2+i*1.5),b=0),'b',id=113)
    reg(box('cheek',.3,1.6,3.6,(s*.85,3.4,0),b=.05),'a')                    # 砲耳架
reg(box('plat',3.6,.12,3.0,(0,2.95,-8.4),b=.03),'w')                       # 砲尾裝填平台
for s in(-1,1):reg(poly('rl',[(s*1.75,2.95,-9.9),(s*1.75,3.9,-9.9),(s*1.75,3.9,-6.9),(s*1.75,2.95,-6.9)],.04),'m')
# 天車吊彈：門形吊架＋吊著一發 28 公分彈
for s in(-1,1):reg(box('gp',.18,2.6,.18,(s*1.6,4.25,-9.6),b=.02),'d')
reg(box('gb',3.4,.22,.22,(0,5.55,-9.6),b=.02),'d');reg(box('hoist',.4,.3,.4,(.5,5.3,-9.6),b=.03),'m')
reg(poly('cbl',[(.5,5.15,-9.6),(.5,4.35,-9.6)],.02),'dk')
reg(lathe('shell',[(-.6,.14),(.3,.14),(.55,.08),(.65,0)],(.5,4.2,-9.6),'z',12),'brass')
reg(box('gen',1.4,1.0,1.8,(0,3.4,6.5),b=.06,seg=2),'b')                    # 柴油發電機
for i in range(5):reg(box('gg',.04,.7,1.2,(.72,3.4,6.0+i*.0),b=0),'dk',id=114) if False else None
for i in range(6):reg(box('gg',.04,.6,.08,(.72,3.4,5.8+i*.25),b=0),'dk',id=114)
reg(lathe('ex',[(3.9,.1),(5.0,.1),(5.05,.14)],(-.4,0,6.9),'y',10),'m')
reg(box('ctl',.8,1.0,.7,(-1.2,3.45,-7.6),b=.04),'a')                       # 控制櫃＋收報機
reg(lathe('ant',[(0,.04),(2.4,.015)],(-1.4,3.95,-7.8),'y',6),'dk')
cur[0]='ms_gun'   # 原點＝砲耳
reg(box('cr',1.3,1.1,5.0,(0,0,-.5),b=.08,seg=2),'b')                       # 搖架
for s in(-1,1):reg(lathe('rc',[(-2.2,.2),(2.0,.2)],(s*.45,.65,-.2),'z',12),'m')   # 復進機
reg(lathe('brl',[(-3.2,.55),(-1.5,.52),(1.5,.42),(14.0,.27),(14.2,.32)],(0,0,0),'z',18),'m')
reg(box('br',1.2,1.2,1.0,(0,0,-3.5),b=.08,seg=2),'d')
piston((0,-.1,-6.2),(0,-.1,-4.1),.12,'d')                                 # 液壓推彈器
save()
