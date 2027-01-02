# 座機背部裝備 1：20 公釐雙聯防空機砲（T-045）：p_aa20m（固定底座）、p_aa20（旋轉砲身與雙彈鼓）、p_aa20b（雙聯空心長砲管）
# 參考史實 20mm FlaK 38 / 雙聯防空砲，配合鐵鷲二型車頂掛點（支腳避開天線、工具箱與帆布捲，參考 newarms.py 的 p_mrm）
# 預覽匯出（不覆蓋 bl.js）：blender --background --python abendrot-game/back_aa20.py -- --out <json路徑>
import os,sys,math,json
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

HD[0]=True
PY=1.62    # 砲耳軸高度（車頂以上，旋轉與俯仰不打到車長塔與煙囪）
PZ=-0.70   # 旋轉中心 Z（位於車頂引擎蓋上方）

# ---------------- 1. 固定底座架 p_aa20m（不旋轉，接實車頂） ----------------
cur[0]='p_aa20m'
for s in(-1,1):
    z_f=-.77 if s>0 else -.58   # 前腳左右錯開，讓開天線與工具箱
    reg(poly('lg',[(s*.70,.84,z_f),(s*.68,1.22,z_f+.02),(s*.42,1.38,PZ)],.042,n=8),'d',id=18)
    reg(poly('lg2',[(s*.42,1.38,PZ),(s*.61,1.22,-1.04),(s*.61,.84,-1.12)],.038,n=8),'d',id=19)
    reg(box('ft',.14,.08,.16,(s*.70,.88,z_f),(0,0,-s*.45),.015),'m',id=20)
    reg(box('f2',.14,.08,.16,(s*.61,.88,-1.12),(0,0,-s*.35),.015),'m',id=21)
# 中央鑄造轉盤座＋斜撐＋齒圈
reg(poly('cr',[(-.46,1.38,PZ),(.46,1.38,PZ)],.046,n=8),'d',id=22)
reg(lathe('ring_b',[(1.34,.42),(1.38,.48),(1.48,.48),(1.52,.40)],(0,0,PZ),'y',24),'m',id=23)
ring((0,1.43,PZ),.49,14,.024,'y','dk',24)
# 液壓/電源線從車頂連到轉盤
reg(tube('cab',[(0,.92,-1.08),(.10,1.16,-1.00),(.08,1.34,PZ-.26)],.028,6),'copper',id=25)

# ---------------- 2. 旋轉砲體與雙 60 發彈鼓 p_aa20 ----------------
cur[0]='p_aa20'
# 旋轉底盤＋雙側鑄造耳軸柱
reg(lathe('tur_b',[(1.48,.38),(1.52,.44),(1.58,.44),(1.62,.34)],(0,0,PZ),'y',22),'d',id=30)
for s in(-1,1):
    reg(box('ear',.10,.36,.32,(s*.38,PY+.06,PZ),b=.022,seg=2),'b',id=31)
    bolts([(s*.435,PY+.14,PZ+dz) for dz in(-.10,.10)],.024,'m',id=9)
    # 電動俯仰伺服馬達＋銅管
    reg(lathe('mot',[(-.08,.075),(.08,.075)],(s*.46,PY-.02,PZ-.16),'x',12),'m',id=32)
    reg(tube('mw',[(s*.46,PY-.02,PZ-.24),(s*.42,PY-.12,PZ-.34),(s*.22,1.52,PZ-.32)],.020,6),'copper',id=33)

# 中央砲身搖架（一體鑄造矩形帶圓肩，後端平衡配重）
rec=loft('rec',[sect(PZ+z,w,t,b,3.2,cx=0,N=20) for z,w,t,b in(
    (-.52,.22,PY+.16,PY-.14),
    (-.40,.30,PY+.22,PY-.18),
    (.18, .32,PY+.24,PY-.18),
    (.52, .29,PY+.20,PY-.16),
    (.62, .24,PY+.16,PY-.14),
)])
reg(rec,'a',50,id=35)
# 雙管後膛閉鎖座＋手動復進把手
for s in(-1,1):
    px=s*.17
    reg(box('brc',.14,.16,.24,(px,PY+.05,PZ-.54),b=.016),'m',id=36)
    reg(poly('bh',[(px+s*.08,PY+.08,PZ-.58),(px+s*.15,PY+.15,PZ-.58)],.018,n=6),'dk',id=37)
    ico((px+s*.16,PY+.16,PZ-.58),.026,'red',2)
    # 大型 20mm 側置圓盤彈鼓（左右各一，醒目史實特徵！）
    dc=(s*.45,PY+.20,PZ+.06)
    reg(lathe('drum',[(-.095,.20),(-.075,.28),(.075,.28),(.095,.20)],dc,'x',22),'b',id=40)
    reg(lathe('dring',[(-.02,.295),(.02,.295)],dc,'x',20),'dk',id=41)
    # 供彈導槽接進砲膛
    reg(box('chute',.22,.11,.14,(s*.29,PY+.18,PZ+.06),b=.012),'d',id=42)
    # 彈鼓側面露出 3 發黃銅防空曳光彈標示（kind=9 固定原色）
    for k in range(3):
        a=k*.42-.42
        reg(lathe('rd',[(-.06,.024),(.06,.024)],(s*.45,PY+.20+math.sin(a)*.21,PZ+.06+math.cos(a)*.21),'z',8),'brass',kind=9,id=110+k)

