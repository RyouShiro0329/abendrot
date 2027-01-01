# 美軍轟炸機 B-26B-50-MA Marauder（Blender 腳本），1944 年 6 月 6 日第九航空軍的樣子：長翼型、高尾翼、手刷登陸識別條紋、起落架收起、彈艙門會開關。另外附一顆 500 磅炸彈 AN-M64。
# 用法：blender --background --python abendrot-godot/tools/blender/marauder.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# data/allies 每次只裝這支腳本自己的模型（不進倉庫），轉檔也只寫這幾個 .res，不會動到別人的。蒙皮工具（soup、plate、shape、Skin…）直接用 spitfire.py 的。
# 部位：marauder_hull 機身（機鼻框、座艙、彈艙、砲塔座圈、翼根）、wingL／wingR 主翼（含發動機短艙後半、主輪艙）、engL／engR 防火牆以前的發動機與整流罩、tail 機尾（腰部槍位、尾翼、尾槍座）、
#   tur 背部砲塔（原點在旋轉軸與座圈面，槍口朝 +z；沒有人用的時候實機朝後收，轉 180 度就是）、prop 螺旋槳（左右共用，原點在槳轂）、glass 玻璃（只有機鼻和座艙；砲塔、尾槍座的玻璃跟著那個部位一起掉，所以做在該部位上）、bomb 炸彈（原點在重心）、bayL／bayR／bayL2／bayR2 彈艙門（原點在絞鏈）。
#   除了 tur、prop、bomb 原點都相同：機身中線、主翼平均弦的前四分之一（離估計的重心很近），y 0＝機身最粗處的中心。tur 放在 TUR_AT，prop 放在 (±PROP_AT)。
# 尺寸來源：
#   翼展 71 呎（21.64 公尺）、全長 58 呎 3 吋（17.75 公尺）、翼剖面 NACA 0017-64 → 0010-64（上下對稱）、R-2800-43、11 挺 .50 的位置；B-26B-10 起加長翼展、加高垂直尾翼：https://en.wikipedia.org/wiki/Martin_B-26_Marauder
#   輪廓（下面的數字表）與蒙皮接縫、窗、槍、天線、短艙、襟翼、副翼的位置，都量自 B-26B／C 三視圖（照翼展換算，1 公尺＝142.3 像素）：https://commons.wikimedia.org/wiki/File:Martin_B-26_Marauder.svg
#   塗裝（橄欖綠、機腹中性灰、黃槳尖）、整流罩上面兩個大進氣口、機鼻玻璃的框、排氣管的長鼓包，看實機照片（塗成 B-26B-50-MA 42-95857 的 B-26G）：https://commons.wikimedia.org/wiki/File:Martin_B-26G_in_Dayton.jpg
#   識別條紋：雙發機每條 24 吋（0.61 公尺），機翼那組從發動機短艙外 24 吋起，機身那組離水平尾翼前緣 18 吋：https://en.wikipedia.org/wiki/Invasion_stripes
#   第九轟炸機司令部的 B-26 在登陸日清晨炸猶他海灘：https://www.smithsonianmag.com/air-space-magazine/mission-utah-beach-180972310/ ；登陸日前一刻手刷條紋：https://airandspace.si.edu/stories/editorial/flak-baits-d-day-missions
#   彈艙門是四片摺門：https://finescale.com/product-info/kit-reviews/2024/07/workbench-review-icm-148-scale-martin-b-26b-marauder-plastic-model-kit/
#   AN-M64：全長 56.8 吋、彈體長 45.0 吋、直徑 14.2 吋、尾翼長 13.9 吋、寬 18.9 吋，前引信 AN-M103、後引信 AN-M101A2（美國海軍《U.S. Bombs and Fuzes》第 51 頁）：https://cdn.shopify.com/s/files/1/1343/9895/files/USNBD_-_US_Bombs_and_Fuzes.pdf
#   炸彈的顏色（橄欖綠，頭尾各一圈一吋黃帶）與吊耳（一邊兩個、對面一個）：https://harringtonmuseum.org.uk/an-m64/
# 取捨：
#   登陸日猶他海灘實際掛的多半是 250 磅（一架最多 16 顆），這裡照任務需要做 500 磅的 AN-M64。機腹的兩組彈艙只做前面那一組（後彈艙 1943 年起多半封住不用，這點只憑印象，沒有查證）。
#   1944 年春天以後出廠的很多是不上漆的鋁皮，這裡用還很常見的橄欖綠／灰，遠看條紋才清楚。
#   沒查到圖面、用估計的：彈艙的長度與掛架、座艙內部、R-2800 的細部、機翼安裝角、機尾接合面（取三視圖砲塔後面那條接縫）、進氣口與滑油冷卻器口的深度。
#   天線柱到尾翼之間的天線沒有做：機尾打掉會剩一條線浮在半空中。不放星徽、編號、中隊識別字。蒙皮縫比實機寬，不然遊戲裡看不到。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import spitfire as base
from spitfire import *

OD, OD_F, MGREEN, GRAY = rgb(0x56503a), rgb(0x635b44), rgb(0x474b36), rgb(0x83878a)          # 橄欖綠、曬褪的、邊緣的中綠、機腹中性灰
WHITE, BLACK, WHITE_U = rgb(0x94917f), rgb(0x2f3133), rgb(0xb8b4a6)
GLASS, GLASS_L, CHROME, ENG_GREY, ENG_BLK, BRONZE = rgb(0x42565b), rgb(0x7d9698), rgb(0x807d50), rgb(0x6f7371), rgb(0x34363a), rgb(0x7c5f3c)          # 鋅鉻黃綠底漆、曲軸箱灰、汽缸黑、輪艙與彈艙的陰影色
TAN, YEL = rgb(0x8a7a55), rgb(0xb8923a)
FRAME = rgb(0x4a4c3a)
INCH24 = .6096

JOINT, ROOT, NX, NY = 5.34, 1.24, 3.33, .10                     # 機尾接合面、主翼接合面、短艙中心（離中線、高度）
FIRE = -1.75                                                     # 防火牆
W0 = NX + .84 + INCH24; WS = [W0 + INCH24 * i for i in range(6)]
TAIL_LE = 7.27; FS = [TAIL_LE - .457 - INCH24 * (5 - i) for i in range(6)]
TUR_AT = (0, 1.03, -4.68); TR = .475
PROP_AT = (NX, NY, 3.33)
BAY = (-1.86, 1.70, .58)                                         # 彈艙前後端、半寬

# ---------- 形狀 ----------
# 機身：s（原點往後幾公尺）、上緣、下緣、半寬、最寬處的高度
BODY = [(-7.10, -.05, -.13, .035, -.09), (-7.04, .03, -.22, .12, -.09), (-6.93, .14, -.34, .225, -.09), (-6.74, .26, -.455, .36, -.09), (-6.5, .39, -.58, .485, -.09), (-6.205, .52, -.69, .60, -.085), (-5.62, .632, -.835, .745, -.09), (-5.24, .672, -.905, .82, -.09), (-4.80, .703, -.948, .88, -.08),
        (-4.52, .845, -.965, .91, -.06), (-4.24, .984, -.98, .94, -.04), (-3.57, 1.075, -1.03, .99, -.02), (-2.94, 1.14, -1.075, 1.03, 0), (-2.02, 1.18, -1.13, 1.09, 0), (-1.04, 1.18, -1.167, 1.165, 0), (0, 1.155, -1.18, 1.18, 0), (1.84, 1.15, -1.13, 1.155, 0), (2.85, 1.135, -1.08, 1.12, 0),
        (4.21, 1.07, -.975, 1.05, .02), (5.34, 1.02, -.86, .965, .05), (6.07, 1.01, -.775, .895, .08), (6.88, 1.0, -.66, .79, .13), (7.30, .995, -.60, .74, .16), (8.10, .96, -.48, .63, .20), (9.31, .86, -.30, .475, .24), (9.62, .66, -.26, .42, .22), (9.97, .42, -.21, .35, .12), (10.12, .24, -.10, .21, .08)]
ARC = (70, 50, 30, 10, -10, -30, -50, -70)
def ring(s, grow=0.):
    t, b, w, ym = table(BODY, s); side = []
    for a in ARC:
        r = math.radians(a); side.append(((w + grow) * math.cos(r), ym + ((t - ym + grow) if a > 0 else (b - ym - grow)) * abs(math.sin(r))))
    return [(0, t + grow)] + side + [(0, b - grow)] + [(-x, y) for x, y in reversed(side)]
def frings(stations): return [[(x, y, -s) for x, y in ring(s)] for s in stations]
def fmid(s): t, b, w, ym = table(BODY, s); return (0, ym)
def body(stations): return Skin([[(x, y, -s) for x, y in ring(s)] for s in stations], .02)
def wide(s, y, k=0.):
    """機身在高度 y 的半寬（照折線算）"""
    r = ring(s, k)[:10]
    for a, b in zip(r, r[1:]):
        if b[1] <= y <= a[1]: return a[0] + (b[0] - a[0]) * (a[1] - y) / max(a[1] - b[1], 1e-6)
    return 0.

# 主翼平面：離中線、前緣 s、後緣 s
PLAN = [(.80, -1.30, 2.69), (1.24, -1.24, 2.63), (4.16, -.84, 2.275), (9.60, -.083, 1.604), (10.20, .0, 1.53), (10.50, .12, 1.41), (10.70, .30, 1.22), (10.80, .51, 1.0), (10.82, .74, .77)]
TIP = 10.82
CHORD = ((.018, .17), (.11, .375), (.38, .5), (.62, .415))          # 弦長的幾成 → 半厚度（最大厚度在四成的位置，NACA 00xx-64）
def foil(f):
    for a, b in zip(((0, 0),) + CHORD, CHORD + ((1., .01),)):
        if a[0] <= f <= b[0]: return a[1] + (b[1] - a[1]) * (f - a[0]) / (b[0] - a[0])
    return .01
def wing_mid(x, f):
    """翼弦線的高度：往外抬（上反）、前高後低（安裝角 2 度）"""
    le, te = table(PLAN, x); return .565 + .0525 * (x - 1.17) + (.45 - f) * (te - le) * .035
def chordthick(x): le, te = table(PLAN, x); k = (x - 1.2) / (TIP - 1.2); return (te - le) * (.17 - .065 * k)
def wing_y(x, s, side):
    """翼面在 (x, s) 的高度：side＝+1 上、-1 下"""
    le, te = table(PLAN, x); f = max(0., min(1., (s - le) / (te - le))); return wing_mid(x, f) + side * foil(f) * chordthick(x)
def wing_ring(x, sd):
    le, te = table(PLAN, x); c = te - le; th = chordthick(x); up = []; lo = []
    for f, h in CHORD + ((.80, .245),): up.append((sd * x, wing_mid(x, f) + h * th, -(le + f * c))); lo.append((sd * x, wing_mid(x, f) - h * th, -(le + f * c)))
    return [(sd * x, wing_mid(x, 0), -le)] + up + [(sd * x, wing_mid(x, 1), -te)] + lo[::-1]

# 發動機短艙：s、上緣、下緣、半寬
NAC = [(-3.155, .735, -.56, .655), (-3.0, .785, -.63, .715), (-2.7, .84, -.68, .765), (-2.0, .885, -.72, .815), (FIRE, .895, -.735, .825), (-1.04, .905, -.78, .84), (-.60, .89, -.795, .84), (-.15, .80, -.79, .84), (.43, .62, -.74, .83), (1.2, .55, -.60, .78), (1.84, .53, -.43, .69), (2.36, .53, -.29, .56), (2.9, .30, -.14, .29), (3.30, .10, .0, .05)]
NN = 14
def nring(s, sd, grow=0., k=1.):
    t, b, w = table(NAC, s); c = (t + b) / 2; h = (t - b) / 2; out = []
    for i in range(NN): a = math.pi / 2 - (i + .5) / NN * math.tau; out.append((sd * NX + (w + grow) * k * math.cos(a), c + (h + grow) * k * math.sin(a), -s))
    return out
def nmid(sd): return lambda s: (sd * NX, ncenter(s))
def ncenter(s): t, b, w = table(NAC, s); return (t + b) / 2

# ---------- 工具 ----------
SOLO = ('marauder_tur', 'marauder_prop', 'marauder_glass', 'marauder_bomb', 'marauder_bayL', 'marauder_bayR', 'marauder_bayL2', 'marauder_bayR2')          # 會轉的、透光的：陰影只看自己
def grime(p):
    """油煙與油漬：排氣管往後拖過短艙側面和翼下、機腹中線的滑油"""
    x, y, s = abs(p.x), p.y, -p.z; k = 1.
    if s > -.95 and abs(abs(x - NX) - .78) < .5 and y < .6: k *= 1 - .45 * math.exp(-((abs(x - NX) - .78) / .22) ** 2) * max(0., 1 - (s + .9) / 4.2)
    if x < .5 and y < -.5 and s > -2: k *= .90
    return k
