# 獨立新模型：敵方背掛榴彈砲（b_how）、座機背掛曲射砲（p_how）。執行：python backgun.py（在 indep.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='b_how'
# turret-back mount (local origin on the mount; barrel points +z, the part is tilted up in game)
reg(box('base',1.1,.18,1.0,(0,-.35,-.2),b=.03),'d')
for s in(-1,1):reg(sheet(lambda u,v,s=s:(s*.42,-.3+.62*v,-.6+.9*u-.15*v),3,3,.05,'a'),'a');reg(lathe('tr',[(-.06,.14),(.06,.14)],(s*.46,.15,0),'x',12),'m')
reg(box('cradle',.5,.42,1.2,(0,.1,.1),b=.04,seg=2),'b')
reg(lathe('brl',[(.6,.16),(1.4,.14),(2.4,.12),(2.6,.115)],(0,.12,0),n=14),'m')
mz=lathe('mz',[(2.55,.13),(2.6,.18),(2.85,.18),(2.9,.13)],(0,.12,0),n=12);cut(mz,box('sl',.45,.1,.12,(0,.12,2.72),b=0));cut(mz,lathe('bo',[(2.4,.08),(3.1,.08)],(0,.12,0),n=10));reg(mz,'dk',35,2)
for y in(.36,-.12):reg(lathe('rc',[(-.45,.07),(-.4,.09),(.9,.09),(.95,.06)],(0,y,0),n=10),'m')
reg(box('breech',.44,.4,.45,(0,.12,-.6),b=.04,seg=2),'dk')
for i in range(3):reg(lathe('sh',[(-.25,.075),(.15,.075),(.28,.04),(.34,.01)],(-.35+i*.12,-.18,-.75),'z',10),'brass' if i!=1 else 'red',id=80+i)
reg(box('rack',.5,.08,.36,(-.23,-.26,-.72),b=.01),'dk')
HD[0]=True      # 高面數（blender/blib.py）
cur[0]='p_how'
# compact breech-loading mortar on a yoke, armoured ammo box beside it
reg(box('yoke',.7,.12,.6,(0,-.28,-.1),b=.02),'d')
for s in(-1,1):reg(box('arm',.08,.5,.3,(s*.3,-.05,0),b=.015),'a');reg(lathe('tr',[(-.05,.1),(.05,.1)],(s*.33,.08,0),'x',10),'m')
reg(lathe('tube',[(-.5,.13),(-.4,.15),(1.3,.13),(1.4,.15),(1.55,.15),(1.6,.12)],(0,.08,0),n=14),'b')
for z in(.1,.6):reg(lathe('bd',[(z-.03,.16),(z+.03,.16)],(0,.08,0),n=14),'m',id=84)
reg(box('ammo',.26,.3,.5,(.42,-.15,-.15),b=.02),'c');reg(box('lid',.28,.04,.52,(.42,.02,-.15),b=.01),'dk')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