# 頂部高射環形瞄準器＋雷射/測距小盒（朝前看得到方向）
reg(box('fcs',.22,.16,.22,(0,PY+.30,PZ+.18),b=.018),'d',id=45)
reg(lathe('flens',[(.04,.05),(.115,.042)],(0,PY+.31,PZ+.20),'z',10),'teal',id=46)
# 經典防空環形準星（實心鋼圈＋十字絲，接實支柱）
RS=(-.16,PY+.46,PZ+.22)
reg(poly('rs_p',[(RS[0],PY+.22,RS[2]),(RS[0],RS[1]-.09,RS[2])],.016,n=6),'dk',id=47)
reg(tube('rs_o',[(RS[0]+math.cos(a)*.095,RS[1]+math.sin(a)*.095,RS[2]) for a in[2*pi*i/12 for i in range(12)]],.010,5,True),'m',id=48)
reg(tube('rs_i',[(RS[0]+math.cos(a)*.045,RS[1]+math.sin(a)*.045,RS[2]) for a in[2*pi*i/8 for i in range(8)]],.007,4,True),'m',id=49)
for a in(0,pi/2):
    reg(poly('rs_x',[(RS[0]-math.cos(a)*.095,RS[1]-math.sin(a)*.095,RS[2]),(RS[0]+math.cos(a)*.095,RS[1]+math.sin(a)*.095,RS[2])],.007,n=4),'m',id=49)
# 支柱底座接實搖架
reg(box('rs_b',.08,.10,.08,(RS[0],PY+.22,RS[2]),b=.008),'dk',id=47)

# 俯仰液壓缸（左右兩支，接在底座架與搖架下方）
for s in(-1,1):
    piston((s*.26,1.46,PZ+.22),(s*.26,PY-.12,PZ+.36),.036,'d')

# ---------------- 3. 雙聯 20mm 長砲管 p_aa20b（打孔散熱護套＋空心喇叭消焰器） ----------------
cur[0]='p_aa20b'
for s in(-1,1):
    px=s*.17; c=(px,PY+.05,0)
    # 散熱護套（開孔風格：多道環槽＋深色內管）
    jk=lathe('jk',[(PZ+.56,.068),(PZ+.60,.082),(PZ+1.26,.082),(PZ+1.30,.066)],c,'z',16)
    for zi in range(4):
        z0=PZ+.70+zi*.14
        cut(jk,box('sl',.24,.048,.052,(px,PY+.05,z0),b=0))
    reg(jk,'dk',35,2,id=60)
    reg(lathe('ji',[(PZ+.58,.046),(PZ+1.32,.046)],c,'z',12),'m',id=61)
    # 階梯長砲管
    reg(lathe('brl',[
        (PZ+1.28,.048),
        (PZ+1.66,.042),
        (PZ+2.12,.034),
        (PZ+2.18,.034),
    ],c,'z',14),'b',id=62)
    # 真正空心錐形消焰器（內凹 ≥ 0.14m）
    fh=lathe('fh',[
        (PZ+2.15,.038),
        (PZ+2.22,.046),
        (PZ+2.36,.078),
        (PZ+2.38,.072),
    ],c,'z',16)
    cut(fh,lathe('bore',[(PZ+2.20,.024),(PZ+2.42,.056)],c,'z',14))
    reg(fh,'dk',35,2,id=63)
# 雙管中段連接鋼橋（防止震動散開，結構真實）
reg(box('brg',.38,.055,.07,(0,PY+.05,PZ+1.28),b=.008),'m',id=65)
reg(box('brg2',.36,.042,.055,(0,PY+.05,PZ+1.82),b=.008),'dk',id=66)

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
