# 美軍 C-47 空中列車運輸機（Skytrain，英軍叫達科塔；Blender 腳本），1944 年 6 月 6 日空投諾曼第的樣子，另外附空投箱與貨物降落傘。
# 用法：blender --background --python abendrot-godot/tools/blender/skytrain.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
#   data/allies 每次整個重寫、只裝這支腳本的模型；轉檔只轉裡面有的，不會動到 assets/allies 其他檔案（和 spitfire.py 一樣）。做完要改別的盟軍模型就重跑那一支。
#   蒙皮、檢修蓋、斷面、烤陰影的工具都用 spitfire.py 那一套，這裡只有這架飛機自己的形狀。
# 拆成八件：skytrain_hull 機身（含中央翼段、短艙後半、貨艙內部、機腹掛架）、wingL／wingR 外翼段、engL／engR 防火牆以前的發動機、tail 尾段、prop 螺旋槳（左右共用）、glass 玻璃。
#   除了 prop 原點都相同：左右在中線、上下在推力線、前後在主翼前緣往後 27% 弦長（約是重心）。遊戲座標 +x 左舷、+z 機頭；下面的 s＝原點往後幾公尺（z＝-s）。
#   prop 原點在槳轂，放在 (±2.86, 0, 3.20)。接合面照實機：外翼在離中線 3.64 公尺的螺栓接縫、發動機在防火牆（s -1.53）、尾段在 s 9.08 的製造分段線。
# 尺寸來源：
#   翼展 29.11 公尺（95 呎 6 吋）、全長 19.43（63 呎 9 吋）、NACA 2215 → 2206 翼剖面：https://en.wikipedia.org/wiki/Douglas_C-47_Skytrain
#   輪廓與接縫、窗、門、鉸鏈、掛輪位置量自三視圖：https://drawingdatabase.com/douglas-c-47-skytrain/ ；對照 https://airpages.ru/us/c47.shtml 、https://commons.wikimedia.org/wiki/File:Douglas_C-47_Skytrain_drawings.svg
#     （三視圖的翼展和全長比例差 2.5%，左右與上下用翼展、前後用全長各自換算）
#   貨艙門寬 2.15 公尺（84.5 吋）：https://ww2aircraft.net/forum/threads/dimensions-of-cargo-door-on-c-47.49323
#   六具傘包掛架（機腹兩排、每排三具，左右稍微錯開）、捆包的長相：技令 AN 01-40NC-2 圖 605、607 與 1944 年照片，https://twinbeech.com/C-47parapackracksforsale.htm
#   A-5 投放容器 113 × 60 × 60 公分、端面與傘布用顏色分內容（黃＝軍械、彈藥）：https://kampfgruppewillow.blogspot.com/2026/06/usaaf-c-47-para-packs.html
#   貨艙內部（肋條、縱桁、地板滑槽、折疊座椅、中央通風管）：https://en.wikipedia.org/wiki/File:C-47inside.jpg
#   條紋與塗裝（橄欖褐褪成棕色、灰色機腹、黑色除冰帶、外翼根部的條紋）：https://commons.wikimedia.org/wiki/File:C47_Skytrain_-_Duxford_D-Day_Show_2014_(cropped).jpg ；雙發機每條 24 吋（0.61 公尺）：https://en.wikipedia.org/wiki/Invasion_stripes
#   R-1830 雙黃蜂：兩排各七缸、直徑 1.22 公尺：https://en.wikipedia.org/wiki/Pratt_%26_Whitney_R-1830_Twin_Wasp
# 取捨：
#   空投時兩扇貨艙門都拆掉，門框後緣留下鉸鏈座。門口看得到肋條、滾輪地板、靜力索鋼纜、跳傘燈。
#   機身條紋的前後位置、掛架的前後距離、發動機後半段、貨艙裡的小東西是看照片估的。起落架收起，主輪露出下半個；尾輪不收。
#   天線鋼索不做（尾段被打掉會懸空）。不放星徽、編號、機鼻圖。蒙皮縫比實機寬，不然遊戲裡看不到。
#   空投箱照遊戲要的大小（3.4 × 2.8 × 1.9 公尺）做成一整個托盤的箱子加兩捆 A-5，比實機一具掛架掛的大，是給玩家走過去領的，不是史實的單件。
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import spitfire as sp
from spitfire import *

OD, FADE, OLIVE, NEUT = rgb(0x5b5840), rgb(0x6d5f48), rgb(0x47503a), rgb(0x8b9191)        # 橄欖褐、曬褪的棕、邊緣補的中綠、機腹灰
BOOT_, METAL, LINER, LINER_D = rgb(0x2e2f30), rgb(0x9a9b93), rgb(0x7c8566), rgb(0x565e48)     # 除冰帶的黑橡膠、裸鋁、貨艙的鉻酸鋅綠
WEB, CANV, CANV_L, YEL = rgb(0xb5a77c), rgb(0x6f6a46), rgb(0x8a8258), rgb(0xc09a3a)           # 織帶、帆布、捆包端面的黃
sp.TONES = (.86, .94, 1., 1.06, 1.13)
GW = .015                                            # 蒙皮縫的半寬（比噴火寬：機體大三倍，鏡頭也退得遠）
ENG_X, FIRE, JOIN, TAILCUT = 2.86, -1.53, 3.64, 9.08
PROP_AT = (ENG_X, 0, 3.20)
INCH24 = .6096
FS = [7.30 + INCH24 * i for i in range(6)]           # 機身條紋
WS = [3.80 + INCH24 * i for i in range(6)]           # 機翼條紋（從外翼根往外）

# ---------- 大量三角形用的「蓋住了沒」：抽樣比噴火稀，縫寬也比較寬 ----------
def buried(tree, a, b, c, n):
    u = (b - a).normalized(); w = n.cross(u); m = (a + b + c) / 3
    ray = [(n * math.cos(t) + (u * math.cos(q) + w * math.sin(q)) * math.sin(t)) for t, q in FAN]
    for p, q in ((a, b), (b, c), (c, a)):
        h = math.ceil((q - p).length / .008)
        for i in range(h + 1):
            o = p + (q - p) * (i / h); o = o + (m - o).normalized() * .002 + n * .0006
            if tree.ray_cast(o, n, .06)[0] is None: return False
    k = min(24, max(2, math.ceil(max((b - a).length, (c - a).length, (c - b).length) / .03)))
    for i in range(k + 1):
        for j in range(k + 1 - i):
            p = a + (b - a) * (i / k) + (c - a) * (j / k); p = p + (m - p) * .03 + n * .0006
            for d in ray:
                if tree.ray_cast(p, d, .06)[0] is None: return False
    return True
sp.buried = buried

ALONE = ('skytrain_prop', 'skytrain_glass', 'skytrain_crate', 'skytrain_chute')      # 陰影只看自己的
class Plane(Craft):
    def build(self):
        name = self.name
        if name in ALONE: self.name = 'spitfire_prop'
        try: return super().build()
        finally: self.name = name
    def _vert(self, P, N, I, C, v, n, c, kind, *rest):
        kit.Model._vert(self, P, N, I, C, v, n, c, kind, *rest); x, y, z = P[-1]; s = -z; a = I[-1][3] / 255; k = .52 + .48 * a
        if rest[0] in DEEP: k = .50 + .46 * a                                   # 貨艙、座艙、整流罩裡面：陰影烤淡一點才看得到東西
        elif self.name.startswith('skytrain_') and self.name not in ALONE: k *= grime(abs(x), y, s)
        elif self.name == 'skytrain_chute': k = .78 + .22 * a
        C[-1] = tuple(min(1, q * k) for q in C[-1][:3]) + (1.,)
DEEP = {52, 54, 56, 58, 60, 61, 63, 65}

def grime(x, y, s):
    """排氣管後面的油煙（外側、機翼上下都有）、機腹中線的油漬"""
    k = 1.
    if s > -1.3 and abs(x - 3.55) < .5: k *= 1 - .42 * math.exp(-((x - 3.55) / .22) ** 2) * max(0, 1 - (s + 1.3) / 5.2)
    if abs(x - ENG_X) < .5 and y < -.4 and s > -.6: k *= .82
    if x < .35 and y < .3 and -3 < s < 9: k *= .88
    return k

# ---------- 機身外形：s、上緣、下緣、半寬、最寬處的高度、上下半的方圓 ----------
NOSE = [(-5.92, .80, .64, .06, .72, 2, 2), (-5.85, .97, .47, .22, .73, 2, 2), (-5.70, 1.11, .35, .395, .74, 2.05, 2), (-5.40, 1.27, .22, .585, .76, 2.1, 2.1), (-5.0, 1.395, .05, .715, .80, 2.4, 2.2), (-4.5, 1.45, -.09, .835, .87, 3.0, 2.3),
        (-4.1, 1.47, -.155, .90, .93, 3.6, 2.4), (-3.765, 1.50, -.20, .95, .97, 4.0, 2.4)]
BODY = [(-3.765, 2.18, -.20, .95, .97, 2.3, 2.4), (-3.0, 2.29, -.27, 1.06, 1.0, 2.2, 2.45), (-2.0, 2.37, -.315, 1.165, 1.03, 2.1, 2.5), (-1.0, 2.40, -.325, 1.235, 1.05, 2.05, 2.55), (0, 2.405, -.31, 1.245, 1.05, 2.05, 2.6), (2, 2.405, -.30, 1.245, 1.05, 2.05, 2.6), (3.2, 2.40, -.275, 1.24, 1.05, 2.05, 2.6),
        (4.5, 2.395, -.20, 1.225, 1.06, 2.05, 2.5), (5.5, 2.38, -.12, 1.19, 1.08, 2.05, 2.5), (6.5, 2.35, -.01, 1.09, 1.11, 2.05, 2.4), (7.5, 2.31, .125, .975, 1.16, 2.05, 2.3), (8.3, 2.26, .24, .865, 1.21, 2.0, 2.2), (9.08, 2.19, .37, .765, 1.25, 2.0, 2.1),
        (10, 2.13, .58, .62, 1.33, 2.0, 2.0), (11, 2.10, .82, .43, 1.42, 1.9, 2.0), (12, 2.06, 1.05, .235, 1.48, 1.9, 2.0), (13, 1.98, 1.28, .10, 1.5, 2, 2), (13.3, 1.80, 1.35, .05, 1.48, 2, 2), (13.5, 1.53, 1.40, .03, 1.46, 2, 2)]
ARC = [72, 54, 36, 18, 0, -20, -40, -60, -80]        # 一圈 19 點
def rim_(row, grow=0.):
    t, b, w, ym, nt, nb = row; side = []
    for a in ARC:
        r = math.radians(abs(a)); n = nt if a > 0 else nb
        side.append(((w + grow) * math.cos(r) ** (2 / n), ym + ((t - ym + grow) if a > 0 else (b - ym - grow)) * math.sin(r) ** (2 / n)))
    return [(0, t + grow)] + side + [(-x, y) for x, y in reversed(side)]
def ring(s, grow=0.): return rim_(table(BODY if s >= -3.766 else NOSE, s), grow)
def loop(s, grow=0.): return [(x, y, -s) for x, y in ring(s, grow)]
def half(s, y, k=0.):
    """機身在高度 y 的半寬"""
    r = ring(s, k)[:10]
    for a, b in zip(r, r[1:]):
        if b[1] <= y <= a[1]: return a[0] + (b[0] - a[0]) * (a[1] - y) / (a[1] - b[1])
    return r[1][0]
DEPTH = .022
NR = [-5.92, -5.85, -5.70, -5.40, -5.0, -4.5, -4.1, -3.766]
BR = [-3.765, -3.0, -2.0, -1.2, .75, 2.70, 4.65, 5.5, 6.5, 7.5, 8.3, TAILCUT]          # 站位避開側窗，窗洞才不會把蒙皮切得太碎
TR = [TAILCUT, 10.2, 11.8, 13.0, 13.3, 13.5]
NOSE_SK = Skin([loop(s) for s in NR], DEPTH, (True, False)); FUSE = Skin([loop(s) for s in BR], DEPTH); REAR = Skin([loop(s) for s in TR], DEPTH, (False, True))

# ---------- 塗裝 ----------
def edge_line(s): return table([(-5.95, .62), (-5.2, .32), (-4.2, .10), (-2, -.03), (3, .02), (6, .20), (9, .62), (11.5, 1.10), (13.5, 1.50)], s)[0]
EDGE = lambda x, y, s: y - edge_line(s) + .05 * noise.noise(V((1 if x > 0 else 7, 3, s * 1.1)))      # 上下兩色的分界：噴漆的邊，微微起伏
def fade(c, x, y, s):
    t = .30 + .45 * noise.noise(V((x * .5 + 9, y * .8, s * .55))); return mix(c, FADE, max(0, min(1, t + (.35 if y > 2 else 0))))
def stripe(i, lo=False): t = (1.04, .95, 1.0, .97, 1.05)[i % 5]; return mul(BLACK if i % 2 else mul(WHITE, 1.1) if not lo else WHITE_U, t)
def coat(x, y, s, n=None):
    if FS[0] < s < FS[5]: return stripe(int((s - FS[0]) / INCH24), y < 1)
    return fade(OD, x, y, s) if EDGE(x, y, s) > 0 else NEUT
LINES = [rough(aft(f), .02) for f in FS]

def local(sk, at, r, n=None):
    """大曲面切出零件附近的一小塊（蒙皮的格子很大，貼小蓋子之前先剪小）"""
    p = sk.at(*at, n)[0]; o = Skin.__new__(Skin); o.tree = sk.tree; o.polys = []
    box_ = [lambda x, y, s: x - p.x + r, lambda x, y, s: p.x + r - x, lambda x, y, s: y - p.y + r, lambda x, y, s: p.y + r - y, lambda x, y, s: s + p.z + r, lambda x, y, s: r - s - p.z]
    for q in sk.polys:
        w = [q]
        for f in box_: w = [c for g in w for c in clip(g, f)]
        o.polys += w
    return o
def cover(m, sk, at, half_, col, gid, up=.015, n=None, **k): return sp.cover(m, local(sk, at, max(half_) * 1.25 + .05, n), at, half_, col, gid, up=up, n=n, **({'frame': .020} | k))
def chip(m, sk, at, r, col, gid, n=None, up=.008, k=6): sp.chip(m, local(sk, at, max(r) * 1.3, n), at, r, col, gid, n=n, up=up, k=k)

