# 獨立新模型（示範）：Grabhügel 墳丘（gh_*），等級一中型伏擊（樹籬區）
# 底子：接管的三號突擊砲 G 型：沒有砲塔、車身很低，躲在樹籬土堤後面只露出一點點。
# AI 改造：「豬頭」鑄造防盾旁加紅鏡瞄準、戰鬥室內自動推彈；車身插滿樹枝偽裝（AI 照搬德軍的習慣）。
# 動力：車尾引擎甲板（散熱格柵）、車尾橫向消音器與排氣管。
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
random.seed(3)
cur[0]='gh_hull'
reg(loft('hull',[sect(z,w,t,.42,n=5) for z,w,t in((-2.6,1.0,1.6),(-2.4,1.05,1.75),(1.9,1.05,1.75),(2.45,1.0,1.2),(2.6,.95,.8))]),'a')
reg(box('deck',2.95,.12,5.0,(0,1.78,-.15),b=.03),'b')
reg(loft('cas',[sect(y,w,t,-.6,n=6,ax='y') for y,w,t in((1.8,1.35,1.85),(2.4,1.15,1.35),(2.5,1.1,1.25))]),'a')   # 低矮戰鬥室
reg(box('scope',.2,.35,.15,(.55,2.65,.4),b=.02),'d');reg(lathe('sg',[(.05,.07),(.08,.06)],(.55,2.75,.48),'z',10),'red',kind=3)
reg(box('mgs',.5,.3,.4,(-.45,2.6,-.2),b=.03),'d');reg(lathe('mg',[(0,.03),(.5,.025)],(-.45,2.62,0),'z',6),'dk')
for i in range(6):reg(box('gr',1.9,.03,.08,(0,1.86,-1.4-i*.18),b=0),'dk',id=121)
reg(lathe('muf',[(-.7,.15),(.7,.15)],(0,1.25,-2.7),'x',12),'m')
reg(lathe('ex',[(1.3,.06),(1.9,.06)],(.6,0,-2.78),'y',8),'m')
for i in range(9):                                                         # 偽裝樹枝
    x=random.uniform(-1.3,1.3);z=random.uniform(-2.0,1.4)
    reg(box('br',.8,.9,.05,(x,2.3,z),(random.uniform(-.5,.5),random.uniform(0,3),random.uniform(-.4,.4)),b=0),'canvas',kind=6,id=122)
cur[0]='gh_skirt'
for s in(-1,1):
    for k in range(5):reg(box('sk',.05,.9,.95,(s*1.68,1.35,-2.0+k*.98),(0,0,s*.03*(k%2)),b=.01),'b',id=123)
    for k in range(5):reg(box('hg',.05,.05,.1,(s*1.62,1.8,-2.0+k*.98),b=0),'m')
cur[0]='gh_trk'
for s in(-1,1):
    belt(s*1.32,.45,pill(-2.3,2.05,.4,.45,.5))
    for z in(-1.65,-1.0,-.35,.3,.95,1.6):reg(lathe('rw',[(-.08,.35),(.08,.36),(.1,.15)],(s*1.58,.4,z),'x',14),'m',id=124)
cur[0]='gh_gun'   # 原點＝防盾中心
reg(loft('pig',[sect(z,w,w*.95,-w*.95,n=2.2) for z,w in((-.2,.42),(.15,.42),(.4,.33),(.55,.18))]),'b')   # 豬頭防盾
reg(lathe('brl',[(.5,.09),(3.3,.075),(3.35,.09)],(0,0,0),'z',12),'m')
reg(lathe('mb',[(3.3,.12),(3.35,.15),(3.55,.15),(3.6,.12)],(0,0,0),'z',10),'dk')
save()