class Part(Craft):
    """同噴火的 Craft，只換油煙的位置；SOLO 的幾件算陰影時只看自己"""
    def build(self):
        keep = WHOLE[:]
        if self.name in SOLO: WHOLE[:] = self.parts
        try: return super().build()
        finally: WHOLE[:] = keep
    def _vert(self, P, N, I, C, v, n, c, kind, *rest):
        super(Craft, self)._vert(P, N, I, C, v, n, c, kind, *rest); p = V(P[-1]); a = I[-1][3] / 255
        if self.name == 'marauder_hull' and abs(p.x) < .95 and (-p.z < -3.3 and p.y > -.6 or BAY[0] < -p.z < BAY[1] and p.y < .2): a = .6 + .4 * a          # 玻璃後面、彈艙裡面：烤淡一點才看得清楚
        if rest[0] in ENGINE_IDS: a = .5 + .5 * a
        k = 1. if kind == 3 else (.5 + .5 * a) * (grime(p) if self.name not in SOLO else 1.); C[-1] = tuple(x * k for x in C[-1][:3]) + (1.,)
ENGINE_IDS = {81, 83, 85, 87, 89}

def shell(m, polys, cuts, holes, gid, out=.02, inn=.06, inside=CHROME, edge=BARE, see=lambda s: True):
    """雙層的殼：外面是蒙皮縫底的暗色，裡面是底漆（see(s)＝哪一段的裡面看得到要畫）；挖掉的洞看得到厚度"""
    for f in cuts: polys = [r for q in polys for r in clip(q, f)]
    for one in holes: polys = minus(polys, one)
    polys = tidy(stitch(polys)); o = lambda c: c[0] - c[2] * out; i = lambda c: c[0] - c[2] * inn; res = []; E = {}
    for q in polys:
        res.append(([o(c) for c in q], [c[1] for c in q], [GAP] * len(q), PLAIN, gid, True, False)); r = rev(q)
        res.append(([i(c) for c in r], [-c[1] for c in r], [weather(c[0], inside) for c in r], PLAIN, gid, see(-sum(c[0].z for c in q) / len(q)), True))
        for a, b in zip(q, q[1:] + q[:1]): E[(key(a[0]), key(b[0]))] = (a, b)
    res += [([o(b), o(a), i(a), i(b)], None, [edge] * 4, PLAIN, gid, True, True) for e, (a, b) in E.items() if (e[1], e[0]) not in E]
    m.put(res)

def seam(R, cen, i):
    """外形第 i 個頂點從頭到尾連成的線：拿它當接縫，蒙皮剛好切在折線上，不會多出碎片。正的是編號大的那一側"""
    i %= len(R[0]); S = [-r[0][2] for r in R]; n = len(R[0]); W = [V((r[i][0], r[i][1])) for r in R]; C = [V(cen(s)) for s in S]; X = [V((r[(i + 1) % n][0], r[(i + 1) % n][1])) for r in R]
    k = len(S) // 2; d, e = W[k] - C[k], X[k] - C[k]; sg = 1 if d.x * e.y - d.y * e.x > 0 else -1
    def f(x, y, s):
        j = max(0, min(len(S) - 2, sum(1 for v in S if v <= s) - 1)); u = (s - S[j]) / (S[j + 1] - S[j]); c = C[j].lerp(C[j + 1], u); d = W[j].lerp(W[j + 1], u) - c; return sg * (d.x * (y - c.y) - d.y * (x - c.x)) / d.length
    return f
def strip(R, cen, i, j): return [seam(R, cen, i), neg(seam(R, cen, j))]

def pane(m, pts, toward, col, gid, kind=PLAIN, inner=True):
    """單面的平板：朝 toward 那一邊"""
    P = [V(p) for p in pts]; n = V((0, 0, 0)); c = sum(P, V((0, 0, 0))) / len(P)
    for i in range(1, len(P) - 1): n += (P[i] - P[0]).cross(P[i + 1] - P[0])
    if n.dot(V(toward) - c) < 0: P = P[::-1]
    m.put([(P, None, [weather(p, col) for p in P], kind, gid, True, inner)])

def recess(m, rings, toward, cols, gid, cap=True):
    """往裡凹的斷面：一圈一圈往裡走，每一面都朝著看的人（toward）和中間，最後一圈封底"""
    Q = [[V(p) for p in r] for r in rings]; to = V(toward).normalized(); n = len(Q[0]); out = []
    def one(P, col):
        k = V((0, 0, 0)); c = sum(P, V((0, 0, 0))) / len(P)
        for i in range(1, len(P) - 1): k += (P[i] - P[0]).cross(P[i + 1] - P[0])
        if k.length < 1e-9: return
        k.normalize(); w = mid - c; w = (w - to * w.dot(to)).normalized() if (w - to * w.dot(to)).length > 1e-6 else to
        if k.dot(to) + k.dot(w) * .5 < 0: P = P[::-1]
        out.append((P, None, [weather(p, col) for p in P], PLAIN, gid, True, True))
    mid = sum(Q[0], V((0, 0, 0))) / n
    for a, b, col in zip(Q, Q[1:], cols):
        for i in range(n): j = (i + 1) % n; one([a[i], a[j], b[j], b[i]], col)
    if cap: one(Q[-1], cols[-1])
    m.put(out)

def wall(m, s, col, gid, t=.05, k=-.055, door=None, low=None, high=None):
    """隔框：整面封住；door＝(下, 上, 半寬) 開一個門洞"""
    r = ring(s, k)
    if low is not None: r = [(x, max(y, low)) for x, y in r]
    if high is not None: r = [(x, min(y, high)) for x, y in r]
    if not door: slab(m, [(x, y, -s) for x, y in r], t, col, gid, inner=True); return
    a, b, w = door; rt = r[:10]
    for sd in (1, -1):
        q = [(sd * w, b), (sd * w, a)] + [(sd * x, y) for x, y in rt[::-1] if x > w]; slab(m, [(x, y, -s) for x, y in q][::sd], t, col, gid, inner=True)
    for y0, sel in ((b, [p for p in r if p[1] > b and abs(p[0]) <= w * 1.9]), (a, [p for p in r if p[1] < a and abs(p[0]) <= w * 1.9])):
        xs = [min(max(x, -w), w) for x, y in sel]
        if sel: y1 = max(y for x, y in sel) if y0 == b else min(y for x, y in sel); slab(m, [(w, y0, -s), (-w, y0, -s), (-w, y1 * .98, -s), (w, y1 * .98, -s)], t, col, gid, inner=True)

def mgun(m, at, d, L, gid, r=.019, body_=0., jacket=.45):
    """M2 機槍：機匣、散熱套筒、槍管、空的槍口。d＝方向，L＝槍管長"""
    a = V(at); t = V(d).normalized(); u = t.cross(V((0, 1, 0))).normalized(); w = t.cross(u); n = 5
    R = lambda k, q: [a + t * k + (u * math.cos((j + .5) / n * math.tau) + w * math.sin((j + .5) / n * math.tau)) * q for j in range(n)]
    shape(m, [R(0, r * 1.55), R(L * jacket, r * 1.55), R(L * jacket + .01, r), R(L, r), R(L, r * .6), R(L - .10, r * .5)], lambda k, *_: STEEL if k < 1 else STEEL_L if k == 1 else STEEL if k < 3 else STEEL_L if k == 3 else SOOT, gid, STL, hide=(-1,), crease=.5)
    if body_:
        k = V((0, 1, 0)); k = (k - t * k.dot(t)).normalized() * .065; v = u * .038; c = a - t * body_
        shape(m, [[p + v + k, p - v + k, p - v - k, p + v - k] for p in (a, c)], STEEL, gid, STL, flat=True)

def wing_patch(x, s): return noise.noise(V((x * .55, s * .9, 4.)))
def dem(s): t, b, w, ym = table(BODY, s); return b + .50 * (ym - b)          # 橄欖綠和灰色的交界
def coat(x, y, s, n=None):
    if FS[0] < s < FS[5]:
        k = (s - FS[0]) / INCH24; i = int(k); t = (1.05, .95, 1., .93, 1.03, .97, 1.06, .94, 1., .96)[(int(k * 2) * 3 + (x > 0)) % 10]; return mul(BLACK if i % 2 else WHITE, t)
    return GRAY if y < dem(s) else mix(OD, OD_F, .5 + 1.2 * noise.noise(V((x * .8, y * .8, s * .7))))
def brush(): return [rough(aft(f), .02) for f in FS]
def wing_coat(x, y, s, n):
    x = abs(x)
    if WS[0] < x < WS[5]: i = int((x - WS[0]) / INCH24); return mul(BLACK if i % 2 else (WHITE if n.y > 0 else WHITE_U), (1.03, .96, 1.05, .94, 1.)[i])
    if n.y < -.12: return GRAY
    k = s - table(PLAN, min(x, TIP))[1]; return MGREEN if k > -.75 and wing_patch(x, s) > .05 else mix(OD, OD_F, .5 + 1.1 * wing_patch(x * 1.7, s * 1.5))
def nac_coat(x, y, s, n=None):
    return GRAY if y < NY - .36 else mix(OD, OD_F, .5 + noise.noise(V((x, y, s))))

# ---------- 機身 ----------
HS = (-6.205, -5.62, -5.24, -4.80, -4.52, -4.24, -3.57, -2.94, -2.02, -1.04, .4, 1.84, 2.85, 4.10, JOINT)
FUSE = body(HS); NOSE = body((-7.10, -7.04, -6.93, -6.74, -6.5, -6.205)); TS = (JOINT, 6.07, 6.88, 7.30, 8.10, 9.31, 9.62, 9.97, 10.12); TAILF = body(TS)
SILL, POST = .457, -3.57
WSC = over(-4.82, .703, -4.46, SILL)                              # 風擋底邊（側視圖上的斜線）
ROOF = .90
GLAZE = [[WSC, above(SILL), fwd(-4.24)], [aft(-4.24), above(SILL), below(ROOF), fwd(POST)]]
SIDEW = over(-4.12, ROOF, -4.34, SILL)                            # 風擋和側窗之間的斜柱
def round_(x0, s0, r, n=8): return [lambda x, y, s, a=i / n * math.tau: r - (x - x0) * math.cos(a) - (s - s0) * math.sin(a) for i in range(n)]
TURH = round_(0, 4.68, TR + .02) + [above(.5)]
BAYH = [aft(BAY[0]), fwd(BAY[1]), in_(BAY[2]), below(-.3)]

