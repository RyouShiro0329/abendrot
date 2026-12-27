# 整臺重做：Grabhügel 墳丘（gh_*），等級一中型伏擊突擊砲。2026-12-26 銳角裝甲戰鬥室重造版。
# 依三號突擊砲（StuG III Ausf. G）特性重塑低伏、銳利、厚重楔形斜甲剪影（不是每台都做圓頂蛋殼！）：
#   1. 多面斜角裝甲戰鬥室（gh_hull）：平直銳利的傾斜側甲、前角斜切面、平整略帶收邊的車頂裝甲，
#      移除舊版雜亂大平板與粗大偽裝網捲，保留硬派德系突擊砲輪廓。
#   2. 深嵌零縫隙「豬頭」防盾（gh_gun）：樞紐設在戰鬥室前壁正中 (0, 1.56, 1.24)，
#      防盾底座直接延伸至擋泥板高度，防盾球形後緣深埋進前裝甲護領內；俯仰／偏轉皆不懸空、不穿模。
#   3. 緊湊貼頂車長圓頂感測罩（gh_eye）：直接嵌於車頂左後凹座，無突兀墊高。
#   4. 5 段斜角裝甲側裙（gh_skirt）：連續導軌吊掛、對稱整齊。
#   5. 緊貼戰鬥室後斜坡的低姿裝填尾艙（gh_feed）與雙圓形散熱風扇引擎甲板（gh_eng）＋雙不對稱排氣煙囪。
#   6. 左右獨立履帶（gh_trkL / gh_trkR）：6 對雙輪路輪、扭力臂、前驅動輪與三個托帶輪。
# 座標：x 左、y 上（地面 0）、z 前。1/2 比例烘進 bl.js，使用時 scale 2。
import os, sys, math, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'blender'))
from blib import *
from vkit import track, wheel, hatch, hook, headlamp, jerry, dome, dmount, stack, cable

random.seed(13)
TX = 1.24   # 履帶中心 X
FY = 1.18   # 低伏擋泥板頂面 Y

def hollow_stug_gun(name, z_tip, r_out, r_in, depth=.44, n=16, twist=.95, g_amp=.006):
    # 砲管起點 z = -0.10 深埋在豬頭防盾內部，絕不出現縫隙
    prof = [
        (-.10, .145), (.55, .130), (1.15, .105), (3.32, .078), (3.42, .115),
        (3.46, .152), (3.58, .152), (3.62, .118), (3.66, .152),
        (3.78, .152), (z_tip - .01, r_out), (z_tip, r_out * .94),
    ]
    R = []
    for t, r in prof:
        R.append([(math.cos(2 * pi * (j + .5) / n) * r, math.sin(2 * pi * (j + .5) / n) * r, t) for j in range(n)])
    for i in range(6):
        f = i / 5
        t = z_tip - .008 - f * depth
        ang = f * twist
        ring = []
        for j in range(n):
            a = 2 * pi * (j + .5) / n + ang
            r = r_in + (g_amp if j % 2 else -g_amp) * (1.0 if i > 0 else .4)
            ring.append((math.cos(a) * r, math.sin(a) * r, t))
        R.append(ring)
    return loft(name, R)

def bevel_oct(name, y0, y1, ring0, ring1, key='a', wt=60, id=None, b=.028):
    # 依上下兩組 2D (x, z) 多邊形環建立銳利斜甲戰鬥室，並施加輕微裝甲倒角
    n = len(ring0)
    vs = [P(x, y0, z) for x, z in ring0] + [P(x, y1, z) for x, z in ring1]
    fs = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, n + j, n + i))
    o = fix(mesh(name, vs, fs))
    if b > 0:
        bev(o, b, 2, 28)
    reg(o, key, wt, id=id)
    return o

def skirt_plate(name, s, z0, z1, x_base, y_bot, y_top, th=.062, key='b', id=None):
    # 緊湊俐落的分段斜角護甲（平順微傾＋頂鎖耳＋細加強筋）
    vs = []
    for z in (z0, z1):
        vs.append(P(s * (x_base + .04), y_bot, z))
        vs.append(P(s * x_base, y_top, z))
    for z in (z0, z1):
        vs.append(P(s * (x_base + .04 + th), y_bot + .03, z))
        vs.append(P(s * (x_base + th), y_top - .02, z))
    fs = [
        (0, 2, 3, 1), (4, 5, 7, 6),
        (1, 3, 7, 5), (0, 4, 6, 2),
        (0, 1, 5, 4), (2, 6, 7, 3),
    ]
    reg(fix(mesh(name, vs, fs)), key, 44, id=id)
    for dz in (.22, .78):
        reg(box(name + '_b', .11, .08, .08, (s * (x_base + .01), y_top + .01, z0 + (z1 - z0) * dz), b=.01), 'm', id=id)
    reg(box(name + '_r', .035, (y_top - y_bot) * .72, .065, (s * (x_base + th + .01), (y_bot + y_top) / 2, (z0 + z1) / 2), b=.008), 'd', id=id)

