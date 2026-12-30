# 雷達站（radarstation，約 17×11 公尺、高 10.3 公尺；主人 2026-12-29：「雷達站感覺也需要整個重做太陽春了」）。
# 主體照維爾茨堡巨人雷達（Würzburg-Riese，FuMG 65）：碟面直徑 7.4 公尺、焦距 1.7 公尺，齊柏林飛船廠用做飛船的輕合金骨架做的，外面蒙金屬網；
#   全重約 15 公噸，太大不能拖著走，固定在混凝土座上，操作艙和碟面一起迴轉。外圈一道擋破片的圓牆，天線從牆頂上面掃過去。
# 供電照杜夫雷雷達站（Douvres，代號 Distelfink）：兩座巨人雷達配兩座 Freya，電由旁邊的發電機掩體（L486）供應。這裡縮成一間掩體，
#   較小的 Freya 式床架天線（警戒用：先找到目標，再交給巨人雷達盯）架在掩體屋頂上，陣地才緊湊。真品床架約 6 公尺寬，這座縮成 4.6 公尺。
# AI 接管：操作艙的窗與門都用鋼板焊死，人員爬梯拆掉；方向與俯仰改由伺服馬達帶動，艙後加掛計算機櫃，艙頂是散熱風扇與一顆圓頂感測罩。
# 部位：hull（圓牆、混凝土座、鋼座）、cab（操作艙，跟著轉，算在 hull 裡）、eye（感測罩，也算 hull）、ant 與 chip（碟面；chip 是會被打飛的那一角）、gen（發電機掩體、油槽、變壓器）、frey 與 freyb（床架天線與它的轉盤）。
# 用法：blender --background --python abendrot-godot/tools/blender/radar.py                      只轉雷達站
#       godot --headless --path abendrot-godot -s tools/import_buildings.gd ，再 --import、tools/bake_aim.gd -- radarstation
#       改完一定要跑：blender --background --python abendrot-godot/tools/blender/check_radar.py （轉一圈有沒有撞到、有沒有懸空、打壞以後的姿勢）
# 方向：正面是 Godot 的 +z＝Blender 的 -y。原點在迴轉軸的地面。hull、cab、gen 直接照這個座標建；ant、chip 以俯仰軸（AXIS）為原點、freyb 以屋頂座盤（MOUNT）為原點、frey 以桅腳的橫軸（HINGE）為原點、eye 以罩子座盤（DOME）為原點。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
if __name__ == '__main__': bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import Model, V, rgb, mul, export, Euler

CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290, 0x7f7a6b)]; SAND = [rgb(c) for c in (0xa8976c, 0x978762, 0xb3a279)]
GREY = rgb(0x6c7f86); LIGHT = rgb(0x8a9a9c); DEEP = rgb(0x46545c); DARK = rgb(0x2c2f31); STEEL = rgb(0x4e4f4c); RUST = rgb(0x6a4a38); PRIMER = rgb(0x8d5a4a)
OLIVE = rgb(0x5f674e); BRASS = rgb(0xb08a3e); CREAM = rgb(0xc9c0a4); RED = rgb(0xe7604a); AMBER = rgb(0xf1c659); BLACK = rgb(0x232323)
PLAIN, PLATE, GLOW, GRID, CONC = 0, 1, 3, 4, 7          # 材質種類（shaders/unit.gdshader）：素面鐵、鉚接鋼板、發光、格柵、混凝土

AXIS = (0, -.35, 5.9)           # 俯仰軸（隨操作艙轉）
TILT = math.radians(17)         # 平常碟面抬高
MOUNT = (-8.72, .35, 3.06)      # 床架天線的座盤（發電機掩體屋頂）
FACE = math.radians(-22)        # 床架天線朝哪裡（往外偏）
DOME = (.5, 1.98, 6.0)          # 感測罩的座盤（隨操作艙轉）
HINGE = (0, 0, .62)             # 床架天線桅腳的橫軸，從座盤算起
R, F, V0 = 3.7, 1.7, -.62       # 碟面半徑、焦距、碟心在俯仰軸前方多遠

# ───────────── 基本造型 ─────────────
def solid(m, vs, fs, cols, kind, smooth=True):
    """每個零件都是封閉的實體：體積算出來是負的就把面全部翻過來，不必每個造型各自記方向"""
    if sum(vs[a].dot(vs[b].cross(vs[c])) for a, b, c in fs) < 0: fs = [[a, c, b] for a, b, c in fs]
    m.add(vs, fs, cols, kind, smooth)

def frame(ax):
    ax = V(ax).normalized(); u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))).normalized(); return u, u.cross(ax) * -1, ax

def lathe(m, at, axis, prof, col, n=16, kind=PLAIN, phase=0., shade=.06):
    """繞 axis 轉一圈的零件。prof＝[(半徑, 沿軸的位置)…]，每一段各自平滑，轉折處保持銳利；兩端封口。"""
    c = V(at); u, w, ax = frame(axis); vs = []; fs = []; cols = []
    ring = lambda r, h: [c + ax * h + (u * math.cos(phase + i / n * math.tau) + w * math.sin(phase + i / n * math.tau)) * r for i in range(n)]
    for (r0, h0), (r1, h1) in zip(prof, prof[1:]):
        b = len(vs); vs += ring(r0, h0) + ring(r1, h1); cols += [mul(col, 1 - shade * (i % 2)) for i in range(n)] * 2
        for i in range(n):
            j = (i + 1) % n; fs += [[b + i, b + j, b + n + j], [b + i, b + n + j, b + n + i]]
    for (r, h), up in ((prof[0], False), (prof[-1], True)):
        b = len(vs); vs += ring(r, h) + [c + ax * h]; cols += [col] * (n + 1)
        for i in range(n): j = (i + 1) % n; fs.append([b + i, b + j, b + n] if up else [b + j, b + i, b + n])
    solid(m, vs, fs, cols, kind)

