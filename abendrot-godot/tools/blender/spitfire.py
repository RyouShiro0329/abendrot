# 英軍噴火戰鬥機 LF Mk IXC（Blender 腳本），1944 年 6 月 6 日諾曼第的樣子：早期圓頭方向舵、機背隆起（不是後來截低機背的水滴罩）、標準圓翼尖、起落架收起。
# 用法：blender --background --python abendrot-godot/tools/blender/spitfire.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 拆成六件，各部位可以單獨打掉：spitfire_eng 發動機艙、hull 機身中段、wingL／wingR 主翼、tail 尾段、prop 螺旋槳。
#   前五件原點相同（推力線上、第 5 號隔框＝防火牆的位置，離估計的重心 0.1 公尺以內），直接疊在一起就對齊；prop 原點在槳轂，放在 PROP_AT。
#   接合面照實機的拆裝面：發動機架鎖在防火牆、主翼鎖在翼根、尾段接在第 19 號隔框，所以條紋剛好不跨接縫。斷面往內凹、封死，看得到隔框、翼梁頭、縱梁頭。
# 尺寸來源：
#   翼展 11.23 公尺、NACA 2200 系列翼剖面、厚度 13% → 9.4%、安裝角 +2 → -0.5 度、上反角 6 度、第 5 號隔框＝防火牆、第 19 號隔框接尾段：https://en.wikipedia.org/wiki/Supermarine_Spitfire
#   Mk IX 全長 9.47 公尺（31 呎 1 吋）、翼面積 22.48 平方公尺（照三視圖量出來的這一片是 22.8）：https://airpages.ru/eng/uk/spitf9.shtml
#   四葉槳直徑 3.27 公尺、每側六支魚尾排氣管、翼下左右對稱的散熱器、C 翼：https://en.wikipedia.org/wiki/Supermarine_Spitfire_(late_Merlin-powered_variants)
#   機身、機翼、尾翼的輪廓（下面的數字表）量自兩張三視圖：Mk IXC（有比例尺）https://airpages.ru/eng/uk/spitf9.shtml ；Mk VB https://commons.wikimedia.org/wiki/File:Supermarine_Spitfire_Mk_Vb_3-view.svg
#   實機照片（ML417，1944 年出廠、標準翼尖、登陸日條紋）：https://commons.wikimedia.org/wiki/File:Supermarine_Spitfire_LF9e_G-BJSG_Duxford_2025_01.jpg
#   識別條紋：單發機每條 18 吋（0.457 公尺），五條白黑白黑白，機翼上下兩面與後機身；機身那組離水平尾翼前緣 18 吋：https://en.wikipedia.org/wiki/Invasion_stripes
# 取捨：
#   E 翼 1944 年春天才開始換裝，登陸日 .303 的 C 翼看起來還是比較多（推論，沒有逐中隊的統計：https://forum.il2sturmovik.com/topic/86003-spitfire-ix-armament-changeover-timeline/ ），所以做 C 翼：每邊一門 20 公厘機砲在內側砲位，外側是封起來的短管；.303 太小不做。
#   機翼條紋照 ML417 照片裡和機砲的相對位置定：從翼根整流片外緣（離中線 0.70）往外排到 2.985 公尺。
#   第 19 號隔框實機略往前斜，這裡做成垂直的。迷彩分界線是照斜帶估的，不是描圖。不放圓標、編號、尾舵色塊；槳轂罩的天空色和外翼前緣的黃漆是識別色，保留。
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boats import *

GREY, GREEN, UNDER = rgb(0x666d6c), rgb(0x474a37), rgb(0x8f9594)          # 海灰、深綠、下面的中海灰
WHITE, BLACK, WHITE_U = rgb(0xd6d0bc), rgb(0x2b2a2c), rgb(0xf2ecda)                 # 下面的白條紋調亮一點：機腹永遠在陰影裡
SKY, YELLOW = rgb(0xa5ad90), rgb(0xb0903c)
GLASS, GLASS_L, FRAME = rgb(0x3f5558), rgb(0x7f979a), rgb(0x565b56)
BARE, INSIDE, SPAR, BURNT, BURNT_D = rgb(0x83857d), rgb(0x55604c), rgb(0x9a9a8c), rgb(0x5f5046), rgb(0x4b413b)     # 斷面的裸鋁、機身內部的灰綠底漆、翼梁頭、燒過的排氣管

INCH18 = .4572
W0 = .70                                             # 機翼條紋的內緣
WS = [W0 + INCH18 * i for i in range(6)]
TAIL_LE = 5.27                                       # 水平尾翼前緣（翼根）
FS = [TAIL_LE - INCH18 * (6 - i) for i in range(6)]  # 機身條紋的六道邊，往後排
JOINT = 5.2                                          # 第 19 號隔框：尾段的接合面
ROOT = .60                                           # 主翼的接合面（離中線）
PROP_AT = (0, 0, 2.24)

