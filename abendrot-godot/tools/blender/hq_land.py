# 前進基地的地：遠處的丘陵與田塊、樹籬和農舍的位置（模型用遊戲裡現成的 assets/flora、assets/houses），以及地面的遮罩圖。由 hq.py 呼叫。
# 遮罩圖 assets/maps/hq_ground.png：紅＝輪胎痕、綠＝油漬與濕的地方、藍＝草（0 是泥）。材質的紋路在 shaders/hq_ground.gdshader 裡算。
from hq_kit import *
import zlib

RECT = (-48.4, -46.4, 76.8)      # 遮罩涵蓋的範圍：左上角 x、z，邊長（公尺）；shaders/hq_ground.gdshader 要一樣
def n2(x, z, s, seed=0.0): return noise.noise(V((x * s, z * s, seed)))
def height(x, z):
    """基地是平的，離開 72 公尺以外慢慢起伏"""
    r = math.hypot(x + 6, z + 2); t = max(0., min(1., (r - 72) / 64)); t = t * t * (3 - 2 * t); return t * (6.5 + 7.5 * (n2(x, z, .018, 3.) + .35 * n2(x, z, .05, 8.))) + max(0, r - 120) * .03
def field(x, z):
    """一塊一塊的田：格子歪斜、每塊顏色不同。回傳（顏色, 離田界多近）"""
    u = (x * .83 + z * .56) / 31 + .35 * n2(x, z, .02, 1.); v = (z * .83 - x * .56) / 23 + .35 * n2(x, z, .02, 5.); i, j = math.floor(u), math.floor(v); k = abs(math.sin(i * 12.9898 + j * 78.233) * 43758.5453) % 1; c = [rgb(h) for h in (0x77803f, 0x8b8a4b, 0x9a8f55, 0x6b7a3e, 0x8a7a4d)][int(k * 5)]; return c, min(u - i, i + 1 - u) * 31, min(v - j, j + 1 - v) * 23
def blob(m, c, r, col):
    """一團樹葉：歪歪的二十面體，底下暗、頂上亮"""
    g = (1 + 5 ** .5) / 2; P = [V(p).normalized() for p in ((-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1))]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    m.add([c + p * r * (.78 + .44 * m.rnd.random()) for p in P], [list(f) for f in F], [mul(col, .92 + .22 * p.y) for p in P], RAW)
def land(m):
    m.new('丘陵'); na, nr = 92, 30; A0, A1 = -1.25, 2.15; rs = [40 * (1 + .052 * k) * 1.045 ** k for k in range(nr)]; g = []; cs = []
    for i in range(na + 1):
        a = A0 + (A1 - A0) * i / na; row = []; cr = []
        for r in rs:
            x, z = -math.sin(a) * r - 3, -math.cos(a) * r - 1; row.append((x, height(x, z) - (.06 if r < 74 else 0), z)); c, e, f = field(x, z); c = mul(c, .92 + .16 * n2(x, z, .11, 4.)); cr.append(mul(c, .72) if min(e, f) < 1.8 else c)
        g.append(row); cs.append(cr)
    m.sheet(g[::-1], lambda i, j: cs[na - i][j], RAW, both=False)
    m.new('遠樹')                                                               # 山坡上田界的樹：很遠，一棵只要十來面
    for k in range(900):
        a = A0 + .1 + (A1 - A0 - .2) * m.rnd.random(); r = 92 + 74 * m.rnd.random(); x, z = -math.sin(a) * r, -math.cos(a) * r; c, e, f = field(x, z)
        if min(e, f) > 2.0 and m.rnd.random() > .06: continue
        s = 1.5 + 1.8 * m.rnd.random(); y = height(x, z); t = m.tone(mix(rgb(0x515d35), rgb(0x6b6639), m.rnd.random()), .10)
        with m.one():
            for q in range(2): blob(m, V((x + (m.rnd.random() - .5) * s * 1.7, y + s * (.55 + .5 * q * m.rnd.random()), z + (m.rnd.random() - .5) * s)), s * (1.05 - .25 * q), t)

