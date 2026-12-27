# 列車砲陣地的配套設施（Blender 腳本）：彈體庫、裝藥庫（與炸掉之後的殘骸）、裝填吊臂、兩種送彈台車、驅動配電房、射擊指揮掩體、偽裝網架、備用砲管架、照明桿、沙包牆。
# 轉車台會轉的鋼梁在 turntable.py；地坪、窄軌、電纜溝蓋板是照位置現做的網格，和擺放一起在 tools/map/gunsite.py。柴油發電機房用現成的單位 emp_battgen，防空砲位用 emp_fv38。
# 用法：blender --background --python abendrot-godot/tools/blender/gunsite.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- gunsite        成品是 assets/gunsite/*.res
# 依據（法國文化部 Mérimée 資料庫 PA50000113，奧德維爾-拉葉列車砲陣地）：兩座有環形軌的平台，每座旁邊各有兩座備便彈藥庫，外圍另有四座彈藥庫、兩門防空砲、幾個托布魯克坑，砲位外圍有土堤。
#   K5 的支援列車帶著窄軌與送彈小車，一車一發砲彈配三包藥與一個銅藥筒（彈體和裝藥分開運），所以彈體庫、裝藥庫分成兩座，各有一條窄軌。
# 設定上這裡沒有人，全部由 AI 接管：門是電動捲門，台車自己跑，門楣與吊臂上裝紅色鏡頭代替人看。
# 方向：建築的正面（門）朝 Blender 的 +y（Godot 的 -z）；線狀的（沙包牆、砲管、吊臂）長邊沿 Blender 的 x。原點在地面中心。
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290)]; CON_D = rgb(0x777262)
STEEL = rgb(0x5a5c55); STEEL_D = rgb(0x3b3c37); GREEN = rgb(0x4d5a4a); GREEN_D = rgb(0x3f4a44); RUST = rgb(0x6a4a38); DARK = rgb(0x2b2a27)
WOOD = rgb(0x6b5540); WOOD_D = rgb(0x5d4a36); TURF = rgb(0x6f7f42); EARTH = rgb(0x74644a); SAND = [rgb(c) for c in (0xa8976c, 0x9a895f, 0xb3a278)]
BRASS = rgb(0xa88a4a); SHELL = rgb(0x55584a); CANVAS = rgb(0x7a7a5a); EYE = rgb(0xc8382c); LAMP = rgb(0xe8dcb0); YEL = rgb(0xc9a640)
NET = [rgb(c) for c in (0x5f6e3a, 0x6f7f42, 0x7d7448, 0x54613a, 0x82794e)]
STL, WD, CN, CV = 2, 5, 7, 6          # 材質種類（shaders/unit.gdshader）：鋼、木、混凝土（雨痕與水漬，和碉堡單位同一種）、帆布

def mound(m, w, yb, yf, top, seed, flat=.45, nx=12, ny=9, bare=0.0):
    """覆土：從前牆往後、往兩側緩降的土堆，表面長草。前緣是直的（前牆擋住）。w 全寬、yb～yf 前後、top 最高、flat 頂上平的比例、bare 露出泥土的比例。"""
    off = V((seed * 7.3, seed * 3.1, 0)); vs = []; cols = []; fs = []
    def lift(t): return 1.0 if t < flat else .5 + .5 * math.cos(math.pi * (t - flat) / (1 - flat))
    for j in range(ny + 1):
        y = yf + (yb - yf) * j / ny; back = lift(j / ny)
        for i in range(nx + 1):
            s = 2 * i / nx - 1; t = j / ny; side = lift(abs(s)); edge = i in (0, nx) or j == ny
            x = s * w / 2 * (1 - .42 * t ** 3); y2 = y + (yf - yb) * .2 * t * abs(s) ** 3               # 後面兩個角收圓，不要像一塊方餅
            n = noise.noise(V((x * .5, y2 * .5, 0)) + off); z = -.6 if edge else top * min(side, back) * (1 + .09 * n) - .05
            vs.append(V((x, y2, z))); c = mul(mix(TURF, mul(TURF, .82), .5 + .5 * n), .94 + .12 * ((i * 7 + j * 3) % 5) / 4)
            cols.append(mix(c, EARTH, .8) if noise.noise(V((x * .9, y * .9, 5)) + off) > .5 - bare else c)
    at = lambda i, j: j * (nx + 1) + i
    for j in range(ny):
        for i in range(nx): a, b, c, d = at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1); fs += [[a, c, b], [a, d, c]]
    n0 = len(vs)                                                                                 # 前緣往下封口（貼在前牆背後，看不到）
    for i in range(nx + 1): vs.append(V((vs[i].x, yf, -.62))); cols.append(EARTH)
    for i in range(nx): fs += [[i, i + 1, n0 + i + 1], [i, n0 + i + 1, n0 + i]]
    m.add(vs, fs, cols, 0)

