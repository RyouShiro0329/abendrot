# 戰艦的建模工具：基本形狀（全部用實船公尺寫）、艦體外形、各種砲座、小艇、救生筏、探照燈、吊車。船本身在 ships.py 與 ships_nevada.py，大版會動的砲座在 ships_guns.py 與 ships_nevada_guns.py。
# 尺寸只寫一份，匯出兩種大小：平常是搶灘過場遠景用的小版（一整塊艦體，砲塔另外幾個模型）；加上 -- --fine 是參戰用的大版（K＝.44，照區拆成獨立部位，多一層近看的細節）。
# 座標：x 左右（+x 是左舷）、y 向上（0＝水線）、z 往艦艏；s 從艦艏往後量。朝向 yaw：0＝艦艏、pi＝艦艉、pi/2＝左舷。
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

FINE = '--fine' in sys.argv                     # 大版
room = lambda small, fine: fine if FINE else small      # 大版的砲塔真的會轉：照本體的旋轉半徑把擋路的東西挪開（小版砲塔不轉，維持原樣）
K = .44 if FINE else .2053                      # 縮小比例。小版 251 公尺變 51 公尺，擺在 200 公尺外看起來像 970 公尺外的實船；大版變 110 公尺
PLAIN, ARMOR, STL, GRILLE, WD, CLOTH, PAINT = 0, 1, 2, 4, 5, 6, 7        # 材質種類（shaders/unit.gdshader）
DARK, STEEL, RUST, RED = rgb(0x26282a), rgb(0x44474a), rgb(0x6a4a38), rgb(0x5f372e)
TEAK = [rgb(c) for c in (0x9a845f, 0x8d7856, 0xa48e69)]                  # 柚木甲板：三種深淺的木條
BOAT, KEEL, CANVAS, BOOT = rgb(0x9aa0a3), rgb(0x4a5258), rgb(0x8d8468), rgb(0x33373a)
RAFT, NET, GLASS, STREAK = rgb(0x8f866e), rgb(0x5a5446), rgb(0xb9b48f), rgb(0x5d4638)

def P(x, y, z): return V((x * K, -z * K, y * K))

class Ship(Model):
    """一整艘船：每個零件記著屬於哪一區。小版全部合成一個模型；大版照區拆開（zone＝艦體、艦橋、煙囪…），會動的東西只記位置（mounts），模型另外做"""
    def __init__(self, name): super().__init__(name); self.zone = 'hull'; self.zones = []; self.mounts = []
    def add(self, *a, **k): super().add(*a, **k); self.zones.append(self.zone)
    def mount(self, kind, x, y, z, yaw=0., on=None, **more):
        self.mounts.append(dict(kind=kind, at=[round(v * K, 4) for v in (x, y, z)], yaw=round(yaw, 4), on=on or self.zone, **more))
    def split(self):
        """[(區名, 模型)…]：陰影照整艘船一起算，拆開的地方也有前後層次"""
        out = []
        for z in dict.fromkeys(self.zones):
            q = Model(z); q.around = self.parts; q.parts = [p for p, k in zip(self.parts, self.zones) if k == z]; q.bodies = [0] * len(q.parts); out.append((z, q))
        return out
    def solids(self, zone, least=1.3):
        """命中用的簡單外形：只留這一區裡三個方向都超過 least 公尺的大塊，欄杆、舷窗、管線都不算"""
        vs = []; fs = []
        for (v, f, *_), k in zip(self.parts, self.zones):
            if k != zone or id(v) in PLATES or min(max(p[i] for p in v) - min(p[i] for p in v) for i in range(3)) < least * K: continue
            n = len(vs); vs += [(round(p.x, 3), round(p.z, 3), round(-p.y, 3)) for p in v]; fs += [(n + a, n + c, n + b) for a, b, c in f]
        return [c for t in fs for i in t for c in vs[i]]

    def shade(self, zone):
        """投影用的外形：只留大塊與平台，表面往內縮幾公分。光線幾乎貼著牆面時，用原本的模型投影會在自己身上印出一條條斜紋；欄杆、爬梯這些細東西的影子也只是雜點"""
        out = []
        for (v, f, *_), k in zip(self.parts, self.zones):
            if id(v) in PLATES: continue
            size = sorted(max(p[i] for p in v) - min(p[i] for p in v) for i in range(3))
            if k != zone or size[1] < 1.2 * K: continue
            key = lambda p: tuple(round(c, 3) for c in p); push = {}
            for a, b, c in f:
                n = (v[b] - v[a]).cross(v[c] - v[a])
                if n.length < 1e-9: continue
                for i in (a, b, c): push.setdefault(key(v[i]), set()).add(tuple(round(q, 2) for q in n.normalized()))
            inset = min(.07, size[0] * .2)
            def moved(p):
                n = sum((V(q) for q in push.get(key(p), ())), V((0, 0, 0))); return p - n.normalized() * inset if n.length > .1 else p
            q = [moved(p) for p in v]; out += [round(x, 3) for a, b, c in f for i in (a, c, b) for x in (q[i].x, q[i].z, -q[i].y)]
        return out

def buried(q, near):
    """q 有沒有埋在 near 的哪個封閉零件裡面。near＝[(外框低角, 外框高角, 射線樹, 頂點)…]"""
    for lo, hi, tree, _ in near:
        if any(q[i] < lo[i] or q[i] > hi[i] for i in range(3)): continue
        o = q.copy(); d = V((.137, .291, .947)).normalized(); n = 0
        while n < 60:
            h = tree.ray_cast(o, d)
            if h[0] is None: break
            n += 1; o = h[0] + d * 1e-5
        if n % 2: return True
    return False

def trim(m):
    """看不到的面不畫：整片都埋在別的零件裡面的三角形（箱子的底、管子插進牆裡的那一頭、甲板底下的艦體頂面）拿掉。外觀不變，大版省下四分之一的面"""
    around = getattr(m, 'around', m.parts); solids = []
    for v, f, *_ in around:
        if v and id(v) not in PLATES: solids.append(([min(p[i] for p in v) for i in range(3)], [max(p[i] for p in v) for i in range(3)], BVHTree.FromPolygons(v, f), v))
    out = []
    for verts, faces, cols, *rest in m.parts:
        if id(verts) in PLATES:                 # 舷窗：背面貼著牆，不畫
            a, b = PLATES[id(verts)][1:]; keep = [f for i, f in enumerate(faces) if i % (a + b) < a]; used = {i: k for k, i in enumerate(i for f in keep for i in f)}
            if keep: out.append(([verts[i] for i in used], [[used[i] for i in f] for f in keep], [cols[i] for i in used], *rest))
            continue
        lo = [min(p[i] for p in verts) for i in range(3)]; hi = [max(p[i] for p in verts) for i in range(3)]
        near = [s for s in solids if s[3] is not verts and all(s[0][i] <= hi[i] and s[1][i] >= lo[i] for i in range(3))]; keep = []
        for f in faces:
            a, b, c = (V(verts[i]) for i in f); n = (b - a).cross(c - a)
            if n.length < 1e-9: continue
            n = n.normalized() * .004; k = max(2, min(14, int(max((b - a).length, (c - b).length, (a - c).length) / .25)))
            pts = [a + (b - a) * (i + .02 * (1 - 3 * i / k)) / k + (c - a) * (j + .02 * (1 - 3 * j / k)) / k for i in range(k + 1) for j in range(k + 1 - i)]
            if not all(buried(p + n, near) for p in pts): keep.append(f)
        used = {i: k for k, i in enumerate(dict.fromkeys(i for f in keep for i in f))}
        if keep: out.append(([verts[i] for i in used], [[used[i] for i in f] for f in keep], [cols[i] for i in used], *rest))
    return out