# ================= 1. gh_hull：三號突擊砲銳利低伏斜甲車體與戰鬥室 =================
cur[0] = 'gh_hull'
# 下車體：楔形前鼻＋低寬穩重底盤
reg(loft('low', [
    sect(z, w, t, b, n=6.0, N=28, nb=4.0) for z, w, t, b in (
        (-2.78, .94, 1.12, .44),
        (-2.50, 1.04, FY, .38),
        (2.04, 1.04, FY, .38),
        (2.56, 1.00, .88, .42),
        (2.82, .88, .60, .48),
    )
]), 'a', 52, id=20)
# 前傳動鼓與重型拖鉤
for s in (-1, 1):
    reg(lathe('fdc', [(-.10, .24), (.10, .24)], (s * .72, .70, 2.66), 'z', 16), 'd', id=21)
    hook((s * .54, .48, 2.82))

# 前斜甲備用履帶（精準貼合 z=2.04..2.56, y=1.18..0.88 斜坡，絕不懸空）
g_ang = math.atan2(1.18 - .88, 2.56 - 2.04)  # ~0.523 rad (30°)
gz, gy = 2.30, 1.03
for i in range(4):
    reg(box('spt', .34, .055, .20,
            (-.54 + i * .36, gy + .026 * math.cos(g_ang), gz + .026 * math.sin(g_ang)),
            (g_ang, 0, 0), b=.015), 'dk', id=22)

# 左右一體擋泥板（前擋泥片從擋泥板邊緣重疊鉸接，絕不浮空）
for s in (-1, 1):
    reg(box('fend', .58, .065, 5.42, (s * 1.24, FY - .015, -.05), b=.02, seg=2), 'b', id=23)
    # 擋泥板終止 z = 2.66；fflap 後緣重疊至 2.62 並向下傾
    reg(box('fflap', .58, .055, .32, (s * 1.24, FY - .07, 2.74), (.46, 0, 0), b=.018), 'b', id=23)
    reg(box('ffh', .56, .04, .08, (s * 1.24, FY - .01, 2.64), b=.008), 'm', id=23)
    # 前燈＋堅固支架
    reg(box('hlb', .08, .10, .08, (s * 1.24, FY + .05, 2.24), b=.01), 'd', id=23)
    headlamp((s * 1.24, FY + .13, 2.24), .098, 1, 'red')
    reg(lathe('tc', [(-1.52, .032), (1.52, .032)], (s * 1.04, FY + .065, -.38), 'z', 6), 'dk')
    jerry((s * 1.28, FY + .25, -1.78))

# 銳角斜甲戰鬥室（典型 StuG III Ausf. G 六／八邊形斜裝甲結構，低伏厚重）
ring_bot = [
    (-.72, 1.38),   # 左前正面
    (-1.42, .92),   # 左前斜切頰甲
    (-1.46, -.96),  # 左側甲
    (-1.12, -1.10), # 左後斜角
    (1.12, -1.10),  # 右後斜角
    (1.46, -.96),   # 右側甲
    (1.42, .92),    # 右前斜切頰甲
    (.72, 1.38),    # 右前正面
]
ring_top = [
    (-.62, 1.18),
    (-1.20, .80),
    (-1.22, -.84),
    (-.96, -.96),
    (.96, -.96),
    (1.22, -.84),
    (1.20, .80),
    (.62, 1.18),
]
bevel_oct('cas', FY - .08, 1.96, ring_bot, ring_top, 'a', 60, id=24, b=.03)

# 戰鬥室前緣裝甲護盾座（向下延伸到擋泥板 FY-0.06，向後深埋進戰鬥室 z=0.80..1.38）
# 這是解決「主砲砲盾懸空」的關鍵：防盾底座與車體、擋泥板完全一體咬死！
reg(box('gbox', .98, .80, .58, (0, 1.52, 1.14), b=.035, seg=2), 'd', id=25)
# 內凹砲口護領（包圍 gh_gun 球形後座）
reg(lathe('gcol', [(-.40, .44), (.06, .42), (.16, .37)], (0, 1.56, 1.24), 'z', 24), 'd', id=25)
# 下緣斜撐護板，銜接前裝甲與擋泥板
reg(box('gchin', .92, .16, .26, (0, FY + .05, 1.34), (.38, 0, 0), b=.02), 'b', id=25)

# 左前駕駛橫縫紅鏡（嵌在左前斜切頰甲上）
reg(box('dv', .38, .12, .14, (.94, 1.56, 1.06), (-.24, -.52, 0), b=.02, seg=2), 'd', id=26)
reg(box('dvs', .26, .045, .04, (.98, 1.56, 1.12), (-.24, -.52, 0), b=0), 'red', kind=3)

