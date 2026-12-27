# 任務目標建築的新模型（主人 2026-12-22：把舊版的任務目標建築物翻新）：機庫、油庫、指揮所、雷達站。
# 這四座是「單位」（有零件、耐久，打得壞），不是場景物件：這裡只做外形，由 tools/import_buildings.gd 換掉 assets/units/ 裡原本的網格，
# 零件、耐久、名稱等資料不動。每座的零件：機庫與油庫只有 hull；指揮所與雷達站有 hull 與 ant（天線，可以單獨打掉）。
# 用法：blender --background --python abendrot-godot/tools/blender/buildings.py
#       godot --headless --path abendrot-godot -s tools/import_buildings.gd
# 方向：單位的正面是 Godot 的 +z，也就是 Blender 的 -y（機庫的大門、指揮所的正門朝這邊）。原點在地面中心。尺寸照舊模型的佔地，碰撞與擺放才不用改。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290)]; STONE = [rgb(c) for c in (0xb8ae98, 0xa99f88, 0xc2b8a0)]
SLATE = rgb(0x50545b); DARK = rgb(0x26241f); STEEL = rgb(0x4b4a46); RUST = rgb(0x6a4a38); WOOD = rgb(0x6b5540)
CAMO = [rgb(c) for c in (0x5a6248, 0x474d3a, 0x6c7050)]; TANK = [rgb(c) for c in (0x6c7f86, 0x596a70)]; SAND = [rgb(c) for c in (0xbba87a, 0xa99669)]
GREY = rgb(0x6c7f86); GLASS = rgb(0x2e3438); RED = rgb(0xe7604a)
STL, WD, CN, CV = 2, 5, 6, 6

