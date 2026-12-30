# 英軍邱吉爾 Mk VII 步兵戰車（75 公厘砲，A22F），1944 年 6 月諾曼第、剛開下登陸艇的樣子。
# 用法：blender --background --python abendrot-godot/tools/blender/churchill.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 尺寸根據：
#   長 24 呎 5 吋（7.44 公尺）、寬 11 呎 4 吋（3.45 公尺，含兩側進氣箱）、高約 9 呎（2.74 公尺，到指揮塔潛望鏡）：Mk VII 比舊型寬、砲塔也高。
#     （History of War 把 Mk VII 的寬和高兩欄寫反了，它的 Mk VI 也是；常見的 3.25 公尺是 Mk III～VI 的寬度）
#   兩條履帶外緣寬 9 呎 1 吋（2.77）、每側 72 節、節距 7.96 吋（0.202）、每側 11 個 10 吋路輪、砲塔滾珠座圈 58 吋半（1.49）、
#     俯仰 -12.5～+20 度：AFV Weapons Profile 01（B. T. White）的規格表。
#   其他部位的位置照帝國戰爭博物館的 Mk VII 正側面照、四視圖與巴約諾曼第戰役紀念館的實車照片量出來。
# 前段履帶護板拆掉、只留中段和後段：護板本來就分三段可拆，加拿大檔案館 1944 年 6 月諾曼第的照片（MIKAN 5514351）就是這樣，翹起的履帶才看得到。
# Mk VII 是焊接車體、鑄造砲塔，外面沒有成排鉚釘，所以不用 ARMOR 材質。
# 座標：x 左右（+x 左舷）、y 向上（0＝履帶底）、z 往車頭；砲塔的零件以座圈中心為原點，主砲以耳軸為原點。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ships_kit                                    # 只借 trim（拿掉埋在別的零件裡、看不到的面）
from boats import *

# SCC 15 橄欖綠：深綠偏褐、低彩度；畫面上要比雪曼（偏灰綠）暖一點、暗一點，兩國的車才分得出來
BODY, BODY_D, BODY_L = rgb(0x4d4d33), rgb(0x3d3e2a), rgb(0x605f42)
MUD = rgb(0x8a7454)                                  # 乾掉的泥沙
TRK, TRK_L, IRON = rgb(0x3b3029), rgb(0x73583f), rgb(0x565049)
BLACK, TARP, KHAKI, BERET = rgb(0x141412), rgb(0x857a55), rgb(0x73684b), rgb(0x23252a)
TIN = rgb(0x73705a)                                  # 涉水筒的薄鐵皮：臨時裝的，沒有好好上漆

# ---- 主要尺寸 ----
ROOF = 1.62                                          # 車體頂
TUR = (0., 1.68, .18)                                # 砲塔座圈中心（座圈平面）
GUN = (0., .36, .78)                                 # 耳軸（以座圈中心為原點）：砲塔正面往內 0.2 公尺
MG = (.31, 1.33, 2.10)                               # 車體機槍球座
MUZZLE = 1.99                                        # 耳軸到砲口
CUP = (.42, -.41)                                    # 車長指揮塔中心（以座圈中心為原點）：在砲塔左後
WHEELS = [(2.52, .446)] + [(1.92 - .4834 * i, .27) for i in range(9)] + [(-2.59, .434)]     # 路輪 (z, y)：頭尾兩個翹起來
IDLER, SPROCKET = (3.08, 1.15), (-3.0, 1.10)         # 前惰輪、後驅動輪
IN, OUT = .825, 1.385                                # 履帶內外緣

def prism(m, pts, x0, x1, col, kind=PAINT):
    """側面輪廓 pts＝[(z, y)…] 沿著 x 拉出厚度"""
    n = len(pts); vs = [(x, y, z) for x in (x0, x1) for z, y in pts]
    solid(m, vs, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], col, kind)

def skin(m, rings, col, kind=PAINT):
    """一圈一圈接起來的殼：rings＝[[(x, y, z)…]…]，頭尾封口。col 可以每一圈一個顏色"""
    n = len(rings[0]); vs = [p for r in rings for p in r]
    if isinstance(col, list): col = [c for c in col for _ in range(n)]
    solid(m, vs, [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(len(rings) - 1) for i in range(n)] + [list(range(n)), [(len(rings) - 1) * n + i for i in range(n)]], col, kind)

def lathe(m, at, rows, col, kind=PAINT, n=12, axis='z'):
    """旋轉體：rows＝[(沿軸的位置, 半徑)…]，可以往回折做出空心的砲口。col 可以每一列一個顏色"""
    vs = []; cols = []
    for k, (t, r) in enumerate(rows):
        for i in range(n):
            a = (i + .5) / n * math.tau; u, w = r * math.cos(a), r * math.sin(a)
            vs.append({'z': (at[0] + u, at[1] + w, at[2] + t), 'x': (at[0] + t, at[1] + w, at[2] + u), 'y': (at[0] + u, at[1] + t, at[2] + w)}[axis]); cols.append(col[k] if isinstance(col, list) else col)
    e = (len(rows) - 1) * n
    solid(m, vs, [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(len(rows) - 1) for i in range(n)] + [list(range(n)), [e + i for i in range(n)]], cols, kind)

