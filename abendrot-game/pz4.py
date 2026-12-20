# 原創四號骨幹戰車（Panzer IV 僅作內在靈感，外觀採《往日餘暉》原創鑄造弧面工業風）
# 獨立新檔：不覆寫既有的 gw4c.py，供主人與舊樣品並排比較後留用
# 嚴格遵守 docs/ART_STYLE.md 第六節出廠檢查規格（比照三號 B 版）
# 前綴：p4_
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'blender'))
from blib import *
from vkit import track, wheel, hook, jerry, dome, dmount, stack

random.seed(44)
TX = 1.44   # 履帶中心 X（比三號更寬更厚重）
DY = 1.62   # 上車體基準高度

def roll(L, r, c, key='canvas', axis='x'):
    Rr = []
    for i in range(9):
        t = i / 8 - .5
        k = r * (1 - .12 * (i in (2, 6)) + .05 * math.sin(i * 2.3)) * (.55 if i in (0, 8) else 1)
        if axis == 'z':
            Rr.append([(c[0] + math.cos(2 * pi * j / 12) * k, c[1] + math.sin(2 * pi * j / 12) * k * .92, c[2] + t * L) for j in range(12)])
        else:
            Rr.append([(c[0] + t * L, c[1] + math.sin(2 * pi * j / 12) * k * .92, c[2] + math.cos(2 * pi * j / 12) * k) for j in range(12)])
    reg(loft('roll', Rr), key, 60)
    for t in (-.25, .25):
        if axis == 'z':
            pts = [(c[0] + math.cos(a) * r * .98, c[1] + math.sin(a) * r * .94, c[2] + t * L) for a in [2 * pi * j / 8 for j in range(8)]]
        else:
            pts = [(c[0] + t * L, c[1] + math.sin(a) * r * .94, c[2] + math.cos(a) * r * .98) for a in [2 * pi * j / 8 for j in range(8)]]
        reg(tube('strap', pts, .025, 5, True, 1), 'dk')

def headlamp(lx, ly, lz, lr=.11):
    # 出廠規格前燈：底座支架＋上方遮光帽簷＋正面兩道橫向護條（禁用舊版 vkit.lamp 三片反插鐵片）
    reg(box('lpb', .095, .085, .13, (lx, 1.27, lz - .02), b=.01), 'm', id=22)
    reg(lathe('lp', [(-.105, lr * .82), (0, lr), (.085, lr * .94)], (lx, ly, lz), 'z', 12), 'd')
    reg(lathe('lg', [(.075, lr * .76), (.095, lr * .62)], (lx, ly, lz), 'z', 12), 'red', kind=3)
    reg(box('lhood', lr * 1.9, .024, .115, (lx, ly + lr * .92, lz + .078), (.18, 0, 0), b=.005), 'dk')
    for dy in (.024, -.032):
        reg(box('lbar', lr * 1.55, .017, .024, (lx, ly + dy, lz + .108), b=0), 'dk')

def wrap_skirt(name, s, yc, h, z0, z1, r_in, th=.06, key='c'):
    # 四號招牌：厚實外擴的弧形環抱式砲塔側裙（向後方微收抱住砲塔兩頰，後方留開口給 p4_feed 尾艙）
    pts = []
    N = 12
    for i in range(N + 1):
        t = i / N
        z = z0 + (z1 - z0) * t
        bulge = math.sin(t * pi) * .14
        # 後緣微內收，勾勒出獨特的環抱剪影
        tuck = -.14 * max(0.0, (.28 - t) / .28) ** 1.4
        pts.append((s * (r_in + bulge + tuck), z))
    vs = []
    for x, z in pts:
        vs.append(P(x, yc - h / 2, z))
        vs.append(P(x, yc + h / 2, z))
    for x, z in pts:
        vs.append(P(x + s * th, yc - h / 2, z))
        vs.append(P(x + s * th, yc + h / 2, z))
    m = (N + 1) * 2
    fs = []
    for i in range(N):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2
        fs.append((a, d, c, b))
        fs.append((m + a, m + b, m + c, m + d))
        fs.append((b, c, m + c, m + b))
        fs.append((a, m + a, m + d, d))
    fs.append((0, 1, m + 1, m))
    e = 2 * N
    fs.append((e, m + e, m + e + 1, e + 1))
    return fix(mesh(name, vs, fs))

