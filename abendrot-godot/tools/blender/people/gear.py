# 做裝備的工具：把帶子、口袋、縫線、繩索貼在衣服上，用旋轉體、扁圓塊、頭形外殼拼出帽子和小東西。全部回傳（頂點, 面）。
import math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from body import unit, rot, frame
import cloth

def srgb(h): return np.array([(h >> 16 & 255), (h >> 8 & 255), (h & 255)]) / 255.

# ---- 雜訊 ----
def _h(i): i = (i[..., 0] * 374761393 + i[..., 1] * 668265263 + i[..., 2] * 1274126177) & 0xffffffff; i = ((i ^ (i >> 13)) * 1103515245) & 0xffffffff; return ((i ^ (i >> 16)) & 0xffff) / 65535.
def noise(P):
    P = np.asarray(P, float); i = np.floor(P).astype(np.int64); f = P - i; f = f * f * (3 - 2 * f); s = 0.
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1): s = s + _h(i + np.array([x, y, z])) * (f[..., 0] if x else 1 - f[..., 0]) * (f[..., 1] if y else 1 - f[..., 1]) * (f[..., 2] if z else 1 - f[..., 2])
    return s
def fbm(P, s=1., n=3):
    P = np.asarray(P) * s; return sum(noise(P * 2 ** k + 17.3 * k) * .5 ** k for k in range(n)) / sum(.5 ** k for k in range(n))
def step(a, b, x): t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ---- 可以往上貼東西的表面 ----
class Skin:
    def __init__(self, *meshes):
        V = []; F = []; n = 0
        for v, f in meshes: V += np.asarray(v).tolist(); F += [[i + n for i in q] for q in f]; n = len(V)
        self.tree = BVHTree.FromPolygons(V, F)
    def near(self, p):
        c, n, _i, d = self.tree.find_nearest(Vector(p)); return np.array(c), np.array(n), d
    def out(self, p, lift):
        """p 至少離表面 lift；在裡面就推出來"""
        c, n, _ = self.near(p); h = (p - c).dot(n); return p if h >= lift and np.linalg.norm(p - c) >= lift else c + n * lift
    def ray(self, o, d, far=1.):
        h = self.tree.ray_cast(Vector(o), Vector(d), far); return (np.array(h[0]), np.array(h[1])) if h[0] is not None else None

    def front(self, x, y, z=1.):
        """從正前方（z＝1）或正後方（z＝-1）看過去，碰到的第一個點"""
        h = self.ray((x, y, z), (0, 0, -z), 2); return h[0] if h else self.near((x, y, z * .1))[0]
    def back(self, x, y): return self.front(x, y, -1.)

def curve(pts, ds=.008, closed=False):
    """通過控制點的平滑曲線，每 ds 公尺一點"""
    P = [np.asarray(p, float) for p in pts]; n = len(P); out = []
    for i in range(n if closed else n - 1):
        g = lambda k: P[k % n] if closed else (P[k] if 0 <= k < n else (2 * P[0] - P[1] if k < 0 else 2 * P[-1] - P[-2]))
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); m = max(2, int(np.linalg.norm(c - b) / ds))
        for j in range(m):
            t = j / m; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: out.append(P[-1])
    return np.array(out)

def _mean(P, closed):
    if closed: return (np.roll(P, 1, 0) + np.roll(P, -1, 0)) / 2
    q = P.copy(); q[1:-1] = (P[:-2] + P[2:]) / 2; return q

def strap(S, pts, w, t=.003, lift=.002, closed=False, taut=40, across=4, bulge=0., wide=None):
    """繃在表面上的帶子。wide(0～1) 可以讓寬度沿路改變"""
    P = curve(pts, .009, closed)
    for _ in range(taut):
        P = P * .4 + _mean(P, closed) * .6; P = np.array([S.out(p, lift) if closed or 0 < i < len(P) - 1 else p for i, p in enumerate(P)])
    P = np.array([S.out(p, lift) for p in P]); N = np.array([S.near(p)[1] for p in P])
    for _ in range(6): N = _mean(N, closed) * .6 + N * .4
    N /= np.linalg.norm(N, axis=1, keepdims=True); T = (np.roll(P, -1, 0) - np.roll(P, 1, 0)) if closed else np.gradient(P, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); B = np.cross(T, N); B /= np.linalg.norm(B, axis=1, keepdims=True)
    k = across + 1; top = np.zeros((len(P), k, 3)); low = top.copy()
    for i in range(len(P)):
        ww = w * (wide(i / max(len(P) - 1, 1)) if wide else 1)
        for j in range(k):
            a = j / across - .5; q = S.out(P[i] + B[i] * a * ww, lift * .7); low[i, j] = q - N[i] * .002; top[i, j] = q + N[i] * (t + bulge * (1 - 4 * a * a))
    return _slab(top, low, closed)

