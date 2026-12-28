# 獨立新模型：砲兵連發電機碉堡（gb_*），供電給 leFH 18／sFH 18 砲兵連（fh18.py）
# 人走了以後，砲兵連的所有伺服、推彈器、滾輪車都靠電。AI 不在每門砲旁放發電機（太吵、太好找），而是把原本的
# 連部掩蔽部改成一座半埋的發電機碉堡：兩台柴油發電機輪流運轉（一台壞了另一台接手），油槽、蓄電池組、配電盤，
# 地下電纜沿交通壕通到每個砲坑。觀測所的射擊諸元也在這裡用無線電收下、轉到各砲的電話線。
# 弱點：排氣管煙囪與散熱百葉（從外面看得到、會冒煙）、天線桿；炸掉碉堡整個砲兵連就停（蓄電池只撐約 1 分鐘）。
# 座標：x 右、y 上（地面 y=0）、z 前（朝砲兵連）；原點＝地板中心。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from pitline import *
random.seed(669)
FY=-1.4                        # 地板（半埋）
IX,IZ,IH=2.6,1.9,2.3           # 內部半寬、半深、高
T=.8                           # 牆厚
def hole(w,h,d,c):return box('cut',w,h,d,c,b=0)
# ================= 混凝土本體 =================
cur[0]='gb_shell'
# 後方坡道的土坡與盡頭的擋土板（地形會照 emplace.js 的 dig 開出坡道）
slope(-1.4,1.6,-IZ-T-.05,FY-.02,-7.1,-.12);reg(box('ew',1.9,.5,.1,(-1.4,-.25,-7.15),b=0),'w',kind=6,id=88)
for s in(-1,1):reg(box('rw',.3,1.6,5,(-1.4+s*.95,-.6,-IZ-T-2.6),b=.03),'a')       # 坡道擋土牆（以前放在 gb_earth，遊戲裡沒有）
for i in range(7):reg(box('step',1.5,.2,.6,(-1.4,FY+.1+i*.2,-IZ-T-.3-i*.6),b=.01),'a')
sh=box('sh',2*(IX+T),IH+T,2*(IZ+T),(0,FY+(IH+T)/2-T/2,0),b=.06)
cut(sh,hole(2*IX,IH+2,2*IZ,(0,FY+IH/2+1,0)))       # 內部挖空（頂部由 gb_roof 蓋）
cut(sh,hole(1.1,2.0,T*3,(-1.4,FY+1.0,-IZ-T/2)))               # 後門
cut(sh,hole(1.0,.7,T*3,(1.6,FY+IH-.5,-IZ-T/2)))               # 散熱進氣口
cut(sh,hole(.4,.4,T*3,(0,FY+.4,IZ+T/2)))                      # 前牆電纜孔
reg(sh,'a',30)
reg(box('door',1.0,1.9,.08,(-1.4,FY+.95,-IZ-T+.1),b=.01),'d')
for i in range(5):reg(box('lv',.95,.05,.12,(1.6,FY+IH-.75+i*.12,-IZ-T+.05),(.5,0,0),b=0),'dk',id=70)   # 進氣百葉
cur[0]='gb_roof'
reg(box('rf',2*(IX+T)+.2,.7,2*(IZ+T)+.2,(0,FY+IH+.35,0),b=.08),'a',30)
# ================= 覆土、交通壕、後方坡道 =================
cur[0]='gb_earth'
gd=box('gd',22,2,22,(0,-1,1),b=0)
cut(gd,box('pitc',2*(IX+T)+.6,3,2*(IZ+T)+.6,(0,-.5,0),b=0))
cut(gd,box('ramp',1.6,3,6,(-1.4,-.5,-IZ-T-3),b=0))
cut(gd,box('tr',1.0,3,7,(0,-.6,IZ+T+3.5),b=0))
reg(gd,'w',30,kind=0,id=71)
def se(c):return math.copysign(abs(c)**(2/3.0),c)     # 圓角方形
Rg=[]
for j,(w,d,y) in enumerate(((IX+T+.3,IZ+T+.3,FY+IH+.72),(IX+T+1.6,IZ+T+1.6,.6),(IX+T+3.2,IZ+T+3.2,.0))):
    Rg.append([(se(math.cos(2*pi*(i+.5)/24))*w,y,se(math.sin(2*pi*(i+.5)/24))*d) for i in range(24)])
