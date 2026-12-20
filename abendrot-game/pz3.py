# 原創三號骨幹戰車（Panzer III 僅作內在靈感，外觀採《往日餘暉》原創鑄造弧面工業風）
# B 版定案：獨立拆件 p3_feed（自動裝填尾艙＋防爆洩壓板＋外露液壓推彈缸＋黃銅進彈管＋後彈藥補充艙門）
# 前綴：p3_
# 設計原則（docs/ART_STYLE.md ＋ docs/DESIGN.md 最新理念）：
# 1. 剪影優先＋一兩個鮮明招牌，避免方盒與碎零件。
# 2. 鑄造圓肩弧面（sect）＋厚實比例（5 顆大路輪）＋左右不對稱生活感（帆布捲、油桶、黃銅管路）。
# 3. 僅借三號的靈魂：緊湊低矮斥候中戰車、細長 5 公分快砲、弧形間隔防盾與兩翼弧形護盾。
# 4. 第一代接管機構：微隆引擎龜背＋雙不對稱排氣煙囪、獨立自動裝填尾艙（p3_feed）、
#    獨立圓頂感測罩（p3_eye）、駕駛位置維持橫縫紅鏡觀察窗、前燈採遮光帽簷＋雙橫條。
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'blender'))
from blib import *
from vkit import track, wheel, hatch, hook, lamp, jerry, cable, dome, dmount, stack

random.seed(33)
TX = 1.28   # 履帶中心 X
DY = 1.56   # 上車體基準高度（低矮緊湊）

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
        reg(tube('strap', pts, .024, 5, True, 1), 'dk')

def curved_shield(name, s, yc, h, z0, z1, r_in, th=.055, key='c'):
    # 沿著圓弧砲塔外圍的弧形間隔護盾（招牌特色，非死板平面鐵皮）
    pts = []
    N = 10
    for i in range(N + 1):
        t = i / N
        z = z0 + (z1 - z0) * t
        bulge = math.sin(t * pi) * .16
        pts.append((s * (r_in + bulge), z))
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

# ==================== 1. p3_hull：圓肩鑄造一體成型車體 ====================
cur[0] = 'p3_hull'
HZ = [
    (2.58, .86, 1.00, .54, 2.5),
    (2.38, 1.00, 1.24, .44, 3.0),
    (1.65, 1.04, 1.26, .42, 3.4),
    (-2.05, 1.04, 1.26, .42, 3.4),
    (-2.46, .98, 1.22, .48, 2.9),
    (-2.62, .82, 1.08, .58, 2.5),
]
reg(loft('lh', [sect(z, w, t, b, n, N=26, nb=n) for z, w, t, b, n in HZ]), 'a', 48, id=20)

UZ = [
    (1.88, .92, 1.26, 1.12, 2.4),
    (1.52, 1.18, DY - .06, 1.14, 2.8),
    (1.08, 1.24, DY, 1.14, 3.1),
    (-1.05, 1.24, DY, 1.14, 3.1),
    (-1.68, 1.16, DY - .04, 1.14, 2.8),
]
reg(loft('uh', [sect(z, w, t, b, n, N=26, nb=n) for z, w, t, b, n in UZ]), 'a', 48, id=21)

for s in (-1, 1):
    reg(box('fen', .56, .06, 4.55, (s * TX, 1.18, .0), b=.02, seg=2), 'b', id=22)
    reg(box('fenf', .56, .06, .48, (s * TX, 1.06, 2.42), (.46, 0, 0), b=.02), 'b', id=22)
    reg(box('fenr', .56, .06, .42, (s * TX, 1.08, -2.38), (-.42, 0, 0), b=.02), 'b', id=22)
    for i, zc in enumerate((-.78, .88)):
        reg(box('sk', .065, .44, 1.54, (s * 1.58, .92, zc), (0, 0, -s * .06), b=.02), 'c' if i else 'b', id=23 + i)
        for dz in (-.46, .46):
            reg(box('skb', .10, .09, .08, (s * 1.52, 1.12, zc + dz), b=0), 'm', id=25)
    hook((s * .68, .82, 2.60))
    # 前擋泥板圓燈：底座支架＋上方遮光帽簷＋兩道橫向護條
    lx, ly, lz, lr = s * 1.22, 1.33, 2.02, .105
    reg(box('lpb', .09, .08, .12, (lx, 1.23, lz - .02), b=.01), 'm', id=22)
    reg(lathe('lp', [(-.10, lr * .82), (0, lr), (.08, lr * .94)], (lx, ly, lz), 'z', 12), 'd')
    reg(lathe('lg', [(.07, lr * .76), (.09, lr * .62)], (lx, ly, lz), 'z', 12), 'red', kind=3)
    reg(box('lhood', lr * 1.9, .022, .11, (lx, ly + lr * .92, lz + .075), (.18, 0, 0), b=.005), 'dk')
    for dy in (.022, -.032):
        reg(box('lbar', lr * 1.55, .016, .022, (lx, ly + dy, lz + .105), b=0), 'dk')