def plants():
    """樹籬、樹、房子：[檔名, x, z, 轉幾弧度, 大小]，位置的高度由轉檔工具照 y 放"""
    rnd = random.Random(44); out = []
    def put(f, x, z, yaw=0., s=1.): out.append([f, round(x, 2), round(height(x, z) - .05, 2), round(z, 2), round(yaw, 3), s])
    def hedge(a, b, kinds=('hedge_a', 'hedge_b', 'hedge_c'), step=10.6, s=1.0):
        a, b = V((*a, 0)), V((*b, 0)); n = max(1, round((b - a).length / (step * s))); yaw = math.atan2(b.x - a.x, b.y - a.y)
        for i in range(n): p = a.lerp(b, (i + .5) / n); put('flora/' + kinds[rnd.randrange(len(kinds))], p.x, p.y, yaw + math.pi * rnd.randrange(2), s * (.92 + rnd.random() * .16))
    hedge((-60, 14), (-63, -22)); hedge((-61, -27), (-34, -49), ('hedge_a', 'hedge_oak', 'hedge_b')); hedge((-30, -51), (4, -46), ('hedge_c', 'hedge_a', 'hedge_b')); hedge((9, -45), (34, -30), ('hedge_b', 'hedge_a'))      # 圍著場地的一圈
    small = ('hedge_s_a', 'hedge_s_b', 'hedge_s_c')
    hedge((-66, -24), (-98, -40), small, 4.6, 1.15); hedge((-70, 4), (-104, -2), small, 4.6, 1.15); hedge((-38, -54), (-58, -84), small, 4.6, 1.15); hedge((-72, -52), (-100, -72), small, 4.6, 1.2); hedge((0, -52), (-6, -88), small, 4.6, 1.15)
    for f, x, z, y in (('houses/house_a', -74, -33, .9), ('houses/barn', -83, -27, 2.3), ('houses/longhouse', -70, -46, 2.45), ('houses/cottage_a', -88, -12, 1.5), ('houses/church', -116, -74, 2.2), ('houses/cottage_b', -50, -72, .5), ('houses/barn', 34, -82, -.6)): put(f, x, z, y)
    for f, x, z in (('poplar_a', -77, -40), ('poplar_b', -79.5, -38), ('poplar_a', -82, -36.5), ('oak_a', -66, -38), ('oak_b', -91, -20), ('apple_a', -57, -31), ('apple_b', -53.5, -35), ('oak_c', -46, -62), ('bush_a', -56.5, -6), ('bush_b', -56, 4), ('bush_a', -41, -42), ('bush_b', 6, -41)): put('flora/' + f, x, z, rnd.random() * 6)
    return out

def spline(pts, step=.05):
    P = [np.array(p, float) for p in pts]; out = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]; n = max(2, int(np.linalg.norm(c - b) / step)); t = np.arange(n)[:, None] / n; out.append((2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3) / 2)
    return np.concatenate(out)

def fbm(n, cells, rs):
    """不規則的雜訊圖（0～1），三層"""
    out = np.zeros((n, n)); amp = .5; tot = 0
    for k in range(4):
        c = cells * 2 ** k; g = rs.random((c + 2, c + 2)); u = np.linspace(0, c, n, endpoint=False); i = u.astype(int); f = u - i; f = f * f * (3 - 2 * f); A = g[i][:, i]; B = g[i][:, i + 1]; C = g[i + 1][:, i]; D = g[i + 1][:, i + 1]; out += amp * ((A * (1 - f) + B * f) * (1 - f)[:, None] + (C * (1 - f) + D * f) * f[:, None]); tot += amp; amp *= .5
    return out / tot

