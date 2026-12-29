# 野戰彈藥掩體兩款（Blender 腳本）：a 是老的單間彈體庫，門裡伸出輸送軌；b 是新蓋的雙間庫，門前有門型吊車。擺在採石場（tools/map/build_map.py）。
# 用法：blender --background --python abendrot-godot/tools/blender/ammo_bunker.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- railway        只會重寫 assets/railway/ammo_bunker_a.res、_b.res
# 方向：正面（門）朝 Blender 的 +y（Godot 的 -z），原點在地面中心。
#
# 史實依據
#   野戰型 Vf7a「Munitionsstand」（彈藥庫，只防破片）是大西洋壁壘最常見的小彈藥庫，不編入正式的混凝土工事，外面直接覆土：a 款照這種。https://www.tracesofwar.com/sights/65078/
#   標準型 134「Munitionsunterstand I」是兩間分開的庫房，各有一扇厚鋼門（彈體和裝藥分開放）：b 款照這種。https://www.tracesofwar.com/sights/154952/
#   漢斯特霍爾姆砲台的彈藥庫（S 468）門外立一座混凝土門型吊車，把砲彈從車上換到庫裡，再用窄軌小車送到砲位：b 款的門型吊車與兩款的窄軌都照這個做法。https://bunkermuseumhanstholm.dk/en/
#   砲彈：15 公分榴彈長 0.62 公尺、重 43.5 公斤，彈體漆綠色，藥筒長 26 公分，和彈體分開裝（ww2data.blogspot.com，15 公分彈）；21 公分榴彈 113 公斤，人搬不動，才要吊車。
#   窄軌：軌距 60 公分，小車輪子直徑 40 公分。
# AI 接管的改造一律漆藍灰色（和敵機同一種），和原本的混凝土、軍綠鋼門分得開：輸送軌的馬達、拉小車的電動絞盤、開門的推桿、吊車的電動葫蘆、配電箱、一兩顆紅色鏡頭。
#
# 零件編號有意義（炸開時 scripts/fx/masonry.gd 照這個分）：10 的倍數＝切成碎塊的（混凝土、沙包、木箱）；50＝覆土、150＝土堆上的灌木（斷面都是泥土）；尾數不是 0 的是鐵器，十位以上相同的是同一件，整件飛出去。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from contextlib import contextmanager
from mathutils import geometry
from kit import *

CON = [rgb(c) for c in (0x9a9484, 0x8a8575, 0xaaa392)]; CON_D = rgb(0x6f6a5d); INSIDE = rgb(0x6a665b); DARK = rgb(0x2b2a27)
GREEN = rgb(0x59624c); GREEN_D = rgb(0x454e3e); STEEL = rgb(0x5a5a55); STEEL_D = rgb(0x3d3e3a); RUST = rgb(0x7a4f38)
GREY = rgb(0x6c7f86); GREY_D = rgb(0x4a5a62); EYE = rgb(0xd8402f); YEL = rgb(0xb0924a)                      # AI 加裝的
WOOD = rgb(0x7d6547); WOOD_D = rgb(0x5f4b36); SAND = [rgb(c) for c in (0xa8976c, 0x978660, 0xb5a57c)]; TARP = rgb(0x6d6e50)
TURF = [rgb(c) for c in (0x6f7f42, 0x5f7039, 0x808a4c)]; EARTH = rgb(0x7d694b); DRY = rgb(0x9a9358)
SHELL = rgb(0x59604a); BAND = rgb(0xb07a48); FUZE = rgb(0xb9b4a0); BRASS = rgb(0xb08a3e); BRASS_D = rgb(0x7f6230)
STL, WD, CV, CN = 2, 5, 6, 7                     # 材質種類（shaders/unit.gdshader）：鋼、木、帆布、混凝土；裝甲板 1（有鏽斑掉漆）
SOIL = 50; BUSH = 150


class Depot(Model):
    """多了三樣：at（把裡面建的東西整組移動、旋轉）、iron（裡面建的零件算同一件鐵器）、same（幾塊拼成一面牆，中間不畫線）。"""
    def __init__(self, name):
        super().__init__(name); self.xf = Matrix.Identity(4); self.piece = 0; self.turn = 0; self.fixed = 0; self.k = 0
        self.ring = [v for v in (10 * (1 + (i * 7) % 25) for i in range(25)) if v not in (SOIL, BUSH)]

    def add(self, verts, faces, cols, kind, smooth=True):
        super().add([self.xf @ V(v) for v in verts], faces, cols, kind, smooth)
        if self.fixed: gid = self.fixed
        elif self.piece: self.turn += 1; gid = self.piece * 10 + 1 + self.turn * 4 % 9
        else: self.k += 1; gid = self.ring[self.k % len(self.ring)]
        self.parts[-1] = (*self.parts[-1][:4], gid, smooth)

    @contextmanager
    def at(self, x, y, z=0.0, turn=0.0, tilt=0.0):
        was = self.xf; self.xf = was @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'X')
        yield; self.xf = was

    @contextmanager
    def iron(self):
        self.last = getattr(self, 'last', 0) + 1; assert self.last < 25, '鐵器太多件了'
        was = self.piece; self.piece = self.last; yield; self.piece = was

    @contextmanager
    def same(self, gid=0):
        if not gid: self.k += 1; gid = self.ring[self.k % len(self.ring)]
        was = self.fixed; self.fixed = gid; yield; self.fixed = was


# ───────────── 基本形狀 ─────────────

def hexa(m, low, high, col, kind=CN, foot=.8):
    """八個角的塊：low、high 各四個角（從上往下看逆時針）。foot＝底下比較深（返潮、濺上去的泥）。"""
    vs = [V(p) for p in low] + [V(p) for p in high]; fs = [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7]]
    for i in range(4): j = (i + 1) % 4; fs += [[i, j, j + 4], [i, j + 4, i + 4]]
    m.add(vs, fs, [mul(col, foot) if p.z < .3 and kind == CN else col for p in vs], kind, smooth=False)

