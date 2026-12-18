# 新單位：Geier 禿鷲 雙尾桁俯衝轟炸無人機（第三代 AI 原生・空中轟炸）。中央短艙前端一顆紅色感測鏡，
# 艙尾推進螺旋槳，直翼加雙尾桁、尾端水平安定面相連，翼下各掛一枚炸彈。高空繞圈，俯衝投彈後拉起。
# 模型鍵：b_hull 中央短艙＋尾翼、b_wingL／b_wingR 左右主翼（含尾桁與炸彈）、b_prop 推進槳（遊戲內繞 z 轉）、b_bomb 兩枚炸彈（投彈後隱藏）。
# 執行：python bomber.py（在 drone.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import dome,dmount
cur[0]='b_hull'
R=[sect(z,w,t,b,2.6) for z,w,t,b in[(-1.6,.28,.3,-.25),(-1.0,.42,.45,-.4),(.4,.46,.5,-.42),(1.4,.38,.36,-.34),(2.0,.2,.15,-.18)]]
reg(loft('pod',R),'a',40)
reg(lathe('nose',[(0,.2),(.12,.16),(.18,.001)],(0,-.02,2.0),'z',12),'d',id=10)
dome((0,-.18,1.7),.18,up=-1)                      # 機鼻下方倒掛的圓頂感測罩（俯衝瞄準）
reg(box('dorsal',.3,.25,1.2,(0,.55,-.3),b=.04,taper=.7),'b',id=12)
reg(lathe('cowl',[(-2.0,.22),(-1.6,.3)],(0,0,0),'z',12),'m',id=13)
# 水平安定面（連接兩根尾桁）與兩片垂直尾翼
reg(box('hstab',3.0,.06,.6,(0,.15,-4.5),b=.02),'b',id=14)
for s in(-1,1):reg(box('fin',.06,.9,.7,(s*1.45,.55,-4.5),b=.02,taper=.6),'b',id=15)
# 動力源（2026-12-17 鐵則）：艙尾直列引擎的排氣管與機腹散熱器進氣口
for s in(-1,1):
    for i in range(3):reg(poly('exh',[(s*.38,.22,-.9-i*.22),(s*.5,.22,-.98-i*.22)],.04,n=6),'dk',id=16)
reg(box('rad',.5,.25,.9,(0,-.48,-.6),b=.04,taper=.8),'d',id=17)
for i in range(4):reg(box('rgrill',.4,.02,.04,(0,-.6,-.25-i*.18),b=0),'dk',id=18)
cur[0]='b_prop'
for i in range(3):
    a=i*2*pi/3;reg(box('bl',.1,1.0,.04,(math.sin(a)*.5,math.cos(a)*.5,0),rot=(0,0,-a),b=0,taper=.5),'dk')
reg(lathe('spin',[(-.05,.12),(.15,.001)],(0,0,0),'z',10),'m',id=20)
for key,s in(('b_wingL',1),('b_wingR',-1)):
    cur[0]=key
    reg(box('wing',4.0,.14,1.3,(s*2.3,.1,.1),b=.03,seg=2,taper=1),'a',id=30)
    reg(box('tip',.5,.1,.9,(s*4.45,.12,.05),b=.03,taper=.6),'b',id=31)
    reg(box('flap',2.4,.04,.3,(s*2.2,.08,-.62),b=0),'d',id=32)
    # 尾桁從主翼往後伸到水平安定面
    reg(lathe('boom',[(1.2,.16),(.5,.18),(-2.5,.12),(-4.4,.09)],(s*1.45,.05,0),'z',10),'b',id=33)
    # 翼下炸彈與掛架
    reg(box('pyl',.1,.25,.6,(s*2.6,-.12,.15),b=.01),'m',id=34)
cur[0]='b_bomb'
for s_ in(-1,1):
    reg(lathe('bomb',[(-.75,.001),(-.6,.1),(-.4,.18),(.35,.18),(.55,.1),(.65,.001)],(s_*2.6,-.45,.15),'z',10),'dk',id=35)
    for k in range(4):
        a=k*pi/2;reg(box('bfin',.02,.2,.25,(s_*2.6+math.sin(a)*.12,-.45+math.cos(a)*.12,-.6),rot=(0,0,a),b=0),'m',id=36)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
