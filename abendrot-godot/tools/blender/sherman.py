# 美軍 M4A1（75）雪曼：諾曼第登陸、剛開上沙灘的樣子（組名 allies）。搶灘開場與友軍增援用。
# 用法：blender --background --python abendrot-godot/tools/blender/sherman.py　　（只做幾個部位：前面加 ONLY=tur,gun）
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
# 表面的東西怎麼排：http://the.shadock.free.fr/sherman_minutia/（實車近照與 TM 9-731A 圖 8 的俯視照），用到的頁面：
#   sherman_types/m4a1（整車、駕駛罩、引擎蓋）、manufacturer/m4a1psc（1942 年底通用試車場照片：車尾、纜繩、工具的位置）、engine_deck、engine_doors（車尾下板的兩扇門）、
#   gun_mounts（M34A1）、cupolas（兩片對開艙門）、pistol_port、turret_types（低尾艙砲塔）、suspension/vvss_suspension、tracks/vvss_tracks（T54E1 人字紋鋼履帶；端接頭是順著走向的長圓塊、往裡伸一支導齒，惰輪與托帶輪的近照看得最清楚）、
#   hoods_hatches、differential（三片式傳動殼與螺栓）、lifting_rings。小駕駛艙門約 21 × 16 吋也是出自這裡。
#   深涉水進排氣筒：https://worldwarphotos.info/gallery/usa/tanks/sherman/tanks-and-other-equipment-loaded-in-a-lct-ready-for-the-invasion-of-france
#     與 https://www.historyofwar.org/Pictures/pictures_sherman_DWG_beach.html 兩張 1944 年 6 月的照片：兩支寬扁的方筒，頂端都往車頭方向彎。沒有查到圖面尺寸，照車體比例估計。
#   帽簷側面的接縫與開口邊的亮邊看得到；鉚釘數、膠布的位置是估計。
# 殘骸裡的星形引擎：R975 直徑 45 吋、長 42 吋、缸徑 5 吋（https://en.wikipedia.org/wiki/Wright_R-975_Whirlwind），九個汽缸、散熱片與曲軸箱的樣子看
#   https://powerplants.warbirdsresourcegroup.org/unitedstates_powerplants_wright_r975.html 的側視照。戰車上排氣集管怎麼繞沒有查到圖，照星形引擎常見的樣子估計。
# 估計的東西：涉水筒的深度與鋼索接點、車外掛的物件（圓木、備用路輪、履帶板、彈藥箱、背包、帆布捲）的位置、引擎艙與戰鬥室裡的擺設（看得到的大件才照資料）。
# 車長站的地方（砲塔座標，人另外做成 2D 圖片放上去）：站在折疊座椅上，腳底 (-.43, -.32, -.28)、眼睛 y 1.27；艙口內徑 .60、口緣 y .73；
#   .50 機槍握把在 (-.43 左右各 .055, 1.13, -.14)，從艙口中心往前 .14。艙門關著用 sherman_hatch、打開用 sherman_hatch_open，原點一樣。
# 選的型式：早期小艙門車體（駕駛罩凸出）、三片式傳動殼、低尾艙砲塔配兩片對開的車長艙門、M34A1 全寬防盾、右頰補鑄裝甲、車側補焊裝甲板。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boats import *
from mathutils import Matrix

OD, OD_D, OD_L, OD_G, OD_W = rgb(0x5d6248), rgb(0x484d3b), rgb(0x73775a), rgb(0x55604a), rgb(0x686547)      # 橄欖綠：本色、暗、曬淡、偏綠、偏黃
MUD, DUST, KHAKI, LEATHER, STRAP = rgb(0x7a694c), rgb(0x9a8a66), rgb(0xa19366), rgb(0x5d4430), rgb(0x8a7a50)
LINK, LINK_D, VOID, SOOT = rgb(0x55524a), rgb(0x434039), rgb(0x15140f), rgb(0x2b2622)
IRON, SHINE, GUNM = rgb(0x5c5d5a), rgb(0x9a9c96), rgb(0x34363a)            # 鋼、磨亮的鋼、槍身
ASHW, BRASS, GLASS, LENS, LAMP = rgb(0xa88352), rgb(0xc0953f), rgb(0x6f8a8c), rgb(0xd8dcc6), rgb(0xa23a2a)      # 白蠟木柄、黃銅、潛望鏡玻璃、車燈玻璃、尾燈
WHITE = rgb(0x8a8a7b)                         # 車內的白漆（髒了、在暗處）
BURNT = rgb(0x7d4f35)                         # 排氣管燒過的褐色

RING = (0, 1.95, 0)                           # 座圈中心
TRUN = (0, 2.235, .70)                        # 耳軸：高度＝火線高 88 吋；前後量自側視圖防盾的圓心
MUZZLE = 2.10                                 # 砲口離耳軸多遠（砲口剛好在車首正上方，資料寫「前方超出 0」）
W, SPON = 1.31, 1.20                          # 車體半寬、舷台底高
PIT_X, PIT_Z, PIT_Y = .74, -1.22, .58         # 引擎艙：半寬、前壁、底
TRACK_X, TRACK_W = 1.054, .42
BOGIES = (1.59, .115, -1.33)                  # 三組懸吊的中心
SPROCKET, IDLER = (2.50, .745, .315), (-2.51, .70, .279)      # (z, y, 履帶內面半徑)
CUPOLA = (-.43, -.28)                         # 車長艙門中心（砲塔座標 x、z）：在右側，裝填手在左側
PORT = .30                                    # 艙口內徑的一半
ROOF = .67                                    # 砲塔頂

def table(rows):
    def f(t):
        if t <= rows[0][0]: return rows[0][1]
        for (a, u), (b, v) in zip(rows, rows[1:]):
            if t <= b: return u + (v - u) * (t - a) / (b - a)
        return rows[-1][1]
    return f

# ---- 形狀工具 ----

class tie:
    """with tie(m, 編號): 裡面做的零件共用一個編號。畫面會在不同編號之間畫深色線（只看低 6 位元），遠看時一個小零件只有一兩個像素，
    各畫各的線就糊成一團黑，所以螺栓、鉸鏈、焊道跟著它所屬的大零件走，靠顏色分。編號各部位錯開：車體 1～17、車外掛的東西 18～22、引擎 23～27、履帶 28～35、砲塔 38～51、主砲 52～53、機槍 54～56、艙門 57～59、進排氣筒 59～63"""
    def __init__(s, m, i): s.m, s.i = m, i
    def __enter__(s): s.n = len(s.m.parts)
    def __exit__(s, *a):
        p = s.m.parts
        for k in range(s.n, len(p)): p[k] = p[k][:4] + (s.i,) + p[k][5:]

COARSE = [False]                              # 做殘骸時開：圓形零件的邊數打六折，遠看一樣、省面
def sides(n): return max(5, round(n * .6)) if COARSE[0] else n
_bar = bar
def thin(r, n): return min(n, 3 if r < .013 else 4 if r < .0205 else 5 if r < .03 else 99)          # 細棍子在畫面上只有一兩個像素，邊數少一點省下來給大零件
def bar(m, a, b, r, col, kind=STL, n=6): _bar(m, a, b, r, col, kind, thin(r, n))
def drum(m, a, b, r, col, kind=STL, n=10): bar(m, a, b, r, col, kind, sides(n))
def shade(c, k): return mul(c, k)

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

def tubes(rings, loop=False):
    """一圈一圈接起來、頭尾封口 → (頂點, 面)；loop＝頭尾相接成一個環，不封口"""
    n = len(rings[0]); k = len(rings) - (0 if loop else 1)
    fs = [[j * n + i, j * n + (i + 1) % n, (j + 1) % len(rings) * n + (i + 1) % n, (j + 1) % len(rings) * n + i] for j in range(k) for i in range(n)]
    return [p for r in rings for p in r], fs + ([] if loop else [list(range(n)), [k * n + i for i in range(n)]])

def lathe(a, b, rows, n=12):
    """任意方向的車床件：從 a 往 b 的方向，rows＝[(沿軸幾公尺, 半徑)…]；往前走再折回來就是空心的，頭尾寫同一點就是一個環"""
    n = sides(n); d = (V(b) - V(a)).normalized(); u = d.cross(V((0, 1, 0)) if abs(d.y) < .9 else V((1, 0, 0))).normalized(); w = d.cross(u); a = V(a)
    rs = [[tuple(a + d * t + (u * math.cos(k) + w * math.sin(k)) * max(r, .0012)) for k in [(i + .5) / n * math.tau for i in range(n)]] for t, r in rows]
    return tubes(rs[:-1], True) if rows[0] == rows[-1] else tubes(rs)

AXIS = {'x': (1, 0, 0), 'y': (0, 1, 0), 'z': (0, 0, 1)}
def spin(at, axis, rows, n=12): return lathe(at, tuple(V(at) + V(AXIS[axis])), rows, n)

def slab(x0, x1, y0, y1, z0, z1):
    return tubes([[(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)] for z in (z0, z1)])

def extrude_x(prof, x0, x1):
    """側面輪廓 [(z, y)…] 往左右拉成實體"""
    return tubes([[(x, y, z) for z, y in prof] for x in (x0, x1)])

def brick(m, at, up, fwd, size, col, kind=PLAIN, taper=1., lift=0.):
    """貼著斜面擺的方塊：up 是那一面的法線，fwd 是方塊的 z 方向；at 是底面中心"""
    y = V(up).normalized(); x = y.cross(V(fwd)).normalized(); z = x.cross(y); o = V(at) + y * lift; sx, sy, sz = size
    vs = []
    for v in (0, 1):
        k = taper if v else 1.
        for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)): vs.append(tuple(o + x * (a * sx / 2 * k) + y * (v * sy) + z * (b_ * sz / 2 * k)))
    solid(m, vs, BOX, col, kind)
BOX = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]

def merged(m, chunks, cols, kind, smooth=False):
    """很多個小封閉體（螺栓、鉚釘、齒）合成一個零件"""
    vs = []; fs = []; cs = []
    for (v, f), c in zip(chunks, cols): k = len(vs); vs += v; fs += [[k + i for i in q] for q in f]; cs += [c] * len(v)
    if vs: solid(m, vs, fs, cs, kind, smooth)

def stud(p, n, r, h, k=4, sink=.006):
    """螺栓頭、鉚釘：朝 n 凸出的矮尖頂，一面受光一面暗就讀得出來，比平頂柱省一半面"""
    n = V(n).normalized(); u = n.cross(V((.31, .9, .2))).normalized(); w = n.cross(u); p = V(p); vs = [tuple(p - n * sink + (u * math.cos(a) + w * math.sin(a)) * r * 1.25) for a in [(i + .5) / k * math.tau for i in range(k)]]
    return vs + [tuple(p + n * h * 1.3)], [[i, (i + 1) % k, k] for i in range(k)] + [list(range(k))]

def bolts(m, at, r=.016, h=.014, col=IRON, kind=STL, k=4):
    if COARSE[0]: k = 3
    merged(m, [stud(p, n, r, h, k) for p, n in at], [mul(col, .9 + .2 * (i % 3) / 2) for i in range(len(at))], kind)

def ridge(m, path, w, h, col, kind=PLAIN, round_=True, loop=False, sink=.012):
    """沿著表面走的凸條（焊道、法蘭、分模線、加強肋）：path＝[(點, 法線)…]；round_＝三角形斷面的焊道，否則是平頂的板條。col 可以是一串顏色"""
    rs = []; k = len(path)
    for i, (p, n) in enumerate(path):
        a = V(path[i - 1][0]) if i or loop else V(p); b = V(path[(i + 1) % k][0]) if i < k - 1 or loop else V(p); n = V(n).normalized(); t = (b - a).normalized(); s = t.cross(n).normalized() * w / 2; p = V(p)
        rs.append([tuple(q) for q in ([p - s - n * sink, p + n * h, p + s - n * sink] if round_ else [p - s - n * sink, p - s * .86 + n * h, p + s * .86 + n * h, p + s - n * sink])])
    v, f = tubes(rs, loop); c = [col[i % len(col)] for i in range(k) for _ in rs[0]] if isinstance(col, list) else [col] * len(v)
    solid(m, v, f, c, kind)

def bead(c): return [mul(c, 1.16), mul(c, .92), mul(c, 1.24), mul(c, 1.02)]            # 焊道一節亮一節暗

def rope(m, pts, r, col, kind=STL, n=4):
    """沿折線走的圓管：截面順著路線轉，不會在彎角扭成一團"""
    n = thin(r, n); P = [V(p) for p in pts]; u = None; rs = []; k = len(P)
    for i, p in enumerate(P):
        a = (P[i] - P[i - 1]).normalized() if i else (P[1] - P[0]).normalized(); b = (P[i + 1] - P[i]).normalized() if i < k - 1 else a; t = (a + b).normalized()
        u = t.cross(V((.2, .3, .93)) if abs(t.z) < .9 else V((1, .1, 0))).normalized() if u is None else (u - t * u.dot(t)).normalized()
        w = t.cross(u); fat = min(1.5, 1 / max(.5, t.dot(a))); rs.append([tuple(p + (u * math.cos(q) + w * math.sin(q)) * r * fat) for q in [(j + .5) / n * math.tau for j in range(n)]])
    v, f = tubes(rs); solid(m, v, f, [mul(col, .92 + .16 * ((i + j) % 2)) for i in range(k) for j in range(n)], kind, n > 4)

def arch(m, a, b, up, r, high, col=OD_L, kind=PLAIN, n=5, seg=4, pad=None):
    """吊環、把手：從 a 到 b 的拱，頂端往 up 凸出 high。pad＝兩腳的焊腳顏色"""
    a, b, up = V(a), V(b), V(up).normalized(); pts = [a - up * .01]
    for i in range(seg + 1): t = i / seg * math.pi; pts.append(a + (b - a) * (.5 - .5 * math.cos(t)) + up * high * math.sin(t) ** .75)
    rope(m, [tuple(p) for p in pts[1:]], r, col, kind, n)
    if pad: merged(m, [stud(tuple(p), up, r * 2.1, r * .9, 6) for p in (a, b)], [pad] * 2, kind)

def grip(m, a, b, up, r=.009, high=.05, col=IRON, kind=STL):
    """直角彎的把手"""
    a, b, up = V(a), V(b), V(up).normalized()
    rope(m, [tuple(a - up * .008), tuple(a + up * high), tuple(b + up * high), tuple(b - up * .008)], r, col, kind, 4)

def graft(dst, src, mat=Matrix.Identity(3), shift=(0, 0, 0), tint=lambda c, p: c):
    """把一組零件搬過來：mat 是遊戲座標的旋轉，shift 是位移"""
    for verts, faces, cols, kind, gid, smooth in src.parts:
        vs = []; cs = []
        for v, c in zip(verts, cols): p = mat @ V((v.x, v.z, -v.y)) + V(shift); vs.append(G(*p)); cs.append(tint(c, p))
        dst.parts.append((vs, faces, cs, kind, gid, smooth)); dst.bodies.append(0)

def quilt(c, k=.12, f=1.7):
    """漆面的深淺：一塊一塊的色差（階梯，不是漸層）"""
    return lambda p, n: mul(c, 1 + k * (math.floor(noise.noise(V(p) * f + V((3, 7, 1))) * 3 + .5) / 1.5))

def grime(base, k=.10):
    """越靠下泥越多、曬到太陽的頂面淡一點，再加一塊一塊的色差"""
    q = quilt(base, k)
    def f(p, n):
        c = q(p, n); c = mix(c, OD_L, .45) if n[1] > .75 else c
        return mix(c, MUD, max(0., min(.8, (1.42 - p[1]) * .75 + .22 * noise.noise(V(p) * 2.3))))
    return f

# ---- 車外裝備 ----

def can(m, at, up=(0, 1, 0), fwd=(0, 0, 1), col=OD_L):
    """二十公升油桶（約 0.35 × 0.47 × 0.17 公尺）：兩片衝壓殼合起來、中間一道縫、側面的 X 形凹紋、三根提把、桶口蓋"""
    e = Model('e'); block(e, (.33, .40, .072), (0, .20, .042), col, PLAIN, taper=.94); block(e, (.33, .40, .072), (0, .20, -.042), mul(col, .88), PLAIN, taper=.94); block(e, (.35, .41, .014), (0, .205, 0), mul(col, 1.15), PLAIN)
    block(e, (.20, .22, .172), (0, .19, 0), mul(col, .74), PLAIN)
    for z in (-.045, .045): block(e, (.17, .022, .022), (-.01, .455, z), mul(col, 1.1), PLAIN)
    for x in (-.09, .07): block(e, (.02, .07, .104), (x, .42, 0), mul(col, .9), PLAIN)
    bar(e, (.13, .38, 0), (.16, .45, 0), .03, IRON, STL, 6)
    y = V(up).normalized(); x = y.cross(V(fwd)).normalized(); z = x.cross(y); graft(m, e, Matrix((x, y, z)).transposed(), at)

def roll(m, a, b, r, col, n=8, ties=(.2, .5, .8)):
    """捲起來的帆布、鋪蓋：兩端看得到捲心，中間綁帶"""
    a, b = V(a), V(b); L = (b - a).length; d = (b - a) / L; k = 5
    rows = [(0, r * .55), (.004, r * .96)] + [(L * i / k, r * (1. + .05 * (-1) ** i)) for i in range(1, k)] + [(L - .004, r * .95), (L, r * .55)]
    cast(m, *lathe(tuple(a), tuple(b), rows, n), lambda p, q: mul(col, .86 + .2 * ((round((V(p) - a).dot(d) / L * k)) % 2) + .1 * max(0, q[1])), CLOTH, 60)
    for p, s in ((a, -1), (b, 1)): drum(m, tuple(p - d * s * .005), tuple(p + d * s * .010), r * .32, mul(col, .55), CLOTH, 5)
    for t in ties: q = a + (b - a) * t; cast(m, *lathe(tuple(q - d * .016), tuple(q), [(0, r * 1.02), (.016, r * 1.13), (.032, r * 1.02)], n), LEATHER, CLOTH, 30)

def pack(m, at, yaw, col=KHAKI, s=1., tip=0.):
    """背包：鼓起來的袋身、蓋子、兩條扣帶"""
    e = Model('e'); cast(e, *tubes([[(x * w, y, z * d) for x, z in ((-1, -.6), (-.7, -1), (.7, -1), (1, -.6), (1, .6), (.7, 1), (-.7, 1), (-1, .6))] for y, w, d in ((0, .13, .055), (.05, .15, .075), (.2, .15, .08), (.27, .125, .055))]), lambda p, n: mul(col, .82 + .3 * p[1] / .27), CLOTH, 50)
    block(e, (.29, .10, .03), (0, .20, .075), mul(col, 1.12), CLOTH); block(e, (.28, .03, .15), (0, .27, 0), mul(col, 1.18), CLOTH, taper=.8)
    for x in (-.07, .07): block(e, (.022, .17, .012), (x, .145, .094), LEATHER, CLOTH); block(e, (.028, .022, .012), (x, .12, .104), BRASS, STL)
    graft(m, e, Matrix.Rotation(yaw, 3, 'Y') @ Matrix.Rotation(tip, 3, 'X') @ Matrix.Diagonal((s, s, s)), at)

