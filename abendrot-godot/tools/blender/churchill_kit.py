# 邱吉爾戰車的建模工具（churchill.py 用）：照角度決定要不要平滑的零件、有倒角的板子、螺栓、焊道、旋轉體、彎管、挖洞。
# 座標照遊戲：x 左右（+x 左舷）、y 向上、z 往車頭。
import contextlib
from boats import *

def rad(d): return math.radians(d)
def tone(c, k): return mul(c, 1 + k)

class Part(Model):
    """一個可以打掉的部位。tie(名稱)＝裡面加的零件共用一個編號：編號不同的零件之間會描深色線，
    細碎的小東西跟著它所屬的大零件走，遠看才不會糊成一團黑。編號只有 6 位元，整台車共用一張表"""
    IDS = {}
    def __init__(self, name, lite=False):          # lite＝殘骸用的簡化版：螺栓不做、小倒角不做、圓的東西少切幾角
        super().__init__(name); self.tag = 'hull'; self.lite = lite
    @contextlib.contextmanager
    def tie(self, tag):
        was, self.tag = self.tag, tag
        try: yield
        finally: self.tag = was
    def add(self, verts, faces, cols, kind, smooth=True):
        super().add(verts, faces, cols, kind, smooth); g = Part.IDS.setdefault(self.tag, 4 + len(Part.IDS)); assert g < 64, '編號用完了'
        self.parts[-1] = self.parts[-1][:4] + (g,) + self.parts[-1][5:]

class F:
    """貼在某個面上的座標：a、b 沿著面、h 往外。f(a, b, h) → 遊戲座標"""
    def __init__(self, o, a, b, h): self.o, self.a, self.b, self.h = V(o), V(a), V(b), V(h)
    def __call__(self, a, b, h=0.): return tuple(self.o + self.a * a + self.b * b + self.h * h)
    def at(self, a, b, h=0.): return F(self(a, b, h), self.a, self.b, self.h)
    def spin(self, t): c, s = math.cos(t), math.sin(t); return F(self.o, self.a * c + self.b * s, self.b * c - self.a * s, self.h)
    def tip(self, t):
        """繞 a 軸傾斜：b 往 h 的方向抬"""
        c, s = math.cos(t), math.sin(t); return F(self.o, self.a, self.b * c + self.h * s, self.h * c - self.b * s)
def TOP(x=0., y=0., z=0.): return F((x, y, z), (1, 0, 0), (0, 0, 1), (0, 1, 0))          # a 往左舷、b 往車頭
def SIDE(sd, x, y=0., z=0.): return F((sd * x, y, z), (0, 0, 1), (0, 1, 0), (sd, 0, 0))  # a 往車頭、b 往上
def FRONT(z, x=0., y=0.): return F((x, y, z), (1, 0, 0), (0, 1, 0), (0, 0, 1))
def BACK(z, x=0., y=0.): return F((x, y, z), (1, 0, 0), (0, 1, 0), (0, 0, -1))
def rect(a0, a1, b0, b1): return [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]
def disc(r, n, at=(0, 0), k=1.): return [(at[0] + r * math.cos((i + .5) / n * math.tau), at[1] + r * k * math.sin((i + .5) / n * math.tau)) for i in range(n)]

def finish(m, b, col, kind, sm):
    """把 bmesh 收進模型：夾角小於 sm 度的面平滑相接，其他是硬邊。col＝一個顏色、每個頂點一個、或 f(位置, 法線)"""
    b.normal_update(); lim = math.cos(rad(sm)); vs = []; cs = []; idx = {}
    for v in b.verts:
        fl = [f for f in v.link_faces]; up = {f.index: f.index for f in fl}
        def root(i):
            while up[i] != i: i = up[i]
            return i
        for e in v.link_edges:
            if len(e.link_faces) == 2 and e.link_faces[0].normal.dot(e.link_faces[1].normal) > lim: up[root(e.link_faces[0].index)] = root(e.link_faces[1].index)
        made = {}
        for f in fl:
            r = root(f.index)
            if r not in made:
                made[r] = len(vs); vs.append(v.co.copy()); p = (v.co.x, v.co.z, -v.co.y)
                cs.append(col(p, (f.normal.x, f.normal.z, -f.normal.y)) if callable(col) else col[v.index] if isinstance(col, list) else col)
            idx[(f.index, v.index)] = made[r]
    m.add(vs, [[idx[(f.index, v.index)] for v in f.verts] for f in b.faces if f.calc_area() > 1e-9], cs, kind); b.free()

