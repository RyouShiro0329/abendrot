# 美軍 M4A1（75）雪曼：諾曼第登陸、剛開上沙灘的樣子（組名 allies）。搶灘開場與友軍增援用。
# 用法：blender --background --python abendrot-godot/tools/blender/sherman.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 座標照遊戲：+x 左舷、y 向上、+z 車頭。車體類的部位原點在地面、車體正中央；砲塔類的原點在座圈中心（RING），主砲原點在耳軸（TRUN）。
#
# 尺寸來源：
#   https://afvdatabase.com/usa/m4sherman.html（M4A1 75）：車長 230 吋、車寬 103 吋、到艙門頂 108 吋、火線高 88 吋、
#     離地 17 吋、兩條履帶中心距 83 吋、接地長 147 吋、座圈直徑 69 吋、履帶寬 16.56 吋、節距 6 吋、每側 79 節、主動輪 13 齒、
#     每側三組懸吊各兩個路輪、托帶輪在每組的後上方、俯仰 +25～-12 度、砲塔正面 3 吋傾 30 度、車首 37～55 度、引擎蓋是整片的門。
#   https://www.tapatalk.com/groups/missinglynx/viewtopic.php?p=1732281（搜尋摘要）：主動輪節圓 25.038 吋；同站另一篇：同組兩路輪軸距 33 吋。
#   https://en.wikipedia.org/wiki/75_mm_gun_M2–M6：M3 是 40 倍徑，管長 3 公尺。 https://en.wikipedia.org/wiki/M2_Browning：全長 1.654、槍管 1.143 公尺。
#   位置與弧線量自 https://www.the-blueprints.com/ 的 M4A1 三面圖（38690、9103、47624，站方公開的預覽圖），以車寬、履帶、路輪對過比例，誤差約 2～3 公分。
#   深涉水進排氣筒：https://worldwarphotos.info/gallery/usa/tanks/sherman/tanks-and-other-equipment-loaded-in-a-lct-ready-for-the-invasion-of-france
#     與 https://www.historyofwar.org/Pictures/pictures_sherman_DWG_beach.html 兩張 1944 年 6 月的照片：兩支寬扁的方筒，頂端都往車頭方向彎。沒有查到圖面尺寸，照車體比例估計。
# 選的型式：早期小艙門車體（駕駛罩凸出）、三片式傳動殼、低尾艙砲塔配兩片對開的車長艙門、M34A1 全寬防盾、右頰補鑄裝甲、車側補焊裝甲板。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boats import *
from mathutils import Matrix

OD, OD_D, OD_L = rgb(0x4f523d), rgb(0x3f4336), rgb(0x5f6349)            # 橄欖綠：本色、暗、曬淡
MUD, SAND_BAG, KHAKI, LEATHER = rgb(0x6d5f46), rgb(0x8c7f5f), rgb(0x86794f), rgb(0x54402d)
LINK, LINK_D, VOID, SOOT = rgb(0x47443c), rgb(0x3b3933), rgb(0x17150f), rgb(0x2b2622)

RING = (0, 1.95, 0)                           # 座圈中心
TRUN = (0, 2.235, .70)                        # 耳軸：高度＝火線高 88 吋；前後量自側視圖防盾的圓心
MUZZLE = 2.10                                 # 砲口離耳軸多遠（砲口剛好在車首正上方，資料寫「前方超出 0」）
W, SPON = 1.31, 1.20                          # 車體半寬、舷台底高
PIT_X, PIT_Z, PIT_Y = .74, -1.22, 1.22        # 引擎艙：半寬、前壁、底
TRACK_X, TRACK_W = 1.054, .42
BOGIES = (1.59, .115, -1.33)                  # 三組懸吊的中心
SPROCKET, IDLER = (2.50, .745, .30), (-2.51, .70, .279)      # (z, y, 履帶內面半徑)
CUPOLA = (-.43, -.28)                         # 車長艙門中心（砲塔座標 x、z）：在右側，裝填手在左側
ROOF = .67                                    # 砲塔頂

def table(rows):
    def f(t):
        if t <= rows[0][0]: return rows[0][1]
        for (a, u), (b, v) in zip(rows, rows[1:]):
            if t <= b: return u + (v - u) * (t - a) / (b - a)
        return rows[-1][1]
    return f

# ---- 形狀工具 ----

COARSE = [False]                              # 做殘骸時開：圓形零件的邊數打七折，遠看一樣、省面
def sides(n): return max(6, round(n * .35) * 2) if COARSE[0] else n
def drum(m, a, b, r, col, kind=STL, n=10): bar(m, a, b, r, col, kind, sides(n))

