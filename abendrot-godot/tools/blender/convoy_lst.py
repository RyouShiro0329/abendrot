# 美國戰車登陸艦 LST(2)，照 1944 年 6 月在諾曼第的 LST-357、LST-325、LST-388。用法見 convoy.py。
#   全長 99.9、寬 15.2、滿載吃水艏 2.5／艉 4.3 公尺；兩具柴油機各 900 馬力、雙軸雙舵；LCVP 2～6 艘、40 公厘砲 6 門、20 公厘砲 6 門；早期用升降機把車吊到主甲板：https://en.wikipedia.org/wiki/LST_Mk.2
#   坦克甲板長 70.1、寬 9.1、高 3.7 公尺；艏跳板 7.0×4.95、坦克甲板開口高 3.96、寬 4.57 公尺；艏門每片 7.3×4.55 公尺：LST-325 的說明 https://insidelst.com/bowdoor_ramp.htm 、https://npgallery.nps.gov/GetAsset/25db0339-8f31-4cf8-890a-b3aef166df40
#   上層結構的位置與高度量自 LST-388 的側面，艉部砲座看同一張近處的 LST-325（1944 年 6 月 12 日，80-G-252797）https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/events/wwii-eur/normandy/normandy.htm
#   三對吊艇架、浮筏、攀爬網、砲座、列板線、水線黑帶、打開的艏門（鉸鏈跟著船頭往前斜）與放下的跳板：猶他灘上的 LST-357
#   船尾照 LST-357 的側面與 LST-325 的近照：船底最後 6 公尺收到水線、螺旋槳離船頭約 96～97 公尺、後面各一片大舵、中央一片艉鰭、舷側一道帶斜撐的護欄、最後面的砲座站在柱子上、欄杆上一具浮筏。
#   柴油機 GM 12-567：V 型 12 汽缸、夾角 45 度、900 馬力：https://en.wikipedia.org/wiki/EMD_567
#   卡車 GMC CCKW 353：帶絞盤的長 6.86、寬 2.24、高 2.77 公尺（這裡是不帶絞盤的，長 6.6 是估計）：https://en.wikipedia.org/wiki/GMC_CCKW 。半履帶車 M3A1：含車頭滾筒長 6.17、寬 2.22、高 2.26 公尺，副駕駛座上方是機槍環架，履帶上方有地雷架：https://en.wikipedia.org/wiki/M3_half-track
#   估計的：車輛的排法、升降機與艙口的位置、坦克甲板艏段往下斜到跳板的坡度、輪機艙的位置與裡面、艇架與絞車的細節、舵機、艉錨的掛法、發煙機，艉部四座 40 公厘砲的左右位置。
#   挪動的：艏跳板做 6.5 公尺（短 0.5），往前斜 60 度收起來，才塞得進艏樓甲板底下。三對吊艇架做滿六艘 LCVP（2～6 艘都有，LST-357 是六艘）。
from convoy_kit import *
from convoy_craft import BOFORS, bofors, bofors_g, lcvp_hull, lcvp_ramp, oerlikon20
from ships_guns import extrude

HULLC, UP, PALE, DIM, DECKC, LC = rgb(0x5d6971), rgb(0x8c9698), rgb(0x9fa7a6), rgb(0x717d84), rgb(0x59636a), rgb(0x7d888a); WELL = rgb(0x4d5550); SPAR = rgb(0x66717a)
LINE, SEAM, INSIDE, FLOOR = rgb(0x465058), rgb(0x4e5960), rgb(0xa3a79f), rgb(0x55585a)

class Flat(Lines):
    """平底船：船底艏淺艉深，最後 6 公尺往上收到水線（照 LST-357 量）"""
    keel = staticmethod(table([(0., 1.6), (2., 1.9), (6., 2.6), (40., 3.2), (79., 3.9), (84., 3.9), (90., 3.4), (94., 2.6), (97., 1.2), (99.9, .5)]))
    def at(self, r, y):
        if y >= 0: return super().at(r, y)
        s, w, q, u, h = r; k = q / self.L; d = min(1., -y / self.keel(s)); return u * (1 - (1 - self.flat(k)) * d ** self.bilge(k)), q + .5 * max(0., 1 - s / 12.) * -y - max(0., 1 - (self.L - q) / 8.) * -y * 1.2
HULL = Flat(99.9, [(0., 1.6, 3.6, 1.2, 6.9), (2., 3.4, 5., 2.6, 6.7), (6., 5.6, 9., 4.8, 6.1), (12., 7.2, 14., 6.8, 5.4), (22., 7.6, 22., 7.6, 4.6), (40., 7.6, 40., 7.6, 4.5), (65., 7.6, 65., 7.6, 4.5), (90., 7.6, 90., 7.5, 4.5), (96.5, 7., 96.2, 6.3, 4.6), (99.9, 5.2, 98.8, 4.2, 4.7)],
    draft=2.5, stem=[(0., 0.)], stern=[(0., 0.)], flat=[(0., .5), (.1, .7), (.2, .93), (.8, .93), (.92, .75), (1., .6)], bilge=[(0., 1.5), (.12, 3.), (.25, 9.), (.8, 9.), (.92, 4.), (1., 2.)])
BANDS = [(.5, SMOKE), (1., SCUM), (99., HULLC)]
FLOORS = table([(6., -.6), (12., .1), (16., .5)])          # 坦克甲板的高度（s 用甲板的位置）：前端往下斜，接到跳板的鉸鏈
TREAD = table([(HULL.at(HULL.row(s), FLOORS(s))[1], FLOORS(s)) for s in (6., 9., 12., 16., 17.)])          # 同一塊地板，s 換成那個高度真正的位置（船頭是斜的）
LIFT, HATCH = (22.4, 31.6, 2.2), (60.6, 65.4, 2.)          # 升降機、貨艙口：從 s0 到 s1、半寬
DOOR = (((.05, 3.3), (2.7, 4.7), (4.92, 8.95)), ((.05, .75), (3.35, 2.2), (5.6, 6.35)))          # 艏門：下緣（h -0.6）與上緣（h 5.2）的艏柱、中間折角、鉸鏈（離中線、離船頭）
RAMP = (8.6, -.42)          # 艏跳板的鉸鏈：離船頭、離水線

def chunk(m, rows, lv, cols, top, low, inner=None, incol=INSIDE, sd=1, kind=PAINT):
    """船殼的一塊，封閉的：rows＝斷面，lv＝由下往上每一層的高度（數字或甲板位置的函式），cols＝每一層外殼的顏色，top、low＝上下面的顏色。inner＝內壁離中線多遠，有給的話只做一舷（sd）"""
    Y = [[(y(r[0]) if callable(y) else y) for y in lv] for r in rows]; vs = []; fs = []; n = len(lv)
    for r, ys in zip(rows, Y):
        out = [(*HULL.at(r, y), y) for y in ys]
        if inner is None: vs += [(x, y, m.Z(s)) for x, s, y in out] + [(-x, y, m.Z(s)) for x, s, y in out[::-1]]
        else: vs += [(sd * max(x, inner + .12), y, m.Z(s)) for x, s, y in out] + [(sd * inner, ys[-1], m.Z(out[-1][1])), (sd * inner, ys[0], m.Z(out[0][1]))]
    q = len(vs) // len(rows); tone = cols + [top] + (cols[::-1] if inner is None else [incol]) + [low]; shell = [True] * (n - 1) + [False] + ([True] * (n - 1) if inner is None else [False]) + [False]
    for a in range(len(rows) - 1): fs += [([a * q + i, a * q + (i + 1) % q, (a + 1) * q + (i + 1) % q, (a + 1) * q + i], tone[i], shell[i] and rows[a + 1][0] - rows[a][0] >= 2.5, shell[i]) for i in range(q)]
    for a in (0, len(rows) - 1):
        if inner is None: fs += [([a * q + j, a * q + j + 1, a * q + q - 2 - j, a * q + q - 1 - j], cols[j] if rows[a][0] in (0., HULL.L) else INSIDE, False, False) for j in range(n - 1)]
        else: fs.append((list(range(a * q, a * q + q)), incol, False, False))
    HULL.lay(m, vs, fs, (), kind)

def tray(m, zone, s0, s1, top, step=4.):
    """從船殼切出來的艙：外殼、內壁、艙底、前後隔艙壁，上面開口"""
    old = m.zone; m.zone = zone; t = .42; k = HULL.keel; n = max(1, round((s1 - s0) / step)); low = [lambda s: -k(s), lambda s: -k(s) * .86, lambda s: -min(.8, k(s) * .4), .5, 1., top]; tone = [RED, RED, SMOKE, SCUM, HULLC]
    for a, b in ((s0, s0 + t), (s1 - t, s1)): chunk(m, [HULL.row(a), HULL.row(b)], low, tone, STEEL, RED)
    vs = []; fs = []; q = 4 * 6
    for i in range(n + 1):
        r = HULL.row(s0 + t + (s1 - s0 - 2 * t) * i / n); ys = [(y(r[0]) if callable(y) else y) for y in low]; out = [(HULL.at(r, y)[0], y, m.Z(HULL.at(r, y)[1])) for y in ys]; inn = [(max(.2, x - t), max(y, -k(r[0]) + .75 + .01 * j), z) for j, (x, y, z) in enumerate(out)]; mir = lambda q: [(-x, y, z) for x, y, z in q]; vs += out[::-1] + mir(out) + mir(inn[::-1]) + inn
    cols = tone[::-1] + [RED] + tone + [STEEL] + [mul(INSIDE, .92)] * 5 + [mul(INSIDE, .6)] + [mul(INSIDE, .92)] * 5 + [STEEL]; skin_ = [True] * 11 + [False] * 13
    for a in range(n): fs += [([a * q + i, a * q + (i + 1) % q, (a + 1) * q + (i + 1) % q, (a + 1) * q + i], cols[i], skin_[i], skin_[i]) for i in range(q)]
    fs += [(list(range(a * q, a * q + q)), INSIDE, False, False) for a in (0, n)]; HULL.lay(m, vs, fs, ()); m.zone = old