def table(rows):
    """折線表：[(位置, 數值)…] → 可以查任何位置的函式"""
    def f(t):
        if t <= rows[0][0]: return rows[0][1]
        for (a, u), (b, v) in zip(rows, rows[1:]):
            if t <= b: return u + (v - u) * (t - a) / (b - a)
        return rows[-1][1]
    return f

# ---- 基本形狀（實船公尺） ----

def solid(m, verts, faces, cols, kind=PAINT, soft=()):
    """封閉的零件：面自動轉成朝外。cols 是一個顏色或每面一個；soft 是要平滑相接的面（同一批弧面），其他面都是硬邊。"""
    seen = {}; ids = []; b = bmesh.new()
    for v in verts:                                # 位置重疊的頂點併成一個，高度是零的色帶才不會破洞
        k = tuple(round(c, 3) for c in v)
        if k not in seen: seen[k] = b.verts.new(P(*v))
        ids.append(seen[k])
    many = isinstance(cols, list); soft = set(soft); have = set()
    for i, f in enumerate(faces):
        ring = [v for j, v in enumerate(ids[k] for k in f) if v is not ids[f[j - 1]]]
        key = frozenset(id(v) for v in ring)
        if len(set(ring)) < 3 or key in have: continue
        have.add(key); b.faces.new(ring).material_index = i
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.triangulate(b, faces=b.faces[:])
    b.verts.index_update(); vs = []; cs = []; fs = []; at = {}
    for f in b.faces:
        i = f.material_index; col = cols[i] if many else cols; tri = []
        for v in f.verts:
            k = (v.index, col) if i in soft else (v.index, f.index, i, len(fs))
            if k not in at: at[k] = len(vs); vs.append(v.co.copy()); cs.append(col)
            tri.append(at[k])
        fs.append(tri)
    b.free(); m.add(vs, fs, cs, kind, smooth=True)

def sweep(m, rings, col, kind=PAINT, soft=False):
    """一圈一圈接起來、頭尾封口：rings＝[[(x, y, z)…]…]"""
    n = len(rings[0]); vs = [p for r in rings for p in r]; k = len(rings) - 1
    fs = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(k) for i in range(n)]
    solid(m, vs, fs + [list(range(n)), [k * n + i for i in range(n)]], col, kind, range(k * n) if soft else ())

def prism(m, plan, y0, y1, col, roof=None, top=1., kind=PAINT, soft=False, lift=None):
    """平面圖 plan＝[(x, z)…] 往上拉成的一層甲板室。top＝頂面縮放、roof＝頂面顏色、lift(z)＝頂面隨前後位置加高"""
    n = len(plan); cx = sum(p[0] for p in plan) / n; cz = sum(p[1] for p in plan) / n; lift = lift or (lambda z: 0.)
    vs = [(x, y0, z) for x, z in plan] + [(cx + (x - cx) * top, y1 + lift(z), cz + (z - cz) * top) for x, z in plan]
    fs = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n)), list(range(n, n * 2))]
    solid(m, vs, fs, [col] * (n + 1) + [roof or col], kind, range(n) if soft else ())

def oval(x, z, rx, rz, n=12): return [(x + rx * math.cos((i + .5) / n * math.tau), z + rz * math.sin((i + .5) / n * math.tau)) for i in range(n)]

def post(m, x, z, y0, y1, r, col, r1=None, roof=None, n=12, kind=PAINT):
    prism(m, oval(x, z, r, r, n), y0, y1, col, roof, (r1 or r) / r, kind, True)

def block(m, size, at, col, kind=PAINT, rot=(0, 0, 0), taper=1.):
    box(m, (size[0] * K, size[2] * K, size[1] * K), P(*at), col, rot=(rot[0], -rot[2], rot[1]), kind=kind, taper=taper)

class At:
    """局部座標：放在 (x, y, z)、朝 yaw。呼叫時給（左, 上, 前）"""
    def __init__(self, x, y, z, yaw=0.): self.o = (x, y, z); self.yaw = yaw; self.c, self.s = math.cos(yaw), math.sin(yaw)
    def __call__(self, u, v, w): return (self.o[0] + u * self.c + w * self.s, self.o[1] + v, self.o[2] - u * self.s + w * self.c)

def slab(m, f, size, at, col, kind=PAINT, taper=1.): block(m, size, f(*at), col, kind, (0, f.yaw, 0), taper)

def rod_steps(m, f, u, v, w, rows, col, lift=0., n=6, kind=STL):
    """粗細分段的砲管：rows＝[(離起點幾公尺, 半徑)…]，lift＝仰角"""
    tube(m, [P(*f(u, v + d * math.sin(lift), w + d * math.cos(lift))) for d, _ in rows], [r * K for _, r in rows], col, n=n, kind=kind)

def bar(m, a, b, r, col, r1=None, kind=STL, n=5): tube(m, [P(*a), P(*b)], [r * K, (r1 or r) * K], col, n=n, kind=kind)

def dome(m, x, y, z, r, col, tall=1., n=10, kind=PAINT, drop=.5):
    """圓頂（測距儀罩、探照燈罩）：下面接一小截直筒，埋進底座"""
    rows = [(r, y - drop)] + [(r * math.cos(a), y + r * tall * math.sin(a)) for a in (0., .5, .95, 1.35)]
    sweep(m, [[(x + q * math.cos(i / n * math.tau), h, z + q * math.sin(i / n * math.tau)) for i in range(n)] for q, h in rows], col, kind, True)

PLATES = {}                                     # 舷窗零件的頂點清單 → 一片有幾個面（先是看得到的，再來是貼著牆的背面；背面大版不匯出）
def studs(m, spots, col=DARK, size=.42):
    """舷窗：spots＝[(x, y, z, 朝哪一邊[, 牆面往前斜幾弧度])…]。這裡只登記；船做完以後 seat_ports 才量牆面真正在哪裡、朝哪裡，貼上去。
    全部算同一個零件，遠看才不會每個窗都描一圈線"""
    b = len(m.parts); m.add([], [], [], PLAIN); m.__dict__.setdefault('studs', []).append((b, spots, col, size)); return b