def gate(pts):
    """側面 (s, y) 平面上的凸多邊形 → 切割函式"""
    c = (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)); out = []
    for a, b in zip(pts, pts[1:] + pts[:1]):
        f = over(a[0], a[1], b[0], b[1]); out.append(f if f(0, c[1], c[0]) > 0 else neg(f))
    return out
def grown(pts, k):
    c = (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)); return [(s + k * (1 if s > c[0] else -1), y + k * (1 if y > c[1] else -1)) for s, y in pts]
DOOR = [(5.45, .47), (5.57, .36), (7.40, .56), (7.54, .69), (7.54, 2.00), (7.40, 2.12), (5.57, 2.15), (5.45, 2.04)]
def pane(s): return [(s - .20, 1.085), (s - .20, 1.395), (s + .20, 1.395), (s + .20, 1.085)]
WIN = [(sd, -.71 + .975 * i) for sd in (1, -1) for i in range(6 if sd > 0 else 7)]           # 左舷六扇、右舷七扇
def side_hole(sd, f): return [lambda x, y, s: x * sd - .3] + f
HOLES = [side_hole(1, gate(DOOR))] + [side_hole(sd, gate(pane(s))) for sd, s in WIN]
def reach(h, s0, s1, sd): return [w for (a, s), w in zip([(1, 6.5)] + WIN, h) if a == sd and s0 - (1.1 if s == 6.5 else .25) < s < s1 + (1.1 if s == 6.5 else .25)]

def strip(sts, i, k=1):
    """第 i 條折線（ARC 的編號）當接縫：剛好落在外形的折邊上，不會多切出三角形。k＝+1 取上面、-1 取下面"""
    P = [(s, ring(s)[i]) for s in sts]; ax = i in (1, 9)
    def f(x, y, s):
        j = max([q for q in range(len(P) - 1) if P[q][0] <= s + 1e-6] or [0]); (a, p), (b, q_) = P[j], P[j + 1]; u = (s - a) / (b - a); xl, yl = p[0] + (q_[0] - p[0]) * u, p[1] + (q_[1] - p[1]) * u
        return k * ((xl - abs(x)) * (1 if i == 1 else -1) if ax else y - yl)
    return f
def belt(sts, hi, lo):
    """從第 hi 條折線到第 lo 條折線之間（hi＝0 到頂、lo＝10 到底）"""
    return ([strip(sts, hi, -1)] if hi else []) + ([strip(sts, lo, 1)] if lo < 10 else [])
def skin(m, sk, cuts, col, gid, kind=PLAIN, h=0., **k): plate(m, sk.polys, cuts, col, gid, kind, h, **({'gap': GW} | k))
def raw(m, polys, col, gid, flip=False, inner=True, depth=False):
    out = []
    for q in polys:
        P = [c[0] - c[2] * c[3] if depth else c[0] for c in q]; n = -q[0][1] if flip else q[0][1]; c = sum(P, V((0, 0, 0))) / len(P); k = col(c.x, c.y, -c.z, n) if callable(col) else col
        g = gid
        if isinstance(k[0], tuple): k, g = k
        out.append((P[::-1] if flip else P, None, [k] * len(P), PLAIN, g, True, inner))
    m.put(out)

def bundle(m, c, L, R, gid, tip=YEL, up=(0, 1, 0), along=(0, 0, 1), tone=1., n=7, chute=True):
    """A-5 投放容器：帆布捲、兩道織帶、軟墊端面；一頭綁著傘包"""
    c, a, u = V(c), V(along).normalized(), V(up).normalized(); w = a.cross(u); R_ = lambda t, r: [c + a * t + (u * math.cos((i + .5) / n * math.tau) + w * math.sin((i + .5) / n * math.tau) * 1.06) * r for i in range(n)]
    h = L / 2; shape(m, [R_(-h, R * .66), R_(-h + .09, R * .97), R_(-.02, R * .96), R_(h - .09, R * .97), R_(h, R * .66)], lambda k, *_: (tip if k in (-1, 0, 3, 4) else mul(CANV, tone * (1.0 if k % 2 else .92)), CLOTH), gid, CLOTH)
    for t in (-h * .5, h * .5): shape(m, [R_(t - .04, R * 1.01), R_(t + .04, R * 1.01)], WEB, gid + 1, hide=(-1, 1), crease=.5)
    if chute: shape(m, [[c + a * (h + d) + (u * math.cos(i / 6 * math.tau) + w * math.sin(i / 6 * math.tau)) * r for i in range(6)] for d, r in ((-.02, R * .62), (.15, R * .50))], (mul(CANV_L, 1.1), CLOTH) and mul(CANV_L, 1.1), gid, CLOTH, hide=(-1,))

# ---------- 座艙罩的點（半邊）：下緣、上緣、屋頂 ----------
SILL = [(0, 1.405, -4.97), (.56, 1.40, -4.52), (.795, 1.365, -4.30), (.895, 1.35, -3.80)]
HEAD = [(0, 1.78, -4.82), (.51, 1.765, -4.42), (.715, 1.755, -4.22), (.79, 1.745, -3.80)]
def full(p): return [p[i] for i in range(len(p))] + [(-x, y, s) for x, y, s in p[:0:-1]]
def vz(p): return V((p[0], p[1], -p[2]))
R0 = ring(-3.765)
ROOF_ = [HEAD[:3] + [HEAD[3]], [(0, 1.90, -4.67), (.47, 1.855, -4.32), (.69, 1.80, -4.14), (.792, 1.75, -3.79)], [(0, 2.03, -4.36), (.44, 1.965, -4.08), (.68, 1.87, -3.97), (.796, 1.752, -3.78)], [(0, 2.18, -3.765), (.50, 2.06, -3.765), (.72, 1.86, -3.765), (half(-3.765, 1.755), 1.755, -3.765)]]
ROOF_[3] = [(0, R0[0][1], -3.765)] + [(half(-3.765, y), y, -3.765) for y in (2.07, 1.90, 1.755)]
ROOF = Skin([[(x, y, -s) for x, y, s in [(-a, b, c) for a, b, c in r[:0:-1]] + r] for r in ROOF_], .02); ROOF.polys = soup([[(x, y, -s) for x, y, s in [(-a, b, c) for a, b, c in r[:0:-1]] + r] for r in ROOF_], .02, wrap=False, fold=True)[0]
WEDGE = [behind(0, SILL[0][2] - .02, SILL[1][0], SILL[1][2] - .02), behind(SILL[1][0], SILL[1][2] - .02, SILL[2][0], SILL[2][2] - .02), above(1.33), in_(.93)]      # 擋風玻璃後面的範圍（機鼻蒙皮挖掉）

def tub(s):
    r = ring(s, -DEPTH); xs = half(s, 1.33, -DEPTH); r[:5] = [(0, .58), (.45, .58), (xs - .10, .66), (xs - .05, 1.31), (xs, 1.33)]; r[-4:] = [(-x, y) for x, y in r[4:0:-1]]; return [(x, y, -s) for x, y in r]

def inset2(r, k, cy, ds): return [(x * k, cy + (y - cy) * k, z - ds) for x, y, z in r]

FLOOR = .33
def liner(s):
    r = ring(s, -.10); out = [r[i] for i in (0, 2, 3, 4, 5)] + [(half(s, .66, -.10), .66), (half(s, FLOOR, -.10), FLOOR), (.28, FLOOR)]; return [(x, y, -s) for x, y in out] + [(-x, y, -s) for x, y in reversed(out[1:])]

def hull():
    m = Plane('skytrain_hull'); g, gb, gi = 33, 40, 52
    # 芯：機鼻、座艙槽、貨艙外壁（門窗開洞）、尾端斷面
    st = [-5.85, -5.40, -4.9, -4.34]; R = [[(0, .72, 5.90)] * 19] + [loop(s, -DEPTH) for s in st] + [tub(-4.335), tub(-3.80)] + [loop(s, -DEPTH) for s in (-3.765, -1.2, 2.70, 5.5, 7.5, TAILCUT - .001)]
    e = R[-1]; cy = 1.28; R += [inset2(e, .955, cy, 0), inset2(e, .87, cy, 0), inset2(e, .87, cy, -.38)]
    last = len(R) - 1; polys, where = soup(R, 0., (False, True), .8); body = []; cut = []
    for q, k in zip(polys, where): (cut if 7 <= k < last - 3 and abs(q[0][1].z) < .9 else body).append((q, k))
    for q, k in body:
        c = sum((v[0] for v in q), V((0, 0, 0))) / len(q); n = q[0][1]
        col, gg = (GAP, g) if k < 4 else (mul(LINER_D, .9), 54) if k == 4 or k == 6 else ((LINER_D if n.y > .5 else LINER, 54) if k == 5 and (n.y > .3 or n.x * c.x < 0) and c.y > .5 else (GAP, g)) if k < 7 else (METAL, 52) if k == last - 3 else (LINER if k == last - 2 else LINER_D, 52) if k >= last - 2 else (GAP, g)
        m.put([([v[0] for v in q], None, [col] * len(q), PLAIN, gg, True, k >= 4)])
    def pierce(ps):
        out = []
        for sd in (1, -1):
            mine = [q for q in ps if sum(c[0].x for c in q) * sd > 0]
            for h in reach(HOLES, -9, 9, sd): mine = minus(mine, [*h[1:]])
            out += mine
        return tidy(stitch(out + [q for q in ps if abs(sum(c[0].x for c in q)) < 1e-5]))
    raw(m, pierce([q for q, k in cut]), GAP, g, inner=False)
    L = [liner(s) for s in (-3.62, -1.2, 2.70, 5.5, 7.5, 8.62)]; ps, wh = soup(L, 0., (True, True), .8)
    def inside(x, y, s, n): return (rgb(0x6b6d62) if y < FLOOR + .02 else mul(LINER, 1.12 if y > 1.0 else 1.0) if abs(n.z) < .7 else LINER_D)
    raw(m, pierce(ps), inside, gi, flip=True)
    # 門框、窗框：從外壁到內壁的側邊
    for pts, sd in [(DOOR, 1)] + [(pane(s), sd) for sd, s in WIN]:
        col = METAL if pts is DOOR else LINER_D; dense = []
        for a, b in zip(pts, pts[1:] + pts[:1]):
            k = max(1, math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / .32)) if pts is DOOR else 1; dense += [(a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k) for i in range(k)]
        mid = V((0, sum(p[1] for p in pts) / len(pts), -sum(p[0] for p in pts) / len(pts))); out = []
        for a, b in zip(dense, dense[1:] + dense[:1]):
            q = [V((sd * (half(s, y, -.012)), y, -s)) for s, y in (a, b)] + [V((sd * (half(s, y, -.105)), y, -s)) for s, y in (b, a)]; n = (q[1] - q[0]).cross(q[2] - q[0]); c = (q[0] + q[1]) / 2; d = mid - c; d.x = 0
            out.append((q if n.dot(d) > 0 else q[::-1], None, [col] * 4, PLAIN, gi if pts is DOOR else g, True, True))
        m.put(out)
    shell(m, g, gb); canopy(m); nose_bits(m); cabin(m, gi); joint(m, gi)
    wing_mid(m); racks(m); return m

