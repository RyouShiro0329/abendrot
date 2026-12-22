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

def hangar():
    """拱頂機庫：寬 18、深 21、頂高 7.6。波浪鐵皮的拱頂漆成迷彩，正面兩扇推拉大門半開（看得到裡面是暗的），側面一間平頂的工作間。"""
    m = Model('flugzeughalle_hull'); rnd = random.Random(7); W, L, EAVE, RISE, n = 18.0, 21.0, 2.0, 5.6, 12
    box(m, (W + .8, L + .8, .5), (0, 0, .0), CON[1], kind=CN)                                     # 地坪
    m.links.add(m.body); m.new_body()                                                          # 地坪是底座：上面的東西本來就壓在它上面，不算穿過
    vs = []; cols = []; fs = []
    for ky, y in enumerate((-L / 2, L / 2)):
        for k in range(n + 1):
            a = math.pi * k / n; vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(CAMO[(k * 2 // 3 + (0 if k < n / 2 else 1)) % 3])
    for k in range(n): fs += [[k, n + 1 + k, k + 1], [k + 1, n + 1 + k, n + 2 + k]]                # 拱頂
    for ky in (0, 1):                                                                             # 兩端的弧形山牆（扇形）
        c = len(vs); vs.append(V((0, (-L / 2, L / 2)[ky], EAVE))); cols.append(CON[0])
        for k in range(n): fs.append([c, ky * (n + 1) + k, ky * (n + 1) + k + 1] if ky == 0 else [c, ky * (n + 1) + k + 1, ky * (n + 1) + k])
    c0, c1 = 2 * n + 2, 2 * n + 3                                                                 # 底面（封閉）：用到兩端山牆的中心點，邊才接得起來
    fs += [[0, c0, c1], [0, c1, n + 1], [c0, n, 2 * n + 1], [c0, 2 * n + 1, c1]]
    m.add(vs, fs, cols, CV, smooth=False)
    for sx in (-1, 1): box(m, (.5, L, EAVE + .3), (sx * (W / 2 - .1), 0, EAVE / 2), CON[0], kind=CN)   # 兩側的矮牆
    box(m, (11.0, .1, 4.6), (0, -L / 2 - .03, 2.3), DARK, kind=0)                                 # 門洞（暗的）
    for sx in (-1, 1): box(m, (3.6, .3, 4.7), (sx * 5.2, -L / 2 - .2, 2.35), rgb(0x55584f), kind=STL)   # 推拉門，往兩邊推開一半
    box(m, (W - 2, .3, .35), (0, -L / 2 - .2, 4.85), STEEL, kind=STL)                              # 門軌
    for y in (-6, 0, 6): box(m, (1.3, 1.6, .7), (0, y, EAVE + RISE + .2), rgb(0x55584f), kind=STL)  # 屋脊的通風器
    m.new_body()
    box(m, (3.4, 9.0, 3.2), (W / 2 + 1.95, 3.0, 1.6), CON[2], kind=CN); box(m, (3.7, 9.3, .2), (W / 2 + 1.95, 3.0, 3.3), SLATE, kind=WD)   # 工作間（貼著機庫的矮牆，不嵌進去）
    for y in (0.5, 3.0, 5.5): box(m, (.08, 1.2, 1.0), (W / 2 + 3.67, y, 1.9), GLASS, kind=0)
    tube(m, [(W / 2 + 2.6, 6.6, 3.2), (W / 2 + 2.6, 6.6, 6.4)], [.28, .24], RUST, n=6, kind=STL)    # 煙囪
    return m

def fuel():
    """油庫：兩座橫臥的油槽架在混凝土鞍座上，三面圍著防爆土牆，前面是泵房與管線。油槽、泵房、防爆牆是各自分開的物體，彼此留間隔。"""
    m = Model('treibstofflager_hull'); rnd = random.Random(3)
    box(m, (8.6, 8.0, .3), (.9, -.4, .05), CON[1], kind=CN)
    m.links.add(m.body)                                                                        # 地坪是底座
    for i, x in enumerate((-.9, 2.5)):
        m.new_body()
        tube(m, [(x, -2.4, 1.75), (x, -2.1, 1.75), (x, 2.3, 1.75), (x, 2.6, 1.75)], [.7, 1.25, 1.25, .7], TANK[i], n=10, kind=STL)
        for y in (-1.4, 1.6): box(m, (2.2, .5, 1.1), (x, y, .55), CON[0], kind=CN)
        tube(m, [(x, 0, 2.9), (x, 0, 3.3)], [.3, .3], STEEL, n=6, kind=STL)                       # 人孔
    m.new_body()
    box(m, (.6, 6.4, 2.1), (-3.1, 0, 1.0), SAND[0], kind=CN, taper=.7)                             # 防爆牆：後、左、右三面（正面開口）
    box(m, (.6, 6.4, 2.1), (4.9, 0, 1.0), SAND[1], kind=CN, taper=.7)
    box(m, (8.6, .6, 2.1), (.9, 3.4, 1.0), SAND[0], kind=CN, taper=.85)
    m.new_body()
    box(m, (1.5, 1.1, 1.7), (.8, -3.65, .85), CON[2], kind=CN); box(m, (1.7, 1.3, .14), (.8, -3.65, 1.75), SLATE, kind=WD)   # 泵房（在兩座油槽的正前方，不貼著油槽）
    m.new_body(link=True)
    rod(m, (-.9, -2.75, 1.1), (.0, -3.6, 1.1), .09, RUST, kind=STL, n=5); rod(m, (2.5, -2.75, 1.1), (1.6, -3.6, 1.1), .09, RUST, kind=STL, n=5)   # 油槽到泵房的管線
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
