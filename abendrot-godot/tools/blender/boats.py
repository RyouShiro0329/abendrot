# 登陸艇、補給雪橇、遠方軍艦的模型（Blender 腳本）。
# 用法：blender --background --python abendrot-godot/tools/blender/boats.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- boats
# 登陸艇以盟軍 LCM(6) 的構造為骨架放大（LCM(6) 長 17.1、寬 4.3 公尺，載 34 噸；座機約 40 噸，載不動）：長 18、寬 6.4 公尺。
#   排水量估算：18 × 6.2 × 吃水 0.8 × 方塊係數 0.83 × 海水 1.025 ≒ 76 噸 ＝ 空船約 30 噸＋載重 46 噸，滿載吃水 0.8 公尺。
#   所以原點放在滿載水線：船底 -0.8、貨艙甲板 +0.3。船艏底部往上收，剛好貼著海灘的坡度。
# 座標：這裡直接用遊戲（Godot）的座標寫：x 左右（+x 是左舷）、y 向上、z 往船頭；G() 轉成 Blender 的。
# 造型原則（docs/ART_STYLE.md）：遠看有效的才做；標記不畫真實軍隊的，也不畫交叉的白線。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
bpy.ops.wm.read_factory_settings(use_empty=True)
import kit
from kit import *

HULL, HULL_D, HULL_L = rgb(0x5d6148), rgb(0x4c5040), rgb(0x70745c)
BOOT, DECK, INNER = rgb(0x5a3a2f), rgb(0x45463f), rgb(0x666a54)          # 水線以下的防鏽漆、甲板、艙內
STEEL, DARK, RUST = rgb(0x4b4a46), rgb(0x232422), rgb(0x6a4a38)
RUBBER, ROPE, WOOD, CANVAS = rgb(0x2a2927), rgb(0x9a8a66), rgb(0x75603f), rgb(0x7c7550)
RING, HELMET, COAT, SKIN = rgb(0xb0603a), rgb(0x545a42), rgb(0x5f5a46), rgb(0xa67f62)
GREY, GREY_D, GREY_L = rgb(0x59646b), rgb(0x434c52), rgb(0x707b80)
PLAIN, ARMOR, STL, GRILLE, WD, CLOTH, PAINT = 0, 1, 2, 4, 5, 6, 7        # 材質種類（shaders/unit.gdshader）

BOW, STERN, WELL = 9.0, -9.0, -4.6            # 船頭、船尾、貨艙後壁
DECK_Y, WALL_IN, WALL_OUT = .3, 2.72, 3.2     # 貨艙甲板高、護牆內外側
ENGINE_Y = 1.7                                # 機艙頂（後甲板）高
BAY = 1.5                                     # 護牆一格的長度

def G(x, y, z): return V((x, -z, y))

def solid(m, verts, faces, col, kind, smooth=False):
    """封閉的零件：verts 是遊戲座標，faces 可以是多邊形；自動把面轉成朝外、切成三角形。col 可以是一個顏色或每個頂點一個。"""
    b = bmesh.new(); vs = [b.verts.new(G(*v)) for v in verts]
    for f in faces: b.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.triangulate(b, faces=b.faces[:])
    b.verts.index_update()
    m.add([v.co.copy() for v in b.verts], [[v.index for v in f.verts] for f in b.faces], col if isinstance(col, list) else [col] * len(verts), kind, smooth=smooth)
    b.free()

def loft(m, rings, col, kind, smooth=False):
    """沿著 z 一圈一圈接起來的外殼：rings＝[(z, [(x, y)…])…]，每圈點數相同，頭尾封口。"""
    n = len(rings[0][1]); vs = [(x, y, z) for z, pts in rings for x, y in pts]
    fs = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(len(rings) - 1) for i in range(n)]
    solid(m, vs, fs + [list(range(n)), [(len(rings) - 1) * n + i for i in range(n)]], col, kind, smooth)

