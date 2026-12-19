# 支援指令・盟軍雙發中型戰術轟炸機（獨立模型）：xb_hull 機身、xb_prop 螺旋槳
# 1/5 比例烘焙進 bl.js，遊戲內放大 5 倍（機身約 18 公尺、翼展約 26 公尺）。
# 招牌：玻璃機鼻轟炸艙、雙發動機艙、雙垂直尾翼、機背自衛砲塔、半開機腹彈艙與炸彈。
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

cur[0] = 'xb_hull'
# 機身縱向剖面（z 前 → 後，1/5 比例，全長約 3.6 = 18 公尺）
F = [
    (1.88, .08, .06, -.08),
    (1.74, .21, .20, -.20),
    (1.48, .28, .28, -.26),
    (1.05, .32, .34, -.28),
    (0.35, .33, .36, -.28),
    (-.45, .32, .35, -.26),
    (-1.15, .24, .30, -.14),
    (-1.72, .12, .24, .00),
]
for a, b in ((0, 2), (2, 5), (5, 7)):
    reg(loft('fus', [sect(*f, n=2.8, N=24) for f in F[a:b + 1]]), 'a', 40)

# 透明反光玻璃機鼻轟炸艙＋階梯駕駛艙蓋
reg(loft('gnose', [sect(z, w * 1.02, t + .005, b - .005, n=2.8, N=20) for z, w, t, b in F[:2]]), 'teal', 42, kind=3)
reg(box('nrib', .03, .03, .28, (0, .14, 1.80), (.2, 0, 0), 0), 'dk')
reg(loft('cockpit', [
    sect(1.38, .18, .36, .18, n=2.4, N=18),
    sect(1.12, .24, .47, .20, n=2.4, N=18),
    sect(0.76, .23, .45, .20, n=2.4, N=18),
    sect(0.58, .16, .35, .20, n=2.4, N=18),
]), 'teal', 38, kind=3)
for z, w, yy in ((1.12, .38, .44), (.88, .36, .43)):
    reg(box('cfrm', w, .025, .03, (0, yy, z), b=0), 'b')

# 機身白色識別條紋
reg(loft('band', [sect(z, .325, .355, -.265, n=2.8, N=24) for z in (-.75, -.95)]), 'x', 36)

# 機背自衛雙聯機槍砲塔（圓弧罩＋雙短槍管）
reg(lathe('btur', [(-.02, .16), (.08, .16), (.16, .11), (.19, .02)], (0, .35, -.18), 'y', 14), 'c')
for s in (-1, 1):
    reg(lathe('bmg', [(0, .016), (.26, .013)], (s * .05, .44, -.16), 'z', 6), 'dk')

# 半開機腹彈艙門＋三枚外露黃銅頭航空炸彈
for s in (-1, 1):
    reg(box('bayd', .02, .18, .88, (s * .22, -.34, .18), (0, 0, s * .35), .005), 'd')
for x in (-.11, 0, .11):
    reg(lathe('bmb', [(-.24, .02), (-.14, .052), (.16, .052), (.26, .018)], (x, -.30, .18), 'z', 10), 'brass' if x == 0 else 'dk')

# 中單翼（翼展 5.2 = 26 公尺）＋副翼與白色侵入條紋
def wsec(x, s0, s1, t=.14):
    ax = abs(x)
    c = .92 if ax < .38 else .92 - (ax - .38) * .20
    zl = .56 - ax * .08
    y0 = .08 + ax * .02
    if ax > 2.58:
        c, zl = .34, zl - .16
    return [(x, y0 + .06 * c * s * (1 - s) + d * yt(s, t) * c, zl - s * c) for s, d in foil(s0, s1)]

XS = [-2.62, -2.55, -2.0, -1.3, -.75, -.35, .35, .75, 1.3, 2.0, 2.55, 2.62]
reg(loft('wing', [wsec(x, 0, .78) for x in XS]), 'a', 40)
for seg in ([-2.52, -1.9, -1.32], [-1.28, -.78, -.38], [.38, .78, 1.28], [1.32, 1.9, 2.52]):
    reg(loft('flap', [wsec(x, .76, 1) for x in seg]), 'b', 40)
# 翼上白色識別條紋
for s in (-1, 1):
    reg(loft('wstr', [wsec(x, .12, .68, .155) for x in (s * 1.48, s * 1.72)]), 'x', 36)
ico((2.61, .14, .28), .032, 'red', 1, id=72)
ico((-2.61, .14, .28), .032, 'teal', 1, id=72)

# 雙發動機短艙（獨立固定在左右翼上 x=±.96）
for s in (-1, 1):
    nx = s * .96
    reg(loft('nac', [
        sect(z, w, y + w, y - w, n=2.2, cx=nx, N=18)
        for z, w, y in ((.92, .16, .08), (.76, .22, .08), (.20, .23, .08), (-.25, .17, .09), (-.48, .06, .10))
    ]), 'b', 42)
    reg(lathe('cowl', [(.78, .20), (.92, .19), (.95, .15)], (nx, .08, 0), 'z', 16), 'd')
    reg(lathe('exh', [(.55, .035), (.20, .035)], (nx + s * .22, .08, 0), 'z', 6), 'dk')

# 水平尾翼＋雙垂直尾翼（轟炸機最具辨識度的剪影！）
def hsec(x):
    ax = abs(x)
    c = .48 - ax * .10
    zl = -1.32 - ax * .06
    return [(x, .16 + d * yt(s, .11) * c, zl - s * c) for s, d in foil(0, 1)]
reg(loft('hstab', [hsec(x) for x in (-1.02, -.75, -.35, .35, .75, 1.02)]), 'a', 38)
for s in (-1, 1):
    def vsec(y):
        k = (y - (-.08)) / .64
        c = .54 - .22 * k
        zl = -1.30 - .14 * k
        return [(s * 1.00 + d * yt(u, .11) * c, y, zl - u * c) for u, d in foil(0, 1)]
    reg(loft('vfin', [vsec(y) for y in (-.08, .12, .38, .56)]), 'b', 38)
    reg(box('vstr', .06, .22, .24, (s * 1.00, .28, -1.52), b=.005), 'x')

# 獨立三葉螺旋槳（局部原點在槳轂，遊戲內掛在左右發動機前 (s*.96, .08, .96)）
cur[0] = 'xb_prop'
reg(lathe('hub', [(-.04, .055), (.04, .055), (.11, .025)], (0, 0, 0), 'z', 12), 'm')
for i in range(3):
    a = 2 * pi * i / 3
    reg(box('bl', .045, .34, .016, (math.sin(a) * .20, math.cos(a) * .20, .02), (0, .28, -a), .004), 'dk', id=90 + i)
    reg(box('tip', .045, .05, .018, (math.sin(a) * .35, math.cos(a) * .35, .02), (0, .28, -a), 0), 'brass', id=94)

out = bake()
dest = os.path.join(HERE, 'sup_bomber_bl.js')
with open(dest, 'w') as f:
    f.write('export const XB_BL=' + json.dumps(out))
print('Wrote', dest, {k: len(v) for k, v in out.items()})
