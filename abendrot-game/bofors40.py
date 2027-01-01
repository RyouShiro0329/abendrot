# 座機新武器：40 公釐機關砲（博福斯 40mm L/60 為原型，T-045）
# 零件：p_bof（肩鼓、機匣、立式彈夾漏斗、4發黃銅橋夾、復進護筒、拋殼槽）、p_bob（獨立後座長砲管＋空心喇叭消焰器）
# 以右臂（-x）為準建模，裝左臂時鏡像；後半截做短避免抬高時掃到大腿
# 預覽匯出（不覆蓋 bl.js）：blender --background --python abendrot-game/bofors40.py -- --out <json路徑>
import os,sys,math,json
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

HD[0]=True
X=-1.42

def shoulder(r=.38):
    reg(lathe('dr',[(-1.4,r-.08),(-1.36,r),(-.9,r),(-.86,r-.1)],ax='x',n=18),'d')
    ring((-.87,0,0),r-.08,6,.03,'x')

# ---------------- 機匣與供彈機構 p_bof ----------------
cur[0]='p_bof'
shoulder(.38)

# 主機匣（一體成型圓肩鑄造長匣，z = -0.58 ~ +0.74）
rec=loft('rec',[sect(z,w,t,b,3.4,cx=X,N=20) for z,w,t,b in(
    (-.58,.18,.21,-.23),
    (-.46,.27,.29,-.32),
    (.08, .29,.32,-.34),
    (.52, .26,.28,-.30),
    (.74, .21,.22,-.22),
)])
gouge(rec,(X-.28,.08,.18),.085,(.7,1,1.1))
reg(rec,'a',50,id=20)

# 後膛閉鎖塊與開閂曲柄（明確交代後膛運作）
reg(loft('brc',[sect(z,w,t,b,3.4,cx=X,N=16) for z,w,t,b in(
    (-.84,.14,.15,-.16),
    (-.76,.19,.20,-.21),
    (-.56,.19,.20,-.21),
)]),'m',id=24)
reg(poly('bh',[(X-.14,.06,-.82),(X-.22,.14,-.86),(X-.24,.26,-.82)],.026,n=6),'dk',id=25)
ico((X-.24,.28,-.81),.036,'red',2)

# 博福斯招牌：上方立式梯形供彈漏斗（Hopper）＋4 發垂直 40mm 黃銅彈夾（kind=9，不跟塗裝變色）
reg(box('hop_b',.30,.12,.36,(X,.34,.02),b=.015),'d',id=30)
for sx in(-.145,.145):
    reg(box('hop_w',.032,.46,.32,(X+sx,.60,.02),(0,0,-sx*.35),.008),'b',id=31)
for sz in(-.155,):
    reg(box('hop_f',.28,.46,.032,(X,.60,.02+sz),b=.008),'b',id=32)
# 漏斗頂部外擴導唇＋前側開放導軌（看得見裡面 4 發黃銅彈藥，不穿牆）
for sx in(-.175,.175):
    reg(poly('hlip',[(X+sx,.82,-.14),(X+sx,.82,.18)],.022,n=6),'m',id=33)
# 橋夾背板（把 4 發串在一起）
reg(box('clip',.03,.42,.08,(X,.62,-.11),b=.005),'dk',id=34)
# 4 發露出的 40mm 砲彈（黃銅彈殼＋固定原色 kind=9，不跟塗裝變色）
for i in range(4):
    ry=.44+i*.112
    reg(lathe('sh',[(-.16,.042),(.10,.042),(.15,.028),(.23,.010)],(X,ry,-.01),'z',12),'brass',kind=9,id=110+i)
    reg(lathe('rim',[(-.175,.046),(-.16,.046)],(X,ry,-.01),'z',10),'m',kind=9,id=120+i)