# ---------- 形狀：s＝防火牆往後幾公尺（遊戲座標 z＝-s） ----------
def table(rows, x):
    """分段內插，頭尾之間用 Catmull-Rom，曲線才不會有折角"""
    if x <= rows[0][0]: return list(rows[0][1:])
    if x >= rows[-1][0]: return list(rows[-1][1:])
    k = max(i for i in range(len(rows) - 1) if rows[i][0] <= x); a, b = rows[k], rows[k + 1]; p, q = rows[max(k - 1, 0)], rows[min(k + 2, len(rows) - 1)]
    h = b[0] - a[0]; t = (x - a[0]) / h; out = []
    for j in range(1, len(a)):
        d = (b[j] - a[j]) / h; m0 = (b[j] - p[j]) / (b[0] - p[0]) if k else d; m1 = (q[j] - a[j]) / (q[0] - a[0]) if k + 2 < len(rows) else d
        if (d == 0): m0 = m1 = 0
        out.append((2 * t ** 3 - 3 * t * t + 1) * a[j] + (t ** 3 - 2 * t * t + t) * h * m0 + (3 * t * t - 2 * t ** 3) * b[j] + (t ** 3 - t * t) * h * m1)
    return out

# 主翼平面：離中線、前緣 s、後緣 s。前緣直、後緣彎，最寬在翼根，翼尖收圓
PLAN = [(.60, -.619, 1.930), (.75, -.615, 1.926), (1.25, -.599, 1.902), (1.75, -.582, 1.875), (2.25, -.554, 1.830), (2.75, -.518, 1.766), (3.25, -.470, 1.669), (3.75, -.407, 1.549), (4.25, -.326, 1.387),
        (4.50, -.276, 1.284), (4.75, -.212, 1.167), (5.00, -.128, 1.025), (5.25, -.031, .858), (5.40, .050, .724), (5.50, .125, .624), (5.55, .178, .557), (5.60, .231, .462), (5.614, .345, .347)]
TIP = 5.614
# 水平尾翼平面（沒有上反角）
TPLAN = [(.06, 5.262, 6.36), (.25, 5.270, 6.49), (.40, 5.325, 6.579), (.80, 5.398, 6.568), (1.0, 5.470, 6.546), (1.2, 5.572, 6.501), (1.3, 5.628, 6.468), (1.4, 5.695, 6.423), (1.5, 5.784, 6.355), (1.55, 5.857, 6.300), (1.59, 5.94, 6.235), (1.605, 6.05, 6.10)]
TAIL_Y, HINGE, RUD = .12, 6.08, 6.19                 # 水平尾翼高度、升降舵與方向舵的鉸鏈線
# 機身：s、上緣、下緣、半寬、最寬處的高度、上半與下半的方圓程度（2＝橢圓，越大越方；小於 2＝往機背收尖）
BODY = [(-2.07, .318, -.330, .325, .0, 2.0, 2.0), (-1.88, .333, -.500, .398, -.03, 2.3, 2.0), (-1.68, .346, -.622, .436, -.06, 2.5, 2.0), (-1.30, .374, -.745, .452, -.09, 2.7, 2.1), (-.85, .390, -.822, .456, -.10, 2.7, 2.2),
        (0, .400, -.870, .460, -.10, 2.6, 2.3), (.86, .392, -.880, .460, -.10, 2.4, 2.3), (1.30, .43, -.90, .458, -.10, 2.1, 2.3), (1.86, .562, -.902, .450, -.09, 1.8, 2.3), (2.27, .572, -.885, .438, -.08, 1.75, 2.2),
        (2.53, .562, -.868, .428, -.08, 1.75, 2.2), (2.98, .536, -.826, .404, -.07, 1.75, 2.1), (3.44, .508, -.783, .377, -.06, 1.8, 2.1), (3.90, .476, -.730, .343, -.05, 1.8, 2.0), (4.35, .443, -.672, .303, -.04, 1.85, 2.0),
        (4.81, .400, -.612, .266, -.02, 1.9, 2.0), (5.20, .366, -.555, .234, 0, 1.9, 2.0), (5.70, .350, -.492, .165, .02, 1.9, 2.0), (6.195, .340, -.418, .070, .04, 2.0, 2.0)]
ARC = [64, 38, 10, -20, -50, -77]                    # 一圈 13 點：正上一點、左右各六點，機腹是一小段平的（只用一點會尖成船底）。-20 度那一點是上下兩色的分界

def ring(s, grow=0.):
    t, b, w, ym, nt, nb = table(BODY, s); side = []
    for a in ARC:
        r = math.radians(abs(a)); n = nt if a > 0 else nb
        side.append(((w + grow) * math.cos(r) ** (2 / n), ym + ((t - ym + grow) if a > 0 else (b - ym - grow)) * math.sin(r) ** (2 / n)))
    return [(0, t + grow)] + side + [(-x, y) for x, y in reversed(side)]

def hinge_at(x): return .81 + .08 * max(0., min(1., (x - 2.8) / 2.1))    # 副翼鉸鏈在翼弦的幾成

def wing_ring(x, sd):
    """翼剖面一圈：前緣、上面四點、後緣、下面四點"""
    le, te = table(PLAN, x); c = te - le; k = (x - ROOT) / (TIP - ROOT); inc = math.tan(math.radians(2 - 2.5 * k)); th = .13 - .036 * k
    y0 = -.752 + (x - ROOT) * math.tan(math.radians(6)); up = []; lo = []
    for f in (.024, .10, .32, hinge_at(x)):
        cam = .02 / .16 * (.8 * f - f * f) if f < .4 else .02 / .36 * (.2 + .8 * f - f * f)
        t = 5 * th * (.2969 * f ** .5 - .126 * f - .3516 * f * f + .2843 * f ** 3 - .1036 * f ** 4); y = y0 - (f - .25) * c * inc
        up.append((sd * x, y + c * (cam + t), -(le + f * c))); lo.append((sd * x, y + c * (cam - t), -(le + f * c)))
    return [(sd * x, y0 + .25 * c * inc, -le)] + up + [(sd * x, y0 - .75 * c * inc, -te)] + lo[::-1]

