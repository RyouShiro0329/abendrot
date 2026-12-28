# 車站燃料庫（模型鍵 y_dep）。武裝列車原本也在這個檔，2026-12-27 整列重做後移到 pzug.py，舊的已刪。
# 座標：x 左、y 上、z 前。執行：python train.py（在 spider.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='y_dep'
# 車站燃料庫：兩具臥式油槽架在混凝土托座上，中間泵房、管線與爬梯
for zz in(-1.9,1.9):
    reg(lathe('tank',[(-3.4,.001),(-3.3,1.0),(-3.0,1.45),(3.0,1.45),(3.3,1.0),(3.4,.001)],(0,1.9,zz),'x',18),'c',40)
    for xx in(-2.2,0,2.2):reg(box('saddle',.5,.75,2.4,(xx,.38,zz),b=.03),'w',id=100)
    reg(lathe('band',[(-1.2,1.48),(-1.05,1.48)],(0,1.9,zz),'x',18),'red',id=101)
reg(box('pump',1.6,1.8,1.4,(4.4,.9,0),b=.04),'b',id=102)
reg(box('roof',1.8,.12,1.6,(4.4,1.85,0),b=.02),'d',id=103)
for zz in(-1.9,1.9):reg(poly('pipe',[(3.4,.6,zz),(3.8,.6,zz*.6),(3.7,.9,0)],.09,n=6),'m',id=104)
reg(poly('ladder',[(-.5,.1,3.4),(-.5,3.3,2.6)],.04,n=4),'m',id=105)
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