# ==================== 1. p4_hull：寬厚圓肩鑄造車體＋三段式重型側裙 ====================
cur[0] = 'p4_hull'
HZ = [
    (2.96, .96, 1.04, .52, 2.5),
    (2.74, 1.14, 1.28, .44, 3.0),
    (1.92, 1.18, 1.30, .42, 3.4),
    (-2.36, 1.18, 1.30, .42, 3.4),
    (-2.82, 1.10, 1.24, .48, 2.9),
    (-2.98, .92, 1.10, .58, 2.5),
]
reg(loft('lh', [sect(z, w, t, b, n, N=26, nb=n) for z, w, t, b, n in HZ]), 'a', 48, id=20)

UZ = [
    (2.04, 1.06, 1.30, 1.16, 2.5),
    (1.68, 1.32, DY - .06, 1.18, 2.9),
    (1.18, 1.38, DY, 1.18, 3.1),
    (-1.12, 1.38, DY, 1.18, 3.1),
    (-1.82, 1.30, DY - .04, 1.18, 2.8),
]
reg(loft('uh', [sect(z, w, t, b, n, N=26, nb=n) for z, w, t, b, n in UZ]), 'a', 48, id=21)

for s in (-1, 1):
    # 加寬加厚擋泥板
    reg(box('fen', .58, .065, 5.20, (s * TX, 1.22, -.02), b=.02, seg=2), 'b', id=22)
    reg(box('fenf', .58, .065, .52, (s * TX, 1.10, 2.76), (.46, 0, 0), b=.02), 'b', id=22)
    reg(box('fenr', .58, .065, .44, (s * TX, 1.12, -2.74), (-.42, 0, 0), b=.02), 'b', id=22)
    # 三段式重型裝甲側裙（比三號更厚長完整）
    for i, zc in enumerate((-1.42, 0.0, 1.42)):
        reg(box('sk', .072, .50, 1.34, (s * 1.76, .93, zc), (0, 0, -s * .05), b=.02), 'c' if i == 1 else 'b', id=23 + i)
        for dz in (-.42, .42):
            reg(box('skb', .12, .09, .08, (s * 1.69, 1.16, zc + dz), b=0), 'm', id=25)
    hook((s * .78, .84, 2.98))
    headlamp(s * 1.38, 1.38, 2.32, .11)

# 前甲板 5 片厚實備用履帶（完整貼合於下車體平面上方 y=1.30）
for i in range(5):
    reg(box('spt', .34, .065, .22, (-.76 + i * .38, 1.315, 2.38), (.02, 0, 0), b=.015), 'dk', id=26)

# 左前駕駛觀察窗：維持橫縫紅鏡（不硬換圓頂）
reg(box('dvis', .42, .17, .24, (.62, 1.44, 1.82), b=.02), 'd', id=27)
reg(box('dvs', .31, .058, .04, (.62, 1.45, 1.94), b=0), 'red', kind=3)

# 右前遙控球座車體機槍（獨立裝甲座＋圓潤球座，槍管完全高於下車體與備用履帶片）
reg(box('kbase', .34, .21, .28, (-.62, 1.44, 1.82), b=.025), 'd', id=28)
reg(lathe('kug', [(-.06, .14), (.02, .15), (.10, .11)], (-.62, 1.44, 1.95), 'z', 14), 'm', id=28)
reg(lathe('kmg', [(0, .038), (.46, .028)], (-.62, 1.44, 2.02), 'z', 8), 'dk')

