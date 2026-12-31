# 登陸船團共用的登陸艇與機砲（完整版才用到；背景版的外形在 convoy_kit.py）。每個函式傳名字進來，運輸艦與戰車登陸艦各自匯出一份。
# 原點：小艇＝船底正中央；砲＝甲板上的轉軸底。船身是一個零件，艏跳板是另一個、繞著下緣的鉸鏈放倒（pitch 0＝關著，負的往前放）。
# LCVP：全長 10.9、寬 3.2；載員艙長 5.26、最寬 2.39、深 1.52 公尺；兩挺 .30 機槍在後甲板；鋼跳板；木殼、兩舷貼裝甲鋼板。https://www.historyofwar.org/articles/weapons_landing_craft_vehicle_personnel.html
#   圓形的鋼板機槍座、引擎罩在艙壁後面、右邊是跳板絞盤、跳板上有可開關的觀察窗、一槳一舵、保護螺旋槳的艉鰭；LCM(3) 的貨艙 32×9.5 呎、兩具柴油機、雙槳雙舵、有窺孔的鋼板操舵室、機槍在操舵室旁：
#     美國海軍 1945 年的登陸艇手冊 https://ibiblio.org/hyperwar/USN/ref/SurfSkill/SurfSkill-3.html
# LCM(3)：15.2×4.3 公尺 https://en.wikipedia.org/wiki/Landing_Craft_Mechanized
# LCP(L)：全長 11.2、寬 3.3 公尺；木殼、尖艏沒有跳板、兩挺 .30 機槍在艏部、裡面是矮長凳：https://www.historyofwar.org/articles/weapons_landing_craft_personnel_large.html
# 40 公厘波佛斯 L/60 的砲管長 2.25 公尺：https://en.wikipedia.org/wiki/Bofors_40_mm_L/60_gun ；砲架的樣子照照片，尺寸估計。
# 估計的：小艇各部位的高度、機槍座與舵輪的位置、LCP(L) 的艙長、LCM 跳板上半部的格柵（照片上看得到，大小估計）。
from convoy_kit import *
from ships_guns import extrude, tubes

def trough(m, st, cols, rake=0., kind=PAINT):
    """挖空的船身：st＝[(z, 半寬, 船底高, 舷緣高, 艙壁上緣離中線, 艙壁上緣高, 艙底半寬, 艙底高)…]，實心的段落把艙底寫成跟甲板一樣高。cols＝(船底, 下緣, 舷側, 舷緣, 內壁, 艙底)。rake＝最前面的斷面每高 1 公尺往前斜多少。木殼的用素面漆，鋼殼的才有掉漆"""
    vs = []; q = 14; keel, low, side, rim, inner, floor = cols
    for z, w, lo, H, wt, yt, wf, yf in st:
        half = [(w * .7, lo), (w * .97, lo + (H - lo) * .4), (w, lo + (H - lo) * .78), (w + .04, H), (w - .1, H), (wt, yt), (wf, yf)]; tilt = rake if z == st[-1][0] else 0.
        vs += [(x, y, z + (y - lo) * tilt) for x, y in half] + [(-x, y, z + (y - lo) * tilt) for x, y in half[::-1]]
    fs = [[j * q + i, j * q + (i + 1) % q, (j + 1) * q + (i + 1) % q, (j + 1) * q + i] for j in range(len(st) - 1) for i in range(q)]; cs = [low, side, side, rim, inner, inner, floor, inner, inner, rim, side, side, low, keel] * (len(st) - 1)
    solid(m, vs, fs + [list(range(q)), [(len(st) - 1) * q + i for i in range(q)]], cs + [side, side], kind, [i for i in range(len(fs)) if i % q in (0, 1, 11, 12)]); fade(m, len(m.parts) - 1, .8)

def prop(m, x, y, z, r, rudder=.8):
    """小艇的螺旋槳、艉軸、舵"""
    i = len(m.parts); pipe(m, [(x, y + .1, z + 1.4), (x, y, z - .1)], [.05, .09], BRONZE, 4, STL)
    for k in range(3): a = k / 3 * math.tau; block(m, (.22, r, .05), (x - math.sin(a) * r * .5, y + math.cos(a) * r * .5, z - .05), BRONZE, STL, rot=(0, .5, a))
    block(m, (.06, rudder, .45), (x, y + .1, z - .45), KEEL); group(m, i)