def block(m, size, at, col, kind=PAINT, rot=(0, 0, 0), taper=1.0):
    box(m, (size[0], size[2], size[1]), G(*at), col, rot=(rot[0], -rot[2], rot[1]), kind=kind, taper=taper)

def bar(m, a, b, r, col, kind=STL, n=6): tube(m, [G(*a), G(*b)], [r, r], col, n=n, kind=kind)

def drum(m, a, b, r, col, kind=STL, n=10): bar(m, a, b, r, col, kind, n)

def tyre(m, at, R=.42, r=.15, axis='x', col=RUBBER, kind=PLAIN, n=10, k=5):
    """輪胎、救生圈：一個圓環，軸朝 x 或 z。"""
    vs = []
    for i in range(n):
        a = i / n * math.tau
        for j in range(k):
            b = j / k * math.tau; q = R + r * math.cos(b); u, w, t = q * math.cos(a), q * math.sin(a), r * math.sin(b)
            vs.append((at[0] + t, at[1] + w, at[2] + u) if axis == 'x' else (at[0] + u, at[1] + w, at[2] + t))
    solid(m, vs, [[i * k + j, i * k + (j + 1) % k, (i + 1) % n * k + (j + 1) % k, (i + 1) % n * k + j] for i in range(n) for j in range(k)], col, kind, True)

def ball(m, at, r, col, squash=1.0, kind=PLAIN):
    vs, fs = kit.ICO[1]; m.add([G(*at) + V((v.x * r, v.y * r, v.z * r * squash)) for v in vs], fs, [col] * len(vs), kind)

def sheer(z):
    """護牆頂的高度：後段低、中段平、往船頭揚起"""
    if z < WELL: return 2.0
    return 2.25 + .6 * max(0., (z - 3.0) / 6.0) ** 1.4

def crew(m, x, y, z, lean=0.):
    """露在護板上面的船員：鋼盔、臉、肩膀"""
    block(m, (.5, .34, .3), (x, y, z), COAT, CLOTH, taper=.8)
    ball(m, (x, y + .3, z + .03 + lean), .13, SKIN)
    ball(m, (x, y + .37, z + lean), .185, HELMET, .8, PAINT)