def put(m, vs, fs, col, kind=PLAIN, sm=32):
    """封閉的零件：面自動轉成朝外"""
    b = bmesh.new(); q = [b.verts.new(G(*v)) for v in vs]
    for f in fs: b.faces.new([q[i] for i in f])
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.triangulate(b, faces=b.faces[:])
    if b.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(b, faces=b.faces[:])
    b.verts.index_update(); b.faces.index_update(); finish(m, b, col, kind, sm)

def rings(m, R, col, kind=PLAIN, sm=32, loop=False):
    """一圈一圈接起來；loop＝頭尾相接（空心的環），不然頭尾封口。col 可以每一圈一個"""
    n = len(R[0]); k = len(R)
    if isinstance(col, list): col = [c for c in col for _ in range(n)]
    fs = [[i * n + j, i * n + (j + 1) % n, (i + 1) % k * n + (j + 1) % n, (i + 1) % k * n + j] for i in range(k if loop else k - 1) for j in range(n)]
    put(m, [p for r in R for p in r], fs + ([] if loop else [list(range(n)), [(k - 1) * n + j for j in range(n)]]), col, kind, sm)

def inset(pts, d):
    """平面多邊形往內縮 d（轉角照斜接）"""
    n = len(pts); s = 1 if sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n)) > 0 else -1; out = []
    for i in range(n):
        (x0, y0), (x1, y1), (x2, y2) = pts[i - 1], pts[i], pts[(i + 1) % n]; l1 = math.hypot(x1 - x0, y1 - y0) or 1; l2 = math.hypot(x2 - x1, y2 - y1) or 1
        n1 = (-(y1 - y0) / l1 * s, (x1 - x0) / l1 * s); n2 = (-(y2 - y1) / l2 * s, (x2 - x1) / l2 * s); k = max(.35, 1 + n1[0] * n2[0] + n1[1] * n2[1])
        out.append((x1 + (n1[0] + n2[0]) * d / k, y1 + (n1[1] + n2[1]) * d / k))
    return out

def slab(m, f, pts, h0, h1, col, kind=PLAIN, bev=.012, sm=20):
    """面上的一塊板：輪廓 pts、從 h0 到 h1，外緣倒角（倒角會接到光，才看得出是一片一片的板子）。不到 9 公釐的倒角在畫面上看不出來，直接省掉"""
    if bev < (.014 if m.lite else .009): bev = 0
    R = [[f(a, b, h0) for a, b in pts], [f(a, b, h1 - bev) for a, b in pts]] + ([[f(a, b, h1) for a, b in inset(pts, bev)]] if bev else [])
    rings(m, R, col, kind, sm)

def sheet(m, f, a0, a1, b0, b1, h0, h1, na, nb, col, kind=PLAIN, bev=.014, sm=20, bs=None):
    """大塊的裝甲板：表面切成格子，顏色才能一格一格漸層（泥巴、褪色）。bs＝每一列在哪個高度"""
    B = bs or [b0 + (b1 - b0) * j / nb for j in range(nb + 1)]; nb = len(B) - 1; A = [a0 + (a1 - a0) * i / na for i in range(na + 1)]
    rim = [(i, 0) for i in range(na)] + [(na, j) for j in range(nb)] + [(i, nb) for i in range(na, 0, -1)] + [(0, j) for j in range(nb, 0, -1)]
    q = lambda i, j: (min(max(A[i], a0 + bev), a1 - bev), min(max(B[j], b0 + bev), b1 - bev))
    vs = [f(A[i], B[j], h) for h in (h0, h1 - bev) for i, j in rim] + [f(*q(i, j), h1) for i in range(na + 1) for j in range(nb + 1)]; k = len(rim); T = lambda i, j: 2 * k + i * (nb + 1) + j
    fs = [list(range(k))] + [[x, (x + 1) % k, k + (x + 1) % k, k + x] for x in range(k)] + [[k + x, k + (x + 1) % k, T(*rim[(x + 1) % k]), T(*rim[x])] for x in range(k)]
    put(m, vs, fs + [[T(i, j), T(i + 1, j), T(i + 1, j + 1), T(i, j + 1)] for i in range(na) for j in range(nb)], col, kind, sm)

