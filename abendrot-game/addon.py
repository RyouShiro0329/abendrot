# 座機加掛裝甲（v0.61.0）：正面 p_adF、側面 p_adSR／p_adSL。以裝甲板的掛點為原點建模（遊戲裡掛在 plF／plR／plL 的群組下）
# 間隙裝甲做法：外層鋼板用支撐柱隔開主裝甲，邊緣有吊環與焊道。執行：python addon.py（在 longgun.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
HD[0]=True      # 高面數（blender/blib.py）
cur[0]='p_adF'
reg(box('pl',1.5,.72,.09,(0,0,.2),b=.02,seg=2),'c')
reg(box('lip',1.52,.08,.14,(0,.36,.2),(.25,0,0),.015),'a')
for x in(-.55,0,.55):
    for y in(-.22,.22):reg(lathe('sp',[(.06,.045),(.16,.045)],(x,y,0),'z',8),'dk',id=31)
bolts([(x,y,.25) for x in(-.65,-.2,.2,.65) for y in(-.27,.27)],.03,'x',9)
for x in(-.6,.6):reg(tube('lug',[(x-.06,.36,.2),(x,.44,.2),(x+.06,.36,.2)],.02,6),'dk')
for side,s in(('R',-1),('L',1)):
    cur[0]='p_adS'+side
    reg(box('pl',.08,.95,1.35,(s*.17,0,0),b=.02,seg=2),'c' if s>0 else 'a')
    reg(box('lip',.12,.08,1.37,(s*.17,.47,0),b=.015),'b')
    for z in(-.45,0,.45):
        for y in(-.3,.3):reg(lathe('sp',[(.06,.04),(.14,.04)] if s>0 else [(-.14,.04),(-.06,.04)],(0,y,z),'x',8),'dk',id=32)
    bolts([(s*.22,y,z) for z in(-.55,-.18,.18,.55) for y in(-.36,.36)],.028,'x',9)
    reg(poly('wd',[(s*.22,-.46,-.66),(s*.22,-.46,.66)],.015),'m')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