mo=loft('mound',Rg,cap=False);cut(mo,box('rc',1.6,4,4,(-1.4,0,-IZ-T-1.5),b=0));cut(mo,box('vc',1.4,1.4,3,(1.6,FY+IH-.5,-IZ-T-1),b=0))
reg(mo,'w',25,kind=0,id=72)
# ================= 內部：兩台柴油發電機、油槽、蓄電池、配電盤 =================
cur[0]='gb_gen'
for x in(-1.2,1.1):
    z0=.1
    reg(box('skid',.9,.15,2.4,(x,FY+.08,z0),b=.02),'dk')
    reg(box('eng',.75,.8,1.2,(x,FY+.6,z0+.45),b=.04,seg=2),'b')
    for i in range(4):reg(box('cyl',.2,.18,.2,(x,FY+1.08,z0+.05+i*.28),b=.02),'b',id=73)
    reg(lathe('fw',[(-.08,.45),(.08,.45)],(x,FY+.6,z0-.3),'z',18),'m')
    reg(box('alt',.7,.7,.75,(x,FY+.55,z0-.75),b=.04,seg=2),'a')
    reg(tube('exh',[(x+.3,FY+1.1,z0+.6),(x+.35,FY+1.9,z0+.3),(.6,FY+IH-.15,-.4),(.6,FY+IH+.4,-.4)],.07,6),'m')
reg(lathe('stk',[(FY+IH+.3,.13),(2.3,.12),(2.35,.18),(2.5,.18)],(.6,0,-.4),'y',10),'m')   # 排氣煙囪（伸出覆土）
reg(box('cap',.5,.04,.5,(.6,2.7,-.4),b=.01),'dk')
reg(lathe('tank',[(-.9,.35),(.9,.35)],(-IX+.4,FY+.45,.0),'z',14),'d')                    # 油槽
reg(tube('fl',[(-IX+.6,FY+.6,.7),(-1.5,FY+.4,.9),(-1.2,FY+.5,.7)],.02,4),'dk')
for i in range(6):reg(box('bat',.3,.35,.25,(IX-.25,FY+.3+(i//3)*.45,-1.2+(i%3)*.3),b=.02),'dk')
cur[0]='gb_sw'
reg(box('swb',1.6,1.7,.3,(.1,FY+.95,IZ-.2),b=.02),'a')
for i in range(6):
    reg(box('brk',.12,.25,.08,(-.5+i*.24,FY+1.35,IZ-.37),b=.01),'dk')
    reg(box('lmp',.06,.06,.03,(-.5+i*.24,FY+1.6,IZ-.37),b=0),'red',kind=3,id=74)
for i in range(3):reg(lathe('mtr',[(-.03,.09),(.03,.09)],(-.35+i*.35,FY+.9,IZ-.37),'z',12),'canvas',kind=3)
reg(box('rad',.7,.5,.4,(IX-.45,FY+1.2,IZ-.35),b=.02),'dk');reg(lathe('knb',[(-.03,.04),(.03,.04)],(IX-.6,FY+1.2,IZ-.57),'z',8),'m')   # 無線電：收觀測所的諸元
reg(tube('cab',[(.1,FY+.2,IZ-.2),(0,FY+.2,IZ+.3),(0,FY+.25,IZ+T+.2)],.06,4),'dk')
# ================= 外部：天線桿、通往六個砲坑的地下電纜 =================
cur[0]='gb_ext'
AX,AZ=-IX-T-1.2,IZ+T+.6
reg(poly('mast',[(AX,-.2,AZ),(AX,7.5,AZ)],.05),'m')
for a in(0,2.1,4.2):reg(poly('guy',[(AX,5,AZ),(AX+math.cos(a)*3,0,AZ+math.sin(a)*3)],.01),'dk')
reg(poly('dip',[(AX-1.2,7.3,AZ),(AX+1.2,7.3,AZ)],.02),'m')
reg(tube('ac',[(AX,.0,AZ),(-IX,.0,IZ+.6),(IX-.45,FY+2.1,IZ+.2)],.025,4),'dk')
for i in range(6):
    a=(i-2.5)*.22
    reg(tube('pc',[(0,-.55,IZ+T+.4),(0,-.55,IZ+T+3),(math.sin(a)*5,-.5,IZ+T+3+math.cos(a)*5)],.03,4),'dk')
reg(box('jb',.6,.5,.4,(0,-.35,IZ+T+3),b=.02),'a')                                         # 交通壕裡的接線箱
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