def cast(m, verts, faces, col, kind=PAINT, sharp=38, cuts=()):
    """鑄造件：封閉外形，夾角小的邊平滑相接、大的邊是硬邊。col 可以是顏色或 f(點, 法線)。cuts＝要挖掉的形狀 [(verts, faces)…]（座圈井、引擎艙）。"""
    def bm(vs, fs):
        b = bmesh.new(); ids = [b.verts.new(G(*v)) for v in vs]
        for f in fs: b.faces.new([ids[i] for i in f])
        bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=.0008); bmesh.ops.dissolve_degenerate(b, edges=b.edges[:], dist=.0005)
        bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); return b
    b = bm(verts, faces)
    if cuts:
        def obj(name, b_):
            me = bpy.data.meshes.new(name); b_.to_mesh(me); b_.free(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
        o = obj('cast', b); tools = [obj('cut%d' % i, bm(*c)) for i, c in enumerate(cuts)]
        for t in tools: d = o.modifiers.new(t.name, 'BOOLEAN'); d.operation = 'DIFFERENCE'; d.solver = 'EXACT'; d.object = t
        b = bmesh.new(); b.from_mesh(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh())
        bmesh.ops.dissolve_limit(b, angle_limit=.01, verts=b.verts[:], edges=b.edges[:])
        for x in [o] + tools: bpy.data.objects.remove(x)
    bmesh.ops.triangulate(b, faces=b.faces[:]); b.normal_update()
    edges = [e for e in b.edges if len(e.link_faces) == 2 and e.calc_face_angle(9) > math.radians(sharp)]
    bmesh.ops.split_edges(b, edges=edges); b.verts.index_update()
    if callable(col):
        cs = []
        for v in b.verts:
            n = V((0, 0, 0))
            for f in v.link_faces: n += f.normal * f.calc_area()
            n.normalize(); cs.append(col((v.co.x, v.co.z, -v.co.y), (n.x, n.z, -n.y)))
    else: cs = [col] * len(b.verts)
    m.add([v.co.copy() for v in b.verts], [[v.index for v in f.verts] for f in b.faces], cs, kind, smooth=True); b.free()

def tubes(rings):
    """一圈一圈接起來、頭尾封口 → (頂點, 面)"""
    n = len(rings[0]); k = len(rings) - 1
    return [p for r in rings for p in r], [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(k) for i in range(n)] + [list(range(n)), [k * n + i for i in range(n)]]

def spin(at, axis, rows, n=12):
    """車床件：rows＝[(沿軸多遠, 半徑)…]，往前走再折回來就是空心的，頭尾寫同一點就是一個環；軸 axis 是 x、y 或 z。"""
    out = []; n = sides(n)
    for d, r in rows:
        ring = []
        for i in range(n):
            a = (i + .5) / n * math.tau; u, w = r * math.cos(a), r * math.sin(a)
            ring.append({'x': (at[0] + d, at[1] + u, at[2] + w), 'y': (at[0] + u, at[1] + d, at[2] + w), 'z': (at[0] + u, at[1] + w, at[2] + d)}[axis])
        out.append(ring)
    if rows[0] != rows[-1]: return tubes(out)
    k = len(rows) - 1; return [p for r in out[:-1] for p in r], [[j * n + i, j * n + (i + 1) % n, (j + 1) % k * n + (i + 1) % n, (j + 1) % k * n + i] for j in range(k) for i in range(n)]      # 頭尾同一點：環，不封口

def slab(x0, x1, y0, y1, z0, z1):
    return tubes([[(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)] for z in (z0, z1)])

def extrude_x(prof, x0, x1):
    """側面輪廓 [(z, y)…] 往左右拉成實體"""
    return tubes([[(x, y, z) for z, y in prof] for x in (x0, x1)])

def spoked(m, x, y, z, r, sd, cols, n=10, t=.03):
    """輪子朝外的那一面：扇形一深一淺，遠看就是輪輻"""
    n = sides(n); vs = []; fs = []; cs = []; P_ = lambda a, rr, xx: G(xx, y + rr * math.sin(a), z + rr * math.cos(a))
    for i in range(n):
        a, b_ = i / n * math.tau, (i + 1) / n * math.tau; c = cols[i % len(cols)]; q = [P_(0, 0, x + sd * t), P_(a, r, x + sd * t), P_(b_, r, x + sd * t), P_(a, r, x), P_(b_, r, x), P_(0, 0, x)]
        k = len(vs); vs += q; cs += [c] * 6
        for f in ([0, 1, 2], [1, 3, 4], [1, 4, 2], [5, 4, 3]): fs.append([k + j for j in (f if sd < 0 else f[::-1])])
    m.add(vs, fs, cs, PAINT, smooth=False)

def brick(m, at, up, fwd, size, col, kind=PAINT, taper=1., lift=0.):
    """貼著斜面擺的方塊：up 是那一面的法線，fwd 是方塊的 z 方向；at 是底面中心"""
    y = V(up).normalized(); x = y.cross(V(fwd)).normalized(); z = x.cross(y); o = V(at) + y * lift; sx, sy, sz = size
    vs = []
    for v in (0, 1):
        k = taper if v else 1.
        for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)): vs.append(tuple(o + x * (a * sx / 2 * k) + y * (v * sy) + z * (b_ * sz / 2 * k)))
    solid(m, vs, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col, kind)

def bag(m, at, yaw, col=SAND_BAG, s=1.):
    """沙包：中間鼓、兩頭收"""
    c, d = math.cos(yaw), math.sin(yaw); rs = []
    for u, k in ((-.24, .55), (-.12, 1.), (.12, 1.), (.24, .55)):
        rs.append([(at[0] + (u * c + w * d) * s, at[1] + v * s, at[2] + (-u * d + w * c) * s) for w, v in ((-.13 * k, .02), (.13 * k, .02), (.12 * k, .1 * k + .02), (0, .13 * k + .02), (-.12 * k, .1 * k + .02))])
    cast(m, *tubes(rs), col, CLOTH, 60)

def can(m, at, yaw=0., col=OD_L):
    """二十公升油桶（約 0.35 × 0.47 × 0.17 公尺）"""
    block(m, (.34, .42, .16), (at[0], at[1] + .21, at[2]), col, PAINT, rot=(0, yaw, 0)); block(m, (.2, .05, .07), (at[0], at[1] + .445, at[2]), mul(col, .8), PAINT, rot=(0, yaw, 0))

def roll(m, a, b, r, col, n=8):
    """捲起來的帆布、鋪蓋，兩道綁帶"""
    bar(m, a, b, r, col, CLOTH, n)
    for t in (.22, .78):
        p = [a[i] + (b[i] - a[i]) * t for i in range(3)]; d = V(b) - V(a); d.normalize(); q = V(p)
        bar(m, tuple(q - d * .025), tuple(q + d * .025), r * 1.07, mul(col, .55), CLOTH, n)

# ---- 鑄造車體的弧線（量自三面圖） ----

mid_y = table([(-2.80, 1.60), (-2.3, 1.73), (-1.7, 1.84), (-1.2, 1.915), (-.9, 1.95), (.95, 1.95), (1.2, 1.915), (1.5, 1.83), (1.75, 1.71), (1.95, 1.54), (2.1, 1.38), (2.24, 1.225)])
edge_y = table([(-2.80, 1.42), (-2.3, 1.53), (-1.5, 1.64), (-.6, 1.71), (.4, 1.73), (1.0, 1.68), (1.4, 1.58), (1.75, 1.44), (2.0, 1.31), (2.24, 1.205)])

def half(z):
    """車體在 z 的半邊剖面，從舷台底外側到車頂中央"""
    s, c = edge_y(z), mid_y(z); d = c - s; w = W - (.05 if z < -2.75 else 0)
    return [(w, SPON), (w, max(SPON + .004, s - .1)), (w - .05, max(SPON + .008, s + .28 * d)), (w - .17, s + .68 * d), (w - .36, s + .88 * d), (.45, c)]

def deck(x, z):
    """車體頂面在 (x, z) 的高度"""
    p = half(z)[::-1]; x = abs(x)
    if x <= p[0][0]: return p[0][1]
    for (a, u), (b_, v) in zip(p, p[1:]):
        if x <= b_ and b_ > a: return u + (v - u) * (x - a) / (b_ - a)
    return p[-1][1]

def lean(x, z):
    """那一點的法線"""
    e = .04; return (-(deck(x + e, z) - deck(x - e, z)) / (2 * e), 1., -(deck(x, z + e) - deck(x, z - e)) / (2 * e))

def lay(m, x, z, size, col, kind=PAINT, yaw=0., taper=1., lift=0.):
    """貼著車體頂面放一塊東西"""
    brick(m, (x, deck(x, z), z), lean(x, z), (math.sin(yaw), 0, math.cos(yaw)), size, col, kind, taper, lift - .012)

def grime(base):
    """越靠下泥越多、曬到太陽的頂面淡一點"""
    def f(p, n):
        c = mix(base, OD_L, .35) if n[1] > .75 else base
        return mix(c, MUD, max(0., min(.75, (1.45 - p[1]) * .8 + .18 * noise.noise(V(p) * 2.3))))
    return f

# ---- 車體 ----

