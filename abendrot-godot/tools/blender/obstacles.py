# 灘頭與谷口的障礙物模型（Blender 腳本）：比利時門、木樁（有無地雷）、斜坡障礙、捷克刺蝟、反戰車牆段、龍牙、鐵絲網段、雷區告示。
# 用法：blender --background --python abendrot-godot/tools/blender/obstacles.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- obstacles
# 尺寸照舊版 l1n.js 的考據（比利時門寬 3.2 高 3、木樁長 2.8 朝海斜、斜坡障礙長約 4、刺蝟每根 2.6）。朝海的方向是 Blender 的 +y（Godot 的 -z）。
# 造型原則（docs/ART_STYLE.md）：遠看有效的才做；螺栓、細鐵絲點到為止。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

STEEL = rgb(0x4b4a46); RUST = rgb(0x6a4a38); WOOD = rgb(0x6b5540); WOOD_D = rgb(0x5d4a36); MINE = rgb(0x4b4d50)
CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290)]; SIGN = rgb(0xd8c24a)
STL, WD, CN = 2, 5, 6             # 材質種類：鋼、木、混凝土

def belgian_gate(name):
    m = Model(name)
    for sx in (-1.5, 1.5):
        box(m, (.18, .18, 3.0), (sx, 0, 1.5), STEEL, kind=STL)                                   # 立柱
        rod(m, (sx, 0, 2.9), (sx, -2.6, 0), .08, RUST, kind=STL, n=4)                             # 背後的斜撐（朝陸地）
        box(m, (.22, 2.9, .14), (sx, -1.3, .07), STEEL, kind=STL)                                 # 底梁
    for z in (2.9, 1.5, .25):
        box(m, (3.2, .16, .16), (0, 0, z), STEEL if z > 1 else RUST, kind=STL)                    # 橫梁
    rod(m, (-1.5, 0, .25), (1.5, 0, 2.85), .06, RUST, kind=STL, n=4); rod(m, (1.5, 0, .25), (-1.5, 0, 2.85), .06, RUST, kind=STL, n=4)
    for x in (-.75, 0, .75): box(m, (.1, .1, 2.6), (x, .02, 1.55), STEEL, kind=STL)               # 柵條
    return m

def stake(name, mine):
    m = Model(name)
    tube(m, [(0, -.1, -.5), (0, .55, 1.0), (0, 1.4, 2.4)], [.17, .15, .12], WOOD, n=6)            # 朝海斜的木樁（埋進沙裡半公尺）
    if mine: tube(m, [(0, 1.36, 2.42), (0, 1.46, 2.56)], [.33, .33], MINE, n=8, kind=STL)        # 樁頂的地雷
    return m

def ramp(name):
    m = Model(name)
    tube(m, [(0, -3.3, -.2), (0, 0, 2.6)], [.17, .15], WOOD, n=6)                                 # 長斜木：從陸側的地面斜上去，尖端朝海
    tube(m, [(0, 0, -.4), (0, .2, 2.5)], [.15, .14], WOOD_D, n=6)                                  # 前支柱
    rod(m, (-.6, -1.3, -.2), (0, -1.1, 1.55), .08, WOOD_D, n=4); rod(m, (.6, -1.3, -.2), (0, -1.1, 1.55), .08, WOOD_D, n=4)   # 兩根側撐
    tube(m, [(0, -.02, 2.68), (0, .08, 2.82)], [.3, .3], MINE, n=8, kind=STL)                      # 頂端的地雷
    return m

def hedgehog(name, seed):
    m = Model(name); rnd = random.Random(seed)
    for rx, rz in ((.62, 0), (.62, 2.09), (.62, 4.19)):
        box(m, (.2, .2, 2.6), (0, 0, .92), STEEL if rnd.random() < .6 else RUST, rot=(rx, 0, rz), kind=STL)
    box(m, (.34, .34, .05), (0, 0, .92), RUST, rot=(.3, .3, 0), kind=STL)                          # 中央的接合板
    return m

def at_wall(name, seed):
    """反戰車牆段：長 4、高 2.6、底厚 1.4 頂厚 0.9，朝海那面直、朝陸那面斜。兩端是平的，可以一段接一段。"""
    m = Model(name); rnd = random.Random(seed)
    L, H = 4.0, 2.6
    prof = [(.55, -.3), (.55, H), (-.35, H), (-.85, -.3)]                                           # 斷面（y, z）：+y 是朝海
    vs = []; cols = []; fs = []
    for k, x in enumerate((-L / 2, L / 2)):
        for (y, z) in prof: vs.append(V((x, y, z))); cols.append(CON[(k + rnd.randrange(3)) % 3])
    for j in range(4):
        a, b = j, (j + 1) % 4; fs += [[a, b, b + 4], [a, b + 4, a + 4]]
    fs += [[0, 3, 2], [0, 2, 1], [4, 5, 6], [4, 6, 7]]
    m.add(vs, fs, cols, CN, smooth=False)
    box(m, (L * .96, .5, .18), (0, .12, H + .06), CON[2], kind=CN)                                  # 牆帽
    for x in (-1.2, .9): box(m, (.08, 1.42, .5), (x, -.14, .1), mul(CON[1], .8), kind=CN)          # 底部的伸縮縫
    return m

def dragon_tooth(name):
    m = Model(name)
    box(m, (1.5, 1.5, .4), (0, 0, .0), CON[1], kind=CN)
    box(m, (1.1, 1.1, 1.3), (0, 0, .85), CON[0], kind=CN, taper=.42)
    return m

def wire(name, seed):
    """鐵絲網段：長 6，三根角鐵樁、前後兩道斜拉的網。鐵絲在遊戲的解析度下只看得到一點，所以用幾條細桿帶過。"""
    m = Model(name); rnd = random.Random(seed)
    for x in (-3, 0, 3):
        box(m, (.07, .07, 1.5), (x, 0, .7), RUST, rot=((rnd.random() - .5) * .12, 0, 0), kind=STL)
        for sy in (-1, 1): box(m, (.06, .06, .5), (x, sy * 1.1, .15), RUST, kind=STL)
    for z, y in ((1.35, 0), (.9, 0), (.45, 0)):
        rod(m, (-3, y, z), (3, y, z + (rnd.random() - .5) * .1), .022, STEEL, kind=STL, n=3)
    for sy in (-1, 1):
        for x0 in (-3, 0):
            rod(m, (x0, 0, 1.35), (x0 + 3, sy * 1.1, .35), .02, STEEL, kind=STL, n=3); rod(m, (x0, sy * 1.1, .35), (x0 + 3, 0, 1.35), .02, STEEL, kind=STL, n=3)
        rod(m, (-3, sy * 1.1, .35), (3, sy * 1.1, .35), .022, STEEL, kind=STL, n=3)
    return m

def mine_sign(name):
    m = Model(name)
    tube(m, [(0, 0, -.2), (0, 0, 1.5)], [.05, .045], WOOD, n=4)
    box(m, (.62, .04, .44), (0, .04, 1.32), SIGN, kind=0)
    box(m, (.5, .05, .08), (0, .05, 1.32), rgb(0x3a3833), kind=0)
    return m

export([belgian_gate('belgian_gate'), stake('stake', False), stake('stake_mine', True), ramp('ramp'), hedgehog('hedgehog_a', 1), hedgehog('hedgehog_b', 5),
        at_wall('at_wall_a', 2), at_wall('at_wall_b', 7), dragon_tooth('dragon_tooth'), wire('wire_a', 3), wire('wire_b', 8), mine_sign('mine_sign')], 'obstacles')