# ---------- 蒙皮：可以沿任意曲線切開上色的封閉外殼 ----------
SHELLS = []       # 全機所有外殼的面，算平滑法線用：接縫兩邊的法線一致，合起來才看不出是兩件

class Craft(Model):
    """多了 shell()：一個零件裡每個面可以有自己的顏色、材質、編號；法線在 45 度以內的相鄰面之間平滑（跨零件、跨模型都算）。"""
    def __init__(self, name): super().__init__(name); self.painted = {}; SHELLS.append(self)
    def shell(self, b, paint):
        bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=1e-5)
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
        looks = [paint(f) for f in b.faces]; tag = {f: looks[i] for i, f in enumerate(b.faces)}
        lay = b.faces.layers.int.new('look')
        for i, f in enumerate(b.faces): f[lay] = i
        bmesh.ops.triangulate(b, faces=b.faces[:]); b.verts.index_update()
        verts = [v.co.copy() for v in b.verts]; faces = [[v.index for v in f.verts] for f in b.faces]
        self.painted[len(self.parts)] = [looks[f[lay]] for f in b.faces]
        self.add(verts, faces, [looks[0][0]] * len(verts), 0); b.free()
    def gids(self, n):
        """零件編號。蒙皮的編號直接寫死，不是隨便挑的：漆面的鏽斑、掉漆的位置跟著編號跑，挑的是鏽最少的（鋁皮飛機不該滿身鏽）"""
        out = []
        for _ in range(n): self.gid = (self.gid + 37) % 250 + 3; out.append(self.gid)
        return out
    def build(self):
        mine = self.parts; plain = [p for i, p in enumerate(mine) if i not in self.painted]
        self.around = WHOLE if self.name != 'spitfire_prop' else mine
        self.parts = plain; P, N, I, C, F = super().build(); self.parts = mine
        dirs = []
        for i in range(24): z = 1 - (i + .5) / 24; r = math.sqrt(1 - z * z); a = i * 2.39996; dirs.append(V((r * math.cos(a), r * math.sin(a), z)))
        tot = sum(d.z + .2 for d in dirs)
        def tree(parts):
            vs = []; fs = []
            for v, f, *_ in parts: n0 = len(vs); vs += v; fs += [[n0 + i for i in t] for t in f]
            return BVHTree.FromPolygons(vs, fs)
        whole, own = tree(self.around), tree(mine)
        for i, looks in self.painted.items():
            verts, faces = mine[i][:2]; seen = {}
            for f, (col, kind, gid, inner) in zip(faces, looks):
                n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])
                if n.length < 1e-10: continue
                n.normalize()
                for k in (f[0], f[2], f[1]):
                    v = verts[k]; s = V((0, 0, 0))
                    for q in POOL[at(v)]:
                        if q.normalized().dot(n) > .7: s += q
                    s.normalize(); key = (k, col, gid, kind, round(s.x, 2), round(s.y, 2), round(s.z, 2))
                    if key not in seen: seen[key] = len(P); self._vert(P, N, I, C, v, s, mul(col, soot(v)), kind, gid, own if inner else whole, dirs, tot)
                    F.append(seen[key])
        return P, N, I, C, F

def at(v): return (round(v.x, 3), round(v.y, 3), round(v.z, 3))
POOL = {}; WHOLE = []
def pool():
    for m in SHELLS:
        if m.name != 'spitfire_prop': WHOLE.extend(m.parts)
        for i in m.painted:
            verts, faces = m.parts[i][:2]
            for f in faces:
                n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])
                for k in f: POOL.setdefault(at(verts[k]), []).append(n)

def soot(v):
    """排氣管後面一道往後淡掉的油煙"""
    x, y, s = abs(v.x), v.z, v.y
    if x < .3 or s < -.9 or s > 1.4: return 1.
    return 1 - .34 * math.exp(-((y - .02 + .05 * s) / .17) ** 2) * (1 - max(0, s) / 1.4)

SKIN, CAP, RIM = 0, 1, 2                             # 面的種類（存在 material_index）
def skin(rings, closed=(True, True)):
    """一圈一圈接成外殼；頭尾要不要封口。回傳 (bmesh, 每圈的頂點)"""
    b = bmesh.new(); R = [[b.verts.new(G(*p)) for p in r] for r in rings]
    for a, c in zip(R, R[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a); q = [a[i], a[j], c[j], c[i]]; keep = []
            for v in q:
                if all((v.co - w.co).length > 1e-5 for w in keep): keep.append(v)
            if len(keep) > 2: b.faces.new(keep)
    for end, r in ((0, R[0]), (1, R[-1])):
        if closed[end]: f = b.faces.new(r); f.material_index = SKIN
    return b, R

def recess(b, loop, inset, depth):
    """斷面：蒙皮的邊往內收一圈（看得到厚度），再往裡凹 depth，底是封死的隔框。inset(座標)＝收進去以後的位置，depth 是遊戲座標的位移"""
    inner = [b.verts.new(G(*inset(v.co.x, v.co.z, -v.co.y))) for v in loop]; d = G(*depth); deep = [b.verts.new(v.co + d) for v in inner]; n = len(loop)
    for a, c, k in ((loop, inner, RIM), (inner, deep, CAP)):
        for i in range(n): f = b.faces.new([a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]]); f.material_index = k
    f = b.faces.new(deep); f.material_index = CAP

