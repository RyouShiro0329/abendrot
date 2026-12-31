# 防空氣球：1944 年 6 月諾曼第，美軍第 320 防空氣球營用的英製小型風箏氣球（Kite Balloon Mark VI）。
# 完整版（布囊三節、尾翼三片、吊索、壓載沙包、地面設備、洩氣殘骸，各自一個檔）和遠景版 balloon_far 都由這一支跑出來，外形、顏色、接縫位置只有一份（balloon_kit.py），改一處兩邊一起變。
#   blender --background --python tools/blender/balloon.py            全部重做（殘骸要跑布料模擬，約一分鐘）
#   blender --background --python tools/blender/balloon.py -- air far  只重做那幾組：air、ground、wreck、far
# 座標：x 左右（+x 左舷）、y 向上、z 往氣球頭。原點是吊繩收攏的鋼環；纜繩上端在索具底下 (0, -0.27, 0)，下端在絞盤捲筒前緣（balloon_ground.py，(0, 0.80, 0.24)）。
#
# 型號　通信兵照片 191713-S（1944-07-24，奧馬哈，第 320 營 A. Johnson 下士）布面上印著 K.B. Mk VI。同一張看得到伸縮縫上左右交叉的彈性繩與繩扣。
#   　　https://www.pritzkermilitary.org/node/556　https://www.docsteach.org/documents/document/balloon-battalion-normandy
# 尺寸　全長約 35 呎＝10.7 公尺、升到 2,000 呎以下（史密森航太博物館）；容積 3,000 立方呎出頭、1/8 吋鋼纜（migflug）。最粗 4.34 公尺是從 LST-357 猶他灘照片的側面高長比（.406）量的，這個外形算出來 3,540 立方呎。
#   　　https://airandspace.si.edu/stories/editorial/protecting-beaches-balloons-d-day-and-320th-barrage-balloon-battalion　https://migflug.com/afterburner/barrage-balloons-explained-320th-battalion-omaha-beach-1944/
#   　　有網頁寫 Mk VI 只有 1,240 立方呎，和 35 呎長、照片上人與氣球的比例都對不起來，沒有採用。
# 布面　銀灰鋁粉塗層、褐黃色接縫膠帶、長方形補片、繩耳圓補片、橢圓形充氣口蓋、尾端兩支充氣袖：IWM TR 1781（1944，諾曼第用的小型氣球，彩色）與 CNA 1744、CNA 4328（Mark VI，1943 薩萊諾、阿雅克肖）。
#   　　https://worldwar2inreview.blogspot.com/2025/09/barrage-balloons.html　頭部布兜的褶、尾段側面：https://warfarehistorynetwork.com/article/african-american-d-day-heroes/
# 估計　撕裂片與氣閥的位置、吊繩兩兩併成 Y 再收到鋼環的接法、尾翼的肋條與拉線（照片上的尾翼洩了氣會垂下來，所以是充氣的，但裡面怎麼分格看不到）。
# 不做的　廠牌銘牌只放色塊，不做文字、番號與徽章。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from balloon_kit import *
from balloon_ground import ground
from balloon_wreck import wreck

w_ = .032 / L                                            # 接縫膠帶的半寬（換算成全長的幾成）
CELLS = {'bagF': [[0., .004, .012, .028, .055 - w_], [.055 - w_, .055 + w_], [.055 + w_, .08, .11, .15, .2, .25, .3 - w_], [.3 - w_, .3]],
         'hull': [[.3, .3 + w_], [.3 + w_, .34, .39, .45, .51, .56, .6 - w_], [.6 - w_, .6]],
         'bagA': [[.6, .6 + w_], [.6 + w_, .64, .695, .75, .80, .845, .895, .945 - w_], [.945 - w_, .945 + w_], [.945 + w_, END]]}

def sink(t):
    """伸縮縫底下的布往裡凹多深"""
    s = lambda a, b, x: max(0., min(1., (x - a) / (b - a))); return .24 * s(.04, .08, t) * (1 - s(.74, .80, t))

def columns(t):
    """繞一圈的直條：[(顏色種類, [(角度, 離表面多遠)…])…]，首尾相接"""
    h = tape_w(t); e = [gap(t)] + list(SEAMS); out = []
    for i in range(6):
        a, b = e[i] + h, e[i + 1] - h; n = 3 if i < 3 else 2; out += [('strap' if i == 0 else 'tape', [(e[i] - h, 0.), (a, 0.)]), ('cloth', [(a + (b - a) * k / n, 0.) for k in range(n + 1)])]
    half = out; back = [(k, [(-a, o) for a, o in q[::-1]]) for k, q in half[::-1]]
    return half + [('tape', [(180 - h, 0.), (180 + h, 0.)])] + [(k, [(360 + a, o) for a, o in q]) for k, q in back] + [('floor', [(360 - e[0] + h, 0.), (360, -sink(t)), (360 + e[0] - h, 0.)])]