def hull(name, wreck):
    m = Model(name); rnd = random.Random(5)
    keel = [(-9.0, -.42, .93), (-7.2, -.72, 1.), (-4.0, -.8, 1.), (1.0, -.8, 1.), (5.0, -.42, 1.), (7.4, -.16, .99), (9.0, -.02, .97)]
    # 水線以下：防鏽漆的紅褐色，船底兩側有折角
    loft(m, [(z, [(-2.7 * w, yk), (2.7 * w, yk), (3.02 * w, min(.02, yk + .3)), (3.1 * w, .13), (-3.1 * w, .13), (-3.02 * w, min(.02, yk + .3))]) for z, yk, w in keel], BOOT, PAINT)
    block(m, (5.7, .24, BOW - WELL), (0, DECK_Y - .12, (BOW + WELL) / 2), DECK, PAINT)                       # 貨艙甲板
    z = WELL + .55
    while z < BOW - .3:
        block(m, (5.3, .06, .12), (0, DECK_Y + .02, z), STEEL if rnd.random() < .7 else RUST, STL); z += .9   # 甲板防滑條
    # 兩側的空心護牆：一格一格接起來；殘骸有幾格被炸開，露出肋條
    torn = {(1, 3), (1, 4), (1, 5), (-1, 7), (-1, 8)} if wreck else set()
    n = round((BOW - STERN) / BAY)
    for sd in (-1, 1):
        for k in range(n):
            z0 = STERN + k * BAY; z1 = z0 + BAY; t0, t1 = sheer(z0 + .01), sheer(z1 - .01)
            col = HULL if (k * 7 + sd) % 5 else HULL_D
            if (sd, k) in torn:
                # 破口：上緣參差不齊，往外翻
                pts = [(z0 + BAY * i / 5, rnd.uniform(.45, 1.3)) for i in range(6)]; vs = []; out = .12
                for zz, yy in pts: vs += [(sd * WALL_OUT, .1, zz), (sd * (WALL_OUT + out * rnd.random()), yy, zz), (sd * WALL_IN, yy * .8, zz), (sd * WALL_IN, .1, zz)]
                fs = [[i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j] for i in range(5) for j in range(4)] + [[0, 1, 2, 3], [20, 21, 22, 23]]
                solid(m, vs, fs, RUST, PAINT)
                bar(m, (sd * 2.95, .3, z0 + .4), (sd * (2.6 + rnd.uniform(-.5, .5)), rnd.uniform(1.6, 2.2), z0 + .4 + rnd.uniform(-.3, .3)), .06, RUST, n=4)
                continue
            taper = [1. if zz < 7 else 1. - .03 * (zz - 7) / 2 for zz in (z0, z1)]
            if k == 0: taper[0] = .95
            loft(m, [(zz, [(sd * 3.1 * w, .1), (sd * WALL_OUT * w, .7), (sd * WALL_OUT * w, t), (sd * WALL_IN, t), (sd * WALL_IN, .1)]) for zz, t, w in ((z0, t0, taper[0]), (z1, t1, taper[1]))], col, ARMOR)
            if z0 >= WELL - .2:
                block(m, (.56, .07, BAY - .04), (sd * 2.96, (t0 + t1) / 2 + .03, (z0 + z1) / 2), HULL_L, PAINT, rot=(-math.atan2(t1 - t0, BAY), 0, 0))    # 牆頂走道
                block(m, (.1, (t0 + t1) / 2 - .35, .14), (sd * (WALL_IN - .04), ((t0 + t1) / 2 + .3) / 2, z0 + BAY / 2), INNER, PAINT)     # 艙內肋條
        for y in (.62, 1.36):                                                                                 # 舷外的護木
            if wreck and sd > 0: block(m, (.12, .13, 4.2), (sd * 3.24, y, -6.7), HULL_D, PAINT); block(m, (.12, .13, 7.6), (sd * 3.24, y, 4.4), HULL_D, PAINT)
            else: block(m, (.12, .13, 16.2), (sd * 3.24, y, -.6), HULL_D, PAINT)
        # 船艏立柱與滑輪：跳板的鋼索從這裡出去
        block(m, (.42, 2.55, .8), (sd * 2.93, 1.55, 8.45), HULL_D, PAINT, taper=.86)
        drum(m, (sd * 2.7, 2.78, 8.3), (sd * 3.12, 2.78, 8.3), .2, STEEL)
        if not (wreck and sd < 0): block(m, (.5, .34, .7), (sd * 2.96, 2.52, 4.1), STEEL, STL); drum(m, (sd * 2.66, 2.72, 4.1), (sd * 3.26, 2.72, 4.1), .19, RUST)   # 絞盤
        if not wreck:
            for z in (-5.6, -.4, 4.9):                                                                        # 吊在舷外的輪胎碰墊
                tyre(m, (sd * 3.36, .98, z)); bar(m, (sd * 3.36, 1.38, z), (sd * 3.2, sheer(z) + .02, z), .035, ROPE, WD, 4)
        for z in (-7.8, 6.6): block(m, (.26, .2, .5), (sd * 2.96, sheer(z) + .12, z), STEEL, STL)              # 繫纜樁
        block(m, (.03, .62, 1.1), (sd * (WALL_OUT + .012), 1.8, -2.2 if sd < 0 else 1.2), HULL_L, ARMOR)     # 補過的鋼板
    # 機艙（後甲板）與隔艙壁
    loft(m, [(STERN * w, [(-2.76, .1), (2.76, .1), (2.76, ENGINE_Y), (-2.76, ENGINE_Y)]) for w in (1.,)] + [(WELL, [(-2.76, .1), (2.76, .1), (2.76, ENGINE_Y), (-2.76, ENGINE_Y)])], HULL_D, ARMOR)
    block(m, (5.4, .5, .1), (0, ENGINE_Y + .2, WELL + .02), HULL, PAINT)                                       # 後甲板前緣的矮護板
    for sd in (-1, 1): block(m, (1.5, .1, 1.7), (sd * 1.55, ENGINE_Y + .04, -8.05), DARK, GRILLE); block(m, (1.7, .07, 1.9), (sd * 1.55, ENGINE_Y + .02, -8.05), HULL_L, PAINT)   # 機艙散熱格柵
    block(m, (.75, 1.15, .1), (1.75, .95, WELL + .04), HULL_L, PAINT); drum(m, (1.52, .95, WELL + .1), (1.52, .95, WELL + .16), .1, STEEL)      # 機艙的水密門
    for i in range(4): block(m, (.5, .05, .07), (-1.9, .55 + i * .33, WELL + .07), STEEL, STL)                 # 爬梯
    for sd in (-1, 1):                                                                                        # 船尾的排氣管
        drum(m, (sd * 1.7, .72, -8.95), (sd * 1.7, .66, -9.32), .17, RUST); drum(m, (sd * 1.7, .66, -9.3), (sd * 1.7, .655, -9.34), .125, DARK, PLAIN)
    # 船尾絞盤與艉錨：搶灘前拋下，退灘時靠它把船拉回海裡
    drum(m, (-.7, ENGINE_Y + .3, -8.35), (.7, ENGINE_Y + .3, -8.35), .26, ROPE, WD)
    for sd in (-1, 1): block(m, (.12, .62, .6), (sd * .76, ENGINE_Y + .28, -8.35), STEEL, STL)
    bar(m, (0, ENGINE_Y + .1, -9.12), (0, .5, -9.16), .06, STEEL); bar(m, (-.55, .72, -9.16), (0, .46, -9.18), .07, STEEL); bar(m, (.55, .72, -9.16), (0, .46, -9.18), .07, STEEL); bar(m, (-.4, 1.62, -9.13), (.4, 1.62, -9.13), .05, STEEL)
    # 駕駛台：偏右舷、有裝甲護板、上面敞開
    cx, cz, tilt = -.95, -6.75, (.0 if not wreck else .16)
    for sx, sz, dx, dz in ((1.75, .09, 0, .8), (1.75, .09, 0, -.8), (.09, 1.6, .83, 0), (.09, 1.6, -.83, 0)):
        block(m, (sx, 1.45, sz), (cx + dx, ENGINE_Y + .7, cz + dz), HULL if dz >= 0 else HULL_D, ARMOR, rot=(tilt * (1 if dz > 0 else -.6), 0, tilt * .7))
    block(m, (1.6, .1, 1.5), (cx, ENGINE_Y + .5, cz), DARK, PLAIN)                                             # 駕駛台裡的暗處
    for dx in (-.42, .42): block(m, (.5, .12, .05), (cx + dx, ENGINE_Y + 1.12, cz + .845), DARK, PLAIN)        # 觀察縫
    block(m, (1.9, .09, .16), (cx, ENGINE_Y + 1.44, cz + .84), HULL_L, PAINT)
    if not wreck:
        crew(m, cx, ENGINE_Y + 1.35, cz)
        bar(m, (cx - .7, ENGINE_Y + 1.4, cz - .72), (cx - .7, ENGINE_Y + 3.7, cz - .8), .035, STEEL, n=4)        # 無線電天線
        tyre(m, (cx + .9, ENGINE_Y + .8, cz - .1), .3, .085, 'x', RING, CLOTH)                                 # 救生圈
        for i, (x, z) in enumerate(((1.0, -6.2), (1.3, -6.2), (1.6, -6.22))): block(m, (.2, .5, .38), (x, ENGINE_Y + .25, z), HULL_L if i % 2 else HELMET, PAINT)   # 油桶
        drum(m, (2.1, ENGINE_Y, -6.9), (2.1, ENGINE_Y + .22, -6.9), .34, ROPE, WD)                             # 盤起來的纜繩
    # 兩個機槍座：圓形護板、機槍朝前、槍手露出上半身
    for sd in (-1, 1):
        if wreck and sd > 0: continue
        gx, gz = sd * 1.95, -5.35
        for i in range(8):
            a = (i + .5) / 8 * math.tau; block(m, (.56, 1.0, .07), (gx + .64 * math.sin(a), ENGINE_Y + .5, gz + .64 * math.cos(a)), HULL if i % 2 else HULL_D, PAINT, rot=(0, a, 0))
        block(m, (1.1, .08, 1.1), (gx, ENGINE_Y + .3, gz), DARK, PLAIN)
        if wreck: continue
        bar(m, (gx, ENGINE_Y + .3, gz + .25), (gx, ENGINE_Y + 1.12, gz + .25), .07, STEEL)
        block(m, (.16, .2, .75), (gx, ENGINE_Y + 1.22, gz + .2), DARK, STL); bar(m, (gx, ENGINE_Y + 1.25, gz + .5), (gx, ENGINE_Y + 1.32, gz + 1.65), .045, DARK)
        block(m, (.24, .2, .3), (gx + .2, ENGINE_Y + 1.18, gz + .2), HULL_L, PAINT)                            # 彈箱
        crew(m, gx, ENGINE_Y + 1.02, gz - .32, .05)
    if wreck:                                                                                                 # 艙裡的殘骸
        for i in range(9): block(m, (rnd.uniform(.4, 1.5), rnd.uniform(.08, .3), rnd.uniform(.5, 1.8)), (rnd.uniform(-1.9, 1.9), DECK_Y + rnd.uniform(.05, .3), rnd.uniform(-3.8, 5)), rnd.choice((RUST, STEEL, HULL_D)), PAINT, rot=(rnd.uniform(-.4, .4), rnd.uniform(0, 3), rnd.uniform(-.4, .4)))
    return m

