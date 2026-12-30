# 登陸船團共用的建模工具：船殼、甲板室、砲座、門窗、甲板設備。船在 convoy_cruiser.py、convoy_transport.py、convoy_lst.py，匯出在 convoy.py。
# 同一個函式做兩種細緻程度（FINE 見 ships_kit.py）：平常是遠景的背景版（整艘一個網格，能省則省）；-- --fine 是完整版（照區拆開、砲與小艇另外做，只記位置）。
# 位置只寫一份：背景版是完整版拿掉細節、把會動的東西換成簡單形狀，兩邊的比例不會走樣。座標與尺寸的寫法同 ships_kit.py（實船公尺，s＝離船頭，h＝離水線）。
from ships_kit import *
import ships_kit
mushroom = ships_kit.vent          # 直接給座標的通風筒（零件用；船上用下面的 vent，給 s）

SMOKE, ROPE, FLOATS, WINDOW, SCUM = rgb(0x2b2d2f), rgb(0x8b8269), rgb(0x7a7566), rgb(0x23292d), rgb(0x5b5a4c)           # 煙囪頂、繩網、救生浮筏、玻璃、水線的污漬
OLIVE, OLIVE2, TILT, TYRE, COVER, PLANKS = rgb(0x55583f), rgb(0x474a36), rgb(0x68664f), rgb(0x2a2a28), rgb(0x77766a), rgb(0x7a7060)     # 軍車兩階、帆布篷、輪胎、小艇的帆布、小艇的木甲板
BRONZE, LAGGING = rgb(0x9a7a3a), rgb(0xb9b6a8)                 # 螺旋槳、主機的隔熱包布
SIDES = (-1, 1); AFT = math.pi; OUT = math.pi / 2

class Boat(Ship):
    """一艘船：L＝全長，Z(s)＝離船頭 s 公尺的位置。
    背景版：tag＝現在加的零件屬於哪一塊結構，同一塊用同一個編號（seal），只有塊與塊之間描線。完整版：zone＝屬於哪個部位；last＝最近做的那面牆，門窗、欄杆跟它同號（stick）"""
    def __init__(self, name, L): super().__init__(name); self.L = L; self.tag = 'hull'; self.tags = []; self.last = None; self.marks = {}; self.least = {}
    def solids(self, zone, least=1.3): return super().solids(zone, self.least.get(zone, least))          # least＝哪一區連比較細的都要算命中（桅杆）
    def add(self, verts, faces, *a, **k):
        if sum(verts[p].dot(verts[q].cross(verts[r])) for p, q, r in faces) < 0: faces = [f[::-1] for f in faces]          # 有凹槽的零件（砲座、煙囪蓋）自動判斷朝外會判反，用體積的正負再校一次
        super().add(verts, faces, *a, **k); self.tags.append(self.tag)
    def Z(self, s): return self.L / 2 - s
    def go(self, tag, zone=None): self.tag = tag; self.zone = zone or tag; self.last = None
    def mark(self, name): self.marks[name] = self.last
    def use(self, name): self.last = self.marks[name]; self.zone = self.zones[self.last]
    def seal(self):
        if FINE: return self
        ids = {t: 4 + 4 * i for i, t in enumerate(dict.fromkeys(self.tags))}; assert len(ids) < 16          # 編號只有 6 位元（shaders/ident.gdshader），不能撞號
        self.parts = [p[:4] + (ids[t],) + p[5:] for p, t in zip(self.parts, self.tags)]; return self

def stick(m, s):
    """從第 s 個零件起跟最近那面牆同號"""
    if FINE and s < len(m.parts): group(m, s, getattr(m, 'last', None))

def fade(m, i, low=.8, y0=None, y1=None):
    """髒污的漸層：第 i 個零件由下往上從 low 倍漸漸變亮。只改頂點色"""
    vs, fs, cs, *r = m.parts[i]; a = min(v.z for v in vs) if y0 is None else y0 * K; b = max(v.z for v in vs) if y1 is None else y1 * K
    m.parts[i] = (vs, fs, [mul(c, low + (1 - low) * max(0., min(1., (v.z - a) / max(1e-6, b - a))) ** .7) for v, c in zip(vs, cs)], *r)

# ---- 貼在牆上的薄片 ----

def plates(m, quads, kind=PLAIN):
    """門、窗、板縫、鏽痕：quads＝[(四角, 朝外的方向, 顏色)…]。背面往牆裡收成淺錐，零件才是封閉的；背面匯出時不畫，一片只有兩個三角形"""
    key = lambda q: (tuple(round(c * .8) for c in q[1]), q[2]); s = len(m.parts)          # 同一個方向、同一個顏色的算一個零件（門框和門板疊在一起，分開才不會互相穿過）
    for w in dict.fromkeys(map(key, quads)): plates_one(m, [q for q in quads if key(q) == w], kind)
    stick(m, s)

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