class Wall:
    """做完的整艘船，用來找牆面：port 把一個舷窗貼到 spot 附近朝外的第一片牆上"""
    def __init__(self, m):
        vs = []; fs = []; self.solids = []
        for v, f, *_ in m.parts:
            if not v or id(v) in PLATES: continue
            n0 = len(vs); vs += v; fs += [[n0 + i for i in q] for q in f]; self.solids.append(([min(p[i] for p in v) for i in range(3)], [max(p[i] for p in v) for i in range(3)], BVHTree.FromPolygons(v, f), v))
        self.tree = BVHTree.FromPolygons(vs, fs); self.done = []
    def port(self, spot, r, n, clear):
        """照當地牆面的法線擺，外框每一點都在牆外至少 clear。回傳 (dict(at, n, rim), 哪裡不行)"""
        x, y, z, sd, *lean = spot; q = lean[0] if lean else 0.; o = P(x, y, z); d = V((sd * math.cos(q), -math.sin(q), 0)); hits = []; a = o + d * .3 * K; left = 1. * K
        while left > 0:
            h = self.tree.ray_cast(a, -d, left)
            if h[0] is None: break
            if h[1].dot(d) > .3: hits.append(h)
            left -= h[3] + 1e-4; a = h[0] - d * 1e-4
        if not hits: return None, '附近沒有牆'
        c, nor = hits[0][0], hits[0][1].normalized(); spread = [(0., 0.)] + [(k * math.cos(i / 12 * math.tau), k * math.sin(i / 12 * math.tau)) for k in (.55, 1.) for i in range(12)]
        for turn in range(3):                                            # 窗跨在兩片牆面的接縫上：取平均的方向
            up = (V((0, 0, 1)) - nor * nor.z).normalized(); side = up.cross(nor)
            got = [self.tree.ray_cast(c + (side * u + up * w) * r + nor * .2 * K, -nor, .6 * K) for u, w in spread]
            if any(h[0] is None for h in got): return None, '有一角懸在牆外'
            if turn < 2: nor = sum((h[1] for h in got), V((0, 0, 0))).normalized()
        high = [(h[0] - c).dot(nor) for h in got]; c = c + nor * (max(high) + clear)
        if max(high) - min(high) > .1 * K: return None, '牆面不平，差 %.2f 公尺' % ((max(high) - min(high)) / K)
        rim = [c + (side * math.cos((i + .5) / n * math.tau) + up * math.sin((i + .5) / n * math.tau)) * r for i in range(n)]; p = dict(at=c, n=nor, rim=rim)
        return p, self.blocked(p) or ('和別的舷窗太近' if any((c - q).length < r + s + .3 * K for q, s in self.done) else '')
    def blocked(self, p):
        """外框與中心有沒有埋在別的零件裡、前面 30 公分內有沒有東西擋著、背後 15 公分內是不是牆"""
        c = p['at']; pts = [c] + [c + (a + (b - a) * i / 4 - c) * k for k in (.35, .7, 1.) for a, b in zip(p['rim'], p['rim'][1:] + p['rim'][:1]) for i in range(4)]; near = [s for s in self.solids if all(s[0][i] < c[i] + K and s[1][i] > c[i] - K for i in range(3))]
        if any(buried(q, near) for q in pts): return '埋在別的零件裡'
        if any(self.tree.ray_cast(q, p['n'], .3 * K)[0] for q in pts): return '被前面的東西擋住'
        return '離牆太遠' if any(self.tree.ray_cast(q, -p['n'], .15 * K)[0] is None for q in pts) else ''

def seat_ports(m):
    """把登記的舷窗貼到牆上，整個外框都在牆外（主人 2026-12-29：船殼是斜的，正對左右舷擺會有一角陷進去，看起來像缺角的三角形）。
    位置不乾淨（被箱子、門、砲座蓋到，或跨在轉角上）就沿著牆前後挪，上下一組的一起挪；兩公尺內都不行就不畫。
    大版是貼在牆外 2 公分的六角片（背面往牆裡收成淺錐，零件才是封閉的）；小版是凸出來的小四角錐，隔兩百公尺才看得到。回傳 [dict(at, n, rim)…]（縮小後的 Blender 座標）與沒畫的清單"""
    wall = Wall(m); out = []; lost = []; moved = 0; n = 6 if FINE else 4
    for part, spots, col, size in m.__dict__.get('studs', []):
        V_ = []; F_ = []; r = size * (.55 if FINE else .6) * K; sets = {}
        for q in spots: sets.setdefault((q[0], q[2], q[3:]), []).append(q)
        for (x, z, face), rows in sets.items():
            sd, lean = face[0], face[1] if len(face) > 1 else 0.; why = ''
            for d in [0.] + [s * k * .4 for k in range(1, 6) for s in (1, -1)]:
                got = [wall.port((x - sd * math.sin(lean) * d, y, z + math.cos(lean) * d, *face), r, n, (.045 if FINE else .03) * K) for _, y, *_ in rows]
                if not any(b for _, b in got): break
                why = why or next(b for _, b in got if b)
            else: lost.append('(%.1f, %.1f, %.1f) %s' % (x, rows[0][1], z, why)); continue
            moved += d != 0.
            for p, _ in got:
                ring = p['rim'] + [p['at'] + p['n'] * (-.12 if FINE else .2) * K]; flat = [[0, i, i + 1] for i in range(1, n - 1)]; cone = [[i, (i + 1) % n, n] for i in range(n)]; turned = lambda fs: [f[::-1] for f in fs]
                for f in flat + turned(cone) if FINE else cone + turned(flat): b = len(V_); V_ += [ring[i] for i in f]; F_.append([b, b + 1, b + 2])          # 每一面各有自己的頂點，才是硬邊
                out.append(p); wall.done.append((p['at'], r))
        m.parts[part] = (V_, F_, [col] * len(V_)) + m.parts[part][3:]; PLATES[id(V_)] = (V_, n - 2, n) if FINE else (V_, n, n - 2)
    print('　舷窗', m.name, len(out), '個，挪開', moved, '組，沒畫', len(lost), '組：', '；'.join(lost), flush=True); return out

def check_ports(m, ports):
    """全部貼好之後再看一次：每個舷窗整片露在牆外"""
    wall = Wall(m); return ['%s %s' % ('(%.1f, %.1f, %.1f)' % (p['at'].x / K, p['at'].z / K, -p['at'].y / K), b) for p in ports for b in [wall.blocked(p)] if b]

def group(m, start, like=None):
    """從第 start 個零件起全部用同一個編號：細碎的小東西之間不描線，遠看才不會糊成一團黑。like＝跟哪個零件同號（貼在牆上的門、窗、鏽痕跟著牆）"""
    g = m.parts[start if like is None else like][4]
    for i in range(start, len(m.parts)): m.parts[i] = m.parts[i][:4] + (g,) + m.parts[i][5:]

def lattice(m, a, b, w, col, bays=6, r=.13, wide=0., kind=STL):
    """吊桿：上下弦桿夾斜撐；wide＞0 時左右各一片，成為立體桁架"""
    s = len(m.parts); a, b = V(a), V(b); up = V((0, w, 0)); d = (b - a).cross(up); d = d.normalized() * wide / 2
    for o, k in ((d, 1), (-d, -1)) if wide else ((d, 1),):
        bar(m, a - up / 2 + o, b - up * .15 + o * .4, r, col, kind=kind, n=4); bar(m, a + up / 2 + o, b + up * .15 + o * .4, r, col, kind=kind, n=4)
        for i in range(bays):
            p, q = a.lerp(b, i / bays) + o * (1 - .6 * i / bays), a.lerp(b, (i + 1) / bays) + o * (1 - .6 * (i + 1) / bays); wp, wq = 1 - .7 * i / bays, 1 - .7 * (i + 1) / bays; sg = k if i % 2 else -k
            bar(m, p - up / 2 * wp * sg, q + up / 2 * wq * sg, r * .7, col, kind=kind, n=3)
    group(m, s)