def ramp(name):
    """跳板：原點在絞鏈，平放時往 +z 伸 3 公尺，朝上的是走的那一面。上半截是格子，關著的時候船員看得到前面。"""
    m = Model(name); L = 3.0
    block(m, (4.9, .14, 2.05), (0, 0, 1.02), HULL_D, ARMOR)
    for sd in (-1, 1):
        block(m, (.2, .34, L), (sd * 2.42, .03, L / 2), HULL, PAINT)
        drum(m, (sd * 2.48, .16, 2.35), (sd * 2.72, .16, 2.35), .11, STEEL)                                    # 鋼索的掛耳
    for x in (-1.6, -.8, 0, .8, 1.6): block(m, (.16, .12, 1.0), (x, .0, 2.5), HULL_D, PAINT)                  # 格子
    for z in (2.35, 2.68): block(m, (4.7, .1, .1), (0, .0, z), HULL_D, PAINT)
    block(m, (4.9, .18, .2), (0, 0, L - .08), HULL_L, PAINT)
    for i in range(6): block(m, (4.5, .06, .1), (0, .09, .25 + i * .34), STEEL if i % 3 else RUST, STL)       # 防滑條
    for x in (-1.5, 0, 1.5): block(m, (.16, .12, 2.0), (x, -.12, 1.05), HULL, PAINT)                          # 外側的加強肋
    drum(m, (-2.45, 0, 0), (2.45, 0, 0), .13, STEEL)                                                          # 絞鏈
    return m

