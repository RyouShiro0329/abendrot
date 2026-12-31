# 防空氣球的外形與工具：布囊任何一點的位置與顏色（完整版、遠景版、殘骸都查這一份，所以三個版本不會各長各的）、貼在布面上的補片、皺褶、繩子。尺寸根據寫在 balloon.py 檔頭。
# 座標：x 左右（+x 左舷）、y 向上、z 往氣球頭；t＝離頭幾成（0 頭、1 尾），a＝從正下方往左舷轉幾度（180＝背脊）。原點是吊繩收攏的繫點。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boats import *
from ships_kit import trim as cut_hidden

L, TILT = 10.7, math.radians(10)         # 全長、抬頭角度
HANG, LIFT = 2.3, .38                    # 繫點離肚子多遠；繫點在離頭幾成的正下方
SILVER, WORN, TAPE, GRIME = rgb(0x8f989f), rgb(0x858478), rgb(0x857852), rgb(0x5c5d55)       # 鋁粉塗層、磨掉鋁粉露出來的膠布、接縫的膠帶（彩色照片上是褐黃色）、油污
CORD, WIRE, STRAP, LINER = rgb(0xcdc5ab), rgb(0x47443d), rgb(0xb8ae90), rgb(0x4d483c)        # 白棉繩、鋼索、織帶、布囊裡面那一層橡膠

# ---- 布囊外形 ----
# （離頭幾成，背脊離中軸多高，肚子離中軸多低），單位是全長。肚子從頭到伸縮縫尾端幾乎是一條直線，然後才折上去：這是這種氣球側面最好認的地方
SHAPE = [(0., 0., 0.), (.004, .040, -.034), (.012, .070, -.058), (.03, .114, -.088), (.06, .153, -.122), (.10, .184, -.151), (.15, .207, -.171), (.21, .2185, -.181), (.28, .221, -.1845), (.36, .2175, -.1835), (.45, .2085, -.180),
         (.54, .194, -.1745), (.62, .1755, -.1675), (.70, .150, -.158), (.76, .127, -.1485), (.80, .1105, -.139), (.835, .0965, -.120), (.87, .0825, -.098), (.91, .067, -.0765), (.945, .054, -.060), (.975, .0435, -.047), (1., .036, -.039)]
RINGS = (.055, .30, .60)                 # 環形接縫；布囊在 .30 與 .60 拆成三節
SEAMS = (38, 66, 95, 124, 152, 180)      # 縱向接縫（左右對稱），再加上伸縮縫的兩條邊
END = .968                               # 布面到這裡收進尾環

SIDES = (-1, 1)
def table(t, k):
    for i in range(len(SHAPE) - 1):
        if t <= SHAPE[i + 1][0] or i == len(SHAPE) - 2:
            a, b = SHAPE[i], SHAPE[i + 1]; u = (t - a[0]) / (b[0] - a[0]); h = b[0] - a[0]
            if i < 3: return a[k] + (b[k] - a[k]) * u           # 頭部很密，直線就夠
            s = lambda j: (SHAPE[min(j + 1, len(SHAPE) - 1)][k] - SHAPE[j - 1][k]) / (SHAPE[min(j + 1, len(SHAPE) - 1)][0] - SHAPE[j - 1][0])
            return (2 * u ** 3 - 3 * u * u + 1) * a[k] + (u ** 3 - 2 * u * u + u) * h * s(i) + (3 * u * u - 2 * u ** 3) * b[k] + (u ** 3 - u * u) * h * s(i + 1)
    return 0.

def radius(t): return (table(t, 1) - table(t, 2)) / 2 * L
def middle(t): return (table(t, 1) + table(t, 2)) / 2 * L

def W(x, y, d):
    """氣球自己的座標（d＝離頭幾公尺，y＝離中軸多高）→ 抬頭之後的位置"""
    z = LIFT * L - d; return (x, HANG - table(LIFT, 2) * L + y * math.cos(TILT) + z * math.sin(TILT), z * math.cos(TILT) - y * math.sin(TILT))

def gap(t):
    """伸縮縫半寬是幾度：中段左右各 0.46 公尺，往尾巴收尖"""
    w = .46 if t < .5 else .46 + (.05 - .46) * min(1., (t - .5) / .30) ** 1.35
    return min(21., math.degrees(w / max(radius(t), .02)))