def _slab(top, low, closed):
    m, k, _ = top.shape; V = np.concatenate([top.reshape(-1, 3), low.reshape(-1, 3)]); o = m * k; F = []; I = lambda i, j: (i % m) * k + j; r = m if closed else m - 1
    for i in range(r):
        for j in range(k - 1): F += [[I(i, j), I(i + 1, j), I(i + 1, j + 1), I(i, j + 1)], [o + I(i, j + 1), o + I(i + 1, j + 1), o + I(i + 1, j), o + I(i, j)]]
        for j, s in ((0, 0), (k - 1, 1)): q = [I(i, j), o + I(i, j), o + I(i + 1, j), I(i + 1, j)]; F.append(q[::-1] if s else q)
    if not closed:
        for i, s in ((0, 0), (m - 1, 1)):
            for j in range(k - 1): q = [I(i, j), I(i, j + 1), o + I(i, j + 1), o + I(i, j)]; F.append(q[::-1] if s else q)
    return face_out(V, F)

def face_out(V, F):
    """整件的面如果朝內就全部翻過來"""
    vol = sum(np.dot(V[f[0]], np.cross(V[f[i]], V[f[i + 1]])) for f in F for i in range(1, len(f) - 1)); return V, (F if vol >= 0 else [f[::-1] for f in F])

def patch(S, at, up, w, h, t=.004, lift=.001, res=.008, shape=None, bulge=0., relax=4, toward=None):
    """縫在衣服上的一片（口袋、袋蓋、臂章）。shape(u,v) 回傳新的 (u,v)，用來改外形；bulge 中間鼓起多少"""
    c, n, _ = S.near(at); n = unit(n if toward is None else toward); y = unit(np.asarray(up, float) - n * np.dot(up, n)); x = np.cross(y, n); a = max(3, int(w / res)); b = max(3, int(h / res)); G = np.zeros((b + 1, a + 1, 3)); NN = G.copy()
    for i in range(b + 1):
        for j in range(a + 1):
            u, v = j / a - .5, i / b - .5; uu, vv = shape(u, v) if shape else (u, v); p = c + x * uu * w + y * vv * h; r = S.ray(p + n * .06, -n, .14)
            if r is None: q, m, _ = S.near(p)
            else: q, m = r
            G[i, j] = q; NN[i, j] = m
    for _ in range(relax):
        H = G.copy(); H[1:-1, 1:-1] = (G[:-2, 1:-1] + G[2:, 1:-1] + G[1:-1, :-2] + G[1:-1, 2:]) / 4; d = ((H - G) * n).sum(2, keepdims=True); G = G + n * np.maximum(d, 0)
    e = np.zeros((b + 1, a + 1))
    for i in range(b + 1):
        for j in range(a + 1): u, v = j / a - .5, i / b - .5; e[i, j] = t + bulge * max(0, (1 - 4 * u * u) * (1 - 4 * v * v)) ** .5
    N = n * .6 + NN * .4; N /= np.linalg.norm(N, axis=2, keepdims=True); return _slab(G + N * (lift + e)[..., None], G - N * .003, False)

def lathe(prof, at, axis, n=20, up=(0, 1, 0)):
    """旋轉體：prof＝[(沿軸多遠, 半徑)…]，頭尾封口"""
    a = unit(axis); u = unit(np.cross(a, up if abs(np.dot(a, unit(up))) < .95 else (1, 0, 0))); w = np.cross(a, u); at = np.asarray(at, float); V = []; F = []
    for h, r in prof:
        for i in range(n): q = i / n * math.tau; V.append(at + a * h + (u * math.cos(q) + w * math.sin(q)) * r)
    m = len(prof)
    for k in range(m - 1):
        for i in range(n): F.append([k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i])
    V += [at + a * prof[0][0], at + a * prof[-1][0]]
    for i in range(n): F += [[(i + 1) % n, i, m * n], [(m - 1) * n + i, (m - 1) * n + (i + 1) % n, m * n + 1]]
    return face_out(np.array(V), F)

def tube(pts, r, n=8, ds=.006, ring=None, smooth=True, on=None, below=1.42):
    """管子、繩索。r 可以是數字或 f(0～1)；ring(弧長) 是半徑倍率（蛇管的環）；on＝貼著哪個表面，不會陷進皺褶裡（只管高度 below 以下，領口開著沒有表面可貼）"""
    P = curve(pts, ds) if smooth else np.array(pts, float)
    if on:
        lift = (r if not callable(r) else r(.5)) * .8
        for _ in range(3): P = np.array([on.out(p, lift) if p[1] < below else p for p in P]); P[1:-1] = P[1:-1] * .5 + (P[:-2] + P[2:]) * .25
    P = P[np.concatenate([[True], np.linalg.norm(np.diff(P, axis=0), axis=1) > ds * .15])]; T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    u = unit(np.cross(T[0], (0, 1, 0) if abs(T[0][1]) < .9 else (1, 0, 0))); w = np.cross(T[0], u); V = []; F = []
    for i in range(len(P)):
        v = u - T[i] * u.dot(T[i]); u = unit(v if np.linalg.norm(v) > 1e-3 else np.cross(T[i], w)); w = np.cross(T[i], u); rr = (r(i / (len(P) - 1)) if callable(r) else r) * (ring(s[i]) if ring else 1)
        for j in range(n): q = j / n * math.tau; V.append(P[i] + (u * math.cos(q) + w * math.sin(q)) * rr)
    m = len(P)
    for k in range(m - 1):
        for j in range(n): F.append([k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j])
    V += [P[0], P[-1]]
    for j in range(n): F += [[(j + 1) % n, j, m * n], [(m - 1) * n + j, (m - 1) * n + (j + 1) % n, m * n + 1]]
    return face_out(np.array(V), F)

