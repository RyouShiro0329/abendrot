# 海岸工事共用的建模工具：battery.py（海岸砲台與觀測所的配套建築）用。只有函式，單獨執行不會產生東西。
# 方向和 gunsite.py 一樣：正面（門）朝 Blender 的 +y（Godot 的 -z）。高度 0＝門前交通壕的壕底；原本的地面在 GROUND。
# 混凝土是整塊的：先照平面圖把外形拉高、頂上的稜角磨圓，再把門洞、階梯、射口挖掉，最後照模板的接縫切成一格一格（每格顏色差一點點，看得出是分次澆的）。
import math, os, random, sys
from contextlib import contextmanager
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import geometry
from kit import *

GROUND = 1.6                       # 壕底到原本地面的高度（標準圖的壕深約 1.8，遊戲裡稍淺，座機走得下去也走得上來）
CON = [rgb(c) for c in (0x9a9484, 0x8a8575, 0xaaa392)]; CON_D = rgb(0x6f6a5d); INSIDE = rgb(0x5d594f); DARK = rgb(0x2b2a27)
GREEN = rgb(0x59624c); GREEN_D = rgb(0x454e3e); STEEL = rgb(0x5a5a55); STEEL_D = rgb(0x3d3e3a); RUST = rgb(0x7a4f38)
GREY = rgb(0x6c7f86); GREY_D = rgb(0x4a5a62); EYE = rgb(0xd8402f); YEL = rgb(0xb0924a); GLASS = rgb(0xd8d9c0)      # GREY 是 AI 接管後加裝的
WOOD = rgb(0x7d6547); WOOD_D = rgb(0x5f4b36); SAND = [rgb(c) for c in (0xa8976c, 0x978660, 0xb5a57c)]; TARP = rgb(0x6d6e50)
TURF = [rgb(c) for c in (0x6f7f42, 0x5f7039, 0x808a4c)]; EARTH = rgb(0x7d694b); DRY = rgb(0x9a9358); WICKER = rgb(0x9b7f4e)
SHELL = rgb(0x59604a); BAND = rgb(0xb07a48); FUZE = rgb(0xb9b4a0); BRASS = rgb(0xb08a3e); BRASS_D = rgb(0x7f6230)
NET = [rgb(c) for c in (0x5f6e3a, 0x6f7f42, 0x7d7448, 0x54613a, 0x82794e)]
STL, WD, CV, CN = 2, 5, 6, 7       # 材質種類（shaders/unit.gdshader）：鋼、木、帆布、混凝土
SOIL = 50; BUSH = 150              # 零件編號：10 的倍數＝炸開時切成碎塊的，尾數不是 0 的是鐵器（scripts/fx/masonry.gd，規則同 ammo_bunker.py）

class Works(Model):
    """多了三樣：at（把裡面建的東西整組移動、旋轉）、iron（裡面建的零件算同一件鐵器）、same（幾塊拼成一面，中間不畫線）。"""
    def __init__(self, name):
        super().__init__(name); self.xf = Matrix.Identity(4); self.piece = 0; self.turn = 0; self.fixed = 0; self.k = 0; self.last = 0; self.links.add(0)
        self.ring = [v for v in (10 * (1 + (i * 7) % 25) for i in range(25)) if v not in (SOIL, BUSH)]
    def add(self, verts, faces, cols, kind, smooth=True):
        super().add([self.xf @ V(v) for v in verts], faces, cols, kind, smooth)
        if self.fixed: gid = self.fixed
        elif self.piece: self.turn += 1; gid = self.piece * 10 + 1 + self.turn * 4 % 9
        else: self.k += 1; gid = self.ring[self.k % len(self.ring)]
        self.parts[-1] = (*self.parts[-1][:4], gid, smooth)
    @contextmanager
    def at(self, x, y, z=0.0, turn=0.0, tilt=0.0, size=1.0):
        was = self.xf; self.xf = was @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'X') @ Matrix.Scale(size, 4)
        yield; self.xf = was
    @contextmanager
    def iron(self):
        self.last = self.last % 24 + 1; was = self.piece; self.piece = self.last; yield; self.piece = was
    @contextmanager
    def same(self, gid=0):
        if not gid: self.k += 1; gid = self.ring[self.k % len(self.ring)]
        was = self.fixed; self.fixed = gid; yield; self.fixed = was

# ───────────── 混凝土 ─────────────