def carve(m, body, holes, col, kind=PAINT):
    """body 挖掉 holes（各是一個 Model，裡面一個零件）：凹洞的面塗成暗色。車體的座圈洞、引擎室、砲塔的砲口窗用"""
    def ob(part):
        me = bpy.data.meshes.new('t'); me.from_pydata([tuple(v) for v in part[0]], [], part[1]); o = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(o); return o
    base = ob(body.parts[0]); trees = []
    for h in holes:
        t = base.modifiers.new('b', 'BOOLEAN'); t.operation = 'DIFFERENCE'; t.solver = 'EXACT'; t.object = ob(h.parts[0]); trees.append(BVHTree.FromPolygons(h.parts[0][0], h.parts[0][1]))
    me = bpy.data.meshes.new_from_object(base.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=1e-4); bmesh.ops.dissolve_limit(b, angle_limit=.01, verts=b.verts[:], edges=b.edges[:]); bmesh.ops.triangulate(b, faces=b.faces[:]); b.normal_update()
    vs = []; fs = []; cols = []
    for f in b.faces:
        c = f.calc_center_median(); deep = any(t.find_nearest(c)[3] < 1e-3 for t in trees)
        fs.append([len(vs), len(vs) + 1, len(vs) + 2]); vs += [v.co.copy() for v in f.verts]; cols += [BLACK if deep else (col(v.co) if callable(col) else col) for v in f.verts]
    m.add(vs, fs, cols, kind, smooth=False); b.free()
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)

def rope(m, pts, r, col, n=4):
    tube(m, [G(*p) for p in pts], [r] * len(pts), col, n=n, kind=CLOTH)

# ---- 履帶 ----

def track_path():
    """繃緊的履帶：路輪、惰輪、驅動輪的外切線（凸包），照節距切成一節一節。回傳 [(z, y)…]，從車頂前段開始往前、繞過車頭、走地面、繞過車尾"""
    pts = []
    for (z, y), r in [(w, .195) for w in WHEELS] + [(IDLER, .385), (SPROCKET, .36)]:
        pts += [(z + r * math.cos(i / 40 * math.tau), y + r * math.sin(i / 40 * math.tau)) for i in range(40)]
    pts.sort(); cross = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    def half(seq):
        h = []
        for p in seq:
            while len(h) > 1 and cross(h[-2], h[-1], p) <= 0: h.pop()
            h.append(p)
        return h[:-1]
    hull = half(pts) + half(pts[::-1]); hull = hull[::-1]                 # 順時針：車頂往前、下去、往後
    k = max(range(len(hull)), key=lambda i: (hull[i][1] > 1.3) * 10 - hull[i][0]); hull = hull[k:] + hull[:k + 1]
    total = sum(math.dist(a, b) for a, b in zip(hull, hull[1:])); n = round(total / .2022); out = []
    for i in range(n):
        s = i * total / n
        for a, b in zip(hull, hull[1:]):
            d = math.dist(a, b)
            if s <= d: out.append((a[0] + (b[0] - a[0]) * s / d, a[1] + (b[1] - a[1]) * s / d)); break
            s -= d
    return out, total

def links(m, path, sd, rnd, step=1):
    """一段履帶：一條帶子，每一節外面加一道斜的著地齒（比帶子寬，邊緣才有一格一格的缺口）"""
    n = len(path); dirs = []
    for i in range(n):
        a, b = path[max(0, i - 1)], path[min(n - 1, i + 1)]; d = math.dist(a, b); dirs.append(((b[0] - a[0]) / d, (b[1] - a[1]) / d))
    x0, x1 = sd * (IN + .045), sd * (OUT - .045)
    rings = [[(x0, y - .025 * t[0], z + .025 * t[1]), (x1, y - .025 * t[0], z + .025 * t[1]), (x1, y + .025 * t[0], z - .025 * t[1]), (x0, y + .025 * t[0], z - .025 * t[1])] for (z, y), t in zip(path, dirs)]
    skin(m, rings, TRK, STL)
    for i in range(0, n - 1, step):
        (z0, y0), (z1, y1) = path[i], path[i + 1]; d = math.dist(path[i], path[i + 1]); tz, ty = (z1 - z0) / d, (y1 - y0) / d; nz, ny = -ty, tz      # n 朝外
        at = lambda s, h: (z0 + tz * s + nz * h, y0 + ty * s + ny * h)
        prism(m, [at(.03, .008), at(.19, .008), at(.155, .07)], sd * IN, sd * OUT, mix(TRK_L, MUD, rnd.random() * .7), STL)

