# 座機背部裝備 2：57 公釐肩砲（T-045）：p_g57m（固定雙耳架）、p_g57（砲尾機匣與 5 發備彈架）、p_g57b（獨立後座長管與空心砲口）
# 參考史實英國 6-pounder / 美軍 M1 57mm L/50 反戰車砲，配合鐵鷲二型車頂掛點
# 預覽匯出（不覆蓋 bl.js）：blender --background --python abendrot-game/back_g57.py -- --out <json路徑>
import os,sys,math,json
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

HD[0]=True
PY=1.60    # 砲耳軸高度（高過車長塔頂，俯仰射界清楚）
PZ=-0.68   # 掛點 Z 中心

# ---------------- 1. 固定雙耳俯仰架 p_g57m ----------------
cur[0]='p_g57m'
for s in(-1,1):
    z_f=-.77 if s>0 else -.58
    reg(poly('lg',[(s*.70,.84,z_f),(s*.68,1.22,z_f+.02),(s*.36,1.38,PZ)],.042,n=8),'d',id=18)
    reg(poly('lg2',[(s*.36,1.38,PZ),(s*.61,1.22,-1.04),(s*.61,.84,-1.12)],.038,n=8),'d',id=19)
    reg(box('ft',.14,.08,.16,(s*.70,.88,z_f),(0,0,-s*.45),.015),'m',id=20)
    reg(box('f2',.14,.08,.16,(s*.61,.88,-1.12),(0,0,-s*.35),.015),'m',id=21)
    # 雙側粗耳軸柱
    reg(box('ear',.10,.30,.28,(s*.30,PY-.07,PZ),b=.02,seg=2),'b',id=22)
    reg(lathe('epin',[(-.04,.065),(.04,.065)],(s*.36,PY,PZ),'x',12),'brass',id=23)
reg(poly('cr',[(-.36,1.38,PZ),(.36,1.38,PZ)],.046,n=8),'d',id=24)
reg(lathe('base',[(1.34,.34),(1.40,.38),(1.44,.32)],(0,0,PZ),'y',20),'m',id=25)
piston((0,1.00,-1.10),(0,1.44,PZ-.26),.046,'d')
reg(tube('cab',[(0,.92,-1.08),(.12,1.16,-.98),(.18,1.40,PZ-.18)],.025,6),'copper',id=26)

# ---------------- 2. 砲尾搖籃與 5 發備用彈架 p_g57 ----------------
cur[0]='p_g57'
# 粗實半封閉搖籃（一體鑄造，帶側面加強筋）
rec=loft('rec',[sect(PZ+z,w,t,b,3.4,cx=0,N=20) for z,w,t,b in(
    (-.56,.19,PY+.18,PY-.16),
    (-.44,.25,PY+.22,PY-.20),
    (.14, .26,PY+.22,PY-.20),
    (.54, .23,PY+.19,PY-.17),
    (.68, .18,PY+.16,PY-.15),
)])
reg(rec,'a',50,id=30)
# 滑栓式砲閂＋開閂曲柄
reg(box('brc',.30,.26,.24,(0,PY+.02,PZ-.62),b=.02,seg=2),'m',id=31)
reg(poly('bh',[(0.14,PY+.06,PZ-.66),(.26,PY+.14,PZ-.66),(.28,PY+.28,PZ-.62)],.024,n=6),'dk',id=32)
ico((.29,PY+.30,PZ-.61),.034,'red',2)
# 砲尾護肩框（擋住後座彈殼）
reg(poly('grd',[(-.22,PY+.14,PZ-.52),(-.22,PY+.20,PZ-.84),(.22,PY+.20,PZ-.84),(.22,PY+.14,PZ-.52)],.022,n=6),'dk',id=33)

# 下方緊湊駐退復進筒（暗鐵色，不往前伸出突兀長桿！）
reg(lathe('rcp',[(-.42,.08),(-.36,.105),(.54,.105),(.60,.08)],(0,PY-.22,PZ),'z',14),'dk',id=35)
# 左側 (+x) 5 發 57mm 水平待發彈架（露出的黃銅彈藥，kind=9 固定原色！）
reg(box('rk',.14,.16,.52,(.32,PY+.08,PZ-.08),b=.015),'d',id=38)
for i in range(5):
    z0=PZ-.30+i*.11
    reg(lathe('rd',[(-.05,.028),(.09,.028),(.14,.018),(.21,.007)],(.40,PY+.08,z0),'z',10),'brass',kind=9,id=110+i)
    reg(poly('rkl',[(.34,PY+.08,z0),(.40,PY+.08,z0)],.016,n=5),'dk',id=39)
# 頂部小型砲手瞄準盒＋銅液壓管
reg(box('opt',.18,.14,.24,(-.16,PY+.27,PZ+.16),b=.015),'d',id=42)
reg(lathe('olens',[(.08,.045),(.13,.04)],(-.16,PY+.27,PZ+.18),'z',10),'teal',id=43)
reg(tube('ho',[(.22,PY-.12,PZ-.34),(.30,PY-.18,PZ-.52),(.16,PY-.20,PZ-.44)],.022,6),'copper',id=44)
# 砲管導套前環
reg(lathe('col',[(PZ+.60,.14),(PZ+.66,.185),(PZ+.96,.185),(PZ+1.02,.14)],(0,PY+.02,0),'z',18),'d',id=46)
bolts([(math.cos(a)*.145,PY+.02+math.sin(a)*.145,PZ+.99) for a in[i*pi/3 for i in range(6)]],.022,'m',id=9)

# ---------------- 3. 57mm L/50 長砲管與空心制退器 p_g57b ----------------
cur[0]='p_g57b'
c=(0,PY+.02,0)
# 階梯漸細長砲管（延伸約 2.8m，肩砲剪影超帥！）
reg(lathe('brl',[
    (PZ+.64,.130),
    (PZ+1.06,.122),
    (PZ+1.12,.100),
    (PZ+1.82,.088),
    (PZ+1.86,.076),
    (PZ+2.64,.064),
    (PZ+2.72,.064),
],c,'z',18),'b',id=60)
for z in(PZ+1.26,PZ+1.44,PZ+2.10,PZ+2.36):
    r_b=.106 if z<PZ+1.8 else .076
    reg(lathe('rg',[(z-.022,r_b-.01),(z-.018,r_b),(z+.018,r_b),(z+.022,r_b-.01)],c,'z',16),'dk',id=61)
# 真正空心雙室制退器（內凹深黑砲膛 ≥ 0.22 m！）
mz=lathe('mz',[
    (PZ+2.68,.075),
    (PZ+2.74,.110),
    (PZ+2.86,.112),
    (PZ+2.88,.088),
    (PZ+2.94,.112),
    (PZ+3.06,.108),
    (PZ+3.10,.085),
],c,'z',18)
cut(mz,box('sl',.34,.085,.065,(0,PY+.02,PZ+2.82),b=0))
cut(mz,box('sl2',.34,.085,.065,(0,PY+.02,PZ+2.98),b=0))
cut(mz,lathe('bore',[(PZ+2.65,.052),(PZ+3.18,.052)],c,'z',16))
reg(mz,'dk',35,2,id=64)
reg(lathe('in',[(PZ+2.58,.05),(PZ+2.68,.05)],c,'z',12),'dk',kind=0,id=65)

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