def hollow(m):
    """完整版的船殼：艏樓、門後的喉部、船底、兩舷的艙壁、主甲板（留出升降機與艙口），中間是打通的坦克甲板；後段是實的，切出輪機艙與舵機艙"""
    s0 = len(m.parts); R = lambda *at: [HULL.row(s) for s in at]; k = HULL.keel; D = lambda s: HULL.row(s)[4]; low = [lambda s: -k(s), lambda s: -k(s) * .86, lambda s: -min(.8, k(s) * .4)]
    chunk(m, R(0., 1., 2., 4., 6.), [5.25, D], [HULLC], DECKC, mul(HULLC, .7)); chunk(m, R(2., 4., 6.), [lambda s: -k(s), table([(2., -1.6), (6., -.7)])], [SMOKE], SMOKE, RED)          # 艏樓、門底下的艏踵
    long = (6., 9., 12., 16., 22., 31.6, 40., 48., 56., 64., 72., 79.); chunk(m, R(*long), low + [FLOORS], [RED, RED, SMOKE], FLOOR, RED, kind=PLAIN)
    lid = table([(6., 5.25), (9., 3.6), (12., 3.5)])          # 喉部的頂：跟著收起來的跳板往上斜
    for sd in SIDES: chunk(m, R(6., 9., 12.), [FLOORS, .5, 1., lid], [SMOKE, SCUM, HULLC], INSIDE, INSIDE, 2.29, INSIDE, sd); chunk(m, R(*long[2:]), [FLOORS, .5, 1., 4.1], [SMOKE, SCUM, HULLC], INSIDE, INSIDE, 4.57, INSIDE, sd)
    chunk(m, R(6., 9., 12.), [lid, D], [HULLC], DECKC, INSIDE); [chunk(m, R(*q), [4.1, D], [HULLC], DECKC, INSIDE) for q in ((12., 16., LIFT[0]), (LIFT[1], 40., 50., HATCH[0]), (HATCH[1], 72., 79.))]
    for a, b, x in (LIFT, HATCH): [chunk(m, R(a, b), [4.1, D], [HULLC], DECKC, INSIDE, x, DIM, sd) for sd in SIDES]
    full = low + [.5, 1., D]; tone = [RED, RED, SMOKE, SCUM, HULLC]
    for a, b in ((79., 80.), (90., 91.)): chunk(m, R(a, b), full, tone, DECKC, RED)
    chunk(m, R(98.6, 99.9), full, tone, DECKC, RED); chunk(m, R(80., 85., 90.), [3.4, D], [HULLC], DECKC, INSIDE); chunk(m, R(91., 94., 97., 98.6), [3.4, D], [HULLC], DECKC, INSIDE); tray(m, 'engine', 80., 90., 3.4); tray(m, 'steer', 91., 98.6, 3.4, 2.6)
    group(m, s0); m.last = s0; st = [HULL.row(s) for s in (0., 2., 6., 9., 12., 16., 22., 31., 40., 48., 56., 65., 72., 80., 90., 96.5, 99.9)]; m.high = table([(r[0], r[4]) for r in st]); m.wide = table([(r[0], r[1]) for r in st]); m.rows = st; vs = []; fs = []
    for p in m.parts[s0:]: b = len(vs); vs += p[0]; fs += [[b + i for i in f] for f in p[1]]
    m.tree = BVHTree.FromPolygons(vs, fs)

def door_plan(sd, h, i, o=0.):
    """艏門外面上的一點（z＝離船頭）：h＝離水線、i＝0 艏柱～1 折角～2 鉸鏈；o＝往外多少"""
    t = (h + .6) / 5.8; q = lambda k: V((sd * (DOOR[0][k][0] + (DOOR[1][k][0] - DOOR[0][k][0]) * t), h, -(DOOR[0][k][1] + (DOOR[1][k][1] - DOOR[0][k][1]) * t))); j = min(1, int(i)); return q(j).lerp(q(j + 1), i - j) + V(door_out(sd, j)) * o
def door_out(sd, j): return (sd * (.4, .84)[j], 0, (.92, .54)[j])

def hinge(sd):
    """艏門的鉸鏈：(下端, 模型的三根軸)。x 軸沿著鉸鏈、z 軸從鉸鏈指向門的另一邊，y 軸朝船外：俯仰角加大就是往外開"""
    a, b = door_plan(sd, -.6, 2), door_plan(sd, 5.2, 2); x = (a - b).normalized() * sd; z = door_plan(sd, 2.3, 1) - a.lerp(b, .5); z = (z - x * z.dot(x)).normalized(); return a, (x, z.cross(x), z)

