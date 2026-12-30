# 防空氣球的地面設備：手搖絞盤、沙包固定座、氫氣鋼瓶堆、鋪地帆布與器材。由 balloon.py 一起匯出。
# 原點在絞盤底座中央的地面上；x 左右、y 向上、z 往前（沙包坑的缺口朝 -z）。綁在船上時只放絞盤。
#   絞盤　第 320 營嫌半噸重的 M-1 機動絞盤太重、登陸艇載不了，改用步兵也搬得動的 RL-31 型野戰捲線架，兩側搖把用人力收放。
#   　　　構造照 IWM CNA 1744（薩萊諾灘頭，1943-09：兩個 A 字架撐著鑄造捲盤）與 TR 1780（捲盤近照：寬平的大輪緣、四根輪輻、深色鋼纜、另外一束白棉繩）。
#   　　　RL-31 的實際尺寸查不到，軸高 .80 公尺、捲盤直徑 .62 公尺是照照片裡的人與鋼瓶比例估計。
#   鋼瓶　FM 4-117（1942-06）：一瓶容積 1.528 立方呎、充 191 立方呎，換算直徑約 .23 × 長 1.30 公尺；疊放不超過六層、底下墊木、兩側打楔、閥朝同一側、接地。3,000 立方呎約要 16 瓶（這裡放 15 瓶）。
#   沙包坑、傑利罐、鋼纜上的爆裂裝置　通信兵照片 191713-S（第 320 營，1944-07-24）。帆布箱、工具是估計。
from balloon_kit import *

OD, OD2, GALV, IRON, OLD = rgb(0x5a5b3c), rgb(0x6b6a48), rgb(0x8b9391), rgb(0x55585a), rgb(0x3d3e3c)
WOOD, WOOD2, BAG, CANVAS, RUST, COPPER = rgb(0x8d7450), rgb(0x73603f), rgb(0x857954), rgb(0x79764f), rgb(0x7d5436), rgb(0xa8693a)
AXLE, REEL = .80, .235                                    # 軸高、鋼纜捲到第幾層的半徑：纜繩從捲筒前緣切線往上

def ring(b, x0, x1, r0, r1, col, n=14, at=(0, AXLE, 0)):
    """軸朝 x 的圓環（r0 內、r1 外）"""
    vs = [(at[0] + x, at[1] + r * math.cos(q), at[2] + r * math.sin(q)) for x, r in ((x0, r0), (x0, r1), (x1, r1), (x1, r0)) for q in [math.tau * i / n for i in range(n)]]
    b.put(vs, [[k * n + i, k * n + (i + 1) % n, (k + 1) % 4 * n + (i + 1) % n, (k + 1) % 4 * n + i] for k in range(4) for i in range(n)], col)