def hull():
    m = Part('marauder_hull'); g, gi = 33, 52; F = FUSE.polys; H = GLAZE + [TURH, BAYH]
    shell(m, F, [], H, g, see=lambda s: s < -3.4 or s > 4.3)
    spl = brush()
    # 蒙皮：一格一格，照三視圖的隔框線；上面三條、側面兩條、機腹一條，相鄰的高低深淺不同
    st = (-6.205, -5.24, -4.24, POST, -2.94, -2.02, -1.04, .40, 1.84, 2.85, 4.10, JOINT); R_ = frings(HS); sq = lambda i, j: strip(R_, fmid, i, j)
    for i, (a, b) in enumerate(zip(st, st[1:])):
        sp = [f for f, v in zip(spl, FS) if a < v < b]; here = [aft(a), fwd(b)]; hole = [h for h, (p, q) in zip(H, ((-4.9, -4.2), (-4.3, -3.5), (4.1, 5.3), (-1.9, 1.8))) if p < b and q > a]
        kd = lambda j: PAINT if (i * 2 + j) % 3 == 0 else PLAIN; u = 4 + i % 2
        plate(m, F, here + sq(-2, 2), coat, g, kd(0), (.003, .0075)[i % 2], .011, hole, sp)
        for sd in (-1, 1):
            j = (sd > 0) + i; q = (lambda a, b: sq(a, b)) if sd > 0 else (lambda a, b: sq(-b, -a))
            plate(m, F, here + q(2, u), coat, g, kd(j), (.007, .002, .005)[j % 3], .011, hole, sp, tone=TONES[(j * 3 + i) % 5])
            plate(m, F, here + q(u, 6), coat, g, kd(j + 1), (.002, .007, .004)[j % 3], .011, hole, sp, tone=TONES[(j * 2 + 1) % 5])
        plate(m, F, here + sq(6, 12), coat, g, kd(1), (.0075, .003)[i % 2], .011, hole, sp)
    # 機鼻玻璃的框：前圈、水平框、上面兩根斜框、下面投彈窗的框；後圈壓在蒙皮上
    N = NOSE.polys; fr = lambda cuts, h=.016: plate(m, N, cuts, FRAME, 3, h=h, gap=0., tone=1., rims=False)
    fr([aft(-6.255)], .012); fr([fwd(-7.0)], .012); fr([aft(-7.0), fwd(-6.25), above(-.108), below(-.072)])
    for k in (1, -1): fr([aft(-7.0), fwd(-6.25), above(-.072), lambda x, y, s, k=k: .024 - abs(x - k * (y + .09)) * .707])
    fr([aft(-6.98), fwd(-6.25), below(-.40), above(-.435)]); fr([aft(-6.9), fwd(-6.25), below(-.435), in_(.018)])
    plate(m, F, [aft(-6.205), fwd(-6.13)], coat, 3, h=.016, gap=0., tone=.9)
    for i in range(8):
        a = (i + .5) / 8 * math.tau; dot(m, FUSE, (.62 * math.cos(a), -.085 + .6 * math.sin(a), -6.165), STEEL_L, 3, .014, base=.016)
    canopy(m, F); nose_room(m); cockpit(m); bay(m); ring_well(m); joint(m)
    for sd in (-1, 1): package(m, sd); stub(m, sd)
    # 外面的小東西：天線柱、測向環的水滴罩、皮托管、方塊天線、加油口、登機把手、航行燈
    shape(m, [[(c * sx, y, 2.76 - (sl + d)) for sx, d in ((0, -a), (1, -a * .3), (1, a * .4), (0, a), (-1, a * .4), (-1, -a * .3))] for y, c, a, sl in ((1.11, .05, .13, 0), (1.17, .045, .11, 0), (1.19, .022, .06, 0), (1.50, .010, .028, .02))], OD, 7)
    shape(m, [[(c * sx, y, 1.60 - d) for sx, d in ((0, -a), (1, -a * .3), (1, a * .4), (0, a), (-1, a * .4), (-1, -a * .3))] for y, c, a in ((-1.10, .04, .11), (-1.27, .035, .09))], GRAY, 7)
    Q = lambda z, r: [(r * math.cos((i + .5) / 8 * math.tau), -1.34 + r * math.sin((i + .5) / 8 * math.tau), z) for i in range(8)]
    shape(m, [Q(z, r) for z, r in ((1.80, .02), (1.76, .07), (1.65, .105), (1.50, .095), (1.30, .045), (1.20, .008))], GRAY, 7)
    cover(m, FUSE, (0, 1.1, -3.25), (.30, .30), lambda x, y, s, n: mul(OD, .9), g, up=.022, n=(0, 1, 0)); lug(m, FUSE, (0, 1.1, -3.52), (.03, .22, .03), STEEL_L, g, n=(0, 1, 0))          # 座艙後面的逃生艙口
    for sd in (-1, 1):
        cover(m, FUSE, (sd * 1.0, .30, 2.4), (.10, .10), GLASS, g, n=(sd, 0, 0), sides=8); cover(m, FUSE, (sd * 1., .35, -3.1), (.16, .12), GLASS, g, n=(sd, .2, 0), cut=.5)
        cover(m, FUSE, (sd * .9, -.25, -5.6), (.18, .13), coat, g, n=(sd, 0, 0), tone=.9); cover(m, FUSE, (sd * 1.05, -.30, 2.30), (.22, .14), coat, g, n=(sd, 0, 0), tone=1.08)
        for s, y in ((-5.0, .2),): chip(m, FUSE, (sd * 1.1, y, s), (.05, .03), BARE, g, n=(sd, y, 0), up=.013)
    cover(m, FUSE, (0, -1, -5.0), (.55, .20), coat, g, n=(0, -1, 0), up=.016); cover(m, FUSE, (0, -1, 3.1), (.40, .28), coat, g, n=(0, -1, 0), up=.016)          # 鼻輪艙門、機腹艙口
    for s in (-5.35, -4.7): lug(m, FUSE, (.22, -.9, s), (.10, .05, .03), STEEL_L, g, n=(0, -1, 0))
    return m

def band(f, w):
    """線兩邊各 w 寬的一條。一定要拆成兩刀：寫成 w－|f| 的話，比蒙皮格子窄的條會整條不見"""
    return [lambda *p: f(*p) + w, lambda *p: w - f(*p)]

def canopy(m, F):
    """座艙的框：風擋中柱、兩側斜柱、側窗中柱、底框、後框；頂上兩扇逃生窗的框"""
    b = lambda cuts, h=.014, c=FRAME: plate(m, F, cuts, c, 3, h=h, gap=0., tone=1., rims=False)
    fr = [WSC, above(SILL), fwd(-4.24)]; b(fr + [in_(.030)])
    for sd in (-1, 1):
        plate(m, F, [WSC, above(SILL), below(ROOF)] + band(lambda x, y, s: abs(x) - .46 - .25 * (s + 4.5), .030) + [neg(SIDEW)], FRAME, 3, h=.014, gap=0., rims=False, tone=1., side=sd)
        plate(m, F, [above(SILL), below(ROOF + .03)] + band(SIDEW, .03), FRAME, 3, h=.016, gap=0., rims=False, tone=1., side=sd)
        plate(m, F, [above(SILL), below(ROOF), aft(-3.83), fwd(-3.785)], FRAME, 3, h=.014, gap=0., rims=False, tone=1., side=sd)
        plate(m, F, [above(SILL - .03), below(SILL + .025), aft(-4.47), fwd(POST + .03)], FRAME, 3, h=.016, gap=0., rims=False, tone=.9, side=sd)
        plate(m, F, [above(SILL), below(ROOF), aft(POST - .035), fwd(POST + .03)], FRAME, 3, h=.016, gap=0., rims=False, tone=.95, side=sd)
        plate(m, F, [above(ROOF - .03), below(ROOF + .035), aft(-4.26), fwd(POST + .03)], FRAME, 3, h=.016, gap=0., rims=False, tone=.95, side=sd)
        for a, e in ((-4.18, -3.92), (-3.88, -3.64)): plate(m, F, [aft(a), fwd(e), above(ROOF + .05), out_(.05)], GLASS, 3, h=.016, gap=0., rims=False, side=sd)
        rod(m, (sd * .28, .80, 4.67), (sd * .10, .90, 4.50), .010, STEEL, n=3)                      # 雨刷
    b(band(WSC, .035) + [above(SILL)], .014); b([aft(-4.27), fwd(-4.205), above(ROOF - .05)], .016)

def glass():
    m = Part('marauder_glass'); g = 3; tint = lambda x, y, s, n: (GLASS_L if n.y + .5 * n.x > .93 or abs(n.x + .62) < .08 else mix(GLASS, GLASS_L, .12)) if s < -6 else mix(GLASS, GLASS_L, .55 if x < 0 and s < -4.3 and abs(x) < .45 else .2 if abs(n.x) < .75 else .05)
    P = lambda src, cuts, t, side=0: plate(m, src, cuts, tint, g, h=-.006, gap=.006, tone=t, side=side, rims=False, both=src is FUSE.polys)
    N = NOSE.polys; here = [fwd(-6.25)]
    P(N, here + [above(-.09), lambda x, y, s: y + .09 - abs(x)], 1.08)
    for sd in (-1, 1): P(N, here + [above(-.09), lambda x, y, s: abs(x) - y - .09], 1., sd); P(N, here + [below(-.42)], 1.02, sd)
    P(N, here + [below(-.09), above(-.415)], .94)
    for sd in (-1, 1):
        q = lambda x, y, s: abs(x) - .46 - .25 * (s + 4.5)
        P(FUSE.polys, GLAZE[0] + [neg(SIDEW), neg(q)], 1.06, sd); P(FUSE.polys, [aft(-4.262), below(ROOF + .03), neg(SIDEW), neg(q)], 1.06, sd); P(FUSE.polys, [WSC, above(SILL), neg(SIDEW), q], .96, sd)
        P(FUSE.polys, [SIDEW, above(SILL), below(ROOF), fwd(-3.80)], 1., sd); P(FUSE.polys, [above(SILL), below(ROOF), aft(-3.80), fwd(POST)], .93, sd)
    return m

def seat(m, x, y, z, w=.42, arm=True):
    block(m, (w, .06, .42), (x, y, z), rgb(0x5a5238), CLOTH); block(m, (w, .58, .05), (x, y + .30, z - .24), rgb(0x4c4f3a), PAINT, rot=(-.12, 0, 0)); block(m, (w * .8, .44, .05), (x, y + .28, z - .20), TAN, CLOTH, rot=(-.12, 0, 0))
    block(m, (w * .5, .20, .05), (x, y + .66, z - .28), rgb(0x3a3630), CLOTH)
    for sd in (-1, 1): block(m, (.04, .30, .03), (x + sd * .10, y + .30, z - .168), ROPE, CLOTH, rot=(-.12, 0, 0))
    block(m, (w * .6, .24, .28), (x, y - .14, z), STEEL, PLAIN)

def nose_room(m):
    """機鼻艙：地板、投彈手的坐墊、諾登瞄準器、活動的 .50 和固定的 .50、彈藥箱；後面是隔框"""
    g = m.fix = 54; wall(m, -5.05, CHROME, g, door=(-.50, .40, .26)); wall(m, -6.16, CHROME, g, .04, -.06, door=(-.56, .40, .47))
    pane(m, [(.50, -.55, 6.45), (-.50, -.55, 6.45), (-.58, -.55, 5.05), (.58, -.55, 5.05)], (0, 2, 5.8), BRONZE, g); pane(m, [(.50, -.55, 6.45), (-.50, -.55, 6.45), (-.30, -.63, 6.4), (.30, -.63, 6.4)], (0, -.5, 9), BRONZE, g)
    block(m, (.36, .10, .36), (.10, -.47, 5.75), rgb(0x5a5238), CLOTH); block(m, (.34, .36, .06), (.10, -.28, 5.54), TAN, CLOTH)
    m.fix = 56; block(m, (.20, .22, .26), (.02, -.38, 6.30), rgb(0x2c2d2c), STL); can(m, (.02, -.27, 6.30), (.02, -.12, 6.32), .085, rgb(0x3c3e3c), STL, 8); rod(m, (.02, -.17, 6.22), (.02, -.10, 6.12), .03, BRASS, PLAIN, 6, (False, True)); rod(m, (.12, -.3, 6.3), (.20, -.28, 6.2), .018, BRASS, n=5, ends=(False, True))
    m.fix = 57; block(m, (.16, .26, .34), (-.42, -.38, 5.70), OD, PAINT); block(m, (.14, .24, .22), (.44, -.36, 5.55), OD, PAINT)
    for k in range(4): a, b = (-.38 + .09 * k, -.24 + .05 * k - .02 * k * k, 5.80 + .14 * k), (-.38 + .09 * (k + 1), -.24 + .05 * (k + 1) - .02 * (k + 1) ** 2, 5.80 + .14 * (k + 1)); rod(m, a, b, .035, BRASS, n=4)          # 彈鏈
    mgun(m, (0, -.06, 6.98), (0, -.10, 1), .68, 57, .021, .62); ball(m, (0, -.075, 7.07), .060, STEEL)
    for p in ((-.16, -.30, 6.94), (.16, -.30, 6.94)): mgun(m, (p[0] * 1.3, -.50, 6.72), (0, 0, 1), .36, 57, .020, .5)
    for sd in (-1, 1):
        m.fix = g; block(m, (.05, .30, .34), (sd * .62, .05, 5.55), INSIDE, PAINT); rod(m, (sd * .55, -.50, 6.15), (sd * .66, .30, 5.10), .018, ALLOY, n=4); can(m, (sd * .50, .28, 5.9), (sd * .44, .28, 5.9), .05, BLACK, PLAIN, 6)

def cockpit(m):
    """座艙：地板、儀表板、兩張椅子、操縱盤、中央操縱台；後面隔框有門洞"""
    g = m.fix = 58; fy = -.28; wall(m, -3.46, CHROME, g, door=(fy, .78, .24)); wall(m, -4.93, CHROME, g, high=.62)
    pane(m, [(.86, fy, 4.93), (-.86, fy, 4.93), (-.92, fy, 3.46), (.92, fy, 3.46)], (0, 3, 4), BRONZE, g)
    pts = [(-.68, .05), (-.72, .38), (-.50, .58), (.50, .58), (.72, .38), (.68, .05)]; slab(m, [(x, y, 4.62) for x, y in pts], .05, rgb(0x2b2c2b), g); block(m, (1.10, .05, .22), (0, .60, 4.70), rgb(0x2b2c2b), CLOTH)
    for x, y, r, c in [(sx * .36 + dx, y, .048, k) for sx in (-1, 1) for dx in (-.11, 0, .11) for y, k in ((.46, 0x8b8a78), (.33, 0x6a6a60))] + [(x, y, .035, 0x8b8a78) for x in (-.10, 0, .10) for y in (.44, .30)]:
        slab(m, [(x + r * math.cos(i / 6 * math.tau), y + r * math.sin(i / 6 * math.tau), 4.56) for i in range(6)][::-1], .01, rgb(c), 59, face=True)
    block(m, (.26, .44, .50), (0, fy + .22, 4.36), rgb(0x33352f), PAINT)
    for i, c in enumerate((BLACK, rgb(0xa23c30), YEL)): x = -.07 + i * .07; rod(m, (x, .16, 4.40), (x, .30, 4.34 + .03 * (i % 3)), .009, STEEL_L, n=3); block(m, (.032, .035, .032), (x, .31, 4.34 + .03 * (i % 3)), c, PLAIN)
    for sd in (-1, 1):
        seat(m, sd * .44, -.02, 3.88); m.fix = g
        rod(m, (sd * .44, fy, 4.36), (sd * .44, .24, 4.30), .024, ALLOY, STL, 5); n = 6
        for i in range(n - 1): a, b = (math.radians(-40 + 260 * j / (n - 1)) for j in (i, i + 1)); rod(m, (sd * .44 + .15 * math.cos(a), .28 + .13 * math.sin(a), 4.28), (sd * .44 + .15 * math.cos(b), .28 + .13 * math.sin(b), 4.28), .014, rgb(0x262523), n=3)
        rod(m, (sd * .44 - .14, .25, 4.28), (sd * .44 + .14, .25, 4.28), .016, rgb(0x262523), n=4); block(m, (.06, .24, .60), (sd * .86, .10, 4.0), INSIDE, PAINT)
    block(m, (.44, .5, .28), (.62, fy + .25, 3.60), OD, PAINT); block(m, (.38, .6, .22), (-.64, fy + .30, 3.58), rgb(0x33352f), PAINT)