def flat(x, y, z, W, D, col, yaw=0., up=.08):
    """平放在甲板或頂面上的一片"""
    f = At(x, y, z, yaw); return [f(i * W / 2, up, j * D / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (0, 1, 0), col

def rounds(m, at, size):
    """圓舷窗：at＝[(x, y, z, 牆面朝哪個方向)…]。完整版做完整艘以後才貼到牆上（ships_kit.seat_ports）"""
    if not at: return
    studs(m, [(x, y, z, 1. if math.sin(a) >= 0 else -1., math.asin(max(-1., min(1., math.cos(a))))) for x, y, z, a in at], WINDOW, size * .82); stick(m, len(m.parts) - 1)

def panes(m, at, frame):
    """方窗：at＝[(牆面座標, u, v, 寬, 高)…]。完整版多一圈窗框、上緣一道擋雨簷"""
    if FINE: plates(m, [tile(f, u, v, W + .2, H + .2, frame, .06) for f, u, v, W, H in at]); plates(m, [tile(f, u, v, W, H, WINDOW, .12) for f, u, v, W, H in at])
    else: plates(m, [tile(f, u, v, W, H, WINDOW) for f, u, v, W, H in at])

def small(W, H): return FINE and abs(W - H) < .06 and W < .66          # 小方塊窗在完整版是圓舷窗

# ---- 基本形狀 ----

def spar(m, pts, rs, col, n=3, kind=PAINT):
    """細長的管子：桅杆、吊桿、索、砲管。比 tube 省，頭尾不加中心點"""
    pipe(m, pts, rs, col, n + 2 if FINE and n < 7 else n, kind)

def pipe(m, pts, rs, col, n, kind=PAINT):
    """沿折線的管子，截面 n 邊、不扭轉"""
    pts = [V(p) for p in pts]; rings = []; u = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); u = d.cross(V((0, 1, 0)) if abs(d.y) < .9 else V((1, 0, 0))).normalized() if u is None else (u - d * u.dot(d)).normalized(); w = d.cross(u); r = rs[i] if isinstance(rs, (list, tuple)) else rs
        rings.append([tuple(p + (u * math.cos((j + .5) / n * math.tau) + w * math.sin((j + .5) / n * math.tau)) * r) for j in range(n)])
    sweep(m, rings, col, kind, FINE)

def bar(m, a, b, r, col, r1=None, kind=STL, n=5): pipe(m, [a, b], [r, r1 or r], col, n, kind)          # 同 ships_kit 的 bar，頭尾少一圈面
def wire(m, a, b, r=.045, col=STEEL): bar(m, a, b, r, col, n=3)

def cup(m, plan, y0, y1, col, floor, deep=1.1, inset=.3, foot=1.):
    """有矮圍牆的平台（砲座、露天艦橋）：外牆、內牆、凹下去的地板。foot＝底部縮放。背景版的內牆是斜的，省一圈面"""
    n = len(plan); cx = sum(p[0] for p in plan) / n; cz = sum(p[1] for p in plan) / n; far = max(math.hypot(x - cx, z - cz) for x, z in plan)
    if FINE:
        turn = 1. if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(plan, plan[1:] + plan[:1])) > 0 else -1.; inner = []; wall = .15
        for i in range(n):
            a, p, b = (V((*plan[j % n], 0)) for j in (i - 1, i, i + 1)); e, f = (p - a).normalized(), (b - p).normalized(); na, nb = V((-e.y, e.x, 0)) * turn, V((-f.y, f.x, 0)) * turn; q = p + (na + nb) * wall / max(.3, 1 + na.dot(nb)); inner.append((q.x, q.y))
        lip = y1 - deep; mid = min(lip - .12, y0 + (y1 - y0) * .5); rows = [([(cx + (x - cx) * foot, cz + (z - cz) * foot) for x, z in plan], y0), (plan, max(mid, y0 + .05) if foot < 1 else y0 + .01), (plan, y1), (inner, y1), (inner, lip)]
        solid(m, [(x, y, z) for q, y in rows for x, z in q], [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(4) for i in range(n)] + [list(range(n)), list(range(4 * n, 5 * n))], [mul(col, .86)] * n + [col] * n + [mul(col, 1.08)] * n + [mul(col, .82)] * n + [mul(col, .7), floor], PAINT, range(3 * n) if n > 9 else ()); m.last = len(m.parts) - 1; return
    k = 1 - inset / far; t = (foot + (1 - foot) * (y1 - deep - y0) / (y1 - y0)) * k * .995
    ring = lambda q, y: [(cx + (x - cx) * q, y, cz + (z - cz) * q) for x, z in plan]; vs = ring(foot, y0) + ring(1., y1) + ring(t, y1 - deep)
    solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in (0, 1) for i in range(n)] + [list(range(n)), list(range(2 * n, 3 * n))], [col] * n + [mul(col, .78)] * n + [mul(col, .7), floor], PAINT)

def ring(x, z, rx, rz, n, fine=14): return oval(x, z, rx, rz, fine if FINE else n)

def tier(m, plan, y0, y1, col, roof=None, top=1., lip=0.):
    """一層甲板室。完整版的牆是素面漆加上由下往上的污漬；lip＝頂甲板往外凸多少，邊緣才有一道影子"""
    prism(m, plan, y0, y1, col, roof, top, PLAIN if FINE else PAINT); m.last = len(m.parts) - 1
    if FINE:
        fade(m, m.last, .8); s = m.last
        if lip:
            n = len(plan); cx = sum(p[0] for p in plan) / n; cz = sum(p[1] for p in plan) / n; far = max(math.hypot(x - cx, z - cz) for x, z in plan); k = top * (1 + lip / far)
            prism(m, [(cx + (x - cx) * k, cz + (z - cz) * k) for x, z in plan], y1 - .16, y1 + .02, mul(col, .84), roof)
        m.last = s
    return plan

def box_plan(m, s0, s1, w, x=0.): return [(x + w, m.Z(s0)), (x + w, m.Z(s1)), (x - w, m.Z(s1)), (x - w, m.Z(s0))]
def side_plan(m, rows): return [(w, m.Z(s)) for s, w in rows] + [(-w, m.Z(s)) for s, w in rows[::-1]]

def glaze(m, plan, y, W, H, step, col=WINDOW, z0=-1e9, z1=1e9, kind=PLAIN, frame=rgb(0x6d777a)):
    """沿著一層甲板室的外牆排一圈窗：只排中心落在 z0～z1 之間的"""
    cx = sum(p[0] for p in plan) / len(plan); cz = sum(p[1] for p in plan) / len(plan); out = []
    for (x0, a), (x1, b) in zip(plan, plan[1:] + plan[:1]):
        L = math.hypot(x1 - x0, b - a); k = int((L - .5 * W) / step)
        nx, nz = (b - a) / L, (x0 - x1) / L
        if nx * ((x0 + x1) / 2 - cx) + nz * ((a + b) / 2 - cz) < 0: nx, nz = -nx, -nz
        for i in range(k):
            t = (i + .5) / k; x, z = x0 + (x1 - x0) * t, a + (b - a) * t
            if z0 <= z <= z1: out.append((x, y, z, math.atan2(nx, nz)))
    if small(W, H): rounds(m, out, W)
    else: panes(m, [(At(*p), 0, 0, W, H) for p in out], frame)

def wall_tiles(m, at, rows, kind):
    """at(u)＝牆面座標；rows＝[(u, 中心高度, 寬, 高[, 顏色, 離牆多遠])…]"""
    r = [q for q in rows if len(q) == 4 and small(q[2], q[3])]; rounds(m, [(*f(0, y, 0), f.yaw) for u, y, W, H in r for f in at(u)], r[0][2] if r else .5)
    w = [q for q in rows if len(q) == 4 and not small(q[2], q[3])]; w and panes(m, [(f, 0, y, W, H) for u, y, W, H in w for f in at(u)], rgb(0x6d777a))
    c = [q for q in rows if len(q) > 4]; c and plates(m, [tile(f, 0, y, W, H, k[0], k[1] if len(k) > 1 else .1) for u, y, W, H, *k in c for f in at(u)], kind)