def mg30(m, x, y, z, yaw, r=.44, big=False):
    """圓形鋼板機槍座與機槍"""
    i = len(m.parts); post(m, x, z, y - .3, y + .22, r, STEEL, r, DARK, 7, PLAIN); f = At(x, y + .55, z, yaw); k = 1.35 if big else 1.; pipe(m, [f(0, -.4, 0), f(0, -.02, 0)], .06, STEEL, 3)
    slab(m, f, (.11 * k, .16 * k, .62 * k), (0, .03, -.05), DARK, STL); pipe(m, [f(0, .05, .24), f(0, .05, .86 * k)], [.05 * k, .03 * k], DARK, 4, STL); slab(m, f, (.2, .2, .14), (.17, 0, .02), OLIVE, PLAIN); group(m, i)

def lcvp_hull(name, c, d):
    m = Model(name); inner, low = mul(c, .8), mul(c, .72); D = lambda z, w, lo, H: (z, w, lo, H, w - .16, H - .14, w * .5, H - .14); C = lambda z, w, lo, H: (z, w, lo, H, 1.22, H - .1, 1.18, .5)
    trough(m, [D(-5.4, 1.36, .46, 1.92), D(-2.2, 1.6, .08, 1.92), C(-2.17, 1.6, .08, 1.92), C(.6, 1.6, 0., 1.98), C(3.1, 1.55, .08, 2.1), C(4.5, 1.46, .36, 2.24), C(5.0, 1.4, .56, 2.3)], (low, low, c, d, inner, mul(inner, .7)), .24, PLAIN)
    plates(m, [flat(sd * x, .5, .9 + z, .3, 5.6, PLANKS if k % 2 else TEAK[1], up=.03) for k, (x, z) in enumerate(((.18, 0.), (.55, .1), (.92, 0.))) for sd in SIDES], WD)
    plates(m, [([(sd * (1.145 + .032 * y), y, z + u) for y, u in ((.55, -.06), (.55, .06), (1.8, .06), (1.8, -.06))], (-sd, 0, 0), d) for z in (-1.4, -.4, .6, 1.6, 2.6, 3.6) for sd in SIDES])          # 內壁的肋骨
    for y in (.95, 1.5): plates(m, [([(sd * (w0 + .05), y0 - .05, z0), (sd * (w1 + .05), y1 - .05, z1), (sd * (w1 + .05), y1 + .05, z1), (sd * (w0 + .05), y0 + .05, z0)], (sd, 0, 0), low) for z0, w0, y0, z1, w1, y1 in ((-5.3, 1.38 if y > 1 else 1.33, y, -2.2, 1.6, y), (-2.2, 1.6, y, 3.1, 1.56, y + .1), (3.1, 1.56, y + .1, 4.9, 1.43, y + .3)) for sd in SIDES])          # 護舷木
    plates(m, [([(sd * 1.63, .9, z - .04), (sd * 1.63, .9, z + .04), (sd * 1.65, 1.84, z + .04), (sd * 1.65, 1.84, z - .04)], (sd, 0, 0), low) for z in (-1.6, 0., 1.6) for sd in SIDES])                  # 裝甲鋼板的接縫
    i = len(m.parts); block(m, (1.15, .62, 1.8), (0, 2.02, -3.2), d, PLAIN, taper=.88); block(m, (.8, .08, 1.1), (0, 2.35, -3.2), STEEL, GRILLE); block(m, (.5, .55, .22), (.86, 1.95, -2.35), c); block(m, (.3, .3, .3), (-.8, 1.55, -2.02), DARK, STL); pipe(m, [(.5, 1.7, -4.2), (.5, 2.3, -4.35), (.5, 2.45, -4.6)], .06, DARK, 5, STL)
    ringv = [(.86 + .24 * math.cos(a), 2.3 + .24 * math.sin(a), -2.52) for a in (k / 6 * math.tau for k in range(6))]; sweep(m, [ringv, [(x, y, z - .05) for x, y, z in ringv]], DARK, PLAIN); group(m, i)          # 舵輪
    for sd in SIDES: mg30(m, sd * .82, 1.85, -4.55, sd * .25)
    i = len(m.parts); [block(m, (.1, .16, .34), (sd * w, y + .06, z), STEEL) for sd in SIDES for z, w, y in ((-4.9, 1.38, 1.92), (4.2, 1.42, 2.22))]; block(m, (.1, .55, 2.6), (0, .1, -3.6), low, taper=.8); group(m, i); prop(m, 0, .3, -4.75, .3); return m