def _cyl(m, p0, p1, r0, r1, col, n=14, kind=2, smooth=False, vary=.08):
    """無風車放射陰影的閉合圓柱體：側面與前後端蓋在同一零件內但使用平直法線，邊緣銳利乾淨且零破口。"""
    p0 = V(p0); p1 = V(p1); ax = (p1 - p0).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))); u.normalize(); w = ax.cross(u)
    vs = []; fs = []; cols = []
    # 側面頂點
    for k, (p, r) in enumerate(((p0, r0), (p1, r1))):
        for i in range(n):
            t = i / n * math.tau
            vs.append(p + (u * math.cos(t) + w * math.sin(t)) * r)
            cols.append(mul(col, 1.0 - vary * .5 + vary * ((i + k) % 2)))
    for i in range(n):
        a = i; b = (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
    # 端蓋（同一 m.add 閉合拓樸，但獨立頂點避免平滑法線拉出風車紋）
    for end_p, end_r, flip in ((p0, r0, True), (p1, r1, False)):
        base = len(vs)
        vs.append(end_p); cols.append(mul(col, .94 if flip else 1.04))
        for i in range(n):
            t = i / n * math.tau
            vs.append(end_p + (u * math.cos(t) + w * math.sin(t)) * end_r)
            cols.append(mul(col, .92 if flip else 1.02))
        for i in range(n):
            a = base + 1 + i; b = base + 1 + (i + 1) % n
            fs.append([base, b, a] if flip else [base, a, b])
    m.add(vs, fs, cols, kind, smooth=False)

def _cap_ring(m, p0, p1, r0, r1, col, n=14, kind=2):
    """閉合斜面收邊環（油槽穹頂法蘭與漆帶）。"""
    _cyl(m, p0, p1, r0, r1, col, n=n, kind=kind, smooth=False, vary=.05)

def hangar():
    """拱頂機庫（翻新）：寬 18、深 21、頂高 8.0。鋼筋混凝土機坪與警示標線、16 段迷彩拱頂＋外露弧形鋼肋、屋脊採光天窗與通風器、分色直條鋼板山牆、深陷門洞＋半開加強肋推拉大門＋燈具、後方扶壁山牆與 AI 紅燈天線、側面獨立工作間＋煙囪＋油桶與黃銅電纜管。"""
    m = Model('flugzeughalle_hull'); W, L, EAVE, RISE, n = 18.0, 21.0, 2.2, 5.6, 16
    YEL = rgb(0xc4a448); LITE = rgb(0xf0cb72); DOOR = rgb(0x52574d)
    box(m, (W + 1.4, L + 1.4, .46), (0, 0, -.03), CON[1], kind=CN)
    box(m, (W + 1.6, .35, .18), (0, -L / 2 - .55, .20), CON[0], kind=CN)
    for sx in (-1, 1):
        box(m, (.22, 4.2, .05), (sx * 5.6, -L / 2 - .35, .22), YEL, kind=CN)
    m.links.add(m.body); m.new_body()
    # 拱頂外殼（16 段迷彩波浪鐵皮，前後山牆用獨立頂點放進同一個閉合零件：零破口且無放射陰影）
    vs = []; cols = []; fs = []
    for ky, y in enumerate((-L / 2, L / 2)):
        for k in range(n + 1):
            a = math.pi * k / n
            vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(CAMO[(k * 2 // 3 + (0 if k < n / 2 else 1)) % 3])
    for k in range(n):
        fs += [[k, n + 1 + k, k + 1], [k + 1, n + 1 + k, n + 2 + k]]
    c0, c1 = 2 * n + 2, 2 * n + 3
    vs.append(V((0, -L / 2, EAVE))); cols.append(CON[0])
    vs.append(V((0, L / 2, EAVE))); cols.append(CON[0])
    fs += [[0, c0, c1], [0, c1, n + 1], [c0, n, 2 * n + 1], [c0, 2 * n + 1, c1]]
    for ky, y in enumerate((-L / 2, L / 2)):
        base = len(vs)
        vs.append(V((0, y, EAVE))); cols.append(CON[0])
        for k in range(n + 1):
            a = math.pi * k / n
            vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(CON[k % 2])
        for k in range(n):
            fs.append([base, base + 1 + k, base + 2 + k] if ky == 0 else [base, base + 2 + k, base + 1 + k])
    m.add(vs, fs, cols, CV, smooth=False)
    # 水平鋼製山牆腰線
    for ky, y in enumerate((-L / 2, L / 2)):
        box(m, (W - .2, .18, .22), (0, y + (-0.06 if ky == 0 else 0.06), EAVE + .08), STEEL, kind=STL)
    # 兩側矮牆與混凝土扶壁柱
    for sx in (-1, 1):
        box(m, (.55, L, EAVE + .25), (sx * (W / 2 - .12), 0, EAVE / 2 + .05), CON[0], kind=CN)
        for ry in (-9.0, -4.5, 0.0, 4.5, 9.0):
            box(m, (.42, .62, EAVE + .35), (sx * (W / 2 + .18), ry, EAVE / 2 + .05), CON[2], kind=CN)
    # 外露弧形鋼筋拱肋（每 4.5 公尺一道）
    for ry in (-9.0, -4.5, 0.0, 4.5, 9.0):
        pts = [(math.cos(math.pi * k / 12) * (W / 2 + .10), ry, EAVE + math.sin(math.pi * k / 12) * (RISE + .12)) for k in range(13)]
        for k in range(12):
            rod(m, pts[k], pts[k + 1], .13, STEEL, kind=STL, n=5)
    # 屋脊採光天窗、三座百葉通風器
    box(m, (1.8, L - 3.0, .48), (0, 0, EAVE + RISE + .14), STEEL, kind=STL)
    for y in (-6.5, 0.0, 6.5):
        box(m, (1.35, 1.85, .82), (0, y, EAVE + RISE + .44), DOOR, kind=STL)
        box(m, (1.60, 2.05, .14), (0, y, EAVE + RISE + .90), STEEL, kind=STL)
    # 正面門洞（深色內凹）、鋼製門楣導軌、兩扇半開肋板推拉門與照明燈具
    box(m, (11.6, .16, 4.7), (0, -L / 2 - .03, 2.38), DARK, kind=0)
    box(m, (.28, .12, 4.6), (-3.8, -L / 2 - .08, 2.32), STEEL, kind=STL)
    box(m, (.28, .12, 4.6), (3.8, -L / 2 - .08, 2.32), STEEL, kind=STL)
    box(m, (W - 1.2, .45, .42), (0, -L / 2 - .22, 4.92), STEEL, kind=STL)
    for sx in (-1, 1):
        px = sx * 5.65
        box(m, (3.8, .32, 4.68), (px, -L / 2 - .26, 2.36), DOOR, kind=STL)
        for bx in (-1.3, 0.0, 1.3):
            box(m, (.12, .38, 4.55), (px + bx, -L / 2 - .28, 2.36), STEEL, kind=STL)
        for bz in (1.2, 2.6, 4.0):
            box(m, (3.75, .38, .12), (px, -L / 2 - .28, bz), STEEL, kind=STL)
        box(m, (.42, .44, .26), (sx * 4.4, -L / 2 - .34, 4.86), RUST, kind=STL)
        box(m, (.46, .28, .22), (sx * 3.1, -L / 2 - .36, 5.22), LITE, kind=3)
    # 後方山牆：扶壁、高窗、雙開裝甲檢修門、百葉通風口與頂部 AI 接管紅燈＋天線
    for sx in (-1, 1):
        box(m, (.65, .48, 3.8), (sx * 4.8, L / 2 + .22, 1.9), CON[2], kind=CN)
        box(m, (2.2, .10, .95), (sx * 4.6, L / 2 + .04, 4.2), GLASS, kind=0)
    box(m, (2.2, .14, 2.4), (0, L / 2 + .05, 1.25), DOOR, kind=STL)
    box(m, (1.6, .16, .95), (0, L / 2 + .06, 4.2), STEEL, kind=STL)
    box(m, (.55, .55, .32), (0, L / 2 - .6, EAVE + RISE + .22), STEEL, kind=STL)
    box(m, (.22, .22, .22), (0, L / 2 - .6, EAVE + RISE + .48), RED, kind=3)
    rod(m, (-1.8, L / 2 - .6, EAVE + RISE - .1), (-1.8, L / 2 - .6, EAVE + RISE + 3.6), .06, STEEL, kind=STL, n=5)
    # 側面獨立工作間（與主牆留 0.15m 淨距）
    m.new_body()
    wx = W / 2 + 2.25
    box(m, (3.6, 9.4, 3.25), (wx, 2.8, 1.68), CON[2], kind=CN)
    box(m, (3.95, 9.75, .24), (wx, 2.8, 3.40), SLATE, kind=WD)
    box(m, (4.05, 9.85, .14), (wx, 2.8, 3.55), STEEL, kind=STL)
    for y in (0.1, 2.8, 5.5):
        box(m, (.10, 1.25, 1.05), (wx + 1.82, y, 2.0), GLASS, kind=0)
        box(m, (.20, 1.45, .14), (wx + 1.86, y, 1.44), CON[0], kind=CN)
    box(m, (1.1, .12, 2.15), (wx, -1.94, 1.15), DOOR, kind=STL)
    _cyl(m, (wx + .65, 6.2, 3.35), (wx + .65, 6.2, 6.55), .30, .24, RUST, n=8, kind=STL, smooth=False)
    _cyl(m, (wx + .65, 6.2, 6.72), (wx + .65, 6.2, 6.84), .42, .08, STEEL, n=8, kind=STL, smooth=False)
    box(m, (.36, .62, .72), (wx - 1.90, 2.8, 1.8), rgb(0xb89642), kind=STL)
    m.new_body(link=True)
    rod(m, (W / 2 + .05, 2.8, 1.85), (wx - 1.85, 2.8, 1.85), .09, RUST, kind=STL, n=5)
    m.new_body()
    for oy in (-3.2, -4.3):
        _cyl(m, (W / 2 + 1.35, oy, .20), (W / 2 + 1.35, oy, 1.22), .38, .38, RUST if oy < -3.8 else CAMO[0], n=10, kind=STL, smooth=False)
    return m

def fuel():
    """油庫（翻新）：兩座銳利鋼製橫臥油槽（無星狀放射陰影，三道混凝土鞍座＋鋼箍＋螺栓法蘭端蓋＋檢修走道與護欄）、多層分塊防爆牆＋混凝土壓頂、防溢圍堤地坪、前方泵房＋AI 控制紅燈、雙黃銅管線閥組與消防／油桶組。"""
    m = Model('treibstofflager_hull')
    YEL = rgb(0xc4a448); BRASS = rgb(0xb89642)
    # 混凝土防溢地坪與低矮圍堤（links 底座）
    box(m, (9.0, 8.4, .32), (.9, -.4, .04), CON[1], kind=CN)
    box(m, (9.0, .32, .42), (.9, -4.44, .18), CON[0], kind=CN)
    m.links.add(m.body)
    # 兩座橫臥油槽（獨立端蓋與斜面倒角法蘭，徹底消除星狀陰影）
    for i, x in enumerate((-.95, 2.55)):
        m.new_body()
        _cyl(m, (x, -2.10, 1.78), (x, 2.20, 1.78), 1.22, 1.22, TANK[i], n=14, kind=STL, smooth=False, vary=.06)
        _cap_ring(m, (x, -2.10, 1.78), (x, -2.42, 1.78), 1.22, .88, mul(TANK[i], .96), n=14, kind=STL)
        _cyl(m, (x, -2.42, 1.78), (x, -2.56, 1.78), .88, .88, mul(TANK[i], .88), n=14, kind=STL, smooth=False, vary=.04)
        _cap_ring(m, (x, 2.20, 1.78), (x, 2.52, 1.78), 1.22, .88, mul(TANK[i], .96), n=14, kind=STL)
        _cyl(m, (x, 2.52, 1.78), (x, 2.66, 1.78), .88, .88, mul(TANK[i], .88), n=14, kind=STL, smooth=False, vary=.04)
        # 黃色燃料警示環與三道外鋼箍
        _cap_ring(m, (x, -1.68, 1.78), (x, -1.42, 1.78), 1.255, 1.255, YEL, n=14, kind=STL)
        for hy in (-1.0, .1, 1.2):
            _cap_ring(m, (x, hy - .06, 1.78), (x, hy + .06, 1.78), 1.26, 1.26, STEEL, n=14, kind=STL)
        # 三座混凝土鞍座
        for sy in (-1.55, .10, 1.65):
            box(m, (2.28, .48, 1.08), (x, sy, .56), CON[0], kind=CN)
        # 頂部人孔法蘭與洩壓閥柱
        _cyl(m, (x, -.25, 2.95), (x, -.25, 3.30), .34, .34, STEEL, n=10, kind=STL, smooth=False)
        _cyl(m, (x, -.25, 3.30), (x, -.25, 3.40), .42, .42, RUST, n=10, kind=STL, smooth=False)
        _cyl(m, (x, .85, 2.95), (x, .85, 3.55), .11, .11, BRASS, n=8, kind=STL, smooth=False)
    # 頂部檢修走道與護欄（link=True）
    m.new_body(link=True)
    box(m, (4.3, .62, .10), (.80, .10, 3.12), STEEL, kind=STL)
    for sx in (-1, 1):
        rod(m, (-1.2, .10 + sx * .28, 3.15), (2.8, .10 + sx * .28, 3.15), .035, STEEL, kind=STL, n=4)
    for lx in (-1.2, .8, 2.8):
        rod(m, (lx, .10 - .28, 3.15), (lx, .10 - .28, 3.85), .035, STEEL, kind=STL, n=4)
    rod(m, (-1.2, -.18, 3.85), (2.8, -.18, 3.85), .035, STEEL, kind=STL, n=4)
    # 三面分層防爆牆＋混凝土壓頂與扶壁（更有層次感，不死板）
    m.new_body()
    for sx, wx_b, tone in ((-1, -3.15, SAND[0]), (1, 4.95, SAND[1])):
        box(m, (.76, 6.6, .75), (wx_b, .05, .42), mul(tone, .88), kind=CN)
        box(m, (.64, 6.6, .72), (wx_b, .05, 1.15), tone, kind=CN)
        box(m, (.54, 6.6, .68), (wx_b, .05, 1.82), mul(tone, 1.06), kind=CN)
        box(m, (.66, 6.72, .14), (wx_b, .05, 2.22), CON[2], kind=CN)                            # 混凝土壓頂
        for by in (-2.0, .1, 2.2):
            box(m, (.88, .40, 2.22), (wx_b, by, 1.11), CON[1], kind=CN)
    box(m, (8.75, .78, .75), (.90, 3.50, .42), mul(SAND[0], .88), kind=CN)
    box(m, (8.75, .66, .72), (.90, 3.50, 1.15), SAND[0], kind=CN)
    box(m, (8.75, .56, .68), (.90, 3.50, 1.82), mul(SAND[0], 1.06), kind=CN)
    box(m, (8.88, .68, .14), (.90, 3.50, 2.22), CON[2], kind=CN)
    for bx in (-1.8, .9, 3.6):
        box(m, (.44, .92, 2.24), (bx, 3.55, 1.12), CON[1], kind=CN)
    # 前方獨立泵房（加 AI 控制盒與紅眼、屋簷壓條）
    m.new_body()
    box(m, (1.65, 1.25, 1.78), (.80, -3.65, .92), CON[2], kind=CN)
    box(m, (1.92, 1.48, .18), (.80, -3.65, 1.88), SLATE, kind=WD)
    box(m, (2.00, 1.56, .08), (.80, -3.65, 1.98), STEEL, kind=STL)
    box(m, (.78, .08, 1.32), (.80, -4.29, .78), STEEL, kind=STL)
    box(m, (.42, .16, .52), (1.35, -4.29, 1.28), BRASS, kind=STL)
    box(m, (.14, .10, .14), (1.35, -4.36, 1.35), RED, kind=3)
    # 消防器材箱與備用油桶
    m.new_body()
    box(m, (.72, .52, .95), (-2.10, -3.65, .62), RED, kind=STL)
    _cyl(m, (-1.25, -3.65, .20), (-1.25, -3.65, 1.05), .28, .28, CAMO[0], n=10, kind=STL, smooth=False)
    # 雙黃銅輸油主管＋紅色截止閥輪（link=True）
    m.new_body(link=True)
    for sx, tx in ((-1, -.95), (1, 2.55)):
        rod(m, (tx, -2.55, 1.12), (tx, -3.35, 1.12), .10, BRASS, kind=STL, n=6)
        rod(m, (tx, -3.35, 1.12), (.80 + sx * .72, -3.35, 1.12), .10, BRASS, kind=STL, n=6)
        _cyl(m, (tx, -3.05, 1.12), (tx, -3.05, 1.38), .06, .06, STEEL, n=6, kind=STL, smooth=False)
        _cyl(m, (tx, -3.05, 1.38), (tx, -3.05, 1.44), .18, .18, RED, n=8, kind=STL, smooth=False)
    return m

def hq():
    """指揮所：徵用的石造莊園主屋，兩層樓、四坡屋頂、兩根煙囪；正門堆了沙包，屋後接一間混凝土通訊室。天線（ant）是屋後的格子塔與屋頂的鞭狀天線。"""
    m = Model('gefechtsstand_hull'); rnd = random.Random(5); W, D, H = 11.6, 8.0, 5.6
    box(m, (W, D, H + .4), (0, -1.6, H / 2 - .2), STONE[0], kind=WD); box(m, (W + .2, D + .2, .5), (0, -1.6, .15), mul(STONE[1], .82), kind=WD)
    box(m, (W + .9, D + .9, 2.4), (0, -1.6, H + 1.2), SLATE, kind=WD, taper=.38)                    # 四坡屋頂
    box(m, (W + 1.0, D + 1.0, .2), (0, -1.6, H + .05), mul(STONE[2], .85), kind=WD)                 # 簷口
    for cx in (-3.6, 3.6): box(m, (.8, .8, 1.9), (cx, -1.6, H + 2.2), STONE[1], kind=WD)
    for f in range(2):
        for k in range(5):
            x = -4.4 + k * 2.2
            if f == 0 and k == 2: continue
            box(m, (.9, .08, 1.4), (x, -1.6 - D / 2 - .02, 1.7 + f * 2.7), GLASS, kind=0); box(m, (.9, .08, 1.4), (x, -1.6 + D / 2 + .02, 1.7 + f * 2.7), GLASS, kind=0)
    box(m, (1.4, .1, 2.3), (0, -1.6 - D / 2 - .03, 1.15), WOOD, kind=WD); box(m, (3.0, 1.2, .35), (0, -1.6 - D / 2 - .6, .1), STONE[2], kind=WD)   # 正門與台階
    for sx in (-1, 1): box(m, (1.3, .8, 1.2), (sx * 1.6, -1.6 - D / 2 - 1.0, .55), rgb(0xbba87a), kind=CN, taper=.85)   # 門口的沙包
    box(m, (2.0, .3, 2.2), (0, -1.6 - D / 2 - .1, H + .9), STONE[2], kind=WD)                       # 正面的老虎窗
    m.new_body()
    box(m, (8.0, 3.4, 3.0), (0, 4.25, 1.4), CON[0], kind=CN); box(m, (8.3, 3.6, .25), (0, 4.3, 3.0), CON[2], kind=CN)   # 屋後的通訊室（貼著主屋的後牆）
    box(m, (.08, 1.0, .5), (4.02, 4.25, 2.0), DARK, kind=0); box(m, (.08, 1.0, .5), (-4.02, 4.25, 2.0), DARK, kind=0)
    a = Model('gefechtsstand_ant')
    bx, by = 4.6, 3.6                                                                             # 格子天線塔（屋後右側）
    for sx in (-1, 1):
        for sy in (-1, 1): rod(a, (bx + sx * .55, by + sy * .55, 3.1), (bx + sx * .12, by + sy * .12, 11.6), .06, STEEL, kind=STL, n=4)
    for k in range(5):
        z = 4.2 + k * 1.6; w_ = .5 - k * .085
        box(a, (w_ * 2, .05, .05), (bx, by - w_, z), STEEL, kind=STL); box(a, (w_ * 2, .05, .05), (bx, by + w_, z), STEEL, kind=STL); box(a, (.05, w_ * 2, .05), (bx - w_, by, z), STEEL, kind=STL); box(a, (.05, w_ * 2, .05), (bx + w_, by, z), STEEL, kind=STL)
    box(a, (1.8, .06, .06), (bx, by, 11.2), RUST, kind=STL); box(a, (.06, 1.8, .06), (bx, by, 10.6), RUST, kind=STL)
    box(a, (.16, .16, .16), (bx, by, 11.75), RED, kind=3)                                           # 塔頂警示燈
    for x, y in ((-4.4, 3.0), (-2.6, 5.0)): rod(a, (x, y, 3.1), (x + .1, y, 8.2), .04, STEEL, kind=STL, n=4)   # 鞭狀天線
    rod(a, (-5.2, -1.6, 7.9), (5.2, -1.6, 7.9), .03, RUST, kind=STL, n=3)                           # 屋脊上的橫拉天線
    for cx in (-5.2, 5.2): rod(a, (cx, -1.6, 6.6), (cx, -1.6, 7.9), .04, STEEL, kind=STL, n=4)
    return m, a

def radar():
    """雷達站：八角形混凝土基座、鋼筒轉台、旁邊一間操作室；天線（ant）是一面大碟形天線，掛在轉台頂上會轉。碟面朝 Blender 的 -y（Godot 的 +z）。"""
    m = Model('radarstation_hull')
    tube(m, [(0, 0, -.2), (0, 0, 2.2)], [1.25, 1.15], CON[0], n=8, kind=CN); tube(m, [(0, 0, 2.2), (0, 0, 2.5)], [1.3, 1.3], CON[2], n=8, kind=CN)
    tube(m, [(0, 0, 2.5), (0, 0, 5.2), (0, 0, 6.1)], [.62, .55, .8], GREY, n=8, kind=STL)           # 鋼筒與頂上的轉盤
    box(m, (2.2, 2.2, 2.3), (2.6, 0, 1.15), CON[1], kind=CN); box(m, (2.4, 2.4, .2), (2.6, 0, 2.4), CON[2], kind=CN)   # 操作室
    box(m, (.08, .8, 1.7), (3.72, 0, .85), rgb(0x3f4a44), kind=STL); box(m, (.9, .08, .5), (2.6, -1.12, 1.6), DARK, kind=0)
    rod(m, (1.5, 0, 2.3), (.5, 0, 3.4), .08, RUST, kind=STL, n=4)                                   # 往轉台的電纜管
    for k in range(6): box(m, (.5, .06, .06), (0, -.7, 2.9 + k * .45), STEEL, kind=STL)             # 檢修梯
    a = Model('radarstation_ant')
    tube(a, [(0, .55, 0), (0, .25, 0), (0, -.15, 0), (0, -.6, 0)], [.35, 1.3, 2.0, 2.35], GREY, n=14, kind=STL)   # 碟面（從背面的轂往前張開）
    tube(a, [(0, -.6, 0), (0, -.66, 0)], [2.35, 2.42], rgb(0x46545c), n=14, kind=STL)                # 碟緣
    tube(a, [(0, -.52, 0), (0, -.56, 0)], [1.9, 1.9], rgb(0x7f9096), n=14, kind=STL)                 # 碟面內側的淺色反射面
    for k in range(3):
        an = k * 2.094 + .5; rod(a, (math.cos(an) * 1.7, -.6, math.sin(an) * 1.7), (0, -1.9, 0), .04, STEEL, kind=STL, n=3)
    box(a, (.3, .3, .3), (0, -1.95, 0), RED, kind=3)                                                # 饋源
    box(a, (.5, .9, .5), (0, .9, 0), rgb(0x46545c), kind=STL)                                       # 背面的配重
    return m, a

h1, a1 = hq(); h2, a2 = radar()
export([hangar(), fuel(), h1, a1, h2, a2], 'buildings')