def bay(m):
    """彈艙：兩面側壁、天花板（上面就是主翼翼梁）、前後隔框、四支掛架（炸彈另外一個模型，遊戲裡掛上去）、輸油管；四片摺門是另外的部位（door）"""
    a, b, w = BAY; g = m.fix = 60; top = .20; c = (0, -.4, -(a + b) / 2); Z = lambda s: -s; lo = lambda s: -wide_y(s, w) + .03
    for sd in (-1, 1):
        n = 4
        for i in range(n): s0, s1 = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; pane(m, [(sd * w, top, Z(s0)), (sd * w, top, Z(s1)), (sd * w, lo(s1), Z(s1)), (sd * w, lo(s0), Z(s0))], c, mul(CHROME, (.9, 1., .94, 1.04)[i]), g)
        for i in range(5): s = a + (b - a) * (i + .5) / 5; block(m, (.04, top - lo(s) - .02, .05), (sd * (w - .02), (top + lo(s)) / 2, Z(s)), mul(CHROME, 1.15), PLAIN)          # 側壁的隔框
        block(m, (.05, .05, b - a - .02), (sd * (w - .025), -.30, Z((a + b) / 2)), mul(CHROME, 1.15), PLAIN); rod(m, (sd * (w - .07), .08, Z(a)), (sd * (w - .07), .08, Z(b)), .022, COPPER if sd > 0 else STEEL_L, n=5)
    pane(m, [(w, top, Z(a)), (-w, top, Z(a)), (-w, top, Z(b)), (w, top, Z(b))], c, mul(CHROME, .8), g)
    for s in (a, b): pane(m, [(w, top, Z(s)), (-w, top, Z(s)), (-w, lo(s), Z(s)), (0, table(BODY, s)[1] + .03, Z(s)), (w, lo(s), Z(s))], c, mul(CHROME, .92), g); [block(m, (.05, 1.0, .04), (x, -.35, Z(s) + (-.03 if s == a else .03)), mul(CHROME, 1.15), PLAIN) for x in (-.28, .28)]
    for s in (-.72, .62): block(m, (2 * w - .04, .14, .10), (0, top - .07, Z(s)), SPAR, STL)          # 翼梁下緣
    m.fix = 61
    for sd in (-1, 1):
        for s in (-1.05, .85):                                                             # 掛架：直柱、橫檔、掛鉤、彈間的止動桿
            for d in (-.10, .10): block(m, (.05, 1.06, .035), (sd * .46, -.34, Z(s + d)), ALLOY, STL)
            for y in (-.70, -.20):
                block(m, (.045, .05, .24), (sd * .45, y, Z(s)), STEEL_L, STL); block(m, (.05, .09, .07), (sd * .41, y - .02, Z(s)), ENG_BLK, STL); rod(m, (sd * .44, y - .03, Z(s - .09)), (sd * .33, y - .06, Z(s - .09)), .013, STEEL_L, n=3)
    block(m, (.10, .07, b - a - .06), (0, .02, Z((a + b) / 2)), ALLOY, STL)
    for i in range(3): block(m, (.16, .05, .05), (0, -.03, Z(a + .6 + i * 1.15)), STEEL, STL)
    for sd in (-1, 1):
        for s in (a + (b - a) * .25, a + (b - a) * .75): m.fix = 63; rod(m, (sd * (w - .05), -.55, Z(s)), (sd * (w - .03), -wide_y(s, w) + .05, Z(s)), .018, STEEL_L, STL, 5)          # 開門的致動桿（收在艙裡）
# 彈艙門：每邊兩片摺門，照關著的樣子做，原點在絞鏈上。遊戲裡轉：bayL／bayR 外片繞彈艙邊的絞鏈往外翻，bayL2／bayR2 內片往外摺貼在外片上（battle/support_plane.gd 的 doors）
BAY_H, BAY_K = (.595, -1.005), (.285, -1.125)                    # 彈艙邊的絞鏈、兩片中間的絞鏈（離中線、高度）
def door(name, sd, inner):
    m = Part(name); a, b, w = BAY; L = (b - a) / 2; ox, oy = BAY_K if inner else BAY_H
    ends = (BAY_K, (.006, -1.172)) if inner else (BAY_H, BAY_K)
    for i in range(2):
        s0, s1 = a + L * i + .012, a + L * (i + 1) - .012; out = [GRAY, mul(GRAY, .93), mul(GRAY, 1.05)][(i + inner) % 3]; P = [V((sd * (x - ox), y - oy, -s)) for s in (s0, s1) for x, y in ends]
        q = [P[0], P[1], P[3], P[2]]; nn = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
        if nn.y < 0: q = q[::-1]; nn = -nn                          # nn 朝艙裡
        slab(m, [p + nn * .004 for p in q], .020, mul(CHROME, 1.02), 62); slab(m, [p - nn * .016 for p in q], .006, out, 62)          # 內面是底漆，外面是灰漆
        for t in (.1, .37, .63, .9): c = (P[0].lerp(P[2], t), P[1].lerp(P[3], t)); rod(m, c[0].lerp(c[1], .12) + nn * .03, c[0].lerp(c[1], .88) + nn * .03, .014, mul(CHROME, 1.2), n=3)
        m.fix = 63; rod(m, P[0] + nn * .004, P[2] + nn * .004, .016, STEEL, n=4)
    return m
def wide_y(s, w):
    """機身底在離中線 w 的地方有多低（正值）"""
    r = ring(s)[:10]
    for a, b in zip(r[5:], r[6:]):
        if b[0] <= w <= a[0]: return -(a[1] + (b[1] - a[1]) * (a[0] - w) / (a[0] - b[0]))
    return 1.

def ring_well(m):
    """背部砲塔的座圈：齒圈、筒壁、底板。砲塔被打掉以後看得到的就是這個坑"""
    g = m.fix = 64; n = 12; x0, y0, z0 = TUR_AT; D = lambda y, r: [(r * math.cos(i / n * math.tau), y, z0 + r * math.sin(i / n * math.tau)) for i in range(n)]
    shape(m, [D(.90, TR + .035), D(y0 + .015, TR + .035), D(y0 + .015, TR - .02)], STEEL_L, g, caps=(False, False), flip=False, hide=(1,))
    recess(m, [D(y0 + .015, TR + .035), D(y0 + .015, TR - .02), D(.95, TR - .02), D(.95, TR - .07), D(.15, TR - .07)], (0, 1, 0), (STEEL_L, STEEL, STEEL, mul(CHROME, .9), BRONZE), g)
    for i in range(8): a = i / 8 * math.tau; block(m, (.05, .04, .05), ((TR - .045) * math.cos(a), .975, z0 + (TR - .045) * math.sin(a)), BRASS if i % 7 == 0 else STEEL_L, STL)
    block(m, (.20, .30, .28), (.20, .32, z0), OD, PAINT); block(m, (.20, .30, .28), (-.20, .32, z0), OD, PAINT); rod(m, (0, .15, z0 - .2), (0, .7, z0 - .2), .04, STEEL_L, n=6); rod(m, (0, .55, z0 - .2), (.3, .8, z0 - .1), .02, RUBBER, n=4)

def stringers(m, s, d, gid, n=8):
    """斷面：一圈縱梁頭"""
    m.fix = gid
    for i in range(n): a = (i + .5) / n * math.tau; t, b, w, ym = table(BODY, s); x = (w - .10) * math.cos(a); y = ym + ((t - ym) if math.sin(a) > 0 else (ym - b)) * math.sin(a) * (1 - .10 / w); block(m, (.06, .06, .16), (x, y, -s + d), SPAR, STL)

def joint(m):
    """機尾接合面：一圈鉚接的框、縱梁頭、人員通道的隔框、地板、操縱鋼索和氧氣瓶"""
    g = m.fix = 65; s = JOINT; a = [(x, y, -s) for x, y in ring(s, -.02)]; c = [(x, y, -s) for x, y in ring(s, -.14)]
    recess(m, [a, c, [(x, y, z + .15) for x, y, z in c]], (0, 0, -1), (BARE, CHROME), g, False)
    wall(m, s - .17, CHROME, g, .03, -.06, door=(-.55, .62, .30)); wall(m, s - .78, mul(BRONZE, .8), g, .03, -.06)
    stringers(m, s, .02, 65); m.fix = 66; block(m, (1.5, .05, .17), (0, -.56, -s + .09), BRONZE, PAINT)
    for x in (-.42, -.48, .42, .48): rod(m, (x, .30, -s + .3), (x * 1.02, .30, -s - .05), .011, STEEL_L, n=3)
    for sd in (-1, 1): can(m, (sd * .62, -.30, -s + .16), (sd * .62, .12, -s + .16), .075, YEL if sd > 0 else rgb(0x6f8a72), PLAIN, 7); block(m, (.10, .20, .05), (sd * .6, .42, -s + .13), rgb(0x33352f), PAINT)

def package(m, sd):
    """機身兩側的固定機槍莢：上下各一具，水滴形的整流罩、檢修蓋、拋殼口、伸出來的槍管"""
    for (x, y), s0 in (((.80, -.79), -2.64), ((1.02, -.44), -2.30)):
        m.fix = g = 67; sk = FUSE; c0 = sk.at(sd * x, y, s0 + .5); up = c0[1]; p = V((c0[0].x, c0[0].y, 0)) + up * .075; t = V((0, 0, -1)); w = up.cross(t)
        R = lambda s, a, b, e=0.: [p + t * s + w * a * math.cos(q) + up * (b * math.sin(q) + e) for q in ((i + .5) / 8 * math.tau for i in range(8))]
        col = lambda k, x_, y_, s, n: (OD if y > -.6 else mix(OD, GRAY, .6)) if k != 1 else mul(OD, .8)
        shape(m, [R(s0 - .02, .05, .045), R(s0 + .05, .10, .085), R(s0 + .22, .140, .122), R(s0 + .85, .140, .122), R(s0 + 1.10, .11, .09, -.02), R(s0 + 1.30, .03, .02, -.06)], col, g, PAINT)
        mgun(m, p - t * -(s0 + .02), (0, 0, 1), .62, 67, .020)
        q = p + up * .122 + t * (s0 + .52); m.fix = 68
        for d in (-.2, .2): block(m, (.03, .03, .05), tuple(q + t * d + w * .06), STEEL_L, PLAIN)
        z = p - w * .135 * (1 if (w * -1).y < 0 else -1) + t * (s0 + .55) - up * .02; block(m, (.04, .05, .20), tuple(z), DARK, PLAIN)          # 拋殼口