# 生活感不對稱配置：左擋泥板縱向帆布捲＋油桶，右擋泥板雙黃銅液壓管＋電控箱
roll(1.08, .16, (1.46, 1.395, -1.78), 'canvas', axis='z')
jerry((1.44, 1.46, -.76), .05)
reg(tube('cp1', [(-1.42, 1.31, .78), (-1.50, 1.33, -.18), (-1.48, 1.35, -1.10), (-1.26, 1.39, -1.52)], .038, 7), 'brass', id=29)
reg(tube('cp2', [(-1.38, 1.29, .68), (-1.44, 1.31, -.24), (-1.42, 1.33, -1.15), (-1.22, 1.35, -1.56)], .030, 7), 'brass', id=29)
reg(box('pbox', .32, .26, .62, (-1.44, 1.37, -.72), b=.025, seg=2), 'd', id=30)

# ==================== 2. p4_eng：高隆寬大引擎龜背＋雙散熱風扇＋不對稱雙煙囪 ====================
cur[0] = 'p4_eng'
EZ = [
    (-1.18, 1.26, DY + .08, 1.18, 2.8),
    (-1.58, 1.28, DY + .16, 1.18, 2.8),
    (-2.36, 1.20, DY + .08, 1.16, 2.6),
    (-2.78, 1.02, 1.42, 1.10, 2.4),
]
reg(loft('ehump', [sect(z, w, t, b, n, N=24, nb=n) for z, w, t, b, n in EZ]), 'b', 46, id=31)
for s in (-1, 1):
    reg(lathe('fng', [(-.045, .36), (.045, .36)], (s * .58, DY + .16, -1.86), 'y', 16), 'dk', id=32)
    for i in range(5):
        reg(box('fgb', .62, .032, .042, (s * .58, DY + .21, -2.10 + i * .12), b=0), 'm', id=33)
# 排氣系統：粗壯橫置車尾消音器 → 左右彎管 → 裝甲法蘭座圈 → 深埋引擎斜甲之雙不對稱直立煙囪
reg(lathe('muf', [(-.90, .23), (-.84, .25), (.84, .25), (.90, .23)], (0, 1.02, -3.02), 'x', 16), 'dk', id=34)
for sx in (-.52, .52):
    reg(box('mfb', .12, .18, .22, (sx, 1.02, -2.86), b=.01), 'm', id=35)
reg(tube('ex_r', [(.82, 1.02, -3.02), (.86, 1.12, -3.02), (.86, 1.38, -2.86), (.86, 1.60, -2.52)], .074, 10), 'dk', id=36)
reg(tube('ex_l', [(-.82, 1.02, -3.02), (-.84, 1.12, -3.02), (-.84, 1.36, -2.88), (-.84, 1.56, -2.56)], .066, 10), 'dk', id=36)
stack(.86, -2.52, 1.38, DY + .84, .092)
reg(lathe('stfl_r', [(1.48, .158), (1.64, .158), (1.68, .128)], (.86, 0, -2.52), 'y', 14), 'm', id=35)
stack(-.84, -2.56, 1.36, DY + .64, .080)
reg(lathe('stfl_l', [(1.44, .142), (1.60, .142), (1.64, .114)], (-.84, 0, -2.56), 'y', 14), 'm', id=35)
reg(tube('ep', [(.86, DY + .09, -2.28), (.62, DY + .18, -2.34), (.36, DY + .16, -2.44)], .030, 6), 'brass', id=36)

# ==================== 3. p4_trkL / p4_trkR：厚實比例 6 顆大路輪 ====================
WZ = [-2.05, -1.23, -.41, .41, 1.23, 2.05]
for s, nm in ((1, 'p4_trkL'), (-1, 'p4_trkR')):
    cur[0] = nm
    x = s * TX
    ws = []
    for z in WZ:
        wheel(x, .40, z, .36, .52, key='m', bolts_n=6, side=s)
        ws.append((z, .40, .36))
    wheel(x, .70, 2.62, .38, .52, key='dk', spokes=6, side=s)
    wheel(x, .68, -2.58, .36, .50, key='m', side=s)
    track(x, .54, -2.58, 2.62, .36, .38, .68, wheels=ws, yc0=.68, yc1=.70)