def scuffed(zone, a):
    """這一節的這一瓣是不是磨舊的：三節錯開，相鄰兩瓣不會都舊，背脊少、兩側與肚子多"""
    a = (a + 180) % 360 - 180; e = [0, *SEAMS]; i = next(k for k in range(1, 7) if abs(a) <= e[k]); return i in {('bagF', 1): (1, 3), ('bagF', 0): (2, 4), ('hull', 1): (2, 4), ('hull', 0): (1, 3), ('bagA', 1): (1, 3), ('bagA', 0): (2, 5)}[zone, int(a >= 0)]

def bag_part(m, zone):
    """布囊的一節：縱向每一瓣、每一條接縫各有自己的法線，接縫才會是一道摺痕。兩頭是往裡凹的深色內襯：旁邊那一節被打掉時看得到空的布囊裡面"""
    m.zone, m.tag = zone, 'skin'; vs = []; fs = []; cs = []; cells = CELLS[zone]; worn = set()
    for rows in cells:
        ring = len(rows) == 2 and rows[1] - rows[0] < 3 * w_
        for j, (kind, _) in enumerate(columns(rows[0])):
            n0 = len(vs); k = 0
            for t in rows:
                q = columns(t)[j][1]; k = len(q)
                for a, o in q:
                    vs.append(G(*skin(t, a, o))); c = paint(t, a)
                    cs.append(mix(c, TAPE, .72) if kind == 'tape' or (ring and kind == 'cloth') else mix(c, STRAP, .55) if kind == 'strap' and .1 < t < .81 else mul(GRIME, .55) if kind == 'floor' and .06 < t < .79 else c)
            n1 = len(fs); fs += [f for i in range(len(rows) - 1) for x in range(k - 1) for f in quads([[n0 + i * k + x, n0 + i * k + x + 1, n0 + (i + 1) * k + x + 1, n0 + (i + 1) * k + x]])]
            if kind == 'cloth' and not ring and scuffed(zone, columns(rows[0])[j][1][1][0]): worn |= set(range(n1, len(fs)))
    for t, deep, flip in ((cells[0][0], .7, False), (cells[-1][-1], -.7 if zone != 'bagA' else .0, True)):
        if t == 0: continue
        loop = [G(*skin(t, a, o)) for _, q in columns(t) for a, o in q[:-1]]; n0 = len(vs); vs += loop + [G(*W(0, middle(t), t * L + deep))]; cs += [mul(LINER, .75 + .5 * (i % 2)) for i in range(len(loop))] + [mul(LINER, .45)]
        fs += [[n0 + len(loop), n0 + (i + 1) % len(loop), n0 + i] if not flip else [n0 + len(loop), n0 + i, n0 + (i + 1) % len(loop)] for i in range(len(loop))]
    m.add(vs, fs, cs, PLAIN); SCUFF[id(vs)] = (vs, worn)

def sheet(m, rows, n, wide, out, col, base, kind=PLAIN):
    """蓋在伸縮縫上的一塊布：rows 是每一列的 t，n 是橫向幾格，wide(t) 半寬幾度，out(t, u, i, k) 離表面多遠。底下收到 base 深，是封閉的"""
    vs = []; cs = []; k = n + 3
    for i, t in enumerate(rows):
        for j in range(n + 1): u = 2 * j / n - 1; vs.append(G(*skin(t, u * wide(t), out(t, u, i, j), True))); cs.append(col(t, u, i, j))
        for u in (1, -1): vs.append(G(*skin(t, u * wide(t), base, True))); cs.append(LINER)
    fs = [f for i in range(len(rows) - 1) for j in range(k) for f in quads([[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j]])]
    ends = [[i * k + n + 1, i * k + j, i * k + j + 1] for i in (0, len(rows) - 1) for j in range(n)] + [[i * k + n + 1, i * k + n + 2, i * k] for i in (0, len(rows) - 1)]
    a = len(ends) // 2; first = ends[:n] + [ends[2 * n]]; last = ends[n:2 * n] + [ends[2 * n + 1]]
    m.add(vs, fs + [f[::-1] for f in first] + last, cs, kind)