def well(m, x, z, y0, y1, r, col, n=24, wall=.55, deep=1.3, foot=None):
    """砲塔底下的座圈：外圈、頂面的滾道、凹下去的井底。砲塔打掉以後看到的是這個，不是一片平蓋子"""
    ring = lambda q, y: [(x + q * math.cos(i / n * math.tau), y, z + q * math.sin(i / n * math.tau)) for i in range(n)]
    foot = foot or r; rings = [ring(foot, y0), ring(r, y1), ring(r - wall, y1), ring(r + (foot - r) * deep / (y1 - y0) - wall, y1 - deep)]; vs = [p for g in rings for p in g]
    fs = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(3) for i in range(n)]
    solid(m, vs, fs + [list(range(n)), [3 * n + i for i in range(n)]], [col] * n + [STEEL] * n + [RUST] * n + [col, DARK], PAINT, range(n))
    if r > 3.: post(m, x, z, y1 - deep - .1, y1 - deep + min(.5, deep * .6), r * .34, RUST, n=8, roof=DARK)

def collar(m, rows, x, y, col, n=9):
    """砲塔正面砲口的護圈：外圈一圈一圈接起來，中間是黑的砲眼（砲管打掉以後看到的洞）。rows＝[(前後位置, 半徑, 高低差)…]"""
    vs = [(x + r * math.cos(i / n * math.tau), y + h + r * math.sin(i / n * math.tau), z) for z, r, h in rows for i in range(n)]; k = len(rows) - 1
    solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(k) for i in range(n)] + [list(range(n)), [k * n + i for i in range(n)]], [col] * (n * k + 1) + [DARK], PAINT, range(k * n))

def rail(m, pts, col, h=1.05, step=3.4, like=None, wires=2, shut=False):
    """欄杆：沿折線一根一根的尖柱（四個面）與橫索。比實物粗一點，近看才看得到、遠看不會閃"""
    a = len(m.parts); pts = [V(p) for p in pts] + ([V(pts[0])] if shut else []); vs = []; fs = []; left = 0.
    for p, q in zip(pts, pts[1:]):
        L = (q - p).length; d = left
        while d < L:
            o = p.lerp(q, d / max(L, 1e-6)); n = len(vs); vs += [tuple(o + V((.1 * math.cos(b), -.12, .1 * math.sin(b)))) for b in (0., 2.1, 4.2)] + [tuple(o + V((0, h + .06, 0)))]; fs += [[n, n + 1, n + 2], [n, n + 1, n + 3], [n + 1, n + 2, n + 3], [n + 2, n, n + 3]]; d += step
        left = d - L
    if vs: solid(m, vs, fs, col, STL)
    for w in range(wires): tube(m, [P(*(p + V((0, h * (1. - w * .48), 0)))) for p in pts], [.065 * K] * len(pts), col, n=3, kind=STL)
    group(m, a, like)

def wall_bits(m, Z, w, rows, like, col=DARK, kind=PLAIN, sides=(-1, 1)):
    """貼在側牆上的門、櫃子、百葉：w(s)＝這面牆離中線多遠；rows＝[(離艦艏幾公尺, 中心高度, 凸出, 高, 長[, 顏色, 材質])…]，跟牆同號不描線"""
    a = len(m.parts)
    for s, y, o, h, L, *c in rows:
        for sd in sides: block(m, (o + .4, h, L), (sd * (w(s) + o / 2 - .2), y, Z(s)), c[0] if c else col, c[1] if len(c) > 1 else kind, (0, sd * math.atan2(w(s - .5) - w(s + .5), 1.), 0))
    group(m, a, like)

def doors(m, Z, w, rows, like, col, sides=(-1, 1)):
    """水密門：門框、門板、上下兩支門閂。rows＝[(離艦艏幾公尺, 甲板高度)…]"""
    wall_bits(m, Z, w, [(s, y + 1.05, .07, 2.1, 1.15, col, PAINT) for s, y in rows] + [(s, y + 1.05, .13, 1.8, .85, DARK, PLAIN) for s, y in rows], like, sides=sides)

def twin_ports(m, Z, w, rows, like, sides=(-1, 1), size=.3, gap=.85):
    """上下兩個一組的舷窗（俾斯麥的甲板室到處都是）"""
    studs(m, [(sd * w(s), y + d, Z(s), sd) for s, y in rows for d in (0., gap) for sd in sides], size=size); group(m, len(m.parts) - 1, like)

def lifebuoy(m, f, r=.42):
    """救生圈：紅色的八角圈，掛在牆上或欄杆上"""
    n = 7; q = [[f(k * math.cos(i / n * math.tau), k * math.sin(i / n * math.tau), d) for i in range(n)] for k, d in ((r, 0.), (r, .16), (r * .55, .16), (r * .55, 0.))]
    vs = [p for g in q for p in g]; solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) % 4 * n + (i + 1) % n, (j + 1) % 4 * n + i] for j in range(4) for i in range(n)], rgb(0x9c3b2c), PAINT, range(4 * n))

def drum(m, x, y, z, r, w, col, yaw=0.):
    """大電纜輪：兩片輪緣、纏滿的電纜、兩側三角形的支架"""
    a = len(m.parts); f = At(x, y, z, yaw); rows = [(-w / 2, r), (-w / 2 + .12, r), (-w / 2 + .13, r * .8), (w / 2 - .13, r * .8), (w / 2 - .12, r), (w / 2, r)]
    tube(m, [P(*f(d, r + .15, 0)) for d, _ in rows], [q * K for _, q in rows], col, n=9, kind=PAINT)
    for sd in (-1, 1): slab(m, f, (.16, r + .3, r * .9), (sd * (w / 2 + .12), r * .5, 0), STEEL, taper=.3)
    group(m, a)

def screw(m, x, y, z, r, col, hub, blades=3, turn=0.):
    """螺旋槳：輪轂、後面的整流尖、幾片扭過的槳葉（有厚度）"""
    a = len(m.parts); tube(m, [P(x, y, z + d) for d in (hub * 1.6, hub * .8, -hub * .8, -hub * 2.6)], [q * K for q in (hub * .8, hub, hub * .9, .05)], col, n=8, kind=STL)
    for i in range(blades):
        q = turn + i / blades * math.tau; e = V((math.cos(q), math.sin(q), 0)); t = V((-math.sin(q), math.cos(q), 0)); vs = []
        for d, w, k in ((hub * .7, .3, .9), (r * .62, .66, .54), (r, .2, .3)):
            for s, o in ((-1, -.07), (1, -.07), (1, .07), (-1, .07)): p = V((x, y, z)) + e * d + (t * math.cos(k) + V((0, 0, 1)) * math.sin(k)) * s * w * r * .55 + (V((0, 0, 1)) * math.cos(k) - t * math.sin(k)) * o; vs.append(tuple(p))
        solid(m, vs, [[j * 4 + c, j * 4 + (c + 1) % 4, j * 4 + 4 + (c + 1) % 4, j * 4 + 4 + c] for j in range(2) for c in range(4)] + [[0, 1, 2, 3], [8, 9, 10, 11]], col, STL)
    group(m, a)

