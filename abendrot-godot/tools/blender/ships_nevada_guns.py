# 內華達號參戰大版（ships.py -- --fine）會動的東西：五吋砲的砲管、40 公厘四聯裝、20 公厘、指揮儀、雷達天線、吊車、水上機。原點與命名規則同 ships_guns.py。
# 尺寸是實船公尺，根據：
#   5 吋 L/38 全長 5.68、雙聯裝砲管間距 2.13 公尺；40 公厘 L/56 全長 3.78、四聯裝兩對砲管相距 1.52 公尺、同一對間距 0.24 公尺；20 公厘 L/70 全長 2.21 公尺：navweaps.com 的 WNUS_5-38_mk12、WNUS_4cm-56_mk12、WNUS_2cm-70_mk234
#   指揮儀、吊車的外框量自 1944 年 10 月的迷彩圖；雷達（SK 的方形床墊、Mk 3 的兩排長天線、Mk 4 的弧形天線）照 1944 年 5 月 14 日與 9 月 17 日的照片。雷達天線的邊長、機砲的座椅與彈夾是估的
#   OS2U 魚狗式：全長 10.24、翼展 10.94 公尺（模型取整數 10.3 與 11.0），中央一個大浮筒、翼尖兩個小浮筒：en.wikipedia.org/wiki/Vought_OS2U_Kingfisher。不畫標誌
from ships_kit import *
from ships_guns import extrude, tubes
import ships_kit

def bar(m, a, b, r, col, r1=None, kind=None, n=5):
    """漆成灰色的細管子用油漆的材質：砲鋼的材質有一圈一圈的明暗條紋，畫在淺色的管子上會像理髮廳的燈柱"""
    ships_kit.bar(m, a, b, r, col, r1, kind if kind is not None else STL if col in (STEEL, DARK) else PAINT, n)

def nev_side_g(c, d, roof):
    """5 吋 L/38 砲管一對，根部有短短一截橡皮砲衣"""
    m = Model('nev_side_g')
    for x in (-1.065, 1.065): tube_gun(m, [(-.5, .27), (1.1, .28), (1.75, .25), (1.77, .2), (4.15, .125), (4.2, .155), (4.4, .15)], .064, d, 6, PAINT); m.parts[-1] = ([p + V((x * K, 0, 0)) for p in m.parts[-1][0]],) + m.parts[-1][1:]
    return m

def nev_quad(c, d, roof):
    """40 公厘四聯裝的轉盤：兩片托架、左右操作座與瞄準架、後面裝填手站的平台"""
    m = Model('nev_quad'); post(m, 0, 0, 0, .2, 1.62, STEEL, n=12); s = len(m.parts); block(m, (2.5, .4, 1.9), (0, .36, -.1), d)
    for x in (-1.2, 1.2): extrude(m, x, [(-.85, .3), (.8, .3), (.4, 1.62), (-.4, 1.62)], .2, c)
    for x in (-1.62, 1.62): block(m, (.55, .1, .55), (x, .68, -.1), DARK, PLAIN); block(m, (.12, .5, .12), (x * .94, .45, -.1), STEEL); block(m, (.5, .45, .5), (x * .98, 1.12, .5), d); bar(m, (x, 1.3, .5), (x, 1.85, .62), .05, STEEL, n=3)
    group(m, s); s = len(m.parts); block(m, (3., .1, 1.05), (0, .72, -1.42), d); rail(m, [(-1.45, .75, -1.), (-1.45, .75, -1.9), (1.45, .75, -1.9), (1.45, .75, -1.)], STEEL, .85, 1.9, None, 1); group(m, s); return m

def nev_quad_g(c, d, roof):
    m = Model('nev_quad_g'); s = len(m.parts)
    for x in (-.762, .762): block(m, (.58, .5, 1.7), (x, -.02, -.35), c); block(m, (.5, .42, .5), (x, .4, -.55), DARK, STL)                                             # 機匣、上面的彈夾導槽
    block(m, (1., .2, .5), (0, -.05, 0), d); group(m, s); s = len(m.parts)
    for x in (-.884, -.64, .64, .884): tubes(m, (x,), 0, 0, [(.45, .1), (1.3, .06), (2.62, .045), (2.95, .085)], STEEL, 5)
    group(m, s); return m

