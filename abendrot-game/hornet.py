# 新單位：Hornisse 胡蜂 共軸攻擊直升機（第三代 AI 原生・空中襲擊）。
# 細長裝甲機身沒有座艙玻璃（AI 駕駛），機鼻下方一顆感測球（紅色鏡片，唯一的 AI 痕跡），
# 機頂共軸雙層三葉旋翼（上下反轉，不需要尾旋翼），機尾一具導管推進風扇提供高速衝刺，
# 兩側短翼各掛一具火箭莢艙，機鼻下方雙聯 30 公釐機砲塔。
# 模型鍵：v_hull 機身、v_rot 旋翼主軸與槳轂、v_blade 單層旋翼（遊戲內兩層反向轉動）、v_tur 機砲塔、v_gun 雙聯機砲、v_pod 火箭莢艙、v_fan 尾部推進風扇葉片。
# 執行：python hornet.py（在 commander.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='v_hull'
# 機身：前段寬厚的裝甲艙，往後收成細尾桁
H=[(3.4,.18,.2,-.25,2.6),(3.0,.62,.55,-.62,2.8),(2.2,.9,.8,-.85,3.2),(1.0,1.0,.95,-.95,3.4),(-.4,.95,.92,-.9,3.4),(-1.4,.7,.7,-.62,3.0),(-2.4,.36,.42,-.3,2.6),(-4.2,.24,.3,-.16,2.4),(-5.2,.26,.34,-.18,2.4)]
reg(loft('body',[sect(z,w,t,b,n=n,N=26) for z,w,t,b,n in H]),'a',40)
# 機背整流罩（引擎）與兩側進氣口、排氣
reg(loft('cowl',[sect(z,w,t,0,n=3,cx=0,N=18) for z,w,t in [(1.3,.4,1.05),(.6,.62,1.32),(-.6,.6,1.3),(-1.5,.36,1.0)]]),'b',40)
for s in(-1,1):
    reg(lathe('intake',[(-.2,.001),(-.18,.22),(.25,.24),(.3,.17)],(s*.62,1.0,.7),'z',14),'d',id=10)
    reg(lathe('inlip',[(.26,.2),(.3,.2)],(s*.62,1.0,.7),'z',14),'dk',id=11)
    reg(poly('exh',[(s*.5,1.05,-1.1),(s*.75,1.1,-1.6),(s*.82,1.05,-1.85)],.11,n=8),'dk',id=12)
    # 側面裝甲板與檢修口
    reg(box('sideplate',.05,.7,1.9,(s*.98,.05,.6),rot=(0,0,s*-.05),b=.015),'c',id=13)
    for i in range(3):reg(box('rib',.04,.06,1.6,(s*.99,-.25+i*.28,.6),b=0),'dk',id=14)
# 短翼（向下微反角），翼尖有掛架
for s in(-1,1):
    reg(box('wing',1.8,.12,.9,(s*1.75,-.25,.1),rot=(0,0,s*.1),b=.03,taper=.8),'b',id=15)
    reg(box('pylon',.18,.35,.6,(s*2.2,-.48,.15),b=.02),'d',id=16)
# 機鼻下方感測球（紅色鏡片：唯一的 AI 痕跡）
reg(lathe('sens',[(-.3,.001),(-.25,.2),(.2,.22),(.3,.001)],(0,-.35,3.05),'z',16),'d',id=17)
reg(lathe('lens',[(.27,.12),(.31,.12)],(0,-.35,3.05),'z',16),'red',id=18)
# 尾桁：尾翼（V 尾）與導管推進風扇外殼
for s in(-1,1):reg(box('vtail',.08,1.1,.8,(s*.45,.75,-4.6),rot=(0,0,s*-.6),b=.02,taper=.7),'b',id=19)
reg(box('hstab',2.0,.07,.55,(0,.2,-4.3),b=.02,taper=.85),'b',id=20)
def lathe_open(name,prof,c,ax='z',n=26):
    R=[]
    for t,r in prof:
        R.append([(c[0]+math.cos(2*pi*(j+.5)/n)*r,c[1]+math.sin(2*pi*(j+.5)/n)*r,c[2]+t) for j in range(n)])
    return loft(name,R,cap=False)
reg(lathe_open('duct',[(-.3,.66),(-.25,.74),(.25,.74),(.3,.68),(.3,.6),(-.3,.6),(-.3,.66)],(0,.1,-5.55)),'a',40)
for i in range(3):
    a=i*2*pi/3;reg(box('strut',.05,.6,.06,(math.sin(a)*.32,.1+math.cos(a)*.32,-5.55),rot=(0,0,-a),b=.01),'m',id=21)
