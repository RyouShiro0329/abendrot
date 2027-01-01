# 美軍 F-6C 戰術偵察機（野馬 P-51B/C 的照相偵察型，Blender 腳本），1944 年 6 月諾曼第的樣子：高機背、馬爾坎罩（Malcolm hood，外鼓的整片滑動罩）、裸鋁蒙皮、起落架與尾輪收起。
# 用法：blender --background --python abendrot-godot/tools/blender/mustang.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
#   （data/allies/ 每次只放這一支腳本的七件，轉檔只寫這七個 .res，不會動到別的盟軍模型。）
# 拆成七件，各部位可以單獨打掉：mustang_eng 發動機艙、hull 機身中段（含座艙、窗框、機腹散熱器、相機艙）、wingL／wingR 主翼、tail 尾段、prop 螺旋槳、glass 座艙玻璃（只有玻璃，程式畫成鏤空網點）。
#   除了 prop 原點都相同：機身基準線上、第 99 號站位（機翼四分之一弦線，也就是重心附近），直接疊在一起就對齊；prop 原點在槳轂，放在 PROP_AT。
#   接合面：發動機艙在防火牆、主翼在翼根、尾段在散熱器後面的隔框。蒙皮、切割、檢修蓋這些工具，以及整具梅林發動機（帕卡德 V-1650-7 就是授權生產的梅林 66）都用 spitfire.py 的（發動機寬縮成九成、高縮成九成四，才放得進這個機鼻）。
# 座位（模型裡沒有人）：臀部 (0, -0.16, -0.80)、眼睛 (0, 0.60, -0.78)、頭靠前緣 z -1.00；座艙口內寬 0.70，罩子頂 0.895。
#
# 為什麼是 F-6C：
#   第 9 航空隊第 67 戰術偵察大隊第 15 中隊的 F-6C（42-103230）1944 年 6 月 7 日在法國被擊落，殘骸找到兩具 K-24 相機，那一架裝的是馬爾坎罩：https://sites.google.com/view/sommeaviation3945/english-version-le-mustang-f6-c-de-citerne
#   同中隊的 F-6C 42-103368（飛行員 1944 年 6 月用它打下三架）：裸鋁、黑色槳轂罩與機鼻環、機背防眩光漆、馬爾坎罩、登陸日條紋、左後機身下方的圓形相機窗，這個模型的樣子主要照這張：https://commons.wikimedia.org/wiki/File:10th_Reconnaissance_Group_-_F-6_Mustang_42-103368.jpg
#   F-6D（水滴罩）在這次查到的資料裡最早是 1945 年 1 月（自由法國 2/33 中隊），查不到諾曼第登陸時已經在用的紀錄，所以不做水滴罩：https://combatace.com/files/file/16596-f-6d-mustang-arm%C3%A9e-de-lair-post-wwii/
# 相機窗：左後機身、散熱器整流罩尾端上方一個圓窗（斜拍），機腹中線一個圓窗（垂直拍）。圓窗位置量自 https://commons.wikimedia.org/wiki/File:F-6C_Mustang_fighter.jpg 與 https://commons.wikimedia.org/wiki/File:Chalgrove_Airfield_-_10th_Reconnaissance_Group_-_F-6_Mustang_42-103213_3.jpg ；
#   右舷沒有窗（同一架的右側照片 …42-103213_2.jpg）。https://austinsms.org/coppermine/displayimage.php?pid=2388 也說 K-24 斜拍相機艙在散熱器後面。機腹那個只有文字來源，前後位置是估的。
# 尺寸來源：
#   全長 32 呎 2.97 吋（9.83 公尺）、翼展 37 呎 0.31 吋（11.285）、翼根弦 104 吋與翼尖弦 50 吋（都是理論值）、四分之一弦線在第 99 號站位、上反角 5 度、尾翼展 13 呎 2.13 吋、四葉槳 11 呎 2 吋（3.40）、槳心到機鼻環 7.09 吋、方向舵鉸鏈到尾端 25.43 吋：
#   P-51B 三視圖 https://commons.wikimedia.org/wiki/File:North_American_P-51B_Mustang_3-view_line_drawing.png （輪廓的數字表量自這張，每像素約 9 公釐）；分段尺寸 https://www.mnvdet.com/PAOWWIIACWTS/North_American_P-51.html
#   .50 機槍四挺（P-51B/C 的機翼，左右各兩挺）：三視圖的槍口位置。識別條紋每條 18 吋，機身那組離水平尾翼前緣 18 吋：https://en.wikipedia.org/wiki/Invasion_stripes ；機翼那組從翼根開始排，照 42-103213 照片裡襟翼上的黑條位置。
# 估計的：層流翼剖面（最厚在四成弦長、15.1% → 11.4%）是近似曲線；推力線實際下傾 1 度 45 分，這裡做成水平；接縫、檢修蓋、座艙內部、相機架、發動機架照照片估。
# 不放星徽、編號、中隊代號、棋盤格。蒙皮縫比實機寬，不然遊戲裡看不到。沒掛副油箱。
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import spitfire as S
from spitfire import *

ALU, ALU_D, ALU_L = rgb(0x7f868a), rgb(0x666d72), rgb(0x9a9fa1)          # 裸鋁：一般、機翼下面、磨亮的
SILVER, OLIVE = rgb(0x8e9292), rgb(0x474a39)                              # 布面的銀漆、機背防眩光的橄欖褐
WHITE, BLACK, WHITE_U = rgb(0xaaa79a), rgb(0x2c2e31), rgb(0xb8b4a8)       # 手刷的條紋
NOSE = rgb(0x333436)                                                     # 槳轂罩與機鼻環的黑
ZINC, ZINC_D, FRAME = rgb(0x7c8352), rgb(0x565c3e), rgb(0x6d7069)         # 座艙內的鋅鉻黃綠底漆
LENS, LENS_L = rgb(0x1a2630), rgb(0x6d93a4)
S.TONES = (.86, .94, 1., 1.06, 1.13); S.rnd.seed(44)                      # 裸鋁每一片的光澤不一樣，深淺差拉大一點

W0 = ROOT = .60                                                          # 主翼的接合面，也是機翼條紋的內緣
WS = [W0 + INCH18 * i for i in range(6)]
TAIL_LE = 4.51
FS = [TAIL_LE - INCH18 * (6 - i) for i in range(6)]                      # 機身條紋的六道邊
NOSE_S, WALL, JOINT = -2.71, -.55, 3.78                                   # 機鼻環、防火牆、尾段接合面
PROP_AT = (0, 0, 2.89)

# ---------- 形狀：s＝第 99 號站位往後幾公尺（遊戲座標 z＝-s） ----------
PLAN = [(.60, -.772, 1.872), (.73, -.735, 1.848), (1.02, -.642, 1.795), (1.31, -.582, 1.742), (2.20, -.526, 1.580), (3.35, -.457, 1.370), (4.45, -.390, 1.170), (5.35, -.335, 1.006), (5.45, -.31, .955), (5.53, -.25, .82), (5.60, -.11, .56), (5.642, .17, .20)]
TIP = 5.642
TPLAN = [(.06, 4.455, 5.76), (.25, 4.490, 5.745), (.80, 4.595, 5.690), (1.30, 4.690, 5.640), (1.75, 4.775, 5.593), (1.88, 4.810, 5.560), (1.96, 4.880, 5.480), (2.00, 4.985, 5.370), (2.008, 5.14, 5.20)]
TAIL_Y, HINGE, RUD = .267, 5.288, 5.824
# 機身（不含機腹散熱器）：s、上緣、下緣、半寬、最寬處的高度、上半與下半的方圓程度
BODY = [(-2.71, .368, -.372, .362, .0, 2.0, 2.0), (-2.61, .394, -.545, .378, -.05, 2.1, 2.1), (-2.35, .428, -.615, .400, -.09, 2.2, 2.3), (-1.90, .475, -.697, .422, -.13, 2.3, 2.5), (-1.30, .527, -.752, .438, -.17, 2.4, 2.7),
        (-.55, .572, -.768, .445, -.18, 2.3, 2.8), (-.04, .590, -.768, .445, -.18, 2.1, 2.8), (.36, .640, -.764, .443, -.18, 1.95, 2.8), (.75, .730, -.752, .440, -.17, 1.8, 2.7), (1.126, .823, -.725, .434, -.16, 1.68, 2.6),
        (1.67, .782, -.672, .408, -.13, 1.68, 2.4), (2.29, .722, -.620, .368, -.10, 1.72, 2.3), (2.75, .672, -.585, .333, -.07, 1.75, 2.2), (3.435, .585, -.536, .285, -.04, 1.8, 2.1), (3.82, .526, -.508, .258, -.02, 1.85, 2.1),
        (4.53, .430, -.447, .212, .0, 1.9, 2.0), (4.80, .402, -.405, .192, .0, 1.9, 2.0), (5.35, .365, -.293, .130, .03, 1.9, 2.0), (5.81, .345, -.200, .040, .06, 2.0, 2.0)]

def ring(s, grow=0.):
    t, b, w, ym, nt, nb = table(BODY, s); side = []
    for a in ARC:
        r = math.radians(abs(a)); n = nt if a > 0 else nb
        side.append(((w + grow) * math.cos(r) ** (2 / n), ym + ((t - ym + grow) if a > 0 else (b - ym - grow)) * math.sin(r) ** (2 / n)))
    return [(0, t + grow)] + side + [(-x, y) for x, y in reversed(side)]
def shrunk(s, k=-.017): return [(x, y, -s) for x, y in ring(s, k)]
def half(s, y, k=0.):
    """機身在高度 y 的半寬"""
    r = ring(s, k)[:7]
    for a, b in zip(r, r[1:]):
        if b[1] <= y <= a[1]: return a[0] + (b[0] - a[0]) * (a[1] - y) / (a[1] - b[1])
    return r[1][0]
def roof(s, x):
    """機背在離中線 x 的高度"""
    r = ring(s)[:7]
    for a, b in zip(r, r[1:]):
        if a[0] <= x <= b[0]: return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0])
    return r[0][1]
FUSE = Skin([[(x, y, -s) for x, y in ring(s)] for s in (-2.71, -2.61, -2.35, -1.90, -1.30, -.55, -.04, .36, 1.126, 1.67, 2.29, 2.75, 3.435, 3.82, 4.53, 5.10, 5.81)], .017)

def hinge_at(x): return .782 + .074 * max(0., min(1., (x - 3.37) / 2.06))
CHORD = (.022, .10, .26, .50)
LAM = [(0, 0), (.022, .27), (.05, .42), (.10, .60), (.20, .82), (.30, .95), (.40, 1.), (.50, .975), (.60, .87), (.70, .69), (.80, .46), (.90, .22), (1, 0)]
def lam(f): i = max(k for k in range(len(LAM) - 1) if LAM[k][0] <= f); a, b = LAM[i], LAM[i + 1]; return a[1] + (b[1] - a[1]) * (f - a[0]) / (b[0] - a[0])
def wing_y(x): return -.585 + x * math.tan(math.radians(5))
def frac(x): return (x - ROOT) / (TIP - ROOT)
def wing_ring(x, sd):
    """層流翼剖面一圈：最厚的地方在四成弦長，後半段收得薄"""
    le, te = table(PLAN, x); c = te - le; k = frac(x); inc = math.tan(math.radians(1 - 2 * k)); th = .151 - .037 * k; y0 = wing_y(x); up = []; lo = []
    for f in CHORD + (hinge_at(x),):
        cam = .013 * 4 * f * (1 - f); t = th / 2 * lam(f); y = y0 - (f - .25) * c * inc; up.append((sd * x, y + c * (cam + t), -(le + f * c))); lo.append((sd * x, y + c * (cam - t), -(le + f * c)))
    return [(sd * x, y0 + .25 * c * inc, -le)] + up + [(sd * x, y0 - .75 * c * inc, -te)] + lo[::-1]