def lcvp_ramp(name, c, d):
    """跳板：外面有加強肋與兩道觀察縫，裡面有防滑橫條、鋼索眼板"""
    m = Model(name); k = .24; box = lambda x, w, y0, y1, z, t, col, kind=PLAIN: sweep(m, [[(x + u * w / 2, y, z + y * k + v) for u, v in ((-1, 0), (1, 0), (1, t), (-1, t))] for y in (y0, y1)], col, kind)
    box(0, 2.62, -.04, 1.86, .02, .1, c, PAINT); i = len(m.parts); [box(x, .1, 0., 1.8, .12, .07, d) for x in (-1.1, -.4, .4, 1.1)]; plates(m, [([(u * 1.15, y + v, (y + v) * k - .01) for u, v in ((-1, 0), (1, 0), (1, .08), (-1, .08))], (0, .2, -1), STEEL) for y in (.25, .6, .95)]); plates(m, [([(sd * .62 + u, y, y * k + .17) for u, y in ((-.23, 1.36), (.23, 1.36), (.23, 1.6), (-.23, 1.6))], (0, -.2, 1), d) for sd in SIDES]); plates(m, [([(sd * .62 + u, y, y * k + .22) for u, y in ((-.17, 1.45), (.17, 1.45), (.17, 1.52), (-.17, 1.52))], (0, -.2, 1), SMOKE) for sd in SIDES]); [box(sd * 1.22, .12, 1.7, 1.9, -.08, .12, DARK, STL) for sd in SIDES]; group(m, i); return m

def lcm_hull(name, c, d):
    m = Model(name); inner, low = mul(c, .8), mul(c, .72); D = lambda z, w, lo, H: (z, w, lo, H, w - .2, H - .12, w * .5, H - .12); C = lambda z, w, lo, H: (z, w, lo, H, 1.48, H - .1, 1.45, .72)
    trough(m, [D(-7.5, 1.95, .7, 2.25), D(-6.2, 2.1, .3, 2.22), D(-3.6, 2.15, 0., 2.25), C(-3.57, 2.15, 0., 2.25), C(1.4, 2.15, 0., 2.35), C(4.4, 2.1, .12, 2.6), C(6.2, 1.98, .55, 2.85), C(6.85, 1.9, .82, 2.95)], (low, low, c, d, inner, mul(inner, .7)), .16)
    plates(m, [flat(0, .72, z, 2.7, .09, STEEL, up=.03) for z in (-2.6, -1.4, -.2, 1., 2.2, 3.4, 4.6, 5.6)]); plates(m, [([(sd * (1.41 + .02 * y), y, z + u) for y, u in ((.8, -.07), (.8, .07), (2.1, .07), (2.1, -.07))], (-sd, 0, 0), d) for z in (-2.8, -1.4, 0., 1.4, 2.8, 4.2, 5.4) for sd in SIDES])
    plates(m, [([(sd * 2.2, y0, z + u) for y0, u in ((.9, -.05), (.9, .05), (2.1, .05), (2.1, -.05))], (sd, 0, 0), low) for z in (-5., -3., -1., 1., 3.) for sd in SIDES]); plates(m, [([(sd * (w0 + .05), 1.42 + a, z0), (sd * (w1 + .05), 1.42 + b, z1), (sd * (w1 + .05), 1.54 + b, z1), (sd * (w0 + .05), 1.54 + a, z0)], (sd, 0, 0), low) for z0, w0, a, z1, w1, b in ((-7.3, 1.98, .1, -3.6, 2.15, 0.), (-3.6, 2.15, 0., 1.4, 2.15, .05), (1.4, 2.15, .05, 6., 2., .5)) for sd in SIDES])
    i = len(m.parts); block(m, (1.7, 1.45, 1.75), (0, 2.8, -5.), c, PLAIN, taper=.94); block(m, (1.66, .08, 1.7), (0, 3.52, -5.), d); [plates(m, [tile(At(0, 3.1, -5., a), u, 0, .46, .12, SMOKE, .86)]) for a in (0., OUT, -OUT) for u in (-.36, .36)]; plates(m, [tile(At(0, 2.75, -5., AFT), 0, 0, .7, 1.2, DARK, .9)]); block(m, (.6, .1, .6), (0, 3.6, -5.), DARK, PLAIN); group(m, i, i)          # 操舵室：四面窺孔、頂蓋
    i = len(m.parts); [block(m, (1., .16, 1.2), (sd * 1.35, 2.2, -6.5), STEEL, GRILLE) for sd in SIDES]; [block(m, (.9, .12, 1.3), (sd * 1.4, 2.2, -4.5), d) for sd in SIDES]; [pipe(m, [(sd * 1.7, 2.1, -7.), (sd * 1.7, 2.75, -7.), (sd * 1.7, 2.85, -7.3)], .08, DARK, 5, STL) for sd in SIDES]; [block(m, (.12, .2, .42), (sd * w, y, z), STEEL) for sd in SIDES for z, w, y in ((-7., 1.85, 2.3), (-2., 2.1, 2.34), (5.6, 1.96, 2.86))]; tube(m, [P(-.7, 2.35, -3.95), P(.7, 2.35, -3.95)], [.24 * K] * 2, DARK, n=7, kind=STL); group(m, i)
    for sd in SIDES: mg30(m, sd * 1.35, 2.2, -5.5, sd * .4, .5, True); prop(m, sd * .85, .45, -6.6, .36, .9)
    return m