def nev_single(c, d, roof):
    """20 公厘機砲：砲管、圓彈鼓、兩片砲盾、肩托"""
    m = Model('nev_single'); block(m, (.22, .28, 1.), (0, 0, -.1), STEEL); tubes(m, (0,), .03, 0, [(.35, .09), (1.5, .045)], STEEL, 4); post(m, 0, -.05, .13, .42, .23, DARK, n=5); s = len(m.parts)
    for x in (-.4, .4): block(m, (.5, .95, .07), (x, .1, .42), c, taper=.85)
    group(m, s); return m

def nev_dual(c, d, roof):
    """高平兩用指揮儀 Mk 37：前面下半直、上半往後斜的方頭，左右伸出測距儀，頂上是 Mk 4 雷達上下兩片弧形天線"""
    m = Model('nev_dual'); post(m, 0, 0, 0, .28, 1.42, d, n=14); prof = [(1.55, .2), (1.55, 1.25), (.75, 2.2), (-1.5, 2.25), (-1.6, 2.05), (-1.6, .2)]
    sweep(m, [[(x, y, z) for z, y in prof] for x in (-1.55, 1.55)], c); s = len(m.parts); e = 2.35; tube(m, [P(u, 1.35, -.3) for u in (-e, -e + .6, -e + .65, -1.5, 1.5, e - .65, e - .6, e)], [q * K for q in (.36, .36, .27, .3, .3, .27, .36, .36)], c, n=8, kind=PAINT)
    for x in (-1, 1): block(m, (.4, .3, .12), (x * (e - .3), 1.35, .06), DARK, PLAIN); block(m, (.1, 1.35, .7), (x * 1.56, 1., -.95), d); block(m, (.55, .45, .14), (x * .85, 1.78, 1.14), DARK, PLAIN, rot=(-.7, 0, 0))
    block(m, (.8, .4, .12), (0, .85, 1.56), DARK, PLAIN); block(m, (.85, 1.3, .12), (0, 1.05, -1.61), DARK, PLAIN); block(m, (.8, .24, .8), (.6, 2.3, -.8), d); rail(m, [(-1.4, 2.2, .4), (-1.4, 2.22, -1.4), (1.4, 2.22, -1.4), (1.4, 2.2, .4)], STEEL, .7, 2.2, None, 1); group(m, s); s = len(m.parts)
    for x in (-.55, .55): extrude(m, x, [(-.35, 2.15), (.35, 2.15), (.2, 3.2), (-.1, 3.2)], .14, d)
    bar(m, (-1., 3.12, .05), (1., 3.12, .05), .12, STEEL, n=5)
    for y in (2.78, 3.72):                                                                           # 弧面往前開口：中間凹、上下兩緣往前
        sweep(m, [[(x, y + v * .46, .22 + v * v * .34 + t) for v in (-1., 0., 1.)] + [(x, y + v * .46, .3 + v * v * .34 + t) for v in (1., 0., -1.)] for t in (0.,) for x in (-1.05, 1.05)], STEEL, GRILLE)
        for x in (-1.05, 0., 1.05): sweep(m, [[(x + q, y + v * .5, .12 + v * v * .34) for v in (-1., 0., 1.)] + [(x + q, y + v * .5, .32 + v * v * .34) for v in (1., 0., -1.)] for q in (-.05, .05)], d)
    group(m, s); return m

def nev_control(c, d, roof):
    """射控室頂上的 Mk 3 射控雷達：轉座、上下兩排長天線"""
    m = Model('nev_control'); post(m, 0, 0, 0, .22, .5, d, n=8); s = len(m.parts); block(m, (.5, 1.2, .5), (0, .75, -.05), d); block(m, (1., .5, .3), (0, .85, .2), d)
    for y in (.5, 1.2):
        block(m, (3.6, .5, .1), (0, y, .52), STEEL, GRILLE); block(m, (3.7, .09, .2), (0, y + .27, .52), c); block(m, (3.7, .09, .2), (0, y - .27, .52), c)
        for x in (-1.8, -.6, .6, 1.8): block(m, (.09, .56, .2), (x, y, .52), c)
    for x in (-1.2, 1.2): bar(m, (x * .3, .85, .15), (x, .85, .46), .07, STEEL, n=3); block(m, (.12, .9, .12), (x, .85, .46), d)
    group(m, s); return m