# ---------- 顏色 ----------
def soot(p):
    """排氣管後面的黑煙、機腹滑油、槍口火藥燻痕"""
    x, y, s = abs(p.x), p.y, -p.z; k = 1.
    if x > .2 and -2.25 < s < 1.6: t = max(0., s + 1.3); k *= 1 - .50 * math.exp(-((y - .08 + .05 * t) / (.10 + .05 * t)) ** 2) * max(0, 1 - t / 2.9) * min(1, (s + 2.25) / .5)
    if x < .25 and -2.3 < s < 3.6 and y < -.55: k *= 1 - .24 * (1 - x / .25)
    return k
S.soot = soot

class Ship(Craft):
    """和噴火同一套零件收集、剔除、陰影；座艙與發動機的陰影烤淡一點"""
    def build(self):
        name = self.name; self.name = name.replace('mustang', 'spitfire')          # 哪幾件要對整架算陰影、哪幾件不算，照噴火的名字認
        out = super().build(); self.name = name; return out
    def _vert(self, P, N, I, C, v, n, c, kind, gid, *rest):
        Model._vert(self, P, N, I, C, v, n, c, kind, gid, *rest); p = V(P[-1]); a = I[-1][3] / 255
        if self.name == 'spitfire_hull' and (abs(p.x) < .36 and p.y > -.4 and .05 < -p.z < 1.72 or 3.1 < -p.z < 3.78 and math.hypot(p.x, p.y + .05) < .30): a = .70 + .30 * a
        k = .85 + .25 * a if self.name == 'spitfire_eng' and gid in S.MERLIN else (.5 + .5 * a) * soot(p); C[-1] = tuple(x * k for x in C[-1][:3]) + (1.,)

def stripe(k, t, white=WHITE): return mul(BLACK if int(k) % 2 else white, (1.04, .95, 1.0, .93, 1.02, .97, 1.05, .94, 1., .96)[(int(k * 2) * 3 + t) % 10])
GLARE = lambda x, y, s: .235 - abs(x)                # 防眩光漆的邊
def coat(x, y, s, n=None):
    if s < -2.60: return NOSE
    if FS[0] < s < FS[5]: return stripe((s - FS[0]) / INCH18, int(x > 0))
    return OLIVE if s < .1 and y > 0 and abs(x) < .235 else ALU_D if n is not None and n.y < -.75 else ALU
def brush(a=-9, b=9): return [rough(aft(f), .014) for f in FS if a < f < b] + [rough(aft(f + INCH18 * .5), .018) for f in FS[:5:2] if a < f + .2 < b]
def inset(r, kx, ky, cy, ds): return [(x * kx, cy + (y - cy) * ky, z - ds) for x, y, z in r]
def keel(k): return lambda x, y, s: y - table(BODY, s)[1] - k
def area(pts):
    """側面上一塊凸多邊形（(s, y) 逆時針或順時針都行）的每一道邊"""
    c = (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)); out = []
    for a, b in zip(pts, pts[1:] + pts[:1]): f = over(*a, *b); out.append(f if f(0, c[1], c[0]) > 0 else neg(f))
    return out

# ---------- 發動機艙 ----------
SHIFT = .56                                          # 噴火的發動機座標往前挪多少
SLIM = (.90, .94)                                    # 野馬的機鼻比較窄，寬、高收一點才不會從整流罩穿出來
def packard(m):
    """帕卡德 V-1650-7：借 spitfire.py 的梅林 66，往前挪到野馬的機鼻裡；拿掉噴火機腹的滑油箱，換成野馬貼在防火牆上的"""
    t = Ship('mustang_tmp'); keep = S.BODY; S.BODY = [(r[0] + SHIFT,) + r[1:] for r in BODY]; S.merlin(t); S.BODY = keep
    for i, p in enumerate(t.parts[:-2]):
        if i in t.own: m.own[len(m.parts)] = t.own[i]
        m.parts.append(([V((v.x * SLIM[0], v.y - SHIFT, (v.z + .1) * SLIM[1] - .1)) for v in p[0]],) + tuple(p[1:])); m.bodies.append(0)
    m.fix = 61; can(m, (-.16, .23, .60), (.16, .23, .60), .085, OIL_L, PLAIN, 8); m.fix = 53; can(m, (.05, .29, .60), (.05, .335, .60), .035, BRASS, PLAIN, 6)          # 防火牆上緣的滑油箱與加油口
    m.fix = 56; rod(m, (0, -.46, 2.50), (0, -.57, 1.95), .050, ALLOY, PLAIN, 6); rod(m, (0, -.57, 1.95), (0, -.63, 1.05), .052, ALLOY, PLAIN, 6, (False, True))                # 機鼻下緣吸進來的空氣，沿著油底殼底下的風道往後送
    for sd in (-1, 1): m.fix = 61; block(m, (.06, .09, .95), (sd * .315, -.33, 1.10), ZINC, PLAIN, rot=(.10, 0, 0))                                                          # 野馬的發動機架是箱形梁

def engine():
    m = Ship('mustang_eng'); g, gl, gx, gi = 59, 126, 21, 20; F = FUSE.polys; here = [aft(NOSE_S), fwd(WALL)]
    st = [-2.705, -2.60, -1.90, -1.30, WALL]; R = [shrunk(s) for s in st]; a, b = R[0], R[-1]
    tube = [inset(b, .93, .93, -.1, 0)] + [shrunk(s, -.032) for s in (-.63, -1.30, -1.90, -2.55)] + [inset(a, .88, .88, 0, 0)]
    shape(m, tube + R + tube[:1], lambda k, x, y, s, n: BARE if k in (0, 4, 5, 10) else mul(ZINC, 1.25) if k < 5 else GAP, g, caps=(False, False), inner=range(6), flip=True)
    band_ = [rough(aft(-2.60), .006)]; glare = [rough(GLARE, .010)]; seam = .245; COWL = over(-2.7, -.20, WALL, -.33)
    slot = [aft(-2.305), fwd(-1.335), above(.042), below(.172)]; fair = area([(-2.42, .10), (-2.33, .225), (-1.33, .225), (-1.14, .10), (-1.33, -.015), (-2.33, -.015)])
    for s0, s1, h in ((NOSE_S, -1.62, .002), (-1.62, WALL, .004)): plate(m, F, [aft(s0), fwd(s1), above(seam)], coat, g, PLAIN, h, split=glare + (band_ if s0 < -2.6 else []))
    for sd in (-1, 1):
        for s0, s1, h in ((NOSE_S, -2.0, .0), (-2.0, -1.20, .003), (-1.20, WALL, .0)): plate(m, F, [aft(s0), fwd(s1), below(seam), COWL], coat, g, PLAIN, h, hole=[fair] if s0 < -1.2 else [], split=band_ if s0 < -2.6 else [], side=sd)
        plate(m, F, fair, lambda x, y, s, n: mul(BURNT, 1.15) if s < -1.5 else mul(BURNT, .9), g, STL, .024, gap=.0, hole=[slot], side=sd, tone=1., rims=True)              # 排氣管外面的整流護罩
        for s0, s1, h in ((-2.60, -1.85, .003), (-1.85, -1.20, .0), (-1.20, WALL, .004)): plate(m, F, [aft(s0), fwd(s1), neg(COWL), above(-.60)], coat, gl, PLAIN, h, side=sd)
        # 卡榫
        for s in (-2.50, -2.16, -1.80, -1.44, -1.05, -.62): dot(m, FUSE, (sd * .4, seam + .032, s), STEEL_L, g, .012, base=.004)
        for s in (-2.45, -2.05, -1.65, -1.35, -1.0, -.68):
            y = -.20 - .0605 * (s + 2.7)
            for dy in (.036, -.036): dot(m, FUSE, (sd * .42, y + dy, s), STEEL_L, g if dy > 0 else gl, .012, base=.004)
        for y in (.13, -.02, -.15, -.45): dot(m, FUSE, (sd * .44, y, -.585), STEEL_L, g, .012, base=.004)
        for i in range(6):                           # 六支排氣管，口是空的
            s = -2.225 + i * .163; w = table(BODY, s)[2]; R = []
            for dx, ds, deg, rt, ry in ((-.03, .0, 15, .050, .034), (.040, .050, 50, .044, .040), (.078, .140, 80, .036, .052), (.064, .108, 78, .024, .039)): a = math.radians(deg); R.append([(sd * (w + dx - math.sin(a) * rt * math.cos(t)), .104 + ry * math.sin(t), -(s + ds + math.cos(a) * rt * math.cos(t))) for t in ((j + .5) / 6 * math.tau for j in range(6))])
            shape(m, R, lambda k, x, y, q, n, i=i: ((BURNT_D, BURNT_L if i % 2 else BURNT, STEEL_L, SOOT)[max(0, min(k, 3))], STL if k == 1 else PLAIN), gx, crease=.5, hide=(-1,))
        # 濾清器的多孔板（機鼻下側面一排一排的小孔）、檢修圓蓋與方蓋
        cover(m, FUSE, (sd * .4, -.40, -2.20), (.13, .085), ALU_L, gl, up=.014, tone=1.)
        for i in range(4):
            for j in (-1, 0, 1): lug(m, FUSE, (sd * .4, -.40 + j * .048, -2.29 + i * .06), (.034, .026, .003), SOOT, gl, up=.014)
        cover(m, FUSE, (sd * .42, -.02, -.92), (.10, .075), coat, g, up=.014); cover(m, FUSE, (sd * .42, -.42, -1.52), (.07, .07), coat, gl, sides=8); cover(m, FUSE, (sd * .42, -.50, -.86), (.10, .05), coat, gl)
        for at, r in (((sd * .4, .20, -2.0), (.05, .012)), ((sd * .4, -.30, -1.22), (.02, .05)), ((sd * .4, .05, -.60), (.02, .06))): chip(m, FUSE, at, r, ALU_L, g, up=.008)
    for s0, s1, h in ((-2.60, -1.95, .0), (-1.95, -1.25, .004), (-1.25, WALL, .001)): plate(m, F, [aft(s0), fwd(s1), below(-.60)], ALU_D, gl, PLAIN, h)
    plate(m, F, [aft(NOSE_S), fwd(-2.60), neg(COWL)], NOSE, gl, PLAIN, .0)
    cover(m, FUSE, (.10, .5, -2.30), (.055, .055), OLIVE, g, sides=8, n=(.2, 1, 0)); cover(m, FUSE, (-.05, .5, -1.0), (.09, .06), OLIVE, g, n=(0, 1, 0), tone=.9)                  # 冷卻水加水口、檢修蓋
    chip(m, FUSE, (.12, .5, -1.46), (.03, .05), ALU, g, n=(0, 1, 0), up=.010); chip(m, FUSE, (-.2, .5, -.58), (.02, .06), ALU, g, n=(0, 1, 0), up=.010)
    # 化油器進氣口：槳轂罩正下方扁扁的一道口，往裡凹進去
    def mouth(s, k=1., kk=1.): return [(x * k, -.432 + y * kk, -s) for x, y in ((.085, .046), (.135, .020), (.135, -.020), (.085, -.046), (-.085, -.046), (-.135, -.020), (-.135, .020), (-.085, .046))]
    shape(m, [mouth(-2.50, .7, .6), mouth(-2.745, .84, .74), mouth(-2.755, .96, .95), mouth(-2.73, 1.1, 1.3), mouth(-2.47, 1.12, 1.5)], lambda k, *_: SOOT if k < 1 else (STEEL_L, NOSE, NOSE, NOSE)[min(k - 1, 3)], gi, inner=(-1, 0), hide=(4,))
    packard(m); return m