def on_side(m, w, rows, sides=SIDES, kind=PLAIN):
    """左右兩面側牆上的窗、門、百葉：rows＝[(s, 中心高度, 寬, 高[, 顏色, 離牆多遠])…]，沒給顏色的是窗。w＝牆離中線多遠（或 w(s)）"""
    wall_tiles(m, lambda s: [At(sd * (w(s) if callable(w) else w), 0, m.Z(s), sd * OUT) for sd in sides], rows, kind)

def on_end(m, s, rows, yaw=0., kind=PLAIN):
    """朝前（yaw＝0）或朝後（AFT）的牆：rows＝[(x, 中心高度, 寬, 高[, 顏色, 離牆多遠])…]"""
    wall_tiles(m, lambda x: [At(x, 0, m.Z(s), yaw)], rows, kind)

def door(s, y, light, W=1.1):
    """水密門：門框與門板；完整版再加兩支門閂、一個小圓窗"""
    out = [(s, y + 1.05, W + .3, 2.2, light), (s, y + 1.05, W - .2, 1.7, SMOKE if not FINE else mul(light, .72), .16)]
    return out + [(s, y + d, W + .1, .13, STEEL, .21) for d in (.6, 1.5)] + [(s, y + 1.72, .3, .2, SMOKE, .2)] if FINE else out

def lockers(m, w, rows, sides=SIDES):
    """靠牆的櫃子、配電箱、消防栓：rows＝[(s, 中心高度, 凸出, 高, 長, 顏色)…]"""
    s0 = len(m.parts)
    for s, y, o, h, L, c in rows:
        for sd in sides: block(m, (o + .3, h, L), (sd * (w + o / 2 - .15), y, m.Z(s)), c)
    stick(m, s0)

def panels(m, w, s0, s1, y0, y1, col, step=2.8, levels=(), sides=SIDES):
    """完整版牆上的焊縫：每隔 step 公尺一道直的，levels＝橫的在哪些高度。大面才不會是一整片平的"""
    n = max(1, round((s1 - s0) / step)); c = mul(col, .8); on_side(m, w, [(s0 + (s1 - s0) * i / n, (y0 + y1) / 2, .09, y1 - y0, c, .035) for i in range(1, n)], sides); levels and on_side(m, w, [((s0 + s1) / 2, y, s1 - s0, .09, c, .05) for y in levels], sides)

def pipes(m, w, rows, col, r=.09, sides=SIDES):
    """沿著牆走的管線：rows＝[[(s, h)…]…]"""
    i = len(m.parts); [pipe(m, [(sd * (w + r + .04), h, m.Z(s)) for s, h in ab], r, col, 4) for q in rows for ab in zip(q, q[1:]) for sd in sides]; stick(m, i)

def louvres(m, w, rows, sides=SIDES):
    """通風百葉：真的格柵，外面一圈框。rows＝[(s, 中心高度, 寬, 高)…]"""
    s0 = len(m.parts)
    for s, y, W, H in rows:
        for sd in sides: block(m, (.26, H + .16, W + .16), (sd * w, y, m.Z(s)), rgb(0x6d777a)); block(m, (.34, H, W), (sd * w, y, m.Z(s)), STEEL, GRILLE)
    stick(m, s0)

def fence(m, pts, step=2.6, h=1.05, wires=2, shut=False, col=STEEL):
    """欄杆，跟腳下那一塊同號：柱子同 ships_kit.rail，橫索頭尾不加面"""
    a = len(m.parts); rail(m, pts, col, h, step, None, 0, shut); pts = [V(p) for p in pts]; pts += pts[:1] if shut else []
    for w in range(wires): pipe(m, [p + V((0, h * (1. - w * .48), 0)) for p in pts], .065, col, 3, STL)
    group(m, a, getattr(m, 'last', None))

# ---- 艦體 ----

def smooth(xs, ys):
    """單調的三次內插：曲線圓滑、不會衝過頭"""
    n = len(xs); d = [(ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]) for i in range(n - 1)]
    t = [d[0]] + [0. if d[i - 1] * d[i] <= 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]) for i in range(1, n - 1)] + [d[-1]]
    def f(x):
        i = max(0, min(n - 2, next((k for k in range(n - 1) if x <= xs[k + 1]), n - 2))); h = xs[i + 1] - xs[i]; u = (x - xs[i]) / h
        return ys[i] * (1 + 2 * u) * (1 - u) ** 2 + h * t[i] * u * (1 - u) ** 2 + ys[i + 1] * u * u * (3 - 2 * u) + h * t[i + 1] * u * u * (u - 1)
    return f