def lcm_ramp(name, c, d):
    """鋼跳板：下半是鋼板與加強肋，上半是看得穿的格柵"""
    m = Model(name); k = .16; box = lambda x, w, y0, y1, z, t, col, kind=PLAIN: sweep(m, [[(x + u * w / 2, y, z + y * k + v) for u, v in ((-1, 0), (1, 0), (1, t), (-1, t))] for y in (y0, y1)], col, kind)
    box(0, 3.3, -.05, 1.3, .02, .14, c, PAINT); box(0, 2.9, 1.3, 2.2, .06, .05, STEEL, GRILLE); i = len(m.parts); [box(sd * 1.54, .22, 1.3, 2.3, .02, .14, c, PAINT) for sd in SIDES]; box(0, 3.3, 2.16, 2.36, .02, .14, c, PAINT); [box(x, .12, .02, 1.26, .16, .08, d) for x in (-1.3, -.65, 0., .65, 1.3)]; plates(m, [([(u * 1.4, y + v, (y + v) * k - .01) for u, v in ((-1, 0), (1, 0), (1, .1), (-1, .1))], (0, .15, -1), STEEL) for y in (.3, .7, 1.1)]); [box(sd * 1.5, .16, 2.1, 2.3, -.1, .14, DARK, STL) for sd in SIDES]; group(m, i, 0); return m

def lcpl(name, c, d):
    """人員登陸艇 LCP(L)：圓尖的艏部、沒有跳板；前面兩個機槍座，中間是載員艙"""
    m = Model(name); inner, low = mul(c, .8), mul(c, .72); D = lambda z, w, lo, H: (z, w, lo, H, max(.03, w - .16), H - .1, w * .5, H - .1); C = lambda z, w, lo, H: (z, w, lo, H, 1.2, H - .08, 1.14, .5)
    trough(m, [D(-5.5, 1.42, .46, 1.85), D(-2.4, 1.65, .08, 1.85), C(-2.37, 1.65, .08, 1.85), C(2.1, 1.55, .04, 2.), D(2.13, 1.55, .04, 2.), D(3.7, 1.22, .3, 2.12), D(4.9, .7, .8, 2.24), D(5.55, .16, 1.4, 2.32)], (low, low, c, d, inner, mul(inner, .7)), 0., PLAIN)
    plates(m, [flat(sd * x, .5, -.15, .34, 4.3, PLANKS if x > .5 else TEAK[1], up=.03) for x in (.2, .62) for sd in SIDES], WD); i = len(m.parts); [block(m, (.36, .4, 4.1), (sd * .98, .7, -.15), TEAK[2], WD) for sd in SIDES]; group(m, i)          # 兩側的矮長凳
    i = len(m.parts); block(m, (1.15, .6, 1.8), (0, 1.98, -3.4), d, PLAIN, taper=.88); block(m, (.8, .08, 1.1), (0, 2.3, -3.4), STEEL, GRILLE); block(m, (.5, .55, .22), (.86, 1.9, -2.6), c); ringv = [(.86 + .24 * math.cos(a), 2.25 + .24 * math.sin(a), -2.8) for a in (k / 6 * math.tau for k in range(6))]; sweep(m, [ringv, [(x, y, z - .05) for x, y, z in ringv]], DARK, PLAIN); [block(m, (.1, .16, .34), (sd * w, y, z), STEEL) for sd in SIDES for z, w, y in ((-5., 1.44, 1.9), (3.9, 1.1, 2.16))]; block(m, (.1, .55, 2.6), (0, .1, -3.6), low, taper=.8); group(m, i)
    for sd in SIDES: mg30(m, sd * .56, 1.95, 3., sd * .15)
    for y in (.95, 1.45): plates(m, [([(sd * (w0 + .06), y0 - .05, z0), (sd * (w1 + .06), y1 - .05, z1), (sd * (w1 + .06), y1 + .05, z1), (sd * (w0 + .06), y0 + .05, z0)], (sd, 0, .2 if z0 > 2 else 0), low) for z0, w0, y0, z1, w1, y1 in ((-5.4, 1.42, y, -2.4, 1.64, y), (-2.4, 1.64, y, 2.1, 1.54, y + .06), (2.1, 1.54, y + .06, 3.7, 1.2, y + .24)) for sd in SIDES])
    prop(m, 0, .3, -4.85, .3); return m