def track(name, sd, m=None, lite=False, broken=False):
    """一側的履帶、懸吊、惰輪、驅動輪與護板"""
    m = m or Model(name); rnd = random.Random(7 + sd); path, _ = track_path(); X = lambda *v: [sd * q for q in v]
    top = [i for i, p in enumerate(path) if p[1] > 1.36 and -2.6 < p[0] < 2.05]           # 護板底下看不到的那一段不做
    run = [p for p in path[max(i for i in top if i < len(path) / 2) + 1:] if not (p[1] > 1.36 and -2.6 < p[0] < 2.05)]
    if broken: run = [p for p in run if p[1] < .11 and p[0] < 1.0]                          # 斷掉的那條只剩壓在輪子底下的一段，其他攤在前面（wreck 裡另外擺）
    links(m, run, sd, rnd, 2 if lite else 1)
    # 惰輪、驅動輪：從側面看得到支架後面露出來的一圈輪緣
    for (z, y), r in ((IDLER, .345), (SPROCKET, .32)):
        if broken and z > 0: continue
        lathe(m, (sd * .93, y, z), [(0, r), (sd * .33, r)], BODY, PAINT, 12 if not lite else 9, 'x')
    # 路輪、彈簧、搖臂：每側 11 組
    for i, (z, y) in enumerate(WHEELS):
        if lite and broken and i in (0, 3): continue
        lathe(m, (sd * .95, y, z), [(0, .17), (sd * .36, .17)], mix(BODY, MUD, .2 + .45 * rnd.random()), PAINT, 10 if not lite else 8, 'x')
        if not lite: lathe(m, (sd * 1.3, y, z), [(0, .07), (sd * .035, .055)], BODY_D if i % 4 else RUST, PAINT, 6, 'x')
        if not lite: drum(m, (sd * 1.12, y + .1, z - .02), (sd * 1.12, .74, z + .03), .085, IRON, STL, 6)
        prism(m, [(z + .06, .74), (z + .30, .74), (z + .33, .52), (z + .29, .36), (z + .21, .36), (z + .22, .54)], sd * 1.2, sd * 1.33, mix(BODY_D, MUD, .15 + .3 * rnd.random()), PAINT)
    prism(m, [(2.72, .76), (2.60, .60), (-2.45, .60), (-2.72, .76)], sd * 1.16, sd * 1.36, mix(BODY_D, MUD, .4), PAINT)       # 底下的懸吊大樑
    if broken: return m
    # 護板：中段（防滑條）與後段；前段拆掉了
    sec = [(IN - .02, 1.44), (1.5, 1.44), (1.5, 1.6), (1.46, 1.64), (IN - .02, 1.64)]
    for z0, z1, c in ((2.14, .62, BODY), (.60, -1.0, mix(BODY, BODY_L, .35)), (-1.02, -2.6, BODY)): loft(m, [(z, [(sd * x, y) for x, y in sec]) for z in (z0, z1)], c, PAINT)
    block(m, (.62, .13, .03), (sd * 1.15, 1.525, 2.15), BLACK, PLAIN)                                          # 履帶鑽進護板的那個口
    R = 1.2; arc = [(math.sqrt(R * R - t * t), TUR[2] + t) for t in [-.89 + 1.78 * i / 8 for i in range(9)]]      # 砲塔底下的弧形蓋板
    skin(m, [[(sd * x, y, z) for x, z in arc] for y in (1.63, 1.663)], BODY_D, PAINT)
    z = 1.95
    while z > -2.55:                                                                                          # 踏板上的防滑條
        dz = z - TUR[2]; x0 = max(IN + .02, math.sqrt(R * R - dz * dz) + .03 if abs(dz) < R else 0)
        if x0 < 1.4: prism(m, [(z - .025, 1.63), (z + .025, 1.63), (z, 1.66)], sd * x0, sd * 1.47, BODY_L, PAINT)
        z -= .47 if lite else .235
    outer = [(-2.6, 1.64), (-2.95, 1.625), (-3.22, 1.5), (-3.42, 1.28), (-3.47, 1.02)]; inner = [(z + .05 * k, y - .05) for k, (z, y) in enumerate(outer)]
    prism(m, outer + inner[::-1], sd * (IN - .02), sd * 1.5, BODY, PAINT)
    prism(m, [(-2.6, 1.44), (-2.6, 1.6), (-2.93, 1.59), (-3.18, 1.48), (-3.36, 1.27), (-3.4, 1.05), (-3.2, 1.16), (-2.95, 1.42)], sd * 1.44, sd * 1.495, BODY_D, PAINT)
    # 車尾翹起的地方掛著：一側兩個油桶、一側木箱（實車照片）
    block(m, (.6, .05, .2), (sd * 1.12, 1.03, -3.52), BODY_D, PAINT)
    if sd > 0:
        for x in (.97, 1.27): block(m, (.24, .36, .17), (x, 1.23, -3.53), BODY_L if x > 1 else KHAKI, PAINT, taper=.9)
    else: block(m, (.5, .3, .19), (-1.12, 1.2, -3.53), WOOD, WD)
    return m

# ---- 車體 ----

def muddy(rnd, y0=.72, y1=1.15):
    """越靠近履帶越多泥"""
    def f(p):
        t = max(0., min(1., (y1 - p[2]) / (y1 - y0))); return mix(BODY, MUD, t * (.55 + .35 * rnd.random()))
    return f

