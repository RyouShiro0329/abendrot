# 獨立新模型：勒弗雷機場的四聯裝輕防空砲（AI 改造）
#   fv_*：2 公分 Flakvierling 38 四聯裝。每管 20 發彈匣，沒人換匣 → 砲座兩側各一個「旋轉換匣器」（6 個彈匣的轉盤），
#         打空的彈匣由擺臂拔掉丟進收匣籃，轉盤轉下一個插上。反射瞄準鏡換成兩片搖架間橫樑上的小圓頂感測罩。
#   3.7 公分 FlaK 36（Opel 卡車，op_*）原本也在這裡，2026-12-27 整台重做，搬到 opel.py。
# 座標：x 右、y 上（地面 y=0）、z 前；原點＝砲座旋轉中心。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import dome,dmount,rifled_barrel
random.seed(38)
# ================= Flakvierling：陣地 =================
cur[0]='fv_pos'
reg(box('gd',16,.1,16,(0,-.05,0),b=0),'d',kind=0,id=70)
for l in range(3):
    for k in range(22):
        a=2*pi*(k+(l%2)*.5)/22
        if abs(math.atan2(math.sin(a),math.cos(a))+pi/2)<.35:continue
        reg(box('sb',1.08,.26,.42,(math.cos(a)*3.6,.12+l*.22,math.sin(a)*3.6),(0,-a+pi/2,0),b=.06,seg=1),'canvas',id=75)
for a in(pi/2,pi/2+2*pi/3,pi/2+4*pi/3):reg(poly('leg',[(0,.3,0),(math.cos(a)*1.6,.06,math.sin(a)*1.6)],.07),'a');reg(box('jk',.3,.12,.3,(math.cos(a)*1.6,.06,math.sin(a)*1.6),b=.02),'dk')
reg(lathe('base',[(.1,.45),(.45,.4),(.5,.5)],(0,0,0),'y',18),'d')
reg(box('cbx',.35,.4,.3,(1.5,.2,-1.2),b=.02),'a');reg(tube('cb',[(1.5,.05,-1.35),(2.5,.03,-2.2),(3.2,.03,-3.5),(4.5,.03,-5.5)],.035,4),'dk')
cur[0]='fv_car'        # 會轉：上砲架、四聯砲、換匣轉盤
TY=1.15
reg(lathe('ring',[(.5,.55),(.6,.55)],(0,0,0),'y',20),'m')
for s in(-1,1):reg(box('cr',.15,.75,.8,(s*.42,.9,-.1),b=.02),'a')
reg(box('tmot',.3,.3,.3,(0,.68,-.6),b=.02),'b');reg(box('emot',.22,.22,.28,(.6,1.0,-.35),b=.02),'b')
for sx in(-1,1):
    for sy in(-1,1):
        x,y=sx*.26,TY+sy*.2
        reg(box('rcv',.12,.16,.7,(x,y,-.1),b=.01),'dk')
        reg(rifled_barrel('br',[(.25,.03),(1.5,.022),(1.55,.032),(1.65,.032)],(x,y,0),'z',12,r_in=.020,depth=.22,twist=.8,g_amp=.003),'b',id=76)
        reg(box('mag',.05,.32,.14,(x+sx*.1,y+.0,-.05),b=.005),'m',id=77)      # 插在砲上的彈匣
    # 旋轉換匣器（每側一個，6 個彈匣）＋擺臂＋收匣籃
    cx=sx*.78
    reg(lathe('car',[(-.25,.32),(.25,.32)],(cx,TY,-.25),'z',16),'m')
    for i in range(6):a=i*pi/3;reg(box('mg',.05,.3,.14,(cx+math.cos(a)*.22,TY+math.sin(a)*.22,-.25),(0,0,a),b=.005),'d',id=78)
    reg(box('sw',.06,.06,.4,(sx*.6,TY+.35,-.2),(0,0,sx*.5),b=0),'dk');reg(box('bk',.35,.25,.3,(sx*.75,.62,-.45),b=.02),'dk')
# 圓頂感測罩：兩片搖架之間架一根橫樑（高過上排兩門砲的機匣），樑中央座圈上一顆小圓頂；整座砲架轉向目標，圓頂跟著看
reg(box('beam',.98,.08,.16,(0,TY+.36,-.2),b=.01),'d');[reg(box('bp',.08,.2,.14,(s*.46,TY+.28,-.2),b=.01),'d') for s in(-1,1)]
dome(dmount((0,TY+.4,-.2),.18,h=.06,motor=False),.18)
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
