# 指揮所莊園的模型（Blender 腳本）：軍官座車、卡車、噴水池。
# 用法：blender --background --python abendrot-godot/tools/blender/manor.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- manor
# 方向：車頭朝 Blender 的 +y（Godot 的 -z）。原點在地面中心。
# 造型原則（docs/ART_STYLE.md）：先顧大輪廓；遠看有效的才做。車身、輪子、帆布篷是各自分開的物體，互不穿過（kit 的模型檢查會抓）。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

STL, WD, CN, CV = 2, 5, 6, 6          # 材質種類（同 railway.py）
GREY = rgb(0x5a5f58); GREY_D = rgb(0x474b46); SAND = rgb(0x8f8566); TYRE = rgb(0x26241f); TARP = rgb(0x6f7052); GLASS = rgb(0x2a3338); DARK = rgb(0x2e2b28)
STONE = [rgb(c) for c in (0xb8ae98, 0xa99f88, 0xc2b8a0)]; WATER = rgb(0x5a7f8a); WOOD = rgb(0x6b5540)

def wheel(m, x, y, r, w):
    """輪子：軸沿 x。x 是輪子中心（已經在車身外側），不會嵌進車身。"""
    tube(m, [(x - w / 2, y, r), (x + w / 2, y, r)], [r, r], TYRE, n=8, kind=STL)

def staff_car(name, col):
    """軍官座車（四門敞篷的輕型越野車）：方盒車身、平引擎蓋上放備胎、摺起來的帆布篷。長 3.8、寬 1.6。"""
    m = Model(name); W = 1.3; L = 3.7
    box(m, (W, L, .62), (0, 0, .71), col, kind=STL)                                                # 車身下半（離地 0.4）
    box(m, (W - .1, 1.15, .22), (0, 1.25, 1.13), mul(col, .92), kind=STL, taper=.9)                # 引擎蓋（前斜）
    box(m, (W - .16, .06, .5), (0, .62, 1.27), GLASS, kind=0, rot=(-.25, 0, 0))                    # 擋風玻璃
    box(m, (W - .2, .5, .3), (0, -1.5, 1.17), TARP, kind=CV)                                       # 摺起來的篷
    for y in (.1, -.75): box(m, (W - .3, .12, .42), (0, y, 1.23), DARK, kind=CV)                   # 前後座椅背
    tube(m, [(0, 1.25, 1.25), (0, 1.25, 1.43)], [.33, .33], TYRE, n=8, kind=STL)                   # 引擎蓋上的備胎
    for sx in (-1, 1):
        for y in (1.2, -1.2):
            m.new_body(); wheel(m, sx * (W / 2 + .13), y, .36, .2)
    return m

def truck(name, col, seed):
    """三噸卡車：駕駛艙、長引擎蓋、帆布篷貨斗。長 6.0、寬 2.2。"""
    rnd = random.Random(seed); m = Model(name); W = 2.0
    box(m, (W - .5, 5.8, .22), (0, 0, .78), GREY_D, kind=STL)                                      # 大梁
    box(m, (1.25, 1.5, .8), (0, 2.1, 1.29), col, kind=STL, taper=.86)                              # 引擎蓋
    box(m, (W - .1, 1.2, 1.5), (0, .75, 1.64), col, kind=STL)                                      # 駕駛艙
    box(m, (W - .4, .05, .5), (0, 1.37, 2.0), GLASS, kind=0)
    for sx in (-1, 1): box(m, (.05, .6, .45), (sx * (W / 2 - .04), .85, 2.0), GLASS, kind=0)
    box(m, (W, 3.4, .7), (0, -1.6, 1.24), WOOD, kind=WD)                                           # 貨斗
    box(m, (W + .04, 3.3, 1.15), (0, -1.6, 2.16), mul(TARP, .9 + rnd.random() * .2), kind=CV, taper=.8)   # 帆布篷
    for sx in (-1, 1):
        for y in (2.0, -1.9):
            m.new_body(); wheel(m, sx * (W / 2 + .16), y, .48, .28)
    return m

def fountain(name):
    """前院的噴水池：八角石池、池水、中間的石柱與上面的小盆。"""
    m = Model(name)
    tube(m, [(0, 0, 0), (0, 0, .55)], [2.6, 2.6], STONE[1], n=8, kind=CN)                          # 外緣
    tube(m, [(0, 0, .55), (0, 0, .62)], [2.75, 2.75], STONE[2], n=8, kind=CN)                      # 壓頂
    m.links.add(m.body); m.new_body(link=True)
    tube(m, [(0, 0, .44), (0, 0, .5)], [2.3, 2.3], WATER, n=8, kind=0)                             # 池水（在池緣裡面，本來就相連）
    m.new_body(link=True)
    tube(m, [(0, 0, 0), (0, 0, 1.5)], [.32, .24], STONE[0], n=6, kind=CN)                          # 石柱
    tube(m, [(0, 0, 1.5), (0, 0, 1.72)], [.5, .95], STONE[2], n=8, kind=CN)                        # 上面的小盆
    return m

export([staff_car('staff_car_a', GREY), staff_car('staff_car_b', SAND), truck('truck_a', GREY, 2), truck('truck_b', SAND, 7), fountain('fountain')], 'manor')