def hull(name, m=None, burnt=False):
    m = m or Model(name); rnd = random.Random(3)
    # 中間的車體：一整塊挖出砲塔座圈的洞和引擎室。車頭夾在兩條履帶中間、往後縮
    q = Model('q'); prism(q, [(2.7, .47), (2.86, .58), (2.86, .96), (2.06, 1.1), (2.04, ROOF), (-.97, ROOF), (-.97, 1.5), (-3.3, 1.5), (-3.3, .98), (-3.05, .62), (-2.8, .47)], -.8, .8, BODY)
    ring = Model('r'); lathe(ring, (0, 1.2, TUR[2]), [(0, .7), (.6, .7)], BODY, n=18, axis='y')
    bay = Model('b'); block(bay, (1.42, .9, 2.1), (0, 1.35, -2.1), BODY)
    carve(m, q, [ring, bay], muddy(rnd, .5, 1.1))
    # 座圈：砲塔拿掉後看得到的滾珠環
    vs = [(r * math.sin(i / 18 * math.tau), y, TUR[2] + r * math.cos(i / 18 * math.tau)) for r, y in ((.8, 1.6), (.8, 1.672), (.7, 1.672), (.7, 1.6)) for i in range(18)]
    solid(m, vs, [[k * 18 + i, k * 18 + (i + 1) % 18, (k + 1) % 4 * 18 + (i + 1) % 18, (k + 1) % 4 * 18 + i] for k in range(4) for i in range(18)], IRON, STL)
    drum(m, (0, 1.19, TUR[2]), (0, 1.235, TUR[2]), .66, rgb(0x2c2b27), PLAIN, 12); block(m, (.3, .22, .4), (-.35, 1.3, TUR[2] + .2), rgb(0x3a3a2e), PLAIN)       # 砲塔吊籃的地板、彈藥箱
    # 引擎室裡：燒過的水平對臥 12 缸引擎、變速箱（引擎蓋掀掉才看得到）
    block(m, (.56, .3, 1.0), (0, 1.02, -1.62), TRK, STL);
    for sd in (-1, 1): block(m, (.36, .22, .95), (sd * .46, 1.0, -1.62), rgb(0x2e2925), STL); bar(m, (sd * .3, 1.12, -1.3), (sd * .55, 1.34, -1.75), .05, RUST, STL, 5)
    drum(m, (-.5, 1.04, -2.7), (.5, 1.04, -2.7), .22, rgb(0x2b2826), STL, 8)
    for sd in (-1, 1):
        s = lambda x: sd * x
        # 兩側的彈藥與油箱艙：上下都有履帶繞過去
        prism(m, [(2.55, .74), (2.55, 1.0), (2.14, 1.42), (-2.6, 1.42), (-2.66, .74)], s(.78), s(1.38), BODY_D, PAINT)
        # 外側裝甲板：下緣濺滿泥巴
        st = [(2.62, 1.02), (2.18, 1.43), (1.5, 1.43), (.5, 1.43), (-.6, 1.43), (-1.7, 1.43), (-2.62, 1.43)]; rings = []; cols = []
        for z, top in st:
            ym = min(top - .02, 1.02 + rnd.uniform(-.14, .16)); rings.append((z, [(s(1.36), .73), (s(1.455), .73), (s(1.455), ym), (s(1.455), top), (s(1.36), top)]))
            cols += [MUD, MUD, mix(BODY, MUD, rnd.uniform(.15, .4)), BODY, BODY]
        loft(m, rings, cols, PAINT)
        # 往前伸出去托住惰輪的兩片支架（兩支「角」的骨架）、往後托住驅動輪的
        for a, b, c in ((1.27, 1.37, BODY), (.8, .9, BODY_D)):
            prism(m, [(2.1, 1.36), (2.75, 1.33), (3.08, 1.31), (3.24, 1.2), (3.22, 1.05), (3.02, .98), (2.8, .86), (2.62, .74), (2.1, .74)], s(a), s(b), c, PAINT)
            prism(m, [(-2.5, 1.42), (-2.85, 1.38), (-3.2, 1.2), (-3.26, 1.02), (-3.05, .86), (-2.75, .74), (-2.5, .74)], s(a), s(b), c, PAINT)
        lathe(m, (s(1.36), IDLER[1], IDLER[0]), [(0, .13), (s(.05), .11)], BODY_L, PAINT, 8, 'x')                       # 惰輪軸的調整座
        block(m, (.05, .16, .3), (s(1.385), IDLER[1], IDLER[0] - .2), BODY_D, PAINT)
        lathe(m, (s(1.36), SPROCKET[1], SPROCKET[0]), [(0, .2), (s(.06), .17)], BODY_L, PAINT, 10, 'x')                 # 末級減速的圓蓋
        # 圓形逃生門：Mk VII 改成圓的，鉸鏈在前側
        lathe(m, (s(1.45), 1.06, 1.12), [(0, .285), (s(.03), .27)], mix(BODY, BODY_L, .6), PAINT, 16, 'x')
        for y in (.955, 1.165): block(m, (.045, .07, .42), (s(1.49), y, 1.27), BODY, PAINT); block(m, (.06, .12, .1), (s(1.475), y, 1.49), BODY_D, PAINT)
        if burnt: continue
        for z in (.62, .42, .22): spare(m, (s(1.5), 1.02, z), s(1), rnd)                                           # 備用履帶片：直立掛三片，實車就是這樣
        rope(m, [(s(1.49), 1.2, 2.05), (s(1.5), 1.34, 1.5), (s(1.56), 1.34, .75), (s(1.56), 1.24, .1), (s(1.5), .98, -.45), (s(1.485), .83, -1.1), (s(1.485), .82, -2.0), (s(1.485), .9, -2.4)], .022, rgb(0x46423c), 3)      # 拖車鋼索
        block(m, (.05, .09, .16), (s(1.48), 1.18, 2.08), IRON, STL); block(m, (.05, .09, .16), (s(1.48), .92, -2.44), IRON, STL)
        block(m, (.012, .34, 1.25), (s(1.457), 1.3, -1.32), BLACK, GRILLE)                                          # 進氣口：進氣箱拿掉後看得到的洞
    # 駕駛板：右邊是駕駛的圓形觀察門，左邊是機槍的裝甲座
    lathe(m, (-.33, 1.37, 2.02), [(0, .19), (.07, .17)], BODY_L, PAINT, 12); block(m, (.3, .06, .05), (-.52, 1.43, 2.09), BODY_D); block(m, (.3, .06, .05), (-.52, 1.31, 2.09), BODY_D)
    lathe(m, (MG[0], MG[1], 2.02), [(0, .23), (.07, .21)], BODY_L, PAINT, 12); drum(m, (MG[0], MG[1], 2.05), (MG[0], MG[1], 2.095), .15, BLACK, PLAIN, 10)
    block(m, (1.56, .05, .1), (0, 1.1, 2.1), BODY_D)                                                           # 駕駛板根部的擋水條
    block(m, (1.6, .035, .5), (0, 1.62, 1.79), BODY_L);
    for sd in (-1, 1):
        block(m, (.56, .035, .54), (sd * .36, ROOF + .012, 1.24), BODY_L if sd > 0 else BODY)                        # 駕駛與機槍手的艙門
        lathe(m, (sd * .5, ROOF, 1.75), [(0, .1), (.05, .08)], BODY_D, PAINT, 8, 'y')                              # 潛望鏡（降下來）
        if not burnt: drum(m, (sd * .68, 1.19, 2.3), (sd * .68, 1.2, 2.42), .085, IRON, PAINT, 8); drum(m, (sd * .68, 1.2, 2.415), (sd * .68, 1.2, 2.43), .07, rgb(0xb9b48f), PLAIN, 8)       # 前燈
        block(m, (.05, .16, .05), (sd * .68, 1.1, 2.34), BODY_D); block(m, (.19, .03, .16), (sd * .68, 1.295, 2.4), BODY_D)
        block(m, (.1, .2, .22), (sd * .74, .98, -3.36), IRON, STL)                                               # 車尾的拖鉤座
        block(m, (.26, .2, .1), (sd * .4, .82, -3.24), BODY_D)
    block(m, (1.52, .06, .1), (0, .985, 2.82), BODY_L)                                                         # 車頭鑄造板的接縫
    block(m, (.09, .28, .1), (0, .76, 2.89), IRON, STL); tyre(m, (0, .6, 2.93), .07, .025, 'x', IRON, STL, 6, 3)       # 車頭拖環
    for y in (.6, .93): block(m, (.36, .07, .06), (-.42, y, 2.875), BODY_D)                                        # 車頭備用履帶片的托架
    if not burnt: spare(m, (-.42, .77, 2.9), 0, rnd); spare(m, (.42, .77, 2.9), 0, rnd); block(m, (.36, .07, .06), (.42, .6, 2.875), BODY_D)
    lathe(m, (.3, 1.26, -3.29), [(0, .16), (-.05, .14)], BODY_L, PAINT, 10); block(m, (.3, .34, .06), (-.35, 1.26, -3.31), BODY_L)      # 車尾檢修蓋
    bar(m, (0, 1.05, -3.28), (0, 1.05, -3.5), .06, IRON); block(m, (.2, .14, .1), (0, 1.05, -3.5), IRON, STL)           # 拖鉤
    return m

