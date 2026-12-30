# 登陸船團的小版：攻擊運輸艦、戰車登陸艦、巡洋艦。一艘一個網格，每艘 4,500 面以內（手機同時會有五、六艘）；遠看剪影、近看零件都要認得出來。
# 用法：blender --background --python abendrot-godot/tools/blender/convoy.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 全部用實船公尺寫，匯出縮成 K＝.2053，和戰艦的小版一樣（見 ships_kit.py）：擺在 200～500 公尺外，看起來像 1～2.5 公里外。
# 座標：x 左右（+x 是左舷）、y 向上（0＝水線）、z 往船頭；原點在水線正中央。s＝離船頭幾公尺，h＝離水線幾公尺，下面的數字除了標「估計」的，都是照圖或照片量的。
#
# convoy_transport＝美國攻擊運輸艦貝菲爾德號（APA-33），猶他灘的旗艦。
#   全長 150.1、寬 21.2、滿載吃水 8.1 公尺；LCVP 12 艘、LCM 4 艘、LCP(L) 3 艘；五吋砲艏艉各一門、20 公厘單管：https://en.wikipedia.org/wiki/Bayfield-class_attack_transport
#   位置與高度：美國海軍造船局的迷彩圖 80-G-177454（左舷、俯視、有英尺比例尺）https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/images/g100000/g177454c.htm
#   升起的吊桿、攀爬網、右舷舷梯、浮筏架、煙囪的黑蓋、前桅的床墊天線、塗裝（主甲板以下深藍、以上霧灰）：1944 年 6 月 6 日停在猶他灘外的照片 80-G-252377
#     https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/sh-usn/usnsh-b/apa33.htm ，與 1943 年 11 月 21 日的 19-N-55818 https://shipscribe.com/usnaux/APA/APA36-p.html
# convoy_lst＝戰車登陸艦 LST(2)：全長 99.9、寬 15.2 公尺，滿載吃水艏 2.5、艉 4.3 公尺；LCVP 2～6 艘、40 與 20 公厘砲：https://en.wikipedia.org/wiki/LST_Mk.2
#   上層結構的位置與高度量自 LST-388 的側面，艉部砲座看同一張近處的 LST-325（諾曼第，1944 年 6 月 12 日，80-G-252797）https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/events/wwii-eur/normandy/normandy.htm
#   三對吊艇架、浮筏、攀爬網、砲座、列板線、水線黑帶與船頭的門：猶他灘上的 LST-357。甲板上是 CCKW 兩噸半卡車（長 6.4、寬 2.2、高 2.8 公尺）與 M3 半履帶車（長 6.2、寬 2.2 公尺），排法估計。
# convoy_cruiser＝英國巡洋艦貝爾法斯特號，E 砲擊隊旗艦，6 月 6 日清晨在黃金灘、朱諾灘外開火：全長 187.0、寬 21（1942 年加了突出部）、吃水約 6 公尺。https://en.wikipedia.org/wiki/HMS_Belfast
#   位置與高度量自德文港船廠 1942 年 11 月 16 日的索具竣工圖（格林威治博物館，側面與俯視）https://www.rmg.co.uk/collections/objects/rmgc-object-50686
#   1944 年 6 月船上還有四吋雙聯裝六座、砰砰砲兩座、三聯裝魚雷管兩座、彈射器和兩具飛機吊車；水上飛機 1943 年 6 月就卸下岸了，所以彈射器是空的。
# 編號：一大塊結構一個（船殼、甲板、艦橋、煙囪、吊桿、砲……11～13 組，見 Boat.tag）。零件各自編號的話，400 公尺外整艘只剩描線，會糊成一條黑線。
# 取捨：欄杆和大部分的索具不做，桅桁、撐條比實物粗；浮筏、舷窗與 20 公厘砲比實船少（每艘六門），LST 的 40 公厘砲六門做五門，運輸艦的 LCP(L) 三艘做兩艘。估計的地方：砲塔中間那管退後 0.8 公尺、吊車收平往前、探照燈的位置、20 公厘砲的朝向、小艇的配色。
#   運輸艦前貨艙口上的兩艘 LCM 墊高到前桅座頂上（兩座甲板室之間只有 13.6 公尺，艇長 15.2）；貝爾法斯特號的海軍部 25 型破碎迷彩只留深淺兩塊灰的交錯，不是照原圖樣。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ships_kit import *

OLIVE, OLIVE2, TILT, TYRE = rgb(0x55583f), rgb(0x474a36), rgb(0x68664f), rgb(0x2a2a28)          # 軍車：車身、深一階、帆布篷、輪胎
SMOKE, ROPE, FLOATS, WINDOW, SCUM = rgb(0x2b2d2f), rgb(0x8b8269), rgb(0x7a7566), rgb(0x23292d), rgb(0x5b5a4c)           # 煙囪頂、繩網、救生浮筏、玻璃、水線的污漬
SIDES = (-1, 1); AFT = math.pi

class Boat(Model):
    """一艘船：L＝全長，Z(s)＝離船頭 s 公尺的位置。tag＝現在加的零件屬於哪一塊結構：同一塊用同一個編號（seal），只有塊與塊之間描線"""
    def __init__(self, name, L): super().__init__(name); self.L = L; self.tag = 'hull'; self.tags = []
    def add(self, verts, faces, *a, **k):
        if sum(verts[p].dot(verts[q].cross(verts[r])) for p, q, r in faces) < 0: faces = [f[::-1] for f in faces]          # 有凹槽的零件（砲座、煙囪蓋）自動判斷朝外會判反，用體積的正負再校一次
        super().add(verts, faces, *a, **k); self.tags.append(self.tag)
    def Z(self, s): return self.L / 2 - s
    def seal(self):
        ids = {t: 4 + 4 * i for i, t in enumerate(dict.fromkeys(self.tags))}; assert len(ids) < 16          # 編號只有 6 位元（shaders/ident.gdshader），不能撞號
        self.parts = [p[:4] + (ids[t],) + p[5:] for p, t in zip(self.parts, self.tags)]; return self

# ---- 省面數的基本形狀 ----

def plates(m, quads, kind=PLAIN):
    """貼在牆上的薄片（門、窗、舷窗、板縫、鏽痕）：quads＝[(四角, 朝外的方向, 顏色)…]。背面往牆裡收成淺錐，零件才是封閉的；背面匯出時不畫，一片只有兩個三角形"""
    key = lambda q: (tuple(round(c * .8) for c in q[1]), q[2])          # 同一個方向、同一個顏色的算一個零件（門框和門板疊在一起，分開才不會互相穿過）
    for w in dict.fromkeys(map(key, quads)): plates_one(m, [q for q in quads if key(q) == w], kind)

def plates_one(m, quads, kind):
    vs = []; fs = []; cs = []
    for pts, n, col in quads:
        q = [P(*p) for p in pts]; n = P(*n).normalized(); c = sum(q, V((0, 0, 0))) / 4
        if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) < 0: q = q[::-1]
        b = len(vs); vs += [q[0], q[1], q[2], q[0], q[2], q[3]]; fs += [[b, b + 1, b + 2], [b + 3, b + 4, b + 5]]; a = c - (q[1] - q[0]).cross(q[2] - q[0]).normalized() * .16 * K
        for i in range(4): b = len(vs); vs += [q[(i + 1) % 4], q[i], a]; fs.append([b, b + 1, b + 2])
        cs += [col] * (len(vs) - len(cs))
    m.add(vs, fs, cs, kind); PLATES[id(vs)] = (vs, 2, 4)

def tile(f, u, v, W, H, col, w=.1):
    """牆面座標 f 上的一片：中心 (u, v)、寬 W、高 H"""
    o = f(0, 0, 0); a = f(0, 0, 1); return [f(u + i * W / 2, v + j * H / 2, w) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], tuple(a[i] - o[i] for i in range(3)), col

def flat(x, y, z, W, D, col, yaw=0.):
    """平放在甲板或頂面上的一片"""
    f = At(x, y, z, yaw); return [f(i * W / 2, .08, j * D / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (0, 1, 0), col

def spar(m, pts, rs, col, n=3, kind=PAINT):
    """細長的管子：桅杆、吊桿、索、砲管。比 tube 省，頭尾不加中心點"""
    pts = [V(p) for p in pts]; rings = []; u = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); u = d.cross(V((0, 1, 0)) if abs(d.y) < .9 else V((1, 0, 0))).normalized() if u is None else (u - d * u.dot(d)).normalized(); w = d.cross(u); r = rs[i] if isinstance(rs, (list, tuple)) else rs
        rings.append([tuple(p + (u * math.cos((j + .5) / n * math.tau) + w * math.sin((j + .5) / n * math.tau)) * r) for j in range(n)])
    sweep(m, rings, col, kind, True)

def cup(m, plan, y0, y1, col, floor, deep=1.1, inset=.3, foot=1.):
    """有矮圍牆的平台（砲座、露天艦橋）：外牆、從牆頂往裡斜下去的內牆、凹下去的地板。foot＝底部縮放"""
    n = len(plan); cx = sum(p[0] for p in plan) / n; cz = sum(p[1] for p in plan) / n; far = max(math.hypot(x - cx, z - cz) for x, z in plan); k = 1 - inset / far; t = (foot + (1 - foot) * (y1 - deep - y0) / (y1 - y0)) * k * .995
    ring = lambda q, y: [(cx + (x - cx) * q, y, cz + (z - cz) * q) for x, z in plan]; vs = ring(foot, y0) + ring(1., y1) + ring(t, y1 - deep)
    solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in (0, 1) for i in range(n)] + [list(range(n)), list(range(2 * n, 3 * n))], [col] * n + [mul(col, .78)] * n + [mul(col, .7), floor], PAINT)

def tier(m, plan, y0, y1, col, roof=None, top=1.): prism(m, plan, y0, y1, col, roof, top); return plan
def box_plan(m, s0, s1, w, x=0.): return [(x + w, m.Z(s0)), (x + w, m.Z(s1)), (x - w, m.Z(s1)), (x - w, m.Z(s0))]
def side_plan(m, rows): return [(w, m.Z(s)) for s, w in rows] + [(-w, m.Z(s)) for s, w in rows[::-1]]

