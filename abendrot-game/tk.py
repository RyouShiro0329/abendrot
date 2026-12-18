# 獨立新模型（示範）：Totenklage 輓歌（tk_*），等級一中型火力支援（齊射火箭）
# 底子：接管的 251 半履帶車＋車側 6 具 28／32 公分重型火箭發射框（史實就這樣裝，綽號「步行的俯衝轟炸機」）。
# AI 改造：電擊發箱接上每一具發射框，車頂加一具仰角伺服（原本要人去調發射框角度）；駕駛窗焊死換紅眼。
# 動力：車頭引擎蓋（兩側百葉）、側面排氣管。打完一輪要回補給站重裝，射出時煙跡很明顯。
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
random.seed(7)
cur[0]='tk_hull'
reg(loft('hull',[sect(z,w,t,.55,n=n) for z,w,t,n in((-2.7,1.0,1.85,6),(-1.0,1.05,1.95,6),(1.0,1.0,1.95,6),(1.6,.85,1.75,4),(2.6,.65,1.4,3))]),'a')
for s in(-1,1):
    for i in range(5):reg(box('lv',.03,.3,.06,(s*.82,1.5,1.7+i*.15),b=0),'dk',id=151)
    reg(lathe('ex',[(-.5,.05),(.3,.05)],(s*.95,.8,1.0),'z',8),'m') if s>0 else None
reg(box('wind',1.7,.35,.08,(0,2.05,1.0),(.4,0,0),b=.02),'d');reg(lathe('eye',[(-.06,.12),(.08,.13)],(0,2.1,1.08),'z',12),'d');reg(lathe('eg',[(.06,.09),(.09,.07)],(0,2.1,1.12),'z',10),'red',kind=3)
reg(box('ctl',.7,.4,.6,(0,2.15,-1.6),b=.04),'a')                           # 電擊發箱（大腦）
reg(lathe('ant',[(0,.03),(1.6,.012)],(-.8,1.95,-2.3),'y',6),'dk')
for s in(-1,1):
    reg(lathe('fw',[(-.12,.42),(.12,.42)],(s*.95,.42,1.9),'x',16),'dk');reg(lathe('fh',[(-.08,.2),(.08,.2)],(s*1.05,.42,1.9),'x',10),'b')
    reg(box('fen',.4,.05,.9,(s*.95,.95,1.9),b=.01),'b')
cur[0]='tk_trk'
for s in(-1,1):
    belt(s*.95,.4,pill(-2.4,.4,.4,.42,.42))
    for k,z in enumerate((-2.0,-1.5,-1.0,-.5,0)):reg(lathe('rw',[(-.06,.33),(.06,.35),(.08,.14)],(s*(.95+(.22 if k%2 else .3)),.4,z),'x',14),'m',id=152)
cur[0]='tk_rk'     # 兩側各三具發射框（原點＝左右鉸鏈軸，兩側共用一組角度）
for s in(-1,1):
    for k in range(3):
        z=-1.7+k*.9
        reg(box('fr',.55,.55,.9,(s*1.4,0,z),b=.02),'w',id=153)              # 木框
        reg(lathe('rk',[(-.4,.13),(.15,.13),(.25,.25),(.5,.26),(.62,0)],(s*1.4,.05,z+.05),'z',14),'c')   # 火箭彈頭粗、尾細
        reg(box('arm',.06,.06,.4,(s*1.12,-.2,z),b=0),'m')
    reg(lathe('bar',[(-2.2,.05),(.3,.05)],(s*1.15,-.25,0),'z',8),'m')
save()
