# 獨立新模型：7.5 公分 PaK 40（露天開腳砲架）＋AI 改造（p40_*），守河口橋、聖阿芒橋
# 改造重點：PaK 40 是拖曳砲，砲架上只能轉 65°。AI 保留車輪，在輪轂裡塞「輪轂馬達」，兩支駐鋤換成「動力腳輪」，
# 整門砲可以自己原地轉向、短距離換位（打完一輪往旁邊挪，像史實砲組換陣地）；
# 右腳架上綁一組小發電機與蓄電池，左腳架上一個斜彈槽（6 發靠重力滑到砲閂旁的托盤），短推彈器推彈入膛；防盾左邊紅色瞄準鏡。
# 座標：x 右、y 上（地面 y=0）、z 前；原點＝車軸中心下方地面。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import rifled_barrel
random.seed(40)
cur[0]='p40_pos'
reg(box('gd',18,.1,18,(0,-.05,-1.5),b=0),'d',kind=0,id=70)
for l in range(3):
    for k in range(11):
        a=(-50+100*(k+(l%2)*.5)/11)*pi/180
        if a>50*pi/180:continue
        reg(box('sb',.62,.24,.36,(math.sin(a)*3.0,.12+l*.22,1.2+math.cos(a)*1.6),(0,a,0),b=.06,seg=1),'canvas',id=75)
cur[0]='p40_car'
TY=.95
reg(lathe('axle',[(-1.0,.07),(1.0,.07)],(0,.42,0),'x',10),'m')
for s in(-1,1):
    reg(lathe('tire',[(-.1,.32),(-.12,.4),(.12,.4),(.1,.32)],(s*.92,.42,0),'x',16),'dk')
    reg(lathe('hubm',[(-.18,.2),(.18,.22)],(s*.92,.42,0),'x',12),'b')                  # 輪轂馬達
    reg(box('fin',.06,.5,.06,(s*1.12,.42,0),b=0),'dk')
    tz=-2.9;tx=s*1.55
    reg(loft('trail',[sect(-.3,.1,.62,.38,ax='z',cx=s*.3,N=8),sect(tz,.08,.32,.14,ax='z',cx=tx,N=8)]),'a')
    reg(box('cas',.2,.18,.22,(tx,.2,tz-.05),b=.02),'dk');reg(lathe('cw',[(-.05,.11),(.05,.11)],(tx,.11,tz-.05),'x',10),'m')   # 動力腳輪（取代駐鋤）
    reg(box('cm',.18,.18,.2,(tx,.38,tz+.15),b=.02),'b')
reg(box('cradle',.5,.4,.9,(0,TY-.25,0),b=.03,seg=2),'d')
for s in(-1,1):reg(box('ck',.06,.45,.6,(s*.22,TY-.05,-.05),b=.01),'a')
sheet(lambda u,v:((u-.5)*2.0,.5+.95*v,.45-.15*v),5,3,.04,'c')                         # 雙層防盾（外層，後傾避彈）
sheet(lambda u,v:((u-.5)*1.9,.55+.9*v,.35-.15*v),5,3,.03,'c')
reg(box('emot',.2,.2,.25,(.42,TY-.05,-.25),b=.02),'b');reg(box('tmot',.2,.2,.25,(-.42,TY-.25,-.2),b=.02),'b')
reg(lathe('sg',[(-.25,.05),(.2,.05)],(-.38,TY+.35,.3),'z',10),'dk');reg(lathe('ln',[(.2,.045),(.23,.045)],(-.38,TY+.35,.3),'z',10),'red',kind=3)
# 左腳架：斜彈槽（6 發），滑到砲閂左側托盤
for i in range(6):reg(lathe('rd',[(-.35,.05),(.1,.05),(.13,.04),(.3,.037),(.4,0)],(-.6-i*.12,.62-i*.035,-1.2-i*.25),'z',8),'brass',id=77)
reg(poly('ch',[(-1.35,.4,-2.7),(-.55,.6,-1.05)],.1,n=4),'m')
reg(box('tray',.15,.05,.5,(-.3,TY-.08,-.8),b=.01),'m')
reg(box('trbr',.20,.08,.56,(-.22,TY-.10,-.58),b=0),'dk')
piston((-.15,TY,-1.7),(-.15,TY,-1.05),.045,'d')
# 右腳架：小發電機與蓄電池
reg(box('gen',.4,.35,.55,(.95,.62,-1.6),(0,-.35,0),b=.03,seg=2),'a');reg(lathe('ex',[(.75,.03),(1.25,.03),(1.28,.05)],(1.08,0,-1.85),'y',8),'m')
reg(box('bat',.3,.25,.35,(1.2,.55,-2.2),(0,-.35,0),b=.02),'dk')
reg(box('ctl',.3,.4,.25,(.55,.8,-.8),b=.02),'a')
reg(tube('cb',[(.95,.62,-1.3),(.6,.6,-.95),(.42,.8,-.35)],.03,4),'dk')
cur[0]='p40_gun'      # 原點＝耳軸（y .95）
reg(rifled_barrel('brl',[(-.05,.1),(.4,.09),(.45,.07),(3.0,.055),(3.05,.06)],(0,0,0),n=14,r_in=.042,depth=.38,twist=.95,g_amp=.005),'b')
mz=lathe('mz',[(3.0,.09),(3.05,.12),(3.3,.12),(3.35,.09)],(0,0,0),n=12);cut(mz,lathe('bo',[(2.92,.05),(3.42,.05)],(0,0,0),n=12));cut(mz,box('sl',.32,.07,.09,(0,0,3.18),b=0));reg(mz,'dk')
reg(box('br',.28,.3,.42,(0,0,-.35),b=.03,seg=2),'m')
for y in(.17,-.15):reg(lathe('rc',[(-.3,.05),(.8,.05)],(0,y,0),n=8),'m')
reg(box('fir',.1,.1,.12,(.18,.03,-.45),b=.01),'dk')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