def launch(m, x, y, z, L, w, h, col, yaw=0., cabin=True):
    """汽艇、交通艇：深色船底、淺色乾舷、木甲板；cabin＝有艙房，沒有就是蓋著帆布的划艇。y 是龍骨高度"""
    f = At(x, y, z, yaw); n0 = len(m.parts); vs = []; fs = []; cs = []
    st = [(-.5, .62, .98), (-.3, .92, .92), (0., 1., .9), (.24, .86, .95), (.4, .5, 1.03), (.5, .06, 1.12)]
    for t, k, e in st:
        half = [(w * .06, 0. if t < .4 else h * .3), (w * .4 * k, h * .42), (w * .5 * k, h * e)]
        vs += [f(u, v, L * t) for u, v in half] + [f(-u, v, L * t) for u, v in half[::-1]]
    for j in range(5):
        for i in range(6): fs.append([j * 6 + i, j * 6 + (i + 1) % 6, (j + 1) * 6 + (i + 1) % 6, (j + 1) * 6 + i]); cs.append((KEEL, col, TEAK[0], col, KEEL, KEEL)[i])
    solid(m, vs, fs + [list(range(6)), [30 + i for i in range(6)]], cs + [col, col], PAINT)
    if cabin:
        slab(m, f, (w * .66, h * .75, L * .2), (0, h * 1.2, L * .12), TEAK[1], WD, .86); slab(m, f, (w * .7, h * .28, L * .15), (0, h * 1.32, L * .13), DARK, PLAIN)
        slab(m, f, (w * .6, h * .4, L * .26), (0, h * 1.05, -L * .16), CANVAS, CLOTH, .8)
    else: sweep(m, [[f(-w * .38, h * .8, L * t), f(w * .38, h * .8, L * t), f(0, h * 1.35, L * t)] for t in (-.42, .3)], CANVAS, CLOTH)
    group(m, n0)

def raft(m, c, u, v, L, W, r=.28, col=None):
    """卡利救生筏：扁長的一圈浮筒，中間是深色的網底。c 中心、u 長軸方向、v 短軸方向"""
    c, u, v = V(c), V(u).normalized(), V(v).normalized(); up = u.cross(v); vs = []; n = 8; col = col or RAFT
    for i in range(n):
        a = (i + .5) / n * math.tau; k = math.copysign(abs(math.cos(a)) ** .6, math.cos(a)), math.copysign(abs(math.sin(a)) ** .6, math.sin(a))
        d = (u * math.cos(a) + v * math.sin(a)).normalized(); o = c + u * k[0] * (L / 2 - r) + v * k[1] * (W / 2 - r)
        vs += [tuple(o + d * r * math.cos(b) + up * r * math.sin(b)) for b in (.5, 2.64, 4.71)]
    s = len(m.parts)
    solid(m, vs, [[i * 3 + j, i * 3 + (j + 1) % 3, (i + 1) % n * 3 + (j + 1) % 3, (i + 1) % n * 3 + j] for i in range(n) for j in range(3)], col, CLOTH, range(n * 3))
    q = lambda a, b, h: tuple(c + u * a * (L / 2 - r) + v * b * (W / 2 - r) + up * h)
    sweep(m, [[q(-.8, -.8, h), q(.8, -.8, h), q(.8, .8, h), q(-.8, .8, h)] for h in (-.06, .06)], NET, PLAIN); group(m, s)

def vent(m, x, y, z, h, r, col, n=5 if FINE else 6):
    """蘑菇頭通風筒"""
    s = len(m.parts); post(m, x, z, y - .2, y + h, r, col, n=n); post(m, x, z, y + h - .1, y + h + r * .8, r * 1.7, col, r * .9, n=n); group(m, s)

def bitts(m, x, y, z, col, yaw=0.):
    """纜樁：一塊底板上兩根短柱"""
    s = len(m.parts); f = At(x, y, z, yaw); slab(m, f, (.9, .3, 2.2), (0, .1, 0), col)
    for d in (-.65, .65): q = f(0, 0, d); post(m, q[0], q[2], y + .1, y + .95, .34, col, .4, n=5)
    group(m, s)

def hatch(m, x, y, z, w, d, col, lid, h=.7, yaw=0.):
    """艙口：圍板加一片略大的蓋子"""
    s = len(m.parts); f = At(x, y, z, yaw); slab(m, f, (w, h, d), (0, h / 2 - .1, 0), col); slab(m, f, (w * 1.14, .22, d * 1.1), (0, h, 0), lid); group(m, s)

def reel(m, x, y, z, r, w, col, yaw=0.):
    """纜索捲盤：兩片圓盤夾著纜索"""
    f = At(x, y, z, yaw); rows = [(-w / 2, r), (-w / 2 + .14, r), (-w / 2 + .15, r * .62), (w / 2 - .15, r * .62), (w / 2 - .14, r), (w / 2, r)]
    s = len(m.parts); tube(m, [P(*f(d, r, 0)) for d, _ in rows], [q * K for _, q in rows], col, n=7, kind=PAINT)
    for sd in (-1, 1): slab(m, f, (.2, r * 1.35, r * .7), (sd * (w / 2 + .1), -r * .5, 0), STEEL)      # 兩側的支架從甲板撐到輪軸
    group(m, s)

def lamp(m, f, r, col):
    """探照燈：圓筒燈身、玻璃、U 形架"""
    s = len(m.parts); rows = [(-r * .95, r * .5), (-r * .6, r * .95), (r * .6, r * 1.08), (r * .8, r * 1.08)]
    tube(m, [P(*f(0, r * 1.45, d)) for d, _ in rows], [q * K for _, q in rows], col, n=8, kind=PAINT)
    tube(m, [P(*f(0, r * 1.45, r * .7)), P(*f(0, r * 1.45, r * .86))], [r * .9 * K] * 2, GLASS, n=8, kind=PLAIN)
    for sd in (-1, 1): slab(m, f, (r * .2, r * 1.5, r * .7), (sd * r * 1.14, r * .8, 0), col)
    slab(m, f, (r * 2.5, r * .3, r * .9), (0, r * .1, 0), col); group(m, s)

def stairs(m, a, b, w, col, steps=5):
    """斜梯：兩側梯樑、幾片踏板。a 下端、b 上端"""
    s = len(m.parts); a, b = V(a), V(b); d = (b - a); side = V((d.z, 0, -d.x)).normalized() * w / 2; yaw = math.atan2(d.x, d.z)
    for k in (-1, 1): bar(m, a + side * k, b + side * k, .14, col, n=4)
    for i in range(steps): p = a.lerp(b, (i + .5) / steps); block(m, (w, .14, .42), tuple(p), col, rot=(0, yaw, 0))
    group(m, s)

def rungs(m, x, y0, y1, z, yaw, col, w=.7, n=4):
    """貼在牆上的爬梯"""
    f = At(x, 0, z, yaw); s = len(m.parts)
    for i in range(n): slab(m, f, (w, .16, .24), (0, y0 + (y1 - y0) * (i + .5) / n, .06), col)
    group(m, s)

def gusset(m, x, y, z, out, down, sd, col, t=.25):
    """平台底下的三角撐板"""
    sweep(m, [[(x - sd * .3, y, z + d), (x + sd * out, y, z + d), (x - sd * .3, y - down, z + d)] for d in (-t, t)], col)

