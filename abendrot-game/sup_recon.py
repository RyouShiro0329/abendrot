# 支援指令・單發高空照相偵察機（歷史原型參考：P-51D／F-6D 野馬偵察型 Mustang）
# 獨立模型：xr_hull 機身、xr_prop 四葉螺旋槳。
# 1/5 比例烘焙進 bl.js，遊戲內放大 5 倍（機長約 12 公尺、翼展約 15 公尺）。
# 招牌細節：修長尖銳機鼻＋四葉大錐形整流罩螺旋槳、兩側 6 管排氣管、機腹巨大流線散熱器進氣口、
#           水滴型氣泡座艙蓋、後機身側面斜向偵察相機窗＋機腹雙長焦鏡頭、前傾背鰭垂尾、翼下副油箱。
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'blender'))
from blib import *

def yt(s, t):
    return 5 * t * (.2969 * math.sqrt(s) - .126 * s - .3516 * s * s + .2843 * s ** 3 - .1036 * s ** 4)

def foil(s0, s1, N=9):
    up = [s0 + (s1 - s0) * (1 - math.cos(pi * i / (N - 1))) / 2 for i in range(N)]
    up[0] = max(up[0], .004)
    return [(s, 1) for s in up] + [(s, -1) for s in reversed(up)]

cur[0] = 'xr_hull'
# 修長流線機身（野馬經典瘦高橢圓截面）
F = [
    (1.16, .06, .04, -.06),
    (0.96, .13, .13, -.12),
    (0.58, .175, .19, -.18),
    (0.10, .185, .21, -.19),
    (-.46, .155, .18, -.14),
    (-0.96, .095, .13, -.06),
    (-1.26, .045, .09, .00),
]
for a, b in ((0, 2), (2, 4), (4, 6)):
    reg(loft('fus', [sect(*f, n=2.3, N=24) for f in F[a:b + 1]]), 'a', 44)

# 機鼻金屬色整流護段與兩側 6 根一排的真排氣管
reg(lathe('nose', [(1.02, .135), (1.16, .105), (1.20, .08)], (0, 0, 0), 'z', 18), 'd')
for s in (-1, 1):
    for i in range(5):
        reg(box('ex', .04, .022, .05, (s * .165, .05, .94 - i * .075), (0, s * .35, 0), 0), 'dk', id=80)

# P-51 最具辨識度的招牌：機腹巨大流線散熱器進氣口！
reg(loft('scoop', [
    sect(z, w, -.14, yb, n=2.5, N=18)
    for z, w, yb in ((.22, .10, -.29), (.08, .13, -.32), (-.28, .125, -.30), (-.60, .08, -.21), (-.76, .03, -.12))
]), 'b', 40)
reg(box('scin', .17, .12, .05, (0, -.235, .22), b=0), 'dk')   # 深色散熱器進氣開口

# 全景水滴型氣泡座艙蓋（貼合機背、內縮風擋框條不懸空）
reg(loft('can', [
    sect(.42, .095, .23, .14, n=2.2, N=20),
    sect(.16, .135, .36, .14, n=2.2, N=20),
    sect(-.16, .125, .33, .14, n=2.2, N=20),
    sect(-.44, .07, .20, .14, n=2.2, N=20),
]), 'teal', 46, kind=3)
reg(box('wframe', .19, .022, .024, (0, .33, .22), b=0), 'b')
reg(box('carch', .18, .022, .024, (0, .325, -.06), b=0), 'b')
# 座艙內座椅靠背輪廓
reg(box('seat', .12, .15, .04, (0, .20, -.04), (-.18, 0, 0), .008), 'd')

# 機身白色識別帶
reg(loft('band', [sect(z, .15, .178, -.13, n=2.3, N=22) for z in (-.58, -.76)]), 'x', 36)

