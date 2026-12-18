# 新單位：Igel 刺蝟 小型履帶自爆車（第一代・接管兵器改裝・雜魚）。（2026-12-17 依主人鐵則重做：原本單輪造型沒有動力源）
# 低矮菱形車體、兩側包覆式履帶，前艙裝炸藥、後艙一具小型二行程汽油引擎（散熱柵、排氣管、油箱蓋），
# 原本拖在後面的控制電纜被拆掉，改裝一根短天線和一顆紅色感測鏡。成群出現、衝到身邊自爆。
# 模型鍵：z_hub 車體（含炸藥艙與引擎艙）、z_whl 左右履帶。原點在車體中心、離地 .32。執行：python igel.py（在 scout.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import dome,dmount
cur[0]='z_hub'
# 中央車體：前後斜面，前艙（炸藥）比後艙（引擎）低
R=[sect(z,w,t,b,2.8) for z,w,t,b in[(-.85,.3,.05,-.14),(-.65,.36,.2,-.16),(.35,.36,.18,-.16),(.75,.3,.04,-.12),(.85,.22,-.04,-.1)]]
reg(loft('body',R),'a',40)
# 前艙炸藥蓋板與警示條
reg(box('lid',.56,.04,.6,(0,.2,.2),b=.01),'b',id=10)
for i in range(3):reg(box('hz',.56,.045,.06,(0,.205,-.02+i*.2),b=0),'red' if i%2==0 else 'brass',id=11)
# 後艙引擎：散熱柵、排氣管與消音器、油箱蓋、起動拉繩座
for i in range(5):reg(box('grill',.42,.03,.035,(0,.235,-.35-i*.07),b=0),'dk',id=12)
reg(poly('exh',[(.22,.12,-.55),(.3,.26,-.68),(.3,.36,-.76)],.035,n=6),'dk',id=13)
reg(lathe('muff',[(0,.06),(.16,.06)],(.3,.22,-.62),'z',8),'m',id=14)
reg(lathe('cap',[(0,.05),(.04,.05)],(-.2,.235,-.55),'y',8),'brass',id=15)
# 天線與感測鏡（AI 痕跡只放這裡）
reg(poly('ant',[(-.25,.2,-.7),(-.27,.62,-.74)],.01,n=4),'m',id=16)
reg(box('sens',.14,.05,.1,(0,.1,.62),b=.01),'d',id=17)
dome((0,.125,.62),.075)                          # 遙控頭的迷你圓頂感測罩
cur[0]='z_whl'
# 包覆式履帶：兩側菱形履帶框，外側一排履帶板與誘導輪
for s in(-1,1):
    x=s*.46
    reg(box('trk',.2,.32,1.6,(x,-.02,0),b=.05,seg=2,taper=.85),'dk',40)
    for i in range(12):reg(box('shoe',.21,.02,.07,(x,.145,-.66+i*.12),b=0),'m',id=20)
    for i in range(12):reg(box('shoeb',.21,.02,.07,(x,-.185,-.66+i*.12),b=0),'m',id=20)
    for z in(-.72,.72):reg(lathe('idl',[(-.12,.13),(.12,.13)],(x,-.02,z),'x',10),'d',id=21)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