# ---- 艦體 ----

class Hull:
    """艦體外形：u＝0 艦艏、1 艦艉。甲板半寬 deck(s)、水線半寬 water(u)、甲板高 high(s)、艏柱 stem(h) 與艉端 stern(h) 在哪個 s"""
    def __init__(self, L, deck, water, high, stem, stern, us, draft=9.3, flat=None, bilge=None):
        """draft＝吃水；flat＝船底平的部分佔水線寬度幾成、bilge＝舭部多方（次方），都隨 u 變化"""
        self.L, self.deck, self.water, self.high, self.stem, self.stern = L, table(deck), table(water), table(high), table(stem), table(stern); self.us = us; self.draft = draft
        self.flat = table(flat or [(0., .1), (.1, .14), (.2, .34), (.32, .66), (.42, .84), (.62, .84), (.72, .6), (.82, .16), (.9, .06), (1., .3)]); self.bilge = table(bilge or [(0., .9), (.12, 1.1), (.25, 2.2), (.38, 5.), (.62, 5.), (.75, 2.2), (.86, 1.), (1., .8)])
    def z(self, s): return self.L / 2 - s
    def at(self, u, h):
        """艦體表面的一點（左舷）"""
        top = self.high(u * self.L); w = self.water(u); t = max(0., min(1., h / top)); a, b = self.stem(h), self.stern(h)
        if h < 0: x = w * (1 - (1 - self.flat(u)) * min(1., -h / self.draft) ** self.bilge(u)) if FINE else w * (1 + .05 * h)
        else: x = w + (self.deck(u * self.L) - w) * t ** 1.35
        return x, h, self.z(a + u * (b - a))
    def side(self, s, h):
        """離艦艏 s 公尺、高 h 的舷側半寬"""
        a, b = self.stem(h), self.stern(h); return self.at((s - a) / (b - a), h)[0]

    def build(self, m, bands, rim):
        """bands(u)＝由下往上的色帶 [(上緣高度, 顏色)…]，最後一條到甲板；rim＝甲板邊的顏色"""
        low = [-self.draft, -self.draft * .88, -self.draft * .6, -3.] if FINE else [-3.]
        rows = [low + [min(h, self.high(u * self.L)) for h, _ in bands(u)] for u in self.us]
        n = len(rows[0]); tones = [RED] * (len(low) - 1) + [c for _, c in bands(0)]; k = len(rows); vs = []; fs = []; cs = []; soft = []
        for u, r in zip(self.us, rows):
            r[-1] = self.high(u * self.L)
            for h in r: x, y, z = self.at(u, h); vs += [(x, y, z), (-x, y, z)]
        i = lambda a, b, sd: (a * n + b) * 2 + sd
        for a in range(k - 1):
            for sd in (0, 1):
                for b in range(n - 1): soft.append(len(fs)); fs.append([i(a, b, sd), i(a + 1, b, sd), i(a + 1, b + 1, sd), i(a, b + 1, sd)]); cs.append(tones[b])
            fs.append([i(a, n - 1, 0), i(a + 1, n - 1, 0), i(a + 1, n - 1, 1), i(a, n - 1, 1)]); cs.append(rim)
            fs.append([i(a, 0, 0), i(a + 1, 0, 0), i(a + 1, 0, 1), i(a, 0, 1)]); cs.append(RED)
        for a in (0, k - 1):                      # 艏柱與艉端封口
            for b in range(n - 1): fs.append([i(a, b, 0), i(a, b, 1), i(a, b + 1, 1), i(a, b + 1, 0)]); cs.append(tones[b])
        solid(m, vs, fs, cs, PAINT, soft)

    def edge(self, sd, s0, s1, step=9., inset=.35, up=.1):
        """甲板邊的折線（欄杆、電纜用）"""
        n = max(1, round((s1 - s0) / step)); return [(sd * (self.deck(s) - inset), self.high(s) + up, self.z(s)) for s in (s0 + (s1 - s0) * i / n for i in range(n + 1))]

    def planks(self, m, s0, s1, inset=.7, strips=30 if FINE else 24, tones=TEAK):
        """木甲板：鋪在鋼甲板上面，一條一條深淺不同的木板，四周留一圈鋼邊。tones＝三種深淺（漆過的甲板不是柚木色）"""
        ss = [s0] + [u * self.L for u in self.us if s0 + 1 < u * self.L < s1 - 1] + [s1]; n = strips + 1; start = len(m.parts)
        vs = []; fs = []; cs = []; k = len(ss); o = k * n
        for s in ss:
            w = self.deck(s) - inset; vs += [(-w + 2 * w * i / strips, self.high(s) + .22, self.z(s)) for i in range(n)]
        for s in ss: w = self.deck(s) - inset; vs += [(-w, self.high(s) - .3, self.z(s)), (w, self.high(s) - .3, self.z(s))]          # 看不到的底面只留左右兩點
        for a in range(k - 1):
            for i in range(strips): fs.append([a * n + i, a * n + i + 1, (a + 1) * n + i + 1, (a + 1) * n + i]); cs.append(tones[(i * 5 + i // 3 + a * 2 * (i % 2)) % 3])
            b = o + a * 2; fs += [[a * n, (a + 1) * n, b + 2, b], [a * n + n - 1, (a + 1) * n + n - 1, b + 3, b + 1], [b, b + 1, b + 3, b + 2]]; cs += [tones[1]] * 3
        for a in (0, k - 1): fs.append([a * n + i for i in range(n)] + [o + a * 2 + 1, o + a * 2]); cs.append(tones[1])
        solid(m, vs, fs, cs, PLAIN)

    def ports(self, m, ss, drop, size=.42):
        """一排舷窗：在甲板下 drop 公尺"""
        studs(m, [(sd * self.side(s, self.high(s) - drop), self.high(s) - drop, self.z(s), sd) for s in ss for sd in (-1, 1)], size=size)

    def belt(self, m, s0, s1, h0, h1, out, cols, step=11.):
        """舷側裝甲帶：比艦體厚出來一階，一塊一塊的裝甲板深淺略不同"""
        n = max(2, round((s1 - s0) / step)); start = len(m.parts)
        for sd in (-1, 1):
            vs = []
            for i in range(n + 1):
                s = s0 + (s1 - s0) * i / n; z = self.z(s); o = out if 0 < i < n else .05
                vs += [(sd * (self.side(s, h) + d), h, z) for h, d in ((h0, -.6), (h0, o), (h1, o), (h1, -.6))]
            fs = [[k * 4 + j, k * 4 + (j + 1) % 4, k * 4 + 4 + (j + 1) % 4, k * 4 + 4 + j] for k in range(n) for j in range(4)]
            solid(m, vs, fs + [[0, 1, 2, 3], [n * 4 + j for j in range(4)]], [cols[k % len(cols)] for k in range(n) for _ in range(4)] + [cols[0]] * 2)
        group(m, start)

    def streaks(self, m, spots, col=None):
        """排水孔、錨孔下面往下流的鏽痕：spots＝[(s, 上緣高度, 長, 寬)…]，跟艦體同號、不描線"""
        start = len(m.parts)
        for s, h, L, w in spots:
            for sd in (-1, 1): sweep(m, [[(sd * (self.side(s, h - d) + o), h - d, self.z(s) + q) for o, q in ((-.4, -k), (.05 if FINE else .16, -k), (.05 if FINE else .16, k), (-.4, k))] for d, k in (((0, w * .3), (L, w * .06)) if FINE else ((0, w / 2), (L * .5, w * .4), (L, w * .12)))], col or (rgb(0x5c5653) if FINE else STREAK))
        group(m, start, 0)

    def breakwater(self, m, pts, tall, col, braces=0):
        """甲板上的擋浪板：pts＝左舷由中間往外的折線 [(離中線幾公尺, s)…]，右舷對稱；背面有撐板"""
        a = len(m.parts)
        for sd in (-1, 1): sweep(m, [[(sd * x, self.high(s) - .2, self.z(s) + d) for d in (-.05, -.45)] + [(sd * x, self.high(s) + tall, self.z(s) + d) for d in (-.25, .15)] for x, s in pts], col)
        for sd in (-1, 1):
            for i in range(braces):
                k = (i + .7) / (braces + .2); (x0, s0), (x1, s1) = pts[-2:]; x, s = x0 + (x1 - x0) * k, s0 + (s1 - s0) * k; y = self.high(s)
                sweep(m, [[(sd * x + d, y - .1, self.z(s) - .3), (sd * x + d, y - .1, self.z(s) - 1.5), (sd * x + d, y + tall * .85, self.z(s) - .3)] for d in (-.12, .12)], col)
        group(m, a)

    def ground_tackle(self, m, s0, s1, x0, x1, col):
        """艏錨、錨鏈（一節一節的鏈環）、止鏈器與起錨機"""
        a = len(m.parts)
        for sd in (-1, 1):
            n = 11 if FINE else 14; pts = []
            for i in range(n + 1):
                k = i / n; s = s0 + 1.6 + (s1 - s0 - 1.6) * k; pts.append(P(sd * (x0 + (x1 - x0) * k), self.high(s) + .42, self.z(s)))
            tube(m, [P(sd * (self.deck(s0) - .2), self.high(s0) + .1, self.z(s0))] + pts, [.3 * K] + [(.36 if i % 2 else .2) * K for i in range(n + 1)], DARK, n=4, kind=STL)
            y = self.high(s1); z = self.z(s1); x = sd * x1
            post(m, x, z, y - .2, y + .5, 1.5, col, 1.45, DARK, 12); post(m, x, z, y + .4, y + 1.2, .95, col, .85, None, 10); post(m, x, z, y + 1.1, y + 1.55, 1.3, col, 1.1, DARK, 12)
            f = At(sd * (x0 + (x1 - x0) * .22), self.high(s0 + 5) + .1, self.z(s0 + 5.4)); slab(m, f, (1.1, .8, 1.5), (0, .4, 0), col); slab(m, f, (1.5, .3, .5), (0, .9, 0), DARK)       # 止鏈器
            h = self.high(s0) - 2.; q = self.side(s0, h); z = self.z(s0)              # 錨：錨桿、兩支錨爪、錨孔的厚邊
            tube(m, [P(sd * (q - .8), h + 1.4, z), P(sd * (q + .28), h + 1.4, z)], [1.05 * K, .95 * K], col, n=10, kind=PAINT)
            block(m, (.6, 2.8, .55), (sd * (q + .25), h + .1, z), DARK, STL, taper=.7); block(m, (.7, .6, 3.), (sd * (q + .12), h - 1.2, z), DARK, STL)
            for d in (-1.2, 1.2): block(m, (.55, 1.5, .7), (sd * (q + .3), h - .5, z + d), DARK, STL, (0, 0, 0), .4)
        group(m, a)

# ---- 砲 ----

def tube_gun(m, profile, bore, col, n=8, kind=STL):
    """一根砲管（沿 z 往前）：profile＝[(離耳軸幾公尺, 半徑)…]；砲口內凹成真的砲膛"""
    end, r = profile[-1]; rows = [(d, q) for d, q in profile] + [(end, bore), (end - 1.4, bore * .95)]
    rings = [[(q * math.cos(i / n * math.tau), q * math.sin(i / n * math.tau), d) for i in range(n)] for d, q in rows]
    k = len(rings) - 1; vs = [p for g in rings for p in g]
    fs = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(k) for i in range(n)]
    cs = [col if j < len(profile) else DARK for j in range(k) for _ in range(n)]
    solid(m, vs, fs + [list(range(n)), [k * n + i for i in range(n)]], cs + [DARK, DARK], kind, range((len(profile) - 1) * n))

def bag(m, f, rows, col, n=8):
    """砲管根部的帆布砲衣：一圈一圈鼓起來的皺摺。rows＝[(離起點幾公尺, 半徑, 下垂)…]"""
    sweep(m, [[f(q * math.cos(i / n * math.tau), q * math.sin(i / n * math.tau) - dr, d) for i in range(n)] for d, q, dr in rows], col, CLOTH, True)

def house(m, rings, col, roof=None, f=None):
    """砲塔本體：rings＝[(z, [(半寬, y) 由下到上…])…]，左右對稱，頂面可以另一個顏色；f＝放在哪裡、朝哪邊"""
    f = f or (lambda u, v, w: (u, v, w)); q = len(rings[0][1]); n = q * 2; vs = []
    for z, half in rings: vs += [f(w, y, z) for w, y in half] + [f(-w, y, z) for w, y in half[::-1]]
    k = len(rings) - 1; fs = []; cs = []
    for j in range(k):
        for i in range(n): fs.append([j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i]); cs.append(roof if roof and i == q - 1 and 0 < j < k - 1 else col)
    solid(m, vs, fs + [list(range(n)), [k * n + i for i in range(n)]], cs + [col, col], PAINT)

def twin_flak(m, x, y, z, yaw, col, lift=.32):
    """10.5 公分雙聯裝高射砲：圓底座、前高後低的砲盾、兩根各自的砲管、後面的操作平台"""
    if FINE: post(m, x, z, y - .3, y + .3, 1.85, col, 1.78, DARK, 14); return m.mount('heavy', x, y + .3, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); post(m, x, z, y - .3, y + .8, 1.6, col, 1.3, n=10)
    house(m, [(2.1, [(1.1, 1.), (1.25, 1.5), (1.05, 2.1)]), (1.2, [(1.75, .7), (1.8, 1.8), (1.4, 3.)]), (-.4, [(1.8, .6), (1.8, 1.9), (1.45, 2.8)]), (-1.3, [(1.6, .6), (1.6, 1.3), (1.3, 1.9)])], col, None, f)
    slab(m, f, (3., .3, 1.7), (0, .75, -2.), col); slab(m, f, (1.5, .8, .9), (0, 1.7, -1.7), STEEL)
    for u in (-.5, .5): rod_steps(m, f, u, 1.75, 1.2, [(0, .34), (1.7, .3), (1.75, .2), (5.4, .13)], STEEL, lift, 5)
    for u in (-1.75, 1.75): slab(m, f, (.5, 1., 1.1), (u, 1.6, .4), STEEL)
    group(m, a)

def light_flak(m, x, y, z, yaw, col, lift=.5):
    """3.7 公分雙聯裝機砲：三腳座、搖架、兩根細砲管"""
    if FINE: post(m, x, z, y - .2, y + 1.12, .85, col, .32, DARK, 8); return m.mount('light', x, y + 1.35, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); post(m, x, z, y - .2, y + .9, 1., col, .5, n=6); slab(m, f, (1.9, .7, 1.4), (0, 1.3, -.2), col); slab(m, f, (.5, .9, .5), (.9, 1.2, -.9), DARK)
    for u in (-.32, .32): rod_steps(m, f, u, 1.5, .2, [(0, .17), (1.2, .15), (3.2, .09)], STEEL, lift, 4)
    group(m, a)

def single_flak(m, x, y, z, yaw, col, lift=.55, tub=0.):
    """20 公厘單管機砲：錐座、砲管、小砲盾；tub＝外面一圈矮圍牆的半徑"""
    if FINE:
        if tub: well(m, x, z, y - .2, y + 1.1, tub * 1.06, col, 10, .14, 1.05, tub)
        post(m, x, z, y - .1, y + 1.05, .42, col, .16, DARK, 7); return m.mount('single', x, y + 1.3, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw)
    if tub: post(m, x, z, y - .2, y + 1.05, tub, col, tub * 1.06, DARK, 9)
    y1 = y + (.9 if tub else 0.); f = At(x, y1, z, yaw); post(m, x, z, y1 - .1, y1 + 1.1, .45, col, .22, n=6); rod_steps(m, f, 0, 1.2, -.5, [(0, .17), (2.9, .08)], STEEL, lift, 4)
    for u in (-.5, .5): slab(m, f, (.75, 1., .12), (u, 1.45, .35), col)
    group(m, a)

def quad_flak(m, x, y, z, yaw, col, lift=.5):
    """2 公分四聯裝機砲：底座、兩側砲盾、四根砲管"""
    if FINE: post(m, x, z, y - .2, y + .55, 1.05, col, .8, DARK, 10); post(m, x, z, y + .4, y + .95, .42, STEEL, .3, DARK, 8); return m.mount('quad', x, y + 1.35, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); post(m, x, z, y - .2, y + .6, 1., col, .7, n=8); slab(m, f, (1.1, .9, 1.2), (0, 1.1, -.1), STEEL)
    for u in (-.95, .95): slab(m, f, (.8, 1.3, .14), (u, 1.4, .6), col)
    for u in (-.5, .5):
        for v in (1., 1.5): rod_steps(m, f, u, v, .1, [(0, .13), (2.5, .07)], STEEL, lift, 4)
    group(m, a)

def pom_pom(m, x, y, z, yaw, col, lift=.45, barrels=8):
    """2 磅砰砰砲：轉盤、方形砲架、左右彈藥箱、兩排砲管（八聯裝或四聯裝）"""
    if FINE:
        if barrels > 4: post(m, x, z, y - .2, y + .2, 2.15, col, 2.05, DARK, 16); return m.mount('pom', x, y + .2, z, yaw)
        post(m, x, z, y - .2, y + .7, 1.15, col, .7, DARK, 10); return m.mount('quad', x, y + 1.3, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); w = 1.5 if barrels > 4 else .9; post(m, x, z, y - .2, y + .7, 1.7 if barrels > 4 else 1.2, col, n=10); slab(m, f, (w * 1.7, 1.5, 1.9), (0, 1.35, -.3), col, taper=.85)
    for sd in (-1, 1): slab(m, f, (.7, 1.3, 1.5), (sd * w * 1.15, 1.5, -.2), STEEL)
    slab(m, f, (w * 1.9, .8, .16), (0, 1.1, .8), col); cols = [(-.75 + .5 * i) * w * .9 for i in range(4)] if barrels > 4 else [-.45, .45]
    for u in cols:
        for v in (1.25, 1.8): rod_steps(m, f, u, v, .4, [(0, .2), (1.4, .13), (2.6, .15)], STEEL, lift, 4)
    group(m, a)

def high_angle(m, x, y, z, yaw, col, lift=.42):
    """4.7 吋高射砲（1942 年還沒有砲盾）：圓形平台、砲座、搖架、分段的砲管"""
    if FINE: post(m, x, z, y - .3, y + .2, 2.4, col, 2.3, DARK, 16); return m.mount('heavy', x, y + .2, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); post(m, x, z, y - .3, y + .25, 2.3, col, n=10); post(m, x, z, y + .2, y + 1.2, 1., col, .7, n=7)
    for u in (-.65, .65): slab(m, f, (.28, 1.5, 1.3), (u, 1.7, 0), col)
    slab(m, f, (.9, .8, 2.), (0, 2., -.5), STEEL); rod_steps(m, f, 0, 2., -.6, [(0, .42), (1.9, .38), (1.95, .27), (5.6, .17)], STEEL, lift, 7)
    for u in (-1.15, 1.15): slab(m, f, (.7, .5, 1.1), (u, 1.2, -.3), DARK)
    group(m, a)

def director(m, x, y0, y1, z, r, col, arm, head=(3.8, 2.4, 3.2), pole=0., mat=0., kind='finder', size=(1., 1., 1.)):
    """射控指揮儀：圓座、斜角方頭、左右伸出去的測距儀（兩端粗一圈）、頂上的觀測罩。mat＝雷達床墊天線的寬度，裝在正面（負的裝在背面）"""
    if FINE: post(m, x, z, y0, y1 - .1, r * 1.05, col, r, DARK, 16); return m.mount(kind, x, y1 - .1, z, math.pi if mat < 0 else 0., size=size)
    post(m, x, z, y0, y1, r, col, r * .86, n=12); w, h, d = head; a = len(m.parts); y = y1 - .1; c = .22
    prism(m, [(x + u * w / 2, z + v * d / 2) for u, v in ((1 - c, 1), (1, 1 - c), (1, c - 1), (1 - c, -1), (c - 1, -1), (-1, c - 1), (-1, 1 - c), (c - 1, 1))], y, y + h, col, None, .9)
    e = arm / 2; tube(m, [P(x + u, y1 + h * .55, z) for u in (-e, -e + .9, -e + .95, e - .95, e - .9, e)], [q * K for q in (.62, .62, .42, .42, .62, .62)], col, n=8, kind=PAINT)
    post(m, x + w * .2, z - d * .1, y + h - .1, y + h + .5, .55, col, .4, DARK, 8); slab(m, At(x, y, z), (w * .5, h * .28, .2), (0, h * .62, d * .49), DARK, PLAIN)
    if pole: bar(m, (x, y + h - .3, z), (x, y + h + pole, z), .16, STEEL, .1, n=4)
    if mat:
        k = 1 if mat > 0 else -1; q = z + k * (d / 2 + .5); w = abs(mat); block(m, (w, 2., .24), (x, y1 + h * .5, q), STEEL, GRILLE)
        for v in (-1.05, 1.05): block(m, (w + .3, .22, .34), (x, y1 + h * .5 + v, q), col)
        for u in (-1, 1): block(m, (.22, 2.2, .34), (x + u * w / 2, y1 + h * .5, q), col); block(m, (.2, .2, .8), (x + u * w * .3, y1 + h * .5, z + k * (d / 2 + .1)), col)
    group(m, a)
