# 人的共同部分：臉與手的上色、眼睛、頭髮，以及外套（布料模擬後再細分）。每個人的裝備在 us_tanker.py、gb_tanker.py、raf_pilot.py。
import hashlib, os
import numpy as np
import cloth
from body import *
from gear import *
from gear import _slab

FACE, HAT, COAT, HAND, STRAP, KIT, SECOND, EYE = 1, 2, 3, 4, 5, 6, 7, 8
CACHE = [None]                                # 布料模擬很久，算過的存在這裡（暫存資料夾）

def mix(a, b, t): t = np.asarray(t, float); t = t[..., None] if t.ndim else t; return np.asarray(a) * (1 - t) + np.asarray(b) * t

class Person:
    def __init__(self, data, macro, face):
        """macro＝[(變形檔, 分量)…]；face＝臉的細部變形，前面加「*」的左右各套一次"""
        b = self.b = Body(data)
        for n, a in macro: b.morph('macrodetails/' + n, a)
        for n, a in face: b.sides(n[1:], a) if n[0] == '*' else b.morph(n, a)
        b.settle()

    def ready(self):
        """姿勢擺好了：算出最後的身體，之後的裝備都貼著它做"""
        b = self.b; self.P = b.posed(); self.bf = [f for f, g in zip(b.faces, b.fgroup) if g == 'body']; self.flesh = Skin((self.P, self.bf)); G = b.world(); A, d = G['head']; self.headR = A
        ears = (b.V[b.faces[0]] * 0).sum(0); e = (b.head['eye.L'] + b.head['eye.R']) / 2; top = b.V[sorted(b.group['body']), 1].max()
        self.eye0 = e; c = np.array([0, e[1] + .012, e[2] - .098]); self.headc = A @ c + d; self.headV = b.V; self.h2w = (A, d); self.c0 = c
        self.head = HeadForm(self.P, [f for f in self.bf if b.V[f].mean(0)[1] > c[1] - .17 and abs(b.V[f].mean(0)[0]) < .12], self.headc, A)

    def on_head(self, p):
        """底稿座標（公尺，相對於兩眼中間）→ 擺好姿勢的位置"""
        A, d = self.h2w; return A @ (self.eye0 + np.asarray(p, float)) + d

    def piece(self, keep, times=1):
        b = self.b; F = [f for f in self.bf if keep(b.V[f].mean(0))]; used = sorted({i for f in F for i in f}); at = {i: k for k, i in enumerate(used)}
        V0, F, (V1,) = cloth.subdivide(b.V[used], [[at[i] for i in f] for f in F], [self.P[used]], times, 0.); return V0, V1, F

    def skin(self, st, o, cap=None):
        """臉、脖子、手。o＝膚色、頭髮、鬍渣等設定；cap(方位)＝帽子蓋到離頭頂幾度，底下的頭皮不做"""
        b = self.b; e = self.eye0; V0, V1, F = self.piece(lambda c: c[1] > 1.36 and abs(c[0]) < .14, 2); p = V0 - e; ax = np.abs(p[:, 0]); ex = b.head['eye.L'][0]
        nose = b.V[[i for i in b.group['body'] if abs(b.V[i, 0]) < .004 and e[1] - .06 < b.V[i, 1] < e[1] - .01]]; tip = nose[nose[:, 2].argmax()] - e; mouth = (b.V[474] + b.V[523]) / 2 - e; chin = b.tail['jaw'] - e
        # 474、523 是底稿上下唇交界的兩個頂點（joint-mouth 其實在嘴裡面，高了四公分）
        front = step(-.03, .02, p[:, 2]); g = lambda x, y, sx, sy: np.exp(-((ax - x) / sx) ** 2 - ((p[:, 1] - y) / sy) ** 2) * front
        base = np.asarray(o['skin']); red = np.asarray(o.get('red', srgb(0xb5604a))); hair = np.asarray(o['hair']); C = np.tile(base, (len(V0), 1))
        C = mix(C, red, .34 * g(.042, -.040, .020, .018) + .16 * g(0, tip[1] + .004, .010, .012) + .16 * step(-.09, -.14, p[:, 1]))                             # 臉頰、鼻頭、脖子偏紅
        C = mix(C, base * 1.13, .8 * g(0, tip[1] + .018, .007, .02) + .6 * g(.045, -.022, .018, .008) + .5 * g(0, .045, .03, .012) + .5 * g(0, chin[1] + .014, .014, .010))       # 鼻樑、顴骨、額頭、下巴的亮面
        C = mix(C, base * np.array([.60, .52, .52]), .55 * g(ex, .006, .021, .010) + .45 * g(ex, -.017, .017, .006) + .7 * g(.013, .002, .008, .010))                                       # 眼窩、眼袋
        C = mix(C, base * np.array([.64, .57, .55]), .45 * g(0, tip[1] - .014, .012, .005) + .6 * g(0, mouth[1] - .020, .016, .005) + .45 * g(.030, mouth[1] + .008, .006, .016) + .4 * g(.052, mouth[1] - .012, .010, .022))      # 鼻下、唇下、法令紋、兩頰凹處
        C = mix(C, srgb(0x2c1c16), .9 * step(.0026, .0012, np.abs(p[:, 1] - .0062 + ((ax - ex) / .016) ** 2 * .004)) * (np.abs(ax - ex) < .0165) * front)                                   # 上睫毛一道暗線
        beard = o.get('stubble', 0) * step(tip[1] + .004, tip[1] - .022, p[:, 1]) * step(chin[1] - .045, chin[1] - .01, p[:, 1]) * step(-.075, -.03, p[:, 2]) * (1 - .8 * g(.050, tip[1] - .004, .018, .016)); C = mix(C, hair * .7 + base * .15, beard)
        lip = g(0, mouth[1] - .003, .020, .0075); C = mix(C, np.asarray(o.get('lip', srgb(0x9c5548))), .75 * np.clip(lip * 1.5, 0, 1)); C = mix(C, srgb(0x4a2a22), .8 * np.clip(1.6 * g(0, mouth[1] - .001, .021, .0022), 0, 1))
        bx = np.clip((ax - .012) / .040, 0, 1); by = o.get('brow_y', .019) + .007 * np.sin(bx * 2.2) - .003 * bx; brow = ((ax > .010) & (ax < .050) & (np.abs(p[:, 1] - by) < o.get('brow', .0048) * (1.15 - .5 * bx)) & (p[:, 2] > -.05)).astype(float); C = mix(C, hair * .75, .92 * brow)
        # 頭髮：髮際線以上、耳朵後面；往外鼓一點才有厚度
        ear = b.head['eye.L'][2] - .105 - e[2]; line = np.where(p[:, 2] > ear + .028, o.get('hairline', .062) - .55 * np.clip(ear + .075 - p[:, 2], 0, 1), np.where(p[:, 2] > ear - .012, .028, o.get('nape', -.072)))
        h = step(-.004, .004, p[:, 1] - line) * (ax < .10); side = ((np.abs(p[:, 2] - (ear + .032)) < .010) & (p[:, 1] > -.034) & (p[:, 1] < .035) & (ax > .05)).astype(float); h = np.maximum(h, side * o.get('sideburn', 1)); h *= (o.get('bald', 0) == 0)
        lobe = np.linalg.norm(p - np.array([[.0, -.01, ear]]), axis=1); isear = (ax > .068) & (np.abs(p[:, 2] - ear) < .022) & (p[:, 1] < .03) & (p[:, 1] > -.045); h = np.where(isear, 0, h); C = mix(C, mix(hair * .8, hair * 1.25, fbm(V0 * [60, 14, 60], 1.)), h); C = mix(C, red, .30 * isear)
        N = cloth.normals(V1, F); V1 = V1 + N * (h * (.004 + .008 * fbm(V0 * [50, 16, 50], 1.) * step(0, .03, p[:, 1] - line)))[:, None]
        grime = o.get('grime', .15); C = mix(C, srgb(0x5a4a38), grime * step(.52, .75, fbm(V0, 26.))); 
        if cap:
            q = (np.array([V1[f].mean(0) for f in F]) - self.headc) @ self.headR; az = np.degrees(np.arctan2(q[:, 0], q[:, 2])); po = np.degrees(np.arccos(q[:, 1] / np.linalg.norm(q, axis=1))); F = [f for f, a, k in zip(F, az, po) if k > cap(a)]
        st.add((V1, F), FACE, C, .05, 60)
        self.mouth0, self.tip0, self.chin0 = mouth, tip, chin
        for s in 'lr':                                                                            # 眼球：眼白、虹膜、瞳孔
            f = [q for q, g_ in zip(b.faces, b.fgroup) if g_ == 'helper-%s-eye' % s]; used = sorted({i for q in f for i in q}); at = {i: k for k, i in enumerate(used)}; E0, F, (E1,) = cloth.subdivide(b.V[used], [[at[i] for i in q] for q in f], [self.P[used]], 1, 0.)
            c = E0.mean(0); d = (E0 - c) / np.linalg.norm(E0 - c, axis=1, keepdims=True); gz = unit(np.array([o.get('gaze', 0), .0, 1.])); a = np.degrees(np.arccos(np.clip(d @ gz, -1, 1))); col = np.where(a[:, None] < 14, srgb(0x15110f), np.where(a[:, None] < 31, np.asarray(o['iris']), srgb(0xd9cfc0))); st.add((E1, F), EYE, col * 1.5, 0)      # 眼窩裡的環境遮蔽會把眼睛壓黑，先調亮

    def hands(self, st, col, glove=0., cuff=.0, which='LR'):
        """手；glove＞0 就是手套（往外鼓這麼厚）"""
        b = self.b
        for s in which:
            k = 1 if s == 'L' else -1; w = b.head['wrist.' + s]; f, n = b.hand_frame(s); V0, V1, F = self.piece(lambda c: c[0] * k > .3 and np.dot(c - w, f) > -.09 - cuff, 1); N = cloth.normals(V1, F); q = V0 - w; al = q @ f
            C = np.tile(np.asarray(col, float), (len(V0), 1))
            if glove:
                V1 = cloth.smooth(V1, F, 2, .4) + N * glove * (1 + .5 * fbm(V0, 60.))[:, None]; back = q @ -n; C = C * (1 - .3 * step(.5, .8, fbm(V0, 40.)))[:, None]
                for i in range(4):                                                                 # 手背三道縫線
                    a = b.head['finger%d-1.%s' % (i + 2, s)] - w
                C = mix(C, C * 1.35, .5 * step(.004, .02, back) * step(.055, .10, al))
            else:
                C = mix(C, srgb(0xa9614c), .30 * step(.07, .10, al)); tip = np.min([np.linalg.norm(V0 - b.tail['finger%d-3.%s' % (i, s)], axis=1) for i in range(1, 6)], axis=0); C = mix(C, srgb(0xcf9a86), .5 * step(.016, .006, tip)); C = mix(C, srgb(0x463a2e), .32 * step(.45, .75, fbm(V0, 45.)))
                base = [b.head['finger%d-1.%s' % (i, s)] for i in range(2, 6)] + [b.head['finger%d-2.%s' % (i, s)] for i in range(2, 6)]; kn = np.min([np.linalg.norm(V0 - p, axis=1) for p in base], axis=0); C = mix(C, srgb(0xc07a62), .35 * step(.014, .005, kn))
            st.add((V1, F), HAND, C, .05, 60)

    def coat(self, name, hem, neck, thick, loose=.12, cuff=.5, stiff=12, bend=.6, times=2, waist=None, sleeves=True, frames=(24, 24), gravity=-9.8, neckpin=.03, sag=0.):
        """外套：裁出來、撐鬆、模擬、細分。hem／neck＝下緣與領口的高度（底稿座標），thick(V, 是不是袖子)＝離身體多遠。回傳（底稿位置, 模擬後位置, 面）"""
        b = self.b; V, F, W = cloth.cut(b, lambda c: hem < c[1] < neck, 1); V00 = V.copy(); arm = step(.17, .21, np.abs(V[:, 0])); N = cloth.normals(V, F); V = cloth.smooth(V, F, 6, .5); V = V + N * np.asarray(thick(V, arm))[:, None]; pin = np.zeros(len(V))
        for L in cloth.border(F):
            c = V[L].mean(0); d = np.min(np.linalg.norm(V[:, None] - V[L][None], axis=2), axis=1); top = abs(c[0]) < .1 and c[1] > 1.3; r = neckpin if top else .02; pin = np.maximum(pin, np.clip(1.6 - d / r, 0, 1))
        L = np.full(len(V), loose) * (1 + .5 * arm); key = hashlib.md5(b''.join([V.tobytes(), b.posed().tobytes(), pin.tobytes(), L.tobytes(), repr((stiff, bend, frames, gravity, 5)).encode()])).hexdigest()[:12]; p = os.path.join(CACHE[0], '%s_%s.npy' % (name, key))
        if os.path.exists(p): P = np.load(p)
        else: P = cloth.simulate(b, V, F, W, pin, L, frames, bend, stiff, gravity=gravity); np.save(p, P)
        P = cloth.smooth(P, F, 1, .25); V0, F, (P,) = cloth.subdivide(V00, F, [P], times, 0.); P = cloth.smooth(P, F, 2 * times, .5)
        P = np.array([self.flesh.out(q, .006) for q in P]); self.shell = Skin((P, F)); return V0, P, F

    def seams(self, V0, P, F, C, dark=.62):
        """袖攏、袖底、肩線、側縫：在布上壓出凹槽、顏色壓暗"""
        b = self.b; m = np.zeros(len(V0)); y = V0[:, 1]
        for s, k in (('L', 1), ('R', -1)):
            h, e = b.head['upperarm01.' + s], b.head['lowerarm01.' + s]; d = unit(e - h + np.array([k * .10, .02, 0])); m = np.maximum(m, step(.0065, .0035, np.abs((V0 - h) @ d + .008)) * (V0[:, 0] * k > .1)); arm = V0[:, 0] * k > .205
            u = unit(np.cross(unit(e - h), [0, 0, 1])) * -k; q = V0 - h; m = np.maximum(m, step(.006, .003, np.abs(q[:, 2] + .012)) * arm * (q @ u < 0) * .7)
            z = V0[:, 2] - (h[2] - .010); m = np.maximum(m, step(.006, .003, np.abs(z)) * ~arm * (V0[:, 0] * k > .05) * .8)
        N = cloth.normals(P, F); return P - N * (m * .003)[:, None], mix(C, np.asarray(C) * dark, m)

    def neckwear(self, st):
        """繞著脖子的座標。ring(半徑, 往前, 往上, 角度) 給一個點；collar(…) 做一圈前面開口的領子"""
        b = self.b; c = b.at('neck01'); up = unit(b.at('neck03') - c); fw = unit(np.array([0, 0, 1.]) - up * up[2]); sx = np.cross(up, fw)
        ring = lambda r, z, h, a: c + sx * math.sin(a) * r + fw * (math.cos(a) * r * 1.02 + z) + up * h
        def collar(r0, r1, h0, h1, a0, col, part, t=.008, n=46, rib=0, prof=None, dip=.030):
            """prof＝[(半徑, 高)…] 可以做翻領；a0＝前面開口的半角（弧度）；dip＝前面比後面低多少"""
            q = prof or [(r0 + (r1 - r0) * j / 6, h0 + (h1 - h0) * j / 6) for j in range(7)]; top = np.zeros((n, len(q), 3)); low = top.copy()
            for i in range(n):
                a = a0 + (2 * math.pi - 2 * a0) * i / (n - 1); lift = -dip * max(0, math.cos(a))
                for j, (r, h) in enumerate(q): low[i, j] = ring(r + (.0022 if rib and i % 2 else 0), .012, h + lift, a)
            G = np.stack([np.gradient(low, axis=0), np.gradient(low, axis=1)]); N = np.cross(G[0], G[1]); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); mid = low[n // 2, 0]; N *= np.sign(np.dot(N[n // 2, 0], mid - c)) or 1.
            st.add(slab(low + N * t, low), part, col)
        return ring, collar

def crease(P, F, C, k=16., wide=14):
    """皺褶凹處壓暗、凸處提亮：遠看也留得住布的起伏"""
    d = ((P - cloth.smooth(P, F, wide, .6)) * cloth.normals(P, F)).sum(1); return np.clip(np.asarray(C) * (1 + np.clip(d * k, -.34, .16))[:, None], 0, 1)

def slab(top, low): return _slab(top, low, False)

def goggles(st, H, S, band, po, az, c, lens=(.086, .068), lift=.010, square=3.2):
    """雙片護目鏡，連同繞過帽子 S 的鬆緊帶。band(方位)＝帶子離頭頂幾度；po、az＝鏡片的位置"""
    el = [H.on(S, a, band(a), .001)[0] for a in range(28, 333, 14)]; st.add(strap(S, el, .024, .003, .002, taut=3), STRAP, c['band'], .15, 60); st.add(strap(S, el, .005, .0045, .002, taut=3), STRAP, c['line'], .15, 60)
    w, h = lens
    for sd in (-1, 1):
        q, d = H.on(S, sd * az, po, lift); u0 = H.R @ np.array([0, .95, -.32]); up = unit(u0 - d * np.dot(u0, d)); R = basis(up, d); sh = lambda x, y, z: (x * (1 + .10 * y), y * (1 + .13 * x * sd), z - .12 * x * x)
        st.add(lump(q - d * .004, (w, h, .026), R, square, 30, sh), SECOND, c['pad'], .15, 60); st.add(lump(q + d * .006, (w - .010, h - .010, .018), R, square + .2, 30, sh), SECOND, c['frame'], .15, 60)
        V, F = lump(q + d * .0105, (w - .024, h - .022, .014), R, square + .4, 64, sh); L = (V - q) @ R; u = L[:, 0] * sd + L[:, 1]; st.add((V, F), SECOND, mix(srgb(0x32403f), srgb(0xb7cbc6), step(.004, .010, u) * step(.026, .018, u)), 0)
    q, d = H.on(S, 0, po + 1, lift); st.add(lump(q, (.022, .012, .012), basis(H.R @ np.array([0, 1, 0]), d), 4, 12), SECOND, c['frame'] * .75, 0)

def folds(P, F, amount, scale=14., seed=0., along=(1, 3.2, 1), mask=None):
    """補一層細皺褶：順著身體方向拉長的雜訊，凹凸各半；領口附近收掉，領子才貼得齊"""
    N = cloth.normals(P, F); q = np.asarray(P) * np.asarray(along, float) * scale + seed; r = 1 - np.abs(noise(q) * 2 - 1); r = r ** 2 - .45; return P + N * (amount * r * step(1.47, 1.40, np.asarray(P)[:, 1]) * (1 if mask is None else mask))[:, None]