# 下方重型復進筒＋雙導軌護箍＋液壓油管
reg(lathe('rcp',[(-.14,.095),(.0,.13),(.72,.13),(.80,.095)],(X,-.33,.20),'z',14),'m',id=40)
reg(lathe('rcr',[(.76,.062),(1.16,.062)],(X,-.33,.20),'z',10),'x',kind=2,id=41)
for z in(.02,.52):
    reg(poly('bnd',[(X-.26,-.18,z),(X-.28,.12,z),(X-.18,.28,z),(X+.18,.28,z),(X+.28,.12,z),(X+.26,-.18,z)],.022,n=6),'c',id=42)
reg(tube('ho',[(X+.20,-.22,-.36),(X+.30,-.10,-.58),(X+.26,.12,-.68),(X+.14,.18,-.58)],.026,6),'copper',id=43)

# 右側復進/裝填手輪（移到側裝甲板前端 z=+0.56，不穿模）
W=[(X-.30,-.06+.105*math.cos(a),.56+.105*math.sin(a)) for a in[2*pi*i/10 for i in range(10)]]
reg(tube('wh',W,.017,5,True),'red',kind=2,id=46)
reg(poly('wa',[(X-.19,-.06,.56),(X-.31,-.06,.56)],.020,n=6),'dk',id=47)
for a in(0,pi/2):
    reg(poly('ws',[(X-.30,-.06+.105*math.cos(a),.56+.105*math.sin(a)),(X-.30,-.06-.105*math.cos(a),.56-.105*math.sin(a))],.012,n=5),'dk',id=48)
# 下方前向拋殼槽（空彈殼從下方掉出，不擋視野）
reg(box('ej',.20,.14,.28,(X,-.38,-.42),(.35,0,0),.015),'dk',id=49)

# 砲管護套座（銜接後座長管）
reg(lathe('col',[(.66,.17),(.72,.215),(.98,.215),(1.04,.17)],(X,.03,0),'z',18),'d',id=52)
bolts([(X+math.cos(a)*.17,.03+math.sin(a)*.17,1.02) for a in[i*pi/3 for i in range(6)]],.024,'m',id=9)

# ---------------- 獨立後座長砲管 p_bob（空心喇叭消焰器） ----------------
cur[0]='p_bob'
c=(X,.03,0)
# 博福斯經典階梯漸細長管（z = 0.72 ~ 2.58）
reg(lathe('brl',[
    (.72,.155),
    (1.06,.148),
    (1.12,.122),
    (1.58,.112),
    (1.62,.092),
    (2.12,.082),
    (2.16,.068),
    (2.58,.062),
],c,'z',18),'b',id=60)
# 散熱加強環
for z in(1.24,1.40,1.76,1.94):
    r_b = .130 if z<1.6 else .096
    reg(lathe('rg',[(z-.022,r_b-.012),(z-.018,r_b),(z+.018,r_b),(z+.022,r_b-.012)],c,'z',16),'dk',id=61)
# 前準星托環
reg(box('fsb',.06,.09,.08,(X,.11,2.44),b=.008),'m',id=62)
reg(box('fst',.022,.07,.04,(X,.18,2.44),b=.004),'dk',id=63)
# 經典錐形喇叭消焰器（真正空心內凹 ≥ 0.22 m！）
fh=lathe('fh',[
    (2.52,.075),
    (2.58,.088),
    (2.64,.082),
    (2.86,.135),
    (2.88,.125),
],c,'z',20)
cut(fh,lathe('bore',[(2.56,.048),(2.95,.102)],c,'z',18))
reg(fh,'dk',35,2,id=64)
reg(lathe('in',[(2.50,.046),(2.58,.046)],c,'z',12),'dk',kind=0,id=65)

# 輸出模式：有 --out 就單獨存預覽檔（不動 bl.js）
out=bake()
argv=sys.argv
if '--out' in argv:
    path=argv[argv.index('--out')+1]
    os.makedirs(os.path.dirname(os.path.abspath(path)),exist_ok=True)
    open(path,'w').write(json.dumps(out))
    print('PREVIEW_SAVED',path)
    if '--blend' in argv:
        bpy.ops.wm.save_as_mainfile(filepath=argv[argv.index('--blend')+1])
else:
    d=json.loads(open('bl.js').read().split('=',1)[1])
    d.update(out)
    open('bl.js','w').write('export const BL='+json.dumps(d))