def carve(b, fn, where):
    """沿 fn＝0 的曲線把面切開（只切 where(面中心) 成立的面），兩邊才能上不同顏色而不糊掉。離頂點太近就直接走那個頂點，不切出碎面"""
    val = {}
    def h(v):
        if v not in val: val[v] = fn(v.co.x, v.co.z, -v.co.y)
        return val[v]
    faces = [f for f in b.faces if f.material_index == SKIN and where(*cen(f))]
    for f in faces:
        for e in f.edges:
            p, q = e.verts; a, c = h(p), h(q)
            if a * c < 0:
                t = a / (a - c); L = e.calc_length()
                if t * L < .025: val[p] = 0.
                elif (1 - t) * L < .025: val[q] = 0.
    for e in {e for f in faces for e in f.edges}:
        p, q = e.verts; a, c = val[p], val[q]
        if a * c < 0: _, v = bmesh.utils.edge_split(e, p, a / (a - c)); val[v] = 0.
    for f in faces:
        z = [v for v in f.verts if val.get(v, h(v)) == 0.]
        if len(z) == 2 and not any(set(e.verts) == set(z) for e in f.edges): bmesh.utils.face_split(f, z[0], z[1])

def cen(f): c = f.calc_center_median(); return c.x, c.z, -c.y

# ---------- 塗裝 ----------
def band(x, y, z):
    """機背的迷彩：斜斜跨過機身的帶子，回傳第幾段。左右兩側的分界錯開，看得出是斜的"""
    s = -z; return sum(1 for f in CAMO if f(x, y, z) < 0)
CAMO = [lambda x, y, z: -1.30 - .75 * x - .5 * y + .1 * math.sin(6 * y) + z, lambda x, y, z: .32 + .8 * x + .35 * y + .12 * math.sin(7 * x) + z, lambda x, y, z: 5.06 + .5 * x - .30 * (y - .2) + z, lambda x, y, z: 6.12 - .25 * x - .45 * (y - .3) + z]
def top(x, y, z): return (GREEN, GREY)[band(x, y, z) % 2]

def body_paint(g, gi):
    def paint(f):
        x, y, z = cen(f); s = -z
        if f.material_index == RIM: return BARE, PAINT, gi, True
        if f.material_index == CAP: return INSIDE, PAINT, gi, True
        if FS[0] < s < FS[5]: return (BLACK if int((s - FS[0]) / INCH18) % 2 else WHITE), PLAIN, g, False
        t, b, w, ym, nt, nb = table(BODY, s); low = y < ym + (b - ym) * math.sin(math.radians(20)) ** (2 / nb)
        return (UNDER if low else top(x, y, z)), PLAIN if low else PAINT, g, False
    return paint

def wing_top(x, z):
    """外翼上面的迷彩：左翼灰底綠帶、右翼反過來，翼尖換色"""
    s = -z; a = abs(x); k = WING_CAMO[x > 0]; n = sum(1 for f in k if f(a, s) > 0); return ((GREEN, GREY) if x < 0 else (GREY, GREEN))[n % 2]
WING_CAMO = {True: [lambda a, s: a - 3.55 - .75 * s - .16 * math.sin(3.2 * s), lambda a, s: a - 5.02 + .35 * s], False: [lambda a, s: a - 4.05 + .62 * s - .15 * math.sin(3 * s), lambda a, s: a - 4.95 - .3 * s]}

def stripe(x, up=True):
    a = abs(x)
    return None if not WS[0] < a < WS[5] else (BLACK if int((a - WS[0]) / INCH18) % 2 else WHITE if up else WHITE_U)

# ---------- 各部位 ----------
def spars(m, x0, x1, sd, tone=SPAR):
    """翼根接頭：主翼梁上下兩根方管、後面一根副翼梁。x0～x1 是露出來的長度"""
    for f, h, z in ((.30, -.62, .10), (.30, -.80, .10), (1.30, -.69, .07)):
        block(m, (abs(x1 - x0), .06, z), (sd * (x0 + x1) / 2, h, -f + .3), tone, STL)