reg(lathe('hub',[(-.35,.001),(-.3,.15),(.1,.16),(.2,.001)],(0,.1,-5.55),'z',12),'d',id=22)
# 起落滑撬（收起在機腹）
for s in(-1,1):
    reg(poly('skid',[(s*.7,-.95,1.6),(s*.75,-1.05,1.3),(s*.75,-1.05,-.8),(s*.7,-.98,-1.0)],.05,n=6),'m',id=23)
    for z in(1.0,-.4):reg(poly('strut',[(s*.55,-.75,z),(s*.75,-1.05,z)],.04,n=5),'m',id=24)
# 主軸底座
reg(lathe('mastbase',[(1.28,.38),(1.45,.34),(1.55,.22)],(0,0,.1),'y',16),'m',id=25)

cur[0]='v_rot'
# 共軸主軸：兩層槳轂與連桿（原點在主軸底部）
reg(lathe('mast',[(0,.13),(1.55,.11)],(0,0,0),'y',12),'m')
for y in(.55,1.2):
    reg(lathe('hubd',[(y-.12,.05),(y-.1,.32),(y+.1,.32),(y+.12,.05)],(0,0,0),'y',16),'d',id=30)
    for i in range(3):
        a=i*2*pi/3+(.5 if y>1 else 0);reg(box('grip',.16,.12,.5,(math.sin(a)*.42,y,math.cos(a)*.42),rot=(0,a,0),b=.02),'b',id=31)
for i in range(4):
    a=i*pi/2;reg(poly('link',[(math.sin(a)*.2,.2,math.cos(a)*.2),(math.sin(a)*.24,.5,math.cos(a)*.24)],.025,n=4),'dk',id=32)
reg(lathe('cap',[(1.32,.12),(1.5,.09),(1.6,.001)],(0,0,0),'y',12),'dk',id=33)

cur[0]='v_blade'
# 單層三葉旋翼（半徑 5.2，原點在槳轂中心）
for i in range(3):
    a=i*2*pi/3;sn,cs=math.sin(a),math.cos(a)
    reg(box('bl',.42,.05,4.8,(sn*2.85,0,cs*2.85),rot=(0,a,0),b=.01,taper=.75),'dk',id=40)
    reg(box('tip',.44,.06,.25,(sn*5.15,0,cs*5.15),rot=(0,a,0),b=.01),'w',id=41)

cur[0]='v_tur'
# 機鼻下方機砲塔：扁平半球
reg(lathe('tb',[(-.3,.001),(-.28,.38),(-.05,.42),(.12,.3),(.18,.001)],(0,0,0),'y',18),'a',40)
reg(box('mant',.5,.24,.3,(0,-.12,.3),b=.03,seg=2),'d',id=50)

cur[0]='v_gun'
for s in(-1,1):
    reg(lathe('brl',[(0,.06),(1.4,.05),(1.42,.07),(1.6,.07),(1.62,.05)],(s*.13,0,0),'z',10),'m',id=51)
    reg(box('box',.14,.18,.4,(s*.13,-.02,.05),b=.015),'dk',id=52)
reg(box('cradle',.46,.2,.36,(0,0,0),b=.02),'b',id=53)
reg(poly('belt',[(.2,0,-.1),(.35,-.1,-.3),(.4,.05,-.6)],.05,n=5),'brass',id=54)

cur[0]='v_pod'
# 火箭莢艙：七管，前緣倒角（原點在莢艙中心，左右共用）
reg(lathe('pod',[(-.85,.001),(-.8,.26),(.6,.28),(.75,.24),(.78,.001)],(0,0,0),'z',16),'b',40)
for i in range(7):
    a=i*2*pi/6;r=0 if i==6 else .15
    reg(lathe('tube',[(.7,.055),(.8,.055)],(math.sin(a)*r,math.cos(a)*r,0),'z',8),'dk',id=60)
reg(lathe('band',[(.2,.29),(.3,.29)],(0,0,0),'z',16),'m',id=61)

cur[0]='v_fan'
for i in range(6):
    a=i*2*pi/6;sn,cs=math.sin(a),math.cos(a)
    reg(box('fb',.14,.44,.03,(-sn*.37,cs*.37,0),rot=(0,.4,a),b=.006,taper=.7),'dk',id=70)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