# ==================== 4. p4_tur：寬肩鑄造砲塔＋環抱式間隔裙盾 ====================
cur[0] = 'p4_tur'
TY = DY + .02
reg(loft('tmain', [
    sect(z, w, TY + h, TY, n, N=28, nb=n) for z, w, h, n in (
        (.98, .82, .64, 2.3),
        (.60, 1.02, .74, 2.6),
        (-.44, 1.06, .76, 2.8),
        (-1.02, .92, .68, 2.5),
    )
]), 'a', 48, id=40)
# 招牌環抱式間隔砲塔側裙（兩側＋後頰微抱，黃銅雙排支架固定）
for s in (-1, 1):
    reg(wrap_skirt('wsk', s, TY + .38, .60, -1.16, .76, 1.12, .062), 'c', id=41)
    for z in (-.86, -.22, .44):
        reg(box('wsb', .22, .075, .075, (s * 1.08, TY + .50, z), b=.01), 'dk', id=42)
        reg(box('wsb2', .22, .075, .075, (s * 1.08, TY + .24, z), b=.01), 'dk', id=42)
reg(lathe('ant', [(0, .024), (1.50, .011)], (-.62, TY + .72, -.80), 'y', 6), 'dk')
dmount((.32, TY + .74, -.26), .33, .15)

# ==================== 5. p4_feed：獨立大容量自動裝填尾艙＋雙外露液壓推彈缸 ====================
cur[0] = 'p4_feed'
# 進彈接合套（銜接砲塔後壁至尾艙，打掉尾艙後砲塔後壁仍保持封閉）
reg(box('fboot', .66, .30, .30, (0, TY + .38, -1.04), b=.02), 'dk', id=46)
for s in (-1, 1):
    reg(box('fbcol', .07, .34, .07, (s * .34, TY + .38, -1.12), b=.005), 'm', id=46)
# 寬厚大容量傾斜彈藥艙
AZ = [
    (-1.08, .78, TY + .62, TY + .14, 2.6),
    (-1.68, .72, TY + .58, TY + .18, 2.4),
    (-1.88, .58, TY + .50, TY + .24, 2.2),
]
reg(loft('bustle', [sect(z, w, yt, yb, n, N=20, nb=n) for z, w, yt, yb, n in AZ]), 'b', 42, id=43)
# 頂部防爆洩壓板（凹槽框）
reg(box('blowf', 1.02, .042, .40, (0, TY + .615, -1.46), (-.06, 0, 0), b=.01), 'dk', id=44)
reg(box('blow', .88, .048, .32, (0, TY + .635, -1.46), (-.06, 0, 0), b=.01), 'c', id=44)
# 雙並排外露液壓推彈缸（比三號單缸更有中堅火力感！）
for s in (-1, 1):
    rx = s * .20
    reg(lathe('ram_cyl', [(-1.80, .072), (-1.76, .086), (-1.32, .086), (-1.28, .072)], (rx, TY + .68, 0), 'z', 14), 'm', id=47)
    reg(lathe('ram_c1', [(-1.76, .098), (-1.70, .098)], (rx, TY + .68, 0), 'z', 14), 'brass', id=47)
    reg(lathe('ram_c2', [(-1.36, .098), (-1.30, .098)], (rx, TY + .68, 0), 'z', 14), 'brass', id=47)
    reg(lathe('ram_rod', [(-1.30, .036), (-.90, .036)], (rx, TY + .68, 0), 'z', 10), 'dk', id=47)
    reg(box('ram_br', .14, .11, .12, (rx, TY + .59, -1.14), b=.01), 'm', id=47)
    reg(box('ram_br2', .16, .09, .10, (rx, TY + .62, -1.72), b=.01), 'm', id=47)
# 兩側外露液壓進彈銅管
for s in (-1, 1):
    reg(tube('acop', [(s * .68, TY + .38, -1.36), (s * .92, TY + .38, -.98), (s * .98, TY + .38, -.64)], .030, 6), 'brass', id=45)
    reg(tube('acop2', [(s * .30, TY + .68, -1.72), (s * .52, TY + .60, -1.62), (s * .60, TY + .48, -1.38)], .022, 6), 'brass', id=45)
