# 英軍噴火戰鬥機 LF Mk IXC（Blender 腳本），1944 年 6 月 6 日諾曼第的樣子：早期圓頭方向舵、機背隆起（不是後來截低機背的水滴罩）、標準圓翼尖、起落架收起。
# 用法：blender --background --python abendrot-godot/tools/blender/spitfire.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 拆成七件，各部位可以單獨打掉：spitfire_eng 發動機艙、hull 機身中段（含座艙、窗框）、wingL／wingR 主翼、tail 尾段、prop 螺旋槳、glass 座艙玻璃（只有玻璃，程式畫成鏤空網點）。
#   除了 prop 原點都相同（推力線上、第 5 號隔框＝防火牆的位置，離估計的重心 0.1 公尺以內），直接疊在一起就對齊；prop 原點在槳轂，放在 PROP_AT。
#   接合面照實機的拆裝面：發動機架鎖在防火牆、主翼鎖在翼根、尾段接在第 19 號隔框。斷面看得到翼梁頭、縱梁頭、操縱鋼索；整流罩前後打通，裡面是一整具梅林 66（merlin()，約 1,300 面）。
# 飛行員的位置（模型裡沒有人）：臀部 (0, -0.24, -1.66)、眼睛 (0, 0.49, -1.66)、頭靠前緣 z -1.85（高 0.36～0.55）；肩膀高度內寬 0.55、座艙口 0.62，罩子頂離眼睛 0.15 公尺。
# 尺寸來源：
#   翼展 11.23 公尺、NACA 2200 系列翼剖面、厚度 13% → 9.4%、安裝角 +2 → -0.5 度、上反角 6 度、第 5 號隔框＝防火牆、第 19 號隔框接尾段：https://en.wikipedia.org/wiki/Supermarine_Spitfire
#   Mk IX 全長 9.47 公尺（31 呎 1 吋）、翼面積 22.48 平方公尺（照三視圖量出來的這一片是 22.8）：https://airpages.ru/eng/uk/spitf9.shtml
#   四葉槳直徑 3.27 公尺、每側六支魚尾排氣管、翼下左右對稱的散熱器、C 翼：https://en.wikipedia.org/wiki/Supermarine_Spitfire_(late_Merlin-powered_variants)
#   輪廓（下面的數字表）與每一條蒙皮接縫、檢修蓋、艙門、鉸鏈、輪艙、槍口的位置，都量自 Mk IXC 三視圖（有比例尺）：https://airpages.ru/eng/uk/spitf9.shtml ；另外對照 Mk VB https://commons.wikimedia.org/wiki/File:Supermarine_Spitfire_Mk_Vb_3-view.svg
#   實機逐部位照片（油箱裝甲蓋板、Aero-Vee 進氣道、卡榫、散熱器、頭靠、門內側的撬棍、圓形後照鏡、反射式瞄準具、右翼根照相槍）：https://ipmsstockholm.se/home/supermarine-spitfire-mk-ix-in-detail
#   實機照片（ML417，1944 年出廠、標準翼尖、登陸日條紋）：https://commons.wikimedia.org/wiki/File:Supermarine_Spitfire_LF9e_G-BJSG_Duxford_2025_01.jpg
#   識別條紋：單發機每條 18 吋（0.457 公尺），五條白黑白黑白，機翼上下兩面與後機身；機身那組離水平尾翼前緣 18 吋：https://en.wikipedia.org/wiki/Invasion_stripes
#   梅林 60 系列：V 型十二汽缸、夾角 60 度、缸徑 137.2 × 行程 152.4 公釐、長 2.253 × 寬 0.782 × 高 1.016 公尺、兩級兩速增壓器、中間冷卻器在第二級和汽缸之間：https://en.wikipedia.org/wiki/Rolls-Royce_Merlin
#   發動機的長相（全黑漆、斜削的長搖臂蓋和紅色廠牌、黃銅點火線管、銀色冷卻水管、橡實形的減速齒輪箱）看 https://commons.wikimedia.org/wiki/File:RR_Merlin_labeled.jpg （單級增壓的型號，後半段不同）
#   Mk IX 的發動機後面抬高、上整流罩才有鼓包：https://ipmsstockholm.se/home/supermarine-spitfire-mk-ix-in-detail
# 取捨：
#   發動機的後半段（兩級增壓器、中間冷卻器、磁電機、化油器彎管、滑油箱）和曲軸的高度沒查到圖面，是估計；汽缸的位置照排氣管排。冷卻水箱查不到可靠的位置，沒有做。
#   E 翼 1944 年春天才開始換裝，登陸日 .303 的 C 翼看起來還是比較多（推論，沒有逐中隊的統計：https://forum.il2sturmovik.com/topic/86003-spitfire-ix-armament-changeover-timeline/ ），所以做 C 翼：每邊一門 20 公厘機砲在內側砲位，外側是封起來的短管；.303 槍口用紅膠布封著。
#   機腹只做副油箱的掛鉤、不掛油箱：查得到 6 月 17 日在 B2 機場掛 45 加侖貼腹油箱的照片，查不到 6 月 6 日的。
#   機翼條紋照 ML417 照片裡和機砲的相對位置定：從翼根整流片外緣（離中線 0.70）往外排到 2.985 公尺。每條刷兩道，深淺不一。
#   第 19 號隔框實機略往前斜，這裡做成垂直的。迷彩分界線是照斜帶估的，不是描圖；座艙內部的小東西、發動機架的尺寸也是看照片估的。
#   不放圓標、編號、尾舵色塊；槳轂罩的天空色和外翼前緣的黃漆是識別色，保留。蒙皮縫比實機寬（約 2 公分），不然遊戲裡看不到。
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boats import *

GREY, GREEN, UNDER = rgb(0x666d6c), rgb(0x474a37), rgb(0x8f9594)          # 海灰、深綠、下面的中海灰
WHITE, BLACK, WHITE_U = rgb(0x89867a), rgb(0x303234), rgb(0xb2ad9f)       # 手刷的條紋：髒灰白、褪掉的黑；下面的白調亮一點，機腹永遠在陰影裡
SKY, YELLOW, RED = rgb(0x8f977e), rgb(0xb0903c), rgb(0x9a4638)
GLASS, GLASS_L, FRAME = rgb(0x4f686c), rgb(0x8fa8aa), rgb(0x545a50)
GAP = rgb(0x34352f)                                  # 蒙皮縫底
BARE, INSIDE, SPAR = rgb(0x868880), rgb(0x66725a), rgb(0x9a9a8c)          # 磨亮的鋁、機身內部的灰綠底漆、翼梁頭
BURNT, BURNT_D, BURNT_L, SOOT = rgb(0x64574b), rgb(0x3b3430), rgb(0x7a6a5b), rgb(0x1d1b1a)    # 燒過的排氣管、管口裡的黑
STEEL_L, ALLOY, COPPER, BRASS = rgb(0x8c8c84), rgb(0x7d8079), rgb(0x9a6240), rgb(0xa88a48)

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
        (0, .400, -.870, .460, -.10, 2.6, 2.3), (.86, .392, -.880, .460, -.10, 2.1, 2.3), (1.30, .43, -.90, .458, -.10, 1.7, 2.3), (1.86, .562, -.902, .450, -.09, 1.55, 2.3), (2.27, .572, -.885, .438, -.08, 1.6, 2.2),
        (2.53, .562, -.868, .428, -.08, 1.68, 2.2), (2.98, .536, -.826, .404, -.07, 1.75, 2.1), (3.44, .508, -.783, .377, -.06, 1.8, 2.1), (3.90, .476, -.730, .343, -.05, 1.8, 2.0), (4.35, .443, -.672, .303, -.04, 1.85, 2.0),
        (4.81, .400, -.612, .266, -.02, 1.9, 2.0), (5.20, .366, -.555, .234, 0, 1.9, 2.0), (5.70, .350, -.492, .165, .02, 1.9, 2.0), (6.195, .340, -.418, .070, .04, 2.0, 2.0)]
ARC = [64, 38, 10, -20, -50, -77]                    # 一圈 13 點：正上一點、左右各六點，機腹是一小段平的（只用一點會尖成船底）。-20 度那一點是上下兩色的分界

def ring(s, grow=0.):
    t, b, w, ym, nt, nb = table(BODY, s); side = []
    for a in ARC:
        r = math.radians(abs(a)); n = nt if a > 0 else nb
        side.append(((w + grow) * math.cos(r) ** (2 / n), ym + ((t - ym + grow) if a > 0 else (b - ym - grow)) * math.sin(r) ** (2 / n)))
    return [(0, t + grow)] + side + [(-x, y) for x, y in reversed(side)]

def hinge_at(x): return .81 + .08 * max(0., min(1., (x - 2.8) / 2.1))    # 副翼鉸鏈在翼弦的幾成

CHORD = (.024, .10, .225, .48)                   # .225 是主翼梁
def wing_ring(x, sd):
    """翼剖面一圈：前緣、上面五點、後緣、下面五點"""
    le, te = table(PLAN, x); c = te - le; k = (x - ROOT) / (TIP - ROOT); inc = math.tan(math.radians(2 - 2.5 * k)); th = .13 - .036 * k
    y0 = -.752 + (x - ROOT) * math.tan(math.radians(6)); up = []; lo = []
    for f in CHORD + (hinge_at(x),):
        cam = .02 / .16 * (.8 * f - f * f) if f < .4 else .02 / .36 * (.2 + .8 * f - f * f)
        t = 5 * th * (.2969 * f ** .5 - .126 * f - .3516 * f * f + .2843 * f ** 3 - .1036 * f ** 4); y = y0 - (f - .25) * c * inc
        up.append((sd * x, y + c * (cam + t), -(le + f * c))); lo.append((sd * x, y + c * (cam - t), -(le + f * c)))
    return [(sd * x, y0 + .25 * c * inc, -le)] + up + [(sd * x, y0 - .75 * c * inc, -te)] + lo[::-1]

# ---------- 蒙皮工具 ----------
# 做法：先有一張完整的外形曲面（soup），蓋板、艙門、條紋都是從這張曲面上「剪」下來的一片（plate），有厚度、四周留縫；
# 縫底下是往內縮一點的芯（core），顏色暗，所以縫是真的凹槽。切割函式吃 (x, y, s)，回傳離切割線幾公尺，正的留下。
rnd = random.Random(9)
CRAFTS = []; WHOLE = []

def key(p): return (round(p.x, 4), round(p.y, 4), round(p.z, 4))
def rev(q): q = list(q); return q[:1] + q[:0:-1]              # 反面：從同一點開始切三角形，正反兩面的摺線才一樣
def lerp(a, b, t): return tuple(p + (q - p) * t for p, q in zip(a, b))

