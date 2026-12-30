# 參戰大版（ships.py -- --fine）會動的東西：高射砲、副砲的砲管、測距儀、射控指揮儀、吊車、水上機。每一種一個模型，船上有幾座就畫幾份。
# 原點都在旋轉軸上、朝 +z；名字結尾 _g 的是跟著俯仰的那一塊（原點＝耳軸）。尺寸是實船公尺。
#   10.5 公分 L/65 雙聯裝（砲管 6.825 公尺）、3.7 公分 L/83 雙聯裝（3.07 公尺）、2 公分單管與四聯裝（2.25 公尺級）：kbismarck.com/armament.html
#   4.7 吋 L/40 單管高射砲（無砲盾的 HA XII 砲架）、6 吋 L/50、2 磅八聯裝砰砰砲、20 公厘厄利空：en.wikipedia.org 各砲條目，外形照 1942 年照片
from ships_kit import *

HERE = lambda u, v, w: (u, v, w)
def extrude(m, x, prof, t, col, kind=PAINT):
    """側面輪廓 prof＝[(z, y)…]，左右厚 t 的板子"""
    sweep(m, [[(x + d, y, z) for z, y in prof] for d in (-t / 2, t / 2)], col, kind)
def tubes(m, xs, y, z, rows, col, n=6, kind=STL):
    for x in xs: tube(m, [P(x, y, z + d) for d, _ in rows], [r * K for _, r in rows], col, n=n, kind=kind)

def war_scar():
    """砲座被打掉以後留在座圈上的斷口：燒黑的底、一圈翻起來的破鐵皮、幾根斷掉的管線。半徑 1 公尺，照砲座大小放大"""
    m = Model('war_scar'); burnt, torn = rgb(0x1b1a19), rgb(0x4a3a31); n = 11; vs = [(0, .16, 0)]; r = lambda i, k, h: (k * math.cos(i / n * math.tau), h, k * math.sin(i / n * math.tau))
    vs += [r(i, .92, .05) for i in range(n)] + [(0, -.1, 0)]; solid(m, vs, [[0, i + 1, (i + 1) % n + 1] for i in range(n)] + [[n + 1, (i + 1) % n + 1, i + 1] for i in range(n)], burnt, PLAIN); s = len(m.parts)
    for i, (h, lean, w) in enumerate(((.34, 1.12, .3), (.2, .8, .24), (.46, .9, .22), (.26, 1.16, .32), (.16, .7, .3), (.4, 1.05, .2), (.24, .84, .26))):
        a = i / 7 * math.tau + .3 * (i % 2); c = lambda k, q, y, a=a: (k * math.cos(a) - q * math.sin(a), y, k * math.sin(a) + q * math.cos(a)); solid(m, [c(.8, -w, 0.), c(.8, w, 0.), c(.7, 0, -.02), c(lean, w * .3 - .06, h)], [[0, 1, 3], [1, 2, 3], [2, 0, 3], [0, 1, 2]], torn if i % 3 else burnt, STL)
    for x, z, h in ((.2, .3, .5), (-.35, -.1, .36)): bar(m, (x, 0, z), (x * 1.6, h, z * 1.5), .06, torn, .05, n=4)
    group(m, s); return m

# ---- 俾斯麥 ----