class Lines:
    """船殼的線型：rows＝[(甲板的 s, 甲板半寬, 水線的 s, 水線半寬, 甲板高)…]。背景版照這幾個斷面接起來、只到水線下 1.6 公尺；完整版在中間補斷面，再加水線以下。
    stem、stern＝水線以下船頭往後、船尾往前縮多少 [(深度, 公尺)…]；flat、bilge 同 ships_kit.Hull（隨前後位置變的平底比例、舭部方圓）"""
    def __init__(self, L, rows, draft, stem, stern, flat, bilge, step=7.):
        self.L, self.draft = L, draft; self.stem, self.stern, self.flat, self.bilge = table(stem), table(stern), table(flat), table(bilge); self.rows = rows
        self.f = [smooth([r[0] for r in rows], [r[k] for r in rows]) for k in range(5)]; self.step = step
    def z(self, s): return self.L / 2 - s
    def row(self, s): return tuple([s] + [self.f[k](s) for k in range(1, 5)])
    def stations(self, cuts):
        if not FINE: return self.rows
        out = [self.rows[0]]; at = sorted(c for q in cuts for c in q[1:3])
        for a, b in zip(self.rows, self.rows[1:]):
            n = max(1, round((b[0] - a[0]) / self.step)); mids = [a[0] + (b[0] - a[0]) * i / n for i in range(1, n)] if b[0] - a[0] > 2.5 else []
            extra = [c for c in at if a[0] < c < b[0]]; mids = [s for s in mids if all(abs(s - c) > 2. for c in extra)] + extra
            out += [self.row(s) for s in sorted(mids)] + [b]
        return out
    def at(self, r, y):
        """斷面 r 上離水線 y 的一點（左舷）：(離中線, s)"""
        s, w, q, u, h = r
        if y >= 0:
            f = y / h; return u + (w - u) * f ** 1.4, q + (s - q) * (f ** .45 if s > q else f)
        d = min(1., -y / self.draft); k = q / self.L; return u * (1 - (1 - self.flat(k)) * d ** self.bilge(k)), q + self.stem(-y) * max(0., 1 - q / (self.L * .22)) - self.stern(-y) * max(0., 1 - (self.L - q) / (self.L * .26))

    def build(self, m, bands, deck, cuts=(), camo=(), low=None, line=.05):
        """bands＝由下往上的色帶 [(上緣高度, 顏色)…]，最後一條到甲板。cuts＝完整版從船殼切出來的部位 [(部位, s0, s1, 頂多高, 裡面的東西)…]：上面開口的一段船身，前後是封好的隔艙壁，吊起來看得到裡面。camo＝迷彩色塊 [(顏色, [(s, h)…])…]（凸多邊形，左右舷各一）"""
        st = self.stations(cuts); self.cols = []; low = low or bands[0][1]; tops = [t for t, _ in bands[:-1]]
        cut = [c[3] for c in cuts] if FINE else []; tones = [c for _, c in bands]
        tone = lambda y: next((c for (t, c) in bands if y < t), bands[-1][1])
        lv = sorted({-self.draft, -self.draft * .9, -self.draft * .62, -self.draft * .28, -.5, *tops, *cut}) if FINE else [-1.6] + tops
        band = [(RED if b <= -.5 + 1e-6 else low if b <= tops[0] + 1e-6 else tone((a + b) / 2)) for a, b in zip(lv, lv[1:])] + [bands[-1][1]] if FINE else tones
        def grid(i0, i1, j0, j1, cap=True):
            """第 i0～i1 個斷面、第 j0～j1 層之間的封閉塊；最上層 j1＝len(lv) 是甲板"""
            vs = []; fs = []; n = j1 - j0 + 1; idx = lambda a, b, sd: ((a - i0) * n + b - j0) * 2 + sd
            for r in st[i0:i1 + 1]:
                for j in range(j0, j1 + 1): y = r[4] if j == len(lv) else min(lv[j], r[4] - .05 * (len(lv) - j)); x, s = self.at(r, y); vs += [(x, y, m.Z(s)), (-x, y, m.Z(s))]
            for a in range(i0, i1):
                hard = st[a + 1][0] - st[a][0] < 2.5
                for sd in (0, 1): fs += [([idx(a, b, sd), idx(a + 1, b, sd), idx(a + 1, b + 1, sd), idx(a, b + 1, sd)], band[b], not hard, True) for b in range(j0, j1)]
                fs += [([idx(a, j1, 0), idx(a + 1, j1, 0), idx(a + 1, j1, 1), idx(a, j1, 1)], deck, False, False), ([idx(a, j0, 0), idx(a + 1, j0, 0), idx(a + 1, j0, 1), idx(a, j0, 1)], band[j0], False, False)]
            for a in (i0, i1): fs += [([idx(a, b, 0), idx(a, b, 1), idx(a, b + 1, 1), idx(a, b + 1, 0)], band[b] if a in (0, len(st) - 1) else mul(LAGGING, .8), False, a in (0, len(st) - 1)) for b in range(j0, j1)]
            return vs, fs
        def tray(i0, i1, j1):
            """上面開口的一段船身：外殼、頂緣、內壁、內底"""
            vs, fs = grid(i0, i1, 0, j1); n = j1 + 1; k = i1 - i0; fs = [f for f in fs if not (f[1] == deck and not f[3])]; o = len(vs); idx = lambda a, b, sd: (a * n + b) * 2 + sd; inner = rgb(0x8f9588)
            for a, r in enumerate(st[i0:i1 + 1]):
                for j in range(n):
                    y = min(lv[j], r[4] - .05 * (len(lv) - j)); x, s = self.at(r, max(y, -self.draft + .9)); s += .45 if a == 0 else -.45 if a == k else 0.
                    x = max(.25, x - .45); vs += [(x, max(y, -self.draft + .9 + .01 * j), m.Z(s)), (-x, max(y, -self.draft + .9 + .01 * j), m.Z(s))]
            for a in range(k):
                for sd in (0, 1):
                    fs += [([o + idx(a, b, sd), o + idx(a + 1, b, sd), o + idx(a + 1, b + 1, sd), o + idx(a, b + 1, sd)], inner, False, False) for b in range(j1)] + [([idx(a, j1, sd), idx(a + 1, j1, sd), o + idx(a + 1, j1, sd), o + idx(a, j1, sd)], STEEL, False, False)]
                fs.append(([o + idx(a, 0, 0), o + idx(a + 1, 0, 0), o + idx(a + 1, 0, 1), o + idx(a, 0, 1)], mul(inner, .6), False, False))
            for a in (0, k):
                fs += [([o + idx(a, b, 0), o + idx(a, b, 1), o + idx(a, b + 1, 1), o + idx(a, b + 1, 0)], inner, False, False) for b in range(j1)] + [([idx(a, j1, 0), idx(a, j1, 1), o + idx(a, j1, 1), o + idx(a, j1, 0)], STEEL, False, False)]
            return vs, fs
        s0 = len(m.parts); zone = m.zone; at = lambda s: min(range(len(st)), key=lambda i: abs(st[i][0] - s)); i = 0; top = len(lv)
        for name, a, b, h, *_ in sorted(cuts if FINE else (), key=lambda c: c[1]):
            a, b, j = at(a), at(b), lv.index(h); self.lay(m, *grid(i, a, 0, top), camo); m.zone = name; self.lay(m, *tray(a, b, j), camo); m.zone = zone; self.lay(m, *grid(a, b, j, top), camo); i = b
        if i < len(st) - 1: self.lay(m, *grid(i, len(st) - 1, 0, top), camo)
        group(m, s0); m.last = s0; m.high = table([(r[0], r[4]) for r in st]); m.wide = table([(r[0], r[1]) for r in st]); m.rows = st; vs = []; fs = []
        for p in m.parts[s0:]: b = len(vs); vs += p[0]; fs += [[b + i for i in f] for f in p[1]]
        m.tree = BVHTree.FromPolygons(vs, fs)

    def lay(self, m, verts, faces, camo, kind=PAINT):
        """封閉的一塊船殼。faces＝[(頂點, 顏色, 要不要平滑, 是不是外殼)…]；外殼照迷彩的邊界切開、換色"""
        b = bmesh.new(); seen = {}; ids = []; look = []; have = set()
        for v in verts:
            k = tuple(round(c, 3) for c in v)
            if k not in seen: seen[k] = b.verts.new(P(*v))
            ids.append(seen[k])
        for f, col, soft, skin in faces:
            ringv = [v for j, v in enumerate(ids[k] for k in f) if v is not ids[f[j - 1]]]; key = frozenset(id(v) for v in ringv)
            if len(set(ringv)) < 3 or key in have: continue
            have.add(key); w = (col, soft, skin)
            if w not in look: look.append(w)
            b.faces.new(ringv).material_index = look.index(w)
        at = lambda s, h: V((0, (s - m.L / 2) * K, h * K))
        for col, poly in camo:
            q = [at(*p) for p in poly]; lo = [min(p[i] for p in q) for i in (1, 2)]; hi = [max(p[i] for p in q) for i in (1, 2)]; mid = sum(q, V((0, 0, 0))) / len(q)
            for p0, p1 in zip(q, q[1:] + q[:1]):
                d = p1 - p0; no = V((0, -d.z, d.y)).normalized(); no = -no if no.dot(mid - p0) < 0 else no; near = [f for f in b.faces if look[f.material_index][2] and all(min(v.co[i + 1] for v in f.verts) < hi[i] and max(v.co[i + 1] for v in f.verts) > lo[i] for i in (0, 1))]
                if near: bmesh.ops.bisect_plane(b, geom=near + list({e for f in near for e in f.edges}) + list({v for f in near for v in f.verts}), plane_co=p0, plane_no=no, dist=.002)
            for f in b.faces:
                old, soft, skin = look[f.material_index]; c = f.calc_center_median()
                if skin and all((lambda d: V((0, -d.z, d.y)).dot(c - a) * V((0, -d.z, d.y)).dot(mid - a) > 0)(e - a) for a, e in zip(q, q[1:] + q[:1])):
                    w = (col, soft, skin)
                    if w not in look: look.append(w)
                    f.material_index = look.index(w)
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.triangulate(b, faces=b.faces[:]); b.verts.index_update(); vs = []; cs = []; fs = []; to = {}
        for f in b.faces:
            col, soft, _ = look[f.material_index]; tri = []
            for v in f.verts:
                k = (v.index, col) if soft else (v.index, f.index, len(fs))
                if k not in to: to[k] = len(vs); vs.append(v.co.copy()); cs.append(col)
                tri.append(to[k])
            fs.append(tri)
        b.free(); m.add(vs, fs, cs, kind)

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
    thick *= .5 if FINE else 1.; at = [s0] + [r[0] for r in m.rows if s0 + 2 < r[0] < s1 - 2] + [s1]; y = (lambda s: m.high(s) - sheer) if sheer else (lambda s: h)
    hullside(m, [([(a, y(a) - thick / 2), (b, y(b) - thick / 2), (b, y(b) + thick / 2), (a, y(a) + thick / 2)], col) for a, b in zip(at, at[1:])], out=.05 if FINE else .1)

