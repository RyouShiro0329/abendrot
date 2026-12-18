# 獨立新模型（示範）：Totenvogel 報死鳥（tv_*），等級一空中偵察（觀測機）
# 底子：接管的鸛式輕型觀測機：機翼大、飛得極慢，能在一塊樹籬田裡起降。
# AI 改造：座艙玻璃換鋼板，機腹掛一具測距儀吊艙、機翼下一具信號燈（摩斯）。它在你頭上慢慢繞圈，替砲兵、陵寢列車砲報座標。
# 動力：機頭倒 V8 氣冷引擎（整流罩、排氣管），雙葉螺旋槳。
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
random.seed(156)
cur[0]='tv_body'
reg(loft('fus',[sect(z,w,t,b,n=n) for z,w,t,b,n in((-5.6,.12,1.85,1.65,2.4),(-3.0,.32,2.05,1.45,3),(.2,.55,2.75,1.0,3.4),(1.4,.55,2.75,1.05,3.4),(2.2,.45,2.3,1.2,3),(2.6,.35,2.15,1.35,2.6))]),'a')
reg(box('cock',1.15,.95,1.6,(0,2.55,.55),b=.06,seg=2),'b')                 # 原本是大玻璃座艙，焊上鋼板
for z in(.0,.5,1.0):reg(box('slit',1.18,.05,.25,(0,2.65,z),b=0),'dk',id=161)
reg(lathe('eye',[(-.06,.11),(.08,.12)],(0,2.4,1.38),'z',12),'d');reg(lathe('eg',[(.06,.08),(.09,.07)],(0,2.4,1.42),'z',10),'red',kind=3)
for s in(-1,1):reg(lathe('ex',[(-.4,.05),(.2,.05)],(s*.45,1.8,1.95),'z',8),'m')
reg(lathe('cowl',[(1.4,.5),(2.4,.42),(2.6,.3)],(0,1.75,0),'z',16),'b')     # 引擎整流罩
for i in range(4):reg(box('cg',.04,.25,.5,(.42*math.cos(i*pi/2+.4),1.75+.42*math.sin(i*pi/2+.4),2.0),b=0),'dk',id=162)
# 起落架（長腿、可吸收不平地面）
for s in(-1,1):
    reg(poly('leg',[(s*.4,1.2,1.0),(s*1.3,.35,1.2)],.05),'m');reg(poly('st',[(s*.3,2.2,.6),(s*1.3,.4,1.2)],.05),'m')
    reg(lathe('wh',[(-.08,.33),(.08,.33)],(s*1.35,.33,1.2),'x',14),'dk')
reg(lathe('tw',[(-.04,.12),(.04,.12)],(0,1.55,-5.5),'x',10),'dk')
# 尾翼
reg(box('fin',.06,1.1,1.0,(0,2.4,-5.2),(.15,0,0),b=.02),'a')
reg(box('tp',2.8,.06,.9,(0,1.95,-5.1),b=.02),'a')
# 機腹測距吊艙
reg(lathe('pod',[(-.5,.12),(-.3,.2),(.4,.2),(.6,.1)],(0,.95,.3),'z',12),'d')
reg(lathe('rf',[(-.55,.06),(.55,.06)],(0,.85,.5),'x',10),'d')
for s in(-1,1):reg(lathe('rfg',[(-.03,.08),(.03,.08)],(s*.57,.85,.55),'z',10),'red',kind=3)
cur[0]='tv_wing'
for s in(-1,1):
    reg(loft('w',[[(s*x,3.0-.02*x,z+(.0 if True else 0)) for z,y in [(.9,0),(.6,.12),(-.2,.15),(-1.1,0),(-.2,-.03),(.6,-.03)] for _ in [0]] for x in(0,)]+[[(s*x,3.0+y-.02*x,z) for z,y in [(.9,0),(.6,.12),(-.2,.15),(-1.1,0),(-.2,-.03),(.6,-.03)]] for x in(.3,7.0)],cap=True),'a') if False else None
    sheet(lambda u,v,s=s:(s*(.3+6.9*u),3.0-.08*u+.08*math.sin(v*pi),1.0-2.1*v),8,4,.08,'a')
    reg(box('slat',6.6,.05,.18,(s*3.75,3.05,1.12),b=.01),'b')               # 前緣縫翼
    reg(poly('strut',[(s*.55,1.3,.6),(s*3.0,2.95,.4)],.05),'m');reg(poly('strut2',[(s*.55,1.3,-.2),(s*3.0,2.95,-.6)],.05),'m')
    reg(lathe('sig',[(-.2,.12),(.1,.14)],(s*4.2,2.75,.4),'z',12),'m') if s>0 else None
reg(lathe('lamp',[(.08,.12),(.11,.1)],(4.2,2.75,.4),'z',12),'glow',kind=3)
cur[0]='tv_prop'   # 原點＝槳轂
reg(lathe('spin',[(-.1,.14),(.15,.1),(.25,0)],(0,0,0),'z',10),'b')
for k in(0,1):reg(box('bl',.14,1.3,.04,(0,(.65 if k else -.65),0),(0,0,0),b=.01),'w',id=163)
save()