# 尾艙後方彈藥補充艙門
reg(box('lhatch', .54, .20, .065, (0, TY + .36, -1.89), (-.12, 0, 0), b=.01), 'c', id=48)
for sx in (-.18, .18):
    reg(box('lhh', .055, .045, .045, (sx, TY + .46, -1.89), b=0), 'dk', id=48)
reg(box('lhl', .18, .032, .038, (0, TY + .30, -1.92), b=0), 'm', id=48)

# ==================== 6. p4_eye：獨立可轉向胖圓頂感測罩 ====================
cur[0] = 'p4_eye'
dome((.32, TY + .89, -.26), .29, 1, 1, 'b', True)

# ==================== 7. p4_gun：粗大鑄造防盾＋7.5 公分 L/48 長管砲＋雙室制退器 ====================
cur[0] = 'p4_gun'
GY = TY + .37
reg(loft('mant', [sect(z, w, GY + h, GY - h, n, N=22, nb=n) for z, w, h, n in (
    (.84, .68, .30, 2.4),
    (1.12, .62, .27, 2.2),
    (1.30, .40, .20, 2.0),
)]), 'b', 44, id=50)
# 7.5 公分 L/48 膛線主砲管（明顯比三號粗長）
reg(lathe('brl', [(1.18, .165), (1.60, .135), (1.70, .108), (4.36, .076), (4.42, .084)], (0, GY, 0), 'z', 16), 'dk', id=51)
# 招牌雙室砲口制退器（空心內凹砲口＋螺旋膛線＋兩側排氣槽，拒絕實心木棍！）
def hollow_mz_rifled(z_tip=.94+4.0, r_out=.130, r_in=.072, depth=.46, n=16, twist=1.0, g_amp=.008):
    prof = [(4.40, .128), (4.60, .135), (4.64, .105), (4.74, .105), (4.78, .135), (z_tip - .015, r_out), (z_tip, r_out * .90)]
    R = []
    for t, r in prof:
        R.append([(math.cos(2 * pi * (j + .5) / n) * r, GY + math.sin(2 * pi * (j + .5) / n) * r, t) for j in range(n)])
    for i in range(6):
        f = i / 5
        t = z_tip - .010 - f * depth
        ang = f * twist
        ring = []
        for j in range(n):
            a = 2 * pi * (j + .5) / n + ang
            r = r_in + (g_amp if j % 2 else -g_amp) * (1.0 if i > 0 else .4)
            ring.append((math.cos(a) * r, GY + math.sin(a) * r, t))
        R.append(ring)
    return loft('mz1', R)

reg(hollow_mz_rifled(4.94, .132, .072, .48, 16, .95, .008), 'm', id=51)
# 制退器左右側深色排氣開口
for s in (-1, 1):
    for zv in (4.53, 4.83):
        reg(box('mzv', .032, .11, .075, (s * .128, GY, zv), b=0), 'dk', id=51)
# 同軸機槍（附裝甲套筒）＋防盾右側紅鏡瞄準鏡
reg(lathe('cmgb', [(1.06, .072), (1.28, .056)], (-.38, GY - .04, 0), 'z', 10), 'm', id=50)
reg(lathe('cmg', [(1.24, .034), (1.72, .027)], (-.38, GY - .04, 0), 'z', 8), 'dk')
reg(box('gsg', .11, .11, .10, (.40, GY + .06, 1.24), b=.01), 'dk')
reg(lathe('gsl', [(1.28, .048), (1.32, .043)], (.40, GY + .06, 0), 'z', 10), 'red', kind=3)
# 左側外露黃銅高低伺服馬達
reg(lathe('esrv', [(-.78, .11), (-.58, .11)], (0, GY - .03, 1.08), 'x', 12), 'brass', id=52)

out = bake()
dest = os.path.join(HERE, 'pz4_bl.js')
with open(dest, 'w') as f:
    f.write('export const P4_BL=' + json.dumps(out) + ';\n')
print('Wrote', dest, 'parts:', list(out.keys()))