def loft(m, rings, col, kind=PLAIN, R3=None, at=(0, 0, 0)):
    """一層一層的輪廓（點數相同、由下往上、逆時針）接成一個實體，硬邊。"""
    c = V(at); R3 = R3 or Euler((0, 0, 0)).to_matrix(); n = len(rings[0]); vs = [c + R3 @ V(p) for r in rings for p in r]; fs = []
    for k in range(len(rings) - 1):
        for i in range(n): j = (i + 1) % n; a = k * n; fs += [[a + i, a + j, a + n + j], [a + i, a + n + j, a + n + i]]
    t = (len(rings) - 1) * n
    for i in range(1, n - 1): fs += [[0, i + 1, i], [t, t + i, t + i + 1]]
    solid(m, vs, fs, [col] * len(vs), kind, smooth=False)

def outline(sx, sy, r, z, seg=2):
    """圓角矩形的輪廓"""
    r = min(r, sx / 2 - .001, sy / 2 - .001); out = []
    if r < .005: return [(sx / 2, -sy / 2, z), (sx / 2, sy / 2, z), (-sx / 2, sy / 2, z), (-sx / 2, -sy / 2, z)]
    for q, (x, y) in enumerate(((1, -1), (1, 1), (-1, 1), (-1, -1))):
        for i in range(seg + 1):
            a = (q - 1 + i / seg) * math.pi / 2; out.append((x * (sx / 2 - r) + math.cos(a) * r, y * (sy / 2 - r) + math.sin(a) * r, z))
    return out

def block(m, size, at, col, r=0., bevel=0., taper=1., rot=(0, 0, 0), kind=PLAIN, seg=2):
    """圓角、頂邊倒角、可往上收的方塊；at＝底面中心"""
    x, y, z = size; ty = tx = taper
    rings = [outline(x, y, r, 0, seg)]
    if bevel > 0: rings.append(outline(x * tx + (x - x * tx) * bevel / z, y * ty + (y - y * ty) * bevel / z, r, z - bevel, seg)); rings.append(outline(x * tx - bevel * 2, y * ty - bevel * 2, max(r - bevel * .5, .006 if r else 0.), z, seg))
    else: rings.append(outline(x * tx, y * ty, r, z, seg))
    loft(m, rings, col, kind, Euler(rot).to_matrix(), at)

def beam(m, a, b, w, h, col, kind=PLAIN, up=(0, 0, 1)):
    """兩點間的方鋼：w 寬、h 高（朝 up）"""
    a, b = V(a), V(b); d = (b - a).normalized(); s = d.cross(V(up))
    s = s.normalized() if s.length > .01 else d.cross(V((1, 0, 0))).normalized(); t = s.cross(d)
    vs = [p + s * x * w / 2 + t * y * h / 2 for p in (a, b) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    fs = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6]]
    for i in range(4): j = (i + 1) % 4; fs += [[i, i + 4, j + 4], [i, j + 4, j]]
    solid(m, vs, fs, [col] * 8, kind, smooth=False)

def bar(m, a, b, r, col, n=5, r1=None, kind=PLAIN): lathe(m, a, V(b) - V(a), [(r, 0), (r if r1 is None else r1, (V(b) - V(a)).length)], col, n, kind)

def cable(m, pts, r, col, n=6, kind=PLAIN, bend=3):
    """沿折線彎過去的粗電纜、油管：轉角自動修圓，截面不會扭轉"""
    pts = [V(p) for p in pts]; path = [pts[0]]
    for i in range(1, len(pts) - 1):
        p, q, s = pts[i - 1], pts[i], pts[i + 1]; k = min((q - p).length, (s - q).length) * .42
        a, b = q + (p - q).normalized() * k, q + (s - q).normalized() * k
        path += [a.lerp(q, t).lerp(q.lerp(b, t), t) for t in (j / bend for j in range(bend + 1))]
    path.append(pts[-1]); vs = []; fs = []; u = None
    for k, p in enumerate(path):
        d = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        u = frame(d)[0] if u is None else (u - d * u.dot(d)).normalized(); w = d.cross(u)
        vs += [p + (u * math.cos(i / n * math.tau) + w * math.sin(i / n * math.tau)) * r for i in range(n)]
    for k in range(len(path) - 1):
        for i in range(n): j = (i + 1) % n; a = k * n; fs += [[a + i, a + j, a + n + j], [a + i, a + n + j, a + n + i]]
    t = len(vs) - n; vs += [path[0], path[-1]]
    for i in range(n): j = (i + 1) % n; fs += [[j, i, len(vs) - 2], [t + i, t + j, len(vs) - 1]]
    solid(m, vs, fs, [col] * len(vs), kind)

def slab3(m, pts, thick, col, kind=PLAIN):
    """平面多邊形往兩面各長出一半厚度"""
    p = [V(q) for q in pts]; nrm = (p[1] - p[0]).cross(p[2] - p[0]).normalized() * thick / 2
    loft(m, [[q - nrm for q in p], [q + nrm for q in p]], col, kind)

def bag(m, at, yaw, col, rnd):
    """一個沙包：壓扁的枕頭，中間鼓、兩端收"""
    l, d, h = .78 * rnd.uniform(.94, 1.05), .44, .24
    loft(m, [outline(l * .84, d * .78, .1, 0, 1), outline(l, d, .13, h * .5, 1), outline(l * .8, d * .66, .1, h, 1)], col, CONC, Euler((rnd.uniform(-.04, .04), rnd.uniform(-.05, .05), yaw + rnd.uniform(-.08, .08))).to_matrix(), at)