def shell(m, g, gb):
    """機身蒙皮：照三視圖的接縫，一條一條縱向鋪，前後接縫錯開"""
    F = FUSE; low = [EDGE]; st = lambda a, b: [f for f, v in zip(LINES, FS) if a < v < b]
    # 機鼻：圓頭兩片、側面
    N = NOSE_SK; skin(m, N, [fwd(-5.40), above(.72)], coat, g, PAINT, .004, split=low); skin(m, N, [fwd(-5.40), below(.72)], coat, g, PAINT, .002, split=low, tone=.93)
    for sd in (1, -1):
        for a, b, hi, lo, kd, h in ((-5.40, -5.0, 0, 4, PLAIN, .0), (-5.0, -3.766, 0, 4, PLAIN, .003), (-5.40, -4.5, 4, 6, PAINT, .004), (-4.5, -3.766, 4, 6, PLAIN, .0), (-5.40, -4.1, 6, 8, PLAIN, .0), (-4.1, -3.766, 6, 8, PLAIN, .003), (-5.40, -4.5, 8, 10, PLAIN, .003), (-4.5, -3.766, 8, 10, PLAIN, .0)):
            skin(m, N, [aft(a), fwd(b)] + belt(NR, hi, lo), coat, g, kd, h, split=low if lo in (6, 8) else [], side=sd, hole=[WEDGE] if hi == 0 else [])
    for a, b in ((-5.40, -4.5), (-4.5, -3.766)): skin(m, N, [aft(a), fwd(b)], coat, g, PLAIN, .002, near=lambda q: abs(sum(c[0].x for c in q)) < 1e-4 and q[0][1].y < 0)          # 正中間的底
    bands = [(1, 2, [-3.765, -2.0, .75, 3.6, 5.5, 7.5, TAILCUT]), (2, 3, [-3.765, -3.0, -1.2, 1.6, 4.65, 7.56, TAILCUT]), (3, 4, [-3.765, -2.0, .75, 2.70, 5.5, 7.56, TAILCUT]), (4, 5, [-3.765, -3.0, -1.2, 1.73, 4.65, 5.5, 7.56, TAILCUT]),
             (5, 6, [-3.765, -2.0, -.2, 2.70, 4.65, 6.5, TAILCUT]), (6, 7, [-3.765, -3.0, -1.2, 2.70, 5.5, 7.5, TAILCUT]), (7, 8, [-3.765, -2.0, 2.70, 4.65, 6.5, 8.3, TAILCUT]), (8, 9, [-3.765, -2.0, -1.2, 3.1, 4.65, 7.5, TAILCUT])]
    i = 0
    for sd in (1, -1):
        for hi, lo, xs in bands:
            for a, b in zip(xs, xs[1:]):
                i += 1; kd = PAINT if i * 7 % 10 < 3 else PLAIN
                if lo == 9 and -1.3 < a < 3.0: continue                                   # 中央翼段蓋住的機腹
                skin(m, F, [aft(a), fwd(b)] + belt(BR, hi, lo), coat, g, kd, (.0, .004, .002)[i % 3], split=st(a, b) + (low if lo > 6 or a > 7 and lo > 5 else []), side=sd, hole=[h for h in reach(HOLES, a, b, sd)] if lo < 8 else [])
    for a, b in ((-3.765, -3.0), (-3.0, -1.2), (-1.2, 1.1), (1.1, 2.7), (2.7, 5.5), (5.5, 7.0), (7.0, TAILCUT)): skin(m, F, [aft(a), fwd(b)] + belt(BR, 0, 1), coat, g, PAINT if a in (-1.2, 5.5) else PLAIN, .004, split=st(a, b), near=lambda q: q[0][1].y > 0)
    for a, b in ((-3.765, -1.2), (3.1, 5.5), (5.5, 7.5), (7.5, TAILCUT)): skin(m, F, [aft(a), fwd(b)], coat, g, PLAIN, .003, split=st(a, b), near=lambda q: abs(sum(c[0].x for c in q)) < 1e-4 and q[0][1].y < 0)
    # 貨艙門的加強框（裸鋁邊、上下踏痕）、窗框
    frame = [q for q in F.polys if sum(c[0].x for c in q) > 0]
    plate(m, frame, gate(grown(DOOR, .09)), lambda x, y, s, n: mul(OLIVE, .9) if y > .75 else METAL, gb, h=.020, gap=0., hole=[[*gate(DOOR)]], tone=1., sink=.2, rims=True)
    for sd, s in WIN: plate(m, [q for q in F.polys if sum(c[0].x for c in q) * sd > 0 and min(abs(c[0].z + s) for c in q) < 2.1], gate(grown(pane(s), .035)), mul(OLIVE, .85), gb, h=.014, gap=0., hole=[gate(pane(s))], tone=1., sink=.2, rims=False)
    for y in (1.08, 1.76): lug(m, F, (1.0, y, 7.76), (.36, .07, .05), OLIVE, gb); lug(m, F, (1.0, y, 7.60), (.06, .11, .06), STEEL_L, gb)          # 後門的鉸鏈座
    for y in (.90, 1.60): lug(m, F, (1.2, y, 5.37), (.12, .06, .04), STEEL_L, gb)                                    # 前門的鉸鏈座
    # 機員門（左前）、逃生口、檢修蓋、天文罩底圈、天線
    gate_ = [(-3.74, .36), (-3.74, 1.0), (-3.66, 1.18), (-3.47, 1.27), (-3.28, 1.18), (-3.20, 1.0), (-3.20, .36)]; fr = [q for q in frame if min(-c[0].z for c in q) < -2.9]
    plate(m, fr, gate(grown(gate_, .02)), mul(OD, .5), gb, h=.008, gap=0., tone=1., sink=.2, rims=False); plate(m, fr, gate(gate_), coat, gb, PLAIN, h=.016, gap=.004, tone=.90, sink=.2, rims=False)
    for y in (.50, .93): lug(m, F, (1, y, -3.755), (.12, .05, .03), STEEL_L, gb)
    lug(m, F, (1, .66, -3.27), (.10, .03, .035), STEEL_L, gb)
    for at, h in (((1.1, 1.52, -1.73), (.20, .07)), ((-1.1, .75, -3.2), (.16, .20)), ((-1.2, 1.55, 2.0), (.12, .09)), ((1.2, .75, 3.9), (.15, .12)), ((-1.0, 1.0, 7.9), (.17, .22)), ((.9, .95, 8.55), (.12, .10))): cover(m, F, at, h, coat, g, tone=.93)
    for x, s in ((.55, -1.9), (-.55, 4.0)): cover(m, F, (x, 2.4, s), (.10, .10), coat, g, sides=8, n=(x * .5, 1, 0))
    cover(m, F, (1.1, 1.24, -2.56), (.15, .07), mul(METAL, .8), g); cover(m, F, (-1.1, 1.24, -2.56), (.15, .07), mul(METAL, .8), g)
    n = 12; circ = lambda y, r: [(r * math.cos(i / n * math.tau), y, 2.72 + r * math.sin(i / n * math.tau)) for i in range(n)]
    shape(m, [circ(2.27, .33), circ(2.385, .33), circ(2.385, .275), circ(2.25, .275)], lambda k, *_: (OLIVE, METAL, LINER_D)[max(0, min(k, 2))], gb, caps=(False, True), crease=.5); m.fix = gb
    for x, s, h in ((.40, -2.27, .62), (-.05, 3.77, .58)): y = ring(s)[0][1] - .06; shape(m, [[(x + a * w, yy, -(s + sl + b * c)) for a, b in ((0, -1), (1, 0), (0, 1), (-1, 0))] for yy, w, c, sl in ((y, .05, .11, 0), (y + .09, .03, .075, 0), (y + h, .012, .03, .05))], mul(OD, .8), gb)
    ridge(m, [5.75, 6.6, 7.6, 8.3, TAILCUT - .001], g)
    # 掉漆、踩踏、油漬
    for at, r, c in (((1.2, 1.2, 5.38), (.03, .12), BARE), ((1, .36, -3.45), (.14, .03), BARE), ((-1.2, 1.0, .6), (.10, .03), BARE), ((.5, 2.3, 1.4), (.25, .10), OLIVE), ((-.6, 2.3, -.8), (.30, .14), OLIVE), ((-1.1, 1.7, 3.6), (.34, .12), OLIVE), ((1.1, 1.7, .2), (.3, .10), OLIVE), ((1.1, .8, 1.6), (.18, .05), BARE), ((-1.1, 1.0, 5.9), (.3, .16), OLIVE), ((.6, .3, -4.9), (.12, .03), BARE)): chip(m, NOSE_SK if at[2] < -3.8 else F, at, r, c, g, up=.014)

def ridge(m, st, gid, end=None):
    """背脊：從貨艙頂往後慢慢長高，接到垂直尾翼前緣"""
    rows = []
    for s in st:
        w, t = table([(5.75, .035, 2.385), (7.0, .07, 2.43), (8.3, .12, 2.515), (9.08, .145, 2.585), (9.5, .155, 2.66), (9.9, .16, 2.82)], s); b = ring(s)[0][1] - .05
        rows.append([(-w * 1.25, b - .03, -s), (-w * .8, (b + t) / 2, -s), (-w * .3, t - .012, -s), (0, t, -s), (w * .3, t - .012, -s), (w * .8, (b + t) / 2, -s), (w * 1.25, b - .03, -s)])
    shape(m, rows, lambda k, x, y, s, n: coat(x, y, s), gid, PLAIN, crease=.5, inner=(-1, len(st) - 1))

def canopy(m):
    """擋風玻璃的框、屋頂、座艙內部"""
    g, gi = 3, 54; fr = mul(OLIVE, .82); P = [[vz(p) for p in full(SILL)], [vz(p) for p in full(HEAD)]]; order = [4, 5, 6, 0, 1, 2, 3]
    for r, w, h, c in ((P[0], .07, .03, fr), (P[1], .06, .03, fr)): sweep(m, [r[i] for i in order], w, h, c, g, mid=(0, 1.55, 4.1))
    for i, r in ((0, .030), (1, .028), (2, .028), (3, .034), (4, .034), (5, .028), (6, .028)): rod(m, P[0][i], P[1][i], r, fr, PLAIN, 4)
    o = lambda x, y, s, n: fade(OD, x, y, s)
    for cuts, tone in (([out_(.30)], None), ([in_(.30), fwd(-4.37)], 1.0), ([in_(.30), aft(-4.37)], .9)):
        for sd in ((1, -1) if cuts[0](1, 0, 0) > 0 else (0,)): plate(m, ROOF.polys, cuts, o, 33, PLAIN, .002, gap=.012, side=sd, tone=tone, both=True)
    plate(m, ROOF.polys, [], LINER_D, 33, h=-.018, gap=0., both=True, rims=False)
    # 裙板：窗框下緣到機鼻蒙皮之間
    for sd in (1, -1):
        for a, b in ((SILL[0], SILL[1]), (SILL[1], SILL[2]), (SILL[2], SILL[3])):
            q = [vz((sd * p[0], p[1] + d, p[2])) for p, d in ((a, .0), (a, -.10), (b, -.10), (b, .0))]; slab(m, q if sd > 0 else q[::-1], .012, fr, g)
    # 座艙：遮光板、儀表板、中央操縱台、兩張座椅、兩支駕駛盤、後隔艙
    m.fix = gi; z = 4.33; slab(m, [(.72, 1.34, z), (.55, 1.40, z), (-.55, 1.40, z), (-.72, 1.34, z), (-.70, .92, z), (.70, .92, z)][::-1], .03, rgb(0x2b2c2a), gi)
    for x in (-.50, -.32, -.10, .10, .32, .50):
        for y in (1.22,): slab(m, [(x + .05 * math.cos(i / 6 * math.tau), y + .05 * math.sin(i / 6 * math.tau), z - .008) for i in range(6)][::-1], .008, rgb(0x8d8c7c) if (x * 50 + y * 20) % 3 > 1 else rgb(0x55615a), gi, face=True)
    block(m, (.24, .42, .36), (0, .86, 4.12), rgb(0x3a3d36), PLAIN, taper=.8)
    for x, c in ((-.07, 0xb0483a), (0, 0xd0ccb4), (.07, 0xb08a3e)): rod(m, (x, 1.05, 4.14), (x, 1.19, 4.08), .012, STEEL_L, PLAIN, 3); block(m, (.04, .04, .03), (x, 1.20, 4.08), rgb(c), PLAIN)
    for x in (-.45, .45):
        block(m, (.42, .10, .40), (x, .86, 3.97), rgb(0x54482f), CLOTH); block(m, (.42, .62, .08), (x, 1.20, 3.80), rgb(0x54482f), CLOTH, rot=(.06, 0, 0)); block(m, (.34, .24, .34), (x, .70, 3.97), LINER_D, PLAIN)
        rod(m, (x, .60, 4.20), (x, 1.10, 4.20), .025, STEEL, PLAIN, 4); rod(m, (x - .15, 1.16, 4.17), (x + .15, 1.16, 4.17), .018, rgb(0x232321), PLAIN, 4, (True, True))
        for d in (-.15, .15): rod(m, (x + d, 1.08, 4.17), (x + d, 1.25, 4.17), .018, rgb(0x232321), PLAIN, 4, (True, True))

def nose_bits(m):
    g = 40; m.fix = g
    for x in (-.16, .16): rod(m, (x, -.05, 4.42), (x, -.62, 4.42), .022, mul(OD, .8), PLAIN, 4); rod(m, (x, -.61, 4.38), (x, -.61, 4.66), .020, METAL, PLAIN, 5, (True, True))      # 皮托管
    y = -.47; shape(m, [[(r * math.cos(i / 8 * math.tau), y + r * math.sin(i / 8 * math.tau), -s) for i in range(8)] for s, r in ((-3.90, .03), (-3.82, .09), (-3.66, .125), (-3.50, .11), (-3.20, .02))], mul(OLIVE, .9), g); rod(m, (0, -.15, 3.62), (0, -.40, 3.62), .05, mul(OD, .8), PLAIN, 5)      # 測向天線的水滴罩
    for x, y, s in ((.25, .45, -5.45), (-.25, .45, -5.45)): dot(m, NOSE_SK, (x, y, s), STEEL_L, 33, .03, .012)
    cover(m, NOSE_SK, (0, 1.30, -5.18), (.14, .22), coat, 33, n=(0, 1, -.3)); cover(m, NOSE_SK, (.65, .62, -5.0), (.14, .11), coat, 33); cover(m, NOSE_SK, (-.65, .62, -5.0), (.14, .11), coat, 33); bump(m, NOSE_SK, (.3, 0, -4.45), (.3, 0, -4.05), ((0, .04, .02), (.3, .06, .05), (1, .02, .0)), NEUT, 33, mouth=DARK, n=(.3, -1, 0))

# ---------- 貨艙 ----------
def cabin(m, g):
    m.fix = g; rib_c = mul(LINER, 1.28)
    def hoop(s, both=True):
        p = [ring(s, -.155)[i] for i in (0, 1, 2, 3, 5)] + [(half(s, FLOOR + .01, -.155), FLOOR + .01)]; left = p if both else p[:1]
        sweep(m, [(x, y, -s) for x, y in reversed(left)] + [(-x, y, -s) for x, y in p[1:]], .07, .055, rib_c, g, mid=(0, 1.1, -s))
    for s in (.75, 3.2, 4.65, 7.68): hoop(s)                       # 隔框：一圈一圈；門口那一段只有右邊
    for s in (5.60, 6.10, 6.60, 7.10): hoop(s, False)
    for y in (1.02, 1.46):                                                    # 右壁縱桁（從門口看進去正對面）
        sweep(m, [(-half(s, y, -.14), y, -s) for s in (-3.5, 1.5, 4.5, 5.5, 6.5, 7.5, 8.5)], .05, .03, rib_c, g, mid=(0, 1.1, -3))
    block(m, (.24, .07, 10.8), (0, 2.235, -2.0), mul(LINER, 1.1), PLAIN)                    # 頂上的通風管
    # 滾輪地板：兩道滑槽、一根一根滾輪；旁邊是鋪板與綁紮環
    for x in (-.30, .30):
        for d in (-.13, .13): block(m, (.03, .07, 10.6), (x + d, FLOOR + .035, -2.9), METAL, PLAIN)
        for i in range(11): s = 4.9 + i * .28; rod(m, (x - .12, FLOOR + .065, -s), (x + .12, FLOOR + .065, -s), .036, STEEL_L if i % 3 else ALLOY, PLAIN, 4)
    for i in range(3): s = 4.3 + i * 1.45; block(m, (.28, .018, 1.36), (.66, FLOOR + .009, -s), rgb(0x7a6a4a) if i % 2 else rgb(0x6c5d42), WD); block(m, (.28, .018, 1.36), (-.66, FLOOR + .009, -s), rgb(0x6c5d42) if i % 2 else rgb(0x7a6a4a), WD)
    # 靜力索鋼纜與掛著的靜力索、跳傘燈盒
    rod(m, (.22, 2.03, 3.5), (.22, 2.03, -8.5), .016, rgb(0xc8c8bc), PLAIN, 4)
    for s in (-3.3, 1.2, 4.95, 8.3): rod(m, (.22, 2.03, -s), (.22, ring(s, -.11)[0][1] - .02, -s), .02, STEEL, PLAIN, 4)
    for s, d in ((5.75, .12), (5.95, .18), (6.35, .30), (6.60, .22)): block(m, (.05, .08, .03), (.22, 1.99, -s), YEL, PLAIN); rod(m, (.22, 1.97, -s), (.22 + d, 1.35 + d, -s - .1), .018, WEB, CLOTH, 3, (False, True))
    block(m, (.05, .26, .13), (half(5.2, 1.5, -.14), 1.5, -5.2), rgb(0x33342f), PLAIN)
    for y, c in ((1.57, 0xd0503e), (1.44, 0x58a070)): block(m, (.03, .08, .08), (half(5.2, y, -.17), y, -5.2), rgb(c), 3)
    # 折疊座椅：兩側長椅與帆布椅背
    for sd, a, b in ((1, -2.6, 4.9), (-1, -2.6, 8.0)):
        w = lambda s: half(s, .75, -.12); k = [s for s in (a, 1.2, 4.9, 6.5, 8.0) if a <= s <= b]
        for s0, s1 in zip(k, k[1:]):
            q = [(sd * w(s0), .78, -s0), (sd * (w(s0) - .42), .76, -s0), (sd * (w(s1) - .42), .76, -s1), (sd * w(s1), .78, -s1)]; slab(m, q if sd < 0 else q[::-1], .045, mul(METAL, .85), g)
        for s in (a + .05, (a + b) / 2, b - .05): rod(m, (sd * (w(s) - .40), .74, -s), (sd * (w(s) - .40), FLOOR, -s), .022, STEEL_L, PLAIN, 4)
    # 等著推出去的貨：兩捆 A-5、一只木箱；前艙壁的門
    m.fix = 56; bundle(m, (-.02, FLOOR + .42, -4.35), 1.15, .30, 56, tone=1.25); bundle(m, (-.05, FLOOR + .42, -2.9), 1.15, .30, 56, tip=rgb(0x9a4a3a), tone=1.1)
    block(m, (.62, .46, .80), (-.05, FLOOR + .34, -1.3), rgb(0x8a7448), WD); block(m, (.64, .48, .07), (-.05, FLOOR + .34, -1.1), WEB, CLOTH); block(m, (.64, .48, .07), (-.05, FLOOR + .34, -1.5), WEB, CLOTH)
    block(m, (.72, 1.62, .03), (0, FLOOR + .83, 3.58), rgb(0x3f4438), PLAIN); block(m, (.50, .5, .30), (.52, 1.3, 3.45), rgb(0x3a3b38), PLAIN); block(m, (.14, .5, .12), (-.66, 1.35, 3.5), rgb(0xa0463a), PLAIN)
    block(m, (.60, 1.35, .03), (0, FLOOR + .75, -8.58), mul(LINER, .8), PLAIN)

