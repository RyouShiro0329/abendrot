# 前進基地「灰鴉」的建模工具（hq.py、hq_hangar.py、hq_yard.py、hq_land.py 共用）。只有函式，單獨執行不會產生東西。
# 座標直接用遊戲的：x 往右、y 往上、z 朝鏡頭，單位公尺；算環境遮蔽時也不換軸。
# 一個 Scene 收集很多「東西」（new('名稱')），每樣東西有自己的物件編號，寫在頂點資訊的第一格（15＋編號，見 shaders/ident_many.gdshader），
# 所以整個場景可以併成幾個網格畫，外輪廓還是一樣一樣分開。
import math, random, struct, json, os, sys
import numpy as np
from contextlib import contextmanager
from mathutils import Vector as V, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree

def rgb(h): return ((h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255)
def mul(c, k): return tuple(max(0., min(1., x * k)) for x in c)
def mix(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

# 材質種類（shaders/unit.gdshader）：素面、裝甲板（有板縫鉚釘）、鋼、發光、格柵、木、帆布、漆面
RAW, PLATE, STL, GLOW, GRILL, WD, CV, PAINT = 0, 1, 2, 3, 4, 5, 6, 7

OD, OD_D, OD_L = rgb(0x62674a), rgb(0x4b503a), rgb(0x7a7d5b)                # 橄欖綠：本色、暗、曬淡
IRON, IRON_D, SHINE, BLK = rgb(0x63635d), rgb(0x45453f), rgb(0xa3a59c), rgb(0x2a2a27)
RUST, RUST_D, LEAD = rgb(0x8a5838), rgb(0x5f4030), rgb(0x9a4b36)             # 鏽、深鏽、紅丹底漆
GALV, GALV_D = rgb(0xa2a698), rgb(0x868b7e)                                   # 鍍鋅浪板：裡面、外面
WOOD, WOOD_D, WOOD_L = rgb(0x9a7d55), rgb(0x6f5639), rgb(0xb39a70)
CANVAS, CANVAS_D, CANVAS_L = rgb(0x7c7a55), rgb(0x5f5f43), rgb(0xa9a17c)
BRASS, BRASS_D, YEL = rgb(0xb8903f), rgb(0x86682f), rgb(0xc2a045)
CONC, CONC_D, MUD = rgb(0xa29c8b), rgb(0x7f7a6c), rgb(0x7a664a)
SAND = [rgb(c) for c in (0xa8976c, 0x978660, 0xb5a57c)]
RUBBER, GLASS, LAMP = rgb(0x35342f), rgb(0x7f9490), rgb(0xf3d890)

class Scene:
    """收集三角形。new(名稱)＝接下來的零件屬於哪一樣東西；at()＝把裡面建的整組移動、旋轉；one()＝裡面的零件算同一個零件編號（中間不畫線）。"""
    def __init__(self, name, seed=1):
        self.name = name; self.parts = []; self.obj = 0; self.things = []; self.xf = Matrix.Identity(4); self.gid = 1; self.fix = 0; self.rnd = random.Random(seed); self.ao = 1.0
    def new(self, name): self.things.append(name); self.obj = len(self.things); return self
    def add(self, vs, fs, cols, kind, smooth=False):
        if not self.fix: self.gid = self.gid % 62 + 1
        flip = self.xf.to_3x3().determinant() < 0
        if not isinstance(cols, list): cols = [cols] * len(vs)
        self.parts.append(([self.xf @ V(v) for v in vs], [f[::-1] for f in fs] if flip else fs, cols, kind, self.gid, smooth, self.obj))
    @contextmanager
    def at(self, x=0, y=0, z=0, yaw=0.0, pitch=0.0, roll=0.0, flip=False, size=1.0):
        """yaw 正的往 +x 轉（正面原本朝 +z）、pitch 正的低頭、roll 正的往左倒；flip＝左右鏡射"""
        was = self.xf; self.xf = was @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, 'Y') @ Matrix.Rotation(pitch, 4, 'X') @ Matrix.Rotation(roll, 4, 'Z') @ Matrix.Diagonal((-size if flip else size, size, size, 1))
        yield; self.xf = was
    @contextmanager
    def one(self):
        was = self.fix; self.gid = self.gid % 62 + 1; self.fix = 1; yield; self.fix = was
    def tone(self, c, k=.10): return mul(c, 1 + (self.rnd.random() - .5) * 2 * k)

    # ───── 基本形 ─────
    def box(m, size, at, col, rot=(0, 0, 0), kind=PAINT, taper=1.0, bottom=True):
        """方塊；rot＝繞 x、y、z 的弧度；taper＝頂面縮小的比例。每面硬邊。bottom=False 就不做底面（貼地的）"""
        x, y, z = (q / 2 for q in size); R = Euler(rot, 'XYZ').to_matrix(); c = V(at); vs = [c + R @ V((a * x * (taper if b > 0 else 1), b * y, d * z * (taper if b > 0 else 1))) for b in (-1, 1) for d in (-1, 1) for a in (-1, 1)]
        q = [[4, 6, 7, 5], [2, 3, 7, 6], [1, 0, 4, 5], [3, 1, 5, 7], [0, 2, 6, 4]] + ([[0, 1, 3, 2]] if bottom else []); m.add(vs, [t for f in q for t in ([f[0], f[1], f[2]], [f[0], f[2], f[3]])], col, kind)
    def bar(m, pts, w, h=None, col=IRON, kind=PAINT, up=(0, 1, 0), cap=True):
        """沿折線的方形斷面（角鋼、槽鋼、木條）：w＝寬、h＝高（順著 up）"""
        h = h or w; pts = [V(p) for p in pts]; vs = []; n = len(pts)
        for k, p in enumerate(pts):
            d = (pts[min(k + 1, n - 1)] - pts[max(k - 1, 0)]).normalized(); u = V(up)
            if abs(d.dot(u)) > .97: u = V((1, 0, 0)) if abs(d.x) < .9 else V((0, 0, 1))
            s = d.cross(u).normalized(); u = s.cross(d); vs += [p + s * a * w / 2 + u * b * h / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        fs = []
        for k in range(n - 1):
            for i in range(4): a, b = k * 4 + i, k * 4 + (i + 1) % 4; fs += [[a, b, b + 4], [a, b + 4, a + 4]]
        if cap: e = (n - 1) * 4; fs += [[0, 2, 1], [0, 3, 2], [e, e + 1, e + 2], [e, e + 2, e + 3]]
        m.add(vs, fs, col, kind)
    def tube(m, pts, r, col=IRON, n=6, kind=PAINT, cap=True):
        """沿折線的圓管；r 可以是一個數或每點一個"""
        pts = [V(p) for p in pts]; N = len(pts); r = [r] * N if not isinstance(r, (list, tuple)) else r; vs = []; u = None
        for k, p in enumerate(pts):
            d = (pts[min(k + 1, N - 1)] - pts[max(k - 1, 0)]).normalized()
            if u is None: u = d.cross(V((0, 1, 0)) if abs(d.y) < .9 else V((1, 0, 0))).normalized()
            else: u = (u - d * u.dot(d)).normalized()
            w = d.cross(u); vs += [p + (u * math.cos(t) + w * math.sin(t)) * r[k] for t in (i / n * math.tau for i in range(n))]
        fs = []
        for k in range(N - 1):
            for i in range(n): a, b = k * n + i, k * n + (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
        if cap:
            e = (N - 1) * n
            for i in range(1, n - 1): fs += [[0, i + 1, i], [e, e + i, e + i + 1]]
        m.add(vs, fs, col, kind, smooth=n > 5)
    def spin(m, at, axis, prof, col, n=14, kind=PAINT, arc=None, smooth=True):
        """旋轉體：prof＝[(沿軸多遠, 半徑)…]；col 可以是每一段一個顏色的串列。arc＝(起, 迄) 弧度就只做一段"""
        a = V(axis).normalized(); u = a.cross(V((0, 1, 0)) if abs(a.y) < .9 else V((0, 0, 1))).normalized(); w = a.cross(u); at = V(at); full = arc is None; a0, a1 = arc or (0, math.tau); cnt = n if full else n + 1
        if isinstance(col, list): col = col + [col[-1]] * (len(prof) - len(col))
        ring = lambda t, r: [at + a * t + (u * math.cos(q) + w * math.sin(q)) * r for q in (a0 + (a1 - a0) * i / n for i in range(cnt))]
        with m.one():
            segs = [(k, k + 1) for k in range(len(prof) - 1)]; run = []
            def flush(run):
                if not run: return
                vs = []; fs = []; cs = []
                for k in run: vs += ring(*prof[k])
                for q in range(len(run) - 1):
                    for i in range(n): x, y = q * cnt + i, q * cnt + (i + 1) % cnt; fs += [[x, y, y + cnt], [x, y + cnt, x + cnt]]
                fs = [f for f in fs if len({tuple(round(c, 5) for c in vs[i]) for i in f}) == 3]
                m.add(vs, fs, col[run[0]] if isinstance(col, list) else col, kind, smooth)
            for a_, b_ in segs:      # 折角超過 35 度、或換顏色的地方斷開，邊才會硬
                if run:
                    p, q, r = prof[run[-2]], prof[run[-1]], prof[b_]; d1, d2 = V((q[0] - p[0], q[1] - p[1])), V((r[0] - q[0], r[1] - q[1])); sharp = d1.length < 1e-6 or d2.length < 1e-6 or d1.angle(d2) > .6
                    if sharp or (isinstance(col, list) and col[run[0]] != col[a_]): flush(run); run = [a_]
                else: run = [a_]
                run.append(b_)
            flush(run)
    def disc(m, at, axis, r, col, n=12, kind=PAINT, t=.02): m.spin(at, axis, [(0, r), (t, r), (t, 0)], col, n, kind)
    def sheet(m, grid, col, kind=CV, t=.02, both=True, smooth=True):
        """一片薄的東西（布、鐵皮）：grid[i][j]＝點；兩面都做，中間隔 t。col 可以是 f(i, j)。正面＝i 方向 × j 方向"""
        ni, nj = len(grid), len(grid[0]); P = [[V(p) for p in r] for r in grid]; vs = []; cs = []
        for i in range(ni):
            for j in range(nj): vs.append(P[i][j]); cs.append(col(i, j) if callable(col) else col)
        fs = []
        for i in range(ni - 1):
            for j in range(nj - 1): a, b, c, d = i * nj + j, (i + 1) * nj + j, (i + 1) * nj + j + 1, i * nj + j + 1; fs += [[a, b, c], [a, c, d]]
        with m.one():
            m.add(vs, fs, cs, kind, smooth)
            if both:
                nm = [V((0, 0, 0)) for _ in vs]
                for f in fs:
                    n = (vs[f[1]] - vs[f[0]]).cross(vs[f[2]] - vs[f[0]])
                    for i in f: nm[i] += n
                back = [v - n.normalized() * t if n.length > 1e-9 else v for v, n in zip(vs, nm)]; m.add(back, [f[::-1] for f in fs], [mul(c, .9) for c in cs], kind, smooth)
    def hull(m, outline, y0, y1, col, kind=PAINT, top=None, axis='y', smooth=False):
        """平面外形拉成柱體。axis='y'：outline 是 (x, z)；'x'：outline 是 (z, y)、從 x=y0 拉到 y1；'z'：outline 是 (x, y)"""
        P = {'y': lambda a, b, h: (a, h, b), 'x': lambda a, b, h: (h, b, a), 'z': lambda a, b, h: (a, b, h)}[axis]; n = len(outline); area = sum(outline[i][0] * outline[(i + 1) % n][1] - outline[(i + 1) % n][0] * outline[i][1] for i in range(n)); o = outline if (area < 0) == (axis != 'z') else outline[::-1]
        from mathutils.geometry import tessellate_polygon
        vs = [P(a, b, y0) for a, b in o] + [P(a, b, y1) for a, b in (top if top and o is outline else top[::-1] if top else o)]; side = []
        for i in range(n): j = (i + 1) % n; side += [[i, j, j + n], [i, j + n, i + n]]
        tri = [list(t) for t in tessellate_polygon([[V((a, b, 0)) for a, b in o]])]; nrm = sum(((V(vs[t[1] + n]) - V(vs[t[0] + n])).cross(V(vs[t[2] + n]) - V(vs[t[0] + n])) for t in tri), V((0, 0, 0))); d = V(P(0, 0, 1)) * (1 if y1 > y0 else -1)
        up = tri if nrm.dot(d) > 0 else [t[::-1] for t in tri]; s0 = (V(vs[side[0][1]]) - V(vs[side[0][0]])).cross(V(vs[side[0][2]]) - V(vs[side[0][0]])); mid = sum((V(v) for v in vs), V((0, 0, 0))) / len(vs)
        fs = side + [[i + n for i in t] for t in up] + [t[::-1] for t in up]
        vol = sum(V(vs[f[0]]).dot(V(vs[f[1]]).cross(V(vs[f[2]]))) for f in fs)
        if vol < 0: fs = [f[::-1] for f in side] + [[i + n for i in t] for t in up] + [t[::-1] for t in up]
        with m.one(): m.add(vs, fs, col, kind, smooth)

    # ───── 常用的小東西 ─────
    def rope(m, a, b, sag=0.0, r=.018, col=rgb(0x5a5546), n=3, seg=5):
        a, b = V(a), V(b); k = seg if sag else 1; m.tube([a.lerp(b, i / k) - V((0, sag * 4 * (i / k) * (1 - i / k), 0)) for i in range(k + 1)], r, col, n, RAW, cap=False)
    def lattice(m, a, b, side, w, col, t=.06, bays=6, web=.04, kind=PAINT, chords=2, depth=(0, 0, 0)):
        """桁架：從 a 到 b 的兩根弦桿（side＝另一根在哪個方向、隔 w 公尺）加斜撐"""
        a, b, s = V(a), V(b), V(side).normalized() * w; m.bar([a, b], t, t, col, kind, up=side); m.bar([a + s, b + s], t, t, col, kind, up=side)
        for i in range(bays): p = a.lerp(b, i / bays) + (s if i % 2 else s * 0); q = a.lerp(b, (i + 1) / bays) + (s * 0 if i % 2 else s); m.bar([p, q], web, web, mul(col, .9), kind, cap=False)
    def wheel(m, at, r, w, side=1, hub=OD, dual=False, n=16, tread=True, holes=True):
        """充氣輪胎：胎面有人字紋塊，輪圈凹進去、有輪轂與螺帽。軸朝 x；side＝外側朝哪邊"""
        rim = r * .56; W = w * (2.15 if dual else 1); x, y, z = at
        for k in range(2 if dual else 1):
            o = x + side * (W / 2 - w / 2 - k * w * 1.15); m.spin((o - side * w / 2, y, z), (side, 0, 0), [(w * .10, rim), (.0, rim * 1.12), (w * .02, r * .86), (w * .16, r * .97), (w * .84, r * .97), (w * .98, r * .86), (w, rim * 1.12), (w * .90, rim), (w * .1, rim)], RUBBER, n, RAW)
            if tread:
                with m.one():
                    for i in range(n): a = (i + .5) / n * math.tau; m.box((w * .84, .030, r * .17), (o, y + math.cos(a) * r * .985, z + math.sin(a) * r * .985), mul(RUBBER, 1.25), rot=(a, 0, 0), kind=RAW, bottom=False)
        o = x + side * W / 2; m.spin((o - side * w * .1, y, z), (-side, 0, 0), [(-.0, rim), (.0, rim * .96), (w * .28, rim * .84), (w * .34, rim * .46), (w * .12, rim * .40), (w * .02, rim * .30), (-w * .06, rim * .26), (-w * .06, 0)], [mul(hub, .8), hub, mul(hub, .8), hub, hub, mul(hub, .85), hub], 12)
        if holes:
            for i in range(6): a = i / 6 * math.tau; m.box((.03, r * .10, r * .10), (o - side * w * .40, y + math.cos(a) * rim * .66, z + math.sin(a) * rim * .66), BLK, rot=(a, 0, 0), kind=RAW)
        m.spin((o - side * W * .7, y, z), (-side, 0, 0), [(0, rim * .8), (.01, 0)], BLK, 8, RAW)
    def drum(m, at, col, lie=None, r=.292, h=.88, n=12):
        """55 加侖油桶：直徑 58、高 88 公分，兩道滾箍、上緣捲邊、兩個注油口。lie＝躺著時桶身朝哪個方位（弧度）"""
        x, y, z = at; a = (0, 1, 0) if lie is None else (math.sin(lie), 0, math.cos(lie)); o = V(at) if lie is None else V((x, y + r, z)) - V(a) * h / 2; c = m.tone(col, .12); lo = mul(c, .84); R = r
        m.spin(o, a, [(0, 0), (0, R), (.03, R), (.03, R * .965), (h * .33, R * .965), (h * .345, R * 1.0), (h * .365, R * .965), (h * .65, R * .965), (h * .665, R), (h * .685, R * .965), (h - .03, R * .965), (h - .03, R), (h, R), (h, R * .93), (h - .02, R * .92), (h - .02, 0)], [lo, lo, lo, c, c, c, c, c, c, c, lo, lo, lo, lo, mul(c, 1.08)], n)
        if lie is None: m.disc((x + R * .55, y + h - .02, z + .05), (0, 1, 0), .045, IRON_D, 6, STL, .025)
    def jerry(m, at, yaw=0, col=OD):
        """油桶（Jerrycan）：47×34.5×16.5 公分，三根提把、側面凹壓的 X 紋、斜口"""
        c = m.tone(col, .14)
        with m.at(*at, yaw=yaw):
            m.hull([(-.172, 0), (.172, 0), (.172, .36), (.10, .44), (-.172, .44)], -.066, .066, c, axis='z'); m.hull([(-.13, .05), (.13, .05), (.13, .33), (-.13, .33)], -.083, .083, mul(c, .86), axis='z')
            for z in (-.05, 0, .05): m.bar([(-.11, .43, z), (-.09, .475, z), (.04, .475, z), (.06, .43, z)], .022, .02, mul(c, 1.1), cap=False)
            m.box((.06, .05, .07), (.125, .43, 0), mul(c, .8), rot=(0, 0, -.8))
    def crate(m, at, size, col=WOOD, yaw=0, slats=True, mark=None):
        """木箱：框條、板縫、繩把。at＝底面中心"""
        w, h, d = size; c = m.tone(col, .10)
        with m.at(*at, yaw=yaw):
            m.box((w - .03, h - .01, d - .03), (0, h / 2, 0), c, kind=WD)
            if slats:
                t = min(.05, h * .22); e = mul(c, 1.16)
                with m.one():
                    for s in (-1, 1):
                        for u in (-1, 1): m.box((w, t, .03), (0, h / 2 + u * (h - t) / 2, s * (d / 2 - .012)), e, kind=WD)
                        for u in (-1, 1): m.box((.03, h, t * 1.2), (s * (w / 2 - .012), h / 2, u * (d / 2 - t * .6)), e, kind=WD); m.box((t * 1.2, h, .034), (u * (w / 2 - t * .6), h / 2, s * (d / 2 - .012)), e, kind=WD)
                m.box((w * .72, .012, d * .8), (0, h, 0), mul(c, 1.08), kind=WD)
            if mark: m.box((w * .34, h * .34, .01), (-w * .12, h * .5, d / 2 + .004), mark, kind=RAW); m.box((w * .18, h * .14, .01), (w * .24, h * .55, d / 2 + .004), mul(mark, .9), kind=RAW)
    def bag(m, at, yaw=0, size=1.0):
        """沙包：75×35×17 公分，鼓起來、兩頭收，壓得扁扁的"""
        L, W, H = .36 * size, .18 * size, .095 * size; c = m.tone(SAND[m.rnd.randrange(3)], .08); vs = []; cs = []
        for i, (t, k) in enumerate(((-1, .55), (-.62, 1), (.62, 1), (1, .55))):
            for a, b in ((-.72, -1), (.72, -1), (1, .05), (.6, .96), (-.6, .96), (-1, .05)): vs.append((t * L, H + b * H * (k if b > 0 else 1) * 1.0, a * W * k)); cs.append(mul(c, 1.06 if b > .5 else .82 if b < 0 else 1))
        fs = []
        for k in range(3):
            for i in range(6): a, b = k * 6 + i, k * 6 + (i + 1) % 6; fs += [[a, b + 6, b], [a, a + 6, b + 6]]
        for i in range(1, 5): fs += [[0, i, i + 1], [18, 18 + i + 1, 18 + i]]
        with m.at(*at, yaw=yaw): m.add(vs, fs, cs, CV, True)
    def sandbags(m, pts, rows=5, thick=2):
        """沙包胸牆：交錯疊，越上面越窄；順著折線走。一包長 72 公分"""
        pts = [V((p[0], 0, p[1])) for p in pts]; step = .70
        for r in range(rows):
            for s in range(thick if r < rows - 2 else 1):
                for a, b in zip(pts, pts[1:]):
                    d = b - a; L = d.length; d.normalize(); side = V((d.z, 0, -d.x)); n = max(1, round(L / step)); off = .5 if (r + s) % 2 else 0
                    for i in range(n + (0 if off else 1)):
                        t = min(L, (i + off) * L / n); p = a + d * t + side * ((s - (thick - 1) / 2) * .34 * (1 if r < rows - 2 else 0)); m.bag((p.x, r * .165, p.z), math.atan2(-d.z, d.x) + (m.rnd.random() - .5) * .16)
    def net(m, f, nu, nv, cell=1.0, fill=.62, drop=.10):
        """偽裝網：f(u, v) 是網面的位置（0～1）。編進去的布條是一塊一塊、顏色三種、有洞，邊緣破碎；中間有繩格"""
        pal = [rgb(c) for c in (0x6a7344, 0x7e7c4c, 0x5a6239, 0x8d7f55)]; off = m.rnd.random() * 90; rnd = m.rnd
        vs, fs, cs = [], [], []
        for i in range(nu):
            for j in range(nv):
                q = noise.noise(V((i * .42 + off, j * .42, 2))) * .5 + .5; edge = min(i, nu - 1 - i, j, nv - 1 - j)
                if rnd.random() > fill + (q - .5) * .7 - (.25 if edge == 0 else 0): continue
                c = mul(pal[int((noise.noise(V((i * .16 + off, j * .16, 7))) * .5 + .5) * 3.99) % 4], .88 + rnd.random() * .26); a = rnd.random() * .5; k = len(vs)
                p = [V(f((i + x + (rnd.random() - .5) * .5) / nu, (j + y + (rnd.random() - .5) * .5) / nv)) + V((0, -rnd.random() * drop, 0)) for x, y in ((-.1, a * .2), (.5 - a * .4, -.1), (1.1, .5), (.5, 1.1), (0, .8))]; vs += p; cs += [c] * 3 + [mul(c, .88)] * 2
                fs += [[k, k + 1, k + 2], [k, k + 2, k + 3], [k, k + 3, k + 4]]
        with m.one():
            m.add(vs, fs, cs, CV); m.add([v - V((0, .012, 0)) for v in vs], [q[::-1] for q in fs], [mul(c, .7) for c in cs], CV)
            for i in range(0, nu + 1, 4): m.tube([f(i / nu, j / 8) for j in range(9)], .014, mul(pal[2], .7), 3, RAW, cap=False)
            for j in range(0, nv + 1, 4): m.tube([f(i / 8, j / nv) for i in range(9)], .014, mul(pal[2], .7), 3, RAW, cap=False)
    def tuft(m, at, h=.35, col=rgb(0x77803f)):
        x, y, z = at; rnd = m.rnd; vs, fs, cs = [], [], []
        for i in range(4):
            a = rnd.random() * 6.3; s, c = math.sin(a), math.cos(a); k = len(vs); w = h * .22; L = h * (.7 + rnd.random() * .6); t = mul(col, .8 + rnd.random() * .5); vs += [(x - c * w, y, z + s * w), (x + c * w, y, z - s * w), (x + s * h * .4, y + L, z + c * h * .4)]; cs += [mul(t, .7)] * 2 + [t]; fs += [[k, k + 1, k + 2], [k, k + 2, k + 1]]
        with m.one(): m.add(vs, fs, cs, RAW)

    # ───── 算法線與環境遮蔽、匯出 ─────
    def faces(m): return sum(len(p[1]) for p in m.parts)
    def build(m, around=(), rays=16, reach=1.6, floor=True):
        """回傳 (位置, 法線, 資訊, 顏色, 索引)。位置、法線、顏色相同的頂點合併；環境遮蔽每個位置＋法線只算一次"""
        allv, allf = [], []
        for p in [*m.parts, *around]: n0 = len(allv); allv += p[0]; allf += [[n0 + i for i in f] for f in p[1]]
        if floor: n0 = len(allv); allv += [V((-400, 0, -400)), V((-400, 0, 400)), V((400, 0, 400)), V((400, 0, -400))]; allf += [[n0, n0 + 1, n0 + 2], [n0, n0 + 2, n0 + 3]]
        tree = BVHTree.FromPolygons(allv, allf); dirs = []
        for i in range(rays): z = 1 - (i + .5) / rays; r = math.sqrt(1 - z * z); a = i * 2.39996; dirs.append(V((r * math.cos(a), r * math.sin(a), z)))
        tot = sum(d.z + .2 for d in dirs); memo = {}; up = V((0, 0, 1)); P, N, I, C, F = [], [], [], [], []
        def shade(v, n):
            key = (round(v.x, 2), round(v.y, 2), round(v.z, 2), round(n.x, 1), round(n.y, 1), round(n.z, 1)); a = memo.get(key)
            if a is None:
                q = up.rotation_difference(n); hit = 0.; o = v + n * .03
                for d in dirs:
                    h = tree.ray_cast(o, q @ d, reach)
                    if h[0] is not None: hit += (1 - h[3] / reach) ** .7 * (d.z + .2)
                a = memo[key] = max(0., 1 - hit / tot * 1.1)
            return a
        for vs, fs, cols, kind, gid, smooth, obj in m.parts:
            fn = [(vs[f[1]] - vs[f[0]]).cross(vs[f[2]] - vs[f[0]]) for f in fs]; own = {}
            def vert(i, n):
                c = cols[i]; key = (i, round(n.x, 3), round(n.y, 3), round(n.z, 3)); k = own.get(key)
                if k is None: k = own[key] = len(P); v = vs[i]; P.append(v[:]); N.append(n[:]); I.append((15 + obj, gid, kind, round(255 * (1. if kind == GLOW else shade(v, n))))); ao = I[-1][3] / 255; C.append((*mul(c, 1. if kind == GLOW else .42 + .58 * ao), 1.))      # 直接存顏色的頂點，著色器不再乘環境遮蔽，所以先乘好
                return k
            if smooth:
                vn = [V((0, 0, 0)) for _ in vs]
                for f, n in zip(fs, fn):
                    for i in f: vn[i] += n
                vn = [n.normalized() if n.length > 1e-10 else V((0, 1, 0)) for n in vn]
            for f, n in zip(fs, fn):
                if n.length < 1e-10: continue
                n = n.normalized(); F += [vert(i, vn[i] if smooth else n) for i in (f[0], f[2], f[1])]      # Godot 的正面是順時針
        return P, N, I, C, F

def pack(b):
    P, N, I, C, F = b; return struct.pack('<II', len(P), len(F)) + np.array(P, '<f4').tobytes() + np.array(N, '<f4').tobytes() + np.array(I, 'u1').tobytes() + np.array(C, '<f4').tobytes() + np.array(F, '<i4').tobytes()
