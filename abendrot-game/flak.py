# 獨立新模型：勒弗雷機場的輕防空砲兩種（AI 改造）
#   fv_*：2 公分 Flakvierling 38 四聯裝。每管 20 發彈匣，沒人換匣 → 砲座兩側各一個「旋轉換匣器」（6 個彈匣的轉盤），
#         打空的彈匣由擺臂拔掉丟進收匣籃，轉盤轉下一個插上。反射瞄準鏡換成兩片搖架間橫樑上的小圓頂感測罩。
#   op_*：3.7 公分 FlaK 36/37 裝在 Opel Blitz 卡車上。8 發彈夾 → 砲左側一個「彈夾漏斗」，車斗彈藥箱裡的彈夾由鏈條一夾一夾往上推。
#         卡車改無人載台：方向盤與踏板換成伺服連桿（看得到從駕駛室伸出的連桿箱），車窗用裝甲板封起來只留觀測窗（紅色鏡片）。
# 座標：x 右、y 上（地面 y=0）、z 前；原點＝砲座旋轉中心（卡車：後軸中心地面）。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import dome,dmount,tire,rifled_barrel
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
# ================= Opel Blitz＋3.7 公分 =================
cur[0]='op_truck'
reg(box('gd',14,.1,15,(0,-.05,1.2),b=0),'d',kind=0,id=70)
for z in(0,3.6):
    for s in(-1,1):tire(s*.9,.46,z,.46,.28,side=s,tread=16,key='a')
reg(box('frame',1.0,.18,5.6,(0,.75,1.6),b=.02),'dk')
reg(box('bed',2.2,.12,3.0,(0,1.1,-.1),b=.02),'a')
for s in(-1,1):reg(box('side',.06,.4,3.0,(s*1.08,1.35,-.1),b=.01),'a',id=79)
reg(box('tail',2.2,.4,.06,(0,1.35,-1.6),b=.01),'a',id=79)
reg(box('cab',2.0,1.1,1.4,(0,1.75,2.25),b=.05,seg=2),'a')
reg(box('hood',1.2,.75,1.4,(0,1.35,3.6),b=.08,seg=2),'a')
reg(box('grill',1.0,.6,.06,(0,1.3,4.32),b=.01),'dk');[reg(box('gl',.03,.55,.08,(-.42+i*.07,1.3,4.34),b=0),'m',id=80) for i in range(13)]
for s in(-1,1):sheet(lambda u,v,s=s:(s*(.6+.45*u),.9+.15*math.sin(pi*v)*u,2.95+1.4*v),3,3,.03,'a')   # 擋泥板
for s in(-1,1):reg(box('ap',.05,.6,1.0,(s*1.02,1.95,2.3),b=.01),'m',id=81)          # 車門窗裝甲板
reg(box('wsa',1.8,.5,.05,(0,2.1,2.97),(-.15,0,0),b=.01),'m');reg(box('slit',.9,.08,.04,(0,2.2,3.0),(-.15,0,0),b=0),'dk')   # 擋風玻璃封板＋觀測縫
reg(lathe('eye',[(.0,.07),(.04,.07)],(.35,2.2,3.0),'z',10),'red',kind=3)
reg(box('servo',.5,.35,.45,(-.55,1.4,1.45),b=.03),'b');reg(poly('rod',[(-.55,1.3,1.7),(-.5,1.0,2.6),(-.45,.8,3.6)],.03),'dk')   # 方向與踏板伺服連桿箱
reg(tube('exh',[(.5,.7,3.0),(.6,.6,1.0),(.95,.6,-.8),(1.0,.65,-1.4)],.05,6),'m')
reg(box('fuel',.5,.4,.6,(-.9,.75,.6),b=.03),'b')
reg(box('gen',.6,.5,.6,(.6,1.45,.95),b=.03,seg=2),'b')                               # 車斗前端的砲用發電機（取車子引擎的力）
for i in range(4):reg(box('amm',.45,.35,.6,(-.7+(i%2)*.0,1.35+(i//2)*.36,-.9+(i%2)*.65),b=.02),'w',kind=6,id=82)
cur[0]='op_car'        # 會轉：砲座、防盾、彈夾漏斗（原點＝車斗砲座中心，y 1.2）
reg(lathe('ped',[(1.16,.5),(1.3,.42),(1.7,.25),(1.8,.3)],(0,0,0),'y',16),'d')
for s in(-1,1):reg(box('ck',.1,.5,.7,(s*.25,2.0,0),b=.02),'a')
sheet(lambda u,v:((u-.5)*1.5,1.75+.7*v,.5-.15*v),4,2,.04,'c')
reg(box('tmot',.25,.25,.3,(.35,1.45,-.4),b=.02),'b')
reg(box('hop',.22,.7,.22,(-.35,2.55,-.25),b=.01),'m');[reg(box('clip',.18,.06,.2,(-.35,2.3+i*.08,-.25),b=0),'brass',id=83) for i in range(6)]
reg(poly('ch',[(-.7,1.4,-.9),(-.5,2.0,-.5),(-.35,2.3,-.25)],.07,n=4),'m')
reg(lathe('sg',[(-.15,.05),(.15,.05)],(.4,2.45,.25),'z',10),'dk');reg(lathe('ln',[(.15,.045),(.18,.045)],(.4,2.45,.25),'z',10),'red',kind=3)
cur[0]='op_gun'        # 原點＝耳軸（y 2.1）
reg(rifled_barrel('br',[(-.1,.06),(.5,.05),(2.4,.035),(2.6,.045)],(0,0,0),'z',14,r_in=.028,depth=.30,twist=.9,g_amp=.004),'b')
reg(box('rcv',.24,.28,.8,(0,0,-.2),b=.02,seg=2),'dk');reg(box('fd',.2,.12,.25,(-.18,.15,-.25),b=.01),'m')
reg(lathe('rec',[(-.3,.05),(.9,.05)],(0,-.15,0),'z',8),'m')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
