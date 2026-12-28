# 列車砲轉車台會轉的那一段：鋼梁橋（兩條鋼軌、兩側露出來的主梁、橫梁、兩端在環形軌上滾的走行輪與驅動電動機）。整節砲車開上來之後跟著一起轉，
# 位置與方向由 scripts/battle/ai/rail_gun.gd 控制。固定的部分（混凝土圓盤、環形軌、中央支座、整平的地面）屬於地圖（tools/map/build_map.py），不在這裡。
# 用法：blender --background --python abendrot-godot/tools/blender/turntable.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- turntable        成品是 assets/turntable/bridge.res
# 依據：德軍 28 公分 K5 列車砲靠 Vögele 轉車台做全方位射擊：環形軌上架一段橋，砲車開上去後整台轉。
# 方向：長邊沿 Blender 的 y（Godot 的 z）；原點在轉車台正中央的地面高度。要和地圖接得起來的尺寸：
#   鋼軌中心相距 1.5、頂面高 0.32、寬 0.2（和地圖的鐵軌一樣）；圓盤面高 0.05；環形軌半徑 12、頂面高 0.16；外面的鐵軌從半徑 12.5 開始，橋的四個角都不能超過。
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

STEEL = rgb(0x5a5c55); STEEL_D = rgb(0x45463f); SHINE = rgb(0xb2b5b2); RUST = rgb(0x6a4a38); PLANK = rgb(0x6b5540); GREEN = rgb(0x4d5a4a)
STL, WD = 2, 5
LONG = 24.7          # 橋長
TOP = .32            # 軌面高度
RING, RING_TOP = 12.0, .16
SIDE = 1.44          # 主梁腹板離中心多遠：轉向架半寬 1.15 公尺，留得出空隙

def bridge(name):
    m = Model(name)
    for sx in (-.75, .75):                                                                       # 鋼軌：頂面磨得發亮
        box(m, (.2, LONG, .1), (sx, 0, TOP - .09), RUST, kind=STL)
        box(m, (.2, LONG, .04), (sx, 0, TOP - .02), SHINE, kind=STL)
    for k in range(24): box(m, (SIDE * 2, .24, .1), (0, -LONG / 2 + .5 + k * (LONG - 1.0) / 23, .22), STEEL_D, kind=STL)          # 橫梁
    box(m, (1.1, LONG - .3, .04), (0, 0, .28), PLANK, kind=WD)                                    # 兩軌之間的走道板
    for sx in (-1, 1):                                                                           # 兩側主梁：腹板、上下翼板、外側的加勁肋
        box(m, (.07, LONG, .62), (sx * SIDE, 0, .5), STEEL, kind=STL)
        box(m, (.3, LONG, .06), (sx * (SIDE + .03), 0, .84), STEEL, kind=STL)
        box(m, (.3, LONG, .05), (sx * (SIDE + .03), 0, .205), STEEL_D, kind=STL)
        for k in range(17): box(m, (.13, .07, .58), (sx * (SIDE + .1), -11.6 + k * 23.2 / 16, .52), STEEL_D, kind=STL)
        for sy in (-1, 1):                                                                       # 走行輪：在主梁外側，踩在環形軌上，輪軸朝著圓心
            x = sx * 1.86; y = sy * math.sqrt(RING ** 2 - 1.86 ** 2)
            a = math.atan2(y, x); ux, uy = math.cos(a), math.sin(a); r = .3
            tube(m, [(x - ux * .11, y - uy * .11, RING_TOP + r), (x + ux * .11, y + uy * .11, RING_TOP + r)], [r, r], RUST, n=12, kind=STL)
            box(m, (.62, .9, .16), (sx * 1.78, y - sy * .1, .8), GREEN, kind=STL)                 # 輪子上面的托架
    for s in (-1, 1): box(m, (.46, .95, .42), (s * 1.8, s * 10.35, .66), GREEN, kind=STL)         # 驅動電動機：對角各一台
    return m

export([bridge('bridge')], 'turntable')