def brick(m, f, size, at, col, kind=PLAIN, bev=.01, sm=20):
    """擺在面上的方塊：size＝(a, b, 高)，at＝(中心 a, 中心 b, 底 h)"""
    slab(m, f, rect(at[0] - size[0] / 2, at[0] + size[0] / 2, at[1] - size[1] / 2, at[1] + size[1] / 2), at[2], at[2] + size[2], col, kind, bev, sm)

def frame(d):
    d = V(d).normalized(); u = d.cross(V((0, 1, 0)) if abs(d.y) < .9 else V((0, 0, 1))).normalized(); return d, u, d.cross(u)

def turn(m, o, d, rows, col, kind=PLAIN, n=10, sm=40, loop=False, k=1.):
    """旋轉體：從 o 往 d 的方向，rows＝[(沿軸幾公尺, 半徑)…]，往回折就是空心的管口；loop＝中間有洞的環；k＝壓扁"""
    n = max(5, round(n * .72)) if m.lite else n; d, u, w = frame(d); o = V(o); rings(m, [[tuple(o + d * t + (u * math.cos((j + .5) / n * math.tau) + w * k * math.sin((j + .5) / n * math.tau)) * max(r, .0005)) for j in range(n)] for t, r in rows], col, kind, sm, loop)

def pipe(m, pts, r, col, kind=STL, n=6, sm=60):
    """彎管、把手、鋼索、電線。r 可以每一點一個"""
    P = [V(p) for p in pts]; R = []; u = was = None
    for i, p in enumerate(P):
        d = ((P[i] - P[i - 1]).normalized() if i else V((0, 0, 0))) + ((P[i + 1] - P[i]).normalized() if i < len(P) - 1 else V((0, 0, 0))); d.normalize()
        u = frame(d)[1] if u is None else was.rotation_difference(d) @ u; was = d; w = d.cross(u); q = r[i] if isinstance(r, (list, tuple)) else r
        R.append([tuple(p + (u * math.cos((j + .5) / n * math.tau) + w * math.sin((j + .5) / n * math.tau)) * q) for j in range(n)])
    rings(m, R, col, kind, sm)

def many(m, solids, col, kind=PLAIN, sm=32):
    """很多互不相碰的小東西合成一個零件：solids＝[(頂點, 面)…]，每一個自己是封閉的"""
    vs = []; fs = []; cs = []
    for k, (v, f) in enumerate(solids): n = len(vs); vs += v; fs += [[n + i for i in g] for g in f]; cs += [col[k % len(col)] if isinstance(col, list) else col] * len(v)
    if vs: put(m, vs, fs, cs, kind, sm)

def stud(f, a, b, h, r, t, n=6, top=.8, tilt=0.):
    P = [f(a + q * math.cos(tilt + i / n * math.tau), b + q * math.sin(tilt + i / n * math.tau), z) for z, q in ((h, r), (h + t, r * top)) for i in range(n)]
    return P, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n)), list(range(n, 2 * n))]

def bolts(m, f, spots, h=0., r=.017, t=.014, col=None, big=False):
    """一排螺栓頭。小的做成四面的尖錐（遠近都看不出差別，面數少一半以上），big＝看得到平頂的大螺栓"""
    if m.lite: return
    if big: return many(m, [stud(f, a, b, h - .004, r, t + .004, 5, .85, .3) for a, b in spots], col, PLAIN)
    many(m, [([f(a + r * 1.15 * math.cos(i * math.pi / 2 + .5), b + r * 1.15 * math.sin(i * math.pi / 2 + .5), h - .004) for i in range(4)] + [f(a, b, h + t * 1.25)], [[0, 1, 2, 3]] + [[i, (i + 1) % 4, 4] for i in range(4)]) for a, b in spots], col, PLAIN)

def bead(m, f, pts, h=0., w=.013, t=.012, col=None, shut=False):
    """焊道：沿折線微微凸起的一條，高低有點起伏"""
    if m.lite: return
    n = len(pts); R = []; rnd = random.Random(n * 7 + int(abs(pts[0][0]) * 100))
    for i, (a, b) in enumerate(pts):
        p = pts[i - 1] if i or shut else pts[i]; q = pts[(i + 1) % n] if i < n - 1 or shut else pts[i]; d = math.hypot(q[0] - p[0], q[1] - p[1]) or 1; u = (-(q[1] - p[1]) / d, (q[0] - p[0]) / d); s = w * rnd.uniform(.8, 1.2)
        R.append([f(a + u[0] * s, b + u[1] * s, h - .004), f(a, b, h + t * rnd.uniform(.75, 1.2)), f(a - u[0] * s, b - u[1] * s, h - .004)])
    rings(m, R, col, PLAIN, 15, shut)