def lst():
    m = Boat('convoy_lst', 99.9); m.least = dict(mast=.3); Z = m.Z; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw)
    # ---- 船殼：平底、方肩，三道縱向搭接的外板線（猶他灘上的 LST-357 看得很清楚） ----
    hollow(m) if FINE else HULL.build(m, BANDS, DECKC); m.mark('hull')
    for d in (.9, 1.9, 2.9): strake(m, 0, 8.6 + .4 * FINE, 99.4 - FINE, LINE, .22, d)
    seams(m, [(s, 2.75, 3.5) for s in (18., 34., 50., 66., 82., 95.)] + [(s, 1.75, 2.5) for s in (26., 42., 58., 74., 90.)] + [(s, 3.75, 4.45) for s in (28., 46., 63., 79.)], SEAM)
    ports(m, [(s, 3.1) for s in (71., 75., 79., 83.)], .45); rust(m, [(24., 3.4, 2.2, .45), (39., 3.5, 2.4, .5), (56., 3.4, 2.1, .4), (70., 3.6, 2.5, .5), (88., 3.4, 2.2, .45)]); anchor(m, 9.4, 4.9, SMOKE)
    m.tag = 'rafts'; climb_net(m, 31.4, 4.2, 4.3, .8); climb_net(m, 87.6, 5., 4.4, 3.2, down=2)
    # ---- 船艏兩扇門：關著，左右各一片，中間一道縫、門板上的橫肋。完整版的門繞著往前斜的鉸鏈往外開 ----
    m.go('doors', 'hull')
    for sd in SIDES:
        if FINE: a, (x, y, z) = hinge(sd); m.mount('gate' if sd > 0 else 'gater', a.x, a.y, m.L / 2 + a.z, math.atan2(z.x, z.z), lean=[round(math.asin(-z.y), 5), round(math.atan2(x.y, y.y), 5)]); continue
        ps = [door_plan(sd, h, i) for h in (-.6, 5.2) for i in (0, 1, 2)]; ps = [(x, y, m.L / 2 + z) for x, y, z in ps] + [(sd * .05, -.6, Z(6.)), (sd * .05, 5.2, Z(4.))]
        solid(m, ps, [[0, 1, 4, 3], [1, 2, 5, 4], [0, 1, 2, 6], [3, 4, 5, 7], [0, 3, 7, 6], [2, 5, 7, 6]], DIM); q = lambda h, i: (lambda p: (p.x, p.y, m.L / 2 + p.z))(door_plan(sd, h, i, .1))
        for j, n in ((0, (sd * .4, 0, .92)), (1, (sd * .84, 0, .54))): plates(m, [([q(h, j + .08), q(h, j + .95), q(h + .2, j + .95), q(h + .2, j + .08)], n, mul(DIM, .78)) for h in (1.9, 3.5)]); plates(m, [([q(h, i) for h, i in ((0., (0., 1.93)[j]), (0., (.1, 2.)[j]), (5.05, (.1, 2.)[j]), (5.05, (0., 1.93)[j]))], n, SMOKE)])
    if FINE: m.mount('ramp', 0, RAMP[1], Z(RAMP[0]), 0.)
    # ---- 上甲板：升降機、貨艙口、通風筒、絞車、艉錨 ----
    m.go('deck', 'hull')
    if FINE: m.mount('lift', 0, 4.58, Z(sum(LIFT[:2]) / 2), 0.); coaming(m); m.mount('cover', 0, 5.2, Z(63.), 0., size=[4., 1., 4.8])
    else: hatch(m, 60.6, 65.4, 2., 4.5, .7, DIM); plates(m, [flat(0, 4.6, Z(27.), 4.4, 9.2, mul(DECKC, .8)), flat(0, 5.5, Z(9.), 1.5, 1.5, SMOKE)])
    for sd in SIDES:
        for s in (19.4, 36.6, 49.6, 64.6): vent(m, sd * 6.6, s, 4.5, 1.9, .42, UP)
        bollard(m, 14.2, sd, inset=.55); winch(m, sd * 3., 19.8, 4.75, DIM)
    if FINE: winch(m, 0, 97.9, 4.85, DIM)
    else: slab(m, f(0, 4.8, 98.4), (1.4, 1.6, 1.6), (0, .6, 0), DIM)          # 艉錨的絞車
    # ---- 艉部的甲板室、駕駛台 ----
    m.go('house'); a = tier(m, side_plan(m, [(70.6, 4.4), (71.4, 5.2), (86., 5.2)]), 4.3, 8.4, UP, DECKC); m.mark('h1'); glaze(m, a, 7.2, .55, .55, 2.6); on_side(m, 5.2, door(73., 4.6, PALE) + door(84.4, 4.6, PALE)); on_end(m, 86., [(-2.4, 5.7, 1.1, 2., SMOKE), (2.4, 5.7, 1.1, 2., SMOKE)], AFT)
    b = tier(m, side_plan(m, [(73., 4.2), (73.8, 5.), (84.6, 5.)]), 8.2, 10.4, PALE, DECKC); m.mark('h2'); glaze(m, b, 9.5, .6, .6, 1.8, z0=Z(84.)); on_end(m, 84.6, [(0, 9.4, 1.1, 1.8, SMOKE), (-2.4, 9.5, .6, .6), (2.4, 9.5, .6, .6)], AFT)
    m.go('bridge', 'conn'); cup(m, side_plan(m, [(72.2, 3.4), (73., 5.6), (77.6, 5.6)]), 10.2, 11.5, PALE, DECKC, 1.); m.mark('wing'); c = tier(m, side_plan(m, [(73.4, 1.3), (74., 1.9), (77., 1.9)]), 10.3, 12.9, UP, SMOKE); m.mark('pilot'); glaze(m, c, 12.2, .55, .5, .9, z0=Z(76.95))
    m.go('house'); slab(m, f(0, 10.4, 81.6), (2.6, 1.2, 2.8), (0, .5, 0), UP); m.last = len(m.parts) - 1; m.mark('sky'); [(cowl if FINE and s > 82 else vent)(m, x, s, 10.4, h, r, DIM) for x, s, h, r in ((2.6, 82.8, 1.2, .45), (-2.6, 82.8, 1.2, .45), (2.8, 79., 1.5, .5))]
    # ---- 桅杆：下粗上細，桅桁與雷達罩 ----
    m.go('rig', 'mast'); spar(m, [(0, 10.2, Z(79.8)), (0, 16.4, Z(79.8)), (0, 23., Z(79.8))], [.34, .24, .1], SPAR, 6); m.last = len(m.parts) - 1; m.mark('mast'); spar(m, [(-2.8, 18.6, Z(79.8)), (2.8, 18.6, Z(79.8))], .11, SPAR); [spar(m, [(0, 16.6, Z(79.8)), (sd * 3.7, 10.3, Z(82.))], .07, SPAR) for sd in SIDES]
    if FINE: post(m, 0, Z(79.8), 20.6, 20.8, .7, DIM, .7, DECKC, 10); post(m, 0, Z(79.8), 20.8, 21.7, .5, PALE, .3, n=10)
    else: slab(m, f(0, 21.2, 79.8), (1., .9, 1.), (0, 0, 0), DIM)
    # ---- 鵝頸形的吊艇架三對、六艘 LCVP（這一批戰車登陸艦左右各三艘） ----
    for i, (s0, y) in enumerate(((25.4, 4.5), (71.2, 4.45), (84.6, 4.45))):
        for sd in SIDES:
            m.go('davits', 'hull')
            if FINE: m.mount('davit', sd * 6.6, y, Z(s0 - .08), 0. if sd > 0 else AFT); m.mount('lcvp', sd * 8.1, y + 4., Z(s0), 0., 'davit%s%d' % ('L' if sd > 0 else 'R', i)); continue
            for d in (-3.6, 3.6): spar(m, [(sd * u, y + v, Z(s0 + d)) for u, v in ((7.1, -.1), (6.1, 2.6), (6., 5.4), (6.7, 7.), (7.9, 7.3))] + [(sd * 8.1, y + 6.1, Z(s0 + d))], [.4, .36, .32, .28, .24, .1], DIM, 4)
            m.tag = 'boats%d' % (i % 2); lcvp(m, sd * 8.1, y + 4., s0, LC, WELL)
    # ---- 砲座：船頭 40 公厘、後面高起來的一座、兩舷 20 公厘；艉部 40 公厘 ----
    m.go('guns', 'fore'); cup(m, ring(0, Z(4.2), 2.6, 2.6, 8, 16), 6., 7.9, DIM, DECKC, 1.1); m.mark('g1'); forty(m, f(0, 6.8, 4.2), DIM, 1, racks=2.1)
    post(m, 0, Z(12.4), 5.2, 7.4, 1.5, UP, None, None, 12 if FINE else 6); cup(m, ring(0, Z(12.4), 2.75, 2.75, 8, 16), 7.2, 9.1, DIM, DECKC, 1.1, foot=.86); m.mark('g2'); forty(m, f(0, 8., 12.4), DIM, 1, racks=2.25)
    for sd in SIDES:
        m.zone = 'hull'; cup(m, ring(sd * 5.4, Z(16.6), 1.6, 1.6, 6, 10), 4.6, 6.3, DIM, DECKC, 1.); m.mark('t%d' % sd); twenty(m, f(sd * 5.4, 5.2, 16.6, sd * .9), UP); [twenty(m, f(sd * 6.6, 4.5, s, sd * 1.4), UP) for s in (32.6, 52.6)]
        m.zone = 'aftg'; post(m, sd * 4.2, Z(92.6), 4.3, 7.4, 1.2, UP, None, None, 12 if FINE else 6); cup(m, ring(sd * 4.2, Z(92.6), 2.5, 2.5, 8, 16), 7.2, 9., DIM, DECKC, 1.1, foot=.88); m.mark('g3%d' % sd); forty(m, f(sd * 4.2, 7.9, 92.6, sd * 2.2), DIM, 1, racks=2.02)
        for s in (95.4, 98.6): spar(m, [(sd * 1.9, 4.5, Z(s)), (sd * 1.9, 7.4, Z(s))], .16, UP)
    cup(m, ring(0, Z(97.), 2.9, 2.9, 8, 16), 7.2, 8.9, DIM, DECKC, 1.1, foot=.92); m.mark('g4'); forty(m, f(0, 7.8, 97., AFT), DIM, 1, racks=2.42)
    if FINE: post(m, 0, Z(89.4), 4.3, 9.3, 1.1, UP, None, None, 12); cup(m, oval(0, Z(89.4), 2.35, 2.35, 16), 9.2, 11., DIM, DECKC, 1.1, foot=.86); m.mark('g5'); forty(m, f(0, 9.9, 89.4, AFT), DIM, 1, racks=1.88)
    # ---- 救生浮筏，靠在兩舷欄杆上 ----
    m.go('rafts', 'hull')
    for sd in SIDES:
        for s, x in ((38.9, 7.3), (42.6, 7.3), (46.3, 7.3), (94.7, 7.)): raft_on(m, f(sd * x, 5.5, s, sd * OUT), 3. if s < 50 else 2.6, 2., n=8)
    # ---- 甲板上的車：三排卡車，夾幾輛半履帶車 ----
    for i, s in enumerate((34.9, 42.4, 50.2, 57.)):
        for j, x in enumerate((-4.2, 0., 4.2)):
            if i == 3 and j == 1: continue
            half = (i, j) in ((0, 1), (1, 0), (2, 2), (3, 0)); m.go('cars%d' % ((i + j) % 2), 'hull')
            if FINE: m.mount('half' if half else 'truck', x, 4.52, Z(s + .02 * j), 0.)
            else: (halftrack if half else truck)(m, x, s, 4.55)
    if FINE: [m.mount(k, x, .52, Z(s), 0.) for k, x, s in (('stowt', 2.3, 21.), ('stowh', -2.3, 20.8), ('stowh', 2.3, 28.6), ('stowt', -2.3, 28.8))]; more(m)          # 坦克甲板裡的車：開艏門看得到，不另外算部位
    return m.seal()

# ---- 背景版的車 ----

def wheel(m, f, y, z, r=.52, w=2.3, n=6): spar(m, [f(-w / 2, y + r, z), f(w / 2, y + r, z)], r, TYRE, n, PLAIN)

def truck(m, x, s, y):
    """兩噸半卡車 CCKW：引擎蓋、駕駛室、拱頂帆布篷、三軸的輪子"""
    f = At(x, y, m.Z(s)); slab(m, f, (1.9, .35, 6.), (0, .85, -.1), OLIVE2); slab(m, f, (1.35, .8, 1.5), (0, 1.35, 2.4), OLIVE, taper=.86); slab(m, f, (1.9, 1.35, 1.25), (0, 1.7, 1.1), OLIVE, taper=.86)
    sweep(m, [[f(u, v, w) for u, v in ((-1.1, 1.05), (-1.1, 2.4), (-.55, 2.85), (.55, 2.85), (1.1, 2.4), (1.1, 1.05))] for w in (.4, -3.2)], TILT, PAINT)
    plates(m, [tile(f, 0, 1.95, 1.4, .5, WINDOW, 1.72), tile(f, 0, 1.3, 1., .6, SMOKE, 3.18)] + [tile(At(*f(u * .93, 1.95, 1.1), u * math.pi / 2), 0, 0, .8, .5, WINDOW, .02) for u in SIDES])
    for z in (2.2, -1.2, -2.4): wheel(m, f, 0, z)

def halftrack(m, x, s, y):
    """半履帶車 M3：敞篷的車斗、前輪、後面一對履帶、車頂機槍"""
    f = At(x, y, m.Z(s)); slab(m, f, (1.9, 1.35, 3.6), (0, 1.45, -1.2), OLIVE); slab(m, f, (1.5, .85, 1.7), (0, 1.3, 2.1), OLIVE, taper=.84); slab(m, f, (1.9, 1.5, 1.), (0, 1.5, .8), OLIVE, taper=.88)
    plates(m, [flat(*f(0, 2.12, -1.2), 1.5, 3.1, SMOKE), tile(f, 0, 1.95, 1.4, .3, WINDOW, 1.31), tile(f, 0, 1.3, 1., .5, SMOKE, 2.93)]); wheel(m, f, 0, 2.3)
    for u in SIDES: slab(m, f, (.4, .85, 3.1), (u * .9, .42, -1.3), TYRE, PLAIN, .8)
    spar(m, [f(.4, 1.9, .5), f(.4, 2.6, .5)], .07, STEEL, 3, STL); spar(m, [f(.4, 2.55, 0.), f(.4, 2.75, 1.4)], .08, STEEL, 3, STL)

# ---- 完整版的固定細節 ----

def coaming(m):
    """貨艙口的圍板：中間是空的，看得到坦克甲板"""
    s0, s1, w = HATCH; i = len(m.parts); y = 4.85
    for sd in SIDES: block(m, (.16, .75, s1 - s0 + .32), (sd * (w + .08), y, m.Z((s0 + s1) / 2)), DIM); [block(m, (.14, .5, .3), (sd * (w + .2), 4.72, m.Z(s0 + .8 + k * 1.1)), DIM, taper=.6) for k in range(4)]
    for s in (s0 - .08, s1 + .08): block(m, (2 * w, .75, .16), (0, y, m.Z(s)), DIM)
    group(m, i)

