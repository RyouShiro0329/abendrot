# 人體底稿：讀 MakeHuman 的 hm08 基礎網格（CC0）、套上臉型與體型的變形檔、用它附的骨架權重擺姿勢。
# 座標和遊戲一樣：x 往左手邊、y 向上、z 往正前方，單位公尺。
import gzip, json, math, os
import numpy as np

AX = {'x': np.array([1., 0, 0]), 'y': np.array([0, 1., 0]), 'z': np.array([0, 0, 1.])}

def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)

def rot(axis, ang):
    """繞 axis 轉 ang 弧度"""
    a = unit(AX[axis] if isinstance(axis, str) else axis); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + math.sin(ang) * K + (1 - math.cos(ang)) * K @ K

def frame(a, b):
    """以 a 為主軸、b 為次軸的直角座標（欄向量）"""
    a = unit(a); c = unit(np.cross(a, b)); return np.stack([a, np.cross(c, a), c], 1)

def log_rot(R):
    w = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]); s = np.linalg.norm(w) / 2; c = (np.trace(R) - 1) / 2
    ang = math.atan2(s, c); return (w / (2 * s), ang) if s > 1e-7 else (AX['x'], 0. if c > 0 else math.pi)

def part_rot(R, t):
    a, ang = log_rot(R); return rot(a, ang * t)

