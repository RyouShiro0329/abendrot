# 支援指令・盟軍單發高空照相偵察機（獨立模型）：xr_hull 機身、xr_prop 螺旋槳
# 1/5 比例烘焙進 bl.js，遊戲內放大 5 倍（機身約 12 公尺、翼展約 18 公尺）。
# 招牌：流線細長機身、氣泡狀雙座玻璃座艙蓋、機腹外掛長焦照相機吊艙、修長平直機翼。
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'blender'))
from blib import *

def yt(s, t):
    return 5 * t * (.2969 * math.sqrt(s) - .126 * s - .3516 * s * s + .2843 * s ** 3 - .1036 * s ** 4)

def foil(s0, s1, N=8):
    up = [s0 + (s1 - s0) * (1 - math.cos(pi * i / (N - 1))) / 2 for i in range(N)]
    up[0] = max(up[0], .004)
    return [(s, 1) for s in up] + [(s, -1) for s in reversed(up)]

cur[0] = 'xr_hull'
# 流線細長機身（全長約 2.4 = 12 公尺）
F = [
    (1.22, .06, .04, -.06),
    (1.06, .14, .14, -.12),
    (0.68, .20, .21, -.18),
    (0.15, .21, .22, -.19),
    (-.45, .17, .19, -.14),
    (-0.98, .10, .14, -.06),
    (-1.26, .04, .10, .00),
]
for a, b in ((0, 2), (2, 4), (4, 6)):
    reg(loft('fus', [sect(*f, n=2.4, N=22) for f in F[a:b + 1]]), 'a', 42)

# 機鼻黃銅護圈與進氣口
reg(lathe('nose', [(1.06, .145), (1.22, .11), (1.25, .07)], (0, 0, 0), 'z', 16), 'd')
reg(box('scoop', .12, .08, .44, (0, -.22, .45), b=.02), 'b')

# 氣泡狀雙座玻璃座艙蓋
reg(loft('can', [
    sect(.55, .11, .24, .14, n=2.2, N=18),
    sect(.22, .15, .36, .15, n=2.2, N=18),
    sect(-.18, .14, .34, .15, n=2.2, N=18),
    sect(-.46, .08, .21, .14, n=2.2, N=18),
]), 'teal', 46, kind=3)
for z, w, yy in ((.22, .22, .34), (-.04, .21, .33)):
    reg(box('frm', w, .022, .025, (0, yy, z), b=0), 'b')

# 機身白色識別帶
reg(loft('band', [sect(z, .15, .175, -.12, n=2.4, N=20) for z in (-.56, -.74)]), 'x', 36)

# 機腹外掛長焦照相機吊艙（偵察機一眼可認的招牌！）
reg(box('pod', .20, .15, .56, (0, -.26, -.10), b=.03, seg=2), 'd')
for z in (.04, -.16):
    reg(lathe('lens', [(-.04, .062), (.02, .062)], (0, -.34, z), 'y', 12), 'teal', kind=3)
reg(lathe('antm', [(-.02, .025), (.30, .012)], (.08, .18, -.52), 'y', 6), 'dk')

# 修長平直機翼（翼展 3.6 = 18 公尺）
def wsec(x, t=.12):
    ax = abs(x)
    c = .62 if ax < .25 else .62 - (ax - .25) * .18
    zl = .46 - ax * .07
    y0 = -.02 + ax * .045
    if ax > 1.78:
        c, zl = .22, zl - .12
    return [(x, y0 + .05 * c * s * (1 - s) + d * yt(s, t) * c, zl - s * c) for s, d in foil(0, 1)]

reg(loft('wing', [wsec(x) for x in (-1.82, -1.75, -1.2, -.6, -.2, .2, .6, 1.2, 1.75, 1.82)]), 'a', 40)
for s in (-1, 1):
    reg(loft('wstr', [wsec(x, .135) for x in (s * .95, s * 1.15)]), 'x', 36)
ico((1.81, .06, .20), .026, 'red', 1, id=72)
ico((-1.81, .06, .20), .026, 'teal', 1, id=72)

# 水平尾翼與高翹圓弧單垂尾
def hsec(x):
    ax = abs(x)
    c = .34 - ax * .12
    zl = -.94 - ax * .05
    return [(x, .08 + d * yt(s, .10) * c, zl - s * c) for s, d in foil(0, 1)]
reg(loft('hstab', [hsec(x) for x in (-.66, -.45, -.15, .15, .45, .66)]), 'a', 38)
def vsec(y):
    k = (y - .04) / .56
    c = .48 - .28 * k
    zl = -.90 - .18 * k
    return [(d * yt(u, .10) * c, y, zl - u * c) for u, d in foil(0, 1)]
reg(loft('vfin', [vsec(y) for y in (.04, .22, .44, .60)]), 'b', 40)

# 獨立機首三葉螺旋槳（原點在槳轂，遊戲內掛在 (0, 0, 1.26)）
cur[0] = 'xr_prop'
reg(lathe('hub', [(-.03, .052), (.04, .052), (.11, .022)], (0, 0, 0), 'z', 12), 'm')
for i in range(3):
    a = 2 * pi * i / 3
    reg(box('bl', .042, .30, .014, (math.sin(a) * .17, math.cos(a) * .17, .015), (0, .26, -a), .004), 'dk', id=90 + i)
    reg(box('tip', .042, .048, .016, (math.sin(a) * .30, math.cos(a) * .30, .015), (0, .26, -a), 0), 'brass', id=94)

out = bake()
dest = os.path.join(HERE, 'sup_recon_bl.js')
with open(dest, 'w') as f:
    f.write('export const XR_BL=' + json.dumps(out))
print('Wrote', dest, {k: len(v) for k, v in out.items()})