def polar(r, a, z): return V((math.cos(a) * r, math.sin(a) * r, z))

# ───────────── 碟面 ─────────────
def skin(r): return V0 - r * r / (4 * F)

ZONES = [.6, 1.1, 1.65, 2.2, 2.75, 3.25, R - .04]; SECT = 16
CHIP = {(5, 2), (5, 3), (5, 4), (4, 2), (4, 3), (4, 4), (3, 3), (3, 2)}             # 被打飛的那一角：(第幾圈, 第幾片)
HOLES = {(5, 9), (4, 9), (5, 14), (3, 12), (4, 13), (5, 6)}                          # 早就破掉、沒人修的網片：看得到後面的骨架與天空
NEW = {(2, 6): PRIMER, (1, 6): PRIMER, (3, 10): OLIVE, (4, 6): PRIMER, (4, 0): OLIVE}       # AI 換上的補片

def panel(m, z, s):
    """一片網面：前後兩層、有厚度"""
    r0, r1 = ZONES[z], ZONES[z + 1]; vs = []; fs = []; n = 2      # 片和片要緊緊相接：留一點縫，遠看會漏出一顆一顆敵人描邊的紅點
    for back in (0, 1):
        for r in (r0, r1):
            for i in range(n + 1):
                a = (s + i / n) / SECT * math.tau; vs.append(V((math.cos(a) * r, skin(r) + .05 * back, math.sin(a) * r)))
    k = n + 1; q = lambda a, b, c, d: fs.extend([[a, b, c], [a, c, d]])
    for i in range(n):
        q(i, i + 1, k + i + 1, k + i); q(2 * k + i, 3 * k + i, 3 * k + i + 1, 2 * k + i + 1)
        q(i, 2 * k + i, 2 * k + i + 1, i + 1); q(k + i, k + i + 1, 3 * k + i + 1, 3 * k + i)
    q(0, k, 3 * k, 2 * k); q(n, 2 * k + n, 3 * k + n, k + n)
    tone = NEW.get((z, s), mul(LIGHT, (1.04, .93, 1.0, .9)[(s * 3 + z) % 4]))
    solid(m, vs, fs, [tone] * len(vs), PLATE if (z, s) in NEW else GRID, smooth=False)

def ring_tube(m, r, y, tr, col, arc=None, n=4):
    """繞碟心一圈的圓管；arc＝只做其中幾段（第幾片）"""
    for run in arc or [range(SECT * 2)]:
        k = len(run); full = arc is None; vs = []; fs = []
        for i in list(run) + ([] if full else [run[-1] + 1]):
            a = i / (SECT * 2) * math.tau
            for j in range(n): b = (j + .5) / n * math.tau; vs.append(V((math.cos(a) * (r + math.cos(b) * tr), y + math.sin(b) * tr, math.sin(a) * (r + math.cos(b) * tr))))
        segs = len(vs) // n
        for i in range(segs if full else segs - 1):
            for j in range(n): a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) % segs * n + (j + 1) % n, (i + 1) % segs * n + j; fs += [[a, c, b], [a, d, c]]
        if not full:
            for j in range(1, n - 1): t = (segs - 1) * n; fs += [[0, j, j + 1], [t, t + j + 1, t + j]]
        solid(m, vs, fs, [col] * len(vs), PLAIN)

def depth(r): return .52 - .42 * (r - .7) / (R - .7)          # 骨架離網面多遠：碟心厚、碟緣薄

def rib(m, s):
    """一根放射狀的骨架：貼著網面的內弦、後面的外弦、中間的斜撐"""
    a = s / SECT * math.tau; P = lambda r, d: V((math.cos(a) * r, skin(r) + .05 + d, math.sin(a) * r)); side = V((-math.sin(a), 0, math.cos(a)))
    rs = [.7, 1.45, 2.2, 2.95, R - .02]
    for r0, r1 in zip(rs, rs[1:]):
        beam(m, P(r0, .03), P(r1, .03), .09, .07, DEEP, up=(0, 1, 0)); beam(m, P(r0, depth(r0)), P(r1, depth(r1)), .08, .08, DEEP, up=(0, 1, 0))
    for r0, r1 in ((1.45, .95), (1.45, 2.0), (2.2, 2.0), (2.2, 2.7), (2.95, 2.7), (2.95, 3.35)): beam(m, P(r0, depth(r0)), P(r1, .02), .05, .05, STEEL, up=side)