def spare(m, at, sd, rnd):
    """一片備用履帶：貼在側面（sd＝±1）或正面（sd＝0）"""
    x, y, z = at; c = mix(mix(TRK_L, IRON, .55), RUST, rnd.random() * .35)
    if sd: block(m, (.08, .52, .16), (x - sd * .01, y, z), c, STL); block(m, (.05, .5, .04), (x + sd * .05, y, z + .04), mix(c, IRON, .4), STL)
    else: block(m, (.5, .17, .08), (x, y, z), c, STL); block(m, (.48, .04, .05), (x, y - .04, z + .055), mix(c, IRON, .4), STL)

def engine(name, m=None, burnt=False):
    """引擎蓋、排氣管、車尾出風口、兩側凸出的進氣箱"""
    m = m or Model(name)
    block(m, (1.58, .13, 1.17), (0, 1.555, -1.56), BODY)
    for sd in (-1, 1):
        if not (burnt and sd > 0): block(m, (.6, .035, .98), (sd * .37, 1.635, -1.58), BODY_L)
        block(m, (.05, .05, .2), (sd * .37, 1.665, -1.3), IRON, STL)
    if burnt: block(m, (.6, .035, .95), (.75, 1.86, -1.62), RUST, PAINT, rot=(0, .15, 1.0))
    block(m, (1.6, .26, .3), (0, 1.6, -2.29), mix(BODY, BODY_L, .5), PAINT, taper=.88)                           # 橫在中間的裝甲風道
    block(m, (1.58, .1, .9), (0, 1.54, -2.88), BODY_D)
    for sd in (-1, 1):                                                                                       # Mk VII 的排氣歧管有裝甲罩，兩根管子往車尾
        loft(m, [(z, [(sd * .17 - w, 1.57), (sd * .17 + w, 1.57), (sd * .17 + w * .6, 1.57 + h), (sd * .17 - w * .6, 1.57 + h)]) for z, w, h in ((-2.4, .13, .17), (-2.82, .12, .15))], BODY_L, PAINT)
        lathe(m, (sd * .17, 1.65, -2.8), [(0, .05), (-.2, .055), (-.38, .095), (-.4, .095), (-.4, .07), (-.24, .045)][:4 if burnt else 6], [RUST, RUST, RUST, RUST, BLACK, BLACK][:4 if burnt else 6], STL, 6 if burnt else 8)
        block(m, (.3, .04, .5), (sd * .58, 1.6, -2.86), BODY)
        # 進氣箱：上半是朝上開口的格柵斗、下緣收進去，下半是一條凸出的箱子
        z0, z1 = -.6, -2.05
        if burnt and sd < 0: continue
        up = [(1.44, 1.24), (1.6, 1.24), (1.72, 1.45), (1.72, 1.56), (1.44, 1.56)]; low = [(1.44, .98), (1.62, .98), (1.725, 1.05), (1.725, 1.17), (1.62, 1.25), (1.44, 1.25)]
        for sec, c, a, b in ((up, BODY, z0, z1), (low, mix(BODY, BODY_L, .5), z0 + .04, z1 - .04)): loft(m, [(z, [(sd * x, y) for x, y in sec]) for z in (a, b)], c, PAINT)
        block(m, (.2, .02, 1.36), (sd * 1.585, 1.562, (z0 + z1) / 2), BLACK, GRILLE)
        for z in (-1.08, -1.56): block(m, (.2, .025, .035), (sd * 1.585, 1.572, z), BODY_L)
        for z in (z0 - .03, z1 + .03): block(m, (.27, .06, .05), (sd * 1.585, 1.55, z), BODY_L)
    # 車尾往下斜的出風口：一條一條的導風板
    prism(m, [(-3.3, 1.6), (-3.62, 1.44), (-3.62, 1.38), (-3.3, 1.45)], -.76, .76, BLACK, PAINT)
    for i in range(4): z = -3.35 - i * .075; block(m, (1.5, .03, .045), (0, 1.605 - i * .038, z), BODY_L, PAINT, rot=(.45, 0, 0))
    for sd in (-1, 1): prism(m, [(-3.28, 1.63), (-3.65, 1.46), (-3.66, 1.34), (-3.28, 1.42)], sd * .75, sd * .8, BODY, PAINT)
    return m

# ---- 砲塔 ----