def soup(rings, depth=0., caps=(False, False), crease=.72, wrap=True, fold=False):
    """一圈一圈的點 → 朝外的多邊形；每個角帶 (位置, 平滑法線, 往外推的方向, 往裡能退多少)。fold＝扭的四邊形先沿短對角線切開，芯和蒙皮才會折在同一條線。回傳 (多邊形, 每個面在第幾圈)"""
    R = [[V(p) for p in r] for r in rings]; faces = []; where = []; n = len(R[0])
    for k, (a, c) in enumerate(zip(R, R[1:])):
        for i in range(n if wrap else n - 1):
            j = (i + 1) % n; q = []
            for v in (a[i], a[j], c[j], c[i]):
                if all((v - w).length > 1e-5 for w in q): q.append(v)
            two = [q]
            if fold and len(q) == 4 and abs((q[3] - q[0]).dot((q[1] - q[0]).cross(q[2] - q[0]).normalized())) > .006:
                two = [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if (q[2] - q[0]).length <= (q[3] - q[1]).length else [[q[1], q[2], q[3]], [q[1], q[3], q[0]]]
            for q in two:
                if len(q) > 2: faces.append(q); where.append(k)
    if caps[0]: faces.append(list(R[0])[::-1]); where.append(-1)
    if caps[1]: faces.append(list(R[-1])); where.append(len(R) - 1)
    def area(q):
        t = V((0, 0, 0))
        for i in range(1, len(q) - 1): t += (q[i] - q[0]).cross(q[i + 1] - q[0])
        return t
    mid = [sum(r, V((0, 0, 0))) / n for r in R]; vol = 0.
    for q, k in zip(faces, where): vol += (sum(q, V((0, 0, 0))) / len(q) - (mid[max(k, 0)] if not any(caps) else mid[0])).dot(area(q))
    if vol < 0: faces = [q[::-1] for q in faces]
    N = [area(q) for q in faces]; at = {}
    for q, m in zip(faces, N):
        for v in q: at.setdefault(key(v), []).append(m)
    out = []
    for q, m in zip(faces, N):
        u = m.normalized(); g = []
        for v in q:
            s = V((0, 0, 0)); a = V((0, 0, 0))
            for w in at[key(v)]:
                a += w
                if w.normalized().dot(u) > crease: s += w
            g.append((v, s.normalized(), a.normalized() if a.length > 1e-9 else u, depth(v) if callable(depth) else depth))
        out.append(g)
    return out, where

def clip(q, f, snap=.005):
    h = [f(c[0].x, c[0].y, -c[0].z) for c in q]; h = [0. if abs(v) < snap else v for v in h]; n = len(q)
    if max(h) <= 0: return []
    if min(h) >= 0: return [q]
    out = []
    for i in range(n):
        a, b = h[i], h[(i + 1) % n]
        if a >= 0: out.append(q[i])
        if a * b < 0: out.append(lerp(q[i], q[(i + 1) % n], a / (a - b)))
    return [out] if len(out) > 2 else []

def off(f, d): return lambda x, y, s: f(x, y, s) + d
def neg(f): return lambda x, y, s: -f(x, y, s)

def minus(polys, hole):
    """挖掉一塊（hole 裡每個函式都是正的地方）"""
    out = []
    for q in polys:
        rest = [q]
        for f in hole:
            nxt = []
            for r in rest: out += clip(r, neg(f)); nxt += clip(r, f)
            rest = nxt
    return out

def stitch(polys):
    """挖洞以後，一邊多一個點、另一邊沒有：把點補進邊上，才不會裂開"""
    pts = {key(c[0]): c for q in polys for c in q}; out = []
    for q in polys:
        r = []
        for a, b in zip(q, q[1:] + q[:1]):
            r.append(a); d = b[0] - a[0]; L = d.length_squared; hit = []
            if L < 1e-9: continue
            for k, c in pts.items():
                t = (c[0] - a[0]).dot(d) / L
                if .002 < t < .998 and (a[0] + d * t - c[0]).length < 4e-4: hit.append((t, c))
            r += [c for t, c in sorted(hit, key=lambda h: h[0])]
        out.append(r)
    return out

def tidy(polys):
    out = []
    for q in polys:
        r = []
        for c in q:
            if not r or key(c[0]) != key(r[-1][0]): r.append(c)
        if len(r) > 1 and key(r[0][0]) == key(r[-1][0]): r.pop()
        if len(r) < 3: continue
        t = V((0, 0, 0))
        for i in range(1, len(r) - 1): t += (r[i][0] - r[0][0]).cross(r[i + 1][0] - r[0][0])
        if t.length > 2e-5: out.append(r)
    return out

# ---------- 顏色：褪色、油煙、踩踏 ----------
def weather(p, col, tone=1.):
    """同一片蒙皮裡面的深淺：太陽曬的、手摸的，一塊一塊不一樣"""
    a = noise.noise(V((p.x * 1.6 + 3, p.y * 2.4, p.z * 1.1))); b = noise.noise(V((p.x * 5 + 7, p.y * 5, p.z * 2.2)))
    return mul(col, tone * (1 + .13 * a + .07 * b))

def soot(p):
    """油煙與油漬：排氣管後面往後淡掉的黑煙（到座艙旁邊）、機腹中線的滑油、機砲後面的火藥燻痕"""
    x, y, s = abs(p.x), p.y, -p.z; k = 1.
    if x > .22 and -1.72 < s < 1.7:
        t = max(0., s + .75); k *= 1 - .52 * math.exp(-((y - .07 + .03 * t) / (.10 + .06 * max(t, 0))) ** 2) * (1 - t / 2.45) * min(1, (s + 1.72) / .4)
    if x < .3 and -1.5 < s < 3.2 and y < -.6: k *= 1 - .26 * (1 - x / .3)
    return k

FAN = [(0., 0.)] + [(t, a / 8 * math.tau) for t in (.8, 1.31) for a in range(8)]
def buried(tree, a, b, c, n):
    """這個三角形是不是整面被別的零件蓋住（從每一點往外看，6 公分內都撞到東西）：蓋住的不必畫"""
    u = (b - a).normalized(); w = n.cross(u); k = min(40, max(2, math.ceil(max((b - a).length, (c - a).length, (c - b).length) / .02)))
    ray = [(n * math.cos(t) + (u * math.cos(q) + w * math.sin(q)) * math.sin(t)) for t, q in FAN]; m = (a + b + c) / 3
    for p, q in ((a, b), (b, c), (c, a)):                       # 蒙皮縫一定會跨過某一條邊：沿著邊每 3 公釐往外看一次
        h = math.ceil((q - p).length / .003)
        for i in range(h + 1):
            o = p + (q - p) * (i / h); o = o + (m - o).normalized() * .002 + n * .0006
            if tree.ray_cast(o, n, .06)[0] is None: return False
    for i in range(k + 1):
        for j in range(k + 1 - i):
            p = a + (b - a) * (i / k) + (c - a) * (j / k); p = p + (m - p) * .03 + n * .0006
            for d in ray:
                if tree.ray_cast(p, d, .06)[0] is None: return False
    return True

MERLIN = {53, 55, 56, 58, 60, 61, 63}             # 整流罩裡面發動機的編號：關在筒裡，陰影要烤淡一點才看得清楚
class Craft(Model):
    """每個面自己帶顏色、材質、編號、法線；環境陰影直接烤進頂點顏色（unit.gdshader 對頂點色不另外乘）"""
    def __init__(self, name): super().__init__(name); self.own = {}; self.fix = 1; self.dim = 1.; CRAFTS.append(self)
    def add(self, *a, **k): super().add(*a, **k); p = self.parts[-1]; self.parts[-1] = p[:4] + (self.fix,) + p[5:]
    def put(self, polys):
        """polys：[(點, 法線或 None＝平的, 每點顏色, 材質, 編號, 畫不畫, 是不是斷面裡面的)]"""
        idx = {}; verts = []; faces = []; looks = []
        for P, N, C, kind, gid, show, inner in polys:
            for k in range(1, len(P) - 1):
                t = (0, k, k + 1); f = []
                for i in t:
                    q = key(P[i])
                    if q not in idx: idx[q] = len(verts); verts.append(P[i])
                    f.append(idx[q])
                if len(set(f)) == 3: faces.append(f); looks.append(([N[i] for i in t] if N else None, [C[i] for i in t], kind, gid, show, inner))
        if not faces: return
        self.own[len(self.parts)] = looks; super().add([G(*v) for v in verts], faces, [looks[0][1][0]] * len(verts), 0)
    def build(self):
        mine = self.parts; vs = []; fs = []; self.shut = 0
        for v, f, *_ in mine: n0 = len(vs); vs += v; fs += [[n0 + i for i in t] for t in f]
        cover_ = BVHTree.FromPolygons(vs, fs); seen_ = []
        for i, p in enumerate(mine):
            ok = []
            for k, t in enumerate(p[1]):
                a, b, c = (p[0][j] for j in t); n = (b - a).cross(c - a); ok.append(n.length > 1e-9 and (i not in self.own or self.own[i][k][4]) and not buried(cover_, a, b, c, n.normalized()))
            seen_.append(ok)
        whole = WHOLE if self.name not in ('spitfire_prop', 'spitfire_glass') else mine; dirs = []
        self.around = whole; self.parts = [(p[0], [t for t, k in zip(p[1], seen_[i]) if k]) + tuple(p[2:]) for i, p in enumerate(mine) if i not in self.own]; P, N, I, C, F = super().build(); self.parts = mine
        for i in range(24): z = 1 - (i + .5) / 24; r = math.sqrt(1 - z * z); a = i * 2.39996; dirs.append(V((r * math.cos(a), r * math.sin(a), z)))
        tot = sum(d.z + .2 for d in dirs)
        def tree(parts):
            vs = []; fs = []
            for v, f, *_ in parts: n0 = len(vs); vs += v; fs += [[n0 + i for i in t] for t in f]
            return BVHTree.FromPolygons(vs, fs)
        far, near = tree(whole), tree(mine)
        for i, looks in self.own.items():
            verts, faces = mine[i][:2]; seen = {}
            for f, show, (nn, cc, kind, gid, _, inner) in zip(faces, seen_[i], looks):
                n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])
                if not show or n.length < 1e-9: continue
                n.normalize()
                for k in (0, 2, 1):
                    v = verts[f[k]]; s = G(*nn[k]) if nn else n; q = (f[k], tuple(round(c, 3) for c in cc[k]), gid, kind, round(s.x, 2), round(s.y, 2), round(s.z, 2))
                    if q not in seen: seen[q] = len(P); self._vert(P, N, I, C, v, s, cc[k], kind, gid, near if inner else far, dirs, tot)
                    F.append(seen[q])
        return P, N, I, C, F
    def _vert(self, P, N, I, C, v, n, c, kind, *rest):
        super()._vert(P, N, I, C, v, n, c, kind, *rest); p = V(P[-1]); a = I[-1][3] / 255; a = .72 + .28 * a if self.name == 'spitfire_hull' and abs(p.x) < .37 and p.y > -.5 and 1.05 < -p.z < 2.3 else a; core = self.name == 'spitfire_eng' and rest[0] in MERLIN; k = .85 + .25 * a if core else (.5 + .5 * a) * soot(p) if kind != 3 else 1.; C[-1] = tuple(x * k for x in C[-1][:3]) + (1.,)

TONES = (.90, .95, 1., 1.05, 1.10)
def plate(m, src, cuts, col, gid, kind=PLAIN, h=0., gap=.009, hole=(), split=(), tone=None, side=0, rim=.62, sink=1., bare=False, near=None, rims=None, both=False):
    """從曲面上剪一片蒙皮。cuts 圍出範圍、hole 挖掉的洞（可以好幾個）、split 只換顏色不留縫（迷彩、條紋的邊）；h＝比曲面高多少（矮的不畫側邊，看不到）；both＝背面也畫（玻璃）；side＝只要左（+1）或右（-1）"""
    polys = [q for q in src if (not side or sum(c[0].x for c in q) * side > 0) and (near is None or near(q))]
    for f in cuts: g = off(f, -gap); polys = [r for q in polys for r in clip(q, g)]
    for one in hole: polys = minus(polys, [off(f, gap) for f in one])
    for f in split: polys = [r for q in polys for r in clip(q, f) + clip(q, neg(f))]
    polys = tidy(stitch(polys) if hole or split else polys)
    if not polys: return
    rims = h >= .008 if rims is None else rims
    tone = rnd.choice(TONES) if tone is None else tone; edge = {}; out = []
    up = lambda c: c[0] + c[2] * h; low = lambda c: c[0] - c[2] * (c[3] * sink)
    for q in polys:
        for a, b in zip(q, q[1:] + q[:1]): edge[(key(a[0]), key(b[0]))] = (a, b)
    border = {k for k in edge if (k[1], k[0]) not in edge}; touch = {p for e in border for p in e}
    for q in polys:
        c = sum((v[0] for v in q), V((0, 0, 0))) / len(q); base = col(c.x, c.y, -c.z, q[0][1]) if callable(col) else col
        out.append(([up(v) for v in q], [v[1] for v in q], [weather(v[0], base, tone * (.95 if key(v[0]) in touch else 1.02)) for v in q], kind, gid, True, False))
        out.append((rev(low(v) for v in q), None, [base] * len(q), PLAIN, gid, both, False))
        for a, b in zip(q, q[1:] + q[:1]):
            if (key(a[0]), key(b[0])) in border and (a[2] * h + a[2] * a[3]).length > .002:
                e = BARE if bare else mul(base, rim * tone); out.append(([up(b), up(a), low(a), low(b)], None, [e] * 4, PLAIN, gid, rims, False))
    m.put(out)

def shape(m, rings, col, gid, kind=PLAIN, caps=(True, True), crease=.72, inner=(), flat=False, tone=1., ret=False, flip=False, hide=(), skip=None):
    """一圈一圈接起來的封閉零件。col 可以是函式 (第幾段, x, y, s, 法線) → 顏色或 (顏色, 材質)；第 -1 段是前蓋、最後一段是後蓋。inner＝哪幾段是斷面裡面的，hide＝哪幾段看不到不必畫，skip(平均法線)＝朝那邊的不必畫"""
    polys, where = soup(rings, 0., caps, crease); out = []
    for q, k in zip(polys, where):
        c = sum((v[0] for v in q), V((0, 0, 0))) / len(q); look = col(k, c.x, c.y, -c.z, q[0][1]) if callable(col) else col
        if not isinstance(look[0], tuple): look = (look, kind)
        out.append(([v[0] for v in q], None if flat else [v[1] for v in q], [weather(v[0], look[0], tone) for v in q], look[1], gid, k not in hide and not (skip and skip(sum((v[1] for v in q), V((0, 0, 0))).normalized())), k in inner))
    if flip: out = [(P[::-1], N and [-n for n in N[::-1]], C[::-1], *r) for P, N, C, *r in out]
    if ret: return out
    m.put(out)

def sweep(m, path, w, h, col, gid, mid=None, kind=PLAIN, loop=False):
    """沿折線走的方條（座艙罩的框、鋼索槽）：w＝貼著表面的寬、h＝厚。mid＝往哪個點的反方向是「外面」"""
    P = [V(p) for p in path]; R = []; c = V(mid) if mid else sum(P, V((0, 0, 0))) / len(P)
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); r = p - c; r = (r - t * r.dot(t)).normalized(); b = t.cross(r)
        R.append([p + b * w / 2, p + b * w / 2 + r * h, p - b * w / 2 + r * h, p - b * w / 2])
    shape(m, R, col, gid, kind, flat=True)

def rod(m, a, b, r, col, kind=PLAIN, n=4, ends=(False, False), r2=None):
    """圓桿、圓筒：ends＝哪一頭看得到要畫"""
    a, b = V(a), V(b); t = (b - a).normalized(); u = t.cross(V((0, 1, 0)) if abs(t.y) < .9 else V((1, 0, 0))).normalized(); w = t.cross(u); q = [(math.cos(j / n * math.tau), math.sin(j / n * math.tau)) for j in range(n)]
    shape(m, [[p + (u * x + w * y) * k for x, y in q] for p, k in ((a, r), (b, r if r2 is None else r2))], col, m.fix, kind, crease=.3 if n < 6 else .6, hide=[k for k, e in zip((-1, 1), ends) if not e])

def can(m, a, b, r, col, kind=PLAIN, n=8): rod(m, a, b, r, col, kind, n, (False, True))

def slab(m, pts, thick, col, gid, kind=PLAIN, inner=False, ret=False, face=False):
    """一片平板：pts 是多邊形，往它的背面長 thick 厚。face＝只有正面看得到"""
    P = [V(p) for p in pts]; n = V((0, 0, 0))
    for i in range(1, len(P) - 1): n += (P[i] - P[0]).cross(P[i + 1] - P[0])
    n = n.normalized() * thick; Q = [p - n for p in P]; C = [weather(p, col) for p in P]; k = len(P)
    out = [(P, None, C, kind, gid, True, inner), (rev(Q), None, rev(C), kind, gid, not face, inner)]
    for i in range(k): j = (i + 1) % k; out.append(([P[j], P[i], Q[i], Q[j]], None, [C[j], C[i], C[i], C[j]], kind, gid, not face, inner))
    if ret: return out
    m.put(out)

# ---------- 貼在曲面上的小東西 ----------
class Skin:
    """一張外形曲面，加上「離這裡最近的表面在哪」"""
    def __init__(self, rings, depth, caps=(False, False), fold=False):
        self.polys = soup(rings, depth, caps, fold=fold)[0]; vs = []; fs = []
        for q in self.polys: n0 = len(vs); vs += [c[0] for c in q]; fs.append([n0 + i for i in range(len(q))])
        self.tree = BVHTree.FromPolygons(vs, fs)
    def at(self, x, y, s, n=None):
        """最近的表面點與座標軸：u 沿機身往後、w 沿表面橫向。n＝大概朝哪一面（機翼上下兩面很近，要指定）"""
        p = V((x, y, -s))
        if n is not None:
            d = V(n); h = self.tree.ray_cast(p + d * 1.5, -d); p = h[0] if h[0] is not None else p
        h = self.tree.find_nearest(p); n = h[1].normalized(); u = V((0, 0, -1)); u = (u - n * u.dot(n)).normalized(); return h[0], n, u, n.cross(u)

def cover(m, sk, at, half, col, gid, up=.015, n=None, frame=.012, kind=PLAIN, sides=4, turn=0., cut=.3, tone=None):
    """檢修蓋：外面一圈暗的框縫、裡面一片微微凸起的蓋子。half＝(沿機身, 橫向) 的半長；sides=4 是切角方蓋，更多邊就是圓蓋"""
    p, nn, u, w = sk.at(*at, n); near = lambda q: q[0][1].dot(nn) > .25 and min((c[0] - p).length for c in q) < 1.2 * max(half) + .5
    if turn: c, s = math.cos(turn), math.sin(turn); u, w = u * c + w * s, w * c - u * s
    def walls(g):
        out = []
        if sides == 4:
            for d, r in ((u, half[0]), (w, half[1])):
                for k in (1, -1): out.append(lambda x, y, s, d=d * k, r=r + g: r - (V((x, y, -s)) - p).dot(d))
            if cut:
                r = (half[0] + half[1] - cut * min(half)) / 2 ** .5 + g
                for a in (1, -1):
                    for b in (1, -1): out.append(lambda x, y, s, d=(u * a + w * b).normalized(), r=r: r - (V((x, y, -s)) - p).dot(d))
        else:
            for i in range(sides):
                a = i / sides * math.tau; out.append(lambda x, y, s, d=u * math.cos(a) / half[0] + w * math.sin(a) / half[1]: (1 - (V((x, y, -s)) - p).dot(d)) * min(half) + g)
        return out
    c = col(p.x, p.y, -p.z, nn) if callable(col) else col
    if frame: plate(m, sk.polys, walls(frame), mul(c, .5), gid, h=up - .006, gap=0., tone=1., near=near, sink=.3, rims=False)
    plate(m, sk.polys, walls(0.), col, gid, kind, h=up, gap=0., near=near, sink=.3, tone=tone, rims=sides == 4 and up > .0155)
    return p + nn * up, nn, u, w

def dot(m, sk, at, col, gid, r=.015, h=.008, n=None, base=0.):
    """卡榫、螺絲頭：三角錐，只有兩三個像素大"""
    p, nn, u, w = sk.at(*at, n); p = p + nn * base; q = [p + u * r, p - u * r * .6 + w * r, p - u * r * .6 - w * r]; t = p + nn * (h + .001); C = weather(p, col)
    m.put([([a, b, t], None, [C, C, C], PLAIN, gid, True, False) for a, b in zip(q, q[1:] + q[:1])] + [(rev(q), None, [C] * 3, PLAIN, gid, False, False)])

def lug(m, sk, at, size, col, gid, kind=PLAIN, n=None, up=0., turn=0.):
    """釘在表面的小方塊（鉸鏈、把手、導流片）：size＝(沿機身, 橫向, 高)"""
    p, nn, u, w = sk.at(*at, n)
    if turn: c, s = math.cos(turn), math.sin(turn); u, w = u * c + w * s, w * c - u * s
    a, b, h = size[0] / 2, size[1] / 2, size[2]; lo = [p + u * x + w * y + nn * (up - .008) for x, y in ((-a, -b), (a, -b), (a, b), (-a, b))]; hi = [q + nn * (h + .008) for q in lo]; k = .85
    hi = [p + nn * (up + h) + (q - p - nn * (up + h)) * k for q in hi]; C = [col] * 4
    f = [hi, lo[::-1]] + [[lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]] for i in range(4)]
    if (hi[1] - hi[0]).cross(hi[2] - hi[0]).dot(nn) < 0: f = [q[::-1] for q in f]
    m.put([(q, None, C, kind, gid, i != 1, False) for i, q in enumerate(f)])