def more(m):
    Z = m.Z; D = m.high; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw); dk = mul(DECKC, .84); one = lambda sd, rows, y: [(sd * x, y, Z(s)) for s, x in rows]
    # ---- 水線以下：雙軸雙槳、兩片舵；舵機艙 ----
    m.go('steer')
    for sd in SIDES:
        bar(m, (sd * 2.6, -2.5, Z(91.6)), (sd * 2.6, -2.75, Z(95.7)), .2, RED, n=8, kind=PAINT); screw(m, sd * 2.6, -2.76, Z(96.), 1.05, BRONZE, .26, 3, .4 * sd); [bar(m, (sd * 2.6, -2.7, Z(95.2)), (sd * x, -1.4, Z(95.)), .13, RED, n=4, kind=PAINT) for x in (1.5, 3.7)]
        sweep(m, [[(sd * 2.6 + d, y, Z(s)) for s, y in ((97., -.95), (98.8, -.7), (98.9, -4.), (96.9, -4.15))] for d in (-.16, .16)], RED); i = len(m.parts); post(m, sd * 2.6, Z(97.3), -1.1, 1.3, .17, STEEL, n=7, kind=STL); block(m, (.36, .24, 1.7), (sd * 2.6, .95, Z(96.6)), rgb(0x59664f)); bar(m, (sd * 2.3, .95, Z(95.9)), (sd * .9, .6, Z(95.2)), .12, STEEL, n=6); group(m, i)
    sweep(m, [[(d, y, Z(s)) for s, y in ((88.4, -3.2), (95.4, -1.3), (95.9, -3.9), (87., -3.95))] for d in (-.28, .28)], RED)          # 中央的艉鰭：坐灘時撐住船尾
    i = len(m.parts); block(m, (5., .14, .24), (0, 1.12, Z(95.8)), STEEL); block(m, (2.2, 1.7, 1.3), (0, -.2, Z(94.9)), LAGGING, PLAIN, taper=.88); block(m, (1., 1.9, .9), (-3.6, -.9, Z(92.4)), DIM); post(m, 0, Z(92.6), -2.1, -.2, .16, STEEL, n=6); pipe(m, [(0, -.15, Z(92.56)), (0, -.15, Z(92.48))], [.5, .5], DARK, 8, STL); group(m, i)
    # ---- 輪機艙：兩具 GM 12-567 十二汽缸柴油機、減速齒輪箱、大軸、三具發電機、配電盤、格柵走道 ----
    m.go('engine'); green = rgb(0x66705c); V12 = [(-.62, -3.), (.62, -3.), (.72, -1.95), (1.08, -1.3), (.66, -.92), (.26, -1.24), (-.26, -1.24), (-.66, -.92), (-1.08, -1.3), (-.72, -1.95)]
    for sd in SIDES:
        x = sd * 2.5; i = len(m.parts); sweep(m, [[(x + u, v, Z(s)) for u, v in V12] for s in (81.6, 85.6)], green, PLAIN); block(m, (1.8, .3, 5.), (x, -3.05, Z(83.8)), STEEL); pipe(m, [(x, -.86, Z(81.4)), (x, -.86, Z(85.4)), (x, 1.2, Z(86.3)), (x, 3.3, Z(86.3))], .24, LAGGING, 6, PLAIN); pipe(m, [(x, -2.05, Z(85.6)), (x, -2.05, Z(85.9))], [.8, .8], DARK, 9, STL)
        plates(m, [([(x + e * (u0 + .02), v0 + .03, Z(s - .24)), (x + e * (u0 + .02), v0 + .03, Z(s + .24)), (x + e * (u1 + .02), v1 + .03, Z(s + .24)), (x + e * (u1 + .02), v1 + .03, Z(s - .24))], (e * .67, .74, 0), LAGGING) for e in SIDES for s in (81.95 + .66 * k for k in range(6)) for u0, v0, u1, v1 in ((1.02, -1.24, .72, -.98),)])
        block(m, (1.7, 1.5, 1.3), (x, -2., Z(86.8)), mul(green, .85), PLAIN, taper=.85); bar(m, (x, -1.86, Z(87.4)), (x, -1.86, Z(89.6)), .19, STEEL, n=7); group(m, i)
        i = len(m.parts); block(m, (1.1, 1.1, 1.9), (sd * 5.4, -2.3, Z(82.2)), green, PLAIN, taper=.86); pipe(m, [(sd * 5.4, -2.2, Z(83.1)), (sd * 5.4, -2.2, Z(84.2))], [.5, .5], DIM, 8); block(m, (1.5, .24, 3.2), (sd * 5.4, -2.95, Z(82.8)), STEEL); group(m, i); bar(m, (sd * 6., 1.6, Z(80.6)), (sd * 6., 1.6, Z(89.4)), .16, LAGGING, n=5, kind=PLAIN)
    i = len(m.parts); block(m, (1., 1.1, 1.9), (0, -2.3, Z(82.)), green, PLAIN, taper=.86); block(m, (3., 1.9, .5), (0, -.2, Z(80.7)), DIM); plates(m, [tile(f(x, 0, 80.95, AFT), 0, y, .5, .4, c, .02) for x in (-1., -.3, .4, 1.1) for y, c in ((.3, GLASS), (-.4, DARK))]); block(m, (1.5, .1, 8.), (0, -1.1, Z(85.)), STEEL, GRILLE); [block(m, (.1, .16, 8.), (sd * .76, -1.1, Z(85.)), STEEL) for sd in SIDES]; [post(m, sd * .76, Z(s), -3.1, -1.1, .07, STEEL, n=4) for sd in SIDES for s in (82.6, 88.)]; group(m, i)
    # ---- 坦克甲板：兩舷一根一根的肋骨、頂上的樑、通風管、燈、地上的繫車座；後艙壁的門 ----
    m.zone = 'hull'; m.use('hull'); rib = mul(INSIDE, .82); i = len(m.parts); [block(m, (.26, 3.5, .2), (sd * 4.46, 2.3, Z(s)), rib) for s in (13.4, 16.4, 19.4, 22.4, 25.4, 28.4, 31.4, 61., 65.) for sd in SIDES]; [block(m, (9.1, .4, .24), (0, 3.95, Z(s)), rib) for s in (13.4, 16.4, 19.4, 21.6, 32.2, 36.4)]; group(m, i)
    i = len(m.parts); plates(m, [([(sd * 4.52, y, Z(s + d)) for d, y in ((0, .55), (.2, .55), (.2, 4.05), (0, 4.05))], (-sd, 0, 0), rib) for s in range(34, 79, 3) for sd in SIDES]); [bar(m, (sd * 4.05, 3.6, Z(13.2)), (sd * 4.05, 3.6, Z(78.8)), .28, mul(INSIDE, 1.06), n=6, kind=PLAIN) for sd in SIDES]; [block(m, (.3, .2, .5), (sd * 3.2, 3.98, Z(s)), GLASS, PLAIN) for s in (15., 18., 33., 38.) for sd in SIDES]; plates(m, [flat(x, .5, Z(s), .34, .34, DARK, up=.03) for s in (17., 19.6, 32.4, 35., 60.8, 63.2, 65.2) for x in (-3.6, -.9, .9, 3.6)]); group(m, i)
    on_end(m, 79., [(x, 1.6, 1.4, 2.1, PALE) for x in (-3., 3.)] + [(x, 1.6, 1.1, 1.8, DIM, .16) for x in (-3., 3.)] + [(0, 2.6, 2.4, .3, SMOKE)]); plates(m, [([(x - .32, TREAD(s) + .05, Z(s)), (x + .32, TREAD(s) + .05, Z(s)), (x + .32, TREAD(s + .12) + .05, Z(s + .12)), (x - .32, TREAD(s + .12) + .05, Z(s + .12))], (0, 1, 0), STEEL) for s in (9.4 + .5 * k for k in range(15)) for x in (-1.7, -.9, .9, 1.7)])
    # 門後的喉部：正面的肋骨與跳板的壓緊扣，兩側的肋骨、吊跳板的鍊條、燈
    face = lambda x, y, o=.05: (x, y - .44 * o, Z(9. - .492 * y) + .9 * o); wide = lambda y: HULL.at(HULL.row(6.), y)[0] - .2; i = len(m.parts)
    for sd in SIDES:
        q = lambda x0, x1, y0, y1, c, o=.05: ([face(sd * x0, y0, o), face(sd * x1, y0, o), face(sd * x1, y1, o), face(sd * x0, y1, o)], (0, -.44, .9), c); plates(m, [q(2.33, 2.5, .1, 4.9, SMOKE)] + [q(x, x + .1, .1, 5., rib) for x in (3.2, 4.)]); plates(m, [q(2.52, wide(y), y, y + .1, rib, .08) for y in (1.3, 2.6, 3.9)]); [block(m, (.34, .3, .3), face(sd * 2.72, y, .12), DARK, STL) for y in (.7, 1.9, 3.1, 4.3)]
        plates(m, [([(sd * 2.27, y, Z(s + d)) for d, y in ((0, y0), (.16, y0), (.16, y1), (0, y1))], (-sd, 0, 0), rib) for s, y0, y1 in ((8.4, 1.3, 3.5), (9.8, .2, 3.4), (11.2, .2, 3.4), (12.4, .3, 3.4))]); bar(m, face(sd * 2.7, 4.7, .3), face(sd * 2.7, 2.4, .3), .07, DARK, n=4); block(m, (.3, .5, .5), (sd * 2.1, 2.6, Z(10.5)), DIM); block(m, (.26, .2, .4), (sd * 1.7, 3.5, Z(11.)), GLASS, PLAIN)
    lid = lambda s: 3.6 + 1.65 * (9.9 - s) / 3.48; plates(m, [([(x, lid(s + d) - .04, Z(s + d)) for x, d in ((-2.2, 0), (2.2, 0), (2.2, .14), (-2.2, .14))], (0, -1, .4), rib) for s in (6.9, 7.8, 8.7)]); group(m, i)
    # ---- 舷側：排水口、爬梯、艏門旁的護條、艉錨 ----
    for sd in SIDES:
        i = len(m.parts); [block(m, (.24, .26, .44), (skin(m, sd, s, 1.75, .06)[0], 1.75, Z(s)), DARK, PLAIN) for s in (30., 44., 60., 76., 81., 86.)]; [block(m, (.2, .08, .6), (sd * (abs(skin(m, sd, 65.4, y, 0.)[0]) + .06), y, Z(65.4)), DIM) for y in (1.2 + .55 * k for k in range(6))]
        e = lambda s, o: skin(m, sd, s, 1.8, o)[0]; pipe(m, [(e(88.6, .1), 1.8, Z(88.4)), (e(89.4, .9), 1.8, Z(89.4)), (e(96., 1.1), 1.8, Z(96.)), (e(97.6, .1), 1.8, Z(98.2))], .13, DIM, 5); [bar(m, (skin(m, sd, s, 2.8, 0.)[0], 2.8, Z(s)), (e(s, .95), 1.8, Z(s)), .09, DIM, n=4, kind=PAINT) for s in (90., 91.7, 93.4, 95.1)]; stick(m, i)          # 螺旋槳外面的護欄
    seams(m, [(s, 1.05, 1.7) for s in (22., 38., 54., 70., 84.)] + [(s, 2.75, 3.5) for s in (26., 42., 58., 74., 90.)] + [(s, 3.75, 4.35) for s in (37., 55., 71.)], SEAM); i = len(m.parts)
    [bar(m, (x, 4.4, Z(99.7)), (x * .6, 3.1, Z(100.9)), .11, DIM, kind=PAINT, n=4) for x in (-.9, .9)]; [bar(m, (x, 2.2, Z(99.)), (x * .6, 3.1, Z(100.9)), .11, DIM, kind=PAINT, n=4) for x in (-.9, .9)]; bar(m, (-.8, 3.1, Z(100.9)), (.8, 3.1, Z(100.9)), .17, STEEL, n=6); bar(m, (0, 4.4, Z(100.5)), (0, 1.5, Z(100.1)), .13, DARK, n=5); [bar(m, (0, 1.6, Z(100.1)), (sd * .8, 2.2, Z(100.6)), .12, DARK, .2, n=4) for sd in SIDES]; group(m, i)          # 艉錨掛在艉端的架子上：搶灘時先拋、退灘時拉
    # ---- 甲板：板縫、繫車座、欄杆、纜樁、錨機、艙口、櫃子、捲盤 ----
    m.use('hull'); deck_seams(m, 6.8, 9.4, dk, 2.6, (.45,)); cross = [s for s in (14.8, 18.2, 21.9, 32.1, 38.6, 46.3, 53.6, 60.2, 66.2, 69.6, 87.2, 93.9)]; plates(m, [flat(0, D(s), Z(s), 2 * m.wide(s) - 1., .13, dk, up=.05) for s in cross]); plates(m, [([(sd * x + d, D(s) + .05, Z(s)) for s, d in ((a, -.07), (a, .07), (b, .07), (b, -.07))], (0, 1, 0), dk) for a, b in zip(cross[2:9], cross[3:10]) for x in (2.6, 5.4) for sd in SIDES])
    plates(m, [flat(sd * x, D(s), Z(s), .3, .3, DARK, up=.07) for s in (33., 36.8, 40.5, 44.3, 48.3, 52.1, 55., 58.8) for x in (2.1, 5.8) for sd in SIDES])          # 繫車的地環座
    for sd in SIDES:
        [fence(m, edge(m, sd, a, b, .25, 6.)) for a, b in ((1.2, 14.8), (18.6, 21.2), (30., 37.), (48.4, 66.8), (89.4, 93.), (96.4, 99.4))]
        for s in (7.4, 34.2, 50.8, 65.6, 97.4): bollard(m, s, sd, inset=.6)
        i = len(m.parts); post(m, sd * 1.5, Z(8.3), D(8.3) - .1, D(8.3) + .5, .62, DIM, .6, DARK, 10); post(m, sd * 1.5, Z(8.3), D(8.3) + .5, D(8.3) + .95, .36, STEEL, .5, DARK, 9); pipe(m, [(sd * 1.9, D(8.3) + .5, Z(8.5)), (sd * 3.2, D(9) + .18, Z(8.8)), (sd * 4.4, D(9.2) + .14, Z(9.1))], [.15, .22, .15], DARK, 4, STL); group(m, i)
        reel(m, sd * 2.5, D(17) + .75, Z(16.9), .6, 1., DIM); boxes(m, [(sd * x, s, D(s), w, h, L, c) for x, s, w, h, L, c in ((3.4, 10.2, .8, .9, 1.5, PALE), (3.6, 14.6, .8, .9, 1.4, DIM), (6.6, 34.6 - 3.4, .8, .9, 1.5, PALE), (6.7, 59.4, .8, .9, 1.7, DIM), (5.4, 88.4, .9, 1., 1.6, PALE), (1.6, 94., .8, .9, 1.4, DIM))], (1,)); lifebuoy(m, At(sd * (m.wide(20.) - .2), D(20) + .6, Z(20.), sd * OUT)); lifebuoy(m, At(sd * (m.wide(62.) - .2), D(62) + .6, Z(62.), sd * OUT))
        i = len(m.parts); [slab(m, f(sd * 6.7, D(55), 54.6 + k * .75), (.62, .92, .62), (0, .44, 0), (OLIVE, OLIVE2)[k % 2], PLAIN, .96) for k in range(3)]; group(m, i)          # 綁在舷邊的油桶
        i = len(m.parts); [block(m, (.5, .36, 1.1), (sd * (m.wide(s) - .5), D(s) + .5 + (k % 2) * .16, Z(s)), NET, CLOTH, taper=.8) for k, s in enumerate((9.6, 10.6, 11.6, 12.6))]; group(m, i)          # 搭在欄杆上的攀爬網捲
    hatchway(m, 17.6, 18.7, .65, D(18), .6, DIM); hatchway(m, 91.3, 92.4, .7, 4.5, .7, DIM); wire(m, (0, 5.3, Z(98.6)), (0, 4.42, Z(100.5)), .06, DARK)
    for sd in SIDES: i = len(m.parts); block(m, (.9, 1.1, 1.5), (sd * 4.9, 5.2, Z(96.4)), DIM, taper=.94); pipe(m, [(sd * 4.9, 5.7, Z(96.8)), (sd * 4.9, 6.3, Z(96.8)), (sd * 4.9, 6.5, Z(97.4))], .16, DARK, 6, STL); post(m, sd * 4.9, Z(94.9), 4.5, 5.5, .34, OLIVE, n=8, kind=PLAIN); group(m, i); vent(m, sd * 3.4, 88.9 - 1.6, 4.5, 1.2, .34, UP); vent(m, sd * 5.9, 69.2, 4.5, 1.1, .32, DIM); reel(m, sd * 5.6, 5.25, Z(93.1), .6, .9, DIM); reel(m, sd * 4.3, 5.25, Z(68.4), .6, .9, DIM)          # 艉甲板的發煙機、油桶、通風筒、纜索捲盤 hatchway(m, 67.6, 68.8, .7, 4.5, .7, DIM); bar(m, (0, D(1) - .1, Z(1.4)), (0, D(1) + 3.6, Z(1.1)), .09, STEEL, .05, n=5); bar(m, (0, 4.6, Z(99.5)), (0, 8.4, Z(100.2)), .09, STEEL, .05, n=5); fence(m, [(4., 4.75, Z(99.6)), (.8, 4.75, Z(99.6))]); fence(m, [(-.8, 4.75, Z(99.6)), (-4., 4.75, Z(99.6))])
    # ---- 艉甲板室：門窗、管線、百葉、櫃子、兩層屋頂的欄杆與梯子 ----
    m.use('h1'); panels(m, 5.2, 71.6, 85.8, 4.5, 8.3, UP, 2.4, (6.2,)); on_side(m, 5.2, [(s, 5.4, .5, .5) for s in (75.2, 80.4)]); on_end(m, 70.6, door(-2.9, 4.5, PALE) + door(2.9, 4.5, PALE) + [(x, 6.35, .09, 3.7, mul(UP, .8), .035) for x in (-1.9, -.65, .65, 1.9)] + [(0, 7.5, 8.2, .09, mul(UP, .8), .05)]); i = len(m.parts); block(m, (1.1, .9, .3), (0, 6.6, Z(70.6)), DIM); block(m, (.94, .74, .4), (0, 6.6, Z(70.6)), STEEL, GRILLE); block(m, (.7, 1., .36), (-1.3, 5.2, Z(70.5)), DIM); block(m, (.5, .6, .3), (1.25, 5.6, Z(70.5)), rgb(0x9c3b2c), PLAIN); [pipe(m, [(x, 4.5, Z(70.5)), (x, 8.2, Z(70.5))], .08, DIM, 4) for x in (-1.7, 1.75)]; stick(m, i)
    [lifebuoy(m, At(x, 6.4, Z(70.52), 0.)) for x in (-3.9, 3.9)]; louvres(m, 5.2, [(78.4, 5.2, 1.3, .9)]); lockers(m, 5.2, [(76.6, 5.1, .35, 1.1, .8, DIM), (82.9, 5.3, .35, 1.2, .9, PALE)]); pipes(m, 5.2, [[(85.7, 4.5), (85.7, 8.)], [(72.1, 4.5), (72.1, 7.7), (76.4, 7.7)]], DIM); ladder(m, 0, 86.2, 4.5, 8.6, AFT); [fence(m, one(sd, [(85.8, .8), (85.8, 5.), (84.8, 5.)], 8.42)) for sd in SIDES]; fence(m, one(1, [(72.6, 5.), (71.4, 5.), (70.8, 4.2)], 8.42) + one(-1, [(70.8, 4.2), (71.4, 5.), (72.6, 5.)], 8.42))
    m.use('h2'); on_side(m, 5., door(75.95, 8.3, UP, .9) + [(82.8, 9.4, .5, .5)]); lockers(m, 5., [(77.8, 9., .3, 1.1, 1., DIM)]); fence(m, one(1, [(84.4, .8), (84.4, 4.8), (78.2, 4.8)], 10.42)); fence(m, one(-1, [(84.4, .8), (84.4, 4.8), (78.2, 4.8)], 10.42)); ladder(m, 0, 84.8, 8.4, 10.7, AFT)
    m.use('sky'); on_side(m, 1.3, [(s, 11., .8, .5, STEEL) for s in (80.9, 82.3)]); plates(m, [flat(x, 11.5, Z(s), .9, 1., SMOKE, up=.05) for x in (-.6, .6) for s in (80.9, 82.3)])
    for sd in SIDES: boxes(m, [(sd * 4.2, 80.4, 10.4, .8, .9, 1.4, DIM)], (1,)); i = len(m.parts); pipe(m, [(sd * 3.9, 10.3, Z(83.2)), (sd * 3.9, 13., Z(83.2)), (sd * 3.9, 13.5, Z(83.7))], .22, DIM, 7); pipe(m, [(sd * 3.9, 11., Z(83.2)), (sd * 3.9, 12.4, Z(83.2))], .36, LAGGING, 8, PLAIN); group(m, i)          # 柴油機的排氣管與消音器
    # ---- 駕駛台：頂上的露天指揮位置、信號燈、信號旗櫃（格子，不掛旗）、羅經 ----
    m.use('wing')
    for sd in SIDES:
        [gusset(m, sd * 4.9, 10.22, Z(s), .7, .9, sd, UP) for s in (73.6, 75.4, 77.2)]; i = len(m.parts); post(m, sd * 4.7, Z(73.6), 10.4, 11.9, .14, STEEL, n=6); signal(m, At(sd * 4.7, 11.7, Z(73.6), sd * .9), .36, DIM); block(m, (.6, 1., 1.6), (sd * 5., 10.9, Z(76.4)), DIM); [block(m, (.08, .22, .32), (sd * 4.68, 10.65 + r * .34, Z(75.8 + k * .4)), DARK, PLAIN) for k in range(4) for r in range(2)]; group(m, i); lifebuoy(m, At(sd * 5.65, 10.9, Z(75.4), sd * OUT)); boxes(m, [(sd * 3.2, 77., 10.4, .8, .8, 1., DIM)], (1,))
    m.use('pilot'); on_end(m, 77., door(0, 10.5, PALE), AFT); ladder(m, -1.4, 77., 10.5, 13.1, AFT); fence(m, one(1, [(76.8, 1.7), (74., 1.7), (73.5, 1.2)], 12.92) + one(-1, [(73.5, 1.2), (74., 1.7), (76.8, 1.7)], 12.92), 1.6)
    i = len(m.parts); post(m, 0, Z(74.4), 12.8, 14., .26, DIM, .3, BRONZE, 8); [post(m, sd * .8, Z(74.2), 12.8, 13.9, .12, BRONZE, .2, DARK, 6) for sd in SIDES]; post(m, -.9, Z(76.2), 12.8, 14., .14, STEEL, n=6); block(m, (.6, 1., .4), (.9, 13.4, Z(76.2)), DIM); group(m, i); signal(m, At(-.9, 13.8, Z(76.2), -.6), .32, DIM)
    # ---- 桅杆：踏鐵、拉索、升旗索、桅桁上的燈、縱帆桁 ----
    m.use('mast'); i = len(m.parts); irons(m, 0, 10.8, 20., Z(80.12), AFT, STEEL, .45, 12); [post(m, x, Z(79.8), 18.6, 19., .12, STEEL, n=5) for x in (-2.6, 2.6)]; bar(m, (0, 16.8, Z(80.)), (0, 18.4, Z(82.6)), .07, SPAR, kind=PAINT, n=4); block(m, (.7, .5, .5), (0, 15.4, Z(79.4)), DARK, STL); pipe(m, [(0, 16.3, Z(79.8)), (0, 16.6, Z(79.8))], [.42, .42], DIM, 8); [bar(m, (sd * 1.2, 18.6, Z(79.8)), (0, 17.2, Z(79.8)), .07, SPAR, kind=PAINT, n=4) for sd in SIDES]; group(m, i)
    for sd in SIDES: wire(m, (sd * .2, 20.2, Z(79.8)), (sd * 4.6, 10.5, Z(77.9)), .05, SPAR); wire(m, (sd * .2, 20.2, Z(79.9)), (sd * 4.6, 10.5, Z(84.2)), .05, SPAR); [wire(m, (sd * x, 18.5, Z(79.8)), (sd * (x + .9), 11.4, Z(77.2)), .04, SPAR) for x in (1.7, 2.6)]
    # ---- 砲座：梯子、外圍的加強肋、底下甲板室的門、旁邊的望遠鏡指揮儀 ----
    for zone, tag, x, s, y0, y1, r in (('fore', 'g2', 0, 12.4, 5.4, 7.4, 1.5), ('aftg', 'g31', 4.2, 92.6, 4.5, 7.4, 1.2), ('aftg', 'g3-1', -4.2, 92.6, 4.5, 7.4, 1.2), ('aftg', 'g5', 0, 89.4, 4.5, 9.4, 1.1)):
        m.zone = zone; m.use(tag); R = 2.5; i = len(m.parts); [sweep(m, [[(x + a * math.cos(q) - d * math.sin(q), y, Z(s) + a * math.sin(q) + d * math.cos(q)) for a, y in ((r * .9, y1 - .06), (R * .82, y1 - .06), (r * .9, y1 - 1.1))] for d in (-.05, .05)], UP) for q in (math.tau * (k + .5) / 6 for k in range(6))]; stick(m, i); yaw = 0. if tag == 'g5' else AFT; ladder(m, x, s + (-r if yaw == 0. else r), y0, y1 - .1, yaw)
    m.zone = 'fore'; m.use('g1'); steps(m, (1.6, D(8.) + .1, Z(8.)), (1.6, 7.7, Z(6.6)), .7, DIM, 4)
    # 砲座圍牆外面：一片一片鋼板的焊縫、頂緣的圓管、掛著的備用砲管盒與救生圈
    for zone, tag, x, s, R, y0, y1, side in (('fore', 'g1', 0, 4.2, 2.6, 6.6, 7.9, 1.2), ('fore', 'g2', 0, 12.4, 2.75, 8.2, 9.1, 1.9), ('aftg', 'g31', 4.2, 92.6, 2.5, 8.15, 9., 0.), ('aftg', 'g3-1', -4.2, 92.6, 2.5, 8.15, 9., math.pi), ('aftg', 'g4', 0, 97., 2.9, 8.1, 8.9, -1.9), ('aftg', 'g5', 0, 89.4, 2.35, 10.15, 11., 2.6)):
        m.zone = zone; m.use(tag); i = len(m.parts); c = mul(DIM, .78); at = lambda a, y, o: (x + (R * math.cos(math.tau / 32) + o) * math.cos(a), y, Z(s) + (R * math.cos(math.tau / 32) + o) * math.sin(a))
        for k in range(0, 16, 2):
            a = (k + .5) / 16 * math.tau; e = .05 / R; plates(m, [([at(a - e, y0, .03), at(a + e, y0, .03), at(a + e, y1, .03), at(a - e, y1, .03)], (math.cos(a), 0, math.sin(a)), c)])
        rim = [(x + (R - .05) * math.cos(a), y1 + .02, Z(s) + (R - .05) * math.sin(a)) for a in (k / 16 * math.tau for k in range(17))]; pipe(m, rim, .085, UP, 4); f_ = At(*at(side, (y0 + y1) / 2, 0), math.pi / 2 - side); slab(m, f_, (1.5, .3, .3), (0, .05, .16), UP); stick(m, i)