def tape_w(t): return min(5., math.degrees(.032 / max(radius(t), .03)))

# 伸縮縫兩邊的繩扣：前面疏、後面密
TOGGLES = []
t_ = .127
while t_ < .79: TOGGLES.append(t_); t_ += (.36 + (.145 - .36) * min(1., (t_ - .127) / .24) ** .8) / L
HAND = [('bagF', .135, 98), ('hull', .47, 95), ('bagA', .70, 95)]            # 手持操作繩的繩耳（左右各一）
LOAD = [('bagF', .165), ('hull', .335), ('hull', .52), ('bagA', .685)]        # 吊繩的繩耳：緊貼伸縮縫外側
load_a = lambda t: gap(t) + math.degrees(.30 / radius(t))

def pleat(t, a):
    """布面離理想外形多遠：接縫把布勒住，兩條接縫之間鼓起來；頭尾勒得淺，肚子兩側比較鬆"""
    a = abs((a + 180) % 360 - 180); e = [gap(t)] + list(SEAMS); r = radius(t); amp = .085 * min(1., r / 1.5) * (1.25 if a < 66 else 1.)
    if a <= e[0]: return -amp * .5
    u = next(((a - p) / (q - p) for p, q in zip(e, e[1:]) if a <= q), 0.); c = (0.,) + RINGS + (END,); v = next(((t - p) / (q - p) for p, q in zip(c, c[1:]) if t <= q), 0.)
    return amp * (max(0., 4 * u * (1 - u)) ** .62 * min(1., (6.5 * max(0., v * (1 - v))) ** .55) - .5)

def skin(t, a, out=0., fair=False):
    """布囊表面的一點，out＝離表面多遠。fair＝不要勒痕（遠景版用）"""
    r = max(0., radius(t) + (0. if fair else pleat(t, a) * min(1., t / .02))) + out; q = math.radians(a); return W(r * math.sin(q), middle(t) - r * math.cos(q), t * L)

def near(t, a, dz=0., dx=0., out=0.):
    """從表面的 (t, a) 往尾巴 dz 公尺、往左舷 dx 公尺的地方"""
    k = min(.999, max(.0, t + dz / L)); return skin(k, a + math.degrees(dx / max(radius(k), .05)), out)

# ---- 顏色 ----
def noise3(x, y, z): return noise.noise(V((x, y, z)))
TONE = {}
def paint(t, a):
    """布面的顏色：每一片布深淺差一階、背脊曬白、肚子髒、雨水帶著灰往下流、鋁粉磨掉的地方露出膠布"""
    b = (a + 180) % 360 - 180; e = [gap(t)] + list(SEAMS); i = sum(abs(b) > q for q in e) * (1 if b >= 0 else -1); j = sum(t > q for q in RINGS)
    if (i, j) not in TONE: TONE[i, j] = random.Random(i * 31 + j * 7 + 400).uniform(-1, 1)
    up = -math.cos(math.radians(b)); p = skin(t, a, fair=True); q = [c * .9 for c in p]
    c = mul(SILVER, 1. + .085 * TONE[i, j] + .05 * noise3(q[0] * .5, q[1] * .5, q[2] * .5) + .04 * up)                    # 細的斑駁著色器自己會加，這裡只管大片的深淺
    c = mix(c, rgb(0xb9bfc0), max(0., up - .35) * .5)                                                              # 曬白
    c = mix(c, GRIME, max(0., min(.6, (-.30 - up) * .62 + .16 * noise3(q[0] * .8 + 9, q[1], q[2] * .8))))          # 肚子的油污與沙塵
    c = mix(c, GRIME, max(0., noise3(p[2] * 2.3, 40., p[1] * .35)) * .45 * (1 - abs(up)) ** .5)                    # 往下流的水痕
    return mix(c, WORN, max(0., min(.5, (noise3(q[0] * 1.3 + 70, q[1] * 1.3, q[2] * .9) - .28) * 2.)))             # 磨損