def engine():
    m = Craft('spitfire_eng'); g, gi = 59, *m.gids(1)
    st = [-2.07, -1.88, -1.68, -1.30, -.85, -.4, 0]
    b, R = skin([[(x, y, -s) for x, y in ring(s)] for s in st], (False, False))
    recess(b, R[0], lambda x, y, z: (x * .8, y * .8, z), (0, 0, -.05)); recess(b, R[-1], lambda x, y, z: (x * .92, y * (.93 if y > 0 else .905), z), (0, 0, .3))
    carve(b, CAMO[0], lambda x, y, z: True)
    m.shell(b, body_paint(g, gi))
    drum(m, (0, 0, 2.0), (0, 0, 2.075), .12, STEEL, n=8)                                                        # 減速齒輪的輸出軸，螺旋槳打掉才看得到
    # 每側六支魚尾排氣管，往後斜
    for sd in (-1, 1):
        for i in range(6):
            s = -1.73 + i * .168; w = table(BODY, s)[2]
            solid(m, [(sd * (w - .06), y, -s + dz) for y, dz in ((.155, .06), (.155, -.07), (.08, -.07), (.08, .06))] + [(sd * (w + .07), y, -s + dz) for y, dz in ((.145, -.04), (.145, -.10), (.09, -.10), (.09, -.04))],
                  [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], BURNT if i % 2 else BURNT_D, STL)
    # 機鼻下的化油器進氣口（1944 年量產機的 Aero-Vee 長型）
    rows = [(-1.06, .135, -.80, -.985), (-.70, .15, -.76, -1.0), (-.3, .13, -.80, -.965), (-.02, .06, -.80, -.885)]
    b, R = skin([[(-w * .9, yt, -s), (w * .9, yt, -s), (w, (yt + yb) / 2, -s), (w * .7, yb, -s), (-w * .7, yb, -s), (-w, (yt + yb) / 2, -s)] for s, w, yt, yb in rows], (False, True))
    recess(b, R[0], lambda x, y, z: (x * .78, -.895 + (y + .895) * .7, z), (0, 0, -.12)); g2, = m.gids(1)
    m.shell(b, lambda f: (DARK, PLAIN, g2, True) if f.material_index == CAP else (UNDER, PAINT, g2, False))
    return m

def hull_mid():
    m = Craft('spitfire_hull'); g, gi = 43, *m.gids(1)
    st = [0, .45, .86, 1.30, 1.86, 2.27] + FS[:5] + [FS[5], JOINT]
    b, R = skin([[(x, y, -s) for x, y in ring(s)] for s in st], (False, False))
    recess(b, R[0], lambda x, y, z: (x * .92, y * (.93 if y > 0 else .905), z), (0, 0, -.05)); recess(b, R[-1], lambda x, y, z: (x * .88, -.09 + (y + .09) * .9, z), (0, 0, .10))
    carve(b, CAMO[1], lambda x, y, z: -z < 2.4); carve(b, CAMO[2], lambda x, y, z: -z > FS[5])
    m.shell(b, body_paint(g, gi))
    for x, y, dx, dy, l in ((-.3, .2, .03, -.1, .2), (.3, .2, -.05, -.06, .13), (-.31, -.27, .02, .08, .12), (.31, -.27, -.03, .07, .22)):      # 防火牆上的發動機架接頭與斷掉的鋼管，平常藏在發動機艙裡
        block(m, (.10, .10, .09), (x, y, -.01), SPAR, STL); bar(m, (x, y, 0), (x + dx, y + dy, l), .03, STEEL, n=5)
    block(m, (.34, .24, .07), (0, .02, -.02), STEEL, STL)
    for x, y in ((-.14, .2), (.14, .2), (-.12, -.36), (.12, -.36)): block(m, (.06, .06, .14), (x, y, -JOINT + .02), SPAR, STL)   # 第 19 號隔框的四根縱梁頭
    # 翼中段與翼根整流片：前半截的邊就是主翼的翼根剖面，後半截往後收到機身側面
    wr = wing_ring(ROOT, 1); up = [wr[0]] + wr[1:5] + [wr[5]]; lo = [wr[0]] + wr[:5:-1] + [wr[5]]; rows = []
    for u, l, fil in zip(up, lo, (0, .05, .15, .24, .19, .13)):
        under = l[1] if l[2] > .3 else table(BODY, -l[2])[1] - .014                                                # 中段的底比機身底低一點點蓋過去，才不會兩張面互相穿來穿去
        rows.append([(0, under, l[2]), (ROOT, l[1], l[2]), (ROOT, u[1], u[2]), (.50, u[1] + fil * .38, u[2]), (.40, u[1] + fil, u[2])])
    for s, w, y, t, yb in ((2.02, .592, -.842, .15, -.911), (2.18, .53, -.83, .18, -.902), (FS[0], .425, -.77, .18, -.878), (FS[1], .325, -.68, .12, -.83), (3.36, .235, -.60, .05, -.74)):
        rows.append([(0, yb, -s), (w, y, -s), (w, y + .015, -s), (w - .055, y + t * .45, -s), (w - .12, y + t, -s)])
    b, R = skin([r + [(-x, y, z) for x, y, z in reversed(r[1:])] for r in rows])
    walls = [f for f in b.faces if all(abs(abs(v.co.x) - ROOT) < 1e-6 for v in f.verts)]; bmesh.ops.delete(b, geom=walls, context='FACES_ONLY')
    bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=1e-5)
    for sd in (-1, 1):
        loop = []
        for p in wing_ring(ROOT, sd): loop.append(min(b.verts, key=lambda v: (v.co - G(*p)).length))
        recess(b, loop, rib(sd), (-sd * .10, 0, 0))
    carve(b, CAMO[1], lambda x, y, z: abs(x) > .3 and y > -.72 and -z < 1.95); g2, g3 = 165, *m.gids(1)
    def paint(f):
        x, y, z = cen(f)
        if f.material_index == RIM: return BARE, PAINT, g3, True
        if f.material_index == CAP: return INSIDE, PAINT, g3, True
        n = f.normal
        if -z > FS[0]: return (WHITE if -z < FS[1] else BLACK), PLAIN, 43, False                                   # 翼根整流片伸進機身條紋的那一段：和機身同一個編號，條紋中間才不會畫出零件線
        return (UNDER, PLAIN, g2, False) if n.z < -.2 else (top(x, y, z), PAINT, g2, False)
    m.shell(b, paint)
    for sd in (-1, 1): spars(m, .48, .645, sd)
    canopy(m)
    # 無線電天線柱，照照片微微後傾
    solid(m, [(-.02, .54, -2.40), (.02, .54, -2.40), (.02, .54, -2.52), (-.02, .54, -2.52), (-.01, 1.18, -2.47), (.01, 1.18, -2.47), (.01, 1.18, -2.51), (-.01, 1.18, -2.51)], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], GREEN, PLAIN)
    return m