def glaze(m, plan, y, W, H, step, col=WINDOW, z0=-1e9, z1=1e9, kind=PLAIN):
    """沿著一層甲板室的外牆排一圈窗：只排中心落在 z0～z1 之間的"""
    cx = sum(p[0] for p in plan) / len(plan); cz = sum(p[1] for p in plan) / len(plan); out = []
    for (x0, a), (x1, b) in zip(plan, plan[1:] + plan[:1]):
        L = math.hypot(x1 - x0, b - a); k = int((L - .5 * W) / step)
        nx, nz = (b - a) / L, (x0 - x1) / L
        if nx * ((x0 + x1) / 2 - cx) + nz * ((a + b) / 2 - cz) < 0: nx, nz = -nx, -nz
        for i in range(k):
            t = (i + .5) / k; x, z = x0 + (x1 - x0) * t, a + (b - a) * t
            if z0 <= z <= z1: out.append(tile(At(x, y, z, math.atan2(nx, nz)), 0, 0, W, H, col))
    plates(m, out, kind)

def on_side(m, w, rows, col=WINDOW, sides=SIDES, kind=PLAIN):
    """左右兩面側牆上的薄片：rows＝[(s, 中心高度, 寬, 高[, 顏色, 離牆多遠])…]，w＝牆離中線多遠"""
    plates(m, [tile(At(sd * w, y, m.Z(s), sd * math.pi / 2), 0, 0, W, H, c[0] if c else col, c[1] if len(c) > 1 else .1) for s, y, W, H, *c in rows for sd in sides], kind)

def on_end(m, s, rows, yaw=0., col=WINDOW, kind=PLAIN):
    """朝前（yaw＝0）或朝後（AFT）的牆上的薄片：rows＝[(x, 中心高度, 寬, 高[, 顏色, 離牆多遠])…]"""
    plates(m, [tile(At(x, y, m.Z(s), yaw), 0, 0, W, H, c[0] if c else col, c[1] if len(c) > 1 else .1) for x, y, W, H, *c in rows], kind)

def door(s, y, light, W=1.1): return [(s, y + 1.05, W + .3, 2.2, light), (s, y + 1.05, W - .2, 1.7, SMOKE, .16)]

# ---- 艦體 ----

def shell(m, rows, bands, deck, patch=None):
    """艦體：rows＝[(甲板的 s, 甲板半寬, 水線的 s, 水線半寬, 甲板高)…]。bands＝由下往上的色帶 [(上緣高度, 顏色)…]，最後一條到甲板。patch(第幾段, 第幾帶)＝把那一塊換成別的顏色（兩個三角形各一個，邊緣才會是斜的）"""
    vs = []; fs = []; cs = []; n = len(bands) + 1; soft = []
    for s, w, q, u, h in rows:
        for y in [-1.6] + [min(t, h - .05) for t, _ in bands[:-1]] + [h]:
            f = max(0., y) / h; vs += [(x, y, m.Z(q + (s - q) * (f ** .45 if s > q else f))) for x in (u + (w - u) * f ** 1.4, -u - (w - u) * f ** 1.4)]          # 船尾是圓弧的，船頭是直的
    i = lambda a, b, sd: (a * n + b) * 2 + sd
    for a in range(len(rows) - 1):
        hard = rows[a + 1][0] - rows[a][0] < 2.
        for sd in (0, 1):
            for b, (_, c) in enumerate(bands):
                c1, c2 = (patch and patch(a, b)) or (c, c)
                if not hard: soft += [len(fs), len(fs) + 1]
                fs += [[i(a, b, sd), i(a + 1, b, sd), i(a + 1, b + 1, sd)], [i(a, b, sd), i(a + 1, b + 1, sd), i(a, b + 1, sd)]]; cs += [c1, c2]
        fs += [[i(a, n - 1, 0), i(a + 1, n - 1, 0), i(a + 1, n - 1, 1), i(a, n - 1, 1)], [i(a, 0, 0), i(a + 1, 0, 0), i(a + 1, 0, 1), i(a, 0, 1)]]; cs += [deck, bands[0][1]]
    for a in (0, len(rows) - 1):
        for b, (_, c) in enumerate(bands): fs.append([i(a, b, 0), i(a, b, 1), i(a, b + 1, 1), i(a, b + 1, 0)]); cs.append(c)
    solid(m, vs, fs, cs, PAINT, soft); m.high = table([(r[0], r[4]) for r in rows]); m.wide = table([(r[0], r[1]) for r in rows]); m.rows = rows
    v, f = m.parts[-1][:2]; m.tree = BVHTree.FromPolygons(v, f)

def skin(m, sd, s, h, out=.1):
    """船殼表面的一點：從舷外往中線打一條射線"""
    h = min(h, m.high(s) - .1)
    for d in (0., .15, .4, .8, 1.4):
        k = s + d if s < m.L / 2 else s - d; p = m.tree.ray_cast(P(sd * 40, h, m.Z(k)), V((-sd, 0, 0)))
        if p[0] is not None: return (p[0].x / K + sd * out, h, m.Z(k))
    return (0., h, m.Z(s))

def hullside(m, quads, sides=SIDES, kind=PLAIN, out=.1):
    """貼著船殼的薄片：quads＝[(四角 [(s, h)…], 顏色)…]，左右舷各一份"""
    plates(m, [([skin(m, sd, s, h, out) for s, h in q], (sd, 0, 0), c) for q, c in quads for sd in sides], kind)

def strake(m, h, s0, s1, col, thick=.28, sheer=0.):
    """一道縱向的外板搭接線。h＝離水線多高；sheer＞0 時跟著甲板的弧度，離甲板 sheer 公尺"""
    at = [s0] + [r[0] for r in m.rows if s0 + 2 < r[0] < s1 - 2] + [s1]; y = (lambda s: m.high(s) - sheer) if sheer else (lambda s: h)
    hullside(m, [([(a, y(a) - thick / 2), (b, y(b) - thick / 2), (b, y(b) + thick / 2), (a, y(a) + thick / 2)], col) for a, b in zip(at, at[1:])])

def seams(m, rows, col, W=.24): hullside(m, [([(s - W / 2, a), (s + W / 2, a), (s + W / 2, b), (s - W / 2, b)], col) for s, a, b in rows])
def ports(m, rows, size=.5, col=WINDOW): hullside(m, [([(s - size / 2, h - size / 2), (s + size / 2, h - size / 2), (s + size / 2, h + size / 2), (s - size / 2, h + size / 2)], col) for s, h in rows], out=.12)
def rust(m, rows, col=STREAK): hullside(m, [([(s - W / 2, h), (s + W / 2, h), (s + W * .12, h - L), (s - W * .12, h - L)], col) for s, h, L, W in rows], out=.16)

def climb_net(m, s, W, top, foot, sides=SIDES, across=4, down=5):
    """舷側的攀爬網：直繩與橫繩各一片薄片"""
    q = [([(x - .16, foot), (x + .16, foot), (x + .16, top), (x - .16, top)], ROPE) for x in (s - W / 2 + W * i / across for i in range(across + 1))]; hullside(m, q, sides, out=.2)
    q = [([(s - W / 2, y - .13), (s + W / 2, y - .13), (s + W / 2, y + .13), (s - W / 2, y + .13)], ROPE) for y in (foot + (top - foot) * (i + .5) / down for i in range(down))]; hullside(m, q, sides, out=.27)

def anchor(m, s, h, col):
    """錨孔、收在孔口的錨、往下流的鏽"""
    hullside(m, [([(s - .8, h - .7), (s + .8, h - .7), (s + .8, h + .8), (s - .8, h + .8)], SMOKE)], out=.17)
    for sd in SIDES:
        x, y, z = skin(m, sd, s, h - .5, .25); slab(m, At(x, y, z, sd * 1.35), (.45, 2.2, .5), (0, 0, 0), col); slab(m, At(x, y, z, sd * 1.35), (2.2, .6, .55), (0, -1.1, 0), col, taper=.7)
    rust(m, [(s, h - 1.4, 3., .8)])

# ---- 甲板上的東西 ----

def vent(m, x, s, y, h, r, col, n=4):
    """蘑菇頭通風筒"""
    z = m.Z(s); prism(m, oval(x, z, r, r, n), y - .2, y + h, col, soft=True); prism(m, oval(x, z, r * 1.7, r * 1.7, n), y + h - .1, y + h + r, col, top=.6)

def winch(m, x, s, y, col, yaw=0.):
    """捲揚機：橫的捲筒、中間的馬達"""
    f = At(x, y, m.Z(s), yaw); spar(m, [f(-1.25, .6, 0), f(1.25, .6, 0)], .6, SMOKE, 5); slab(m, f, (1.1, 1.3, 1.7), (.2, .55, -.3), col, taper=.75)

def hatch(m, s0, s1, w, y, h, col, lid=rgb(0x55564e)):
    """貨艙口：圍板與蓋著防水帆布的艙蓋，帆布上一道道的壓條"""
    p = box_plan(m, s0, s1, w); prism(m, p, y - .4, y + h, col); prism(m, box_plan(m, s0 - .2, s1 + .2, w + .2), y + h - .1, y + h + .25, lid, kind=CLOTH)

def twenty(m, f, col, lift=.6):
    """20 公厘單管機砲：錐座、砲身、砲管、兩片砲盾"""
    spar(m, [f(0, -.1, 0), f(0, 1.2, 0)], [.45, .2], col); c, s_ = math.cos(lift), math.sin(lift)
    spar(m, [f(0, 1.3 - .7 * s_, -.7 * c), f(0, 1.3 + 2.4 * s_, 2.4 * c)], [.22, .1], STEEL, 3, STL); slab(m, f, (1.5, 1., .14), (0, 1.35, .42), col)