def bis_heavy(c, d, roof):
    """10.5 公分雙聯裝：轉盤、兩片托架、前盾分三片（中間兩道縫給砲管抬高用）、側盾、後面的操作平台"""
    m = Model('bis_heavy'); post(m, 0, 0, 0, .32, 1.65, d, 1.6, STEEL, 12); s = len(m.parts)
    for x in (-.98, .98): extrude(m, x, [(-.7, .25), (.7, .25), (.35, 2.05), (-.35, 2.05)], .2, d)
    group(m, s); s = len(m.parts); face = [(2.05, .55), (1.7, 1.8), (.15, 3.05)]
    for x0, x1 in ((-1.8, -.8), (-.24, .24), (.8, 1.8)): sweep(m, [[(x0, y, z), (x1, y, z), (x1, y - .1, z - .12), (x0, y - .1, z - .12)] for z, y in face], c)
    for x in (-1.75, 1.75): extrude(m, x, [(-1.35, .5), (2., .5), (1.65, 1.76), (.1, 3.), (-.9, 2.5), (-1.35, 1.5)], .1, c)
    group(m, s); s = len(m.parts); block(m, (3.2, .14, 1.9), (0, .42, -1.5), d); block(m, (1.5, .9, .6), (0, .95, -2.), STEEL)
    for x in (-1.35, 1.35): block(m, (.55, 1., 1.), (x, .98, -1.1), d)
    rail(m, [(-1.55, .45, -1.3), (-1.55, .45, -2.4), (1.55, .45, -2.4), (1.55, .45, -1.3)], STEEL, .95, 3.45, None, 1); group(m, s); return m

def bis_heavy_g(c, d, roof):
    m = Model('bis_heavy_g'); block(m, (1.5, .42, 1.5), (0, -.05, -.1), d); s = len(m.parts)
    tubes(m, (-.52, .52), 0, 0, [(-1.2, .25), (1.7, .23), (1.72, .17), (5.3, .11), (5.32, .14), (5.55, .14)], STEEL, 5); tubes(m, (-.52, .52), .33, 0, [(-.6, .1), (1.35, .1)], d, 4)
    for x in (-.52, .52): block(m, (.46, .55, .5), (x, 0, -1.1), DARK, STL)
    group(m, s); return m

def bis_light(c, d, roof):
    """3.7 公分雙聯裝：搖架、兩根砲管、左右的操作座。整座連搖架一起俯仰"""
    m = Model('bis_light'); block(m, (.95, .42, 1.5), (0, -.02, -.15), c); block(m, (.5, .5, .5), (0, -.05, -1.05), DARK, STL)
    for x in (-.62, .62): block(m, (.16, .6, .7), (x, -.1, 0), d); block(m, (.34, .16, .5), (x * 1.35, -.35, -.55), DARK, PLAIN)
    tubes(m, (-.27, .27), .06, 0, [(.4, .12), (1.3, .1), (1.32, .065), (2.6, .055), (2.85, .1)], STEEL, 4); return m

def bis_single(c, d, roof):
    """2 公分單管機砲"""
    m = Model('bis_single'); block(m, (.24, .3, 1.), (0, 0, -.1), d); tubes(m, (0,), .03, 0, [(.35, .1), (.9, .06), (1.75, .045)], STEEL, 4); post(m, 0, .05, .14, .4, .19, DARK, n=6); bar(m, (0, -.05, -.5), (0, -.3, -.95), .1, STEEL, n=4); return m

def bis_quad(c, d, roof):
    """2 公分四聯裝：四根砲管、左右兩片砲盾、彈匣、射手座"""
    m = Model('bis_quad'); block(m, (.62, .7, 1.1), (0, 0, -.1), d); s = len(m.parts)
    for x in (-.86, .86): block(m, (.86, 1.35, .1), (x, .1, .55), c, taper=.8); block(m, (.36, .5, .7), (x * .62, .02, -.1), DARK, STL)
    group(m, s); s = len(m.parts)
    for y in (-.2, .22): tubes(m, (-.42, .42), y, 0, [(.2, .09), (.95, .06), (1.75, .045)], STEEL, 4)
    group(m, s); block(m, (.5, .14, .5), (0, -.35, -.95), DARK, PLAIN); return m