def rib(sd):
    """翼根斷面往內收：沿翼弦方向收 2.5 公分、上下收成八成"""
    wr = wing_ring(ROOT, 1); mid = {round(u[2], 3): (u[1] + l[1]) / 2 for u, l in zip(wr[1:5], wr[:5:-1])}
    def f(x, y, z):
        c = mid.get(round(z, 3), y); return (x, c + (y - c) * .8, z - .045 if z > .6 else (z + .16 if z < -1.9 else z))
    return f

def canopy(m):
    """風擋、滑動罩、後方固定窗。玻璃不透明，頂上亮、側面暗，框條另外做"""
    g = m.gids(5); y0 = .22
    def hoop(s, w, h, ym=.40): return [(-w, y0, -s), (-w, ym, -s), (-w * .80, ym + (h - ym) * .62, -s), (-w * .36, h, -s), (w * .36, h, -s), (w * .80, ym + (h - ym) * .62, -s), (w, ym, -s), (w, y0, -s)]
    def glass(rows, gid, light):
        b, R = skin(rows)
        m.shell(b, lambda f: (GLASS_L if f.normal.z > light else GLASS, PLAIN, gid, False))
    b, R = skin([[(-.20, .30, -.85), (-.20, .33, -.85), (-.15, .37, -.85), (-.06, .395, -.85), (.06, .395, -.85), (.15, .37, -.85), (.20, .33, -.85), (.20, .30, -.85)], hoop(1.27, .275, .625)])
    m.shell(b, lambda f: (GLASS_L if f.normal.z > .55 else GLASS, PLAIN, g[0], False))
    glass([hoop(1.31, .285, .648), hoop(1.56, .30, .672), hoop(1.84, .285, .628)], g[1], .62)
    for s, w, h, d in ((1.29, .295, .662, .045), (1.855, .295, .632, .05)):                                        # 風擋的弓架、滑動罩後框
        b, R = skin([hoop(s - d / 2, w, h), hoop(s + d / 2, w, h)]); m.shell(b, lambda f, k=g[2]: (FRAME, PLAIN, k, False))
    for sd in (-1, 1):
        bar(m, (sd * .07, .405, -.84), (sd * .11, .635, -1.27), .016, FRAME, PLAIN, 4)                              # 風擋正面兩側的框
        block(m, (.03, .035, .56), (sd * .297, .39, -1.575), FRAME, PLAIN)                                         # 滑動罩下緣的滑軌
        # 罩後的固定窗，貼在機背兩側
        q = []
        for s in (1.91, 2.24):
            r = ring(s, .012); q += [(sd * r[1][0], r[1][1], -s), (sd * r[2][0], r[2][1], -s), (sd * (r[2][0] - .06), r[2][1], -s), (sd * (r[1][0] - .06), r[1][1] - .03, -s)]
        solid(m, q, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], GLASS, PLAIN)

def wing(name, sd):
    m = Craft(name); g, ga, gf, gi = *((41, 8) if sd > 0 else (235, 6)), *m.gids(2)
    st = [ROOT] + WS + [3.55, 4.15, 4.60, 4.90, 5.17, 5.36, 5.48, 5.56, 5.60]
    b, R = skin([wing_ring(x, sd) for x in st], (False, False)); tip = wing_ring(TIP, sd); le, te = table(PLAN, TIP)
    end = b.verts.new(G(sd * TIP, tip[0][1], -(le + te) / 2))
    for i in range(len(R[-1])): b.faces.new([R[-1][i], R[-1][(i + 1) % len(R[-1])], end])
    recess(b, R[0], rib(sd), (sd * .10, 0, 0)); bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
    for f in WING_CAMO[sd > 0]: carve(b, lambda x, y, z, f=f: f(abs(x), -z), lambda x, y, z: abs(x) > WS[5] and upper(x, y, z))
    def paint(f):
        x, y, z = cen(f); a = abs(x); l, t = table(PLAN, a); k = (-z - l) / max(t - l, .01)
        if f.material_index == RIM: return BARE, PAINT, gi, True
        if f.material_index == CAP: return INSIDE, PAINT, gi, True
        up = f.normal.z > 0; gid = g
        if k > hinge_at(a) and WS[5] < a < 4.9: gid = ga                                                            # 副翼
        elif k > hinge_at(a) and a < WS[5] and not up: gid = gf                                                    # 襟翼只在下面
        if stripe(x): return stripe(x, up), PLAIN, gid, False
        if a > WS[5] and k < .02 and a < 5.45: return YELLOW, PAINT, g, False
        return ((wing_top(x, z) if a > WS[5] else top(x, y, z)) if up else UNDER), PAINT if up else PLAIN, gid, False
    m.shell(b, paint)
    spars(m, .665, .72, sd)
    gun(m, sd); radiator(m, sd)
    return m