def shutter(m, x, y, w, h, n, col):
    """電動捲門：一格一格的鋼片、兩側的滑軌、門楣下的捲筒箱。y 是門面，朝 +y。"""
    for k in range(n): box(m, (w, .08, h / n - .03), (x, y, h * (k + .5) / n), col if k % 2 else mul(col, .86), kind=STL)
    for sx in (-1, 1): box(m, (.16, .2, h + .1), (x + sx * (w / 2 + .06), y + .03, h / 2), STEEL_D, kind=STL)
    box(m, (w + .4, .3, .34), (x, y + .08, h + .14), GREEN_D, kind=STL)

def eye(m, x, y, z, r=.13):
    """監看鏡頭：小鐵盒加一顆紅鏡頭（這裡沒有人，AI 靠它看台車有沒有對準）。朝 +y。"""
    box(m, (.34, .4, .28), (x, y, z), STEEL_D, kind=STL)
    tube(m, [(x, y + .18, z), (x, y + .27, z)], [r, r * .8], EYE, n=8, kind=0)

def vent(m, x, y, z, h):
    tube(m, [(x, y, z), (x, y, z + h)], [.15, .15], STEEL, n=6, kind=STL); tube(m, [(x, y, z + h - .02), (x, y, z + h + .2)], [.3, .24], STEEL_D, n=8, kind=STL)

# ───────────── 彈藥 ─────────────

def shell_magazine(name):
    """彈體庫：半埋式，正面一道大捲門讓送彈台車直接開進去，門楣伸出一根吊軌（把兩百多公斤的砲彈吊上台車），兩側翼牆擋土。"""
    m = Model(name); FY = 3.6
    m.links.add(m.body)
    box(m, (9.4, .8, 3.7), (0, FY, 1.55), CON[0], kind=CN)                                        # 前牆
    box(m, (9.8, 1.05, .34), (0, FY + .02, 3.5), CON[2], kind=CN)                                 # 牆帽
    box(m, (9.5, .9, .3), (0, FY + .02, .1), CON_D, kind=CN)                                      # 牆腳
    for sx in (-1, 1):                                                                           # 翼牆：往外斜、往前降
        box(m, (.6, 2.6, 2.5), (sx * 4.75, FY + 1.35, .95), CON[1], kind=CN, rot=(0, 0, -sx * .32)); box(m, (.8, 2.75, .22), (sx * 4.75, FY + 1.35, 2.26), CON[2], kind=CN, rot=(0, 0, -sx * .32))
    shutter(m, 0, FY + .45, 3.0, 2.5, 7, GREEN)
    box(m, (3.9, .5, .3), (0, FY + .5, 3.0), CON_D, kind=CN)                                      # 門楣
    box(m, (.2, 2.6, .28), (.0, FY + 1.5, 3.42), YEL, kind=STL); box(m, (.12, 2.6, .1), (0, FY + 1.5, 3.24), STEEL_D, kind=STL)       # 吊軌：伸到台車上方
    rod(m, (-.5, FY + .5, 3.95), (0, FY + 2.6, 3.56), .05, STEEL_D, kind=STL, n=4); rod(m, (.5, FY + .5, 3.95), (0, FY + 2.6, 3.56), .05, STEEL_D, kind=STL, n=4)
    box(m, (.42, .5, .34), (0, FY + 2.1, 3.02), STEEL, kind=STL); rod(m, (0, FY + 2.1, 2.9), (0, FY + 2.1, 2.3), .03, STEEL_D, kind=STL, n=3); box(m, (.14, .5, .12), (0, FY + 2.1, 2.26), RUST, kind=STL)
    eye(m, 2.35, FY + .6, 2.86); eye(m, -2.35, FY + .6, 2.86)
    box(m, (.9, .12, 1.1), (3.1, FY + .43, 1.5), STEEL, kind=STL); box(m, (.7, .14, .16), (3.1, FY + .45, 1.8), YEL, kind=0)           # 門邊的控制箱
    mound(m, 12.6, -6.4, FY - .2, 3.75, 3)
    for x, y in ((-2.6, .4), (2.6, -.6)): vent(m, x, y, 3.2, 1.1)
    return m