def forty(m, f, col, barrels=2, lift=.55):
    """40 公厘波佛斯機砲：圓座、砲架、兩側的座位、砲管（根部粗、砲口喇叭）"""
    sweep(m, [[f(r * math.cos(i * math.tau / 6), y, r * math.sin(i * math.tau / 6)) for i in range(6)] for r, y in ((1., -.1), (.8, .7))], col); w = .5 * barrels; c, s_ = math.cos(lift), math.sin(lift)
    slab(m, f, (w + .9, 1.1, 1.5), (0, 1.15, -.2), col, taper=.8); slab(m, f, (w + 1.5, .5, .7), (0, .85, -.75), STEEL)
    for i in range(barrels):
        u = (i - (barrels - 1) / 2) * .55; spar(m, [f(u, 1.5, 0), f(u, 1.5 + 1.4 * s_, 1.4 * c), f(u, 1.5 + 3.6 * s_, 3.6 * c)], [.24, .17, .12], STEEL, 3, STL)

def five_inch(m, f, col, lift=.45):
    """5 吋 L/38 單管砲（沒有砲盾的那一型）：底座、砲架、搖架、砲管（長 38 倍徑，約 4.8 公尺）"""
    sweep(m, [[f(r * math.cos(i * math.tau / 7), y, r * math.sin(i * math.tau / 7)) for i in range(6)] for r, y in ((1.7, -.1), (1.3, .7))], col); c, s_ = math.cos(lift), math.sin(lift)
    for u in SIDES: slab(m, f, (.4, 1.7, 1.9), (u * .75, 1.4, -.1), col, taper=.7)
    slab(m, f, (1.1, .9, 2.4), (0, 1.8, -.9), STEEL); spar(m, [f(0, 2. - .9 * s_, -.9 * c), f(0, 2. + 1.8 * s_, 1.8 * c), f(0, 2. + 1.9 * s_, 1.9 * c), f(0, 2. + 5. * s_, 5. * c)], [.42, .38, .27, .2], col, 4)

def float_raft(m, f, W, H, col=FLOATS, n=6):
    """救生浮筏，靠在牆上或架上（f 朝外）：一圈扁長的浮筒，中間是深色的網底"""
    e = lambda k, w: [f(W / 2 * k * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), H / 2 * k * math.copysign(abs(math.sin(a)) ** .7, math.sin(a)), w) for a in ((i + .5) / n * math.tau for i in range(n))]
    sweep(m, [e(1., -.05), e(1., .45)], col, CLOTH); plates(m, [tile(f, 0, 0, W * .56, H * .62, NET, .55)])

def lcvp(m, x, y, s, col, inner, yaw=0., open_=True, L=11., W=3.2, H=1.95):
    """登陸艇 LCVP（長 11.0、寬 3.2 公尺）：平底、船頭是整片跳板，中間凹下去的載員艙，後面是引擎罩與舵手的位置。open_＝False 只畫外形（疊在下面、看不到裡面的）"""
    f = At(x, y, m.Z(s), yaw); st = [(-.5, .9, .3), (.2, 1., 0.), (.5, .86, .95)]
    vs = [f(u * W / 2 * k * (.8 if v == 0 else 1.), (lo if v == 0 else H + (.18 if t > .4 else 0.)), L * t) for t, k, lo in st for u, v in ((-1, 0), (-1, 1), (1, 1), (1, 0))]; dk = mul(col, .8)
    fs = [[j * 4 + i, j * 4 + (i + 1) % 4, j * 4 + 4 + (i + 1) % 4, j * 4 + 4 + i] for j in (0, 1) for i in (0, 2, 3)] + [[0, 1, 2, 3], [8, 9, 10, 11]]; cs = [col, col, SCUM] * 2 + [col, dk]
    if open_:
        o = len(vs); w = W * .41; vs += [f(u * w, v, L * t) for v in (H, .75) for t, u in ((-.18, -1), (-.18, 1), (.44, 1), (.44, -1))]; b = o + 4
        fs += [[1, 2, o + 1, o], [1, o, o + 3, 9, 5], [2, 6, 10, o + 2, o + 1], [9, o + 3, o + 2, 10], [o, o + 1, b + 1, b], [o + 1, o + 2, b + 2, b + 1], [o + 2, o + 3, b + 3, b + 2], [o + 3, o, b, b + 3], [b, b + 1, b + 2, b + 3]]; cs += [col] * 4 + [inner] * 4 + [mul(inner, .75)]
    else: fs += [[1, 5, 6, 2], [5, 9, 10, 6]]; cs += [inner, inner]
    solid(m, vs, fs, cs, PAINT)
    if open_: slab(m, f, (W * .5, .55, L * .2), (0, H + .15, -L * .33), dk, taper=.8)
    plates(m, [tile(At(*f(0, 1.55, L * .5 - .02), yaw), 0, 0, W * .5, .7, inner, .16)])

def lcm(m, x, y, s, col, inner):
    """機械化登陸艇 LCM(3)（長 15.2、寬 4.3 公尺）：比 LCVP 長一半，船尾有舵手的鋼板圍座"""
    lcvp(m, x, y, s, col, inner, 0., True, 15.2, 4.3, 2.5); f = At(x, y, m.Z(s)); slab(m, f, (1.7, 1.5, 1.7), (0, 3.4, -5.2), col, taper=.9); plates(m, [flat(x, y + 4.1, m.Z(s) - 5.2, 1.2, 1.2, SMOKE)])