def bis_finder(c, d, roof):
    """10.5 公尺測距儀（桅樓、後艦橋；司令塔頂上那座是 7 公尺，同一個模型縮窄）：轉盤、斜角方頭、左右伸臂與鏡頭、頂上觀測罩，正面是 FuMO 23 雷達的床墊天線"""
    m = Model('bis_finder'); post(m, 0, 0, 0, .5, 1.9, d, 1.8, n=16); w, h, dp, q = 4.6, 2.6, 4., .2
    plan = lambda k, dz=0.: [(u * w / 2 * k, v * dp / 2 * k + dz) for u, v in ((1 - q, 1), (1, 1 - q), (1, q - 1), (1 - q, -1), (q - 1, -1), (-1, q - 1), (-1, 1 - q), (q - 1, 1))]
    prism(m, plan(.97), .4, .75, d); prism(m, plan(1.), .7, 2.7, c, None, .98); prism(m, plan(.99), 2.65, 3.05, c, roof, .86); s = len(m.parts); e = 5.4
    tube(m, [P(u, 1.95, .1) for u in (-e, -e + .9, -e + .95, -2.6, -2.55, 2.55, 2.6, e - .95, e - .9, e)], [r * K for r in (.6, .6, .42, .44, .76, .76, .44, .42, .6, .6)], c, n=9, kind=PAINT)
    for x in (-1, 1): block(m, (.62, .5, .14), (x * (e - .45), 1.95, .66), DARK, PLAIN)
    group(m, s); s = len(m.parts)
    for x, z, r, t in ((1.2, -.5, .5, .55), (-1.2, -.5, .5, .55), (0., .7, .34, .4)): post(m, x, z, 2.95, 3.05 + t, r, d, r * .7, DARK, 7)
    block(m, (.8, 1.35, .2), (0, 1.6, -2.02), DARK, PLAIN); rungs(m, 1.5, .9, 2.7, -1.98, math.pi, STEEL, .6, 4)
    for x in (-1.5, 1.5): block(m, (.5, .3, .16), (x, 2.2, 1.97), DARK, PLAIN)
    group(m, s); s = len(m.parts); z = 2.75; block(m, (4., 1.95, .16), (0, 1.75, z), STEEL, GRILLE)
    for y in (.72, 1.75, 2.78): block(m, (4.3, .16, .3), (0, y, z), c)
    for x in (-2.05, -.7, .7, 2.05): block(m, (.16, 2.1, .3), (x, 1.75, z), c)
    for x in (-1.2, 1.2):
        for y in (1., 2.4): bar(m, (x, y, 1.85), (x, y, z), .11, STEEL, n=4)
    group(m, s); bar(m, (0, 3., .7), (0, 5.4, .7), .08, STEEL, .05, n=4); return m

def bis_sphere(c, d, roof):
    """前面兩座穩定式防空指揮儀：深色的半球罩（水兵叫它「搖搖鍋」）、罩子的接縫、左右伸出的測距儀"""
    m = Model('bis_sphere'); n = 15; rows = [(1.9, 0.), (2.52, 2.5), (2.3, 2.62), (2.22, 3.3), (1.85, 4.2), (1.15, 4.85), (.4, 5.1)]
    cols = [c, d, roof, roof, roof, roof]; vs = [(r * math.cos(i / n * math.tau), y, r * math.sin(i / n * math.tau)) for r, y in rows for i in range(n)]; k = len(rows) - 1
    solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(k) for i in range(n)] + [list(range(n)), [k * n + i for i in range(n)]], [x for x in cols for _ in range(n)] + [c, roof], PAINT, range(k * n)); s = len(m.parts)
    tube(m, [P(u, 3.35, .3) for u in (-3.1, -2.5, -2.45, 2.45, 2.5, 3.1)], [r * K for r in (.42, .42, .3, .3, .42, .42)], c, n=8, kind=PAINT)
    sweep(m, [[(x, 2.6, 2.32), (x, 3.35, 2.27), (x, 4.2, 1.9), (x, 4.85, 1.2), (x, 4.75, 1.05), (x, 2.6, 2.1)] for x in (-.35, .35)], DARK, PLAIN); block(m, (1., 1.3, .3), (0, 1.1, -2.2), d); group(m, s); return m