def upper(x, y, z):
    a = abs(x); w = wing_ring(min(a, 5.6), 1); s = -z; ys = [(-p[2], p[1]) for p in w]; up, lo = ys[1:5], ys[:5:-1]
    def on(q): return min(q, key=lambda p: abs(p[0] - s))[1]
    return y > (on(up) + on(lo)) / 2

def gun(m, sd):
    """20 公厘機砲（C 翼內側砲位）：前緣伸出來的錐形套管、細砲管、空心砲口；外側砲位封起來的短管；翼面上容納彈鼓的水滴形鼓包"""
    x = 2.07; y = wing_ring(x, 1)[0][1] - .005; n = 7
    def circle(cx, cy, z, r): return [(sd * cx + r * math.cos(i / n * math.tau), cy + r * math.sin(i / n * math.tau), z) for i in range(n)]
    b, R = skin([circle(x, y, .40, .095), circle(x, y, .72, .085), circle(x, y, 1.02, .05), circle(x, y, 1.04, .034), circle(x, y, 1.50, .032)], (True, False))
    recess(b, R[-1], lambda a, c, z: (sd * x + (a - sd * x) * .62, y + (c - y) * .62, z), (0, 0, -.16)); g, g2 = m.gids(2)
    m.shell(b, lambda f: (BLACK, PLAIN, g, True) if f.material_index == CAP else ((GREY if -cen(f)[2] > -1.03 else STEEL), PAINT if -cen(f)[2] > -1.03 else STL, g, False))
    y2 = wing_ring(2.30, 1)[0][1]; bar(m, (sd * 2.30, y2, .45), (sd * 2.30, y2, .64), .05, DARK, PLAIN, 6)
    # 鼓包
    rows = []
    for s, w, h in ((.02, .03, .0), (.22, .15, .055), (.55, .17, .06), (1.0, .09, .03), (1.22, .02, .0)):
        q = []
        for dx, k in ((-w, 0), (-w * .55, .8), (0, 1), (w * .55, .8), (w, 0)):
            a = x + dx; wr = [(-p[2], p[1]) for p in wing_ring(a, 1)][1:5]; j = max(i for i in range(3) if wr[i][0] <= s or i == 0); u = (s - wr[j][0]) / (wr[j + 1][0] - wr[j][0]); yy = wr[j][1] + (wr[j + 1][1] - wr[j][1]) * u
            q.append((sd * a, yy + h * k - .012 * (k == 0), -s))
        q += [(sd * (x + w * .5), q[4][1] - .03, -s), (sd * (x - w * .5), q[0][1] - .03, -s)]; rows.append(q)
    b, R = skin(rows); m.shell(b, lambda f: (stripe(cen(f)[0]), PLAIN, g2, False))

def radiator(m, sd):
    """翼下散熱器：方形進氣口、往後收的箱子、後面的出氣口。底面跟著機翼漆條紋"""
    x0, x1 = W0 + .005, 1.305; g, = m.gids(1)
    def y(x, s): p = wing_ring(x, 1); q = [(-a[2], a[1]) for a in p[:5:-1]]; j = 1 if s < q[2][0] else 2; u = (s - q[j][0]) / (q[j + 1][0] - q[j][0]); return q[j][1] + (q[j + 1][1] - q[j][1]) * u
    rows = []
    for s, d, c in ((.38, .235, .03), (.62, .262, .03), (1.15, .235, .03), (1.52, .15, .02)):
        rows.append([(sd * x0, y(x0, s) + .02, -s), (sd * x1, y(x1, s) + .02, -s), (sd * x1, y(x1, s) - d + c, -s), (sd * (x1 - .05), y(x1, s) - d, -s), (sd * (x0 + .05), y(x0, s) - d, -s), (sd * x0, y(x0, s) - d + c, -s)])
    b, R = skin(rows, (False, False)); cx = sd * (x0 + x1) / 2
    for r, dz, k in ((R[0], -.14, .9), (R[-1], .14, .9)):
        cy = sum(v.co.z for v in r) / 6; recess(b, r, lambda a, c, z, cy=cy: (cx + (a - cx) * .92, cy + (c - cy) * .86, z), (0, 0, dz))
    carve(b, lambda a, c, z: abs(a) - WS[1], lambda a, c, z: True)
    def paint(f):
        a, c, z = cen(f)
        if f.material_index == CAP: return DARK, GRILLE, g, True
        side = abs(f.normal.x) > .7; return ((UNDER if side else stripe(a, False) or UNDER), PLAIN, g, False)
    m.shell(b, paint)