# ---- 會動的、拆得下來的（每一種一個模型） ----
def lst_heavy(c, d, roof): return bofors('lst_heavy', 1, c, d)
def lst_heavy_g(c, d, roof): return bofors_g('lst_heavy_g', 1, c, d)
def lst_single(c, d, roof): return oerlikon20('lst_single', (0.,), c, d)
def lst_lcvp(c, d, roof): return lcvp_hull('lst_lcvp', LC, DIM)
def lst_lcvp_g(c, d, roof): return lcvp_ramp('lst_lcvp_g', LC, DIM)

def gate(name, sd):
    """一扇艏門：外面兩片折起來的鋼板、裡面一格一格的框架。原點＝鉸鏈下端（軸的方向見 hinge），俯仰 0 度＝關著，加大＝往外開"""
    m = Model(name); a, ax = hinge(sd); turn = lambda v: tuple(V(v).dot(e) for e in ax); q = lambda h, i, o=0.: turn(door_plan(sd, h, i, o) - a); hs = (-.6, .5, 1., 3., 5.2); tone = [SMOKE, SCUM, DIM, DIM]
    move = [V((0, 0, -.8)), V((-sd * .55, 0, -.6)), V((-sd * .8, 0, .05))]; p = lambda h, i, o=1.: turn(door_plan(sd, h, i) + move[min(1, int(i))].lerp(move[min(1, int(i)) + 1], i - min(1, int(i))) * o - a)
    vs = [f(h, i) for f in (q, p) for h in hs for i in (0, 1, 2)]; n = len(hs) * 3; fs = []; cs = []
    for j in range(len(hs) - 1):
        for i in (0, 1): fs += [[j * 3 + i + k, j * 3 + i + 1 + k, j * 3 + i + 4 + k, j * 3 + i + 3 + k] for k in (0, n)]; cs += [tone[j], mul(INSIDE, .8)]
        for i in (0, 2): fs.append([j * 3 + i, j * 3 + i + 3, n + j * 3 + i + 3, n + j * 3 + i]); cs.append(SMOKE)
    for j in (0, len(hs) - 1):
        for i in (0, 1): fs.append([j * 3 + i, j * 3 + i + 1, n + j * 3 + i + 1, n + j * 3 + i]); cs.append(DIM)
    solid(m, vs, fs, cs); i0 = len(m.parts); strip = lambda i, u0, u1, h0, h1, o, c: ([q(h0, i + u0, o), q(h0, i + u1, o), q(h1, i + u1, o), q(h1, i + u0, o)], turn(door_out(sd, i)), c)
    for i in (0, 1): plates(m, [strip(i, .03, .97, h, h + .07, .04, mul(DIM, .78)) for h in (1.9, 3.5)]); plates(m, [strip(i, .5, .525, h0, h1, .06, mul(DIM, .82)) for h0, h1 in ((1.05, 1.88), (1.99, 3.48), (3.59, 5.1))]); plates(m, [([q(h, i + u - w, .07), q(h, i + u + w, .07), q(h - d, i + u + w * .2, .07), q(h - d, i + u - w * .2, .07)], turn(door_out(sd, i)), rgb(0x6a5a50)) for u, w, h, d in ((.2, .028, 3.46, 1.2), (.72, .03, 5.05, 1.4))])
    for h in (.2, 1.6, 3., 4.4): [bar(m, p(h, u, 1.06), p(h, v, 1.06), .11, DIM, n=4, kind=PAINT) for u, v in ((.06, 1.), (1., 1.94))]          # 裡面的橫肋與直肋
    for i in (.5, 1., 1.5): bar(m, p(-.4, i, 1.1), p(5., i, 1.1), .09, DIM, n=4, kind=PAINT)
    for h in (.4, 2.4, 4.4): bar(m, q(h - .35, 2, .1), q(h + .35, 2, .1), .19, STEEL, n=6); block(m, (.3, .34, .3), p(h, .1), DARK, STL)          # 鉸鏈、門閂
    group(m, i0); return m