def bis_open(c, d, roof):
    """後段兩座防空指揮儀：沒有罩子，矮圍牆裡一座測距儀與兩個操作座"""
    m = Model('bis_open'); post(m, 0, 0, 0, 1.1, .85, d, .7, n=10); block(m, (1.5, 1.05, 1.5), (0, 1.5, 0), c, taper=.82); s = len(m.parts)
    tube(m, [P(u, 1.95, .1) for u in (-2.1, -1.6, -1.55, 1.55, 1.6, 2.1)], [r * K for r in (.32, .32, .22, .22, .32, .32)], c, n=8, kind=PAINT)
    for x in (-1., 1.): block(m, (.5, .16, .5), (x, .95, -.7), DARK, PLAIN); block(m, (.12, .9, .12), (x, .5, -.7), STEEL)
    block(m, (.7, .4, .2), (0, 1.6, .74), DARK, PLAIN); group(m, s); return m

def bis_side_g(c, d, roof):
    """15 公分 L/55 砲管一對（全長 8.25 公尺，露出約 5 公尺），根部是帆布砲衣"""
    m = Model('bis_side_g')
    for x in (-.9, .9): tube_gun(m, [(1.2, .3), (3., .29), (3.02, .24), (5.3, .16), (5.35, .2), (6.05, .19)], .1, STEEL, 7); bag(m, lambda u, v, w, x=x: (x + u, v, w), [(.6, .62, 0.), (1.5, .64, .04), (1.9, .56, .06), (3., .36, 0.)], CANVAS, 7); m.parts[-2] = ([p + V((x * K, 0, 0)) for p in m.parts[-2][0]],) + m.parts[-2][1:]
    return m

def bis_crane(c, d, roof):
    """煙囪兩旁的水上機吊車：轉盤上的機械室、俯仰油缸、立體桁架吊臂、滑輪與吊鉤。原點＝轉盤；吊臂朝 +z 往上斜"""
    m = Model('bis_crane'); post(m, 0, 0, 0, .35, 1.4, STEEL, n=12); block(m, (2.2, 2.2, 2.8), (0, 1.35, -.5), c, taper=.9); s = len(m.parts); block(m, (1.7, .85, .2), (0, 1.75, .85), DARK, PLAIN); block(m, (.2, 1.6, .9), (1.12, 1.15, -.7), d); block(m, (.9, .5, .9), (0, 2.6, -.7), d); group(m, s)
    foot, tip = (0, 1.5, .9), (0, 13.6, 16.); lattice(m, foot, tip, 1.7, c, 10, .16, 1.35); s = len(m.parts); bar(m, (0, 2.4, -1.4), (0, 9.4, 9.2), .09, STEEL, n=3); bar(m, (0, 2.3, -1.), (0, 6., 6.), .22, d, .16, n=5)
    block(m, (.7, .9, .9), (0, 13.5, 16.2), d); bar(m, (0, 13.2, 16.3), (0, 9.2, 16.3), .06, STEEL, n=3); block(m, (.45, .7, .45), (0, 9., 16.3), DARK, STL, taper=.6); group(m, s); return m