def charge_magazine(name):
    """裝藥庫：比彈體庫矮，分成三間，門與門之間的防火牆一路伸到外面（一間燒起來不會竄到隔壁）；每間各有一根通風管，窄軌通到中間那間，台車在庫房裡面換間。"""
    m = Model(name); FY = 3.4
    m.links.add(m.body)
    box(m, (9.4, .7, 3.0), (0, FY, 1.2), CON[1], kind=CN); box(m, (9.8, .95, .3), (0, FY + .02, 2.82), CON[2], kind=CN); box(m, (9.5, .8, .3), (0, FY + .02, .1), CON_D, kind=CN)
    for x in (-3.0, 0, 3.0): shutter(m, x, FY + .4, 1.7, 1.9, 5, GREEN_D); box(m, (2.3, .4, .22), (x, FY + .42, 2.4), CON_D, kind=CN)
    for x in (-1.5, 1.5): box(m, (.5, 1.3, 2.9), (x, FY + .75, 1.15), CON[0], kind=CN)            # 隔間的防火牆伸出來
    for sx in (-1, 1): box(m, (.6, 2.2, 2.1), (sx * 4.75, FY + 1.1, .8), CON[1], kind=CN, rot=(0, 0, -sx * .32))
    for x in (-3.0, 0, 3.0): eye(m, x + .7, FY + .62, 2.42, .1)
    for x in (-3.0, 0, 3.0): box(m, (.5, .1, .34), (x - .65, FY + .4, 2.4), YEL, kind=0)
    mound(m, 12.2, -5.8, FY - .2, 3.0, 8)
    for x in (-3.0, 0, 3.0): vent(m, x, .2, 2.5, .9)
    return m

def magazine_ruin(name):
    """炸掉之後：前牆剩兩截、頂蓋塌成幾塊斜插在坑裡，土翻出來，燒黑。"""
    m = Model(name); rnd = random.Random(5); m.links.add(m.body); FY = 3.6
    burn = [mul(c, .62) for c in CON]
    for sx, h in ((-1, 2.3), (1, 1.5)):
        box(m, (2.5, .8, h), (sx * 3.4, FY, h / 2 - .1), burn[0], kind=CN, rot=(0, 0, sx * .06)); box(m, (1.0, .75, .7), (sx * 1.9, FY + .05, .25), burn[1], kind=CN, rot=(.2, sx * .3, .1))
        for k in range(3): rod(m, (sx * (2.6 + k * .6), FY, h - .2), (sx * (2.5 + k * .62), FY + .25, h + .45 + .15 * k), .03, RUST, kind=STL, n=3)       # 露出來的鋼筋
    mound(m, 12.4, -6.2, FY - .3, 1.15, 13, flat=.62, bare=.9)
    for k in range(9):
        x, y = (rnd.random() - .5) * 7.0, -3.2 + rnd.random() * 5.6; s = 1.0 + rnd.random() * 1.5
        box(m, (s * 1.3, s, .4), (x, y, .95 + rnd.random() * .45), burn[k % 3], kind=CN, rot=((rnd.random() - .5) * 1.0, (rnd.random() - .5) * .9, rnd.random() * 3))
    for k in range(6): box(m, (.5 + rnd.random() * .5, .5, .4), ((rnd.random() - .5) * 8, FY + .9 + rnd.random() * 1.8, .12), burn[k % 3], kind=CN, rot=(rnd.random(), rnd.random(), rnd.random() * 3))
    box(m, (2.2, .1, 1.6), (.5, FY + 1.3, .3), mul(GREEN, .55), kind=STL, rot=(1.25, .1, .4))      # 炸飛的捲門
    return m