def joint(m, g):
    """尾段接合面（s 9.08）：縱桁頭、舵的操縱鋼索、隔框"""
    m.fix = g; s = TAILCUT; r = ring(s, -.09); cy = 1.28
    for i in range(1, 19, 3): x, y = r[i]; block(m, (.07, .07, .10), (x * .95, cy + (y - cy) * .95, -s + .03), SPAR, PLAIN)
    for x, y in ((-.22, 1.75), (-.14, 1.75), (.14, 1.75), (.22, 1.75), (.30, 1.0), (-.30, 1.0)): rod(m, (x, y, -s + .36), (x, y, -s - .04), .013, STEEL_L, PLAIN, 3, (False, True))
    block(m, (1.2, .06, .05), (0, 1.38, -s + .18), SPAR, PLAIN); block(m, (.06, 1.45, .05), (.0, 1.25, -s + .22), SPAR, PLAIN); block(m, (.34, .24, .1), (-.28, .85, -s + .30), rgb(0x3f4438), PLAIN)

# ---------- 主翼剖面：中央翼段水平，外翼段上反 ----------
WP = [(0, -1.12, 3.17), (3.64, -1.12, 3.17), (5.0, -.74, 3.17), (7.0, -.19, 3.17), (10, .66, 3.17), (12.4, 1.315, 3.17), (13.2, 1.54, 3.165), (13.7, 1.72, 3.08), (14.0, 1.88, 2.98), (14.25, 2.05, 2.80), (14.42, 2.22, 2.62), (14.5, 2.38, 2.46)]
TIPX = 14.5; HF = .785
CH = (.018, .085, .25, .50, HF)
def plan(x):
    x = min(max(x, 0), TIPX); k = max(i for i in range(len(WP) - 1) if WP[i][0] <= x or i == 0); a, b = WP[k], WP[k + 1]; t = (x - a[0]) / (b[0] - a[0]); return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
def mid_y(x, f): k = max(0, (x - JOIN) / (TIPX - JOIN)); return (-.03 + 1.27 * k) * (1 - f) + (-.27 + 1.50 * k) * f
def thick_(x, f):
    k = max(0, (x - JOIN) / (TIPX - JOIN)); th = .15 - .085 * k; le, te = plan(x); return 5 * th * (te - le) * max(0, .2969 * f ** .5 - .126 * f - .3516 * f * f + .2843 * f ** 3 - .1030 * f ** 4)
def camber(x, f): le, te = plan(x); return (te - le) * (.02 / .16 * (.8 * f - f * f) if f < .4 else .02 / .36 * (.2 + .8 * f - f * f))
def wr(x, sd=1):
    le, te = plan(x); c = te - le; pt = lambda f, k: (sd * x, mid_y(x, f) + camber(x, f) + k * thick_(x, f), -(le + f * c))
    return [pt(0, 0)] + [pt(f, 1) for f in CH] + [pt(1, 0)] + [pt(f, -1) for f in CH[::-1]]
def wy(x, s, k): le, te = plan(abs(x)); f = min(1, max(0, (s - le) / (te - le))); return mid_y(abs(x), f) + camber(abs(x), f) + k * thick_(abs(x), f)
def wdepth(p):
    le, te = plan(min(abs(p.x), TIPX)); f = (-p.z - le) / max(te - le, .01); return .05 if f < .005 or f > .995 else min(.022, max(.008, .45 * thick_(min(abs(p.x), TIPX), min(max(f, 0), 1))))
