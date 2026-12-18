# 獨立新模型（示範）：Rabe 渡鴉（rb_*），等級一空中反戰車（俯衝打機甲）
# 底子：接管的斯圖卡 G 型：倒鷗翼、固定式起落架，兩翼下各一門 3.7 公分機砲（史實專打戰車）。
# AI 改造：座艙蓋換鋼板＋紅眼；後座機槍手位置裝自動換彈夾機（兩門機砲每夾 6 發）；起落架上一具俯衝汽笛。
# 動力：機頭液冷 V12（機首下方大散熱進氣口、兩側排氣管），三葉螺旋槳。它專挑你頭頂最薄的裝甲打。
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
random.seed(87)
cur[0]='rb_body'
reg(loft('fus',[sect(z,w,t,b,n=n) for z,w,t,b,n in((-5.0,.14,2.35,2.1,2.4),(-3.0,.4,2.6,1.55,3),(.0,.6,2.75,1.2,3.4),(2.2,.6,2.6,1.25,3.4),(3.4,.48,2.45,1.45,3))]),'a')
reg(loft('can',[sect(z,w,t,2.6,n=2.6) for z,w,t in((-1.6,.35,2.9),(-.5,.42,3.25),(1.0,.4,3.2),(1.6,.3,2.9))]),'b')   # 座艙罩（鋼板）
for z in(-.9,-.2,.5):reg(box('slit',.86,.05,.3,(0,3.12,z),b=0),'dk',id=171)
reg(lathe('eye',[(-.06,.11),(.08,.12)],(0,3.0,1.55),'z',12),'d');reg(lathe('eg',[(.06,.08),(.09,.07)],(0,3.0,1.58),'z',10),'red',kind=3)
reg(box('rad',.8,.55,.9,(0,1.25,2.6),b=.06,seg=2),'d')                     # 機首下散熱器（弱點）
for i in range(5):reg(box('rg',.6,.03,.05,(0,1.1+i*.08,3.06),b=0),'m',id=172)
for s in(-1,1):
    for i in range(6):reg(lathe('ex',[(0,.05),(.18,.05)],(s*.6,2.1,2.0+i*.2),'x',6) if s<0 else lathe('ex',[(-.18,.05),(0,.05)],(s*.6,2.1,2.0+i*.2),'x',6),'m',id=173)
reg(box('fin',.08,1.4,1.2,(0,3.1,-4.6),(.15,0,0),b=.02),'a')
reg(box('tp',3.4,.07,1.0,(0,2.3,-4.6),b=.02),'a')
for s in(-1,1):reg(poly('tst',[(s*.4,2.0,-4.4),(s*1.0,2.3,-4.5)],.03),'m')
reg(box('mag',.7,.5,.7,(0,2.85,-1.9),b=.04),'d')                           # 後座自動換彈夾機
cur[0]='rb_wing'
for s in(-1,1):
    sheet(lambda u,v,s=s:(s*(.5+1.5*u),1.4+.55*u,1.0-1.9*v),3,3,.16,'a')      # 內翼下折（倒鷗翼）
    sheet(lambda u,v,s=s:(s*(2.0+5.0*u),1.95+.55*u,1.0-1.7*v-.3*u),6,3,.12,'a')
    reg(loft('spat',[sect(z,w,t,.0,n=2.2,cx=s*1.9) for z,w,t in((-.6,.1,1.0),(-.3,.25,1.3),(.6,.25,1.3),(.9,.12,1.0))]),'b')   # 機輪整流罩
    reg(lathe('wh',[(-.06,.28),(.06,.28)],(s*1.9,.3,.0),'x',12),'dk')
reg(lathe('sir',[(-.15,.1),(.1,.12),(.15,.08)],(1.9,1.25,.7),'z',10),'brass')
for k in range(3):reg(box('sb',.03,.18,.02,(1.9+math.cos(k*2.1)*.1,1.25+math.sin(k*2.1)*.1,.88),b=0),'m',id=174)
cur[0]='rb_gun'    # 兩翼下 3.7 公分機砲莢艙
for s in(-1,1):
    reg(lathe('gp',[(-1.0,.12),(-.8,.25),(.8,.25),(1.0,.18)],(s*3.2,1.85,.0),'z',12),'d')
    reg(lathe('gb',[(1.0,.06),(3.2,.05),(3.3,.08)],(s*3.2,1.85,.0),'z',10),'m')
    reg(box('gclip',.25,.45,.25,(s*3.2,2.12,.2),b=.02),'brass')
    reg(box('gm',.1,.3,.4,(s*3.2,2.1,-.2),b=.01),'m')
cur[0]='rb_prop'
reg(lathe('spin',[(-.1,.3),(.2,.25),(.55,0)],(0,0,0),'z',14),'b')
for k in range(3):a=k*2*pi/3;reg(box('bl',.16,1.6,.04,(math.cos(a+pi/2)*.85,math.sin(a+pi/2)*.85,0),(0,0,a),b=.01),'dk',id=175)
save()