# ---------- 機身中段 ----------
CUT = [(-.05, .62), (.05, .42), (.234, .33), (.36, .286)]       # 風擋側面玻璃的下緣，後面接座艙口的邊
SILL, SHELF, FLOOR = .286, .20, -.33
PIT = (.05, 1.127, 1.70)
def sill(s):
    for a, b in zip(CUT, CUT[1:]):
        if s <= b[0]: return a[1] + (b[1] - a[1]) * (s - a[0]) / (b[0] - a[0])
    return SILL
OPEN = [aft(-.035)] + [over(*a, *b) for a, b in zip(CUT, CUT[1:])] + [above(SILL), fwd(1.135)]
QUARTER = [(1.175, .302), (1.40, .305), (1.58, .365), (1.665, .48), (1.63, .59), (1.49, .665), (1.175, .715)]                # 後側窗

def tub(s):
    r = shrunk(s); h = [(p[0], p[1]) for p in r[:7]]; h = h[:2] + [((h[1][0] + h[2][0]) / 2, (h[1][1] + h[2][1]) / 2)] + h[2:]
    if PIT[0] <= s <= PIT[2]:
        a = s <= PIT[1]; ys = (sill(s) if a else .27) - .012; xs = half(s, ys, -.017); f = FLOOR if a else SHELF; h[:4] = [(0, f), (min(.27, xs - .05), f), (xs - .03, ys), (xs, ys)]
    return [(x, y, -s) for x, y in h] + [(-x, y, -s) for x, y in reversed(h[1:])]

def hull_mid():
    m = Ship('mustang_hull'); g, gt, gf, gi = 33, 40, 165, 52; F = FUSE.polys
    st = [WALL + .0005, PIT[0] - .001, PIT[0], .36, PIT[1], PIT[1] + .001, PIT[2], PIT[2] + .001, 2.75, JOINT - .0005]; R = [tub(s) for s in st]; a, b = R[0], R[-1]
    R = [inset(a, .86, .86, -.1, .07), inset(a, .92, .915, -.1, 0)] + R + [inset(b, .88, .90, 0, 0), inset(b, .84, .84, 0, -.58)]; last = len(R) - 1
    def look(k, x, y, s, n):
        if k in (-1, 0): return ZINC
        if k in (last, last - 1): return mul(ZINC, .9)
        if k in (1, last - 2): return BARE
        pit = PIT[0] - .01 < s < PIT[2] + .01 and abs(x) < half(min(max(s, PIT[0]), PIT[2]), .25) - .02 and y > FLOOR - .01
        return mul(ZINC, .62 if n.y > .7 and y < 0 else .9) if pit and (n.y > .5 or n.x * x < 0 or abs(n.z) > .7) else GAP
    shape(m, R, look, g, inner=(-1, 0, 1, last - 2, last - 1, last), crease=.8)
    win = area(QUARTER); glare = [rough(GLARE, .010)]; ly = -.06
    # 上面：擋風玻璃前面的油箱艙蓋、座艙兩側、玻璃後面的機背脊
    plate(m, F, [aft(WALL), fwd(.0), above(.27)], coat, gt, PLAIN, .003, hole=[OPEN], split=glare)
    for sd in (-1, 1):
        plate(m, F, [aft(WALL), fwd(.0), below(.27), above(ly)], coat, gt, PLAIN, .0, side=sd)
        plate(m, F, [aft(.0), fwd(.36), above(ly)], coat, g, PLAIN, .003, hole=[OPEN], side=sd)
        for s0, s1, h in ((.36, .74, .0), (.74, 1.135, .004)): plate(m, F, [aft(s0), fwd(s1), below(SILL), above(ly)], coat, g, PLAIN, h, side=sd)
        plate(m, F, [aft(1.135), fwd(1.76), above(.245), below(.772)], coat, g, PLAIN, .0, hole=[win], side=sd, both=True)
        plate(m, F, [aft(1.135), fwd(1.76), below(.245), above(ly)], coat, g, PLAIN, .003, side=sd)
        for s0, s1, h in ((WALL, .55, .0), (.55, 1.135, .003), (1.135, 1.76, .0)): plate(m, F, [aft(s0), fwd(s1), below(ly), above(-.55)], coat, g, PLAIN, h, side=sd)
        for s0, s1, h in ((1.76, 2.35, .003), (2.35, 2.95, .0), (2.95, 3.40, .004), (3.40, JOINT, .001)):
            b_ = brush(s0, s1); plate(m, F, [aft(s0), fwd(s1), below(.50 if s0 < 2.9 else .42), above(.20)], coat, g, PLAIN, h, split=b_, side=sd); plate(m, F, [aft(s0), fwd(s1), below(.20), above(ly)], coat, g, PLAIN, .004 - h, split=b_, side=sd); plate(m, F, [aft(s0), fwd(s1), below(ly), keel(.09)], coat, g, PLAIN, h, split=b_, side=sd)
    plate(m, F, [aft(1.135), fwd(1.76), above(.738)], coat, g, PLAIN, .004, both=True)
    for s0, s1, h in ((1.76, 2.35, .001), (2.35, 2.95, .004), (2.95, JOINT, .0)): plate(m, F, [aft(s0), fwd(s1), above(.50 if s0 < 2.9 else .42)], coat, g, PLAIN, h, split=brush(s0, s1))
    for s0, s1, h in ((WALL, -.02, .0), (-.02, .60, .003)): plate(m, F, [aft(s0), fwd(s1), below(-.55)], ALU_D, g, PLAIN, h)          # 翼中段前面露出來的機腹
    plate(m, F, [aft(2.0), fwd(3.40), neg(keel(.09))], ALU_D, g, PLAIN, .0, split=brush(2.0, 3.40)); plate(m, F, [aft(3.40), fwd(JOINT), neg(keel(.09))], coat, g, PLAIN, .003, split=brush(3.40, JOINT))
    sweep(m, [(x * 1.002, y * 1.002 + .002, -1.172) for x, y in ring(1.172)[1:3][::-1]] + [(0, .823, -1.172)] + [(-x * 1.002, y * 1.002 + .002, -1.172) for x, y in ring(1.172)[1:3]], .045, .008, FRAME, g, mid=(0, .2, -1.172))
    for sd in (-1, 1):                               # 後側窗的框
        P = [FUSE.at(sd * .45, y, s, (sd, .25, 0))[0] for s, y in QUARTER]; c = sum(P, V((0, 0, 0))) / len(P)
        for p, q in zip(P, P[1:] + P[:1]): rod(m, p, q, .013, FRAME, PLAIN, 3)
        sweep(m, [(sd * (half(s, .262) + .003), .262, -s) for s in (.36, .74, 1.13, 1.50, 1.92)], .024, .014, STEEL, g, mid=(0, .262, -1.1))                                        # 馬爾坎罩的滑軌，往後伸到側窗後面
    # 檢修蓋：加油口（左）、無線電艙門、氧氣瓶艙門、蓄電池、腳踏、起吊孔
    cover(m, FUSE, (.42, .36, 1.98), (.055, .055), ALU_L, g, sides=8, up=.016); dot(m, FUSE, (.42, .36, 1.98), RED, g, r=.022, base=.016)
    cover(m, FUSE, (.42, .06, 2.14), (.15, .11), coat, g, up=.016, tone=.9)
    for y in (.13, -.01): lug(m, FUSE, (.42, y, 2.275), (.03, .04, .020), STEEL_L, g)
    cover(m, FUSE, (-.42, .05, 2.60), (.19, .115), coat, g, up=.016, tone=1.1); lug(m, FUSE, (-.42, .05, 2.46), (.02, .07, .022), STEEL, g)
    cover(m, FUSE, (.44, .10, -.28), (.10, .08), coat, gt, tone=1.1); cover(m, FUSE, (-.44, .02, -.24), (.08, .10), coat, gt, tone=.9); cover(m, FUSE, (.44, .06, .56), (.05, .05), coat, g, sides=6, up=.018); cover(m, FUSE, (-.44, .14, .92), (.07, .05), coat, g)
    for sd in (-1, 1): cover(m, FUSE, (sd * .3, -.20, 3.62), (.035, .035), SOOT, g, sides=6, tone=1.)
    lug(m, FUSE, (.44, -.22, 1.30), (.10, .05, .03), STEEL, g)
    # 鞭狀天線：圓座加往後斜的細桿；機背識別燈
    p, n, *_ = FUSE.at(0, .8, 2.18, (0, 1, 0)); m.fix = 7; can(m, p - n * .01, p + n * .035, .048, mul(OLIVE, .9), PLAIN, 7); rod(m, p + n * .03, p + V((0, .58, -.20)), .013, STEEL, PLAIN, 4, (False, True), .008)
    bump(m, FUSE, (0, .7, 2.66), (0, .7, 2.82), ((0, .012, .004), (.3, .040, .030), (.7, .040, .030), (1, .012, .004)), LENS_L, g)
    # 掉漆、刮痕、條紋剝落露出底下的鋁
    for at, r, c in (((.44, .24, .60), (.07, .014), ALU_L), ((-.44, .24, .86), (.05, .014), ALU_L), ((.44, -.10, .50), (.02, .06), ALU_D), ((.2, .5, -.50), (.02, .05), ALU)): chip(m, FUSE, at, r, c, g, up=.012)
    for i in range(12):
        s = FS[0] + INCH18 * rnd.uniform(.05, 4.3); y = rnd.choice((.48, .40, .18, .22, -.04, -.08, rnd.uniform(-.4, .5))); sd = rnd.choice((-1, 1)); chip(m, FUSE, (sd * .45, y, s), (rnd.uniform(.03, .085), rnd.uniform(.014, .038)), rnd.choice((ALU, ALU_D, ALU_L)), g, up=.009 + .002 * (i % 3))
    bulkhead(m, gi); fillet(m, gf); scoop(m); cameras(m); cockpit(m); canopy(m); return m

def bulkhead(m, g):
    """斷面裡的東西：防火牆上的發動機架接頭與斷掉的箱形梁；尾段接合面的縱梁頭與操縱鋼索"""
    m.fix = g; Z = -WALL
    for x, y, dx, dy, l in ((-.30, .16, .03, -.05, .16), (.30, .16, -.02, -.06, .10), (-.31, -.36, .01, .03, .12), (.31, -.36, -.01, .03, .20)): block(m, (.10, .11, .09), (x, y, Z - .03), SPAR, STL); rod(m, (x, y, Z), (x + dx, y + dy, Z + l), .030, ZINC, n=4, ends=(False, True))
    block(m, (.30, .16, .07), (-.02, .0, Z - .05), ALLOY, STL); block(m, (.12, .14, .08), (.20, -.20, Z - .04), BLACK, PLAIN); can(m, (-.18, -.25, Z - .06), (-.18, -.25, Z + .02), .055, COPPER, PLAIN, 6); rod(m, (-.2, -.1, Z - .04), (.16, -.12, Z - .03), .014, BRASS, PLAIN, 4)
    for y in (.30, -.50): block(m, (.66, .03, .03), (0, y, Z - .06), SPAR, PLAIN)
    for x, y in ((-.15, .30), (.15, .30), (-.15, -.34), (.15, -.34)): block(m, (.045, .045, .16), (x, y, -JOINT + .05), SPAR, STL)
    for x in (-.06, .06): rod(m, (x, .16, -JOINT + .5), (x * 1.3, .19, -JOINT - .03), .008, STEEL_L, PLAIN, 4)