def cart(m, L):
    """送彈台車的底盤：六十公分窄軌，兩軸，自己有電動機（尾端的箱子）。長邊沿 y（順著窄軌）。"""
    for sy in (-1, 1):
        for sx in (-.3, .3): tube(m, [(sx - .05, sy * L * .3, .3), (sx + .05, sy * L * .3, .3)], [.19, .19], STEEL_D, n=8, kind=STL)
        box(m, (.8, .1, .1), (0, sy * L * .3, .3), STEEL_D, kind=STL); box(m, (.9, .12, .2), (0, sy * (L / 2 + .02), .52), STEEL, kind=STL)
    box(m, (1.0, L, .16), (0, 0, .56), GREEN, kind=STL)
    box(m, (.86, .55, .5), (0, -L / 2 + .32, .88), GREEN_D, kind=STL); eye(m, 0, L / 2 - .1, .8, .09)

def shell_cart(name):
    m = Model(name); cart(m, 2.6)
    for sy in (-.35, .55): box(m, (.96, .16, .24), (0, sy, .74), WOOD, kind=WD)
    for sx in (-.24, .24): tube(m, [(sx, -.62, 1.0), (sx, .5, 1.0), (sx, .82, 1.0), (sx, 1.06, 1.0)], [.17, .17, .12, .02], SHELL, n=8, kind=STL); tube(m, [(sx, -.5, 1.0), (sx, -.42, 1.0)], [.185, .185], BRASS, n=8, kind=STL)
    return m

def charge_cart(name):
    m = Model(name); cart(m, 2.6)
    box(m, (.96, 1.7, .1), (0, .22, .69), WOOD, kind=WD)
    tube(m, [(-.25, -.5, .94), (-.25, .95, .94)], [.19, .19], BRASS, n=9, kind=STL); tube(m, [(-.25, -.56, .94), (-.25, -.48, .94)], [.23, .23], mul(BRASS, .8), n=9, kind=STL)      # 銅藥筒
    for k in range(3): tube(m, [(.24, -.5 + k * .52, .93), (.24, -.06 + k * .52, .93)], [.18, .18], CANVAS, n=7, kind=CV)                                                     # 三包藥
    return m

def jib_crane(name):
    """裝填吊臂：立柱固定在混凝土座上，吊桿平常收在和環形軌平行的方向（不伸進轉車台的轉動範圍），要裝填時才轉過去，把砲彈從庫房的台車換到砲尾那一側。"""
    m = Model(name)
    box(m, (1.9, 1.9, .5), (0, 0, .1), CON[1], kind=CN); box(m, (1.2, 1.2, .3), (0, 0, .48), CON[2], kind=CN, taper=.85)
    H = 6.0                                                                                      # 吊桿的高度：座機高 5.5 公尺，從底下走過去不會碰到
    tube(m, [(0, 0, .5), (0, 0, 3.2), (0, 0, H + .3)], [.34, .28, .22], GREEN, n=8, kind=STL); tube(m, [(0, 0, 1.6), (0, 0, 1.9)], [.46, .46], STEEL_D, n=10, kind=STL)          # 轉盤
    box(m, (7.0, .26, .32), (2.5, 0, H), GREEN, kind=STL); box(m, (7.0, .38, .06), (2.5, 0, H + .18), STEEL, kind=STL); box(m, (.95, .7, .8), (-1.4, 0, H), GREEN_D, kind=STL)     # 吊桿與配重
    for x in (5.6, -1.2): rod(m, (0, 0, H + 1.2), (x, 0, H + .2), .04, STEEL_D, kind=STL, n=4)
    tube(m, [(0, 0, H + .2), (0, 0, H + 1.3)], [.13, .1], STEEL_D, n=6, kind=STL)
    box(m, (.55, .5, .36), (5.0, 0, H - .32), STEEL, kind=STL); rod(m, (5.0, 0, H - .4), (5.0, 0, H - 1.1), .03, STEEL_D, kind=STL, n=3); box(m, (.1, .7, .12), (5.0, 0, H - 1.15), RUST, kind=STL)      # 吊車與吊鉤（收起來時捲到頂）
    box(m, (.8, .7, 1.3), (-.1, -.66, 1.3), GREEN_D, kind=STL); eye(m, 0, .38, 3.2); eye(m, 5.0, .3, H - .3, .1)
    return m