# F-6D 偵察型招牌：後機身側面斜向照相機圓窗＋機腹垂直雙鏡頭吊艙＋通訊天線
for s in (-1, 1):
    reg(lathe('scam', [(-.02, .052), (.02, .052)], (s * .142, .03, -.44), 'x', 12), 'teal', kind=3)
    reg(lathe('scamr', [(-.025, .062), (.01, .062)], (s * .142, .03, -.44), 'x', 12), 'dk')
reg(box('cpod', .16, .09, .36, (0, -.22, -.44), b=.02, seg=2), 'd')
for z in (-.36, -.52):
    reg(lathe('clens', [(-.025, .046), (.015, .046)], (0, -.27, z), 'y', 12), 'teal', kind=3)
reg(lathe('antm', [(-.02, .02), (.30, .01)], (.05, .17, -.56), 'y', 6), 'dk')

# 層流翼型低單翼（翼展 3.0 = 15 公尺）＋翼下雙拋棄式副油箱
def wsec(x, t=.12):
    ax = abs(x)
    c = .60 if ax < .22 else .60 - (ax - .22) * .17
    zl = .40 - ax * .065
    y0 = -.06 + ax * .055
    if ax > 1.48:
        c, zl = .24, zl - .10
    return [(x, y0 + .05 * c * s * (1 - s) + d * yt(s, t) * c, zl - s * c) for s, d in foil(0, 1)]

reg(loft('wing', [wsec(x) for x in (-1.52, -1.46, -1.0, -.5, -.2, .2, .5, 1.0, 1.46, 1.52)]), 'a', 40)
for s in (-1, 1):
    reg(loft('wstr', [wsec(x, .135) for x in (s * .78, s * .98)]), 'x', 36)
    # 翼下副油箱（掛架＋流線水滴油箱）
    reg(box('pyl', .03, .10, .20, (s * .72, -.09, .14), b=.005), 'm')
    reg(lathe('dtank', [(-.30, .015), (-.14, .062), (.16, .062), (.30, .015)], (s * .72, -.16, .14), 'z', 12), 'd')
ico((1.51, .03, .16), .024, 'red', 1, id=72)
ico((-1.51, .03, .16), .024, 'teal', 1, id=72)

# 水平尾翼與 P-51D 招牌「前傾背鰭」垂直尾翼
def hsec(x):
    ax = abs(x)
    c = .34 - ax * .12
    zl = -.94 - ax * .04
    return [(x, .08 + d * yt(s, .10) * c, zl - s * c) for s, d in foil(0, 1)]
reg(loft('hstab', [hsec(x) for x in (-.62, -.42, -.14, .14, .42, .62)]), 'a', 38)
def vsec(y):
    k = (y - .04) / .56
    c = .54 - .34 * k
    zl = -.76 - .30 * k
    return [(d * yt(u, .10) * c, y, zl - u * c) for u, d in foil(0, 1)]
reg(loft('vfin', [vsec(y) for y in (.04, .16, .38, .58)]), 'b', 40)

# ==================== xr_prop：野馬經典四葉大型螺旋槳＋錐形黃銅頭整流罩 ====================
cur[0] = 'xr_prop'
reg(lathe('hub', [(-.02, .085), (.08, .082), (.19, .052), (.26, .012)], (0, 0, 0), 'z', 16), 'brass')
for i in range(4):
    a = 2 * pi * i / 4
    reg(box('bl', .042, .30, .014, (math.sin(a) * .17, math.cos(a) * .17, .02), (0, .28, -a), .004), 'dk', id=90 + i)
    reg(box('tip', .042, .048, .016, (math.sin(a) * .305, math.cos(a) * .305, .02), (0, .28, -a), 0), 'x', id=94)

out = bake()
dest = os.path.join(HERE, 'sup_recon_bl.js')
with open(dest, 'w') as f:
    f.write('export const XR_BL=' + json.dumps(out))
print('Wrote', dest, {k: len(v) for k, v in out.items()})