def seams(m, rows, col, W=.24): W *= .5 if FINE else 1.; hullside(m, [([(s - W / 2, a), (s + W / 2, a), (s + W / 2, b), (s - W / 2, b)], col) for s, a, b in rows], out=.05 if FINE else .1)
def ports(m, rows, size=.5, col=WINDOW, sides=SIDES):
    if FINE: studs(m, [(*skin(m, sd, s, h, 0.), sd) for s, h in rows for sd in sides], col, size * .8); return stick(m, len(m.parts) - 1)
    hullside(m, [([(s - size / 2, h - size / 2), (s + size / 2, h - size / 2), (s + size / 2, h + size / 2), (s - size / 2, h + size / 2)], col) for s, h in rows], sides, out=.12)
def rust(m, rows, col=STREAK):
    if FINE: col = rgb(0x6a5a50)
    hullside(m, [([(s - W / 2, h), (s + W / 2, h), (s + W * .12, h - L), (s - W * .12, h - L)], col) for s, h, L, W in rows], out=.08 if FINE else .16)

def climb_net(m, s, W, top, foot, sides=SIDES, across=4, down=5):
    """舷側的攀爬網：直繩與橫繩各一片薄片"""
    if FINE: across, down = across + 2, down + 4
    r = .07 if FINE else .16; q = [([(x - r, foot), (x + r, foot), (x + r, top), (x - r, top)], ROPE) for x in (s - W / 2 + W * i / across for i in range(across + 1))]; hullside(m, q, sides, out=.2)
    r = .06 if FINE else .13; q = [([(s - W / 2, y - r), (s + W / 2, y - r), (s + W / 2, y + r), (s - W / 2, y + r)], ROPE) for y in (foot + (top - foot) * (i + .5) / down for i in range(down))]; hullside(m, q, sides, out=.27)
    if FINE: i = len(m.parts); [bar(m, (*skin(m, sd, s - W / 2, top, .1)[:2], m.Z(s - W / 2)), (*skin(m, sd, s + W / 2, top, .1)[:2], m.Z(s + W / 2)), .13, ROPE, n=5, kind=CLOTH) for sd in sides]; stick(m, i)

def anchor(m, s, h, col):
    """錨孔、收在孔口的錨、往下流的鏽"""
    hullside(m, [([(s - .8, h - .7), (s + .8, h - .7), (s + .8, h + .8), (s - .8, h + .8)], SMOKE)], out=.17)
    for sd in SIDES:
        i = len(m.parts); x, y, z = skin(m, sd, s, h - .5, .25); f = At(x, y, z, sd * 1.35)
        if FINE:
            tube(m, [P(*f(0, .55, -.5)), P(*f(0, .55, .12))], [1.05 * K, .95 * K], col, n=10, kind=PAINT); slab(m, f, (.42, 2.3, .42), (0, -.1, .1), DARK, STL, .75); slab(m, f, (2.3, .55, .5), (0, -1.15, .08), DARK, STL)
            for d in SIDES: slab(m, f, (.5, 1.3, .42), (d * .95, -.62, .2), DARK, STL, .35)
        else: slab(m, f, (.45, 2.2, .5), (0, 0, 0), col); slab(m, f, (2.2, .6, .55), (0, -1.1, 0), col, taper=.7)
        stick(m, i)
    rust(m, [(s, h - 1.4, 3., .8)])