def bis_plane(c, d, roof):
    """阿拉度 196 A-3 水上機（全長 11.0、翼展 12.4 公尺）：機翼往後收在機身兩側。原點＝浮筒底、機身正中央；不畫標誌"""
    m = Model('bis_plane'); top, low, n = rgb(0x4d5a4c), rgb(0x8b969c), 8; f = At(0, 3.55, 0)
    ring = lambda w, rx, ry, cy: [f(rx * math.cos((i + .5) / n * math.tau), cy + ry * math.sin((i + .5) / n * math.tau), w) for i in range(n)]
    sweep(m, [ring(*r) for r in ((3.7, .66, .78, 0.), (.6, .66, .92, .06), (-1.6, .52, .76, .1), (-5.2, .1, .3, .32))], top, PAINT, True); s = len(m.parts)
    sweep(m, [ring(*r) for r in ((5., .6, .6, 0.), (4.85, .78, .78, 0.), (4.2, .84, .84, 0.), (3.62, .8, .8, 0.))], STEEL, PAINT, True); sweep(m, [ring(*r) for r in ((5.03, .42, .42, 0.), (4.7, .42, .42, 0.))], DARK, PLAIN); tube(m, [P(*f(0, 0, 4.9)), P(*f(0, 0, 5.3)), P(*f(0, 0, 5.55))], [.26 * K, .24 * K, .05 * K], DARK, n=8, kind=PAINT)
    for i in range(3):
        q = .5 + i / 3 * math.tau; e = (math.cos(q), math.sin(q)); t = (-e[1], e[0]); vs = []
        for r, w in ((.2, .1), (.9, .17), (1.5, .08)): vs += [f(e[0] * r + t[0] * w * a, e[1] * r + t[1] * w * a, 5.28 + b) for a, b in ((-1, .02), (1, -.06), (1, 0.), (-1, .08))]
        solid(m, vs, [[j * 4 + k, j * 4 + (k + 1) % 4, j * 4 + 4 + (k + 1) % 4, j * 4 + 4 + k] for j in range(2) for k in range(4)] + [[0, 1, 2, 3], [8, 9, 10, 11]], DARK, PLAIN)
    group(m, s); s = len(m.parts); sweep(m, [[f(u * k, v, w) for u, v in ((-.46, .78), (.46, .78), (.36, 1.42), (-.36, 1.42))] for w, k in ((2.3, .7), (1.7, 1.), (-1.4, 1.), (-2.6, .4))], GLASS, PLAIN)
    for w in (1.2, -.6): slab(m, f, (.98, .72, .09), (0, 1.12, w), top)
    slab(m, f, (.1, .1, 3.2), (0, 1.45, .1), top); group(m, s); s = len(m.parts)
    extrude(m, 0, [(-3.7, 3.9), (-5.5, 3.95), (-5.6, 5.4), (-5.1, 5.6), (-4.3, 5.1)], .16, top); extrude(m, 0, [(-5.5, 3.95), (-5.95, 4.05), (-5.95, 5.1), (-5.6, 5.4)], .1, low)
    for sd in (-1, 1): prism(m, [(sd * .1, -3.9), (sd * 1.9, -4.4), (sd * 1.9, -5.1), (sd * .1, -5.3)], 4.08, 4.22, top)
    slab(m, f, (3.2, .3, 2.1), (0, -.42, 1.3), top); group(m, s)
    for sd in (-1, 1):
        s = len(m.parts); sweep(m, [[f(sd * (1.32 + d), v, w) for d, v in ((-.05, -.95 * k), (.14, -.6 * k), (.1, 1.05 * k), (-.08, 1.05 * k))] for w, k in ((1.5, .8), (1., 1.), (-2.6, .95), (-4.6, .72), (-5., .45))], top, PAINT); group(m, s); s = len(m.parts)
        sweep(m, [[f(sd * 1.85 + u * k, y + v * k, w) for u, v in ((-.36, 0.), (.36, 0.), (.44, -.3), (0., -.68), (-.44, -.3))] for w, k, y in ((4.95, .15, -2.55), (4.4, .75, -2.7), (.8, 1.1, -2.82), (-3.7, .3, -2.6))], low, PAINT)
        extrude(m, sd * 1.85, [(-3.2, .75), (-3.9, .8), (-3.9, .2), (-3.4, .3)], .1, low)
        for w0, w1 in ((2.4, 3.), (.4, -.8)): bar(m, f(sd * .5, -.55, w0), f(sd * 1.8, -2.75, w1), .11, STEEL, n=4)
        group(m, s)
    for w in (2.6, -.6): bar(m, f(-1.8, -2.7, w), f(1.8, -2.7, w), .1, STEEL, n=4)
    block(m, (3.2, .5, 5.), (0, .25, .8), STEEL); return m

# ---- 羅德尼 ----

def rod_side_g(c, d, roof):
    """6 吋 L/50 砲管一對"""
    m = Model('rod_side_g')
    for x in (-.95, .95): tube_gun(m, [(-.6, .34), (1.4, .36), (2.6, .33), (2.62, .27), (4.4, .22), (5.9, .18), (5.95, .22), (6.4, .21)], .11, STEEL, 8); m.parts[-1] = ([p + V((x * K, 0, 0)) for p in m.parts[-1][0]],) + m.parts[-1][1:]
    return m