def lst_gate(c, d, roof): return gate('lst_gate', 1)
def lst_gater(c, d, roof): return gate('lst_gater', -1)

def lst_ramp(c, d, roof):
    """艏跳板（寬 4.95 公尺）：鋼板、上面的防滑條、底下的工字樑、兩側的緣條、拉鍊條的眼板。原點＝鉸鏈，朝前平放"""
    m = Model('lst_ramp'); L = 6.5; c = mul(INSIDE, .84); sweep(m, [[(-2.47, -.16, z), (2.47, -.16, z), (2.47, .02, z), (-2.47, .02, z)] for z in (.02, L - .5)] + [[(-2.47, -.1, L), (2.47, -.1, L), (2.47, -.04, L), (-2.47, -.04, L)]], c); i = len(m.parts)
    plates(m, [([(sd * x, .05, z + u) for x, u in ((.25, 0), (2.2, 0), (2.2, .1), (.25, .1))], (0, 1, 0), STEEL) for z in (k * .46 + .3 for k in range(13)) for sd in SIDES]); [block(m, (.16, .3, L - .5), (x, -.28, L / 2 - .2), d, taper=.95) for x in (-1.9, -.65, .65, 1.9)]; [block(m, (4.6, .22, .14), (0, -.25, z), d) for z in (1.2, 3., 4.8)]
    for sd in SIDES: block(m, (.12, .22, L - .8), (sd * 2.38, .1, L / 2 - .2), d); block(m, (.2, .3, .34), (sd * 2.3, .24, L - 1.3), DARK, STL)
    pipe(m, [(-2.4, -.05, 0), (2.4, -.05, 0)], .15, STEEL, 7, STL); group(m, i); return m