def nev_search(c, d, roof):
    """前桅頂上的 SK 對空搜索雷達：方形的床墊天線，邊長約 5.2 公尺，後面有撐架"""
    m = Model('nev_search'); post(m, 0, 0, 0, .5, .42, d, .32, n=8); s = len(m.parts); y0, h, z = .75, 5.1, .4; w = 2.6; bar(m, (0, .3, 0), (0, y0 + h * .86, 0), .17, d, .1, n=6)
    for k in range(7): block(m, (w * 2 + .16, .14, .14), (0, y0 + h * k / 6, z), c)                        # 鏤空的格架：後面看得到天空
    for k in range(7): block(m, (.12, h, .16), (-w + w * k / 3, y0 + h / 2, z + .02), c)
    for k in range(6): block(m, (w * 2 - .5, .07, .07), (0, y0 + h * (k + .5) / 6, z + .3), STEEL)            # 前面一排排的偶極
    for y in (y0 + h * .25, y0 + h * .5, y0 + h * .75):
        for x in (-1, 1): bar(m, (0, y, 0), (x * w * .66, y, z - .05), .07, STEEL, n=3)
        bar(m, (0, y, 0), (0, y, z), .09, STEEL, n=3)
    block(m, (1.5, .09, .16), (0, y0 + h + .42, z), c); [block(m, (.09, .8, .16), (x, y0 + h + .4, z), c) for x in (-.75, .75)]; block(m, (1.6, .09, .16), (0, y0 + h + .8, z), c); group(m, s); return m

def nev_crane(c, d, roof):
    """艉部的水上機吊車：轉盤上一根往前彎折的桁架吊臂。原點＝轉盤，吊臂朝 +z（平常朝船頭，吊鉤停在彈射器上方）"""
    m = Model('nev_crane'); post(m, 0, 0, 0, .3, .78, STEEL, n=10); block(m, (1.2, 1., 1.3), (0, .7, -.15), c, taper=.85); s = len(m.parts); block(m, (.9, .5, .7), (0, .6, -.95), d); block(m, (.6, .35, .12), (0, .85, .5), DARK, PLAIN); group(m, s)
    knee = (0, 6.5, 4.1); lattice(m, (0, 1., .1), knee, 1.15, c, 7, .13, 1.2, PAINT); lattice(m, knee, (0, 9.3, 11.4), 1., c, 8, .12, .8, PAINT); s = len(m.parts); block(m, (1., .7, .7), knee, d); block(m, (.5, .6, .6), (0, 9.25, 11.5), d)
    bar(m, (0, 1.5, -.7), (0, 7.4, 3.6), .06, STEEL, n=3); bar(m, (0, 7.4, 3.6), (0, 9.5, 11.4), .06, STEEL, n=3); bar(m, (0, 6.5, 3.7), (0, 7.5, 3.6), .12, d, n=4); bar(m, (0, 9.1, 11.5), (0, 7.3, 11.5), .05, STEEL, n=3); block(m, (.35, .55, .35), (0, 7.1, 11.5), DARK, STL, taper=.6); group(m, s); return m