def rod_heavy(c, d, roof):
    """4.7 吋單管高射砲（1942 年還沒有砲盾）：圓轉盤、兩片托架、引信測合機、操作平台"""
    m = Model('rod_heavy'); post(m, 0, 0, 0, .22, 2.1, STEEL, n=14); post(m, 0, 0, .15, .75, 1.25, d, 1.1, n=12); s = len(m.parts)
    for x in (-.72, .72): extrude(m, x, [(-.95, .6), (.75, .6), (.38, 2.15), (-.38, 2.15)], .26, c); post(m, x * 1.42, 0, 1.55, 2.1, .3, STEEL, n=8)
    group(m, s); s = len(m.parts); block(m, (.75, .95, .9), (1.45, .95, -.4), DARK, STL); block(m, (.6, .7, .7), (-1.45, .8, -.5), c); block(m, (2.3, .12, 1.3), (0, .5, -1.6), d)
    for x in (-1.1, 1.1): block(m, (.4, .12, .4), (x, .95, .85), DARK, PLAIN); bar(m, (x, .2, .85), (x, .95, .85), .07, STEEL, n=3)
    group(m, s); return m

def rod_heavy_g(c, d, roof):
    m = Model('rod_heavy_g'); block(m, (.85, .7, 2.1), (0, -.02, -.1), c); tubes(m, (0,), .05, 0, [(-1.25, .4), (-.6, .42), (1.5, .36), (1.52, .27), (3.2, .22), (4.4, .17), (4.42, .21), (4.65, .21)], STEEL, 9); s = len(m.parts)
    tubes(m, (-.2, .2), .5, 0, [(-.8, .14), (1.3, .14)], d, 5); block(m, (.9, .8, .5), (0, .02, -1.2), DARK, STL); bar(m, (.42, .1, -1.), (.42, .1, -2.1), .12, STEEL, n=4); group(m, s); return m

def rod_pom(c, d, roof):
    """2 磅八聯裝砰砰砲：轉盤、兩側箱形托架、左右彈藥箱、後面的操作平台"""
    m = Model('rod_pom'); post(m, 0, 0, 0, .3, 1.95, STEEL, n=14); s = len(m.parts); block(m, (3.3, .5, 2.4), (0, .5, -.2), d)
    for x in (-1.72, 1.72): extrude(m, x, [(-1.25, .4), (1., .4), (.85, 1.6), (.35, 2.2), (-.6, 2.2), (-1.25, 1.6)], .42, c); block(m, (.5, 1.05, 1.5), (x * 1.26, 1.35, -.25), STEEL)
    group(m, s); s = len(m.parts); block(m, (3.9, .12, 1.1), (0, .55, -1.95), d); rail(m, [(-1.9, .6, -1.5), (-1.9, .6, -2.45), (1.9, .6, -2.45), (1.9, .6, -1.5)], STEEL, .9, 1.9, None, 1)
    for x in (-.8, .8): block(m, (.45, .14, .45), (x, 1., -1.7), DARK, PLAIN); block(m, (.12, .5, .12), (x, .75, -1.7), STEEL)
    group(m, s); return m

def rod_pom_g(c, d, roof):
    m = Model('rod_pom_g'); block(m, (2.9, 1., 1.6), (0, 0, -.25), c, taper=.9); block(m, (2.6, .5, .7), (0, .1, -1.2), DARK, STL); s = len(m.parts)
    for y in (-.3, .3): tubes(m, (-1.17, -.42, .42, 1.17), y, 0, [(.4, .17), (1.5, .14), (1.52, .09), (2.3, .08), (2.7, .15)], STEEL, 4)
    group(m, s); return m

