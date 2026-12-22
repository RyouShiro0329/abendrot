# 鐵路、橋與後勤設施的模型（Blender 腳本）：鐵軌段、止衝擋、月台段、車站、貨棚、水塔、信號機、貨車廂兩種、
# 石拱橋的側牆段（含護欄）、堤道木欄、彈藥掩體、門柱、木箱堆。
# 用法：blender --background --python abendrot-godot/tools/blender/railway.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- railway
# 方向：沿線的東西（鐵軌、月台、車廂、橋的側牆、木欄）長邊沿 Blender 的 y（Godot 的 z）；建築的正面朝 Blender 的 +y（Godot 的 -z）。原點在地面中心。
# 造型原則（docs/ART_STYLE.md）：先顧大輪廓；遠看有效的才做。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

STEEL = rgb(0x4b4a46); RUST = rgb(0x6a4a38); WOOD = rgb(0x6b5540); WOOD_D = rgb(0x5d4a36); TIMBER = rgb(0x4a3a2a)
STONE = [rgb(c) for c in (0xb8ae98, 0xa99f88, 0xc2b8a0, 0xb0a48a)]; CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290)]
SLATE = rgb(0x5b5f66); TILE = rgb(0x8a5a44); DARK = rgb(0x2e2b28); RED = rgb(0x9a4f3d); WHITE = rgb(0xd8d2bd)
WAGON = [rgb(c) for c in (0x6a5a48, 0x5a5f52, 0x70503e)]; TARP = rgb(0x7a7a5a); TURF = rgb(0x6f7f42)
STL, WD, CN, CV = 2, 5, 6, 6

def gable(m, w, d, eave, ridge, col, over=.35, along='x', at=(0, 0)):
    hw, hd = w / 2 + over, d / 2 + over; ox, oy = at
    if along == 'x':
        vs = [V((ox - hw, oy - hd, eave)), V((ox + hw, oy - hd, eave)), V((ox + hw, oy + hd, eave)), V((ox - hw, oy + hd, eave)), V((ox - hw, oy, ridge)), V((ox + hw, oy, ridge))]
        fs = [[0, 1, 5], [0, 5, 4], [2, 3, 4], [2, 4, 5], [0, 4, 3], [1, 2, 5], [0, 3, 2], [0, 2, 1]]
    else:
        vs = [V((ox - hw, oy - hd, eave)), V((ox + hw, oy - hd, eave)), V((ox + hw, oy + hd, eave)), V((ox - hw, oy + hd, eave)), V((ox, oy - hd, ridge)), V((ox, oy + hd, ridge))]
        fs = [[1, 2, 5], [1, 5, 4], [3, 0, 4], [3, 4, 5], [0, 1, 4], [2, 3, 5], [0, 3, 2], [0, 2, 1]]
    m.add(vs, fs, [col] * 6, WD, smooth=False)

def rail_track(name):
    """鐵軌段：長 4 公尺，標準軌距（兩軌中心相距 1.5），六根枕木。道碴畫在地面上。"""
    m = Model(name)
    for k in range(6): box(m, (2.5, .24, .14), (0, -1.67 + k * .667, .07), WOOD_D if k % 2 else TIMBER, kind=WD)
    for sx in (-.75, .75): box(m, (.09, 4.0, .15), (sx, 0, .215), STEEL, kind=STL)
    return m

def buffer_stop(name):
    m = Model(name)
    for sx in (-.75, .75):
        box(m, (.2, .2, 1.3), (sx, 0, .65), TIMBER, kind=WD); rod(m, (sx, 0, 1.2), (sx, -1.6, .1), .08, RUST, kind=STL, n=4)
    box(m, (2.3, .28, .32), (0, .06, 1.1), RED, kind=WD); box(m, (.5, .3, .34), (0, .07, 1.1), WHITE, kind=WD)
    return m

def platform(name):
    """月台段：長 8、寬 3.4、高 0.9，鐵道那一側有淺色的月台邊石。"""
    m = Model(name)
    box(m, (3.4, 8.0, 1.0), (0, 0, .4), CON[1], kind=CN); box(m, (.5, 8.0, .12), (1.45, 0, .93), CON[2], kind=CN)
    return m

