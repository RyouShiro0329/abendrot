# 獨立新模型（示範）：Totenkopfschwärmer 鬼臉天蛾（th_*），等級一空中騷擾（小型直升機）
# 底子：接管的蜂鳥式交叉雙旋翼直升機（1944 年德國真的有、少量服役）：機身是鋼管骨架，
# 一具星形氣冷引擎放在機身中段，往上帶動兩支斜向外張、互相交錯的旋翼。
# AI 改造：開放式座位拆掉，裝一挺伺服 MG 15＋雙彈鼓、機身下兩枚 10 公斤小炸彈；紅眼裝在機頭。
# 它躲在樹林或樹籬後低空懸停，突然冒出來掃射丟彈，再躲回去。【弱點】旋翼、星形引擎（露在外面）。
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
random.seed(282)
cur[0]='th_body'
reg(loft('nose',[sect(z,w,t,b,n=2.6) for z,w,t,b in((-.6,.45,1.6,.75),(.2,.5,1.7,.7),(1.0,.42,1.55,.8),(1.4,.25,1.35,1.0))]),'a')
reg(lathe('eye',[(-.06,.12),(.08,.13)],(0,1.25,1.42),'z',12),'d');reg(lathe('eg',[(.06,.09),(.09,.07)],(0,1.25,1.46),'z',10),'red',kind=3)
# 鋼管骨架尾桁
for a,b in(((-.25,1.6,-.6),(0,1.3,-4.0)),((.25,1.6,-.6),(0,1.3,-4.0)),((-.25,.9,-.6),(0,1.15,-4.0)),((.25,.9,-.6),(0,1.15,-4.0))):reg(poly('tb',[a,b],.035),'m')
for z in(-1.4,-2.2,-3.0):reg(poly('x',[(-.18,1.5,z),(.18,1.0,z+.4)],.02),'m',id=181)
reg(box('fin',.05,1.0,.9,(0,1.7,-4.0),b=.02),'a');reg(box('tp',1.6,.05,.6,(0,1.3,-3.9),b=.02),'a')
# 星形引擎（中段，汽缸一圈露在外面）
reg(lathe('crank',[(-.3,.28),(.3,.28)],(0,1.35,-.95),'z',14),'m')
for k in range(7):
    a=2*pi*k/7;reg(lathe('cyl',[(.28,.11),(.55,.1),(.6,.06)],(0,1.35,-.95),'z',8) if False else lathe('cyl',[(0,.1),(.3,.09),(.34,.05)],(math.cos(a)*.28,1.35+math.sin(a)*.28,-.95),'z',8),'dk',id=182)
for k in range(7):
    a=2*pi*k/7;reg(box('fn',.22,.03,.2,(math.cos(a)*.5,1.35+math.sin(a)*.5,-.95),(0,0,a),b=0),'m',id=183)
reg(lathe('ex',[(-.5,.05),(.2,.05)],(.45,.95,-1.5),'z',8),'m')
# 兩支旋翼桅（斜外張）
for s in(-1,1):reg(poly('mast',[(0,1.6,-.7),(s*.35,2.6,-.7)],.07),'m');reg(box('gb',.3,.3,.3,(s*.35,2.6,-.7),b=.03),'d')
# 起落架
for s in(-1,1):reg(poly('lg',[(s*.3,.8,.6),(s*.8,.15,.8)],.04),'m');reg(lathe('w',[(-.05,.15),(.05,.15)],(s*.82,.15,.8),'x',10),'dk')
reg(poly('lt',[(0,1.1,-3.8),(0,.55,-3.6)],.03),'m')
# 伺服機槍與小炸彈
reg(box('srv',.25,.22,.25,(0,.75,.8),b=.02),'d')
reg(lathe('mg',[(0,.035),(.7,.03),(.75,.04)],(0,.7,.95),'z',8),'dk')
for s in(-1,1):reg(lathe('drm',[(-.07,.12),(.07,.12)],(s*.15,.8,.85),'x',10),'m')
for s in(-1,1):reg(lathe('bomb',[(-.35,.0),(-.25,.1),(.15,.1),(.3,0)],(s*.4,.55,-.4),'z',10),'c');reg(box('fin2',.18,.18,.03,(s*.4,.55,-.72),b=0),'m')
cur[0]='th_r1'     # 原點＝左旋翼轂
reg(lathe('hub',[(-.1,.1),(.1,.08)],(0,0,0),'y',10),'b')
for k in(0,1):reg(box('bl',3.4,.04,.22,(1.7 if k else -1.7,.02,0),b=.01),'w',id=184)
cur[0]='th_r2'
reg(lathe('hub',[(-.1,.1),(.1,.08)],(0,0,0),'y',10),'b')
for k in(0,1):reg(box('bl',3.4,.04,.22,(1.7 if k else -1.7,.02,0),b=.01),'w',id=185)
save()