def tail():
    m = Craft('spitfire_tail'); g, gfin, grud, gs, ge, gi = 14, 28, 19, 25, 45, *m.gids(1)
    b, R = skin([[(x, y, -s) for x, y in ring(s)] for s in (JOINT, 5.70, 6.195)], (False, True))
    recess(b, R[0], lambda x, y, z: (x * .88, -.09 + (y + .09) * .9, z), (0, 0, -.12))
    for f in CAMO[2:]: carve(b, f, lambda x, y, z: True)
    m.shell(b, body_paint(g, gi))
    # 垂直安定面：前緣從機背一道弧線彎上去；方向舵的後緣是整條圓弧，一路到機身底
    rows = []
    for y, le, t in ((.27, 5.10, .085), (.40, 5.38, .08), (.50, 5.56, .074), (.70, 5.68, .066), (.90, 5.77, .056), (1.05, 5.86, .046), (1.155, 5.955, .034), (1.225, 6.07, .02)):
        k = le + (RUD - le) * .45; rows.append([(0, y, -le), (t * .92, y, -k), (t, y, -RUD), (-t, y, -RUD), (-t * .92, y, -k)])
    b, R = skin(rows)
    for f in CAMO[2:]: carve(b, f, lambda x, y, z: True)
    m.shell(b, lambda f: (top(*cen(f)), PAINT, gfin, False))
    rows = []
    for y, te, t in ((-.415, 6.27, .02), (-.385, 6.42, .035), (-.32, 6.55, .048), (-.20, 6.67, .058), (0, 6.76, .066), (.28, 6.78, .068), (.65, 6.745, .062), (.90, 6.675, .052), (1.08, 6.575, .041), (1.19, 6.46, .029), (1.24, 6.34, .018)): rows.append([(t, y, -RUD), (0, y, -te), (-t, y, -RUD)])
    b, R = skin(rows)
    for f in CAMO[3:]: carve(b, f, lambda x, y, z: True)
    m.shell(b, lambda f: (top(*cen(f)), PAINT, grud, False))
    for sd in (-1, 1):
        rows = []
        for x in (.06, .25, .40, .80, 1.2, 1.4, 1.5, 1.57, 1.605):
            le, te = table(TPLAN, x); c = te - le; t = .045 * c * (1 - .25 * x / 1.6); h = min(HINGE, le + c * .8)
            rows.append([(sd * x, TAIL_Y, -le), (sd * x, TAIL_Y + t, -(le + (h - le) * .35)), (sd * x, TAIL_Y + t * .62, -h), (sd * x, TAIL_Y, -te), (sd * x, TAIL_Y - t * .62, -h), (sd * x, TAIL_Y - t, -(le + (h - le) * .35))])
        b, R = skin(rows); fn = (lambda x, y, z: abs(x) - .95 - .5 * (-z - 5.8)) if sd > 0 else (lambda x, y, z: abs(x) - .7 + .5 * (-z - 5.8))
        carve(b, fn, lambda x, y, z: y > TAIL_Y)
        m.shell(b, lambda f, fn=fn, sd=sd: ((((GREY, GREEN) if sd > 0 else (GREEN, GREY))[fn(*cen(f)) > 0] if f.normal.z > 0 else UNDER), PAINT, ge if -cen(f)[2] > HINGE else gs, False))
    return m

def prop():
    """Rotol 四葉槳，直徑 3.27 公尺；從機頭看逆時針轉（繞 +z 正轉）。槳尖四吋黃漆"""
    m = Craft('spitfire_prop'); g, = m.gids(1); n = 12; zb = -.155
    b = bmesh.new(); R = [[b.verts.new(G(r * math.cos(i / n * math.tau), r * math.sin(i / n * math.tau), z)) for i in range(n)] for z, r in ((zb, .322), (.06, .295), (.26, .215), (.39, .115))]; tip = b.verts.new(G(0, 0, .45))
    for a, c in zip(R, R[1:]):
        for i in range(n): b.faces.new([a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]])
    for i in range(n): b.faces.new([R[-1][i], R[-1][(i + 1) % n], tip])
    b.faces.new(R[0]); m.shell(b, lambda f: (SKY, PAINT, g, False))
    for q in range(4):
        rows = []
        for r, c, t, deg in ((.20, .13, .06, 62), (.45, .20, .045, 52), (.85, .265, .03, 40), (1.22, .235, .02, 31), (1.52, .15, .012, 26), (1.635, .05, .006, 24)):
            a = math.radians(deg); ux, uz = math.cos(a), math.sin(a)                                                    # 弦線：前緣在 -x、偏前；厚度方向垂直弦線
            rows.append([(-ux * c * .45, r, uz * c * .45), (uz * t * .5, r, ux * t * .5), (ux * c * .55, r, -uz * c * .55), (-uz * t * .5, r, -ux * t * .5)])
        w = q * math.pi / 2; cs, sn = round(math.cos(w)), round(math.sin(w)); b, R = skin([[(x * cs - y * sn, x * sn + y * cs, z) for x, y, z in r] for r in rows]); g2, = m.gids(1)
        m.shell(b, lambda f: (YELLOW if math.hypot(cen(f)[0], cen(f)[1]) > 1.53 else BLACK, PLAIN, g2, False))
    return m

if __name__ == '__main__':
    models = [engine(), hull_mid(), wing('spitfire_wingL', 1), wing('spitfire_wingR', -1), tail(), prop()]
    pool(); export(models, 'allies')
    print('合計', sum(len(f) for m in models for _, f, *_ in m.parts), '面')
