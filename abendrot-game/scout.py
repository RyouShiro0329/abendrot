# 新單位：Späher 窺伺者 偵察型（第三代 AI 原生）。氣墊偵察艇：低矮楔形艇身坐在橡膠氣墊裙上，
# 艇尾一具大型導管風扇推進，艇身中段一根三節伸縮感測桅（標定時升起），艇首小砲塔裝雙聯 20 公釐機砲。
# 模型鍵：s_hull 艇身、s_fan 導管風扇外殼、s_prop 風扇葉片（遊戲內轉動）、s_tur 砲塔、s_gun 機砲、s_mast 伸縮桅與感測頭。
# 執行：python scout.py（在 plane.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='s_hull'
# 氣墊裙：一圈分段橡膠袋（艇身原點在甲板下方，裙底約 y=-.52）
def skirt(z,w,y0,y1):return sect(z,w,y1,y0,n=2.6,N=22,nb=4)
SK=[(2.35,.5,-.42,-.02),(2.15,1.05,-.5,0),(1.6,1.32,-.52,0),(-1.6,1.32,-.52,0),(-2.2,1.18,-.5,0),(-2.45,.9,-.45,0)]
reg(loft('skirt',[skirt(*s) for s in SK]),'dk',50)
for i in range(9):
    z=-2.1+i*.53
    for s in(-1,1):reg(box('fing',.05,.34,.36,(s*1.34,-.33,z),rot=(0,0,s*-.12),b=.015),'dk',id=20)
# 楔形艇身：前低後高，上甲板平
H=[(2.5,.35,.2,-.02,3),(2.2,.9,.32,-.04,3.2),(1.4,1.2,.42,-.04,3.6),(-.6,1.24,.5,-.04,3.8),(-1.9,1.2,.52,-.04,3.6),(-2.4,1.0,.5,0,3.2)]
reg(loft('hull',[sect(z,w,t,b,n=n,N=26) for z,w,t,b,n in H]),'a',35)
# 甲板護板、側面進氣柵、把手
reg(box('deck',1.6,.06,2.4,(0,.5,-.4),b=.02),'b')
for s in(-1,1):
    reg(box('sideplate',.06,.3,2.6,(s*1.22,.22,-.2),rot=(0,0,s*.25),b=.015),'c')
    for i in range(4):reg(box('vent',.04,.05,.5,(s*1.255,.3-i*.07,-1.3),rot=(0,0,s*.25),b=0),'dk',id=21)
    reg(poly('rail',[(s*.95,.52,1.0),(s*1.0,.62,.9),(s*1.0,.62,-.2),(s*.95,.52,-.3)],.025,n=4),'m',id=22)
# 艇首感測窗（AI 控制痕跡：一條細長紅色感測縫，只放這一處）
reg(box('nose',1.1,.16,.2,(0,.22,2.3),rot=(-.5,0,0),b=.02),'d')
reg(box('slit',.7,.035,.05,(0,.27,2.39),rot=(-.5,0,0),b=0),'red',id=23)
# 風扇支架與桅座
for s in(-1,1):reg(box('pylon',.18,.75,.5,(s*.62,.82,-2.0),rot=(0,0,s*-.35),b=.03),'b')
reg(box('mastbase',.55,.32,.6,(0,.66,-.75),b=.04,seg=2),'d')
reg(lathe('mastcol',[(.6,.2),(.85,.2),(.9,.16)],(0,0,-.75),'y',12),'m')
# 排氣與油箱
for s in(-1,1):reg(lathe('tank',[(-.4,.001),(-.35,.16),(.35,.16),(.4,.001)],(s*.62,.62,.35),'z',10),'w',id=24)
reg(poly('exh',[(.35,.55,-1.4),(.45,.75,-1.6),(.45,.9,-1.62)],.06,n=6),'dk')