def lst_lift(c, d, roof):
    """車輛升降機的平台：和主甲板齊平、四邊的縫、防滑鋼板、繫車的地環"""
    m = Model('lst_lift'); w, h = LIFT[2] * 2 - .16, LIFT[1] - LIFT[0] - .16; block(m, (w, .34, h), (0, -.17, 0), mul(DECKC, .86)); i = len(m.parts); plates(m, [flat(0, 0, -h / 2 + (k + .5) * h / 9, w - .5, .12, STEEL, up=.03) for k in range(9)]); plates(m, [flat(sd * (w / 2 - .09), 0, 0, .1, h - .1, rgb(0x9a8a4a), up=.03) for sd in SIDES]); [post(m, x, z, 0., .07, .16, DARK, n=6) for x in (-1.5, 1.5) for z in (-3.4, 0., 3.4)]
    [block(m, (.2, .3, h - .4), (sd * 1.4, -.46, 0), d) for sd in SIDES]; [block(m, (w - .3, .26, .2), (0, -.44, z), d) for z in (-3.5, 0, 3.5)]; group(m, i); return m

def lst_cover(c, d, roof):
    from convoy_transport import bay_cover
    m = bay_cover(c, d, roof); m.name = 'lst_cover'; return m

def lst_davit(c, d, roof):
    """一對鵝頸形的吊艇架（前後各一支）：軌座、彎臂、斜撐、頂端的滑輪、吊索與吊帶，中間的絞車。+x 朝舷外"""
    m = Model('lst_davit'); c = UP; d = DIM
    for z in (-3.6, 3.6):
        pipe(m, [(.55, -.1, z), (-.5, 2.6, z), (-.6, 5.4, z), (.1, 7., z), (1.3, 7.3, z), (1.55, 7.05, z)], [.4, .36, .32, .28, .24, .2], c, 5); i = len(m.parts); block(m, (1.5, .24, .9), (.4, .1, z), d); bar(m, (-1.5, .1, z), (-.6, 3.4, z), .16, d, .12, PAINT, 5); block(m, (.7, .24, .7), (-1.5, .06, z), d); block(m, (.36, .5, .2), (1.45, 6.9, z), DARK, STL); block(m, (.3, .45, .2), (-.75, 5.6, z), DARK, STL)
        for x in (-.12, .12): wire(m, (1.5 + x, 6.8, z), (1.5 + x * .4, 6.35, z), .05)
        block(m, (.26, .34, .2), (1.5, 6.25, z), DARK, STL); [wire(m, (1.5, 6.2, z), (1.5 + sd * 1.32, 5.92, z * (1.06 if z < 0 else 1.)), .05) for sd in SIDES]; wire(m, (-.75, 5.5, z), (-1.25, 1.1, z * .5), .045); group(m, i)
    i = len(m.parts); bar(m, (-.6, 5.3, -3.6), (-.6, 5.3, 3.6), .12, d, kind=PAINT, n=5); tube(m, [P(-1.25, .85, z) for z in (-1.9, -1.89, -1.72, -1.71, 1.71, 1.72, 1.89, 1.9)], [k * K for k in (.1, .48, .48, .28, .28, .48, .48, .1)], DARK, n=8, kind=STL); block(m, (.8, 1., .9), (-1.25, .5, 0.), d, PLAIN, taper=.9); [block(m, (.5, .8, .16), (-1.25, .4, z), d, taper=.7) for z in (-2., 2.)]; block(m, (1., .12, 4.4), (-1.25, .02, 0.), STEEL); group(m, i); return m

def wheels(m, rows, n=9):
    """輪子：rows＝[(離中線, 前後, 寬)…]。輪胎、內側深色的輪圈、輪轂"""
    for x, z, w in rows:
        for sd in SIDES: i = len(m.parts); pipe(m, [(sd * (x - w / 2), .5, z), (sd * (x + w / 2 - .05), .5, z), (sd * (x + w / 2), .5, z)], [.5, .5, .42], TYRE, n, PLAIN); pipe(m, [(sd * (x + w / 2 - .02), .5, z), (sd * (x + w / 2 + .05), .5, z)], [.27, .16], OLIVE2, 6, PLAIN); group(m, i)

def lst_truck(c, d, roof):
    """GMC CCKW 兩噸半卡車：引擎蓋與水箱罩、帆布頂的駕駛室、木欄車斗、拱頂帆布篷、三軸（後面兩軸雙輪）、備胎、油箱"""
    m = Model('lst_truck'); wheels(m, [(.86, 2.02, .24), (.8, -.98, .46), (.8, -2.1, .46)]); i = len(m.parts); [block(m, (.14, .24, 6.), (sd * .42, .82, -.05), OLIVE2) for sd in SIDES]; [bar(m, (-.7, .5, z), (.7, .5, z), .1, DARK, n=4) for z in (2.02, -.98, -2.1)]; block(m, (.5, .4, .5), (0, .62, -1.5), DARK, PLAIN); block(m, (2.1, .28, .12), (0, .78, 3.1), OLIVE2); block(m, (.8, .3, .3), (0, .98, 3.), DARK, STL); group(m, i)
    sweep(m, [[(x * k, y, z) for x, y in ((-.62, .95), (-.62, 1.5), (-.4, 1.68), (.4, 1.68), (.62, 1.5), (.62, .95))] for z, k in ((1.45, 1.05), (2.75, .9))], OLIVE, PLAIN); i = len(m.parts); block(m, (1.02, .62, .1), (0, 1.22, 2.78), STEEL, GRILLE); [block(m, (.09, .74, .12), (x, 1.2, 2.82), OLIVE2) for x in (-.55, .55)]; [post(m, sd * .72, 2.7, 1.28, 1.52, .11, STEEL, n=6) for sd in SIDES]
    plates(m, [([(sd * .66, y, z) for y, z in ((1.05, 1.6), (1.05, 2.6), (1.42, 2.55), (1.42, 1.6))], (sd, .1, 0), OLIVE2) for sd in SIDES]); group(m, i, len(m.parts) - 1); i = len(m.parts)
    for sd in SIDES: extrude(m, sd * .84, [(1.2, .72), (1.45, .78), (1.62, 1.12), (2.4, 1.12), (2.66, .8), (2.66, .92), (2.44, 1.2), (1.58, 1.2), (1.3, .86), (1.2, .82)], .4, OLIVE); block(m, (.36, .06, .8), (sd * .88, .74, .85), OLIVE2)
    group(m, i); block(m, (1.72, .82, 1.02), (0, 1.36, .86), OLIVE, PLAIN); i = len(m.parts); sweep(m, [[(x * k, y, z0 if y < 2.2 else z1) for x, y in ((-.82, 1.76), (.82, 1.76), (.76, 2.4), (-.76, 2.4))] for z0, z1, k in ((1.34, 1.22, 1.), (.38, .42, 1.))], TILT, CLOTH); plates(m, [([(x, 1.84, 1.36), (x + .66, 1.84, 1.36), (x + .62, 2.26, 1.29), (x + .04, 2.26, 1.29)], (0, .1, 1), WINDOW) for x in (-.7, .04)]); plates(m, [([(sd * .85, y, z) for y, z in ((1.8, .5), (1.8, 1.2), (2.22, 1.12), (2.22, .5))], (sd, 0, 0), WINDOW) for sd in SIDES]); plates(m, [([(sd * .89, y, z) for y, z in ((1., .42), (1., .47), (1.74, .47), (1.74, .42))], (sd, 0, 0), OLIVE2) for sd in SIDES]); [block(m, (.03, .22, .14), (sd * 1.02, 2., 1.36), DARK, PLAIN) for sd in SIDES]; group(m, i)
    block(m, (2.14, .2, 3.6), (0, 1.06, -1.6), OLIVE2); i = len(m.parts)
    for sd in SIDES: block(m, (.06, .5, 3.56), (sd * 1.04, 1.4, -1.6), OLIVE, PLAIN); [block(m, (.05, .1, 3.5), (sd * 1.05, y, -1.6), TEAK[1], WD) for y in (1.76, 1.94)]; [block(m, (.05, .5, .09), (sd * 1.09, 1.74, z), OLIVE2) for z in (-3.2, -2.1, -1.1, 0.)]
    block(m, (2.06, .5, .06), (0, 1.4, -3.4), OLIVE, PLAIN); group(m, i); n = [(-1.06, 1.98), (-1.02, 2.42), (-.62, 2.78), (.62, 2.78), (1.02, 2.42), (1.06, 1.98)]
    sweep(m, [[(x * k, 1.98 + (y - 1.98) * k, z) for x, y in n] for z, k in ((.24, .97), (.2, 1.), (-.7, .985), (-1.6, 1.), (-2.5, .985), (-3.4, 1.), (-3.44, .97))], TILT, CLOTH); i = len(m.parts); plates(m, [([(x * 1.02, y + .02, z + u) for x, y, u in ((p[0], p[1], -.03), (p[0], p[1], .03), (r[0], r[1], .03), (r[0], r[1], -.03))], (p[0] + r[0], 1.6 if p[1] > 2.3 and r[1] > 2.3 else .2, 0), mul(TILT, .7)) for z in (-.7, -2.5) for p, r in zip(n[:-1], n[1:])]); plates(m, [([(-.7, 1.7, -3.47), (.7, 1.7, -3.47), (.66, 2.5, -3.47), (-.66, 2.5, -3.47)], (0, 0, -1), SMOKE)]); group(m, i, i - 1)
    i = len(m.parts); pipe(m, [(.95, .78, -.1), (.95, .78, .42)], .24, OLIVE2, 7, PLAIN); block(m, (.2, .44, .34), (-1., .78, .2), OLIVE); [block(m, (.16, .1, .08), (sd * .8, 1., -3.46), rgb(0x9c3b2c), PLAIN) for sd in SIDES]; group(m, i); return m