def prism(outline, z0, z1):
    """平面圖（從上往下看逆時針）拉成柱體。"""
    b = bmesh.new(); f = b.faces.new([b.verts.new((x, y, z0)) for x, y in outline]); f.normal_update()
    if f.normal.z > 0: f.normal_flip()
    top = bmesh.ops.extrude_face_region(b, geom=[f]); bmesh.ops.translate(b, verts=[v for v in top['geom'] if isinstance(v, bmesh.types.BMVert)], vec=(0, 0, z1 - z0))
    bmesh.ops.recalc_face_normals(b, faces=b.faces); return b
def passage(x, w, fy, sill, head, deep=2.0, steps=0, rise=.2, turn=0.0):
    """門洞：從正面 fy 往裡挖 deep 公尺，地板一階一階往下（steps 階），門楣也跟著一階一階降（標準圖的樣子：爆震波一階一階打散）。"""
    run = deep / max(steps, 1); p = [(fy + 1.0, sill), (fy + 1.0, head)]; q = []
    for k in range(max(steps, 1)):
        y0, y1 = fy + (1.0 if k == 0 else -k * run), fy - (k + 1) * run; p += [(y0, head - k * rise), (y1, head - k * rise)] if k else [(y1, head)]
        q += [(y0, sill - k * rise), (y1, sill - k * rise)] if k else [(y1, sill)]
    pts = p + q[::-1]; b = bmesh.new(); f = b.faces.new([b.verts.new((x - w / 2, y, z)) for y, z in pts])
    top = bmesh.ops.extrude_face_region(b, geom=[f]); bmesh.ops.translate(b, verts=[v for v in top['geom'] if isinstance(v, bmesh.types.BMVert)], vec=(w, 0, 0))
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    if turn: bmesh.ops.rotate(b, verts=b.verts, cent=(x, fy, 0), matrix=Matrix.Rotation(turn, 3, 'Z'))
    return b
def hole(x0, x1, y0, y1, z0, z1): return prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1)
def ngon(x, y, r, n=8, turn=.5): return [(x + r * math.cos(math.tau * (i + turn) / n), y + r * math.sin(math.tau * (i + turn) / n)) for i in range(n)]

def concrete(m, outline, z0, z1, cuts=(), soft=.45, col=None, board=.5, panel=2.2, buried=None, gid=0, inside=None, seg=3):
    """一整塊混凝土。soft＝頂上稜角磨圓的半徑；cuts＝要挖掉的（passage、hole、prism）；board、panel＝模板一條多高、一片多寬；buried(x, y, z)＝埋在土裡看不到、不必切細的地方；inside＝挖進去的面的顏色。"""
    col = col or CON[0]; b = prism(outline, z0, z1)
    if soft:
        top = [e for e in b.edges if all(v.co.z > z1 - 1e-4 for v in e.verts)]; bmesh.ops.bevel(b, geom=top, offset=soft, segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)
    if cuts:
        bpy.context.view_layer.update(); obs = []
        for q in (b, *cuts): me = bpy.data.meshes.new('t'); q.to_mesh(me); q.free(); o = bpy.data.objects.new('t', me); bpy.context.collection.objects.link(o); obs.append(o)
        for o in obs[1:]: md = obs[0].modifiers.new('c', 'BOOLEAN'); md.object = o; md.operation = 'DIFFERENCE'; md.solver = 'EXACT'
        ev = obs[0].evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh(); b = bmesh.new(); b.from_mesh(me); ev.to_mesh_clear()
        for o in obs: bpy.data.objects.remove(o)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=.002)
    xs = [v.co.x for v in b.verts]; ys = [v.co.y for v in b.verts]; zs = [v.co.z for v in b.verts]
    def cutall(lo, hi, step, no):
        k = math.ceil(lo / step + .02)
        while k * step < hi - .05: bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=1e-4, plane_co=[k * step * c for c in no], plane_no=no); k += 1
    cutall(max(min(zs), -.6), max(zs) - soft, board, (0, 0, 1)); cutall(min(xs), max(xs), panel, (1, 0, 0)); cutall(min(ys), max(ys), panel, (0, 1, 0))
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=.002); bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=.001)
    if buried:                                                                    # 土底下的面併回大塊
        hid = [e for e in b.edges if e.is_valid and len(e.link_faces) == 2 and e.calc_face_angle(9) < .01 and all(buried(*f.calc_center_median()) for f in e.link_faces) and all(buried(*v.co) for v in e.verts)]
        bmesh.ops.dissolve_edges(b, edges=hid, use_verts=True)
    bmesh.ops.triangulate(b, faces=b.faces); b.normal_update(); vs, fs, cs = [], [], []; hull = [V((*p, 0)) for p in outline]
    for f in b.faces:
        c = f.calc_center_median(); n = f.normal; u = c.y if abs(n.x) > abs(n.y) else c.x; row = math.floor(c.z / board + 1e-3); j = math.floor(u / panel + (row % 2) * .5)
        h = math.sin(row * 12.9898 + j * 78.233 + (n.x > n.y) * 3.1) * 43758.5453; t = mul(col, .955 + .09 * (h - math.floor(h)))
        edge = min(((c - hull[i]) - (hull[i - 1] - hull[i]) * max(0, min(1, (c - hull[i]).dot(hull[i - 1] - hull[i]) / (hull[i - 1] - hull[i]).length_squared))).to_2d().length for i in range(len(hull)))
        if edge > .12 and c.z < z1 - soft - .02 and inside is not None: t = mul(inside, 1.0 - .28 * min(1, max(0, edge - .5) / 1.6))
        elif c.z < .3: t = mul(t, .82)                                             # 貼著壕底的一截返潮
        k = len(vs); vs += [v.co.copy() for v in f.verts]; fs.append([k, k + 1, k + 2]); cs += [t] * 3
    b.free()
    with m.same(gid): m.add(vs, fs, cs, CN, smooth=False)