def hull(burnt=False):
    m = Model('sherman_hull'); body = grime(OD)
    zs = [-2.80, -2.74, -2.3, -1.7, -1.2, -.6, .4, .95, 1.25, 1.5, 1.72, 1.92, 2.1, 2.24]
    rings = [[(x, y, z) for x, y in half(z)] + [(-x, y, z) for x, y in half(z)[::-1]] for z in zs]
    def tone(p, n):
        if math.hypot(p[0], p[2]) < .88 and p[1] < 1.949 and n[1] > -.5: return VOID
        if abs(p[0]) < PIT_X + .004 and p[2] < PIT_Z + .004 and (n[1] > .9 and p[1] < 1.3 or abs(n[1]) < .5 and (n[2] < -.5 and p[2] > -1.5 or abs(n[0]) > .8)): return SOOT
        return body(p, n)
    cast(m, *tubes(rings), tone, PAINT, 38, [spin((0, 0, 0), 'y', [(1.32, .855), (2.1, .855)], 20), slab(-PIT_X, PIT_X, PIT_Y, 2.2, -2.95, PIT_Z)])
    # 下車體：離地 17 吋；車尾板往上收。舷台底是履帶的頂，塗暗
    cast(m, *extrude_x([(2.1, 1.215), (2.1, .43), (-2.28, .43), (-2.72, .66), (-2.62, 1.215)], -.78, .78), grime(OD_D), ARMOR)
    # 傳動殼：三片用螺栓接起來的鑄件，兩道直的接合凸緣
    nose = [(2.05, 1.215), (2.3, 1.222), (2.48, 1.19), (2.64, 1.09), (2.735, .95), (2.75, .82), (2.70, .67), (2.56, .52), (2.34, .43), (2.05, .425)]
    for a, b_ in ((-.79, -.41), (-.41, .41), (.41, .79)): cast(m, *extrude_x(nose, a, b_), grime(OD if a > -.5 and b_ < .5 else OD_D))
    big = [(z + (.045 if z > 2.4 else 0), y + (.02 if y > 1.1 else -.012 if y < .6 else 0)) for z, y in nose]
    for x in (-.41, .41): cast(m, *extrude_x(big, x - .03, x + .03), grime(OD_L))
    block(m, (1.62, .07, .09), (0, 1.235, 2.25), OD_D, PAINT)                                                    # 傳動殼與鑄造車體之間的螺栓凸緣
    for sd in (-1, 1):
        drum(m, (sd * .77, SPROCKET[1], SPROCKET[0]), (sd * .835, SPROCKET[1], SPROCKET[0]), .27, mix(OD_D, MUD, .4), PAINT, 10)       # 最終傳動殼：履帶拿掉後的收尾
        for z in BOGIES: block(m, (.045, .42, .5), (sd * .79, .8, z), mix(OD, MUD, .5), PAINT)                    # 懸吊的安裝座
        block(m, (.05, .3, .42), (sd * .79, IDLER[1], -2.42), mix(OD, MUD, .5), PAINT)                            # 惰輪座
        # 前擋泥板、後擋泥板
        cast(m, *tubes([[(sd * .8, y, z), (sd * x, y, z), (sd * x, y + .035, z), (sd * .8, y + .035, z)] for z, y, x in ((2.16, 1.2, 1.305), (2.46, 1.195, 1.30), (2.68, 1.145, 1.27), (2.83, 1.06, 1.2))]), mix(OD, MUD, .3), PAINT, 50)
        block(m, (.5, .03, .16), (sd * 1.04, 1.17, -2.86), mix(OD_D, MUD, .4), PAINT, rot=(-.5, 0, 0))
        # 駕駛與副駕駛頭上的鑄造凸罩，正面有直視窗；頂上是小艙門與潛望鏡
        hood = [[(sd * .53 + k * u, y, z) for u, y in ((-1, lo), (1, lo), (.94, lo + (hi - lo) * .7), (.6, hi), (-.6, hi), (-.94, lo + (hi - lo) * .7))] for z, lo, hi, k in ((1.90, 1.52, 1.60, .20), (1.76, 1.56, 1.83, .23), (1.62, 1.62, 1.895, .25), (1.3, 1.75, 1.945, .26), (.98, 1.85, 1.952, .24))]
        cast(m, *tubes(hood), grime(OD_L), PAINT, 48)
        brick(m, (sd * .53, 1.735, 1.83), (0, .45, 1), (0, 1, 0), (.24, .015, .06), VOID, PLAIN)
        cast(m, *spin((sd * .53, 1.93, 1.17), 'y', [(0, .18), (.042, .175)], 12), OD, PAINT, 30); block(m, (.17, .05, .08), (sd * .53, 1.94, 1.43), OD_D, PAINT)
        block(m, (.1, .1, .1), (sd * .6, .6, 2.66), STEEL, STL)                                                   # 拖車鉤座
        # 頭燈：底座、燈罩、玻璃
        y = deck(.86, 2.04)
        if burnt: continue
        block(m, (.07, .12, .07), (sd * .86, y + .04, 2.04), OD_D, PAINT); cast(m, *spin((sd * .86, y + .13, 1.99), 'z', [(0, .045), (.05, .075), (.11, .075), (.112, .06)], 8), lambda p, n: rgb(0x9a977f) if n[2] > .9 else OD_D)
    # 車首機槍：在右側（副駕駛），鑄造凸座、球座、槍管
    cast(m, *spin((-.50, 1.44, 2.0), 'z', [(-.08, .2), (.05, .2), (.13, .14)], 10), grime(OD_L), PAINT, 50)
    if not burnt: ball(m, (-.50, 1.44, 2.12), .085, STEEL, 1., STL)
    bar(m, (-.50, 1.44, 2.06), (-.50, 1.455, 2.52), .024, DARK, STL, 5)
    # 車側補焊的裝甲板（擋彈藥架）：右側兩塊、左側一塊
    for sd, z, l in ((-1, .72, .78), (-1, -.62, .82), (1, .25, .86)): block(m, (.035, .33, l), (sd * (W + .012), 1.42, z), OD_L if z < .5 else mix(OD, OD_L, .5), PAINT)
    # 座圈：車體上高出一圈的擋片，座圈內徑 69 吋；拿掉砲塔看進去是黑的戰鬥室
    cast(m, *spin((0, 0, 0), 'y', [(1.93, .855), (1.93, 1.03), (1.975, 1.0), (1.975, .855), (1.93, .855)], 20), mix(STEEL, OD_D, .5), PAINT, 30)
    drum(m, (0, 1.3, 0), (0, 1.36, 0), .84, SOOT, PLAIN, 14); block(m, (.36, .3, .36), (-.42, 1.5, .1), LEATHER, CLOTH); block(m, (.3, .34, .7), (.5, 1.5, -.3), OD_D, PAINT)       # 吊籃底板、座椅、彈藥架
    # 引擎艙底的兩根引擎座：拿掉引擎蓋看得到
    for sd in (-1, 1): block(m, (.1, .09, 1.35), (sd * .42, PIT_Y + .04, -1.95), RUST, STL)
    drum(m, (0, PIT_Y + .2, PIT_Z - .02), (0, PIT_Y + .2, PIT_Z + .02), .3, STEEL, STL, 10)
    # 車尾下板：兩扇引擎檢修門（在排氣口底下）
    tilt = math.atan2(.10, .555)
    for sd in (-1, 1): block(m, (.42, .4, .04), (sd * .22, .92, -2.685), OD, PAINT, rot=(-tilt, 0, 0))
    block(m, (.16, .14, .16), (0, .62, -2.74), STEEL, STL)                                                       # 後拖車鉤
    if not burnt: stow(m)
    return m