def stub(m, sd):
    """翼根：整流片和斷面。主翼被打掉以後看得到翼肋、前後翼梁、油管、操縱鋼索和襟翼的扭力管"""
    g = 40; A = wing_ring(ROOT, sd); xs = []
    for x, k in ((.80, 1.0), (1.02, 1.04), (ROOT - .004, 1.0)):
        r = wing_ring(x, sd); xs.append([(a, wing_mid(x, .45) + (b - wing_mid(x, .45)) * k, c) for a, b, c in r])
    sk = Skin(xs, .012); fl = lambda p: p
    b = [(sd * ROOT - sd * .004, wing_mid(ROOT, .45) + (y - wing_mid(ROOT, .45)) * .82, z * .97 if z > 0 else z * .955) for x, y, z in A]; c = [(x - sd * .12, y, z) for x, y, z in b]
    m.put([([p[0] - p[2] * .012 for p in q], None, [GAP] * len(q), PLAIN, g, True, False) for q in sk.polys]); recess(m, [xs[-1], b, c], (sd, 0, 0), (BARE, CHROME), 69)
    for a_, b_, kd in ((-1.5, -.35, PAINT), (-.35, .9, PLAIN), (.9, 2.1, PAINT), (2.1, 2.9, PLAIN)):
        for up in (1, -1): plate(m, sk.polys, [aft(a_), fwd(b_)], lambda x, y, s, n: coat(x, .5, s) if n.y > -.3 else GRAY, g, kd, .004, .011, near=lambda q, up=up: sum(v[1].y for v in q) * up > 0)
    m.fix = 69
    for s, h in ((-.62, .22), (1.34, .17)):
        y = wing_mid(ROOT, .45); hh = wing_y(ROOT, s, 1) - wing_y(ROOT, s, -1)
        for k in (1, -1): block(m, (.16, .08, .15), (sd * (ROOT - .05), (wing_y(ROOT, s, 1) + wing_y(ROOT, s, -1)) / 2 + k * (hh / 2 - .11), -s), SPAR, STL)
        block(m, (.10, hh - .2, .03), (sd * (ROOT - .07), (wing_y(ROOT, s, 1) + wing_y(ROOT, s, -1)) / 2, -s), INSIDE, PLAIN)
    ym = wing_mid(ROOT, .45)
    for s, r, c_ in ((-.15, .11, DARK), (.25, .13, DARK), (.72, .12, DARK), (1.72, .06, DARK)): can(m, (sd * (ROOT - .13), ym, -s), (sd * (ROOT - .10), ym, -s), r, c_, PLAIN, 6)          # 翼肋的減輕孔
    for s, y, c_ in ((-.38, .10, COPPER), (-.36, 0, STEEL_L), (1.05, .06, STEEL_L), (1.12, .06, STEEL_L), (1.95, 0, BRASS)): rod(m, (sd * (ROOT - .12), ym + y, -s), (sd * (ROOT + .01), ym + y, -s), .018, c_, n=5, ends=(False, True))

# ---------- 主翼與短艙後半 ----------
AIL = behind(6.60, 1.256, 10.20, 1.16); FLO = behind(4.0, 1.84, 6.55, 1.634); FLI = behind(1.26, 2.08, 2.61, 1.97); FSP = behind(4.16, -.457, 10.20, .147); RSP = behind(1.24, 1.50, 10.20, .73)
def wing(name, sd):
    m = Part(name); g, gf, ga = 14, 23, 31; xs = (ROOT + .004, 2.5, 4.16, 6.0, 7.9, 9.6, 10.2, 10.5, 10.7, 10.8, TIP)
    sk = Skin([wing_ring(x, sd) for x in xs], lambda p: .025 if abs(-p.z - table(PLAN, min(abs(p.x), TIP))[0]) < .01 else .014 if -p.z < table(PLAN, min(abs(p.x), TIP))[1] - .02 else .03); P = sk.polys
    core = soup([wing_ring(x, sd) for x in (ROOT + .004, 4.16, 10.2, 10.7, TIP)], .016, (True, True))[0]
    m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP if abs(q[0][1].x) < .8 else CHROME] * len(q), PLAIN, g, True, False) for q in core])
    up = lambda q: sum(c[1].y for c in q) > 0; dn = lambda q: sum(c[1].y for c in q) <= 0
    nac = [lambda x, y, s: .66 - abs(abs(x) - NX)]; brs = [rough(out_(w), .02) for w in WS]
    def skin(x0, x1, cuts, which, i, hole=(), h=None, gid=g, kd=None, gap=.011): plate(m, P, [out_(x0), in_(x1)] + cuts, wing_coat, gid, (PAINT if i % 3 == 0 else PLAIN) if kd is None else kd, (.003, .0075, .005)[i % 3] if h is None else h, gap, hole, [b for b, w in zip(brs, WS) if x0 < w < x1], near=which, sink=.4 if h else 1.)
    light = [out_(5.99), in_(6.33), fwd(-.44)]
    for w, top in ((up, 1), (dn, -1)):
        hole = [nac + [fwd(-.45 if top > 0 else 2.2)]]; i = top + 1
        for x0, x1 in ((ROOT, NX), (NX, 5.39), (5.39, 7.22), (7.22, 10.2)): i += 1; skin(x0, x1, [neg(FSP)], w, i, hole if x0 < 5 else [light] if x1 == 7.22 else ())
        for x0, x1 in ((ROOT, 2.49), (2.49, 4.17), (4.17, 5.39), (5.39, 6.6), (6.6, 7.83), (7.83, 9.22), (9.22, 10.2)) if top > 0 else ((ROOT, 2.49), (2.49, 4.17), (4.17, 5.39), (5.39, 7.83), (7.83, 10.2)): i += 1; skin(x0, x1, [FSP, neg(RSP)], w, i, hole if top < 0 and 2 < x0 < 4 else ())
        for x0, x1, hg in ((ROOT, 2.61, FLI), (2.61, 4.0, neg(lambda *_: -9)), (4.0, 6.55, FLO), (6.55, 8.4, AIL), (8.4, 10.2, AIL)): i += 1; skin(x0, x1, [RSP, neg(hg)] if x0 != 2.61 else [RSP], w, i, hole if top < 0 and x0 == 2.61 else ())
        skin(10.2, TIP + .1, [fwd(.72)], w, i); skin(10.2, TIP + .1, [aft(.72)], w, i + 1)
        # 襟翼、副翼（布面，看得到肋條）、副翼的調整片
        skin(ROOT, 2.61, [FLI], w, 1, gid=gf, h=.004); skin(4.0, 5.3, [FLO], w, 1, gid=gf, h=.004); skin(5.3, 6.55, [FLO], w, 2, gid=gf, h=.004)
        tab = [out_(6.62), in_(7.42), aft(1.80)]
        for x0, x1 in ((6.6, 8.4), (8.4, 10.2)): skin(x0, x1, [AIL], w, 1, [tab], .003, ga)
        plate(m, P, tab, lambda x, y, s, n: mul(wing_coat(x, y, s, n), .85), ga, h=.003, gap=.006, near=w, sink=.4)
        for x in (7.6, 8.1, 8.7, 9.2, 9.7) if top > 0 else (): plate(m, P, [out_(x - .014), in_(x + .014), AIL, aft(1.30), lambda x_, y, s: table(PLAN, abs(x_))[1] - .08 - s], lambda x_, y, s, n: mul(wing_coat(x_, y, s, n), 1.16), ga, h=.008, gap=0., near=w, tone=1.)
    for x, hg in ((1.9, FLI), (4.5, FLO), (5.9, FLO), (7.1, AIL), (8.5, AIL), (9.8, AIL)):          # 絞鏈托架
        s = next(k / 200 for k in range(0, 500) if hg(x, 0, k / 200) > 0); lug(m, sk, (sd * x, 0, s), (.22, .05, .05), mul(GRAY, .8), g, n=(0, -1, 0))
    # 加油口、檢修蓋、登陸燈、航行燈、皮托管（左翼）、掉漆、機翼上緣的踩踏
    N_ = (0, 1, 0); D_ = (0, -1, 0)
    for x, s, r in ((2.55, .68, .12), (4.02, .68, .12), (4.28, -.25, .07)): cover(m, sk, (sd * x, 0, s), (r, r), mul(OD, .9), g, n=N_, sides=8)
    for x, s, a, b in ((1.8, .2, .18, .12), (5.1, .3, .14, .10), (7.5, .4, .14, .09), (5.0, 1.2, .07, .14)): cover(m, sk, (sd * x, 0, s), (a, b), wing_coat, g, n=D_, tone=.92)
    for x in (4.8, 6.0, 7.2, 8.4): lug(m, sk, (sd * x, 0, .15), (.05, .03, .02), STEEL_L, g, n=D_)
    plate(m, P, light, lambda x, y, s, n: GLASS_L if n.y > -.1 else GLASS, 3, h=.002, gap=.008); can(m, (sd * 6.16, wing_mid(6.16, .05), .36), (sd * 6.16, wing_mid(6.16, .05), .42), .085, rgb(0xd8d4bc), PLAIN, 8)
    bump(m, sk, (sd * 10.45, 1, .22), (sd * 10.55, 1, .50), ((0, .02, .01), (.5, .04, .035), (1, .015, .008)), rgb(0xb0463a) if sd > 0 else rgb(0x4f8a72), 3, n=(sd * .3, .9, 0))
    if sd > 0: y = wing_mid(9.82, .0) - .03; rod(m, (9.82, y, -.15), (9.82, y, .55), .020, STEEL_L, n=5); rod(m, (9.82, y, .55), (9.82, y, .72), .012, BRASS, n=5, ends=(False, True))
    for x, s in ((1.6, .5), (2.3, 1.1), (4.5, .9), (4.4, .1), (8.1, 1.0), (1.7, -.3)): chip(m, sk, (sd * x, 0, s), (rnd.uniform(.03, .10), rnd.uniform(.03, .07)), BARE, g, n=N_, up=.012)
    for x in (1.7, 4.5, 7.0, 9.2): chip(m, sk, (sd * x, wing_mid(x, 0) + .03, table(PLAN, x)[0] + .03), (.03, rnd.uniform(.08, .16)), BARE, g, n=(0, .5, .86), up=.012)
    # 翼根斷面：接頭
    m.fix = 69
    for s in (-.62, 1.34): hh = wing_y(ROOT, s, 1) - wing_y(ROOT, s, -1); [block(m, (.10, .08, .15), (sd * (ROOT + .02), (wing_y(ROOT, s, 1) + wing_y(ROOT, s, -1)) / 2 + k * (hh / 2 - .11), -s), SPAR, STL) for k in (1, -1)]
    nacelle(m, sd); return m

def nacelle(m, sd):
    """短艙後半：防火牆、主輪艙門、排氣管、尾錐。發動機被打掉以後露出防火牆、滑油箱和發動機架的腳座"""
    g = 45; st = (FIRE, -1.04, -.60, -.15, .43, 1.2, 1.84, 2.36, 2.9, 3.30); sk = Skin([nring(s, sd) for s in st], .02, (False, True)); P = sk.polys
    m.put([([c[0] - c[2] * .02 for c in q], [c[1] for c in q], [GAP] * len(q), PLAIN, g, True, False) for q in P]); R_ = [nring(s, sd) for s in st]; cov = lambda i, j: strip(R_, nmid(sd), i, j)
    def skin(a, b, cuts, i, hole=(), gid=g, h=None): plate(m, P, [aft(a), fwd(b)] + cuts, nac_coat, gid, PAINT if i % 3 == 0 else PLAIN, (.003, .0075, .005)[i % 3] if h is None else h, .011, hole, near=lambda q: sum(c[0].y for c in q) / len(q) < .58 or sum(-c[0].z for c in q) / len(q) < .1 or b > 2.4)
    door = [aft(-.92), fwd(1.50), lambda x, y, s: .44 - abs(x - sd * NX), below(-.1)]
    for i, (a, b) in enumerate(((FIRE, -1.04), (-1.04, -.15), (-.15, 1.2), (1.2, 1.84), (1.84, 2.36))):
        for j, (c, d) in enumerate(((1, 4), (4, 9), (9, 12), (12, 15))): skin(a, b, cov(c, d), i + j, [door] if j == 1 and b < 2 else ())
    for c, d in ((1, 4), (4, 9), (9, 12), (12, 15)): skin(2.36, 3.4, cov(c, d), c)
    for k in (-1, 1): plate(m, P, door + [lambda x, y, s: (x - sd * NX) * k], nac_coat, 46, PLAIN, .012, .012, tone=(.94, 1.04)[k > 0]); [lug(m, sk, (sd * NX + k * .47, -.6, s), (.14, .05, .03), STEEL_L, 46, n=(k * .5, -1, 0)) for s in (-.5, 1.0)]
    # 防火牆：不鏽鋼板、加強筋、滑油箱、四個發動機架腳座、管線
    m.fix = 47; R = nring(FIRE, sd, -.02); I1 = nring(FIRE, sd, -.10); I2 = [(x, y, z - .05) for x, y, z in I1]; recess(m, [R, I1, I2], (0, 0, 1), (BARE, ALLOY), 47)
    cx, z = sd * NX, -FIRE
    for a in (45, 135, 225, 315): a = math.radians(a); p = (cx + .52 * math.cos(a), NY + .50 * math.sin(a), z); block(m, (.13, .13, .10), (p[0], p[1], z - .01), STEEL, STL); rod(m, (p[0], p[1], z), (cx + .46 * math.cos(a), NY + .44 * math.sin(a), z + .16), .028, STEEL_L, STL, 5, (False, True))
    for y in (-.25, .50): block(m, (1.2, .03, .03), (cx, y, z - .035), mul(ALLOY, .8), PLAIN)
    can(m, (cx - .22, .42, z - .05), (cx + .22, .42, z - .05), .13, YEL, PLAIN, 8); block(m, (.24, .26, .10), (cx, -.02, z - .01), ENG_BLK, PAINT); block(m, (.16, .12, .08), (cx + .30, -.30, z - .01), rgb(0x6f8a72), PLAIN)
    for x, y, c, r in ((-.30, .16, COPPER, .026), (-.38, .0, COPPER, .018), (.30, .10, RUBBER, .035), (.16, -.42, STEEL_L, .022), (-.14, -.40, BRASS, .016)): rod(m, (cx + x, y, z - .05), (cx + x * 1.05, y - .02, z + .07), r, c, n=5, ends=(False, True))
    # 排氣管：長鼓包，後端露出燒過的管口（左右各一）
    for k in (-1, 1):
        x = cx + k * .84; C = lambda s, r, d=0., q=1.: [(x + k * d + r * math.cos((i + .5) / 7 * math.tau), -.30 + r * q * math.sin((i + .5) / 7 * math.tau), -s) for i in range(7)]
        shape(m, [C(-1.68, .03, -.12), C(-1.45, .11, -.07), C(-1.10, .145, -.03), C(-.88, .135, 0)], lambda kk, *_: mix(OD, GRAY, .5) if kk < 2 else mul(OD, .7), 48, PAINT, hide=(-1,)); shape(m, [C(-.95, .105, .0), C(-.55, .100, .02), C(-.55, .078, .02), C(-.85, .07, .0)], lambda kk, *_: (BURNT, BURNT_L, SOOT, SOOT)[max(kk, 0)], 49, hide=(-1,), crease=.5)
    bump(m, sk, (cx, .9, -1.35), (cx, .9, -.85), ((0, .17, .012), (.2, .19, .03), (1, .17, .01)), OD, 46, n=(0, 1, 0))
    for i in range(3): lug(m, sk, (cx, .9, -1.22 + .13 * i), (.035, .26, .045), DARK, 46, n=(0, 1, 0))          # 短艙頂的百葉
    for a, s in ((60, -1.4), (120, -1.4), ): a = math.radians(a); chip(m, sk, (cx + .9 * math.cos(a), .1 + .9 * math.sin(a), s), (.07, .04), BARE, 46, n=(math.cos(a), math.sin(a), 0), up=.013)
    for s in (-.4, .5): lug(m, sk, (cx, -.8, s), (.20, .10, .03), STEEL_L, 46, n=(0, -1, 0))

