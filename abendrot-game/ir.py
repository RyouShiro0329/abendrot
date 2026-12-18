# 獨立新模型（示範）：Irrlicht 鬼火（ir_*），等級一雜魚，灰柳河谷氾濫沼澤
# 底子：德軍水陸兩用小車（浴缸形車體、後置氣冷引擎、車尾可放下的螺旋槳）。
# AI 改造：座位全拆，前座裝一挺伺服 MG 34＋彈鼓；擋風玻璃換鋼板，中間一顆紅眼。成群在淹水區繞圈掃射。
# 動力：車尾引擎蓋（散熱格柵）、側邊排氣管；水上時螺旋槳放下，由引擎曲軸直接帶動（史實就是這樣）。
# 座標：x 左、y 上、z 前。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
random.seed(42)
WR=.4
cur[0]='ir_body'
reg(loft('tub',[sect(z,w,t,b,n=n) for z,w,t,b,n in((-1.85,.7,1.15,.7,3),(-1.55,.8,1.2,.4,3.6),(1.0,.8,1.15,.35,3.6),(1.6,.72,1.05,.55,3),(1.95,.45,.95,.85,2.4))]),'a')
reg(box('rim',1.66,.08,3.3,(0,1.18,-.15),b=.03),'b')
reg(box('engl',1.2,.12,.95,(0,1.22,-1.3),(-.12,0,0),b=.03),'b')            # 車尾引擎蓋
for i in range(5):reg(box('gr',.9,.03,.06,(0,1.3,-1.0-i*.15),b=0),'dk',id=61)
reg(lathe('ex',[(-.25,.05),(.25,.05),(.3,.07)],(.62,.95,-1.75),'z',8),'m')
reg(lathe('muf',[(-.2,.1),(.2,.1)],(.62,.95,-1.45),'z',10),'m')
reg(box('wsh',1.3,.42,.05,(0,1.42,.55),(.25,0,0),b=.02),'d')              # 擋風鋼板
reg(lathe('eye',[(-.05,.11),(.07,.12)],(0,1.45,.6),'z',12),'d');reg(lathe('eg',[(.06,.08),(.09,.07)],(0,1.45,.62),'z',10),'red',kind=3)
reg(lathe('spare',[(-.12,.3),(.12,.3)],(0,1.2,1.45),'y',14),'dk')          # 備胎（車頭蓋上）
reg(box('pad',.2,.08,.8,(-.55,1.22,-.2),b=.01),'w');reg(box('paddle',.08,.04,1.1,(.6,1.2,-.2),b=0),'w',id=62)  # 船槳（照留）
for z in(1.05,-1.05):
    for s in(-1,1):reg(lathe('tire',[(-.12,WR*.6),(-.14,WR*.9),(-.1,WR),(.1,WR),(.14,WR*.9),(.12,WR*.6)],(s*.82,WR,z),'x',16),'dk');reg(lathe('hub',[(-.08,.2),(.08,.22)],(s*.9,WR,z),'x',10),'b')
cur[0]='ir_prop'      # 原點＝鉸鏈（車尾）
reg(box('arm',.1,.1,.7,(0,0,-.35),b=.02),'m')
reg(lathe('hb',[(-.08,.06),(.06,.06)],(0,0,-.72),'z',8),'brass')
for k in range(3):a=k*2*pi/3;reg(box('bl',.06,.22,.02,(math.cos(a)*.12,math.sin(a)*.12,-.74),(0,0,a),b=0),'brass',id=63)
cur[0]='ir_mg'        # 原點＝伺服座
reg(lathe('post',[(-.4,.05),(0,.05)],(0,0,0),'y',8),'m')
reg(box('srv',.22,.2,.25,(0,.08,-.05),b=.02),'d')
reg(box('rcv',.1,.12,.6,(0,.24,.15),b=.01),'dk')
reg(lathe('brl',[(0,.035),(.55,.03),(.6,.04)],(0,.26,.45),'z',8),'dk')
reg(lathe('drm',[(-.07,.13),(.07,.13)],(-.12,.22,.1),'x',10),'m')
reg(box('shd',.45,.3,.03,(0,.3,.4),b=.01),'d')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
