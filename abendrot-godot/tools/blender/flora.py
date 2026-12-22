# 植被模型（Blender 腳本）：橡樹、蘋果樹、白楊、灌木、樹籬段。取代舊版用二十面體球拼的積木樹。
# 用法：blender --background --python abendrot-godot/tools/blender/flora.py
# 產生：abendrot-godot/data/flora/flora.bin ＋ flora.json（不進倉庫），再跑 tools/import_flora.gd 轉成 assets/flora/*.res
# 樹籬段：hedge_a/b/c/oak 長 10 公尺，hedge_s_a/b/c 長 3 公尺。
# 座標：這裡用 Blender 的 z 向上建模，匯出時轉成 Godot 的 y 向上（x, z, -y）。樹籬段沿 Blender 的 -y（Godot 的 +z）方向，長 10 公尺，中心在原點。
# 共用的建模工具在 kit.py。
# 造型原則（docs/ART_STYLE.md）：先顧大輪廓；葉團用不規則的團塊加平滑法線（光影分階才會成片），每團一個零件編號（團與團之間才有內部線）。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

LEAF = [rgb(c) for c in (0x55693a, 0x4a5d33, 0x627340, 0x4f6236)]   # 舊版 LEAF
HEDGE = [rgb(c) for c in (0x4d5f34, 0x56683a, 0x44552f, 0x5f6e3e)]  # 舊版 HG
BARK = rgb(0x5d4a36); BARK_D = rgb(0x4a3a2a)
EARTH = [rgb(c) for c in (0x6b6046, 0x625a40, 0x74684a)]

def oak(name, seed, q=1.0):
    rnd = random.Random(seed); m = Model(name)
    lean = V(((rnd.random() - .5) * .5, (rnd.random() - .5) * .5, 0))
    h = 4.0 * q
    tube(m, [(0, 0, -.15), (0, 0, .5), lean * .3 + V((0, 0, h * .5)), lean * .7 + V((0, 0, h * .85)), lean + V((0, 0, h * 1.15))], [.5 * q, .34 * q, .29 * q, .22 * q, .12 * q], BARK, n=7)
    crown = lean + V((0, 0, h * 1.32))
    n = 7
    for i in range(n):                      # 外圈的枝與葉團
        a = i / n * math.tau + rnd.random() * .5; rr = (1.9 + rnd.random() * .7) * q; z = (rnd.random() - .35) * 1.5 * q
        c = crown + V((math.cos(a) * rr, math.sin(a) * rr, z))
        if i % 2 == 0:
            s = lean * .7 + V((0, 0, h * .8)); tube(m, [s, (s + c) * .5 + V((0, 0, .25)), c], [.14 * q, .1 * q, .05 * q], BARK_D, n=5, cap=False)
        clump(m, c, (1.5 + rnd.random() * .5) * q, LEAF, rnd, sub=2 if i < 2 else 1, sc=(1, 1, .78))   # 只有兩團用細的，其餘 80 面（遠看輪廓一樣，面數少一半以上）
    clump(m, crown + V((0, 0, .9 * q)), 2.1 * q, LEAF, rnd, sub=2, sc=(1.05, 1.05, .8))      # 樹頂
    clump(m, crown + V((rnd.random() - .5, rnd.random() - .5, -.6 * q)), 1.7 * q, LEAF[1:2] + LEAF[3:], rnd, sub=1, sc=(1.2, 1.2, .6))   # 樹冠內側的暗部
    return m