def planks(m, s0, s1, strips, tones, inset=.6, kind=PLAIN, skip=()):
    """完整版的木甲板：鋪在鋼甲板上、一條條深淺不同的木板，四周留一圈鋼邊。skip＝不鋪的 [(s0, s1)…]"""
    ss = [s0] + [r[0] for r in m.rows if s0 + 1 < r[0] < s1 - 1] + [s1]; n = strips + 1; vs = []; fs = []; cs = []; k = len(ss); o = k * n; w = lambda s: m.wide(s) - inset
    for s in ss: vs += [(-w(s) + 2 * w(s) * i / strips, m.high(s) + .14, m.Z(s)) for i in range(n)]
    for s in ss: vs += [(-w(s), m.high(s) - .3, m.Z(s)), (w(s), m.high(s) - .3, m.Z(s))]
    for a in range(k - 1):
        for i in range(strips): fs.append([a * n + i, a * n + i + 1, (a + 1) * n + i + 1, (a + 1) * n + i]); cs.append(tones[(i * 5 + i // 3 + a * 2 * (i % 2)) % 3])
        b = o + a * 2; fs += [[a * n, (a + 1) * n, b + 2, b], [a * n + n - 1, (a + 1) * n + n - 1, b + 3, b + 1], [b, b + 1, b + 3, b + 2]]; cs += [tones[1]] * 3
    for a in (0, k - 1): fs.append([a * n + i for i in range(n)] + [o + a * 2 + 1, o + a * 2]); cs.append(tones[1])
    solid(m, vs, fs, cs, kind); m.last = len(m.parts) - 1

def deck_seams(m, s0, s1, col, step=7., lanes=(0., .5), x1=99., y=None):
    """鋼甲板的板縫：橫的每隔 step 公尺一道，縱的在離中線 lanes 成寬的地方"""
    q = []; n = max(1, round((s1 - s0) / step)); hi = lambda s: m.high(s) if y is None else y; w = lambda s: min(x1, m.wide(s) - .5)
    for i in range(n + 1): s = s0 + (s1 - s0) * i / n; q.append(flat(0, hi(s), m.Z(s), 2 * w(s), .13, col, up=.05))
    for i in range(n):
        a, b = s0 + (s1 - s0) * i / n, s0 + (s1 - s0) * (i + 1) / n
        for k in lanes:
            for sd in SIDES if k else (1,): q.append(([(sd * w(s) * k + d, hi(s) + .05, m.Z(s)) for s, d in ((a, -.07), (a, .07), (b, .07), (b, -.07))], (0, 1, 0), col))
    plates(m, q)

def edge(m, sd, s0, s1, inset=.3, step=9., up=0.): n = max(1, round((s1 - s0) / step)); return [(sd * (m.wide(s) - inset), m.high(s) + up, m.Z(s)) for s in (s0 + (s1 - s0) * i / n for i in range(n + 1))]

# ---- 甲板上的東西 ----

def vent(m, x, s, y, h, r, col, n=4):
    """蘑菇頭通風筒"""
    z = m.Z(s)
    if FINE: return sweep(m, [[(a, d, b) for a, b in oval(x, z, q, q, 6)] for q, d in ((r, y - .2), (r, y + h - .06), (r * 1.75, y + h), (r * 1.7, y + h + r * .45), (r * .8, y + h + r * .9))], col)
    prism(m, oval(x, z, r, r, n), y - .2, y + h, col, soft=True); prism(m, oval(x, z, r * 1.7, r * 1.7, n), y + h - .1, y + h + r, col, top=.6)

def cowl(m, x, s, y, h, r, col, yaw=0.):
    """喇叭口通風筒：直管往前彎，開口是黑的"""
    i = len(m.parts); f = At(x, y, m.Z(s), yaw); spar(m, [f(0, -.1, 0), f(0, h * .62, 0), f(0, h * .86, r * .5), f(0, h, r * 1.5)], [r, r, r * 1.15, r * 1.75], col, 6); q = [f(r * 1.45 * math.cos(a), h + r * 1.4 * math.sin(a), r * 1.62) for a in (k / 7 * math.tau for k in range(7))]; sweep(m, [[(x0, y0, z0) for x0, y0, z0 in q], [(x0, y0 + .02, z0 + .03) for x0, y0, z0 in q]], DARK, PLAIN); group(m, i)

def signal(m, f, r, col):
    """信號燈：燈筒、玻璃、叉形的燈架"""
    i = len(m.parts); pipe(m, [f(0, r * 1.5, -r * .9), f(0, r * 1.5, -r * .5), f(0, r * 1.5, r * .8)], [r * .5, r, r * 1.08], col, 8); pipe(m, [f(0, r * 1.5, r * .7), f(0, r * 1.5, r * .9)], [r * .9] * 2, GLASS, 8, PLAIN); slab(m, f, (r * 2.7, r * 1.3, r * .5), (0, r * .6, 0), col, taper=.95); group(m, i)

def winch(m, x, s, y, col, yaw=0.):
    """捲揚機：橫的捲筒、中間的馬達；完整版有側架、齒輪箱、兩端的絞盤頭、纏著的鋼索"""
    f = At(x, y, m.Z(s), yaw)
    if not FINE: spar(m, [f(-1.25, .6, 0), f(1.25, .6, 0)], .6, SMOKE, 5); return slab(m, f, (1.1, 1.3, 1.7), (.2, .55, -.3), col, taper=.75)
    i = len(m.parts); slab(m, f, (2.5, .22, 1.9), (0, .1, -.1), STEEL); rows = [(-1.5, .3), (-1.12, .24), (-.95, .24), (-.94, .62), (-.84, .62), (-.83, .4), (.36, .4), (.37, .62), (.47, .62), (.48, .24), (1.15, .24), (1.5, .3)]
    tube(m, [P(*f(u, .82, .15)) for u, _ in rows], [r * K for _, r in rows], DARK, n=9, kind=STL)
    for u in (-1.04, .62): slab(m, f, (.16, 1.05, 1.1), (u, .55, .1), col, taper=.55)
    slab(m, f, (.62, .85, 1.25), (.98, .55, -.35), col, taper=.85); tube(m, [P(*f(-.5, .55, -.72)), P(*f(.6, .55, -.72))], [.34 * K] * 2, col, n=7, kind=PAINT); slab(m, f, (.1, .8, .1), (-.6, 1., -.75), STEEL); group(m, i)

def hatch(m, s0, s1, w, y, h, col, lid=rgb(0x55564e), kind='cover'):
    """貨艙口：圍板與蓋著防水帆布的艙蓋。完整版的圍板裡面是空的、看得到艙底的貨；艙蓋是另一個部位（mount 的 size 決定大小）"""
    p = box_plan(m, s0, s1, w)
    if not FINE: prism(m, p, y - .4, y + h, col); return prism(m, box_plan(m, s0 - .2, s1 + .2, w + .2), y + h - .1, y + h + .25, lid, kind=CLOTH)
    if w < 1.5: return hatchway(m, s0, s1, w, y, h, col)
    cup(m, p, y - .4, y + h, col, rgb(0x34342f), h - .15); i = len(m.parts); L = s1 - s0
    for k in range(max(2, int(L / 2.6))):                                                                 # 圍板外側的加強肋、艙裡的木箱
        s = s0 + (k + .5) * L / max(2, int(L / 2.6)); [slab(m, At(sd * w, y, m.Z(s), sd * OUT), (.14, h - .1, .5), (0, h / 2 - .05, .12), col, taper=.6) for sd in SIDES]
        if w > 2.: [block(m, (w * .5, h * .55, 1.5), (sd * w * .42, y + .15 + h * .25, m.Z(s)), PLANKS if (k + (sd > 0)) % 2 else TEAK[1], WD) for sd in SIDES]
    group(m, i); m.mount(kind, 0, y + h, m.Z((s0 + s1) / 2), 0., size=[round(w * 2, 3), 1., round(L, 3)])

def hatchway(m, s0, s1, w, y, h, col):
    """人員進出的小艙口：圍板、略大的蓋子、四邊的旋鈕、一個把手"""
    i = len(m.parts); z = m.Z((s0 + s1) / 2); L = s1 - s0; block(m, (2 * w, h + .3, L), (0, y + h / 2 - .15, z), col); block(m, (2 * w + .24, .16, L + .24), (0, y + h + .04, z), mul(col, .8)); [block(m, (.2, .22, .14), (sd * (w + .14), y + h - .02, z + d * L * .3), STEEL) for sd in SIDES for d in SIDES]; block(m, (.7, .1, .1), (0, y + h + .2, z), STEEL); group(m, i)

def bollard(m, s, sd, col=SMOKE, inset=1.):
    """繫纜樁：完整版是底板上兩根短柱，旁邊舷緣一個導纜器"""
    x = sd * (m.wide(s) - inset); y = m.high(s)
    if not FINE: return slab(m, At(x, y, m.Z(s)), (.6, .9, 1.8), (0, .2, 0), col)
    bitts(m, x, y, m.Z(s), col, 0.); block(m, (.3, .55, 1.1), (sd * (m.wide(s + 2.2) - .35), m.high(s + 2.2) + .2, m.Z(s + 2.2)), col, taper=.6)

def raft_on(m, f, W, H, col=FLOATS, n=6):
    """救生浮筏，靠在牆上或架上（f 朝外）：一圈扁長的浮筒，中間是深色的網底。完整版的浮筒是圓的，網底是木格"""
    if FINE:
        o = f(0, 0, .25); u = V(f(1, 0, 0)) - V(f(0, 0, 0)); v = V((0, 1, 0)); L, S = (W, H) if W > H else (H, W); a, b = (u, v) if W > H else (v, u); raft(m, o, a, b, L, S, .24, col); i = len(m.parts); plates(m, [tile(f, 0, k * H, W + .04, .16, ROPE, .5) for k in (-.27, .27)], CLOTH); return group(m, i - 1)
    e = lambda k, w: [f(W / 2 * k * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), H / 2 * k * math.copysign(abs(math.sin(a)) ** .7, math.sin(a)), w) for a in ((i + .5) / n * math.tau for i in range(n))]
    sweep(m, [e(1., -.05), e(1., .45)], col, CLOTH); plates(m, [tile(f, 0, 0, W * .56, H * .62, NET, .55)])

def ladder(m, x, s, y0, y1, yaw, col=STEEL, w=.6):
    """貼牆的爬梯：兩根邊桿、一格一格的踏桿"""
    i = len(m.parts); f = At(x, 0, m.Z(s), yaw); n = max(2, round((y1 - y0) / .85)); [slab(m, f, (.07, y1 - y0, .07), (d * w / 2, (y0 + y1) / 2, .16), col) for d in SIDES]; [bar(m, f(-w / 2, y, .16), f(w / 2, y, .16), .05, col, n=3) for y in (y0 + (y1 - y0) * (k + .5) / n for k in range(n))]; stick(m, i)

def irons(m, x, y0, y1, z, yaw, col, w=.5, n=8):
    """焊在柱子、煙囪上的一級一級踏鐵"""
    i = len(m.parts); f = At(x, 0, z, yaw); [bar(m, f(-w / 2, y, .1), f(w / 2, y, .1), .07, col, n=3) for y in (y0 + (y1 - y0) * (k + .5) / n for k in range(n))]; group(m, i)

def steps(m, a, b, w, col, n=None):
    """斜梯：一階一階的踏板（一整條鋸齒）、兩側扶手"""
    i = len(m.parts); n = n or max(3, round(abs(b[1] - a[1]) / .6)); a, b = V(a), V(b); d = b - a; side = V((d.z, 0, -d.x)).normalized() * w / 2; up = V((0, 1., 0)); run = V((d.x, 0, d.z)) / n; rise = V((0, d.y / n, 0))
    line = [p for k in range(n) for p in (a + run * k + rise * (k + 1), a + run * (k + 1) + rise * (k + 1))]; line = [a] + line + [b - rise * .9, a + run * .9]
    vs = [tuple(p + side * k) for k in SIDES for p in line]; q = len(line); fs = [[j, (j + 1) % q, q + (j + 1) % q, q + j] for j in range(q)]
    for o in (0, q): fs += [[o + 2 * k, o + 2 * k + 1, o + 2 * k + 2] for k in range(n)] + [[o + 2 * k, o + 2 * k + 2, o + q - 1] for k in range(n)] + [[o + 2 * n, o + q - 2, o + q - 1]]
    solid(m, vs, fs, col)
    for k in SIDES: wire(m, a + side * k + up, b + side * k + up, .06); [wire(m, a.lerp(b, t) + side * k, a.lerp(b, t) + side * k + up, .05) for t in (.06, .94)]
    group(m, i)

def boxes(m, rows, sides=SIDES):
    """甲板上的彈藥箱、工具箱：rows＝[(x, s, y, 寬, 高, 長, 顏色)…]，左右對稱；頂上一道蓋縫"""
    for x, s, y, w, h, L, c in rows:
        for sd in sides if x else (1,): i = len(m.parts); block(m, (w, h, L), (sd * x, y + h / 2 - .05, m.Z(s)), c); block(m, (w + .08, .12, L + .08), (sd * x, y + h - .05, m.Z(s)), mul(c, .8)); group(m, i)

# ---- 砲：背景版是簡單的形狀，完整版只做固定的底座、記下位置 ----

def twenty(m, f, col, lift=.6, kind='single'):
    """20 公厘單管機砲"""
    if FINE: x, y, z = f(0, 0, 0); i = len(m.parts); post(m, x, z, y - .1, y + .12, .5, col, .5, n=6); post(m, x, z, y + .1, y + 1.05, .33, col, .15, DARK, 6); group(m, i); return m.mount(kind, x, y + 1.3, z, f.yaw)
    spar(m, [f(0, -.1, 0), f(0, 1.2, 0)], [.45, .2], col); c, s_ = math.cos(lift), math.sin(lift)
    spar(m, [f(0, 1.3 - .7 * s_, -.7 * c), f(0, 1.3 + 2.4 * s_, 2.4 * c)], [.22, .1], STEEL, 3, STL); slab(m, f, (1.5, 1., .14), (0, 1.35, .42), col)

def forty(m, f, col, barrels=2, lift=.55, kind='heavy', racks=0.):
    """40 公厘波佛斯機砲。racks＝圍牆內側的彈夾架離中心多遠"""
    if FINE:
        x, y, z = f(0, 0, 0); i = len(m.parts); post(m, x, z, y - .1, y + .2, 1.25 if barrels > 1 else 1.05, col, 1.2 if barrels > 1 else 1., DARK, 12)
        if racks:
            for k in range(5): q = f.yaw + math.pi + (k - 2) * .55; block(m, (.8, .6, .3), (x + racks * math.sin(q), y + .45, z + racks * math.cos(q)), col, rot=(0, q, 0)); block(m, (.66, .2, .34), (x + racks * math.sin(q), y + .84, z + racks * math.cos(q)), BRONZE, rot=(0, q, 0))
        group(m, i); return m.mount(kind, x, y + .2, z, f.yaw)
    sweep(m, [[f(r * math.cos(i * math.tau / 6), y, r * math.sin(i * math.tau / 6)) for i in range(6)] for r, y in ((1., -.1), (.8, .7))], col); w = .5 * barrels; c, s_ = math.cos(lift), math.sin(lift)
    slab(m, f, (w + .9, 1.1, 1.5), (0, 1.15, -.2), col, taper=.8); slab(m, f, (w + 1.5, .5, .7), (0, .85, -.75), STEEL)
    for i in range(barrels):
        u = (i - (barrels - 1) / 2) * .55; spar(m, [f(u, 1.5, 0), f(u, 1.5 + 1.4 * s_, 1.4 * c), f(u, 1.5 + 3.6 * s_, 3.6 * c)], [.24, .17, .12], STEEL, 3, STL)

def machinery(m, floor, boilers, turbines, shafts):
    """輪機艙裡面：鍋爐（圓頂的方箱、兩側的水鼓）、汽輪機（一大一小兩個圓筒）與減速齒輪箱、往後的大軸。艙頂掀開才看得到"""
    for x, s in boilers:
        i = len(m.parts); block(m, (4.4, 4.4, 5.6), (x, floor + 2.3, m.Z(s)), LAGGING, PLAIN, taper=.8); post(m, x, m.Z(s), floor + 4.4, floor + 6.6, 1.2, STEEL, 1., SMOKE, 8); [tube(m, [P(x + d * 2.1, floor + .9, m.Z(s) - 2.9), P(x + d * 2.1, floor + .9, m.Z(s) + 2.9)], [.55 * K] * 2, STEEL, n=6, kind=STL) for d in SIDES]; block(m, (3., .8, .2), (x, floor + 1.4, m.Z(s) + 2.85), DARK, STL); group(m, i)
    for x, s in turbines:
        i = len(m.parts); rows = [(-2.6, .5), (-2.2, 1.), (.2, 1.3), (.9, 1.3), (1.2, .6)]; tube(m, [P(x - .9, floor + 1.7, m.Z(s) - d) for d, _ in rows], [r * K for _, r in rows], LAGGING, n=8, kind=PLAIN); bar(m, (x + 1.3, floor + 1.7, m.Z(s) + 1.9), (x + 1.3, floor + 1.7, m.Z(s) - 1.1), .75, LAGGING, n=7, kind=PLAIN); block(m, (3.8, 2.6, 1.7), (x, floor + 1.4, m.Z(s) - 2.1), rgb(0x59664f), taper=.86); block(m, (3.4, .5, 4.4), (x, floor + .2, m.Z(s) + .4), STEEL); group(m, i)
    for x, s0, s1 in shafts: bar(m, (x, floor + 1.1, m.Z(s0)), (x, floor + 1.1, m.Z(s1)), .22, STEEL, n=7)

def five_inch(m, f, col, lift=.45):
    """5 吋 L/38 單管砲（沒有砲盾的那一型）：底座、砲架、搖架、砲管（長 38 倍徑，約 4.8 公尺）"""
    if FINE: x, y, z = f(0, 0, 0); post(m, x, z, y - .1, y + .1, 1.75, col, 1.7, DARK, 14); return m.mount('heavy', x, y + .08, z, f.yaw)
    sweep(m, [[f(r * math.cos(i * math.tau / 7), y, r * math.sin(i * math.tau / 7)) for i in range(6)] for r, y in ((1.7, -.1), (1.3, .7))], col); c, s_ = math.cos(lift), math.sin(lift)
    for u in SIDES: slab(m, f, (.4, 1.7, 1.9), (u * .75, 1.4, -.1), col, taper=.7)
    slab(m, f, (1.1, .9, 2.4), (0, 1.8, -.9), STEEL); spar(m, [f(0, 2. - .9 * s_, -.9 * c), f(0, 2. + 1.8 * s_, 1.8 * c), f(0, 2. + 1.9 * s_, 1.9 * c), f(0, 2. + 5. * s_, 5. * c)], [.42, .38, .27, .2], col, 4)

# ---- 登陸艇：背景版的外形（完整版在 convoy_craft.py） ----

def craft(m, x, y, s, col, inner, yaw=0., open_=True, L=11., W=3.2, H=1.95):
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

def lcvp(m, x, y, s, col, inner, yaw=0., open_=True):
    if FINE: return m.mount('lcvp', x, y, m.Z(s), yaw)
    craft(m, x, y, s, col, inner, yaw, open_)
def lcp(m, x, y, s, col, inner, yaw=0.):
    if FINE: return m.mount('lcp', x, y, m.Z(s), yaw)
    craft(m, x, y, s, col, inner, yaw, False, 11., 3.2, 2.)
def lcm(m, x, y, s, col, inner):
    """機械化登陸艇 LCM(3)（長 15.2、寬 4.3 公尺）：比 LCVP 長一半，船尾有舵手的鋼板圍座"""
    if FINE: return m.mount('lcm', x, y, m.Z(s), 0.)
    craft(m, x, y, s, col, inner, 0., True, 15.2, 4.3, 2.5); f = At(x, y, m.Z(s)); slab(m, f, (1.7, 1.5, 1.7), (0, 3.4, -5.2), col, taper=.9); plates(m, [flat(x, y + 4.1, m.Z(s) - 5.2, 1.2, 1.2, SMOKE)])