def stow(m):
    """登陸時掛在車外的東西：都低於主砲俯角 -10 度掃過的高度"""
    for i, x in enumerate((-.08, .25, .58)): bag(m, (x, 1.215, 2.37), .1 * (i - 1), mul(SAND_BAG, 1 - .08 * i))         # 傳動殼上緣的沙包
    bag(m, (.1, 1.33, 2.33), -.1, mul(SAND_BAG, .95)); bag(m, (.42, 1.33, 2.33), .12)
    for i in range(5): lay(m, -.14 + i * .165, 1.98, (.15, .06, .40), mix(LINK, RUST, .15 if i % 2 else .3), PAINT)    # 車首的備用履帶片
    y = lambda x, z: deck(x, z)
    roll(m, (1.07, y(1.07, -1.35) + .05, -1.35), (1.07, y(1.07, -2.45) + .05, -2.45), .088, CANVAS)               # 左後舷台上的帆布捲
    lay(m, -1.04, -1.62, (.30, .10, .52), WOOD, WD, .04); lay(m, -1.0, -2.2, (.2, .05, .62), WOOD, WD, .1)             # 右後：彈藥箱、工具
    bar(m, (-.86, y(.86, -1.9) + .03, -1.9), (-.86, y(.86, -2.6) + .03, -2.6), .022, WOOD, WD, 4)
    pts = []                                                                                                      # 左舷的拖車鋼纜：貼著車體肩線
    for z in (1.45, 1.1, .5, -.2, -.8, -1.25): (x0, y0), (x1, y1) = half(z)[2:4]; k = math.hypot(x1 - x0, y1 - y0); t = .35; pts.append(G(x0 + (x1 - x0) * t + (y1 - y0) / k * .014, y0 + (y1 - y0) * t + (x0 - x1) / k * .014, z))
    tube(m, pts, [.024] * 6, LINK_D, 5, STL)
    for sd in (-1, 1):                                                                                             # 車尾兩側的油桶架
        block(m, (.42, .03, .22), (sd * 1.0, 1.215, -2.905), STEEL, STL); can(m, (sd * 1.0, 1.23, -2.905), .03 * sd, OD_L if sd > 0 else OD_D)
        block(m, (.4, .035, .02), (sd * 1.0, 1.48, -2.995), LEATHER, CLOTH)

# ---- 引擎艙：甲板（整片的門）、進氣擋板、格柵、車尾上板與排氣口 ----

def engine():
    m = Model('sherman_eng'); x = PIT_X - .006; paint = grime(OD)
    def lid(z0, z1, col, kind=PAINT, drop=.0):
        cast(m, *tubes([[(-x, SPON + .12, z), (x, SPON + .12, z), (x, deck(x, z) - drop, z), (.45, mid_y(z) - drop, z), (-.45, mid_y(z) - drop, z), (-x, deck(x, z) - drop, z)] for z in (z0, z1)]), col, kind)
    lid(-1.235, -1.70, paint); brick(m, (0, mid_y(-1.475) - .01, -1.475), lean(0, -1.475), (0, 0, 1), (1.2, .022, .36), mix(OD_D, DARK, .4), GRILLE)      # 進氣格柵
    lid(-1.70, -2.26, paint); lid(-2.26, -2.79, paint)                                                            # 引擎檢修門（整片）
    for z in (-1.27, -1.68): brick(m, (0, mid_y(z) - .02, z), lean(0, z), (0, 0, 1), (1.34 if z > -1.5 else 1.2, .085 if z > -1.5 else .035, .07), OD_L, PAINT, .94)       # 進氣口前後的擋板
    for sd in (-1, 1): brick(m, (sd * .635, deck(.635, -1.47) - .02, -1.47), lean(.3, -1.47), (0, 0, 1), (.07, .085, .42), OD_L, PAINT, .94)
    lay(m, 0, -1.98, (.035, .02, .5), OD_D)
    for sd in (-1, 1):
        for z in (-1.8, -2.16): lay(m, sd * .52, z, (.2, .035, .06), STEEL, STL)                                   # 鉸鏈
        for z in (-1.82, ): drum(m, (sd * .25, mid_y(z) - .01, z), (sd * .25, mid_y(z) + .035, z), .07, OD_L, PAINT, 8)   # 油箱蓋
    lay(m, 0, -2.52, (.9, .02, .035), OD_D); lay(m, .3, -2.4, (.12, .05, .05), STEEL, STL)
    # 車尾上板，底下是兩支排氣管與集氣的擋板
    block(m, (2 * x, .40, .05), (0, 1.40, -2.80), OD, PAINT)
    for sd in (-1, 1):
        drum(m, (sd * .5, 1.13, -2.55), (sd * .5, 1.10, -2.90), .085, RUST, STL, 8); drum(m, (sd * .5, 1.101, -2.89), (sd * .5, 1.1, -2.905), .06, VOID, PLAIN, 8)
    block(m, (1.3, .16, .3), (0, 1.17, -2.68), mix(RUST, OD_D, .5), PAINT)
    return m

# ---- 履帶與懸吊 ----

def belt(n_=79):
    """繞著主動輪、六個路輪、惰輪、三個托帶輪的履帶內面路線 → 等分成 79 節的 (z, y)（殘骸用少一點）"""
    r = .254; c = [SPROCKET, (BOGIES[0] + .42, .334, r), (BOGIES[2] - .42, .334, r), IDLER] + [(z - .48, .91, .085) for z in BOGIES[::-1]]
    n = len(c); touch = []; pts = []
    for i in range(n):                                     # 外公切線：路線走 車頭 → 車底 → 車尾 → 車頂，圓都在路線的左手邊（z 向右、y 向上來看是順時針）
        (z0, y0, r0), (z1, y1, r1) = c[i], c[(i + 1) % n]; a = math.atan2(y1 - y0, z1 - z0) + math.acos((r0 - r1) / math.dist((z0, y0), (z1, y1)))
        touch.append(a)
    for i in range(n):
        a0, a1 = touch[i - 1], touch[i]; turn = (a0 - a1) % math.tau; z, y, rr = c[i]
        if turn > 1.5 * math.pi: turn = 0.                 # 托帶輪上幾乎是直的
        k = max(1, round(turn / .12))
        for j in range(k + 1): pts.append((z + rr * math.cos(a0 - turn * j / k), y + rr * math.sin(a0 - turn * j / k)))
    pts.append(pts[0]); seg = [math.dist(p, q) for p, q in zip(pts, pts[1:])]; total = sum(seg); out = []
    for i in range(n_):
        s = (i + .5) / n_ * total; k = 0
        while s > seg[k]: s -= seg[k]; k += 1
        t = s / seg[k]; p, q = pts[k], pts[k + 1]; out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out, total