# ---- 模型 ----
TAGS = ['skin', 'gore', 'lace', 'fin', 'finL', 'finR', 'finB', 'patch', 'rope', 'steel', 'tail', 'cloth', 'wood', 'sand', 'gas', 'reel', 'box', 'gas2', 'sand2', 'sand3', 'can', 'can2', 'wire']
class Kit(Model):
    """zone＝現在加的零件屬於哪個部位（各自一個檔），tag＝屬於哪一塊結構：同一塊用同一個編號，只有塊與塊之間描線"""
    def __init__(self, name): super().__init__(name); self.zone = name; self.tag = 'skin'; self.zones = []; self.tags = []
    def add(self, verts, faces, cols, kind, smooth=True):
        o = sum(verts, V((0, 0, 0))) / len(verts)
        if sum((verts[p] - o).dot((verts[q] - o).cross(verts[r] - o)) for p, q, r in faces) < 0: faces = [[f[0], f[2], f[1]] for f in faces]
        super().add(verts, faces, cols if isinstance(cols, list) else [cols] * len(verts), kind, smooth); self.parts[-1] = self.parts[-1][:4] + (5 + 2 * TAGS.index(self.tag),) + self.parts[-1][5:]; self.zones.append(self.zone); self.tags.append(self.tag)
    def split(self):
        """照部位拆開；陰影還是照整顆氣球一起算"""
        out = []
        for z in dict.fromkeys(self.zones): q = Model(z); q.parts = [p for p, k in zip(self.parts, self.zones) if k == z]; q.bodies = [0] * len(q.parts); q.around = self.parts; out.append(q)
        return out

BACK = {}                               # 貼片埋在布裡的背面：頂點清單的 id → (清單, 哪幾個三角形)
SCUFF = {}                              # 哪幾個三角形換成磨舊的漆面（材質 PAINT：雨痕、剝落、露底），其餘是布。每一片布自己有一套頂點，拆開來畫法線不會變
def trim(m):
    """看不到的面不畫：貼片的背面，和整片埋在自己裡面的。只看自己這個部位：別的部位可能會被打掉，被它遮住的面還是要在"""
    a, own = m.__dict__.pop('around', None), m.parts; m.parts = []
    for v, f, c, kind, *rest in own:
        f = [(i in SCUFF.get(id(v), (0, ()))[1], q) for i, q in enumerate(f) if i not in BACK.get(id(v), (0, ()))[1]]
        for old in (False, True):
            if any(k == old for k, _ in f): m.parts.append((v, [q for k, q in f if k == old], c, PAINT if old else kind, *rest))
    m.around = own; out = cut_hidden(m); m.parts = own; del m.around
    if a: m.around = a
    return out

def quads(f):
    out = []
    for q in f: out += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if len(q) == 4 else [[q[0], q[i], q[i + 1]] for i in range(1, len(q) - 1)]
    return out

