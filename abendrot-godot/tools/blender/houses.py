# 民房與地標建築的模型（Blender 腳本）：農舍、兩層樓房、長屋、穀倉、廢墟別墅、教堂（含鐘樓）、風車、石牆段。
# 用法：blender --background --python abendrot-godot/tools/blender/houses.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- houses
# 風格：諾曼第鄉間的石造房屋，石牆、石板或紅瓦斜屋頂、煙囪、深色門窗。正面（門）朝 Blender 的 +y（Godot 的 -z）。原點在地面中心。
# 造型原則（docs/ART_STYLE.md）：先顧大輪廓（屋頂線、煙囪、鐘樓），窗戶只做遠看看得出來的深色方塊。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

STONE = [rgb(c) for c in (0xb8ae98, 0xa99f88, 0xc2b8a0, 0xb0a48a)]
SLATE = [rgb(c) for c in (0x5b5f66, 0x50545b, 0x666a70)]; TILE = [rgb(c) for c in (0x8a5a44, 0x7d4f3c)]
WOOD = rgb(0x6b5540); DARK = rgb(0x2e2b28); SHUT = [rgb(c) for c in (0x55693a, 0x6c7f86, 0x8a5a44)]; TIMBER = rgb(0x5d4a36)
WALL, ROOF, GLASS = 5, 5, 0

def gable(m, w, d, eave, ridge, col, over=.35, along='x'):
    """斜屋頂（兩面坡）：w、d 是房子的寬深，eave 屋簷高，ridge 屋脊高；along＝屋脊沿哪個軸。山牆的三角形一起做。"""
    hw, hd = w / 2 + over, d / 2 + over
    if along == 'x':
        vs = [V((-hw, -hd, eave)), V((hw, -hd, eave)), V((hw, hd, eave)), V((-hw, hd, eave)), V((-hw, 0, ridge)), V((hw, 0, ridge))]
        fs = [[0, 1, 5], [0, 5, 4], [2, 3, 4], [2, 4, 5], [0, 4, 3], [1, 2, 5], [0, 3, 2], [0, 2, 1]]   # 最後兩片是底面：屋頂要是封閉的
    else:
        vs = [V((-hw, -hd, eave)), V((hw, -hd, eave)), V((hw, hd, eave)), V((-hw, hd, eave)), V((0, -hd, ridge)), V((0, hd, ridge))]
        fs = [[1, 2, 5], [1, 5, 4], [3, 0, 4], [3, 4, 5], [0, 1, 4], [2, 3, 5], [0, 3, 2], [0, 2, 1]]
    m.add(vs, fs, [col] * 6, ROOF, smooth=False)