# ---------- 發動機 ----------
def engine(name, sd):
    """R-2800：十八汽缸雙排。整流罩前口看得到前排九缸、推桿、點火線圈、減速齒輪箱；上面兩個化油器進氣口，下面滑油冷卻器口，後緣一圈散熱片半開"""
    m = Part(name); g = 50; cx = sd * NX; st = (-3.155, -3.0, -2.7, -2.0, FIRE); sk = Skin([nring(s, sd) for s in st], .02); P = sk.polys; z_ = lambda s: -s
    shell(m, P, [aft(-3.06), fwd(-2.0)], [], g, .016, .045, mul(CHROME, .9))
    shape(m, [nring(-2.90, sd, -.085), nring(-3.08, sd, -.060), nring(-3.145, sd, -.035), nring(-3.165, sd, -.008), nring(-3.13, sd, .012), nring(-3.02, sd, .010)], lambda k, x, y, s, n: mul(CHROME, .7) if k < 1 else BARE if k < 3 else nac_coat(x, y, s), g, caps=(False, False), inner=(0,), flip=True)
    R_ = [nring(s, sd) for s in st]; cov = lambda i, j: strip(R_, nmid(sd), i, j)
    for i, (a, b) in enumerate(((-3.02, -2.62), (-2.62, -2.02))):
        for j, (c, d) in enumerate(((1, 4), (4, 9), (9, 12), (12, 15))): plate(m, P, [aft(a), fwd(b)] + cov(c, d), nac_coat, g, PAINT if (i + j) % 3 == 0 else PLAIN, (.002, .0075)[(i + j) % 2], .011)
    for c in (51, -26, 206, 129):
        a = math.radians(c)
        for s in (-2.9,):
            for e in (-.05, .05): dot(m, sk, (cx + .9 * math.cos(a + e), NY + .9 * math.sin(a + e), s), STEEL_L, g, .016, base=.012)
    # 散熱片：一片一片，後緣張開；縫裡是黑的
    for i in range(13):
        a0, a1 = -70 + i * 24.6, -70 + (i + 1) * 24.6
        if 236 < (a0 + a1) / 2 % 360 < 300: continue
        o = .075; p = [(cx + r * math.cos(math.radians(a)) * 1., 0, 0) for r, a in ()]; q = []
        for s, k in ((-2.01, .012), (FIRE - .01, o)):
            for a in (a0 + .9, a1 - .9): t, b, w = table(NAC, s); a = math.radians(a); q.append((cx + (w + k) * math.cos(a), (t + b) / 2 + ((t - b) / 2 + k) * math.sin(a), -s))
        m.fix = 51; q = [V(v) for v in (q[0], q[1], q[3], q[2])]; c = sum(q, V((0, 0, 0))) / 4; n = (q[1] - q[0]).cross(q[2] - q[0])
        if n.dot(c - V((cx, NY, c.z))) < 0: q = q[::-1]
        slab(m, q, .014, mul(nac_coat(c.x, c.y, -c.z), .92 + .12 * (i % 2)), 51)
    shape(m, [nring(-2.05, sd, -.045), nring(FIRE - .015, sd, -.045)], GAP, 51, hide=(-1, 1))
    # 化油器進氣口（左右各一個大耳朵）和下面的滑油冷卻器口
    O = (OD, mul(OD, 1.08))
    def scoop(px, py, rx, ry, s0, s1, col, tilt, gid, kx=1.):
        n = 10; out = lambda s, kx, ky, dy: [(cx + px + rx * kx * math.cos(q) + tilt * ry * ky * math.sin(q), py + dy + ry * ky * math.sin(q), -s) for q in ((i + .5) / n * math.tau for i in range(n))]; e = (0, 1)[py > 0] * 2 - 1
        shape(m, [out(s0 + .34, .62, .62, -e * .03), out(s0 + .02, .80, .78, 0), out(s0 - .015, .90, .90, 0), out(s0 + .03, 1., 1., 0), out(s0 + .30, 1.05, 1.06, 0), out(s0 + .65, .98, .95, -e * .01), out(s1, .55, .40, -e * .10)], lambda k, x, y, s, nn: SOOT if k < 1 else BARE if k < 3 else (nac_coat(x, y, s) if k % 2 else mul(nac_coat(x, y, s), .93)), gid, PLAIN, hide=(6,))
    for k in (-1, 1): scoop(k * .42, .67, .205, .165, -3.17, -2.06, OD, -k * .45, 52); pane(m, [(cx + k * .42 - .15, .60, 2.95), (cx + k * .42 + .15, .60, 2.95), (cx + k * .42 + .13, .76, 2.95), (cx + k * .42 - .13, .76, 2.95)], (cx, .6, 9), DARK, 52)
    scoop(0, -.56, .36, .175, -3.15, -1.90, GRAY, 0, 53)
    m.fix = 53; slab(m, [(cx - .26, -.66, 2.97), (cx + .26, -.66, 2.97), (cx + .28, -.47, 2.97), (cx - .28, -.47, 2.97)], .02, COPPER, 53)
    for i in range(5): x = cx - .20 + i * .10; slab(m, [(x - .012, -.66, 2.985), (x + .012, -.66, 2.985), (x + .012, -.47, 2.985), (x - .012, -.47, 2.985)], .01, STEEL_L if i % 2 else ALLOY, 53, face=True)
    block(m, (.46, .025, .30), (cx, -.765, 1.88), mul(GRAY, .9), PLAIN, rot=(-.30, 0, 0))          # 冷卻器的出口擋板
    B = [(x, y, 2.16) for x, y, z in nring(-2.16, sd, -.05)]; pane(m, B, (cx, 0, 9), DARK, 85); pane(m, [(x, y, 2.15) for x, y, z in B], (cx, 0, -9), mul(CHROME, .8), 85)          # 汽缸後面的導風板
    m.fix = 86
    for x, y, r, l, c in ((0, .10, .11, .17, STEEL), (-.17, -.10, .075, .13, BLACK), (.17, -.10, .075, .13, BLACK), (0, -.19, .06, .10, BRASS)): can(m, (cx + x, NY + y, 1.93), (cx + x, NY + y, 1.93 - l), r, c, PLAIN, 6)
    core(m, cx); return m

def core(m, cx):
    Y = NY; n = 10; D = lambda s, r: [(cx + r * math.cos((i + .5) / n * math.tau), Y + r * math.sin((i + .5) / n * math.tau), -s) for i in range(n)]; z0, z1 = -2.70, -2.42
    shape(m, [D(-1.92, .30), D(-2.0, .46), D(-2.16, .47), D(-2.22, .30), D(-2.86, .30), D(-2.90, .265), D(-3.02, .235), D(-3.14, .165), D(-3.16, .11), D(-3.26, .10)], lambda k, *_: ENG_GREY if k not in (3, 5, 8) else STEEL_L, 81, crease=.6, hide=(9,))
    for i in range(0, n, 2): a = i / n * math.tau; nut_(m, (cx + .262 * math.cos(a), Y + .262 * math.sin(a), 2.905))
    for row, s in ((0, z0), (1, z1)):
        for i in range(9):
            a = math.radians(90 + i * 40 + row * 20); d = V((math.cos(a), math.sin(a), 0)); u = V((-d.y, d.x, 0)); w = V((0, 0, 1)); c = V((cx, Y, -s)); k = 6 if row == 0 else 5
            R = lambda r, q, e=1.: [c + d * r + (u * math.cos(t) * e + w * math.sin(t)) * q for t in ((j + .5) / k * math.tau for j in range(k))]
            prof = ((.28, .080), (.35, .100), (.37, .080), (.43, .104), (.45, .084), (.50, .118), (.60, .112), (.635, .07)) if row == 0 else ((.28, .08), (.48, .11), (.60, .112), (.635, .07))
            shape(m, [R(*p) for p in prof], lambda j, *_, row=row: (ENG_BLK if j % 2 else STEEL_L) if j < 5 and row == 0 else ALLOY if j < 6 else STEEL_L, 83 if row == 0 else 85, crease=.3, hide=(-1,), skip=lambda q: q.z < -.30)
            if row == 0:
                m.fix = 87
                for k_ in (-1, 1): rod(m, c + d * .26 + u * .045 * k_ + w * .13, c + d * .565 + u * .075 * k_ + w * .085, .015, STEEL_L, n=3)
                block(m, (.06, .20, .09), tuple(c + d * .60 + w * .06), ENG_BLK, PLAIN, rot=(0, 0, a))
    m.fix = 89; N = 9; p = lambda i: (cx + .25 * math.cos(i / N * math.tau), Y + .25 * math.sin(i / N * math.tau), 2.945)
    for i in range(N): rod(m, p(i), p(i + 1), .018, BRASS, n=4)
    for x, y in ((-.12, .15), (.12, .15)): can(m, (cx + x, Y + y, 2.92), (cx + x, Y + y, 3.09), .055, ENG_BLK, PLAIN, 6)          # 兩具磁電機
    can(m, (cx, Y - .17, 2.92), (cx, Y - .17, 3.08), .05, ALLOY, PLAIN, 6)
def nut_(m, p):
    p = V(p); q = [p + V((math.cos(a), math.sin(a), 0)) * .014 for a in (0, 2.094, 4.189)]; t = p + V((0, 0, .018)); m.put([([a, b, t], None, [STEEL_L] * 3, PLAIN, 81, True, True) for a, b in zip(q, q[1:] + q[:1])])

# ---------- 機尾 ----------
def fin_le(y): return table([(.8, 6.39), (1.0, 6.44), (3.58, 7.09), (3.80, 7.19), (4.0, 7.37), (4.12, 7.58), (4.19, 7.92)], y)[0]
def rud_te(y): return table([(1.19, 9.31), (3.0, 8.97), (3.5, 8.81), (3.84, 8.64), (4.05, 8.42), (4.15, 8.22), (4.19, 8.06)], y)[0]
HP = [(.06, 7.25, 9.60), (.50, 7.30, 9.66), (3.60, 7.985, 9.22), (3.84, 8.05, 9.18), (4.05, 8.16, 9.06), (4.20, 8.34, 8.88), (4.27, 8.58, 8.64)]
HGE, RHG = 8.52, 7.96                                            # 升降舵、方向舵的鉸鏈線
def hy(x): return .93 + .128 * max(0., x - .3)                   # 水平尾翼的上反角 7.3 度
WAIST = [aft(6.22), fwd(6.76), above(-.42), below(-.02)]
def tail_coat(x, y, s, n=None):
    """尾翼：舵面是布面，漆色偏綠一點；其他跟機身一樣"""
    return mix(OD, MGREEN, .45) if abs(x) > .2 and s > HGE or abs(x) < .2 and s > RHG else mix(OD, OD_F, .5 + .8 * noise.noise(V((x * .5, y * .5, s * .5))))