# 頂部低姿裝填手艙蓋與通風蓋（緊貼車頂 y=1.96，無厚重堆疊）
hatch((-.48, 1.96, -.28), .44, .42)
reg(lathe('vent', [(0, .14), (.06, .14), (.09, .09)], (0, 1.96, .16), 'y', 14), 'd')

# 右後緊湊遙控自衛機槍（貼合車頂）
reg(lathe('mgr', [(0, .17), (.05, .17)], (-.58, 1.96, .34), 'y', 14), 'm')
reg(box('mgs', .36, .20, .05, (-.58, 2.08, .48), (-.18, 0, 0), b=.02), 'd')
reg(box('mgb', .12, .11, .32, (-.58, 2.04, .34), b=.02), 'dk')
reg(lathe('mg', [(0, .026), (.46, .020)], (-.58, 2.04, .50), 'z', 8), 'dk')

# 天線與車尾裝甲板
reg(lathe('ant', [(0, .024), (1.42, .011)], (-1.04, 1.92, -.76), 'y', 6), 'dk')
reg(lathe('anb', [(0, .055), (.10, .055)], (-1.04, 1.92, -.76), 'y', 8), 'm')
reg(box('rear', 1.94, .56, .14, (0, .82, -2.74), b=.035, seg=2), 'b')
for s in (-1, 1):
    hook((s * .58, .50, -2.80), -1)

# 緊湊低姿車長圓頂底座（直接嵌在車頂左後 y=1.94）
dmount((.54, 1.94, -.34), .22, .06, motor=False)
# AI 射控接線箱與線束（感測罩 ↔ 控制箱 ↔ 砲座／裝填尾艙／天線）
reg(box('fctl', .24, .10, .24, (.22, 1.98, -.58), b=.02), 'd')
cable([(.40, 1.98, -.42), (.30, 1.98, -.50)], .018)
cable([(.18, 1.98, -.46), (.08, 1.98, .28), (.06, 1.96, .88)], .018)
cable([(.14, 1.98, -.68), (.06, 1.96, -.86)], .018)
cable([(.10, 1.98, -.62), (-.54, 1.98, -.72), (-.98, 1.94, -.76)], .016)

# ================= 2. gh_eye：低姿貼合圓頂感測罩 =================
cur[0] = 'gh_eye'
dome((.54, 2.00, -.34), .20, 1, 1, 'b', True)

# ================= 3. gh_feed：外露式裝甲自動裝填尾艙＋雙液壓推彈缸（弱點） =================
cur[0] = 'gh_feed'
reg(loft('fbase', [
    sect(z, w, yt, yb, n=4.2, N=24, nb=4.0) for z, w, yt, yb in (
        (-.74, .66, 1.98, 1.40),
        (-1.18, .62, 1.96, 1.42),
        (-1.42, .48, 1.82, 1.48),
    )
]), 'b', 54, id=30)
reg(box('blow', .92, .05, .36, (0, 1.96, -1.04), (-.10, 0, 0), b=.012), 'c', id=31)
# 雙外露重型液壓推彈缸＋黃銅油封環（從尾艙往前推入戰鬥室砲尾！）
for sx in (-.26, .26):
    reg(lathe('ram_cyl', [(-1.34, .072), (-.86, .072)], (sx, 2.02, 0), 'z', 12), 'm', id=32)
    reg(lathe('ram_c1', [(-1.30, .088), (-1.22, .088)], (sx, 2.02, 0), 'z', 12), 'brass', id=32)
    reg(lathe('ram_rod', [(-.86, .036), (-.50, .036)], (sx, 2.02, 0), 'z', 8), 'dk', id=32)
# 黃銅液壓主進油管（從尾艙往前連至主砲護領方向）
reg(tube('fpipe', [(.52, 1.72, -.92), (.70, 1.72, -.20), (.66, 1.70, .62)], .036, 8), 'brass', id=32)
# 動力導管：由引擎甲板前引直入自動裝填尾艙
reg(tube('epwr', [(-.24, FY + .20, -1.46), (-.24, 1.46, -1.38), (-.22, 1.56, -1.24)], .040, 8), 'dk', id=32)

# ================= 4. gh_eng：雙風扇引擎甲板＋雙不對稱煙囪 =================
cur[0] = 'gh_eng'
reg(loft('deck', [
    sect(z, w, t, b, n=5.0, N=26, nb=4.0) for z, w, t, b in (
        (-1.02, 1.00, FY + .16, FY - .06),
        (-1.76, 1.04, FY + .22, FY - .06),
        (-2.54, .92, FY + .10, FY - .08),
    )
]), 'b', 52, id=34)
for s in (-1, 1):
    reg(lathe('fng', [(-.04, .32), (.05, .32)], (s * .48, FY + .22, -1.72), 'y', 18), 'dk', id=143)
    for i in range(4):
        reg(box('fgb', .54, .03, .04, (s * .48, FY + .27, -1.90 + i * .12), b=0), 'm', id=143)
    reg(box('ain', .13, .26, .74, (s * 1.02, 1.08, -1.80), b=.025), 'd')
    for i in range(4):
        reg(box('aig', .03, .20, .03, (s * 1.08, 1.08, -2.05 + i * .17), b=0), 'm', id=144)