def crate(m, at, size, yaw=0., col=ASHW, up=(0, 1, 0)):
    """木箱：板子一條一條、兩道木框、鐵皮包角"""
    sx, sy, sz = size; e = Model('e'); k = 3
    for i in range(k): block(e, (sx, sy / k - .008, sz), (0, sy * (i + .5) / k, 0), mul(col, (.86, 1.04, .94)[i]), WD)
    for z in (-.33, .33): block(e, (sx + .025, sy + .012, .05), (0, sy / 2, z * sz), mul(col, .74), WD)
    for s in (-1, 1): grip(e, (-.06, sy * .55, s * sz / 2), (.06, sy * .55, s * sz / 2), (0, 0, s), .008, .03, ROPE, CLOTH)
    y = V(up).normalized(); f = V((math.sin(yaw), 0, math.cos(yaw))); x = y.cross(f).normalized(); z = x.cross(y); graft(m, e, Matrix((x, y, z)).transposed(), at)

# ---- 鑄造車體的弧線（量自三面圖） ----

mid_y = table([(-2.80, 1.60), (-2.3, 1.73), (-1.7, 1.84), (-1.2, 1.915), (-.9, 1.95), (.95, 1.95), (1.2, 1.915), (1.5, 1.83), (1.75, 1.71), (1.95, 1.54), (2.1, 1.38), (2.24, 1.225)])
edge_y = table([(-2.80, 1.42), (-2.3, 1.53), (-1.5, 1.64), (-.6, 1.71), (.4, 1.73), (1.0, 1.68), (1.4, 1.58), (1.75, 1.44), (2.0, 1.31), (2.24, 1.205)])
tuck = table([(-2.80, .16), (-2.75, .07), (-2.62, .015), (-2.45, 0)])                                       # 車尾兩個角是圓的

def half(z):
    """車體在 z 的半邊剖面，從舷台底外側到車頂中央"""
    s, c = edge_y(z), mid_y(z); d = c - s; w = W - tuck(z)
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
    e = .04; return tuple(V((-(deck(x + e, z) - deck(x - e, z)) / (2 * e), 1., -(deck(x, z + e) - deck(x, z - e)) / (2 * e))).normalized())

def on(x, z, h=0.): return tuple(V((x, deck(x, z), z)) + V(lean(x, z)) * h)

def lay(m, x, z, size, col, kind=PLAIN, yaw=0., taper=1., lift=0.):
    """貼著車體頂面放一塊東西"""
    brick(m, (x, deck(x, z), z), lean(x, z), (math.sin(yaw), 0, math.cos(yaw)), size, col, kind, taper, lift - .012)

def skin(u, z, sd=1):
    """車體表面上的一點與法線：u＝剖面的第幾點（0 舷台底、1～2 側面往上、3～4 肩膀、5 車頂）"""
    def q(u, z): p = half(z); k = max(0, min(int(u), 4)); f = u - k; return V((p[k][0] + (p[k + 1][0] - p[k][0]) * f, p[k][1] + (p[k + 1][1] - p[k][1]) * f, z))
    n = (q(min(u + .3, 5), z) - q(max(u - .3, 0), z)).cross(q(u, z + .05) - q(u, z - .05)).normalized(); n = n if n.x + n.y > 0 else -n; p = q(u, z)
    return (sd * p.x, p.y, p.z), (sd * n.x, n.y, n.z)

NOSE = [(2.05, 1.215), (2.3, 1.222), (2.48, 1.19), (2.64, 1.09), (2.735, .95), (2.75, .82), (2.70, .67), (2.56, .52), (2.34, .43), (2.05, .425)]      # 傳動殼的側面輪廓（z, y）

def hull(burnt=False):
    m = Model('sherman_hull'); body = grime(OD, .05)
    zs = [-2.80, -2.745, -2.62, -2.3, -1.7, -1.2, -.6, .0, .5, .95, 1.25, 1.5, 1.72, 1.92, 2.1, 2.24]
    rings = [[(x, y, z) for x, y in half(z)] + [(-x, y, z) for x, y in half(z)[::-1]] for z in zs]
    def tone(p, n):
        r = math.hypot(p[0], p[2])
        if r < .88 and p[1] < 1.949 and p[1] > SPON + .01 and n[1] > -.5: return mul(WHITE, .8)
        if abs(p[0]) < PIT_X + .004 and p[2] < PIT_Z + .004 and abs(n[1]) < .5 and (n[2] < -.5 and p[2] > -1.5 or n[0] * p[0] < 0): return mix(SOOT, WHITE, .25)
        return body(p, n)
    with tie(m, 1):
        cast(m, *tubes(rings), tone, PAINT, 38, [spin((0, 0, 0), 'y', [(1.32, .855), (2.1, .855)], 20), slab(-.70, .70, 1.0, 1.5, -.80, .80), slab(-PIT_X, PIT_X, 1.0, 2.2, -2.95, PIT_Z)])
        # 鑄造分模線：沿著肩膀一道、車首中間一道；舷台下緣裝側裙用的長條與螺栓
        for sd in (-1, 1):
            if not burnt: ridge(m, [skin(2.45, z, sd) for z in (-2.6, -2.0, -1.4, -.8, -.2, .4, .95, 1.35, 1.65, 1.85)], .03, .006, OD_L)
            strip = [((sd * W, 1.222, z), (sd, 0, 0)) for z in (-2.55, 2.06)]; ridge(m, strip, .045, .012, mix(OD, MUD, .45), PLAIN, False)
            if not burnt: bolts(m, [((sd * (W + .011), 1.222, -2.40 + .48 * i), (sd, 0, 0)) for i in range(10)], .013, .009, mix(IRON, MUD, .3))
        ridge(m, [((0, deck(0, z), z), lean(0, z)) for z in (1.05, 1.3, 1.55, 1.75, 1.88)], .028, .006, OD_L)
        merged(m, [slab(-.10 + .035 * i, -.078 + .035 * i, 1.352 - .02 * (i % 2), 1.395, 2.085, 2.115) for i in range(6)], [OD_L] * 6, PLAIN)                        # 鑄造編號（不是可讀的字）
    lower(m, burnt); nose(m, burnt); aft(m, burnt)
    for sd in (-1, 1): driver(m, sd, burnt)
    # 車側補焊的裝甲板（擋彈藥架）：右側兩塊、左側一塊；上緣斜削，四周是焊道
    for k, (sd, z, l, h, c) in enumerate(((-1, .74, .80, 1.57, OD_W), (-1, -.64, .84, 1.585, OD_G), (1, .22, .88, 1.59, OD_W))):
        with tie(m, 2 + k % 2):
            a, b = z - l / 2, z + l / 2; cast(m, *tubes([[(sd * (W - .03), 1.243, q), (sd * (W + .034), 1.243, q), (sd * (W + .034), h - .035, q), (sd * (W + .012), h, q), (sd * (W - .03), h, q)] for q in (a, b)]), grime(c, .06), PAINT, 30)
            P_ = [(1.243, a + l * i / 5) for i in range(6)] + [(1.243 + (h - 1.243) * i / 2, b) for i in (1, 2)] + [(h, b - l * i / 5) for i in range(1, 6)] + [(h - (h - 1.243) / 2, a)]
            ridge(m, [((sd * W, y, q), (sd, 0, 0)) for y, q in P_], .045, .026, bead(mix(c, OD_L, .4)), PLAIN, True, True)
    if not burnt: fittings(m); stow(m); slung(m)
    else:
        with tie(m, 17): vents(m)
        with tie(m, 19): cable(m)
    return m

def lower(m, burnt):
    """下車體：空心的箱子，前面是戰鬥室、後面是引擎艙；側板鎖懸吊的螺栓"""
    dirt = grime(OD_D, .06)
    def tone(p, n):
        if abs(p[0]) < .705 and p[1] > .54 and -2.31 < p[2] < .87 and (n[1] > .5 or n[0] * p[0] < 0 or abs(n[2]) > .5): return mix(SOOT, WHITE, .12) if p[2] < -1.2 else mul(WHITE, .55 if n[1] < .5 else .4)
        return dirt(p, n)
    with tie(m, 5):
        cast(m, *extrude_x([(2.1, 1.215), (2.1, .43), (-2.22, .43), (-2.36, .52), (-2.40, 1.215)], -.78, .78), tone, PLAIN, 38, [slab(-.706, .706, .56, 1.5, -1.10, .85), slab(-.706, .706, PIT_Y, 1.5, -2.30, PIT_Z + .005)])
        for sd in (-1, 1):
            ridge(m, [((sd * .78, .455, z), (sd, 0, 0)) for z in (-2.2, 2.0)], .05, .014, OD_L, PLAIN, False)
            for z in (.86, -.60): ridge(m, [((sd * .78, y, z), (sd, 0, 0)) for y in (.47, 1.19)], .03, .012, bead(OD_L), PLAIN)
            drum(m, (sd * .77, SPROCKET[1], SPROCKET[0]), (sd * .825, SPROCKET[1], SPROCKET[0]), .285, mix(OD_D, MUD, .4), PLAIN, 11)       # 最終傳動殼：履帶拿掉後的收尾
            drum(m, (sd * .83, SPROCKET[1], SPROCKET[0]), (sd * .86, SPROCKET[1], SPROCKET[0]), .10, IRON, STL, 8)
            bolts(m, [((sd * .833, SPROCKET[1] + .245 * math.sin(a), SPROCKET[0] + .245 * math.cos(a)), (sd, 0, 0)) for a in [(i + .5) / 4 * math.tau for i in range(4)]], .024, .016, IRON)
    with tie(m, 9):                                                                                                                           # 懸吊的安裝座：梯形板、螺栓，另用一個編號才描得出邊
        for sd in (-1, 1):
            for z in BOGIES:
                solid(m, [(sd * x, y, z + q) for x in (.77, .805) for y, q in ((.58, -.17), (.58, .17), (1.02, .26), (1.02, -.26))], BOX, [mix(OD_L, MUD, k) for k in (.6, .6, .15, .15) * 2], PLAIN)
                if not burnt: bolts(m, [((sd * .803, y, z + k * (.11 + (y - .58) * .22)), (sd, 0, 0)) for y, k in ((.66, -1), (.66, 1), (.95, -1), (.95, 1))], .026, .016, SHINE)
            block(m, (.05, .3, .40), (sd * .79, IDLER[1], -2.20), mix(OD_L, MUD, .3), PLAIN)
    with tie(m, 6):
        if burnt: return
        # 戰鬥室：吊籃底板、傳動軸罩、彈藥箱裡一支支黃銅藥筒、座椅
        drum(m, (0, .56, -.05), (0, .60, -.05), .68, mul(IRON, .55), STL, 14); block(m, (.24, .16, 1.60), (0, .66, .0), mul(OD_D, .8), PLAIN)
        for x, z, a, b in ((.50, -.55, 3, 2), (-.50, -.62, 3, 1)):
            block(m, (.12 * a + .04, .36, .12 * b + .05), (x, .78, z), mul(WHITE, .7), PLAIN)
            for i in range(a):
                for j in range(b): drum(m, (x + .12 * (i - (a - 1) / 2), .94, z + .12 * (j - (b - 1) / 2)), (x + .12 * (i - (a - 1) / 2), .985, z + .12 * (j - (b - 1) / 2)), .048, BRASS, STL, 4)
        for sd in (-1, 1): block(m, (.34, .19, .32), (sd * .46, .685, .28), LEATHER, CLOTH); block(m, (.14, .24, .5), (sd * .77, 1.40, -.05), mul(OD_D, .9), PLAIN)
        # 引擎艙：兩根引擎座、防火牆的接合盤、傳動軸、油管、兩側的油箱
        for sd in (-1, 1):
            block(m, (.09, .12, .95), (sd * .36, PIT_Y + .06, -1.78), RUST, STL); block(m, (.20, .42, .80), (sd * .59, PIT_Y + .22, -1.72), mix(OD_D, SOOT, .4), PLAIN); block(m, (.21, .02, .06), (sd * .59, PIT_Y + .30, -1.72), IRON, STL)
            rope(m, [(sd * .58, PIT_Y + .43, -1.40), (sd * .45, PIT_Y + .55, -1.36), (sd * .30, PIT_Y + .52, -1.28)], .018, BRASS if sd > 0 else RUBBER, STL if sd > 0 else PLAIN, 5)
        cast(m, *spin((0, .98, PIT_Z + .01), 'z', [(-.10, .18), (0, .30)], 10), IRON, STL, 30); drum(m, (0, .98, -1.62), (0, .98, PIT_Z), .055, SHINE, STL, 8)

