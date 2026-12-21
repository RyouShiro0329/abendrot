# 植被模型（Blender 腳本）：橡樹、蘋果樹、白楊、灌木、樹籬段。取代舊版用二十面體球拼的積木樹。
# 用法：blender --background --python abendrot-godot/tools/blender/flora.py
# 產生：abendrot-godot/data/flora/flora.bin ＋ flora.json（不進倉庫），再跑 tools/import_flora.gd 轉成 assets/flora/*.res
# 樹籬段：hedge_a/b/c/oak 長 10 公尺，hedge_s_a/b/c 長 3 公尺。
# 座標：這裡用 Blender 的 z 向上建模，匯出時轉成 Godot 的 y 向上（x, z, -y）。樹籬段沿 Blender 的 -y（Godot 的 +z）方向，長 10 公尺，中心在原點。
# 資料排法和 tools/mesh_io.gd 相同：頂點數、索引數、位置、法線、資訊（色鍵 15＝用頂點色、零件編號、材質種類、環境遮蔽）、顏色、索引。
# 造型原則（docs/ART_STYLE.md）：先顧大輪廓；葉團用不規則的團塊加平滑法線（光影分階才會成片），每團一個零件編號（團與團之間才有內部線）。
import bpy, bmesh, math, random, struct, json, os, sys
import numpy as np
from mathutils import Vector as V, noise
from mathutils.bvhtree import BVHTree

bpy.ops.wm.read_factory_settings(use_empty=True)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'data', 'flora')
os.makedirs(OUT, exist_ok=True)

def rgb(h): return ((h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255)
LEAF = [rgb(c) for c in (0x55693a, 0x4a5d33, 0x627340, 0x4f6236)]   # 舊版 LEAF
HEDGE = [rgb(c) for c in (0x4d5f34, 0x56683a, 0x44552f, 0x5f6e3e)]  # 舊版 HG
BARK = rgb(0x5d4a36); BARK_D = rgb(0x4a3a2a)
EARTH = [rgb(c) for c in (0x6b6046, 0x625a40, 0x74684a)]
TURF = rgb(0x6f7f42)
def mul(c, k): return tuple(min(1., x * k) for x in c)
def mix(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

class Model:
    """一個模型：收集三角形（位置、平滑群組、顏色、零件編號、材質種類），最後算法線與環境遮蔽。"""
    def __init__(self, name): self.name = name; self.parts = []; self.gid = 20
    def add(self, verts, faces, cols, kind, smooth=True):
        self.gid = (self.gid + 37) % 250 + 3
        self.parts.append((verts, faces, cols, kind, self.gid, smooth))

    def build(self):
        allv = []; allf = []
        for verts, faces, *_ in self.parts:
            n0 = len(allv); allv += verts; allf += [[n0 + i for i in f] for f in faces]
        tree = BVHTree.FromPolygons(allv, allf)
        dirs = []
        for i in range(24):
            z = 1 - (i + .5) / 24; r = math.sqrt(1 - z * z); a = i * 2.39996; dirs.append(V((r * math.cos(a), r * math.sin(a), z)))
        tot = sum(d.z + .2 for d in dirs)
        P = []; N = []; I = []; C = []; F = []
        for verts, faces, cols, kind, gid, smooth in self.parts:
            fn = [((verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])) for f in faces]   # 面積加權的面法線
            vn = [V((0, 0, 0)) for _ in verts]
            for f, n in zip(faces, fn):
                for i in f: vn[i] += n
            base = len(P)
            if smooth:
                for v, n, c in zip(verts, vn, cols): self._vert(P, N, I, C, v, n.normalized() if n.length > 1e-9 else V((0, 0, 1)), c, kind, gid, tree, dirs, tot)
                for f in faces: F += [base + i for i in f]
            else:
                for f, n in zip(faces, fn):
                    n = n.normalized() if n.length > 1e-9 else V((0, 0, 1))
                    for i in f:
                        F.append(len(P)); self._vert(P, N, I, C, verts[i], n, cols[i], kind, gid, tree, dirs, tot)
        return P, N, I, C, F

    def _vert(self, P, N, I, C, v, n, c, kind, gid, tree, dirs, tot):
        q = V((0, 0, 1)).rotation_difference(n); hit = 0
        for d in dirs:
            h = tree.ray_cast(v + n * .03, q @ d, 1.6)
            if h[0] is not None: hit += (1 - h[3] / 1.6) ** .7 * (d.z + .2)
        ao = max(0., 1 - hit / tot * 1.1)
        P.append((v.x, v.z, -v.y)); N.append((n.x, n.z, -n.y)); I.append((15, gid, kind, round(ao * 255))); C.append((c[0], c[1], c[2], 1.))

def ico(sub):
    b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=sub, radius=1.0)
    vs = [v.co.copy() for v in b.verts]; fs = [[v.index for v in f.verts] for f in b.faces]; b.free(); return vs, fs