reg(lathe('muf', [(-.75, .17), (.75, .17)], (0, .90, -2.86), 'x', 14), 'dk')
for s in (-1, 1):
    reg(box('mfb', .09, .24, .12, (s * .58, .94, -2.76), b=.01), 'm')
    reg(tube('exp', [(s * .68, .90, -2.86), (s * .68, 1.20, -2.76), (s * .52, 1.28, -2.62)], .062, 8), 'dk')
stack(.52, -2.62, 1.18, 2.28, .080)
stack(-.52, -2.62, 1.18, 2.08, .070)

# ================= 5. gh_skirt：連續吊掛樑＋5 段緊湊斜角護甲 =================
cur[0] = 'gh_skirt'
for s in (-1, 1):
    reg(box('skr', .14, .10, 5.08, (s * 1.48, FY - .03, -.08), b=.015), 'd', id=145)
    for idx in range(5):
        z0 = -2.56 + idx * 1.00
        z1 = z0 + .96
        skirt_plate(f'sk{idx}', s, z0, z1, 1.46, .56, FY - .05, .062, key=('c' if idx == 2 else 'b'), id=146)

# ================= 6. gh_trkL / gh_trkR：左右獨立履帶 =================
for s, nm in ((1, 'gh_trkL'), (-1, 'gh_trkR')):
    cur[0] = nm
    track(s * TX, .40, -2.35, 2.25, .30, .32, .33, step=.15,
          wheels=[(-1.55 + k * .62, .34, .27) for k in range(6)] + [(z, .50, .08) for z in (-1.1, 0, 1.1)])
    for k in range(6):
        z = -1.55 + k * .62
        for d in (-.10, .10):
            wheel(s * TX + d, .34, z, .27, .09, side=(1 if d > 0 else -1), bolts_n=6 if d * s > 0 else 0)
        reg(box('arm', .08, .08, .40, (s * (TX - .24), .42, z + .18), (-.35, 0, 0), b=.01), 'd', id=149)
    for z in (-1.1, 0, 1.1):
        reg(lathe('rr', [(-.06, .08), (.06, .08)], (s * TX, .50, z), 'x', 10), 'm', id=150)
    wheel(s * TX, .33, 2.25, .30, .30, key='d', side=s, bolts_n=8)
    for k in range(12):
        a = 2 * pi * k / 12
        reg(box('tooth', .08, .06, .07, (s * TX, .33 + math.sin(a) * .31, 2.25 + math.cos(a) * .31), (pi / 2 - a, 0, 0), b=0), 'm', id=151)
    wheel(s * TX, .33, -2.35, .27, .30, side=s, bolts_n=6)

# ================= 7. gh_gun：樞紐置中球形後座「豬頭」防盾＋空心膛線 7.5 公分 L/48 長砲 =================
# 原點在 (0, 1.56, 1.24) (vmodels.js: 0, 0.78, 0.62) — 球形後緣深埋在 gbox/gcol 內，轉動絕不分離懸空！
cur[0] = 'gh_gun'
reg(loft('pig', [sect(z, w, w * .90, -w * .90, n=2.0, N=28, nb=2.0) for z, w in (
    (-.44, .34), (-.24, .41), (.0, .43), (.18, .40), (.36, .31), (.52, .20), (.66, .145)
)]), 'b', 58, id=50)
reg(hollow_stug_gun('brl', 3.84, .128, .054, .44, 16, .95, .006), 'dk', id=51)
for s in (-1, 1):
    reg(box('mbs', .04, .20, .10, (s * .155, 0, 3.72), b=0), 'dk')
reg(lathe('esrv', [(-.46, .075), (-.34, .075)], (0, -.04, -.04), 'x', 10), 'brass', id=52)

bpy.context.view_layer.update()
for o in bpy.data.objects:
    o.matrix_world = Matrix.Scale(.5, 4) @ o.matrix_world
out = bake()
with open(os.path.join(HERE, 'gh_bl.js'), 'w') as f:
    f.write('export const GH_BL=' + json.dumps(out) + ';\n')
d = json.loads(open(os.path.join(HERE, 'bl.js')).read().split('=', 1)[1])
d.update(out)
open(os.path.join(HERE, 'bl.js'), 'w').write('export const BL=' + json.dumps(d))
print('gh_bl:', {k: len(v) for k, v in out.items()})