def lump(at, size, R=None, p=4., n=18, warp=None):
    """邊角圓順的塊（p 越大越方）。R 的三欄是它自己的 x、y、z 方向"""
    R = np.eye(3) if R is None else R; V = []; F = []; m = n // 2
    for i in range(m + 1):
        for j in range(n):
            a = (i / m - .5) * math.pi; b = j / n * math.tau; d = np.array([math.cos(a) * math.cos(b), math.sin(a), math.cos(a) * math.sin(b)]); d = d / (np.abs(d) ** p).sum() ** (1 / p); d = d if warp is None else np.asarray(warp(*d), float); V.append(d)
    V = np.array(V) * np.asarray(size) / 2
    for i in range(m):
        for j in range(n): F.append([i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j])
    return face_out(V @ R.T + np.asarray(at, float), F)

def basis(y, z):
    """自己的 y 軸朝 y、z 軸大致朝 z"""
    y = unit(y); x = unit(np.cross(y, z)); return np.stack([x, y, np.cross(x, y)], 1)

# ---- 頭上的東西：從頭的中心往外量每個方向的表面，再做外殼 ----
class HeadForm:
    """方向用（方位, 離頭頂幾度）表示；方位 0＝正前方、90＝左耳。M 把頭的座標（公尺，原點在兩耳中間）轉到擺好姿勢的位置"""
    def __init__(self, V, F, centre, R):
        self.c = np.asarray(centre, float); self.R = R; self.tree = Skin((V, F))
    def dirv(self, az, po): a, p = np.radians(az), np.radians(po); return np.stack([np.sin(a) * np.sin(p), np.cos(p), np.cos(a) * np.sin(p)], -1)
    def r(self, az, po, far=.35):
        d = self.R @ self.dirv(az, po); h = self.tree.ray(self.c + d * far, -d, far); return .0 if h is None else np.linalg.norm(h[0] - self.c)
    def place(self, p): return np.asarray(p, float) @ self.R.T + self.c
    def shell(self, edge, off, thick=.004, nu=72, nv=26, blur=2, start=0., ears=True, fn=None):
        """外殼：edge(方位) 是下緣離頭頂幾度，off 離頭皮多遠。fn(方位, 角度, 半徑) 可以再改半徑"""
        az = np.arange(nu) / nu * 360; Q = np.zeros((nv + 1, nu)); A = Q.copy(); P = Q.copy()
        for j in range(nu):
            e = edge(az[j])
            for i in range(nv + 1): po = start + (e - start) * i / nv; A[i, j] = az[j]; P[i, j] = po; Q[i, j] = self.r(az[j], po)
        raw = Q.copy()
        for _ in range(blur):
            K = np.pad(Q, ((1, 1), (0, 0)), 'edge'); Q = np.maximum((np.roll(Q, 1, 1) + np.roll(Q, -1, 1) + K[:-2] + K[2:] + Q) / 5, raw if ears else 0)
            Q[0] = Q[0].mean()
        Q = Q + off
        if fn: Q = np.vectorize(fn)(A, P, Q)
        D = self.dirv(A, P); out = self.place((D * Q[..., None]).reshape(-1, 3)); inn = self.place((D * (Q - thick)[..., None]).reshape(-1, 3)); o = len(out); F = []; I = lambda i, j: i * nu + j % nu
        for i in range(nv):
            for j in range(nu): F += [[I(i, j), I(i + 1, j), I(i + 1, j + 1), I(i, j + 1)], [o + I(i, j + 1), o + I(i + 1, j + 1), o + I(i + 1, j), o + I(i, j)]]
        for j in range(nu): F.append([I(nv, j), o + I(nv, j), o + I(nv, j + 1), I(nv, j + 1)])
        V, F = np.concatenate([out, inn]), F; self.AP = np.concatenate([np.stack([A.ravel(), P.ravel()], 1)] * 2)
        return V, (F if start == 0 else F) if np.dot(np.cross(V[F[2 * nu * (nv // 2)][1]] - V[F[2 * nu * (nv // 2)][0]], V[F[2 * nu * (nv // 2)][2]] - V[F[2 * nu * (nv // 2)][0]]), V[F[2 * nu * (nv // 2)][0]] - self.c) > 0 else [f[::-1] for f in F]
    def on(self, S, az, po, lift=0.):
        """某個方向上，表面 S 的位置與往外的方向"""
        d = self.R @ self.dirv(az, po); h = S.ray(self.c + d * .4, -d, .4); return (h[0] if h else self.c + d * .12) + d * lift, d