def transport():
    NAVY, HAZE, PALE, DIM, DECKC, LC = rgb(0x47535f), rgb(0x98a1a3), rgb(0xa8b0b0), rgb(0x7e8a8e), rgb(0x56616a), rgb(0x6f7a7c); WELL = rgb(0x4d5550)
    m = Boat('convoy_transport', 150.1); Z = m.Z; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw)
    # ---- 船殼：主甲板以下海軍藍、以上霧灰；水線一道污漬 ----
    shell(m, [(1., .4, 3.2, .2, 12.), (4.4, 2.7, 6., 1.2, 11.3), (8., 4.6, 9., 2.4, 10.7), (15.5, 6.8, 16., 4.8, 10.), (18.7, 7.5, 18.9, 5.7, 7.4), (32., 9.7, 32., 8.7, 6.7), (48., 10.6, 48., 10.3, 5.9), (70., 10.6, 70., 10.6, 5.5), (92., 10.6, 92., 10.6, 5.5), (112., 10.6, 112., 10.3, 5.6), (130., 9., 130., 7., 6.1), (142., 6., 140.5, 3., 6.8), (147.6, 3.6, 143.6, 1., 7.), (150.1, 1.6, 145.4, .4, 7.1)], [(.45, SMOKE), (.95, SCUM), (5.1, NAVY), (99., HAZE)], DECKC)
    LINE, SEAM, FEND = rgb(0x363f49), rgb(0x3b4550), rgb(0x5f6c78)
    strake(m, 2.3, 8., 141., LINE); strake(m, 3.7, 6.4, 144., LINE)
    seams(m, [(s, 2.5, 3.7) for s in (27., 57., 86., 118.)] + [(s, 1., 2.3) for s in (40., 70., 101., 130.)] + [(s, 3.9, 5.) for s in (22., 49., 75., 98., 124.)], SEAM)
    seams(m, [(s, 1.3, 4.6) for s in (45., 61., 78., 94., 110., 125.)], FEND, .4)                                 # 舷側的護條（照片裡一根一根直的）
    ports(m, [(s, 8.7) for s in (9., 11.6, 14.2)]); ports(m, [(s, 6.1) for s in (16.4, 20.5, 24., 134., 138., 142.)], .45)
    rust(m, [(22.6, 5.2, 2.6, .5), (55., 5., 3., .55), (71.4, 4.9, 2.2, .45), (97., 5., 3.2, .5), (116.4, 5., 2.4, .5), (136., 5.4, 2.6, .5)]); anchor(m, 4.6, 9.2, SMOKE)
    m.tag = 'rafts'; climb_net(m, 31., 4.4, 6.9, .7); climb_net(m, 106.6, 4.4, 5.8, .7)
    hullside(m, [([(66.6, 5.6), (67.6, 5.9), (73.4, 1.3), (72.6, .9)], PALE)], (-1,), out=.55)                   # 右舷放下的舷梯
    slab(m, f(-11.5, 1., 73.2), (1.2, .2, 1.4), (0, 0, 0), PALE)
    # ---- 甲板：起錨機、艙口、桅樓、捲揚機 ----
    m.tag = 'deck'
    for sd in SIDES: post(m, sd * 1.5, Z(9.4), 10.4, 12., .8, DIM, .6, SMOKE, 7); spar(m, [(sd * 1.5, 11.1, Z(8.6)), (sd * 2.3, 11.5, Z(4.8))], .2, SMOKE, 3, STL); [slab(m, f(sd * (m.wide(s) - .7), m.high(s), s), (.6, .9, 1.8), (0, .2, 0), SMOKE) for s in (12.4,)]
    slab(m, f(0, 10.6, 7.6), (2.2, .9, 1.6), (0, .3, 0), DIM)
    hatch(m, 22.4, 30., 3.4, 6.9, 1.2, DIM); hatch(m, 37.4, 48.6, 5.4, 6.1, 1.4, DIM); hatch(m, 54.4, 68., 5.4, 5.6, 1.4, DIM); hatch(m, 115.6, 127., 4., 5.7, 1.3, DIM); hatch(m, 99., 105., 1.3, 15.2, .8, DIM)
    p = tier(m, [(5.2, Z(32.2)), (5.2, Z(36.4)), (-5.2, Z(36.4)), (-5.2, Z(32.2))], 6., 9.4, HAZE, DECKC); q = tier(m, box_plan(m, 50., 53.6, 4.6), 5.6, 8.6, HAZE, DECKC)
    on_end(m, 36.4, [(0, 7.2, 1.1, 2., SMOKE)], AFT); on_end(m, 53.6, [(2.6, 7., 1.1, 2., SMOKE), (-2.6, 7., 1.1, 2., SMOKE)], AFT); on_side(m, 5.2, [(34.3, 8.2, .6, .6)]); on_side(m, 4.6, [(51.8, 7.3, .6, .6)])
    for x, s, y, yaw in ((2.4, 32.9, 9.4, 0.), (-2.4, 32.9, 9.4, 0.), (2.9, 52.97, 8.6, AFT), (-2.9, 52.97, 8.6, AFT), (2., 114.6, 5.7, AFT), (-2., 114.6, 5.7, AFT)): winch(m, x, s, y, DIM, yaw)
    for x, s, y in ((7.6, 39.6, 6.3), (-7.6, 39.6, 6.3), (8., 66.6, 5.5), (-8., 66.6, 5.5)): vent(m, x, s, y, 1.6, .5, HAZE)
    # ---- 艦橋：前緣是圓弧，兩層橫貫全寬的翼台，中間夾著有窗的駕駛室 ----
    m.tag = 'bridge'
    bow = lambda w, s0, s1: side_plan(m, [(s0, w * .5), (s0 + .7, w * .82), (s0 + 1.8, w), (s1, w)])
    a = tier(m, bow(10.3, 69.8, 83.), 5., 10.9, HAZE, DECKC); b = tier(m, bow(8.2, 71., 82.4), 10.7, 13.2, HAZE); cup(m, bow(10.9, 70.2, 81.8), 12.9, 14.7, PALE, DECKC, 1.1)
    c = tier(m, bow(6., 71., 80.6), 13.4, 16.2, HAZE); cup(m, bow(10.9, 70.2, 77.6), 16.1, 17.3, PALE, DECKC, 1.)
    glaze(m, a, 9.4, .55, .55, 2., z0=Z(74.)); glaze(m, b, 11.9, .6, .6, 1.7); glaze(m, c, 15.4, .8, .75, 1.12)
    on_side(m, 10.3, door(76., 5.6, PALE) + door(81.9, 5.6, PALE)); m.tag = 'house'; post(m, 0, Z(73.4), 15.6, 18.6, 1.9, DIM, 1.7, DECKC, 8)
    slab(m, f(0, 18.5, 73.4), (3., 1.7, 2.2), (0, .8, 0), PALE, taper=.86); spar(m, [(-2.7, 19.5, Z(73.4)), (2.7, 19.5, Z(73.4))], .3, DIM, 5)                      # 射控指揮儀
    # ---- 煙囪後面的甲板室：加蓋的指揮室、敞開的走廊、通風筒 ----
    g = tier(m, box_plan(m, 83., 97., 10.3), 5., 7.9, HAZE, DECKC); on_side(m, 10.3, [(90., 6.8, 12., 1.7, SMOKE)]); on_side(m, 10.45, [(s, 6.8, .35, 1.9, PALE) for s in (86., 88., 90., 92., 94.)])
    e = tier(m, box_plan(m, 85., 95.8, 6.), 7.6, 19.6, PALE, DECKC); h = tier(m, box_plan(m, 97.4, 108., 5.2), 5., 15.4, PALE, DECKC); tier(m, box_plan(m, 82.6, 97.6, 6.8), 9.9, 10.3, DIM, DECKC)
    on_side(m, 6., [(s, 18.2, .6, .6) for s in (86.6, 88.4, 90.2, 92., 93.8)] + door(94.6, 15.9, HAZE)); on_side(m, 5.2, [(s, 13.9, .6, .6) for s in (99., 101., 103., 105.)]); on_end(m, 95.8, [(-3., 17.4, 1.1, 1.9, SMOKE), (0, 17.9, 1.6, 1., STEEL), (3., 17.8, .6, .6)], AFT); on_end(m, 108., [(-2.6, 6.8, 1.2, 2., SMOKE), (2.6, 6.8, 1.2, 2., SMOKE), (0., 11., 1.6, 1.1, STEEL), (-2.6, 11.2, .6, .6), (2.6, 11.2, .6, .6)], AFT)
    slab(m, f(0, 19.6, 92.4), (6., 1.7, 4.), (0, .8, 0), HAZE); slab(m, f(-3.6, 19.6, 87.6), (2.4, 1.2, 2.6), (0, .5, 0), DIM)
    for x, s, y in ((4.4, 87.6, 19.6), (-4.4, 95., 19.6), (4.2, 95., 19.6), (3.6, 98.4, 15.4), (-3.6, 98.4, 15.4)): vent(m, x, s, y, 1.3, .45, DIM)
    for sd in SIDES:                                                                  # 後桅兩旁的小甲板室，頂上一座機砲
        r = tier(m, box_plan(m, 109.2, 113.6, 1.9, sd * 7.8), 5.2, 10.6, HAZE, DECKC); plates(m, [tile(At(sd * 7.8, y, Z(113.6), AFT), 0, 0, W, H, SMOKE) for y, W, H in ((6.9, 1.1, 1.9), (9.4, .6, .6))])
    # ---- 煙囪 ----
    m.tag = 'funnel'; o = lambda k, y, ds=0.: [(x * k, y - (z - Z(81.)) * .02, z + ds) for x, z in [(1.75 * math.cos(t) , Z(81.) + 3.1 * math.sin(t)) for t in ((i + .5) / 10 * math.tau for i in range(10))]]
    sweep(m, [o(1.12, 9.), o(1.05, 13.6), o(1., 14.), o(1., 22.6)], HAZE, soft=True); q = o(1., 22.4) + o(1.16, 22.9, -.25) + o(1.16, 24.6, -.35) + o(.86, 24.4, -.35) + o(.79, 22.75, -.3)
    solid(m, q, [[j * 10 + i, j * 10 + (i + 1) % 10, j * 10 + 10 + (i + 1) % 10, j * 10 + 10 + i] for j in range(4) for i in range(10)] + [list(range(10)), list(range(40, 50))], SMOKE, PAINT, range(10, 20))
    spar(m, [(0, 14., Z(77.6)), (0, 25.4, Z(77.6)), (0, 26., Z(78.3))], .24, DIM, 4); on_side(m, 1.86, [(80.4, 20.6, 1.5, 1., STEEL), (82.4, 20.6, 1., 1., STEEL), (81., 16., .9, 1.8, DIM)])
    # ---- 吊艇架與登陸艇：前後兩組、每組三層，左右共 12 艘 ----
    for sd in SIDES:
        for s0, y in ((89.8, 7.9), (103.2, 5.6)):
            m.tag = 'davits'
            for ds in (-5.95, 5.95):
                slab(m, f(sd * 10.3, y, s0 + ds), (.42, 9.4, .5), (0, 4.6, 0), PALE); slab(m, f(sd * 8., y, s0 + ds), (6., .6, .6), (0, 9.2, 0), PALE)
            slab(m, f(sd * 9.7, y, s0), (.4, .5, 12.4), (0, 9.3, 0), PALE)
            for k in range(3): spar(m, [f(sd * 8.6, y, s0)(0, .34 + k * 2.75, d) for d in (-6., 6.)], .24, DIM)
            for k in range(3): m.tag = 'boats%d' % (k % 2); lcvp(m, sd * 8.6, y + .5 + k * 2.75, s0, LC, WELL, 0., k == 2)
    for sd in SIDES: m.tag = 'boats0'; lcm(m, sd * 3.2, 8.65, 44.2, LC, WELL); slab(m, f(sd * 3.2, 7.3, 40.6), (3.4, 1.5, .8), (0, .65, 0), DIM); m.tag = 'boats1'; lcm(m, sd * 3.2, 7.2, 61.4, LC, WELL); lcvp(m, sd * 2.4, 7.1, 121.4, LC, rgb(0x605f55), 0., False, 11., 3.2, 2.)
    # ---- 桅杆、吊桿、滑車索 ----
    m.tag = 'rig'; SPAR = rgb(0x6d777a)
    for sd in SIDES:
        spar(m, [(sd * 4.2, 6., Z(34.4)), (sd * 4.2, 22.2, Z(34.4)), (sd * 4.2, 23., Z(34.4))], [.55, .48, .7], PALE, 6); spar(m, [(sd * 5.2, 15.2, Z(96.6)), (sd * 5.2, 20.7, Z(96.6))], [.45, .6], PALE, 6)
        for a, b, c in (((sd * 4.4, 9.8, 33.4), (sd * 5.4, 21.6, 24.2), (sd * 4.2, 22.6, 34.2)), ((sd * .8, 11.9, 51.), (sd * 4.6, 21.2, 40.8), (sd * 1.6, 20., 51.2)), ((sd * .8, 11.9, 52.6), (sd * 4.6, 20.8, 63.6), (sd * 1.6, 20., 52.4)), ((sd * 1.3, 8., 113.9), (sd * 3.4, 22.6, 125.6), (sd * 1.6, 23., 113.2))):
            p, q, r = (V((u, v, Z(s))) for u, v, s in (a, b, c)); spar(m, [p, p.lerp(q, .5), q], [.24, .32, .2], HAZE, 3); spar(m, [r, q], .09, SPAR); e = max(q.y - 9.5, 10.2); spar(m, [q, (q.x, e, q.z), (q.x, e - .2, q.z), (q.x, e - 1., q.z)], [.09, .09, .34, .3], SMOKE)          # 吊桿、頂索、垂下來的滑車
    spar(m, [(0, 5.4, Z(51.8)), (0, 19.6, Z(51.8)), (0, 25., Z(51.8))], [.72, .52, .24], PALE, 8); spar(m, [(0, 5.4, Z(112.8)), (0, 23., Z(112.8))], [.72, .5], PALE, 8); spar(m, [(0, 22.8, Z(112.8)), (0, 30.6, Z(112.8))], [.32, .14], SPAR, 4)
    for s, y, w in ((51.8, 19.6, 3.4), (112.8, 22.4, 2.8)): prism(m, [(x * .42, z) for x, z in box_plan(m, s - 1.3, s + 1.3, w)], y - 1.3, y, DIM, top=1.); cup(m, box_plan(m, s - 1.4, s + 1.4, w), y - .1, y + .9, DIM, DECKC, .8, .2)
    block(m, (3.4, 2.1, .18), (0, 26., Z(51.4)), STEEL, GRILLE); [block(m, (3.7, .16, .26), (0, y, Z(51.4)), DIM) for y in (24.9, 27.1)]                     # 對空搜索雷達的床墊天線
    spar(m, [(-2.6, 27.6, Z(112.8)), (2.6, 27.6, Z(112.8))], .13, SPAR); spar(m, [(0, 26., Z(112.8)), (0, 28.4, Z(117.))], .13, SPAR)
    spar(m, [(0, 16.2, Z(77.3)), (0, 25., Z(77.3)), (0, 33.4, Z(77.3))], [.4, .3, .12], SPAR, 6); spar(m, [(-3.6, 29.6, Z(77.3)), (3.6, 29.6, Z(77.3))], .14, SPAR); slab(m, f(0, 32.6, 77.3), (.9, .7, .9), (0, 0, 0), SMOKE)
    # ---- 砲：艏艉各一門 5 吋、艉部兩座 40 公厘、兩舷的 20 公厘 ----
    m.tag = 'guns'
    t = tier(m, box_plan(m, 12.8, 20.4, 3.8), 7., 11.9, HAZE, DECKC); on_side(m, 3.8, [(19.4, 9.4, .6, .6), (17.6, 11., .6, .6)]); on_end(m, 20.4, [(-2., 8.6, 1.1, 2., SMOKE), (2., 8.6, 1.1, 2., SMOKE), (0, 10.6, .6, .6)], AFT)
    cup(m, oval(0, Z(16.2), 4.4, 3.9, 9), 11.4, 13.1, PALE, DECKC, 1.1, foot=.9); five_inch(m, f(0, 12., 16.2), HAZE)
    j = tier(m, box_plan(m, 130., 138.4, 5.3), 5.9, 9.2, HAZE, DECKC); on_side(m, 5.3, [(s, 7.7, .6, .6) for s in (131.4, 133.4, 137.2)] + door(135.4, 6.2, PALE)); post(m, 0, Z(132.4), 9., 11.2, 2.4, HAZE, None, None, 8)
    cup(m, oval(0, Z(132.4), 3.6, 3.4, 8), 10.6, 12.5, PALE, DECKC, 1.2, foot=.86); forty(m, f(0, 11.3, 132.4, AFT), HAZE); cup(m, oval(0, Z(139.6), 3.3, 3.1, 8), 7.6, 10.2, PALE, DECKC, 1.2, foot=.92); post(m, 0, Z(139.6), 6., 8., 1.6, DIM, None, None, 6); forty(m, f(0, 9., 139.6, AFT), HAZE)
    five_inch(m, f(0, 6.9, 144., AFT), HAZE);
    for sd in SIDES:
        for x, s, y, yaw in ((4.1, 11., 10.1, .8), (8.3, 33.6, 6.5, 1.2), (7.8, 111.4, 10.5, 1.8)): cup(m, oval(sd * x, Z(s), 1.7, 1.7, 6), y, y + 1.3, PALE, DECKC, 1.); twenty(m, f(sd * x, y + .3, s, sd * yaw), HAZE)
    # ---- 救生浮筏：艦橋側面靠牆的架子、後桅旁、艏部 ----
    m.tag = 'rafts'
    for sd in SIDES:
        for x, s, y in ((10.3, 73.6, 8.7), (10.3, 79., 8.7), (9.7, 111.4, 7.9)): float_raft(m, f(sd * x, y, s, sd * math.pi / 2), 2.2, 3.6)
        float_raft(m, f(sd * 9.1, 7.6, 26.2, sd * 1.3), 2.6, 1.8)
    return m.seal()