def rod_quad(c, d, roof):
    """四聯裝砰砰砲（第二座砲塔頂上）：整座一起俯仰"""
    m = Model('rod_quad'); block(m, (1.5, 1., 1.5), (0, 0, -.2), c, taper=.88); block(m, (1.2, .5, .6), (0, .05, -1.1), DARK, STL); s = len(m.parts)
    for x in (-1., 1.): block(m, (.5, .95, 1.2), (x, 0, -.2), STEEL)
    group(m, s); s = len(m.parts)
    for y in (-.3, .3): tubes(m, (-.42, .42), y, 0, [(.4, .17), (1.5, .14), (1.52, .09), (2.3, .08), (2.32, .16), (2.7, .13)], STEEL, 5)
    group(m, s); return m

def rod_single(c, d, roof):
    """20 公厘厄利空機砲：砲管、圓彈鼓、兩片砲盾、肩托"""
    m = Model('rod_single'); block(m, (.24, .3, 1.1), (0, 0, -.1), STEEL); tubes(m, (0,), .03, 0, [(.4, .1), (.95, .07), (1.6, .05)], STEEL, 4); post(m, 0, -.05, .14, .46, .24, DARK, n=6); s = len(m.parts)
    for x in (-.42, .42): block(m, (.52, .95, .07), (x, .12, .42), c, taper=.85)
    bar(m, (0, -.05, -.6), (0, -.2, -1.1), .12, DARK, n=4); group(m, s); return m

def rod_control(c, d, roof):
    """主砲射控指揮儀（高塔頂上與後段各一座，後面那座小一點）：圓座、斜角方頭、測距儀伸臂、正面觀測窗、頂上的 284 型雷達天線"""
    m = Model('rod_control'); post(m, 0, 0, 0, .4, 1.9, d, 1.8, n=16); w, h, dp, q = 4., 2.7, 3.6, .24
    plan = lambda k: [(u * w / 2 * k, v * dp / 2 * k) for u, v in ((1 - q, 1), (1, 1 - q), (1, q - 1), (1 - q, -1), (q - 1, -1), (-1, q - 1), (-1, 1 - q), (q - 1, 1))]
    prism(m, plan(1.), .35, 2.4, c, None, .97); prism(m, plan(.97), 2.35, 3., c, roof, .8); s = len(m.parts); e = 3.4
    tube(m, [P(u, 1.75, -.3) for u in (-e, -e + .8, -e + .85, -2.2, -2.15, 2.15, 2.2, e - .85, e - .8, e)], [r * K for r in (.56, .56, .38, .4, .66, .66, .4, .38, .56, .56)], c, n=10, kind=PAINT)
    for x in (-1, 1): block(m, (.55, .45, .14), (x * (e - .4), 1.75, .28), DARK, PLAIN); block(m, (.12, .9, .8), (x * 2.02, 1.3, -.9), d)
    for x in (-1.1, 0., 1.1): block(m, (.75, .5, .16), (x, 1.75, 1.78), DARK, PLAIN)
    block(m, (.95, 1.5, .16), (0, 1.25, -1.8), DARK, PLAIN); post(m, .8, -.6, 2.8, 3.35, .5, d, .36, DARK, 8); group(m, s); s = len(m.parts)
    for y in (3.3, 3.8): tube(m, [P(-2.6, y, .7), P(2.6, y, .7)], [.22 * K] * 2, STEEL, n=6, kind=GRILLE)
    for x in (-1.9, 0., 1.9): block(m, (.14, 1.1, .5), (x, 3.4, .5), c)
    group(m, s); return m

def rod_hood(c, d, roof):
    """司令塔頂上的裝甲測距儀罩"""
    m = Model('rod_hood'); post(m, 0, 0, 0, .3, 2.2, d, n=16); post(m, 0, 0, .25, 1.1, 2.1, c, 2., n=16); dome(m, 0, 1.1, 0, 1.98, c, .72, 16, drop=.3); s = len(m.parts)
    tube(m, [P(u, .85, .2) for u in (-3.1, -2.4, -2.35, 2.35, 2.4, 3.1)], [q * K for q in (.55, .55, .38, .38, .55, .55)], c, n=10, kind=PAINT); block(m, (1.3, .34, .4), (0, 1.2, 1.78), DARK, PLAIN); block(m, (.9, .3, .9), (0, 2.4, -.3), d); group(m, s); return m