def shoe(m, x, z, y, dz, dy, pitch, col, nz, ny, kind=PAINT):
    """一節履帶：貼地那一面比較短，節與節之間就有凹槽"""
    h = .078; w = TRACK_W / 2; vs = []
    for k, L in ((0., .5), (1., .33)):
        for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)): vs.append((x + a * w, y + b_ * L * pitch * dy + k * h * ny, z + b_ * L * pitch * dz + k * h * nz))
    solid(m, vs, [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], col, kind)

def tread(sd, name, links=79, burnt=False):
    m = Model(name); rnd = random.Random(7 + sd); X = sd * TRACK_X; pts, total = belt(links or 79); pitch = total / max(1, links)
    if sd > 0 and not burnt: print('履帶一圈 %.2f 公尺（實車 79 節 × 6 吋 ＝ 12.04）' % total)
    for i, (z, y) in enumerate(pts if links else []):
        a, b_ = pts[i - 1], pts[(i + 1) % links]; dz, dy = b_[0] - a[0], b_[1] - a[1]; L = math.hypot(dz, dy); dz /= L; dy /= L
        c = (LINK, LINK_D)[i % 2]; c = mix(c, MUD, .45 if y < .3 else rnd.uniform(.05, .22)); c = mix(c, RUST, .22) if rnd.random() < .12 else c
        shoe(m, X, z, y, dz, dy, pitch, c, *((dy, -dz) if (dy * (z - 0) - dz * (y - .6)) > 0 else (-dy, dz)))
    dirt = grime(OD); hub = [mix(OD, MUD, .35), mix(OD_D, DARK, .55)]
    for z0 in BOGIES:                                                                                           # 三組懸吊
        for dz in (.42, -.42):
            drum(m, (X - .114, .334, z0 + dz), (X + .114, .334, z0 + dz), .25, RUBBER, PLAIN, 12)
            spoked(m, X + sd * .112, .334, z0 + dz, .185, sd, hub, 10)
        cast(m, *tubes([[(x, y, z0 + k) for x, k in ((sd * .81, -w), (X + sd * .13, -w), (X + sd * .13, w), (sd * .81, w))] for y, w in ((.52, .15), (.62, .15), (.88, .21), (.97, .23))]), dirt, PAINT, 45)      # 裝渦形彈簧的鑄造座
        if not burnt:
            for k in (-.075, .075): block(m, (.02, .22, .05), (X + sd * .135, .75, z0 + k), DARK, PLAIN)          # 彈簧座的直槽
        for k in (-1, 1):                                                                                      # 兩支平衡臂
            a, b_ = (z0 + k * .04, .53), (z0 + k * .43, .335); block(m, (.05, .10, .46), (X + sd * .15, (a[1] + b_[1]) / 2, (a[0] + b_[0]) / 2), mix(OD_L, MUD, .3), PAINT, rot=(math.atan2(.195, .39) * k, 0, 0))
        block(m, (.24, .035, .5), (X, .982, z0 + .02), STEEL, STL)                                               # 托帶的滑板
        drum(m, (X - .15, .91, z0 - .48), (X + .15, .91, z0 - .48), .083, RUST, STL, 7)                           # 托帶輪與它的支臂
        block(m, (.05, .07, .34), (X - sd * .02, .925, z0 - .33), OD_D, PAINT)
    # 主動輪（前）：外側齒圈 13 齒
    z, y, _r = SPROCKET; star = []
    for i in range(26): a = i / 26 * math.tau; r = .352 if i % 2 else .27; star.append((z + r * math.cos(a), y + r * math.sin(a)))
    cast(m, *extrude_x(star, X + sd * .15, X + sd * .19), mix(STEEL, OD_D, .4), PAINT, 20)
    drum(m, (sd * .80, y, z), (X + sd * .16, y, z), .23, OD_D, PAINT, 9); spoked(m, X + sd * .19, y, z, .2, sd, hub, 12, .025); drum(m, (X, y, z), (X + sd * .245, y, z), .085, OD_L, PAINT, 7)
    # 惰輪（後）
    z, y, _r = IDLER
    drum(m, (X - .11, y, z), (X + .11, y, z), .273, STEEL, STL, 12); spoked(m, X + sd * .108, y, z, .21, sd, hub, 12); drum(m, (sd * .79, y, z), (X + sd * .16, y, z), .06, OD_D, PAINT, 6)
    return m

# ---- 砲塔 ----

FOOT = [(0, .93), (.36, .915), (.68, .76), (.90, .45), (1.0, .06), (.99, -.30), (.87, -.70), (.70, -1.0), (.50, -1.14), (0, -1.17)]        # 底緣半邊（x, z）
TOP = [(0, .47), (.28, .46), (.50, .37), (.65, .20), (.73, 0), (.74, -.30), (.70, -.66), (.58, -.88), (.42, -1.0), (0, -1.03)]              # 頂緣半邊
BEND = [1.1, 1.15, 1.6, 2.6, 3.6, 4.2, 5., 6., 6.5, 6.5]                                                                                # 各點怎麼由下往上收：正面是直的斜面、側面到肩膀才圓

def shell_at(i, t, sd=1):
    f = max(0., t) ** BEND[i]; a, b_ = FOOT[i], TOP[i]; return (sd * (a[0] + (b_[0] - a[0]) * f), t * ROOF, a[1] + (b_[1] - a[1]) * f)