def tail():
    m = Part('marauder_tail'); g, gf, gr, gs, ge = 15, 28, 19, 25, 44; F = TAILF.polys
    shell(m, F, [fwd(9.31)], [WAIST], g, see=lambda s: s < 7.2); spl = brush(); R_ = frings(TS); sq = lambda i, j: strip(R_, fmid, i, j)
    gun_ = [aft(9.31)]; m.put([([c[0] - c[2] * .02 for c in q], [c[1] for c in q], [GAP] * len(q), PLAIN, g, True, False) for q in F if sum(-c[0].z for c in q) / len(q) > 9.3])
    for i, (a, b) in enumerate(((JOINT, 6.07), (6.07, 6.88), (6.88, 7.30), (7.30, 8.10), (8.10, 9.31))):
        sp = [f for f, v in zip(spl, FS) if a < v < b]; here = [aft(a), fwd(b)]; k = lambda j: PAINT if (i + j) % 3 == 0 else PLAIN
        plate(m, F, here + sq(-3, 3), coat, g, k(0), (.003, .0075)[i % 2], .011, split=sp)
        for sd in (-1, 1):
            q = (lambda a, b: sq(a, b)) if sd > 0 else (lambda a, b: sq(-b, -a))
            plate(m, F, here + q(3, 5), coat, g, k(1 + (sd > 0)), (.007, .003)[i % 2], .011, split=sp); plate(m, F, here + q(5, 6), coat, g, k(2), (.002, .006)[i % 2], .011, [WAIST] if i < 2 else (), sp)
        plate(m, F, here + sq(6, 12), coat, g, k(1), (.006, .003)[i % 2], .011, [WAIST] if i < 2 else (), sp)
    # 接合面：框、縱梁頭；腰部槍位的地板、後隔框、兩挺 .50（槍口從窗口伸出去）、彈藥箱
    m.fix = 65; s = JOINT; a = [(x, y, -s) for x, y in ring(s, -.02)]; c = [(x, y, -s) for x, y in ring(s, -.14)]; recess(m, [a, c], (0, 0, 1), (BARE,), 65, False)
    stringers(m, s, -.02, 65); wall(m, 7.15, CHROME, 65, .03, -.06, door=(-.30, .55, .24)); pane(m, [(.80, -.50, -5.35), (-.80, -.50, -5.35), (-.62, -.50, -7.15), (.62, -.50, -7.15)], (0, 3, -6), BRONZE, 65)
    for x in (-.42, -.48, .42, .48): rod(m, (x, .30, -s + .03), (x * .9, .32, -7.15), .011, STEEL_L, n=3)
    for sd in (-1, 1):
        m.fix = 66; w = wide(6.49, -.22); mgun(m, (sd * (w - .06), -.20, -6.50), (sd * .92, -.16, -.36), .78, 67, .020, .55); block(m, (.16, .28, .36), (sd * .45, -.34, -5.95), OD, PAINT); block(m, (.10, .06, .22), (sd * (w - .10), -.30, -6.48), STEEL, STL); rod(m, (sd * (w - .10), -.50, -6.48), (sd * (w - .10), -.28, -6.48), .025, STEEL_L, n=5)
        for f in ([above(-.055), below(-.005)], [above(-.435), below(-.385)]): plate(m, F, [aft(6.19), fwd(6.79)] + f, FRAME, 3, h=.016, gap=0., tone=1., side=sd)
        for a_, b_ in ((6.19, 6.24), (6.74, 6.79)): plate(m, F, [aft(a_), fwd(b_), above(-.42), below(-.02)], FRAME, 3, h=.016, gap=0., tone=.9, side=sd)
        bump(m, TAILF, (sd * .9, -.2, 5.98), (sd * .9, -.2, 6.18), ((0, .19, .004), (1, .19, .07)), OD, g, n=(sd, 0, 0))          # 窗前的擋風板
        cover(m, TAILF, (sd * .9, .48, 6.50), (.105, .105), GLASS, g, n=(sd, .3, 0), sides=8)
        # 尾槍手的逃生門：門框、窗、兩個絞鏈
        cover(m, TAILF, (sd * .6, .30, 8.98), (.21, .30), lambda x, y, s, n: mul(OD, 1.05), g, n=(sd, 0, 0), up=.020, cut=.4, frame=.02); cover(m, TAILF, (sd * .6, .47, 8.98), (.15, .09), GLASS, g, n=(sd, 0, 0), up=.030, cut=.4)
        for y in (.48, .14): lug(m, TAILF, (sd * .6, y, 8.74), (.07, .05, .035), STEEL_L, g, n=(sd, 0, 0))
        # 尾槍座：上面兩大片玻璃、下面蒙皮、圓頭
        for a_, b_, t in ((9.33, 9.60, 1.), (9.63, 9.96, 1.1)): plate(m, F, [aft(a_), fwd(b_), above(.47 if b_ < 9.7 else .24), lambda x, y, s: abs(x) - .02], lambda x, y, s, n: GLASS_L if n.y > .75 else mix(GLASS, GLASS_L, .2), 3, h=.004, gap=.006, side=sd, tone=t)
        plate(m, F, [aft(9.31), fwd(9.62), below(.45)], coat, g, PAINT, .004, .011, side=sd); plate(m, F, [aft(9.62), fwd(9.97), below(.22)], coat, g, PLAIN, .007, .011, side=sd)
        mgun(m, (sd * .133, .12, -10.02), (0, 0, -1), .68, 67, .020); m.fix = 66; can(m, (sd * .133, .12, -10.0), (sd * .133, .12, -10.17), .052, rgb(0x4a4638), CLOTH, 7)
    plate(m, F, [aft(9.97)], mul(OD, .8), 66, CLOTH, .004, .004)
    pane(m, [(x, y, -s) for (x, y), s in zip(ring(10.12), [10.12] * 18)], (0, 0, -20), mul(OD, .8), 66, CLOTH, False)
    shape(m, [[(x * k, y, -s) for x, y in ((.16, .80), (.15, 1.03), (.07, h), (-.07, h), (-.15, 1.03), (-.16, .80))] for s, k, h in ((7.5, .9, 1.06), (8.0, 1.1, 1.17), (8.7, 1.1, 1.17), (9.32, .5, .92))], OD, gf)          # 垂直尾翼底下的整流座
    fins(m, gf, gr); [stab(m, sd, gs, ge) for sd in (-1, 1)]
    return m

def fins(m, gf, gr):
    rows = []
    for y, t in ((.80, .155), (1.5, .145), (2.4, .125), (3.2, .10), (3.58, .088), (3.80, .078), (4.0, .062), (4.12, .046), (4.19, .02)):
        le = fin_le(y); c = RHG - .014 - le; h = [(t * .5, y, -(le + c * .06)), (t * .92, y, -(le + c * .28)), (t, y, -(le + c * .58)), (t * .78, y, -(le + c))]; rows.append([(0, y, -le)] + h + [(-x, y, z) for x, y, z in reversed(h)])
    fin = Skin(rows, .014, (True, True)); m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gf, True, False) for q in fin.polys]); P = [q for q in fin.polys if abs(q[0][1].z) < .97]
    le1, le2 = over(6.44 + .28, 1.0, 7.09 + .24, 3.58), over(6.44 + .95, 1.0, 7.09 + .48, 3.58)
    plate(m, P, [le1, below(3.18)], tail_coat, gf, PAINT, .004, .011); plate(m, P, [above(3.18), le1], tail_coat, gf, PAINT, .0075, .011); plate(m, P, [neg(le1), above(3.18)], tail_coat, gf, PLAIN, .006, .011)
    for sd in (-1, 1):
        for a, b, i in ((.9, 1.75, 0), (1.75, 2.5, 1), (2.5, 3.18, 2)): plate(m, P, [neg(le1), le2, above(a), below(b)], tail_coat, gf, PLAIN, (.003, .0075, .002)[i], .011, side=sd); plate(m, P, [neg(le2), above(a), below(b)], tail_coat, gf, PAINT if i == 1 else PLAIN, (.0075, .003, .006)[i], .011, side=sd)
        cover(m, fin, (sd * .1, 1.45, 7.35), (.13, .10), tail_coat, gf, n=(sd, 0, 0), tone=.9); [lug(m, fin, (sd * .1, y, RHG - .03), (.12, .06, .025), STEEL_L, gf, n=(sd, 0, 0)) for y in (1.7, 3.2)]
        for y in (1.6, 2.7, 3.5): chip(m, fin, (sd * .02, y, fin_le(y) + .03), (.03, .12), BARE, gf, n=(sd * .6, 0, .8), up=.012)
    rows = []
    for y, t in ((1.19, .10), (2.0, .105), (3.0, .085), (3.5, .072), (3.84, .060), (4.05, .042), (4.15, .03), (4.19, .012)): te = rud_te(y); c = te - RHG - .014; rows.append([(t, y, -(RHG + .014)), (t * .95, y, -(RHG + .014 + c * .2)), (t * .5, y, -(RHG + .014 + c * .62)), (0, y, -te), (-t * .5, y, -(RHG + .014 + c * .62)), (-t * .95, y, -(RHG + .014 + c * .2)), (-t, y, -(RHG + .014))])
    rud = Skin(rows, lambda p: .03 if abs(p.x) < 1e-4 else min(.012, .6 * abs(p.x)), (True, True)); m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gr, True, False) for q in rud.polys]); Q = rud.polys
    edge = over(9.16, 1.25, 8.76, 2.72); tab = [neg(over(9.13, 1.3, 8.80, 2.70)), below(2.70), above(1.30)]; tab = [lambda x, y, s: s - (9.14 - (y - 1.3) * .243), below(2.70)]
    for a, b in ((1.19, 2.4), (2.4, 3.4), (3.4, 4.3)): plate(m, Q, [above(a), below(b), aft(8.13)], tail_coat, gr, PLAIN, .003, .008, [tab] if a < 2.5 else (), sink=.4); plate(m, Q, [above(a), below(b), fwd(8.13)], tail_coat, gr, PLAIN, .006, .008, sink=.4)
    plate(m, Q, tab, lambda x, y, s, n: mul(tail_coat(x, y, s), .8), gr, PLAIN, .004, .006, sink=.4)
    for i in range(12): y = 1.45 + i * .215; plate(m, Q, [above(y - .013), below(y + .013), aft(8.17), lambda x, yy, s, e=rud_te(y) - (.34 if y < 2.7 else .09): e - s], lambda x, y, s, n: mul(tail_coat(x, y, s), 1.13), gr, PLAIN, .009, gap=0., tone=1., near=lambda q: abs(q[0][1].x) > .7, rims=False)
    shape(m, [[(sx * t * .6, y, -s) for sx, s in ((1, RHG - .03), (1, RHG + .04), (-1, RHG + .04), (-1, RHG - .03))] for y, t in ((1.1, .14), (4.05, .06))], GAP, gr, flat=True)
    lug(m, rud, (.06, 1.9, 8.9), (.20, .03, .03), STEEL_L, gr, n=(1, 0, 0)); m.fix = gr; can(m, (0, 1.36, -9.27), (0, 1.36, -9.33), .025, rgb(0xd8d4bc), PLAIN, 6)

def stab(m, sd, gs, ge):
    rows = []
    for x in (.06, .50, 2.2, 3.60, 3.84, 4.05, 4.20, 4.27):
        le, te = table(HP, x); c = te - le; t = (.058 if x < 3.9 else .05 if x < 4.15 else .03) * c; h = HGE - .012 - le; y = hy(x); f = [(.07 * h, .52), (.42 * h, 1.), (h, .86)]
        rows.append([(sd * x, y, -le)] + [(sd * x, y + t * b, -(le + a)) for a, b in f] + [(sd * x, y, -te)] + [(sd * x, y - t * b, -(le + a)) for a, b in reversed(f)])
    sk = Skin(rows, lambda p: .03 if table(HP, min(abs(p.x), 4.27))[1] + p.z < .01 else .012, (True, True)); P = sk.polys; m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gs, True, False) for q in P])
    col = lambda x, y, s, n: tail_coat(x, y, s) if n.y > -.12 else GRAY; up = lambda q: sum(c[1].y for c in q) > 0; dn = lambda q: not up(q)
    st, mv = [fwd(HGE - .010)], [aft(HGE + .010)]; le1 = behind(.5, 7.58, 3.6, 8.14); tab = [out_(.52), in_(1.72), lambda x, y, s: s - table(HP, min(abs(x), 3.8))[1] + .16]
    for w in (up, dn):
        for i, (a, b) in enumerate(((.06, .50), (.50, 1.5), (1.5, 2.6), (2.6, 3.6), (3.6, 4.4)) if w is up else ((.06, .50), (.50, 2.6), (2.6, 4.4))):
            plate(m, P, st + [out_(a), in_(b), le1], col, gs, PAINT if i == 2 else PLAIN, (.003, .0075)[i % 2], .011, near=w)
            if i in (0, 1, 3) and (w is up or i < 2): plate(m, P, st + [out_(a), in_({0: .5, 1: 2.6 if w is up else 4.4, 3: 4.4}[i]), neg(le1)], col, gs, PLAIN, .006, .011, near=w)
        for a, b in ((.5, 2.3), (2.3, 4.4)): plate(m, P, mv + [out_(a), in_(b)], col, ge, PLAIN, .003, .009, [tab] if a < 1 else (), near=w, sink=.4)
        plate(m, P, tab, lambda x, y, s, n: mul(col(x, y, s, n), .82), ge, PLAIN, .004, .006, near=w, sink=.4)
        for i in range(8 if w is up else 0): x = .9 + i * .40; e = table(HP, x)[1] - (.24 if x < 1.75 else .08); plate(m, P, [out_(x - .013), in_(x + .013), aft(HGE + .10), fwd(e)], lambda x, y, s, n: mul(col(x, y, s, n), 1.13), ge, PLAIN, .009, gap=0., tone=1., near=w, rims=False)
    plate(m, P, [aft(HGE), in_(.5)], col, gs, PLAIN, .005, .009)
    for x in (.9, 2.3, 3.5): lug(m, sk, (sd * x, 0, HGE), (.13, .06, .025), STEEL_L, gs, n=(0, 1, 0)); lug(m, sk, (sd * x, 0, HGE), (.13, .06, .03), STEEL_L, gs, n=(0, -1, 0))
    lug(m, sk, (sd * 1.1, 1, 9.35), (.24, .03, .03), STEEL_L, ge, n=(0, 1, 0))
    for x in (.9, 2.0, 3.1): chip(m, sk, (sd * x, hy(x) + .02, table(HP, x)[0] + .03), (.03, .12), BARE, gs, n=(0, .5, .86), up=.012)