def winch(m):
    m.zone = 'winch'; rnd = random.Random(1)
    m.tag = 'wood'; b = Batch()                             # 底座：兩根滑木，上面橫釘四塊板
    for x in (-.46, .46): b.box((x, .05, 0), (.12, .10, 1.30), mul(WOOD2, .95 + .1 * (x > 0)))
    for i, z in enumerate((-.50, -.36, .36, .50)): b.box((rnd.uniform(-.02, .02), .118, z), (1.14, .036, .125), mul(WOOD, rnd.uniform(.82, 1.12)), (0, rnd.uniform(-.02, .02), 0))
    b.done(m, WD, False)
    m.tag = 'steel'; b = Batch(); s = Batch()               # 兩個 A 字架
    for x in (-.30, .30):
        k = 1 if x > 0 else -1
        for z in (-.46, .46): b.cord([(x, AXLE - .02, 0), (x + k * .10, .16, z)], .025, mul(OD, 1.05 if z > 0 else .9), 5); s.box((x + k * .105, .147, z), (.13, .024, .10), OD2)
        b.cord([(x + k * .063, .40, -.285), (x + k * .063, .40, .285)], .017, OD, 5); s.box((x, AXLE, 0), (.075, .13, .12), mul(OD2, 1.05)); s.cord([(x, AXLE + .055, 0), (x, AXLE + .095, 0)], .022, GALV, 5)
        for z in (-.46, .46): s.cord([(x + k * .14, .15, z), (x + k * .14, .175, z)], .018, RUST, 5)
    for z in (-.36, .36): b.cord([(-.375, .30, z), (.375, .30, z)], .017, mul(OD, .95), 5)
    b.cord([(-.345, .52, -.2), (.385, .24, -.40)], .011, OLD, 4); b.done(m, STL); s.done(m, STL, False)
    m.tag = 'reel'; b = Batch()                           # 捲盤：寬平的輪緣、輪轂、四根輪輻；中間捲著鋼纜
    for x in (-.175, .175):
        k = 1 if x > 0 else -1; ring(b, x - .014, x + .014, .205, .31, [mul(GALV, q * (1.05 if k > 0 else .95)) for q in (.72, 1.08, 1.08, .72) for i in range(12)], 12)
        for i in range(4): q = math.tau * i / 4 + .5; b.cord([(x, AXLE + .05 * math.cos(q), .05 * math.sin(q)), (x, AXLE + .215 * math.cos(q), .215 * math.sin(q))], [.034, .022], mul(IRON, 1.15), 4)
        b.cord([(x - k * .02, AXLE, 0), (x + k * .05, AXLE, 0)], .062, IRON, 8)
    b.done(m, STL, False)
    rows = [(-.16, .196), (-.155, REEL)]                                                                             # 一圈一圈的鋼纜：外形一高一低
    for i in range(4): x = -.155 + .31 * (i + 1) / 4; rows += [(x - .038, REEL + (.004 if i % 2 else -.004)), (x, REEL - .018 if i < 3 else REEL)]
    rows.append((.16, .196)); n = 12; vs = [(x, AXLE + r * math.cos(q), r * math.sin(q)) for x, r in rows for q in [math.tau * i / n for i in range(n)]]
    f = Batch(); f.put(vs, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(len(rows) - 1) for j in range(n)] + [list(range(n)), [(len(rows) - 1) * n + j for j in range(n)]], [mul(WIRE, 1.35 if i % 2 else .8) for i in range(len(rows)) for j in range(n)]); m.tag = 'wire'; f.done(m, STL)
    m.tag = 'steel'; b = Batch(); s = Batch(); w = Batch()   # 橫軸、兩側搖把、煞車鼓與煞車桿、棘輪與掣子
    b.cord([(-.52, AXLE, 0), (.52, AXLE, 0)], .021, GALV, 6)
    for k, q in ((1, .9), (-1, .9 + math.pi)):
        y, z = AXLE + .30 * math.cos(q), .30 * math.sin(q); s.cord([(k * .505, AXLE - .05 * math.cos(q), -.05 * math.sin(q)), (k * .505, y + .03 * math.cos(q), z + .03 * math.sin(q))], [.03, .02], OD2, 4); b.cord([(k * .50, y, z), (k * .55, y, z)], .013, GALV, 5); w.cord([(k * .55, y, z), (k * .58, y, z), (k * .68, y, z), (k * .70, y, z)], [.017, .024, .024, .016], mul(WOOD, 1.1), 6)
    ring(b, .235, .275, .10, .135, mul(IRON, 1.2), 8); b.cord([(.255, AXLE - .14, .02), (.255, AXLE - .13, -.10), (.262, AXLE - .02, -.36), (.262, AXLE + .10, -.52)], .014, rgb(0x7a3b2c), 5); w.cord([(.262, AXLE + .10, -.52), (.262, AXLE + .145, -.58)], .021, OLD, 5)
    n = 12; vs = [(x, AXLE + (.125 if i % 2 else .098) * math.cos(math.tau * i / n), (.125 if i % 2 else .098) * math.sin(math.tau * i / n)) for x in (-.268, -.243) for i in range(n)]; s.put(vs, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], mul(RUST, 1.15)); s.cord([(-.256, AXLE + .20, .16), (-.256, AXLE + .10, .055)], .016, GALV, 4)
    b.cord([(-.30, AXLE + .05, .05), (-.256, AXLE + .20, .16)], .012, OD, 4)
    b.done(m, STL); s.done(m, STL, False); m.tag = 'wood'; w.done(m, WD)

def sandbag(b, x, y, z, yaw, col, s=1., sag=0., low=False):
    """一個沙包：中間鼓、兩頭扁、縫口在頭上。low＝壓在地上的那一層，貼地的面不畫"""
    c, q = math.cos(yaw), math.sin(yaw); vs = []; k = 6
    for u, h, w in ((-.195, .74, .86), (0, 1.06, 1.02), (.195, .76, .87)):
        for i in range(k): p = math.tau * (i + .5) / k; lx, ly, lz = u * s, .082 * h * math.sin(p) * s, .135 * w * math.cos(p) * s; vs.append((x + lx * c - lz * q, y + ly * (1.12 if ly > 0 else .95) - sag * abs(u), z + lx * q + lz * c))
    vs += [(x - .262 * s * c, y - .01, z - .262 * s * q), (x + .262 * s * c, y - .01, z + .262 * s * q)]
    tone = [mul(col, (.70 + .34 * (math.sin(math.tau * (i + .5) / k) > .4)) * e) for e in (.86, 1.04, .86) for i in range(k)] + [mul(col, .45), mul(col, .45)]; f = [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for i in (0, 1, 2, 5, 3, 4) for j in range(2)]
    b.put(vs, [[i, (i + 1) % k, 3 * k] for i in range(k)] + [[2 * k + i, 2 * k + (i + 1) % k, 3 * k + 1] for i in range(k)] + f, tone, 4 if low else 0)