def dish():
    a = Model('radarstation_ant'); c = Model('radarstation_chip')
    for z in range(len(ZONES) - 1):
        for s in range(SECT):
            if (z, s) not in HOLES: panel(c if (z, s) in CHIP else a, z, s)
    for s in range(SECT): rib(a, s)
    for r in (1.45, 2.2, 2.95): ring_tube(a, r, skin(r) + .05 + depth(r), .045, STEEL)
    # 缺角的那一段碟緣跟著 chip 一起飛走（半片為單位）
    ring_tube(a, R, skin(R) + .03, .085, DEEP, [range(10, 32 + 4)], n=5); ring_tube(c, R, skin(R) + .03, .085, DEEP, [range(4, 10)], n=5)
    # 碟心：轂、俯仰軸、中央饋電桿
    lathe(a, (0, 0, 0), (0, -1, 0), [(.5, -.42), (.8, -.3), (.8, .2), (.66, -V0 + .06)], DEEP, 14, PLAIN); lathe(a, (0, V0 - .02, 0), (0, -1, 0), [(.64, -.05), (.64, .06), (.42, .2), (.2, .3)], GREY, 16)
    bar(a, (-1.62, 0, 0), (1.62, 0, 0), .15, STEEL, 10)
    tip = V0 - F; bar(a, (0, V0 - .2, 0), (0, tip, 0), .085, CREAM, 8)
    lathe(a, (0, tip + .12, 0), (0, -1, 0), [(.12, 0), (.3, .1), (.3, .2), (.17, .3), (.17, .58), (.08, .66)], GREY, 12); beam(a, (-.36, tip - .32, 0), (.36, tip - .32, 0), .09, .09, BRASS)
    for k in range(3): an = k * math.tau / 3 + math.pi / 2; bar(a, (math.cos(an) * 1.9, skin(1.9) + .02, math.sin(an) * 1.9), (0, tip + .02, 0), .035, STEEL, 4)
    # 兩側的俯仰臂：前端接在骨架上，後端掛生鐵配重；右邊多一片扇形齒板，由操作艙上的伺服馬達咬著轉
    for sx in (-1, 1):
        x = sx * 1.4
        slab3(a, [(x, y, z) for y, z in ((-.95, -.42), (-.1, -.3), (1.05, -.16), (1.05, .16), (-.1, .3), (-.95, .42))], .14, GREY, PLATE)
        beam(a, (sx * 1.4, -.9, .3), (sx * 1.02, skin(1.45) + .2, 1.0), .1, .1, STEEL); beam(a, (sx * 1.4, -.9, -.3), (sx * 1.02, skin(1.45) + .2, -1.0), .1, .1, STEEL)
        for k, h in enumerate((.92, 1.04, .92)):
            lathe(a, (sx * (1.27 + k * .13), 1.12, -.04), (sx, 0, 0), [(h / 2, 0), (h / 2, .115)], (RUST, STEEL, RUST)[k], 10)
    arc = [(math.sin(t) * .98, -math.cos(t) * .98) for t in [math.radians(-20 + 20 * k) for k in range(6)]]
    slab3(a, [(1.57, y, z) for y, z in [(0, .16), (-.62, -.6)] + arc], .1, BRASS)
    return a, c

# ───────────── 操作艙（跟著碟面一起迴轉） ─────────────
def cabin():
    m = Model('radarstation_cab')
    lathe(m, (0, 0, 0), (0, 0, 1), [(1.42, 2.8), (1.5, 2.86), (1.5, 2.98)], STEEL, 18)              # 迴轉環的上半
    block(m, (4.0, 3.9, .2), (0, 1.0, 2.96), DEEP, r=.25, kind=PLAIN); block(m, (3.8, 3.7, .06), (0, 1.0, 3.15), GREY, r=.2, kind=PLATE)
    for y in (-.6, .5, 1.6, 2.6): beam(m, (-1.95, y, 2.92), (1.95, y, 2.92), .14, .12, STEEL)
    # 叉架：兩片箱形支臂托著俯仰軸
    for sx in (-1, 1):
        x = sx * 1.78
        slab3(m, [(x, y, z) for y, z in ((-.9, 3.2), (.62, 3.2), (.02, 5.72), (-.12, 6.12), (-.58, 6.12), (-.72, 5.72))], .26, GREY, PLATE)
        slab3(m, [(x + sx * .14, y, z) for y, z in ((-.55, 3.5), (.26, 3.5), (-.14, 5.1), (-.55, 5.1))], .05, DEEP)
        lathe(m, (x - sx * .16, AXIS[1], AXIS[2]), (sx, 0, 0), [(.34, 0), (.34, .32), (.24, .4), (.24, .46)], STEEL, 12)
        beam(m, (x, -.75, 3.3), (x, -.95, 3.2), .3, .2, STEEL)
    # 俯仰伺服馬達：掛在右臂後緣，齒輪箱伸到扇形齒板下面
    lathe(m, (1.97, .2, 4.86), (0, 1, 0), [(.2, 0), (.25, .08), (.25, .62), (.18, .72)], DEEP, 10); lathe(m, (1.97, .2, 4.86), (0, 1, 0), [(.29, .2), (.29, .5)], BRASS, 10, GRID)
    block(m, (.44, .46, .5), (1.88, .05, 4.6), STEEL, r=.06, bevel=.05); bar(m, (1.5, -.24, 4.77), (1.8, -.24, 4.77), .11, STEEL, 8)
    # 艙身：鐵皮屋，圓角、前面斜收，弧形屋頂
    W, Y0, Y1, Z0, Z1 = 2.3, .42, 2.5, 3.2, 5.42; yc = (Y0 + Y1) / 2; dy = Y1 - Y0
    loft(m, [outline(W, dy, .2, 0), outline(W, dy, .2, Z1 - Z0)], GREY, PLATE, at=(0, yc, Z0)); block(m, (W + .1, dy + .1, .3), (0, yc, Z0 - .02), DEEP, r=.22)
    roof = [(-1.17, 0), (1.17, 0), (1.17, .1), (.8, .27), (.35, .35), (-.35, .35), (-.8, .27), (-1.17, .1)]
    loft(m, [[(x, y, Z1 + h) for x, h in roof] for y in (Y1 + .1, Y0 - .1)], OLIVE, PLAIN)
    for y in (Y0 + .35, yc, Y1 - .35): loft(m, [[(x * 1.012, yy, Z1 + h * 1.0 + .035) for x, h in roof] for yy in (y + .05, y - .05)], mul(OLIVE, .8), PLAIN)
    # 焊死的窗：大小不一、裁得歪歪的鋼板，直接貼在原本的窗框上
    def weld(x, y, z, w, h, col, tilt, side):
        block(m, (.06, w + .16, h + .16), (side * (W / 2 + .02), y, z - h / 2 - .08), DEEP); block(m, (.06, w, h), (side * (W / 2 + .06), y, z - h / 2), col, rot=(tilt, 0, 0), kind=PLATE)
    weld(0, .98, 4.5, .62, .66, PRIMER, .05, 1); weld(0, 1.86, 4.44, .78, .74, LIGHT, -.04, 1)
    weld(0, 1.0, 4.46, .7, .7, LIGHT, -.05, -1); weld(0, 1.9, 4.2, .66, 1.3, PRIMER, .03, -1)
    # 原本的門（艙後左側）：鋼板加兩道交叉的角鐵焊死
    block(m, (.86, .07, 1.72), (.58, Y1 + .03, 3.3), DEEP); block(m, (.74, .07, 1.6), (.58, Y1 + .07, 3.36), PRIMER, kind=PLATE)
    for a, b in (((.2, 3.5), (.96, 4.78)), ((.2, 4.78), (.96, 3.5))): beam(m, (a[0], Y1 + .15, a[1]), (b[0], Y1 + .15, b[1]), .1, .07, STEEL, up=(0, 1, 0))
    # 加掛的計算機櫃：艙後右側，散熱柵門開著，兩排指示燈
    block(m, (1.2, .72, 1.95), (-.5, Y1 + .3, 3.2), DEEP, r=.08, bevel=.1); block(m, (.92, .06, 1.0), (-.5, Y1 + .67, 3.42), DARK, kind=GRID)
    for i in range(5): block(m, (.1, .05, .1), (-.84 + i * .17, Y1 + .67, 4.56), AMBER if i != 3 else RED, kind=GLOW)
    # 艙頂：散熱風扇與水箱、感測罩的座盤
    block(m, (1.5, 1.0, .42), (-.2, 1.1, Z1 + .26), DEEP, r=.1, bevel=.06); block(m, (1.54, .8, .2), (-.2, 1.1, Z1 + .36), DARK, kind=GRID)
    for x in (-.56, .16):
        lathe(m, (x, 1.1, Z1 + .66), (0, 0, 1), [(.34, 0), (.34, .16), (.28, .16), (.28, .06)], GREY, 12)
        for k in range(4): an = k * math.pi / 2 + .3; beam(m, (x, 1.1, Z1 + .79), (x + math.cos(an) * .28, 1.1 + math.sin(an) * .28, Z1 + .79), .1, .03, STEEL)
    lathe(m, (DOME[0], DOME[1], 0), (0, 0, 1), [(.44, 5.6), (.44, 5.9), (.52, 5.93), (.52, DOME[2])], STEEL, 12)
    # 粗電纜：計算機櫃翻過屋頂接到碟心，另一條從櫃底鑽回轉盤中央
    for k, x in enumerate((-.92, -.72)):
        cable(m, [(x, Y1 + .42, 5.1), (x, Y1 + .42, 5.86), (x, 1.75, 5.88)], .075, BLACK)
    cable(m, [(-1.0, Y1 + .3, 3.5), (-1.42, Y1 + .1, 3.42), (-1.45, 1.6, 3.32), (-1.42, .7, 3.3)], .085, BLACK)
    return m