class Body:
    def __init__(self, data):
        self.data = data; v = []; self.faces = []; self.fuv = []; self.fgroup = []; uv = []; g = ''; self.group = {}
        for ln in open(os.path.join(data, '3dobjs/base.obj')):
            q = ln.split()
            if not q: continue
            if q[0] == 'v': v.append([float(x) for x in q[1:4]])
            elif q[0] == 'vt': uv.append([float(x) for x in q[1:3]])
            elif q[0] == 'g': g = q[1]
            elif q[0] == 'f':
                f = [[int(x) for x in p.split('/')[:2]] for p in q[1:]]; self.faces.append([p[0] - 1 for p in f]); self.fuv.append([p[1] - 1 for p in f]); self.fgroup.append(g)
                self.group.setdefault(g, set()).update(self.faces[-1])
        self.V = np.array(v) * .1; self.uv = np.array(uv)
        self.rig = json.load(open(os.path.join(data, 'rigs/standard/rig.default.json')))
        w = json.load(open(os.path.join(data, 'rigs/standard/weights.default.json')))['weights']
        order = []; left = dict(self.rig)
        while left:
            for b in list(left):
                if self.rig[b]['parent'] in ('', None) or self.rig[b]['parent'] in order: order.append(b); del left[b]
        self.bones = order; W = np.zeros((len(self.V), len(order)))
        for k, b in enumerate(order):
            for i, x in w.get(b, ()): W[i, k] = x
        s = W.sum(1); W[s < 1e-6, 0] = 1; self.W = W / W.sum(1, keepdims=True)

    def morph(self, name, amount=1.):
        """套一個變形檔；name 是 data/targets 底下的路徑，不用寫副檔名"""
        for i, x, y, z in self._target(name): self.V[i] += np.array([x, y, z]) * .1 * amount

    _cache = {}
    def _target(self, name):
        if name not in self._cache:
            p = os.path.join(self.data, 'targets', name + '.target.gz')
            self._cache[name] = [(int(q[0]), *map(float, q[1:4])) for q in (l.split() for l in gzip.open(p, 'rt')) if len(q) == 4 and q[0] != '#']
        return self._cache[name]

    def sides(self, name, amount):
        """左右各一個的變形（l-… 與 r-…）"""
        d, n = os.path.split(name)
        for s in 'lr': self.morph('%s/%s-%s' % (d, s, n), amount)

    def settle(self):
        """變形套完：腳底貼地，算出骨架的關節位置"""
        body = np.array(sorted(self.group['body'])); self.V[:, 1] -= self.V[body, 1].min()
        self.head = {}; self.tail = {}
        for b in self.bones:
            for key, out in (('head', self.head), ('tail', self.tail)):
                j = self.rig[b][key]; s = j['strategy']
                ids = sorted(self.group[j['cube_name']]) if s == 'CUBE' else j['vertex_indices'] if s == 'MEAN' else [j['vertex_index']]
                out[b] = self.V[ids].mean(0)
        self.R = {b: np.eye(3) for b in self.bones}; return self

    # ---- 姿勢：R[b] 是相對於上層骨頭、用底稿座標軸寫的旋轉 ----

    def world(self, t=1.):
        """每根骨頭的（旋轉, 位移），t＝0 底稿姿勢、1 擺好的姿勢"""
        out = {}
        for b in self.bones:
            R = self.R[b] if t >= 1 else part_rot(self.R[b], t); h = self.head[b]; p = self.rig[b]['parent']
            A, d = out[p] if p else (np.eye(3), np.zeros(3)); out[b] = (A @ R, A @ (h - R @ h) + d)
        return out

    def posed(self, t=1., V=None, W=None):
        V = self.V if V is None else V; W = self.W if W is None else W; out = np.zeros_like(V); G = self.world(t)
        for k, b in enumerate(self.bones):
            w = W[:, k]; m = w > 1e-5
            if m.any(): A, d = G[b]; out[m] += w[m, None] * (V[m] @ A.T + d)
        return out

    def bend(self, bones, axis, deg):
        """一串骨頭平均分攤一個轉動"""
        for b in bones: self.R[b] = rot(axis, math.radians(deg) / len(bones)) @ self.R[b]

    def look(self, yaw=0, pitch=0, roll=0):
        """頭：yaw 正＝往左轉、pitch 正＝低頭"""
        n = ['neck01', 'neck02', 'neck03', 'head']; self.bend(n, 'z', roll); self.bend(n, 'x', pitch); self.bend(n, 'y', yaw)

    def hand_frame(self, s):
        """底稿的手：手指方向、手心朝向"""
        w = self.head['wrist.' + s]; f = unit(self.head['finger3-1.' + s] - w); a = self.head['finger2-1.' + s] - w; b = self.head['finger5-1.' + s] - w
        n = unit(np.cross(a, b)) * (-1 if s == 'L' else 1); return f, n

    def reach(self, s, wrist, pole, fingers, palm, shrug=(0, 0)):
        """手臂伸到 wrist（公尺，擺好姿勢後的座標），手肘偏向 pole，手指朝 fingers、手心朝 palm。shrug＝(聳肩, 肩膀往前) 度"""
        k = 1 if s == 'L' else -1
        self.R['clavicle.' + s] = rot('z', math.radians(shrug[0] * k)) @ rot('y', math.radians(-shrug[1] * k))
        G = self.world(); Rp, dp = G['shoulder01.' + s]; b = lambda n: n + '.' + s
        S0, E0, W0 = self.head[b('upperarm01')], self.head[b('lowerarm01')], self.head[b('wrist')]
        S = Rp @ S0 + dp; L1, L2 = np.linalg.norm(E0 - S0), np.linalg.norm(W0 - E0); T = np.asarray(wrist, float); D = T - S; r = np.linalg.norm(D)
        if r > .999 * (L1 + L2): D *= .999 * (L1 + L2) / r; r = np.linalg.norm(D); T = S + D
        d = D / r; a = (L1 * L1 - L2 * L2 + r * r) / (2 * r); h = math.sqrt(max(L1 * L1 - a * a, 0)); p = np.asarray(pole, float); p = unit(p - d * p.dot(d)); E = S + d * a + p * h
        u0, l0 = unit(E0 - S0), unit(W0 - E0); h0 = np.cross(u0, l0); u1, l1 = unit(E - S), unit(T - E); h1 = np.cross(u1, l1)
        Ru = frame(u1, h1) @ frame(u0, h0).T; Rl = frame(l1, h1) @ frame(l0, h0).T
        f0, n0 = self.hand_frame(s); Rw = frame(fingers, palm) @ frame(f0, n0).T
        # 扭轉分散到前後兩段，袖子和手腕才不會擰成麻花
        def swing(R, a0, a1): x = R @ a0; v = np.cross(x, a1); c = x.dot(a1); return rot(v, math.atan2(np.linalg.norm(v), c)) @ R if np.linalg.norm(v) > 1e-6 else R
        U0 = swing(Rp, u0, u1); half = part_rot(Ru @ U0.T, .5) @ U0
        L1w = swing(Rw, l0, l1); tw = part_rot(L1w @ Rl.T, .75) @ Rl
        self.R[b('upperarm01')] = Rp.T @ half; self.R[b('upperarm02')] = half.T @ Ru; self.R[b('lowerarm01')] = Ru.T @ (part_rot(L1w @ Rl.T, .3) @ Rl)
        A = part_rot(L1w @ Rl.T, .3) @ Rl; self.R[b('lowerarm02')] = A.T @ tw; self.R[b('wrist')] = tw.T @ Rw
        return E

    def curl(self, s, fingers, thumb=(0, 0, 0), spread=0):
        """手指彎曲（度）：fingers＝食指到小指各三節；thumb＝(往手心收, 第二節, 第三節)"""
        f0, n0 = self.hand_frame(s); ax = np.cross(f0, n0)
        for i, bends in enumerate(fingers):
            for j, a in enumerate(bends):
                R = rot(ax, math.radians(a))
                if j == 0: R = R @ rot(n0, math.radians((i - 1.5) * spread) * (1 if s == 'L' else -1))
                self.R['finger%d-%d.%s' % (i + 2, j + 1, s)] = R
        d = unit(self.tail['finger1-3.' + s] - self.head['finger1-1.' + s]); tax = unit(np.cross(d, n0)); inward = unit(np.cross(n0, d))
        for j, a in enumerate(thumb):
            self.R['finger1-%d.%s' % (j + 1, s)] = rot(tax, math.radians(a)) if j else rot(tax, math.radians(a)) @ rot(n0, math.radians(a * .4) * (-1 if s == 'L' else 1))

    def at(self, bone, end='head', t=1.):
        """擺好姿勢後，某根骨頭頭尾的位置"""
        A, d = self.world(t)[bone]; return A @ (self.head if end == 'head' else self.tail)[bone] + d