def chip(m, sk, at, r, col, gid, n=None, up=.004, k=6):
    """掉漆：一小塊不規則的薄片，露出底下的顏色"""
    p, nn, u, w = sk.at(*at, n); near = lambda q: q[0][1].dot(nn) > .25 and min((c[0] - p).length for c in q) < 1.
    a0 = rnd.random() * 6; walls = []
    for i in range(k):
        a = a0 + i / k * math.tau; q = rnd.uniform(.5, 1.1); walls.append(lambda x, y, s, d=u * math.cos(a) / r[0] + w * math.sin(a) / r[1], q=q: (q - (V((x, y, -s)) - p).dot(d)) * min(r))
    polys = [q for q in sk.polys if near(q)]
    for f in walls: polys = [c for q in polys for c in clip(q, f, .001)]
    polys = tidy(polys); edge = {(key(a[0]), key(b[0])): (a, b) for q in polys for a, b in zip(q, q[1:] + q[:1])}; out = []; hi = lambda c: c[0] + c[2] * up; lo = lambda c: c[0] - c[2] * .004
    for q in polys: out += [([hi(c) for c in q], [c[1] for c in q], [mul(col, rnd.uniform(.92, 1.06))] * len(q), PLAIN, gid, True, False), (rev(lo(c) for c in q), None, [col] * len(q), PLAIN, gid, False, False)]
    out += [([hi(b), hi(a), lo(a), lo(b)], None, [col] * 4, PLAIN, gid, False, False) for e, (a, b) in edge.items() if (e[1], e[0]) not in edge]
    m.put(out)

# 切割函式的簡寫：s 往後、y 往上、|x| 往外
def aft(a): return lambda x, y, s: s - a
def fwd(a): return lambda x, y, s: a - s
def above(a): return lambda x, y, s: y - a
def below(a): return lambda x, y, s: a - y
def out_(a): return lambda x, y, s: abs(x) - a
def in_(a): return lambda x, y, s: a - abs(x)
def over(s0, y0, s1, y1):
    """在 (s0, y0)－(s1, y1) 這條線上面"""
    L = math.hypot(s1 - s0, y1 - y0); return lambda x, y, s: ((y - y0) * (s1 - s0) - (s - s0) * (y1 - y0)) / L
def behind(x0, s0, x1, s1):
    """俯視圖上在 (|x0|, s0)－(|x1|, s1) 這條線後面"""
    L = math.hypot(x1 - x0, s1 - s0); return lambda x, y, s: ((s - s0) * (x1 - x0) - (abs(x) - x0) * (s1 - s0)) / L
def rough(f, k=.012):
    """手刷的邊：每切到一條格線就偏一點"""
    o = rnd.random() * 50; return lambda x, y, s: f(x, y, s) + k * noise.noise(V((x * 9 + o, y * 9, s * 9)))

# ---------- 塗裝 ----------
def band(x, y, z):
    """機背的迷彩：斜斜跨過機身的帶子，回傳第幾段。左右兩側的分界錯開，看得出是斜的"""
    s = -z; return sum(1 for f in CAMO if f(x, y, z) < 0)
CAMO = [lambda x, y, z: -1.30 - .75 * x - .5 * y + .1 * math.sin(6 * y) + z, lambda x, y, z: .32 + .8 * x + .35 * y + .12 * math.sin(7 * x) + z, lambda x, y, z: 5.06 + .5 * x - .30 * (y - .2) + z, lambda x, y, z: 6.12 - .25 * x - .45 * (y - .3) + z]
def top(x, y, z): return (GREEN, GREY)[band(x, y, z) % 2]

def wing_top(x, z):
    """外翼上面的迷彩：左翼灰底綠帶、右翼反過來，翼尖換色"""
    s = -z; a = abs(x); k = WING_CAMO[x > 0]; n = sum(1 for f in k if f(a, s) > 0); return ((GREEN, GREY) if x < 0 else (GREY, GREEN))[n % 2]
WING_CAMO = {True: [lambda a, s: a - 3.55 - .75 * s - .16 * math.sin(3.2 * s), lambda a, s: a - 5.02 + .35 * s], False: [lambda a, s: a - 4.05 + .62 * s - .15 * math.sin(3 * s), lambda a, s: a - 4.95 - .3 * s]}

def bump(m, sk, a, b, prof, col, gid, n=None, kind=PLAIN, mouth=None):
    """鼓包：從 a 到 b（(x, y, s)），prof＝[(走到幾成, 半寬, 高)…]，底貼著曲面。mouth＝前端開口的顏色"""
    rings = []
    for t, hw, h in prof:
        p = [a[i] + (b[i] - a[i]) * t for i in range(3)]; c, nn, u, w = sk.at(*p, n); r = []
        for k, e in ((-1, 0), (-.62, .78), (0, 1), (.62, .78), (1, 0)): q = c + w * hw * k; q2 = sk.at(q.x, q.y, -q.z, n)[0]; r.append(q2 + nn * (h * e - .01 * (e == 0)))
        r += [c + w * hw * .5 - nn * .03, c - w * hw * .5 - nn * .03]; rings.append(r)
    if mouth:
        c = sum(rings[0], V((0, 0, 0))) / 7; f = [c + (q - c) * .72 for q in rings[0]]; d = (rings[1][2] - rings[0][2]); d = d.normalized() * .05; rings = [[q + d for q in f], f] + rings
    base = col; shape(m, rings, (lambda k, x, y, s, nn: mouth if k < 1 else (base(x, y, s, nn) if callable(base) else base)) if mouth else (lambda k, x, y, s, nn: base(x, y, s, nn) if callable(base) else base), gid, kind, skip=lambda q: q.dot(nn) < -.45)

FUSE = Skin([[(x, y, -s) for x, y in ring(s)] for s in (-2.07, -1.88, -1.68, -1.30, -.86, 0, .93, 1.30, 1.86, 2.27, 3.48, 5.20, 5.70, 6.195)], .017)
def shrunk(s, k=-.017): return [(x, y, -s) for x, y in ring(s, k)]
def inset(r, kx, ky, cy, ds): return [(x * kx, cy + (y - cy) * ky, z - ds) for x, y, z in r]
COWL = over(-2.06, -.19, -.60, -.70)                 # 側面整流罩和下整流罩的接縫；下面那片漆機腹色
LINE = over(0, -.09, 5.1, -.195)                     # 機身側面從防火牆一路到尾巴的長接縫

def camo(x, y, s, n=None): return top(x, y, -s)

def engine():
    m = Craft('spitfire_eng'); g, gl, gx, gi = 59, 126, 21, 20; F = FUSE.polys
    # 整流罩底下的殼：前後打通的筒，裡面裝得下一整具發動機；外面那層是蒙皮縫的底
    st = [-2.065, -1.68, -.86, 0]; R = [shrunk(s) for s in st]; a, b = R[0], R[-1]
    tube = [inset(b, .93, .93, -.2, 0), shrunk(-.08, -.032), shrunk(-.86, -.032), shrunk(-1.68, -.032), shrunk(-1.96, -.032), inset(a, .87, .87, 0, 0)]
    shape(m, tube + R + tube[:1], lambda k, x, y, s, n: BARE if k in (0, 4, 5, 9) else mul(INSIDE, 1.5) if k < 4 else GAP, g, caps=(False, False), inner=range(6), flip=True)
    # 上整流罩兩片、左右側片（挖出排氣管的長槽）、下整流罩兩片
    here = [aft(-2.07), fwd(0)]; cam = [rough(lambda x, y, s: CAMO[0](x, y, -s), .02)]
    plate(m, F, here + [above(.16), fwd(-1.72)], camo, g, PAINT, .002, split=cam)
    plate(m, F, here + [above(.16), aft(-1.72)], camo, g, PAINT, .004, split=cam)
    for sd in (-1, 1):
        slot = [aft(-1.725), fwd(-.70), above(.04), below(.17)]
        plate(m, F, here + [below(.16), COWL, fwd(-1.0)], camo, g, PAINT, .0, hole=[slot], split=cam, side=sd)
        plate(m, F, here + [below(.16), COWL, aft(-1.0)], camo, g, PAINT, .003, hole=[slot], split=cam, side=sd)
    low = neg(COWL)
    cover(m, FUSE, (.13, .4, -1.50), (.062, .062), camo, g, sides=8, n=(.3, 1, 0)); cover(m, FUSE, (-.10, .4, -1.02), (.10, .06), camo, g, up=.017, n=(-.2, 1, 0), tone=.92)          # 上面的冷卻水加水口蓋、檢修蓋
    plate(m, F, here + [low, fwd(-1.55)], UNDER, gl, PAINT, .002); plate(m, F, here + [low, aft(-1.55), fwd(-.62)], UNDER, gl, PAINT, .0); plate(m, F, here + [low, aft(-.62)], UNDER, gl, PLAIN, .003)
    # 卡榫：沿著每條接縫上下成對
    for sd in (-1, 1):
        for s in (-2.02, -1.77, -1.30, -1.0, -.68, -.51, -.04):
            for dy in (.036, -.036 if s < -1.75 or s > -.7 else -.15): dot(m, FUSE, (sd * .45, .16 + dy, s), STEEL_L, g, base=.004)
        for s, y in ((-2.03, .02), (-2.03, -.10), (-.035, .03), (-.035, -.12), (-.035, -.27)): dot(m, FUSE, (sd * .45, y, s), STEEL_L, g, base=.004)
        for s in (-1.96, -1.62, -1.26, -.86):
            y = -.19 - .349 * (s + 2.06)
            for dy in (.042, -.042): dot(m, FUSE, (sd * .42, y + dy, s), STEEL_L, g if dy > 0 else gl, base=.004)
        # 排氣管：六支，從槽裡彎出來往後噴，口是空的
        for i in range(6):
            s = -1.665 + i * .163; w = table(BODY, s)[2]; R = []
            for dx, ds, deg, rt, ry in ((-.03, .0, 15, .050, .034), (.040, .055, 50, .044, .038), (.076, .150, 80, .034, .058), (.062, .118, 78, .022, .044)):
                a = math.radians(deg); R.append([(sd * (w + dx - math.sin(a) * rt * math.cos(t)), .104 + ry * math.sin(t), -(s + ds + math.cos(a) * rt * math.cos(t))) for t in ((j + .5) / 6 * math.tau for j in range(6))])
            shape(m, R, lambda k, x, y, q, n, i=i: ((BURNT_D, BURNT_L if i % 2 else BURNT, STEEL_L, SOOT)[max(0, min(k, 3))], STL if k == 1 else PLAIN), gx, crease=.5, hide=(-1,))
        # 進氣鼓包（開口朝前）、滑油散熱的扁鼓包、檢修圓蓋與小方蓋
        bump(m, FUSE, (sd * .26, .34, -.62), (sd * .26, .34, -.28), ((0, .040, .036), (.3, .045, .040), (.7, .028, .022), (1, .006, .0)), camo, g, mouth=DARK)
        bump(m, FUSE, (sd * .45, -.17, -1.56), (sd * .45, -.19, -1.37), ((0, .012, .004), (.18, .032, .022), (.8, .032, .022), (1, .014, .004)), camo, g)
        cover(m, FUSE, (sd * .45, -.33, -1.20), (.075, .075), camo, g, sides=8)
        cover(m, FUSE, (sd * .45, -.10, -.42), (.075, .055), camo, g); dot(m, FUSE, (sd * .45, -.10, -.37), STEEL_L, g, base=.015)
        for at, r in (((sd * .45, .13, -1.95), (.05, .018)), ((sd * .45, -.02, -2.02), (.018, .05)), ((sd * .3, .3, -1.74), (.03, .05)), ((sd * .45, -.24, -.05), (.03, .06)), ((sd * .42, -.40, -1.44), (.07, .02))): chip(m, FUSE, at, r, BARE, g, up=.008)
    # 化油器進氣道（Aero-Vee 濾清器的長型）：圓角方口、唇邊、裡面的綠色百葉擋板
    rows = [(-1.075, .135, -.79, -.955), (-1.06, .150, -.78, -.975), (-.95, .158, -.75, -.992), (-.62, .150, -.77, -.995), (-.3, .125, -.80, -.965), (-.02, .06, -.80, -.895)]
    def duct(s, w, yt, yb, k=1.): c = (yt + yb) / 2; h = (yt - yb) / 2 * k; w *= k; return [(sx * w * a, c + h * b, -s) for sx, a, b in ((1, .6, 1), (1, 1, .45), (1, 1, -.45), (1, .6, -1), (-1, .6, -1), (-1, 1, -.45), (-1, 1, .45), (-1, .6, 1))]
    R = [duct(-.93, *rows[0][1:], .7), duct(-1.07, *rows[0][1:], .78)] + [duct(*r) for r in rows]
    shape(m, R, lambda k, x, y, s, n: (SOOT if k < 1 else BARE if k == 1 else mul(UNDER, 1.12) if k == 2 else UNDER if k < 5 else mul(UNDER, .9)), gi, inner=(-1, 0))
    for y in (-.835, -.875, -.915): block(m, (.19, .012, .02), (0, y, 1.045), INSIDE, PLAIN, rot=(.5, 0, 0))
    m.fix = gi
    for sd in (-1, 1):
        for s in (-.88, -.62, -.36): p = [r for r in rows if r[0] <= s][-1]; block(m, (.012, .024, .024), (sd * (p[1] - .004), -.87, -s), STEEL_L, PLAIN)
    merlin(m); return m

# ---------- 梅林 66 ----------
OIL, OIL_L = rgb(0x44494b), rgb(0x5c6162)            # 發動機的黑漆：本體、搖臂蓋（比實物亮一點，關在整流罩裡才看得出形狀）
C30, S30 = math.cos(math.pi / 6), .5
def crank(z): return -.285 - .033 * (z - .85)        # 曲軸中心的高度：機頭那邊低一點（Mk IX 的發動機後面抬高，才有上整流罩那個鼓包）
def bank(sd, u, v, z): return (sd * (v * S30 + u * C30), crank(z) + v * C30 - u * S30, z)        # 汽缸排的座標：v 離曲軸多遠（往外斜 30 度）、u 往外側多少
CYL = [1.665 - i * .163 for i in range(6)]           # 六個汽缸的位置，和排氣管對齊
Z0, Z1 = .765, 1.760                                 # 汽缸排的後端、前端
def nut(m, at, n, col=STEEL_L, r=.012):
    """螺帽：三角錐"""
    p, n = V(at), V(n).normalized(); u = n.cross(V((0, 0, 1)) if abs(n.z) < .9 else V((1, 0, 0))).normalized(); w = n.cross(u); q = [p + (u * math.cos(a) + w * math.sin(a)) * r for a in (0, 2.094, 4.189)]; t = p + n * .016
    m.put([([a, b, t], None, [col] * 3, PLAIN, 53, True, True) for a, b in zip(q, q[1:] + q[:1])] + [(q[::-1], None, [col] * 3, PLAIN, 53, False, True)])