def slab(m, x0, x1, y0, y1, z0, z1, col, kind=CN, **k): box(m, (abs(x1 - x0), abs(y1 - y0), z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), col, kind=kind, **k)
def ridge(m, x0, x1, y, z, h=.32, w=.7, gid=0):
    """門面頂上一道低低的突起，擋住屋頂的土不往下滑，也是掛偽裝網的地方（標準圖每一張都有）。"""
    vs = [V((x, y + dy, z + dz)) for x in (x0, x1) for dy, dz in ((w / 2, -.12), (w * .22, h), (-w * .22, h), (-w / 2, -.12))]
    fs = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6]]
    for i in range(4): j = (i + 1) % 4; fs += [[i, i + 4, j + 4], [i, j + 4, j]]
    with m.same(gid): m.add(vs, [f[::-1] for f in fs], [CON[2]] * 8, CN, smooth=False)
def hooks(m, x0, x1, y, z, gap=1.1):
    """掛偽裝網的鐵鉤。"""
    n = max(1, round((x1 - x0) / gap))
    with m.iron():
        for i in range(n + 1): x = x0 + (x1 - x0) * i / n; tube(m, [(x, y, z - .05), (x, y + .02, z + .2), (x, y + .17, z + .27), (x, y + .24, z + .16)], [.035] * 4, RUST, n=4, kind=STL)

# ───────────── 覆土 ─────────────

