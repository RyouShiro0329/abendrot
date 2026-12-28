# 獨立新模型：8 公分 GrW 34 迫擊砲坑＋AI 改造（gw_*）
# 改造重點：底板裝在坑底的轉盤上（原本的方向螺桿只有幾度，AI 要 360°）；兩腳架的高低螺桿換成伺服馬達；
# 12 發直立旋轉彈盤＋立柱上的投彈臂；坑邊有斜滾輪輸送槽從彈藥掩體把彈送下來，轉盤回到原位時補進彈盤。
# 電力：坑壁挖一個小龕放汽油小發電機，排氣管伸出地面。控制箱與蓄電池在對面坑壁。
# 座標：x 右、y 上（地面 y=0）、z 前（射擊方向）；原點＝坑中心、地面高度。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from pitline import *
from vkit import rifled_barrel
random.seed(34)
FY=-1.0   # 坑底
# ================= 坑與地面 =================
cur[0]='gw_pit'
gd=box('gd',12,1.5,12,(0,-.75,-1.5),b=0)
cut(gd,lathe('ph',[(FY,1.75),(1,1.75)],(0,0,0),'y',28))
cut(gd,box('niche',.9,.85,1.0,(-1.95,FY+.42,-.3),b=0))       # 發電機龕
cut(gd,box('ramp',.9,1.2,2.2,(0,FY+.6,-2.4),b=0))            # 後方出入坡道
reg(gd,'d',30,kind=0,id=70)
# 坑壁、坑底、後方坡道與發電機龕的內襯（地形會照 emplace.js 的 dig 開出坑口）
line([round_pit(0,0,1.76,FY),trench(0,-2.5,.9,2.0,FY,ends=(0,1)),trench(-1.95,-.3,.9,1.0,FY-.005,top=FY+.93)])
floor_disc(0,0,1.75,FY);slope(0,.88,-1.55,FY+.01,-3.5,-.06)
reg(box('nroof',.72,.06,1.1,(-2.15,FY+.9,-.3),b=0),'w',kind=6,id=88)      # 發電機龕的頂板（在地面下 10 公分）
for k in range(30):                                          # 坑緣沙包
    a=2*pi*k/30
    if abs(math.atan2(math.sin(a),math.cos(a))+pi/2)<.3 or abs(math.atan2(math.sin(a),math.cos(a))+.95)<.16:continue      # 坡道口、輸送槽經過的地方不堆
    for l in range(2):reg(box('sb',.55,.22,.32,(math.cos(a)*1.95,.11+l*.2,math.sin(a)*1.95),(0,-a+pi/2+(l%2)*.1,0),b=.05,seg=1),'canvas',id=75)
for k in range(16):a=2*pi*k/16;reg(box('wv',.05,abs(FY),.05,(math.cos(a)*1.72,FY/2,math.sin(a)*1.72),b=0),'w',kind=6,id=71)   # 坑壁木樁
# ================= 轉盤座（固定）、控制箱、蓄電池 =================
cur[0]='gw_base'
reg(lathe('rb',[(FY,1.0),(FY+.08,1.0),(FY+.1,.9)],(0,0,0),'y',24),'m')
reg(poly('gr',[(math.cos(i*pi/14)*.95,FY+.11,math.sin(i*pi/14)*.95) for i in range(28)],.03,cyc=True),'dk',id=60)
reg(box('ctl',.3,.6,.5,(1.5,FY+.3,-.6),(0,.4,0),b=.03,seg=2),'a');[reg(box('lv',.04,.03,.4,(1.36,FY+.42+i*.07,-.66),(0,.4,0),b=0),'dk',id=81) for i in range(4)]
for i in range(2):reg(box('bat',.28,.3,.22,(1.55,FY+.15,.1+i*.26),b=.02),'dk')
reg(tube('cb',[(1.4,FY+.05,-.4),(.8,FY+.05,-.2),(.0,FY+.12,0)],.035,4),'dk')
# ================= 發電機龕 =================
cur[0]='gw_gen'
reg(box('eng',.55,.45,.5,(-2.0,FY+.25,-.35),b=.03,seg=2),'a');reg(lathe('fw',[(-.05,.18),(.05,.18)],(-1.7,FY+.3,-.35),'x',12),'m')
reg(box('alt',.3,.3,.3,(-2.0,FY+.3,.05),b=.02),'b')
reg(tube('ex',[(-2.1,FY+.45,-.45),(-2.15,FY+.8,-.5),(-2.2,0,-.55),(-2.2,.7,-.55)],.04,6),'m');reg(lathe('ec',[(.7,.0),(.72,.08),(.78,.06),(.8,0)],(-2.2,0,-.55),'y',8),'dk')
for s in(-1,1):reg(box('ecst',.02,.10,.02,(-2.2+s*.035,.70,-.55),b=0),'m')
reg(tube('gc',[(-1.75,FY+.1,-.1),(-1.0,FY+.04,.3),(1.3,FY+.04,.3),(1.45,FY+.1,.1)],.035,4),'dk')
# ================= 彈藥掩體與斜滾輪輸送槽 =================
cur[0]='gw_feed'
SX,SZ=1.6,-3.3
reg(box('roof',1.9,.25,1.5,(SX,.62,SZ),(.18,0,0),b=.05,seg=1),'w',kind=6)
reg(box('bw',1.8,.6,.12,(SX,.3,SZ-.68),b=.01),'w',kind=6,id=81);[reg(box('sw',.12,.6,1.3,(SX+s*.85,.3,SZ),b=.01),'w',kind=6,id=81) for s in(-1,1)]
for x in(-.8,.8):
    for z in(-.6,.6):reg(box('po',.1,.6,.1,(SX+x,.3,SZ+z),b=0),'w',kind=6,id=77)