def wall(m):
    """沙包圍成的ㄇ字坑，缺口在後面讓人進去搖；底座前後的板上各壓一包，四角打螺旋地樁拉繩"""
    m.zone = 'wall'; rnd = random.Random(9); path = [(-1.45, -.75), (-1.45, 1.15), (1.45, 1.15), (1.45, -.75)]; seg = [(path[i], path[i + 1]) for i in range(3)]; total = [math.dist(a, b) for a, b in seg]
    def along(d):
        for (a, b), l in zip(seg, total):
            if d <= l or (a, b) == seg[-1]: u = min(1.05, d / l); return a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u, math.atan2(b[1] - a[1], b[0] - a[0])
            d -= l
    for layer, (n, start) in enumerate(((13, .25), (12, .5), (4, 2.1))):
        m.tag = ('sand', 'sand2', 'sand3')[layer]; b = Batch(); step = (sum(total) - .5) / 12.6
        for i in range(n):
            x, z, yaw = along(start + i * step); b_ = mix(BAG, rnd.choice((CANVAS, rgb(0x9a8d6a), rgb(0x635f4c))), rnd.uniform(.2, .8)); sandbag(b, x + rnd.uniform(-.03, .03), .078 + .142 * layer, z + rnd.uniform(-.03, .03), yaw + rnd.uniform(-.13, .13), b_, rnd.uniform(.98, 1.06), rnd.uniform(0, .06), layer == 0)
        b.done(m, CLOTH)
    m.tag = 'sand3'; b = Batch()
    for x, z in ((-.18, -.43), (.22, .43)): sandbag(b, x, .21, z, rnd.uniform(-.15, .15), mix(BAG, CANVAS, rnd.uniform(.2, .6)), .95)
    b.done(m, CLOTH); b = Batch(); c = Batch(); m.tag = 'steel'
    for x, z in ((-.98, -.78), (.98, -.78), (-1.0, .82), (1.0, .82)):                                             # 螺旋地樁：露出地面的桿、頂上一個圈
        k = 1 if x > 0 else -1; b.cord([(x, -.06, z), (x + k * .05, .30, z)], .015, mul(OLD, 1.3), 4); b.cord([(x + k * .05 + .045 * math.cos(q), .34 + .045 * math.sin(q), z) for q in [-1.57 + math.tau * i / 6 for i in range(6)]], .012, mul(OLD, 1.5), 3)
        c.cord([(x + k * .05, .33, z), (x * .78, .19, z * .87), (k * .49, .07, z * .75)], .013, CORD)
    b.done(m, STL); m.tag = 'rope'; c.done(m)

