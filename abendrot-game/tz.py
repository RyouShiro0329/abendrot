# 獨立新模型（示範）：Trauerzug 送葬列車（tz_*），等級一巡邏，後方鐵路補給線
# 底子：德軍鐵道裝甲軌道車（單節、自帶柴油引擎，在鐵路上來回巡邏，二戰真的有）。
# AI 改造：車內不坐人，兩端各一顆紅眼（雙向行駛不用掉頭）；車頂 2 公分機砲砲塔加彈匣換匣臂；
# 車底加一具軌道測量輪（偵測鐵軌被破壞就停車）。動力：一端柴油引擎艙（散熱格柵、車頂排氣管）。
# 座標：x 左、y 上（軌面 0）、z 前。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
random.seed(44)
G=.72    # 半軌距（1.435 公尺標準軌）
cur[0]='tz_rail'
for s in(-1,1):reg(box('rail',.07,.15,12,(s*G,.075,0),b=0),'m')
for i in range(20):reg(box('sl',2.6,.14,.25,(0,-.07,-5.7+i*.6),b=.01),'w',id=81)
reg(box('bal',3.6,.3,12,(0,-.28,0),b=.1),'d',kind=0)
cur[0]='tz_body'
reg(loft('body',[sect(z,w,t,.75,n=n) for z,w,t,n in((-3.3,.95,2.1,2.6),(-2.9,1.25,2.45,3.4),(2.9,1.25,2.45,3.4),(3.3,.95,2.1,2.6))]),'a')
reg(box('skirt',2.6,.5,5.9,(0,.85,0),b=.03),'d')
for s in(-1,1):
    reg(lathe('eye',[(-.08,.15),(.1,.16)],(0,1.85,s*3.25),'z',14),'d');reg(lathe('eg',[(-.13,.11),(.13,.11)],(0,1.85,s*3.25),'z',12),'red',kind=3)
    reg(box('slit',.9,.05,.04,(0,2.1,s*3.08),(s*-.6,0,0),b=0),'dk')
    reg(box('buf',.3,.25,.3,(0,.95,s*3.4),b=.03),'m')
    for z in(-1.8,1.8):reg(box('box',.1,.35,.7,(s*1.32,1.15,z),b=.02),'b',id=82)
# 引擎艙（後端）＋車頂排氣
reg(box('eng',2.0,.18,1.6,(0,2.5,-2.1),b=.04),'b')
for i in range(6):reg(box('gr',1.7,.04,.08,(0,2.6,-1.5-i*.2),b=0),'dk',id=83)
reg(lathe('ex',[(2.4,.09),(3.2,.09),(3.25,.13)],(.75,0,-2.7),'y',10),'m')
reg(lathe('muf',[(-.4,.14),(.4,.14)],(.75,2.65,-2.3),'z',10),'m')
reg(lathe('ant',[(0,.03),(1.6,.012)],(-.8,2.45,1.5),'y',6),'dk')
reg(lathe('mw',[(-.05,.16),(.05,.16)],(0,.2,0),'x',12),'brass');reg(box('mwa',.08,.08,.6,(0,.45,.2),(.6,0,0),b=0),'m')  # 軌道測量輪
cur[0]='tz_whl'
for z in(-1.9,1.9):
    reg(lathe('ax',[(-G-.15,.07),(G+.15,.07)],(0,.42,z),'x',8),'m')
    for s in(-1,1):reg(lathe('wh',[(-.08,.44),(-.05,.48),(0,.48),(.06,.42)],(s*G,.42,z),'x',18) if s>0 else lathe('wh',[(-.06,.42),(0,.48),(.05,.48),(.08,.44)],(s*G,.42,z),'x',18),'dk')
cur[0]='tz_tur'       # 原點＝砲塔旋轉中心、車頂
reg(loft('tur',[sect(y,w,.75,-.65,n=n,ax='y') for y,w,n in((0,.8,2.6),(.5,.72,2.4),(.62,.6,2))]),'a')
reg(box('rack',.35,.4,.6,(.6,.35,-.25),b=.03),'d')                        # 換匣臂與 20 發彈匣架
for i in range(3):reg(box('mag',.08,.28,.14,(.66,.42,-.45+i*.2),b=.01),'brass',id=84)
reg(box('peri',.25,.15,.16,(-.3,.7,.2),b=.02),'d');reg(lathe('pg',[(.06,.07),(.09,.06)],(-.3,.7,.3),'z',10),'red',kind=3)
cur[0]='tz_gun'       # 原點＝砲耳
reg(box('mt',.4,.3,.3,(0,0,.1),b=.03),'d')
reg(lathe('g',[(0,.05),(1.3,.04),(1.35,.055),(1.45,.05)],(.0,0,.25),'z',10),'m')
reg(lathe('mg',[(0,.03),(.45,.025)],(-.2,-.03,.25),'z',6),'dk')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