# 前斜甲備用厚履帶片
for i in range(4):
    reg(box('spt', .34, .06, .20, (-.57 + i * .38, 1.265, 2.08), (.03, 0, 0), b=.015), 'dk', id=26)

# 左前駕駛位置：維持橫縫觀察窗＋小紅鏡
reg(box('dvis', .38, .16, .22, (.54, 1.39, 1.66), b=.02), 'd', id=27)
reg(box('dvs', .28, .055, .04, (.54, 1.40, 1.77), b=0), 'red', kind=3)

# 右前遙控球座車體機槍
reg(box('kbase', .32, .20, .28, (-.56, 1.38, 1.66), b=.025), 'd', id=28)
reg(lathe('kug', [(-.06, .13), (.02, .14), (.10, .105)], (-.56, 1.38, 1.79), 'z', 14), 'm', id=28)
reg(lathe('kmg', [(0, .036), (.42, .027)], (-.56, 1.38, 1.87), 'z', 8), 'dk')

# 生活感不對稱配置：左擋泥板縱向帆布捲＋油桶，右擋泥板黃銅輔助油壓管與工具箱
roll(.96, .155, (1.32, 1.355, -1.58), 'canvas', axis='z')
jerry((1.28, 1.41, -.62), .05)
reg(tube('cp1', [(-1.26, 1.26, .65), (-1.34, 1.28, -.15), (-1.32, 1.30, -.95), (-1.12, 1.34, -1.35)], .036, 7), 'brass', id=29)
reg(tube('cp2', [(-1.22, 1.24, .55), (-1.28, 1.26, -.20), (-1.26, 1.28, -1.00), (-1.08, 1.30, -1.40)], .028, 7), 'brass', id=29)
reg(box('pbox', .30, .24, .56, (-1.28, 1.32, -.62), b=.025, seg=2), 'd', id=30)

# ==================== 2. p3_eng：微隆圓潤引擎龜背＋雙不對稱煙囪 ====================
cur[0] = 'p3_eng'
EZ = [
    (-1.12, 1.12, DY + .06, 1.14, 2.8),
    (-1.45, 1.14, DY + .12, 1.14, 2.8),
    (-2.12, 1.06, DY + .06, 1.12, 2.6),
    (-2.46, .92, 1.36, 1.06, 2.4),
]
reg(loft('ehump', [sect(z, w, t, b, n, N=24, nb=n) for z, w, t, b, n in EZ]), 'b', 46, id=31)
for s in (-1, 1):
    reg(lathe('fng', [(-.04, .30), (.04, .30)], (s * .52, DY + .13, -1.68), 'y', 16), 'dk', id=32)
    for i in range(4):
        reg(box('fgb', .52, .03, .04, (s * .52, DY + .175, -1.86 + i * .12), b=0), 'm', id=33)
reg(lathe('muf', [(-.78, .20), (-.72, .22), (.72, .22), (.78, .20)], (0, .98, -2.66), 'x', 16), 'dk', id=34)
for sx in (-.46, .46):
    reg(box('mfb', .11, .16, .20, (sx, .98, -2.52), b=.01), 'm', id=35)