def gore(m):
    """肚子底下的伸縮縫：布一褶一褶收在裡面，外面用彈性繩左右來回拉住；氫氣膨脹時這一道會撐開"""
    rnd = random.Random(4); fold = lambda t: min(1., max(0., (t - .28) / .2))
    def out(t, u, i, j): return -.17 * (1 - fold(t)) * (1 - u ** 4) - .035 * fold(t) * (1 - u ** 2) + (0 if abs(u) > .99 else (-1) ** j * .032 + rnd.uniform(-.008, .008) + (.045 * fold(t) * (1 - u * u) if i % 2 else 0.))
    def col(t, u, i, j): return mul(mix(SILVER, GRIME, .45), (.70 if j % 2 else .92) + rnd.uniform(-.05, .05) + (.10 if i % 2 and t > .4 else 0.))
    for zone, a, b in (('bagF', .10, .3), ('hull', .3, .6), ('bagA', .6, .8)):
        m.zone, m.tag = zone, 'gore'; at = sorted([t for t in TOGGLES if a + .004 < t < b - .004] + [(p + q) / 2 for p, q in zip(TOGGLES, TOGGLES[1:]) if p > .4 and a + .004 < (p + q) / 2 < b - .004] + [a, b])
        sheet(m, at, 4 if zone == 'bagA' else 6, lambda t: gap(t) * .98, lambda t, u, i, j: out(t, u, round((t - .1) * 1e4) if t in (a, b) else i, j), col, -.36)
        m.tag = 'lace'; c = Batch(); g = Batch()
        for i, t in enumerate(TOGGLES):
            if not a <= t < b: continue
            for sd in SIDES:                               # 繩耳：縫在邊條上的小布舌，尖端朝中間
                e = gap(t); g.put([near(t, sd * e, z, sd * x, o) for z, x, o in ((-.04, .075, .0), (.04, .075, .0), (0, -.11, .005), (0, .03, .055))], [[0, 1, 3], [1, 2, 3], [2, 0, 3], [0, 2, 1]], mul(STRAP, rnd.uniform(.92, 1.12)), 1)
            if i + 1 == len(TOGGLES): break
            n = TOGGLES[i + 1]; loose = (1 - fold(t)); cross = SIDES if i < 9 or i % 4 == 0 else (SIDES[i % 2],)
            for sd in cross:
                end = n if i < 9 or i % 4 == 0 else t + (n - t) * .3; lift = .035 + (.05 * loose * (1 if sd > 0 else .4)); hang = [near(t, sd * gap(t), 0, -sd * .07, .035)]
                hang += [skin(t + (end - t) * (u + 1) / 2, -sd * u * gap(t) * .8, lift * (1 + .5 * (1 - u * u)) + (.0 if abs(u) > .5 else .01), True) for u in ((0.,) if loose < .5 else (-.4, .4))] + [near(end, -sd * gap(end), 0, sd * .07, .035)]
                c.cord(hang, .0165, mul(CORD, rnd.uniform(.82, 1.05)))
        g.done(m); c.done(m)
        s = Batch(); at = [t for t in TOGGLES if max(a, .2) <= t <= b][::2]                      # 中間那條白織帶
        s.strip([skin(t, 0, .062, True) for t in at], [(V((1, 0, 0)), face(t, 0)[1]) for t in at], .05, .012, mul(CORD, 1.08)); s.done(m)
    m.zone, m.tag = 'bagF', 'gore'                          # 最前面的布兜：布從頭部收攏過來，一道一道的褶，後緣是一條橫的滾邊
    span = lambda t: gap(t) * (.9 + .16 * min(1., (t - .03) / .05)); lift = lambda t: math.sin(max(.0, min(1., (t - .018) / .082)) * math.pi * .62)
    sheet(m, [.016, .032, .05, .07, .092, .116], 12, span, lambda t, u, i, j: -.015 + (.17 * (1 - abs(u) ** 2.6) + (.035 if j % 2 else -.02) * (abs(u) < .99)) * lift(t), lambda t, u, i, j: mul(paint(t, u * 10), 1. + (.04 if j % 2 else -.28) * min(1., max(0., t - .02) / .05)), -.30)
    c = Batch(); c.cord([skin(.1175, u * span(.117), .02 + .15 * (1 - abs(u) ** 2.6), True) for u in (-1, -.7, -.35, 0, .35, .7, 1)], .026, TAPE); m.tag = 'lace'; c.done(m)

def rope_patch(b, r, t, a, size=.24, rays=6, seed=0, col=None):
    """繩耳的補強布：圓片、褐色滾邊、拉緊的皺褶從它往外散開，中間一個繩圈"""
    rnd = random.Random(seed); b.decal(t, a, disc(size, 9), TAPE, .016); b.decal(t, a, disc(size * .82, 9, turn=.5), col or mix(SILVER, rgb(0xd8d9d0), .5), .03)
    for i in range(rays): q = math.tau * (i + rnd.uniform(-.25, .25)) / rays; s0, s1 = size * 1.12, size * rnd.uniform(2.3, 3.6); b.ridge(t, a, s0 * math.cos(q), s0 * math.sin(q), s1 * math.cos(q), s1 * math.sin(q), .075, .03, paint(t, a))
    ax, up = face(t, a); p = V(skin(t, a, .035)); r.cord([tuple(p + ax * x + up * y) for x, y in ((-.05, -.03), (-.045, .06), (0, .1), (.045, .06), (.05, -.03))], .018, CORD)