def eye():
    """圓頂感測罩：第一代接管兵器的標誌，一片紅色鏡窗"""
    m = Model('radarstation_eye')
    lathe(m, (0, 0, 0), (0, 0, 1), [(.52, .05), (.55, .12), (.55, .24), (.51, .42), (.4, .58), (.22, .68), (.03, .71)], GREY, 14)
    lathe(m, (0, 0, 0), (0, 0, 1), [(.6, 0), (.6, .1)], STEEL, 14)
    block(m, (.5, .3, .3), (0, -.45, .15), DEEP, r=.05); lathe(m, (0, -.6, .3), (0, -1, 0), [(.13, 0), (.13, .05), (.08, .08)], RED, 10, GLOW)
    beam(m, (-.27, -.62, .48), (.27, -.62, .48), .24, .05, STEEL)
    return m

# ───────────── 圓牆、混凝土座、鋼座 ─────────────
def base():
    m = Model('radarstation_hull'); rnd = random.Random(4); N = 16
    lathe(m, (0, 0, 0), (0, 0, 1), [(5.12, -.35), (5.12, .1)], CON[3], N, CONC, math.pi / N)
    # 圓牆：一段一段澆的，每段高低差一點；右前方被炸缺一段、用沙包補；正後方原本是出入口，兩根門柱中間焊上鋼板
    GATE, GAP = 4, 13
    for k in range(N):
        a0, a1 = (k - .5) / N * math.tau, (k + .5) / N * math.tau
        if k == GATE: continue
        h = .72 if k == GAP else 1.42 + rnd.uniform(-.03, .05); e = .012
        ring = lambda ro, ri, z: [polar(ro, a0 + e, z), polar(ro, a1 - e, z), polar(ri, a1 - e, z), polar(ri, a0 + e, z)]
        loft(m, [ring(5.02, 4.42, .08), ring(4.98, 4.46, h - .14)] + ([ring(4.86, 4.58, h)] if k != GAP else [ring(4.92, 4.52, h)]), CON[(k * 5) % 3], CONC)
    ag = GATE / N * math.tau
    for s in (-1, 1): p = polar(4.72, ag + s * .185, .08); block(m, (.42, .74, 1.66), p, CON[2], bevel=.08, rot=(0, 0, ag), kind=CONC)
    c = polar(4.74, ag, .08); block(m, (.1, 1.5, 1.4), c, DEEP, rot=(0, 0, ag), kind=PLATE); block(m, (.08, .8, .9), polar(4.83, ag + .03, .34), PRIMER, rot=(.05, 0, ag), kind=PLATE)
    for a, b in (((-.62, .3), (.62, 1.3)), ((-.62, 1.3), (.62, .3))): t = V((-math.sin(ag), math.cos(ag), 0)); beam(m, polar(4.86, ag, 0) + t * a[0] + V((0, 0, a[1])), polar(4.86, ag, 0) + t * b[0] + V((0, 0, b[1])), .1, .08, STEEL, up=polar(1, ag, 0))
    # 沙包：缺口補到和牆齊、旁邊兩段牆頂各壓一層
    for row in range(4):
        for i in range(3): a = (GAP + (i - 1 + (row % 2) * .4 - .2) * .37) / N * math.tau; bag(m, polar(4.72, a, .7 + row * .2), a + math.pi / 2, SAND[(i + row) % 3], rnd)
    for k in (11, 12, 14):
        for i in range(2 if k != 12 else 3): a = (k + (i - .5 if k != 12 else (i - 1) * .7) * .46) / N * math.tau; bag(m, polar(4.72, a, 1.42), a + math.pi / 2, SAND[(i + k) % 3], rnd)
    # 混凝土座：八角、往上收；側面有焊死的檢修門與通氣柵
    lathe(m, (0, 0, 0), (0, 0, 1), [(2.55, .05), (2.5, .4), (2.2, 1.36), (2.0, 1.52)], CON[0], 8, CONC, math.pi / 8)
    for k in (0, 3, 5):
        a = k * math.pi / 4; block(m, (.12, .95, .55), polar(2.24, a, .62), DARK, rot=(0, -.17, a), kind=GRID)
    a = math.pi / 2; block(m, (.12, .9, 1.02), polar(2.3, a, .16), PRIMER, rot=(0, -.2, a), kind=PLATE); beam(m, (-.5, 2.3, .62), (.5, 2.3, .62), .1, .1, STEEL)
    # 鋼座：底法蘭、收腰、迴轉齒環
    lathe(m, (0, 0, 0), (0, 0, 1), [(1.62, 1.48), (1.62, 1.62), (1.22, 1.68), (1.0, 2.05), (1.02, 2.4), (1.4, 2.56)], GREY, 16, PLAIN)
    lathe(m, (0, 0, 0), (0, 0, 1), [(1.46, 2.54), (1.46, 2.8)], STEEL, 18, GRID)
    for k in range(8): a = (k + .5) * math.pi / 4; slab3(m, [polar(1.54, a, 1.6), polar(1.02, a, 2.3), polar(.95, a, 1.6)][::-1], .09, DEEP)
    # 方位伺服馬達：立在座上，小齒輪咬著齒環
    for a in (math.radians(205), math.radians(-28)):
        p = polar(1.66, a, 0); lathe(m, p, (0, 0, 1), [(.28, 1.46), (.28, 1.56), (.22, 1.6), (.22, 2.14), (.26, 2.2), (.26, 2.36), (.15, 2.42), (.15, 2.74)], DEEP, 10); lathe(m, p, (0, 0, 1), [(.25, 1.7), (.25, 2.06)], BRASS, 10, GRID)
    # 控制櫃（圓牆裡）與進來的粗電纜：從左邊的電纜溝進牆，沿地面鑽進混凝土座
    a = math.radians(140); block(m, (.62, 1.3, 1.5), polar(3.5, a, .08), DEEP, r=.06, bevel=.08, rot=(0, 0, a)); block(m, (.06, 1.0, .72), polar(3.18, a, .3), DARK, rot=(0, 0, a), kind=GRID); block(m, (.06, 1.0, .72), polar(3.82, a, .3), DARK, rot=(0, 0, a), kind=GRID)
    for i in range(3): block(m, (.05, .12, .12), polar(3.82, a, 1.22) + V((-math.sin(a), math.cos(a), 0)) * (i - 1) * .24, AMBER, rot=(0, 0, a), kind=GLOW)
    block(m, (.75, 1.25, .56), (-4.6, 0, .06), CON[1], bevel=.05, kind=CONC)
    for y in (-.34, 0, .34): cable(m, [(-4.4, y, .4), (-3.7, y, .36), (-3.3, y * .9, .2), (-2.7, y * .8, .24), (-2.3, y * .8, .42)], .1, BLACK)
    cable(m, [(-3.3, 2.0, .3), (-3.2, 1.2, .2), (-2.5, .75, .24), (-2.2, .7, .5)], .08, BLACK)
    return m

