# 新單位：導彈基地設施（第三代 AI 原生・任務目標）。
# Raketensilo 導彈井：混凝土井口環、兩片厚重井蓋（向兩側翻開）、井內升起一枚大型彈道導彈；
# Radarstation 雷達站：鋼構塔座加大型拋物面雷達（持續旋轉），活著時導彈井更準、更快。
# 模型鍵：o_silo 井口、o_door 井蓋（左右共用、遊戲內鏡像）、o_rkt 導彈（原點在彈體中心）、j_mast 雷達塔、j_dish 雷達天線。
# 執行：python silo.py（在 train.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='o_silo'
reg(lathe('collar',[(0,3.4),(.6,3.3),(.7,2.3),(.2,2.2),(-.3,2.2)],(0,0,0),'y',28),'w',30)
reg(lathe('pad',[(0,5.2),(.12,5.1),(.12,3.4)],(0,0,0),'y',28),'c',id=10)
for s in(-1,1):reg(box('hinge',.5,.5,4.6,(s*2.4,.85,0),b=.05),'d',id=11)
for i in range(8):
    a=i*pi/4+pi/8;reg(box('bolt',.2,.1,.4,(math.sin(a)*2.9,.68,math.cos(a)*2.9),rot=(0,a,0),b=0),'m',id=12)
reg(box('stripe1',.9,.04,.3,(0,.71,2.95),b=0),'red',id=13)
reg(box('vent',1.2,1.0,1.0,(3.9,.5,2.6),b=.05),'b',id=14)
cur[0]='o_door'
# 井蓋：半圓厚板，原點在鉸鏈（往 -x 延伸）
reg(box('lid',2.3,.35,4.4,(-1.15,0,0),b=.06,seg=2),'a',40)
for k in range(3):reg(box('rib',2.0,.12,.18,(-1.15,.22,-1.4+k*1.4),b=.02),'d',id=20)
reg(box('mark',1.2,.03,.5,(-1.2,.19,0),b=0),'x',id=21)
cur[0]='o_rkt'
reg(lathe('body',[(-4.4,.001),(-4.3,.6),(-4.0,.75),(2.6,.75),(3.6,.55),(4.4,.001)],(0,0,0),'y',16),'c',40)
reg(lathe('band',[(1.8,.78),(2.0,.78)],(0,0,0),'y',16),'red',id=30)
reg(lathe('noz',[(-4.6,.55),(-4.3,.4)],(0,0,0),'y',12),'dk',id=31)
for k in range(4):
    a=k*pi/2;reg(box('fin',.06,1.2,.9,(math.sin(a)*.95,-3.6,math.cos(a)*.95),rot=(0,a,0),b=0,taper=.6),'d',id=32)
cur[0]='j_mast'
# 雷達塔：四腳鋼構、頂部平台、底部設備棚
for x,z in((-1.2,-1.2),(1.2,-1.2),(1.2,1.2),(-1.2,1.2)):reg(poly('leg',[(x,0,z),(x*.45,6.0,z*.45)],.1,n=6),'d',id=40)
for y in(1.5,3.2,4.7):
    k=1-y/6*.55
    for a,b_ in(((-1.2,-1.2),(1.2,-1.2)),((1.2,-1.2),(1.2,1.2)),((1.2,1.2),(-1.2,1.2)),((-1.2,1.2),(-1.2,-1.2))):reg(poly('brace',[(a[0]*k,y,a[1]*k),(b_[0]*k,y,b_[1]*k)],.05,n=4),'m',id=41)
reg(box('deck',1.8,.15,1.8,(0,6.05,0),b=.02),'b',id=42)
reg(box('shed',2.6,1.6,2.0,(2.4,.8,0),b=.04),'b',id=43)
reg(box('shroof',2.8,.12,2.2,(2.4,1.65,0),b=.02),'d',id=44)
cur[0]='j_dish'
reg(lathe('dish',[(0,.001),(.25,1.0),(.55,1.7),(.75,2.1),(.7,2.15),(.45,1.65),(.15,.9),(-.05,.001)],(0,0,0),'z',20),'c',40)
reg(poly('feed',[(0,0,0),(0,0,1.7)],.05,n=6),'m',id=50)
reg(box('horn',.25,.25,.3,(0,0,1.8),b=.02),'red',id=51)
reg(box('yoke',.5,.9,.5,(0,-.9,-.3),b=.04),'d',id=52)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
