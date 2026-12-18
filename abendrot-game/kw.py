# 獨立新模型（示範）：Klageweib 哭喪婦（kw_*），等級一雜魚，勒弗雷機場與森林林道
# 底子：德軍半履帶機車（前面機車前輪、後面履帶；史實機場拿它拖飛機，數量很多）。
# AI 改造：拆掉騎士與後座，後座位置裝一挺伺服 MG 42＋彈箱；前叉加轉向伺服；龍頭位置一顆紅眼。
# 車上一具電動汽笛：AI 不說話，用汽笛的長短聲打摩斯密碼互相呼叫（成群出現時聽起來像哭喪）。
# 動力：車身中段水冷汽油引擎改柴油，兩側散熱格柵，排氣管在左後。
# 座標：x 左、y 上、z 前。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
random.seed(43)
def pill(z0,z1,r,yc,N=20):
    return [((z1 if math.cos(2*pi*i/N)>=0 else z0)+math.cos(2*pi*i/N)*r,yc+math.sin(2*pi*i/N)*r) for i in range(N)]
cur[0]='kw_body'
reg(loft('tub',[sect(z,w,t,.32,n=3.4) for z,w,t in((-1.25,.5,.95),(-.6,.52,1.0),(.5,.46,.95),(.95,.3,.85))]),'a')
reg(box('hood',.75,.12,.85,(0,1.02,.35),b=.04),'b')
for s in(-1,1):
    for i in range(5):reg(box('gr',.03,.28,.06,(s*.52,.72,.1+i*.12),b=0),'dk',id=71)
reg(lathe('ex',[(-.6,.045),(.3,.045),(.35,.07)],(.42,.55,-.9),'z',8),'m')
# 前叉、前輪、龍頭
reg(poly('fork',[(0,1.05,.95),(0,.36,1.45)],.05,n=6),'m')
reg(lathe('ftire',[(-.08,.2),(-.09,.3),(.09,.3),(.08,.2)],(0,.33,1.45),'x',16),'dk')
reg(lathe('fhub',[(-.06,.12),(.06,.12)],(0,.33,1.45),'x',8),'b')
reg(sheet(lambda u,v:((v-.5)*.24,.33+math.sin(.3+u*2.2)*.4,1.45+math.cos(.3+u*2.2)*.4),6,1,.02,'b') if False else box('mudg',.24,.05,.5,(0,.72,1.45),b=.02),'b')
reg(box('bar',.8,.04,.04,(0,1.12,.9),b=0),'m')
reg(box('srv',.25,.2,.2,(0,1.12,.75),b=.02),'d')                          # 轉向伺服
reg(lathe('eye',[(-.05,.1),(.07,.11)],(0,1.25,.85),'z',12),'d');reg(lathe('eg',[(.06,.08),(.09,.06)],(0,1.25,.88),'z',10),'red',kind=3)
reg(lathe('sir',[(-.1,.06),(.05,.1),(.12,.13)],(-.32,1.2,.6),'z',10),'brass')  # 電動汽笛
reg(box('ammo',.35,.25,.3,(.3,1.0,-.95),b=.02),'d')
reg(lathe('jer',[(-.15,.12),(.15,.12)],(-.4,.85,-1.15),'x',10),'w')
cur[0]='kw_trk'
for s in(-1,1):
    reg(loft('belt',[[(s*.62+dx,y,z) for z,y in pill(-1.05,.35,.3,.3)] for dx in(-.13,.13)]),'dk')
    for z in(-.85,-.45,-.05,.3):reg(lathe('rw',[(-.1,.24),(.1,.24)],(s*.62,.28,z),'x',12),'m',id=72)
    reg(box('fg',.32,.04,1.5,(s*.62,.66,-.35),b=.02),'b')
cur[0]='kw_mg'        # 原點＝伺服座
reg(lathe('post',[(-.35,.05),(0,.05)],(0,0,0),'y',8),'m')
reg(box('srv',.22,.18,.22,(0,.07,-.05),b=.02),'d')
reg(box('rcv',.09,.12,.6,(0,.22,.1),b=.01),'dk')
reg(lathe('brl',[(0,.04),(.55,.035),(.6,.045)],(0,.23,.4),'z',8),'dk')
reg(box('belt',.04,.2,.12,(-.09,.12,.1),b=0),'brass')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