def seam(a, b, n):
    """兩點之間切成 n 段（給焊道用）"""
    return [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1)]

def grip(m, f, a, b, L, h=.05, r=.009, col=None, kind=STL):
    """彎成ㄇ字形的把手，沿 a 方向"""
    if m.lite: return
    pipe(m, [f(a - L / 2, b, -.004), f(a - L / 2 + .008, b, h), f(a + L / 2 - .008, b, h), f(a + L / 2, b, -.004)], r, col, kind, 4)

def hinge(m, f, a, b, L, r=.016, col=None, along='a', leaf=.05):
    """鉸鏈：一根軸加兩片葉"""
    g = f if along == 'a' else f.spin(math.pi / 2); a, b = (a, b) if along == 'a' else (b, -a)
    slab(m, g, rect(a - L / 2, a + L / 2, b - leaf, b + leaf), -.002, r * .55, col, PLAIN, .004); d = V(g(1, 0)) - V(g(0, 0)); turn(m, g(a - L / 2 - .004, b, r * .6), tuple(d), [(0, r), (L + .008, r)], tone(col, -.12), PLAIN, 6)

def solid_of(make):
    """單獨做一個封閉零件，拿來挖洞或被挖"""
    q = Part('q'); make(q); return q.parts[0]

def carve(m, body, holes, col, kind=PLAIN, sm=32):
    """body 挖掉 holes。col(位置, 法線, 是不是洞壁) → 顏色"""
    def ob(part):
        me = bpy.data.meshes.new('t'); me.from_pydata([tuple(v) for v in part[0]], [], part[1]); b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=1e-5); b.to_mesh(me); b.free()
        o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o); return o
    base = ob(body); trees = [BVHTree.FromPolygons(h[0], h[1]) for h in holes]
    for h in holes: t = base.modifiers.new('b', 'BOOLEAN'); t.operation = 'DIFFERENCE'; t.solver = 'EXACT'; t.object = ob(h)
    me = bpy.data.meshes.new_from_object(base.evaluated_get(bpy.context.evaluated_depsgraph_get())); b = bmesh.new(); b.from_mesh(me)
    bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=1e-4); bmesh.ops.dissolve_limit(b, angle_limit=.01, verts=b.verts[:], edges=b.edges[:]); bmesh.ops.triangulate(b, faces=b.faces[:]); b.normal_update()
    b.verts.index_update(); b.faces.index_update(); deep = {f.index: any(t.find_nearest(f.calc_center_median())[3] < 1e-3 for t in trees) for f in b.faces}
    # 洞壁和外面分成兩種顏色：照面分，頂點不共用
    groups = {}
    for f in b.faces: groups.setdefault(deep[f.index], []).append(f)
    edges = [e for e in b.edges if len(e.link_faces) == 2 and deep[e.link_faces[0].index] != deep[e.link_faces[1].index]]
    if edges: bmesh.ops.split_edges(b, edges=edges)
    b.verts.index_update(); b.faces.index_update(); tag = {}
    for f in b.faces:
        for v in f.verts: tag[v.index] = any(t.find_nearest(f.calc_center_median())[3] < 1e-3 for t in trees)
    b.normal_update(); lim = [col((v.co.x, v.co.z, -v.co.y), (v.normal.x, v.normal.z, -v.normal.y), tag.get(v.index, False)) for v in b.verts]
    finish(m, b, lim, kind, sm)
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)

def lay(dst, src, at=(0, 0, 0), yaw=0., pitch=0., roll=0., col=None, kind=None):
    """把另一個模型的零件轉個角度、搬到指定位置放進來。yaw 繞 y、pitch 繞 x（正＝車頭往下）、roll 繞 z；col 是改顏色的函式。編號照原來的"""
    M = Matrix.Translation(G(*at)) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(pitch, 4, 'X') @ Matrix.Rotation(-roll, 4, 'Y')
    for v, f, c, k, g, s in src.parts:
        dst.add([M @ p for p in v], f, [col(q) for q in c] if col else c, k if kind is None else kind(k), s); dst.parts[-1] = dst.parts[-1][:4] + (g,) + dst.parts[-1][5:]