# ---------- 背部砲塔 ----------
def turret():
    """馬丁 250CE 電動砲塔：座圈、圓頂（方圓形的玻璃加框）、兩挺 .50、裡面的機匣和裝甲板。原點＝旋轉軸在座圈面上"""
    m = Part('marauder_tur'); n = 14; g = 70
    def D(y, r, e=2.6, dz=0.): return [(math.copysign(abs(math.cos(a)) ** (2 / e), math.cos(a)) * r, y, math.copysign(abs(math.sin(a)) ** (2 / e), math.sin(a)) * r + dz) for a in ((i + .5) / n * math.tau for i in range(n))]
    shape(m, [D(-.05, .40, 2), D(-.05, .445, 2), D(.0, .46, 2), D(.045, .46, 2), D(.055, .43, 2.3)], lambda k, *_: STEEL if k < 1 else mul(OD, .8) if k == 1 else OD, g, PAINT)
    shape(m, [D(-.26, .34, 2), D(-.05, .38, 2)], mul(CHROME, .8), 71, hide=(1,))
    sk = Skin([D(.05, .425, 2.3), D(.14, .435, 2.5), D(.235, .415, 2.6), D(.305, .345, 2.5), D(.34, .20, 2.2), D(.345, .03, 2)], .014)
    m.put([([c[0] - c[2] * .014 for c in q], [c[1] for c in q], [FRAME] * len(q), PLAIN, 3, True, False) for q in sk.polys]); P = sk.polys
    slot = [lambda x, y, s: .062 - abs(abs(x) - .225), below(.26), fwd(-.1)]; tint = lambda x, y, s, nn: GLASS_L if nn.y > .8 or nn.x + nn.y > 1.15 else mix(GLASS, GLASS_L, .25)
    for sd in (-1, 1):
        for a, b in ((-.6, -.14), (-.14, .14), (.14, .6)): plate(m, P, [aft(a), fwd(b), below(.285), above(.06), out_(.015) if abs(a) > .3 else out_(.1)], tint, 3, h=.004, gap=.016, hole=[slot], side=sd)
        plate(m, P, [above(.285), fwd(.0)], tint, 3, h=.004, gap=.016, side=sd); plate(m, P, [above(.285), aft(.0)], tint, 3, h=.004, gap=.016, side=sd)
        plate(m, P, slot + [above(.06)], DARK, 72, h=-.004, gap=.004, side=sd)
        mgun(m, (sd * .225, .125, .36), (0, .03, 1), .92, 73, .021, .3, .5); m.fix = 73; can(m, (sd * .225, .122, .36), (sd * .225, .125, .47), .045, rgb(0x4a4638), CLOTH, 7)
    m.fix = 71; block(m, (.46, .16, .03), (0, -.17, -.37), STEEL, STL)
    for i in range(6): a = (i + .5) / 6 * math.tau; lug_ = (.445 * math.cos(a), .03, .445 * math.sin(a)); block(m, (.04, .03, .04), lug_, STEEL_L, PLAIN)
    return m

# ---------- 螺旋槳 ----------
def prop():
    """寇蒂斯電動變距四葉槳，直徑 13 呎 6 吋（4.11 公尺，與三視圖量到的 4.07 相符）；從機頭看逆時針轉（繞 +z 正轉）。寬葉片、黑漆、槳尖四吋黃漆"""
    m = Part('marauder_prop'); g = 9; n = 10; D = lambda z, r: [(r * math.cos((i + .5) / n * math.tau), r * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [D(-.16, .10), D(-.16, .135), D(-.10, .165), D(.10, .165), D(.13, .125)], lambda k, *_: STEEL if k % 2 else ALLOY, g, STL); shape(m, [D(.12, .115), D(.15, .115), D(.16, .098), D(.37, .095), D(.46, .070), D(.50, .025)], lambda k, *_: STEEL_L if k < 1 else STEEL if k == 1 else ALLOY if k < 4 else mul(ALLOY, 1.12), g, hide=(-1,))
    for k in range(4):
        cs, sn = ((1, 0), (0, 1), (-1, 0), (0, -1))[k]; turn = lambda p: (p[0] * cs - p[1] * sn, p[0] * sn + p[1] * cs, p[2]); gb = 66 + k * 5
        T = lambda r, y, e=6: [turn((r * math.cos((i + .5) / e * math.tau), y, r * math.sin((i + .5) / e * math.tau))) for i in range(e)]
        shape(m, [T(.090, .10), T(.092, .235), T(.110, .24), T(.108, .29), T(.078, .30), T(.078, .40)], lambda j, *_: ALLOY if j < 1 else STEEL_L if j < 4 else STEEL, gb, hide=(-1,))
        rows = []
        for r, c, t, deg in ((.36, .15, .15, 62), (.80, .31, .062, 46), (1.15, .355, .044, 38), (1.60, .332, .027, 31), (1.955, .205, .015, 26), (2.03, .12, .010, 25), (2.055, .04, .006, 25)):
            a = math.radians(deg); ux, uz = math.cos(a), math.sin(a); f = lambda e, h: turn((-ux * c * e + uz * h * t, r, uz * c * e + ux * h * t)); rows.append([f(.48, 0), f(.28, .5), f(-.12, .44), f(-.52, 0), f(-.12, -.34), f(.28, -.42)])
        shape(m, rows, lambda j, x, y, s, nn: YEL if math.hypot(x, y) > 1.955 else mul(BLACK, (.96, 1.08, 1.16, 1.26, 1.3, 1, 1, 1)[max(j, 0)]), gb, crease=.4, hide=(-1,))
        a, b = rows[1][0], rows[3][0]; rod(m, a, b, .008, STEEL_L, n=3); m.fix = gb; p = turn((.0, .70, .05)); q = [V(turn((x, y, 0))) for x, y in ()]
    return m

# ---------- 炸彈 ----------
def bomb():
    """AN-M64：彈體是鑄鋼的長卵形、尾端收成錐；箱形尾翼＝四片斜撐加四邊的方框；一邊兩個吊耳、對面一個；前後引信各有一具小風車。原點在重心（彈體前緣往後 0.53 公尺，估計）"""
    m = Part('marauder_bomb'); g = 11; n = 11; I = .0254; Z0 = .53; B = rgb(0x5b5c3b); D = lambda z, r, k=n: [(r * math.cos((i + .5) / k * math.tau), r * math.sin((i + .5) / k * math.tau), z) for i in range(k)]; R = 7.1 * I; L = 45. * I; z = lambda d: Z0 - d
    prof = [(.0, .040), (.03, .068), (.10, .115), (.126, .127), (.25, .166), (.38, R), (.82, R), (.93, .158), (.956, .151), (L - .02, .100), (L, .080)]
    shape(m, [D(z(d), r) for d, r in prof], lambda k, *_: YEL if k in (2, 7) else STEEL if k < 1 or k == 9 else mul(B, (1., 1.05, .96)[k % 3]), g, PAINT, crease=.5)
    # 環縫、重心的虛線黃帶
    m.fix = 12
    for i in range(0, 12, 2): a = i / 12 * math.tau; a1 = a + .28; slab(m, [((R + .0035) * math.cos(t), (R + .0035) * math.sin(t), q) for t, q in ((a, .005), (a1, .005), (a1, -.005), (a, -.005))], .002, YEL, 12)
    shape(m, [D(z(.44), R + .004), D(z(.452), R + .004)], mul(B, .7), 12); shape(m, [D(z(.77), R + .004), D(z(.782), R + .004)], mul(B, .7), 12)
    # 吊耳：上面兩個（相距 14 吋）、下面一個
    for y, q in ((1, .1778), (1, -.1778), (-1, .0)):
        m.fix = 13; block(m, (.05, .014, .10), (0, y * (R + .004), q), STEEL, STL)
        P = [(0, y * (R + .004 + .045 * math.sin(t)), q + .032 * math.cos(t)) for t in (i / 3 * math.pi for i in range(4))]
        for a, b in zip(P, P[1:]): rod(m, a, b, .010, STEEL_L, STL, 3)
    # 尾翼：錐筒、四片斜撐、方框
    m.fix = 14; z1 = z(L - .06); zt = z(56.8 * I); za = zt + 13.9 * I; h = 18.9 * I / 2; C = mul(B, 1.12)
    shape(m, [D(za + .005, .135, 8), D(za - .10, .085, 8), D(zt + .09, .062, 8), D(zt + .13, .045, 8)], lambda k, *_: C if k < 2 else SOOT, 14, hide=(-1,))
    for k in range(4):
        a = k * math.pi / 2; c, s = math.cos(a), math.sin(a); T = lambda x, y, zz: (x * c - y * s, x * s + y * c, zz); d = h
        q = [T(.055, .055, za - .01), T(d * .985, d * .985, za - .19), T(d * .985, d * .985, zt), T(.045, .045, zt + .02)]; slab(m, q, .006, mul(C, .94), 15)
        slab(m, [T(d, -d, za - .19), T(d, d, za - .19), T(d, d, zt), T(d, -d, zt)], .006, C, 16 + k % 2)
        slab(m, [T(d + .002, -d * .9, zt + .075), T(d + .002, d * .9, zt + .075), T(d + .002, d * .9, zt + .06), T(d + .002, -d * .9, zt + .06)], .003, mul(C, .75), 18, face=True)
    # 引信
    def vane(z0, sg, k, r):
        m.fix = 17; can(m, (0, 0, z0), (0, 0, z0 + sg * .055), .034, BRASS, PLAIN, 8); can(m, (0, 0, z0 + sg * .055), (0, 0, z0 + sg * .085), .022, STEEL_L, PLAIN, 6)
        for i in range(k): a = i / k * math.tau; c, s = math.cos(a), math.sin(a); w = .011; q = [(c * .015 - s * w, s * .015 + c * w, z0 + sg * .078), (c * r - s * w * 1.6, s * r + c * w * 1.6, z0 + sg * .084), (c * r + s * w * 1.6, s * r - c * w * 1.6, z0 + sg * .066), (c * .015 + s * w, s * .015 - c * w, z0 + sg * .070)]; slab(m, q, .003, ALLOY, 17)
    vane(z(-.0), 1, 4, .062); rod(m, (0, 0, z(L) + .01), (0, 0, zt + .06), .020, STEEL_L, n=6); vane(zt + .055, -1, 4, .055)
    rod(m, (.0, R + .012, .17), (.0, R + .012, -.17), .004, BRASS, n=3)          # 保險鋼絲
    return m

if __name__ == '__main__':
    makers = {'hull': hull, 'glass': glass, 'wingL': lambda: wing('marauder_wingL', 1), 'wingR': lambda: wing('marauder_wingR', -1), 'engL': lambda: engine('marauder_engL', 1), 'engR': lambda: engine('marauder_engR', -1), 'tail': tail, 'tur': turret, 'prop': prop, 'bomb': bomb, 'bayL': lambda: door('marauder_bayL', 1, False), 'bayR': lambda: door('marauder_bayR', -1, False), 'bayL2': lambda: door('marauder_bayL2', 1, True), 'bayR2': lambda: door('marauder_bayR2', -1, True)}
    only = sys.argv[sys.argv.index('--') + 1].split(',') if '--' in sys.argv else list(makers)          # 改一件的時候只做那一件（陰影會缺鄰居，交件前要整批重做）
    models = [makers[k]() for k in only]
    for m in models:
        if m.name not in SOLO: WHOLE.extend(m.parts)
    export(models, 'allies')