def station(name):
    m = Model(name); rnd = random.Random(4); w, d, H = 16.0, 6.5, 3.4
    box(m, (w, d, H + .4), (0, 0, H / 2 - .2), STONE[0], kind=WD); box(m, (w + .14, d + .14, .5), (0, 0, .15), mul(STONE[1], .82), kind=WD)
    gable(m, w, d, H, H + 2.6, TILE)
    box(m, (5.0, d + .3, 2.2), (0, 0, H + 1.0), STONE[2], kind=WD); gable(m, 5.0, d + .3, H + 2.1, H + 4.0, TILE, along='y')    # 中央的山牆
    for cx in (-5.5, 5.5): box(m, (.7, .7, 1.5), (cx, 0, H + 2.4), mul(STONE[0], .9), kind=WD)
    m.new_body(link=True)                                                                                                  # 雨棚接在牆上
    box(m, (w + 1.0, 2.6, .14), (0, d / 2 + 1.3, 2.9), SLATE, kind=WD)                                                        # 月台那一側的雨棚
    for x in (-7.5, -2.5, 2.5, 7.5): box(m, (.14, .14, 2.9), (x, d / 2 + 2.4, 1.45), STEEL, kind=STL)
    for k in range(6):
        x = -6.6 + k * 2.64
        if k in (2, 3): box(m, (1.1, .08, 2.1), (x, d / 2 + .02, 1.05), WOOD, kind=WD)
        else: box(m, (.9, .08, 1.2), (x, d / 2 + .02, 1.7), DARK, kind=0)
        box(m, (.9, .08, 1.2), (x, -d / 2 - .02, 1.7), DARK, kind=0)
    box(m, (2.6, .08, .5), (0, d / 2 + .05, 3.0), WHITE, kind=0); box(m, (.7, .1, .7), (0, d / 2 + .2, H + 2.4), WHITE, kind=0)   # 站名牌、山牆上的鐘
    return m

def goods_shed(name):
    m = Model(name); w, d, H = 9.0, 12.0, 3.6
    box(m, (w, d, 1.0), (0, 0, .4), CON[1], kind=CN)                                              # 墊高的卸貨平台
    m.links.add(m.body); m.new_body()                                                           # 平台是底座
    box(m, (w - .8, d - .8, H), (0, 0, .9 + H / 2), WOOD, kind=WD); gable(m, w - .8, d - .8, .9 + H, .9 + H + 2.2, SLATE, over=.9, along='y')
    for sx in (1, -1): box(m, (.1, 3.0, 2.8), (sx * (w / 2 - .38), 0, 2.3), TIMBER, kind=WD)      # 兩側的大拉門
    for y in (-4, 4): box(m, (.1, .9, .7), (w / 2 - .38, y, 3.4), DARK, kind=0)
    m.new_body()
    box(m, (1.6, 2.4, .9), (w / 2 + 1.0, -4.6, .3), CON[0], kind=CN, rot=(0, .32, 0))             # 斜坡道（貼著平台邊，不嵌進去）
    return m

def water_tower(name):
    m = Model(name)
    tube(m, [(0, 0, -.2), (0, 0, 3.0), (0, 0, 6.2)], [2.0, 1.8, 1.7], STONE[1], n=10, kind=WD)
    tube(m, [(0, 0, 6.2), (0, 0, 6.5), (0, 0, 9.3)], [2.0, 2.6, 2.6], rgb(0x55584f), n=12, kind=STL)
    tube(m, [(0, 0, 9.3), (0, 0, 9.6), (0, 0, 10.6)], [2.75, 2.3, .2], SLATE, n=12, kind=WD)
    box(m, (.9, .1, 1.9), (0, 1.98, .95), WOOD, kind=WD)
    rod(m, (1.6, 0, 6.6), (4.2, 0, 5.4), .13, STEEL, kind=STL, n=5); rod(m, (4.2, 0, 5.4), (4.2, 0, 4.3), .11, STEEL, kind=STL, n=5)   # 給機車加水的水鶴
    for k in range(3): box(m, (.06, .5, .06), (1.72, 0, 1.2 + k * 1.6), STEEL, kind=STL)
    return m

def signal(name):
    m = Model(name)
    tube(m, [(0, 0, -.3), (0, 0, 6.2)], [.12, .09], STEEL, n=5, kind=STL)
    box(m, (1.5, .06, .28), (.62, .08, 5.8), RED, rot=(0, -.5, 0), kind=0); box(m, (.3, .07, .3), (1.1, .09, 6.06), WHITE, rot=(0, -.5, 0), kind=0)
    box(m, (.5, .3, .9), (0, .2, .5), rgb(0x3f4a44), kind=STL)
    return m