def turret(burnt=False):
    m = Model('sherman_tur'); rnd = random.Random(3); paint = lambda p, n: mix(mix(OD, OD_L, .4) if n[1] > .7 else OD, OD_D, max(0., .3 - p[1])); N = len(FOOT)
    ring = lambda t, y=None: [((lambda p: (p[0], p[1] if y is None else y, p[2]))(shell_at(i, t))) for i in range(N)] + [((lambda p: (p[0], p[1] if y is None else y, p[2]))(shell_at(i, t, -1))) for i in range(N - 2, 0, -1)]
    ty, tz = TRUN[1] - RING[1], TRUN[2]
    def tone(p, n): return VOID if abs(p[0]) < .468 and math.hypot(p[1] - ty, p[2] - tz) < .27 and p[2] < .945 else paint(p, n)
    cast(m, *tubes([ring(t) for t in ((.015, .4, .7, .9, 1.) if burnt else (.015, .2, .45, .66, .82, .93, 1.))] + [[(x * .55, ROOF + .022, z * .55 - .08) for x, _y, z in ring(1.)]]), tone, PAINT, 40, [spin((-.465, ty, tz), 'x', [(0, .262), (.93, .262)], 16)])
    cast(m, *spin((0, 0, 0), 'y', [(-.10, .845), (.012, .845)], 18), STEEL, STL, 30)                                                    # 座圈：伸進車體裡，拿起來看得到
    for sd in (-1, 1): cast(m, *spin((sd * .482 - .02, ty, tz), 'x', [(0, .262), (.04, .262)], 14), OD_D)            # 防盾兩端的固定頰板
    # 右頰補鑄的裝甲：射手那一側內壁削薄了，外面補一塊
    grid = [[V(shell_at(i, t, -1)) for t in (.16, .45, .74)] for i in (2, 3, 4)]; c = V((0, .25, .1)); vs = []
    for k in (-.02, .03):
        for r_ in grid:
            for p in r_: d = (p - c); d.y *= .4; d.normalize(); q = p + d * k; vs.append(tuple(q))
    I = lambda k, a, b_: k * 9 + a * 3 + b_
    fs = [[I(k, a, b_), I(k, a + 1, b_), I(k, a + 1, b_ + 1), I(k, a, b_ + 1)] for k in (0, 1) for a in (0, 1) for b_ in (0, 1)]
    rim = [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)]; fs += [[I(0, *a), I(0, *b_), I(1, *b_), I(1, *a)] for a, b_ in zip(rim, rim[1:] + rim[:1])]
    cast(m, vs, fs, mix(OD, OD_L, .5), PAINT, 50)
    # 左側的手槍射口、吊環
    block(m, (.09, .24, .26), (.95, .25, -.54), OD_L, PAINT, rot=(0, -.32, 0)); block(m, (.03, .12, .14), (1.0, .25, -.555), OD_D, PAINT, rot=(0, -.32, 0))
    for x, z in ((.62, .42), (-.62, .42), (.62, -.74), (-.62, -.74)): block(m, (.04, .09, .1), (x, .60, z), STEEL, STL)
    # 頂上：車長艙門的座圈（中間是黑的洞）、通風蓋、兩具潛望鏡、尾部通風蓋、天線座
    cx, cz = CUPOLA
    cast(m, *spin((cx, 0, cz), 'y', [(ROOF - .05, .30), (ROOF - .05, .46), (ROOF + .05, .45), (ROOF + .075, .42), (ROOF + .075, .34), (ROOF + .026, .33)], 16), OD_D, PAINT, 30); cast(m, *spin((cx, ROOF + .02, cz), 'y', [(0, .332), (.012, .332)], 14), VOID, PLAIN, 30)
    cast(m, *spin((.03, ROOF, .23), 'y', [(-.02, .14), (.05, .13), (.085, .06)], 10), OD_L, PAINT, 60)
    for x, z in ((-.52, .28), (.44, .16)): drum(m, (x, ROOF - .04, z), (x, ROOF + .03, z), .12, OD_D, PAINT, 8); block(m, (.15, .07, .08), (x, ROOF + .06, z), OD, PAINT)
    cast(m, *spin((.33, ROOF, -.62), 'y', [(-.04, .13), (.05, .12), (.08, .05)], 10), OD, PAINT, 60)
    if burnt: return m
    drum(m, (.52, ROOF - .1, -.78), (.52, ROOF + .08, -.78), .05, DARK, STL, 6); bar(m, (.52, ROOF + .05, -.78), (.55, ROOF + 1.55, -.90), .029, DARK, STL, 4)
    # 尾艙後面綁的行李：兩捲鋪蓋、一個彈藥箱，下面有托架
    for x in (-.42, .42): block(m, (.05, .05, .36), (x, .13, -1.26), STEEL, STL)
    roll(m, (-.56, .27, -1.29), (.52, .27, -1.29), .125, CANVAS); roll(m, (-.44, .49, -1.27), (.36, .49, -1.27), .11, KHAKI)
    block(m, (.05, .4, .02), (-.05, .35, -1.41), LEATHER, CLOTH)
    return m

def gun():
    """M3 主砲與 M34A1 防盾。防盾是以耳軸為軸心的圓筒，俯仰時外形不變、不會露縫；左邊是同軸機槍、右邊是瞄準鏡，左右不一樣"""
    m = Model('sherman_gun'); paint = lambda p, n: mix(OD, OD_D, .35 if n[1] < -.3 else 0.)
    cast(m, *spin((-.46, 0, 0), 'x', [(0, .252), (.92, .252)], 18), paint, PAINT, 30)
    cast(m, *tubes([[(x * k, y * k, z) for x, y in ((-.18, -.2), (.18, -.2), (.18, .2), (-.18, .2))] for z, k in ((.1, .95), (.25, .95), (.30, .75))]), OD_L, PAINT, 30)     # 中間的砲身座
    cast(m, *spin((0, 0, 0), 'z', [(.2, .14), (.36, .13), (.39, .108), (.60, .10), (.61, .08)], 12), paint, PAINT, 30)
    cast(m, *spin((0, 0, 0), 'z', [(.55, .078), (1.3, .067), (MUZZLE, .057), (MUZZLE, .041), (MUZZLE - .24, .038)], 10), lambda p, n: VOID if math.hypot(p[0], p[1]) < .045 else mix(OD, STEEL, .35), PAINT, 40)
    drum(m, (.29, .02, .2), (.29, .02, .30), .06, OD_L, PAINT, 8); bar(m, (.29, .02, .28), (.29, .02, .40), .026, DARK, STL, 6)                                      # 同軸機槍（左）
    block(m, (.17, .16, .12), (-.31, .05, .235), OD_L, PAINT, taper=.85); block(m, (.08, .07, .02), (-.31, .05, .30), VOID, PLAIN); block(m, (.2, .03, .16), (-.31, .145, .245), OD_D, PAINT)       # 瞄準鏡窗與遮簷（右）
    return m

def machinegun():
    """.50 M2 機槍：全長 1.654 公尺，槍架立在艙門座圈前緣，底板落在砲塔頂上"""
    m = Model('sherman_mg'); x, z = CUPOLA[0], CUPOLA[1] + .53; y = ROOF + .44
    block(m, (.2, .05, .16), (x, ROOF + .035, z), STEEL, STL); bar(m, (x, ROOF + .04, z), (x, y - .06, z), .035, STEEL, STL, 6)
    block(m, (.13, .1, .16), (x, y - .06, z), OD_D, PAINT); block(m, (.11, .15, .52), (x, y + .05, z - .02), DARK, STL)
    bar(m, (x, y + .06, z + .22), (x, y + .06, z + .52), .038, STEEL, STL, 6); bar(m, (x, y + .06, z + .5), (x, y + .06, z + 1.31), .024, DARK, STL, 5)
    block(m, (.13, .2, .28), (x + .13, y + .02, z + .02), OD_L, PAINT)                                             # 彈藥箱
    for k in (-.05, .05): bar(m, (x + k, y + .03, z - .26), (x + k, y + .10, z - .37), .02, WOOD, WD, 4)
    return m

def hatch():
    """車長艙門：轉環加兩片對開的半圓門，都掀開立著"""
    m = Model('sherman_hatch'); cx, cz = CUPOLA; y = ROOF + .07
    cast(m, *spin((cx, y, cz), 'y', [(0, .335), (0, .41), (.03, .40), (.03, .335), (0, .335)], 16), OD_L, PAINT, 30)
    for sd in (-1, 1): flap(m, cx + sd * .375, y + .02, cz, sd)
    return m