up_ = lambda q: sum(c[1].y for c in q) > 0
dn_ = lambda q: sum(c[1].y for c in q) <= 0
def recess(m, rim, wall, back, out, look, gid):
    """凹進去的斷面：外框（rim→wall）、四壁（wall→back）、底板（back）。out＝朝外的方向；每一面都照它該朝的方向擺，不靠自動判斷"""
    A, B, D = ([V(p) for p in r] for r in (rim, wall, back)); n = len(A); out = V(out); mid = sum(B, V((0, 0, 0))) / n; F = []
    for i in range(n):
        j = (i + 1) % n; e = B[j] - B[i]; w = e.cross(out); near = (B[i] + B[j]) / 2 - sum((B[k] for k in ((n - i) % n, (n - j) % n)), V((0, 0, 0))) / 2
        w = w if w.dot(near if near.length > .02 else (B[i] + B[j]) / 2 - mid) < 0 else -w; F += [((A[i], A[j], B[j], B[i]), out, look(0)), ((B[i], B[j], D[j], D[i]), w, look(1))]
    for i in range(n // 2): q = [D[i], D[i + 1], D[(n - i - 1) % n], D[(n - i) % n]]; F.append(([c for k, c in enumerate(q) if all((c - o).length > 1e-5 for o in q[:k])], out, look(2)))
    m.put([(list(q) if (q[1] - q[0]).cross(q[2] - q[0]).dot(d) > 0 else list(q)[::-1], None, [c] * len(q), PLAIN, gid, True, True) for q, d, c in F if len(q) > 2])
def root_rib(m, x, sd, face, g):
    """翼根斷面：外框、往內收的肋、三根翼梁頭、油管與操縱鋼索。face＝朝外翼(+1)還是朝機身(-1)"""
    a = [V(p) for p in wr(x, sd)]; c = V((sd * x, -.03, -.9)); b = [V((p.x, mid_y(x, (-p.z + 1.12) / 4.29) + (p.y - mid_y(x, (-p.z + 1.12) / 4.29)) * .80, -.9 + (p.z + .9) * .965)) for p in a]; d = [p - V((sd * face * .14, 0, 0)) for p in b]
    recess(m, a, b, d, (sd * face, 0, 0), lambda k: METAL if k == 0 else mul(LINER, .8) if k == 2 else LINER_D, g); m.fix = g
    for s in (-.32, .57, 1.48):
        t, l = wy(x, s, 1), wy(x, s, -1); X = sd * (x - face * .05)
        for y in (t - .075, l + .075): block(m, (.16, .07, .10), (X, y, -s), SPAR, PLAIN)
        block(m, (.10, t - l - .18, .03), (X, (t + l) / 2, -s), LINER, PLAIN)
    for s, c_ in ((.1, COPPER), (.2, STEEL_L), (1.0, STEEL_L), (1.9, BRASS)): rod(m, (sd * (x - face * .13), (wy(x, s, 1) + wy(x, s, -1)) / 2, -s), (sd * (x + face * .03), (wy(x, s, 1) + wy(x, s, -1)) / 2, -s), .018, c_, PLAIN, 4, (True, True))

def wing_coat(x, y, s, n):
    a = abs(x); up = n.y > 0
    if WS[0] < a < WS[5]: return stripe(int((a - WS[0]) / INCH24), not up)
    return fade(OD, x, y + 1, s) if up else NEUT
def nac(s):
    w, t, b = table([(FIRE, .715, .705, -.705), (-1.0, .70, .68, -.71), (-.5, .60, .60, -.69), (0, .44, .49, -.65), (.5, .28, .375, -.60), (.95, .145, .27, -.53), (1.25, .07, .08, -.46), (1.55, .02, -.1, -.37)], s); return w, t, b
def nring(s, cx, k=0., n=12):
    w, t, b = nac(s); return [(cx + (w + k) * math.cos(a), ((t + k) if math.sin(a) > 0 else -(b - k)) * math.sin(a), -s) for a in (i / n * math.tau for i in range(n))]
WELL = (.27, -1.40, -.28)

def wing_mid(m):
    """中央翼段（水平）、翼根整流片、短艙後半與半露的主輪"""
    g, gn, gi = 21, 219, 52
    for sd in (1, -1):
        cx = sd * ENG_X; wl = [lambda x, y, s: .29 - abs(abs(x) - ENG_X), fwd(WELL[2] + .01)]
        sk = Skin([wr(x, sd) for x in (0, 1.2, 2.15, 3.0, JOIN)], lambda p: 0. if abs(abs(p.x) - JOIN) < 1e-4 else wdepth(p)); inside = lambda q: sum(abs(c[0].x) for c in q) / len(q) < 1.15
        raw(m, tidy(stitch(minus([q for q in sk.polys if not (up_(q) and inside(q))], wl))), GAP, g, inner=False, depth=True); P = [q for q in sk.polys if not (up_(q) and inside(q))]
        root_rib(m, JOIN, sd, 1, gi)
        W = lambda x0, x1, s0, s1, which, kd=PLAIN, h=0., hole=(), tone=None: plate(m, P, [out_(x0), in_(x1), aft(s0), fwd(s1)], wing_coat, g, kd, h, gap=GW, hole=[wl] + list(hole), near=which, tone=tone)
        for x0, x1 in ((1.15, 1.9), (1.9, 3.60)): W(x0, x1, -1.3, -.80, None, PLAIN, .003)
        for a, b, kd, h in ((-.80, -.32, PLAIN, .0), (-.32, .57, PAINT, .004), (.57, 1.48, PLAIN, .0), (1.48, 2.34, PLAIN, .004), (2.34, 3.2, PAINT, .0)): W(1.15, 3.60, a, b, up_, kd, h)
        for x0, x1, a, b, kd, h in ((0, 1.1, -.8, .57, PLAIN, .003), (0, 1.1, .57, 1.7, PLAIN, .0), (0, 1.1, 1.7, 3.2, PLAIN, .003), (0, 1.9, -1.3, -.8, PLAIN, .0), (1.1, 2.3, -.8, .3, PLAIN, .0), (1.1, 2.3, .3, 1.48, PLAIN, .004), (2.3, 3.60, -.8, .57, PLAIN, .0), (2.3, 3.60, .57, 1.48, PLAIN, .003), (1.1, 3.60, 1.48, 2.40, PLAIN, .0), (1.1, 3.60, 2.42, 3.2, PLAIN, .006)): W(x0, x1, a, b, dn_, kd, h)
        plate(m, P, [out_(3.60), in_(JOIN + .01)], lambda x, y, s, n: mul(OLIVE, .9) if n.y > 0 else mul(NEUT, .85), g, h=.022, gap=0., tone=1., sink=.3, rims=True)          # 螺栓接縫的壓條
        U, D = (0, 1, 0), (0, -1, 0)
        for s in (-.10, .80): cover(m, sk, (sd * 1.80, .3, s), (.13, .13), wing_coat, g, n=U, sides=8)                 # 油箱加油口、檢修蓋
        for s in (-.55, .2, .8, 1.4, 2.0, 2.7): dot(m, sk, (sd * 3.62, .3, s), STEEL_L, g, .025, .02, n=U, base=.022)
        for s in (-.5, .3, 1.1, 1.9): dot(m, sk, (sd * 3.62, -.3, s), STEEL_L, g, .025, .02, n=D, base=.022)
        for x, s, h in ((.75, .1, (.22, .16)), (.75, 1.2, (.2, .2)), (1.7, 1.0, (.16, .12)), (1.7, 2.0, (.12, .2)), (3.3, 1.1, (.14, .1))): cover(m, sk, (sd * x, -.4, s), h, NEUT, g, n=D, tone=.9)
        chip(m, sk, (sd * 2.0, .3, 1.9), (.35, .18), OLIVE, g, n=U); chip(m, sk, (sd * 1.75, .3, .35), (.16, .07), BARE, g, n=U); chip(m, sk, (sd * 2.3, .3, 2.7), (.14, .3), OLIVE, g, n=U)
        # 翼根整流片：曲面從翼面捲上機身，尾端收在機腹旁
        rows = []
        for s, xo, yt in ((-1.10, 1.30, .12), (-.85, 1.46, .36), (-.3, 1.53, .60), (.5, 1.60, .70), (1.4, 1.70, .68), (2.3, 1.79, .62), (3.0, 1.86, .565), (3.17, 1.84, .55), (3.42, 1.47, .49), (3.8, 1.14, .39), (4.35, .93, .22), (4.95, .70, .0)):
            on = s < 3.18; yo = wy(1.6, s, 1) - .004 if on else -.262 + (s - 3.17) * .075; xb = half(s, yt) - .02; q = [(xo, yo)] + [(xo + (xb - xo) * a, yo + (yt - yo) * b) for a, b in ((.38, .10), (.72, .38), (.93, .74))] + [(xb, yt)]; lo = [(half(s, max(yo, ring(s)[9][1] + .03)) - .10, yo - .02)] if not on else [(1.15, yo - .03)]
            rows.append([(sd * x, y, -s) for x, y in q + lo])
        fl = Skin(rows, .012, (True, True)); ps = [q for q in fl.polys if q[0][1].x * sd > -.2 or q[0][1].y > .3]
        vis = [q for q in fl.polys if not (q[0][1].x * sd < 0 and sum(-c[0].z for c in q) / len(q) < 3.2)]
        for a, b, h in ((-1.2, -.35, .003), (-.35, .72, .0), (.72, 1.80, .003), (1.80, 2.95, .0), (2.95, 5.1, .003)): plate(m, vis, [aft(a), fwd(b)], lambda x, y, s, n: fade(OD, x, y + 1, s) if n.y > -.5 else NEUT, 35 if h else 32, PLAIN, 0, gap=0., rims=False)
        cover(m, fl, (sd * 1.45, .4, -.12), (.13, .09), coat, 33, n=(sd * .6, 1, 0)); cover(m, fl, (sd * 1.5, .4, 1.15), (.11, .07), coat, 33, n=(sd * .6, 1, 0))
        nacelle(m, sd, cx, gn, gi)

def nacelle(m, sd, cx, g, gi):
    st = [FIRE, -1.0, -.4, .2, .7, 1.1, 1.55]; sk = Skin([nring(s, cx) for s in st], .018, (False, True)); well = [lambda x, y, s: WELL[0] - abs(x - cx), aft(WELL[1]), fwd(WELL[2]), below(-.3)]
    col = lambda x, y, s, n: fade(OD, x, y + 1, s) if y > -.32 else NEUT
    def pan(s0, s1, a0, a1, gid, kind=PLAIN, **k):
        """一片包皮：直接挑外形上整格的面，不再切；相鄰兩片編號不同，畫面上自己會出現接縫線"""
        def near(q):
            c = sum((v[0] for v in q), V((0, 0, 0))) / len(q); return s0 < -c.z < s1 and a0 < abs(math.degrees(math.atan2(c.y / (nac(-c.z)[1] if c.y > 0 else -nac(-c.z)[2]), (c.x - cx) / nac(-c.z)[0])) - 90 + (360 if c.y < 0 and c.x < cx else 0)) < a1
        plate(m, sk.polys, [], col, gid, kind, 0., gap=0., rims=False, tone=(.92, 1.0, 1.1)[gid % 3], near=near, **k)
    for j, (a, b) in enumerate(((FIRE - .1, -.4), (-.4, .2), (.2, 1.7))): pan(a, b, -1, 30, g + j); pan(a, b, 30, 90, g + (4, 6, 5)[j], PAINT if j == 1 else PLAIN); pan(a, b, 90, 181, g + (9, 7, 8)[j], PAINT if j == 1 else PLAIN, hole=[well] if j < 2 else [])
    for dx in (-.11, .11): cover(m, sk, (cx + dx, .7, -1.38), (.10, .06), col, g, n=(0, 1, 0), sides=6); cover(m, sk, (cx + dx * 2, .6, -.42), (.08, .06), col, g, n=(0, 1, 0), sides=6)
    cover(m, sk, (cx - sd * .5, .4, -1.1), (.13, .10), col, g, n=(-sd, .6, 0)); cover(m, sk, (cx + sd * .5, .4, -.8), (.10, .08), col, g, n=(sd, .6, 0)); chip(m, sk, (cx + sd * .3, .6, -1.44), (.04, .22), BARE, g, n=(0, 1, 0)); chip(m, sk, (cx - .2, .6, -.9), (.3, .12), OLIVE, g, n=(-.3, 1, 0))
    # 輪艙：頂板、四壁（照短艙底的弧度收邊）
    w, a, b = WELL; Y = lambda x, s: nring_y(x, s); zs = [a + (b - a) * i / 4 for i in range(5)]; Q = []; top_ = -.06; C1, C2 = mul(LINER_D, .8), mul(LINER, .8)
    Q.append(([V((cx - w, top_, -a)), V((cx - w, top_, -b)), V((cx + w, top_, -b)), V((cx + w, top_, -a))], V((0, -1, 0)), C1))
    for k in (-1, 1):
        for p, q in zip(zs, zs[1:]): Q.append(([V((cx + k * w, top_, -p)), V((cx + k * w, top_, -q)), V((cx + k * w, Y(w, q), -q)), V((cx + k * w, Y(w, p), -p))], V((-k, 0, 0)), C2))
    for s, n in ((a, -1), (b, 1)): Q.append(([V((cx - w, top_, -s)), V((cx + w, top_, -s))] + [V((cx + x, Y(abs(x), s), -s)) for x in (w, .14, 0, -.14, -w)], V((0, 0, n)), C2))
    m.put([(q if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0 else q[::-1], None, [c] * len(q), PLAIN, gi, True, True) for q, n, c in Q])
    # 主輪：一半露在外面；輪轂、支柱、拉桿
    gw = 45; y0, s0, Rr, ww = -.62, -.845, .555, .20; n = 12
    def d(x, r): return [(cx + x, y0 + r * math.cos(i / n * math.tau), -s0 + r * math.sin(i / n * math.tau)) for i in range(n)]
    shape(m, [d(-ww * .9, .28), d(-ww, .42), d(-ww * .62, .53), d(0, Rr), d(ww * .62, .53), d(ww, .42), d(ww * .9, .28)], lambda k, *_: METAL if k in (-1, 6) else mul(RUBBER, 1.45) if k in (0, 5) else mul(RUBBER, 1.12), gw, crease=.6)
    m.fix = gw
    for k in (-1, 1):
        rod(m, (cx + k * .235, -.10, -s0 - .42), (cx + k * .235, y0 + .0, -s0), .035, STEEL_L, PLAIN, 6); rod(m, (cx + k * .235, y0, -s0), (cx + k * .235, -.35, -WELL[2] + .05), .022, STEEL, PLAIN, 4); rod(m, (cx + k * .17, y0, -s0), (cx + k * .262, y0, -s0), .07, ALLOY, PLAIN, 8, (True, True))
    rod(m, (cx - .25, -.13, -s0 - .40), (cx + .25, -.13, -s0 - .40), .03, STEEL, PLAIN, 5)
    # 防火牆：發動機拆掉之後看得到的一面
    r = nring(FIRE, cx, -.018); R = [r, [(cx + (x - cx) * .93, y * .93, z) for x, y, z in r], [(cx + (x - cx) * .93, y * .93, z - .05) for x, y, z in r]]
    recess(m, *R, (0, 0, 1), lambda k: METAL if k == 0 else mul(METAL, .78) if k == 2 else LINER_D, gi); m.fix = 56; z = -FIRE
    shape(m, [[(cx + .24 * math.cos(i / 10 * math.tau), .18 + .30 * math.sin(i / 10 * math.tau), z + d_) for i in range(10)] for d_ in (-.05, .14)], mul(METAL, .95), 56, crease=.5)          # 滑油箱
    rod(m, (cx + .33, -.35, z - .05), (cx + .33, -.35, z + .12), .09, rgb(0x3a3b38), PLAIN, 8, (False, True)); block(m, (.22, .20, .14), (cx - .32, -.32, z + .02), ALLOY, PLAIN); rod(m, (cx - .45, .1, z), (cx - .25, -.25, z + .05), .025, COPPER, PLAIN, 4); rod(m, (cx, -.10, z + .03), (cx + .1, -.5, z + .03), .03, BRASS, PLAIN, 4, (True, True))
    for i in range(6): a_ = (i + .5) / 6 * math.tau; rod(m, (cx + .57 * math.cos(a_), .57 * math.sin(a_), z - .05), (cx + .57 * math.cos(a_), .57 * math.sin(a_), z + .09), .05, SPAR, PLAIN, 4, (False, True))
def nring_y(dx, s): w, t, b = nac(s); return b * math.sqrt(max(0, 1 - (dx / w) ** 2)) + .004

RACK = [(.46, -2.05), (-.46, -1.75), (.46, .15), (-.46, .45), (.46, 2.55), (-.46, 2.85)]
def racks(m):
    """機腹六具掛架：橫樑、掛鉤、防晃撐臂，各掛一捆 A-5"""
    for i, (x, s) in enumerate(RACK):
        y = (min(p[1] for p in wr(1, 1) if abs(-p[2] - s) < .9) if -1 < s < 3.1 else min(0, -.5)) if 0 else (wy(.5, s, -1) if -1 < s < 3.1 else ring(s)[8][1] + .01); g = 74 + i * 3; m.fix = g
        block(m, (.16, .12, 1.25), (x, y - .05, -s), OLIVE, PLAIN)
        for d in (-.42, .42):
            block(m, (.05, .10, .07), (x, y - .15, -s + d), STEEL, PLAIN)
            for k in (-1, 1): rod(m, (x + k * .07, y - .09, -s + d), (x + k * .24, y - .25, -s + d), .022, STEEL_L, PLAIN, 3)
        bundle(m, (x, y - .475, -s), 1.20, .295, g, tip=YEL if i not in (1, 4) else rgb(0x8f4438), tone=(1.1, .98, 1.16, 1.04, .95, 1.12)[i], up=(0, -1, 0), along=(0, 0, -1))

# ---------- 外翼段 ----------
def wing(name, sd):
    m = Plane(name); g, ga, gf = (200, 8, 12) if sd > 0 else (206, 14, 13); xs = [JOIN, 5.0, 7.0, 10, 12.4, 13.2, 13.7, 14.0, 14.25, 14.42, TIPX]; d0 = lambda p: 0. if abs(abs(p.x) - JOIN) < 1e-4 else wdepth(p)
    sk = Skin([wr(x, sd) for x in xs], d0); raw(m, soup([wr(x, sd) for x in (JOIN, JOIN + .06, 7.0, 10, 13.2, 14.0, TIPX)], d0, (False, True))[0], GAP, g, inner=False, depth=True); P = sk.polys; root_rib(m, JOIN, sd, -1, 52)
    frac = lambda f: (lambda x, y, s: s - (plan(abs(x))[0] + f * (plan(abs(x))[1] - plan(abs(x))[0])))
    L = [behind(JOIN, -.90, 14.3, 2.16), behind(3.7, -.55, 14.1, 2.12), behind(4.04, -.0, 14.42, 2.42), behind(4.04, .78, 14.40, 2.60), behind(4.04, 1.60, 14.0, 2.72)]
    HL = behind(6.38, 2.41, 13.75, 2.825); ail = [out_(6.38), in_(13.75), off(HL, .016)]; flap = [in_(6.30), aft(2.42)]
    lines = [rough(out_(w), .025) for w in WS]; st = lambda a, b: [f for f, w in zip(lines, WS) if a < w < b]
    def W(x0, x1, cuts, which, kd=PLAIN, h=0., hole=(), gid=g, **k): plate(m, P, [out_(x0), in_(x1)] + cuts, wing_coat, gid, kd, h, hole=list(hole), split=st(x0, x1), near=which, **({'gap': GW} | k))
    # 除冰帶：前緣整條黑橡膠，中間讓出降落燈
    boot = lambda x, y, s, n: BOOT_
    for a, b in ((JOIN + .1, 5.46), (5.92, 9.0), (9.0, 12.4), (12.4, 14.48)): plate(m, P, [out_(a), in_(b), neg(L[0])], boot, 2, PLAIN, .014, gap=.01, tone=1.05 if a != 9.0 else .96, rims=False)
    plate(m, P, [out_(5.46), in_(5.92), neg(L[0])], GLASS_L, 3, PLAIN, .010, gap=.03, tone=1.15)
    for sgn, which in ((1, up_), (-1, dn_)):
        t = [(0, 1, [JOIN + .04, 6.75, 10.1, 12.3, 15]), (1, 2, [JOIN + .04, 7.05, 10.5, 15]), (2, 3, [JOIN + .04, 6.7, 10.17, 12.2, 15]), (3, 4, [JOIN + .04, 5.3, 8.9, 12.2, 15])] if sgn > 0 else [(0, 2, [JOIN + .04, 5.9, 8.6, 11.4, 15]), (2, 3, [JOIN + .04, 6.4, 9.4, 12.2, 15]), (3, 4, [JOIN + .04, 5.1, 8.0, 10.9, 15])]
        n = 0
        for a, b, xx in t:
            for x0, x1 in zip(xx, xx[1:]): n += 1; W(x0, x1, [L[a], neg(L[b])], which, PAINT if n * 7 % 10 < 3 else PLAIN, (.004, .0, .002)[n % 3], hole=[ail] if x1 > 6.4 and b == 4 else [])
        for x0, x1 in ((JOIN + .04, 5.3), (5.3, 6.38), (6.38, 9.5), (9.5, 12.2), (12.2, 15)):
            if sgn < 0 and x0 < 6: continue
            W(x0, x1, [L[4]], which, PLAIN, .003 if x0 in (5.3, 9.5) else .0, hole=[ail] if x1 > 6.4 else [])
    W(JOIN + .04, 6.38, [L[4], fwd(2.40)], dn_, PLAIN, .0)
    for a, b in ((JOIN + .04, 5.0), (5.0, 6.34)): W(a, b, [aft(2.43)], dn_, PLAIN, .008, gid=gf)            # 分裂式襟翼（只在下面）
    # 副翼：布面，肋條一根一根凸起
    for a, b in ((6.40, 8.3), (8.3, 11.0), (11.0, 13.73)): plate(m, P, [out_(a), in_(b), off(HL, -.016)], lambda x, y, s, n: mix(wing_coat(x, y, s, n), OLIVE, .55) if n.y > 0 else NEUT, ga, PLAIN, .003, gap=.008, split=st(a, b), sink=.5)
    for i in range(12): x = 7.15 + i * .55; plate(m, P, [out_(x - .018), in_(x + .018), off(HL, -.06)], lambda x, y, s, n: mul(OLIVE, 1.28) if n.y > 0 else mul(NEUT, 1.15), ga, PLAIN, .012, gap=0., tone=1., rims=False, sink=.1, near=up_ if i % 2 else None)
    plate(m, P, [out_(8.25), in_(9.75), aft(2.98)], lambda x, y, s, n: mul(OLIVE, .8) if n.y > 0 else mul(NEUT, .85), ga, PLAIN, .012, gap=0., tone=1., rims=False, sink=.1)
    U, D = (0, 1, 0), (0, -1, 0)
    for x in (6.75, 8.15, 9.55, 10.9, 11.85, 13.3): lug(m, sk, (sd * x, 0, 2.43 + (x - 6.38) * .0563), (.20, .05, .035), STEEL_L if x < 12 else ALLOY, ga, n=D)
    plate(m, P, [out_(JOIN - .01), in_(JOIN + .04)], lambda x, y, s, n: mul(OLIVE, 1.05) if n.y > 0 else mul(NEUT, .85), g, h=.022, gap=0., tone=1., sink=.3, rims=True)
    for x, s, h in ((4.5, .3, (.14, .14)), (5.9, .9, (.12, .12)), (7.6, 1.4, (.13, .1)), (9.3, 1.6, (.11, .11)), (11.2, 1.9, (.1, .1)), (12.8, 2.2, (.09, .09))): cover(m, sk, (sd * x, 1, s), h, wing_coat, g, n=U, tone=.92, sides=8 if h[0] == h[1] else 4)
    for x, s, h in ((4.6, .0, (.2, .13)), (4.6, 1.2, (.2, .2)), (5.9, .5, (.17, .12)), (7.2, 1.0, (.17, .12)), (8.6, 1.35, (.15, .11)), (10.0, 1.6, (.14, .1)), (11.4, 1.9, (.12, .1)), (12.9, 2.2, (.1, .08))): cover(m, sk, (sd * x, -1, s), h, wing_coat, g, n=D, tone=.9)
    # 前後緣補的中綠色斑、掉漆
    for x in (7.5, 8.7, 10.3, 11.7, 13.0): le, te = plan(x); chip(m, sk, (sd * x, 1, le + .33), (.18, rnd.uniform(.28, .5)), OLIVE, g, n=U, up=.008)
    for x in (7.2, 9.0, 10.8, 12.6): chip(m, sk, (sd * x, 1, 2.30 + (x - 6.38) * .05), (.14, rnd.uniform(.3, .5)), OLIVE, g, n=U, up=.008)
    for x, s, r in ((4.1, .2, (.25, .05)), (4.3, 1.3, (.3, .06)), (5.2, -.1, (.06, .2)), (6.2, .6, (.05, .2)), (3.95, 2.1, (.2, .05)), (8.9, 1.2, (.05, .15))): chip(m, sk, (sd * x, 1, s), r, BARE if x < 6 else OD, g, n=U, up=.012)
    y = mid_y(14.3, .3); bump(m, sk, (sd * 14.25, y, 2.12), (sd * 14.38, y, 2.36), ((0, .02, .01), (.5, .05, .05), (1, .02, .01)), rgb(0xb0463a) if sd > 0 else rgb(0x4f8a72), 3, n=(0, 1, 0))
    return m

# ---------- 發動機：R-1830 雙黃蜂，兩排各七缸 ----------
def engine(name, sd):
    m = Plane(name); cx = sd * ENG_X; g, gf, gx = (59, 62, 64) if sd > 0 else (67, 69, 70); N = 16
    c = lambda s, r, n=N, ph=.5, y=0., x=0.: [(cx + x + r * math.cos((i + ph) / n * math.tau), y + r * math.sin((i + ph) / n * math.tau), -s) for i in range(n)]
    col = lambda x, y, s, n: mul(fade(OD, x, y + 1, s), .97) if y > -.3 else NEUT
    # 整流罩：前緣圓唇（裸鋁磨亮）、內壁、外面三片蒙皮
    prof = [(-2.05, .68), (-2.72, .68), (-2.95, .55), (-3.005, .572), (-2.985, .625), (-2.80, .695), (-2.27, .714)]
    shape(m, [c(s, r) for s, r in prof] + [c(-2.05, .69), c(-2.05, .672)], lambda k, *_: LINER_D if k < 1 else mul(METAL, .8) if k < 2 else GAP if k > 3 else METAL, 58, caps=(False, False), inner=range(3))
    sk = Skin([c(s, r) for s, r in ((-2.99, .640), (-2.80, .712), (-2.27, .735))], .012); ang = lambda a: (lambda x, y, s: (x - cx) * -math.sin(a) + y * math.cos(a))
    skin(m, sk, [fwd(-2.80)], lambda x, y, s, n: mul(OLIVE, .92), g, PLAIN, .003, tone=1.)
    for a, b, t in ((90, 210, 1.05), (210, 330, .96), (330, 450, .92)):
        A, B = ang(math.radians(a)), neg(ang(math.radians(b))); skin(m, sk, [aft(-2.80), A, B], col, g, PAINT if a == 90 else PLAIN, .0, split=[above(-.3)], tone=t)
        ra = math.radians(a + 3); [lug(m, sk, (cx + .8 * math.cos(ra), .8 * math.sin(ra), s), (.07, .10, .025), STEEL_L, g, n=(math.cos(ra), math.sin(ra), 0)) for s in (-2.66, -2.38)]
    # 冷卻片：一片一片往外張開，片和片之間有縫
    for i in range(18):
        a0, a1 = (i + .06) / 18 * math.tau, (i + .94) / 18 * math.tau
        if abs(math.degrees((a0 + a1) / 2) - 90) < 9 or abs(math.degrees((a0 + a1) / 2) - 270) < 21: continue
        q = [(cx + r * math.cos(a), r * math.sin(a), -s) for a, r, s in ((a0, .738, -2.262), (a1, .738, -2.262), (a1, .80, -2.03), (a0, .80, -2.03))]; k_ = mul(col(0, math.sin(a0) * .7, -2, None), 1. if i % 3 else .88); q = [V(p) for p in q]; q = q if (q[1] - q[0]).cross(q[2] - q[0]).dot(V((q[0].x - cx, q[0].y, 0))) > 0 else q[::-1]; d = V((q[0].x - cx, q[0].y, 0)).normalized() * .014; m.put([(q, None, [k_] * 4, PLAIN, gf, True, False), ([p - d for p in q[::-1]], None, [mul(k_, .7)] * 4, PLAIN, gf, True, False)])
    # 後段包皮（冷卻片後面到防火牆）
    shape(m, [c(-2.10, .60), c(-2.10, .665), c(-1.98, .70), c(FIRE, .702), c(FIRE, .66), c(-2.08, .60)], lambda k, *_: GAP if k in (1, 2) else METAL if k in (0, 3) else LINER_D, 58, caps=(False, False), inner=(3, 4))
    s2 = Skin([c(-2.09, .675), c(-1.98, .714), c(FIRE, .7155)], .012)
    for a, b, t in ((60, 180, 1.0), (180, 300, .93), (300, 420, 1.08)): skin(m, s2, [ang(math.radians(a)), neg(ang(math.radians(b)))], col, g, PLAIN, .002, split=[above(-.3)], tone=t)
    for a in (20, 75, 130, 165): r = math.radians(a); cover(m, s2, (cx + sd * .8 * math.cos(r), .8 * math.sin(r), -1.76), (.07, .10), col, g, n=(sd * math.cos(r), math.sin(r), 0), tone=.9)
    # 上面的化油器進氣道（空心開口）、下面的滑油散熱器
    arch = lambda s, w, y0, h, k=1.: [(cx + w * k * a, y0 + h * k * b, -s) for a, b in ((-1, 0), (-1, .6), (-.6, 1), (.6, 1), (1, .6), (1, 0))]
    shape(m, [arch(-1.95, .10, .69, .09), arch(-2.13, .105, .69, .10), arch(-2.13, .135, .67, .15), arch(-1.9, .14, .67, .15), arch(-1.70, .11, .67, .10), arch(-1.56, .05, .67, .045)], lambda k, x, y, s, n: SOOT if k < 1 else METAL if k == 1 else col(x, y, s, n), g, crease=.5, inner=(-1, 0))
    U_ = lambda s, w, h, k=1.: [(cx + w * k * a, -.62 - h * .5 + (h * .5) * k * b, -s) for a, b in ((-1, 1), (-1, -.3), (-.68, -1), (.68, -1), (1, -.3), (1, 1))]
    shape(m, [U_(-1.86, .22, .44, .84), U_(-2.06, .225, .42, .86), U_(-2.06, .225, .42), U_(-1.95, .235, .455), U_(-1.66, .23, .46), U_(-1.52, .20, .44), U_(-1.52, .20, .44, .84), U_(-1.70, .2, .44, .84)], lambda k, x, y, s, n: mul(COPPER, .75) if k in (-1, 7) else SOOT if k in (0, 6) else METAL if k in (1, 5) else NEUT, gx, crease=.5, inner=(-1, 0, 6, 7))
    m.fix = gx
    for i in range(4): block(m, (.34, .018, .03), (cx, -.72 - i * .075, 1.89), mul(COPPER, 1.25), PLAIN)
    for x in (-.11, 0, .11): block(m, (.016, .30, .03), (cx + x, -.83, 1.885), mul(COPPER, 1.0), PLAIN)
    for x in (-.13, .13): rod(m, (cx + x, -1.06, 1.70), (cx + x * .8, -1.04, 1.54), .018, STEEL_L, PLAIN, 4)
    # 排氣管：集氣環從外側下方穿出來，口是空的；前面包著加熱空氣的套筒
    ex, ey = sd * .80, -.38; e = lambda s, r, n=8: c(s, r, n, .5, ey, ex)
    shape(m, [e(-2.02, .060), e(-1.96, .105), e(-1.62, .105), e(-1.56, .085), e(-1.16, .095), e(-1.10, .100), e(-1.10, .078), e(-1.42, .070)], lambda k, *_: (mul(METAL, .95) if k in (0, 1, 2) else BURNT if k == 3 else BURNT_L if k < 6 else SOOT, STL if k == 1 else PLAIN), gx, crease=.5, inner=(6, 7)); m.fix = gx
    rod(m, (cx + sd * .60, -.30, 2.16), (cx + ex, ey, 1.99), .085, BURNT, PLAIN, 7); rod(m, (cx + sd * .66, -.28, 1.72), (cx + ex, ey, 1.72), .03, STEEL_L, PLAIN, 4); rod(m, (cx + ex, ey, 1.94), (cx + ex, ey, 2.02), .045, DARK, PLAIN, 6, (False, True))
    radial(m, cx, sd, c); return m

def radial(m, cx, sd, c):
    """R-1830：減速箱、兩排汽缸（散熱片、搖臂室、推桿）、點火環、增壓器、附件箱、發動機架。編號 58 罩內、60 汽缸、61 機匣、63 配件"""
    ALU, CASE = rgb(0x85867e), rgb(0x6f7678); ins = range(-1, 12)
    shape(m, [c(-1.95, .30, 9), c(-2.20, .34, 9), c(-2.30, .25, 9), c(-2.80, .24, 9), c(-2.92, .18, 9), c(-3.03, .09, 9), c(-3.13, .07, 9)], lambda k, *_: CASE if k not in (3, 5) else mul(CASE, 1.25), 61, inner=ins, crease=.6)
    P = lambda a, r, s: (cx + r * math.cos(a), r * math.sin(a), -s)
    for row, s in ((0, -2.64), (1, -2.37)):
        for i in range(7):
            a = math.pi / 2 + (i + row * .5) / 7 * math.tau; n = 6 if row == 0 else 5; d = V((math.cos(a), math.sin(a), 0)); t = V((-math.sin(a), math.cos(a), 0)); R = lambda r, w: [V(P(a, r, s)) + (t * math.cos(j / n * math.tau) + V((0, 0, 1)) * math.sin(j / n * math.tau)) * w for j in range(n)]
            pr = [(.23, .085), (.34, .085), (.36, .122), (.44, .095), (.47, .128), (.61, .09)] if row == 0 else [(.24, .09), (.35, .09), (.37, .124), (.61, .09)]
            shape(m, [R(r, w) for r, w in pr], lambda k, *_: (mul(CASE, .8), mul(ALU, .5), ALU, mul(ALU, .5), mul(ALU, 1.1), ALU)[max(k, 0)] if row == 0 else (mul(CASE, .8), mul(ALU, .6), ALU, ALU)[max(k, 0)], 60, inner=range(-1, 15), crease=.6, hide=(-1,))
            m.fix = 63; z = -s + .10
            for k in ((-.045, .045) if row == 0 else ()):
                b = d * .565 + t * k * 1.6; block(m, (.055, .055, .09), (cx + b.x, b.y, z), rgb(0x42474a), PLAIN, rot=(0, 0, a))
                if row == 0: q = d * .24 + t * k * .8; rod(m, (cx + q.x, q.y, z + .03), (cx + b.x, b.y, z + .02), .013, rgb(0x33363a), PLAIN, 3)
            q = d * .49; w_ = d * .30
            if row == 0: rod(m, (cx + w_.x, w_.y, 2.80), (cx + q.x + t.x * .03, q.y + t.y * .03, z + .02), .009, WEB, PLAIN, 3)
    n = 10; tor = [[V(P(j / n * math.tau, .30 + .022 * math.cos(b), -2.82 - .022 * math.sin(b))) for b in (q / 3 * math.tau for q in range(3))] for j in range(n + 1)]; shape(m, tor, BRASS, 63, caps=(False, False), inner=range(20))
    m.fix = 63; block(m, (.11, .15, .14), (cx, .23, 2.88), rgb(0x4b5052), PLAIN); rod(m, (cx, -.20, 2.82), (cx, -.27, 2.96), .05, ALLOY, PLAIN, 6, (False, True))
    for k in (-1, 1): rod(m, (cx + k * .15, .13, 2.80), (cx + k * .17, .15, 2.97), .05, rgb(0x3b3f41), PLAIN, 6, (False, True))
    col = [[V(P(j / 12 * math.tau, .55 + .055 * math.cos(b), -2.17 - .055 * math.sin(b))) for b in (q / 3 * math.tau for q in range(3))] for j in range(13)]; shape(m, col, lambda k, *_: BURNT if k % 2 else BURNT_L, 64, caps=(False, False), inner=range(20))
    # 後端：增壓器蝸殼、附件箱、磁電機、發動機架
    shape(m, [c(-1.70, .17, 10), c(-1.76, .22, 10), c(-1.95, .24, 10), c(-1.97, .30, 10)], CASE, 61, inner=ins, crease=.5); m.fix = 63; block(m, (.24, .26, .24), (cx, .38, 1.94), ALLOY, PLAIN)
    for k in (-1, 1): rod(m, (cx + k * .13, .10, 1.74), (cx + k * .13, .10, 1.58), .065, rgb(0x3b3f41), PLAIN, 6, (True, True)); rod(m, (cx + k * .1, -.13, 1.74), (cx + k * .12, -.16, 1.60), .05, ALLOY, PLAIN, 6, (True, True))
    for i in range(8): a = (i // 2 * 2 + 1) / 8 * math.tau; rod(m, P(a, .57, -1.545), P(a + (.3 if i % 2 else -.3), .36, -2.12), .03, rgb(0x3e4a3c), PLAIN, 3)

# ---------- 尾段 ----------
TP = [(.15, 10.05, 13.02), (.45, 10.12, 13.0), (.75, 10.27, 13.12), (1.0, 10.38, 13.265), (2.0, 10.835, 13.27), (3.0, 11.29, 13.27), (3.4, 11.48, 13.215), (3.7, 11.65, 13.09), (3.9, 11.83, 12.94), (4.04, 12.08, 12.72), (4.10, 12.36, 12.46)]
TY, THINGE = 1.50, 12.14
def tplan(x):
    k = max(i for i in range(len(TP) - 1) if TP[i][0] <= x or i == 0); a, b = TP[k], TP[k + 1]; t = (x - a[0]) / (b[0] - a[0]); return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
def tail():
    m = Plane('skytrain_tail'); g, gfin, grud, gs, ge, gi = 15, 28, 19, 25, 46, 52; s0 = TAILCUT + .001; a = loop(s0, -DEPTH); cy = 1.28
    shape(m, [inset2(a, .86, cy, .30), inset2(a, .86, cy, 0), inset2(a, .955, cy, 0), a] + [loop(s, -DEPTH) for s in (11.8, 13.0, 13.3, 13.45)], lambda k, *_: LINER_D if k < 0 else LINER if k < 2 else METAL if k == 2 else GAP, g, inner=(-1, 0, 1, 2), crease=.8); m.fix = gi
    for i in range(1, 19, 4): x, y = ring(s0, -.09)[i]; block(m, (.07, .07, .09), (x * .95, cy + (y - cy) * .95, -s0 - .035), SPAR, PLAIN)
    block(m, (1.15, .06, .05), (0, 1.38, -s0 - .18), SPAR, PLAIN); block(m, (.06, 1.4, .05), (0, 1.25, -s0 - .2), SPAR, PLAIN)
    for x in (-.22, -.14, .14, .22): rod(m, (x, 1.75, -s0 - .28), (x, 1.75, -s0 + .03), .013, STEEL_L, PLAIN, 3, (False, True))
    st = lambda a, b: [f for f, v in zip(LINES, FS) if a < v < b]; i = 0
    for sd in (1, -1):
        for hi, lo, xs in ((0, 3, [TAILCUT, 10.2, 11.8, 13.6]), (3, 5, [TAILCUT, 10.05, 12.15, 13.6]), (5, 7, [TAILCUT, 10.2, 12.15, 13.6]), (7, 10, [TAILCUT, 9.85, 10.7, 12.15, 13.6])):
            for a_, b_ in zip(xs, xs[1:]): i += 1; skin(m, REAR, [aft(a_), fwd(b_)] + belt(TR, hi, lo), coat, g, PAINT if i % 4 == 1 else PLAIN, (.0, .004, .002)[i % 3], split=st(a_, b_) + ([EDGE] if 2 < hi < 7 else []), side=sd)
        cover(m, REAR, (sd * .6, 1.05, 9.75), (.16, .13), coat, g); cover(m, REAR, (sd * .2, 1.8, 12.27), (.07, .09), coat, g)
    for a_, b_ in ((TAILCUT, 9.9), (10.7, 12.15), (12.15, 13.6)): skin(m, REAR, [aft(a_), fwd(b_)], coat, g, split=st(a_, b_), near=lambda q: abs(sum(c[0].x for c in q)) < 1e-4 and q[0][1].y < 0)
    ridge(m, [TAILCUT + .001, 9.5, 9.9], g)
    # 垂直尾翼：前緣除冰帶、兩排蒙皮
    def hinge(y): return 11.55 if y > 3.2 else 11.55 + (3.2 - y) * .25
    def fr(y, le, te, t, full=False): c = te - le; q = [(t * .45, y, -(le + c * .06)), (t * .88, y, -(le + c * .25)), (t, y, -(le + c * .55)), (t * .8, y, -te)]; return [(0, y, -le)] + q + [(-x, yy, z) for x, yy, z in reversed(q)]
    rows = [fr(y, le, hinge(y) - .018, t) for y, le, t in ((2.0, 9.62, .165), (2.62, 9.66, .16), (2.90, 9.84, .147), (4.33, 10.85, .085), (4.56, 11.04, .068), (4.76, 11.27, .045), (4.89, 11.50, .02))]
    fin = Skin(rows, .015, (True, True)); raw(m, fin.polys, GAP, gfin, inner=False, depth=True); F = [q for q in fin.polys if abs(q[0][1].y) < .9 and q[0][1].z > -.9]; green = lambda x, y, s, n: fade(OD, x, y, s)
    LE = over(9.93, 2.84, 11.25, 4.72); nose = lambda x, y, s: -LE(x, y, s)
    plate(m, F, [above(2.9), lambda x, y, s: -nose(x, y, s)], BOOT_, 2, PLAIN, .010, gap=.008, tone=1.05, rims=False)
    for sd in (1, -1):
        for lo, hi, h in ((1.9, 2.72, .0), (2.72, 3.35, .003), (3.35, 4.27, .0), (4.27, 5, .003)):
            cs = [(-9, 10.75), (10.75, 99)] if hi < 4 else [(-9, 99)]
            for a_, b_ in cs: plate(m, F, [above(lo), below(hi), aft(a_), fwd(b_)] + ([nose] if lo > 2.7 else []), green, gfin, PAINT if lo == 2.72 and a_ < 0 else PLAIN, h, gap=GW, side=sd)
        for y, s in ((2.45, 9.95), (3.0, 10.9), (3.8, 11.2)): cover(m, fin, (sd * .2, y, s), (.09, .09), green, gfin, sides=8, n=(sd, 0, 0))
        chip(m, fin, (sd * .2, 3.5, 10.75), (.3, .14), OLIVE, gfin, n=(sd, 0, 0)); chip(m, fin, (sd * .2, 2.5, 11.0), (.4, .12), OLIVE, gfin, n=(sd, 0, 0))
    # 方向舵：布面肋條、調整片、上端的角形平衡
    rr = []
    for y, le, te, t in ((2.08, 11.835, 13.25, .12), (2.35, 11.77, 13.31, .12), (3.2, 11.565, 13.215, .105), (4.0, 11.565, 13.125, .082), (4.60, 11.565, 13.055, .056), (4.73, 11.68, 13.03, .046), (4.86, 11.80, 12.78, .034), (4.95, 11.91, 12.50, .022), (4.985, 12.05, 12.25, .008)):
        c = te - le; q = [(t * .85, y, -(le + .03)), (t, y, -(le + c * .15)), (t * .55, y, -(le + c * .6))]; rr.append([(0, y, -le)] + q + [(0, y, -te)] + [(-x, yy, z) for x, yy, z in reversed(q)])
    rud = Skin(rr, lambda p: min(.012, .5 * abs(p.x)) if abs(p.x) > 1e-4 else .025, (True, True)); raw(m, rud.polys, GAP, grud, inner=False, depth=True); cloth = lambda x, y, s, n: mix(OLIVE, OD, .3)
    tab = [above(2.74), below(3.88), aft(12.93)]; Y = (2.35, 2.72, 3.12, 3.54, 3.98, 4.44, 4.78)
    for a_, b_ in zip((2.0, 2.88, 3.84), (2.88, 3.84, 5.1)): plate(m, rud.polys, [above(a_), below(b_)], cloth, grud, PLAIN, .0, hole=[tab], gap=.006, sink=.4)
    plate(m, rud.polys, tab, lambda *_: mul(OLIVE, .78), grud, PLAIN, .003, gap=.008, sink=.4)
    for y in Y: plate(m, rud.polys, [above(y - .018), below(y + .018), aft(11.66 + max(0, 3.2 - y) * .25), fwd(12.88 if 2.7 < y < 3.9 else 99)], lambda *_: mul(OLIVE, 1.35), grud, PLAIN, .012, gap=0., tone=1., sink=.1, rims=False, near=lambda q: abs(q[0][1].x) > .6)
    for sd in (1, -1):
        for y in (3.21, 4.26): lug(m, rud, (sd * .1, y, 11.75), (.40, .07, .03), OLIVE, grud, n=(sd, 0, 0))
        lug(m, rud, (sd * .1, 3.10, 12.78), (.26, .035, .04), STEEL_L, grud, n=(sd, 0, 0))
    shape(m, [[(sx * t, y, -(hinge(y) + d)) for sx, d in ((1, -.03), (1, .05), (-1, .05), (-1, -.03))] for y, t in ((2.06, .09), (3.2, .075), (4.6, .035))], GAP, grud, flat=True)
    m.fix = g; rod(m, (0, 1.46, -13.47), (0, 1.46, -13.56), .03, GLASS_L, PLAIN, 6, (False, True))
    # 水平尾翼
    for sd in (1, -1):
        rows = []
        for x in (.12, .45, .75, 1.0, 2.0, 3.0, 3.4, 3.7, 3.9, 4.04, 4.10):
            le, te = tplan(max(x, .15)); c = te - le; t = .135 * (1 - (x / 4.2) ** 1.3 * .9); h = min(THINGE, le + c * .75); u = [(.05, .42), (.25, .85), (.6, 1.)]; q = [(sd * x, TY + t * b, -(le + (h - le) * a)) for a, b in u] + [(sd * x, TY + t * .78, -h)]
            rows.append([(sd * x, TY, -le)] + q + [(sd * x, TY, -te)] + [(X, 2 * TY - y, z) for X, y, z in reversed(q)])
        sk = Skin(rows, lambda p: min(.015, .3 * abs(p.y - TY)) if abs(p.y - TY) > .004 else .04, (True, True)); raw(m, soup([rows[i] for i in (0, 3, 6, 8, 10)], lambda p: min(.015, .3 * abs(p.y - TY)) if abs(p.y - TY) > .004 else .04, (True, True))[0], GAP, gs, inner=False, depth=True); P = sk.polys
        col = lambda x, y, s, n: fade(OD, x, y + 1, s) if n.y > 0 else NEUT; cl = lambda x, y, s, n: mix(OLIVE, OD, .3) if n.y > 0 else NEUT; bt = behind(.72, 10.40, 3.9, 11.98); fore = fwd(THINGE - .016)
        plate(m, P, [out_(.62), neg(bt), fore], BOOT_, 2, PLAIN, .010, gap=.008, tone=1.05, rims=False)
        sp1, sp2 = behind(.6, 10.95, 3.9, 12.0), behind(.6, 11.55, 3.9, 12.06)
        for wh in (up_, dn_):
            plate(m, P, [out_(.1), in_(.62), fore], coat if wh is up_ else (lambda *_: NEUT), g, PLAIN, .012, gap=.0, near=wh, rims=False)
            for x0, x1, cc, kd, h in ((.62, 2.1, [bt, neg(sp1)], PLAIN, .003), (2.1, 4.2, [bt, neg(sp1)], PLAIN, .0), (.62, 1.5, [sp1, neg(sp2)], PAINT, .0), (1.5, 4.2, [sp1, neg(sp2)], PLAIN, .003), (.62, 2.6, [sp2], PLAIN, .003), (2.6, 4.2, [sp2], PLAIN, .0)): plate(m, P, [out_(x0), in_(x1), fore] + cc, col, gs, kd, h, gap=GW, near=wh)
        tb = [out_(1.05), in_(1.88), aft(13.07)]; mv = aft(THINGE + .016)
        for x0, x1 in ((.44, 1.55), (1.55, 2.75), (2.75, 4.2)): plate(m, P, [out_(x0), in_(x1), mv], cl, ge, PLAIN, .0, hole=[tb], gap=.007, sink=.4)
        plate(m, P, tb, lambda x, y, s, n: mul(cl(x, y, s, n), .78), ge, PLAIN, .003, gap=.008, sink=.4)
        for i in range(9): x = .72 + i * .37; plate(m, P, [out_(x - .016), in_(x + .016), aft(THINGE + .06), fwd(13.04 if 1 < x < 1.9 else 99)], lambda x, y, s, n: mul(OLIVE, 1.35) if n.y > 0 else mul(NEUT, 1.15), ge, PLAIN, .012, gap=0., tone=1., sink=.1, rims=False, near=up_ if i % 2 else None)
        for x in (.9, 1.86, 3.35): lug(m, sk, (sd * x, TY, THINGE + .02), (.18, .05, .03), STEEL_L, gs, n=(0, 1, 0))
        cover(m, sk, (sd * 1.45, TY, 12.37), (.09, .09), cl, ge, n=(0, 1, 0), tone=.85); chip(m, sk, (sd * 2.3, TY, 11.35), (.16, .4), OLIVE, gs, n=(0, 1, 0)); chip(m, sk, (sd * 1.1, TY, 11.3), (.3, .14), OLIVE, gs, n=(0, 1, 0))
    # 尾輪：不收，叉架、避震筒、輪胎；上面有帆布罩
    m.fix = 45; shape(m, [[(x, y + dy, -s) for x, dy in ((-.13, .06), (.13, .06), (.13, -.05), (-.13, -.05))] for s, y in ((9.95, .55), (10.25, .60), (10.55, .68))], rgb(0x5a5546), 45, CLOTH, flat=True)
    for k in (-1, 1): rod(m, (k * .07, .60, -10.10), (k * .10, .32, -10.58), .035, NEUT, PLAIN, 5); q = [(k * .125, .40, -10.50), (k * .125, .40, -10.62), (k * .125, .13, -10.90), (k * .125, .13, -10.80)]; slab(m, q[::k], .025, STEEL_L, 45)
    rod(m, (0, .66, -10.38), (0, .36, -10.58), .045, STEEL_L, PLAIN, 6); block(m, (.27, .06, .14), (0, .38, -10.57), STEEL, PLAIN); tyre(m, (0, .18, -10.85), .185, .085, 'x', RUBBER, PLAIN, 12, 5)
    for k in (-1, 1): rod(m, (k * .05, .18, -10.85), (k * .13, .18, -10.85), .09, METAL, PLAIN, 8, (False, True))
    return m

# ---------- 螺旋槳：漢米爾頓標準恆速三葉槳，直徑 3.53 公尺 ----------
def prop():
    m = Plane('skytrain_prop'); g = 9; D = lambda z, r, n=8: [(r * math.cos((i + .5) / n * math.tau), r * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [D(-.10, .10), D(.09, .13), D(.12, .10), D(.15, .13), D(.32, .115), D(.42, .04)], lambda k, *_: STEEL_L if k < 1 else ALLOY if k < 3 else mul(METAL, .95), g, crease=.6)
    for k in range(3):
        a = k / 3 * math.tau; cs, sn = math.cos(a), math.sin(a); T = lambda p: (p[0] * cs - p[1] * sn, p[0] * sn + p[1] * cs, p[2]); gb = 66 + k * 5
        tb = lambda r, y, e=6: [T((r * math.cos((i + .5) / e * math.tau), y, r * math.sin((i + .5) / e * math.tau))) for i in range(e)]
        shape(m, [tb(.11, .08), tb(.118, .26), tb(.075, .27), tb(.066, .42)], lambda j, *_: STEEL_L if j < 2 else mul(BLACK, 1.1), gb, crease=.6, hide=(-1, 3)); rows = []
        for r, c, t, deg in ((.38, .135, .10, 60), (.60, .23, .06, 50), (1.0, .29, .034, 38), (1.42, .255, .020, 29), (1.62, .20, .014, 26), (1.72, .13, .010, 25), (1.765, .05, .007, 24)):
            q = math.radians(deg); ux, uz = math.cos(q), math.sin(q); f = lambda e, h: T((-ux * c * e + uz * h * t, r, uz * c * e + ux * h * t)); rows.append([f(.45, 0), f(.26, .5), f(-.12, .42), f(-.55, 0), f(-.12, -.34), f(.26, -.42)])
        shape(m, rows, lambda j, x, y, s, n: YELLOW if math.hypot(x, y) > 1.64 else mul(BLACK, 1.0 + .07 * max(j, 0)), gb, crease=.4, hide=(-1,)); m.fix = gb
        for i in (1, 2): rod(m, rows[i][0], rows[i + 1][0], .010, mul(RUBBER, 1.6), PLAIN, 4)
    return m

# ---------- 玻璃 ----------
def glass():
    m = Plane('skytrain_glass'); g = 1; S, H = [vz(p) for p in SILL], [vz(p) for p in HEAD]
    def quad(a, b, c, d, t=1.): c0 = (a + b + c + d) / 4; slab(m, [p + (c0 - p) * .03 for p in (a, b, c, d)], .012, mul(mix(GLASS, GLASS_L, .45), t), g)
    for sd in (1, -1):
        M = lambda p: V((p.x * sd, p.y, p.z))
        for i, t in ((0, 1.12), (1, .95), (2, .88)): q = [M(S[i]), M(S[i + 1]), M(H[i + 1]), M(H[i])]; quad(*(q if sd > 0 else q[::-1]), t)
    for sd, s in WIN:
        q = [V((sd * (half(s, y) - .035), y, -z)) for z, y in ((s - .215, 1.06), (s + .215, 1.06), (s + .215, 1.41), (s - .215, 1.41))]; slab(m, q[::-1] if sd > 0 else q, .012, mix(GLASS, GLASS_L, .2), g)
    for q in (): pass
    n = 12; c = lambda y, r: [(r * math.cos(i / n * math.tau), y, 2.72 + r * math.sin(i / n * math.tau)) for i in range(n)]
    shape(m, [c(2.37, .28), c(2.44, .255), c(2.50, .19), c(2.545, .09)], lambda k, x, y, s, nn: GLASS_L if nn.y > .6 else mix(GLASS, GLASS_L, .5), g, hide=(-1,)); return m

# ---------- 空投箱（一托盤，地上領取）、貨物降落傘 ----------
def crate():
    """外廓 3.4 × 2.8 × 1.9 公尺，原點在底面中心，吊環在 (0, 1.76, 0)"""
    m = Plane('skytrain_crate'); W1, W2, W3 = rgb(0x9a8054), rgb(0x876e46), rgb(0x6e5a3a); m.fix = 5
    for x in (-1.35, 0, 1.35): block(m, (.16, .15, 2.72), (x, .085, 0), W3, WD)                   # 托盤：三根滑木、鋪板、底下的皺紋紙緩衝墊
    for i in range(9): block(m, (3.36, .055, .26), (0, .185, -1.24 + i * .31), W1 if i % 3 else W2, WD)
    for x in (-.68, .68): block(m, (1.10, .13, 2.3), (x, .09, 0), rgb(0xa98f5f), CLOTH)
    def box(c, s, col, gid, mark=None):
        m.fix = gid; x, y, z = c; a, b, d = s; block(m, (a, b, d), c, col, WD)
        for k in (-1, 1):
            for q in (-1, 1): block(m, (.10, b + .03, .10), (x + k * (a / 2 - .035), y, z + q * (d / 2 - .035)), mul(col, .78), WD)                 # 角柱
            for yy in (-b / 2 + .07, b / 2 - .07): block(m, (a - .14, .11, .03), (x, y + yy, z + k * (d / 2 + .012)), mul(col, 1.16), WD); block(m, (.03, .11, d - .14), (x + k * (a / 2 + .012), y + yy, z), mul(col, 1.16), WD)
            if mark: block(m, (.34, .20, .012), (x, y, z + k * (d / 2 + .006)), mark, PLAIN)
        block(m, (a + .03, .035, d + .03), (x, y + b / 2 + .012, z), mul(col, 1.08), WD)
        for k in (-1, 1): rod(m, (x + k * (a / 2 + .02), y, z - .12), (x + k * (a / 2 + .02), y, z + .12), .025, WEB, CLOTH, 4, (True, True))
    OLV = rgb(0x6a6845); box((-.86, .58, .58), (1.28, .72, 1.02), W1, 11, YEL); box((-.86, .55, -.60), (1.28, .66, 1.06), OLV, 12, YEL); box((.62, .60, .66), (1.42, .76, .92), OLV, 13, YEL); box((-.72, 1.18, .0), (1.0, .46, 1.30), W2, 16, None)
    # 彈藥筒三支、汽油罐
    for i in range(3):
        for j in range(2): x, y, z = .12 + i * .44 + .1, .415 + j * .40, 0; m.fix = 17 + i; R = lambda z_, r: [(x + .18 * r * math.cos(q / 8 * math.tau), y + .18 * r * math.sin(q / 8 * math.tau), z_) for q in range(8)]; shape(m, [R(-1.16, .9), R(-1.12, 1), R(-.98, 1), R(-.98, 1.08), R(-.90, 1.08), R(-.90, 1), R(.14, 1)], lambda k, *_: YEL if k in (-1, 0) else STEEL if k in (2, 3) else rgb(0x50533c), m.fix, crease=.5, hide=(6,))
    bundle(m, (.58, 1.27, .62), 1.34, .30, 23, along=(1, 0, 0), tone=1.15, chute=False); bundle(m, (.62, 1.31, -.50), 1.28, .31, 24, along=(1, 0, 0), tone=1.0, chute=False)
    # 帆布蓋在木箱上，邊緣垂下來、有皺褶
    nx, nz = 7, 7; top = []
    for i in range(nx):
        for j in range(nz): x, z = -1.34 + i * .20, -.80 + j * .27; e = i in (0, nx - 1) or j in (0, nz - 1); top.append((x + .03 * math.sin(j * 2.1), (1.455 if not e else 1.455 - (.34 if i == 0 else .24) - .07 * math.sin((i + j) * 1.9)) + .018 * math.sin(i * 1.7 + j), z))
    fs = [[i * nz + j, i * nz + j + 1, (i + 1) * nz + j + 1, (i + 1) * nz + j] for i in range(nx - 1) for j in range(nz - 1)]; N_ = len(top); edge = [(i, 0) for i in range(nx)] + [(nx - 1, j) for j in range(1, nz)] + [(i, nz - 1) for i in range(nx - 2, -1, -1)] + [(0, j) for j in range(nz - 2, 0, -1)]
    lo = [(x, y - .03, z) for x, y, z in top]; fs2 = [[N_ + a for a in f[::-1]] for f in fs]; E_ = [i * nz + j for i, j in edge]; fs3 = [[a, b, N_ + b, N_ + a] for a, b in zip(E_, E_[1:] + E_[:1])]; solid(m, top + lo, fs + fs2 + fs3, mul(CANV, 1.15), CLOTH)
    # 織帶：兩道橫、兩道縱，貼著貨的外形繞過去，扣環鎖在托盤
    m.fix = 30
    def strap(path, w=.085): sweep(m, path, w, .022, WEB, 30, mid=(0, .4, path[len(path) // 2][2] if abs(path[0][0] - path[-1][0]) > 1 else 0))
    for z in (-.46, .52): a = [(-1.63, .22, z), (-1.53, .90, z), (-1.40, 1.22, z), (-1.20, 1.485, z), (-.16, 1.50, z), (.10, 1.60, z), (1.05, 1.625 if z < 0 else 1.58, z), (1.34, 1.30, z), (1.42, .95, z), (1.62, .22, z)]; strap(a)
    for x in (-.72, .55): top_ = 1.50 if x < 0 else 1.63; a = [(x, .22, 1.34), (x, .95, 1.20), (x, 1.24 if x < 0 else 1.30, .90 if x < 0 else 1.00), (x, top_, .62), (x, top_, -.48), (x, 1.24, -.94), (x, .90, -1.22), (x, .22, -1.36)]; sweep(m, a, .085, .022, WEB, 30, mid=(x, .4, 0))
    for x, z in ((-1.62, -.46), (-1.62, .52), (1.61, -.46), (1.61, .52), (-.72, 1.34), (.55, 1.34), (-.72, -1.35), (.55, -1.35)): block(m, (.13, .09, .13), (x, .255, z), STEEL_L, PLAIN)
    # 吊帶：四角拉到中央吊環，降落傘接在這裡；旁邊一盞識別燈、沒展開的引導傘袋
    m.fix = 31
    for x, z in ((-1.18, -.44), (-1.18, .50), (1.0, -.46), (1.0, .50)): rod(m, (x, 1.52 if x < 0 else 1.62, z), (.0, 1.77, .0), .024, WEB, CLOTH, 4)
    n = 8; shape(m, [[(.075 * math.cos(a) * k, 1.80 + .075 * math.sin(a) * k, z) for k, z in ((.72, -.02), (1.25, -.02), (1.25, .02), (.72, .02))] for a in (i / n * math.tau for i in range(n + 1))], BRASS, 31, caps=(False, False))
    block(m, (.16, .12, .16), (-.55, 1.53, -.12), rgb(0x33342f), PLAIN); rod(m, (-.55, 1.58, -.12), (-.55, 1.70, -.12), .055, rgb(0xe0b040), 3, 8, (False, True))
    return m

def canopy_chute():
    """G-1 貨物傘：24 幅、頂孔、傘繩收在原點。實際直徑 7.3 公尺（24 呎），鼓起來 7.5 × 高 7.5（和舊的空投傘放大兩倍一樣大）"""
    m = Plane('skytrain_chute'); n = 24; A, B = rgb(0xb89a48), rgb(0xa5873c); PALE = rgb(0xd2bd78); prof = [(.28, 7.34), (1.0, 7.27), (1.9, 6.98), (2.75, 6.40), (3.35, 5.65), (3.66, 4.95), (3.70, 4.62)]
    def R(r, y, k, j): a = j / (2 * n) * math.tau; bulge = 1 + (.045 * k if j % 2 else -.02 * k); return (r * bulge * math.cos(a), y + (-.14 if k > .99 and j % 2 else 0), r * bulge * math.sin(a))
    rings = [[R(r, y, min(1, i / 5), j) for j in range(2 * n)] for i, (r, y) in enumerate(prof)]; out = []
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        for j in range(0, 2 * n):
            k = (j + 1) % (2 * n); gore = ((j + 1) // 2) % n; q = [V(a[j]), V(a[k]), V(b[k]), V(b[j])]; nn = (q[1] - q[0]).cross(q[2] - q[0]); q = q if nn.dot(sum(q, V((0, -12, 0)))) > 0 else q[::-1]; gid = 101 + (j // 2 % 2) * 30
            c = (A, B, mul(A, 1.07), B)[(j // 2) % 4] if i != 5 else PALE; c = mul(c, .93 if i in (1, 4) else 1.); nr = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
            out.append((q, None, [mul(c, 1.06 if j % 2 else .96)] * 4, CLOTH, gid, True, False)); I_ = [V((p.x * .99, p.y - .03, p.z * .99)) for p in q[::-1]]; out.append((I_, None, [mul(c, .74)] * 4, CLOTH, gid, True, False))
    # 傘緣與頂孔的加強帶
    for r, flip in ((rings[0], 0), (rings[-1], 1)):
        for j in range(2 * n): k = (j + 1) % (2 * n); p, q = V(r[j]), V(r[k]); d = V((p.x, 0, p.z)).normalized() * (-.05 if not flip else 0) + V((0, -.09 if flip else .03, 0)); f = [p, q, q + d, p + d]; f = f if (f[1] - f[0]).cross(f[2] - f[0]).dot(V((p.x, .3, p.z))) > 0 else f[::-1]; out += [(f, None, [WEB] * 4, CLOTH, 1, True, False), ([x - V((p.x, 0, p.z)).normalized() * .02 for x in f[::-1]], None, [mul(WEB, .8)] * 4, CLOTH, 1, True, False)]
    m.put(out); m.fix = 7
    for j in range(0, n): a = V(rings[-1][2 * j]); e = V((a.x, 0, a.z)).normalized() * .16 + V((0, 1.0, 0)); rod(m, a, e, .016, rgb(0xcfc6a2), PLAIN, 3)           # 傘繩收成四束的接環
    for j in range(0, n, 4): a, b = V(rings[0][2 * j]), V(rings[0][(2 * j + n) % (2 * n)]); rod(m, a, b, .014, rgb(0xcfc6a2), PLAIN, 3) if j < n / 2 else None
    for i in range(4): a = (i + .5) / 4 * math.tau; rod(m, (.15 * math.cos(a), 1.02, .15 * math.sin(a)), (.02 * math.cos(a), .04, .02 * math.sin(a)), .032, WEB, CLOTH, 4)
    n = 10; shape(m, [[(r * math.cos(i / n * math.tau), y, r * math.sin(i / n * math.tau)) for i in range(n)] for r, y in ((.14, .93), (.19, .95), (.19, 1.07), (.14, 1.09))], STEEL_L, 7, crease=.5); rod(m, (0, -.02, 0), (0, .10, 0), .05, STEEL_L, PLAIN, 6, (True, True)); return m

if __name__ == '__main__':
    import time; t0 = time.time()
    models = [hull(), engine('skytrain_engL', 1), engine('skytrain_engR', -1), wing('skytrain_wingL', 1), wing('skytrain_wingR', -1), tail(), prop(), glass(), crate(), canopy_chute()]
    print('建好', round(time.time() - t0), '秒', flush=True)
    sp.WHOLE.clear()
    for m in models:
        if m.name not in ALONE: sp.WHOLE.extend(m.parts)
    export(models, 'allies'); print('全部', round(time.time() - t0), '秒')