def lst_half(c, d, roof):
    """M3A1 半履帶車：裝甲引擎蓋與百葉水箱罩、駕駛室裝甲、敞開的車斗（兩排長凳）、機槍環架、前輪與後面的履帶、側面的地雷架、車頭的滾筒"""
    m = Model('lst_half'); wheels(m, [(.88, 2.1, .26)]); i = len(m.parts)
    for sd in SIDES:
        extrude(m, sd * .86, [(-2.75, .52), (-2.5, .1), (-.3, .02), (.02, .1), (.32, .5), (.2, .84), (-.1, .94), (-2.4, .88), (-2.66, .76)], .32, TYRE, PLAIN); [pipe(m, [(sd * 1.0, y, z), (sd * 1.07, y, z)], r, OLIVE2, 7, PLAIN) for y, z, r in ((.52, .02, .33), (.5, -2.45, .32), (.3, -.55, .17), (.3, -.98, .17), (.3, -1.41, .17), (.3, -1.84, .17))]; plates(m, [([(sd * 1.04, .8, z), (sd * 1.04, .8, z + .06), (sd * 1.04, .95, z + .06), (sd * 1.04, .95, z)], (sd, 0, 0), OLIVE2) for z in (-2., -1.5, -1., -.5)])
    group(m, i); i = len(m.parts); [block(m, (.14, .24, 5.6), (sd * .42, .82, 0.), OLIVE2) for sd in SIDES]; bar(m, (-.7, .5, 2.1), (.7, .5, 2.1), .1, DARK, n=4); pipe(m, [(-.72, .74, 3.12), (.72, .74, 3.12)], .16, OLIVE2, 7, PLAIN); [block(m, (.1, .2, .5), (sd * .5, .78, 2.95), DARK, STL) for sd in SIDES]; group(m, i)
    sweep(m, [[(x * k, y0 + (y - y0) * q, z) for x, y in ((-.72, .95), (-.72, 1.45), (-.5, 1.66), (.5, 1.66), (.72, 1.45), (.72, .95))] for z, k, q, y0 in ((1.1, 1.04, 1.06, .95), (2.8, .86, .86, .95))], OLIVE, PLAIN); i = len(m.parts); block(m, (1., .54, .1), (0, 1.2, 2.82), STEEL, GRILLE); [post(m, sd * .74, 2.72, 1.18, 1.4, .1, STEEL, n=6) for sd in SIDES]; plates(m, [([(sd * .73, y, z) for y, z in ((1.05, 1.5), (1.05, 2.3), (1.38, 2.25), (1.38, 1.5))], (sd, .1, 0), OLIVE2) for sd in SIDES])
    for sd in SIDES: extrude(m, sd * .86, [(1.3, .74), (1.5, .84), (1.7, 1.14), (2.5, 1.14), (2.72, .84), (2.72, .94), (2.54, 1.22), (1.64, 1.22), (1.4, .92), (1.3, .84)], .4, OLIVE)
    group(m, i, len(m.parts) - 1); w = .98; q = 14
    ringv = lambda z, open_: [(w, .92, z), (w, 2.02, z), (w - .07, 2.02, z), (w - .07, .98 if open_ else 1.98, z), (-w + .07, .98 if open_ else 1.98, z), (-w + .07, 2.02, z), (-w, 2.02, z), (-w, .92, z)]          # 車斗：U 形的裝甲板，後面有門
    rows = [ringv(z, True) for z in (1.1, -2.72)]; vs = [p for r in rows for p in r]; n = 8; solid(m, vs, [[i_, (i_ + 1) % n, n + (i_ + 1) % n, n + i_] for i_ in range(n)] + [list(range(n)), list(range(n, 2 * n))], [OLIVE, OLIVE2, mul(OLIVE, .78), SMOKE, mul(OLIVE, .78), OLIVE2, OLIVE, OLIVE2, OLIVE, OLIVE], PLAIN); i = len(m.parts)
    sweep(m, [[(x, y, z) for x, y, z in ((-w, 1.5, z0 + .02), (w, 1.5, z0 + .02), (w * .96, 2.22, z1), (-w * .96, 2.22, z1))] for z0, z1 in ((1.16, 1.02), (1.08, .94))], OLIVE, PLAIN); plates(m, [([(x, 1.78, 1.17), (x + .6, 1.78, 1.17), (x + .58, 2.06, 1.115), (x + .02, 2.06, 1.115)], (0, .2, 1), WINDOW) for x in (-.7, .1)]); block(m, (2 * w - .1, 1.04, .07), (0, 1.5, -2.7), OLIVE, PLAIN); plates(m, [([(x, 1.05, -2.76), (x + .04, 1.05, -2.76), (x + .04, 2., -2.76), (x, 2., -2.76)], (0, 0, -1), OLIVE2) for x in (-.42, .38)]); [block(m, (.34, .4, 2.7), (sd * .72, 1.18, -1.2), TILT, CLOTH) for sd in SIDES]; block(m, (.5, .5, .5), (.44, 1.24, .45), TILT, CLOTH); block(m, (.5, .5, .5), (-.44, 1.24, .45), TILT, CLOTH); group(m, i)
    i = len(m.parts); [block(m, (.12, .36, 1.9), (sd * 1.06, 1.24, -1.5), OLIVE2) for sd in SIDES]; [plates(m, [([(sd * 1.13, 1.1, z), (sd * 1.13, 1.1, z + .06), (sd * 1.13, 1.4, z + .06), (sd * 1.13, 1.4, z)], (sd, 0, 0), SMOKE) for z in (-2.2, -1.8, -1.4, -1., -.7)]) for sd in SIDES]          # 地雷架
    pipe(m, [(-.5, 2.02, .1), (-.5, 2.34, .1)], .06, OLIVE2, 4, PLAIN); o = [(-.5 + .42 * math.cos(a), 2.36, .1 + .42 * math.sin(a)) for a in (k / 9 * math.tau for k in range(9))]; r = [(-.5 + (x + .5) * .84, y, .1 + (z - .1) * .84) for x, y, z in o]
    vs = o + [(x, y + .08, z) for x, y, z in o] + [(x, y + .08, z) for x, y, z in r] + r; solid(m, vs, [[j * 9 + k, j * 9 + (k + 1) % 9, (j + 1) % 4 * 9 + (k + 1) % 9, (j + 1) % 4 * 9 + k] for j in range(4) for k in range(9)], OLIVE2, PLAIN); block(m, (.14, .2, .8), (-.5, 2.56, .3), DARK, STL); pipe(m, [(-.5, 2.6, .66), (-.5, 2.62, 1.5)], [.05, .035], DARK, 5, STL); block(m, (.2, .22, .3), (-.72, 2.55, .34), OLIVE, PLAIN); [bar(m, (-.5, 2.4, .1), (-.5, 2.5, .2), .05, DARK, n=3)]; [bar(m, (x, 2.0, z), (x * .98, 2.38, z), .04, OLIVE2, n=3) for x, z in ((-.92, .1),)]; group(m, i); return m

# 零件表（每一欄的意思見 ships.py 的 FLEET）；數字是實船公尺
ENTRY = dict(build=lst, pre='lst_', guns=sys.modules[__name__], tints=(PALE, DIM, DECKC), hull=dict(length=99.9, beam=15.2, draft=4.3), models=[], roofs=[], seats=(HULL, [], (), []), kinds=dict(
    heavy=dict(yaw='lst_heavy', pitch='lst_heavy_g', muz=[(0, 0)], scar=(1.1, .02), **BOFORS), single=dict(pitch='lst_single', axis=(0, 0, .28), muz=[(0, .03)], reach=1.75), davit=dict(yaw='lst_davit'), lcvp=dict(yaw='lst_lcvp', pitch='lst_lcvp_g', axis=(0, .56, 5.02), muz=[], reach=0.),
    gate=dict(pitch='lst_gate', axis=(0, 0, 0), muz=[], reach=0.), gater=dict(pitch='lst_gater', axis=(0, 0, 0), muz=[], reach=0.), ramp=dict(pitch='lst_ramp', axis=(0, 0, 0), muz=[], reach=0.), lift=dict(yaw='lst_lift'), cover=dict(yaw='lst_cover'), truck=dict(yaw='lst_truck'), half=dict(yaw='lst_half'), stowt=dict(yaw='lst_truck'), stowh=dict(yaw='lst_half')))