def wheel(m, f, y, z, r=.52, w=2.3, n=6): spar(m, [f(-w / 2, y + r, z), f(w / 2, y + r, z)], r, TYRE, n, PLAIN)

def truck(m, x, s, y):
    """兩噸半卡車 CCKW（長 6.4、寬 2.2、高 2.8 公尺）：引擎蓋、駕駛室、拱頂帆布篷、三軸的輪子"""
    f = At(x, y, m.Z(s)); slab(m, f, (1.9, .35, 6.), (0, .85, -.1), OLIVE2); slab(m, f, (1.35, .8, 1.5), (0, 1.35, 2.4), OLIVE, taper=.86); slab(m, f, (1.9, 1.35, 1.25), (0, 1.7, 1.1), OLIVE, taper=.86)
    sweep(m, [[f(u, v, w) for u, v in ((-1.1, 1.05), (-1.1, 2.4), (-.55, 2.85), (.55, 2.85), (1.1, 2.4), (1.1, 1.05))] for w in (.4, -3.2)], TILT, PAINT)
    plates(m, [tile(f, 0, 1.95, 1.4, .5, WINDOW, 1.72), tile(f, 0, 1.3, 1., .6, SMOKE, 3.18)] + [tile(At(*f(u * .93, 1.95, 1.1), u * math.pi / 2), 0, 0, .8, .5, WINDOW, .02) for u in SIDES])
    for z in (2.2, -1.2, -2.4): wheel(m, f, 0, z)

def halftrack(m, x, s, y):
    """半履帶車 M3（長 6.2、寬 2.2、高 2.3 公尺）：敞篷的車斗、前輪、後面一對履帶、車頂機槍"""
    f = At(x, y, m.Z(s)); slab(m, f, (1.9, 1.35, 3.6), (0, 1.45, -1.2), OLIVE); slab(m, f, (1.5, .85, 1.7), (0, 1.3, 2.1), OLIVE, taper=.84); slab(m, f, (1.9, 1.5, 1.), (0, 1.5, .8), OLIVE, taper=.88)
    plates(m, [flat(*f(0, 2.12, -1.2), 1.5, 3.1, SMOKE), tile(f, 0, 1.95, 1.4, .3, WINDOW, 1.31), tile(f, 0, 1.3, 1., .5, SMOKE, 2.93)]); wheel(m, f, 0, 2.3)
    for u in SIDES: slab(m, f, (.4, .85, 3.1), (u * .9, .42, -1.3), TYRE, PLAIN, .8)
    spar(m, [f(.4, 1.9, .5), f(.4, 2.6, .5)], .07, STEEL, 3, STL); spar(m, [f(.4, 2.55, 0.), f(.4, 2.75, 1.4)], .08, STEEL, 3, STL)

