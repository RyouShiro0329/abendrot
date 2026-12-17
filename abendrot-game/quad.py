# 獨立新模型：四聯裝防空機槍（q_*）。執行：python quad.py（在 newunits.py 之後）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='q_base'
# low three-leg ground mount with spread feet and a central pivot column
reg(lathe('col',[(0,.34),(.08,.36),(.12,.24),(.5,.2),(.56,.26),(.62,.26)],(0,0,0),'y',16),'d')
for i in range(3):
    a=i*2*pi/3+.3;ex,ez=math.sin(a)*1.5,math.cos(a)*1.5
    reg(poly('leg',[(math.sin(a)*.25,.3,math.cos(a)*.25),(ex,.08,ez)],.07),'a')
    reg(lathe('foot',[(0,.2),(.05,.2),(.08,.1)],(ex,0,ez),'y',10),'m',id=30)
    reg(poly('spk',[(ex,.0,ez),(ex,-.2,ez)],.03),'dk',id=31)
reg(box('ammo',.42,.3,.28,(.9,.15,-.6),(0,.4,0),.02),'w',kind=5);reg(box('ammo2',.42,.3,.28,(1.0,.15,-.2),(0,.1,0),.02),'w',kind=5,id=33)
cur[0]='q_tur'
# traversing carriage: turntable, gunner's seat between two side frames, foot pedals, thin splinter shield
reg(lathe('tt',[(-.02,.5),(.04,.52),(.1,.46)],(0,0,0),'y',20),'m')
for s in(-1,1):reg(sheet(lambda u,v,s=s:(s*.42,.08+.7*v,-.4+.75*u-.15*v),3,3,.05,'a'),'a')
reg(box('seat',.34,.06,.3,(0,.42,-.5),b=.02),'w',kind=6);reg(box('back',.3,.3,.05,(0,.6,-.66),(.2,0,0),.02),'w',kind=6);reg(poly('sp',[(0,.1,-.45),(0,.4,-.5)],.035),'dk')
for s in(-1,1):reg(poly('ped',[(s*.15,.1,-.1),(s*.18,.12,.15)],.025),'dk')
reg(sheet(lambda u,v:((u-.5)*1.1,.35+.45*v,.55+.06*(2*u-1)**2),5,2,.03,'c'),'c');reg(box('slit',.3,.08,.06,(0,.62,.56),b=0),'dk')
cur[0]='q_gun'
# cradle with four air-cooled guns in a 2x2 box, side ammo drums, ring sight on a post (origin on the trunnion)
reg(box('cr',.6,.34,.7,(0,0,-.05),b=.03,seg=2),'d')
for x in(-.2,.2):
    for y in(-.12,.12):
        reg(box('rec',.12,.12,.6,(x,y,.05),b=.015),'m',id=40)
        reg(lathe('brl',[(.3,.04),(1.35,.032)],(x,y,0),n=8),'dk',id=41)
        reg(lathe('jk',[(.32,.06),(.85,.06)],(x,y,0),n=10),'m',id=42)
        reg(lathe('fh',[(1.3,.05),(1.42,.055)],(x,y,0),n=8),'dk',id=43)
for s in(-1,1):reg(lathe('drum',[(-.08,.16),(.08,.16)],(s*.42,0,-.05),'x',14),'b',id=44);reg(lathe('dc',[(-.09,.06),(.09,.06)],(s*.42,0,-.05),'x',8),'brass',id=45)
W=[(.0,.38+.12*math.cos(a),.25+.12*math.sin(a)) for a in[2*pi*i/10 for i in range(10)]];reg(tube('ring',W,.012,4,True),'dk');reg(poly('post',[(0,.17,.25),(0,.3,.25)],.015),'dk')
reg(poly('grip',[(-.12,-.1,-.4),(-.14,-.2,-.5)],.025),'dk');reg(poly('grip',[(.12,-.1,-.4),(.14,-.2,-.5)],.025),'dk')
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