def turret(name, m=None, burnt=False):
    m = m or Model(name)
    # 鑄造的側壁：正面兩角是大圓弧，左右不對稱（左後方被指揮塔撐出去），底部外張護住座圈
    plan = [(.52, .97), (-.52, .97), (-.68, .92), (-.77, .78), (-.92, -.28), (-.8, -1.0), (-.6, -1.15), (.42, -1.15), (.64, -1.06), (.98, -.5), (.93, -.1), (.8, .78), (.7, .92)]
    top = lambda z: .82 if z < .05 else .82 - .17 * (z - .05) / .92                                             # 車頂前半段往前斜下去
    ring = lambda k, y: [(x * k, y(z) if callable(y) else y, z * k) for x, z in plan]
    q = Model('q'); skin(q, [ring(1.045, .0), ring(1.045, .07), ring(1.0, .16), ring(1.0, lambda z: top(z) * .6), ring(.965, top)], BODY)
    win = Model('w'); block(win, (.6, .38, .6), (0, GUN[1] + .01, .9), BODY)
    carve(m, q, [win], BODY)
    skin(m, [ring(.955, lambda z: top(z) - .02), ring(.955, lambda z: top(z) + .025), ring(.9, lambda z: top(z) + .04)], BODY_L)       # 焊上去的車頂板
    # 指揮塔：八具潛望鏡一圈（Mk VII 的新設計）
    y = .84; lathe(m, (CUP[0], y, CUP[1]), [(0, .43), (.05, .42), (.09, .36), (.13, .34)], BODY, PAINT, 14, 'y')
    drum(m, (CUP[0], y + .1, CUP[1]), (CUP[0], y + .134, CUP[1]), .27, BLACK, PLAIN, 10)
    for i in range(8): a = (i + .5) / 8 * math.tau; block(m, (.13, .09, .08), (CUP[0] + .37 * math.sin(a), y + .1, CUP[1] + .37 * math.cos(a)), BODY_L if i % 2 else BODY_D, PAINT, rot=(0, a, 0))
    # 裝填手的雙開艙門（炸掉之後是一個黑洞）、通風罩、潛望鏡、煙幕彈發射器
    if burnt: block(m, (.42, .05, .64), (-.44, .845, -.42), BLACK, PLAIN, rot=(0, -.28, 0))
    else: block(m, (.42, .05, .64), (-.44, .87, -.42), BODY, PAINT, rot=(0, -.28, 0)); block(m, (.44, .06, .025), (-.44, .872, -.42), BODY_D, PAINT, rot=(0, -.28, 0))
    lathe(m, (-.06, .8, .34), [(0, .14), (.09, .12)], BODY_D, PAINT, 8, 'y')
    for x in (-.45, .5): block(m, (.16, .1, .18), (x, .83, .3), BODY_D, PAINT, taper=.8)
    drum(m, (-.62, .72, .52), (-.64, .86, .6), .045, IRON, STL, 6)
    # 後面的置物箱：下緣兩角斜切
    skin(m, [[(x, y1, z) for x, y1 in ((-.42, .26), (-.32, .18), (.32, .18), (.42, .26), (.42, .72), (-.42, .72))] for z in (-1.1, -1.66)], BODY, PAINT)
    skin(m, [[(-.44, .7, -1.12), (.44, .7, -1.12), (.44, .7, -1.68), (-.44, .7, -1.68)], [(-.44, .76, -1.12), (.44, .76, -1.12), (.44, .73, -1.68), (-.44, .73, -1.68)]], BODY_L, PAINT)
    if burnt: return m
    drum(m, (-.5, .81, -1.42), (.46, .81, -1.42), .1, TARP, CLOTH, 8)                                             # 捲起來的帆布綁在箱子上
    for x in (-.28, .26): drum(m, (x - .02, .81, -1.42), (x + .02, .81, -1.42), .112, ROPE, CLOTH, 8)
    drum(m, (.99, .74, -.68), (.84, .1, -.92), .055, BODY_D, PAINT, 6)                                            # 左後的旗筒
    # 側面的備用履帶片（英軍很愛掛）、鋪蓋捲
    rnd = random.Random(12)
    for i, z in enumerate((.45, .27, .09, -.09)):
        w = Model('w'); spare(w, (0, 0, 0), -1, rnd); x = -(.92 - (z + .28) * .15 / 1.06) - .03; lay(m, w, (x, .45, z), yaw=.14)
    for i, z in enumerate((.42, .24)):
        w = Model('w'); spare(w, (0, 0, 0), 1, rnd); x = .93 - (z + .1) * .13 / .88 + .03; lay(m, w, (x, .45, z), yaw=-.147)
    drum(m, (1.03, .56, .06), (1.05, .54, -.52), .095, TARP, CLOTH, 8);
    for z in (-.08, -.38): drum(m, (1.04, .55, z + .02), (1.04, .55, z - .02), .107, ROPE, CLOTH, 8)
    bar(m, (.0, .82, -.95), (.0, .98, -.95), .05, BODY_D, PAINT, 6); bar(m, (.0, .96, -.95), (.02, 2.0, -1.05), .013, IRON, STL, 3)     # 無線電天線
    return m

def lay(dst, src, at=(0, 0, 0), yaw=0., pitch=0., roll=0., col=None):
    """把另一個模型的零件轉個角度、搬到指定位置放進來。yaw 繞 y、pitch 繞 x（正＝車頭往下）、roll 繞 z；col 是改顏色的函式"""
    M = Matrix.Translation(G(*at)) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(pitch, 4, 'X') @ Matrix.Rotation(-roll, 4, 'Y')
    for v, f, c, k, _g, s in src.parts: dst.add([M @ p for p in v], f, [col(q) for q in c] if col else c, k, s)

