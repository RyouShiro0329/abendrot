# 新單位：Spinne 蜘蛛 四足機槍爬蟲（第三代 AI 原生・地面雜魚）。扁圓甲殼身、四條細長多節腿，
# 背上一座小砲塔架雙聯機槍，前方一排紅色感測點。四台一群、快速橫移繞著你點放，裝甲薄，機砲的好靶子。
# 模型鍵：n_body 甲殼、n_tur 砲塔、n_gun 雙聯機槍、n_up 大腿、n_lo 小腿、n_ft 足尖。原點在身體中心。
# 執行：python spider.py（在 bomber.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='n_body'
R=[sect(z,w,t,b,2.4) for z,w,t,b in[(-.75,.3,.12,-.12),(-.55,.5,.28,-.2),(0,.6,.34,-.24),(.45,.5,.28,-.2),(.65,.3,.12,-.12)]]
reg(loft('shell',R),'a',40)
for i in range(4):reg(box('rib',1.0-abs(i-1.5)*.15,.04,.06,(0,.3,-.4+i*.24),b=0),'d',id=10)
for i in range(3):reg(lathe('eye',[(0,.035),(.02,.035)],(-.1+i*.1,.08,.6),'z',8),'red',id=11)
for sx in(-1,1):
    for sz in(-1,1):reg(lathe('hip',[(-.1,.12),(.1,.12)],(sx*.45,-.05,sz*.4),'x',10),'m',id=12)
reg(box('belly',.6,.1,.8,(0,-.25,0),b=.02),'d',id=13)
# 動力源（2026-12-17 鐵則）：尾部引擎艙、散熱柵、一根朝上的短排氣管
reg(box('eng',.5,.3,.36,(0,.12,-.72),b=.04),'b',id=14)
for i in range(4):reg(box('grill',.42,.02,.04,(0,.28,-.6-i*.07),b=0),'dk',id=15)
reg(poly('exh',[(.15,.2,-.86),(.16,.42,-.9),(.16,.5,-.88)],.035,n=6),'dk',id=16)
cur[0]='n_tur'
reg(lathe('tur',[(0,.22),(.12,.2),(.2,.12),(.24,.001)],(0,0,0),'y',12),'b',40)
cur[0]='n_gun'
for s in(-1,1):reg(lathe('brl',[(0,.03),(.6,.026),(.62,.04),(.68,.04)],(s*.07,0,0),'z',8),'dk')
reg(box('rcv',.24,.12,.26,(0,0,.02),b=.02),'d',id=20)
reg(box('belt',.08,.1,.14,(.15,-.03,-.04),b=.01),'brass',id=21)
cur[0]='n_up'
reg(legloft([(0,.07,.07,-.07),(-.1,.09,.09,-.08),(-.55,.06,.06,-.06),(-.7,.07,.07,-.07)]),'b',40)
reg(lathe('kn',[(-.08,.08),(.08,.08)],(0,-.7,0),'x',10),'m',id=30)
cur[0]='n_lo'
reg(legloft([(0,.06,.06,-.06),(-.15,.07,.07,-.07),(-.7,.04,.04,-.04),(-.9,.03,.05,-.03)]),'d',40)
cur[0]='n_ft'
reg(box('tip',.08,.16,.12,(0,.08,0),b=.01,taper=.5),'dk')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