def frame(b, t0, t1, a, wide, col, bar=.035, n=3, inner=None):
    """貼在布面上的長方形補片：褐色膠帶框、中間的布低一點"""
    for wd, o, c in ((wide / 2 + bar, .014, TAPE), (wide / 2, .026, inner or col)):
        e = 0 if c is not TAPE else bar / L; at = [t0 - e + (t1 - t0 + 2 * e) * i / n for i in range(n + 1)]
        vs = [near(t, a, 0, x, o) for t in at for x in (-wd, wd)] + [near(t, a, 0, 0, -.08) for t in at]; k = n + 1
        b.put(vs, [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(n)] + [f for i in range(n) for f in ([i * 2, i * 2 + 2, 2 * k + i + 1, 2 * k + i], [i * 2 + 1, i * 2 + 3, 2 * k + i + 1, 2 * k + i])] + [[0, 1, 2 * k], [2 * n, 2 * n + 1, 3 * k - 1]], c, 2 * n + 2)


def dress(m):
    """布面上縫的、貼的、磨掉的"""
    for zone in ('bagF', 'hull', 'bagA'):
        m.zone = zone; b = Batch(); r = Batch(); rnd = random.Random(zone); lo, hi = CELLS[zone][0][0], CELLS[zone][-1][-1]
        for i, (z, t, a) in enumerate(HAND):
            if z == zone: [rope_patch(b, r, t, sd * a, .23, 7, i * 2 + (sd > 0)) for sd in SIDES]
        for i, (z, t) in enumerate(LOAD):
            if z == zone:
                for sd in SIDES:                           # 吃力的繩耳：菱形補強布，兩層
                    a = sd * load_a(t); b.decal(t, a, [(-.34, 0), (0, .2), (.34, 0), (0, -.2)], TAPE, .016); b.decal(t, a, [(-.27, 0), (0, .15), (.27, 0), (0, -.15)], mix(paint(t, a), STRAP, .45), .032)
                    for q in (.5, 1.2, 1.9): b.ridge(t, a, .4 * math.cos(q * sd + 0), sd * .26 * math.sin(q), 1. * math.cos(q * sd), sd * .75 * math.sin(q), .08, .03, paint(t, a))
        for _ in range(9):                                 # 鋁粉磨掉的斑、擦傷、補過的小洞
            t, a = rnd.uniform(max(lo, .05) + .03, min(hi, .93) - .02), rnd.choice(SIDES) * rnd.uniform(48, 172); s = rnd.uniform(.07, .19); k = rnd.random()
            pts = [(z * rnd.uniform(.6, 1.5), x * rnd.uniform(.6, 1.1)) for z, x in disc(s, 6)]
            b.decal(t, a, pts, mix(paint(t, a), WORN, .75) if k < .6 else mix(paint(t, a), rgb(0xd3d6d2), .6), .018)
        for _ in range(9):                                 # 雨水從接縫往下帶的灰痕
            t = rnd.uniform(max(lo, .08) + .02, min(hi, .92) - .02); sd = rnd.choice(SIDES); a = rnd.choice((66, 95, 124)); d = rnd.uniform(.4, 1.); q = rnd.uniform(.025, .045)
            b.put([near(t, sd * a, z, -sd * x, o) for z, x, o in ((-q, .04, .016), (q, .04, .016), (q * .7, d * .6, .03), (0, d, .012), (0, d * .4, -.1))], [[0, 1, 2], [0, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], mix(paint(t, sd * a), GRIME, .3), 4)
        n = 10 if zone == 'bagF' else 14                    # 伸縮縫兩側被彈性繩扯出來的皺褶，長短交錯
        for i in range(n): t = max(lo, .13) + (min(hi, .78) - max(lo, .13)) * (i + rnd.uniform(.2, .8)) / n; sd = SIDES[i % 2]; b.ridge(t, sd * gap(t), 0, sd * .1, rnd.uniform(-.2, .2), sd * (rnd.uniform(.35, .6) if i % 4 < 2 else rnd.uniform(.8, 1.25)), .11, .04, paint(t, sd * gap(t)))
        m.tag = 'skin'; b.done(m, smooth=False); b = Batch()
        if zone == 'bagF':
            frame(b, .222, .288, 80, .2, paint(.25, 80), inner=mul(paint(.25, 80), 1.07))                      # 側面的長方形補片
            for i in range(8): t, sd = .035 + .021 * (i // 2), SIDES[i % 2]; b.ridge(t, sd * gap(t), 0, sd * .16, -.05 - .035 * i, sd * (.75 + .3 * (i // 2 % 2)), .055, .03, paint(t, sd * 28))      # 頭部往布兜收攏的褶
        if zone == 'hull':
            for sd in SIDES: b.decal(.325, sd * 62, [(-.25, -.16 * sd), (.12, -.2 * sd), (.3, .24 * sd), (-.02, .3 * sd)], TAPE, .016); b.decal(.325, sd * 62, [(-.19, -.11 * sd), (.08, -.14 * sd), (.22, .19 * sd), (-.01, .23 * sd)], mix(SILVER, WORN, .3), .03)
            frame(b, .375, .53, 138, .2, None, inner=rgb(0x6b4238))                                             # 撕裂片
            frame(b, .43, .52, gap(.47) + 9 + 6, .15, None, .02, inner=rgb(0x5d6263))                           # 廠牌銘牌的位置：只放色塊
        if zone == 'bagA':
            for t in (.765, .885):
                for sd in SIDES:                           # 橢圓形的充氣口蓋，中間一道橫條
                    k = .8 if t > .8 else 1.; b.decal(t, sd * 80, [(z * 1.55 * k, x * k) for z, x in disc(.13, 10)], rgb(0x4a4a40), .02); b.decal(t, sd * 80, [(z * 1.55 * k, x * k) for z, x in disc(.09, 10)], rgb(0xb3b6ad), .034)
                    b.decal(t, sd * 80, [(-.025, -.09 * k), (.025, -.09 * k), (.025, .09 * k), (-.025, .09 * k)], rgb(0x4a4a40), .046)
        m.tag = 'patch'; b.done(m, smooth=False); m.tag = 'rope'; r.done(m)
    m.zone, m.tag = 'hull', 'steel'                          # 氣閥：脹太滿時自己放氣
    o, (ax, up) = V(skin(.45, -138)), face(.45, -138); at = lambda h: tuple(o + up * h); drum(m, at(-.05), at(.045), .2, rgb(0x6f7374), STL, 12); drum(m, at(.03), at(.1), .13, rgb(0x8c8f8b), STL, 10); drum(m, at(.09), at(.15), .045, rgb(0x9a7a45), PLAIN, 6)

def fin(m, zone, turn, tag=None, far=False):
    """充氣的尾翼：前緣後掠、前後緣都往裡凹，裡面的肋條把布勒成一瓣一瓣；翼根有一圈裙邊縫在布囊上"""
    m.zone = zone; tag = tag or zone; ch = [0, .5, 1.] if far else [0, .08, .20, .33, .42, .58, .67, .80, .92, 1.]; rib = {.33, .67}; n = len(ch)
    q = math.radians(turn); e = (math.sin(q), -math.cos(q)); s = (math.cos(q), math.sin(q)); T0, T1, SPAN = .826, .962, 2.4
    loop = [(k, 1) for k in range(n)] + [(k, -1) for k in range(n - 2, 0, -1)]
    def thick(c, v): return (.155 * (1 - v) ** .8 + .022) * (4 * c * (1 - c)) ** .5 * (.62 if c in rib else 1.)
    def at(c, v, w):
        t = T0 + (T1 - T0) * c; root = radius(t); tip = radius(.90) + SPAN; d0 = t * L; d1 = (1.012 + .012 * (c - .5)) * L; bow = math.sin(math.pi * min(1., v)) * .13
        d = d0 + (d1 - d0) * v + bow * (1 - c) - bow * .9 * c + .015 * math.sin(v * 9 + c * 5); rho = root + (tip - root) * v; x = e[0] * rho + s[0] * w; y = e[1] * rho + s[1] * w + middle(min(1., d / L)); return W(x, y, d)
    def loose(c, sd, grow, out):
        t = T0 + (T1 - T0) * c + (c - .5) * 2 * grow / L; w = thick(c, 0) + grow * (1 if 0 < c < 1 else 0); return near(t, turn, 0, sd * w, out)
    if far:
        vs = [G(*at(ch[k], v, sd * thick(ch[k], v) * .8)) for v in (-.04, .5) for k, sd in loop] + [G(*at(.5, 1.01, 0))]; k = 4
        m.tag = tag; m.add(vs, quads([[j, (j + 1) % k, k + (j + 1) % k, k + j] for j in range(k)] + [list(range(k))[::-1]]) + [[k + j, k + (j + 1) % k, 2 * k] for j in range(k)], [mix(paint(.87, turn + (30 if j % 4 == 1 else -30 if j % 4 == 3 else 0)), SILVER, .4) for j in range(2 * k)] + [TAPE], PLAIN); return
    rows = [[loose(ch[k], sd, .0, -.14) for k, sd in loop], [loose(ch[k], sd, .085, .014) for k, sd in loop], [at(ch[k], .045, sd * (thick(ch[k], 0) + .015)) for k, sd in loop]] + [[at(ch[k], v, sd * thick(ch[k], v)) for k, sd in loop] for v in (.16, .34, .55, .77, .96)] + [[at(.5 + (ch[k] - .5) * .6, 1., sd * .012) for k, sd in loop]]
    k = len(loop); vs = [G(*p) for r in rows for p in r]; sun = lambda i, j: paint(.86 + .004 * i, turn + (30 if loop[j][1] > 0 else -30) + i * 4)
    tone = lambda i, j: mix(sun(i, j), TAPE, .75) if i in (1,) else mul(mix(sun(i, j), SILVER, .4), (.86 if ch[loop[j][0]] in rib else 1.) * (.97 + .06 * (loop[j][0] % 3 == 1)))
    m.tag = tag; m.add(vs, [f for i in range(len(rows) - 1) for j in range(k) for f in quads([[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j]])] + quads([list(range(k))[::-1], [(len(rows) - 1) * k + j for j in range(k)]]), [tone(i, j) for i in range(len(rows)) for j in range(k)], PLAIN)
    m.tag = 'fin'; b = Batch(); V_ = (.05, .16, .34, .55, .77, .97)
    for c, r in ((0, .019), (1, .019)): b.cord([at(c, v, 0) for v in V_ + (1.,)], r, TAPE)                      # 前後緣的滾邊繩
    side = V((s[0], s[1] * math.cos(TILT), -s[1] * math.sin(TILT)))
    for c in sorted(rib):                                    # 肋條縫線上的膠帶
        for sd in SIDES: p = [at(c, v, sd * (thick(c, v) + .006)) for v in V_]; ax = [(V(at(c + .03, v, 0)) - V(at(c - .03, v, 0))).normalized() for v in V_]; b.strip(p, [(x, side * sd) for x in ax], .045, .007, mix(TAPE, SILVER, .3))
    tip = V(at(.5, 1., 0)); out = (tip - V(at(.5, .8, 0))).normalized(); b.cord([tuple(tip - out * .06), tuple(tip + out * .12), tuple(tip + out * .2 + V((0, -.1, -.03)))], [.03, .02, .012], rgb(0xb9a659))      # 翼尖的繩頭
    b.done(m); w = Batch(); m.tag = 'wire'                   # 翼面拉線：從翼面兩側拉到布囊上
    for sd in SIDES: pad = lambda h, z=0., x=0.: near(.765, turn + sd * 27, z, x, h); w.cord([at(.17, .36, sd * thick(.17, .36)), pad(.01)], .012, mul(CORD, .8)); w.fan(pad(.022), [pad(.02, z_, x_) for z_, x_ in disc(.06, 5)], pad(-.1), TAPE)
    w.done(m)

def turned(m, rows, col, n, kind=PLAIN, y=0., smooth=True, tilt=0.):
    """繞著氣球中軸車出來的東西：rows＝[(離頭幾公尺, 半徑)…]，半徑可以是每個角度一個"""
    vs = []; cs = []
    for i, (d, r) in enumerate(rows):
        for j in range(n): q = math.tau * (j + .5) / n; rr = r[j % len(r)] if isinstance(r, tuple) else r; vs.append(G(*W(rr * math.sin(q), y + tilt * (d - rows[0][0]) - rr * math.cos(q), d))); cs.append(col[i] if isinstance(col, list) else col)
    m.add(vs, [f for i in range(len(rows) - 1) for j in range(n) for f in quads([[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j]])] + quads([list(range(n))[::-1], [(len(rows) - 1) * n + j for j in range(n)]]), cs, kind, smooth)

def tail(m):
    """尾端：收口的褶邊、尾環、兩支充氣袖（充氣時套在管子上，平常綁起來）"""
    m.zone, m.tag = 'bagA', 'tail'; y = middle(END); r = radius(END); d = END * L
    turned(m, [(d - .16, r + .07), (d - .06, (r + .13, r + .04)), (d + .03, (r + .12, r + .03)), (d + .05, r * .9)], [paint(.93, 90), mul(SILVER, 1.12), mul(SILVER, .98), GRIME], 24, y=y)
    turned(m, [(d + .02, r + .02), (d + .07, r + .045), (d + .115, r + .02), (d + .12, r + .005), (d + .30, r * .64), (d + .40, .19)], [TAPE, mix(TAPE, rgb(0xa9792f), .4), TAPE, paint(.95, 100), mul(paint(.95, 100), 1.05), mul(SILVER, .86)], 12, y=y)
    for x, yy, lng, rr, down in ((0, y + .02, .62, .15, .05), (.02, y - .21, .34, .115, -.45)):
        turned(m, [(d + .2, rr * 1.12), (d + .3 + lng * .5, rr * .93), (d + .3 + lng * .82, rr), (d + .3 + lng, rr * 1.12)], [paint(.9, 100), mul(SILVER, .95), TAPE, mul(SILVER, 1.05)], 8, y=yy, tilt=down)
        e = d + .3 + lng; turned(m, [(e - .02, rr * .86), (e + .006, rr * .86)], rgb(0x2b2a26), 8, y=yy + down * (lng + .1), smooth=False)
    c = Batch()
    for i in range(3): q = 2.1 * i + .5; c.cord([W(.15 * math.sin(q), y + .03 - .15 * math.cos(q), d + .3 + .62 * .82), W(.2 * math.sin(q), y - .1 - .15 * math.cos(q), d + .85 + .05 * i), W(.24 * math.sin(q), y - .45 - .1 * i, d + .9)], .013, CORD)
    m.tag = 'rope'; c.done(m)

def rig(m):
    """吊索：八條吊繩兩兩併成四條，收在一個鋼環上；鋼環底下是轉環與接纜繩的索具。六條手持操作繩沿著布面垂下來"""
    m.zone = 'rig'; c = Batch(); f = Batch(); ring = V((0, .1, 0)); m.tag = 'rope'
    for sd in SIDES:
        top = [V(skin(t, sd * load_a(t), .03)) for _, t in LOAD]
        for i in (0, 2):
            y = (top[i] + top[i + 1]) / 2 * .42 + ring * .58; [c.cord([tuple(p + (p - y).normalized() * .03), tuple(y)], .025, CORD) for p in top[i:i + 2]]; c.cord([tuple(y), tuple(ring + V((sd * .05, 0, .06 if i == 0 else -.06)))], .03, mul(CORD, .92))
            f.cord([tuple(y + (y - ring).normalized() * q) for q in (-.12, 0, .12)], [.026, .054, .026], rgb(0x6b6e6c), 4)
            for p in top[i:i + 2]: d = (y - p).normalized(); f.cord([tuple(p + d * q) for q in (.03, .22)], [.042, .026], rgb(0x7d7f7b), 3)       # 套環與紮線
        for i, (_, t, a) in enumerate(HAND):
            rnd = random.Random(i * 5 + sd); eq = 86; p = V(skin(t, sd * eq, .05)); low = (-1.5, -2.1, -1.2)[i] - .35 * (sd > 0); n = 5; way = rnd.uniform(-.25, .25)
            line = [skin(t, sd * a, .09), skin(t, sd * (a + eq) / 2, .03), tuple(p)] + [(p.x + sd * .04 * k + .07 * math.sin(k * 1.4 + i), p.y + (low - p.y) * (k + 1) / n, p.z + way * (k + 1) / n + .06 * math.cos(k * 1.9 + sd)) for k in range(n)]
            c.cord(line, .024, mul(CORD, rnd.uniform(.9, 1.08))); e = V(line[-1])                              # 尾端盤成一把
            for k in range(1): c.cord([tuple(e + V((.10 * math.sin(q + k), -.2 + .24 * math.cos(q), (.05 + .05 * k) * math.cos(q * 1. + k * 2) + .06 * k))) for q in [math.tau * j / 6 + .35 for j in range(7)]], .021, CORD)
            f.cord([tuple(e + V((0, .05, 0))), tuple(e + V((0, -.03, 0)))], .035, mul(STRAP, .8), 4)
    c.done(m); m.tag = 'steel'; f.done(m, STL)
    tyre(m, tuple(ring), .095, .024, 'z', rgb(0x777a78), STL, 8, 4)
    s = Batch(); s.cord([(0, .035, 0), (0, -.02, 0), (0, -.05, 0), (0, -.17, 0), (0, -.2, 0), (0, -.27, 0)], [.03, .035, .058, .058, .03, .024], rgb(0x55585a), 8); s.done(m, STL)
    s = Batch(); s.cord([(0, -.085, 0), (0, -.115, 0)], .066, rgb(0xa07e42), 8); s.cord([(-.075, .02, 0), (.075, .02, 0)], .017, rgb(0x8a8d8a), 5); s.done(m, PLAIN)
    red = Batch(); a = skin(.53, 138, .04); red.cord([a, skin(.53, 112, .02), skin(.52, 86, .04), skin(.50, 62, .05), (.35, .75, -.55), (.06, .12, -.03)], .017, rgb(0x7f3a2e)); m.tag = 'wire'; red.done(m)       # 撕裂繩：一拉就把撕裂片扯開

def bag_of_sand(b, x, y, z, s=1., lean=0.):
    """壓載沙包：帆布縫的水滴形袋子，袋口紮起來"""
    n = 7; vs = [(x + lean * h + r * s * math.cos(q) * 1.1, y + h * s, z + r * s * math.sin(q) * .9) for h, r in ((0, .11), (.05, .165), (.2, .175), (.36, .115), (.44, .04), (.5, .055)) for q in [math.tau * i / n + h for i in range(n)]]
    cs = [mul(rgb(0x7b7355), k) for k in (.62, .82, 1., 1.08, .8, 1.15) for i in range(n)]
    b.put(vs, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(5) for j in range(n)] + [list(range(n)), [5 * n + j for j in range(n)]], cs)

def ballast(m):
    """收放氣球時掛在繩結上壓重的沙包（1944 年照片上手邊就吊著一袋）；升空的時候不裝"""
    m.zone = 'ballast'; b = Batch(); c = Batch()
    for x, y, z, ln in ((.34, -1.55, .12, .05), (-.3, -1.9, -.1, -.04)): bag_of_sand(b, x, y, z); c.cord([(x * .15, .06, z * .3), (x * .8, y * .5, z * .8), (x, y + .47, z)], .017, CORD); c.cord([(x - .05, y + .47, z), (x + .05, y + .43, z)], .03, CORD, 4)
    m.tag = 'sand'; b.done(m, CLOTH); m.tag = 'rope'; c.done(m)

def balloon():
    m = Kit('balloon')
    for z in ('hull', 'bagF', 'bagA'): bag_part(m, z)
    gore(m); dress(m); tail(m)
    for z, turn in (('finB', 0), ('finL', 120), ('finR', 240)): fin(m, z, turn)
    rig(m); ballast(m); return m

def far():
    """遠景版（60 公尺以外、同時十幾顆）：外形、顏色、編號都查同一份表，只是格子變粗、貼片與繩扣不做；看起來要和完整版一樣"""
    m = Kit('balloon'); m.zone = 'far'; m.tag = 'skin'; ts = [.004, .03, .075, .16, .30, .45, .60, .71, .80, .87, END]; col_ = [38, 66, 95, 128, 155, 180, -155, -128, -95, -66, -38]; vs = []; cs = []
    for t in ts:
        for a in [gap(t)] + col_ + [-gap(t)]: b = min(max(abs(a), gap(t)), 180) * (1 if a >= 0 else -1); vs.append(G(*skin(t, b, -.01, True))); cs.append(mix(paint(t, b), TAPE, .03))
    k = len(col_) + 2; belly = lambda t: mul(mix(SILVER, GRIME, .5), .74) if .12 < t < .8 else mul(paint(t, 0), .9)
    fs = [f for j in range(len(ts) - 1) for i in range(k - 1) for f in quads([[j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i]])]
    base = len(vs); vs += [vs[j * k + i].copy() for j in range(len(ts)) for i in (k - 1, 0)]; cs += [belly(t) for t in ts for _ in range(2)]; fs += [f for j in range(len(ts) - 1) for f in quads([[base + 2 * j, base + 2 * j + 1, base + 2 * j + 3, base + 2 * j + 2]])]      # 伸縮縫：深色的一條
    y, d = middle(END), END * L; ring = [(len(ts) - 1) * k + i for i in range(k)]; vs += [vs[0].lerp(vs[6], .5), G(*W(0, y, d + .42))]; cs += [paint(.01, 90), mul(SILVER, .9)]; fs += [[len(vs) - 2, (i + 1) % k, i] for i in range(k)] + [[len(vs) - 1, q, ring[(i + 1) % k]] for i, q in enumerate(ring)]
    e = [gap(.5)] + col_; SCUFF[id(vs)] = (vs, {2 * (j * (k - 1) + i) + h for j, t in enumerate(ts[1:-1], 1) for i in range(k - 1) for h in (0, 1) if scuffed('bagF' if t < .3 else 'hull' if t < .6 else 'bagA', ((e[i] + 360) % 360 + ((col_ + [-e[0]])[i] + 360) % 360) / 2)})
    m.add(vs, fs, cs, PLAIN); b = Batch(); up = lambda t, a: V(face(t, a)[1])                      # 看得出來的膠帶只剩兩圈環縫、側面與背脊的縱縫；撕裂片那一條深紅也留著
    for t in (.30, .60): a = [gap(t)] + col_ + [-gap(t)]; b.strip([skin(t, q, -.005, True) for q in a], [((V(skin(t + .01, q, 0, True)) - V(skin(t - .01, q, 0, True))).normalized(), up(t, q)) for q in a], .075, .04, TAPE)
    for q in (95, 180, -95): b.strip([skin(t, q, -.005, True) for t in ts[1:-1]], [(face(t, q)[0], up(t, q)) for t in ts[1:-1]], .075, .04, TAPE)
    red = [.385, .45, .53]; b.strip([skin(t, 138, -.02, True) for t in red], [(face(t, 138)[0], up(t, 138)) for t in red], .30, .03, rgb(0x6b4238)); b.done(m, smooth=False)
    m.tag = 'tail'; b = Batch(); b.cord([W(0, y + .02, d + .2), W(0, y + .02, d + .92)], .15, mul(SILVER, .92), 3); b.done(m)
    for zone, turn in (('finB', 0), ('finL', 120), ('finR', 240)): fin(m, 'far', turn, zone, True)
    m.tag = 'rope'; c = Batch(); knot = V((0, .08, 0))
    for sd in SIDES:
        top = [V(skin(t, sd * load_a(t), .0, True)) for _, t in LOAD]
        for i in (0, 2): y_ = (top[i] + top[i + 1]) / 2 * .42 + knot * .58; [c.cord([tuple(p), tuple(y_)], .024, CORD) for p in top[i:i + 2]]; c.cord([tuple(y_), tuple(knot)], .034, mul(CORD, .92))
        for i, (_, t, a) in enumerate(HAND): p = V(skin(t, sd * 88, .03, True)); low = (-1.5, -2.1, -1.2)[i] - .35 * (sd > 0); c.cord([tuple(p), (p.x + sd * .2, low - .1, p.z + (.3, -.2, .25)[i])], .022, CORD)
    c.cord([(0, .14, 0), (0, -.27, 0)], .05, rgb(0x5d6062), 4); c.done(m); return m

if __name__ == '__main__':
    pick = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []                 # 後面加 air、ground、wreck、far 就只重做那一組
    out = [q for k, f in (('air', balloon), ('ground', ground), ('wreck', wreck), ('far', far)) if not pick or k in pick for q in f().split()]
    for q in out: q.name = 'balloon_' + q.name
    export(out, 'allies', trim)