def wall(m, a, b, th, z0, za, zb, col, kind=CN, batter=0.0):
    """從 a 到 b 的牆，頂面可以是斜的（za → zb）；batter＝越高越薄（每面內縮幾公尺）。"""
    a, b = V((*a, 0)), V((*b, 0)); d = (b - a).normalized(); n = V((-d.y, d.x, 0)); t = n * (th / 2); u = n * (th / 2 - batter)
    hexa(m, [a - t + V((0, 0, z0)), b - t + V((0, 0, z0)), b + t + V((0, 0, z0)), a + t + V((0, 0, z0))],
         [a - u + V((0, 0, za)), b - u + V((0, 0, zb)), b + u + V((0, 0, zb)), a + u + V((0, 0, za))], col, kind)

def block(m, x0, x1, y0, y1, z0, z1, col, kind=CN): box(m, (x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), col, kind=kind)

def lathe(m, at, axis, rings, n=7, kind=STL):
    """沿 axis 轉出來的東西。rings＝[(沿軸多遠, 半徑, 顏色)…]；兩端封平。"""
    ax = V(axis).normalized(); u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))).normalized(); w = ax.cross(u); at = V(at)
    rings = [rings[0]] + list(rings) + [rings[-1]]; vs = []; cols = []; fs = []; last = len(rings) - 1       # 兩端多一圈：端面和側面的邊才是利的
    for t, r, c in rings:
        for i in range(n): a = i / n * math.tau; vs.append(at + ax * t + (u * math.cos(a) + w * math.sin(a)) * r); cols.append(c)
    for k in range(1, last - 1):
        for i in range(n): a = k * n + i; b = k * n + (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
    for i in range(1, n - 1): fs += [[0, i + 1, i], [last * n, last * n + i, last * n + i + 1]]
    m.add(vs, fs, cols, kind)

def shell(m, base, axis, L, r, n=7, body=SHELL, plain=False):
    """砲彈：彈底、銅彈帶、圓柱、尖拱、引信。base＝彈底中心。plain＝庫房深處的，只看得到彈尖，不做彈帶。"""
    if plain: return lathe(m, base, axis, [(0, r, body), (L * .56, r, body), (L * .8, r * .7, body), (L * .88, r * .45, FUZE), (L, r * .16, FUZE)], n=n)
    lathe(m, base, axis, [(0, r * .88, body), (L * .1, r * .9, body), (L * .1, r * 1.04, BAND), (L * .17, r * 1.04, BAND), (L * .17, r, body), (L * .56, r, body), (L * .78, r * .74, body), (L * .9, r * .42, FUZE), (L, r * .16, FUZE)], n=n)

def case(m, base, axis, L, r, n=7):
    """銅藥筒：底緣、筒身、封口的紙板蓋。"""
    lathe(m, base, axis, [(0, r * 1.1, BRASS_D), (L * .08, r * 1.1, BRASS_D), (L * .08, r, BRASS), (L * .94, r * .95, BRASS), (L, r * .8, rgb(0x9c8a68))], n=n)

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
    """沿 a→b 疊的沙包牆，上一層錯開半個。short＝每往上一層少幾個（0＝一樣長）。"""
    a, b = V(a), V(b); n = max(1, round((b - a).length / .6)); d = (b - a).normalized(); turn = math.atan2(d.y, d.x)
    for r in range(rows):
        k = n - r * short
        for i in range(k): p = (a + b) / 2 + d * ((i - (k - 1) / 2) * .6 + (.0 if short else (r % 2) * .12)); bag(m, p.x, p.y, z + r * .2, turn + (rnd.random() - .5) * .16, rnd)

# ───────────── 覆土 ─────────────

def mound(m, outline, top, crest, seed, paths=(), room=None, steep=1.15, cell=.62, bare=.0, tufts=20):
    """覆土：outline＝從上往下看逆時針的一圈 [(x, y, 高度)…]，高度 0 的是坡腳，大於 0 的是靠在牆後面（牆頂多高就到多高）。
    每一點的高度＝「離每一段邊界多遠 × 坡度」取最小，所以坡腳、牆角、翼牆末端都會自己接順；頂上不超過 top，再加上起伏。
    crest＝(x, y)，最高的地方偏向哪裡。paths＝踩出來的小徑。room＝(x0, x1, 最裡面的 y, 頂的高度)：庫房那一格挖空，不然從門口看進去是一面土牆。邊界外再往下伸 0.9 公尺埋進地裡，地面不平也不露縫。回傳查高度的函式。"""
    rnd = random.Random(seed); off = V((seed * 7.3, seed * 3.1, 0)); ring = []
    for i, a in enumerate(outline):                                                            # 邊界切成小段，坡腳的位置帶一點不規則
        a, b = V(a), V(outline[(i + 1) % len(outline)]); n = max(1, round((b - a).length / cell))
        for k in range(n): ring.append(a.lerp(b, k / n))
    mid = V((sum(p.x for p in ring) / len(ring), sum(p.y for p in ring) / len(ring), 0))
    for i, p in enumerate(ring):
        if p.z == 0 and ring[i - 1].z == 0 and ring[(i + 1) % len(ring)].z == 0:
            d = (V((p.x, p.y, 0)) - mid); ring[i] = V((p.x, p.y, 0)) + d * (.075 * noise.noise(V((p.x * .55, p.y * .55, 9)) + off))
    fine = [ring[i].lerp(ring[(i + 1) % len(ring)], k / 3) for i in range(len(ring)) for k in range(3)]
    def lift(x, y):
        h = 9.0
        for b in fine:
            d = math.hypot(x - b.x, y - b.y); h = min(h, b.z + steep * (math.sqrt(d * d + .12) - .346))
        n = noise.noise(V((x * .42, y * .42, 0)) + off) + .5 * noise.noise(V((x * 1.1, y * 1.1, 3)) + off)
        cap = top - .035 * ((x - crest[0]) ** 2 + (y - crest[1]) ** 2) + .16 * n; k = .55                # 坡面和頂部之間磨圓
        t = max(0., min(1., .5 + .5 * (cap - h) / k)); h = cap * (1 - t) + h * t - k * t * (1 - t) if abs(cap - h) < k else min(cap, h)
        return h + .1 * n * min(1, h / 1.2)
    def path(x, y):                                                                              # 離小徑多近（1＝踩在上面）
        best = 9.0
        for line in paths:
            for a, b in zip(line, line[1:]):
                a, b, p = V((*a, 0)), V((*b, 0)), V((x, y, 0)); t = max(0, min(1, (p - a).dot(b - a) / (b - a).length_squared)); best = min(best, (p - a.lerp(b, t)).length)
        return max(0., 1 - best / .55)
    if room: assert min(lift(x, y) for x in (room[0], room[1]) for y in (room[2], -.8)) > room[3] + .05, ("覆土蓋不住庫房", [round(lift(x, y), 2) for x in (room[0], room[1]) for y in (room[2], -.8)])
    pts = [V((p.x, p.y)) for p in ring]; x0 = min(p.x for p in pts); x1 = max(p.x for p in pts); y0 = min(p.y for p in pts); y1 = max(p.y for p in pts)
    j = 0; y = y0; N = len(ring)
    while y < y1:
        x = x0 + (j % 2) * cell / 2
        while x < x1:
            q = V((x + (rnd.random() - .5) * .2, y + (rnd.random() - .5) * .2)); x += cell
            if _inside(q, pts[:N]) and min((q - p).length for p in pts) > cell * .55: pts.append(q)
        y += cell * .87; j += 1
    flat, _e, tris, *_ = geometry.delaunay_2d_cdt(pts, [], [list(range(N))], 1, 1e-5)
    vs = []; cols = []
    for k, p in enumerate(flat):
        walled = k < N and ring[k].z > 0; w = path(p.x, p.y); z = ring[k].z if k < N else lift(p.x, p.y) - .09 * w
        n = noise.noise(V((p.x * .7, p.y * .7, 1)) + off); q = noise.noise(V((p.x * 1.7, p.y * 1.7, 5)) + off)
        c = mix(mix(TURF[0], TURF[1], .5 + .8 * n), TURF[2], max(0, min(1, q * 1.4))); c = mix(c, DRY, .35 * max(0, min(1, 1 - z / .9)))      # 坡腳的草比較乾
        c = mix(c, EARTH, max(w * .95, .8 * max(0, min(1, (q - .32 + bare) * 4)), .55 if walled else 0)); vs.append(V((p.x, p.y, z))); cols.append(c)
    fs = [list(f) if (flat[f[1]] - flat[f[0]]).cross(flat[f[2]] - flat[f[0]]) > 0 else [f[0], f[2], f[1]] for f in tris]
    base = len(vs)
    for k in range(N):                                                                           # 往地下延伸
        p = V((flat[k].x, flat[k].y, 0)); d = (p - mid).normalized() * (0 if ring[k].z > 0 else .45); vs.append(p + d + V((0, 0, -.12 if ring[k].z > 0 else -.9))); cols.append(EARTH)
    def put(x, y, z): vs.append(V((x, y, z))); cols.append(EARTH); return len(vs) - 1
    inner = [k for k in range(N) if room and ring[k].z > 0 and room[0] - .01 < ring[k].x < room[1] + .01 and ring[k].y > room[2]]; caved = {}
    for k in inner: caved[k] = (put(flat[k].x, flat[k].y, room[3]), put(flat[k].x, room[2], room[3]), put(flat[k].x, room[2], -.12))
    for k in range(N):
        j = (k + 1) % N
        if k in caved and j in caved:                                                            # 沿著庫房的頂往裡走，再順著後牆下去
            rows = [(k, j), *zip(caved[k], caved[j])]
            for (a, b), (c, d) in zip(rows, rows[1:]): fs += [[b, a, c], [b, c, d]]
        else: fs += [[j, k, base + k], [j, base + k, base + j]]
    for k in (inner[0], inner[-1]) if inner else ():                                             # 庫房兩側
        a, b, c = caved[k]; f = [[a, base + k, c], [a, c, b]]; fs += f if k == inner[0] else [q[::-1] for q in f]
        fs.append([k, base + k, a] if k == inner[-1] else [k, a, base + k])
    with m.same(SOIL):
        m.add(vs, fs, cols, 0); n = 0
        while n < tufts:                                                                         # 草叢：三片往外歪的寬草葉（太細的話描邊會把它塗黑，像枯枝）
            x = x0 + rnd.random() * (x1 - x0); y = y0 + rnd.random() * (y1 - y0); q = V((x, y))
            if not _inside(q, pts[:N]) or min((q - p).length for p in pts[:N]) < .35 or path(x, y) > .1: continue
            n += 1; z = lift(x, y) - .06; c = [rgb(0x9aa653), rgb(0x8c9a4c), rgb(0xb0ad62)][rnd.randrange(3)]; vs = []; fs = []
            for b in range(3):
                a = b * 2.09 + rnd.random(); h = .2 + rnd.random() * .14; o = V((x + math.cos(a) * .1, y + math.sin(a) * .1, z)); k = len(vs)
                vs += [o + V((math.cos(a + s) * .15, math.sin(a + s) * .15, 0)) for s in (0, 2.09, 4.19)] + [o + V((math.cos(a) * .2, math.sin(a) * .2, h))]
                fs += [[k, k + 1, k + 3], [k + 1, k + 2, k + 3], [k + 2, k, k + 3], [k, k + 2, k + 1]]
            m.add(vs, fs, [mul(c, .9) if i % 4 < 3 else c for i in range(len(vs))], 0, smooth=False)
    return lift

def _inside(q, poly):
    hit = False
    for i in range(len(poly)):
        a, b = poly[i], poly[i - 1]
        if (a.y > q.y) != (b.y > q.y) and q.x < (b.x - a.x) * (q.y - a.y) / (b.y - a.y) + a.x: hit = not hit
    return hit

def toe(cx, cy, ax, by, a0, a1, n, power=2.5):
    """坡腳那一段弧（角度從 +x 逆時針算，度）：圓角方形的一部分。"""
    out = []
    for k in range(n + 1):
        t = math.radians(a0 + (a1 - a0) * k / n); c, s = math.cos(t), math.sin(t); r = (abs(c / ax) ** power + abs(s / by) ** power) ** (-1 / power); out.append((cx + c * r, cy + s * r, 0.0))
    return out

# ───────────── 設備 ─────────────

def leaf(m, w, h, side, ribs=3):
    """一扇鋼製防爆門：鉸鏈在原點、往 +x 長；side＝加強肋在哪一面（+1 是 +y）。"""
    box(m, (w, .13, h), (w / 2, 0, h / 2), GREEN, kind=1)
    for k in range(ribs): box(m, (w * .9, .08, .13), (w / 2, side * .1, h * (.16 + .68 * k / (ribs - 1))), GREEN_D, kind=STL)
    box(m, (.1, .09, h * .82), (w * .78, side * .17, h / 2), STEEL, kind=STL)                      # 直的鎖桿
    for z in (.2, .8): lathe(m, (0, 0, h * z - .13), (0, 0, 1), [(0, .1, STEEL_D), (.26, .1, STEEL_D)], n=6)      # 鉸鏈

def track(m, L):
    """窄軌：沿 x，從 0 到 L。軌距 60 公分，鋼枕直接擺在地上。"""
    with m.same():
        for k in range(int(L / .62) + 1): box(m, (.16, 1.0, .09), (.12 + k * .62, 0, .03), RUST if k % 3 else mul(RUST, .8), kind=STL)
    for sy in (-.3, .3): box(m, (L, .07, .11), (L / 2, sy, .12), STEEL, kind=STL)

def trolley(m, motor=False):
    """彈藥小車：長邊沿 x，兩軸，平台高 0.6。motor＝一端裝電動機，自己會走。"""
    for sx in (-.45, .45):
        for sy in (-.3, .3): lathe(m, (sx, sy - .05, .35), (0, 1, 0), [(0, .18, STEEL), (.1, .18, STEEL)], n=9)
        box(m, (.09, .76, .09), (sx, 0, .35), STEEL_D, kind=STL)
    for sy in (-.4, .4): box(m, (1.7, .08, .16), (0, sy, .5), GREEN_D, kind=STL)
    box(m, (1.62, .84, .08), (0, 0, .6), WOOD_D, kind=WD)
    for sx in (-1, 1): box(m, (.1, .92, .3), (sx * .86, 0, .58), GREEN, kind=STL); box(m, (.12, .26, .16), (sx * .95, 0, .52), STEEL_D, kind=STL)
    if motor: box(m, (.36, .7, .34), (-.6, 0, .81), GREY, kind=1); box(m, (.38, .5, .1), (-.6, 0, 1.0), GREY_D, kind=4)

def eye(m, x, y, z):
    """監看鏡頭：遮光罩底下一顆紅鏡頭，朝 +y 往下看。"""
    with m.at(x, y, z, 0, -.35):
        box(m, (.3, .36, .26), (0, 0, 0), GREY_D, kind=STL); box(m, (.36, .42, .06), (0, .0, .16), GREY, kind=STL); lathe(m, (0, .17, -.01), (0, 1, 0), [(0, .1, DARK), (.05, .1, EYE), (.09, .06, EYE)], n=8, kind=0)

def cabinet(m, x, y, z, w=.72, h=1.1):
    """配電箱：兩扇小門、頂上散熱格柵。背靠 y 那面牆，朝 +y。"""
    box(m, (w, .3, h), (x, y + .13, z + h / 2), GREY, kind=1); box(m, (w * .8, .06, .2), (x, y + .3, z + h * .82), DARK, kind=4)
    box(m, (.05, .07, h * .56), (x, y + .29, z + h * .36), GREY_D, kind=STL); box(m, (w + .12, .4, .07), (x, y + .15, z + h + .02), GREY_D, kind=STL)

def vent(m, x, y, z, h, r=.15):
    """通風帽：短管加一頂蘑菇帽。"""
    lathe(m, (x, y, z), (0, 0, 1), [(0, r, STEEL), (h, r, STEEL)], n=7)
    lathe(m, (x, y, z + h - .1), (0, 0, 1), [(0, r * 2.1, STEEL_D), (.08, r * 2.2, GREEN_D), (.2, r * 1.7, GREEN_D), (.3, r * .5, GREEN_D)], n=9)

def mast(m, x, y, z, h):
    """避雷針。"""
    tube(m, [(x, y, z), (x, y, z + h * .7), (x, y, z + h)], [.06, .045, .015], STEEL, n=5, kind=STL); box(m, (.16, .16, .1), (x, y, z + h * .7), STEEL_D, kind=STL)

def crate(m, x, y, z, turn, col=WOOD, L=1.05, W=.5, H=.36):
    """砲彈木箱：箱身、兩道加固木條、麻繩提把。"""
    with m.at(x, y, z, turn):
        with m.same(): box(m, (L, W, H), (0, 0, H / 2), col, kind=WD)
        with m.same():
            for sx in (-.32, .32): box(m, (.09, W + .05, H + .03), (sx * L, 0, H / 2), WOOD_D, kind=WD)
        for sx in (-1, 1): box(m, (.05, .2, .06), (sx * (L / 2 + .02), 0, H * .62), rgb(0xa08c62), kind=CV)

def basket(m, x, y, z, n=3, turn=0.0):
    """一排藥筒立在木托盤上，封口朝上。"""
    with m.at(x, y, z, turn):
        box(m, (n * .24 + .1, .56, .1), (0, 0, .06), WOOD_D, kind=WD)
        for i in range(n):
            for sy in (-.13, .13): case(m, ((i - (n - 1) / 2) * .24, sy, .11), (0, 0, 1), .34, .105, n=7)

def cable(m, pts, r=.035):
    with m.same(m.last * 10 + 9): [tube(m, [a, b], [r, r], DARK, n=4, kind=0) for a, b in zip(pts, pts[1:])]

# ───────────── 兩款 ─────────────

def bunker_a(name):
    """老的單間彈體庫（野戰型 Vf7a）：矮厚的正面牆、兩側斜開的翼牆，兩扇鋼門一開一半開；AI 在裡面裝了滾筒輸送軌，把砲彈一盤一盤送到門外的小車上，小車由絞盤拉走。"""
    m = Depot(name); rnd = random.Random(4); F = 1.5; C = -.1                                     # F 正面牆的外面，C 門的中心
    # 覆土先算，後面的東西才知道要多高
    lift = mound(m, [(4.3, 2.95, .55), (3.25, 1.1, 2.55), (1.75, 1.1, 2.7), (-1.95, 1.1, 2.7), (-3.25, 1.1, 2.75), (-4.5, 3.05, .55), (-4.95, 2.6, 0)] + toe(0, -1.6, 5.25, 4.1, 158, 382, 13)[1:-1] + [(4.8, 2.4, 0)],
                 3.5, (-.5, -1.4), 4, room=(-1.95, 1.75, -2.35, 2.6), paths=[[(4.7, 1.6), (4.0, -.6), (2.6, -1.7), (1.1, -2.2), (-1.0, -1.5)]], bare=.06)
    m.new_body(link=True)
    with m.same():                                                                                # 正面牆：左右兩片加門楣
        for x0, x1 in ((-3.35, C - 1.15), (C + 1.15, 3.35)): hexa(m, [(x0, .8, -.4), (x1, .8, -.4), (x1, F, -.4), (x0, F, -.4)], [(x0, .8, 2.95), (x1, .8, 2.95), (x1, F, 2.95), (x0, F, 2.95)], CON[0])
        block(m, C - 1.15, C + 1.15, .8, F, 2.25, 2.95, CON[0])
    hexa(m, [(-3.6, .45, 2.8), (3.6, .45, 2.8), (3.6, F + .5, 2.86), (-3.6, F + .5, 2.86)], [(-3.6, .45, 3.24), (3.6, .45, 3.24), (3.6, F + .42, 3.12), (-3.6, F + .42, 3.12)], CON[2])      # 厚簷，頂面往外斜，雨水不會積
    for x, w, t in ((-3.0, .55, 2.75), (2.85, .55, 2.4)): hexa(m, [(x - w / 2, F - .1, -.4), (x + w / 2, F - .1, -.4), (x + w / 2, F + .75, -.4), (x - w / 2, F + .75, -.4)], [(x - w / 2, F - .1, t), (x + w / 2, F - .1, t), (x + w / 2, F + .15, t), (x - w / 2, F + .15, t)], CON[1])      # 扶壁
    wall(m, (3.1, 1.15), (4.45, 3.15), .5, -.5, 2.5, 1.0, CON[1]); wall(m, (-3.1, 1.15), (-4.65, 3.25), .5, -.5, 2.7, 1.05, CON[1])       # 翼牆
    block(m, C - 1.35, C + 1.35, .78, F + .9, -.2, .1, CON_D)                                  # 門口的地坪
    # 庫房裡面：五片牆圍起來，看進去才有深度
    with m.same():
        block(m, -1.9, 1.7, -2.3, -2.1, -.1, 2.5, INSIDE); block(m, -1.9, -1.7, -2.1, .8, -.1, 2.5, INSIDE); block(m, 1.5, 1.7, -2.1, .8, -.1, 2.5, INSIDE)
        block(m, -1.9, 1.7, -2.3, .8, 2.35, 2.55, INSIDE); block(m, -1.9, 1.7, -2.3, .82, -.2, .08, mul(INSIDE, .8))
    with m.iron():                                                                                # 左邊：砲彈躺著疊，彈尖朝門
        for r in range(4):
            box(m, (.98, .1, .1), (-1.08, .1, .11 + r * .27), WOOD_D, kind=WD); box(m, (.98, .1, .1), (-1.08, .5, .11 + r * .27), WOOD_D, kind=WD)
            for i in range(4): shell(m, (-1.44 + i * .24, -.02, .245 + r * .27), (0, 1, 0), .7, .1, n=6, plain=True)
    with m.iron():                                                                                # 右邊：藥筒架，底緣朝門
        for z in (.35, .85, 1.35): box(m, (.86, .5, .06), (.98, .42, z), STEEL_D, kind=STL); [case(m, (.68 + i * .3, .68, z + .15), (0, -1, 0), .34, .12, n=7) for i in range(3)]
        for sx in (.58, 1.38): box(m, (.06, .06, 1.8), (sx, .66, .95), STEEL_D, kind=STL)
    # 門：右扇整個推開靠在翼牆那一側，左扇半開，由推桿頂著
    for x, z0, z1, w in ((C - 1.1, .1, 2.3, .12), (C + 1.1, .1, 2.3, .12)): block(m, x - w / 2, x + w / 2, F - .12, F + .07, z0, z1, STEEL_D, STL)
    block(m, C - 1.18, C + 1.18, F - .12, F + .09, 2.17, 2.31, STEEL_D, STL)
    m.new_body(link=True)
    with m.iron():
        with m.at(C + 1.24, F + .16, .13, math.radians(74)): leaf(m, 1.1, 2.08, -1)
    with m.iron():
        with m.at(C - 1.24, F + .16, .13, math.radians(128)): leaf(m, 1.1, 2.08, 1)
        tube(m, [(-2.45, F - .05, 1.95), (-2.12, F + .4, 1.95)], [.09, .09], GREY, n=7, kind=STL); tube(m, [(-2.12, F + .4, 1.95), (-1.86, F + .74, 1.95)], [.05, .05], rgb(0xa9aca6), n=6, kind=STL)      # 開門的電動推桿
        box(m, (.3, .2, .36), (-2.48, F + .02, 1.95), GREY_D, kind=STL)
    # 輸送軌：滾筒、側板、腳架、馬達
    m.new_body(link=True)
    Y0, Y1, Z = -.7, 3.7, .82
    with m.iron():
        for sx in (-.36, .36): box(m, (.07, Y1 - Y0, .16), (C + sx, (Y0 + Y1) / 2, Z), GREY, kind=STL)
        with m.same(m.last * 10 + 9):
            for k in range(13): y = Y0 + .2 + k * .333; lathe(m, (C - .33, y, Z + .03), (1, 0, 0), [(0, .055, STEEL), (.66, .055, STEEL)], n=6)
        for y in (.55, 2.3, 3.5):
            for sx in (-.36, .36): box(m, (.08, .08, Z - .06), (C + sx, y, (Z - .06) / 2), GREY_D, kind=STL)
            box(m, (.72, .06, .07), (C, y, .3), GREY_D, kind=STL)
        box(m, (.74, .2, .06), (C, 2.9, .73), GREY_D, kind=STL); box(m, (.42, .52, .4), (C + .08, 2.9, .52), GREY_D, kind=1); lathe(m, (C + .29, 2.9, .5), (1, 0, 0), [(0, .13, GREY), (.2, .13, GREY)], n=8); box(m, (.09, .5, .62), (C + .44, 2.9, .62), YEL, kind=STL)      # 馬達、鏈條罩
    for y in (1.05, 2.15, 3.2):                                                                   # 托盤，一盤兩發
        with m.iron():
            box(m, (.6, .56, .05), (C, y, Z + .11), WOOD, kind=WD)
            for sx in (-.14, .14): shell(m, (C + sx, y - .35, Z + .245), (0, 1, 0), .7, .105)
    # 窄軌沿著正面走：接彈的小車停在輸送軌末端，空車在後面等，右邊的絞盤拉鋼索
    m.new_body(link=True)
    with m.at(-4.75, 4.5): track(m, 8.2)
    m.new_body()
    with m.at(C, 4.5):
        with m.iron(): trolley(m)
        with m.iron():
            for y in (-.24, .24): box(m, (1.5, .1, .12), (0, y, .69), WOOD, kind=WD)
            for i in range(4): shell(m, (-.45 + i * .27, -.36, .84), (0, 1, 0), .7, .105)
    m.new_body()
    with m.at(-3.35, 4.5, 0, .0):
        with m.iron(): trolley(m); [box(m, (.12, .8, .1), (x, 0, .68), WOOD, kind=WD) for x in (-.5, .1, .5)]
    m.new_body(link=True)
    block(m, 3.5, 4.8, 3.95, 5.15, -.3, .2, CON_D)
    with m.iron():
        for sy in (-.3, .24): box(m, (.62, .08, .62), (4.0, 4.45 + sy, .5), GREY_D, kind=STL)
        lathe(m, (4.0, 4.19, .55), (0, 1, 0), [(0, .3, GREY), (.06, .3, GREY), (.06, .19, STEEL_D), (.4, .19, STEEL_D), (.4, .3, GREY), (.46, .3, GREY)], n=10)
        lathe(m, (4.0, 4.72, .55), (0, 1, 0), [(0, .21, GREY), (.32, .21, GREY), (.4, .14, GREY_D)], n=8); box(m, (.42, .5, .44), (4.52, 4.45, .42), GREY, kind=1)
        tube(m, [(3.82, 4.5, .58), (C + 1.0, 4.5, .52)], [.022, .022], DARK, n=3, kind=0)          # 鋼索
    # 配電箱、電纜、鏡頭
    with m.iron():
        cabinet(m, 1.95, F, .95); cable(m, [(1.95, F + .1, 2.05), (1.95, F + .1, 2.6), (.35, F + .1, 2.6)]); cable(m, [(1.75, F + .14, .98), (1.75, F + .14, .06), (1.75, F + .5, .03)]); eye(m, C + .1, F + .2, 2.58)
    # 配套：左邊砲彈木箱，右邊藥筒，翼牆末端的沙包
    m.new_body(); crate(m, -2.55, 2.55, -.03, .1); crate(m, -2.6, 3.1, -.03, -.04, mul(WOOD, .9)); crate(m, -2.58, 2.8, .345, .06, mul(WOOD, 1.08))
    m.new_body(); basket(m, 2.45, 2.62, -.03, 4, .06)
    m.new_body(); basket(m, 2.6, 3.32, -.03, 3, -.1)
    m.new_body(link=True)
    bags(m, (-5.2, 3.3, 0), (-4.1, 3.62, 0), -.04, 3, rnd); bags(m, (3.95, 3.5, 0), (5.0, 3.2, 0), -.04, 3, rnd); bags(m, (-3.3, .85, 0), (-1.0, .85, 0), 3.16, 1, rnd)
    for x, y, h in ((-1.2, -1.4, .75), (1.3, -2.6, .55)):
        with m.iron(): vent(m, x, y, lift(x, y) - .3, h + .3, .16)
    with m.iron(): mast(m, 2.5, -.5, lift(2.5, -.5) - .3, 2.9)
    with m.same(BUSH): clump(m, (-3.4, -3.2, lift(-3.4, -3.2) - .05), .55, [mul(TURF[1], .85), mul(TURF[0], .9)], rnd, sub=1, sc=(1.2, 1, .8)); clump(m, (-2.9, -3.9, lift(-2.9, -3.9) - .02), .38, [mul(TURF[1], .8)], rnd, sub=1)
    return m

def bunker_b(name):
    """新的雙間庫（標準型 134）：平頂厚板、兩間各一道鋼門，中間防火隔牆伸出來。左間裝藥，鋼門關著，門前一道擋牆；右間彈體開著，屋頂的吊軌一路伸到門外的混凝土門型吊車，電動葫蘆正吊著一發 21 公分砲彈往小車上放。"""
    m = Depot(name); rnd = random.Random(11); F = 1.0; D = 1.75                                   # F 正面牆的外面，D 右門與吊軌的中心
    lift = mound(m, [(4.7, 2.45, .8), (4.15, .5, 2.6), (2.95, .5, 2.65), (.55, .5, 2.65), (-4.15, .5, 2.6), (-4.7, 2.45, .8), (-5.4, 2.0, 0)] + toe(.05, -1.7, 5.8, 4.1, 158, 382, 14)[1:-1] + [(5.4, 1.9, 0)],
                 3.85, (.6, -1.9), 11, room=(.55, 2.95, -1.75, 2.64), paths=[[(-5.0, .2), (-4.2, -1.2), (-3.0, -2.0), (-1.9, -1.6)]])
    m.new_body(link=True)
    with m.same():                                                                                # 正面牆：三片墩子加兩道門楣
        for x0, x1 in ((-4.3, -2.95), (-1.45, D - 1), (D + 1, 4.3)): hexa(m, [(x0, .1, -.4), (x1, .1, -.4), (x1, F, -.4), (x0, F, -.4)], [(x0, .1, 2.9), (x1, .1, 2.9), (x1, F, 2.9), (x0, F, 2.9)], CON[2])
        block(m, -2.95, -1.45, .1, F, 2.42, 2.9, CON[2]); block(m, D - 1, D + 1, .1, F, 2.45, 2.9, CON[2])
    hexa(m, [(-4.6, -.75, 2.82), (4.6, -.75, 2.82), (4.6, F + .5, 2.82), (-4.6, F + .5, 2.82)], [(-4.6, -.75, 3.55), (4.6, -.75, 3.55), (4.6, F + .22, 3.5), (-4.6, F + .22, 3.5)], CON[0])      # 七十公分厚的平頂板，前緣削斜
    wall(m, (-.3, .9), (-.3, 2.75), .55, -.4, 2.7, 1.75, CON[1])                                  # 兩間中間的防火隔牆
    wall(m, (4.1, .75), (4.72, 2.65), .5, -.5, 2.7, 1.15, CON[1]); wall(m, (-4.1, .75), (-4.72, 2.65), .5, -.5, 2.7, 1.15, CON[1])
    block(m, -2.95, -1.45, .1, .58, -.4, 2.5, INSIDE); block(m, -3.1, -1.3, .45, F + .7, -.2, .1, CON_D); block(m, D - 1.15, D + 1.15, .1, F + .45, -.3, .28, CON_D)      # 門檻：右間的地板高一階，和小車的平台差不多高
    with m.same():
        block(m, .6, 2.9, -1.7, -1.5, .0, 2.6, INSIDE); block(m, .6, .75, -1.5, .1, .0, 2.6, INSIDE); block(m, 2.75, 2.9, -1.5, .1, .0, 2.6, INSIDE)
        block(m, .6, 2.9, -1.7, .12, 2.48, 2.6, INSIDE); block(m, .6, 2.9, -1.7, .12, -.1, .26, mul(INSIDE, .8))
    with m.same():                                                                                # 兩側的牆往後延伸，平頂板的後角才有東西撐著
        block(m, -4.3, -3.4, -.7, .1, -.4, 2.9, CON[2]); block(m, 3.4, 4.3, -.7, .1, -.4, 2.9, CON[2])
    for x in (D - .67, D + .67):                                                                  # 右間：砲彈靠兩邊疊，中間留給吊鉤
        with m.iron():
            for r in range(3):
                box(m, (.62, .1, .1), (x, -.25, .31 + r * .33), WOOD_D, kind=WD)
                for i in range(2): shell(m, (x - .15 + i * .3, -.7, .485 + r * .33), (0, 1, 0), .95, .14, n=7, plain=True)
    for x0, x1, z1 in ((-2.95, -1.45, 2.42), (D - 1, D + 1, 2.45)):                                # 門框
        with m.same():
            y = .78 if x0 < 0 else F
            for x in (x0 + .05, x1 - .05): block(m, x - .06, x + .06, y - .1, y + .06, .1, z1, STEEL_D, STL)
            block(m, x0 - .02, x1 + .02, y - .1, y + .08, z1 - .1, z1 + .02, STEEL_D, STL)
    m.new_body(link=True)
    with m.iron():                                                                                # 左間的門關著：兩扇、一根橫的鎖桿、手輪
        for x, t, s in ((-2.86, 0, 1), (-1.54, math.pi, -1)):
            with m.at(x, .72, .12, t): leaf(m, .65, 2.18, s)
        box(m, (1.2, .1, .12), (-2.2, .97, 1.2), STEEL, kind=STL); lathe(m, (-2.2, 1.0, 1.2), (0, 1, 0), [(0, .2, STEEL_D), (.06, .2, STEEL_D)], n=10)
    with m.iron():
        with m.at(D + 1.1, F + .16, .3, math.radians(24)): leaf(m, .94, 2.1, -1)
    with m.iron():
        with m.at(D - 1.12, F + .16, .3, math.radians(86)): leaf(m, .94, 2.1, 1)
    # 混凝土門型吊車：兩根柱子、一根橫梁；吊軌從庫房屋頂一路伸出來，吊在橫梁底下
    P = 3.95
    for x, t in ((D - 1.25, 1), (D + 1.25, -1)):
        hexa(m, [(x - .24, P - .3, -.4), (x + .24, P - .3, -.4), (x + .24, P + .3, -.4), (x - .24, P + .3, -.4)], [(x - .2, P - .24, 2.6), (x + .2, P - .24, 2.6), (x + .2, P + .24, 2.6), (x - .2, P + .24, 2.6)], CON[1])
        x0, x1 = sorted((x + t * .18, x + t * .62)); lo = (2.05, 2.58) if t > 0 else (2.58, 2.05); y0, y1 = P - .2, P + .2                          # 梁柱交角的斜撐
        hexa(m, [(x0, y0, lo[0]), (x1, y0, lo[1]), (x1, y1, lo[1]), (x0, y1, lo[0])], [(x0, y0, 2.62), (x1, y0, 2.62), (x1, y1, 2.62), (x0, y1, 2.62)], CON[1])
    block(m, D - 1.6, D + 1.6, P - .27, P + .27, 2.56, 3.05, CON[0])
    m.new_body(link=True)
    with m.iron():
        box(m, (.24, 6.1, .06), (D, 1.65, 2.4), GREY, kind=STL); box(m, (.08, 6.1, .16), (D, 1.65, 2.32), GREY_D, kind=STL); box(m, (.24, 6.1, .06), (D, 1.65, 2.23), GREY, kind=STL)      # 工字鋼
        for y in (-1.0, P): box(m, (.34, .16, .2), (D, y, 2.49), GREY_D, kind=STL)
        box(m, (.34, .1, .34), (D, 4.66, 2.3), YEL, kind=STL)                                     # 端擋
    m.new_body(link=True)
    H = 2.62
    with m.iron():                                                                                # 電動葫蘆與吊著的 21 公分砲彈
        box(m, (.4, .34, .22), (D, H, 2.13), GREY_D, kind=STL); lathe(m, (D, H - .42, 1.93), (0, 1, 0), [(0, .17, GREY_D), (.1, .2, GREY), (.6, .2, GREY), (.6, .13, YEL), (.84, .13, YEL)], n=9)
        tube(m, [(D, H, 1.76), (D, H, 1.6)], [.035, .035], DARK, n=4, kind=STL); box(m, (.1, .74, .1), (D, H, 1.56), YEL, kind=STL)
        for y in (-.27, .22): lathe(m, (D, H + y - .03, 1.36), (0, 1, 0), [(0, .165, DARK), (.06, .165, DARK)], n=8)
        shell(m, (D, H - .5, 1.36), (0, 1, 0), .95, .14, n=9)
    # 窄軌正對右門：裝彈的小車自己會走，後面還有一台空的
    m.new_body(link=True)
    with m.at(D, 1.5, 0, math.pi / 2): track(m, 4.3)
    m.new_body()
    with m.at(D, H, 0, math.pi / 2):
        with m.iron(): trolley(m, motor=True); [box(m, (.12, .78, .12), (x, 0, .7), WOOD, kind=WD) for x in (-.1, .5)]
        with m.iron(): shell(m, (-.3, .21, .9), (1, 0, 0), .95, .14, n=9)
    m.new_body()
    with m.at(D, 4.7, 0, math.pi / 2):
        with m.iron(): trolley(m, motor=True); [box(m, (.12, .78, .12), (x, 0, .7), WOOD, kind=WD) for x in (-.1, .5)]
    # 左門正對的防爆擋牆：混凝土牆，外面堆土
    m.new_body(link=True)
    with m.same(): wall(m, (-4.95, 3.85), (-4.1, 3.85), .42, -.4, .7, 1.8, CON[2]); wall(m, (-4.1, 3.85), (-1.5, 3.85), .42, -.4, 1.8, 1.8, CON[2]); wall(m, (-1.5, 3.85), (-.55, 3.85), .42, -.4, 1.8, .7, CON[2])
    mound(m, [(-4.95, 3.95, .45), (-4.1, 3.95, 1.55), (-1.5, 3.95, 1.55), (-.55, 3.95, .45), (-.1, 4.2, 0), (-.35, 5.0, 0), (-1.2, 5.6, 0), (-2.8, 5.75, 0), (-4.5, 5.5, 0), (-5.2, 5.05, 0), (-5.35, 4.2, 0)], 1.75, (-2.8, 4.1), 23, steep=.95, bare=.12, tufts=9)
    # 配電箱、送風機、通風井、鏡頭
    m.new_body(link=True)
    with m.iron():
        cabinet(m, -1.02, F, .95, .66); cable(m, [(-1.02, F + .12, 2.05), (-1.02, F + .12, 2.68), (D - .1, F + .12, 2.68)]); cable(m, [(-1.2, F + .14, .98), (-1.2, F + .14, .02)])
        eye(m, D + .55, F + .22, 2.62)
    with m.iron(): eye(m, D - .55, P + .42, 2.8)
    with m.iron():                                                                                # 藥包怕潮：AI 加的送風機，風管接進左間的通風井
        box(m, (.95, .75, .62), (-3.3, .2, 3.8), GREY, kind=1); box(m, (.7, .06, .4), (-3.3, .6, 3.82), DARK, kind=4); lathe(m, (-2.86, .2, 3.86), (1, 0, 0), [(0, .17, GREY_D), (.62, .17, GREY_D)], n=7)
    for x, h in ((-1.95, .75), (2.2, .6)):
        block(m, x - .32, x + .32, -.12, .52, 3.4, 3.5 + h, CON[1])
        with m.iron(): vent(m, x, .2, 3.4 + h, .4, .2)
    with m.iron(): mast(m, 4.2, -.2, 3.5, 2.0)
    # 配套：木箱、藥筒、帆布蓋著的一堆
    m.new_body(); crate(m, -3.85, 1.75, -.03, 1.5); crate(m, -3.3, 1.9, -.03, 1.62, mul(WOOD, .9)); crate(m, -3.58, 1.82, .345, 1.55, mul(WOOD, 1.08))
    m.new_body(); crate(m, 2.92, 4.98, -.03, 1.52, mul(WOOD, .94)); crate(m, 2.95, 4.95, .345, 1.63)      # 剛卸下來、等空車來裝的
    m.new_body(); basket(m, -1.35, 3.2, -.03, 3, .05)
    m.new_body(link=True)
    box(m, (1.3, .95, .8), (-3.45, 3.05, .36), TARP, kind=CV, taper=.86, rot=(0, 0, .06)); bags(m, (4.35, 2.95, 0), (5.45, 2.6, 0), -.04, 3, rnd)
    return m

if __name__ == '__main__':
    export([bunker_a('ammo_bunker_a'), bunker_b('ammo_bunker_b')], 'railway')
