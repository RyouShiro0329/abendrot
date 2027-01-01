# 座機火箭莢艙的臂座 p_rkmR、p_rkmL（莢艙本體沿用 u_pod）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
HD[0]=True      # 高面數（blender/blib.py）
for side,s in(('R',-1),('L',1)):
    cur[0]='p_rkm'+side;X=s*1.42
    reg(lathe('dr',[(.86,.28),(.9,.38),(1.3,.38),(1.34,.3)] if s>0 else [(-1.34,.3),(-1.3,.38),(-.9,.38),(-.86,.28)],ax='x',n=18),'d');ring((s*.87,0,0),.3,6,.03,'x')
    reg(loft('yoke',[sect(z,.2,.25,-.3,3,cx=X,N=14) for z in(-.4,-.3,.3,.4)]),'a',50)
    reg(lathe('tr',[(-.36,.12),(.36,.12)],(X,.05,.35),'x',12),'m')
    reg(tube('ho',[(X-s*.1,.2,-.3),(X,.32,0),(X+s*.05,.3,.3)],.03,6),'copper')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
