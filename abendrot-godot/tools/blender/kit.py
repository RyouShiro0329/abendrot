# 建模共用工具（Blender 腳本用）：Model 收集三角形並算法線與環境遮蔽；clump 葉團、tube 管、box 方塊；export 寫出 Godot 轉檔工具讀的格式。
# 座標：這裡用 Blender 的 z 向上建模，匯出時轉成 Godot 的 y 向上（x, z, -y）。
# 資料排法和 tools/mesh_io.gd 相同：頂點數、索引數、位置、法線、資訊（色鍵 15＝用頂點色、零件編號、材質種類、環境遮蔽）、顏色、索引。
import bpy, bmesh, math, random, struct, json, os
import numpy as np
from mathutils import Vector as V, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree

def rgb(h): return ((h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255)
def mul(c, k): return tuple(min(1., x * k) for x in c)
def mix(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

class Model:
    """一個模型：收集三角形（位置、平滑群組、顏色、零件編號、材質種類），最後算法線與環境遮蔽。"""
    def __init__(self, name): self.name = name; self.parts = []; self.gid = 20; self.body = 0; self.bodies = []; self.links = set()
    def new_body(self, link=False):
        """接下來加的零件屬於另一個「物體」（例如油槽、泵房、防爆牆各是一個）。同一個物體的零件可以互相嵌在一起，不同物體之間不能互相穿過（模型檢查會抓）。"""
        self.body += 1
        if link: self.links.add(self.body)
    def add(self, verts, faces, cols, kind, smooth=True):
        self.gid = (self.gid + 37) % 250 + 3
        self.parts.append((verts, faces, cols, kind, self.gid, smooth)); self.bodies.append(self.body)

    def build(self):
        allv = []; allf = []
        for verts, faces, *_ in getattr(self, 'around', self.parts):       # around＝算陰影時旁邊還有哪些零件（一艘船拆成幾區，陰影要照整艘算）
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
                for f in faces: F += [base + f[0], base + f[2], base + f[1]]          # Godot 的正面是順時針：三角形的頂點順序要反過來（法線照原本朝外的方向算）
            else:
                for f, n in zip(faces, fn):
                    n = n.normalized() if n.length > 1e-9 else V((0, 0, 1))
                    for i in (f[0], f[2], f[1]):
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
TURF = rgb(0x6f7f42)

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
    # 兩端一律封口（主人 2026-12-22：物件側面不能露出透明的部分；沒封口的管子從端面看進去是空的）。cap 參數保留只是為了相容舊的呼叫
    top = len(vs); vs.append(V(pts[-1])); cols.append(col)
    for i in range(n): fs.append([(len(pts) - 1) * n + i, (len(pts) - 1) * n + (i + 1) % n, top])
    bot = len(vs); vs.append(V(pts[0])); cols.append(col)
    for i in range(n): fs.append([(i + 1) % n, i, bot])
    m.add(vs, fs, cols, kind)


def box(m, size, at, col, rot=(0, 0, 0), kind=5, taper=1.0):
    """方塊：size（x, y, z）、中心 at、旋轉 rot（弧度）；taper＝頂面縮小的比例。每面不共用頂點（硬邊）。"""
    sx, sy, sz = (v / 2 for v in size); R = Euler(rot).to_matrix(); c = V(at)
    vs = [c + R @ V((x * sx * (taper if z > 0 else 1), y * sy * (taper if z > 0 else 1), z * sz)) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
    fs = [[0, 2, 3], [0, 3, 1], [4, 5, 7], [4, 7, 6], [0, 1, 5], [0, 5, 4], [2, 6, 7], [2, 7, 3], [0, 4, 6], [0, 6, 2], [1, 3, 7], [1, 7, 5]]
    m.add(vs, fs, [col] * 8, kind, smooth=False)

def rod(m, a, b, r, col, kind=5, n=5):
    tube(m, [a, b], [r, r], col, n=n, kind=kind)

def check(m):
    """模型檢查（主人 2026-12-22：物件側面不能露出透明的部分）。每個零件看兩件事：
    一、面有沒有朝外：每個面的法線應該背向零件的中心；朝內的面在遊戲裡會被剔除，看過去就是一個洞，還會看到裡面。
    二、地面以上有沒有破口：只被一個三角形用到的邊就是破口的邊緣。埋在地下的（樹幹底、木樁底）不算。
    回傳問題清單（空的表示沒問題）。"""
    out = []
    for k, (verts, faces, _c, _kind, _gid, _sm) in enumerate(m.parts):
        if not faces: continue
        cen = V((0, 0, 0)); area = 0.0
        for f in faces:
            a_ = ((verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])).length / 2
            cen += (verts[f[0]] + verts[f[1]] + verts[f[2]]) / 3 * a_; area += a_
        if area < 1e-9: continue
        cen /= area
        tree = BVHTree.FromPolygons(verts, faces)
        inward = 0.0
        for f in faces:
            n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])
            if n.length < 1e-9: continue
            a_ = n.length / 2; n.normalize(); o = (verts[f[0]] + verts[f[1]] + verts[f[2]]) / 3 + n * 1e-4; hits = 0
            for _ in range(12):
                h = tree.ray_cast(o, n, 200.0)
                if h[0] is None: break
                hits += 1; o = h[0] + n * 1e-4
            if hits % 2 == 1: inward += a_
        if inward / area > .03: out.append('零件 %d：%d%% 的面朝內（遊戲裡會被剔除，看過去是破洞）' % (k, round(100 * inward / area)))
        key = lambda v: (round(v.x, 3), round(v.y, 3), round(v.z, 3))          # 位置相同的頂點當成同一個（硬邊的零件每面各有自己的頂點）
        edges = {}
        for f in faces:
            for i in range(3):
                e = tuple(sorted((key(verts[f[i]]), key(verts[f[(i + 1) % 3]]))))
                if e[0] != e[1]: edges[e] = edges.get(e, 0) + 1
        gaps = [e for e, c in edges.items() if c == 1 and max(e[0][2], e[1][2]) > .2]
        if gaps: out.append('零件 %d：地面以上有破口（%d 條邊，最高 %.1f 公尺）' % (k, len(gaps), max(max(e[0][2], e[1][2]) for e in gaps)))
    # 三、不同物體有沒有互相穿過（主人 2026-12-22：油槽穿進泵房）：直接看兩個物體的表面有沒有相交（三角形對三角形）。
    #    只看頂點有沒有陷進去是不夠的——方塊的角擦過圓筒時，沒有任何頂點在對方裡面，但看起來就是穿過去了。
    #    只比對用 new_body() 分開的物體；同一個物體裡的零件本來就會互相嵌著（屋頂壓在牆上、樹幹插進葉團）。link=True 的物體是管線這類連接件，不比。
    groups = {}
    for k, part in enumerate(m.parts): groups.setdefault(m.bodies[k], []).append(part)
    ids = [g for g in groups if g not in m.links]
    if len(ids) > 1:
        trees = {}
        for g in ids:
            vs = []; fs = []
            for verts, faces, *_ in groups[g]:
                n0 = len(vs); vs += verts; fs += [[n0 + i for i in f] for f in faces]
            trees[g] = BVHTree.FromPolygons(vs, fs, epsilon=0.0)
        for a_i, ga in enumerate(ids):
            for gb in ids[a_i + 1:]:
                n_ = len(trees[ga].overlap(trees[gb]))
                if n_ > 0: out.append('物體 %d 和物體 %d 互相穿過（%d 處表面相交）' % (ga, gb, n_))
    return out