def flap(m, x, y, z, sd, tip=.16):
    arc = [(.33 * math.cos(a), .33 - .33 * math.sin(a)) for a in [i / 7 * math.pi for i in range(8)]]
    f = lambda u, v, t: (x + sd * (v * tip + t), y + v, z + u)
    cast(m, *tubes([[f(u, v, t) for u, v in arc] for t in (0., .035)]), lambda p, n: OD_L if n[0] * sd > 0 else mix(OD_D, DARK, .3), PAINT, 30)
    block(m, (.07, .06, .16), (x + sd * .01, y, z), STEEL, STL)

def crew():
    """探出上半身的車長：戰車兵皮帽加耳機、戰車夾克，右手扶著右邊的艙門、左手搭在機槍握把後面"""
    m = Model('sherman_crew'); cx, cz = CUPOLA[0], CUPOLA[1] - .07; y = ROOF + .03; O = lambda x, v, z: (cx + x, y + v, cz + z)
    body = [[O(x * w, v, z * d + s) for x, z in ((-1, -.4), (-.55, -1), (.55, -1), (1, -.4), (.9, .75), (-.9, .75))] for v, w, d, s in ((0, .17, .12, 0), (.2, .185, .125, 0), (.42, .215, .12, -.01), (.50, .17, .10, -.01), (.54, .07, .06, 0))]
    cast(m, *tubes(body), KHAKI, CLOTH, 60)
    cast(m, *tubes([[O(x * .075, v, z * .08 + s) for x, z in ((-1, -.5), (0, -1), (1, -.5), (.8, .7), (0, 1.1), (-.8, .7))] for v, s in ((.52, 0), (.60, .015), (.70, .02))]), SKIN, PLAIN, 70)     # 臉
    cast(m, *tubes([[O(x * k, v, z * k + .005) for x, z in ((-1, -.55), (-.5, -1.1), (.5, -1.1), (1, -.55), (.92, .6), (.4, 1.05), (-.4, 1.05), (-.92, .6))] for v, k in ((.675, .108), (.74, .118), (.79, .098), (.82, .04))]), LEATHER, CLOTH, 70)      # 皮帽
    for sd in (-1, 1): drum(m, O(sd * .085, .635, 0), O(sd * .125, .635, 0), .05, DARK, PLAIN, 7)                    # 耳機
    block(m, (.17, .045, .03), O(0, .725, .13), DARK, PLAIN)                                                      # 推到額頭上的風鏡
    block(m, (.05, .10, .02), O(.05, .30, .10), LEATHER, CLOTH)
    arm = lambda a, b_, c, h: (tube(m, [G(*O(*a)), G(*O(*b_)), G(*O(*c))], [.062, .055, .042], KHAKI, 6, CLOTH), cast(m, *spin(O(h[0], h[1] - .035, h[2]), 'y', [(0, .03), (.035, .048), (.075, .03)], 6), SKIN, PLAIN, 80))
    arm((-.17, .43, 0), (-.30, .22, .06), (-.40, .36, .12), (-.425, .385, .135)); arm((.17, .43, 0), (.21, .24, .16), (.06, .33, .27), (.03, .345, .29))
    return m

# ---- 深涉水進排氣筒 ----

def trunk():
    """兩支寬扁的鐵皮方筒：前面那支罩在進氣格柵上，後面那支接在車尾排氣口外，頂端都往車頭彎"""
    m = Model('sherman_trunk'); w = .69; paint = lambda p, n: mix(OD_D, OD, .5 + .5 * noise.noise(V(p) * 1.7))
    for z0, y0, y1, d in ((-1.99, PIT_Y + .02, 3.22, .36), (-3.22, 1.0, 3.16, .36)):
        f = lambda z, y: (z0 + z, y1 + y)
        back = [f(0, -.42), f(.02, -.22), f(.10, -.07), f(.24, 0), f(.40, -.01), f(.53, -.09), f(.63, -.24)]          # 背面到帽簷的弧
        # 筒身加彎頭：開口面往裡退，兩側的鐵皮和帽簷凸出來，看得到黑的開口
        cast(m, *extrude_x([(z0, y0), (z0, y1 - .5)] + back + [f(.55, -.17), f(.33, -.44), (z0 + d, y1 - .56), (z0 + d, y0)], -w, w), lambda p, n, z0=z0, y1=y1: VOID if n[1] < -.3 and p[1] > y1 - .5 else paint(p, n), PAINT, 40)
        for sd in (-1, 1): cast(m, *extrude_x(back + [f(d, -.56), f(0, -.56)], sd * w - .02, sd * w + .02), OD_D, PAINT, 40)
        for y in (y0 + (.9 if z0 > -2.5 else .62), y1 - .58): block(m, (2 * w + .05, .05, d + .05), (0, y, z0 + d / 2), OD_L, PAINT)       # 筒身的接縫箍
    for sd in (-1, 1): bar(m, (sd * .5, 2.62, -1.98), (sd * .5, 2.55, -2.88), .022, LINK_D, STL, 4)                   # 兩支筒之間的拉桿
    return m

# ---- 省面：自己擋住自己的面不匯出 ----

DIRS = [V((math.cos(i * 2.39996) * math.sqrt(1 - z * z), math.sin(i * 2.39996) * math.sqrt(1 - z * z), z)) for i in range(160) for z in [1 - (i + .5) / 80]]

def trim(m):
    """從面上幾個點往外看，每個方向都被同一個網格的其他零件擋住，就是埋在裡面的面。只看自己這個網格：別的部位拿掉時不會露出洞。"""
    vs = []; fs = []
    for verts, faces, *_ in m.parts: k = len(vs); vs += verts; fs += [[k + i for i in f] for f in faces]
    tree = BVHTree.FromPolygons(vs, fs); out = []
    for verts, faces, cols, kind, gid, smooth in m.parts:
        keep = []
        for f in faces:
            a, b_, c = (verts[i] for i in f); n = (b_ - a).cross(c - a)
            if n.length < 1e-9: continue
            n.normalize(); mid = (a + b_ + c) / 3; seen = False
            k = max(2, min(40, math.ceil(max((a - b_).length, (b_ - c).length, (c - a).length) / .05)))           # 每 5 公分看一點：大三角形露出一小角也要留
            for q in [mid] + [(a * i + b_ * j + c * (k - i - j)) / k * .96 + mid * .04 for i in range(k + 1) for j in range(k + 1 - i)]:
                o = q + n * .002
                if any(d.dot(n) > .03 and tree.ray_cast(o, d)[0] is None for d in DIRS): seen = True; break
            if seen: keep.append(f)
        used = sorted({i for f in keep for i in f}); at = {i: k for k, i in enumerate(used)}
        if keep: out.append(([verts[i] for i in used], [[at[i] for i in f] for f in keep], [cols[i] for i in used], kind, gid, smooth))
    return out

# ---- 燒毀的整車 ----

