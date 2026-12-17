# 新單位：Igel 刺蝟 自爆輪（第三代 AI 原生・雜魚）。單輪自爆機器人：外圈一個帶胎紋的大輪子滾動前進，
# 輪子中間是不轉的炸藥艙，兩側掛高爆炸藥罐，前方一顆紅色感測眼，後面拖一根平衡尾桿。成群出現、衝到身邊自爆。
# 模型鍵：z_whl 輪胎（遊戲內繞 x 軸轉）、z_hub 炸藥艙。原點在輪心。執行：python igel.py（在 scout.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
def lathe_open(name,prof,n=32):
    R=[[(t,math.cos(2*pi*(j+.5)/n)*r,math.sin(2*pi*(j+.5)/n)*r) for j in range(n)] for t,r in prof]
    return loft(name,R,cap=False)
cur[0]='z_whl'
# 輪胎截面沿 x 軸旋轉：外胎面、胎肩、內緣
reg(lathe_open('tire',[(-.22,.4),(-.25,.48),(-.22,.55),(-.12,.58),(.12,.58),(.22,.55),(.25,.48),(.22,.4),(-.22,.4)]),'dk',45)
for i in range(18):
    for s in(-1,1):
        a=2*pi*(i+(.5 if s>0 else 0))/18;reg(box('lug',.19,.05,.11,(s*.1,math.cos(a)*.595,math.sin(a)*.595),rot=(a,0,0),b=.008),'dk',id=10)
# 輪框：內圈鋼框與六根輪輻（輪輻只在外側，炸藥艙兩側露出）
reg(lathe_open('rim',[(-.2,.36),(-.2,.41),(.2,.41),(.2,.36),(-.2,.36)]),'m',id=11)
for s in(-1,1):
    for i in range(6):
        a=2*pi*i/6+.25;reg(box('spoke',.04,.34,.06,(s*.21,math.cos(a)*.2,math.sin(a)*.2),rot=(-a,0,0),b=.008),'b',id=12)
cur[0]='z_hub'
# 不轉的炸藥艙：扁圓筒、前面感測眼、上方天線、兩側炸藥罐、後方平衡尾桿
reg(lathe('drum',[(-.18,.001),(-.17,.25),(-.12,.29),(.12,.29),(.17,.25),(.18,.001)],(0,0,0),'x',18),'a',45)
reg(box('cowl',.3,.2,.34,(0,.2,.1),b=.04,seg=2),'b')
reg(lathe('eye',[(0,.08),(.07,.08),(.09,.05)],(0,.2,.25),'z',12),'dk',id=20);reg(lathe('lens',[(.08,.055),(.095,.055)],(0,.2,.25),'z',12),'red',id=21)
for s in(-1,1):
    reg(lathe('can',[(-.13,.001),(-.12,.1),(.12,.1),(.13,.001)],(s*.31,-.02,0),'x',12),'w',id=22)
    reg(lathe('band',[(-.03,.105),(.03,.105)],(s*.31,-.02,0),'x',12),'brass',id=23)
    reg(lathe('fuse',[(0,.025),(.08,.02)],(s*.31,.1,0),'y',6),'red',id=24)
reg(poly('ant',[(-.08,.28,-.05),(-.1,.62,-.12)],.01,n=4),'m',id=25)
reg(poly('tail',[(0,-.05,-.22),(0,-.25,-.55),(0,-.42,-.78)],.03,n=6),'d',id=26)
reg(lathe('tw',[(-.04,.07),(.04,.07)],(0,-.45,-.8),'x',10),'dk',id=27)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