def rod_highdir(c, d, roof):
    """高塔頂的高射指揮儀：圓筒座、測距儀、上面一排 285 型雷達的魚骨天線"""
    m = Model('rod_highdir'); post(m, 0, 0, 0, .5, 1.35, d, 1.25, n=14); post(m, 0, 0, .45, 2., 1.45, c, 1.5, roof, 14); s = len(m.parts); tube(m, [P(u, 1.45, .1) for u in (-2.3, -1.7, -1.65, 1.65, 1.7, 2.3)], [q * K for q in (.4, .4, .28, .28, .4, .4)], c, n=8, kind=PAINT)
    block(m, (1.4, .4, .3), (0, 1.5, 1.4), DARK, PLAIN); block(m, (.9, .6, .9), (0, 2.2, -.2), d); group(m, s); s = len(m.parts); bar(m, (-1.5, 2.75, .3), (1.5, 2.75, .3), .1, STEEL, n=4); bar(m, (0, 1.9, .3), (0, 2.75, .3), .14, STEEL, n=4)
    for x in (-1.4, -.7, 0., .7, 1.4):
        bar(m, (x, 2.78, -.2), (x, 2.78, 2.2), .055, STEEL, n=3)
        for z in (.7, 1.3, 1.9): block(m, (.07, .5, .07), (x, 2.78, z), STEEL)
    group(m, s); return m

def rod_second(c, d, roof):
    """塔側的副砲指揮儀"""
    m = Model('rod_second'); post(m, 0, 0, 0, .3, 1.15, d, n=12); prism(m, [(.65, 1.05), (.95, .7), (.95, -.8), (.6, -1.05), (-.6, -1.05), (-.95, -.8), (-.95, .7), (-.65, 1.05)], .25, 1.75, c, roof, .86); s = len(m.parts)
    tube(m, [P(u, 1.05, .1) for u in (-1.75, -1.3, -1.25, 1.25, 1.3, 1.75)], [q * K for q in (.34, .34, .22, .22, .34, .34)], c, n=8, kind=PAINT)
    for x in (-.35, .35): block(m, (.45, .34, .16), (x, 1.15, .98), DARK, PLAIN)
    post(m, .3, -.3, 1.6, 2., .3, d, .22, DARK, 7); group(m, s); return m

def rod_pomdir(c, d, roof):
    """砰砰砲指揮儀：矮座、照準架、兩個操作手的座位"""
    m = Model('rod_pomdir'); post(m, 0, 0, 0, .8, .5, d, .36, n=9); block(m, (1.4, .7, .9), (0, 1.1, 0), c, taper=.85); s = len(m.parts); block(m, (1.1, .5, .1), (0, 1.75, .3), STEEL, GRILLE); bar(m, (-.9, 1.35, .3), (.9, 1.35, .3), .12, STEEL, n=5)
    for x in (-.6, .6): block(m, (.4, .12, .4), (x, .75, -.75), DARK, PLAIN); block(m, (.1, .5, .5), (x, .6, -.5), STEEL)
    group(m, s); return m

def rod_crane(c, d, roof):
    """左舷的水上機吊車：平常收平在甲板上。原點＝轉盤，吊臂朝 +z"""
    m = Model('rod_crane'); post(m, 0, 0, 0, .7, 1.45, d, 1.2, n=12); block(m, (1.7, 1.5, 1.9), (0, 1.1, -.5), c, taper=.88); s = len(m.parts); block(m, (1.2, .5, .16), (0, 1.35, .45), DARK, PLAIN); post(m, 0, -.6, 1.7, 3., .3, STEEL, .2, n=6); group(m, s)
    lattice(m, (0, .55, .8), (0, -.6, 21.8), 1.5, c, 12, .16, 1.2); s = len(m.parts); bar(m, (0, 2.9, -.6), (0, .1, 14.), .08, STEEL, n=3); block(m, (1.3, 1.1, .8), (0, -.7, 22.2), d); block(m, (.4, .6, .4), (0, -1.4, 22.2), DARK, STL); group(m, s); return m