# ───────────── 動力與指揮 ─────────────

def drive_house(name):
    """驅動配電房：發電機的電從這裡分出去——環形軌上走行輪的電動機、庫房捲門、吊臂、照明。側面露天放兩台變壓器，圍一道矮牆。"""
    m = Model(name); m.links.add(m.body)
    box(m, (3.4, 2.8, 2.9), (0, 0, 1.3), CON[0], kind=CN); box(m, (3.9, 3.3, .3), (0, 0, 2.85), CON[2], kind=CN); box(m, (3.5, 2.9, .3), (0, 0, .1), CON_D, kind=CN)
    box(m, (1.1, .1, 2.0), (-.7, 1.42, 1.05), GREEN, kind=STL); box(m, (.08, .14, .3), (-.3, 1.46, 1.05), STEEL_D, kind=STL)
    for k in range(4): box(m, (1.0, .12, .1), (.85, 1.42, 1.3 + k * .22), DARK, kind=0, rot=(.4, 0, 0))                                       # 百葉通風口
    box(m, (.5, .08, .36), (-.7, 1.45, 2.4), YEL, kind=0); eye(m, .85, 1.5, 2.45, .1)
    for y in (-.75, .55):                                                                       # 變壓器：散熱片、三支礙子
        box(m, (.9, .9, 1.3), (2.6, y, .85), STEEL, kind=STL); box(m, (1.0, 1.0, .1), (2.6, y, 1.54), STEEL_D, kind=STL)
        for k in range(4): box(m, (1.14, .07, .95), (2.6, y - .33 + k * .22, .85), STEEL_D, kind=STL)
        for k in range(3): tube(m, [(2.32 + k * .28, y, 1.55), (2.32 + k * .28, y, 1.95)], [.08, .05], rgb(0xb9ae98), n=6, kind=0)
    box(m, (2.0, 3.0, .24), (2.6, -.1, .06), CON_D, kind=CN)
    for a, b in (((2.32, .55, 1.95), (1.7, .55, 2.4)), ((2.6, .55, 1.95), (1.7, .2, 2.4)), ((2.88, .55, 1.95), (1.7, -.15, 2.4))): rod(m, a, b, .025, DARK, kind=0, n=3)
    box(m, (.7, .5, .9), (-1.95, -.4, .5), GREEN_D, kind=STL); box(m, (.5, .5, .4), (.8, -.4, 3.15), STEEL, kind=STL)
    return m