def nose(m, burnt):
    """三片式傳動殼：左、中、右三個鑄件用兩道直法蘭鎖起來，上緣 17 支螺栓接車體；兩側是最終傳動的圓鼓包、拖車耳與 U 形環"""
    for k, (a, b_, c) in enumerate(((-.80, -.415, OD_G), (-.415, .415, OD), (.415, .80, OD_W))):
        with tie(m, 7 + (k == 1)):
            cast(m, *extrude_x(NOSE, a, b_), grime(c, .10), PLAIN, 42)
            if k != 1:                                                                                                                 # 鼓包：最終傳動的外殼往前凸
                sd = -1 if k == 0 else 1; z, y = SPROCKET[:2]
                cast(m, *spin((sd * .60, y, z), 'x', [(sd * t, r) for t, r in ((-.10, .20), (-.06, .285), (.05, .315), (.205, .315), (.235, .29))], 15), grime(mix(c, OD_L, .3), .05), PLAIN, 40)
                if not burnt: merged(m, [slab(sd * .56 + .033 * (i % 3) - .04, sd * .56 + .033 * (i % 3) - .018, 1.118 - .05 * (i // 3), 1.150 - .05 * (i // 3), 2.58, 2.632 - .012 * (1 - i // 3) + .02 * (i // 3)) for i in range(3)], [OD_L] * 3, PLAIN)
    with tie(m, 9):
        big = [(z + (.05 if z > 2.4 else .02), y + (.03 if y > 1.1 else -.015 if y < .6 else 0)) for z, y in NOSE]
        for x in (-.415, .415):
            for s, c in ((-1, OD_L), (1, OD)): cast(m, *extrude_x(big, *sorted((x, x + s * .032))), grime(c, .03), PLAIN)
            at = [(2.40, 1.185), (2.565, 1.13), (2.69, 1.02), (2.755, .885), (2.75, .745), (2.665, .60), (2.50, .485)]
            bolts(m, [((x + s * .031, y - .004, z - .008), (s, 0, 0)) for s in (-1, 1) for z, y in at], .022, .02, IRON, STL, 4)
        # 上緣與鑄造車體的螺栓凸緣
        ridge(m, [((x, 1.222, 2.262), (0, 1, .16)) for x in (-.80, .80)], .10, .032, OD_L, PLAIN, False); bolts(m, [((-.76 + .095 * i, 1.253, 2.268), (0, 1, .16)) for i in range(17)], .021, .02, IRON, STL, 4)
    with tie(m, 10):
        for sd in (-1, 1):
            for dx in (-.045, .045): cast(m, *extrude_x([(2.52, .66), (2.68, .70), (2.80, .62), (2.80, .545), (2.72, .515), (2.55, .56)], sd * .60 + dx - .014, sd * .60 + dx + .014), OD_L, PLAIN)      # 拖車耳
            bar(m, (sd * .60 - .075, .58, 2.755), (sd * .60 + .075, .58, 2.755), .018, SHINE, STL, 6)
            pts = [(sd * .60 - .045, .58, 2.755), (sd * .60 - .062, .50, 2.79), (sd * .60 - .035, .43, 2.80), (sd * .60 + .035, .43, 2.80), (sd * .60 + .062, .50, 2.79), (sd * .60 + .045, .58, 2.755)]; rope(m, pts, .017, SHINE, STL, 5)       # U 形環
    if not burnt:
        with tie(m, 10):                                                                             # 預先掛在前面拖車環上的短鋼纜：搶灘時陷住了，別的車一鉤就能拖
            pts = [(.60, .47, 2.80), (.50, .60, 2.80), (.36, .80, 2.795), (.17, .905, 2.785), (-.06, .88, 2.79), (-.27, .93, 2.78), (-.40, .78, 2.795), (-.52, .60, 2.80), (-.60, .47, 2.80)]
            rope(m, pts, .021, mix(IRON, RUST, .25), STL, 5)
            for x, y in ((.17, .905), (-.27, .93)): block(m, (.05, .09, .05), (x, y, 2.77), OD_L, PLAIN)
    # 前擋泥板：鐵皮折邊、中間壓一道肋、底下的撐板；左邊裝警報器
    for sd in (-1, 1):
        with tie(m, 11):
            P_ = ((2.16, 1.195, 1.305), (2.46, 1.195, 1.30), (2.68, 1.145, 1.27), (2.83, 1.06, 1.2)); tilt = -.07 if burnt and sd > 0 else 0.         # 殘骸左邊那片被掀翹起來
            cast(m, *tubes([[(sd * .8, y, z), (sd * x, y - tilt * i, z), (sd * x, y + .022 - tilt * i, z), (sd * .8, y + .022, z)] for i, (z, y, x) in enumerate(P_)]), grime(OD_L, .05), PLAIN, 50)
            edge = [((sd * (x - .012), y + .02 - tilt * i, z), (0, 1, 0)) for i, (z, y, x) in enumerate(P_)] + [((sd * .82, 1.08, 2.835), (0, 1, 0))]
            ridge(m, edge, .028, .016, mix(SHINE, OD_L, .55), PLAIN, False); ridge(m, [((sd * 1.05, y + .02 - tilt * .7 * i, z), (0, 1, 0)) for i, (z, y, x) in enumerate(P_)], .035, .012, OD)
            solid(m, [(sd * x, y, z) for x in (.80, .82) for z, y in ((2.18, 1.20), (2.80, 1.08), (2.45, 1.02), (2.18, 1.05))], BOX, OD_D, PLAIN)
            bolts(m, [((sd * .86, y, z), (0, 1, .1)) for y, z in ((1.222, 2.22), (1.219, 2.38), (1.19, 2.56))], .014, .01, IRON)
    if not burnt:
        with tie(m, 11):
            x, y, z = 1.10, 1.30, 2.36; cast(m, *spin((x, y, z), 'z', [(-.10, .05), (.02, .065), (.03, .082), (.085, .086), (.075, .055)], 8), lambda p, n: VOID if p[2] > z + .05 and math.hypot(p[0] - x, p[1] - y) < .062 else OD_G, PLAIN, 32)
            block(m, (.05, .07, .07), (x, y - .07, z - .02), IRON, STL); arch(m, (x - .10, 1.215, z + .10), (x + .10, 1.215, z + .10), (0, 1, 0), .009, .20, IRON, STL, 4, 5)

def driver(m, sd, burnt):
    """駕駛（左）與副駕駛（右）的鑄造凸罩：前面一具副潛望鏡、橢圓小艙門（21 × 16 吋）、門上的潛望鏡、平衡彈簧與鎖。1942 年 6 月以後鑄造車體已取消直視窗，配 M34A1 防盾的車都沒有"""
    x0 = sd * .53
    with tie(m, 12):
        hood = [[(x0 + k * u, y, z) for u, y in ((-1, lo), (1, lo), (.94, lo + (hi - lo) * .7), (.6, hi), (-.6, hi), (-.94, lo + (hi - lo) * .7))] for z, lo, hi, k in ((1.93, 1.50, 1.575, .17), (1.76, 1.56, 1.83, .235), (1.62, 1.62, 1.895, .26), (1.3, 1.75, 1.945, .27), (.98, 1.85, 1.952, .24))]
        cast(m, *tubes(hood), grime(mix(OD, OD_L, .35), .05), PAINT, 48)
        # 副潛望鏡：長方框、玻璃、兩側護條
        brick(m, (x0, 1.878, 1.60), (0, 1, .25), (0, 0, 1), (.23, .03, .13), OD_L, PLAIN, .92); brick(m, (x0, 1.90, 1.60), (0, 1, .25), (0, 0, 1), (.15, .035, .065), OD_D, PLAIN, .8); brick(m, (x0, 1.905, 1.632), (0, 1, 2.2), (0, 1, 0), (.12, .012, .025), GLASS, PLAIN)
        for s in (-1, 1): brick(m, (x0 + s * .125, 1.88, 1.60), (0, 1, .25), (0, 0, 1), (.02, .05, .15), IRON, STL, .9)
        ridge(m, [((x0 + k * u, y, z), (u, .5, .1)) for u in (sd,) for z, y, k in ((1.88, 1.56, .19), (1.70, 1.66, .245), (1.45, 1.76, .262), (1.15, 1.86, .255))], .03, .008, OD_L)
    with tie(m, 13):
        z0 = 1.26; el = lambda k: [(x0 + .203 * k * math.cos(a), z0 + .266 * k * math.sin(a)) for a in [(i + .5) / 11 * math.tau for i in range(11)]]
        cast(m, *tubes([[(x, y, z) for x, z in el(k)] for y, k in ((1.90, 1.16), (1.966, 1.13), (1.958, 1.01))]), OD, PLAIN, 32)
        if burnt: cast(m, *tubes([[(x, y, z) for x, z in el(.99)] for y in (1.94, 1.956)]), VOID, PLAIN); return
        cast(m, *tubes([[(x, y, z) for x, z in el(k)] for y, k in ((1.93, .985), (1.984, .94))]), mix(OD_L, OD, .3), PLAIN, 30)
        cast(m, *spin((x0, 1.98, z0 + .07), 'y', [(0, .105), (.014, .10)], 8), OD_D, PLAIN, 30); block(m, (.14, .032, .065), (x0, 1.998, z0 + .07), OD_L, PLAIN, taper=.86); block(m, (.11, .020, .012), (x0, 2.000, z0 + .102), GLASS, PLAIN)
        grip(m, (x0 - .05, 1.98, z0 - .13), (x0 + .05, 1.98, z0 - .13), (0, 1, 0), .009, .022, SHINE)
        # 鉸鏈在後外角，彈簧斜拉；前面兩個限位塊
        a, b = V((x0 + sd * .06, 1.972, z0 - .285)), V((x0 + sd * .25, 1.962, z0 - .115)); cast(m, *lathe(tuple(a), tuple(b), [(.0, .017), (.05, .029), (.10, .017), (.15, .029), (.20, .017), (.25, .029)], 5), lambda p, n: IRON if n[1] > .3 else GUNM, STL, 60)
        for u, v in ((.045, -.30), (.265, -.10)): block(m, (.05, .055, .05), (x0 + sd * u, 1.950, z0 + v), OD_D, PLAIN, rot=(0, sd * .7, 0), taper=.8)
        for s in (-1, 1): block(m, (.03, .035, .03), (x0 + s * .13, 1.972, z0 + .245), IRON, STL)

def aft(m, burnt):
    """車尾下板（懸在尾板底下）：兩扇引擎檢修門、鉸鏈、中間壓條與把手、惰輪軸座、拖車耳與 U 形環、中央拖鉤"""
    z = lambda y, h=0.: -2.40 + (1.215 - y) * .055 - h
    with tie(m, 14):
        for sd in (-1, 1): solid(m, [(sd * x, y, z(y, h)) for h in (-.01, .024) for x, y in ((.012, .55), (.43, .55), (.43, 1.12), (.012, 1.12))], BOX, grime(OD if sd > 0 else OD_G, .03)((0, .9, 0), (0, 0, -1)), PLAIN)
        block(m, (.07, .60, .02), (0, .835, z(.835, .03)), OD_L, PLAIN, rot=(-.055, 0, 0)); bolts(m, [((0, y, z(y, .04)), (0, 0, -1)) for y in (.58, .72, .86, 1.0, 1.10)], .013, .01, IRON)
        grip(m, (.055, .78, z(.8, .024)), (.055, .92, z(.9, .024)), (0, 0, -1), .010, .045, SHINE)
        for sd in (-1, 1):
            for y in (.65, 1.02):
                block(m, (.13, .075, .022), (sd * .42, y, z(y, .034)), OD_L, PLAIN); bar(m, (sd * .445, y - .05, z(y, .045)), (sd * .445, y + .05, z(y, .045)), .014, IRON, STL, 5)
        block(m, (.16, .10, .008), (-.20, 1.03, z(1.03, .028)), WHITE, PLAIN)                                                     # 銘牌
        block(m, (1.50, .09, .05), (0, .475, -2.345), OD_D, PLAIN); block(m, (.18, .15, .05), (0, .49, -2.385), OD, PLAIN)
        cast(m, *lathe((0, .49, -2.40), (0, .49, -2.60), [(0, .055), (.06, .05), (.14, .035)], 6), IRON, STL, 30); rope(m, [(0, .49, -2.52), (0, .56, -2.57), (0, .53, -2.63), (0, .45, -2.63), (0, .425, -2.58)], .022, IRON, STL, 5)        # 拖鉤
        bolts(m, [((sd * .065, y, -2.408), (0, 0, -1)) for sd in (-1, 1) for y in (.44, .54)], .016, .014, IRON)
    with tie(m, 15):
        for sd in (-1, 1):
            cast(m, *lathe((sd * .60, IDLER[1], -2.36), (sd * .84, IDLER[1], -2.36), [(0, .085), (.14, .095), (.15, .12), (.24, .12)], 7), mix(OD, MUD, .3), PLAIN, 35); drum(m, (sd * .56, IDLER[1], -2.36), (sd * .60, IDLER[1], -2.36), .05, SHINE, STL, 6)
            solid(m, [(sd * x, y, q) for q in (-2.36, -2.425) for x, y in ((.55, .56), (.78, .60), (.78, .84), (.62, .86))], BOX, mix(OD_D, MUD, .3), PLAIN)
            bolts(m, [((sd * x, y, -2.425), (0, 0, -1)) for x, y in ((.60, .60), (.72, .62), (.66, .82), (.75, .81))], .016, .013, IRON)
            for dx in (-.04, .04): block(m, (.022, .12, .12), (sd * .50 + dx, .50, -2.42), OD_L, PLAIN)
            bar(m, (sd * .50 - .065, .49, -2.455), (sd * .50 + .065, .49, -2.455), .016, SHINE, STL, 6); burnt or rope(m, [(sd * .50 - .04, .49, -2.455), (sd * .50 - .055, .41, -2.48), (sd * .50, .35, -2.485), (sd * .50 + .055, .41, -2.48), (sd * .50 + .04, .49, -2.455)], .016, SHINE, STL, 5)
    with tie(m, 11):
        for sd in (-1, 1):                                                                                                  # 後擋泥板
            y1 = 1.09 if not burnt else .98; solid(m, [(sd * a, y + h, q) for h in (0, .018) for a, y, q in ((.80, 1.185, -2.72), (1.20, 1.185, -2.72), (1.22, y1, -2.93), (.80, y1, -2.93))], BOX, mix(OD, MUD, .35), PLAIN)
            ridge(m, [((sd * a, y1 + .015, -2.922), (0, 1, 0)) for a in (.80, 1.22)], .022, .014, OD_L, PLAIN, False)

def vents(m):
    """通風罩：車首右側、砲塔右後"""
    for x, z in ((-.96, 1.22), (-1.0, -.86)):
        p, n = V(on(x, z)), V(lean(x, z)); cast(m, *lathe(tuple(p - n * .078), tuple(p), [(.03, .165), (.075, .16), (.09, .145), (.115, .145), (.14, .08)], 10), lambda q, k: mix(OD_L, OD, .3 if k[1] > .8 else .8), PLAIN, 34)
        bolts(m, [(tuple(p + n * .064 + V((math.cos(a) * .10, math.sin(a) * -.02, math.sin(a) * .10))), tuple(n)) for a in (.5, 2.6, 4.7)], .014, .01, IRON)

def fittings(m):
    """車體頂上的小東西：頭燈與護籠、吊環、通風罩、加油口、天線座、車首機槍、尾燈、通氣網"""
    up = (0, 1, 0)
    with tie(m, 16):
        for sd in (-1, 1):
            x, z = sd * .80, 2.02; y = deck(x, z); bar(m, (x, y - .02, z), (x, y + .10, z), .022, IRON, STL, 6)
            cast(m, *spin((x, y + .155, z - .055), 'z', [(0, .03), (.045, .073), (.12, .077), (.112, .062)], 9), lambda p, n: LENS if n[2] > .6 and p[2] > z + .05 else OD_G, PLAIN, 32)
            c = V((x, y, z)); f = V((0, deck(x, z + .13) - y, .13)); r = V((.13, deck(x + .13 * sd, z) - y if sd > 0 else 0, 0))
            for a, b in (((x - .115, 0, z + .085), (x + .115, 0, z + .085)), ((x - .02, 0, z + .16), (x - .02, 0, z - .15))):               # 兩道交叉的扁鐵護籠
                a, b = ((q[0], deck(q[0], q[2]), q[2]) for q in (a, b)); arch(m, a, b, (0, 1, .1), .0125, .285 - .5 * abs(a[1] - b[1]), OD_L, PLAIN, 4, 5)
            block(m, (.04, .05, .04), (sd * .97, deck(.97, 2.0) + .025, 2.0), LAMP if sd < 0 else LENS, PLAIN)                                          # 遮光小燈
        # 車首機槍（右側）：鑄造凸座、一圈螺栓、球座、散熱套筒有孔
        cast(m, *spin((-.50, 1.44, 2.0), 'z', [(-.04, .20), (.035, .20), (.075, .185), (.13, .135)], 12), grime(OD_L, .04), PLAIN, 50); cast(m, *spin((-.50, 1.44, 2.08), 'z', [(.02, .115), (.055, .11), (.105, .05)], 9), IRON, STL, 70)
        bolts(m, [((-.50 + .172 * math.cos(a), 1.44 + .172 * math.sin(a), 2.078), (math.cos(a) * .5, math.sin(a) * .5, 1)) for a in [i / 8 * math.tau for i in range(8)]], .014, .012, IRON)
        bar(m, (-.50, 1.442, 2.15), (-.50, 1.455, 2.46), .026, GUNM, STL, 8); bar(m, (-.50, 1.455, 2.46), (-.50, 1.457, 2.52), .014, SHINE, STL, 6)
        merged(m, [stud((-.50 + .025 * math.cos(a), 1.447 + .025 * math.sin(a), 2.22 + .05 * j), (math.cos(a), math.sin(a), 0), .010, .002, 4) for j in range(4) for a in ((.3, 1.57, 2.8) if j % 2 else (.9, 2.2))], [VOID] * 10, PLAIN)
    with tie(m, 1):
        for sd in (-1, 1):
            a, b = on(sd * 1.0, 1.99), on(sd * 1.0, 1.81); arch(m, a, b, (sd * .35, 1, .2), .022, .125, OD_L, PLAIN, 4, 4); a, b = on(sd * .97, -2.30), on(sd * .97, -2.46); arch(m, a, b, (sd * .2, 1, 0), .022, .125, OD_L, PLAIN, 4, 4)
    with tie(m, 17):
        vents(m)
        for x, z, yaw in ((.87, -1.33, .12), (-.87, -1.33, -.12), (-.98, -1.58, -.12)):                                              # 加油口：裝甲蓋、鉸鏈、把手
            p, n = on(x, z), lean(x, z); lay(m, x, z, (.20, .045, .22), OD_D, PLAIN, yaw, .94); lay(m, x, z, (.155, .075, .17), OD_L, PLAIN, yaw, .82); lay(m, x, z - .10, (.12, .06, .035), IRON, STL, yaw)
        # 左後：滅火器拉柄的小盒、天線座蓋；車頂前緣的擋彈條
        lay(m, 1.0, -.92, (.13, .07, .16), OD_G, PLAIN, 0, .9); lay(m, 1.0, -.92, (.10, .085, .03), LAMP, PLAIN, 0); lay(m, .97, .98, (.15, .04, .15), OD_L, PLAIN, .4, .9); bolts(m, [(on(.97 + a, .98 + b, .025), lean(.97, .98)) for a in (-.045, .045) for b in (-.045, .045)], .013, .012, IRON)
        for sd in (-1, 1): ridge(m, [((x * sd, deck(x, z), z), up) for x, z in ((.16, 1.32), (.22, 1.10), (.27, 1.0))], .022, .035, OD, PLAIN, False)
        for i, (x, z) in enumerate(((1.16, .75), (-1.16, .15), (1.12, -2.1), (-1.12, -2.1))): p = on(x, z); n = lean(x, z); grip(m, p, tuple(V(p) - V((0, 0, .12))), n, .009, .045, IRON)                      # 綁帆布用的小扣環
        # 車尾兩角：尾燈與護框、橢圓通氣網
        for sd in (-1, 1):
            x, z = sd * 1.05, -2.62; y = deck(x, z); cast(m, *spin((x, y + .055, z + .03), 'z', [(-.10, .05), (0, .055), (.02, .03)], 7), lambda p, n: LAMP if n[2] < -.6 else OD_G, PLAIN, 32); arch(m, (x - .08, y - .01, z - .06), (x + .08, y - .01, z - .06), up, .010, .15, IRON, STL, 4, 5)
            lay(m, sd * .88, -2.60, (.17, .03, .20), OD, PLAIN, 0, .9); lay(m, sd * .88, -2.60, (.12, .036, .15), DARK, GRILLE)

def cable(m):
    """左舷的拖車鋼纜：從車首吊環沿著肩膀拉到車尾，中間用鐵夾固定，兩頭是套環"""
    path = [skin(3.3, z, 1) for z in (1.68, 1.35, .95, .4, -.2, -.8, -1.25)]; rope(m, [tuple(V(p) + V(n) * .022) for p, n in path], .021, mix(IRON, RUST, .35), STL, 6); return path

def tool(m, x0, z0, x1, z1, kind):
    """貼著舷台放的工具：木柄、鐵頭、皮帶"""
    a, b = V(on(x0, z0, .03)), V(on(x1, z1, .03)); d = (b - a).normalized(); n = V(lean(x0, z0))
    if kind == 'bar':                                                                                                      # 撬棍：六角鋼棒、彎頭
        rope(m, [tuple(a + n * .05), tuple(a + d * .05), tuple(b - d * .12), tuple(b + n * .02)], .014, IRON, STL, 5); return
    cast(m, *lathe(tuple(a), tuple(b), [(0, .019), ((b - a).length * .5, .015), ((b - a).length, .018)], 5), ASHW, WD, 60)
    s = d.cross(n).normalized()
    if kind == 'axe': solid(m, [tuple(b + d * (u - .05) + s * v + n * h) for h in (-.012, .016) for u, v in ((-.03, -.06), (.07, -.05), (.10, .13), (-.05, .15))], BOX, IRON, STL); solid(m, [tuple(b + d * (u - .05) + s * v + n * h) for h in (-.006, .008) for u, v in ((-.05, .15), (.10, .13), (.11, .17), (-.06, .19))], BOX, SHINE, STL)
    if kind == 'shovel':
        cast(m, *tubes([[tuple(b + d * u + s * (w * k) + n * h) for k, h in ((-1, .0), (0, .024), (1, .0), (0, -.004))] for u, w in ((-.04, .02), (.04, .11), (.25, .11), (.34, .02))]), IRON, STL, 50); bar(m, tuple(a - s * .05), tuple(a + s * .05), .014, ASHW, WD, 5)
    if kind == 'sledge': bar(m, tuple(b - s * .10), tuple(b + s * .10), .042, IRON, STL, 8)
    for t in (.28, .72): p = a + (b - a) * t; brick(m, tuple(p - n * .03), tuple(n), tuple(d), (.07, .056, .03), LEATHER, CLOTH)

def stow(m):
    """登陸時綁在車外的東西：都低於主砲俯角 -10 度掃過的高度"""
    with tie(m, 18):
        for i in range(5): plate(m, V(on(-.30 + i * .152, 1.80 if 0 < i < 4 else 1.80, .0)), V(lean(0, 1.80)), V((1, 0, 0)), i)                                                 # 車首的備用履帶板
        a, b = on(-.42, 1.73, .10), on(.42, 1.73, .10); bar(m, a, b, .012, IRON, STL, 5)
    with tie(m, 19):
        path = cable(m)
        for (p, n), s in ((path[0], 1), (path[-1], -1)):
            c = V(p) + V(n) * .02 + V((0, 0, s * .09)); t = V((0, -.10 * s, s)).normalized(); w = V(n).cross(t).normalized(); rope(m, [tuple(c - t * .09), tuple(c - t * .03 + w * .045), tuple(c + t * .05 + w * .05), tuple(c + t * .09), tuple(c + t * .05 - w * .05), tuple(c - t * .03 - w * .045), tuple(c - t * .09)], .015, IRON, STL, 5)
        for z in (1.15, .1, -.95): p, n = skin(3.3, z, 1); brick(m, p, n, (0, 0, 1), (.075, .05, .03), OD_L, PLAIN, .8)
    with tie(m, 20): roll(m, (1.07, deck(1.07, -1.40) + .055, -1.40), (1.07, deck(1.07, -2.16) + .055, -2.16), .088, CANVAS, 8, (.18, .82))
    with tie(m, 21):
        tool(m, .82, -1.62, .82, -2.36, 'sledge'); tool(m, -.83, -2.40, -.83, -1.66, 'axe'); tool(m, -1.02, -2.52, -1.0, -1.98, 'shovel'); tool(m, .93, -1.60, .93, -2.44, 'bar')
    with tie(m, 22):
        x, z = -1.06, -1.60; n = lean(x, z)
    # 車尾兩角的油桶：小鐵架、帆布帶
    for sd in (-1, 1):
        with tie(m, 23 + (sd > 0)):
            block(m, (.42, .025, .22), (sd * .985, 1.215, -2.905), OD_D, PLAIN); block(m, (.42, .07, .012), (sd * .985, 1.245, -3.016), OD_D, PLAIN); can(m, (sd * .985, 1.225, -2.905), (0, 1, 0), (0, 0, -1), OD_L if sd > 0 else mix(OD_G, KHAKI, .35))
            for y in (1.36, 1.55): block(m, (.36, .025, .20), (sd * .985, y, -2.905), LEATHER, CLOTH)

def plate(m, p, n, x, i, col=LINK):
    """一塊拆下來的鋼履帶板（T54E1，外面是人字形的防滑筋）：p 底面中心、n 朝外、x 往左右"""
    y = x.cross(n).normalized() * -1; w, l = .066, .19; c = mix(mix(mul(col, 1.05), GUNM, .22), RUST, .16 * (i % 2)); n = n.normalized()
    box8 = lambda o, a, b, h0, h1: [tuple(o + x * (s * a) + y * (t * b) + n * h) for h in (h0, h1) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    solid(m, box8(p, w, l, -.01, .045), BOX, c, STL)
    for s in (-1, 1): solid(m, [tuple(p + x * u + y * v + n * h) for h, q in ((.04, 1), (.075, .7)) for u, v in ((-.05, s * .02), (.05 * q, s * .02 + .0), (-.02 * q, s * .175), (-.06, s * .175))], BOX, mul(c, 1.25), STL)
    for s in (-1, 1): solid(m, box8(p + y * (s * .21), .075, .018, .0, .04), BOX, IRON, STL)

def slung(m, burnt=False):
    """掛在車體兩側的東西：左邊脫困用的圓木（鐵鏈綁在焊上去的鐵鉤）與十字鎬，右邊備用路輪與防水布"""
    with tie(m, 22):
        y, x = 1.335, W + .105
        cast(m, *lathe((x, y, -2.42), (x, y, -.42), [(0, .072), (.95, .092), (2.0, .080)], 7), lambda p, n: mul(ASHW, .92) if abs(n[2]) > .6 else mul(WOOD, .82 + .34 * (.5 + .5 * noise.noise(V((p[0] * 9, p[1] * 9, p[2] * 1.3))))), WD, 45)
        for z in (-2.05, -.80): cast(m, *lathe((x, y, z - .02), (x, y, z + .02), [(0, .096), (.02, .106), (.04, .096)], 7), IRON, STL, 60); block(m, (.10, .05, .05), (W + .02, y + .10, z), OD_L, PLAIN); block(m, (.12, .03, .05), (W + .04, y - .10, z), OD_L, PLAIN)
    if burnt: return
    with tie(m, 21):
        a, b = V((W + .035, 1.32, .82)), V((W + .025, 1.375, 1.66)); cast(m, *lathe(tuple(a), tuple(b), [(0, .024), (.45, .018), (.90, .022)], 5), ASHW, WD, 60)
        for u, v, w in ((.17, -.02, .012), (-.15, .02, .035)): solid(m, [tuple(b + V((h, y0, z0))) for h in (-.016, .026) for y0, z0 in ((0, -.03), (0, .035), (u, v + w), (u, v - w))], BOX, IRON, STL)
        for t in (.25, .75): p = a + (b - a) * t; block(m, (.07, .07, .05), (W + .02, p.y, p.z), LEATHER, CLOTH)
    with tie(m, 20):
        wheel(m, -(W + .125), 1.46, -1.62, -1); block(m, (.06, .10, .30), (-(W + .01), 1.46, -1.62), OD_L, PLAIN)
        for s in (-1, 1): block(m, (.10, .04, .04), (-(W + .02), 1.225, -1.62 + s * .10), IRON, STL)

# ---- 引擎艙：甲板（整片的門）、進氣口、車尾上板、空氣濾清器與排氣管 ----

def engine():
    """早期 M4A1 的引擎蓋：前段固定板上是進氣口的裝甲蓋與 ㄇ 字形擋彈條，後段是一整片往前掀的檢修門，最後一條橫板上有三個鉸鏈座"""
    m = Model('sherman_eng'); x = PIT_X - .008
    sec = lambda z, d=0., t=.035: [(-x, deck(x, z) - d - t, z), (0, mid_y(z) - d - t, z), (x, deck(x, z) - d - t, z), (x, deck(x, z) - d, z), (.45, mid_y(z) - d, z), (-.45, mid_y(z) - d, z), (-x, deck(x, z) - d, z)]
    def lid(z0, z1, col, d=0., cuts=(), kind=PAINT):
        cast(m, *tubes([sec(z, d) for z in (z0, (z0 + z1) / 2, z1)]), col, kind, 38, cuts)
    dn = lambda z, h=0.: V((0, mid_y(z), z)) + V(lean(0, z)) * h
    with tie(m, 24):
        lid(-1.228, -1.648, quilt(OD, .07, 2.), 0., [slab(-.52, .52, 1.6, 2.1, -1.60, -1.26)])
        # 進氣口：下面一條一條的格柵，上面架高的裝甲蓋（後緣兩個鉸鏈），四周的擋彈條
        block(m, (1.10, .02, .40), (0, mid_y(-1.43) - .13, -1.43), VOID, PLAIN, rot=(-.14, 0, 0))
        for i in range(11): z = -1.43; brick(m, (-.48 + .096 * i, mid_y(z) - .065, z), lean(0, z), (0, 0, 1), (.032, .05, .36), IRON if i % 2 else GUNM, STL)
        for s in (-1, 1): rail = [(s * .42, -1.625), (s * .60, -1.52), (s * .655, -1.24)]; ridge(m, [((u, deck(u, z), z), lean(0, z)) for u, z in rail], .035, .085, OD_L, PLAIN, False)
        ridge(m, [((u, deck(u, -1.625), -1.625), lean(0, -1.6)) for u in (-.42, .42)], .035, .085, OD_L, PLAIN, False)
        bolts(m, [(tuple(V((s * u, deck(u, z), z))), lean(0, z)) for s in (-1, 1) for u, z in ((.70, -1.28), (.70, -1.44), (.70, -1.61))], .016, .012, IRON)
    with tie(m, 25):
        n = V(lean(0, -1.42)); cast(m, *tubes([[tuple(dn(z, h) + V((u, 0, 0))) for h, u in ((.045, -w), (.045, w), (.075, w * .985), (.075, -w * .985))] for z, w in ((-1.262, .40), (-1.30, .42), (-1.555, .42), (-1.575, .40))]), quilt(OD_W, .08, 2.2), PLAIN, 30)
        for u in (-.24, .24): brick(m, tuple(dn(-1.575, .04) + V((u, 0, 0))), tuple(n), (0, 0, 1), (.13, .05, .06), OD_D, PLAIN, .8); bar(m, tuple(dn(-1.585, .085) + V((u - .07, 0, 0))), tuple(dn(-1.585, .085) + V((u + .07, 0, 0))), .014, IRON, STL, 5)
        for u in (-.30, .30): brick(m, tuple(dn(-1.29, -.06) + V((u, 0, 0))), tuple(n), (0, 0, 1), (.03, .11, .03), IRON, STL)
    with tie(m, 26):
        # 後甲板的大門：前緣兩個厚鉸鏈、兩個扁把手、左右壓邊與螺栓
        lid(-1.660, -2.30, quilt(OD_G, .08, 1.8), -.008)
        for u in (-.42, .42):
            brick(m, tuple(dn(-1.665, .0) + V((u, 0, 0))), lean(0, -1.66), (0, 0, 1), (.20, .024, .11), OD_L, PLAIN, .94); bar(m, tuple(dn(-1.665, .03) + V((u - .085, 0, 0))), tuple(dn(-1.665, .03) + V((u + .085, 0, 0))), .018, IRON, STL, 6)
            grip(m, tuple(dn(-2.20, .008) + V((u * 1.1 - .07, 0, 0))), tuple(dn(-2.20, .008) + V((u * 1.1 + .07, 0, 0))), lean(0, -2.2), .010, .04, SHINE)
        for s in (-1, 1): ridge(m, [((s * .705, deck(.705, z) + .008, z), lean(.5 * s, z)) for z in (-1.69, -2.28)], .045, .012, OD_L, PLAIN, False)
        ridge(m, [(tuple(dn(-1.98, .008) + V((u, 0, 0))), lean(0, -1.98)) for u in (-.44, .44)], .05, .012, mix(OD_G, OD_L, .5), PLAIN, False)
        bolts(m, [((s * .705, deck(.705, z) + .02, z), lean(.5 * s, z)) for s in (-1, 1) for z in (-1.74, -1.92, -2.10, -2.25)], .015, .012, IRON)
    with tie(m, 27):
        lid(-2.312, -2.785, quilt(OD_W, .08, 2.))
        for u in (-.50, 0, .50):                                                                         # 掀後面散熱擋板用的三個鉸鏈座
            for s in (-.045, .045): brick(m, tuple(dn(-2.755, -.01) + V((u + s, 0, 0))), lean(0, -2.75), (0, 0, 1), (.016, .075, .07), OD_L, PLAIN, .8)
            bar(m, tuple(dn(-2.755, .04) + V((u - .065, 0, 0))), tuple(dn(-2.755, .04) + V((u + .065, 0, 0))), .012, SHINE, STL, 5)
        # 車尾上板：兩側往下包、中間往上凹，讓熱氣出來
        P_ = [(-x, 1.20), (-.60, 1.20), (-.46, 1.355), (.46, 1.355), (.60, 1.20), (x, 1.20), (x, deck(x, -2.79)), (.45, mid_y(-2.79)), (-.45, mid_y(-2.79)), (-x, deck(x, -2.79))]
        cast(m, *tubes([[(a, b, z) for a, b in P_] for z in (-2.80, -2.768)]), lambda p, n: mix(OD, MUD, max(0, (1.45 - p[1]) * 1.3)), PAINT)
        ridge(m, [((a, b + .014, -2.80), (0, 0, -1)) for a, b in P_[:6]], .035, .016, OD_L, PLAIN, False)                  # 下緣的補強邊
        # 上板的工具：引擎搖把、履帶緊度扳手，各用兩個夾子
        rope(m, [(-.62, 1.50, -2.825), (.18, 1.50, -2.825), (.18, 1.42, -2.835), (.30, 1.42, -2.835)], .016, IRON, STL, 5); bar(m, (-.60, 1.425, -2.825), (-.08, 1.425, -2.825), .015, SHINE, STL, 5); block(m, (.09, .075, .03), (-.05, 1.425, -2.825), IRON, STL)
        for u in (-.52, -.18, .10): block(m, (.03, .12 if u < 0 else .05, .045), (u, 1.465 if u < 0 else 1.50, -2.818), LEATHER, CLOTH)
        drum(m, (.52, 1.47, -2.80), (.52, 1.47, -2.85), .06, OD_D, PLAIN, 8); drum(m, (.52, 1.47, -2.85), (.52, 1.47, -2.856), .044, LAMP, PLAIN, 8)                           # 防空燈
    with tie(m, 23):
        # 懸出部底下：兩個圓筒形空氣濾清器（一圈束箍、底下的油盆）、中間一片片的散熱葉、兩支排氣管
        for s in (-1, 1):
            cast(m, *spin((s * .585, 1.0, -2.60), 'y', [(0, .125), (.075, .138), (.08, .150), (.10, .150), (.105, .14), (.30, .135)], 9), lambda p, n: mix(OD_G, MUD, .35) if p[1] < 1.08 else SHINE if 1.08 < p[1] < 1.101 else OD, PLAIN, 32)
            block(m, (.03, .06, .05), (s * .585, 1.09, -2.755), IRON, STL); rope(m, [(s * .45, 1.17, -2.58), (s * .36, 1.20, -2.52), (s * .33, 1.30, -2.48)], .035, RUBBER, PLAIN, 6)
            cast(m, *lathe((s * .17, 1.26, -2.46), (s * .19, 1.13, -2.84), [(0, .05), (.30, .052), (.31, .062), (.40, .062), (.36, .044)], 7), lambda p, n: SOOT if n[2] > .1 or p[2] < -2.83 else mix(BURNT, RUST, .5 + .5 * noise.noise(V(p) * 9)), STL, 35)
        for i in range(5): block(m, (.80, .012, .075), (0, 1.235 + .028 * i, -2.445 - .012 * i), mix(BURNT, OD_D, .35 + .15 * (i % 2)), STL, rot=(.55, 0, 0))
        block(m, (.90, .20, .02), (0, 1.29, -2.40), VOID, PLAIN)
        # 掀掉引擎時跟著飛出去的星形引擎：曲軸箱、九個汽缸
        cast(m, *spin((0, 1.12, -2.33), 'z', [(0, .16), (.10, .26), (.42, .26), (.55, .12)], 7), IRON, STL, 40)
        for i in range(9):
            a = math.radians(-90 + 40 * i)
            if math.sin(a) < .8: brick(m, (.24 * math.cos(a), 1.12 + .24 * math.sin(a), -2.06), (math.cos(a), math.sin(a), 0), (0, 0, 1), (.13, .22, .16), GUNM if i % 2 else mix(IRON, BURNT, .4), STL, .9)
        drum(m, (0, 1.12, -1.80), (0, 1.12, -1.66), .10, SHINE, STL, 8)
    with tie(m, 26):
        # 後甲板上綁的東西：彈藥木箱、偽裝網捲；都低於主砲朝後俯角 -10 度掃過的高度
        z = -2.50; crate(m, tuple(dn(z, -.004) + V((-.26, 0, 0))), (.50, .13, .26), .06, ASHW, lean(0, z)); block(m, (.035, .145, .29), tuple(dn(z, .075) + V((-.12, 0, 0))), LEATHER, CLOTH, rot=(-.2, .06, 0)); block(m, (.035, .145, .29), tuple(dn(z, .075) + V((-.40, 0, 0))), LEATHER, CLOTH, rot=(-.2, .06, 0))
    with tie(m, 25):
        for u, y in ((.20, .12), (.44, -.08)): c = dn(-2.52) + V((u, 0, 0)); brick(m, tuple(c), lean(0, -2.5), (math.sin(y), 0, math.cos(y)), (.18, .122, .28), mix(OD_G, OD, .4), PLAIN); brick(m, tuple(c + V(lean(0, -2.5)) * .120), lean(0, -2.5), (math.sin(y), 0, math.cos(y)), (.19, .020, .29), OD_L, PLAIN); grip(m, tuple(c + V((-.05, .137, .03))), tuple(c + V((.05, .137, .03))), lean(0, -2.5), .008, .014, SHINE)      # 兩個 .50 彈藥箱
    return m

# ---- 履帶與懸吊 ----

def belt(n_=79):
    """繞著主動輪、六個路輪、惰輪、三個托帶輪的履帶內面路線 → 等分成 79 節的 (z, y)（殘骸用少一點）"""
    r = .254; c = [SPROCKET, (BOGIES[0] + .425, .340, .260), (BOGIES[2] - .425, .340, .260), IDLER] + [(z - .48, .91, .085) for z in BOGIES[::-1]]
    n = len(c); touch = []; pts = []
    for i in range(n):                                     # 外公切線：路線走 車頭 → 車底 → 車尾 → 車頂，圓都在路線的左手邊
        (z0, y0, r0), (z1, y1, r1) = c[i], c[(i + 1) % n]; touch.append(math.atan2(y1 - y0, z1 - z0) + math.acos((r0 - r1) / math.dist((z0, y0), (z1, y1))))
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

def link(m, p, n, t, col, cleat=True, ends=(-1, 1), plate=1, pitch=.152, deep=.046, worn=.3, nut=True):
    """一節 T54E1 履帶：鋼板、外面的人字形防滑筋、兩側的端接頭。p＝內面中心、n 朝外、t 是履帶走的方向；plate＝一塊板頂幾節（直的地方併起來省面）
    端接頭是順著走向的長圓鐵塊，套住相鄰兩片履帶板的銷，外側中央鎖著楔塊的螺帽，往裡伸出一支錐形導齒（實物約 10 公分，這裡做 6.5，遠看才讀得出一條鏈）"""
    p, n, t = V(p), V(n).normalized(), V(t).normalized(); w = n.cross(t); a = pitch / 2 - .007; kinds = [[], [], [], [], []]            # 板、防滑筋、端接頭、導齒、螺帽各一個零件：貼在一起的面省掉後，模型檢查才不會誤判
    P_ = lambda u, v, h: tuple(p + t * u + w * v + n * h); lo, hi = (-.156 if -1 in ends else -.205), (.156 if 1 in ends else .205)          # 不做端接頭的那一側，板子直接做到全寬
    if plate: kinds[0].append((([P_(s * (a + (plate - 1) * pitch / 2 - q) + (plate - 1) * pitch / 2, r, h) for h, q in ((0, 0), (deep, .010)) for s, r in ((-1, lo), (1, lo), (1, hi), (-1, hi))], BOX), col))
    if cleat:
        rib = [P_(u + du, v, h) for u, v in ((-.036, -.180), (.029, 0.), (-.036, .180)) for du, h in ((.024, deep - .004), (-.022, deep - .004), (0, deep + .030))]
        kinds[1].append(((rib, [[0, 1, 2], [6, 7, 8]] + [[q + 0, q + 3, q + 5, q + 2] for q in (0, 3)] + [[q + 1, q + 2, q + 5, q + 4] for q in (0, 3)] + [[q, q + 1, q + 4, q + 3] for q in (0, 3)]), mix(mul(col, 1.18), SHINE, worn)))
    for s in ends:
        g = pitch / 2; fat = max(1., min(1.3, pitch / .152)); steel = mix(mul(col, 1.22), SHINE, worn)
        ring = [P_(g + u * fat, s * .208, h) for u, h in ((-.058, .024), (-.042, .003), (.042, .003), (.058, .024), (.042, .048), (-.042, .048))]
        kinds[2].append(((ring + [P_(g + u, s * .150, .026) for u in (-.040, .040)], [[0, 1, 2, 3, 4, 5], [6, 7, 2, 1], [7, 6, 5, 4], [6, 1, 0], [6, 0, 5], [7, 3, 2], [7, 4, 3]]) if cleat else (ring + [P_(g, s * .140, .026)], [[0, 1, 2, 3, 4, 5]] + [[(q + 1) % 6, q, 6] for q in range(6)]), steel))
        kinds[3].append((([P_(g + u, s * v, h) for u, v, h in ((-.027, .190, .017), (.027, .190, .017), (.027, .206, .017), (-.027, .206, .017), (-.011, .198, -.065), (.011, .198, -.065))], [[0, 1, 2, 3], [0, 1, 5, 4], [2, 3, 4, 5], [1, 2, 5], [3, 0, 4]]), mul(steel, .70)))
        if nut: kinds[4].append((stud(P_(g, s * .208, .022), w * s, .013, .011, 3), mix(SHINE, col, .2)))
    for q in kinds: merged(m, [x for x, _ in q], [c for _, c in q], STL)

def wheel(m, x, y, z, sd, bare=False):
    """路輪：橡膠胎、磨亮的輪緣、往裡凹的沖壓輪盤和五根輻、輪轂蓋"""
    X = lambda t: x + sd * t
    def tone(p, n):
        r = math.hypot(p[1] - y, p[2] - z); t = (p[0] - x) * sd
        return RUBBER if t < .11 or r > .22 else mix(SHINE, OD, .25) if t > .117 else mix(OD_D, SOOT, .45)
    if bare: cast(m, *spin((x, y, z), 'x', [(sd * t, r) for t, r in ((-.10, .212), (.10, .212), (.124, .194), (.058, .166))], 12), lambda p, n: mix(rgb(0x9a9080), RUST, .35 + .3 * (n[0] * sd > .3)), STL, 30)         # 橡膠燒光只剩鋼圈
    else: cast(m, *spin((x, y, z), 'x', [(sd * t, r) for t, r in ((-.10, .252), (.10, .252), (.113, .206), (.124, .194), (.058, .166))], 12 if COARSE[0] else 9), tone, PLAIN, 30)
    for i in range(5):
        a = i / 5 * math.tau + .3; c, s = math.cos(a), math.sin(a); f = lambda r, w, t: (X(t), y + r * s + w * c, z + r * c - w * s)
        solid(m, [f(.05, -.052, .05), f(.05, .052, .05), f(.05, 0, .118), f(.178, -.042, .05), f(.178, .042, .05), f(.176, 0, .112)], [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], mix(OD, MUD, .30 + .12 * (i % 2)), PLAIN)
    cast(m, *spin((x, y, z), 'x', [(sd * .05, .068), (sd * .15, .045)], 6), mix(OD_L, MUD, .3), PLAIN, 28); bare or bolts(m, [((X(.150), y, z), (sd, 0, 0))], .016, .014, BRASS)      # 黃油嘴

def bogie(m, sd, X, z0, burnt=False):
    """一組渦狀彈簧懸吊：鑄造座（肋、彈簧窗）、兩支平衡臂、托帶的滑板、往後上方伸的托帶輪支臂"""
    dirt = grime(mix(OD, MUD, .12), .05); xo = X + sd * .13; f = sd * .81
    cast(m, *tubes([[(x, y, z0 + k) for x, k in ((f, -w), (xo, -w), (xo, w), (f, w))] for y, w in ((.50, .13), (.60, .15), (.80, .205), (.875, .215))]), dirt, PLAIN, 45)
    if not burnt:
        for s in (-1, 1):
            for y0, y1 in ((.60, .795),): solid(m, [(xo + sd * h, y, z0 + s * k) for h in (-.01, .024) for y, k in ((y0, .118), (y0, .146), (y1, .190), (y1, .155))], BOX, mix(OD_L, MUD, .2), PLAIN)     # 兩側的直肋
        for s in (-1, 1):
            cast(m, *lathe((xo - sd * .012, .64, z0 + s * .058), (xo - sd * .012, .79, z0 + s * .066), [(0, .046), (.075, .034), (.15, .050)], 4), lambda p, n: SHINE if math.hypot(p[0] - xo, p[2] - z0 - s * .063) > .046 else GUNM, STL, 60)       # 彈簧窗裡一圈圈的渦狀彈簧
        solid(m, [(xo + sd * h, y, z0 + k) for h in (-.01, .022) for y, k in ((.805, -.195), (.805, .195), (.868, .212), (.868, -.212))], BOX, mix(OD_L, MUD, .1), PLAIN)
        bolts(m, [((xo + sd * .02, y, z0 + k), (sd, 0, 0)) for y, k in ((.838, -.16), (.838, -.05), (.838, .05), (.838, .16), (.56, -.09), (.56, .09))], .018, .014, IRON, STL, 3)
    for k in (-1, 1):                                                                                 # 平衡臂：上寬下窄、外面一支外露的臂
        a, b_ = V((X + sd * .150, .515, z0 + k * .05)), V((X + sd * .150, .335, z0 + k * .43)); d = (b_ - a).normalized(); up = V((sd, 0, 0)).cross(d)
        solid(m, [tuple(q + up * (h * u) + V((sd * t, 0, 0))) for t in (-.022, .022) for q, h, u in ((a, .075, -1), (b_, .048, -1), (b_, .048, 1), (a, .075, 1))], BOX, mix(OD_L, MUD, .32), PLAIN)
        if not burnt: brick(m, tuple(a + (b_ - a) * .48 + V((sd * .018, 0, 0))), (sd, 0, 0), tuple(d), (.045, .008, .17), mix(OD_D, SOOT, .4), PLAIN)                                                            # 臂上的長孔
        bolts(m, [((X + sd * .170, .335, z0 + k * .42), (sd, 0, 0))], .036, .022, SHINE, STL, 6)
    skid = [(-.19, .865), (-.07, .976), (.14, .984), (.195, .935), (.195, .865)]                              # 托帶的滑板：彎成拱形的鐵條，履帶拖過的頂面磨亮
    cast(m, *tubes([[(X + s * .075, y, z0 + k) for k, y in skid] for s in (-1, 1)]), lambda p, n: SHINE if n[1] > .8 else mix(OD_D, MUD, .25), PLAIN, 30)
    drum(m, (X - .15, .91, z0 - .48), (X + .15, .91, z0 - .48), .083, mix(IRON, RUST, .4), STL, 7); bolts(m, [((X + sd * .15, .91, z0 - .48), (sd, 0, 0))], .036, .02, SHINE, STL, 5)
    solid(m, [(X + sd * (t + .155), y, z0 + k) for t in ((-.035 if burnt else 0), .03) for y, k in ((.79, -.19), (.862, -.19), (.940, -.53), (.880, -.53))], BOX, mix(OD, MUD, .2), PLAIN)

def tread(sd, name, links=79, burnt=False):
    m = Model(name); rnd = random.Random(7 + sd); X = sd * TRACK_X; pts, total = belt(links or 79); pitch = total / max(1, links)
    if sd > 0 and not burnt: print('履帶一圈 %.2f 公尺（實車 79 節 × 6 吋 ＝ 12.04）' % total)
    pts = pts if links else []; n_ = len(pts); bend = lambda i: abs(math.remainder(math.atan2(pts[(i + 1) % n_][1] - pts[i][1], pts[(i + 1) % n_][0] - pts[i][0]) - math.atan2(pts[i][1] - pts[i - 1][1], pts[i][0] - pts[i - 1][0]), math.tau)) > .03
    where = [0 if bend(i) else 1 if y > .5 and -2.3 < z < 2.12 else 2 if y < .0805 else 3 for i, (z, y) in enumerate(pts)]         # 0 轉彎、1 上段、2 貼地、3 斜坡：直的地方五節併一塊板
    for i, (z, y) in enumerate(pts):
        a, b_ = pts[i - 1], pts[(i + 1) % links]; dz, dy = b_[0] - a[0], b_[1] - a[1]; L = math.hypot(dz, dy); dz /= L; dy /= L; k = where[i]
        nz, ny = (dy, -dz) if (dy * z - dz * (y - .6)) > 0 else (-dy, dz); run = 0; group = 1
        if k:
            while where[i - run - 1] == k: run += 1
            group = 0 if run % 5 else sum(all(where[(i + q) % links] == k for q in range(1, e + 1)) for e in range(5))
        c = mix((LINK, LINK_D)[i % 2], MUD, .42 if y < .3 else rnd.uniform(.05, .20)); c = mix(c, RUST, .30) if rnd.random() < .16 else c
        with tie(m, 34 + i % 2): link(m, (X, y, z), (0, ny, nz), (0, dy, dz), c, k % 3 == 0 and not burnt and y > .1 or burnt and z > 2.5, (sd,), group, pitch, .072 if k == 2 or y < .1 else .046, .16 if y < .3 or burnt else .22, not burnt and k in (0, 1) and (k == 0 or z > -1.9))
    for i, z0 in enumerate(BOGIES):
        with tie(m, 28 + i): bogie(m, sd, X, z0, burnt)
        with tie(m, 31):
            for dz in (.42, -.42): wheel(m, X, .334, z0 + dz, sd, burnt and z0 + dz < 1.0)
    with tie(m, 32):
        # 主動輪（前）：13 齒的齒圈兩片、齒根一圈長孔、輪盤、鎖在輪轂上的螺栓
        z, y, _r = SPROCKET; star = []; on = [math.atan2(q - y, p - z) for p, q in pts]; aim = min(on, key=abs) if on else 0.               # 齒對準兩個端接頭中間的空隙
        for i in range(13):
            for da, r in ((0., .316 if links else .352), (.24, .292)) if burnt else ((-.082, .300), (0., .352), (.082, .300)): a = aim + i / 13 * math.tau + da; star.append((z + r * math.cos(a), y + r * math.sin(a)))
        cast(m, *extrude_x(star, X + sd * .160, X + sd * .174), lambda p, n: mix(SHINE, IRON, .4) if math.hypot(p[1] - y, p[2] - z) > .32 else mix(OD_D, MUD, .3), STL, 20)
        cast(m, *spin((X, y, z), 'x', [(sd * -.165, .30), (sd * -.135, .30)], 10), mix(OD_D, MUD, .3), STL, 20)
        slot = []
        for i in range(13):
            a = aim + (i + .5) / 13 * math.tau; c, s = math.cos(a), math.sin(a); slot.append(stud((X + sd * .174, y + .257 * s, z + .257 * c), (sd, 0, 0), .026, .002, 3))
        burnt or merged(m, slot, [VOID] * 13, PLAIN)
        cast(m, *spin((X, y, z), 'x', [(sd * t, r) for t, r in ((-.17, .20), (.160, .20), (.173, .215), (.186, .212), (.186, .175), (.158, .150), (.158, .105), (.225, .085))], 10), lambda p, n: mix(OD_L, MUD, .2) if abs(p[0] - X) > .178 else mix(OD, MUD, .35), PLAIN, 32)
        bolts(m, [((X + sd * .186, y + .194 * math.sin(a), z + .194 * math.cos(a)), (sd, 0, 0)) for a in [i / 9 * math.tau for i in range(0, 9, 2 if burnt else 1)]] + [((X + sd * .212, y + .078 * math.sin(a), z + .078 * math.cos(a)), (sd, 0, 0)) for a in [i / 5 * math.tau for i in range(0 if burnt else 5)]], .018, .018, SHINE, STL, 3)
    with tie(m, 33):
        # 惰輪（後）：整片寬的輪緣、六根輻、圓頂轂
        z, y, _r = IDLER
        cast(m, *spin((X, y, z), 'x', [(sd * t, r) for t, r in ((-.115, .272), (.115, .272), (.115, .226), (.066, .218))], 12), lambda p, n: mix(OD_D, SOOT, .5) if math.hypot(p[1] - y, p[2] - z) < .22 else SHINE if abs(n[0]) < .75 else mix(OD, MUD, .3), STL, 32); ch = []
        for i in range(6):
            a = i / 6 * math.tau; c, s = math.cos(a), math.sin(a); g = lambda r, w, t: (X + sd * t, y + r * s + w * c, z + r * c - w * s); ch.append(([g(.07, -.045, .06), g(.07, .045, .06), g(.232, .03, .07), g(.232, -.03, .07), g(.07, -.03, .115), g(.07, .03, .115), g(.23, .018, .108), g(.23, -.018, .108)], BOX))
        merged(m, ch, [mix(OD, MUD, .25 + .12 * (i % 2)) for i in range(6)], PLAIN)
        cast(m, *spin((X, y, z), 'x', [(sd * .06, .10), (sd * .13, .092), (sd * .165, .05)], 9), mix(OD_L, MUD, .2), PLAIN, 30); bolts(m, [((X + sd * .132, y + .074 * math.sin(a), z + .074 * math.cos(a)), (sd, 0, 0)) for a in [i / 6 * math.tau for i in range(6)]], .014, .014, SHINE)
        drum(m, (sd * .80, y, z), (X + sd * .05, y, z), .06, IRON, STL, 7); solid(m, [(sd * .83 + sd * t, q, z + k) for t in (0, .05) for q, k in ((y - .06, -.03), (y + .06, -.03), (y + .07, .16), (y - .07, .16))], BOX, OD_D, PLAIN)
    return m
# ---- 砲塔 ----

FOOT = [(0, .93), (.36, .915), (.68, .76), (.90, .45), (1.0, .06), (.99, -.30), (.87, -.70), (.70, -1.0), (.50, -1.14), (0, -1.17)]        # 底緣半邊（x, z）
TOP = [(0, .47), (.28, .46), (.50, .37), (.65, .20), (.73, 0), (.74, -.30), (.70, -.66), (.58, -.88), (.42, -1.0), (0, -1.03)]              # 頂緣半邊
BEND = [1.1, 1.15, 1.6, 2.6, 3.6, 4.2, 5., 6., 6.5, 6.5]                                                                                # 各點怎麼由下往上收：正面是直的斜面、側面到肩膀才圓

RISE = [0, 0, 0, 0, 0, 0, .03, .052, .055, .055]                      # 尾艙底面比座圈高：轉過去時從駕駛艙門上面掃過

def shell_at(i, t, sd=1, inset=0.):
    k = min(int(i), 8); f = i - k; q = []
    for j in (k, k + 1): e = max(0., t) ** BEND[j]; a, b_ = FOOT[j], TOP[j]; q.append((a[0] + (b_[0] - a[0]) * e, a[1] + (b_[1] - a[1]) * e))
    x, z = (q[0][c] + (q[1][c] - q[0][c]) * f for c in (0, 1))
    if inset: r = math.hypot(x, z + .1); x *= 1 - inset / r; z = -.1 + (z + .1) * (1 - inset / r)
    return (sd * x, t * ROOF, z)

def tn(i, t, sd=1):
    """砲塔表面的法線"""
    a = V(shell_at(min(i + .15, 9), t, sd)) - V(shell_at(max(i - .15, 0), t, sd)); b = V(shell_at(i, min(t + .04, 1), sd)) - V(shell_at(i, max(t - .04, 0), sd)); n = a.cross(b).normalized(); p = V(shell_at(i, t, sd)) - V((0, .2, -.1))
    return n if n.dot(p) > 0 else -n

def tp(i, t, sd=1, h=0.): return tuple(V(shell_at(i, t, sd)) + tn(i, t, sd) * h)
def front(x, y):
    """正面在 (x, y) 的位置與法線"""
    t = y / ROOF; lo, hi = 0., 4.
    for _ in range(18): mid = (lo + hi) / 2; lo, hi = (mid, hi) if shell_at(mid, t)[0] < abs(x) else (lo, mid)
    sd = 1 if x >= 0 else -1; return shell_at(lo, t, sd), tn(lo, t, sd)

GY, GZ = TRUN[1] - RING[1], TRUN[2]                                                                        # 耳軸的砲塔座標
def arc(r0, r1, a0, a1, k):
    """以耳軸為圓心的圓弧殼斷面 [(z, y)…]，角度從正前方往上算"""
    A = [math.radians(a0 + (a1 - a0) * i / k) for i in range(k + 1)]
    return [(math.cos(a) * r1, math.sin(a) * r1) for a in A] + [(math.cos(a) * r0, math.sin(a) * r0) for a in A[::-1]]

def turret(burnt=False):
    m = Model('sherman_tur'); N = len(FOOT); body = quilt(OD, .09, 2.1)
    ring = lambda t, inset=0., y=None: [(lambda p: (p[0], (p[1] if y is None else y) + (RISE[i] if t < .1 else 0), p[2]))(shell_at(i, t, 1, inset)) for i in range(N)] + [(lambda p: (p[0], (p[1] if y is None else y) + (RISE[i] if t < .1 else 0), p[2]))(shell_at(i, t, -1, inset)) for i in range(N - 2, 0, -1)]
    def tone(p, n):
        q = V((p[0], 0, p[2] + .1)); inside = V(n).dot(q) < -.05 if abs(n[1]) < .8 else (n[1] < 0 and p[1] > .3 or n[1] > 0 and p[1] < .2)
        if inside: return mul(WHITE, .75 if p[1] < .2 else 1.)
        c = body(p, n); c = mix(c, OD_L, .5) if n[1] > .7 else mix(c, OD_W, .35) if p[2] < -.6 else c
        return mix(c, DUST, max(0., .30 - p[1] * 1.6))
    with tie(m, 38):
        # 鑄造的塔身：空心，底下開口對著座圈，頂上挖穿車長艙口，正面挖一個方口裝砲盾
        cavity = tubes([ring(t, .075, y) for t, y in ((.08, .055), (.4, None), (.7, None), (.86, None), (.90, ROOF - .055))])
        cast(m, *tubes([ring(t) for t in ((.015, .4, .7, .9, 1.) if burnt else (.015, .2, .45, .66, .82, .93, 1.))] + [[(x * .55, ROOF + .022, z * .55 - .08) for x, _y, z in ring(1.)]]), tone, PAINT, 40,
             [cavity, spin((0, 0, 0), 'y', [(-.1, .79), (.1, .79)], 22 if burnt else 16), spin((CUPOLA[0], 0, CUPOLA[1]), 'y', [(ROOF - .25, PORT + .055), (ROOF + .3, PORT + .055)], 12), slab(-.455, .455, .02, .555, .42, 1.3)])
        # 分模線（塔身中間繞一圈、頂上前後一道）與底緣的收邊
        for sd in () if burnt else (-1, 1): ridge(m, [(tp(i, .40, sd), tn(i, .40, sd)) for i in ((4.6, 5, 5.5, 6, 6.5, 7, 7.5, 8) if sd < 0 else (2.2, 2.6, 3, 3.5, 4, 4.5, 5, 6.5, 7, 7.5, 8))], .03, .007, OD_L, PLAIN)
        ridge(m, [((x, ROOF + .018, z), (0, 1, 0)) for x, z in ((.12, -.2), (.11, -.5), (.08, -.8), (.06, -.98))], .03, .007, OD_L)
    with tie(m, 39):
        cast(m, *spin((0, 0, 0), 'y', [(-.10, .845), (.012, .845), (.012, .77), (-.10, .77), (-.10, .845)], 16), lambda p, n: SHINE if n[1] < -.5 else IRON, STL, 30)      # 座圈的內環：拿掉砲塔才看得到，下緣磨亮
        bolts(m, [((.807 * math.cos(a), -.10, .807 * math.sin(a)), (0, -1, 0)) for a in [i / 9 * math.tau for i in range(9)]], .022, .014, GUNM)
    shield(m, burnt); cheek(m)
    # 左後的手槍射口：外凸的框、門板、上緣鉸鏈
    i, t = 5.95, .44; p, n = V(tp(i, t)), tn(i, t); up = V((0, 1, 0))
    with tie(m, 41):
        brick(m, tuple(p), n, up, (.33, .035, .36), OD, PAINT, .84, -.012); brick(m, tuple(p - V((0, .012, 0))), n, up, (.235, .054, .235), VOID, PLAIN, 1., -.016); brick(m, tuple(p - V((0, .012, 0))), n, up, (.205, .083, .205), OD_L, PLAIN, .9, -.020)
        s = n.cross(up).normalized(); q = p + V((0, .128, 0)) + n * .045
        bar(m, tuple(q - s * .085), tuple(q + s * .085), .024, OD_L, PLAIN, 7)
        for k in (-.055, .055): brick(m, tuple(p + V((0, .10, 0)) + s * k), n, up, (.035, .07, .09), OD_D, PLAIN, .9)
    # 吊環：前緣正中一個、後面左右各一（低尾艙砲塔裝得低）
    with tie(m, 38):
        arch(m, (-.075, .64, .475), (.075, .64, .475), (0, .8, .6), .021, .12, OD_L, PLAIN, 6, 5)
        for sd in (-1, 1): p, n = V(tp(7.45, .30, sd)), tn(7.45, .30, sd); arch(m, tuple(p - up * .07), tuple(p + up * .07), n, .02, .11, OD_L, PLAIN, 6, 5)
    if not burnt:
        roof(m)
        with tie(m, 44):                                                                              # 左側掛鉤上的備用履帶板
            for k in range(3):
                i = 4.28 + .40 * k; p, n = V(tp(i, .47)), tn(i, .47); e = V(tp(i + .1, .47)) - V(tp(i - .1, .47)); plate(m, p + n * .012, n, e.normalized(), k); hook = V(tp(i, .82)); brick(m, tuple(hook), tn(i, .82), (0, 1, 0), (.05, .06, .05), OD_L, PLAIN, .8)
    else:
        with tie(m, 42): cast(m, *spin((CUPOLA[0], 0, CUPOLA[1]), 'y', [(ROOF - .13, .40), (ROOF - .08, .452), (ROOF + .03, .46), (ROOF + .062, .44), (ROOF + .062, PORT), (ROOF - .09, PORT), (ROOF - .13, .40)], 18), OD, PAINT, 32)
        with tie(m, 43): cast(m, *spin((.03, ROOF, .23), 'y', [(-.02, .15), (.05, .14), (.09, .06)], 10), OD_L, PLAIN, 50)
    inside(m, burnt)
    if not burnt: baggage(m)
    return m

def shield(m, burnt):
    """M34A1 固定在塔身上的那一片：四周一圈法蘭、一字槽螺栓；圓筒面上有同軸機槍、主砲、瞄準鏡三道直槽，槍砲俯仰時在槽裡動，平常被活動防盾遮住"""
    with tie(m, 40):
        frame = [(-.50, .04), (-.25, .035), (0, .035), (.25, .035), (.50, .04), (.51, .20), (.51, .38), (.49, .53), (.40, .585), (.2, .595), (0, .597), (-.2, .595), (-.40, .585), (-.49, .53), (-.51, .38), (-.51, .20)]
        F = [front(x, y) for x, y in frame]; ridge(m, F, .10, .022, OD_L, PLAIN, False, True)
        if not burnt: bolts(m, [(tuple(V(p) + V(n) * .02), n) for i, (p, n) in enumerate(F) if i not in (2, 10)] + [(tuple((V(F[a][0]) + V(F[a + 1][0])) / 2 + V(F[a][1]) * .02), F[a][1]) for a in (0, 1, 2, 3, 9, 10)], .021, .012, IRON, STL, 4)
        prof = [(GZ + z, GY + y) for z, y in arc(.215, .285, -100, 138, 8)]
        slot = lambda x, w, a, b: slab(x - w, x + w, GY + a, GY + b, GZ + .05, 1.4)
        cast(m, *extrude_x(prof, -.475, .475), lambda p, n: mul(WHITE, .6) if (V((0, p[1] - GY, p[2] - GZ)).length < .25) else mix(OD, OD_D, .35), PLAIN, 40, [slot(0, .105, -.155, .235), slot(.29, .032, -.12, .16), slot(-.31, .034, -.10, .20)])
        for sd in (-1, 1): cast(m, *extrude_x([(GZ + z, GY + y) for z, y in arc(.0, .30, -96, 130, 8)[:9]], sd * .468, sd * .492), OD, PLAIN, 40)       # 兩端的頰板

def cheek(m):
    """右頰補鑄的裝甲：射手那一側內壁削薄了，外面補一塊，四周是焊道"""
    I0, I1, T0, T1 = 1.95, 4.25, .13, .80
    with tie(m, 44):
        A = [I0 + (I1 - I0) * k / 5 for k in range(6)]; T = [T0, (T0 * 2 + T1) / 3, (T0 + T1 * 2) / 3, T1]; vs = []
        for h, e in ((-.02, 0), (.034, 1)):
            for i in A:
                for t in T:
                    j = min(max(i, A[0] + .07 * e), A[-1] - .07 * e); u = min(max(t, T0 + .035 * e), T1 - .035 * e); vs.append(tp(j, u, -1, h))
        nT = len(T); I = lambda k, a, b_: k * 6 * nT + a * nT + b_
        fs = [[I(k, a, b_), I(k, a + 1, b_), I(k, a + 1, b_ + 1), I(k, a, b_ + 1)] for k in (0, 1) for a in range(5) for b_ in range(nT - 1)]
        rim = [(a, 0) for a in range(5)] + [(5, b_) for b_ in range(nT - 1)] + [(a, nT - 1) for a in range(5, 0, -1)] + [(0, b_) for b_ in range(nT - 1, 0, -1)]
        fs += [[I(0, *a), I(0, *b_), I(1, *b_), I(1, *a)] for a, b_ in zip(rim, rim[1:] + rim[:1])]
        cast(m, vs, fs, quilt(OD_W, .08, 3.), PAINT, 50)
        path = [(A[0] + (A[-1] - A[0]) * k / 7, T0) for k in range(7)] + [(A[-1], T0 + (T1 - T0) * k / 4) for k in range(4)] + [(A[-1] + (A[0] - A[-1]) * k / 7, T1) for k in range(7)] + [(A[0], T1 + (T0 - T1) * k / 4) for k in range(4)]
        ridge(m, [(tp(i, t, -1), tn(i, t, -1)) for i, t in path], .04, .017, bead(OD_L), PLAIN, True, True)

def peri(m, x, z, yaw=0., guard=True, y=ROOF + .01):
    """旋轉潛望鏡：圓座、方頭、斜的玻璃、上面的護框"""
    e = Model('e'); cast(e, *spin((0, 0, 0), 'y', [(-.02, .115), (.022, .115), (.034, .10)], 9), OD_D, PLAIN, 30); block(e, (.15, .055, .075), (0, .058, 0), OD_L, PLAIN, taper=.88); block(e, (.118, .032, .012), (0, .062, .036), GLASS, PLAIN)
    if guard:
        for s in (-1, 1): rope(e, [(s * .09, .015, .10), (s * .09, .10, .07), (s * .09, .105, -.05), (s * .09, .015, -.09)], .008, IRON, STL, 4)
        bar(e, (-.09, .10, .07), (.09, .10, .07), .008, IRON, STL, 4)
    graft(m, e, Matrix.Rotation(yaw, 3, 'Y'), (x, y, z))

def roof(m):
    cx, cz = CUPOLA; up = (0, 1, 0)
    with tie(m, 42):
        # 車長艙門的鑄造座環：往右鼓出塔身外面；中間是挖穿的艙口
        cast(m, *spin((cx, 0, cz), 'y', [(ROOF - .13, .40), (ROOF - .08, .452), (ROOF + .03, .46), (ROOF + .062, .44), (ROOF + .062, PORT), (ROOF - .09, PORT), (ROOF - .13, .40)], 18), lambda p, n: mul(WHITE, .9) if math.hypot(p[0] - cx, p[2] - cz) < PORT + .01 and abs(n[1]) < .7 else mix(OD, OD_L, .4), PAINT, 32)
        ridge(m, [((cx + .468 * math.cos(a), ROOF + .012, cz + .468 * math.sin(a)), (math.cos(a) * .7, .7, math.sin(a) * .7)) for a in [math.radians(-75 + 150 * i / 7) for i in range(8)]], .035, .014, bead(OD), PLAIN)
    with tie(m, 43):
        # 通風罩：矮座、圓頂、周圍一圈擋片
        cast(m, *spin((.05, ROOF, .22), 'y', [(.0, .175), (.03, .17), (.03, .15), (.012, .148)], 11), OD_D, PLAIN, 30); cast(m, *spin((.05, ROOF, .22), 'y', [(.01, .125), (.05, .135), (.085, .07)], 11), OD_L, PLAIN, 50)
        bolts(m, [((.05 + .085 * math.cos(a), ROOF + .076, .22 + .085 * math.sin(a)), (math.cos(a) * .35, 1, math.sin(a) * .35)) for a in (0, 1.57, 3.14, 4.71)], .014, .01, IRON)
    with tie(m, 45):
        peri(m, -.50, .28, .12, True, ROOF - .005); block(m, (.23, .012, .20), (-.50, ROOF + .004, .285), OD_L, PLAIN)          # 射手的潛望瞄準鏡
        for s in (-1, 1): block(m, (.018, .07, .17), (-.50 + s * .115, ROOF + .035, .29), OD, PLAIN)
        peri(m, .44, .12, -.1)                                                                                        # 裝填手的
    with tie(m, 46):
        # 探照燈：插座、叉架、燈筒、玻璃
        x, z = .24, .36; bar(m, (x, ROOF - .02, z), (x, ROOF + .10, z), .022, IRON, STL, 6); block(m, (.15, .02, .035), (x, ROOF + .11, z), OD_D, PLAIN)
        for s in (-1, 1): block(m, (.014, .11, .03), (x + s * .07, ROOF + .16, z), OD_D, PLAIN)
        cast(m, *spin((x, ROOF + .19, z - .06), 'z', [(0, .03), (.05, .062), (.12, .064), (.108, .052)], 9), lambda p, n: LENS if p[2] > z + .03 and math.hypot(p[0] - x, p[1] - ROOF - .19) < .057 else OD, PLAIN, 35)
        # 尾艙頂的天線座（大筒加橡皮座）與鞭狀天線，前面是 .50 機槍的行軍卡座
        x, z = .50, -.80; cast(m, *spin((x, ROOF - .10, z), 'y', [(.02, .105), (.155, .095), (.155, .075), (.13, .07)], 9), OD_L, PLAIN, 30); cast(m, *spin((x, ROOF + .02, z), 'y', [(.02, .055), (.05, .055), (.06, .035), (.09, .042), (.10, .026), (.15, .014)], 6), RUBBER, PLAIN, 60)
        rope(m, [(x, ROOF + .15, z), (x + .01, ROOF + .8, z - .02), (x + .03, ROOF + 1.55, z - .10)], .013, GUNM, STL, 4); drum(m, (x + .009, ROOF + .78, z - .02), (x + .011, ROOF + .84, z - .021), .02, BRASS, STL, 5)
        x, z = -.05, -.62; block(m, (.10, .03, .12), (x, ROOF + .02, z), OD_D, PLAIN); bar(m, (x, ROOF + .02, z), (x, ROOF + .13, z), .018, IRON, STL, 5)
        block(m, (.085, .018, .034), (x, ROOF + .128, z), IRON, STL)
        for s in (-1, 1): block(m, (.018, .08, .03), (x + s * .035, ROOF + .165, z), IRON, STL, rot=(0, 0, s * .3))
        bolts(m, [((x + a, ROOF + .034, z + b), up) for a in (-.035, .035) for b in (-.045, .045)], .011, .01, IRON)
        # 車長的對空瞄準葉片
        block(m, (.012, .15, .05), (-.24, ROOF + .09, .40), OD_D, PLAIN, taper=.6); block(m, (.07, .014, .07), (-.24, ROOF + .012, .40), OD_L, PLAIN)

def inside(m, burnt):
    """從艙口、座圈往裡看得到的東西：車長座椅、無線電、彈架、方向機。人站的位置寫在檔頭"""
    cx, cz = CUPOLA; dim = (lambda c: mul(c, .85))
    with tie(m, 47):
        cast(m, *spin((cx, -.37, cz), 'y', [(0, .15), (.02, .175), (.05, .16)], 10), LEATHER, CLOTH, 40); block(m, (.06, .06, .34), (cx - .10, -.36, cz), IRON, STL)                # 折疊座椅：也是站著時的踏腳
        for z in (-.13, .13): rope(m, [(cx - .11, -.35, cz + z), (cx - .24, -.30, cz + z), (cx - .26, -.02, cz + z)], .016, IRON, STL, 5)
        block(m, (.05, .24, .26), (cx - .20, -.08, cz - .02), LEATHER, CLOTH)                                                              # 靠背
        block(m, (.30, .05, .28), (-.36, -.42, .30), LEATHER, CLOTH); rope(m, [(-.36, -.42, .30), (-.60, -.36, .30), (-.71, .0, .30)], .02, IRON, STL, 5)      # 射手座椅
        # 尾艙的 SCR-508 無線電：機箱、三個抽屜、旋鈕、錶
        block(m, (.62, .26, .22), (.04, .225, -.93), dim(OD_D), PLAIN)
        for i, x in enumerate((-.17, .04, .25)): block(m, (.19, .22, .02), (x, .215, -.815), dim((OD, OD_G, OD)[i]), PLAIN)
        bolts(m, [((x + a, y, -.806), (0, 0, 1)) for x in (-.17, .04, .25) for a, y in ((-.05, .16), (.04, .16), (-.02, .27))], .019, .016, SHINE, STL, 6)
        # 左壁的待發彈架：黃銅藥筒、上漆的彈頭
        for k in range(3 if not burnt else 2):
            x, z = .60 - .035 * k, .12 - .105 * k; drum(m, (x, .06, z), (x, .34, z), .042, BRASS, STL, 7); cast(m, *spin((x, .34, z), 'y', [(0, .038), (.05, .037), (.13, .008)], 7), OD_D, PLAIN, 60)
        block(m, (.26, .025, .46), (.61, .055, -.04), OD_D, PLAIN); block(m, (.14, .02, .46), (.57, .26, -.04), IRON, STL)
        # 右前的方向機與手輪
        drum(m, (-.60, .0, .36), (-.60, .22, .36), .07, OD_D, PLAIN, 8); cast(m, *lathe((-.47, .10, .36), (-.44, .10, .36), [(0, .085), (.02, .070), (.0, .066), (0, .085)], 7), SHINE, STL, 40); bar(m, (-.56, .10, .36), (-.445, .10, .36), .012, SHINE, STL, 5); block(m, (.010, .145, .018), (-.455, .10, .36), IRON, STL)

def baggage(m):
    """尾艙後面掛的東西：托架、帆布、鋪蓋、兩個背包、水壺帶、.50 彈藥箱；都壓在前進氣筒的帽簷底下"""
    with tie(m, 48):
        for x in (-.44, .44):
            rope(m, [(x, .10, -1.10), (x, .10, -1.40), (x, .30, -1.42)], .016, IRON, STL, 5); block(m, (.06, .10, .03), (x, .12, -1.135), OD_L, PLAIN)
        bar(m, (-.50, .10, -1.40), (.50, .10, -1.40), .014, IRON, STL, 5); bar(m, (-.50, .29, -1.42), (.50, .29, -1.42), .012, IRON, STL, 5)
        for s in (-1, 1): arch(m, (s * .20 - .05, .52, -1.115), (s * .20 + .05, .52, -1.115), (0, .1, -1), .011, .06, IRON, STL, 4, 5)
    with tie(m, 49): roll(m, (-.55, .215, -1.265), (.50, .205, -1.265), .105, CANVAS, 8, (.16, .84))
    with tie(m, 50): roll(m, (-.30, .405, -1.235), (.30, .41, -1.235), .085, KHAKI, 7, (.5,))
    with tie(m, 51):                                                                                 # 右後側壁掛的帆布袋與背帶
        i, t = 5.75, .36; p, n = V(tp(i, t, -1)), tn(i, t, -1); brick(m, tuple(p - V((0, .04, 0))), n, (0, 1, 0), (.34, .11, .25), mul(KHAKI, .92), CLOTH, .86); brick(m, tuple(p + V((0, .07, 0)) + n * .06), n, (0, 1, 0), (.35, .06, .13), mul(KHAKI, 1.1), CLOTH, .9); brick(m, tuple(p + n * .10 + V((0, .03, 0))), n, (0, 1, 0), (.035, .025, .10), LEATHER, CLOTH)
        ridge(m, [(tp(i - .15, u, -1), tn(i - .15, u, -1)) for u in (.42, .62, .84)], .035, .012, STRAP, CLOTH, False); ridge(m, [(tp(i + .15, u, -1), tn(i + .15, u, -1)) for u in (.42, .62, .84)], .035, .012, STRAP, CLOTH, False)
    pack(m, (.66, .09, -1.16), -.42 + math.pi, KHAKI, .9); pack(m, (-.67, .095, -1.15), .42 + math.pi, mul(KHAKI, .86), .85)
    with tie(m, 49):
        block(m, (.16, .18, .30), (.0, .60, -1.24), OD_G, PLAIN, rot=(.05, 1.5, 0)); block(m, (.17, .02, .31), (.0, .70, -1.24), OD_L, PLAIN, rot=(.05, 1.5, 0)); grip(m, (-.05, .71, -1.24), (.05, .71, -1.24), (0, 1, 0), .008, .03)
        rope(m, [(-.42, .50, -1.10), (-.44, .30, -1.20), (-.42, .16, -1.22)], .012, STRAP, CLOTH, 4); cast(m, *spin((-.42, .10, -1.40), 'y', [(-.02, .055), (.12, .072), (.17, .025), (.20, .025)], 7), mul(KHAKI, .8), CLOTH, 40)

# ---- 主砲 ----

def gun():
    """M3 主砲與 M34A1 活動防盾。防盾是以耳軸為圓心的圓弧殼，俯仰時外形不變、不會露縫；左邊同軸機槍、右邊瞄準鏡，左右不一樣"""
    m = Model('sherman_gun'); paint = quilt(OD, .10, 3.)
    with tie(m, 52):
        rs = []
        for x, k, a0, a1 in ((-.515, .90, -26, 44), (-.485, .99, -30, 54), (-.44, 1., -32, 58), (-.2, 1., -32, 60), (.2, 1., -32, 60), (.44, 1., -32, 58), (.485, .99, -30, 54), (.515, .90, -26, 44)): rs.append([(x, y * (k if math.hypot(z, y) > .33 else 1), z * (k if math.hypot(z, y) > .33 else 1)) for z, y in arc(.300, .350, a0, a1, 7)])
        cast(m, *tubes(rs), lambda p, n: mix(paint(p, n), OD_L if n[1] > .4 else OD_D, .45 if abs(n[1]) > .4 else 0), PAINT, 44)
        for s in (-1, 1): ridge(m, [((s * .445, .356 * math.sin(a), .356 * math.cos(a)), (0, math.sin(a), math.cos(a))) for a in [math.radians(-29 + 81 * i / 6) for i in range(7)]], .03, .01, OD_L)      # 鑄造邊緣
        # 中間的方鼻與兩側的固定螺栓、鑄造編號
        cast(m, *tubes([[(x * w, y * h + .005, z) for x, y in ((-1, -.55), (-.8, -.78), (.8, -.78), (1, -.55), (1, .72), (.8, 1), (-.8, 1), (-1, .72))] for z, w, h in ((.20, .185, .205), (.36, .175, .19), (.445, .150, .155), (.460, .125, .13))]), lambda p, n: mix(OD_L, OD, .5 if n[2] > .7 else 0), PLAIN, 32)
        bolts(m, [((s * .178, y, .375), (s, 0, .15)) for s in (-1, 1) for y in (-.07, .10)] + [((s * .24, y, math.sqrt(.350 ** 2 - y * y)), (0, y, .33)) for s in (-1, 1) for y in (-.13, .16)], .023, .014, IRON, STL, 6)
        merged(m, [slab(.215 + .022 * i, .230 + .022 * i, .045 - .03 * (i % 2), .075, .33, .352) for i in range(4)], [OD_L] * 4, PLAIN)
        # 瞄準鏡孔：遮簷、鏡筒
        block(m, (.10, .10, .04), (-.31, .05, .345), OD_L, PLAIN); block(m, (.055, .055, .012), (-.31, .05, .368), VOID, PLAIN); block(m, (.12, .016, .07), (-.31, .108, .355), OD_D, PLAIN)
        cast(m, *spin((.29, .02, .30), 'z', [(0, .062), (.075, .058), (.085, .035)], 9), OD_L, PLAIN, 30)
    with tie(m, 53):
        # 砲管：根部套筒、一段一段收細，砲口往內凹
        cast(m, *spin((0, 0, 0), 'z', [(.42, .105), (.50, .103), (.515, .092), (.70, .089)], 12), OD_D, PLAIN, 30)
        cast(m, *spin((0, 0, 0), 'z', [(.66, .083), (1.05, .076), (1.055, .073), (MUZZLE - .10, .061), (MUZZLE - .095, .066), (MUZZLE - .01, .066), (MUZZLE, .060), (MUZZLE, .041), (MUZZLE - .26, .038)], 11), lambda p, n: VOID if math.hypot(p[0], p[1]) < .045 and abs(n[2]) < .7 else mix(IRON, SHINE, .5) if p[2] > MUZZLE - .02 else mix(GUNM, OD, .55), STL, 35)
        ridge(m, [((.0, .078, 1.02), (0, 1, 0)), ((0, .070, 1.55), (0, 1, 0))], .012, .003, OD_L)
        # 同軸 .30 機槍：散熱套筒的孔、槍口
        bar(m, (.29, .02, .36), (.29, .02, .60), .025, GUNM, STL, 8); bar(m, (.29, .02, .60), (.29, .02, .645), .014, SHINE, STL, 6)
        merged(m, [stud((.29 + .024 * math.cos(a), .02 + .024 * math.sin(a), .41 + .045 * j), (math.cos(a), math.sin(a), 0), .009, .002, 4) for j in range(4) for a in ((.4, 1.6, 2.8) if j % 2 else (1., 2.2, 3.4))], [VOID] * 12, PLAIN)
    with tie(m, 52):
        # 塔內：搖架、砲尾環、橫楔砲閂、護欄、同軸機槍的機匣與彈箱（砲盾打掉、艙門打開時看得到）
        drum(m, (0, 0, -.34), (0, 0, .24), .095, IRON, STL, 10); block(m, (.24, .26, .24), (0, 0, -.44), GUNM, STL); block(m, (.10, .20, .25), (0, 0, -.445), SHINE, STL); block(m, (.05, .05, .16), (-.14, .06, -.42), SHINE, STL)
        for s in (-1, 1): drum(m, (s * .11, -.12, -.36), (s * .11, -.12, .18), .035, OD_D, PLAIN, 6); block(m, (.012, .20, .36), (s * .17, -.02, -.60), WHITE, PLAIN)
        block(m, (.35, .16, .012), (0, -.04, -.78), WHITE, PLAIN); block(m, (.08, .13, .34), (.29, .01, -.06), GUNM, STL); block(m, (.10, .14, .20), (.375, -.02, -.08), OD_G, PLAIN); bar(m, (.29, .02, .10), (.29, .02, .33), .022, GUNM, STL, 5)
    return m

# ---- .50 機槍 ----

def machinegun():
    """.50 M2 重管機槍：全長 1.654、槍管 1.143 公尺。槍架插在艙門座環前面的托座上"""
    m = Model('sherman_mg'); x, z = CUPOLA[0], CUPOLA[1] + .53; y = ROOF + .44; a = (0, 0, 1)
    with tie(m, 54):
        block(m, (.16, .03, .15), (x, ROOF + .022, z), OD_L, PLAIN); bolts(m, [((x + u, ROOF + .036, z + v), (0, 1, 0)) for u in (-.055, .055) for v in (-.05, .05)], .013, .012, IRON)
        cast(m, *spin((x, ROOF + .03, z), 'y', [(0, .05), (.12, .046), (.125, .055), (.16, .055), (.165, .034), (.30, .030)], 9), lambda p, n: OD if p[1] < ROOF + .2 else IRON, STL, 32)
        rope(m, [(x + .05, ROOF + .175, z), (x + .11, ROOF + .175, z + .02)], .009, SHINE, STL, 4); block(m, (.012, .05, .02), (x + .115, ROOF + .165, z + .022), SHINE, STL)            # 夾緊把手
        for s in (-1, 1): block(m, (.016, .13, .20), (x + s * .052, y - .055, z + .02), OD_D, PLAIN)                                 # 槍架的兩片側板
        block(m, (.10, .02, .20), (x, y - .115, z + .02), OD_D, PLAIN); drum(m, (x - .07, y - .03, z + .08), (x + .07, y - .03, z + .08), .015, SHINE, STL, 6)
    with tie(m, 55):
        # 機匣：下半、上蓋、進彈口、拉柄、準星照門
        block(m, (.075, .115, .54), (x, y + .025, z - .03), GUNM, STL); block(m, (.082, .035, .30), (x, y + .095, z + .06), mul(GUNM, 1.3), STL, taper=.86); block(m, (.086, .012, .07), (x, y + .085, z - .12), GUNM, STL)
        block(m, (.10, .05, .12), (x, y + .055, z + .10), mul(GUNM, .8), STL); block(m, (.010, .05, .05), (x, y + .13, z - .05), IRON, STL); block(m, (.04, .014, .10), (x, y + .115, z - .03), IRON, STL)
        bar(m, (x - .04, y + .03, z + .02), (x - .095, y + .03, z + .02), .010, SHINE, STL, 5); block(m, (.008, .025, .30), (x - .041, y + .03, z - .02), mul(GUNM, .6), PLAIN)
        # 槍管座：散熱孔兩排；槍管一段一段收；槍口；提把
        cast(m, *spin((x, y + .045, z + .24), 'z', [(0, .042), (.03, .042), (.04, .034), (.30, .033)], 9), GUNM, STL, 32)
        merged(m, [stud((x + .034 * math.cos(q), y + .045 + .034 * math.sin(q), z + .31 + .055 * j), (math.cos(q), math.sin(q), 0), .013, .002, 5) for j in range(4) for q in ((.0, 1.05, 2.1, 3.14, -.9, -2.2) if j % 2 else (.5, 1.57, 2.6, -.4, -2.7))], [VOID] * 22, PLAIN)
        cast(m, *spin((x, y + .045, z + .54), 'z', [(0, .024), (.765, .019), (.768, .023), (.80, .023), (.80, .009), (.74, .008)], 7), lambda p, n: VOID if math.hypot(p[0] - x, p[1] - y - .045) < .012 else mix(GUNM, IRON, .25), STL, 35)
        block(m, (.008, .035, .02), (x, y + .085, z + .52), IRON, STL); rope(m, [(x, y + .07, z + .60), (x + .06, y + .085, z + .62), (x + .06, y + .085, z + .74), (x + .02, y + .07, z + .74)], .008, IRON, STL, 4); cast(m, *lathe((x + .06, y + .085, z + .63), (x + .06, y + .085, z + .73), [(0, .016), (.1, .016)], 6), WOOD, WD)
        # 背板與兩支直握把、扳機
        block(m, (.08, .13, .025), (x, y + .02, z - .31), IRON, STL); block(m, (.03, .06, .02), (x, y + .03, z - .335), SHINE, STL)
        for s in (-1, 1):
            block(m, (.02, .018, .10), (x + s * .055, y + .085, z - .345), IRON, STL); block(m, (.02, .018, .10), (x + s * .055, y - .045, z - .345), IRON, STL); cast(m, *lathe((x + s * .055, y - .05, z - .385), (x + s * .055, y + .09, z - .385), [(0, .016), (.07, .021), (.14, .016)], 6), ASHW, WD, 40)
    with tie(m, 56):
        # 左側的彈藥箱與彈鏈：從箱口拱上去、繞進進彈口
        bx = x + .165; block(m, (.13, .19, .29), (bx, y - .035, z + .06), OD_G, PLAIN); block(m, (.14, .02, .30), (bx, y - .13, z + .06), OD_D, PLAIN); block(m, (.135, .05, .012), (bx, y - .02, z + .208), OD_L, PLAIN); block(m, (.012, .13, .04), (bx + .067, y - .03, z + .06), OD_L, PLAIN)
        block(m, (.05, .02, .14), (x + .075, y - .10, z + .06), IRON, STL); block(m, (.06, .012, .10), (bx + .035, y + .066, z + .06), OD_L, PLAIN, rot=(0, 0, .5))
        pts = [(bx - .005, y + .045), (bx - .012, y + .085), (bx - .035, y + .108), (bx - .062, y + .105), (bx - .088, y + .088), (bx - .108, y + .070)]
        for i, (px, py) in enumerate(pts): cast(m, *spin((px, py, z + .02), 'z', [(0, .013), (.085, .013), (.09, .009), (.135, .003)], 5), lambda p, n: BRASS if p[2] < z + .108 else mul(BURNT, 1.2), STL, 40)
    return m

# ---- 車長艙門：關著與打開兩個檔，原點相同 ----

HINGE = .355                                  # 蓋子的轉軸離艙門中心多遠（左右）
def leaf(sd):
    """一片半圓蓋：轉軸在原點、往 -sd 方向平躺；開起來就繞轉軸轉"""
    m = Model('e'); r = .345; k = 9; o = -sd * HINGE
    arcs = [(sd * r * math.sin(a), r * math.cos(a)) for a in [i / k * math.pi for i in range(k + 1)]]
    pts = [(x + o + sd * .004, z) for x, z in arcs]
    cast(m, *tubes([[(x, y, z) for x, z in pts] for y in (0., .034)]), lambda p, n: mix(OD_L, OD, .3 if sd > 0 else 0) if n[1] > -.5 else mix(OD_D, OD, .5), PAINT, 30)
    ridge(m, [((o + sd * .018, .034, -.33), (0, 1, 0)), ((o + sd * .018, .034, .33), (0, 1, 0))], .028, .009, OD_D, PLAIN, False)                         # 對縫的壓條
    grip(m, (o + sd * .10, .034, -.20), (o + sd * .10, .034, -.08), (0, 1, 0), .009, .045, SHINE)
    block(m, (.20, .03, .34), (o + sd * .16, -.012, 0), LEATHER, CLOTH, taper=1.05)                                                                       # 內側的頭墊
    grip(m, (o + sd * .06, -.02, .10), (o + sd * .06, -.02, .22), (0, -1, 0), .009, .04, IRON)
    # 鉸鏈：平衡彈簧筒（一圈一圈）、兩端的耳座
    cast(m, *lathe((0, .040, -.13), (0, .040, .13), [(0, .026), (.03, .026)] + [(.045 + .034 * i, .029 if i % 2 else .020) for i in range(6)] + [(.23, .026), (.26, .026)], 5), IRON, STL, 60)
    for z in (-.10, .10): block(m, (.10, .016, .045), (-sd * .045, .040, z), OD_D, PLAIN)
    block(m, (.05, .035, .05), (o + sd * .20, .045, .20), IRON, STL, taper=.7)                                                                           # 鎖扣
    bolts(m, [((o + sd * u, .034, v), (0, 1, 0)) for u, v in ((.06, .27), (.06, -.27), (.25, .18), (.25, -.18))], .012, .008, IRON)
    if sd < 0:                                                                                                                                         # 右邊那片裝車長的潛望鏡
        peri(m, o + sd * .175, .02, .3, True, .034)
    return m

def hatch(name, tilt):
    """轉環加兩片對開的半圓蓋；tilt＝蓋子翻開幾度（關著是 0，史實上打開會翻過垂直、往外倒）"""
    m = Model(name); cx, cz = CUPOLA; y = ROOF + .062
    with tie(m, 57): cast(m, *spin((cx, y, cz), 'y', [(0, PORT + .012), (0, .425), (.022, .42), (.030, .405), (.030, .352), (.016, .35), (.016, PORT + .012), (0, PORT + .012)], 18), lambda p, n: SHINE if math.hypot(p[0] - cx, p[2] - cz) < PORT + .03 and n[1] > .5 else OD, PLAIN, 30)
    for sd in (-1, 1):
        with tie(m, 58 + (sd > 0)):
            graft(m, leaf(sd), Matrix.Rotation(math.radians(-sd * tilt), 3, 'Z'), (cx + sd * HINGE, y + (.018 if not tilt else .020), cz))
            for z in (-.165, .165): block(m, (.06, .055, .03), (cx + sd * (HINGE + .022), y + .040, cz + z), OD_D, PLAIN, taper=.75)
            if tilt: block(m, (.05, .06, .05), (cx + sd * .385, y + .035, cz + .20), IRON, STL)
    with tie(m, 57):
        for a in (.9, 2.2, 4.1, 5.4): block(m, (.05, .03, .05), (cx + .43 * math.cos(a), y + .012, cz + .43 * math.sin(a)), OD_L, PLAIN, rot=(0, -a, 0))      # 轉環的壓塊
    return m

# ---- 深涉水進排氣筒 ----

def trunk():
    """兩支寬扁的薄鐵皮方筒：前面那支底下有轉接箱、罩在進氣口上，後面那支從車尾排氣口外往上，頂端都往車頭彎成帽簷。
    鐵皮一片片搭接，四周包角鋼、鉚釘；接縫貼防水膠布、底下糊一圈黑色的防水膏；後面用鋼索拉住，頭上有快拆的插銷環"""
    m = Model('sherman_trunk'); w = .69; T = .014
    for k, (z0, z1, y0, y1, low) in enumerate(((-2.06, -1.60, 1.99, 3.24, 1.99), (-3.27, -2.81, 1.02, 3.17, 1.66))):
        ids = (60, 61) if k == 0 else (62, 63); f = lambda z, y: (z0 + z, y1 + y); d = z1 - z0; yb = y1 - .62                       # 筒身與帽簷的接縫
        hood = [f(0, -.62), f(0, -.40), f(.035, -.21), f(.13, -.065), f(.28, 0), f(.50, -.005), f(.68, -.06), f(.84, -.18)]; lip = [f(.80, -.25), f(d + .03, -.50), f(d, -.62)]
        ym = y0 + (yb - y0) * (.42 if k == 0 else .52); inner = lambda c: (lambda p, n: mul(c, .28))
        def sheet(pr, x0, x1, c, i, face):
            """一片鐵皮：外面上漆、裡面是暗的。face＝朝外的方向"""
            with tie(m, i): q = quilt(c, .16, 2.4); cast(m, *extrude_x(pr, x0, x1), lambda p, n: mul(mix(q(p, n), OD_L, .35 if n[1] > .6 else 0), 1.) if V(n).dot(V(face(p))) > -.2 else mul(c, .22), PLAIN, 40)
        for a, b_, c, i in ((y0, ym, OD_G, ids[0]), (ym, yb, OD, ids[1])):                                                       # 筒身下半、上半：兩種深淺
            sheet([(z0, a), (z0 + T, a), (z0 + T, b_), (z0, b_)], -w, w, c, i, lambda p: (0, 0, -1))
            u = max(a, low)
            if u < b_: sheet([(z1 - T, u), (z1, u), (z1, b_), (z1 - T, b_)], -w, w, mix(c, OD_W, .5), i, lambda p: (0, 0, 1))
            for sd in (-1, 1): sheet([(z0 + .003, a), (z1 - .003, a), (z1 - .003, b_), (z0 + .003, b_)], *sorted((sd * (w - T), sd * w)), mix(c, OD_W, .25), i, lambda p, sd=sd: (sd, 0, 0))
        q = [(z, y) for z, y in hood]; back = q + [(z * .985 + (z0 + d / 2) * .015 + (.004 if j > 5 else .010), y - .015 if j > 1 else y) for j, (z, y) in list(enumerate(q))[::-1]]
        sheet(back, T - w, w - T, OD_W, ids[0], lambda p, z0=z0, y1=y1: (0, p[1] - y1 + .42, p[2] - z0 - .42))                                    # 帽簷：背面往前彎過頂
        for sd in (-1, 1): sheet(hood + lip, *sorted((sd * (w - T), sd * (w + .004))), OD_G, ids[0], lambda p, sd=sd: (sd, 0, 0))
        with tie(m, ids[1]):
            # 開口的捲邊、裡面兩片撐板、往下看是黑的
            ridge(m, [((x, f(.84, -.185)[1], f(.84, 0)[0]), (0, -.4, 1)) for x in (-w, w)], .035, .02, SHINE, STL, False); ridge(m, [((x, yb + .10, z1 + .015), (0, .6, 1)) for x in (-w, w)], .03, .02, OD_L, PLAIN, False)
            cast(m, *extrude_x([(z1 - T, yb), (z1, yb), (z1 + .03, yb + .12), (z1 + .016, yb + .12)], T - w, w - T), lambda p, n: OD if n[2] > 0 else mul(OD, .25), PLAIN)
            for x in (-.23, .23): cast(m, *extrude_x([(z0 + .08, yb), (z1 - .03, yb), (z1 + .20, yb + .34), (z0 + .30, yb + .50), (z0 + .05, yb + .25)], x - .006, x + .006), mul(OD_D, .45), PLAIN)
            block(m, (2 * w - .04, .01, d - .04), (0, y0 + .30, (z0 + z1) / 2), VOID, PLAIN)
            # 帽簷側面（照 LCT 上那張彩色照）：前半另一片鐵皮搭在後半上、一排鉚釘，開口邊包角鋼，接縫下段補一塊防水膠布
            for s in (-1, 1):
                g = lambda z, y, h: (s * (w + h), y1 + y, z0 + z); lap = [(.36, -.006), (.50, -.010), (.68, -.065), (.835, -.185), (.795, -.25), (.485, -.50), (.42, -.597), (.31, -.597)]
                solid(m, *tubes([[g(z, y, h) for z, y in lap] for h in (.001, .012)]), mix(OD_G, OD_W, .75) if (s > 0) == (k > 0) else mix(OD_G, OD_L, .45), PLAIN)
                ridge(m, [(g(.815, -.225, .012), (s, 0, 0)), (g(.492, -.485, .012), (s, 0, 0))], .045, .014, mul(OD_L, 1.1), PLAIN, False)
                merged(m, [stud(g(.385 - .05 * (.1 + i * .17) / .6, -(.1 + i * .17), .012), (s, 0, 0), .015, .010, 3) for i in range(3)], [mix(IRON, SHINE, .5)] * 3, STL)
            for s in (-1, 1): ridge(m, [((s * (w + .004), y, z), (s, 0, 0)) for z, y in hood[1:]], .04, .016, OD_L, PLAIN)
        for z, y, u, h, base, c in ((.115, -.135, .020, .36, .004, OD_D), (.215, -.075, .028, .30, .004, mix(OD_L, WHITE, .22)), (.57, -.075, .026, .27, .012, mix(OD_D, OD_G, .3)), (.70, -.13, .018, .17, .012, OD_D)):
            with tie(m, ids[base > .01]):                                                                      # 海水流下來的痕跡：細長的水滴形，一道乾了泛白、其他是溼的；編號跟著底下那片，不描邊
                for s in (-1, 1): g = lambda dz, dy, e: (s * (w + base + e), y1 + y + dy, z0 + z + dz); solid(m, [g(-u, 0, -.002), g(u, 0, -.002), g(u * .2, -h, -.002), g(0, -.05, .005)], [[0, 1, 2], [0, 1, 3], [1, 2, 3], [2, 0, 3]], c, PLAIN)
        with tie(m, ids[1]):
            for s in (-1, 1): solid(m, *tubes([[(s * (w + h), y1 + y, z0 + z) for z, y in ((.300, -.40), (.375, -.415), (.360, -.585), (.285, -.57))] for h in (.004, .017)]), mix(KHAKI, OD, .25), CLOTH)
        with tie(m, ids[0]):                                                                                   # 上半片的直肋：編號跟著下半片才描得出邊
            for x in (-.46, 0, .46): ridge(m, [((x, ym + .06, z0 - .001), (0, 0, -1)), ((x, yb - .06, z0 - .001), (0, 0, -1))], .075, .026, OD_L, PLAIN, False)
            for x in (-.40, .12): ridge(m, [((x, ym + .06, z1 + .001), (0, 0, 1)), ((x, yb - .06, z1 + .001), (0, 0, 1))], .075, .026, OD_L, PLAIN, False)
        with tie(m, ids[1]):
            # 角鋼框三道、直角鋼、鉚釘
            for y, h in ((y0 + .03, .05), (ym, .045), (yb, .045)):
                block(m, (2 * w + .05, h, .022), (0, y, z0 - .006), OD_L, PLAIN)
                if y > low: block(m, (2 * w + .05, h, .022), (0, y, z1 + .006), OD_L, PLAIN)
                for s in (-1, 1): block(m, (.022, h, d + .01), (s * (w + .008), y, (z0 + z1) / 2), OD_L, PLAIN)
            for s in (-1, 1):
                for z in (z0 + .012, z1 - .012): block(m, (.02, yb - max(y0, low if z > z0 + .1 else y0), .045), (s * (w + .004), (yb + max(y0, low if z > z0 + .1 else y0)) / 2, z + (.0075 if z < z0 + .1 else -.0075)), mix(OD, OD_L, .5), PLAIN)
            rows = [((-w + .07 + i * (2 * w - .14) / 7, y, z0 - .016), (0, 0, -1)) for i in range(8) for y in (ym, yb) if k] + [((-w + .07 + i * (2 * w - .14) / 7, yb, z1 + .016), (0, 0, 1)) for i in range(8) if not k] + [((s * (w + .018), y, z0 + .06 + j * (d - .12) / 3), (s, 0, 0)) for s in (-1, 1) for j in range(4) for y in (ym, yb)]
            bolts(m, rows, .013, .009, mix(IRON, SHINE, .4), STL, 3)
            # 大片鐵皮上衝壓的直肋：薄鐵皮怕被浪打凹
            for x in (-.46, 0, .46) if k else (): ridge(m, [((x, y0 + .09, z0 - .001), (0, 0, -1)), ((x, ym - .06, z0 - .001), (0, 0, -1))], .075, .026, mix(OD_G, OD_L, .7), PLAIN, False)
            for x in (-.35, .35): ridge(m, [((x, y, z), (0, y - y1 + .42, z - z0 - .42)) for z, y in hood[1:-1]], .04, .014, OD_L, PLAIN)
            # 防水膠布：貼在直縫上，邊角翹起來
            for x, y, h in ((-.24, (y0 + ym) / 2, ym - y0 - .06), (.30, (ym + yb) / 2, yb - ym - .06)): block(m, (.075, h, .008), (x, y, z0 - .002), mix(KHAKI, OD, .3), CLOTH, rot=(0, 0, .015)); (y - h / 2 > low) and block(m, (.075, h, .008), (-x, y, z1 + .002), mix(KHAKI, OD, .35), CLOTH, rot=(0, 0, -.02))
    with tie(m, 59):
        # 前筒的轉接箱：從甲板斜斜地收成筒口，底邊糊一圈黑色防水膏
        cast(m, *tubes([[(-u, y + dy0, za), (u, y + dy0, za), (u, y + dy1, zb), (-u, y + dy1, zb)] for y, u, za, zb, dy0, dy1 in ((1.80, .665, -2.10, -1.24, .0, .10), (1.90, .665, -2.10, -1.30, .0, .06), (2.0, .672, -2.05, -1.62, 0, 0))]), lambda p, n: mix(OD_G, OD_W, .5 + .5 * noise.noise(V(p) * 3)), PLAIN, 25)
        seal = [(-.67, -2.11), (-.35, -2.115), (.05, -2.11), (.4, -2.118), (.67, -2.11), (.685, -1.8), (.675, -1.5), (.68, -1.235), (.3, -1.225), (-.1, -1.232), (-.45, -1.225), (-.68, -1.235), (-.675, -1.55), (-.688, -1.85)]
        ridge(m, [((x, deck(x, z) + .004, z), (0, 1, 0)) for x, z in seal], .07, .034, [SOOT, VOID, mix(SOOT, IRON, .3)], PLAIN, True, True)
        bolts(m, [((s * .672, 1.93, -1.40 - .16 * i), (s, .1, 0)) for s in (-1, 1) for i in range(5)], .014, .01, IRON)
    with tie(m, 63):
        # 鋼索拉撐與鬆緊螺絲、快拆插銷的圓環
        for s in (-1, 1):
            a, b_ = V((s * .71, 2.62, -3.22)), V((s * .97, deck(.97, -2.38) + .11, -2.38)); d = b_ - a; rope(m, [tuple(a), tuple(a + d * .5 + V((0, -.02, 0))), tuple(b_)], .009, IRON, STL, 4); cast(m, *lathe(tuple(a + d * .62), tuple(a + d * .78), [(0, .010), (.03, .022), (d.length * .13, .022), (d.length * .16, .010)], 6), SHINE, STL, 40)
            bar(m, (s * .60, 2.70, -2.05), (s * .60, 2.62, -2.82), .016, IRON, STL, 5)
            c = (s * .72, 1.12, -3.0); cast(m, *lathe((c[0], c[1], c[2]), (c[0] + s * .012, c[1], c[2]), [(0, .035), (.012, .052), (.014, .035)], 6), BRASS, STL, 40); bar(m, (s * .69, 1.165, -3.0), (s * .74, 1.165, -3.0), .012, SHINE, STL, 5)
    return m

# ---- 燒毀的整車 ----

def wreck():
    """被打穿、彈藥殉爆後燒毀：砲塔掀起來歪著落回去、砲管下垂、艙門炸開、左邊履帶斷掉攤在地上、引擎蓋掀開露出星形引擎、路輪的橡膠燒光只剩鋼圈"""
    COARSE[0] = True; m = Model('sherman_wreck'); rnd = random.Random(11); ASH, HOT = rgb(0x9a9080), rgb(0x8a5a3c); I3 = Matrix.Identity(3)
    vents = [((.0, 2.1, -.1), 1.0), ((.0, 1.8, -1.9), 1.0), ((.53, 1.95, 1.2), .45), ((-.53, 1.95, 1.2), .45), ((1.32, 1.41, .95), .40)]                # 火從這幾個開口竄出來：周圍一圈燒成灰白，再往外是煙燻黑
    def burn(c, p):
        if max(c) < .012: return c                                                                              # 洞裡的黑留著
        q = V(p)
        if abs(q.x) < PIT_X + .03 and q.y < 1.78 and -2.72 < q.z < PIT_Z + .03 and q.y > .4: return mix(mul(c, .45), SOOT, .72)         # 引擎艙的四壁整個燻黑，引擎才襯得出來
        a, b_ = (.5 + .5 * noise.noise(q * f + V((3, 1, 7))) for f in (1.7, 3.6)); near = min((q - V(v)).length / r for v, r in vents)
        heat = max(0., min(1., .30 + (p[1] - .7) * .5 + (.3 if p[2] < -.8 else 0) + (a - .5) * .9))                       # 戰鬥室與引擎那邊燒得最兇，車首下緣還留著原本的漆
        c = mix(mul(c, .62), mix(mix(RUST, HOT, a), SOOT, b_ * .7), heat)
        if near < .9 and b_ > .35: return mix(c, ASH, .62)
        if near < 1.5: return mix(c, SOOT, .55)
        return mix(c, ASH, .45) if a * b_ > .36 and p[1] > 1.3 else c
    list_ = Matrix.Rotation(math.radians(-2.2), 3, 'Z')                                                         # 整車往斷履帶那一側傾
    put = lambda src, mat=I3, at=(0, 0, 0), tint=burn: graft(m, src, list_ @ mat, tuple(list_ @ V(at) + V((0, -.02, 0))), tint)
    put(hull(True)); put(tread(-1, 'r', 52, True)); put(tread(1, 'l', 0, True)); e = Model('e'); slung(e, True); put(e)
    # 引擎蓋：進氣口那塊翹起來，後面的大門炸飛、掉在車尾靠著拖車鉤；從後面就看得到星形引擎
    e = Model('e')
    with tie(e, 24):
        cast(e, *tubes([[(-.70, 0, z), (.70, 0, z), (.70, .035, z), (-.70, .035, z)] for z in (-.21, .21)]), OD, PAINT)
        for i in range(7): block(e, (.03, .05, .34), (-.42 + .14 * i, .05, 0), IRON, STL, rot=(0, rnd.uniform(-.12, .12), 0))
        for s in (-1, 1): block(e, (.035, .09, .40), (s * .62, .07, 0), OD_L, PLAIN)
    put(e, Matrix.Rotation(.20, 3, 'X') @ Matrix.Rotation(.1, 3, 'Y'), (.03, 1.90, -1.44)); e = Model('e')
    with tie(e, 26):
        cast(e, *tubes([[(-.72, .0 - .05 * abs(k), z), (.72, .03 * k, z), (.72, .035 + .03 * k, z), (-.72, .035 - .05 * abs(k), z)] for z, k in ((-.33, 0), (0, 1), (.33, -.6))]), OD_G, PAINT)
        for u in (-.42, .42): block(e, (.2, .05, .12), (u, .030, .28), OD_L, PLAIN); bar(e, (u - .09, .06, .33), (u + .09, .06, .33), .02, IRON, STL, 6); grip(e, (u - .07, .035, -.22), (u + .07, .035, -.22), (0, 1, 0), .011, .045, SHINE)
        for s in (-1, 1): ridge(e, [((s * .68, .035, z), (0, 1, 0)) for z in (-.30, .30)], .045, .014, OD_L, PLAIN, False)
    put(e, Matrix.Rotation(-.80, 3, 'X') @ Matrix.Rotation(.05, 3, 'Z'), (-.10, .258, -2.925)); e = Model('e')
    with tie(e, 23):
        # R975 星形引擎：直徑 45 吋、長 42 吋、缸徑 5 吋，九個汽缸排一圈；散熱片一片亮一片暗，外端是搖臂室，後面中央是曲軸箱與附件，排氣集管繞一圈
        cy, z0 = 1.21, -1.96; dark, lit, case = mul(SOOT, .55), mix(IRON, SHINE, .12), mix(IRON, SOOT, .42); at_ = lambda r, w, z, a: (r * math.cos(a) - w * math.sin(a), cy + r * math.sin(a) + w * math.cos(a), z)
        cast(e, *spin((0, cy, -1.66), 'z', [(0, .10), (-.06, .200), (-.42, .200), (-.46, .150), (-.70, .125)], 14), lambda p, n: mul(case, 1.25) if n[2] < -.7 else case if p[2] < z0 - .13 else mul(dark, .8), STL, 40)
        bar(e, (-PIT_X - .01, cy, -1.79), (PIT_X + .01, cy, -1.79), .04, case, STL, 5)
        for i in range(9):
            a = math.radians(90 + 40 * (i - 4)); tone = 1.12 if i % 2 else .74; fins = 3 if math.sin(a) > -.2 else 2; step = .205 / (2 * fins); rows = [(.180 + step * k, k % 2) for k in range(2 * fins + 1)]
            solid(e, *tubes([[at_(r, w * (min(.074, r * .255) if q else .034), z0 + d * (.098 if q else .062), a) for w, d in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for r, q in rows]), [mul(lit, tone) if k % 2 else mul(dark, .7) for k in range(2 * fins + 1) for _ in range(4)], PLAIN)
            brick(e, at_(.375, 0, z0, a), (math.cos(a), math.sin(a), 0), (0, 0, 1), (.150, .125, .215), mul(case, tone + .1), STL, .74)
        ring_ = [[at_(.445 + .030 * math.cos(q), 0, z0 - .118 + .030 * math.sin(q), math.radians(70 + 40 * i)) for q in (.8, 2.4, 3.9, 5.5)] for i in range(9)]
        cast(e, *tubes(ring_, True), mix(BURNT, HOT, .4), STL, 60)
        for s in (-1, 1):
            block(e, (.10, .15, .16), (s * .115, cy + .10, -2.24), mul(case, .8), STL); rope(e, [(s * .425, cy - .12, z0 - .118), (s * .44, .90, -2.28), (s * .44, .90, -2.52)], .045, mix(BURNT, SOOT, .45), STL, 5)
            cast(e, *spin((s * .63, 1.0, -2.56), 'y', [(0, .125), (.10, .15), (.28, .12)], 9), mix(OD, SOOT, .7), PLAIN, 32)
    put(e, tint=lambda c, p: mix(c, ASH, .30) if p[1] > cy + .12 and noise.noise(V(p) * 6.) > .12 else c)                      # 只有朝上那半邊落了一點灰燼
    # 砲塔：歪一邊、轉開，主砲往下垂；蓋子一片掛著、一片炸飛
    turn = Matrix.Rotation(math.radians(-7), 3, 'Z') @ Matrix.Rotation(math.radians(4), 3, 'X') @ Matrix.Rotation(math.radians(24), 3, 'Y'); at = V((.10, 2.03, -.10))
    put(turret(True), turn, at); put(gun(), turn @ Matrix.Rotation(math.radians(11), 3, 'X'), at + turn @ (V(TRUN) - V(RING)))
    e = Model('e')
    with tie(e, 58): graft(e, leaf(-1), Matrix.Rotation(math.radians(163), 3, 'Z') @ Matrix.Rotation(.12, 3, 'Y'), (CUPOLA[0] - HINGE - .03, ROOF + .085, CUPOLA[1]))
    put(e, turn, at)
    e = Model('e')
    with tie(e, 59): graft(e, leaf(1), Matrix.Rotation(.5, 3, 'Y') @ Matrix.Rotation(math.radians(-7), 3, 'Z'), (-1.9, .035, -.9))
    graft(m, e, I3, (0, 0, 0), burn)
    # 車頂的機槍被震斷，斜插在車旁的地上
    e = Model('e')
    with tie(e, 55):
        block(e, (.075, .115, .54), (0, .025, -.03), GUNM, STL); block(e, (.085, .035, .30), (.045, .085, .06), IRON, STL, rot=(0, 0, -.9)); cast(e, *spin((0, .045, .24), 'z', [(0, .042), (.30, .034), (.31, .024), (.60, .021)], 8), GUNM, STL, 32); cast(e, *lathe((0, .045, .84), (.07, .0, 1.32), [(0, .021), (.44, .019), (.45, .025), (.49, .022)], 6), GUNM, STL, 35)
        for s in (-1, 1): block(e, (.016, .13, .20), (s * .052, -.055, .02), OD_D, PLAIN); block(e, (.025, .15, .025), (s * .055, .02, -.385), ASHW, WD); block(e, (.02, .018, .10), (s * .055, .085, -.345), IRON, STL)
    graft(m, e, Matrix.Rotation(-.7, 3, 'Y') @ Matrix.Rotation(math.radians(82), 3, 'Z') @ Matrix.Rotation(.10, 3, 'X'), (-1.95, .10, 1.25), burn)
    # 左側被穿甲彈打穿的洞：外翻的破口、噴濺的熔痕
    with tie(m, 3):
        r = [rnd.uniform(.75, 1.3) for _ in range(9)]; F = lambda p: tuple(list_ @ V(p) + V((0, -.02, 0))); hole = lambda x, k: [F((x, 1.41 + k * q * math.sin(i / 9 * math.tau), .95 + k * q * math.cos(i / 9 * math.tau))) for i, q in enumerate(r)]
        mid = V(F((W + .012, 1.41, .95)))
        cast(m, *tubes([hole(W - .06, .17), hole(W + .015, .155), hole(W + .045, .125), hole(W + .012, .10)]), lambda p, n: VOID if n[0] > .5 and p[0] < mid.x + .02 and (V(p) - mid).length < .15 else mix(HOT, SHINE, .35), PLAIN, 35)
        for i in range(5): a = i / 5 * math.tau + .4; p = F((W + .005, 1.41 + .20 * math.sin(a), .95 + .27 * math.cos(a))); merged(m, [stud(p, (1, 0, 0), .03 + .01 * (i % 2), .012, 5)], [mix(HOT, ASH, .4)], PLAIN)
    # 斷掉的左履帶：主動輪上還掛著一截垂到地上，車底壓著一段，後面拖出去一條
    def chain(path, gap=.20):
        seg = [math.dist(a, b_) for a, b_ in zip(path, path[1:])]; total = sum(seg); n = round(total / gap)
        for i in range(n):
            d = (i + .5) / n * total; k = 0
            while d > seg[k]: d -= seg[k]; k += 1
            a, b_ = path[k], path[k + 1]; t = d / seg[k]; yield tuple(a[j] + (b_[j] - a[j]) * t for j in range(2)), tuple((b_[j] - a[j]) / seg[k] for j in range(2)), total / n
    steel = lambda i, q: burn(mix((LINK, LINK_D)[i % 2], HOT, .25 * (i % 3 == 0)), q)
    lean = lambda p: tuple(list_ @ V(p) + V((0, -.02, 0))); arc = [math.tau / 13 * k for k in (4, 3, 2, 1, 0)]                     # 繞在主動輪上的五節：一節對一齒，跟著整車一起歪
    hung = [((SPROCKET[0] + .313 * math.cos(a), SPROCKET[1] + .313 * math.sin(a)), (math.sin(a), -math.cos(a)), .156) for a in arc]
    for i, ((z, y), (dz, dy), g) in enumerate([*hung, *chain([(2.813, .667), (2.83, .42), (2.88, .25), (3.02, .15), (3.5, .13)], .20)]):
        with tie(m, 34 + i % 2): link(m, lean((TRACK_X, y, z)), list_ @ V((0, dz, -dy)), list_ @ V((0, dy, dz)), steel(i, (1, y, z)), i > 1, (1,) if i < 4 else (-1, 1), 1, g, worn=.2, nut=False)
    for i, ((x, z), (dx, dz), g) in enumerate([*chain([(TRACK_X + .015, .95), (TRACK_X + .015, -2.05)], .20), *chain([(TRACK_X + .015, -2.05), (TRACK_X + .08, -2.65), (TRACK_X + .28, -3.2), (TRACK_X + .62, -3.7)], .185)]):
        out = z < -2.05                                                                                      # 前面壓在後四個路輪底下（五節併一塊板），後面拖出去的那截兩邊的導齒都朝天
        with tie(m, 34 + i % 2): link(m, (x, .05 if out else .060, z), (0, -1, 0), (dx, 0, dz), steel(i, (x, 0, z)), False, (-1, 1) if out else (1,), 1 if out else 5 * (i % 5 == 0), g, .046 if out else .055, worn=.2, nut=False)
    # 炸飛的碎片、滾出來的彈殼、燒塌的油桶
    for i, (x, z, s_) in enumerate(((1.85, .6, .3), (2.2, -.8, .2), (-1.75, -2.1, .24), (-1.7, 2.3, .2), (1.9, 2.1, .16))):
        with tie(m, 3): cast(m, *tubes([[(x + s_ * u, y + h, z + s_ * v) for u, v, h in ((-.8, -.4, 0), (.4, -.6, .02), (.9, .2, .05), (-.6, .5, 0))] for y in (.005, .045)]), lambda p, n: burn(mix(OD, HOT, .3), p), PLAIN, 30)
    for i, (x, z, yaw) in enumerate(((1.7, -.1, .3), (1.95, .15, 1.4), (1.72, -.55, 2.2), (-1.75, .25, .8), (-2.0, .1, 2.0))):
        d = V((math.sin(yaw), 0, math.cos(yaw))); cast(m, *lathe((x, .048, z), tuple(V((x, .048, z)) + d * .35), [(0, .048), (.35, .041), (.30, .032)], 7), lambda p, n: mix(BRASS, SOOT, .2 + .35 * (i % 2)), STL, 40)
    e = Model('e'); can(e, (0, 0, 0)); graft(m, e, Matrix.Rotation(1.1, 3, 'Y') @ Matrix.Rotation(math.radians(84), 3, 'X'), (.42, .10, -3.72), burn)
    COARSE[0] = False; return m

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

def share(models):
    """各材質占幾成（面數、面積）"""
    n = {}; ar = {}
    for m in models:
        for verts, faces, _c, kind, *_ in trim(m):
            n[kind] = n.get(kind, 0) + len(faces); ar[kind] = ar.get(kind, 0) + sum((verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]]).length / 2 for f in faces)
    names = {0: '素色', 1: '裝甲板', 2: '砲鋼', 4: '格柵', 5: '木頭', 6: '帆布', 7: '漆面'}; N, A = sum(n.values()), sum(ar.values())
    print('材質　' + '　'.join('%s 面數 %.0f%%／面積 %.0f%%' % (names[k], 100 * n[k] / N, 100 * ar[k] / A) for k in sorted(n)), '　合計', N, '面')

if __name__ == '__main__':
    only = os.environ.get('ONLY', '').split(',') if os.environ.get('ONLY') else None
    make = {'hull': hull, 'eng': engine, 'trkL': lambda: tread(1, 'sherman_trkL'), 'trkR': lambda: tread(-1, 'sherman_trkR'), 'tur': turret, 'gun': gun, 'mg': machinegun, 'hatch': lambda: hatch('sherman_hatch', 0),
            'hatch_open': lambda: hatch('sherman_hatch_open', 112), 'trunk': trunk, 'wreck': wreck}
    M = {k: f() for k, f in make.items() if not only or k in only}
    if all(k in M for k in ('hull', 'eng', 'trkL', 'trkR')):
        base = {k: M[k].parts for k in ('hull', 'eng', 'trkL', 'trkR')}; M['hull'].around = sum(base.values(), [])                             # 陰影照整台車算
        for k in ('eng', 'trkL', 'trkR'): M[k].around = base[k] + base['hull']
    export(list(M.values()), 'allies', trim)
    if os.environ.get('SHARE'): share([M[k] for k in M if k not in ('hatch_open', 'wreck')]); 'wreck' in M and share([M['wreck']])