def cameras(m):
    """相機艙（散熱器後面）：左側斜拍窗、機腹垂直拍窗，兩具 K-24。尾段打掉的時候，從斷面看得到相機架"""
    g = 91
    def port(p, n, r, out, tint):
        """圓窗：外圈的凸緣、往裡凹的筒、鏡片"""
        n = V(n).normalized(); u = n.cross(V((0, 1, 0)) if abs(n.y) < .9 else V((1, 0, 0))).normalized(); w = n.cross(u); k = 10; c = lambda q, d: [p + (u * math.cos(i / k * math.tau) + w * math.sin(i / k * math.tau)) * q + n * d for i in range(k)]
        shape(m, [c(r * 1.16, -.05), c(r * 1.10, out), c(r * .92, out + .006), c(r * .82, out - .008), c(r * .78, -.035), c(r * .52, -.034), c(r * .46, -.012), c(r * .34, -.014), c(r * .30, -.05)], lambda j, *_: (ALU_D, ALU_D, STEEL_L, STEEL, SOOT, SOOT, STEEL_L, STEEL, LENS, tint)[max(j, 0)] if j < 8 else tint, g, crease=.6, hide=(-1,))
        for i in range(5): a = (i + .5) / 5 * math.tau; q = p + (u * math.cos(a) + w * math.sin(a)) * r * 1.01 + n * (out + .002); b = [q + u * .011, q + w * .011 - u * .006, q - w * .011 - u * .006]; t = q + n * .009; m.put([([x, y, t], None, [STEEL_L] * 3, PLAIN, g, True, False) for x, y in zip(b, b[1:] + b[:1])])
    p, n, *_ = FUSE.at(.4, -.345, 3.36, (1, -.45, 0)); port(p, n, .112, .030, LENS_L); side = p
    p, n, *_ = FUSE.at(0, -.8, 3.60, (0, -1, 0)); port(p, n, .090, .034, LENS_L)
    # 相機本體：機身、片盒、鏡筒、馬達、減震架。斷面的洞從 s 3.20 到接合面
    m.fix = 92; K = rgb(0x3a3c3b)
    block(m, (.15, .16, .17), (-.02, -.20, -3.36), K, PLAIN); block(m, (.13, .09, .13), (-.05, -.075, -3.36), mul(K, 1.35), PLAIN); can(m, (.05, -.215, -3.36), (.175, -.28, -3.36), .062, STEEL_L, PLAIN, 8); can(m, (-.05, -.03, -3.34), (-.05, .01, -3.34), .035, BRASS, PLAIN, 6)
    block(m, (.16, .13, .15), (.0, -.20, -3.61), mul(K, 1.15), PLAIN); block(m, (.11, .07, .11), (.0, -.10, -3.61), K, PLAIN); can(m, (0, -.26, -3.61), (0, -.40, -3.61), .060, STEEL_L, PLAIN, 8); can(m, (.085, -.18, -3.62), (.085, -.18, -3.68), .030, BRASS, PLAIN, 6)
    for x in (-.14, .14): block(m, (.025, .025, .50), (x, -.275, -3.47), SPAR, STL)
    for s in (3.26, 3.50, 3.72): block(m, (.34, .022, .03), (0, -.285, -s), SPAR, STL)
    block(m, (.14, .11, .10), (-.10, .17, -3.50), rgb(0x4b4f3d), PLAIN); rod(m, (-.08, .12, -3.5), (-.04, -.02, -3.38), .011, ROPE, PLAIN, 3); rod(m, (-.05, .12, -3.53), (.03, -.07, -3.60), .011, ROPE, PLAIN, 3); block(m, (.36, .02, .20), (0, .11, -3.50), ZINC_D, PLAIN)          # 上面的架子與間隔控制器、電線

# ---------- 機腹散熱器 ----------
SC = [(.545, .262, -.838, -1.030), (.64, .292, -.800, -1.068), (.85, .312, -.72, -1.098), (1.10, .322, -.66, -1.116), (1.606, .325, -.60, -1.134), (1.90, .318, -.55, -1.110), (2.29, .300, -.50, -1.013), (2.72, .270, -.46, -.873), (3.06, .240, -.44, -.752), (3.44, .205, -.42, -.560)]
EXIT = (2.72, 3.34, .205)                            # 後面可動排氣門：鉸鏈、後緣、半寬
def sring(s, k=0.):
    """散熱器外罩的一圈：上面埋在機腹裡，底是圓角的寬 U 形"""
    w, t, b = table(SC, s); w += k; b -= k; t = t + k if s < .8 else t; h = t - b
    side = [(w * .80, t), (w * (.98 if s < .9 else 1.04), t - h * .28), (w * .97, t - h * .62), (w * .80, t - h * .90), (w * .44, b)]; return [(x, y, -s) for x, y in side] + [(-x, y, -s) for x, y in reversed(side)]
def scoop(m):
    g, gd = 24, 36; sk = Skin([sring(r[0]) for r in SC], .014); P = [q for q in sk.polys if not all(c[1].y > .8 for c in q)]
    # 裡面：進氣口往後 0.35 公尺看得到散熱片，唇邊磨亮，再往後是實心的芯
    lip = [inset(sring(.95, -.05), .96, .9, -.93, 0), sring(.57, -.030), sring(.545, -.010)]; core = [sring(s, -.014) for s in (.56, .85, 1.606, 2.29, 2.70)]
    shape(m, lip + core, lambda k, *_: SOOT if k < 0 else mul(ZINC_D, .8) if k == 0 else ALU_L if k < 3 else SOOT if k == 7 else GAP, g, inner=(-1, 0), caps=(True, True))
    m.fix = gd
    for i in range(7): x = -.216 + i * .072; slab(m, [(x - .009, -1.045, -.935), (x + .009, -1.045, -.935), (x + .009, -.80, -.935), (x - .009, -.80, -.935)], .01, ALLOY if i % 2 else COPPER, gd, inner=True, face=True)
    for y in (-.88, -.97): block(m, (.50, .014, .03), (0, y, -.925), ALLOY, PLAIN)
    block(m, (.018, .24, .05), (0, -.93, -.66), ALU_L, PLAIN)                                                                                              # 口中央的隔板
    plate(m, soup([sring(.535, .002), sring(.64, .004)], .014)[0], [], ALU_L, g, h=.006, gap=0., tone=1., rims=True)                                        # 進氣口的唇
    col = lambda x, y, s, n: coat(x, y, s) if FS[0] < s < FS[5] else ALU_D if n.y < -.6 else ALU
    door = [aft(EXIT[0]), fwd(3.60), in_(EXIT[2]), below(-.50)]; oil = [aft(1.30), fwd(1.60), in_(.17), below(-1.0)]
    for sd in (-1, 1):
        for s0, s1, h in ((.63, 1.18, .0), (1.18, 1.80, .004), (1.80, 2.29, .0), (2.29, 2.72, .004)): plate(m, P, [aft(s0), fwd(s1), out_(.19)], col, g, PLAIN, h, side=sd, split=brush(s0, s1))
        # 排氣門兩側的頰板：外面、底緣、內側
        rows = []
        for s in (2.705, 3.06, 3.44): r = sring(s); rows.append([r[0], r[1], r[2], (sd * EXIT[2] if s < 3.3 else r[3][0], r[3][1] - .02, -s), (EXIT[2] - .02 if s < 3.3 else r[3][0] - .02, r[2][1], -s), (r[0][0] - .05, r[0][1], -s)]); rows[-1] = [(sd * abs(x), y, z) for x, y, z in rows[-1]]
        shape(m, rows, lambda k, x, y, s, n, sd=sd: coat(x, y, s) if n.x * sd > .15 else SOOT if n.x * sd < -.3 else ALU_D, g, hide=(-1,))
    for s0, s1, h, hl in ((.63, 1.18, .003, []), (1.18, 1.80, .0, [oil]), (1.80, 2.29, .003, []), (2.29, 2.72, .0, [])): plate(m, P, [aft(s0), fwd(s1), in_(.19)], col, g, PLAIN, h, hole=hl, near=lambda q: q[0][1].y < 0, split=brush(s0, s1))
    # 滑油散熱的排氣門（微開）與主排氣門（開大約 8 度），各有推桿
    def flap(s0, s1, w0, w1, y0, y1, cc, rodx):
        slab(m, [(-w0, y0, -s0), (w0, y0, -s0), (w1, y1, -s1), (-w1, y1, -s1)][::-1], .014, cc, gd); m.fix = gd
        for x in rodx: rod(m, (x, y0 + .17, -(s0 + (s1 - s0) * .35)), (x, (y0 + y1) / 2 + .016, -(s0 + s1) / 2), .012, STEEL_L, n=4)
        for x in (-w0 * .7, 0, w0 * .7): block(m, (.07, .024, .035), (x, y0 - .004, -s0), STEEL_L, PLAIN)
        for x in (-w1 * .55, w1 * .55): slab(m, [(x - .012, y0 - .016, -s0 - .05), (x + .012, y0 - .016, -s0 - .05), (x + .012, y1 - .016, -s1 + .03), (x - .012, y1 - .016, -s1 + .03)][::-1], .003, mul(cc, 1.15), gd, face=True)
    flap(1.31, 1.60, .165, .165, -1.122, -1.158, ALU, (-.08, .08))
    k0 = EXIT[1]; mid = 2 * INCH18 + FS[0]; ya, yb = -.872, -.700; at = lambda s: ya + (yb - ya) * (s - 2.72) / (k0 - 2.72)
    flap(2.725, k0, .200, .185, ya, yb, mul(WHITE, .9), (-.10, .10))
    slab(m, [(-.186, at(FS[3]) - .003, -FS[3]), (.186, at(FS[3]) - .003, -FS[3]), (.185, yb - .003, -k0), (-.185, yb - .003, -k0)][::-1], .004, BLACK, gd, face=True)
    for x in (-.15, -.05, .05, .15): dot(m, sk, (x, -1.2, .72), STEEL_L, g, .012, n=(0, -1, 0), base=.004)
    for sd in (-1, 1):
        cover(m, sk, (sd * .33, -.86, 1.48), (.15, .09), ALU, g, n=(sd, 0, 0), tone=.92); cover(m, sk, (sd * .33, -.80, 2.05), (.10, .08), lambda x, y, s, n: coat(x, y, s), g, n=(sd, 0, 0))
        for s in (.72, 1.12, 1.24, 1.74, 1.86, 2.23): dot(m, sk, (sd * .33, -.98 if s < 2 else -.90, s), STEEL_L, g, .011, n=(sd, 0, 0), base=.004)
    for at_, r in (((.33, -.95, 1.0), (.06, .02)), ((-.33, -.9, 1.7), (.08, .02)), ((0, -1.2, 1.95), (.08, .03))): chip(m, sk, at_, r, ALU_L, g, n=(at_[0], -.2, 0), up=.008)

# ---------- 翼中段與翼根整流片 ----------
def rib(sd):
    """翼根斷面往內收"""
    wr = wing_ring(ROOT, 1); k = len(CHORD) + 2; mid = {round(u[2], 3): (u[1] + l[1]) / 2 for u, l in zip(wr[1:k], wr[:k:-1])}
    def f(x, y, z): c = mid.get(round(z, 3), y); return (x, c + (y - c) * .82, z - .045 if z > .7 else (z + .16 if z < -1.8 else z))
    return f