def nev_plane(c, d, roof):
    """OS2U 魚狗式：星形引擎、一長條溫室座艙罩、直的主翼、中央大浮筒與翼尖小浮筒。原點＝浮筒底、機身正中央"""
    m = Model('nev_plane'); top, low, n = rgb(0x55656f), rgb(0xa9b0b2), 8; f = At(0, 2.95, 0); ring = lambda w, rx, ry, cy: [f(rx * math.cos((i + .5) / n * math.tau), cy + ry * math.sin((i + .5) / n * math.tau), w) for i in range(n)]
    sweep(m, [ring(*r) for r in ((3.3, .6, .66, 0.), (1., .66, .84, .04), (-1.4, .52, .7, .1), (-4.9, .1, .26, .34))], top, PAINT, True); s = len(m.parts)
    sweep(m, [ring(*r) for r in ((4.35, .5, .5, 0.), (4.2, .68, .68, 0.), (3.3, .72, .72, 0.))], d, PAINT, True); sweep(m, [ring(*r) for r in ((4.38, .36, .36, 0.), (4.1, .36, .36, 0.))], DARK, PLAIN); tube(m, [P(*f(0, 0, 4.3)), P(*f(0, 0, 4.7)), P(*f(0, 0, 4.9))], [.2 * K, .18 * K, .05 * K], DARK, n=6, kind=PAINT)
    for q in (.5, .5 + math.pi):
        e = (math.cos(q), math.sin(q)); t = (-e[1], e[0]); vs = []
        for r, w in ((.15, .08), (.8, .15), (1.3, .07)): vs += [f(e[0] * r + t[0] * w * a, e[1] * r + t[1] * w * a, 4.62 + b) for a, b in ((-1, .02), (1, -.06), (1, 0.), (-1, .08))]
        solid(m, vs, [[j * 4 + k, j * 4 + (k + 1) % 4, j * 4 + 4 + (k + 1) % 4, j * 4 + 4 + k] for j in range(2) for k in range(4)] + [[0, 1, 2, 3], [8, 9, 10, 11]], DARK, PLAIN)
    group(m, s); s = len(m.parts); sweep(m, [[f(u * k, v, w) for u, v in ((-.44, .7), (.44, .7), (.32, 1.3), (-.32, 1.3))] for w, k in ((1.7, .7), (1.2, 1.), (-2.2, 1.), (-3., .4))], rgb(0x2e3840), PLAIN); [slab(m, f, (.94, .7, .08), (0, 1., w), top) for w in (.7, -.2, -1.2, -2.1)]; slab(m, f, (.09, .09, 3.7), (0, 1.32, -.5), top); group(m, s); s = len(m.parts)
    for sd in (-1, 1):                                                                               # 主翼、翼尖小浮筒、水平尾翼
        sweep(m, [[f(sd * x, y, z) for z, y in ((z1, 0.), ((z0 + z1 * 2) / 3, .16 * k), (z0, 0.), ((z0 + z1) / 2, -.1 * k))] for x, z0, z1, k in ((.3, -.7, 1.5, 1.), (4.4, -.55, 1.25, .8), (5.5, -.1, .85, .4))], top)
        sweep(m, [[f(sd * 4.2 + u * k, -1.55 + v * k, w) for u, v in ((-.2, .1), (.2, .1), (.22, -.12), (0., -.32), (-.22, -.12))] for w, k in ((1.35, .2), (.9, 1.), (-.4, .9), (-1.2, .2))], low); [bar(m, f(sd * 4.2, -.05, w), f(sd * 4.2, -1.5, w), .06, STEEL, n=3) for w in (.8, -.1)]
        prism(m, [(sd * .1, -3.7), (sd * 1.8, -4.), (sd * 1.8, -4.6), (sd * .1, -4.8)], 3.3, 3.42, top)
    extrude(m, 0, [(-3.6, 3.4), (-4.8, 3.4), (-5.05, 3.7), (-4.95, 4.7), (-4.5, 4.75)], .14, top); group(m, s); s = len(m.parts)
    sweep(m, [[(u * k, y + v * k, w) for u, v in ((-.4, .3), (.4, .3), (.5, -.05), (0., -.5), (-.5, -.05))] for w, k, y in ((4.3, .12, 1.05), (3.6, .72, .72), (1.6, 1., .56), (-1.4, .92, .56), (-4.2, .2, .82))], low); extrude(m, 0, [(-3.4, .9), (-4.2, .95), (-4.2, .3), (-3.7, .4)], .1, low)
    for w0, w1, x in ((2.4, 1.9, .3), (-.8, -.6, .26)): [bar(m, (sd * x, .8, w0), (sd * .42, 2.5, w1), .1, STEEL, n=4) for sd in (-1, 1)]
    group(m, s); block(m, (.9, .36, 4.2), (0, .12, .2), STEEL); return m