BX, BZ = 3.05, .1                                          # 鋼瓶堆的位置
def gas(m):
    """氫氣鋼瓶：五、四、三疊三層，另外三支散在旁邊，其中一支接著橡皮軟管"""
    m.zone = 'gas'; rnd = random.Random(12); r = .115; caps = Batch(); k = 7
    def bottle(b, x, y, z, yaw, col, tilt=0.):
        c, s = math.cos(yaw), math.sin(yaw); f = lambda d, px, py: (x + d * s + px * c, y + py + tilt * d, z + d * c - px * s); g = mul(col, .86)
        vs = [f(d, q * math.sin(math.tau * (i + .5) / k), -q * math.cos(math.tau * (i + .5) / k)) for d, q in ((-.65, r * .93), (-.62, r), (.52, r), (.645, .052)) for i in range(k)]
        b.put(vs, [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(3) for i in range(k)] + [list(range(k)), [3 * k + i for i in range(k)]], [c_ for c_ in (g, col, mul(col, 1.05), g) for i in range(k)])
        caps.cord([f(.63, 0, 0), f(.76, 0, 0)], [.048, .042], rnd.choice((OD, mul(OD, .8), RUST, OD2)), 4)
    def tone(): q = rnd.random(); return mul(GALV if q < .45 else OD2 if q < .8 else rgb(0x716a58), rnd.uniform(.84, 1.12))
    m.tag = 'wood'; b = Batch()
    for z in (-.42, .36): b.box((BX, .035, BZ + z), (1.42, .07, .11), mul(WOOD2, rnd.uniform(.9, 1.1))); [b.put([(BX + sd * x, y, BZ + z + w) for w in (-.045, .045) for x, y in ((.585, .068), (.72, .068), (.72, .115), (.655, .15))], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], WOOD) for sd in (-1, 1)]
    b.done(m, WD, False)
    for layer, n in enumerate((5, 4, 3)):
        m.tag = 'gas' if layer != 1 else 'gas2'; b = Batch()
        for i in range(n): bottle(b, BX + (i - (n - 1) / 2) * r * 2.02, .07 + r + layer * r * 1.76, BZ + rnd.uniform(-.035, .035), 0., tone())
        b.done(m, STL)
    m.tag = 'gas2'; b = Batch(); bottle(b, 4.35, r, -.15, .35, mul(OD2, 1.1)); bottle(b, 4.70, r, -.06, .43, mul(GALV, .95)); bottle(b, 2.1, r + .02, 1.62, -1.2, mul(GALV, 1.05), .03); b.done(m, STL)
    m.tag = 'steel'; caps.done(m, STL); b = Batch(); m.tag = 'wire'
    s, c = math.sin(-1.2), math.cos(-1.2); p = (2.1 + .80 * s, r + .045, 1.62 + .80 * c); b.cord([p, (p[0] - .18, p[1] - .02, p[2] + .06), (p[0] - .42, .05, p[2] + .1), (p[0] - .72, .035, p[2] - .06)] + [(p[0] - .78 + .30 * math.sin(q) * (1 - q * .02), .035 + .012 * q * .6, p[2] - .36 + .30 * math.cos(q) * (1 - q * .02)) for q in [.2 + i * .85 for i in range(12)]], .032, rgb(0x33302c), 3)       # 充氣軟管盤在地上
    b.cord([(BX - .57, .30, BZ - .55), (BX - .72, .06, BZ - .72), (BX - .95, .02, BZ - .8), (BX - 1.02, -.05, BZ - .82)], .010, COPPER); b.done(m)       # 接地銅線