def hatch(name, m=None):
    """車長艙門：兩片半圓門往左右掀開"""
    m = m or Model(name); y = .84 + .125
    for sd in (-1, 1):
        r = .28; pts = [(r * math.cos(a), r * math.sin(a)) for a in [math.pi * i / 6 for i in range(7)]]         # 半圓：直邊朝上
        x = CUP[0] + sd * .3; vs = [(x + sd * (t + (.27 - h) * .28), y + .27 - h + .02, CUP[1] + u) for t in (0, .035) for u, h in pts]
        solid(m, vs, [list(range(7)), list(range(7, 14))] + [[i, (i + 1) % 7, 7 + (i + 1) % 7, 7 + i] for i in range(7)], BODY_L if sd > 0 else BODY, PAINT)
        block(m, (.07, .05, .22), (x, y - .005, CUP[1]), BODY_D, PAINT)
        block(m, (.03, .05, .14), (x - sd * .0, y + .2, CUP[1]), IRON, STL)
    return m

def gun(name, m=None, q=0):
    """75 公厘 QF 砲：L/36.5，單室砲口制退器；內縮式砲盾埋在砲塔正面的窗裡"""
    m = m or Model(name)
    drum(m, (-.29, 0, 0), (.29, 0, 0), .185, BODY_D, PAINT, 10 - q)
    skin(m, [[(-.27, -.14, .08), (.27, -.14, .08), (.27, .15, .08), (-.27, .15, .08)], [(-.2, -.11, .24), (.24, -.11, .24), (.24, .12, .24), (-.2, .12, .24)]], BODY, PAINT)
    lathe(m, (0, 0, .2), [(0, .11), (.16, .1), (.18, .082), (.5, .075), (1.5, .062)], BODY, PAINT, 10 - q)
    # 制退器：前後兩個箍、中間開窗；砲口空心、內壁深色，看得到往裡縮的砲膛
    b = MUZZLE
    lathe(m, (0, 0, 0), [(b - .34, .062), (b - .32, .085), (b - .26, .088), (b - .24, .075), (b - .1, .075), (b - .08, .094), (b, .094), (b, .06), (b - .1, .05), (b - .24, .04)], [IRON, IRON, IRON, IRON, IRON, IRON, IRON, BLACK, BLACK, BLACK], STL, 12 - q)
    for sd in (-1, 1): block(m, (.03, .07, .11), (sd * .07, 0, b - .17), BLACK, PLAIN)
    drum(m, (.17, 0, .2), (.17, 0, .36), .035, IRON, STL, 6); drum(m, (.17, 0, .355), (.17, 0, .365), .022, BLACK, PLAIN, 6)                # 同軸機槍
    return m

def besa(name, m=None):
    """車體的貝沙機槍：球座、方形的槍身護罩、槍管"""
    m = m or Model(name)
    ball(m, (0, 0, 0), .155, BODY_D, 1., PAINT)
    skin(m, [[(-.085, -.09, .06), (.085, -.09, .06), (.085, .1, .06), (-.085, .1, .06)], [(-.055, -.055, .27), (.055, -.055, .27), (.055, .06, .27), (-.055, .06, .27)]], BODY, PAINT)
    lathe(m, (0, 0, .2), [(0, .03), (.34, .03), (.34, .018), (.24, .015)], [IRON, IRON, BLACK, BLACK], STL, 6)
    return m

def trunk(name, m=None):
    """涉水裝置：兩側進氣箱上面各接一根薄鐵皮風道、車尾出風口上面再一根，都高過砲塔頂、開口朝後；兩根排氣管接彎頭往上。
    推估的：三根風道是照狄厄普那批舊型的文字描述，沒找到 Mk VII 裝著它的清楚照片，外形與尺寸自己定"""
    m = m or Model(name)
    def duct(rows, inner):
        """rows＝[四個角…]，由下往上；頂端往內折出空心的開口"""
        c = [sum(q[i] for q in rows[-1]) / 4 for i in range(3)]; rim = [tuple(p[i] + (c[i] - p[i]) * .16 for i in range(3)) for p in rows[-1]]; deep = [tuple(p[i] + inner[i] for i in range(3)) for p in rim]
        skin(m, rows + [rim, deep], [mix(TIN, RUST, .35)] + [TIN] * (len(rows) - 1) + [BLACK, BLACK], PAINT)
    for sd in (-1, 1):
        q = lambda a, b, f, r: [(sd * a, *f), (sd * b, *f), (sd * b, *r), (sd * a, *r)]                          # f、r＝前緣與後緣的 (y, z)
        duct([q(1.455, 1.725, (1.565, -.62), (1.565, -2.03)), q(1.455, 1.725, (1.74, -.62), (1.74, -2.03)), q(1.465, 1.7, (2.16, -1.0), (2.16, -2.0)), q(1.465, 1.7, (2.56, -1.1), (2.5, -2.0)), q(1.465, 1.7, (2.76, -1.24), (2.58, -2.05)), q(1.465, 1.7, (2.86, -1.52), (2.6, -2.12))], (0, -.12, .16))
        for y, z0, z1 in ((1.75, -.6, -2.05), (2.17, -.98, -2.02)): block(m, (.29, .045, z0 - z1), (sd * 1.587, y, (z0 + z1) / 2), BODY_L, PAINT)          # 接縫的箍
        bar(m, (sd * 1.47, 2.3, -1.9), (sd * .7, 2.2, -3.4), .018, IRON, STL, 4)                                   # 拉到車尾風道的撐桿
        tube(m, [G(*p) for p in ((sd * .17, 1.65, -3.08), (sd * .17, 1.69, -3.17), (sd * .17, 1.84, -3.21), (sd * .17, 2.62, -3.21))], [.1, .09, .075, .075], RUST, n=7, kind=STL)
        lathe(m, (sd * .17, 2.6, -3.21), [(0, .085), (.1, .09), (.1, .065), (.02, .055)], [IRON, IRON, BLACK, BLACK], STL, 7, 'y')
    r = lambda w, f, b: [(w, *f), (w, *b), (-w, *b), (-w, *f)]
    duct([r(.74, (1.6, -3.3), (1.45, -3.66)), r(.74, (1.76, -3.3), (1.72, -3.66)), r(.56, (2.1, -3.31), (2.1, -3.62)), r(.56, (2.46, -3.31), (2.36, -3.64)), r(.56, (2.62, -3.38), (2.42, -3.7)), r(.56, (2.66, -3.52), (2.44, -3.76))], (0, -.08, .14))
    for y, w in ((1.76, .75), (2.1, .57)): block(m, (w * 2, .045, .36), (0, y, -3.475), BODY_L, PAINT)
    return m