def export(models, name, trim=None):
    """trim(m)＝匯出前把看不到的面拿掉，回傳要畫的零件（模型檢查仍然看完整的零件）。寫出 data/<name>/<name>.bin 與 .json（不進倉庫），再由 tools/import_flora.gd 轉成 assets/<name>/*.res"""
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'data', name)
    os.makedirs(out, exist_ok=True)
    blob = b''; index = {}; bad = []
    for m in models:
        whole = m.parts; m.parts = trim(m) if trim else whole
        P, N, I, C, F = m.build(); m.parts = whole
        index[m.name] = {'off': len(blob), 'tris': len(F) // 3, 'h': round(max(p[1] for p in P), 2)}
        blob += struct.pack('<II', len(P), len(F)) + np.array(P, '<f4').tobytes() + np.array(N, '<f4').tobytes() + np.array(I, 'u1').tobytes() + np.array(C, '<f4').tobytes() + np.array(F, '<i4').tobytes()
        print(m.name, len(F) // 3, '面', '高', index[m.name]['h'], flush=True)
        for w in check(m): print('  ［模型檢查］', m.name, w, flush=True); bad.append(m.name)
    open(os.path.join(out, name + '.bin'), 'wb').write(blob)
    json.dump(index, open(os.path.join(out, name + '.json'), 'w'))
    print('模型檢查：', '全部通過' if not bad else '有問題的模型 %d 個 %s' % (len(set(bad)), sorted(set(bad))), flush=True)