def lst():
    HULLC, UP, PALE, DIM, DECKC, LC = rgb(0x5d6971), rgb(0x8c9698), rgb(0x9fa7a6), rgb(0x717d84), rgb(0x59636a), rgb(0x7d888a); WELL = rgb(0x4d5550)
    m = Boat('convoy_lst', 99.9); Z = m.Z; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw)
    # ---- 船殼：平底、方肩，三道縱向搭接的外板線（猶他灘上的 LST-357 看得很清楚） ----
    shell(m, [(0., 1.6, 3.6, 1.2, 6.9), (2., 3.4, 5., 2.6, 6.7), (6., 5.6, 9., 4.8, 6.1), (12., 7.2, 14., 6.8, 5.4), (22., 7.6, 22., 7.6, 4.6), (40., 7.6, 40., 7.6, 4.5), (65., 7.6, 65., 7.6, 4.5), (90., 7.6, 90., 7.5, 4.5), (96.5, 7., 96.2, 6.3, 4.6), (99.9, 5.2, 98.8, 4.2, 4.7)], [(.5, SMOKE), (1., SCUM), (99., HULLC)], DECKC)
    LINE, SEAM = rgb(0x465058), rgb(0x4e5960)
    for d in (.9, 1.9, 2.9): strake(m, 0, 8.6, 99.4, LINE, .22, d)
    seams(m, [(s, 2.75, 3.5) for s in (18., 34., 50., 66., 82., 95.)] + [(s, 1.75, 2.5) for s in (26., 42., 58., 74., 90.)] + [(s, 3.75, 4.45) for s in (28., 46., 63., 79.)], SEAM)
    ports(m, [(s, 3.1) for s in (71., 75., 79., 83., 87.)], .45); rust(m, [(24., 3.4, 2.2, .45), (39., 3.5, 2.4, .5), (56., 3.4, 2.1, .4), (70., 3.6, 2.5, .5), (88., 3.4, 2.2, .45)]); anchor(m, 9.4, 4.9, SMOKE)
    m.tag = 'rafts'; climb_net(m, 31.4, 4.2, 4.3, .8); climb_net(m, 91.8, 3.6, 4.4, 1.4, down=4)
    m.tag = 'doors'                                                                  # 船艏兩扇門：關著，左右各一片，中間一道縫、門板上的橫肋
    for sd in SIDES:
        solid(m, [(sd * x, y, Z(s)) for s, x, y in ((3.3, .05, -.6), (4.7, 2.7, -.6), (8.6, 5.05, -.6), (.75, .05, 5.2), (2.2, 3.35, 5.2), (6.2, 5.75, 5.2), (6., .05, -.6), (4., .05, 5.2))], [[0, 1, 4, 3], [1, 2, 5, 4], [0, 1, 2, 6], [3, 4, 5, 7], [0, 3, 7, 6], [2, 5, 7, 6]], DIM)
        a, b, c, d = (V((sd * x, y, Z(s))) for s, x, y in ((4.7, 2.7, -.6), (8.6, 5.05, -.6), (2.2, 3.35, 5.2), (6.2, 5.75, 5.2))); n = (sd * .84, 0, .54); o = V(n) * .1
        q = lambda u, v: tuple(a.lerp(b, u).lerp(c.lerp(d, u), v) + o)
        plates(m, [([q(.05, v), q(.95, v), q(.95, v + .045), q(.05, v + .045)], n, LINE) for v in (.36, .56, .76)]); plates(m, [([q(.93, .12), q(1., .12), q(1., .97), q(.93, .97)], n, SMOKE)])
        e, g = V((sd * .05, -.6, Z(3.3))), V((sd * .05, 5.2, Z(.75))); n = (sd * .4, 0, .92); w = lambda k, v: tuple(e.lerp(a, k).lerp(g.lerp(c, k), v) + V(n) * .1)
        plates(m, [([w(.0, .1), w(.1, .1), w(.1, .98), w(.0, .98)], n, SMOKE)]); plates(m, [([w(.16, v), w(.94, v), w(.94, v + .045), w(.16, v + .045)], n, LINE) for v in (.36, .56, .76)])
    # ---- 上甲板 ----
    m.tag = 'deck'; hatch(m, 60.6, 65.4, 2., 4.5, .7, DIM); plates(m, [flat(0, 4.5, Z(37.), 4.4, 9.2, mul(DECKC, .8)), flat(0, 5.5, Z(9.), 1.5, 1.5, SMOKE)])
    for sd in SIDES:
        for s in (19.4, 36.6, 49.6, 64.6): vent(m, sd * 6.6, s, 4.5, 1.9, .42, UP)
        slab(m, f(sd * 6.9, 4.5, 14.2), (.6, .9, 1.8), (0, .3, 0), SMOKE); winch(m, sd * 2.6, 20.6, 4.7, DIM)
    slab(m, f(0, 4.8, 98.4), (1.4, 1.6, 1.6), (0, .6, 0), DIM); hullside(m, [([(97.6, 2.2), (98.9, 2.2), (98.9, 3.6), (97.6, 3.6)], SMOKE)])          # 艉錨的絞車與錨
    # ---- 艉部的甲板室、駕駛台 ----
    m.tag = 'house'
    a = tier(m, side_plan(m, [(70.6, 4.4), (71.4, 5.2), (86., 5.2)]), 4.3, 8.4, UP, DECKC); b = tier(m, side_plan(m, [(73., 4.2), (73.8, 5.), (84.6, 5.)]), 8.2, 10.4, PALE, DECKC)
    glaze(m, a, 6.9, .55, .55, 2.6); glaze(m, b, 9.5, .6, .6, 1.8, z0=Z(84.)); on_side(m, 5.2, door(73., 4.6, PALE) + door(84.4, 4.6, PALE)); on_end(m, 86., [(-2.4, 5.7, 1.1, 2., SMOKE), (2.4, 5.7, 1.1, 2., SMOKE)], AFT); on_end(m, 84.6, [(0, 9.4, 1.1, 1.8, SMOKE), (-2.4, 9.5, .6, .6), (2.4, 9.5, .6, .6)], AFT)
    m.tag = 'bridge'; cup(m, side_plan(m, [(72.2, 3.4), (73., 5.6), (77.6, 5.6)]), 10.2, 11.5, PALE, DECKC, 1.); c = tier(m, side_plan(m, [(73.4, 1.3), (74., 1.9), (77., 1.9)]), 10.3, 12.9, UP, SMOKE); glaze(m, c, 12.2, .55, .5, .9)
    slab(m, f(0, 10.4, 81.6), (2.6, 1.2, 2.8), (0, .5, 0), UP); vent(m, 2.6, 82.8, 10.4, 1.2, .45, DIM); vent(m, -2.6, 82.8, 10.4, 1.2, .45, DIM); vent(m, 2.8, 79., 10.4, 1.5, .5, DIM)
    # ---- 桅杆：下粗上細，桅桁與雷達罩 ----
    m.tag = 'rig'; SPAR = rgb(0x66717a)
    spar(m, [(0, 10.2, Z(79.8)), (0, 16.4, Z(79.8)), (0, 23., Z(79.8))], [.34, .24, .1], SPAR, 6); spar(m, [(-2.8, 18.6, Z(79.8)), (2.8, 18.6, Z(79.8))], .11, SPAR); [spar(m, [(0, 16.6, Z(79.8)), (sd * 3.7, 10.3, Z(82.))], .07, SPAR) for sd in SIDES]; slab(m, f(0, 21.2, 79.8), (1., .9, 1.), (0, 0, 0), DIM)
    # ---- 鵝頸形的吊艇架三對、六艘 LCVP（這一批戰車登陸艦左右各三艘） ----
    for i, (s0, y) in enumerate(((25.4, 4.5), (71.2, 4.45), (84.6, 4.45))):
        for sd in SIDES:
            m.tag = 'davits'
            for d in (-3.6, 3.6): spar(m, [(sd * u, y + v, Z(s0 + d)) for u, v in ((7.1, -.1), (6.1, 2.6), (6., 5.4), (6.7, 7.), (7.9, 7.3))] + [(sd * 8.1, y + 6.1, Z(s0 + d))], [.4, .36, .32, .28, .24, .1], DIM, 4)
            m.tag = 'boats%d' % (i % 2); lcvp(m, sd * 8.1, y + 4., s0, LC, WELL)
    # ---- 砲座：船頭 40 公厘、後面高起來的一座、兩舷 20 公厘；艉部三座 40 公厘 ----
    m.tag = 'guns'
    cup(m, oval(0, Z(4.2), 2.5, 2.4, 8), 6., 7.9, DIM, DECKC, 1.1); forty(m, f(0, 6.8, 4.2), DIM, 1)
    post(m, 0, Z(12.4), 5.2, 7.4, 1.5, UP, None, None, 6); cup(m, oval(0, Z(12.4), 2.5, 2.4, 8), 7.2, 9.1, DIM, DECKC, 1.1, foot=.86); forty(m, f(0, 8., 12.4), DIM, 1)
    for sd in SIDES:
        cup(m, oval(sd * 5.4, Z(16.6), 1.6, 1.6, 6), 4.6, 6.3, DIM, DECKC, 1.); twenty(m, f(sd * 5.4, 5.2, 16.6, sd * .9), UP); [twenty(m, f(sd * 6.6, 4.5, s, sd * 1.4), UP) for s in (32.6, 52.6)]
        post(m, sd * 4.2, Z(91.2), 4.3, 7.4, 1.2, UP, None, None, 6); cup(m, oval(sd * 4.2, Z(91.2), 2.3, 2.3, 8), 7.2, 9., DIM, DECKC, 1.1, foot=.88); forty(m, f(sd * 4.2, 7.9, 91.2, sd * 2.2), DIM, 1)
        for s in (94.2, 98.): spar(m, [(sd * 1.9, 4.5, Z(s)), (sd * 1.9, 7.4, Z(s))], .16, UP)
    cup(m, oval(0, Z(96.2), 2.9, 2.8, 8), 7.2, 8.9, DIM, DECKC, 1.1, foot=.92); forty(m, f(0, 7.8, 96.2, AFT), DIM, 1)
    # ---- 救生浮筏，靠在兩舷欄杆上 ----
    m.tag = 'rafts'
    for sd in SIDES:
        for s in (38.9, 42.6, 46.3): float_raft(m, f(sd * 7.3, 5.5, s, sd * math.pi / 2), 3., 2., n=8)
    # ---- 甲板上的車：三排卡車，夾幾輛半履帶車 ----
    for i, s in enumerate((34.6, 42.4, 50.2, 57.)):
        for j, x in enumerate((-4.2, 0., 4.2)):
            if i == 3 and j == 1: continue
            m.tag = 'cars%d' % ((i + j) % 2); (halftrack if (i, j) in ((0, 1), (1, 0), (2, 2), (3, 0)) else truck)(m, x, s, 4.55)
    return m.seal()

def turret6(m, s, y, face, col):
    """六吋三聯裝砲塔 Mk XXIII：正面往後斜的八角形砲室，三根砲管（L/50，露出約 5.5 公尺），中間那根退後 0.8 公尺；側面的測距儀罩、頂上的觀測蓋"""
    f = At(0, y, m.Z(s), 0. if face > 0 else AFT); plan = [(2.5, 3.5), (3.7, 1.), (3.7, -3.), (2.5, -4.7)]; plan += [(-u, w) for u, w in plan[::-1]]; h = (1.5, 2.5, 2.5, 2.4)
    vs = [f(u, -.05, w) for u, w in plan] + [f(u * .94, (h + h[::-1])[i], w * .95) for i, (u, w) in enumerate(plan)]
    solid(m, vs, [[i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i] for i in range(8)] + [list(range(8)), [8, 9, 14, 15], [9, 10, 11, 12, 13, 14]], [col] * 8 + [col, mul(col, .92), mul(col, .85)])
    for u in SIDES: slab(m, f, (1., .8, 1.2), (u * 3.8, 1.7, -2.3), col); plates(m, [flat(*f(u * 1.6, 2.44, -1.9), .9, .9, STEEL), tile(At(*f(u * 3.62, 1., -.8), f.yaw + u * math.pi / 2), 0, 0, .8, 1.5, STEEL)])
    slab(m, f, (1.1, .6, 1.3), (0, 2.6, -.6), col, taper=.8)
    for u in (-1.75, 0, 1.75): b = -.8 if u == 0 else 0.; spar(m, [f(u, 1.05, 2.2), f(u, 1.25, 3.9 + b), f(u, 1.26, 3.95 + b), f(u, 1.75, 9.2 + b)], [.46, .42, .27, .2], STEEL, 4, STL)

def twin4(m, x, y, s, yaw, col):
    """四吋雙聯裝高射砲 Mk XIX：圓座、前面斜的砲盾、兩根砲管"""
    f = At(x, y, m.Z(s), yaw); prism(m, oval(x, m.Z(s), 1.9, 1.9, 6), y - .2, y + .4, DARK)
    solid(m, [f(u * w, v, d) for v, d, w in ((.35, 1.3, 1.5), (1.4, 1.5, 1.5), (2.5, .5, 1.25), (2.3, -1.3, 1.25), (.35, -1.3, 1.5)) for u in SIDES], [[j * 2, j * 2 + 1, (j + 1) % 5 * 2 + 1, (j + 1) % 5 * 2] for j in range(5)] + [[0, 2, 4, 6, 8], [1, 3, 5, 7, 9]], [col, col, col, mul(col, .6), col, col, col])
    for u in (-.55, .55): spar(m, [f(u, 1.5, .6), f(u, 3., 5.)], [.22, .13], STEEL, 3, STL)

def pompom(m, x, y, s, yaw, col):
    """八聯裝兩磅砰砰砲：圓形平台、方砲架、上下兩排各四根砲管"""
    f = At(x, y, m.Z(s), yaw); cup(m, oval(x, m.Z(s), 2.3, 2.3, 8), y - .3, y + .9, col, STEEL, .7); slab(m, f, (2.6, 1.7, 1.9), (0, 1.1, -.2), col, taper=.8); slab(m, f, (3.4, .9, 1.2), (0, 1., -.3), STEEL)
    for u in (-.9, -.3, .3, .9):
        for v in (1.2, 1.75): spar(m, [f(u, v, .5), f(u, v + .9, 2.5)], [.17, .13], STEEL, 3, STL)