def cover(m, x0, x1, y0, y1, top, seed, front=None, spread=4.6, foot=-.3, cell=.95, bare=.0, ends=None, tufts=26, keep=(), flat=.38):
    """屋頂的覆土：蓋住 x0～x1、y0～y1，比屋頂 top 高 flat 公尺，兩側與後面緩緩降到 foot。front＝土的前緣停在哪裡（在門面後面，由門面和翼牆擋住）；
    ends＝前緣兩頭（翼牆）那一段的高度上限 (x 內, x 外, 高度)；keep＝[(x, y, 半徑)]，這些地方不蓋土（通風管座、觀測井）。"""
    front = y1 if front is None else front; rnd = random.Random(seed); off = V((seed * 7.3, seed * 3.1, 0)); X0, X1, Y0 = x0 - spread, x1 + spread, y0 - spread
    nx = round((X1 - X0) / cell); ny = round((front - Y0) / cell); vs, cs, fs = [], [], []
    def lift(x, y):
        d = math.hypot(max(x0 - x, x - x1, 0), max(y0 - y, 0)); t = min(1, d / (spread * (.93 + .1 * noise.noise(V((x * .3, y * .3, 9)) + off)))); s = 1 - t * t * (3 - 2 * t)
        n = noise.noise(V((x * .36, y * .36, 0)) + off) + .5 * noise.noise(V((x * 1.1, y * 1.1, 3)) + off)
        return foot + (top + flat - foot) * s + .13 * n * (s if d else max(.25, 1 - .6 * (y > front - 1)))
    for j in range(ny + 1):
        for i in range(nx + 1):
            x = X0 + (X1 - X0) * i / nx; y = Y0 + (front - Y0) * j / ny
            if 0 < i < nx and 0 < j < ny: x += (rnd.random() - .5) * .3; y += (rnd.random() - .5) * .3
            z = lift(x, y); near = min([math.hypot(x - a, y - b) - r for a, b, r in keep], default=9)
            if near < 0: z = min(z, top - .3)
            if ends and (x < x0 or x > x1) and y > front - 1.6: z = min(z, ends + .12)
            n = noise.noise(V((x * .6, y * .6, 1)) + off); q = noise.noise(V((x * 1.5, y * 1.5, 5)) + off)
            c = mix(mix(TURF[0], TURF[1], .5 + .8 * n), TURF[2], max(0, min(1, q * 1.4))); c = mix(c, DRY, .3 * max(0, noise.noise(V((x * .25, y * .25, 7)) + off)))
            c = mix(c, EARTH, .85 * max(0, min(1, (q - .34 + bare) * 4)) if near > .25 else .8); vs.append(V((x, y, z))); cs.append(c)
    at = lambda i, j: j * (nx + 1) + i
    for j in range(ny):
        for i in range(nx):
            a, b, c, d = at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1); fs += [[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]
    n0 = len(vs)
    for i in range(nx + 1): vs.append(V((vs[at(i, ny)].x, front, foot - .5))); cs.append(EARTH)
    for i in range(nx): a, b = at(i, ny), at(i + 1, ny); fs += [[a, b, n0 + i + 1], [a, n0 + i + 1, n0 + i]]
    with m.same(SOIL): m.add(vs, fs, cs, 0)
    with m.same(BUSH):
        for k in range(tufts):                                                    # 草叢與矮灌木：讓土堆的輪廓毛毛的
            x, y = X0 + 1.2 + rnd.random() * (X1 - X0 - 2.4), Y0 + 1.2 + rnd.random() * (front - Y0 - 2.0)
            if min([math.hypot(x - a, y - b) - r for a, b, r in keep], default=9) < .5: continue
            z = lift(x, y)
            if k % 5 == 0: clump(m, (x, y, z + .12), .38 + .25 * rnd.random(), [mul(TURF[1], .82), TURF[1], mul(TURF[0], .9)], rnd, sub=1, sc=(1.2, 1.1, .8))
            else:
                a = rnd.random() * 3.1; c = DRY if k % 3 == 0 else mul(TURF[k % 3], .92); h = .3 + .22 * rnd.random()
                for q in (a, a + 1.9): box(m, (.5, .12, h), (x, y, z + h / 2 - .06), c, rot=(0, 0, q), kind=0, taper=.35)
    return lift

# ───────────── 門、管線、機件 ─────────────

def lathe(m, at, axis, rings, n=8, kind=STL):
    """沿 axis 轉出來的東西。rings＝[(沿軸多遠, 半徑, 顏色)…]；兩端封平。"""
    ax = V(axis).normalized(); u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))).normalized(); w = ax.cross(u); at = V(at)
    rings = [rings[0]] + list(rings) + [rings[-1]]; vs = []; cols = []; fs = []; last = len(rings) - 1
    for t, r, c in rings:
        for i in range(n): a = i / n * math.tau; vs.append(at + ax * t + (u * math.cos(a) + w * math.sin(a)) * r); cols.append(c)
    for k in range(1, last - 1):
        for i in range(n): a = k * n + i; b = k * n + (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
    for i in range(1, n - 1): fs += [[0, i + 1, i], [last * n, last * n + i, last * n + i + 1]]
    m.add(vs, fs, cols, kind)
def steel_door(m, x, y, z, w, h, leaves=1, col=GREEN):
    """防毒鋼門（標準門 19P7、434P01 的樣子）：角鋼框、門板、三道橫肋、鉸鏈、轉盤；門邊的推桿是 AI 接管後加的。朝 +y。"""
    with m.iron():
        for sx in (-1, 1): slab(m, x + sx * w / 2 - .06, x + sx * w / 2 + .06, y - .1, y + .12, z, z + h, STEEL_D, STL)
        slab(m, x - w / 2 - .06, x + w / 2 + .06, y - .1, y + .12, z + h - .1, z + h + .04, STEEL_D, STL); L = w / leaves
        for k in range(leaves):
            cx = x - w / 2 + L * (k + .5); slab(m, cx - L / 2 + .07, cx + L / 2 - .05, y - .05, y + .04, z + .05, z + h - .1, col if k == 0 else mul(col, .92), STL)
            for q in (.2, .5, .8): slab(m, cx - L / 2 + .1, cx + L / 2 - .08, y + .04, y + .09, z + h * q - .05, z + h * q + .05, mul(col, .8), STL)
            for q in (.24, .76): lathe(m, (cx - L / 2 + .04, y + .07, z + h * q - .09), (0, 0, 1), [(0, .05, STEEL_D), (.2, .05, STEEL_D)], n=6)
            lathe(m, (cx + L * .24, y + .05, z + h * .5), (0, 1, 0), [(0, .15, STEEL), (.05, .15, STEEL), (.05, .05, STEEL_D), (.14, .05, STEEL_D)], n=8)
        slab(m, x + w / 2 + .02, x + w / 2 + .14, y + .1, y + .24, z + h * .52, z + h * .8, GREY, STL)
def eye(m, x, y, z, r=.13, col=GREY):
    """監看鏡頭：小鐵盒加一顆紅鏡頭（這裡沒有人，AI 靠它看）。朝 +y。"""
    with m.iron():
        slab(m, x - .17, x + .17, y - .1, y + .2, z - .13, z + .13, col, STL); slab(m, x - .21, x + .21, y - .1, y + .3, z + .13, z + .17, GREY_D, STL)
        lathe(m, (x, y + .2, z), (0, 1, 0), [(0, r, STEEL_D), (.05, r, STEEL_D), (.05, r * .8, EYE), (.11, r * .5, EYE)], n=8, kind=0)
def grille(m, x, y, z, w=.5, h=.34, col=STEEL):
    """牆上的通風口：鋼框、斜的百葉。朝 +y。"""
    with m.iron():
        slab(m, x - w / 2, x + w / 2, y - .02, y + .03, z - h / 2, z + h / 2, DARK, STL)
        for sx in (-1, 1): slab(m, x + sx * w / 2 - .035, x + sx * w / 2 + .035, y, y + .09, z - h / 2 - .035, z + h / 2 + .035, col, STL)
        for sz in (-1, 1): slab(m, x - w / 2, x + w / 2, y, y + .09, z + sz * h / 2 - .035, z + sz * h / 2 + .035, col, STL)
        for k in range(3): box(m, (w - .05, .1, .03), (x, y + .05, z - h / 2 + h * (k + .5) / 3), mul(col, .9), rot=(.7, 0, 0), kind=STL)
def mushroom(m, x, y, z, h=.9, r=.16, col=STEEL):
    """屋頂的通風管：座、管身、蕈狀防雨帽。"""
    with m.iron(): lathe(m, (x, y, z), (0, 0, 1), [(-.4, r * 1.9, STEEL_D), (.1, r * 1.9, STEEL_D), (.12, r, col), (h - .22, r, col), (h - .22, r * 1.35, STEEL_D), (h - .16, r * 2.1, STEEL_D), (h, r * 1.7, col), (h + .1, r * .7, col)], n=9)
def pipe(m, pts, r=.06, col=STEEL, clamps=True, n=6):
    """牆上的管線，每一段中間一個管夾。"""
    with m.iron():
        tube(m, pts, [r] * len(pts), col, n=n, kind=STL)
        if clamps:
            for a, b in zip(pts, pts[1:]): c = (V(a) + V(b)) / 2; box(m, (r * 3.2,) * 3 if (V(b) - V(a)).length > 1 else (r * 2.4,) * 3, c, STEEL_D, kind=STL)
def junction(m, x, y, z, w=.5, h=.7, col=GREY, live=True):
    """配電箱：箱體、門縫、把手、一顆指示燈、往下的電纜。朝 +y。"""
    with m.iron():
        slab(m, x - w / 2, x + w / 2, y, y + .22, z - h / 2, z + h / 2, col, STL); slab(m, x - w / 2 + .05, x + w / 2 - .05, y + .22, y + .25, z - h / 2 + .06, z + h / 2 - .06, mul(col, 1.1), STL)
        slab(m, x + w * .2, x + w * .3, y + .25, y + .3, z - .08, z + .08, STEEL_D, STL); box(m, (w + .1, .34, .05), (x, y + .13, z + h / 2 + .03), GREY_D, rot=(-.15, 0, 0), kind=STL)
        if live: slab(m, x - w * .3, x - w * .16, y + .25, y + .28, z + h * .2, z + h * .32, YEL, 0)
        tube(m, [(x - w * .2, y + .1, z - h / 2), (x - w * .2, y + .1, .05), (x - w * .2 - .1, y + .5, .02)], [.045] * 3, DARK, n=5, kind=0)
def rungs(m, x, y, z0, z1, w=.4, out=.13, step=.3, col=RUST):
    """牆上的鐵梯。朝 +y。"""
    with m.iron():
        for k in range(int((z1 - z0) / step) + 1): z = z0 + k * step; tube(m, [(x - w / 2, y - .03, z), (x - w / 2, y + out, z), (x + w / 2, y + out, z), (x + w / 2, y - .03, z)], [.028] * 4, col, n=4, kind=STL)
def lamp(m, x, y, z):
    """門上的防爆燈：燈罩朝下。朝 +y。"""
    with m.iron(): tube(m, [(x, y - .03, z), (x, y + .22, z + .05)], [.03, .03], STEEL_D, n=5, kind=STL); lathe(m, (x, y + .24, z + .1), (0, 0, -1), [(0, .06, GREEN_D), (.08, .16, GREEN_D), (.12, .17, GREEN_D), (.12, .1, GLASS), (.19, .07, GLASS)], n=8, kind=STL)

# ───────────── 彈藥與雜物 ─────────────

def shell(m, base, axis, L=.68, r=.075, n=8, body=SHELL):
    """十五公分榴彈：彈底、銅彈帶、圓柱、尖拱、引信。"""
    lathe(m, base, axis, [(0, r * .88, body), (L * .1, r * .9, body), (L * .1, r * 1.05, BAND), (L * .17, r * 1.05, BAND), (L * .17, r, body), (L * .56, r, body), (L * .78, r * .74, body), (L * .9, r * .42, FUZE), (L, r * .16, FUZE)], n=n)
def basket(m, x, y, z, turn=0.0, tilt=0.0):
    """柳條彈筐：一筐一發，兩道箍、兩個提把（德軍重砲彈藥照片裡常見）。直立放。"""
    with m.at(x, y, z, turn, tilt), m.iron():
        lathe(m, (0, 0, 0), (0, 0, 1), [(0, .15, WOOD_D), (.05, .16, WICKER), (.22, .15, mul(WICKER, .85)), (.26, .165, WOOD_D), (.3, .165, WOOD_D), (.34, .15, WICKER), (.62, .15, mul(WICKER, .88)), (.66, .165, WOOD_D), (.7, .165, WOOD_D)], n=8, kind=WD)
        lathe(m, (0, 0, .7), (0, 0, 1), [(0, .1, SHELL), (.1, .085, SHELL), (.22, .05, FUZE), (.28, .02, FUZE)], n=8)
def crate(m, x, y, z, L=.95, W=.5, H=.36, turn=0.0, col=WOOD):
    """木箱：箱身、兩道橫木、兩頭的把手。"""
    with m.at(x, y, z, turn):
        slab(m, -L / 2, L / 2, -W / 2, W / 2, 0, H, col, WD)
        with m.iron():
            for q in (-.3, .3): slab(m, q * L - .04, q * L + .04, -W / 2 - .03, W / 2 + .03, -.01, H + .03, mul(col, .78), WD)
            for s in (-1, 1): slab(m, s * L / 2 - .03, s * L / 2 + .03, -.12, .12, H * .5, H * .7, WOOD_D, WD)
def bag(m, x, y, z, turn, rnd, L=.62, W=.36, H=.22):
    """沙包：中間鼓、四角收，一個一個歪歪的。"""
    vs = []; c = SAND[rnd.randrange(3)]; g = .94 + rnd.random() * .12
    for zz, k in ((-.5, .82), (0, 1.0), (.5, .74)):
        for sx, sy in ((-1, -1), (0, -1.12), (1, -1), (1, 1), (0, 1.12), (-1, 1)): vs.append(V((sx * L / 2 * k * g, sy * W / 2 * k, zz * H)))
    fs = [[0, 2, 1], [0, 3, 2], [0, 5, 3], [3, 5, 4], [12, 13, 14], [12, 14, 15], [12, 15, 17], [15, 16, 17]]
    for r in (0, 6):
        for i in range(6): j = (i + 1) % 6; fs += [[r + i, r + j, r + j + 6], [r + i, r + j + 6, r + i + 6]]
    with m.at(x, y, z + H / 2, turn): m.add(vs, fs, [mul(c, .8)] * 6 + [c] * 6 + [mul(c, 1.06)] * 6, CV)
def bags(m, a, b, z, rows, rnd, short=1):
    """沿 a→b 疊的沙包牆，上一層錯開半個。"""
    a, b = V(a), V(b); n = max(1, round((b - a).length / .6)); d = (b - a).normalized(); turn = math.atan2(d.y, d.x)
    for r in range(rows):
        k = n - r * short
        for i in range(k): p = (a + b) / 2 + d * ((i - (k - 1) / 2) * .6 + (.0 if short else (r % 2) * .12)); bag(m, p.x, p.y, z + r * .2, turn + (rnd.random() - .5) * .16, rnd)
def drum(m, x, y, z, col=GREEN, tip=False, turn=0.0):
    """兩百公升油桶：兩道滾箍、上下緣、桶口。"""
    R = .29; prof = [(0, R, STEEL_D), (.04, R, STEEL_D), (.04, R * .97, col), (.27, R * .97, col), (.28, R * 1.05, col), (.32, R * 1.05, col), (.33, R * .97, mul(col, .94)), (.57, R * .97, col), (.58, R * 1.05, col), (.62, R * 1.05, col), (.63, R * .97, col), (.86, R * .97, col), (.86, R, STEEL_D), (.9, R, STEEL_D)]
    with m.iron(): lathe(m, (x, y, z + (R if tip else 0)), (math.cos(turn), math.sin(turn), 0) if tip else (0, 0, 1), prof, n=10); (None if tip else lathe(m, (x + .15, y, z + .9), (0, 0, 1), [(0, .05, STEEL), (.04, .05, STEEL)], n=6))
def netting(m, corners, seed, nu=7, nv=5, sag=.25, gap=.12):
    """偽裝網：四個角之間往下垂的一片，由布條拼成，中間有空隙；邊上拉鐵絲。corners 照順序繞一圈。"""
    rnd = random.Random(seed); a, b, c, d = (V(p) for p in corners)
    def p(u, v): q = a.lerp(b, u).lerp(d.lerp(c, u), v); return q + V((0, 0, -sag * math.sin(math.pi * u) * math.sin(math.pi * v) + .07 * noise.noise(V((u * 6, v * 6, seed)))))
    with m.iron():
        for k in range(4): e = [p(k / 3, t / 4) for t in range(5)]; tube(m, e, [.03] * 5, DARK, n=3, kind=0)
        for k in range(3): e = [p(t / 5, k / 2) for t in range(6)]; tube(m, e, [.03] * 6, DARK, n=3, kind=0)
    with m.same():
        for i in range(nu):
            for j in range(nv):
                if rnd.random() < gap: continue
                u, v = (i + .5) / nu, (j + .5) / nv; q = p(u, v); ex = (p(min(1, u + .05), v) - p(max(0, u - .05), v)).normalized(); ey = (p(u, min(1, v + .05)) - p(u, max(0, v - .05))).normalized(); n = ex.cross(ey).normalized()
                if n.z < 0: n = -n
                w, h = (b - a).length / nu * (.55 + .12 * rnd.random()), (d - a).length / nv * (.5 + .14 * rnd.random()); s = rnd.random() - .5; ex, ey = (ex + ey * s * .5).normalized(), (ey - ex * s * .5).normalized(); o = n * (.05 * rnd.random())
                top = [q + o + ex * w * x + ey * h * y for x, y in ((-1, -1), (1, -.9), (.9, 1), (-1, .92))]
                if (top[1] - top[0]).cross(top[2] - top[0]).dot(n) < 0: top.reverse()
                vs = top + [t - n * .04 for t in top]; fs = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6]]
                for k in range(4): k2 = (k + 1) % 4; fs += [[k, k + 4, k2 + 4], [k, k2 + 4, k2]]
                c0 = NET[rnd.randrange(5)]; m.add(vs, fs, [c0] * 4 + [mul(c0, .7)] * 4, CV, smooth=False)