def apple(name, seed):
    rnd = random.Random(seed); m = Model(name)
    tube(m, [(0, 0, -.1), (.05, 0, .7), (.15, .05, 1.5)], [.2, .15, .12], BARK, n=6)
    for i in range(3):
        a = i * 2.1 + rnd.random(); e = V((math.cos(a) * 1.0, math.sin(a) * 1.0, 2.2))
        tube(m, [(.15, .05, 1.4), e], [.09, .04], BARK_D, n=4, cap=False)
    for i in range(5):
        a = i * 1.26 + rnd.random() * .4; rr = .95 + rnd.random() * .3
        clump(m, (math.cos(a) * rr, math.sin(a) * rr, 2.35 + rnd.random() * .4), 1.0 + rnd.random() * .25, LEAF, rnd, sub=1, sc=(1, 1, .75), lump=.3)
    clump(m, (0, 0, 2.9), 1.15, LEAF, rnd, sub=2, sc=(1.1, 1.1, .7))
    return m

def poplar(name, seed):
    rnd = random.Random(seed); m = Model(name); q = .92 + rnd.random() * .25
    tube(m, [(0, 0, -.15), (0, 0, 1.2), (.05, 0, 4 * q), (.08, 0, 8.6 * q)], [.3, .2, .15, .05], BARK, n=6)
    for i in range(6):                      # 柱狀樹冠：往上收窄、每團拉長
        t = i / 5; z = (2.6 + t * 7.2) * q; r = (1.25 - t * .6) * q
        clump(m, ((rnd.random() - .5) * .35, (rnd.random() - .5) * .35, z), r, LEAF, rnd, sub=2 if i < 4 else 1, sc=(1, 1, 1.55), lump=.22)
    return m

def bush(name, seed):
    rnd = random.Random(seed); m = Model(name)
    for i in range(3):
        a = i * 2.1 + rnd.random(); rr = .45 + rnd.random() * .3
        clump(m, (math.cos(a) * rr, math.sin(a) * rr, .6 + rnd.random() * .3), .75 + rnd.random() * .3, HEDGE, rnd, sub=1, sc=(1, 1, .8), lump=.32)
    return m

def hedge(name, seed, with_oak=False, gap=False, L=10.0):
    """樹籬段：土堤（底寬 2.9、頂寬 1.5、高約 1.5）上長一整排灌木，連灌木總高約 4.6～5 公尺。
    地圖上的樹籬段有 10 公尺的長段，也有 2～3 公尺的短段（轉角、缺口旁），所以長短各做一組，匯入時只微調長度。"""
    rnd = random.Random(seed); m = Model(name); off = rnd.random() * 40
    rings = max(3, round(L / 1.25) + 1); vs = []; cols = []; fs = []
    prof = [(-1.45, -.3), (-1.2, .55), (-.7, 1.35), (0, 1.55), (.7, 1.35), (1.2, .55), (1.45, -.3)]   # 土堤斷面（x, z）
    for k in range(rings):
        y = -L / 2 - .06 + (L + .12) * k / (rings - 1)
        for j, (px, pz) in enumerate(prof):
            w = noise.noise(V((px * .7, y * .35 + off, pz))) * .22
            vs.append(V((px * (1 + w * .6), y, pz + (w if pz > 0 else 0))))
            top = 2 <= j <= 4
            cols.append(mul(TURF, .9 + .2 * (k % 2)) if top else EARTH[(k + j) % 3])
    np_ = len(prof)
    for k in range(rings - 1):
        for j in range(np_ - 1):
            a = k * np_ + j; fs += [[a, a + 1, a + np_], [a + 1, a + np_ + 1, a + np_]]      # 頂點順序要讓法線朝外
    for k in (0, rings - 1):                 # 兩端封口
        c = len(vs); vs.append(V((0, vs[k * np_].y, .5))); cols.append(EARTH[0])
        for j in range(np_ - 1):
            fs.append([k * np_ + j, k * np_ + j + 1, c] if k else [k * np_ + j + 1, k * np_ + j, c])
        fs.append([k * np_ + np_ - 1, k * np_, c] if k else [k * np_, k * np_ + np_ - 1, c])       # 端面最下面那一塊也要補，不然端面有缺口
    m.add(vs, fs, cols, 5, smooth=False)
    n = max(2, round(L / 1.25))
    for i in range(n):                       # 灌木：下層一排寬的、上層一排高低不齊的
        y = -L / 2 + (i + .5) * L / n + (rnd.random() - .5) * .4
        if gap and i in (3, 4):
            clump(m, ((rnd.random() - .5) * .4, -y, 2.0), .85, HEDGE, rnd, sub=1, sc=(1.1, 1.3, .8), lump=.3); continue
        tube(m, [((rnd.random() - .5) * .5, -y, 1.3), ((rnd.random() - .5) * .6, -y + (rnd.random() - .5) * .5, 2.6)], [.09, .05], BARK_D, n=4, cap=False)
        clump(m, ((rnd.random() - .5) * .5, -y, 2.45 + rnd.random() * .3), 1.15 + rnd.random() * .3, HEDGE, rnd, sub=1, sc=(1.05, 1.25, .9), lump=.3)
        clump(m, ((rnd.random() - .5) * .8, -y + (rnd.random() - .5) * .7, 3.5 + rnd.random() * .7), .85 + rnd.random() * .35, HEDGE, rnd, sub=1, sc=(1, 1.15, 1), lump=.34)
    if with_oak:
        y = (rnd.random() - .5) * L * .4; q = .95 + rnd.random() * .25; c = V((0, -y, 0))
        tube(m, [c + V((0, 0, 1.2)), c + V((.1, 0, 3.4 * q)), c + V((.2, .1, 5.2 * q))], [.34 * q, .26 * q, .14 * q], BARK, n=6)
        for i in range(5):
            a = i * 1.3 + rnd.random(); rr = 1.4 * q
            clump(m, c + V((math.cos(a) * rr, math.sin(a) * rr, (5.6 + rnd.random() * 1.2) * q)), (1.35 + rnd.random() * .4) * q, LEAF, rnd, sub=2 if i < 2 else 1, sc=(1, 1, .8))
        clump(m, c + V((.2, 0, 6.9 * q)), 1.7 * q, LEAF, rnd, sub=2, sc=(1, 1, .8))
    return m