def fillet(m, g):
    wr = wing_ring(ROOT, 1); k = len(CHORD) + 2; up = [wr[0]] + wr[1:k] + [wr[k]]; lo = [wr[0]] + wr[:k:-1] + [wr[k]]; rows = []
    for u, l, fil in zip(up, lo, (0, .05, .11, .16, .18, .20, .17)):
        belly = l[1] if l[2] > .35 else min(table(BODY, -l[2])[1] - .014, l[1] - .004); rows.append([(0, belly, l[2]), (ROOT, l[1], l[2]), (ROOT, u[1], u[2]), (.52, u[1] + fil * .32, u[2]), (.432, u[1] + fil, u[2])])
    for s, w, y, t in ((2.02, .575, -.560, .165), (2.24, .50, -.545, .15), (2.50, .415, -.525, .12), (2.78, .325, -.50, .05)): b = table(BODY, s)[1] - .012; rows.append([(0, b, -s), (w, y, -s), (w, y + .014, -s), (w - .05, y + t * .45, -s), (half(s, y + t) - .012, y + t, -s)])
    rings = [r + [(-x, y, z) for x, y, z in reversed(r[1:])] for r in rows]; edge = lambda p: abs(abs(p.x) - ROOT) < 1e-4
    sk = Skin(rings, lambda p: 0. if edge(p) else .012, fold=True); sk.polys = [q for q in sk.polys if not all(edge(c[0]) for c in q)]
    caps = [q for q, w in zip(*soup(rings, .012, (True, True))) if w in (-1, len(rings) - 1)]
    body = [([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, g, True, False) for q in sk.polys + [[(c[0], c[1], c[2], 0.) for c in q] for q in caps]]
    for sd in (-1, 1):
        a = [V(p) for p in wing_ring(ROOT, sd)]; b = [V(rib(sd)(*p)) for p in a]; c = [p - V((sd * .10, 0, 0)) for p in b]
        body += shape(m, [a, b, c], lambda k, *_: BARE if k == 0 else ZINC, 52, caps=(False, True), inner=(0, 1, 2), flat=True, ret=True, flip=True)
    m.put(body); P = sk.polys; col = lambda x, y, s, n: coat(x, min(y, -.1), s) if FS[0] < s else ALU_D if n.y < -.3 else ALU
    top_ = lambda q: sum(c[1].y for c in q) / len(q) > -.2 and not min(c[0].x for c in q) < -.01 < .01 < max(c[0].x for c in q); low_ = lambda q: sum(c[1].y for c in q) / len(q) <= -.2
    for a, b, h in ((-.9, -.15, .006), (-.15, .62, .004), (.62, 1.28, .007), (1.28, FS[0] + .01, .004), (FS[0] + .01, 2.9, .006)): plate(m, P, [aft(a), fwd(b)], col, g, PLAIN, h, near=top_, split=brush(a, b))
    for a, b, h in ((-.9, -.28, .005), (-.28, .30, .002), (.30, .92, .005), (.92, 1.60, .002), (1.60, 2.25, .005), (2.25, 2.9, .002)): plate(m, P, [aft(a), fwd(b)], col, g, PLAIN, h, near=low_, sink=.4, split=brush(a, b))
    dn = (0, -1, 0)
    for sd in (-1, 1):                               # 收起來的主輪：艙門關著，看得到門縫與鉸鏈
        cover(m, sk, (sd * .27, -1, -.20), (.33, .235), ALU, g, n=dn, sides=8, up=.014, tone=1.06); lug(m, sk, (sd * .05, -1, -.36), (.07, .03, .012), STEEL_L, g, n=dn, up=.010); lug(m, sk, (sd * .05, -1, -.04), (.07, .03, .012), STEEL_L, g, n=dn, up=.010)
        cover(m, sk, (sd * .51, -.4, 1.45), (.07, .05), ALU, g, tone=1.1)
        for s in (-.05, .35, .8, 1.15, 1.6): dot(m, sk, (sd * .575, -.2, s), STEEL_L, g, .012, n=(sd * .3, 1, 0), base=.006)
        for at, r in (((sd * .55, -.2, .48), (.10, .018)), ((sd * .55, -.2, 1.05), (.08, .02)), ((sd * .56, -.3, -.5), (.05, .02))): chip(m, sk, at, r, ALU_L, g, n=(sd * .3, 1, 0), up=.011)
        plate(m, P, [aft(.25), fwd(1.20), out_(.47), in_(.585)], rgb(0x3a3b38), g, CLOTH, .008, gap=0., near=top_, side=sd, tone=1.)                                  # 防滑踏板
        spars(m, .49, .645, sd)

def spars(m, x0, x1, sd):
    """翼根接頭：前後兩根翼梁、腹板、油管、操縱鋼索"""
    for s, t, z in ((-.22, .255, .10), (.92, .20, .07)):
        c = -.535 + (.02 if s < 0 else .005)
        for e in (1, -1): block(m, (abs(x1 - x0), .05, z), (sd * (x0 + x1) / 2, c + e * t / 2, -s), SPAR, STL)
        block(m, (abs(x1 - x0) * .7, t - .04, .022), (sd * (x0 + x1) / 2, c, -s), mul(ZINC, .9), PLAIN)
    a, b = sorted((abs(x0), abs(x1))); inn = x1 - x0 < .1                                       # 主翼那一側的斷面看得到兩根翼梁中間的自封油箱；機身這一側是隔框的加強條
    if inn: block(m, (.03, .17, .84), (sd * (x0 + .035), -.53, -.35), rgb(0x3d3a33), PLAIN); can(m, (sd * (x0 + .05), -.50, -.60), (sd * (x0 - .01), -.50, -.60), .045, BRASS, PLAIN, 6)
    for s, t in ((-.48, .16), (.15, .30), (.55, .27), (1.25, .13)): block(m, (.05, t, .022), (sd * (x0 + (.015 if inn else .03)), -.525 - .01 * (s > 1), -s), mul(ZINC, 1.35), PLAIN)
    for s, c, r in ((.05, COPPER, .022), (.14, STEEL_L, .014), (.62, STEEL_L, .012), (1.15, STEEL_L, .012)): rod(m, (sd * x0, -.53, -s), (sd * x1, -.53, -s), r, c, PLAIN, 4, (True, True))

# ---------- 座艙：沒有人 ----------
def cockpit(m):
    g = 54; m.fix = g; BLK = rgb(0x2c2d2b)
    # 儀表板上方的黑色遮光罩
    R = []
    for s, w, t in ((-.02, .20, .570), (.12, .25, .565), (.30, .27, .545)): R.append([(w * math.cos(a), .36 + (t - .36) * math.sin(a), -s) for a in (i / 6 * math.pi for i in range(7))])
    shape(m, R, BLK, g, PLAIN, hide=(-1,))
    s = .305; slab(m, [(.26, .36, -s), (.20, .48, -s), (.08, .53, -s), (-.08, .53, -s), (-.20, .48, -s), (-.26, .36, -s), (-.31, .12, -s), (-.20, -.02, -s), (.20, -.02, -s), (.31, .12, -s)], .025, BLK, g)
    def dial(x, y, r, c): slab(m, [(x + r * math.cos(i / 6 * math.tau), y + r * math.sin(i / 6 * math.tau), -s - .012) for i in range(6)][::-1], .012, c, g, face=True)
    for x, y, r, c in ((-.10, .40, .042, 0x6a6a60), (0, .42, .044, 0x6a6a60), (.10, .40, .042, 0x6a6a60), (-.10, .30, .042, 0x6a6a60), (0, .31, .044, 0x7c5a3c), (.10, .30, .042, 0x6a6a60), (-.20, .33, .034, 0x5c5f58), (.20, .33, .034, 0x5c5f58), (-.21, .22, .030, 0x6a6a60), (.21, .22, .030, 0x8a4a34), (0, .19, .036, 0x5c5f58), (-.10, .18, .030, 0x6a6a60), (.11, .18, .030, 0x5c5f58)):
        dial(x, y, r, rgb(c))
        if r > .04: slab(m, [(x - .006, y - .02, -s - .015), (x - .012, y + .024, -s - .015), (x + .008, y + .028, -s - .015)], .002, rgb(0xd8d4bc), g, face=True)
    # 反射式瞄準具
    block(m, (.09, .07, .11), (0, .585, -.19), BLK, STL); can(m, (0, .615, -.19), (0, .635, -.19), .034, STEEL_L, PLAIN, 6); slab(m, [(-.045, .635, -.175), (.045, .635, -.175), (.045, .715, -.205), (-.045, .715, -.205)], .006, rgb(0xa9c2bd), g)
    for sd in (-1, 1):                               # 側壁的隔框、左右控制台
        for q in (.40, .62, .84, 1.04): w = half(q, .25) - .045; slab(m, [(sd * w, .262, -q), (sd * w, .262, -q - .03), (sd * (w + .035), -.25, -q - .03), (sd * (w + .035), -.25, -q)][::sd], .03, ZINC, g)
        block(m, (.10, .05, .62), (sd * .315, .09, -.70), BLK, PLAIN); block(m, (.10, .03, .16), (sd * .12, FLOOR + .10, -.36), ALLOY, STL, rot=(-.5, 0, 0))
        block(m, (.03, .20, .55), (sd * .350, -.04, -.72), mul(ZINC, .8), PLAIN)
    # 左邊：油門座、配平輪；右邊：無線電控制盒與電路開關；左前：相機的間隔控制盒（偵察型多出來的）
    block(m, (.05, .10, .18), (.325, .165, -.56), rgb(0x40423c), PLAIN); rod(m, (.30, .20, -.55), (.27, .30, -.51), .010, STEEL_L, PLAIN, 4); ball(m, (.27, .305, -.51), .018, rgb(0xa23c30)); rod(m, (.30, .19, -.61), (.285, .26, -.60), .009, STEEL_L, PLAIN, 4)
    can(m, (.33, .115, -.82), (.33, .135, -.82), .060, BLK, PLAIN, 8); can(m, (.33, .135, -.82), (.33, .145, -.82), .025, BRASS, PLAIN, 6)
    for z, c in ((-.52, 0x50534a), (-.66, 0x3a3c38), (-.80, 0x50534a)): block(m, (.085, .05, .11), (-.315, .135, z), rgb(c), PLAIN); dot_ = block(m, (.05, .012, .02), (-.315, .165, z), STEEL_L, PLAIN)
    block(m, (.10, .09, .07), (.255, .20, -.40), rgb(0x5b5f52), PLAIN); can(m, (.255, .20, -.435), (.255, .20, -.445), .026, rgb(0xc9c3a8), PLAIN, 6)
    # 操縱桿：直桿、手槍式握把
    rod(m, (0, FLOOR + .02, -.50), (0, .04, -.54), .018, ALLOY, STL, 5); rod(m, (0, .03, -.535), (0, .17, -.515), .024, BLK, PLAIN, 6, (False, True)); block(m, (.02, .025, .02), (0, .15, -.49), RED, PLAIN)
    # 座椅：綠色的鋁椅、灰綠墊子、安全帶
    SEAT = mul(ZINC, .92); y0 = -.22
    block(m, (.42, .03, .36), (0, y0, -.80), SEAT, PAINT); slab(m, [(-.21, y0, -.97), (.21, y0, -.97), (.19, .30, -1.035), (-.19, .30, -1.035)], .022, SEAT, g)
    for sd in (-1, 1): slab(m, (list if sd > 0 else rev)([(sd * .21, y0 + .17, -.86), (sd * .21, y0 + .11, -.63), (sd * .21, y0, -.63), (sd * .21, y0, -.97), (sd * .20, .10, -1.01)]), .018, mul(SEAT, 1.12), g); block(m, (.045, .42, .012), (sd * .085, .07, -.975), ROPE, CLOTH, rot=(-.13, 0, sd * .05)); block(m, (.05, .012, .22), (sd * .10, y0 + .070, -.80), ROPE, CLOTH, rot=(0, sd * .3, 0))
    block(m, (.36, .05, .30), (0, y0 + .038, -.79), rgb(0x565941), CLOTH, taper=.9); block(m, (.34, .34, .035), (0, .06, -.995), rgb(0x5f6048), CLOTH, rot=(-.13, 0, 0)); block(m, (.05, .018, .05), (0, y0 + .078, -.76), BRASS, PLAIN)
    for sd in (-1, 1): rod(m, (sd * .17, FLOOR, -1.06), (sd * .17, .30, -1.06), .014, ALLOY, PLAIN, 4)
    # 裝甲板與頭靠
    slab(m, [(-.24, .22, -1.075), (.24, .22, -1.075), (.22, .48, -1.095), (.12, .68, -1.11), (-.12, .68, -1.11), (-.22, .48, -1.095)], .018, mul(ZINC_D, 1.1), g)
    shape(m, [[(.085 * k * math.cos(a), .575 + .085 * k * math.sin(a), -q) for a in ((i + .5) / 8 * math.tau for i in range(8))] for q, k in ((1.095, .95), (1.03, 1.), (1.00, .8))], rgb(0x4a3528), g, CLOTH)
    # 後側窗裡面：無線電（SCR-522 的兩個黑箱）、蓄電池、電線、把隔板撐住的斜桿
    block(m, (.20, .17, .26), (.11, SHELF + .09, -1.43), rgb(0x3b3d38), PLAIN); block(m, (.20, .13, .24), (-.12, SHELF + .07, -1.42), rgb(0x44483c), PLAIN); block(m, (.16, .012, .18), (.11, SHELF + .185, -1.43), ALLOY, PLAIN)
    for x, z in ((.06, -1.34), (.11, -1.34), (.16, -1.34)): can(m, (x, SHELF + .19, z), (x, SHELF + .215, z), .016, BRASS, PLAIN, 5)
    for sd in (-1, 1): rod(m, (sd * .10, .62, -1.12), (sd * .20, .22, -1.60), .014, ZINC, PLAIN, 4)
    rod(m, (-.12, SHELF + .14, -1.5), (.10, SHELF + .18, -1.52), .010, ROPE, PLAIN, 3)

# ---------- 座艙罩：框在機身上，玻璃另一個檔 ----------
def hood(s, k=0.):
    """馬爾坎罩的一圈：整片壓出來的，側面與頂都往外鼓"""
    w, t = table([(.36, .345, .842), (.50, .372, .872), (.75, .388, .896), (.98, .372, .880), (1.17, .345, .842)], s); b = half(min(s, 1.13), SILL) + .012; pts = [(b, SILL - .004), (max(w, b) + .010, .40), (w * .93, .58), (w * .74, t - .085), (w * .34, t - .008)]; c = V((0, .40, 0)); out = []
    for x, y in pts: d = (V((x, y, 0)) - c).normalized() * k; out.append((x + d.x, y + d.y, -s))
    return out + [(-x, y, z) for x, y, z in reversed(out)]
def screen():
    """風擋的左半邊：正面玻璃的下角 a、上角 b；側面玻璃的下緣三點；弓架（s 0.36）左邊的五點"""
    a = (.165, roof(-.03, .165) + .008, .03); b = (.135, .822, -.262); low = [(half(s, sill(s)) + .006, sill(s), -s) for s in (.05, .234)]; return a, b, low, hood(.36)[:5]
def canopy(m):
    g = 3; mid = lambda s: (0, .35, -s)
    sweep(m, hood(.362, .004), .040, .020, FRAME, g, mid=mid(.362)); sweep(m, hood(.405, .002), .030, .016, mul(FRAME, 1.15), g, mid=mid(.405)); sweep(m, hood(1.165, .002), .045, .016, FRAME, g, mid=mid(1.165))
    a, b, low, arch = screen(); M = lambda p, sd: (p[0] * sd, p[1], p[2])
    for sd in (-1, 1):
        for p, q, r in ((a, b, .017), (a, low[0], .013), (low[0], low[1], .013), (low[1], arch[0], .013), (b, arch[3], .014)): rod(m, M(p, sd), M(q, sd), r, FRAME, PLAIN, 4)
        P = [(sd * (half(min(s, 1.13), SILL) + .016), SILL + .008, -s) for s in (.40, .75, 1.17)]
        for p, q in zip(P, P[1:]): rod(m, p, q, .018, FRAME, PLAIN, 4)
        for s in (.50, .78, 1.06): dot(m, FUSE, (sd * .4, .262, s), STEEL_L, 33, .012, base=.014)
    for p, r in ((a, .017), (b, .017)): rod(m, M(p, 1), M(p, -1), r, FRAME, PLAIN, 4)
    lip = [b, arch[3], arch[4]]; slab(m, [M(p, -1) for p in lip] + lip[::-1], .008, FRAME, g)                        # 正面玻璃上緣到弓架之間的封板
    m.fix = g; rod(m, (0, .842, -.35), (0, .905, -.345), .010, STEEL, PLAIN, 4); block(m, (.15, .05, .03), (0, .925, -.345), mul(FRAME, .7), PLAIN); slab(m, [(-.065, .905, -.3625), (.065, .905, -.3625), (.065, .945, -.3625), (-.065, .945, -.3625)][::-1], .004, rgb(0xb8cfce), g, face=True)          # 弓架頂上的後照鏡

def pane(m, pts, col, tone=1., thick=.008):
    """一片平玻璃：自動把正面轉到外面"""
    P = [V(p) for p in pts]; c = sum(P, V((0, 0, 0))) / len(P); n = (P[1] - P[0]).cross(P[2] - P[0])
    if n.dot(c - V((0, .35, -.35))) < 0: P = P[::-1]
    slab(m, P, thick, mul(col, tone), 1)
def glass():
    m = Ship('mustang_glass'); g = 1; tint = lambda x, y, s, n: GLASS_L if n.y > .55 else GLASS
    plate(m, soup([hood(s) for s in (.415, .60, .80, .98, 1.15)], .008, wrap=False)[0], [], tint, g, gap=0., tone=1., rims=True)
    a, b, low, arch = screen(); M = lambda p, sd: (p[0] * sd, p[1], p[2]); pane(m, [M(a, 1), M(b, 1), M(b, -1), M(a, -1)], GLASS_L, 1., .03)
    for sd in (-1, 1):
        for t, k in (((a, b, arch[2]), 1.05), ((b, arch[3], arch[2]), 1.12), ((a, arch[2], low[0]), .98), ((low[0], arch[2], arch[1]), .94), ((low[0], arch[1], low[1]), .92), ((low[1], arch[1], arch[0]), .9)): pane(m, [M(p, sd) for p in t], GLASS, k)
        plate(m, FUSE.polys, area(QUARTER), tint, g, gap=.006, side=sd, tone=.95, rims=True, sink=.5)
    return m

# ---------- 主翼 ----------
SPAR_F, SPAR_R = .08, .80                            # 前緣蒙皮的接縫、後翼梁前面的接縫
AIL = (3.37, 5.36); HINGE_L = behind(3.37, .975, 5.36, .815); FLAP_L = behind(.60, 1.265, 3.34, .985)
GUNS = (2.07, 2.28)
def thick(x, s): le, te = table(PLAN, min(max(abs(x), ROOT), TIP - .01)); c = te - le; return c * (.151 - .037 * frac(abs(x))) / 2 * lam(min(max((s - le) / c, 0), 1))
def skin_depth(p): return .05 if abs(-p.z - table(PLAN, min(max(abs(p.x), ROOT), TIP))[1]) < .01 else min(.018, max(.4 * thick(p.x, -p.z), .009))
def low_at(x, s): p = wing_ring(x, 1); q = [(-a[2], a[1]) for a in p[:len(CHORD) + 2:-1]]; j = max([i for i in range(len(q) - 1) if q[i][0] <= s] or [0]); u = (s - q[j][0]) / (q[j + 1][0] - q[j][0]); return q[j][1] + (q[j + 1][1] - q[j][1]) * u
def wing_coat(x, y, s, n):
    a = abs(x); up = n.y > 0
    if a < WS[5]: return stripe((a - W0) / INCH18, int(x > 0) + 2 * (not up), WHITE if up else WHITE_U)
    return ALU if up else ALU_D

def wing(name, sd):
    m = Ship(name); g, ga, gf, gi = (219, 8, 12, 24) if sd > 0 else (200, 6, 13, 26); tip = wing_ring(TIP - .001, sd); le, te = table(PLAN, TIP)
    rows = lambda xs: [wing_ring(x, sd) for x in xs] + [[(sd * TIP, tip[0][1], -(le + te) / 2)] * len(tip)]
    sk = Skin(rows([ROOT, 1.02, 1.31, 2.886, 4.45, 5.35, 5.53, 5.60]), skin_depth); P = sk.polys; top_ = lambda q: sum(c[1].y for c in q) > 0; low_ = lambda q: sum(c[1].y for c in q) <= 0
    core = soup(rows([ROOT, ROOT + .03, 1.31, 4.45, 5.53]), lambda p: 0. if abs(abs(p.x) - ROOT) < 1e-4 else skin_depth(p) + .002, (False, True))[0]
    a = [V(p) for p in wing_ring(ROOT, sd)]; b = [V(rib(sd)(*p)) for p in a]; c = [p + V((sd * .10, 0, 0)) for p in b]
    m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, g, True, False) for q in core] + shape(m, [a, b, c], lambda k, *_: BARE if k == 0 else ZINC, gi, caps=(False, True), inner=(0, 1, 2), flat=True, ret=True, flip=True)); spars(m, .665, .72, sd)
    lines = [(w, rough(out_(w), .016)) for w in WS[1:]] + [(w + INCH18 * .5, rough(out_(w + INCH18 * .5), .02)) for w in WS[:5:2]]
    ail = [out_(AIL[0]), in_(AIL[1]), off(HINGE_L, .012)]
    def skin_(x0, x1, s0, s1, which, h=0., hole=(), extra=(), gid=g, gap=.009, kind=PLAIN, tone=None): plate(m, P, [out_(x0), in_(x1)] + ([aft(s0)] if s0 is not None else []) + ([fwd(s1)] if s1 is not None else []) + list(extra), wing_coat, gid, kind, h, gap=gap, hole=list(hole), split=[f for w, f in lines if x0 < w < x1 and (which is not low_ or w in WS)], near=which, tone=tone)
    T = 4.86                                         # 翼尖段的接縫
    # 前緣一條、上面三排、下面三排；射擊艙門、彈藥艙門、副翼與襟翼另外裁
    for x0, x1, h in ((ROOT, 1.31, .002), (1.31, 1.90, .0), (1.90, 2.45, .004), (2.45, 3.45, .0), (3.45, T, .003), (T, 5.7, .001)): skin_(x0, x1, None, -.21 if x1 < 5 else None, None, h, gap=.007)
    for x0, x1, s0, s1, h in ((ROOT, 1.31, -.21, .55, .0), (ROOT, 1.31, .55, None, .004), (1.31, 1.90, -.21, .55, .004), (1.31, 1.90, .55, None, .0), (1.90, 2.45, -.21, .10, .0), (1.90, 2.45, .10, .66, .009), (1.90, 2.45, .66, None, .002), (2.45, 3.02, -.21, .10, .003), (2.45, 3.02, .10, .66, .007), (2.45, 3.02, .66, None, .0), (3.02, 3.75, -.21, .42, .0), (3.02, 3.75, .42, None, .003), (3.75, T, -.21, .36, .003), (3.75, T, .36, None, .0)): skin_(x0, x1, s0, s1, top_, h, [ail] if x1 > AIL[0] else [])
    flap = [neg(off(FLAP_L, .006))]
    for x0, x1, s0, s1, h, e in ((ROOT, 1.31, -.21, .45, .0, 1), (ROOT, 1.31, .45, None, .003, 1), (1.31, 1.95, -.21, .45, .003, 1), (1.31, 1.95, .45, None, .0, 1), (1.95, 2.45, -.21, .62, .006, 1), (1.95, 2.45, .62, None, .002, 1), (2.45, 3.355, -.21, .40, .0, 1), (2.45, 3.355, .40, None, .003, 1), (3.355, 4.10, -.21, None, .002, 0), (4.10, T, -.21, None, .0, 0)): skin_(x0, x1, s0, s1, low_, h, [] if e else [ail], flap if e else [])
    for x0, x1 in ((ROOT, 1.95), (1.95, 3.355)): skin_(x0, x1, None, None, low_, .002, [], [off(FLAP_L, -.012)], gf, .010); skin_(x0, x1, 1.0, None, top_, .005, [], [off(FLAP_L, -.012)], gf, .010)          # 襟翼
    skin_(*AIL, None, None, None, .004, [], [off(HINGE_L, -.014)], ga, .014)                                           # 副翼
    up, dn = (0, 1, 0), (0, -1, 0)
    for x in (3.55, 4.40, 5.15): s = .975 - (x - 3.37) * .0804; lug(m, sk, (sd * x, 0, s), (.10, .045, .014), STEEL_L, ga, n=up); lug(m, sk, (sd * x, 0, s + .01), (.13, .025, .032), STEEL_L, ga, n=dn)
    for x in (.95, 1.95, 2.95): s = 1.265 - (x - .6) * .102; lug(m, sk, (sd * x, 0, s), (.15, .035, .034), ALU_D, gf, n=dn)
    if sd > 0: plate(m, P, [out_(3.56), in_(4.42), lambda x, y, s: s - table(PLAN, abs(x))[1] + .10], lambda x, y, s, n: mul(ALU, .82), ga, h=.010, gap=0., tone=1., near=top_); lug(m, sk, (3.98, 0, 1.04), (.10, .02, .022), STEEL_L, ga, n=up)                     # 左副翼的配平片
    # 上面：槍艙門的卡榫、彈藥門把手、油箱加油口、檢修圓蓋
    for x in (1.95, 2.18, 2.40):
        for s in (.14, .62): dot(m, sk, (sd * x, 0, s), STEEL_L, g, .013, n=up, base=.010)
    for x in (2.55, 2.92): dot(m, sk, (sd * x, 0, .38), STEEL_L, g, .014, n=up, base=.008)
    cover(m, sk, (sd * 1.02, 0, .30), (.06, .06), ALU_L, g, sides=8, n=up, up=.017); dot(m, sk, (sd * 1.02, 0, .30), RED, g, r=.022, n=up, base=.017)
    for x, s, a_, b_ in ((1.62, .30, .10, .07), (3.38, .12, .09, .11), (4.20, .05, .07, .07), (4.45, .60, .06, .10), (5.05, .10, .06, .06)): cover(m, sk, (sd * x, 0, s), (a_, b_), wing_coat, g, n=up, tone=rnd.choice((.88, 1.12)), sides=8 if a_ == b_ else 4)
    bump(m, sk, (sd * 2.18, 0, .12), (sd * 2.18, 0, .60), ((0, .03, .0), (.3, .14, .016), (.7, .14, .016), (1, .03, .0)), wing_coat, g, n=up)
    # 下面：主起落架艙門（收起來關著）、拋殼口、拋鏈口、檢修蓋
    plate(m, P, [out_(.66), in_(1.72), lambda x, y, s: s + .36 - (abs(x) - .6) * .07, lambda x, y, s: .05 - s - (abs(x) - .6) * .09], wing_coat, g, h=.012, gap=.0, near=low_, rims=True, tone=1.06, split=[f for w, f in lines if w in WS[1:3]])
    for x in (.80, 1.20, 1.60): lug(m, sk, (sd * x, 0, -.345 + (x - .6) * .07), (.030, .10, .020), STEEL_L, g, n=dn, up=.004)
    for x in GUNS: cover(m, sk, (sd * x, 0, .24), (.085, .028), SOOT, g, n=dn, tone=1.); cover(m, sk, (sd * (x + .085), 0, .30), (.05, .022), SOOT, g, n=dn, tone=1.)
    for x, s, a_, b_ in ((2.72, .05, .12, .10), (1.62, .72, .09, .09), (3.0, .62, .08, .08), (3.72, .20, .10, .07), (4.48, .18, .07, .07), (5.08, .10, .06, .06)): cover(m, sk, (sd * x, 0, s), (a_, b_), wing_coat, g, n=dn, sides=8 if a_ == b_ else 4)
    bump(m, sk, (sd * 2.33, 0, -.20), (sd * 2.33, 0, .42), ((0, .010, .0), (.15, .034, .045), (.75, .034, .045), (1, .008, .0)), ALU_D, g, n=dn)                                                # 掛架（沒掛副油箱）
    # 兩挺 .50 機槍：前緣的圓套、空心的槍口
    m.fix = g; n_ = 7
    for i, x in enumerate(GUNS):
        le_ = table(PLAN, x)[0]; y = wing_ring(x, 1)[0][1] + .006; c_ = lambda z, r: [(sd * x + r * math.cos((j + .5) / n_ * math.tau), y + r * math.sin((j + .5) / n_ * math.tau), z) for j in range(n_)]
        shape(m, [c_(-le_ - .09, .056), c_(-le_ + .008, .050), c_(-le_ + .016, .042), c_(-le_ - .03, .038), c_(-le_ - .03, .024), c_(-le_ + .055, .023), c_(-le_ + .055, .014), c_(-le_ - .10, .012)], lambda k, *_: (ALU_D, STEEL_L, SOOT, SOOT, STEEL, STEEL_L, SOOT, SOOT)[max(0, min(k, 7))], gi, hide=(-1,))
    # 左翼前緣的降落燈；翼尖航行燈；右翼下的皮托管
    if sd > 0:
        le_ = table(PLAN, 3.72)[0]; plate(m, P, [out_(3.60), in_(3.84), fwd(le_ + .11)], GLASS_L, gi, h=.008, gap=0., tone=1.); plate(m, P, [out_(3.655), in_(3.785), fwd(le_ + .075)], rgb(0xd6d2b4), gi, h=.012, gap=0., tone=1.)
    y = wing_ring(5.45, 1)[0][1]; bump(m, sk, (sd * 5.47, y, -.18), (sd * 5.55, y, -.08), ((0, .012, .006), (.5, .03, .03), (1, .012, .006)), rgb(0xb0463a) if sd > 0 else rgb(0x4f8a72), g, n=(sd * .5, 0, .86))
    if sd < 0: y = low_at(4.55, .0); m.fix = g; shape(m, [[(-4.55 + a * .012, yy, -(.0 + b * .035 + k)) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))] for yy, k in ((y + .02, 0), (y - .15, -.03))], ALU_D, g); can(m, (-4.55, y - .15, -.10), (-4.55, y - .15, .22), .014, ALU_D, PLAIN, 6); can(m, (-4.55, y - .15, .22), (-4.55, y - .15, .29), .009, BRASS, PLAIN, 5)
    # 刮痕、條紋剝落；左翼後緣兩道黑色的瞄準記號（飛行員從側窗對準它們，就知道斜拍相機對著哪裡）
    for x, s, a_, b_ in ((.80, .40, .07, .022), (1.10, .95, .06, .02), (1.55, .05, .025, .05), (2.0, .68, .06, .014), (2.62, .69, .03, .035), (2.30, 1.25, .025, .04), (1.2, 1.45, .035, .03)): chip(m, sk, (sd * x, 0, s), (a_, b_), rnd.choice((ALU, ALU_L, ALU_D)), g, n=up, up=.014)
    for x in (.9, 1.7, 2.6): chip(m, sk, (sd * x, wing_ring(x, 1)[0][1] + .02, table(PLAN, x)[0] + .03), (.02, rnd.uniform(.05, .10)), ALU, g, n=(0, .5, .86), up=.009)
    if sd > 0:
        for x in (3.08, 3.22): plate(m, P, [out_(x), in_(x + .035), aft(1.06), fwd(1.36)], BLACK, gf, h=.009, gap=0., near=top_, tone=1.)
    return m

