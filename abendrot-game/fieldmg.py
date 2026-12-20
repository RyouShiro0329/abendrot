# 獨立新模型：野戰機槍陣地（胸牆後）＋AI 改造的雙聯 MG 42 三腳伺服台（fm_*）
# 和托布魯克坑的差別：露天、可搬動。原本的 MG 34／42 三腳架（Lafette 34）保留三支腳，槍架頭換成伺服轉台＋高低搖架；
# 電力靠拖在地上的電纜，接到後方淺坑裡的雙輪小發電機拖車（排氣管冒煙）。
# 座標：x 右、y 上、z 前（射擊方向）；原點＝三腳架轉軸、地面。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
random.seed(42)
# ================= 胸牆（沙包弧牆）與地面 =================
cur[0]='fm_wall'
for l in range(4):
    R=1.7-l*.04;n=13
    for k in range(n):
        a=(-62+124*(k+(l%2)*.5)/n)*pi/180
        if a>62*pi/180:continue
        reg(box('sb',.62,.24,.36,(math.sin(a)*R,.12+l*.22,math.cos(a)*R),(0,a,0),b=.06,seg=1),'canvas',id=75)
reg(box('ground',14,.1,14,(0,-.05,-2.5),b=0),'d',kind=0,id=70)
for i in range(5):reg(box('sod',.9,.18,.5,(-1.4+i*.7,.07,-1.2-(i%2)*.2),(0,.2*(i-2),0),b=.07,seg=1),'w',kind=6,id=72)   # 挖出來的土
# ================= 三腳架（固定）與電纜 =================
cur[0]='fm_tri'
HY=.82
for f in((-.62,0,.55),(.62,0,.55),(0,0,-.85)):
    reg(poly('leg',[(0,HY-.05,0),f],.035),'d');reg(box('ft',.12,.04,.16,(f[0],.02,f[2]),b=.01),'dk')
reg(lathe('hub',[(HY-.15,.09),(HY,.09)],(0,0,0),'y',12),'m')
reg(box('cbx',.16,.2,.12,(0,.55,-.7),b=.01),'m')                                    # 後腳上的接線盒
reg(box('cbxst',.06,.30,.06,(0,.36,-.7),b=0),'dk')                                  # 接線盒固定腳
reg(tube('cab',[(0,.5,-.75),(0,.06,-1.0),(.3,.03,-1.8),(-.2,.03,-2.6),(.4,.03,-3.4),(1.2,.03,-4.0),(1.6,.25,-4.4)],.03,4),'dk')   # 拖地電纜
# ================= 槍架頭（會轉）：伺服轉台、搖架、雙聯 MG 42、軟式供彈槽、觀測鏡 =================
cur[0]='fm_head'
reg(lathe('tt',[(HY,.16),(HY+.1,.16)],(0,0,0),'y',16),'m')
reg(box('tmot',.14,.16,.18,(-.22,HY+.02,-.05),b=.02),'b');[reg(box('tf',.15,.015,.19,(-.22,HY-.04+i*.035,-.05),b=0),'dk',id=84) for i in range(4)]
for s in(-1,1):reg(box('yk',.04,.3,.16,(s*.13,HY+.25,0),b=.01),'a')
reg(box('tray',.5,.04,.32,(0,HY-.12,-.4),b=.01),'dk');reg(poly('tbr',[(0,HY-.1,-.25),(0,HY,-.05)],.025),'dk')   # 跟著轉的彈藥箱托架
for s in(-1,1):reg(box('can',.2,.28,.3,(s*.12,HY+.04,-.4),b=.02,seg=2),'b')
reg(box('emot',.12,.12,.14,(.2,HY+.28,-.05),b=.01),'b')
for y in(HY+.27,HY+.42):
    reg(box('rcv',.09,.1,.55,(0,y,-.02),b=.01),'dk')
    reg(lathe('jk',[(.25,.04),(.62,.04)],(0,y,0),'z',8),'m');[reg(box('jh',.085,.02,.04,(0,y+.04,.3+j*.07),b=0),'dk',id=83) for j in range(5)]
    reg(lathe('mb',[(.62,.012),(.72,.012),(.74,.022),(.78,.022)],(0,y,0),'z',6),'dk')
    reg(box('stk',.06,.08,.25,(0,y-.02,-.38),b=.01),'d');reg(box('sol',.06,.06,.09,(.07,y-.04,-.15),b=.01),'b')
for s,y in((-1,HY+.27),(1,HY+.42)):reg(tube('fc',[(s*.12,HY+.18,-.4),(s*.16,HY+.22,-.25),(-.12,y,-.08),(-.05,y,-.04)],.035,4),'canvas',id=85)
reg(box('ps',.08,.08,.12,(-.17,HY+.56,.02),b=.01),'m');reg(lathe('pl',[(.06,.03),(.08,.03)],(-.17,HY+.56,.02),'z',8),'red',kind=3)
reg(poly('pp',[(-.17,HY+.5,.0),(-.15,HY+.3,0)],.02),'dk')
# ================= 小發電機拖車（後方淺坑） =================
cur[0]='fm_gen'
GX,GZ=1.9,-4.9
for s in(-1,1):reg(lathe('wh',[(-.06,.24),(.06,.24)],(GX+s*.48,.24,GZ),'x',14),'dk');reg(lathe('hb',[(-.08,.08),(.08,.08)],(GX+s*.48,.24,GZ),'x',8),'m')
reg(box('bed',.9,.08,1.0,(GX,.4,GZ),b=.01),'d');reg(poly('tow',[(GX,.38,GZ+.5),(GX,.15,GZ+1.2)],.03),'dk')
reg(box('eng',.5,.42,.55,(GX,.66,GZ-.15),b=.03,seg=2),'a');reg(box('alt',.4,.32,.35,(GX,.6,GZ+.3),b=.03),'b')
reg(box('rad',.46,.4,.05,(GX,.66,GZ-.45),b=.01),'dk')
reg(lathe('ex',[(.87,.04),(1.45,.04),(1.48,.06)],(GX+.2,0,GZ-.2),'y',8),'m')
reg(box('fuel',.2,.32,.12,(GX-.35,.6,GZ+.38),b=.02),'b')
for k in range(9):a=pi*(.1+.8*k/8);reg(box('sb2',.55,.22,.32,(GX+math.cos(a)*1.05,.11,GZ-math.sin(a)*.9),(0,a+pi/2,0),b=.05,seg=1),'canvas',id=76)
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