# ───────────── 發電機掩體、油槽、變壓器 ─────────────
def power():
    m = Model('radarstation_gen'); rnd = random.Random(9); cx, cy = -8.6, -.1; W, D, H, t = 3.9, 5.2, 2.3, .55
    xl, xr, yf, yb = cx - W / 2, cx + W / 2, cy - D / 2, cy + D / 2
    block(m, (W + .5, D + 2.7, .42), (cx, cy + 1.2, -.34), CON[3], kind=CONC)                       # 地坪，往後連到油槽、變壓器
    # 掩體是ㄇ字形：三面往上收的厚牆加屋頂，正面敞開，看得到裡面的柴油機（以前是鋼門，太熱，AI 拆掉了）
    def wall(x0, x1, sx):          # 外側往上收
        lo = [(x0, yf - .05, .05), (x1, yf - .05, .05), (x1, yb + .12, .05), (x0, yb + .12, .05)]; k = .2 * sx
        loft(m, [lo, [(x0 + (k if sx > 0 else 0), yf + .1, H), (x1 + (k if sx < 0 else 0), yf + .1, H), (x1 + (k if sx < 0 else 0), yb - .06, H), (x0 + (k if sx > 0 else 0), yb - .06, H)]], CON[0 if sx > 0 else 2], CONC)
    wall(xl - .14, xl + t, 1); wall(xr - t, xr + .14, -1)
    loft(m, [[(xl + t - .05, y0, z), (xr - t + .05, y0, z), (xr - t + .05, y1, z), (xl + t - .05, y1, z)] for y0, y1, z in ((yb - t, yb + .1, .05), (yb - t, yb - .08, H))], CON[1], CONC)
    block(m, (W - t * 2 + .1, D - .7, .1), (cx, cy, .04), CON[1], kind=CONC)
    loft(m, [outline(W - .1, D + .1, .3, H - .04), outline(W + .22, D + .4, .4, H + .06), outline(W + .22, D + .4, .4, H + .3), outline(W - .5, D - .3, .5, H + .56), outline(W - 1.1, D - .9, .4, H + .62)], CON[2], CONC, at=(cx, cy, 0))      # 厚屋頂，邊緣削成斜面、彈開砲彈
    # 屋頂的通氣罩與檢修鐵蓋都在前半邊：後半邊留給往後倒的床架天線
    lathe(m, (xr - .75, yf + .85, 0), (0, 0, 1), [(.15, H + .5), (.15, H + .8), (.32, H + .82), (.3, H + .94), (.12, H + 1.02)], DEEP, 10)
    block(m, (.95, .95, .08), (xl + .95, yf + 1.0, H + .56), RUST, kind=PLATE, rot=(-.03, .05, .06))
    # 柴油機：機座、汽缸體、搖臂蓋、排氣歧管、前面一大片水箱與風扇
    ex = cx + .05
    block(m, (1.3, 3.0, .3), (ex, cy - .4, .12), STEEL); block(m, (.95, 2.0, .85), (ex, cy - .1, .4), OLIVE, r=.08, bevel=.08)
    for k in range(4): block(m, (.62, .38, .26), (ex, cy - .85 + k * .5, 1.24), STEEL, r=.05, bevel=.05)
    block(m, (2.1, .3, 1.75), (ex, yf + .42, .14), DEEP, r=.1, bevel=.1); block(m, (1.76, .1, 1.36), (ex, yf + .26, .32), DARK, kind=GRID)
    lathe(m, (ex, yf + .28, 1.0), (0, -1, 0), [(.64, 0), (.64, .16), (.56, .16), (.56, .06)], GREY, 16)
    for k in range(6): an = k * math.pi / 3 + .2; beam(m, (ex, yf + .16, 1.0), (ex + math.cos(an) * .56, yf + .16, 1.0 + math.sin(an) * .56), .04, .18, STEEL, up=(-math.sin(an), .5, math.cos(an)))
    lathe(m, (ex, yf + .22, 1.0), (0, -1, 0), [(.14, 0), (.14, .16), (.06, .22)], BRASS, 8)
    block(m, (.14, 1.0, 1.1), (xl + t + .05, cy - 1.7, .8), DEEP); block(m, (.05, .16, .16), (xl + t + .14, cy - 1.95, 1.6), AMBER, kind=GLOW)
    # 旁邊矮一截的配電間：斜屋頂、百葉窗、兩個電池通氣管
    ax0, ax1, ay0, ay1 = xl - 1.3, xl + .05, cy - 1.1, cy + 2.0
    loft(m, [[(ax0 - .08, ay0, -.3), (ax1, ay0, -.3), (ax1, ay1, -.3), (ax0 - .08, ay1, -.3)], [(ax0, ay0 + .06, 1.22), (ax1, ay0 + .06, 1.55), (ax1, ay1 - .06, 1.55), (ax0, ay1 - .06, 1.22)]], CON[1], CONC)
    slab3(m, [(ax0 - .2, ay0 - .1, 1.36), (ax1, ay0 - .1, 1.7), (ax1, ay1 + .1, 1.7), (ax0 - .2, ay1 + .1, 1.36)], .16, DEEP, PLATE)
    block(m, (.1, 1.0, .62), (ax0 - .05, cy + .1, .42), DARK, kind=GRID); block(m, (.09, .78, 1.0), (ax0 - .06, cy + 1.3, .1), PRIMER, kind=PLATE)
    # 排氣：穿出左牆，消音器橫躺在配電間屋頂上，後端直立一根煙囪
    mx, mz = xl - .76, 2.1
    for y in (cy - .5, cy + .7): beam(m, (mx, y, 1.45), (mx, y, mz), .34, .1, STEEL, up=(0, 1, 0))
    lathe(m, (mx, cy - .8, mz), (0, 1, 0), [(.17, -.14), (.32, 0), (.32, 1.75), (.17, 1.9)], RUST, 12)
    cable(m, [(xl + .3, cy - 1.45, 1.95), (mx + .1, cy - 1.45, 1.95), (mx, cy - 1.2, mz), (mx, cy - .85, mz)], .14, RUST, n=8)
    cable(m, [(mx, cy + 1.0, mz), (mx, cy + 1.6, mz), (mx, cy + 1.65, 2.6), (mx, cy + 1.65, 3.9)], .14, RUST, n=8); lathe(m, (mx, cy + 1.65, 3.6), (0, 0, 1), [(.18, 0), (.18, .62), (.14, .64), (.14, .3)], DARK, 10)
    lathe(m, (MOUNT[0], MOUNT[1], 0), (0, 0, 1), [(.8, H + .52), (.8, H + .68), (.64, H + .68), (.64, MOUNT[2])], STEEL, 14)       # 床架天線的座盤
    # 後院：油槽、變壓器
    ty = yb + 1.0
    for x in (cx - 1.35, cx): block(m, (.36, 1.1, .62), (x, ty, .05), CON[0], bevel=.05, kind=CONC)
    lathe(m, (cx - 1.95, ty, 1.08), (1, 0, 0), [(.2, -.14), (.52, -.06), (.66, .1), (.66, 2.4), (.52, 2.56), (.2, 2.64)], GREY, 14)
    for x in (cx - 1.35, cx): lathe(m, (x - .07, ty, 1.08), (1, 0, 0), [(.7, 0), (.7, .14)], RUST, 14)
    lathe(m, (cx - .7, ty, 1.7), (0, 0, 1), [(.2, 0), (.2, .16), (.12, .2)], BRASS, 10); cable(m, [(cx - .4, ty - .6, .9), (cx - .4, yb + .3, .9), (cx - .4, yb - .1, .9)], .07, BRASS)
    qx = cx + 1.5; block(m, (.95, 1.0, 1.2), (qx, ty + .02, .06), DEEP, r=.08, bevel=.08)
    for sy in (-1, 1):
        for k in range(5): block(m, (.07, .2, .9), (qx - .34 + k * .17, ty + .02 + sy * .57, .2), GREY)
    for k in range(3): lathe(m, (qx + (k - 1) * .28, ty + .02, 1.24), (0, 0, 1), [(.1, 0), (.06, .1), (.1, .14), (.06, .24), (.1, .28), (.04, .4)], CREAM, 8)
    for x in (qx, qx - .28): cable(m, [(x, ty, 1.62), (x, ty - .5, 1.7), (x, yb - .06, 1.66)], .05, BLACK)
    # 電纜：變壓器 → 電纜井（混凝土井口、鐵柵蓋）→ 電纜溝 → 圓牆
    wx, wy = -5.9, 1.55; block(m, (1.0, 1.0, .72), (wx, wy, -.3), CON[2], bevel=.05, kind=CONC); block(m, (.74, .74, .06), (wx, wy, .4), DARK, kind=GRID)
    cable(m, [(qx + .3, ty, .2), (qx + .68, ty - .05, .17), (wx - .25, wy + 1.0, .1), (wx - .1, wy + .4, .1)], .11, BLACK)
    block(m, (1.9, 1.02, .76), (-5.75, 0, -.3), CON[1], kind=CONC); block(m, (.5, .62, .6), (wx, wy - .8, -.3), CON[1], kind=CONC)
    for k in range(3): block(m, (.5, .86, .06), (-6.3 + k * .54, 0, .44), (STEEL, RUST, STEEL)[k], kind=PLATE)
    # 正面兩側的矮沙包牆，往外張開，中間留給水箱排熱
    for sx in (-1, 1):
        for row in range(3):
            for i in range(3 - row // 2): a = (i + row % 2 * .5) * .2; bag(m, (cx + sx * (1.35 + (i + row % 2 * .5 - (row % 2) * .2) * .66), yf - .42 - math.sin(a) * .6, -.02 + row * .2), sx * -a, SAND[(i + row) % 3], rnd)
    return m

# ───────────── 床架天線 ─────────────
def bedstead():
    """Freya 式：上下兩片框架（一片發射、一片接收），前面排著直立的偶極、後面蒙反射網，掛在一根桅上。桅腳是一支橫軸（原點），被打掉就從這裡往後倒"""
    m = Model('radarstation_frey'); W, H, Z = 4.6, 1.42, HINGE[2]
    bar(m, (-.3, 0, 0), (.3, 0, 0), .09, STEEL, 8); bar(m, (0, 0, -.08), (0, 0, 3.95 - Z), .12, DEEP, 8, .08)
    for sx in (-1, 1): beam(m, (sx * .05, .1, 1.1), (sx * 1.6, .07, .36), .07, .07, STEEL)
    for k, z in enumerate((.95 - Z, 2.5 - Z)):
        col = (LIGHT, GREY)[k]
        for zz in (z, z + H): beam(m, (-W / 2, 0, zz), (W / 2, 0, zz), .09, .1, col)
        beam(m, (-W / 2, 0, z + H / 2), (W / 2, 0, z + H / 2), .06, .06, STEEL)
        for i in range(6): x = -W / 2 + W * i / 5; beam(m, (x, 0, z), (x, 0, z + H), .08, .08, col, up=(0, 1, 0))
        for i in range(5):
            x = -W / 2 + W * (i + .5) / 5
            for q in range(2):                                    # 反射網釘在框架上，破了幾格
                if (k, i, q) not in ((1, 4, 1), (0, 1, 0), (0, 4, 1)): block(m, (W / 5 - .01, .03, H / 2 - .01), (x, .02, z + H / 2 * q + .005), mul(LIGHT, (.95, .85)[(i + q + k) % 2]), kind=GRID)
            beam(m, (x, .04, z + H / 2), (x, -.44, z + H / 2), .08, .08, STEEL); bar(m, (x, -.36, z + .16), (x, -.36, z + H - .16), .045, CREAM if (i + k) % 5 else RUST, 5)
    return m

def swivel():
    """床架天線的電動轉盤：馬達箱裝在前面，後面空著（天線往後倒時才不會插進去）"""
    m = Model('radarstation_freyb'); z = HINGE[2]
    lathe(m, (0, 0, 0), (0, 0, 1), [(.55, 0), (.55, .12), (.4, .16)], DEEP, 14); block(m, (.9, .46, .5), (0, -.44, .1), GREY, r=.06, bevel=.06, kind=PLATE); block(m, (.5, .06, .28), (0, -.68, .2), DARK, kind=GRID)
    for sx in (-1, 1): slab3(m, [(sx * .2, y, h) for y, h in ((-.2, .1), (.2, .1), (.12, z + .08), (-.12, z + .08))], .08, STEEL)
    return m

def station(): return [base(), cabin(), eye(), *dish(), power(), swivel(), bedstead()]

if __name__ == '__main__': export(station(), 'buildings')