def fire_control(name):
    """射擊指揮掩體：收偵察機報下來的座標，算出方位和仰角傳給砲車。半埋，後面覆土；屋頂的格子桅杆頂著兩排偶極天線，旁邊一支鞭狀天線備用。"""
    m = Model(name); m.links.add(m.body); FY = 2.9
    box(m, (6.6, .7, 2.7), (0, FY, 1.05), CON[0], kind=CN); box(m, (7.0, 5.0, .42), (0, FY - 2.1, 2.5), CON[2], kind=CN); box(m, (6.3, 4.4, 2.6), (0, FY - 2.2, 1.0), CON[1], kind=CN)
    box(m, (1.2, .12, 2.0), (-1.9, FY + .38, 1.0), GREEN, kind=STL); box(m, (1.7, .5, .2), (-1.9, FY + .4, 2.14), CON_D, kind=CN)
    box(m, (2.7, .16, .34), (1.2, FY + .32, 1.65), DARK, kind=0); box(m, (3.0, .36, .14), (1.2, FY + .42, 1.92), CON[2], kind=CN); eye(m, .4, FY + .3, 1.65, .1); eye(m, 2.0, FY + .3, 1.65, .1)     # 觀察縫裡的鏡頭
    mound(m, 11.0, -5.2, FY - 1.2, 2.2, 21, flat=.55)
    X, Y, Z0, Z1 = 1.5, -.2, 2.7, 9.2                                                            # 格子桅杆：四根主柱往上收，橫檔與斜撐
    leg = lambda sx, sy, t: (X + sx * (.55 - .37 * t), Y + sy * (.55 - .37 * t), Z0 + (Z1 - Z0) * t)
    for sx in (-1, 1):
        for sy in (-1, 1): rod(m, leg(sx, sy, 0), leg(sx, sy, 1), .055, STEEL_D, kind=STL, n=4)
    for k in range(5):
        t, q = k / 5, (k + 1) / 5
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))): rod(m, leg(*a, q), leg(*b, q), .032, STEEL, kind=STL, n=3); rod(m, leg(*a, t), leg(*b, q), .028, STEEL, kind=STL, n=3)
    for z, w in ((Z1 + .1, 2.6), (Z1 - .8, 2.6)):                                                 # 兩排水平偶極（往座機常出現的南邊排開）
        rod(m, (X - w / 2, Y, z), (X + w / 2, Y, z), .05, STEEL_D, kind=STL, n=4)
        for k in range(5): rod(m, (X - w / 2 + k * w / 4, Y, z), (X - w / 2 + k * w / 4, Y + .75, z), .03, STEEL, kind=STL, n=3)
    rod(m, (-2.4, .4, 2.6), (-2.4, .4, 6.4), .035, DARK, kind=STL, n=4); box(m, (.4, .4, .3), (-2.4, .4, 2.85), STEEL, kind=STL)
    box(m, (.9, .7, .5), (-.6, .9, 2.95), GREEN_D, kind=STL)
    return m

def lamp_post(name):
    """照明桿：燈罩朝下（從天上看不到光），給鏡頭在夜裡對準台車用。"""
    m = Model(name)
    box(m, (.6, .6, .5), (0, 0, .1), CON[1], kind=CN); tube(m, [(0, 0, .3), (0, 0, 6.2)], [.1, .07], STEEL, n=6, kind=STL)
    rod(m, (0, 0, 6.1), (0, 1.1, 6.35), .05, STEEL, kind=STL, n=4); tube(m, [(0, 1.15, 6.4), (0, 1.15, 6.15)], [.14, .42], GREEN_D, n=8, kind=STL); tube(m, [(0, 1.15, 6.15), (0, 1.15, 6.08)], [.3, .26], LAMP, n=8, kind=0)
    box(m, (.3, .24, .5), (0, .16, 1.5), GREEN_D, kind=STL)
    return m

# ───────────── 隱蔽與備料 ─────────────