def grove(name, seed):
    """森林用的樹叢：四棵樹做成一個模型、葉團用粗的（森林有上千叢，每叢都用細模手機吃不消）。佔地約 9 公尺見方。"""
    rnd = random.Random(seed); m = Model(name)
    for k in range(4):
        cx, cy = (rnd.random() - .5) * 8.4, (rnd.random() - .5) * 8.4; q = .85 + rnd.random() * .4; h = 4.2 * q
        tube(m, [(cx, cy, -.2), (cx + .1, cy, h * .6), (cx + .2, cy + .1, h * 1.15)], [.34 * q, .26 * q, .13 * q], BARK, n=5)
        top = V((cx + .2, cy + .1, h * 1.3))
        for i in range(3):
            a = i * 2.1 + rnd.random(); clump(m, top + V((math.cos(a) * 1.5 * q, math.sin(a) * 1.5 * q, (rnd.random() - .4) * q)), (1.7 + rnd.random() * .5) * q, LEAF, rnd, sub=1, sc=(1, 1, .8))
        clump(m, top + V((0, 0, .9 * q)), 2.1 * q, LEAF, rnd, sub=1, sc=(1.05, 1.05, .8))
    return m

MODELS = [oak('oak_a', 11), oak('oak_b', 23, 1.15), oak('oak_c', 37, .88), apple('apple_a', 5), apple('apple_b', 9),
          poplar('poplar_a', 3), poplar('poplar_b', 8), bush('bush_a', 2), bush('bush_b', 6),
          hedge('hedge_a', 1), hedge('hedge_b', 4), hedge('hedge_c', 7, gap=True), hedge('hedge_oak', 12, with_oak=True),
          hedge('hedge_s_a', 21, L=3.0), hedge('hedge_s_b', 25, L=3.0), hedge('hedge_s_c', 29, L=3.0),
          grove('grove_a', 3), grove('grove_b', 14), grove('grove_c', 27)]
export(MODELS, 'flora')
