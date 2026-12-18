# 獨立新模型（示範）：Totenmesse 安魂彌撒（tm_*），等級一中型主力（夜戰與霧中獵殺）
# 底子：接管的豹式戰車。AI 改造：車長塔上原本就有的紅外線夜視探照燈（史實豹式 FG 1250）被 AI 接上，
# 在霧裡和夜裡比你先看到；砲塔後加彈藥輸送口與自動推彈；車長塔換紅鏡觀測頭。
# 動力：車尾引擎甲板（兩個圓形風扇格柵）、兩支直立排氣管。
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
random.seed(5)
cur[0]='tm_hull'
reg(loft('hull',[sect(z,w,t,.45,n=4) for z,w,t in((-2.8,1.05,1.55),(-2.6,1.1,1.85),(1.3,1.1,1.85),(2.9,.95,.75))]),'a')
reg(loft('sup',[sect(z,w,t,1.2,n=5) for z,w,t in((-2.75,1.55,1.85),(-2.5,1.65,1.95),(1.3,1.65,1.95),(2.8,1.45,1.0))]),'a')   # 傾斜上車體
reg(box('vis',.4,.12,.1,(.75,1.65,2.0),(.9,0,0),b=.02),'d');reg(lathe('vg',[(.05,.06),(.08,.05)],(.75,1.7,2.05),'z',10),'red',kind=3)
for s in(-1,1):reg(box('tool',.1,.1,1.8,(s*1.62,1.6,-.6),b=.02),'w',id=131)
cur[0]='tm_eng'
reg(box('deck',2.1,.08,1.6,(0,1.97,-1.85),b=.02),'b')
for s in(-1,1):
    reg(lathe('fan',[(-.03,.38),(.03,.38)],(s*.6,2.01,-1.65),'y',18),'dk')
    for i in range(5):reg(box('fg',.7,.03,.04,(s*.6,2.05,-1.95+i*.15),b=0),'m',id=132)
    reg(lathe('ex',[(.9,.1),(2.4,.09),(2.45,.12)],(s*.55,0,-2.85),'y',10),'m')
cur[0]='tm_trk'
for s in(-1,1):
    belt(s*1.4,.6,pill(-2.4,2.2,.45,.5,.6))
    for k,z in enumerate((-1.95,-1.35,-.75,-.15,.45,1.05,1.65)):reg(lathe('rw',[(-.08,.44),(.08,.46),(.1,.18)],(s*(1.42+(.38 if k%2 else .52)),.58,z),'x',18),'m',id=133)
cur[0]='tm_tur'   # 原點＝砲塔中心、上車體頂
reg(loft('tur',[sect(y,w,t,-1.0,n=4,ax='y') for y,w,t in((0,1.0,.9),(.75,.8,.75),(.85,.75,.7))]),'a')
reg(box('bus',1.2,.55,.5,(0,.4,-1.15),b=.04),'d')                          # 自動推彈後艙
reg(lathe('cup',[(0,.32),(.3,.28),(.33,.2)],(-.45,.85,-.35),'y',14),'b')
reg(lathe('eye',[(-.12,.15),(.1,.17)],(-.45,1.3,-.25),'z',14),'d');reg(lathe('eg',[(.08,.12),(.12,.09)],(-.45,1.3,-.23),'z',12),'red',kind=3)
reg(box('irm',.12,.3,.12,(-.45,1.1,-.35),b=.01),'m')
reg(lathe('ir',[(-.25,.2),(.15,.24),(.2,.2)],(.15,1.2,-.2),'z',14),'dk')   # 紅外線探照燈
reg(lathe('irg',[(.18,.18),(.21,.15)],(.15,1.2,-.2),'z',12),'teal',kind=3)
reg(box('irb',.1,.35,.1,(.15,.95,-.25),b=.01),'m')
cur[0]='tm_gun'   # 原點＝防盾
reg(loft('mant',[sect(z,w,w*.9,-w*.9,n=2.2) for z,w in((-.1,.42),(.25,.4),(.45,.25))]),'b')
reg(lathe('brl',[(.4,.1),(4.6,.075),(4.65,.09)],(0,0,0),'z',12),'m')
reg(lathe('mb',[(4.6,.12),(4.65,.15),(4.85,.15),(4.9,.12)],(0,0,0),'z',10),'dk')
save()