def lathe_open(name,prof,ax='z',n=28):
    R=[]
    for t,r in prof:
        R.append([{'z':(math.cos(2*pi*(j+.5)/n)*r,math.sin(2*pi*(j+.5)/n)*r,t),'y':(math.cos(2*pi*(j+.5)/n)*r,t,math.sin(2*pi*(j+.5)/n)*r)}[ax] for j in range(n)])
    return loft(name,R,cap=False)
cur[0]='s_fan'
# 導管風扇外殼（原點在風扇中心）
reg(lathe_open('duct',[(-.35,.86),(-.3,.95),(.3,.95),(.38,.9),(.38,.82),(-.35,.82),(-.35,.86)]),'a',40)
reg(lathe_open('lip',[(.36,.9),(.36,.97),(.42,.97),(.42,.9),(.36,.9)]),'m',id=30)
for i in range(4):
    a=i*pi/2+pi/4;reg(box('strut',.06,.82,.08,(math.sin(a)*.41,math.cos(a)*.41,-.15),rot=(0,0,-a),b=.01),'m',id=31)
reg(lathe('hub',[(-.4,.001),(-.35,.2),(.05,.22),(.15,.16),(.25,.001)],(0,0,0),'z',14),'d')
# 尾舵兩片
for s in(-1,1):reg(box('rud',.06,1.5,.5,(s*.32,0,-.65),b=.015,taper=.85),'b')
reg(box('guard',1.7,.05,.05,(0,0,-.42),b=0),'dk',id=32)

cur[0]='s_prop'
for i in range(5):
    a=i*2*pi/5;sn,cs=math.sin(a),math.cos(a)
    reg(box('bl',.16,.62,.03,(-sn*.47,cs*.47,0),rot=(0,.35,a),b=.006,taper=.7),'dk',id=33)

cur[0]='s_tur'
# 小砲塔：扁平鑄造圓頂
reg(lathe('tb',[(-.12,.001),(-.1,.5),(.12,.52),(.25,.42),(.32,.001)],(0,0,0),'y',20),'a',45)
reg(box('mant',.5,.26,.2,(0,.12,.48),b=.03,seg=2),'d')
reg(box('scope',.14,.14,.22,(.28,.3,.2),b=.02),'dk');reg(box('lens',.1,.08,.02,(.28,.3,.32),b=0),'red',id=40)

cur[0]='s_gun'
for s in(-1,1):
    reg(lathe('brl',[(0,.05),(1.1,.04),(1.12,.055),(1.3,.055),(1.32,.04)],(s*.12,0,0),'z',10),'m')
    reg(box('feed',.12,.12,.35,(s*.12,0,.05),b=.015),'dk',id=41)
reg(box('cradle',.42,.16,.3,(0,0,0),b=.02),'b')

cur[0]='s_mast'
# 三節伸縮桅（原點在桅座頂端；完全伸出約 3.6 公尺），頂端感測頭
for i,(y0,y1,r) in enumerate([(0,1.3,.13),(1.2,2.5,.1),(2.4,3.4,.075)]):
    reg(lathe('st',[(y0,r),(y1,r)],(0,0,0),'y',12),'m' if i%2 else 'b',id=50+i)
    reg(lathe('cl',[(y1-.06,r+.025),(y1,r+.025)],(0,0,0),'y',12),'dk',id=53)
reg(box('head',.5,.36,.42,(0,3.58,0),b=.06,seg=2),'d')
reg(lathe('eye',[(0,.15),(.1,.15),(.12,.11)],(0,3.58,.2),'z',16),'dk',id=55)
reg(lathe('lens',[(.11,.1),(.13,.1)],(0,3.58,.2),'z',16),'red',id=56)
for s in(-1,1):reg(box('ear',.08,.3,.3,(s*.3,3.6,-.02),b=.02),'b',id=57)
reg(poly('whip',[(.12,3.76,-.1),(.12,4.4,-.15)],.012,n=4),'m',id=58)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
