# 新單位：Mücke 蚊蚋 四旋翼機槍無人機（第三代 AI 原生・空中雜魚）。蛋形機身、四支斜臂末端是導管旋翼，
# 機腹吊一挺短機槍，機首一顆紅色感測眼。五台一群在 5～7 公尺低空繞著你打，裝甲很薄，機砲一掃就掉。
# 模型鍵：d_hull 機身與導管、d_prop 旋翼槳葉（遊戲內繞 y 轉，四組共用）、d_gun 機槍。原點在機身中心。
# 執行：python drone.py（在 walker.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import dome,dmount
cur[0]='d_hull'
# 蛋形機身（沿 z），上方一片裝甲背蓋
reg(lathe('body',[(-.5,.001),(-.45,.16),(-.25,.27),(.1,.28),(.35,.2),(.5,.001)],(0,0,0),'z',14),'a',40)
reg(box('top',.34,.06,.6,(0,.25,-.02),b=.02),'b',id=10)
dome((0,-.2,.22),.13,up=-1)                       # 機腹前方倒掛的小圓頂感測罩
reg(lathe('eyer',[(-.02,.1),(.02,.1)],(0,.02,.47),'z',10),'dk',id=12)
# 四支斜臂與導管（導管中心 (±.62, .1, ±.55)）
for sx in(-1,1):
    for sz in(-1,1):
        x,z=sx*.62,sz*.55
        reg(poly('arm',[(sx*.15,.05,sz*.12),(x,.1,z)],.04,n=6),'m',id=13)
        reg(lathe('duct',[(-.07,.24),(-.08,.27),(.07,.27),(.08,.24),(-.07,.24)],(x,.1,z),'y',16),'d',id=14)
        reg(lathe('hubm',[(-.06,.05),(.04,.05)],(x,.08,z),'y',8),'dk',id=15)
# 起落滑橇
for s in(-1,1):reg(poly('skid',[(s*.18,-.2,.25),(s*.2,-.36,.18),(s*.2,-.36,-.25),(s*.18,-.2,-.3)],.02,n=4),'m',id=16)
# 動力源（2026-12-17 鐵則）：機身後段一具小型二行程汽油引擎帶發電機，散熱鰭片、往後下方的排氣管
reg(lathe('eng',[(-.85,.001),(-.82,.14),(-.5,.17),(-.45,.12)],(0,-.02,0),'z',10),'d',id=17)
for i in range(4):reg(lathe('fin',[(-.78+i*.08,.19),(-.75+i*.08,.19)],(0,-.02,0),'z',10),'m',id=18)
reg(poly('exh',[(.08,-.1,-.8),(.1,-.18,-.95),(.1,-.2,-1.02)],.03,n=6),'dk',id=19)
cur[0]='d_prop'
for i in range(2):
    a=i*pi/2;reg(box('blade',.46,.015,.06,(0,0,0),rot=(a,0,0) if False else (0,a,0),b=0),'dk')
cur[0]='d_gun'
reg(box('rcv',.12,.12,.32,(0,0,0),b=.02),'d')
reg(lathe('brl',[(.1,.025),(.55,.022),(.57,.035),(.62,.035)],(0,.0,0),'z',8),'dk',id=20)
reg(box('mag',.08,.14,.12,(.09,-.03,-.05),b=.01),'brass',id=21)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