stack(.76, -2.24, DY + .02, DY + .74, .082)
stack(-.74, -2.28, DY + .02, DY + .56, .072)
reg(tube('ep', [(.76, DY + .08, -2.02), (.54, DY + .16, -2.08), (.32, DY + .15, -2.18)], .028, 6), 'brass', id=36)

# ==================== 3. p3_trkL / p3_trkR：厚實比例 5 顆大路輪 ====================
WZ = [-1.72, -.86, 0.0, .86, 1.72]
for s, nm in ((1, 'p3_trkL'), (-1, 'p3_trkR')):
    cur[0] = nm
    x = s * TX
    ws = []
    for z in WZ:
        wheel(x, .40, z, .36, .48, key='m', bolts_n=6, side=s)
        ws.append((z, .40, .36))
    wheel(x, .68, 2.26, .36, .48, key='dk', spokes=6, side=s)
    wheel(x, .66, -2.24, .34, .46, key='m', side=s)
    track(x, .50, -2.24, 2.26, .34, .36, .66, wheels=ws, yc0=.66, yc1=.68)

# ==================== 4. p3_tur：鑄造圓肩砲塔＋弧形間隔護盾 ====================
cur[0] = 'p3_tur'
TY = DY + .02
reg(loft('tmain', [
    sect(z, w, TY + h, TY, n, N=28, nb=n) for z, w, h, n in (
        (.88, .72, .58, 2.3),
        (.54, .88, .66, 2.6),
        (-.38, .92, .68, 2.8),
        (-.92, .80, .62, 2.5),
    )
]), 'a', 48, id=40)
for s in (-1, 1):
    reg(curved_shield('arcsh', s, TY + .34, .54, -.94, .68, .96, .055), 'c', id=41)
    for z in (-.66, -.10, .44):
        reg(box('asb', .18, .07, .07, (s * .94, TY + .44, z), b=.01), 'brass', id=42)
        reg(box('asb2', .18, .07, .07, (s * .94, TY + .22, z), b=.01), 'brass', id=42)
reg(lathe('ant', [(0, .022), (1.35, .01)], (-.54, TY + .64, -.72), 'y', 6), 'dk')
dmount((.28, TY + .66, -.22), .31, .14)

# ==================== 5. p3_feed：獨立可破壞自動裝填尾艙＋外露液壓推彈缸 ====================
cur[0] = 'p3_feed'
# 進彈接合套（銜接砲塔後緣至尾艙前緣）
reg(box('fboot', .52, .26, .28, (0, TY + .34, -.94), b=.02), 'dk', id=46)
for s in (-1, 1):
    reg(box('fbcol', .06, .30, .06, (s * .27, TY + .34, -1.01), b=.005), 'm', id=46)
# 傾斜自動裝填彈藥艙（含彈藥儲存空間）
AZ = [
    (-.98, .66, TY + .54, TY + .14, 2.6),
    (-1.50, .60, TY + .50, TY + .18, 2.4),
    (-1.68, .48, TY + .44, TY + .22, 2.2),
]
reg(loft('bustle', [sect(z, w, yt, yb, n, N=20, nb=n) for z, w, yt, yb, n in AZ]), 'b', 42, id=43)
# 頂部防爆洩壓板（凹槽框）
reg(box('blowf', .86, .04, .34, (0, TY + .535, -1.32), (-.06, 0, 0), b=.01), 'dk', id=44)
reg(box('blow', .74, .045, .26, (0, TY + .555, -1.32), (-.06, 0, 0), b=.01), 'c', id=44)
# 中央外露液壓推彈缸（直對主砲砲尾軸線）
reg(lathe('ram_cyl', [(-1.64, .078), (-1.60, .092), (-1.22, .092), (-1.18, .078)], (0, TY + .59, 0), 'z', 14), 'm', id=47)
reg(lathe('ram_c1', [(-1.60, .105), (-1.54, .105)], (0, TY + .59, 0), 'z', 14), 'brass', id=47)
reg(lathe('ram_c2', [(-1.26, .105), (-1.20, .105)], (0, TY + .59, 0), 'z', 14), 'brass', id=47)
reg(lathe('ram_rod', [(-1.20, .038), (-.82, .038)], (0, TY + .59, 0), 'z', 10), 'dk', id=47)
reg(box('ram_br', .16, .10, .12, (0, TY + .51, -1.04), b=.01), 'm', id=47)
reg(box('ram_br2', .18, .08, .09, (0, TY + .54, -1.56), b=.01), 'm', id=47)
# 兩側外露液壓進彈銅管
for s in (-1, 1):
    reg(tube('acop', [(s * .56, TY + .34, -1.24), (s * .78, TY + .34, -.90), (s * .84, TY + .34, -.58)], .028, 6), 'brass', id=45)
    reg(tube('acop2', [(s * .14, TY + .59, -1.58), (s * .38, TY + .55, -1.50), (s * .48, TY + .44, -1.28)], .020, 6), 'brass', id=45)