for i in range(6):reg(box('ab',.5,.18,.35,(SX-.35+(i%2)*.6,.1+(i//2)*.19,SZ-.1),b=.01),'w',kind=6,id=78)
CV=[(SX-.2,.35,SZ+.6),(1.15,.1,-1.6),(.75,FY+.35,-.75)]
reg(poly('cv',CV,.12,n=4),'m')
for t in range(9):
    u=t/8;p=[CV[0][j]+(CV[2][j]-CV[0][j])*u for j in range(3)];reg(box('rl',.26,.03,.03,(p[0],p[1]+.08,p[2]),(0,-.45,0),b=0),'dk',id=79)
for t in range(3):u=.2+t*.3;p=[CV[0][j]+(CV[2][j]-CV[0][j])*u for j in range(3)];reg(lathe('rd',[(-.15,.04),(.2,.04),(.3,0)],(p[0],p[1]+.12,p[2]),'z',6),'d',id=80)
reg(box('cm',.18,.18,.2,(SX-.4,.45,SZ+.55),b=.02),'b')
# ================= 轉盤上的一切（會轉）：底板、砲管、兩腳架、彈盤、投彈臂立柱 =================
cur[0]='gw_tt'
reg(lathe('tt',[(FY+.1,.85),(FY+.16,.85)],(0,0,0),'y',24),'d')
reg(box('bp',.5,.06,.5,(0,FY+.2,-.25),(0,.785,0),b=.01),'dk')
TB=(0,FY+.22,-.25);EL=math.radians(60);L=1.14
MZ=(0,TB[1]+math.sin(EL)*L,TB[2]+math.cos(EL)*L)
reg(rifled_barrel('tube',[(0,.048),(L-.05,.045),(L-.02,.056),(L,.055)],(0,0,0),'z',12,r_in=.032,depth=.32,rifled=False),'b')
bpy.context.view_layer.update();T0=bpy.context.collection.objects[-1];T0.matrix_world=Matrix.Translation(P(*TB))@Matrix.Rotation(-EL,4,'X')@T0.matrix_world
mid=(0,TB[1]+math.sin(EL)*.75,TB[2]+math.cos(EL)*.75)
for s in(-1,1):reg(poly('bip',[mid,(s*.35,FY+.17,.55)],.022),'m')
reg(poly('scr',[mid,(0,FY+.4,.45)],.025),'dk');reg(box('emot',.12,.12,.15,(0,FY+.42,.45),b=.01),'b')        # 高低螺桿換伺服
reg(box('tmot',.18,.18,.2,(.7,FY+.25,0),b=.02),'b')                                                          # 方向伺服（咬底座齒環）
DC=(-.6,0,-.3)
reg(lathe('dst',[(FY+.16,.08),(-.45,.06)],(DC[0],0,DC[2]),'y',10),'dk')
reg(lathe('drum',[(-.46,.32),(-.42,.32)],(DC[0],0,DC[2]),'y',18),'m')
for i in range(12):a=i*pi/6;reg(lathe('rd2',[(-.42,.035),(-.1,.04),(.05,.04),(.12,0)],(DC[0]+math.cos(a)*.24,0,DC[2]+math.sin(a)*.24),'y',6),'d',id=86)
reg(lathe('apost',[(FY+.16,.04),(.5,.035)],(-.3,0,.15),'y',8),'dk');reg(box('ahd',.12,.12,.12,(-.3,.5,.15),b=.01),'m')
cur[0]='gw_arm'       # 投彈臂（會擺）：原點＝立柱頂
reg(box('arm',.06,.06,.52,(0,0,.23),b=.006),'m');reg(poly('rod',[(0,0,.46),(0,-.3,.46)],.014),'dk')
reg(box('grip',.1,.07,.08,(0,-.32,.46),b=.006),'dk');reg(lathe('gb',[(-.28,.035),(.0,.04),(.06,0)],(0,-.36,.46),'y',6),'d')
piston((0,-.2,-.08),(0,-.01,.12),.025,'d')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