def wheels(m, L):
    for y in (-L / 2 + 1.2, L / 2 - 1.2):
        for sx in (-.75, .75): tube(m, [(sx - .07, y, .46), (sx + .07, y, .46)], [.46, .46], STEEL, n=8, kind=STL)
        box(m, (1.7, .12, .12), (0, y, .46), STEEL, kind=STL)
    box(m, (2.3, L, .22), (0, 0, .98), TIMBER, kind=WD)                                           # 底架
    for sy in (-1, 1): box(m, (1.9, .14, .18), (0, sy * (L / 2 + .05), .9), STEEL, kind=STL)      # 緩衝梁

def wagon_box(name, seed):
    rnd = random.Random(seed); m = Model(name); L = 7.6; col = WAGON[rnd.randrange(3)]
    wheels(m, L)
    m.links.add(m.body); m.new_body()                                                           # 輪子與底架是底座
    box(m, (2.6, L - .2, 2.2), (0, 0, 2.2), col, kind=WD)
    vs = [V((sx * 1.36, sy * (L / 2), 3.3)) for sy in (-1, 1) for sx in (-1, 1)] + [V((0, sy * (L / 2), 3.62)) for sy in (-1, 1)]   # 弧頂（兩片斜面）
    m.add(vs, [[0, 4, 5], [0, 5, 2], [1, 3, 5], [1, 5, 4], [0, 1, 4], [3, 2, 5], [0, 2, 3], [0, 3, 1]], [mul(col, .75)] * 6, WD, smooth=False)
    for sx in (1, -1): box(m, (.08, 1.7, 2.0), (sx * 1.32, 0, 2.15), mul(col, .8), kind=WD)       # 拉門
    for sx in (1, -1): box(m, (.06, .5, .3), (sx * 1.33, 2.6, 2.9), DARK, kind=0)
    return m

def wagon_flat(name, seed):
    rnd = random.Random(seed); m = Model(name); L = 7.6
    wheels(m, L)
    box(m, (2.6, L, .16), (0, 0, 1.17), WOOD, kind=WD)
    m.links.add(m.body); m.new_body()                                                           # 底架與平板是底座
    for sx in (-1.24, 1.24):
        for y in (-3, -1, 1, 3): box(m, (.1, .1, .8), (sx, y, 1.6), TIMBER, kind=WD)
    box(m, (2.1, 2.6, 1.3), (0, -1.9, 1.9), TARP, kind=CV, taper=.86)                              # 帆布蓋著的貨
    m.new_body()
    for k in range(3): box(m, (.9, .9, .8), ((k - 1) * .95, 1.6 + (k % 2) * .9, 1.65), WOOD if k != 1 else WOOD_D, kind=WD, rot=(0, 0, rnd.random() * .3))
    return m

def crates(name, seed):
    """木箱堆：幾個木箱與兩個油桶。每個都是獨立的物體，擺的時候互相不能穿過（位置用試的，會碰到已經擺好的就換一個）。"""
    rnd = random.Random(seed); m = Model(name); placed = []
    def put(sx, sy, sz, z0):
        for _ in range(60):
            x, y = (rnd.random() - .5) * 3.4, (rnd.random() - .5) * 2.8; r = math.hypot(sx, sy) / 2 + .06
            if all(math.hypot(x - px, y - py) > r + pr for px, py, pr, pz in placed if abs(pz - z0) < .5):
                placed.append((x, y, r, z0)); return x, y
        return None
    for k in range(5):
        s_ = .8 + rnd.random() * .4; d_ = s_ * (1 + rnd.random() * .5); pos = put(s_, d_, s_ * .8, 0)
        if pos:
            m.new_body(); box(m, (s_, d_, s_ * .8), (pos[0], pos[1], s_ * .4), WOOD if k % 2 else WOOD_D, kind=WD, rot=(0, 0, rnd.random() * 1.5))
    for col in (rgb(0x4d5a4a), rgb(0x5a4a3a)):
        pos = put(.8, .8, 1.1, 0)
        if pos: m.new_body(); tube(m, [(pos[0], pos[1], 0), (pos[0], pos[1], 1.1)], [.36, .36], col, n=8, kind=STL)
    return m