def merlin(m):
    """整具發動機：拿掉螺旋槳、整個發動機艙被打掉、或從防火牆那一面往裡看的時候看得到。編號：58 本體、63 搖臂蓋、56 進氣、55 點火線、53 銀色的小件、60 減速齒輪箱、61 增壓器"""
    ins = range(-1, 20); down = lambda n: n.y < -.9
    # 曲軸箱和油底殼
    def case(z, w, low): c = crank(z); return [(sx * x * w, c + y, z) for sx, x, y in ((1, .03, .21), (1, .18, .125), (1, .225, .03), (1, .215, -.10), (1, .13, low), (-1, .13, low), (-1, .215, -.10), (-1, .225, .03), (-1, .18, .125), (-1, .03, .21))]
    shape(m, [case(.60, .85, -.24), case(.70, 1.06, -.26), case(.80, 1.06, -.27), case(1.05, 1., -.34), case(1.78, .95, -.15)], lambda k, *_: OIL_L if k == 1 else OIL, 58, inner=ins, skip=down, hide=(-1,))
    for sd in (-1, 1):
        B = lambda u, v, z: bank(sd, u, v, z); up, out = (sd * S30, C30, 0), (sd * C30, -S30, 0)
        # 汽缸體與汽缸頭、銀色的接合凸緣、斜削的長搖臂蓋
        shape(m, [[B(u, v, z) for u, v in ((-.080, .17), (-.080, .405), (-.100, .42), (-.100, .505), (.100, .505), (.100, .42), (.080, .405), (.080, .17))] for z in (Z0, Z1)], OIL, 58, inner=ins)
        shape(m, [[B(u, v, z) for u, v in ((-.114, .496), (-.114, .513), (.114, .513), (.114, .496))] for z in (Z0 - .014, Z1 + .014)], ALLOY, 53, inner=ins)
        lid = lambda z, k, h: [B(u, .510 + (v - .510) * h, z) for u, v in ((-.104 * k, .510), (-.104 * k, .538), (-.050 * k, .585), (.050 * k, .585), (.104 * k, .538), (.104 * k, .510))]
        shape(m, [lid(Z0, .97, .55), lid(Z0 + .04, 1, 1), lid(Z1 - .04, 1, 1), lid(Z1, .97, .55)], OIL_L, 63, inner=ins, crease=.9)
        slab(m, [B(u, v, z) for u, v, z in ((.095, .555, 1.52), (.095, .555, 1.06), (.065, .581, 1.06), (.065, .581, 1.52))][::sd], .010, RED, 63, inner=True, face=True)                 # 搖臂蓋外側的紅色廠牌
        for z in (.80, 1.03, 1.26, 1.49, 1.72): nut(m, B(.108, .512, z), up)
        for u, v in ((-.055, .46), (.055, .46), (-.045, .30), (.045, .30)): nut(m, B(u, v, Z0), (0, 0, -1), ALLOY, .016)
        # 每一缸：排氣口接到排氣管、外側火星塞的引線（從一條黃銅管分出去）；火星塞底下是銀色的冷卻水進水管
        m.fix = 53; block(m, (.035, .050, .92), B(.094, .385, 1.26), ALLOY, PLAIN, rot=(0, 0, -sd * math.pi / 6))
        m.fix = 55; T = lambda z: (sd * .318, crank(z) + .205, z); rod(m, T(.70), T(1.70), .017, BRASS, PLAIN, 5, ends=(False, True))
        for z in CYL:
            m.fix = 21; w = table(BODY, -z)[2]; rod(m, B(.085, .470, z), (sd * (w - .02), .104, z), .045, BURNT, PLAIN, 4)
            m.fix = 55; rod(m, T(z - .06), B(.125, .425, z - .01), .009, ROPE, PLAIN, 3)
        # 進氣歧管伸到每一對汽缸的支管；旁邊是內側火星塞的點火線管
        m.fix = 56
        for z in (.94, 1.26, 1.58): a = V(B(-.095, .455, z)); block(m, (abs(a.x) * 1.1, .050, .13), (a.x * .55, a.y + .012, a.z), ALLOY, PLAIN, rot=(0, 0, sd * .22))
        m.fix = 55; rod(m, (sd * .062, crank(.70) + .515, .72), (sd * .062, crank(1.68) + .515, 1.68), .012, BRASS, PLAIN, 4, ends=(True, True))
        # 後端：凸輪軸的斜傳動軸、磁電機和它的線束；前端：冷卻水出口彎頭
        m.fix = 53; rod(m, (sd * .085, crank(.7) + .10, .695), B(0, .49, .715), .026, ALLOY, PLAIN, 6); block(m, (.11, .07, .06), B(0, .515, .735), ALLOY, PLAIN, rot=(0, 0, -sd * math.pi / 6))
        m.fix = 58; a, b = (sd * .17, -.20, .66), (sd * .325, -.14, .60); can(m, a, b, .055, OIL_L, PLAIN, 6); m.fix = 55; rod(m, b, T(.71), .016, BRASS, PLAIN, 4)
        m.fix = 53; can(m, B(-.03, .45, 1.75), (sd * .165, .225, 1.85), .036, ALLOY, PLAIN, 6)
        # 發動機架的鋼管和腳座
        m.fix = 61; foot = (sd * .285, crank(1.5) - .02, 1.50);
        for p, q, r in ((foot, (sd * .345, -.10, .03), .019), ((sd * .22, crank(.95) - .03, .95), (sd * .33, -.40, .03), .019), ((sd * .335, -.12, .50), (sd * .345, .17, .03), .016)): rod(m, p, q, r, STEEL, n=5, ends=(False, True))
        block(m, (.10, .08, .12), (sd * .25, crank(1.5) - .02, 1.50), OIL_L, PLAIN)
    # V 形中間的進氣總管：從中間冷卻器往前走，前端收小
    def duct(z, w, y0, y1): c = crank(z); return [(sx * w * a, c + y, z) for sx, a, y in ((1, 1, y0), (1, 1, y1 - .025), (1, .6, y1), (-1, .6, y1), (-1, 1, y1 - .025), (-1, 1, y0))]
    shape(m, [duct(.56, .095, .33, .47), duct(.82, .075, .34, .475), duct(1.60, .070, .35, .47), duct(1.68, .045, .36, .44)], ALLOY, 56, inner=ins, crease=.9, skip=down)
    front(m); blower(m)