# ---------- 尾段 ----------
def tail_depth(p): d = table(TPLAN, min(abs(p.x), 2.008))[1] + p.z; return .022 if d < .01 else min(.010, .3 * d)
def tail():
    m = Ship('mustang_tail'); g, gfin, grud, gs, ge, gi = 14, 28, 19, 25, 45, 57; F = FUSE.polys; J = JOINT + .0005
    a = shrunk(J); shape(m, [inset(a, .84, .84, 0, .16), inset(a, .88, .90, 0, 0), a, shrunk(4.53), shrunk(5.10), shrunk(5.80)], lambda k, *_: ZINC if k < 1 else BARE if k == 1 else GAP, g, inner=(-1, 0, 1), crease=.8)
    m.fix = gi
    for x, y in ((-.15, .30), (.15, .30), (-.15, -.34), (.15, -.34)): block(m, (.045, .045, .10), (x, y, -J - .06), SPAR, STL)
    block(m, (.36, .03, .03), (0, -.02, -J - .10), SPAR, PLAIN); [block(m, (.03, .50, .03), (x, .0, -J - .13), SPAR, PLAIN) for x in (-.11, .11)]; can(m, (0, .02, -J - .12), (0, .02, -J - .08), .05, ALLOY, PLAIN, 7)
    for x in (-.06, .06): rod(m, (x, .18, -J - .16), (x * 1.2, .12, -J + .02), .008, STEEL_L, ends=(False, True))
    lb = over(JOINT, -.10, 5.8, .02)
    for sd in (-1, 1):
        for s0, s1, h in ((JOINT, 4.30, .003), (4.30, 4.95, .0), (4.95, 5.815, .003)): plate(m, F, [aft(s0), fwd(s1), lb, below(.32)], coat, g, PLAIN, h, split=brush(s0, s1), side=sd); plate(m, F, [aft(s0), fwd(s1), neg(lb), keel(.045)], coat, g, PLAIN, .003 - h, split=brush(s0, s1), side=sd)
        cover(m, FUSE, (sd * .2, .0, 4.68), (.10, .055), coat, g, tone=.9); cover(m, FUSE, (sd * .2, -.12, 5.18), (.07, .07), coat, g, sides=8)
        lug(m, FUSE, (sd * .1, .24, 5.55), (.40, .035, .016), ALU_L, g)
        for s in (4.02, 4.76): lug(m, FUSE, (sd * .07, -.6, s), (.06, .03, .014), STEEL_L, g, n=(sd * .3, -1, 0))
    for s0, s1, h in ((JOINT, 4.30, .0), (4.30, 5.0, .003)): plate(m, F, [aft(s0), fwd(s1), above(.32)], coat, g, PLAIN, h, split=brush(s0, s1))
    for s0, s1 in ((JOINT, 3.985), (4.80, 5.815)): plate(m, F, [aft(s0), fwd(s1), neg(keel(.045))], coat, g, PLAIN, .0, split=brush(s0, s1))
    for sd in (-1, 1): plate(m, F, [aft(3.985), fwd(4.80), neg(keel(.045)), lambda x, y, s, sd=sd: x * sd], coat, g, PLAIN, .006, split=brush(3.985, 4.80), tone=1.05 if sd > 0 else .95)              # 尾輪收起來，兩片艙門關著
    # 垂直安定面與前面的弧形接片
    rows = []
    for y, le, t in ((.28, 4.50, .030), (.41, 4.62, .042), (.47, 4.815, .060), (.57, 4.935, .064), (.90, 5.105, .060), (1.25, 5.287, .050), (1.54, 5.437, .040), (1.64, 5.515, .030), (1.695, 5.62, .014)):
        c = RUD - .012 - le; h = [(t * .55, y, -(le + c * .12)), (t, y, -(le + c * .48)), (t * .86, y, -(le + c))]; rows.append([(0, y, -le)] + h + [(-x, y, z) for x, y, z in reversed(h)])
    fin = Skin(rows, .011, (True, True)); m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gfin, True, False) for q in fin.polys])
    side_ = [q for q in fin.polys if abs(q[0][1].z) < .95]; lead = over(4.95, .40, 5.56, 1.55); horn = [aft(5.69), above(1.385), below(1.55)]; tip = above(1.55)
    for sd in (-1, 1):
        for y0, y1, h in ((.25, .62, .003), (.62, 1.02, .0), (1.02, 1.55, .003)): plate(m, side_, [neg(lead), above(y0), below(y1)], ALU, gfin, PLAIN, h, hole=[horn], side=sd)
        plate(m, side_, [lead, below(.90)], ALU, gfin, PLAIN, .0, side=sd, sink=.5); plate(m, side_, [lead, above(.90), below(1.55)], ALU, gfin, PLAIN, .003, side=sd, sink=.5)
        plate(m, side_, horn, SILVER, grud, PLAIN, .001, side=sd, sink=.5)
        for y in (.50, .95, 1.33): lug(m, fin, (sd * .07, y, RUD - .03), (.07, .045, .012), STEEL_L, gfin, n=(sd, 0, 0))
        cover(m, fin, (sd * .07, .78, 5.42), (.05, .05), ALU, gfin, sides=8, n=(sd, 0, 0)); chip(m, fin, (sd * .07, 1.15, 5.60), (.06, .02), ALU_L, gfin, n=(sd, 0, 0), up=.007)
    plate(m, fin.polys, [tip], ALU, gfin, PLAIN, .002, sink=.5)
    # 方向舵：布面，一根一根肋條；後緣的配平片、尾燈
    rows = []
    for y, te, t in ((-.205, 5.90, .016), (-.155, 6.05, .030), (-.05, 6.30, .040), (.10, 6.415, .047), (.233, 6.440, .050), (.50, 6.395, .053), (.90, 6.300, .050), (1.25, 6.215, .042), (1.49, 6.155, .034), (1.61, 6.095, .026), (1.69, 5.98, .013)):
        c = te - RUD - .014; rows.append([(t, y, -(RUD + .014)), (t * .6, y, -(RUD + .014 + c * .5)), (0, y, -te), (-t * .6, y, -(RUD + .014 + c * .5)), (-t, y, -(RUD + .014))])
    TE = [(r[2][1], -r[2][2]) for r in rows]; rud = Skin(rows, lambda p: .03 if abs(p.x) < 1e-4 else min(.012, .6 * abs(p.x)), (True, True)); m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, grud, True, False) for q in rud.polys])
    tab = [above(.80), below(1.37), lambda x, y, s: s - table(TE, y)[0] + .115]; plate(m, rud.polys, [], SILVER, grud, hole=[tab], gap=.005, tone=1., sink=.3); plate(m, rud.polys, tab, ALU_D, grud, h=.003, gap=.005, sink=.3)
    for y in (-.05, .18, .40, .62, .86, 1.10, 1.44): plate(m, rud.polys, [above(y - .016), below(y + .016), aft(RUD + .04), fwd(table(TE, y)[0] - (.13 if .75 < y < 1.4 else .05))], mul(SILVER, 1.10), grud, PLAIN, .006, gap=0., tone=1., near=lambda q: abs(q[0][1].x) > .7)
    shape(m, [[(sx * t * .55, y, -s) for sx, s in ((1, RUD - .03), (1, RUD + .03), (-1, RUD + .03), (-1, RUD - .03))] for y, t in ((-.17, .03), (.4, .055), (1.5, .034))], GAP, grud, flat=True)
    lug(m, rud, (.05, 1.0, 6.14), (.10, .02, .022), STEEL_L, grud, n=(1, 0, 0)); m.fix = grud; can(m, (0, .72, -6.33), (0, .72, -6.37), .020, STEEL_L, PLAIN, 6); ball(m, (0, .72, -6.372), .018, rgb(0xc9c3a8))
    # 水平尾翼與升降舵（也是布面）
    for sd in (-1, 1):
        rows = []
        for x in (.06, .25, .80, 1.35, 1.75, 1.92, 2.0):
            le, te = table(TPLAN, x); c = te - le; t = .055 * c * (1 - .3 * x / 2); h = max(min(HINGE, le + c * .85), le + c * .4); q = [(.12, .62), (.45, 1.)]
            rows.append([(sd * x, TAIL_Y, -le)] + [(sd * x, TAIL_Y + t * b, -(le + (h - le) * a)) for a, b in q] + [(sd * x, TAIL_Y + t * .66, -h), (sd * x, TAIL_Y, -te), (sd * x, TAIL_Y - t * .66, -h)] + [(sd * x, TAIL_Y - t * b, -(le + (h - le) * a)) for a, b in reversed(q)])
        sk = Skin(rows, tail_depth, (True, True)); P = sk.polys; m.put([([c[0] - c[2] * c[3] for c in q], None, [GAP] * len(q), PLAIN, gs, True, False) for q in soup([rows[0], rows[2], rows[4], rows[5], rows[6]], tail_depth, (True, True))[0]])
        col = lambda x, y, s, n: ALU if n.y > 0 else ALU_D; fab = lambda x, y, s, n: SILVER if n.y > 0 else mul(SILVER, .85); up = lambda q: sum(c[1].y for c in q) > 0; dn = lambda q: sum(c[1].y for c in q) <= 0
        bal = [out_(1.58), aft(HINGE - .10)]; st = [fwd(HINGE - .012)]; edge = behind(.06, 4.68, 1.9, 4.98); tab = [out_(.42), in_(1.20), lambda x, y, s: s - table(TPLAN, min(abs(x), 2.))[1] + .10]; mv = [fwd(HINGE + .012), in_(1.57)]; mv2 = [fwd(HINGE - .088)]
        plate(m, P, st + [neg(edge), in_(1.90)], col, gs, PLAIN, .003, gap=.007)
        for x0, x1, h in ((.06, .70, .0), (.70, 1.30, .003), (1.30, 1.90, .0)):
            for w in (up, dn): plate(m, P, st + [edge, out_(x0), in_(x1)], col, gs, PLAIN, h, near=w, hole=[bal] if x1 > 1.5 else [])
        plate(m, P, st + [out_(1.90)], col, gs, PLAIN, .002, gap=.006, hole=[bal])
        plate(m, P, [out_(.10), in_(1.57)], fab, ge, PLAIN, .002, hole=[mv, tab], gap=.006, sink=.3, tone=1.); plate(m, P, [out_(1.57)], fab, ge, PLAIN, .002, hole=[mv2], gap=.0, sink=.3, tone=1.)
        for x in (.27, .55, .83, 1.11, 1.39, 1.72): plate(m, P, [out_(x - .017), in_(x + .017), aft(HINGE + .03), fwd(table(TPLAN, x)[1] - (.12 if .4 < x < 1.25 else .06))], lambda x, y, s, n: mul(fab(x, y, s, n), 1.10), ge, PLAIN, .008, gap=0., tone=1.)
        plate(m, P, tab, lambda x, y, s, n: mul(col(x, y, s, n), .9), ge, PLAIN, .004, gap=.004, sink=.3)
        lug(m, sk, (sd * .80, 0, 5.60), (.11, .02, .022), STEEL_L, ge, n=(0, 1, 0))
        for x in (.35, 1.05, 1.70): lug(m, sk, (sd * x, 0, HINGE), (.07, .05, .012), STEEL_L, gs, n=(0, 1, 0))
        for x in (.45, 1.1): chip(m, sk, (sd * x, 0, table(TPLAN, x)[0] + .06), (.02, rnd.uniform(.04, .08)), ALU_L, gs, n=(0, 1, 0), up=.008)
    return m