def bridge_side(name, seed):
    """石拱橋的側牆段：長 6 公尺。原點在橋面邊緣的高度；護欄往上 1 公尺，拱肩牆往下 3 公尺到水裡，牆面上一個拱洞（深色）與拱石。
    朝外的那一面是 Blender 的 +x。一段接一段排在橋面兩側，段與段之間有一根墩柱。"""
    rnd = random.Random(seed); m = Model(name); L = 6.0
    box(m, (.6, L, 3.2), (0, 0, -1.4), STONE[1], kind=WD)                                         # 拱肩牆
    box(m, (.5, L, 1.0), (0, 0, .5), STONE[0], kind=WD); box(m, (.7, L, .16), (0, 0, 1.06), mul(STONE[2], .9), kind=WD)   # 護欄與壓頂
    box(m, (.8, L, .18), (0, 0, .02), mul(STONE[1], .82), kind=WD)                                # 橋面高度的腰線
    n = 9; R = 2.25; cz = -2.9                                                                    # 拱洞：半圓形的深色面，貼在牆外一點
    vs = [V((.32, 0, cz))] + [V((.32, math.cos(math.pi * k / n) * R, cz + math.sin(math.pi * k / n) * R)) for k in range(n + 1)]
    m.add(vs, [[0, k + 2, k + 1] for k in range(n)], [DARK] * len(vs), 0, smooth=False)
    for k in range(n):                                                                            # 拱石
        a = math.pi * (k + .5) / n
        box(m, (.12, .62, .34), (.34, math.cos(a) * (R + .17), cz + math.sin(a) * (R + .17)), STONE[(k + rnd.randrange(2)) % 4], rot=(a - math.pi / 2, 0, 0), kind=WD)
    for sy in (-1, 1): box(m, (.95, .9, 4.6), (.1, sy * L / 2, -.9), STONE[3], kind=WD, taper=.86)  # 墩柱
    return m

def causeway_rail(name):
    """堤道的木欄段：長 6 公尺，兩根木樁一道橫木。"""
    m = Model(name)
    for y in (-2.7, 2.7): tube(m, [(0, y, -.6), (0, y, 1.0)], [.11, .09], WOOD_D, n=5)
    box(m, (.08, 6.0, .12), (0, 0, .8), WOOD, kind=WD); box(m, (.08, 6.0, .1), (0, 0, .45), WOOD, kind=WD)
    return m

def ammo_bunker(name, seed):
    """彈藥掩體：混凝土正面牆與鋼門，後面整個蓋土長草（從空中看不出來），頂上一根通風管。正面朝 Blender 的 +y。"""
    rnd = random.Random(seed); m = Model(name)
    box(m, (6.4, .7, 3.0), (0, 2.6, 1.3), CON[0], kind=CN); box(m, (6.8, .9, .3), (0, 2.6, 2.9), CON[2], kind=CN)
    box(m, (2.0, .12, 2.1), (0, 3.0, 1.05), rgb(0x3f4a44), kind=STL); box(m, (.1, .14, 2.1), (0, 3.02, 1.05), DARK, kind=STL)
    for sx in (-1, 1): box(m, (.7, 2.6, 2.2), (sx * 3.4, 3.6, .9), CON[1], kind=CN, rot=(0, 0, sx * .5))   # 門口兩側的翼牆
    m.new_body(link=True)                                                                      # 覆土本來就蓋在掩體上
    clump(m, (0, -1.0, .4), 3.7, [TURF, mul(TURF, .9), mul(TURF, 1.08)], rnd, sub=2, sc=(1.05, 1.25, .78), lump=.16)   # 覆土
    tube(m, [(1.2, -1.2, 2.6), (1.2, -1.2, 3.9)], [.14, .14], STEEL, n=5, kind=STL); tube(m, [(1.2, -1.2, 3.9), (1.2, -1.2, 4.05)], [.26, .26], STEEL, n=6, kind=STL)
    return m

def gate_pillar(name):
    m = Model(name)
    box(m, (.9, .9, 2.6), (0, 0, 1.1), STONE[2], kind=WD); box(m, (1.15, 1.15, .22), (0, 0, 2.5), mul(STONE[0], .85), kind=WD); box(m, (.5, .5, .5), (0, 0, 2.86), STONE[1], kind=WD, taper=.3)
    return m

export([rail_track('rail_track'), buffer_stop('buffer_stop'), platform('platform'), station('station'), goods_shed('goods_shed'), water_tower('water_tower'), signal('signal'),
        wagon_box('wagon_box_a', 2), wagon_box('wagon_box_b', 9), wagon_flat('wagon_flat', 5), crates('crates_a', 3), crates('crates_b', 8),
        bridge_side('bridge_side_a', 1), bridge_side('bridge_side_b', 6), causeway_rail('causeway_rail'), ammo_bunker('ammo_bunker_a', 4), ammo_bunker('ammo_bunker_b', 11), gate_pillar('gate_pillar')], 'railway')