def front(m):
    """前端：橡實形的減速齒輪箱（黑漆、一圈螺栓）和輸出軸"""
    n = 9
    def disc(z, r, y=0., k=1.): return [(r * math.cos((i + .5) / n * math.tau), y + r * k * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [disc(1.77, .235, -.10, 1.1), disc(1.825, .230, -.095, 1.1), disc(1.93, .180, -.01), disc(1.957, .135), disc(1.995, .130), disc(1.997, .075), disc(2.075, .07)], lambda k, *_: (OIL_L, OIL, OIL_L, STEEL_L, ALLOY, STEEL_L, STEEL_L)[max(k, 0)], 60, inner=range(-1, 10), hide=(-1,))
    for i in range(n): a = i / n * math.tau; nut(m, (.155 * math.cos(a), .155 * math.sin(a), 1.945), (0, 0, 1), r=.014)

def blower(m):
    """後端：兩級增壓器的蝸殼一前一後、上面的中間冷卻器、往上吸氣的化油器彎管、滑油箱"""
    n = 9; Y = -.29
    def disc(z, r, y=Y): return [(r * math.cos((i + .5) / n * math.tau), y + r * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [disc(.62, .18), disc(.56, .245), disc(.47, .25), disc(.42, .195), disc(.36, .235), disc(.27, .24), disc(.23, .18), disc(.13, .12), disc(.131, .095), disc(.17, .08)], lambda k, *_: (ALLOY, STEEL_L, ALLOY, ALLOY, STEEL_L, ALLOY, mul(ALLOY, 1.1), STEEL_L, SOOT, SOOT)[min(max(k, 0), 9)], 61, inner=range(-1, 13), crease=.8, hide=(-1,))
    for i in range(6): a = (i + .5) / 6 * math.tau; nut(m, (.212 * math.cos(a), Y + .212 * math.sin(a), .25), (0, 0, -1), r=.014)
    # 中間冷卻器：方箱、上下蓋、散熱片；一邊是第二級出口接上來的彎管，另一邊是冷卻水管
    m.fix = 56; block(m, (.21, .15, .17), (0, .065, .47), ALLOY, PLAIN); block(m, (.25, .025, .21), (0, .15, .47), STEEL_L, PLAIN); block(m, (.25, .025, .21), (0, -.01, .47), STEEL_L, PLAIN)
    block(m, (.17, .10, .15), (0, -.05, .48), mul(ALLOY, .9), PLAIN)
    for x in (-.06, 0, .06): slab(m, [(x + .010, .01, .381), (x - .010, .01, .381), (x - .010, .135, .381), (x + .010, .135, .381)], .004, STEEL, 61, inner=True, face=True)
    m.fix = 53; rod(m, (-.15, -.20, .32), (-.15, .03, .40), .034, COPPER, PLAIN, 6); rod(m, (-.15, .03, .40), (-.09, .10, .44), .034, COPPER, PLAIN, 5); rod(m, (.10, .10, .42), (.20, -.16, .24), .020, COPPER, PLAIN, 5)
    m.fix = 61; rod(m, (0, Y - .02, .14), (0, Y - .20, .12), .080, ALLOY, PLAIN, 7); block(m, (.19, .13, .15), (0, -.555, .14), OIL_L, PLAIN); block(m, (.13, .16, .12), (0, -.69, .15), ALLOY, PLAIN)
    block(m, (.40, .15, .78), (0, -.665, .72), STEEL, PLAIN, taper=.9)

# ---------- 機身中段 ----------
def keel(k): return lambda x, y, s: y - table(BODY, s)[1] - k
def coat(x, y, s, n=None):
    """機身的顏色：條紋（每條刷兩三道，深淺不一）、機腹、迷彩"""
    if FS[0] < s < FS[5]:
        k = (s - FS[0]) / INCH18; i = int(k); t = (1.05, .95, 1.0, .93, 1.03, .97, 1.06, .94, 1., .96)[(int(k * 2) * 3 + (x > 0)) % 10]
        return mul(BLACK if i % 2 else WHITE, t)
    return UNDER if n is not None and s > 2 and y < table(BODY, s)[1] + .17 else camo(x, y, s)
def brush(): return [rough(aft(f), .016) for f in FS] + [rough(aft(a + INCH18 * .5), .02) for a in FS[:5:2]]

def half(s, y, k=0.):
    """機身在高度 y 的半寬（照折線算，和外殼貼得上）"""
    r = ring(s, k)[:7]
    for a, b in zip(r, r[1:]):
        if b[1] <= y <= a[1]: return a[0] + (b[0] - a[0]) * (a[1] - y) / (a[1] - b[1])
    return r[1][0]

def sill(s): return max(SILL, .36 - .338 * (s - 1.06))
SILL, SHELF = .245, .345                             # 座艙口的邊、後面固定玻璃的下緣
PIT = (1.09, 1.90, 2.28)                             # 座艙前後壁、固定玻璃的後端
FLOOR = -.40

def tub(s):
    """機身芯的一圈（15 點）；座艙那一段的上半圈改成往下挖的槽"""
    r = shrunk(s); h = [(p[0], p[1]) for p in r[:7]]; mid = ((h[1][0] + h[2][0]) / 2, (h[1][1] + h[2][1]) / 2); h = h[:2] + [mid] + h[2:]
    if PIT[0] <= s <= PIT[2]:
        a = s <= PIT[1]; ys = (sill(s) if a else SHELF) - .012; xs = half(s, ys, -.017); f = FLOOR if a else .15; h[:4] = [(0, f), (min(.24, xs - .05), f), (xs - .03, ys), (xs, ys)]
    return [(x, y, -s) for x, y in h] + [(-x, y, -s) for x, y in reversed(h[1:])]

def hull_mid():
    m = Craft('spitfire_hull'); g, gt, gf, gi = 33, 40, 165, 52; F = FUSE.polys; cams = [rough(lambda x, y, s, f=f: f(x, y, -s), .02) for f in CAMO[1:3]]
    st = [.0005, .93, PIT[0] - .001, PIT[0], 1.40, PIT[1], PIT[1] + .001, PIT[2], PIT[2] + .001, 3.48, JOINT - .0005]; R = [tub(s) for s in st]; a, b = R[0], R[-1]
    R = [inset(a, .86, .86, -.2, .07), inset(a, .92, .915, -.2, 0)] + R + [inset(b, .88, .90, -.09, 0), inset(b, .80, .82, -.09, -.13)]; last = len(R) - 1
    def look(k, x, y, s, n):
        if k in (-1, 0, last, last - 1): return INSIDE
        if k in (1, last - 2): return BARE
        pit = PIT[0] - .01 < s < PIT[2] + .01 and abs(x) < half(min(max(s, PIT[0]), PIT[2]), .24) - .02 and y > FLOOR - .01
        return mul(INSIDE, .62 if n.y > .7 and y < 0 else .9) if pit and (n.y > .5 or n.x * x < 0 or abs(n.z) > .7) else GAP
    shape(m, R, look, g, inner=(-1, 0, 1, last - 2, last - 1, last), crease=.8)
    here = [aft(0), fwd(JOINT)]; hole = [[aft(1.06), fwd(1.915), above(SILL), over(1.06, .36, 1.40, SILL)], [aft(1.89), fwd(2.295), above(SHELF)]]
    # 上油箱的裝甲蓋板：比旁邊高一階，正中再貼一片外掛鋼板
    plate(m, F, here + [fwd(.93), LINE], coat, gt, PAINT, .012, split=cams, tone=.96)
    plate(m, F, here + [aft(.05), fwd(.88), in_(.27), above(.1)], coat, gt, PLAIN, .026, split=cams, tone=1.05)
    cover(m, FUSE, (.06, .4, .15), (.07, .07), STEEL_L, gt, up=.036, sides=8); dot(m, FUSE, (.06, .4, .15), BRASS, gt, r=.03, base=.036)          # 加油口
    for s in (.07, .24, .42, .60, .86):
        for x in (-.245, .245): dot(m, FUSE, (x, .33, s), STEEL_L, gt, .012, base=.026)
    brushes = brush()
    for sd in (-1, 1):
        for s in (.03, .30, .58, .82): dot(m, FUSE, (sd * .46, -.06, s), STEEL_L, gt, .012, base=.012)
        plate(m, F, here + [fwd(.87), neg(LINE), above(-.62)], coat, g, PLAIN, .0, split=cams, side=sd)
        plate(m, F, [aft(.93), fwd(1.40), LINE], coat, g, PAINT, .002, hole=hole, split=cams, side=sd)
        plate(m, F, [aft(.87), fwd(1.854), neg(LINE), above(-.62)], coat, g, PAINT, .003, split=cams, side=sd)
        plate(m, F, [aft(1.40), fwd(1.854), LINE], coat, g, PLAIN, .012 if sd > 0 else .0, gap=.015, hole=hole, side=sd, tone=1.08 if sd > 0 else .95)
        plate(m, F, [aft(1.854), fwd(2.286), LINE], coat, g, PLAIN, .004, hole=hole, side=sd)
        plate(m, F, [aft(1.854), fwd(2.70), neg(LINE), keel(.10)], coat, g, PLAIN, .0, split=[brushes[0]], side=sd)
        for a, b, k, h in ((2.286, 2.70, PAINT, .0), (2.70, 3.10, PLAIN, .003), (3.10, 3.48, PAINT, .0)): plate(m, F, [aft(a), fwd(b), LINE, below(.41)], coat, g, k, h, split=brushes + [keel(.17)], side=sd)
        for a, b, h in ((2.70, 3.30, .003), (3.30, 3.87, .0), (3.87, 4.69, .004), (4.69, JOINT, .001)): plate(m, F, [aft(a), fwd(b), neg(LINE), keel(.10)], coat, g, PAINT if h in (.0, .001) else PLAIN, h, split=brushes + [keel(.17)] + cams[1:], side=sd)
        for a, b, h in ((3.48, 3.87, .004), (3.87, 4.28, .001), (4.28, 4.69, .004), (4.69, JOINT, .0)): plate(m, F, [aft(a), fwd(b), LINE, below(.245)], coat, g, PAINT if h < .002 else PLAIN, h, split=brushes + cams[1:], side=sd)
    for a, b, y, h in ((PIT[2], 2.70, .41, .003), (2.70, 3.48, .41, .0), (3.48, 4.28, .245, .003), (4.28, JOINT, .245, .0)): plate(m, F, [aft(a), fwd(b), above(y)], coat, g, PAINT if a == 2.70 or a == 4.28 else PLAIN, h, split=brushes + cams[1:])
    for a, b, h in ((2.6, 3.48, .002), (3.48, 4.28, .005), (4.28, JOINT, .002)): plate(m, F, [aft(a), fwd(b), neg(keel(.10))], coat, g, PLAIN, h, split=brushes)
    # 無線電艙門（左舷）、側門的鉸鏈與把手、右舷的蓄電池蓋
    cover(m, FUSE, (.4, .155, 2.885), (.175, .165), coat, g, up=.016, tone=.92)
    for y in (.27, .05): lug(m, FUSE, (.42, y, 3.045), (.03, .045, .022), STEEL_L, g)
    lug(m, FUSE, (.42, .155, 2.76), (.02, .07, .024), STEEL, g)
    for s in (1.47, 1.79): lug(m, FUSE, (.45, -.10, s), (.07, .025, .024), STEEL_L, g)
    lug(m, FUSE, (.42, .17, 1.44), (.02, .05, .026), STEEL, g); cover(m, FUSE, (-.42, -.01, 2.50), (.09, .10), coat, g); cover(m, FUSE, (-.44, .02, 1.16), (.055, .055), coat, g, up=.018, sides=6)
    for sd in (-1, 1): sweep(m, [(sd * (half(s, .222) + .004), .222, -s) for s in (1.42, 1.66, 1.90, 2.16, 2.43)], .022, .014, STEEL, g, mid=(0, .222, -1.9))          # 座艙罩的滑軌
    for s, x in ((2.90, 0),): bump(m, FUSE, (0, .6, s - .09), (0, .6, s + .09), ((0, .012, .004), (.3, .045, .034), (.7, .045, .034), (1, .012, .004)), GLASS_L, g)          # 機背識別燈
    # 掉漆：接縫旁、座艙口邊、條紋剝落露出底下的迷彩
    for at, r, c in (((.40, .20, 1.36), (.04, .015), BARE), ((.40, .19, 1.62), (.07, .012), BARE), ((-.40, .19, 1.7), (.05, .012), BARE), ((.44, -.06, 1.87), (.015, .05), BARE), ((.25, .33, .90), (.02, .05), BARE), ((-.27, .31, .91), (.02, .04), BARE), ((.46, -.14, .84), (.02, .04), BARE)): chip(m, FUSE, at, r, c, g if at[2] > .95 else gt, up=.016)
    for i in range(10):
        s = FS[0] + INCH18 * (2 * rnd.randrange(3) + rnd.uniform(.08, .92)); y = rnd.choice((.41, .245, -.15, -.17, rnd.uniform(-.5, .4))); sd = rnd.choice((-1, 1)); chip(m, FUSE, (sd * .45, y + .02, s), (rnd.uniform(.03, .075), rnd.uniform(.015, .035)), rnd.choice((GREEN, GREY, BARE)) if y > -.3 else UNDER, g, up=.007 + .003 * (i % 3))
    # 防火牆：發動機架接頭、斷掉的鋼管、滑油濾清器；第 19 號隔框：縱梁頭與操縱鋼索
    m.fix = gi
    for x, y, dx, dy, l in ((-.3, .2, .03, -.1, .2), (.3, .2, -.05, -.06, .13), (-.31, -.27, .02, .08, .12), (.31, -.27, -.03, .07, .22)): block(m, (.10, .10, .09), (x, y, -.03), SPAR, STL); rod(m, (x, y, 0), (x + dx, y + dy, l), .024, STEEL, n=5)
    block(m, (.30, .20, .07), (0, .04, -.05), ALLOY, STL); can(m, (.17, -.30, -.06), (.17, -.30, .02), .055, COPPER, PLAIN, 6); rod(m, (-.2, -.1, -.04), (.16, -.12, -.03), .014, BRASS, PLAIN, 4)
    for y in (-.02, -.42): block(m, (.74, .03, .03), (0, y, -.06), SPAR, PLAIN)
    for x, y in ((-.14, .2), (.14, .2), (-.12, -.36), (.12, -.36)): block(m, (.05, .05, .15), (x, y, -JOINT + .04), SPAR, STL)
    for x in (-.05, .05): rod(m, (x, -.05, -JOINT + .1), (x * 1.3, -.02, -JOINT - .03), .008, STEEL_L, PLAIN, 4)
    # 天線柱：底座加細長的翼形柱（1944 年用特高頻無線電，柱子到尾巴之間沒有天線）
    shape(m, [[(c * sx, y, -(2.49 + sl + d)) for sx, d in ((0, -a), (1, -a * .3), (1, a * .4), (0, a), (-1, a * .4), (-1, -a * .3))] for y, c, a, sl in ((.53, .05, .12, 0), (.575, .045, .10, 0), (.60, .020, .058, 0), (1.18, .009, .024, .035))], lambda k, *_: mul(GREEN, .8) if k < 2 else GREEN, 7)
    fillet(m, gf); cockpit(m); canopy(m); return m

def rib(sd):
    """翼根斷面往內收：沿翼弦方向收 2.5 公分、上下收成八成"""
    wr = wing_ring(ROOT, 1); k = len(CHORD) + 2; mid = {round(u[2], 3): (u[1] + l[1]) / 2 for u, l in zip(wr[1:k], wr[:k:-1])}
    def f(x, y, z):
        c = mid.get(round(z, 3), y); return (x, c + (y - c) * .8, z - .045 if z > .6 else (z + .16 if z < -1.9 else z))
    return f
def upside(q): return sum(c[1].y for c in q) / len(q) > -.2 and not min(c[0].x for c in q) < -.01 < .01 < max(c[0].x for c in q)          # 跨過中線的是機身裡面的封口，不必蒙皮
def under(q): return sum(c[1].y for c in q) / len(q) <= -.2

def fillet(m, g):
    """翼中段與翼根整流片：前半截的邊就是主翼的翼根剖面，後半截往後收到機身側面"""
    wr = wing_ring(ROOT, 1); k = len(CHORD) + 2; up = [wr[0]] + wr[1:k] + [wr[k]]; lo = [wr[0]] + wr[:k:-1] + [wr[k]]; rows = []
    for u, l, fil in zip(up, lo, (0, .05, .13, .19, .24, .20, .13)):
        belly = l[1] if l[2] > .3 else table(BODY, -l[2])[1] - .014                                                # 中段的底比機身底低一點點蓋過去，才不會兩張面互相穿來穿去
        rows.append([(0, belly, l[2]), (ROOT, l[1], l[2]), (ROOT, u[1], u[2]), (.50, u[1] + fil * .38, u[2]), (.40, u[1] + fil, u[2])])
    for s, w, y, t, yb in ((2.02, .592, -.842, .15, -.911), (2.18, .53, -.83, .18, -.902), (FS[0], .425, -.775, .18, -.888), (FS[1], .325, -.685, .12, -.842), (3.36, .235, -.60, .05, -.74)): rows.append([(0, yb, -s), (w, y, -s), (w, y + .015, -s), (w - .055, y + t * .45, -s), (w - .12, y + t, -s)])
    rings = [r + [(-x, y, z) for x, y, z in reversed(r[1:])] for r in rows]; edge = lambda p: abs(abs(p.x) - ROOT) < 1e-4
    sk = Skin(rings, lambda p: 0. if edge(p) else .012, fold=True); sk.polys = [q for q in sk.polys if not all(edge(c[0]) for c in q)]
    caps = [q for q, w in zip(*soup(rings, .012, (True, True))) if w in (-1, len(rings) - 1)]
    body = [([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, g, True, False) for q in sk.polys + [[(c[0], c[1], c[2], 0.) for c in q] for q in caps]]
    for sd in (-1, 1):
        a = [V(p) for p in wing_ring(ROOT, sd)]; b = [V(rib(sd)(*p)) for p in a]; c = [p - V((sd * .10, 0, 0)) for p in b]
        body += shape(m, [a, b, c], lambda k, *_: BARE if k == 0 else INSIDE, 52, caps=(False, True), inner=(0, 1, 2), flat=True, ret=True, flip=True)
    m.put(body); P = sk.polys; b0 = [rough(aft(f), .016) for f in FS[:3]]; cams = [rough(lambda x, y, s: CAMO[1](x, y, -s), .02)]
    def col(x, y, s, n): return coat(x, max(y, -.6), s, None) if n.y > -.2 or s > FS[0] else UNDER
    for a, b, kd, h in ((-.7, .0, PAINT, .007), (.0, .87, PLAIN, .005), (.87, 1.55, PAINT, .008), (1.55, 2.286, PLAIN, .005), (2.286, 3.4, PLAIN, .007)): plate(m, P, [aft(a), fwd(b)], col, g if b < 3 else 33, kd, h, split=cams + b0, near=upside)
    for a, b, kd, h in ((-.7, -.05, PLAIN, .006), (-.05, .45, PLAIN, .003), (.45, 1.05, PAINT, .006), (1.05, 1.60, PLAIN, .003), (1.60, 2.2, PLAIN, .006), (2.2, 3.4, PLAIN, .003)): plate(m, P, [aft(a), fwd(b)], col, g if b < 3 else 33, kd, h, split=b0, near=under, sink=.4)
    for sd in (-1, 1):
        cover(m, sk, (sd * .44, -.566, 2.05), (.07, .07), camo, g, up=.018, sides=8)
        for s, l in ((.24, .06), (.57, .045), (1.30, .06)): cover(m, sk, (sd * .36, -.95, s), (l, .042), UNDER, g, n=(0, -1, 0))
        for s in (.06, .55, 1.1, 1.62): dot(m, sk, (sd * .56, -.35, s), STEEL_L, g, .012, base=.006)
        for at, r in (((sd * .55, -.4, .3), (.05, .02)), ((sd * .52, -.4, .9), (.09, .018)), ((sd * .56, -.6, 1.4), (.06, .02)), ((sd * .55, -.6, -.5), (.04, .02))): chip(m, sk, at, r, BARE, g, up=.013)
    cover(m, sk, (-.52, -.66, -.44), (.032, .032), DARK, g, up=.018, sides=6)                                       # 右翼根前緣的照相槍小窗
    cover(m, sk, (0, -1, 2.52), (.05, .05), rgb(0xa8763a), g, up=.024, n=(0, -1, 0), sides=6)                                 # 機腹識別燈（琥珀）
    m.fix = g
    for s in (.10, 1.42): block(m, (.05, .07, .10), (0, -.925, -s), STEEL, STL); rod(m, (0, -.95, -s + .03), (0, -.965, -s - .05), .012, STEEL_L, n=4)          # 副油箱的掛鉤（沒掛油箱）
    for sd in (-1, 1): spars(m, .48, .645, sd)

def spars(m, x0, x1, sd, tone=SPAR):
    """翼根接頭：主翼梁上下兩根方管、中間的腹板、後面一根副翼梁。x0～x1 是露出來的長度"""
    for f, h, z in ((.30, -.62, .10), (.30, -.80, .10), (1.30, -.69, .07)): block(m, (abs(x1 - x0), .06, z), (sd * (x0 + x1) / 2, h, -f + .3), tone, STL)
    block(m, (abs(x1 - x0) * .7, .13, .025), (sd * (x0 + x1) / 2, -.71, .0), mul(INSIDE, .8), PLAIN)
    for s, c in ((.42, COPPER), (.50, STEEL_L), (.95, STEEL_L)): rod(m, (sd * x0, -.70, -s), (sd * x1, -.70, -s), .012, c, PLAIN, 4)      # 油管、操縱鋼索

# ---------- 座艙：沒有人，看得進去 ----------
def cockpit(m):
    g = 54; m.fix = g; Z = lambda s: -s
    for sd in (-1, 1):                                                                                              # 側壁：隔框、縱梁
        for s in (1.24, 1.42, 1.62, 1.80): w = half(s, .2) - .045; slab(m, [(sd * w, .21, Z(s)), (sd * w, .21, Z(s + .035)), (sd * (w + .04), -.30, Z(s + .035)), (sd * (w + .04), -.30, Z(s))][::sd], .03, INSIDE, g)
        block(m, (.03, .035, .76), (sd * .355, .06, Z(1.50)), mul(INSIDE, 1.15), PLAIN); block(m, (.10, .025, .74), (sd * .12, FLOOR + .06, Z(1.42)), ALLOY, STL)
    # 儀表板：黑色，六個大表在中間、小表在兩邊
    s = 1.185; slab(m, [(.27, .23, Z(s)), (.17, .335, Z(s)), (-.17, .335, Z(s)), (-.27, .23, Z(s)), (-.33, -.02, Z(s)), (-.26, -.16, Z(s)), (.26, -.16, Z(s)), (.33, -.02, Z(s))], .025, rgb(0x2c2c2b), g)
    def dial(x, y, r, c): slab(m, [(x + r * math.cos(i / 6 * math.tau), y + r * math.sin(i / 6 * math.tau), Z(s + .012)) for i in range(6)][::-1], .012, c, g, face=True)
    for x in (-.10, 0, .10):
        for y in (.19, .085): dial(x, y, .043, rgb(0x6a6a60)); slab(m, [(x - .006, y - .02, Z(s + .015)), (x - .012, y + .024, Z(s + .015)), (x + .008, y + .028, Z(s + .015))], .002, rgb(0xd8d4bc), g, face=True)
    for x, y, r, c in ((.20, .20, .03, 0x6a6a60), (.21, .11, .03, 0x5c5f58), (.24, .02, .032, 0x8a4a34), (-.20, .21, .03, 0x6a6a60), (-.21, .13, .028, 0x5c5f58), (-.25, .05, .026, 0x6a6a60), (-.19, .035, .022, 0xa88a48), (.10, -.08, .035, 0x5c5f58), (-.1, -.08, .03, 0x6a6a60)): dial(x, y, r, rgb(c))
    # 反射式瞄準具：本體、透鏡、斜的反射玻璃
    block(m, (.085, .07, .10), (0, .365, Z(1.215)), rgb(0x30302e), STL); can(m, (0, .40, Z(1.215)), (0, .425, Z(1.215)), .034, STEEL_L, PLAIN, 6); slab(m, [(-.045, .425, Z(1.20)), (.045, .425, Z(1.20)), (.045, .505, Z(1.235)), (-.045, .505, Z(1.235))], .006, rgb(0xa9c2bd), g)
    block(m, (.09, .03, .03), (0, .385, Z(1.275)), rgb(0x5f4a36), CLOTH)
    # 操縱桿：下半截直桿、上面環形握把與砲鈕
    rod(m, (0, FLOOR + .04, Z(1.36)), (0, -.13, Z(1.40)), .018, ALLOY, STL, 5); n = 7; R = [[(math.sin(a) * (.062 + .012 * math.cos(b)), -.062 + math.cos(a) * (.062 + .012 * math.cos(b)), Z(1.40) + .012 * math.sin(b)) for b in (j / 3 * math.tau for j in range(3))] for a in (i / n * math.tau for i in range(n + 1))]
    shape(m, R, rgb(0x2a2826), g, caps=(False, False)); block(m, (.03, .02, .03), (.03, -.005, Z(1.405)), BRASS, PLAIN)
    # 左邊油門座（紅把手）、配平手輪、收放起落架的右邊滾筒、地圖盒、氧氣管
    block(m, (.05, .09, .20), (.315, .10, Z(1.38)), rgb(0x33342f), PAINT); rod(m, (.29, .13, Z(1.36)), (.262, .22, Z(1.33)), .009, STEEL_L, PLAIN, 4); ball(m, (.262, .225, Z(1.33)), .017, rgb(0xa23c30)); rod(m, (.29, .13, Z(1.42)), (.27, .19, Z(1.41)), .009, STEEL_L, PLAIN, 4)
    can(m, (.345, -.12, Z(1.44)), (.305, -.12, Z(1.44)), .075, BLACK, PLAIN, 8); can(m, (.305, -.12, Z(1.44)), (.297, -.12, Z(1.44)), .03, BRASS, PLAIN, 6)
    can(m, (-.36, .0, Z(1.36)), (-.27, .0, Z(1.36)), .065, rgb(0x3a3b38), STL, 8); rod(m, (-.28, .0, Z(1.36)), (-.27, .09, Z(1.40)), .010, STEEL_L, PLAIN, 4); block(m, (.04, .14, .20), (-.35, -.18, Z(1.62)), INSIDE, PAINT); block(m, (.03, .05, .10), (-.335, .15, Z(1.55)), rgb(0x33342f), PLAIN)
    rod(m, (-.33, .05, Z(1.74)), (-.24, -.12, Z(1.70)), .014, rgb(0x6d6a5a), CLOTH, 5); rod(m, (.372, .16, Z(1.47)), (.378, -.04, Z(1.74)), .011, rgb(0x9a4638), PLAIN, 4)          # 門內側的撬棍
    # 座椅：紅褐色壓製樹脂的桶形椅、墊子、安全帶
    SEAT = rgb(0x6c4634); y0 = -.30
    block(m, (.40, .03, .34), (0, y0, Z(1.66)), SEAT, PAINT); slab(m, [(-.20, y0, Z(1.82)), (.20, y0, Z(1.82)), (.17, .16, Z(1.885)), (-.17, .16, Z(1.885))], .022, SEAT, g)
    for sd in (-1, 1): slab(m, (list if sd > 0 else rev)([(sd * .20, y0 + .16, Z(1.72)), (sd * .20, y0 + .09, Z(1.50)), (sd * .20, y0, Z(1.50)), (sd * .20, y0, Z(1.83)), (sd * .185, .05, Z(1.865))]), .018, mul(SEAT, 1.12), g)
    block(m, (.34, .05, .28), (0, y0 + .035, Z(1.66)), rgb(0x4a4a38), CLOTH, taper=.9); block(m, (.30, .30, .035), (0, -.09, Z(1.835)), rgb(0x54523e), CLOTH, rot=(-.14, 0, 0))
    for sd in (-1, 1): block(m, (.045, .34, .012), (sd * .085, -.05, Z(1.812)), ROPE, CLOTH, rot=(-.14, 0, sd * .06)); block(m, (.05, .012, .20), (sd * .10, y0 + .066, Z(1.68)), ROPE, CLOTH, rot=(0, sd * .3, 0))
    block(m, (.05, .018, .05), (0, y0 + .072, Z(1.64)), BRASS, PLAIN)
    # 頭靠：裝甲板（上窄下寬）、皮墊、後面的撐架
    slab(m, [(-.25, .10, Z(1.905)), (.25, .10, Z(1.905)), (.235, .30, Z(1.915)), (.10, .585, Z(1.93)), (-.10, .585, Z(1.93)), (-.235, .30, Z(1.915))], .022, mul(INSIDE, .86), g)
    shape(m, [[(.085 * k * math.cos(a), .455 + .105 * k * math.sin(a), Z(s)) for a in ((i + .5) / 8 * math.tau for i in range(8))] for s, k in ((1.92, .95), (1.875, 1.), (1.85, .8))], rgb(0x33302c), g, CLOTH)
    for sd in (-1, 1): rod(m, (sd * .09, .47, Z(1.94)), (sd * .17, .20, Z(2.24)), .016, INSIDE, PLAIN, 4); dot_ = block(m, (.03, .03, .02), (sd * .16, .24, Z(1.895)), STEEL_L, PLAIN)
    block(m, (.26, .13, .16), (.02, .215, Z(2.13)), rgb(0x3b3d38), PAINT); block(m, (.10, .03, .05), (.05, .29, Z(2.12)), ALLOY, STL); rod(m, (-.05, .27, Z(2.05)), (-.12, .20, Z(1.96)), .01, COPPER, PLAIN, 4)     # 固定玻璃底下的無線電控制盒

# ---------- 座艙罩：框在機身上，玻璃另一個檔（程式畫成鏤空網點） ----------
def hood(s, k=0., lean=0.):
    """滑動罩的一圈（左右各五點）：側面往外鼓。lean＝前框往後斜；k＝往外多少"""
    w, t = table([(1.24, .285, .628), (1.40, .300, .650), (1.58, .308, .655), (1.88, .300, .600)], s); pts = [(w, SILL + .01), (w + .022, .36), (w * .90, .36 + (t - .36) * .60), (w * .56, .36 + (t - .36) * .90), (w * .18, t)]; c = V((0, .36, 0)); out = []
    for x, y in pts: d = (V((x, y, 0)) - c).normalized() * k; out.append((x + d.x, y + d.y, -(s + lean * (t - y))))
    return out + [(-x, y, z) for x, y, z in reversed(out)]
LEAN = .40
def deck(s, k=0.):
    """後面固定玻璃的一圈：跟著機背的弧度"""
    r = [p for p in ring(s, k)[:7] if p[1] > SHELF + .02]; e = (half(s, SHELF, k), SHELF); q = [e] + [(x, y) for x, y in reversed(r[1:])]; q = q if len(q) > 2 else [e] + [((e[0] + r[1][0]) / 2, (e[1] + r[1][1]) / 2)] + q[1:]
    q = q[:3] + [(r[0][0] + .06, r[0][1])]; return [(x, y, -s) for x, y in q] + [(-x, y, -s) for x, y in reversed(q)]
FOOT = ((.075, .408, -.955), (.105, .600, -1.262), (.292, SILL + .02, -1.40), (half(1.10, .352, .004), .352, -1.10))     # 風擋半邊：正面玻璃的下角、上角、弓架的腳、側面玻璃的前下角

def canopy(m):
    g = 3
    arch = hood(1.255, .004, LEAN); sweep(m, arch, .035, .022, FRAME, g, mid=(0, .3, -1.33))                          # 風擋的弓架
    sweep(m, hood(1.29, .002, LEAN), .028, .026, mul(FRAME, 1.12), g, mid=(0, .3, -1.36)); sweep(m, hood(1.902, .002), .05, .02, FRAME, g, mid=(0, .3, -1.902)); sweep(m, deck(1.925, .006), .03, .014, mul(FRAME, .9), g, mid=(0, .3, -1.925)); sweep(m, deck(2.275, .004), .035, .014, FRAME, g, mid=(0, .3, -2.275))
    for sd in (-1, 1):
        a, b, c, d = [(sd * x, y, z) for x, y, z in FOOT]
        for p, q, r in ((a, b, .015), (d, c, .015), (a, d, .015)): rod(m, p, q, r, FRAME, PLAIN, 4)
        for p, q in ((a, d), (d, c)): r = [p, q, *((sd * min(abs(x), half(-z, y - .055) - .012), y - .055, z) for x, y, z in (q, p))]; slab(m, r if sd > 0 else r[::-1], .006, mul(FRAME, .8), g)       # 窗框腳到蒙皮之間的裙板
        rod(m, (sd * .322, SILL + .005, -1.42), (sd * .315, SILL + .005, -1.90), .017, FRAME, PLAIN, 4); rod(m, (sd * (half(1.93, SHELF) + .004), SHELF, -1.93), (sd * (half(2.27, SHELF) + .004), SHELF, -2.27), .013, FRAME, PLAIN, 4)
        for s in (1.04, 1.30): dot(m, FUSE, (sd * .30, .32 - (s - 1.02) * .22, s), STEEL_L, 33, .010, base=.004)
    rod(m, (-.09, .400, -.955), (.09, .400, -.955), .017, FRAME, PLAIN, 4); rod(m, (-.11, .605, -1.262), (.11, .605, -1.262), .015, FRAME, PLAIN, 4)
    slab(m, [(-.09, .400, -.955), (-.09, .33, -.955), (.09, .33, -.955), (.09, .400, -.955)], .006, mul(FRAME, .8), g)
    lip = [FOOT[1]] + hood(1.255, 0, LEAN)[3:5]; slab(m, [(-x, y, z) for x, y, z in lip] + lip[::-1], .008, FRAME, g)          # 正面玻璃上緣到弓架頂之間的封板
    m.fix = g; rod(m, (0, .635, -1.26), (0, .715, -1.265), .010, STEEL, PLAIN, 4)                                   # 後照鏡：圓的，鏡面朝後
    shape(m, [[(r * math.cos(a), .755 + r * math.sin(a), z) for a in ((i + .5) / 8 * math.tau for i in range(8))] for z, r in ((-1.235, .025), (-1.25, .050), (-1.275, .052), (-1.276, .043))], lambda k, *_: rgb(0xb8cfce) if k > 2 else mul(GREEN, .85), g)

def glass():
    """只有玻璃：風擋三片（正面是防彈玻璃，厚）、滑動罩、後面固定的一片。鏤空的網點每片都一樣，隔著前面那片看不到後面那片的背面，所以只做外面"""
    m = Craft('spitfire_glass'); g = 1; tint = lambda x, y, s, n: GLASS_L if n.y > .55 else GLASS
    def sheet(rows, thick, t=1.): plate(m, soup(rows, thick, wrap=False)[0], [], tint, g, gap=0., tone=t, rims=True)
    sheet([hood(s, 0, l) for s, l in ((1.305, LEAN), (1.42, LEAN * .7), (1.60, .15), (1.885, 0))], .008); sheet([deck(s, .002) for s in (1.94, 2.10, 2.262)], .008, .92)
    a, b, c, d = FOOT; M = lambda p, sd: (p[0] * sd, p[1], p[2]); slab(m, [M(a, 1), M(b, 1), M(b, -1), M(a, -1)], .03, GLASS_L, g)
    bow = hood(1.255, 0, LEAN); mix = lambda p, q, t: tuple(i + (j - i) * t for i, j in zip(p, q))                    # 側面玻璃的後緣照弓架的中心線走，壓在框底下才不會透縫
    rows = [(a, d, bow[0])] + [(mix(a, b, t), mix(mix(a, b, t), q, .5), q) for t, q in ((.42, bow[1]), (.80, bow[2]), (1, bow[3]))]
    for sd in (-1, 1): sheet([[M(q, sd) for q in r] for r in rows], .008, 1.08)
    return m

# ---------- 主翼 ----------
SPAR_S = -.044                                       # 主翼梁的接縫（防火牆往後幾公尺，整支翼梁和機身垂直）
AIL = (2.82, 4.89); HINGE_L = behind(2.82, 1.197, 4.89, .833); FLAP_L = behind(.35, 1.70, 2.79, 1.47)         # 副翼內外端、副翼與襟翼的鉸鏈線
WHEEL = (1.61, .394, .335)                           # 主輪艙：離中線、s、半徑
RAD = (W0 + .005, 1.305, .38, 1.136, 1.49)           # 散熱器：左右邊、前口、箱子尾端、擋板尾端

def thick(x, s):
    le, te = table(PLAN, min(max(abs(x), ROOT), TIP - .01)); c = te - le; f = min(max((s - le) / c, 0), 1); k = (abs(x) - ROOT) / (TIP - ROOT)
    return c * 5 * (.13 - .036 * k) * max(0, .2969 * f ** .5 - .126 * f - .3516 * f * f + .2843 * f ** 3 - .1036 * f ** 4)
def wing_rows(xs, sd):
    tip = wing_ring(TIP, sd); le, te = table(PLAN, TIP); return [wing_ring(x, sd) for x in xs] + [[(sd * TIP, tip[0][1], -(le + te) / 2)] * len(tip)]
def skin_depth(p): return .06 if abs(-p.z - table(PLAN, min(max(abs(p.x), ROOT), TIP))[1]) < .01 else min(.018, max(.4 * thick(p.x, -p.z), .010))      # 芯比蒙皮縮多少；前後緣那一點順著弦縮，芯才不會和蒙皮疊在一起
def low_at(x, s):
    """機翼下表面的高度"""
    p = wing_ring(x, 1); q = [(-a[2], a[1]) for a in p[:len(CHORD) + 2:-1]]; j = max([i for i in range(len(q) - 1) if q[i][0] <= s] or [0]); u = (s - q[j][0]) / (q[j + 1][0] - q[j][0]); return q[j][1] + (q[j + 1][1] - q[j][1]) * u

def wing_coat(x, y, s, n):
    a = abs(x); up = n.y > 0
    if WS[0] < a < WS[5]:
        k = (a - WS[0]) / INCH18; i = int(k); t = (.96, 1.05, 1.02, .93, 1.04, .95, .98, 1.06, .94, 1.)[(int(k * 2) * 3 + (x > 0) + (not up) * 2) % 10]
        return mul(BLACK if i % 2 else WHITE if up else WHITE_U, t)
    le, te = table(PLAN, min(a, TIP - .02))
    if a > WS[5] and (s - le) < .02 * (te - le) + .012 and a < 5.45: return YELLOW
    return wing_top(x, -s) if up and a > 1 else camo(x, y, s) if up else UNDER

def wing(name, sd):
    m = Craft(name); g, ga, gf, gr, gi = (219, 8, 12, 24, 36) if sd > 0 else (200, 6, 13, 26, 38)
    sk = Skin(wing_rows([ROOT, 1.90, 2.985, 3.60, 4.25, 4.89, 5.17, 5.36, 5.50, 5.58], sd), skin_depth); P = sk.polys
    top_ = lambda q: sum(c[1].y for c in q) > 0; low_ = lambda q: sum(c[1].y for c in q) <= 0
    # 芯（輪艙挖空）與翼根斷面
    cx, cs, r = WHEEL; ring_ = lambda r, n=10: [lambda x, y, s, a=(i + .5) / n * math.tau: r - (abs(x) - cx) * math.cos(a) - (s - cs) * math.sin(a) for i in range(n)]
    core = soup([wing_ring(x, sd) for x in (ROOT, ROOT + .03, 1.90, 2.985, 4.25, 4.97)], lambda p: 0. if abs(abs(p.x) - ROOT) < 1e-4 else skin_depth(p), (False, True))[0]; well = ring_(r)
    lows = [q for q in core if low_(q)]; core = [q for q in core if not low_(q)] + stitch(minus(lows, [well[0]] + well[1:])); core = tidy(core); dn = lambda c: c[0] - c[2] * c[3]
    body = [([dn(c) for c in q], None, [GAP] * len(q), PLAIN, g, True, False) for q in core]
    floor = lows
    for f in well: floor = [c for q in floor for c in clip(q, f)]
    floor = tidy(stitch(floor)); UP = V((0, .13, 0)); edge = {(key(a[0]), key(b[0])): (a, b) for q in floor for a, b in zip(q, q[1:] + q[:1])}
    body += [([dn(c) + UP for c in q], None, [mul(INSIDE, .55)] * len(q), PLAIN, gi, True, False) for q in floor]
    body += [([dn(b), dn(a), dn(a) + UP, dn(b) + UP][::-1], None, [mul(INSIDE, .8)] * 4, PLAIN, gi, True, False) for e, (a, b) in edge.items() if (e[1], e[0]) not in edge]
    a = [V(p) for p in wing_ring(ROOT, sd)]; b = [V(rib(sd)(*p)) for p in a]; c = [p + V((sd * .10, 0, 0)) for p in b]
    m.put(body + shape(m, [a, b, c], lambda k, *_: BARE if k == 0 else INSIDE, gi, caps=(False, True), inner=(0, 1, 2), flat=True, ret=True, flip=True)); spars(m, .665, .72, sd)
    # 蒙皮。條紋的邊與每條中間的刷痕、迷彩的邊都只換色不留縫
    lines = [rough(out_(w), .016) for w in WS[1:]] + [rough(out_(w + INCH18 * .5), .02) for w in WS[:5:2]]; cam = [rough(lambda x, y, s, f=f: f(abs(x), s) if abs(x) > WS[5] - .02 else -1, .02) for f in WING_CAMO[sd > 0]]
    ail = [out_(AIL[0]), in_(AIL[1]), off(HINGE_L, .012)]; rad = [out_(RAD[0]), in_(RAD[1]), aft(RAD[2] + .02), fwd(RAD[4] - .04)]
    leg = [behind(.66, .02, 1.45, .28), neg(behind(.66, .16, 1.45, .43)), out_(.66), in_(1.42)]
    def skin_(x0, x1, s0, s1, which, kind=PLAIN, h=0., hole=(), extra=(), gid=g, gap=.009): mid = which is not low_; plate(m, P, [out_(x0), in_(x1)] + ([aft(s0)] if s0 is not None else []) + ([fwd(s1)] if s1 is not None else []) + list(extra), wing_coat, gid, kind, h, gap=gap, hole=list(hole), split=[f for f, w in zip(lines, [*WS[1:], *[w + INCH18 * .5 for w in WS[:5:2]]]) if x0 < w < x1 and (mid or w in WS)] + (cam if x1 > WS[5] and which is not low_ else []), near=which)
    for x0, x1, k, h in ((ROOT, 1.40, PLAIN, .002), (1.40, 2.22, PAINT, .0), (2.22, 3.0, PLAIN, .003), (3.0, 3.73, PAINT, .0), (3.73, 4.89, PLAIN, .003), (4.89, 5.7, PLAIN, .003)): skin_(x0, x1, None, SPAR_S, None, k, h, gap=.006)
    for x0, x1, s0, s1, k, h in ((ROOT, 1.18, SPAR_S, 1.12, PAINT, .003), (ROOT, 1.18, 1.12, None, PLAIN, .006), (1.18, 1.96, SPAR_S, .77, PLAIN, .0), (1.18, 1.96, .77, None, PLAIN, .003), (1.96, 2.38, SPAR_S, 1.17, PAINT, .010), (1.96, 2.38, 1.17, None, PLAIN, .002),
                                (2.38, 3.0, SPAR_S, .605, PLAIN, .004), (2.38, 3.0, .605, None, PLAIN, .0), (3.0, 3.73, SPAR_S, .38, PLAIN, .003), (3.0, 3.73, .38, None, PAINT, .0), (3.73, 4.41, SPAR_S, None, PLAIN, .004), (4.41, 4.89, SPAR_S, None, PLAIN, .0)): skin_(x0, x1, s0, s1, top_, k, h, [ail] if x1 > AIL[0] else [])
    skin_(4.89, 5.7, SPAR_S, None, None, PLAIN, .001)
    F0 = [neg(off(FLAP_L, .006))]
    for x0, x1, s0, s1, k, h, hole in ((ROOT, 1.305, SPAR_S, RAD[2] + .02, PLAIN, .003, [leg]), (ROOT, 1.305, RAD[4] - .04, None, PLAIN, .0, []), (1.305, 1.955, SPAR_S, .80, PLAIN, .003, [ring_(r + .004), leg]), (1.305, 1.955, .80, None, PLAIN, .0, []), (1.955, 2.385, SPAR_S, .62, PLAIN, .004, []), (1.955, 2.385, .62, None, PLAIN, .001, []),
                                      (2.385, 3.10, SPAR_S, .69, PAINT, .0, []), (2.385, 3.10, .69, None, PLAIN, .003, [ail]), (3.10, 3.28, SPAR_S, None, PLAIN, .006, [ail]), (3.28, 3.74, SPAR_S, .45, PLAIN, .002, []), (3.28, 3.74, .45, None, PLAIN, .0, [ail]), (3.74, 3.94, SPAR_S, None, PLAIN, .006, [ail]), (3.94, 4.41, SPAR_S, None, PAINT, .0, [ail]), (4.41, 4.89, SPAR_S, None, PLAIN, .003, [ail])):
        skin_(x0, x1, s0, s1, low_, k, h, hole, F0 if x0 < 2.9 else [])
    for x0, x1 in ((ROOT, 1.84), (1.84, 2.80)): skin_(x0, x1, None, None, low_, PLAIN, .001, [], [off(FLAP_L, -.012)], gf, .012)                    # 襟翼（只在下面）
    skin_(AIL[0], AIL[1], None, None, None, PLAIN, .004, [], [off(HINGE_L, -.014)], ga, .014)                                                     # 副翼：上下兩面整片包過後緣
    for x in (3.30, 4.36):                                                                                          # 副翼鉸鏈：上面的整流包、下面的支架
        s = 1.197 - (x - 2.82) * .176; bump(m, sk, (sd * x, 0, s - .05), (sd * x, 0, s + .13), ((0, .03, .012), (.4, .05, .022), (1, .008, .0)), wing_coat, ga, n=(0, 1, 0)); lug(m, sk, (sd * x, 0, s + .02), (.14, .022, .035), STEEL_L, ga, n=(0, -1, 0))
    lug(m, sk, (sd * 3.05, 0, 1.44), (.05, .30, .006), mul(UNDER, .8), ga, n=(0, 1, 0))                              # 副翼後緣的調整片
    # 上面：檢修圓蓋、機槍艙蓋、機砲艙的鼓包與螺絲、襟翼指示小門
    up = (0, 1, 0); dn_ = (0, -1, 0)
    for x, s, q in ((.99, .16, .08), (1.0, .56, .08), (2.47, .745, .075)): cover(m, sk, (sd * x, 0, s), (q, q), wing_coat, g, sides=8, n=up)
    for x, s, a_, b_ in ((3.16, .22, .25, .075), (3.83, .26, .29, .085)): cover(m, sk, (sd * x, 0, s), (a_, b_), wing_coat, g, n=up, up=.017, tone=1.07); dot(m, sk, (sd * x, 0, s + a_ - .05), STEEL_L, g, n=up, base=.017)
    for s in (.08, 1.08):
        for x in (1.985, 2.355): dot(m, sk, (sd * x, 0, s), STEEL_L, g, .013, n=up, base=.010)
    bump(m, sk, (sd * 2.17, 0, .0), (sd * 2.17, 0, 1.13), ((0, .02, .0), (.15, .13, .050), (.36, .165, .068), (1, .012, .0)), wing_coat, g, n=up); lug(m, sk, (sd * 1.92, 0, 1.55), (.12, .045, .014), mul(BLACK, 1.2), g, n=up)
    # 下面：前緣一排圓蓋、拋殼口、彈藥艙蓋、降落燈、鼓包
    for x, s in ((1.37, -.21), (1.81, -.41), (2.48, -.18), (3.36, -.33)): cover(m, sk, (sd * x, 0, s), (.062, .062), wing_coat, g, sides=6, n=dn_)
    for x, s, a_, b_ in ((2.04, .32, .10, .03), (3.19, .18, .085, .025), (3.84, .28, .085, .025)): cover(m, sk, (sd * x, 0, s), (a_, b_), SOOT, g, n=dn_, tone=1.)
    for x, s, a_, b_ in ((2.26, .42, .11, .055), (1.81, 1.0, .09, .09), (2.50, .98, .07, .08)): cover(m, sk, (sd * x, 0, s), (a_, b_), wing_coat, g, n=dn_)
    cover(m, sk, (sd * 3.52, 0, .80), (.09, .09), GLASS_L, g, n=dn_, sides=8); bump(m, sk, (sd * 2.27, 0, .88), (sd * 2.27, 0, 1.24), ((0, .008, .0), (.35, .035, .03), (1, .006, .0)), wing_coat, g, n=dn_)
    # 機槍口：紅色膠布封起來，打過的那一格破了
    for x, c in ((3.09, RED), (3.78, mul(RED, .9))):
        le = table(PLAN, x)[0]; plate(m, P, [out_(x - .055), in_(x + .055), fwd(le + .085)], c, g, h=.008, gap=0.); y = wing_ring(x, 1)[0][1]; can(m, (sd * x, y, -le - .02), (sd * x, y, -le + .012), .020, SOOT, PLAIN, 6)
    # 掉漆與踩踏
    for x, s, a_, b_ in ((.78, .30, .07, .03), (.92, .92, .10, .03), (.74, 1.36, .08, .04), (1.1, .02, .03, .06), (1.74, -.03, .02, .07), (2.0, .60, .05, .014), (2.36, .9, .06, .014), (2.62, .59, .02, .06), (3.05, -.05, .02, .08)): chip(m, sk, (sd * x, 0, s), (a_, b_), rnd.choice((BARE, GREEN, BARE)), g, n=up, up=.013)
    for x in (1.0, 1.9, 2.75, 4.2): le = table(PLAN, x)[0]; chip(m, sk, (sd * x, wing_ring(x, 1)[0][1] + .02, le + .03), (.02, rnd.uniform(.04, .09)), BARE, g, n=(0, .5, .86), up=.007)
    m.fix = g; gun(m, sd, 17); radiator(m, sd, sk, gr); gear(m, sd, sk, gi, g, ring_, leg)
    # 翼尖航行燈：左紅右綠；左翼下皮托管、右翼下敵我識別天線
    y = wing_ring(5.36, 1)[0][1]; bump(m, sk, (sd * 5.34, y, .02), (sd * 5.44, y, .10), ((0, .012, .006), (.5, .03, .03), (1, .012, .006)), rgb(0xb0463a) if sd > 0 else rgb(0x4f8a72), g, n=(sd * .4, 0, .92))
    if sd > 0: y = low_at(4.48, .5); shape(m, [[(4.48 + a * .011, yy, -(.5 + b * .028 + k)) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))] for yy, k in ((y + .02, 0), (y - .19, .03))], UNDER, g); can(m, (4.48, y - .19, -.62), (4.48, y - .19, -.20), .013, UNDER, PLAIN, 6); can(m, (4.48, y - .19, -.20), (4.48, y - .19, -.13), .008, BRASS, PLAIN, 5)
    else: y = low_at(3.45, .62); can(m, (-3.45, y + .01, -.62), (-3.45, y - .03, -.62), .022, STEEL, PLAIN, 6); rod(m, (-3.45, y - .02, -.62), (-3.45, y - .31, -.68), .009, STEEL, PLAIN, 4, (False, True))
    return m

def gun(m, sd, g):
    """20 公厘機砲（C 翼內側砲位）：前緣伸出來的整流套管、箍、收尖的外套、空心砲口；外側砲位封起來的短管"""
    x = 2.07; y = wing_ring(x, 1)[0][1] - .005; n = 7
    def circle(cx, cy, z, r): return [(sd * cx + r * math.cos((i + .5) / n * math.tau), cy + r * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [circle(x, y, z, r) for z, r in ((.38, .085), (.70, .072), (.99, .058), (.99, .066), (1.045, .066), (1.045, .050), (1.44, .034), (1.44, .026), (1.585, .026), (1.585, .016), (1.42, .014))], lambda k, *_: ((mul(GREY, .95), GREY, STEEL_L, STEEL_L, STEEL, GREY, STEEL, (rgb(0x3a3936), STL), STEEL_L, SOOT, SOOT)[max(0, min(k, 10))]), g, hide=(-1,))
    y2 = wing_ring(2.30, 1)[0][1]; shape(m, [circle(2.30, y2, z, r) for z, r in ((.42, .055), (.60, .050), (.60, .042), (.665, .030))], lambda k, *_: UNDER if k < 1 else (rgb(0x5a4038)), g, hide=(-1,))

def radiator(m, sd, sk, g):
    """翼下散熱器：左右各一個方箱（左翼前半是中間冷卻器、右翼是滑油散熱器，外形一樣）。進氣口裡看得到散熱片，尾端是可以調角度的擋板"""
    x0, x1, s0, s1, s2 = RAD; w1 = WS[1]
    def box_(s, d, k=1., up=.02):
        yt = [low_at(x, s) + up for x in (x0, x1)]; yb = [low_at(x, s) - d for x in (x0, x1)]; c = (x0 + x1) / 2; cy = (sum(yt) + sum(yb)) / 4; X = lambda x: c + (x - c) * k; Y = lambda x, a: yb[0] + (yb[1] - yb[0]) * (x - x0) / (x1 - x0) + a
        q = [(x0, yt[0]), (x1, yt[1]), (x1, Y(x1, .05)), (x1 - .05, Y(x1 - .05, 0)), (w1, Y(w1, 0)), (x0 + .05, Y(x0 + .05, 0)), (x0, Y(x0, .05))]; return [(sd * X(x), cy + (y - cy) * k ** 1.7, -s) for x, y in q]
    def paint(k, x, y, s, n):
        if k in (-1, 0): return DARK
        if k in (1, 6): return BARE
        if k > 6: return SOOT
        return wing_coat(x, y, s, n) if n.y < -.6 else mul(UNDER, .85)
    shape(m, [box_(.56, .26, .90, 0), box_(s0, .235, .92, 0), box_(s0, .235), box_(.46, .252), box_(.66, .262), box_(.90, .25), box_(s1, .225), box_(s1, .225, .93, 0), box_(.90, .24, .9, 0)], paint, g, inner=(-1, 0, 8))
    lo = lambda x, s: low_at(x, s) - .23; mid = x0 + (x1 - x0) * .68
    for i in range(8): x = x0 + .05 + i * .046; slab(m, [(sd * x, lo(x, .5), -.50), (sd * (x + .016), lo(x, .5), -.50), (sd * (x + .016), low_at(x, .5) - .02, -.50), (sd * x, low_at(x, .5) - .02, -.50)][::sd], .01, STEEL_L if i % 2 else ALLOY, g, face=True)
    slab(m, [(sd * (mid + .02), lo(mid, .5), -.50), (sd * (x1 - .035), lo(x1, .5), -.50), (sd * (x1 - .035), low_at(x1, .5) - .02, -.50), (sd * (mid + .02), low_at(mid, .5) - .02, -.50)][::sd], .01, mul(COPPER, .8), g, face=True); block(m, (.02, .2, .04), (sd * mid, low_at(mid, .5) - .13, -.47), BARE, PLAIN); block(m, (.58, .014, .03), (sd * (x0 + x1) / 2, low_at(1., .5) - .14, -.46), ALLOY, PLAIN)
    # 尾端：兩側頰板、下面的調整擋板（半開）、推桿
    for x in (x0 + .01, x1 - .01): e = .22; slab(m, [(sd * x, low_at(x, s1) + .01, -s1), (sd * x, low_at(x, s1) - e + .02, -s1), (sd * x, low_at(x, s2) - .05, -s2), (sd * x, low_at(x, s2) + .01, -s2)], .014, mul(UNDER, .88), g)
    ya, yb = low_at(x0, s1) - .222, low_at(x0, s2) - .115; d = low_at(x1, s1) - low_at(x0, s1); w = wing_coat(sd * 1., -1, 1.2, V((0, -1, 0)))
    for a, b, c in ((x0 + .028, w1 - .003, WHITE_U), (w1 + .003, x1 - .028, BLACK)): y = lambda x: d * (x - x0) / (x1 - x0); slab(m, [(sd * a, ya + y(a), -s1 - .02), (sd * b, ya + y(b), -s1 - .02), (sd * b, yb + y(b), -s2), (sd * a, yb + y(a), -s2)][::-sd], .016, mul(c, .92), g)
    rod(m, (sd * 1., low_at(1., 1.2) - .02, -1.16), (sd * 1., low_at(1., 1.35) - .13, -1.36), .012, STEEL_L)

def gear(m, sd, sk, g, gs, ring_, leg):
    """收起來的主輪：輪艙是挖空的，外側半個輪子露在外面，內側半個和支柱蓋著艙門"""
    cx, cs, r = WHEEL; y = low_at(cx, cs); n = 10
    def disc(dy, q): return [(sd * cx + q * math.cos(i / n * math.tau), y + dy + (q * math.cos(i / n * math.tau)) * sd * .105, -cs + q * math.sin(i / n * math.tau)) for i in range(n)]
    shape(m, [disc(.09, .285), disc(.05, .310), disc(.016, .285), disc(.014, .185), disc(.032, .170), disc(.036, .07), disc(.016, .06)], lambda k, *_: RUBBER if k < 2 else mul(RUBBER, 1.35) if k == 2 else STEEL_L if k == 3 else ALLOY if k == 4 else STEEL_L, g, crease=.6, hide=(-1,))
    low_ = [q for q in sk.polys if sum(c[1].y for c in q) <= 0]
    plate(m, low_, ring_(r - .008) + [lambda x, y, s: -(abs(x) - cx) * .79 - (s - cs) * .61], wing_coat, gs, h=.004, gap=0., rims=True, tone=.95, sink=1.4); plate(m, low_, leg, wing_coat, gs, h=.006, gap=.008, tone=1.05, rims=True, hole=[ring_(r - .012)])
    for t in (.45,): lug(m, sk, (sd * (.68 + t * .74), 0, .10 + t * .25), (.03, .16, .012), mul(UNDER, .75), gs, n=(0, -1, 0), up=.005)

# ---------- 尾段 ----------
HORN = lambda x, y, s: ((abs(x) - 1.235) * .30 + (s - 6.06) * .295) / .42          # 升降舵的角形平衡：這條斜線外側的翼尖跟著升降舵動
def tail_top(sd): return (lambda x, y, s: abs(x) - .95 - .5 * (s - 5.8)) if sd > 0 else (lambda x, y, s: abs(x) - .7 + .5 * (s - 5.8))

def tail_depth(p): d = table(TPLAN, min(abs(p.x), 1.605))[1] + p.z; return .025 if d < .01 else min(.010, .3 * d)

def tail():
    m = Craft('spitfire_tail'); g, gfin, grud, gs, ge, gi = 14, 28, 19, 25, 45, 57; F = FUSE.polys
    a = shrunk(JOINT + .0005); shape(m, [inset(a, .80, .82, -.09, .13), inset(a, .88, .90, -.09, 0), a, shrunk(5.70), shrunk(6.185)], lambda k, *_: INSIDE if k < 1 else BARE if k == 1 else GAP, g, inner=(-1, 0, 1), crease=.8)
    m.fix = gi
    for x, y in ((-.13, .18), (.13, .18), (-.11, -.36), (.11, -.36)): block(m, (.05, .05, .10), (x, y, -JOINT - .06), SPAR, STL)
    block(m, (.34, .03, .03), (0, -.02, -JOINT - .09), SPAR, PLAIN); rod(m, (-.05, -.05, -JOINT - .13), (-.07, -.08, -JOINT + .02), .008, STEEL_L); rod(m, (.05, -.05, -JOINT - .13), (.05, -.02, -JOINT + .03), .008, STEEL_L)
    cams = [rough(lambda x, y, s, f=f: f(x, y, -s), .02) for f in CAMO[2:]]; low = over(5.2, -.20, 6.2, -.26)
    for sd in (-1, 1):
        for a, b, c, k, h in ((JOINT, 5.72, low, PAINT, .003), (5.72, 6.19, low, PLAIN, .0), (JOINT, 5.62, neg(low), PLAIN, .0), (5.62, 5.94, neg(low), PLAIN, .003), (5.94, 6.19, neg(low), PLAIN, .0)): plate(m, F, [aft(a), fwd(b), c], coat, g, k, h, split=cams + [keel(.17)], side=sd)
        cover(m, FUSE, (sd * .2, -.33, 5.36), (.065, .065), coat, g, sides=8); lug(m, FUSE, (sd * .1, -.10, 6.02), (.24, .03, .02), mul(GREY, .8), g)
    for a, b in ((JOINT, 5.62), (5.62, 5.94), (5.94, 6.19)): plate(m, F, [aft(a), fwd(b)], UNDER, g, near=lambda q: abs(sum(c[0].x for c in q)) < 1e-4 and q[0][0].y < 0)          # 正中間的底
    # 垂直安定面：前緣一片、中間兩片；y 1.06 以上歸方向舵（角形平衡）
    rows = []
    for y, le, t in ((.27, 5.22, .070), (.40, 5.38, .08), (.56, 5.60, .072), (.80, 5.72, .062), (1.05, 5.86, .046), (1.155, 5.955, .034), (1.225, 6.07, .02)):
        c = RUD - .012 - le; h = [(t * .55, y, -(le + c * .12)), (t * .92, y, -(le + c * .45)), (t, y, -(le + c))]; rows.append([(0, y, -le)] + h + [(-x, y, z) for x, y, z in reversed(h)])
    fin = Skin(rows, .012, (True, True)); body = [([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gfin, True, False) for q in fin.polys]; m.put(body)
    nose = over(5.94, 1.06, 5.72, .21); side_ = [q for q in fin.polys if abs(q[0][1].y) < .9 and abs(q[0][1].z) < .95]
    plate(m, side_, [neg(nose), below(.55)], camo, gfin, PLAIN, .002, split=cams, sink=.1); plate(m, side_, [neg(nose), above(.55), below(1.06)], camo, gfin, PLAIN, .0, split=cams)
    for sd in (-1, 1):
        plate(m, side_, [nose, below(.60)], camo, gfin, PAINT, .003, split=cams, side=sd); plate(m, side_, [nose, above(.60), below(1.06)], camo, gfin, PLAIN, .0, split=cams, side=sd)
        cover(m, fin, (sd * .08, .37, 5.60), (.05, .05), camo, gfin, sides=8, n=(sd, 0, 0))
        for y in (.42, .92): lug(m, fin, (sd * .07, y, RUD - .02), (.06, .045, .012), STEEL_L, gfin, n=(sd, 0, 0))
    plate(m, side_, [above(1.06)], camo, grud, PLAIN, .003, split=cams)
    # 方向舵：布面，看得到一根一根肋條；後緣有調整片與尾燈
    rows = []; RIBS = (-.145, .04, .21, .40, .556, .73, .915, 1.077)
    for y, te, t in ((-.415, 6.27, .02), (-.31, 6.56, .048), (-.145, 6.70, .060), (.04, 6.765, .066), (.21, 6.785, .068), (.40, 6.78, .067), (.73, 6.725, .058), (.915, 6.665, .050), (1.077, 6.575, .041), (1.19, 6.46, .029), (1.24, 6.34, .018)):
        c = te - RUD - .014; rows.append([(t, y, -(RUD + .014)), (t * .66, y, -(RUD + .014 + c * .5)), (0, y, -te), (-t * .66, y, -(RUD + .014 + c * .5)), (-t, y, -(RUD + .014))])
    TE = [(r[2][1], -r[2][2]) for r in rows]; rud = Skin(rows, lambda p: .03 if abs(p.x) < 1e-4 else min(.012, .6 * abs(p.x)), (True, True)); m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, grud, True, False) for q in rud.polys])
    tab = [above(.22), below(.71), aft(6.64)]; plate(m, rud.polys, [], camo, grud, hole=[tab], gap=.005, tone=1., sink=.3); plate(m, rud.polys, tab, lambda x, y, s, n: mul(camo(x, y, s), .85), grud, h=.002, gap=.005, sink=.3)
    for y in RIBS: plate(m, rud.polys, [above(y - .011), below(y + .011), aft(RUD + .04), fwd(table(TE, y)[0] - .05)], lambda x, y, s, n: mul(camo(x, y, s), 1.22), grud, PLAIN, .006, gap=0., tone=1., near=lambda q: abs(q[0][1].x) > .7)
    shape(m, [[(sx * t * .55, y, -s) for sx, s in ((1, RUD - .03), (1, RUD + .03), (-1, RUD + .03), (-1, RUD - .03))] for y, t in ((-.36, .03), (.3, .066), (1.05, .044))], GAP, grud, flat=True)
    m.fix = grud; can(m, (0, .056, -6.74), (0, .056, -6.815), .022, STEEL, PLAIN, 6); can(m, (0, .056, -6.815), (0, .056, -6.835), .016, GLASS_L, PLAIN, 6)
    bump(m, FUSE, (.1, -.10, 5.92), (.1, -.10, 6.16), ((0, .008, .002), (.5, .024, .028), (1, .008, .012)), camo, g); rod(m, (.105, -.095, -6.12), (.085, -.08, -6.38), .010, STEEL_L); lug(m, rud, (.06, -.08, 6.38), (.05, .03, .03), STEEL_L, grud, n=(1, 0, 0))
    # 水平尾翼與升降舵
    for sd in (-1, 1):
        rows = []
        for x in (.06, .30, .80, 1.2, 1.45, 1.605):
            le, te = table(TPLAN, x); c = te - le; t = .045 * c * (1 - .25 * x / 1.6); h = min(HINGE, le + c * .8); q = [(.12, .62), (.42, 1.)]
            rows.append([(sd * x, TAIL_Y, -le)] + [(sd * x, TAIL_Y + t * b, -(le + (h - le) * a)) for a, b in q] + [(sd * x, TAIL_Y + t * .62, -h), (sd * x, TAIL_Y, -te), (sd * x, TAIL_Y - t * .62, -h)] + [(sd * x, TAIL_Y - t * b, -(le + (h - le) * a)) for a, b in reversed(q)])
        sk = Skin(rows, tail_depth, (True, True)); P = sk.polys; m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gs, True, False) for q in soup([rows[0], rows[2], rows[4], rows[5]], tail_depth, (True, True))[0]])
        fn = rough(tail_top(sd), .02); col = lambda x, y, s, n, fn=fn, sd=sd: (((GREY, GREEN) if sd > 0 else (GREEN, GREY))[fn(x, y, s) > 0] if n.y > 0 else UNDER); up = lambda q: sum(c[1].y for c in q) > 0; dn = lambda q: sum(c[1].y for c in q) <= 0
        st = [fwd(HINGE - .012), off(neg(HORN), -.010)]; edge = behind(.06, 5.44, 1.5, 5.93); tab = [out_(.52), in_(1.04), aft(6.45)]; mv = [fwd(HINGE + .012), off(neg(HORN), .010)]
        plate(m, P, st + [neg(edge)], col, gs, PLAIN, .003, split=[fn], gap=.007)
        for x0, x1, k, h in ((.06, .56, PAINT, .0), (.56, 1.02, PLAIN, .003), (1.02, 1.6, PLAIN, .0)):
            plate(m, P, st + [edge, out_(x0), in_(x1)], col, gs, k, h, split=[fn], near=up); plate(m, P, st + [edge, out_(x0), in_(x1)], col, gs, k, h, near=dn)
        plate(m, P, [out_(.10), in_(.80)], col, ge, PLAIN, .002, split=[fn], hole=[mv, tab], gap=.006, sink=.3); plate(m, P, [out_(.80)], col, ge, PLAIN, .002, split=[fn], hole=[mv, tab], gap=.006, sink=.3)
        for x in (.28, .46, 1.14, 1.32): plate(m, P, [out_(x - .010), in_(x + .010), aft(HINGE + .03), fwd(table(TPLAN, x)[1] - .08)], lambda x, y, s, n, col=col: mul(col(x, y, s, n), 1.2), ge, PLAIN, .009, gap=0., tone=1.)
        plate(m, P, tab, lambda x, y, s, n, col=col: mul(col(x, y, s, n), .82), ge, PLAIN, .003, gap=.004, sink=.3)
        lug(m, sk, (sd * .78, 0, 6.36), (.13, .02, .022), STEEL_L, ge, n=(0, 1, 0)); lug(m, sk, (sd * .30, 0, HINGE), (.07, .05, .012), STEEL_L, gs, n=(0, 1, 0)); lug(m, sk, (sd * 1.0, 0, HINGE), (.07, .05, .012), STEEL_L, gs, n=(0, 1, 0))
        for x, s in ((.35, 5.40), (.95, 5.52)): chip(m, sk, (sd * x, 0, s), (.018, rnd.uniform(.03, .07)), BARE, gs, n=(0, 1, 0), up=.010)
    # 尾輪：Mk IX 的尾輪不收，一直露在外面；支柱、叉、輪胎
    m.fix = gi; at = (0, -.655, -6.17); rod(m, (0, -.36, -5.72), (0, -.50, -5.92), .062, rgb(0x5a5546), CLOTH, 6, (False, True), .046); rod(m, (0, -.46, -5.86), (0, -.565, -6.04), .036, UNDER, PLAIN, 6); rod(m, (0, -.55, -6.01), (0, -.60, -6.10), .026, STEEL_L, PLAIN, 6)
    for sd in (-1, 1): slab(m, [(sd * .050, -.575, -6.06), (sd * .050, -.56, -6.12), (sd * .050, -.65, -6.20), (sd * .050, -.68, -6.15)][::sd], .012, STEEL, gi); can(m, (sd * .02, at[1], at[2]), (sd * .042, at[1], at[2]), .062, STEEL_L, PLAIN, 6)
    block(m, (.11, .03, .06), (0, -.572, -6.09), STEEL, PLAIN); tyre(m, at, .095, .036, 'x', RUBBER, PLAIN, 8, 4)
    return m