def tarp(m):
    """鋪地帆布：攤布囊用的，免得被沙石磨破。上面放鋼纜用的爆裂裝置、盤好的繩子、裝布囊的帆布箱，旁邊一排傑利罐"""
    m.zone = 'tarp'; rnd = random.Random(21); X, Z = -4.15, .15; nx, nz = 10, 6; w, d = 3.4, 2.6; vs = []; cs = []; h = {}
    for j in range(nz + 1):
        for i in range(nx + 1):
            x, z = (i / nx - .5) * w, (j / nz - .5) * d; edge = i in (0, nx) or j in (0, nz); f = noise3(x * 1.1, z * 1.6, 3.); y = .035 + .035 * abs(math.sin(x * 2.1 + z * 1.3 + 2 * f)) ** 3 * (0 if edge else 1.) + (.045 * max(0., noise3(x * 3, z * 3, 9)) if not edge else -.025 + .03 * (i * 7 + j * 3) % 3 * .01)
            h[i, j] = y; vs.append((X + x + rnd.uniform(-.05, .05), y, Z + z + rnd.uniform(-.05, .05) + .05 * math.sin(x * 2))); cs.append(mul(mix(CANVAS, rgb(0x8f8a68), .5 + .5 * noise3(x * .9, z * .9, 1)), .80 + 4.2 * max(0., y - .035) + (.12 if edge else 0.)))
    k = nx + 1; rim = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(nz)] + [(i, nz) for i in range(nx, 0, -1)] + [(0, j) for j in range(nz, 0, -1)]; idx = [j * k + i for i, j in rim]; n0 = len(vs); vs += [(vs[i][0], -.05, vs[i][2]) for i in idx]; cs += [mul(CANVAS, .6)] * len(idx); n = len(idx); tris = []
    for j in range(nz):
        for i in range(nx): a, b_, c, e = j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i; tris += [[a, b_, c], [a, c, e]] if (i + j) % 2 else [[a, b_, e], [b_, c, e]]
    vs.append((X, -.05, Z)); cs.append(CANVAS); m.tag = 'cloth'; b = Batch(); b.put(vs, tris + [[idx[i], idx[(i + 1) % n], n0 + (i + 1) % n, n0 + i] for i in range(n)] + [[n0 + (i + 1) % n, n0 + i, len(vs) - 1] for i in range(n)], cs, n); b.done(m, CLOTH)
    b = Batch(); m.tag = 'box'                              # 掀過來的一角、裝布囊的帆布箱（蓋子半開）
    b.put([(X + 1.62, .03, Z - 1.27), (X + .82, .06, Z - 1.18), (X + 1.52, .06, Z - .50), (X + .98, .10, Z - .66), (X + 1.3, .115, Z - .95)], [[0, 1, 4], [1, 3, 4], [3, 2, 4], [2, 0, 4], [0, 1, 3, 2]], [mul(CANVAS, q) for q in (1.1, 1.3, 1.25, 1.45, 1.15)])
    x, z, yaw = X - .95, Z + .55, .25; b.box((x, .30, z), (1.05, .50, .68), rgb(0x6f7048), (0, yaw, 0), .97); b.done(m, CLOTH, False); b = Batch(); b.box((x + .03, .575, z), (1.10, .05, .73), rgb(0x7f7e55), (0, yaw + .06, .02)); m.tag = 'cloth'; b.done(m, CLOTH, False)
    b = Batch(); m.tag = 'rope'; c, s = math.cos(yaw), math.sin(yaw)
    for u in (-.3, .3):
        at = lambda px, py, pz: (x + px * c + pz * s, py, z - px * s + pz * c); b.strip([at(u, .08, .345), at(u, .54, .345), at(u, .612, .335), at(u, .612, -.335), at(u, .54, -.35), at(u, .08, -.35)], [(V((c, 0, -s)), V((0, 0, 1)) if i in (0, 1) else V((0, 1, 0)) if i in (2, 3) else V((0, 0, -1))) for i in range(6)], .06, .012, mul(STRAP, .85))
    for i, (cx, cz) in enumerate(((X + .25, Z + .75), (X + .95, Z + .35))):                                             # 盤好的操作繩
        for q in range(2): b.cord([(cx + (.22 - .045 * q) * math.cos(a), .075 + .034 * q, cz + (.22 - .045 * q) * math.sin(a)) for a in [math.tau * j / 8 + q for j in range(9)]], .024, mul(CORD, (.82, 1.05)[q]))
    b.done(m); b = Batch(); s_ = Batch(); m.tag = 'steel'   # 爆裂裝置：兩截圓筒夾在鋼纜上，飛機撞纜時把纜繩炸斷，連帶扯著小傘阻
    for i, (cx, cz) in enumerate(((X + .1, Z - .35), (X + .35, Z - .75), (X - .5, Z - .55))): q = .35 + .5 * i; u = V((math.cos(q), 0, math.sin(q))); o = V((cx, .115, cz)); b.cord([tuple(o - u * .19), tuple(o - u * .02)], .052, mul(OD, 1.15), 8); b.cord([tuple(o + u * .03), tuple(o + u * .17)], .052, rgb(0xa3a59a), 8); s_.cord([tuple(o - u * .34 + V((0, -.05, 0))), tuple(o + u * .32 + V((0, -.05, 0)))], .012, WIRE)
    b.done(m, STL); m.tag = 'wire'; s_.done(m)
    for i in range(4):                                       # 傑利罐
        m.tag = 'can' if i % 2 else 'can2'; b = Batch(); cx, cz, q = X + 1.98 + .02 * i, Z + .95 - .245 * i, rnd.uniform(-.1, .1); col = mul((OD, OD2, mul(OD, .85), mix(OD, RUST, .25))[i], 1.05); a = Euler((0, q, 0)).to_matrix(); f = lambda p: tuple(V((cx, 0, cz)) + a @ V(p))
        prof = [(-.17, 0), (.17, 0), (.17, .40), (.10, .465), (-.12, .465), (-.17, .42)]; vs = [f((p[0], p[1], w)) for w in (-.08, .08) for p in prof]; b.put(vs, [list(range(6)), list(range(6, 12))] + [[j, (j + 1) % 6, 6 + (j + 1) % 6, 6 + j] for j in range(6)], col)
        for w in (-.083, .083): b.put([f((px, py, w * z_)) for z_ in (.8, 1.12) for px, py in ((-.11, .07), (.11, .07), (.11, .34), (-.11, .34))], [[0, 1, 2, 3], [4, 5, 6, 7]] + [[j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j] for j in range(4)], mul(col, .82))
        b.cord([f((-.09, .455, 0)), f((-.075, .515, 0)), f((.045, .515, 0)), f((.06, .455, 0))], .014, col, 3); b.cord([f((.125, .425, 0)), f((.16, .475, 0))], .034, mul(col, .75), 6); b.done(m, STL, False)

def ground():
    m = Kit('balloon'); winch(m); wall(m); gas(m); tarp(m); return m