COVER, PLANKS = rgb(0x77766a), rgb(0x7a7060)          # 蓋在小艇上的帆布、小艇的木甲板
def launch10(m, x, y, s, L, W, col, cabin, yaw=0.):
    """艦載小艇：尖頭、方尾；cabin＝0 蓋帆布、1 有艙房"""
    f = At(x, y, m.Z(s), yaw); st = [(-.5, .7, .1), (0., 1., 0.), (.32, .74, .05), (.5, .06, .3)]; H = W * .5
    vs = [f(u * W / 2 * k * (.45 if v == 0 else 1.), lo if v == 0 else H + max(0., t) * .5, L * t) for t, k, lo in st for u, v in ((-1, 0), (-1, 1), (1, 1), (1, 0))]
    solid(m, vs, [[j * 4 + i, j * 4 + (i + 1) % 4, j * 4 + 4 + (i + 1) % 4, j * 4 + 4 + i] for j in range(3) for i in range(4)] + [[0, 1, 2, 3], [12, 13, 14, 15]], [col, COVER if not cabin else PLANKS, col, KEEL] * 3 + [col, col])
    if cabin: slab(m, f, (W * .62, .9, L * .32), (0, H + .35, -L * .02), col, taper=.86); plates(m, [tile(At(*f(u * W * .305, H + .45, -L * .02), yaw + u * math.pi / 2), 0, 0, L * .26, .32, WINDOW) for u in SIDES])