def sled(name):
    """後續波次載的補給：木雪橇上綁著彈藥箱、油桶與帆布，由船上的絞盤推下跳板。"""
    m = Model(name); rnd = random.Random(9)
    for sd in (-1, 1): loft(m, [(z, [(sd * 1.15 - .12, y), (sd * 1.15 + .12, y), (sd * 1.15 + .12, y + .2), (sd * 1.15 - .12, y + .2)]) for z, y in ((-2, 0), (1.6, 0), (2.25, .35))], WOOD, WD)
    for i in range(6): block(m, (2.7, .1, .5), (0, .26, -1.75 + i * .66), mul(WOOD, rnd.uniform(.85, 1.15)), WD)
    for x, z, h in ((-.75, -1.2, .75), (.2, -1.25, .75), (-.75, -.1, .75), (.2, -.1, .5), (1., -1.2, .5)): block(m, (.86, h, 1.0), (x, .31 + h / 2, z), HULL_L if h > .6 else WOOD, WD)
    for x in (-.7, -.05, .6): drum(m, (x, .31, 1.15), (x, 1.2, 1.15), .3, HELMET, PAINT)
    solid(m, [(-1.25, .5, -1.8), (.75, .5, -1.8), (.75, .5, .5), (-1.25, .5, .5), (-1.1, 1.18, -1.6), (.55, 1.14, -1.65), (.6, 1.0, .3), (-1.15, 1.2, .35)], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], CANVAS, CLOTH)
    for z in (-1.2, -.1): bar(m, (-1.3, .4, z), (-1.18, 1.24, z), .03, ROPE, WD, 4); bar(m, (-1.18, 1.24, z), (.62, 1.18, z), .03, ROPE, WD, 4)
    return m