# 尾艙後方彈藥補充艙門
reg(box('lhatch', .44, .16, .06, (0, TY + .33, -1.69), (-.12, 0, 0), b=.01), 'c', id=48)
for sx in (-.14, .14):
    reg(box('lhh', .05, .04, .04, (sx, TY + .41, -1.69), b=0), 'dk', id=48)
reg(box('lhl', .14, .03, .035, (0, TY + .28, -1.72), b=0), 'brass', id=48)

# ==================== 6. p3_eye：獨立可轉向胖圓頂感測罩 ====================
cur[0] = 'p3_eye'
dome((.28, TY + .80, -.22), .27, 1, 1, 'b', True)

# ==================== 7. p3_gun：弧形鑄造防盾＋細長 5 公分快砲 ====================
cur[0] = 'p3_gun'
GY = TY + .33
reg(loft('mant', [sect(z, w, GY + h, GY - h, n, N=22, nb=n) for z, w, h, n in (
    (.76, .58, .26, 2.4),
    (1.00, .54, .24, 2.2),
    (1.16, .34, .18, 2.0),
)]), 'b', 44, id=50)
# 細長有力的 5 公分膛線快砲（空心內凹砲口＋螺旋膛線，拒絕實心木棍）
def hollow_rifled_tip(z_tip, r_out, r_in, depth=.38, n=16, twist=.9, g_amp=.005):
    # 外壁收尾至砲口倒角，再折返進深黑內膛，形成真正的空心砲口與膛線槽
    prof = [(1.06, .14), (1.42, .115), (1.50, .092), (3.66, .064), (3.78, .078), (z_tip - .01, r_out), (z_tip, r_out * .94)]
    R = []
    for t, r in prof:
        R.append([(math.cos(2 * pi * (j + .5) / n) * r, GY + math.sin(2 * pi * (j + .5) / n) * r, t) for j in range(n)])
    # 內膛口唇＋螺旋陰陽膛線段（往內深挖至 z_tip - depth）
    for i in range(6):
        f = i / 5
        t = z_tip - .008 - f * depth
        ang = f * twist
        ring = []
        for j in range(n):
            a = 2 * pi * (j + .5) / n + ang
            r = r_in + (g_amp if j % 2 else -g_amp) * (1.0 if i > 0 else .4)
            ring.append((math.cos(a) * r, GY + math.sin(a) * r, t))
        R.append(ring)
    return loft('brl', R)

reg(hollow_rifled_tip(3.92, .068, .038, .38, 16, .85, .005), 'dk', id=51)
reg(lathe('cmgb', [(.96, .068), (1.16, .052)], (-.32, GY - .04, 0), 'z', 10), 'm', id=50)
reg(lathe('cmg', [(1.12, .032), (1.56, .025)], (-.32, GY - .04, 0), 'z', 8), 'dk')
reg(box('gsg', .10, .10, .09, (.34, GY + .05, 1.12), b=.01), 'dk')
reg(lathe('gsl', [(1.16, .042), (1.20, .038)], (.34, GY + .05, 0), 'z', 10), 'red', kind=3)
reg(lathe('esrv', [(-.66, .095), (-.50, .095)], (0, GY - .03, .98), 'x', 12), 'brass', id=52)

out = bake()
dest = os.path.join(HERE, 'pz3_bl.js')
with open(dest, 'w') as f:
    f.write('export const P3_BL=' + json.dumps(out) + ';\n')
print('Wrote', dest, 'parts:', list(out.keys()))