def openings(m, w, d, floors, rnd, shut, door=True):
    """門窗：貼在牆外的深色薄方塊，窗邊一片百葉。"""
    for f in range(floors):
        z = 1.5 + f * 2.7; n = max(2, int(w // 2.6))
        for k in range(n):
            x = -w / 2 + (k + .5) * w / n
            for sy in (1, -1):
                if door and sy == 1 and f == 0 and k == n // 2:
                    box(m, (1.0, .08, 2.0), (x, sy * (d / 2 + .02), 1.0), WOOD, kind=WALL); continue
                box(m, (.8, .08, 1.1), (x, sy * (d / 2 + .02), z), DARK, kind=GLASS)
                if rnd.random() < .7: box(m, (.3, .07, 1.1), (x + .56, sy * (d / 2 + .05), z), shut, kind=WALL)
        for sx in (1, -1):
            if rnd.random() < .6: box(m, (.08, .8, 1.1), (sx * (w / 2 + .02), 0, z), DARK, kind=GLASS)

def house(name, w, d, floors, seed, roof='slate', along='x'):
    rnd = random.Random(seed); m = Model(name); st = STONE[rnd.randrange(4)]; rf = (SLATE if roof == 'slate' else TILE)[rnd.randrange(2)]
    H = floors * 2.7 + .4
    box(m, (w, d, H + .4), (0, 0, H / 2 - .2), st, kind=WALL)
    box(m, (w + .14, d + .14, .5), (0, 0, .15), mul(st, .82), kind=WALL)                      # 牆基
    span = d if along == 'x' else w
    gable(m, w, d, H, H + span * .42, rf, along=along)
    cx = (rnd.random() - .5) * w * .5
    box(m, (.7, .7, 1.6), ((cx, 0, H + span * .42 - .1) if along == 'x' else (0, cx, H + span * .42 - .1)), mul(st, .9), kind=WALL)   # 煙囪
    openings(m, w, d, floors, rnd, SHUT[rnd.randrange(3)])
    return m

def barn(name, seed):
    rnd = random.Random(seed); m = Model(name); w, d, H = 9.0, 14.0, 4.2
    box(m, (w, d, H + .4), (0, 0, H / 2 - .2), STONE[1], kind=WALL)
    gable(m, w, d, H, H + w * .5, TILE[rnd.randrange(2)], along='y')
    box(m, (3.4, .1, 3.4), (0, d / 2 + .03, 1.7), TIMBER, kind=WALL)                           # 大門
    box(m, (1.2, .1, 1.0), (0, d / 2 + .03, H + 1.6), DARK, kind=GLASS)                       # 山牆上的草料口
    for y in (-4, 0, 4): box(m, (.1, .7, .7), (w / 2 + .03, y, 2.6), DARK, kind=GLASS)
    return m

def ruin(name, seed):
    """炸毀的海濱別墅：沒有屋頂，牆頂高低不齊，一角塌掉。"""
    rnd = random.Random(seed); m = Model(name); w, d = 8.0, 9.0; st = STONE[rnd.randrange(4)]
    for k, (sx, sy, L, ax) in enumerate(((0, 1, w, 'x'), (0, -1, w, 'x'), (1, 0, d, 'y'), (-1, 0, d, 'y'))):
        n = 4
        for i in range(n):
            if k == 1 and i >= 2 and rnd.random() < .8: continue                               # 塌掉的一角
            hh = 2.2 + rnd.random() * 3.6; t = -L / 2 + (i + .5) * L / n
            at = (t, sy * d / 2, hh / 2 - .2) if ax == 'x' else (sx * w / 2, t, hh / 2 - .2)
            box(m, (L / n + .02, .5, hh) if ax == 'x' else (.5, L / n + .02, hh), at, mul(st, .85 + rnd.random() * .2), kind=WALL)
    m.new_body(link=True)                                                                      # 瓦礫與掉下來的梁是散落物，本來就疊在一起
    for i in range(7):                                                                         # 瓦礫
        box(m, (.6 + rnd.random() * .8, .5 + rnd.random() * .7, .3 + rnd.random() * .5), ((rnd.random() - .5) * w * 1.2, -d / 2 - rnd.random() * 2.2, .1), mul(st, .8), rot=(rnd.random(), rnd.random(), rnd.random() * 3), kind=WALL)
    box(m, (2.6, .3, .22), (-1, 0, .4), TIMBER, rot=(.2, .1, .6), kind=WALL); box(m, (3.0, .3, .22), (1.4, 1, 1.0), TIMBER, rot=(.5, 0, -.4), kind=WALL)   # 掉下來的梁
    return m

def church(name):
    m = Model(name); rnd = random.Random(3); st = STONE[2]
    w, d, H = 8.0, 17.0, 6.5
    box(m, (w, d, H + .4), (0, -2, H / 2 - .2), st, kind=WALL); gable(m, w, d, H, H + 4.2, SLATE[0], along='y'); m.parts[-1] = ([v + V((0, -2, 0)) for v in m.parts[-1][0]],) + m.parts[-1][1:]
    for y in (-8, -4.5, -1, 2.5):
        for sx in (1, -1): box(m, (.08, .9, 2.6), (sx * (w / 2 + .02), y, 3.6), DARK, kind=GLASS)
    m.new_body()
    T = 5.0; TH = 15.0; TY = d / 2 - 2 + .36 + T / 2 + .06        # TY＝鐘樓中心：剛好貼在中殿山牆（含屋簷）外面
    #                                                                          # 鐘樓在正面（和中殿是兩個量體，貼著不嵌進去）
    box(m, (T, T, TH), (0, TY, TH / 2 - .2), mul(st, .95), kind=WALL)
    box(m, (T + .5, T + .5, .5), (0, TY, TH - 3.2), mul(st, .8), kind=WALL)
    for a in range(4):                                                                          # 鐘室的開口
        ang = a * math.pi / 2; ox, oy = math.sin(ang) * (T / 2 + .02), math.cos(ang) * (T / 2 + .02)
        box(m, (1.2, .08, 1.9) if a % 2 == 0 else (.08, 1.2, 1.9), (ox, TY + oy, TH - 1.7), DARK, kind=GLASS)
    box(m, (T + .3, T + .3, 5.5), (0, TY, TH + 2.55), SLATE[1], kind=ROOF, taper=.06)   # 尖頂
    box(m, (1.6, .1, 2.8), (0, TY + T / 2 + .03, 1.4), WOOD, kind=WALL)
    return m

def windmill(name):
    m = Model(name); st = STONE[0]
    tube(m, [(0, 0, -.2), (0, 0, 4.5), (0, 0, 9.0)], [3.4, 2.9, 2.4], st, n=10, kind=WALL)      # 圓錐石塔
    tube(m, [(0, 0, 9.0), (0, 0, 10.2), (0, 0, 11.6)], [2.7, 2.2, .3], TIMBER, n=10, kind=WALL)  # 木造風車帽
    box(m, (1.0, .1, 2.0), (0, 3.38, 1.0), WOOD, kind=WALL)
    box(m, (.8, .1, 1.0), (0, 2.95, 5.2), DARK, kind=GLASS)
    m.new_body(link=True)                                                                      # 風車翼連在轉軸上
    hub = V((0, 2.9, 9.6)); rod(m, (0, 1.6, 9.6), hub, .22, TIMBER, n=6)
    for k in range(4):                                                                          # 四片風車翼（骨架，有一片斷掉）
        a = k * math.pi / 2 + .35; L = 7.2 if k != 2 else 3.4
        tip = hub + V((math.cos(a) * L, 0, math.sin(a) * L)); rod(m, hub, tip, .1, TIMBER, n=4)
        for t in (.35, .6, .85):
            if L * t > 3.2 and k == 2: break
            c = hub + V((math.cos(a) * L * t, 0, math.sin(a) * L * t)); n_ = V((-math.sin(a), 0, math.cos(a))) * .8
            rod(m, c, c + n_, .05, WOOD, n=3)
        if k != 2: box(m, (L * .55, .04, .78), tuple(hub + V((math.cos(a) * L * .62, 0, math.sin(a) * L * .62)) + V((-math.sin(a), 0, math.cos(a))) * .4), rgb(0xc8c0a8), rot=(0, -a, 0), kind=6)
    return m

def stone_wall(name, seed):
    """石牆段：長 4、高 1.3、厚 0.5，兩端平，可以一段接一段（農莊院子、墓園）。"""
    rnd = random.Random(seed); m = Model(name)
    for i in range(4):
        box(m, (1.02, .5, 1.15 + rnd.random() * .25), (-1.5 + i, 0, .5), STONE[rnd.randrange(4)], kind=WALL)
    box(m, (4.0, .62, .14), (0, 0, 1.28), mul(STONE[1], .85), kind=WALL)
    return m

export([house('cottage_a', 7, 6, 1, 1), house('cottage_b', 8, 6, 1, 4, roof='tile'), house('house_a', 8, 9, 2, 2, along='y'), house('house_b', 10, 7, 2, 7, roof='tile'),
        house('longhouse', 15, 6.5, 1, 9), barn('barn', 5), ruin('ruin_a', 3), ruin('ruin_b', 8), church('church'), windmill('windmill'), stone_wall('stone_wall_a', 1), stone_wall('stone_wall_b', 6)], 'houses')