def ship(name, L, turrets, funnels, seed):
    """遠方的軍艦剪影：尺寸是「看起來在兩、三公里外」的縮小版（world/warships.gd 擺在約 260 公尺外）。船頭朝 +z。"""
    m = Model(name); B = L * .1; H = L * .034
    st = [(-.5, .55, 1.), (-.42, .85, .98), (-.1, 1., .92), (.2, .95, 1.), (.38, .55, 1.2), (.47, .16, 1.4), (.5, .03, 1.5)]
    loft(m, [(L * z, [(-B / 2 * w * .7, -.3), (B / 2 * w * .7, -.3), (B / 2 * w, H * h), (-B / 2 * w, H * h)]) for z, w, h in st], GREY, PAINT)
    block(m, (B * .62, H * .9, L * .34), (0, H * 1.35, 0), GREY_L, PAINT, taper=.92)
    block(m, (B * .5, H * 1.9, L * .075), (0, H * 2.6, L * .12), GREY, PAINT, taper=.8); block(m, (B * .62, H * .35, L * .06), (0, H * 3.3, L * .125), GREY_D, PAINT)
    block(m, (B * .42, H * 1.1, L * .06), (0, H * 2.2, -L * .13), GREY, PAINT, taper=.8)
    for i in range(funnels): drum(m, (0, H * 1.6, L * (.045 - i * .085)), (0, H * 4.1, L * (.03 - i * .085)), B * .15, GREY_D, PAINT, 8)
    bar(m, (0, H * 3.2, L * .1), (0, H * 7.2, L * .09), .07, GREY_D, n=4); bar(m, (0, H * 2.4, -L * .13), (0, H * 5.8, -L * .135), .06, GREY_D, n=4)
    block(m, (B * .7, .1, .1), (0, H * 5.8, L * .093), GREY_D, PAINT)
    for z, y in turrets:
        block(m, (B * .42, H * .6, L * .055), (0, H * y, L * z), GREY_L, PAINT, taper=.8)
        for sd in (-1, 1): bar(m, (sd * B * .09, H * (y + .05), L * z), (sd * B * .09, H * (y + .45), L * (z + (.075 if z > 0 else -.075))), .07, GREY_D, n=4)
    return m

if __name__ == '__main__':
    export([hull('lcm_hull', False), hull('lcm_wreck', True), ramp('lcm_ramp'), sled('lcm_sled'),
            ship('ship_cruiser', 26.0, ((.33, 1.65), (.245, 2.3), (-.25, 1.6), (-.33, 1.2)), 2, 1), ship('ship_destroyer', 14.0, ((.32, 1.7), (-.32, 1.3)), 2, 2)], 'boats')
