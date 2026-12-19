# 支援指令・空投物資托盤與降落傘模組（獨立模型）：xc_crate 空投物資、xc_chute 降落傘
# 1:1 遊戲公尺建模，直接烘進 bl.js 時縮 1/2，使用時 scale 2（托盤約 3.4 x 2.8 公尺、高約 1.85 公尺）。
# 取代原本醜醜的素色方塊 BoxGeometry + MeshLambertMaterial，完全符合本作像素畫風！
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'blender'))
from blib import *

cur[0] = 'xc_crate'
# 鋼木空投托盤底座（底部略帶緩衝木條）
reg(box('pal', 3.4, .18, 2.8, (0, .09, 0), b=.02), 'w', kind=5)
for z in (-1.1, 0, 1.1):
    reg(box('skd', 3.45, .14, .22, (0, .07, z), b=.015), 'd')
for s in (-1, 1):
    reg(box('rail', .10, .14, 2.82, (s * 1.68, .22, 0), b=.01), 'm')

# 兩箱軍用彈藥木箱（帶加強木框、金屬扣件、白色標記）
for i, (cx, cz, cw, ch, cd, rot) in enumerate((
    (-.70, .18, 1.56, 1.05, 1.88, .03),
    (.88, .38, 1.24, .88, 1.38, -.04),
)):
    reg(box('cr', cw, ch, cd, (cx, .18 + ch / 2, cz), (0, rot, 0), .025), 'a' if i == 0 else 'w', kind=5, id=40 + i)
    reg(box('lid', cw + .06, .09, cd + .06, (cx, .18 + ch + .02, cz), (0, rot, 0), .015), 'b', id=44 + i)
    # 十字識別條紋（醒目好認！）
    reg(box('st1', cw + .08, .12, .18, (cx, .18 + ch * .62, cz), (0, rot, 0), 0), 'x', id=48)
    reg(box('st2', .18, .12, cd + .08, (cx, .18 + ch * .62, cz), (0, rot, 0), 0), 'x', id=48)
    # 四角金屬護邊
    for sx in (-1, 1):
        for sz in (-1, 1):
            reg(box('cb', .10, ch, .10, (cx + sx * cw * .48, .18 + ch / 2, cz + sz * cd * .48), (0, rot, 0), 0), 'dk', id=52)

# 兩只燃油／補給圓桶（黃銅箍環，遠看色彩醒目）
for cx, cz in ((.92, -.72), (.12, -.88)):
    reg(lathe('dr', [(0, .36), (.98, .36)], (cx, .18, cz), 'y', 14), 'c')
    for yy in (.28, .66, 1.06):
        reg(lathe('drb', [(yy, .385), (yy + .05, .385)], (cx, 0, cz), 'y', 14), 'brass', id=60)

# 頂部四條十字固定綁帶＋四角起吊環（接降落傘吊索）
for s in (-1, 1):
    reg(poly('l1', [(s * 1.62, .24, 1.28), (s * .45, 1.38, .35), (0, 1.72, 0)], .035), 'dk', id=64)
    reg(poly('l2', [(s * 1.62, .24, -1.28), (s * .45, 1.38, -.35), (0, 1.72, 0)], .035), 'dk', id=64)
    for z in (-1.28, 1.28):
        reg(lathe('hk', [(-.04, .10), (.04, .10)], (s * 1.62, .24, z), 'x', 8), 'm', id=66)
reg(lathe('shk', [(-.06, .14), (.06, .14)], (0, 1.76, 0), 'x', 10), 'brass', id=68)

# ==================== xc_chute：空投八片式帆布圓頂降落傘（局部原點在吊環 (0,0,0)） ====================
cur[0] = 'xc_chute'
R = 3.8
H = 5.4
# 真正的空心圓頂傘衣（cap=False，內外雙色帆布條紋）
rings = []
for i in range(6):
    th = (i / 5) * (pi * .46)
    rr = max(.06, R * math.sin(th))
    yy = H + R * (math.cos(th) - math.cos(pi * .46)) * .62
    rings.append([(math.cos(2 * pi * j / 16) * rr, yy, math.sin(2 * pi * j / 16) * rr) for j in range(16)])
reg(loft('canO', rings, cap=False), 'x', 42, kind=6)
# 內側暗面留出足夠厚度避免雙層破面斑紋
rings_in = [[(x * .94, y - .12, z * .94) for x, y, z in r] for r in rings]
reg(loft('canI', list(reversed(rings_in)), cap=False), 'canvas', 42, kind=6)
# 八條傘繩從底端吊環一路連接到傘衣邊緣
for k in range(8):
    a = 2 * pi * k / 8
    reg(poly('rd', [(0, 0, 0), (math.cos(a) * R * math.sin(pi * .46), H, math.sin(a) * R * math.sin(pi * .46))], .028), 'dk', id=75)

out = bake()
dest = os.path.join(HERE, 'sup_crate_bl.js')
with open(dest, 'w') as f:
    f.write('export const XC_BL=' + json.dumps(out))
print('Wrote', dest, {k: len(v) for k, v in out.items()})