# ---- 砲 ----

def oerlikon20(name, xs, c, d):
    """20 公厘厄利空的俯仰部分：機匣、砲管、彈鼓、砲盾、肩托"""
    m = Model(name); s = len(m.parts)
    for x in xs: block(m, (.2, .26, 1.05), (x, 0, -.1), STEEL, STL); tubes(m, (x,), .03, 0, [(.35, .09), (.9, .07), (.92, .05), (1.75, .045)], STEEL, 5); post(m, x, -.1, .13, .4, .24, DARK, n=8)
    group(m, s); s = len(m.parts); w = max(xs)
    for sd in SIDES: block(m, (.52, 1., .05), (sd * (w + .42), .1, .42), c, taper=.85); block(m, (.5, .05, .1), (sd * (w + .42), .1, .46), d); bar(m, (sd * (w + .1), -.05, -.85), (sd * (w + .22), -.05, -1.2), .04, DARK, n=3)
    block(m, (2 * w + .5, .16, .3), (0, -.16, .1), d); group(m, s); return m

BOF = (0, 1.3, .1)          # 40 公厘砲的耳軸
def bofors(name, n, c, d):
    """40 公厘波佛斯的砲架（n＝幾管）：轉盤、兩片托架、左右瞄準手的座位與腳踏、裝填手站的平台與護欄"""
    m = Model(name); w = .42 if n == 1 else .72; post(m, 0, 0, 0, .16, 1.12 + w * .3, STEEL, n=12); s = len(m.parts); block(m, (w * 2 + .3, .34, 1.7), (0, .32, -.05), d)
    for sd in SIDES:
        extrude(m, sd * w, [(-.7, .3), (.75, .3), (.38, 1.5), (-.25, 1.5)], .16, c); block(m, (.42, .08, .42), (sd * (w + .5), .78, -.35), DARK, PLAIN); bar(m, (sd * (w + .5), .78, -.35), (sd * (w + .3), .3, -.2), .05, STEEL, n=4); block(m, (.36, .07, .5), (sd * (w + .5), .28, .55), STEEL)
        block(m, (.4, .4, .4), (sd * (w + .3), 1.15, .35), d); ringv = [(sd * (w + .56), 1.15 + .2 * math.cos(a), .35 + .2 * math.sin(a)) for a in (k / 6 * math.tau for k in range(6))]; sweep(m, [ringv, [(x + sd * .05, y, z) for x, y, z in ringv]], DARK, PLAIN); bar(m, (sd * (w + .32), 1.3, .4), (sd * (w + .32), 1.85, .5), .035, STEEL, n=3)
    group(m, s); s = len(m.parts); q = 1.725 if n > 1 else 1.445; block(m, (w * 2 + .9, .08, q - .775), (0, .56, -(q + .775) / 2), d); bar(m, (0, .55, -1.3), (0, .3, -.7), .12, STEEL, n=4); e = w + .42; rail(m, [(-e, .58, -.85), (-e, .58, .045 - q), (e, .58, .045 - q), (e, .58, -.85)], STEEL, .8, 1.6, None, 1); group(m, s); return m