ICO = {1: ico(2), 2: ico(3)}      # 80 面、320 面

def clump(m, c, r, tones, rnd, sub=2, sc=(1, 1, 1), lump=.26, kind=0):
    """一團葉子：球面沿法線用雜訊推出不規則的團塊，底部壓扁；頂面偏亮、底面偏暗，再撒幾塊色斑。"""
    vs0, fs = ICO[sub]; c = V(c); off = V((rnd.random() * 50, rnd.random() * 50, rnd.random() * 50))
    base = tones[rnd.randrange(len(tones))]; alt = tones[rnd.randrange(len(tones))]
    vs = []; cols = []
    for v in vs0:
        d = 1 + lump * (noise.noise(v * 1.7 + off) * 1.0 + noise.noise(v * 3.9 + off) * .45)
        p = V((v.x * sc[0], v.y * sc[1], v.z * sc[2] * (.72 if v.z < 0 else 1.))) * (r * d)
        vs.append(c + p)
        t = noise.noise(v * 2.6 + off * 1.3)
        col = mix(base, alt, .5 + .5 * t)
        col = mul(col, 1.13) if v.z > .35 and t > .05 else col           # 朝上的葉叢亮一點
        col = mul(col, .8) if v.z < -.3 else col                          # 底面暗
        cols.append(col)
    m.add(vs, fs, cols, kind)

def tube(m, pts, radii, col, n=6, kind=5, cap=True):
    """沿折線的錐形管（樹幹、枝條）。"""
    vs = []; fs = []; cols = []
    for k, (p, r) in enumerate(zip(pts, radii)):
        p = V(p); a = V(pts[min(k + 1, len(pts) - 1)]) - V(pts[max(k - 1, 0)]); a.normalize()
        u = a.cross(V((0, 0, 1)) if abs(a.z) < .9 else V((1, 0, 0))); u.normalize(); w = a.cross(u)
        for i in range(n):
            t = i / n * math.tau; vs.append(p + (u * math.cos(t) + w * math.sin(t)) * r); cols.append(mul(col, .9 + .2 * ((i + k) % 2)))
    for k in range(len(pts) - 1):
        for i in range(n):
            a = k * n + i; b = k * n + (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
    if cap:
        top = len(vs); vs.append(V(pts[-1])); cols.append(col)
        for i in range(n): fs.append([(len(pts) - 1) * n + i, (len(pts) - 1) * n + (i + 1) % n, top])
    m.add(vs, fs, cols, kind)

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
            a = k * np_ + j; fs += [[a, a + np_, a + 1], [a + 1, a + np_, a + np_ + 1]]
    for k in (0, rings - 1):                 # 兩端封口
        c = len(vs); vs.append(V((0, vs[k * np_].y, .5))); cols.append(EARTH[0])
        for j in range(np_ - 1):
            fs.append([k * np_ + j, k * np_ + j + 1, c] if k else [k * np_ + j + 1, k * np_ + j, c])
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

MODELS = [oak('oak_a', 11), oak('oak_b', 23, 1.15), oak('oak_c', 37, .88), apple('apple_a', 5), apple('apple_b', 9),
          poplar('poplar_a', 3), poplar('poplar_b', 8), bush('bush_a', 2), bush('bush_b', 6),
          hedge('hedge_a', 1), hedge('hedge_b', 4), hedge('hedge_c', 7, gap=True), hedge('hedge_oak', 12, with_oak=True),
          hedge('hedge_s_a', 21, L=3.0), hedge('hedge_s_b', 25, L=3.0), hedge('hedge_s_c', 29, L=3.0)]
blob = b''; index = {}
for m in MODELS:
    P, N, I, C, F = m.build()
    index[m.name] = {'off': len(blob), 'tris': len(F) // 3, 'h': round(max(p[1] for p in P), 2)}
    blob += struct.pack('<II', len(P), len(F)) + np.array(P, '<f4').tobytes() + np.array(N, '<f4').tobytes() + np.array(I, 'u1').tobytes() + np.array(C, '<f4').tobytes() + np.array(F, '<i4').tobytes()
    print(m.name, len(F) // 3, '面', '高', index[m.name]['h'], flush=True)
open(os.path.join(OUT, 'flora.bin'), 'wb').write(blob)
json.dump(index, open(os.path.join(OUT, 'flora.json'), 'w'))