def commander(name, m=None):
    """車長：黑色貝雷帽（皇家裝甲兵團）、耳機、戰鬥服，兩手扶著指揮塔"""
    m = m or Model(name); x, z = CUP; y = .95
    skin(m, [[(x + a * w, y + h, z + b * d) for a, b in ((-1, .6), (-.6, 1), (.6, 1), (1, .6), (1, -.6), (.6, -1), (-.6, -1), (-1, -.6))] for h, w, d in ((-.06, .17, .12), (.2, .2, .13), (.36, .235, .13), (.44, .15, .1))], KHAKI, CLOTH)
    drum(m, (x, y + .42, z), (x, y + .5, z + .01), .06, SKIN, PLAIN, 6)
    ball(m, (x, y + .58, z + .015), .105, SKIN, 1.15)
    ball(m, (x - .025, y + .675, z - .015), .15, BERET, .42, CLOTH)
    for sd in (-1, 1):
        drum(m, (x + sd * .09, y + .575, z), (x + sd * .13, y + .575, z), .048, BLACK, PLAIN, 6)
        a, b, c = (x + sd * .23, y + .37, z), (x + sd * .33, y + .17, z + .08), (x + sd * .27, y + .09, z + .3)
        tube(m, [G(*a), G(*b), G(*c)], [.07, .06, .045], KHAKI, n=5, kind=CLOTH); block(m, (.08, .06, .1), (c[0], c[1], c[2] + .04), SKIN, PLAIN)
    block(m, (.13, .07, .07), (x, y + .27, z + .16), IRON, PLAIN)                                                # 掛在胸前的望遠鏡
    return m

def wreck(name):
    """打壞燒毀的整車：左側履帶斷掉攤在前面、砲塔歪一邊、艙門炸開、砲管垂下來。燒焦的黑由程式的材質（burn）加，這裡只用鏽褐與深色"""
    m = Model(name); rnd = random.Random(21)
    def soot(k):
        return lambda c: mix(mix(c, rgb(0x5a3d2b), k), rgb(0x211c18), .35)
    base = Model('b'); hull('b', base, True); engine('b', base, True); track('b', -1, base, True); track('b', 1, base, True, True)
    for i, p in enumerate(base.parts): one = Model('p'); one.parts = [p]; lay(m, one, (0, -.034, 0), roll=.025, col=soot((i * 7 % 5) * .15 + .15))         # 左邊沒了履帶，車身往左沉
    # 斷掉的履帶：從前面的路輪底下拖出來攤在地上，末端捲起來
    path = [(1.0, .075), (1.4, .06), (1.9, .05)] + [(2.1 + .2 * i, .05 + (.03 if i % 3 == 0 else 0)) for i in range(11)] + [(4.3, .12), (4.46, .24), (4.5, .4), (4.4, .54), (4.22, .58)]
    lying = Model('t'); links(lying, path[::-1], 1, rnd, 1); lay(m, lying, (.04, 0, 0), yaw=.06, col=soot(.35))
    # 砲塔：被殉爆頂起來又落下，轉了 25 度、往右前方傾
    top = Model('g'); turret('g', top, True); g = Model('g'); gun('g', g, 4); lay(top, g, GUN, pitch=.2); lay(m, top, (-.12, 1.74, .2), yaw=-.45, pitch=.05, roll=.11, col=soot(.3))
    # 掉在旁邊的路輪與裝填手艙門
    lathe(m, (1.95, .06, 1.3), [(-.05, .17), (.12, .17)], soot(.5)(BODY), PAINT, 8, 'y'); block(m, (.5, .05, .64), (-1.95, .16, -.4), soot(.4)(BODY), PAINT, rot=(0, .5, .35))
    return m

def assemble():
    parts = {'churchill_hull': hull('churchill_hull'), 'churchill_eng': engine('churchill_eng'), 'churchill_trkL': track('churchill_trkL', 1), 'churchill_trkR': track('churchill_trkR', -1),
        'churchill_tur': turret('churchill_tur'), 'churchill_gun': gun('churchill_gun'), 'churchill_mg': besa('churchill_mg'), 'churchill_hatch': hatch('churchill_hatch'), 'churchill_trunk': trunk('churchill_trunk'), 'churchill_crew': commander('churchill_crew')}
    return parts

def shade(parts):
    """陰影照裝好的樣子一起算：車體、履帶、引擎同一套座標；艙門、車長跟砲塔同一套"""
    for group in (('hull', 'eng', 'trkL', 'trkR'), ('tur', 'hatch', 'crew')):
        around = [p for g in group if g != 'crew' for p in parts['churchill_' + g].parts]
        for g in group: parts['churchill_' + g].around = around + (parts['churchill_crew'].parts if g == 'crew' else [])

def trim(m):
    """只看自己這個部位：別的部位遮住的面要留著，那個部位被打掉時才不會破洞"""
    keep = m.__dict__.pop('around', None); out = ships_kit.trim(m)
    if keep: m.around = keep
    return out

if __name__ == '__main__':
    parts = assemble(); shade(parts)
    export(list(parts.values()) + [wreck('churchill_wreck')], 'allies', trim)