def camo_net(name, seed):
    """偽裝網架：蓋住停在庫房外等著裝填的送彈台車。網子由一片片布條組成，中間有空隙；四根桿子、桿頂拉繩。寬 5、深 5。"""
    m = Model(name); rnd = random.Random(seed); W = 5.0; N = 8; H = 2.9
    def z(x, y): return H + .35 - .28 * ((2 * x / W) ** 2 + (2 * y / W) ** 2) * .5 + .12 * noise.noise(V((x, y, seed)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(m, [(sx * 2.45, sy * 2.45, -.3), (sx * 2.4, sy * 2.4, H + .1)], [.08, .06], WOOD_D, n=5); rod(m, (sx * 2.4, sy * 2.4, H), (sx * 3.0, sy * 3.0, .0), .02, DARK, kind=0, n=3)
    for t in (-2.4, 0, 2.4): rod(m, (-2.45, t, H + .02), (2.45, t, H + .02), .035, DARK, kind=0, n=3); rod(m, (t, -2.45, H + .02), (t, 2.45, H + .02), .035, DARK, kind=0, n=3)
    c = W / N
    for i in range(N):
        for j in range(N):
            if rnd.random() < .14: continue
            x, y = -W / 2 + c * (i + .5), -W / 2 + c * (j + .5); s = c * (1.02 + .22 * rnd.random())
            box(m, (s, s * (.8 + .3 * rnd.random()), .05), (x, y, z(x, y) + .05 * rnd.random()), NET[rnd.randrange(5)], kind=CV, rot=((rnd.random() - .5) * .22, (rnd.random() - .5) * .22, rnd.random() * .7))
    for k in range(12):                                                                          # 垂在四邊的布條
        side = k % 4; t = -2.0 + (k // 4) * 2.0 + rnd.random() * .5; h = .5 + rnd.random() * .5
        p = ((t, 2.5), (t, -2.5), (2.5, t), (-2.5, t))[side]
        box(m, ((.7, .05, h) if side < 2 else (.05, .7, h)), (p[0], p[1], H + .02 - h / 2), NET[rnd.randrange(5)], kind=CV)
    return m

def spare_barrel(name):
    """備用砲管：砲管打久了會磨損，要整根換。擱在三個混凝土鞍座上，砲口套帆布；放在支線旁邊，吊車開到支線上就能直接吊。長邊沿 x，砲尾在 -x。"""
    m = Model(name); Z = 1.25; m.links.add(m.body)
    tube(m, [(-9.4, 0, Z), (-8.4, 0, Z)], [.52, .52], STEEL, n=12, kind=STL); tube(m, [(-8.4, 0, Z), (-3.6, 0, Z), (-3.5, 0, Z), (2.4, 0, Z), (2.5, 0, Z), (8.9, 0, Z)], [.46, .44, .38, .33, .29, .22], STEEL, n=12, kind=STL)
    tube(m, [(8.7, 0, Z), (9.35, 0, Z)], [.27, .25], CANVAS, n=10, kind=CV); tube(m, [(8.55, 0, Z), (8.68, 0, Z)], [.29, .29], WOOD_D, n=10, kind=WD)
    box(m, (.7, 1.0, .9), (-9.1, 0, Z), STEEL_D, kind=STL); box(m, (.3, .5, .3), (-9.55, 0, Z), RUST, kind=STL)                                                                 # 砲尾環與閉鎖機蓋板
    for x, r in ((-6.6, .46), (0, .36), (6.0, .27)):
        box(m, (.9, 1.9, .5), (x, 0, .1), CON[1], kind=CN); box(m, (.6, 1.3, .55), (x, 0, .55), CON[0], kind=CN)
        for sy in (-1, 1): box(m, (.5, .26, .62), (x, sy * (r + .1), 1.05), WOOD, kind=WD, rot=(-sy * .35, 0, 0))
        tube(m, [(x - .05, 0, Z), (x + .05, 0, Z)], [r + .06, r + .06], DARK, n=12, kind=STL)     # 綁緊用的鋼箍
    for x in (-3.0, 3.2): box(m, (.24, 2.2, .2), (x, 0, .06), WOOD_D, kind=WD)
    return m

def sandbags(name, seed):
    """沙包牆段：長 4、高 1.1，長邊沿 x。"""
    m = Model(name); rnd = random.Random(seed)
    box(m, (3.9, .5, .95), (0, 0, .42), mul(SAND[1], .8), kind=CV)
    for r in range(4):
        n = 5 if r % 2 == 0 else 4; L = .8
        for i in range(n): box(m, (L * 1.02, .7 - r * .05, .3), ((i - (n - 1) / 2) * L + (rnd.random() - .5) * .04, (rnd.random() - .5) * .06, .1 + r * .27), SAND[rnd.randrange(3)], kind=CV, rot=((rnd.random() - .5) * .08, 0, (rnd.random() - .5) * .08), taper=.9)
    return m

export([shell_magazine('shell_magazine'), charge_magazine('charge_magazine'), magazine_ruin('magazine_ruin'), jib_crane('jib_crane'), shell_cart('shell_cart'), charge_cart('charge_cart'),
        drive_house('drive_house'), fire_control('fire_control'), lamp_post('lamp_post'), camo_net('camo_net_a', 2), camo_net('camo_net_b', 9), spare_barrel('spare_barrel'), sandbags('sandbags', 4)], 'gunsite')