# ---------- 螺旋槳 ----------
def prop():
    """漢彌爾頓標準四葉槳，直徑 3.40 公尺、槳根有整流套；從機頭看逆時針轉（繞 +z 正轉）。槳尖四吋黃漆"""
    m = Ship('mustang_prop'); g = 9; n = 12
    def disc(z, r): return [(r * math.cos((i + .5) / n * math.tau), r * math.sin((i + .5) / n * math.tau), z) for i in range(n)]
    shape(m, [disc(-.12, .070), disc(-.150, .085), disc(-.168, .15), disc(-.155, .17), disc(-.155, .33), disc(-.168, .345), disc(-.168, .358), disc(-.105, .356)], lambda k, *_: (SOOT, SOOT, STEEL_L, STEEL, ALLOY, ALLOY, BARE)[max(k, 0)] if k < 7 and k != 6 else mul(NOSE, 1.2), g, tone=1.)                # 背板：中間是套住發動機輸出軸的孔; shape(m, [disc(-.10, .340), disc(-.095, .340)], GAP, g, hide=(-1, 1))
    shape(m, [disc(-.092, .353), disc(.05, .325), disc(.16, .292)], lambda k, x, y, s, nn: mul(NOSE, 1.0 if int((math.atan2(y, x) + math.pi) / math.tau * 14) % 7 < 3 else 1.14), g, hide=(-1, 2)); shape(m, [disc(.155, .280), disc(.171, .280)], GAP, g, hide=(-1, 1))
    shape(m, [disc(.165, .290), disc(.25, .255), disc(.35, .185), disc(.44, .100), disc(.50, .012)], lambda k, *_: mul(NOSE, 1.08 if k < 2 else 1.22), g, hide=(-1,))
    sk = Skin([disc(-.092, .353), disc(.05, .325), disc(.16, .292), disc(.25, .255), disc(.35, .185), disc(.44, .100)], .01)
    for a, z, q, c in ((.7, .30, (.03, .02), ALU), (2.6, .20, (.02, .045), ALU), (4.0, .02, (.04, .02), ALU_L), (5.4, .38, (.03, .025), ALU)): chip(m, sk, (.3 * math.cos(a), .3 * math.sin(a), -z), q, c, g, up=.005)
    for i in range(6): a = i / 6 * math.tau; nut(m, (.125 * math.cos(a), .125 * math.sin(a), -.164), (0, 0, -1), r=.014)
    for i in range(8): a = (i + .25) / 8 * math.tau; dot(m, sk, (.35 * math.cos(a), .35 * math.sin(a), .05), STEEL_L, g, .012, .010)
    for k in range(4):
        cs, sn = ((1, 0), (0, 1), (-1, 0), (0, -1))[k]; turn = lambda p: (p[0] * cs - p[1] * sn, p[0] * sn + p[1] * cs, p[2]); gb = 66 + k * 5
        tube_ = lambda r, y, e=6: [turn((r * math.cos((i + .5) / e * math.tau), y, r * math.sin((i + .5) / e * math.tau) + .0)) for i in range(e)]
        shape(m, [tube_(.115, .23), tube_(.110, .345), tube_(.092, .35)], lambda j, *_: SOOT if j < 1 else mul(NOSE, 1.3), gb, hide=(-1,))
        rows = []
        for r, c, t, deg in ((.33, .185, .100, 62), (.44, .235, .075, 57), (.66, .262, .052, 48), (.68, .250, .040, 47), (1.02, .275, .028, 37), (1.36, .258, .018, 30), (1.598, .200, .011, 26), (1.67, .135, .008, 25), (1.70, .05, .005, 25)):
            a = math.radians(deg); ux, uz = math.cos(a), math.sin(a); f = lambda e, h: turn((-ux * c * e + uz * h * t, r, uz * c * e + ux * h * t))
            rows.append([f(.45, 0), f(.26, .5), f(-.12, .42), f(-.55, 0), f(-.12, -.34), f(.26, -.42)])
        def paint(j, x, y, s, nn): return YELLOW if math.hypot(x, y) > 1.598 else mul(BLACK, 1.35 if j < 2 else STEEL_L[0] if j == 2 else (1.0, 1.1, 1.2, 1.25)[min(max(j - 3, 0), 3)])
        shape(m, rows, paint, gb, crease=.4, hide=(-1,))
        for i in (0, 1): a, b = rows[4 + i][0], rows[5 + i][0]; rod(m, a, b, .007, BARE, PLAIN, 3)
    return m

if __name__ == '__main__':
    models = [engine(), hull_mid(), glass(), wing('mustang_wingL', 1), wing('mustang_wingR', -1), tail(), prop()]
    for m in models:
        if m.name not in ('mustang_prop', 'mustang_glass'): S.WHOLE.extend(m.parts)
    export(models, 'allies')