class Batch:
    """把很多小東西併成幾個零件。每一件自己封閉；外框疊到的（補片的內層蓋在外層上）會分到不同零件，模型檢查才分得清裡外"""
    def __init__(self): self.sets = []
    def put(self, verts, faces, col, back=0):
        """back＝最後幾個面是埋在底下的背面，匯出時不畫"""
        b = bmesh.new(); vs = [b.verts.new(G(*p)) for p in verts]
        for i, f in enumerate(faces): b.faces.new([vs[j] for j in f]).material_index = int(i >= len(faces) - back)
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.triangulate(b, faces=b.faces[:]); b.verts.index_update()
        v = [q.co.copy() for q in b.verts]; f = [[q.index for q in f.verts] for f in b.faces]; under = [i for i, f in enumerate(b.faces) if f.material_index]; b.free(); lo = [min(q[i] for q in v) for i in range(3)]; hi = [max(q[i] for q in v) for i in range(3)]
        s = next((s for s in self.sets if not any(all(lo[i] < h[i] and hi[i] > l[i] for i in range(3)) for l, h in s[3])), None)
        if s is None: s = ([], [], [], [], []); self.sets.append(s)
        n = len(s[0]); s[4].extend(len(s[1]) + i for i in under); s[0].extend(v); s[1].extend([[n + i for i in q] for q in f]); s[2].extend(col if isinstance(col, list) else [col] * len(v)); s[3].append((lo, hi))
    def done(self, m, kind=PLAIN, smooth=True):
        for v, f, c, _, under in self.sets: BACK[id(v)] = (v, set(under)); m.add(v, f, c, kind, smooth)
    # 常用的形狀
    def cord(self, pts, r, col, n=3):
        """繩子、鋼管：n 角的細管，頭尾封口"""
        pts = [V(p) for p in pts]; vs = []; u = None; k = len(pts)
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, k - 1)] - pts[max(i - 1, 0)]).normalized(); u = d.cross(V((0, 1, 0)) if abs(d.y) < .9 else V((1, 0, 0))).normalized() if u is None else (u - d * u.dot(d)).normalized(); w = d.cross(u); q = r[i] if isinstance(r, (list, tuple)) else r
            vs += [tuple(p + (u * math.cos((j + .5) / n * math.tau) + w * math.sin((j + .5) / n * math.tau)) * q) for j in range(n)]
        self.put(vs, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(k - 1) for j in range(n)] + [list(range(n)), [(k - 1) * n + j for j in range(n)]], col)
    def fan(self, mid, rim, deep, col, edge=None):
        """貼在布面上的一片：中間一點、外圈一圈，背面收成淺錐埋進布裡"""
        n = len(rim); self.put([mid] + rim + [deep], [[0, i + 1, (i + 1) % n + 1] for i in range(n)] + [[n + 1, (i + 1) % n + 1, i + 1] for i in range(n)], [col] + [edge or col] * n + [col], n)
    def decal(self, t, a, pts, col, out=.02, edge=None): self.fan(near(t, a, 0, 0, out + .004), [near(t, a, z, x, out) for z, x in pts], near(t, a, 0, 0, -.10), col, edge)
    def ridge(self, t, a, z0, x0, z1, x1, w, h, col, k=.35):
        """布面被拉緊的一道皺褶：從 (z0, x0) 到 (z1, x1) 的細稜，中間靠前最高"""
        mz, mx = z0 + (z1 - z0) * k, x0 + (x1 - x0) * k; q = math.hypot(z1 - z0, x1 - x0); sz, sx = -(x1 - x0) / q * w / 2, (z1 - z0) / q * w / 2
        self.put([near(t, a, z0, x0, -.004), near(t, a, mz + sz, mx + sx, -.004), near(t, a, z1, x1, -.004), near(t, a, mz - sz, mx - sx, -.004), near(t, a, mz, mx, h), near(t, a, mz, mx, -.09)], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 0, 5]], col, 4)
    def strip(self, pts, side, w, thick, col):
        """一條扁帶子：pts 是中線，side 是每一點往旁邊的方向，thick 是往外凸多少（背面埋進去一樣多）"""
        vs = []
        for p, (s, n) in zip(pts, side): p = V(p); vs += [tuple(p - s * w / 2 + n * thick), tuple(p + s * w / 2 + n * thick), tuple(p - n * thick * 2)]
        k = len(pts); self.put(vs, [[i * 3 + j, i * 3 + (j + 1) % 3, i * 3 + 3 + (j + 1) % 3, i * 3 + 3 + j] for j in range(3) for i in range(k - 1)] + [[0, 1, 2], [k * 3 - 3, k * 3 - 2, k * 3 - 1]], col, 2 * k)
    def box(self, at, size, col, rot=(0, 0, 0), taper=1.):
        R = Euler(rot).to_matrix(); c = V(at); s = [q / 2 for q in size]
        self.put([tuple(c + R @ V((x * s[0] * (taper if y > 0 else 1), y * s[1], z * s[2] * (taper if y > 0 else 1)))) for y in (-1, 1) for z in (-1, 1) for x in (-1, 1)], [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]], col)

def disc(r, n, z=0., x=0., turn=0.): return [(z + r * math.cos((i + turn) / n * math.tau), x + r * math.sin((i + turn) / n * math.tau)) for i in range(n)]
def face(t, a):
    """布面上一點的（往左舷、往外）兩個方向"""
    p, q, o = V(skin(t, a, fair=True)), V(skin(t, a + 1, fair=True)), V(skin(t, a, 1., fair=True)); return (q - p).normalized(), (o - p).normalized()