# ---------- 螺旋槳 ----------
def prop():
    """Rotol 四葉槳，直徑 3.27 公尺；從機頭看逆時針轉（繞 +z 正轉）。壓製木槳葉，槳尖四吋黃漆"""
    m = Craft('spitfire_prop'); g = 9; n = 12
    def disc(z, r): return [(r * math.cos((i + .5) / n * math.tau), r * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [disc(-.155, .20), disc(-.155, .322), disc(-.105, .318)], lambda k, *_: ALLOY if k < 1 else mul(SKY, .8), g, tone=.95); shape(m, [disc(-.10, .306), disc(-.095, .306)], GAP, g, hide=(-1, 1))              # 背板與縫
    shape(m, [disc(-.092, .315), disc(.06, .297), disc(.165, .262)], lambda k, x, y, s, nn: mul(SKY, .94 if int((math.atan2(y, x) + math.pi) / math.tau * 14) % 7 < 3 else 1.04), g, hide=(-1, 2)); shape(m, [disc(.160, .250), disc(.176, .250)], GAP, g, hide=(-1, 1))
    shape(m, [disc(.170, .260), disc(.26, .217), disc(.345, .155), disc(.41, .085), disc(.45, .012)], lambda k, *_: mul(SKY, 1.04 if k < 2 else 1.1), g, hide=(-1,))
    sk = Skin([disc(-.092, .315), disc(.06, .297), disc(.165, .262), disc(.26, .217), disc(.345, .155), disc(.41, .085)], .01)
    for a, z, q, c in ((.7, .30, (.03, .02), BARE), (2.6, .20, (.02, .045), ALLOY), (4.0, .02, (.04, .02), ALLOY)): chip(m, sk, (.3 * math.cos(a), .3 * math.sin(a), -z), q, c, g, up=.005)
    for i in range(7): a = (i + .25) / 7 * math.tau; r = .312; p = V((r * math.cos(a), r * math.sin(a), -.05)); u = V((-math.sin(a), math.cos(a), 0)) * .013; w = V((0, 0, .013)); o = V((math.cos(a), math.sin(a), 0)) * .012; q = [p + u, p + w, p - u, p - w]; m.put([([c, d, p + o], None, [STEEL_L] * 3, PLAIN, g, True, False) for c, d in zip(q, q[1:] + q[:1])] + [(rev(q), None, [STEEL_L] * 4, PLAIN, g, False, False)])
    for k in range(4):
        cs, sn = ((1, 0), (0, 1), (-1, 0), (0, -1))[k]; turn = lambda p: (p[0] * cs - p[1] * sn, p[0] * sn + p[1] * cs, p[2]); gb = 66 + k * 5
        tube_ = lambda r, y, e=6: [turn((r * math.cos((i + .5) / e * math.tau), y, r * math.sin((i + .5) / e * math.tau) + .02)) for i in range(e)]
        shape(m, [tube_(.095, .22), tube_(.092, .325), tube_(.078, .33), tube_(.074, .40)], lambda j, *_: SOOT if j < 1 else mul(SKY, .7) if j == 1 else STEEL, gb, hide=(-1, 3))          # 整流罩的槳根開口、鋼套
        rows = []
        for r, c, t, deg in ((.385, .125, .10, 60), (.50, .20, .058, 51), (.72, .255, .040, 43), (1.05, .258, .026, 35), (1.36, .20, .016, 29), (1.533, .140, .011, 26), (1.635, .05, .006, 24)):
            a = math.radians(deg); ux, uz = math.cos(a), math.sin(a); f = lambda e, h: turn((-ux * c * e + uz * h * t, r, uz * c * e + ux * h * t + .02))                                    # e：前緣 .45、後緣 -.55；h：正反面
            rows.append([f(.45, 0), f(.26, .5), f(-.12, .42), f(-.55, 0), f(-.12, -.34), f(.26, -.42)])
        def paint(j, x, y, s, nn):
            r = math.hypot(x, y)
            return YELLOW if r > 1.533 else mul(BLACK, (.96, 1.06, 1.14, 1.2, 1.28, 1.3, 1, 1)[max(j, 0)])
        shape(m, rows, paint, gb, crease=.4, hide=(-1,))
        for i in (0, 1): a, b = rows[2 + i][0], rows[3 + i][0]; rod(m, a, b, .007, BRASS if i else STEEL_L, PLAIN, 4)      # 前緣外半截的護條
    return m

if __name__ == '__main__':
    models = [engine(), hull_mid(), glass(), wing('spitfire_wingL', 1), wing('spitfire_wingR', -1), tail(), prop()]
    for m in models:
        if m.name not in ('spitfire_prop', 'spitfire_glass'): WHOLE.extend(m.parts)          # 環境陰影要看整架：槳會轉、玻璃透光，不算
    export(models, 'allies')