def mask(path):
    N = 1024; x0, z0, S = RECT; k = N / S; rs = np.random.default_rng(7); Z, X = np.mgrid[0:N, 0:N] / k; X += x0; Z += z0; big, mid, fine = fbm(N, 10, rs), fbm(N, 36, rs), fbm(N, 130, rs); tyre = np.zeros((N, N)); oil = np.zeros((N, N)); dirt = np.zeros((N, N))
    def stamp(img, pts, half, val, soft=.5):
        R_ = int(half * k + 2)
        for x, z in pts[::max(1, int(half * .4 / .05))]:
            i, j = int((z - z0) * k), int((x - x0) * k)
            if R_ < i < N - R_ and R_ < j < N - R_: s = np.s_[i - R_:i + R_ + 1, j - R_:j + R_ + 1]; d = np.hypot(Z[s] - z, X[s] - x); img[s] = np.maximum(img[s], val * np.clip((half - d) / (half * soft), 0, 1))
    def truck(pts, track=.80, w=.24, val=.8):
        p = spline(pts); d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; nrm = np.stack([d[:, 1], -d[:, 0]], 1)
        for s in (-1, 1): stamp(tyre, p + nrm * s * track, w, val, .4)
        stamp(dirt, p, 2.3, .95, .75)
    truck([(-20.3, -3), (-19.6, 2), (-22, 5.5), (-30, 6.5), (-48, 7)], .92, .30, .9); truck([(-30.5, -11), (-33, -5), (-34, 1), (-39, 5), (-48, 6)]); truck([(-46, 3.5), (-34, 4.6), (-22, 3.8), (-13, 4.4), (-4, 6.4), (6, 6.0), (18, 8.5), (28, 9)], .8, .22, .55); truck([(-47, 9.5), (-30, 8.6), (-14, 7.6), (-2, 8.2), (5, 4.5), (8.5, -2), (9.6, -9)], .8, .22, .7)
    truck([(-28, -14), (-34, -22), (-44, -25), (-48, -24)]); truck([(-14.5, -4.4), (-17, -3.4), (-19, -.5), (-23, 2.5), (-30, 3)], .78, .16, .5); truck([(-6, 8), (-9, 1), (-9.6, -5), (-8.6, -12)], .8, .2, .38); truck([(-36, -14), (-37, -6), (-41, 1), (-48, 2)], 1.05, .34, .9)
    for x, z, r, v in ((-.2, -.3, 1.7, .75), (.9, .8, 1.0, .9), (-1.1, .5, .7, 1.0), (.3, 2.6, .5, .6), (-4.3, -2.6, 1.0, .8), (-12.7, -4.3, 1.3, .8), (-20.3, -5, 1.6, .8), (9.6, -11.5, 1.8, .9), (11, -15, 2.2, .7), (-11.6, -17.6, 1.3, .9), (-9, -12, 1.0, .5), (1.0, -12.9, .9, .7), (3, -16, 1.5, .5), (-6.3, -4.9, .7, .6), (3.5, 5.2, .8, .6), (-7.6, 6.6, 1.1, .5), (-30, -11, 1.6, .7), (2.1, -4.6, .6, .7)):
        d = np.hypot(X - x, Z - z) / r + (mid - .5) * 1.5 + (fine - .5) * .5; oil = np.maximum(oil, v * np.clip((1.0 - d) * 2.6, 0, 1))
    for x, z, r in ((-20, -5, 6.5), (-26, -14, 7.5), (-30, -11, 6), (-13, -3, 5), (-36, -14, 5), (11, -12, 7), (-16, 0, 6), (-45, -22, 4), (-50, -14, 4), (-37, -27, 3.5), (-5, -4, 13)): dirt = np.maximum(dirt, np.clip(1.5 - np.hypot(X - x, Z - z) / r, 0, 1))
    grass = np.clip((big * .55 + mid * .45 - .28 - dirt * .62) * 5 + .55, 0, 1); edge = np.minimum.reduce([X - x0, x0 + S - X, Z - z0, z0 + S - Z]); grass = np.maximum(grass, np.clip(1 - edge / 2.5, 0, 1)); tyre *= np.clip(.45 + fine * 1.1, 0, 1) * np.clip(edge / 2, 0, 1); oil *= np.clip(edge / 2, 0, 1)
    A = (np.stack([tyre, oil, grass], -1) * 31 + .5).astype(np.uint8) * 8; raw = b''.join(b'\x00' + A[y].tobytes() for y in range(N)); ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', N, N, 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw, 9)) + ch(b'IEND', b'')); print('地面遮罩', os.path.getsize(path) // 1024, 'KB')