def graft(dst, src, mat=Matrix.Identity(3), shift=(0, 0, 0), tint=lambda c, p: c):
    """把一個部位搬進殘骸：mat 是遊戲座標的旋轉，shift 是位移"""
    for verts, faces, cols, kind, gid, smooth in src.parts:
        vs = []; cs = []
        for v, c in zip(verts, cols): p = mat @ V((v.x, v.z, -v.y)) + V(shift); vs.append(G(*p)); cs.append(tint(c, p))
        dst.parts.append((vs, faces, cs, kind, gid, smooth)); dst.bodies.append(0)

def wreck():
    """被打穿、彈藥殉爆後燒毀：砲塔掀起來歪著落回去、砲管下垂、艙門炸開、左邊履帶斷掉攤在地上、引擎蓋掀開"""
    COARSE[0] = True; m = Model('sherman_wreck'); rnd = random.Random(11); ASH = rgb(0x8d8272)
    def burn(c, p):
        if max(c) < .1: return c                                                                                # 洞裡的黑留著
        a, b_ = (.5 + .5 * noise.noise(V(p) * f + V((3, 1, 7))) for f in (1.7, 3.1)); heat = max(0., min(1., .25 + (p[1] - .7) * .55 + (.35 if p[2] < -.8 else 0) + (a - .5) * .9))      # 戰鬥室與引擎那邊燒得最兇，車首下緣還留著原本的漆
        c = mix(mul(c, .62), mix(RUST, SOOT, b_ * .75), heat); return mix(c, ASH, .5) if a * b_ > .36 and p[1] > 1.3 else c
    list_ = Matrix.Rotation(math.radians(-2.2), 3, 'Z')                                                         # 整車往斷履帶那一側傾
    put = lambda src, mat=Matrix.Identity(3), at=(0, 0, 0): graft(m, src, list_ @ mat, tuple(list_ @ V(at) + V((0, -.02, 0))), burn)
    put(hull(True)); put(tread(-1, 'r', 46, True)); put(tread(1, 'l', 0, True))
    # 引擎蓋：前半還在，後半掀開靠在車尾上，露出星形引擎
    lid = lambda z0, z1: tubes([[(-.7, 0, z), (.7, 0, z), (.7, .05, z), (-.7, .05, z)] for z in (z0, z1)])
    e = Model('e'); cast(e, *lid(-.27, .27), OD, PAINT); put(e, Matrix.Rotation(.12, 3, 'X') @ Matrix.Rotation(.1, 3, 'Y'), (.03, 1.86, -1.5))
    e = Model('e'); cast(e, *lid(-.34, .34), OD, PAINT); put(e, Matrix.Rotation(-1.0, 3, 'X') @ Matrix.Rotation(.18, 3, 'Z'), (-.12, 1.62, -2.72))
    e = Model('e'); cast(e, *spin((0, 1.45, -2.2), 'z', [(0, .3), (.12, .36), (.5, .36), (.6, .2)], 8), STEEL, STL, 30)
    for k in range(5): a = k / 5 * math.pi - .2; block(e, (.1, .22, .2), (.38 * math.cos(a), 1.45 + .38 * math.sin(a), -1.9), STEEL, STL)
    put(e)
    # 砲塔：歪一邊、轉開，主砲往下垂
    turn = Matrix.Rotation(math.radians(-7), 3, 'Z') @ Matrix.Rotation(math.radians(4), 3, 'X') @ Matrix.Rotation(math.radians(24), 3, 'Y'); at = V((.10, 2.03, -.10))
    put(turret(True), turn, at)
    put(gun(), turn @ Matrix.Rotation(math.radians(11), 3, 'X'), at + turn @ (V(TRUN) - V(RING) + V((0, 0, -.12))))
    e = Model('e'); flap(e, CUPOLA[0] - .375, ROOF + .08, CUPOLA[1], -1, 1.5); put(e, turn, at)
    e = Model('e'); flap(e, 0, 0, 0, 1, 0.); graft(m, e, Matrix.Rotation(.5, 3, 'Y') @ Matrix.Rotation(math.radians(84), 3, 'Z'), (-1.75, .03, -.9), burn)       # 另一片掉在車旁
    # 側面被打穿的洞：不規則的破口、外翻的缺口
    e = Model('e'); r = [rnd.uniform(.75, 1.3) for _ in range(9)]
    hole = lambda x, k: [(x, 1.42 + k * q * math.sin(i / 9 * math.tau), -.45 + k * q * math.cos(i / 9 * math.tau)) for i, q in enumerate(r)]
    cast(e, *tubes([hole(W - .03, .17), hole(W + .03, .15)]), RUST, PAINT, 30); cast(e, *tubes([hole(W, .115), hole(W + .035, .115)]), VOID, PLAIN, 30); put(e)
    # 斷掉的左履帶：主動輪上還掛著一截垂到地上，車底壓著一段，後面拖出去一條
    def chain(path, gap=.24):
        seg = [math.dist(a, b_) for a, b_ in zip(path, path[1:])]; total = sum(seg); n = round(total / gap)
        for i in range(n):
            d = (i + .5) / n * total; k = 0
            while d > seg[k]: d -= seg[k]; k += 1
            a, b_ = path[k], path[k + 1]; t = d / seg[k]; yield tuple(a[j] + (b_[j] - a[j]) * t for j in range(2)), tuple((b_[j] - a[j]) / seg[k] for j in range(2)), total / n
    lay_ = lambda i, q: burn((LINK, LINK_D)[i % 2], q)
    for i, ((z, y), (dz, dy), g) in enumerate(chain([(2.44, 1.05), (2.62, 1.03), (2.78, .88), (2.82, .70), (2.80, .38), (2.88, .16), (3.05, .08), (3.6, .075)])):
        shoe(m, TRACK_X + .05, z, y - .07, dz, dy, g, lay_(i, (1, y, z)), -dy, dz)
    for i, ((x, z), (dx, dz), g) in enumerate(chain([(TRACK_X + .05, 2.0), (TRACK_X + .05, -1.8), (TRACK_X + .1, -2.7), (TRACK_X + .33, -3.5), (TRACK_X + .8, -4.2)])):
        block(m, (TRACK_W, .075, g * .92), (x, .038 + (.015 if i % 5 == 0 else 0), z), lay_(i, (x, 0, z)), PAINT, rot=(0, math.atan2(dx, dz), 0), taper=.9)
    for x, z, s_ in ((1.85, .6, .3), (-1.7, -1.9, .24), (-1.6, 1.9, .2)): block(m, (s_ * 1.5, .06, s_), (x, .03, z), burn(OD, (x, 0, z)), PAINT, rot=(rnd.uniform(-.2, .2), rnd.uniform(0, 3), .1))        # 炸飛的碎片
    COARSE[0] = False; return m

if __name__ == '__main__':
    H, E, L, R = hull(), engine(), tread(1, 'sherman_trkL'), tread(-1, 'sherman_trkR')
    H.around = H.parts + E.parts + L.parts + R.parts; E.around = E.parts + H.parts; L.around = L.parts + H.parts; R.around = R.parts + H.parts
    export([H, E, L, R, turret(), gun(), machinegun(), hatch(), trunk(), crew(), wreck()], 'allies', trim)