def cruiser():
    DEEP, MID, LIGHT, PALE, DIM, DECKC = rgb(0x4e5a62), rgb(0x6f7b80), rgb(0x99a19f), rgb(0xa2a9a5), rgb(0x7d8787), rgb(0x565d5e)
    m = Boat('convoy_cruiser', 187.); Z = m.Z; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw)
    # ---- 船殼：艏樓甲板到 75 公尺處下一階；深淺兩塊灰交錯的破碎迷彩 ----
    swap = {(1, 1): (DEEP, MID), (2, 1): (DEEP, DEEP), (2, 0): (MID, DEEP), (3, 1): (MID, DEEP), (5, 1): (MID, DEEP), (6, 1): (DEEP, DEEP), (7, 1): (DEEP, DEEP), (8, 1): (DEEP, MID), (10, 1): (MID, DEEP), (11, 1): (DEEP, DEEP)}
    shell(m, [(0., .3, 1.7, .1, 9.5), (7., 2.6, 7.6, 1.2, 9.1), (15., 4.3, 15., 2.5, 8.6), (25., 6.1, 25., 4.4, 8.1), (37., 7.8, 37., 6.6, 8.), (55., 9.5, 55., 9.1, 8.), (74., 9.9, 74., 10.2, 8.), (75.6, 9.9, 75.6, 10.2, 5.3), (100., 9.9, 100., 10.4, 5.), (125., 9.8, 125., 10.1, 5.), (150., 8., 150., 7.6, 5.), (168., 6.1, 168., 4.6, 5.2), (180., 3.2, 180., 2., 5.5), (187., .8, 186., .4, 5.7)], [(.6, SMOKE), (2.6, DEEP), (99., MID)], DECKC, lambda a, b: swap.get((a, b - 1)) if b else None)
    LINE = rgb(0x434e55); strake(m, 2.7, 4., 184., LINE, .22); strake(m, 5.4, 3.4, 73.6, LINE, .22); seams(m, [(s, 2.8, 5.3) for s in (12., 29., 47., 65.)] + [(s, 2.8, 4.6) for s in (83., 101., 119., 137., 160.)] + [(s, .7, 2.6) for s in (38., 74., 110., 146.)], LINE, .2)
    ports(m, [(s, 6.6) for s in (10.4, 17.5, 24.8, 33.5, 41.6, 43.6, 46.8, 48., 50.2, 52.6, 55.1, 57.3, 59.7, 61.8, 63.7, 68., 69.2, 71.8)] + [(s, 3.8) for s in (16.7, 26.7, 36., 43.7, 51.5, 148.2, 157.5, 165.7, 174.2, 179.8)], .55)          # 位置照竣工圖
    rust(m, [(22., 7.4, 2.8, .5), (39., 7.2, 3., .55), (60., 7.2, 2.6, .5), (81., 4.6, 2.2, .45), (104., 4.4, 2.4, .5), (131., 4.4, 2., .45), (152., 4.4, 2.3, .5)]); anchor(m, 6., 7.4, SMOKE)
    # ---- 前甲板：擋浪板、起錨機、錨鏈 ----
    m.tag = 'deck'
    for sd in SIDES: sweep(m, [[(sd * x, 8., Z(s)), (sd * x, 8., Z(s + .7)), (sd * x, 9.5, Z(s + .3))] for x, s in ((.05, 23.2), (5.4, 25.6))], MID); post(m, sd * 1.4, Z(14.6), 8.4, 9.7, .9, DIM, .6, SMOKE, 6); spar(m, [(sd * 1.4, 9., Z(13.6)), (sd * 1.5, 9.4, Z(6.6))], .2, SMOKE, 3, STL); slab(m, f(sd * 4.6, 8.5, 19.4), (.6, .8, 1.8), (0, .2, 0), SMOKE); slab(m, f(sd * 4.4, 5.2, 170.), (.6, .8, 1.8), (0, .2, 0), SMOKE)
    hatch(m, 163.6, 166., 1.2, 5.2, .7, DIM, STEEL); hatch(m, 19., 21., 1., 8.4, .6, DIM, STEEL)
    # ---- 艦橋：前緣圓弧。下層和兩舷齊平的是空了的飛機庫 ----
    m.tag = 'house'
    sh = side_plan(m, [(34.6, 3.2), (36., 4.4), (48., 4.8)]); tier(m, sh, 7.8, 11.1, LIGHT, DECKC); hg = tier(m, side_plan(m, [(45.8, 1.6), (48., 4.6), (52., 6.4), (57., 7.4), (61., 9.4), (66.4, 9.4)]), 7.8, 14.1, LIGHT, DECKC); on_side(m, 4.6, [(s, 9.4, .55, .55) for s in (38.4, 40.6, 42.8)])
    glaze(m, hg, 12.6, .55, .55, 1.9, z0=Z(61.)); on_side(m, 9.4, [(62.4, 12.4, .55, .55), (64.8, 12.4, .55, .55)]); on_end(m, 66.4, [(-5.6, 10.8, 5.4, 5.4, DIM), (5.6, 10.8, 5.4, 5.4, DIM), (0, 9., 1.2, 2., SMOKE)], AFT); on_end(m, 66.4, [(x, 10.8, .2, 5.4, SMOKE, .16) for x in (-7., -5.6, -4.2, 4.2, 5.6, 7.)], AFT, kind=PLAIN)
    m.tag = 'bridge'; b = tier(m, side_plan(m, [(46.2, 1.8), (48.2, 4.1), (52., 5.), (62.6, 5.)]), 14., 17.7, PALE, DECKC); glaze(m, b, 14.9, .7, .6, 1.05, z0=Z(52.)); on_side(m, 5., [(53.8, 15.6, .6, .6), (56., 15.6, .6, .6)] + door(60., 14.1, LIGHT))
    c = side_plan(m, [(45.6, 2.), (47.9, 4.8), (52., 5.6), (62.8, 5.6)]); cup(m, c, 17.4, 19.4, LIGHT, DECKC, 1.2); glaze(m, c, 18.7, .62, .8, .95, z0=Z(60.)); slab(m, f(0, 18.2, 52.), (3.4, 1.9, 3.), (0, .5, 0), LIGHT, taper=.9)
    # 射控：六吋指揮塔、雷達燈籠、兩側的高射砲指揮儀
    m.tag = 'directors'; post(m, 0, Z(55.4), 18., 21.6, 1.7, PALE, 1.6, None, 8); post(m, 0, Z(55.4), 21.5, 23.6, 2.1, PALE, 1.7, DIM, 8); spar(m, [(-3.1, 22.6, Z(55.4)), (3.1, 22.6, Z(55.4))], .34, DIM, 4); on_end(m, 53.3, [(0, 22.7, 1.6, .5)])
    for x, s in ((-.9, 58.8), (.9, 58.8), (-.9, 60.8), (.9, 60.8)): spar(m, [(x, 18., Z(s)), (x * .8, 24.6, Z(59.8 + (s - 59.8) * .8))], .13, DIM)
    post(m, 0, Z(59.8), 24.4, 27., 1.35, LIGHT, 1.2, SMOKE, 8); plates(m, [tile(At(0, 25.7, Z(59.8), i * math.pi / 2), 0, 0, .9, 1.7, STEEL, 1.3) for i in range(4)])
    for x, s, y in ((-6.6, 58., 13.9), (6.6, 58., 13.9), (0, 135.4, 12.7), (0, 127.8, 14.)):
        post(m, x, Z(s), y, y + 1.7, 1.1, LIGHT, .9, None, 6); g = f(x, y + 1.6, s, 0. if s < 90 else AFT); slab(m, g, (2.3, 1.7, 2.3), (0, .8, 0), PALE, taper=.84); spar(m, [g(-2., .9, .2), g(2., .9, .2)], .26, DIM, 4); plates(m, [tile(g, 0, 1.1, 1.3, .4, WINDOW, 1.12)])
    # ---- 中段：彈射器那一段是低的露天甲板；後面是兩支煙囪之間的四吋砲甲板，底下兩側開口裡是魚雷管 ----
    m.tag = 'house'; tier(m, box_plan(m, 79.6, 124.6, 5.6), 4.8, 9.8, LIGHT, DECKC); tier(m, box_plan(m, 91.2, 124.6, 9.3), 7.4, 9.9, LIGHT, DECKC); tier(m, box_plan(m, 105.4, 124.5, 9.2), 4.8, 7.6, MID); tier(m, box_plan(m, 91.3, 94., 9.2), 4.8, 7.6, MID)
    on_side(m, 9.3, [(s, 8.7, .55, .55) for s in (92.8, 96., 99., 102., 111.6, 114.6, 117.4)]); on_end(m, 79.6, [(-3.4, 6.2, 1.1, 2., SMOKE), (3.4, 6.2, 1.1, 2., SMOKE), (0, 7.6, 1.6, 1., STEEL)]); on_end(m, 91.2, [(-7.6, 6.2, 1.1, 2., SMOKE), (7.6, 6.2, 1.1, 2., SMOKE)])
    j = tier(m, box_plan(m, 124.4, 141.7, 5.8), 4.8, 10.2, LIGHT, DECKC); k = tier(m, box_plan(m, 125.6, 138.4, 4.2), 10., 12.9, PALE, DECKC); on_side(m, 5.8, [(s, 8.8, .5, .5) for s in (126.4, 130.4, 134., 137.5, 141.)] + door(128.6, 5., PALE)); on_side(m, 4.2, [(s, 11.6, .6, .6) for s in (127., 129.4, 131.8, 134.2, 136.6)]); on_end(m, 138.4, [(-2.4, 11.3, 1.1, 1.9, SMOKE), (2.4, 11.3, .6, .6)], AFT)
    tier(m, box_plan(m, 141., 149., 4.2), 4.8, 10.6, LIGHT, DECKC); tier(m, box_plan(m, 148.6, 158.6, 3.9), 4.8, 8.3, LIGHT, DECKC); on_side(m, 4.2, [(s, 7., .5, .5) for s in (144.8, 147.)]); on_side(m, 3.9, [(s, 6.6, .5, .5) for s in (151., 154.)]); on_end(m, 158.6, [(0, 6.2, 1.1, 2., SMOKE), (2.2, 6.7, .5, .5), (-2.2, 6.7, .5, .5)], AFT)
    # ---- 煙囪：微微後傾，頂上一圈深色的蓋、裡面凹下去 ----
    m.tag = 'funnel'
    for s, y1 in ((89.9, 20.6), (116.4, 19.9)):
        r = lambda q, y, w=2.1, l=3.: [(q * w * math.cos(t), y - q * l * math.sin(t) * .12, Z(s + (y - 9.6) * .1) + q * l * math.sin(t)) for t in ((i + .5) / 10 * math.tau for i in range(10))]
        v = [r(1.05, 9.4), r(1., y1 - 1.7), r(1.1, y1 - 1.6), r(1.08, y1), r(.86, y1 - .15), r(.8, y1 - 1.5)]; solid(m, [p for q in v for p in q], [[a * 10 + i, a * 10 + (i + 1) % 10, a * 10 + 10 + (i + 1) % 10, a * 10 + 10 + i] for a in range(5) for i in range(10)] + [list(range(10)), list(range(50, 60))], [PALE] * 10 + [SMOKE] * 42, PAINT, range(10))
        spar(m, [(0, 9.8, Z(s - 3.4)), (0, y1 + .6, Z(s - 2.3))], .22, DIM, 4); on_side(m, 2.16, [(s + .5, y1 - 3.4, 1.7, .9, STEEL), (s + .3, 13., .8, 1.8, DIM)])
        if s < 100: [vent(m, sd * 3.9, s + 2.6, 9.8, 1.7, .55, LIGHT) for sd in SIDES]
    # ---- 桅杆：三腳桅，主桿下端往前、兩根斜撐在後面叉開（竣工圖的側面與俯視都是這樣） ----
    m.tag = 'rig'; SPAR = rgb(0x636d70)
    for s, front, foot, back, y0, ys, y1, top, w, h2 in ((62.8, 61.3, 3., 65.7, 18., 14., 29.6, 39.4, 4.2, 32.), (111., 109.2, 2.6, 114.2, 9.8, 9.8, 26., 34., 3., 28.)):
        spar(m, [(0, y0, Z(front)), (0, y1, Z(s + .4))], [.42, .3], SPAR, 6); spar(m, [(0, y1 - .2, Z(s + .4)), (0, top, Z(s + .7))], [.28, .1], SPAR, 5)
        for sd in SIDES: spar(m, [(sd * foot, ys, Z(back)), (0, y1 - .6, Z(s + .5))], [.3, .2], SPAR, 4)
        cup(m, oval(0, Z(s + .4), 1.6, 1.5, 6), y1 - .4, y1 + 1., DIM, DECKC, .9); spar(m, [(-w, h2, Z(s + .6)), (w, h2, Z(s + .6))], .13, SPAR); spar(m, [(-w * .7, h2 - 4.4, Z(s + .5)), (w * .7, h2 - 4.4, Z(s + .5))], .12, SPAR); [spar(m, [(-1.5, top - d, Z(s + .7)), (1.5, top - d, Z(s + .7))], .09, SPAR) for d in (.4,)]
    # ---- 主砲、四吋砲、砰砰砲、20 公厘 ----
    m.tag = 'main'; post(m, 0, Z(30.), 7.8, 8.3, 3.3, LIGHT, None, None, 10); post(m, 0, Z(39.2), 11., 11.3, 3.3, LIGHT, None, None, 10)
    for s, y, d in ((30., 8.3, 1), (39.2, 11.3, 1), (144.2, 10.7, -1), (153.6, 8.4, -1)): turret6(m, s, y, d, PALE)
    m.tag = 'guns'
    for sd in SIDES:
        for x, s in ((8., 120.6), (8.6, 107.), (8.6, 93.7)): twin4(m, sd * x, 9.9, s, sd * (.75 if s < 115 else 1.2), PALE)
        pompom(m, sd * 3.9, 10.8, 108.2, sd * 1.3, LIGHT); post(m, sd * 3.9, Z(108.2), 9.7, 10.7, 1.5, LIGHT, None, None, 6)
        for x, s, y, a in ((8.6, 64.2, 14.1, 1.2), (6.7, 51.8, 8., 1.), (2.4, 175.6, 5.4, 2.4)): y < 6. or cup(m, oval(sd * x, Z(s), 1.5, 1.5, 6), y - .1, y + 1.2, LIGHT, DECKC, .9); twenty(m, f(sd * x, y + (.3 if y > 6. else 0.), s, sd * a), LIGHT)
        for x, s, y in ((2.8, 122.6, 9.8), (5.4, 64.8, 14.)): post(m, sd * x, Z(s), y, y + 1.6, .8, DIM, .6, None, 5); g = f(sd * x, y + 1.4, s, sd * 1.2); spar(m, [g(0, 1., -.7), g(0, 1., .75)], [.6, .85], LIGHT, 6); plates(m, [tile(g, 0, 1., 1., 1., GLASS, .8)])          # 探照燈
        spar(m, [(sd * 8.2, 6.2, Z(95.2)), (sd * 8.2, 6.2, Z(103.6))], .3, STEEL, 5, STL); spar(m, [(sd * 8.9, 6.2, Z(95.2)), (sd * 8.9, 6.2, Z(103.6))], .3, STEEL, 5, STL); slab(m, f(sd * 8.5, 5., 100.), (1.6, 1., 1.8), (0, .4, 0), DIM)          # 魚雷管
    # ---- 彈射器、兩具飛機吊車（收平、往前指） ----
    m.tag = 'crane'; slab(m, f(0, 5.4, 76.9), (18.6, .7, 1.3), (0, .6, 0), DIM); slab(m, f(0, 5.2, 76.9), (1.9, .8, 2.6), (0, .1, 0), STEEL); plates(m, [flat(0, 6.33, Z(76.9), 18., .35, SMOKE)])
    for sd in SIDES:
        post(m, sd * 5.2, Z(88.), 9.7, 12., 1.3, LIGHT, 1., None, 7); slab(m, f(sd * 5.2, 11.8, 88.4), (1.8, 1.6, 2.2), (0, .6, 0), LIGHT, taper=.9); a, e = V((sd * 5.4, 12.4, Z(87.4))), V((sd * 6.7, 13.4, Z(71.4)))
        for x, y in ((-.55, -.5), (.55, -.5), (0, .7)): spar(m, [a + V((x, y, 0)), e + V((x * .3, y * .3, 0))], .13, DIM)
        for i in range(4): u, w = i / 4, (i + 1) / 4; p, q = a.lerp(e, u), a.lerp(e, w); d = lambda t: 1 - .7 * t; spar(m, [p + V((0, .7 * d(u), 0)), q + V(((-.55 if i % 2 else .55) * d(w), -.5 * d(w), 0))], .09, DIM)
        spar(m, [e, (e.x, e.y - 2.4, e.z), (e.x, e.y - 2.6, e.z), (e.x, e.y - 3.3, e.z)], [.08, .08, .28, .2], SMOKE)
    # ---- 小艇：兩支煙囪之間、後煙囪兩旁、舷外吊著的兩艘 ----
    m.tag = 'boats'
    for x, s, L, W, y, c in ((1.55, 98.8, 10.6, 2.7, 10.3, 1), (-1.55, 98.8, 10.6, 2.7, 10.3, 1), (4.1, 99.8, 8.4, 2., 10.2, 0), (-4.1, 99.8, 8.4, 2., 10.2, 0), (4.4, 113.8, 7.6, 1.9, 10.2, 0), (-4.4, 113.8, 7.6, 1.9, 10.2, 0)): launch10(m, x, y, s, L, W, LIGHT, c); slab(m, f(x, 9.8, s), (W * .5, .8, L * .6), (0, .2, 0), DIM)
    for sd in SIDES:
        launch10(m, sd * 11.6, 6.2, 113.6, 9.8, 2.5, LIGHT, 0)
        for d in (-3.2, 3.2): spar(m, [(sd * 9.2, 7.8, Z(113.6 + d)), (sd * 10., 10.6, Z(113.6 + d)), (sd * 11.6, 10.9, Z(113.6 + d)), (sd * 11.6, 7.3, Z(113.6 + d))], [.2, .18, .14, .07], DIM)
    # ---- 救生浮筏：一排排直掛在牆上（位置照竣工圖） ----
    m.tag = 'rafts'
    for sd in SIDES:
        for s in (59.4, 61.2, 63., 64.8): float_raft(m, f(sd * 9.4, 9.7, s, sd * math.pi / 2), 1.5, 2.9)
        for s in (132.6, 134.6, 136.6): float_raft(m, f(sd * 5.8, 7.1, s, sd * math.pi / 2), 1.5, 2.9)
        for s in (120.4, 122.4): float_raft(m, f(sd * 9.3, 7.2, s, sd * math.pi / 2), 1.5, 2.9)
    return m.seal()

if __name__ == '__main__': export([f() for f in (transport, lst, cruiser)], 'allies', trim)
