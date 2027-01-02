# 座機背部裝備 3：觀測雷達（T-045）：p_radm（固定桅架與訊號機箱）、p_rad（可旋轉弧面網格雷達碟與饋源喇叭）
# 參考二戰 Würzburg / SCR-584 地面雷達結構，配合鐵鷲二型車頂掛點（避開天線、工具箱與帆布捲）
# 預覽匯出（不覆蓋 bl.js）：blender --background --python abendrot-game/back_radar.py -- --out <json路徑>
import os,sys,math,json
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

HD[0]=True
PY=1.84    # 雷達碟中心高度（高過車長塔與煙囪，旋轉 360° 不打到）
PZ=-0.72   # 掛點 Z 中心

# ---------------- 1. 固定桅架底座與訊號機箱 p_radm ----------------
cur[0]='p_radm'
for s in(-1,1):
    z_f=-.77 if s>0 else -.58
    reg(poly('lg',[(s*.70,.84,z_f),(s*.62,1.18,z_f+.02),(s*.28,1.34,PZ)],.040,n=8),'d',id=18)
    reg(poly('lg2',[(s*.28,1.34,PZ),(s*.58,1.18,-1.04),(s*.61,.84,-1.12)],.036,n=8),'d',id=19)
    reg(box('ft',.14,.08,.16,(s*.70,.88,z_f),(0,0,-s*.45),.015),'m',id=20)
    reg(box('f2',.14,.08,.16,(s*.61,.88,-1.12),(0,0,-s*.35),.015),'m',id=21)

# 裝甲訊號收發機箱（接在四腳中間）＋散熱鰭片＋銅製同軸波導管
reg(box('rx',.54,.30,.46,(0,1.26,PZ),b=.024,seg=2),'b',id=22)
for i in range(4):
    reg(box('fin',.03,.20,.08,(-.18+i*.12,1.26,PZ-.25),b=.005),'dk',id=23)
reg(lathe('mast',[(1.38,.18),(1.44,.22),(1.54,.22),(1.58,.16)],(0,0,PZ),'y',20),'m',id=24)
ring((0,1.49,PZ),.225,10,.020,'y','dk',25)
reg(tube('cab',[(0,.92,-1.06),(.14,1.10,-.98),(.22,1.24,PZ-.16)],.028,6),'copper',id=26)

# ---------------- 2. 可旋轉雷達天線組 p_rad ----------------
cur[0]='p_rad'
# 旋轉馬達減速箱與仰角雙叉耳座
reg(lathe('hub',[(1.56,.15),(1.62,.19),(1.74,.19),(1.78,.14)],(0,0,PZ),'y',20),'d',id=30)
for s in(-1,1):
    reg(box('yk',.09,.28,.22,(s*.20,PY-.12,PZ),b=.018),'b',id=31)
reg(lathe('ax', [(-.28,.055),(.28,.055)], (0,PY-.02,PZ), 'x', 14), 'm', id=32)
reg(box('gear',.26,.22,.28,(0,PY-.02,PZ-.10),b=.02,seg=2),'d',id=33)
# 背後配重塊（平衡前面雷達碟）
reg(lathe('cw',[(-.18,.08),(-.12,.14),(.12,.14),(.18,.08)],(0,PY-.04,PZ-.34),'x',16),'dk',id=34)
reg(poly('cwa',[(-.12,PY-.04,PZ-.16),(-.12,PY-.04,PZ-.34)],.032,n=6),'m',id=35)
reg(poly('cwa2',[(.12,PY-.04,PZ-.16),(.12,PY-.04,PZ-.34)],.032,n=6),'m',id=35)

# 拋物線弧面網格雷達碟（橫寬橢圓：rx=0.84, ry=0.52，深 0.24，朝 +z 凹面！）
RX, RY, DP = 0.84, 0.52, 0.24
def dish_pt(u, v, zoff=0.0):
    # u in [-1,1], v in [-1,1] normalized inside ellipse
    r2 = u*u + v*v
    return (u*RX, PY + v*RY, PZ + 0.08 + DP * r2 + zoff)

# 外圈厚實滾邊（橢圓環）
rim_pts = []
for i in range(28):
    a = 2*pi*i/28
    rim_pts.append(dish_pt(math.cos(a), math.sin(a)))
reg(tube('rim', rim_pts, .034, 8, True), 'm', id=40)
# 內圈加強環
in_pts = [dish_pt(0.56*math.cos(2*pi*i/20), 0.56*math.sin(2*pi*i/20)) for i in range(20)]
reg(tube('ir', in_pts, .020, 6, True), 'dk', id=41)
# 水平與垂直穿透式鋼肋網格（一眼看出是真實網格雷達碟，不是實心鍋蓋！）
for v_i in (-0.72, -0.44, -0.18, 0.0, 0.18, 0.44, 0.72):
    um = math.sqrt(max(0.0, 1.0 - v_i*v_i))
    if um < 0.08: continue
    pts = [dish_pt(-um + 2*um*j/8, v_i) for j in range(9)]
    reg(poly('gh', pts, .013, n=5), 'dk' if abs(v_i)>.2 else 'b', id=42)
for u_i in (-0.78, -0.52, -0.26, 0.0, 0.26, 0.52, 0.78):
    vm = math.sqrt(max(0.0, 1.0 - u_i*u_i))
    if vm < 0.08: continue
    pts = [dish_pt(u_i, -vm + 2*vm*j/6) for j in range(7)]
    reg(poly('gv', pts, .013, n=5), 'dk' if abs(u_i)>.3 else 'b', id=43)

# 背後放射狀加強骨架，把碟面鎖死在中央齒輪箱上
for a in (0, pi/3, 2*pi/3, pi, 4*pi/3, 5*pi/3):
    p_rim = dish_pt(0.88*math.cos(a), 0.88*math.sin(a), zoff=-0.025)
    reg(poly('sp', [(0, PY-.02, PZ-.06), p_rim], .024, n=6), 'b', id=44)
# 中央圓盤反射座
reg(lathe('hubf', [(PZ+.02,.10),(PZ+.06,.16),(PZ+.12,.14),(PZ+.14,.09)], (0,PY,0), 'z', 18), 'd', id=45)

# 三腳饋源支架＋黃銅波導喇叭（Feed Horn）＋紅色微型指示燈
FH = (0, PY, PZ + 0.62)
for a in (pi/2, 7*pi/6, 11*pi/6):
    p0 = dish_pt(0.62*math.cos(a), 0.62*math.sin(a))
    reg(poly('tri', [p0, FH], .018, n=6), 'm', id=48)
# 饋源盒與黃銅圓錐喇叭（朝向碟面中心 -z）
reg(lathe('fbox', [(.0,.065),(.08,.075),(.14,.055)], (0,PY,FH[2]-.04), 'z', 16), 'd', id=49)
reg(lathe('horn', [(-.12,.085),(-.04,.045),(.0,.04)], (0,PY,FH[2]-.03), 'z', 16), 'brass', id=50)
reg(tube('wg', [(0,PY,PZ+.08),(0,PY+.06,PZ+.30),(0,PY+.04,FH[2]-.03)], .022, 6), 'copper', id=51)
# 頂部小型警示燈
ico((0, PY+RY+.06, PZ+DP+.08), .036, 'red', 2, id=52)
reg(poly('lpost', [(0, PY+RY-.01, PZ+DP+.08), (0, PY+RY+.06, PZ+DP+.08)], .014, n=5), 'dk', id=53)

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