def bofors_g(name, n, c, d):
    """俯仰部分：機匣、彈夾導槽與露出來的砲彈、水套（單管是氣冷的復進簧）、砲管、喇叭形的防火帽"""
    m = Model(name); s = len(m.parts); xs = (0.,) if n == 1 else (-.24, .24)
    for x in xs: block(m, (.34, .42, 1.35), (x, -.02, -.4), c, PLAIN); block(m, (.26, .36, .4), (x, .36, -.45), DARK, STL); [block(m, (.05, .05, .42), (x + q, .58, -.4), BRONZE, STL) for q in (-.07, .07)]; block(m, (.28, .12, .5), (x, -.1, -1.25), STEEL, STL)
    block(m, (.9 if n > 1 else .6, .2, .5), (0, -.1, .1), d); group(m, s); s = len(m.parts)
    for x in xs: tubes(m, (x,), 0, 0, [(.28, .13), (1., .12), (1.02, .06), (2.02, .045), (2.25, .09)] if n > 1 else [(.28, .15), (.95, .11), (.97, .06), (2.02, .045), (2.25, .09)], STEEL, 6)
    group(m, s); return m
BOFORS = dict(axis=BOF, reach=2.25)          # 零件表共用的部分

FIVE = (0, 2.05, .15)
def five38(name, c, d):
    """五吋 L/38 單管開放式砲架（沒有砲室）的轉動部分：座圈、平台、兩片托架、左右瞄準手、引信測合機、後面的踏板與護欄"""
    m = Model(name); post(m, 0, 0, 0, .34, 1.32, STEEL, n=14); prism(m, oval(0, -.1, 1.75, 1.95, 14), .32, .46, d, DARK); s = len(m.parts)
    for sd in SIDES:
        extrude(m, sd * .68, [(-1., .44), (1.15, .44), (.75, 1.5), (.45, 2.35), (-.2, 2.35), (-.65, 1.5)], .24, c); extrude(m, sd * .88, [(-.5, .46), (.6, .46), (.3, 1.4), (-.2, 1.4)], .16, d); block(m, (.55, .62, .8), (sd * 1.16, 1.5, .5), c, PLAIN, taper=.85); block(m, (.16, .16, .6), (sd * 1.22, 1.95, .62), DARK, STL)
        block(m, (.44, .08, .44), (sd * 1.3, .98, -.3), DARK, PLAIN); bar(m, (sd * 1.3, .96, -.3), (sd * 1.15, .46, -.2), .06, STEEL, n=4); block(m, (.44, .32, .08), (sd * 1.3, 1.22, -.53), DARK, PLAIN); ringv = [(sd * 1.46, 1.42 + .22 * math.cos(a), .42 + .22 * math.sin(a)) for a in (k / 7 * math.tau for k in range(7))]; sweep(m, [ringv, [(x + sd * .05, y, z) for x, y, z in ringv]], DARK, PLAIN)
    group(m, s); s = len(m.parts); block(m, (.7, .9, .55), (.95, .9, -1.15), d, PLAIN, taper=.8); post(m, .95, -1.15, 1.34, 1.5, .24, BRONZE, n=8); block(m, (.6, .55, .7), (-.95, .72, -1.1), c); rail(m, [(-1.3, .46, -.95), (-1.05, .46, -1.7), (1.05, .46, -1.7), (1.3, .46, -.95)], STEEL, .95, 1.4, None, 1); group(m, s); return m

def five38_g(name, c, d):
    """搖架、砲尾環與楔式砲閂、上面的復進筒、彈盤與推彈臂、砲管"""
    m = Model(name); s = len(m.parts); block(m, (.86, .74, 2.3), (0, -.02, .05), c, PLAIN); block(m, (.7, .72, .7), (0, 0, -1.4), STEEL, STL); block(m, (.42, .4, .1), (0, 0, -1.78), DARK, STL); block(m, (.36, .1, .9), (0, -.32, -1.75), BRONZE, STL); tube(m, [P(0, .5, z) for z in (-1.2, .9)], [.17 * K] * 2, d, n=8, kind=PAINT); block(m, (.3, .16, 1.5), (0, .4, -.1), c); block(m, (.18, .5, .5), (-.42, .32, -1.35), DARK, STL); group(m, s)
    s = len(m.parts); tubes(m, (0,), 0, 0, [(1.15, .3), (1.32, .3), (1.34, .22), (2.2, .2), (4.1, .13), (4.12, .16), (4.3, .155)], STEEL, 10); group(m, s); return m
