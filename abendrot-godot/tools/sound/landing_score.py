"""搶灘開場配樂乙、丙的樂譜與演奏：自己作曲，用真人演奏的樂器取樣照畫面一拍一拍排出來。由 landing_music.py 呼叫，調響度、收尾、存檔都在那裡。
取樣資料夾是三個 npm 套件解開的樣子（都是 VSCO-2 CE 與 VCSL 的錄音，CC0）：tiny-orchestra 0.2.0、@minicut/music-samples-1 與 -2 1.0.0。
做法：同一個音由兩三組人演奏（用不同的取樣、音準差幾音分、時間差幾毫秒、左右分開坐），照樂團座位擺位置，再一起送進同一個大廳的殘響；速度用「第幾拍落在第幾秒」的表格對畫面。"""
import json, pathlib, re, subprocess
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.signal import butter, fftconvolve, sosfilt
SR = 44100; END = 23.9; LAST = 25.4
NAMES = dict(zip('C C# D D# E F F# G G# A A# B'.split(), range(12)))
# 樂器：檔案位置、座位（-1 最左、1 最右）、直接聲、送進殘響的量、整體分貝
KIT = {
    'vn': ('Violin Section/susVib/', -.6, 1, .35, -2), 'va': ('samples/violas/', .1, 1, .35, -1), 'vc': ('Cello Section/susvib/', .45, 1, .3, 0), 'cb': ('samples/basses/', .7, 1, .3, 0),
    'spic': ('Cello Section/spic/', .4, 1, .16, 4), 'pizz': ('samples/celliPizz/', .45, 1, .4, 4),
    'hn': ('F Horn/sus/', -.4, .85, .5, 5), 'tb': ('Tenor Trombone/sus/', .35, .9, .4, 6), 'tu': ('Tuba/sus/', .5, .9, .4, 5), 'tp': ('samples/trumpet/', .15, .85, .45, 2),
    'timp': ('samples/timpani/', -.15, 1, .4, 6), 'roll': ('samples/timpaniRoll/', -.15, .9, .45, 4), 'bd': ('drums/bass/', .1, 1, .4, 5), 'cym': ('samples/cymbal/', -.3, .8, .4, 0),
    'tick': ('Woodblock/', -.08, 1, .1, 8), 'pno': ('Upright Piano/', -.5, .8, .5, 5)}

def band(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=SR, output='sos'), x, axis=0)

def hall(seed=3):
    """大廳的脈衝響應：先是十幾個牆面反射，再是越高頻越快消失的餘音"""
    rng = np.random.default_rng(seed); n = int(2.6 * SR); t = np.arange(n) / SR; ir = np.zeros((n, 2))
    for lo, hi, rt, g in ((40, 250, 2.3, .9), (250, 1200, 2.1, 1), (1200, 4000, 1.5, .8), (4000, 11000, .8, .5)):
        ir += band(rng.standard_normal((n, 2)), 'band', (lo, hi)) * (np.exp(-6.9 * t / rt) * np.clip((t - .018) / .05, 0, 1))[:, None] * g
    for _ in range(14): d = rng.uniform(.011, .085); ir[int(d * SR), rng.integers(2)] += rng.choice((-1, 1)) * 9 * np.exp(-d * 18)
    return ir / np.sqrt((ir ** 2).sum(0))

def f0(x, guess):
    """取樣實際的音高（自相關），用來把每個取樣調準"""
    n = len(x); a = np.fft.irfft(np.abs(np.fft.rfft(x * np.hanning(n), 2 * n)) ** 2); lag = np.arange(int(SR / guess / 1.12), int(SR / guess * 1.12) + 2); i = lag[a[lag].argmax()]; y = a[i - 1:i + 2]
    return SR / (i + (y[0] - y[2]) / (2 * (y[0] - 2 * y[1] + y[2]) + 1e-12))

class Band:
    """樂團：讀取樣、照座位擺、送殘響"""
    def __init__(s, root, seed):
        s.files = sorted(pathlib.Path(root).rglob('*.*')); s.meta = json.loads(next(p for p in s.files if p.name == 'manifest.json').read_text())['instruments']; s.zone = {}; s.rng = np.random.default_rng(seed); s.turn = 0
        n = int((LAST + 6) * SR); s.dry = np.zeros((n, 2)); s.wet = np.zeros((n, 2))

    def zones(s, k):
        if k in s.zone: return s.zone[k]
        out = []; where = KIT[k][0]
        for p in s.files:
            if where not in str(p) or p.suffix not in ('.wav', '.mp3'): continue
            x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', str(p), '-t', '13', '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout, '<f4').reshape(-1, 2).astype(float)
            mono = np.abs(x.mean(1)); on = max(0, int(np.argmax(mono > .1 * mono.max())) - 60); g = re.search(r'_([A-G]#?)(\d)_(?:v(\d))', p.name); midi, layer = 60., 1
            if g: midi = NAMES[g[1]] + 12 * (int(g[2]) + 2); layer = int(g[3])
            elif 'tiny' in str(p):
                e = next(e for i in s.meta.values() for e in i['samples'] if str(p).endswith(e['file'])); midi = e.get('midi') or 60; layer = 2 if e.get('vel', 1) == 1 else 1
                if k in ('timp', 'roll'): midi += e['tune'] / 100
                if 'loopStart' in e: a, b = int(e['loopStart'] * SR), int(e['loopEnd'] * SR); x = np.vstack([x[:b]] + [x[a:b]] * 5)
            elif k == 'pno': midi = 21 + int(re.search(r'_(\d+)\.', p.name)[1])
            held = k in ('vn', 'va', 'vc', 'cb', 'hn', 'tb', 'tu', 'tp', 'roll')
            if held and k != 'roll' or k in ('spic', 'pizz'):
                a, b = (int(.5 * SR), int(1.4 * SR)) if held else (int(.05 * SR), int(.35 * SR)); f = 440 * 2 ** ((midi - 69) / 12); midi += np.clip(12 * np.log2(f0(x[on + a:on + b].mean(1), f) / f), -.8, .8)
            w = int(.25 * SR); e = np.cumsum(np.r_[0, (x ** 2).mean(1)]); loud = np.sqrt((e[w:] - e[:-w]).max() / w) if not held else np.sqrt((x[on + int(.4 * SR):on + int(2.2 * SR)] ** 2).mean())
            if k in ('bd', 'timp'): x = x + band(x, 'high', 260) * 1.6                                                                    # 鼓皮的敲擊聲加強，手機喇叭才聽得到鼓
            if k in ('spic', 'vn', 'va', 'vc', 'tb', 'tp', 'hn'): x = x + band(x, 'high', 1300) * .7                                     # 弓的摩擦、銅管的邊緣：坐在大廳前排聽的亮度
            out.append(dict(x=x / loud * .1, on=on, midi=midi, layer=layer, name=p.name))
        s.zone[k] = out; return out

    def pick(s, k, m, v, n):
        """音高最近的 n 個取樣；用力就挑大聲演奏的那一層"""
        z = s.zones(k); layers = sorted({q['layer'] for q in z}); want = layers[min(len(layers) - 1, int(v * len(layers)))]
        near = sorted(z, key=lambda q: abs(q['midi'] - m) + 3 * abs(q['layer'] - want) + s.rng.uniform(0, .5) * (k == 'spic')); return near[:n]

    def read(s, q, m, n, skip=0., cents=0.):
        """照音高快慢讀取樣（三次內插）；不夠長就接回中段，接點交叉淡化"""
        x = q['x']; rate = 2 ** ((m - q['midi'] + cents / 100) / 12); need = int(n * rate) + int(skip * SR) + q['on'] + 8
        while len(x) < need:
            w = int(.35 * SR); a = min(int(len(x) * .3), int(1.2 * SR)); e = np.sin(np.linspace(0, np.pi / 2, w))[:, None]; cut = int(len(x) * .92); x = np.vstack([x[:cut - w], x[cut - w:cut] * e[::-1] + x[a:a + w] * e, x[a + w:cut]])
        return cubic(x, q['on'] + skip * SR + np.arange(n) * rate)

    def put(s, k, x, t, db=0., pan=0., wet=1.):
        _, seat, dry, send, trim = KIT[k]; p = np.clip(seat + pan, -1, 1); g = 10 ** ((db + trim) / 20); w = .55                                          # 取樣本來就是立體聲：先收窄再擺到座位上
        l = x[:, 0] * (.5 + w / 2) + x[:, 1] * (.5 - w / 2); r = x[:, 1] * (.5 + w / 2) + x[:, 0] * (.5 - w / 2); y = np.stack([l * np.cos((p + 1) * np.pi / 4), r * np.sin((p + 1) * np.pi / 4)], 1) * 1.41 * g
        a = int(t * SR)
        if a < 0: y = y[-a:]; a = 0
        y = y[:max(0, len(s.dry) - a)]; s.dry[a:a + len(y)] += y * dry; s.wet[a:a + len(y)] += y * send * wet

    def hold(s, k, m, t, d, v=.7, shape=None, att=.03, rel=.3, n=2, skip=0., db=0., trem=0.):
        """長音。v：力度 0 到 1；shape：[(佔全長的幾分之幾, 分貝)]；trem：弓在弦上快速來回的深淺"""
        L = int((d + rel) * SR); a, r = max(8, int(att * SR)), int(rel * SR); e = np.ones(L); e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2; e[-r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2; way = np.interp(np.arange(L) / (d * SR), *zip(*(shape or ((0, 0),))))
        soft = np.clip((-way - 2) / 12, 0, 1) if way.max() - way.min() >= 10 else None                                                     # 由弱吹到強：音色也要跟著從弱奏那層換到強奏那層，不是只有變大聲
        for i, q in enumerate(s.pick(k, m, v, n)):
            late = abs(s.rng.normal(0, .012)) * (i > 0); start = skip + s.rng.uniform(0, .5) * (skip > 0); cents = s.rng.normal(0, 5); x = s.read(q, m, L, start, cents)
            if soft is not None: x = x * np.cos(soft * np.pi / 2)[:, None] + s.read(s.pick(k, m, .1, n)[i], m, L, start, cents) * np.sin(soft * np.pi / 2)[:, None]
            g = e * 10 ** (way / 20) * (s.shake(L, trem) if trem else 1)
            s.put(k, x * g[:, None], t + late, -26 * (1 - v) + db - 10 * np.log10(n), s.rng.uniform(-.12, .12) + (i - (n - 1) / 2) * .22)

    def shake(s, L, deep):
        """顫弓：一秒十二三下，每一下的長短輕重都不一樣"""
        gaps = s.rng.normal(.078, .007, int(L / SR / .06) + 4); at = np.cumsum(gaps) - s.rng.uniform(0, .08); lo = np.repeat(1 - deep * s.rng.uniform(.6, 1.1, len(at)), 1); t = np.arange(L) / SR
        px = np.stack([at, at + .02], 1).ravel(); py = np.stack([lo, s.rng.uniform(.85, 1.1, len(at))], 1).ravel(); return np.interp(t, px, py)

    def bow(s, m, t, v=.6, db=0., d=.32, pan=0., n=2):
        """短弓：上弓下弓輪流，每一下力度、時間都差一點。弦要 25 毫秒才咬住，所以提早拉"""
        s.turn += 1; z = [q for q in s.pick('spic', m, v, 8) if f'RR{s.turn % 2 + 1}' in q['name']][:n]
        for i, q in enumerate(z):
            L = int(d * SR); x = s.read(q, m, L, 0, s.rng.normal(0, 6)); e = np.ones(L); r = int(d * .5 * SR); e[-r:] = np.cos(np.linspace(0, np.pi / 2, r)) ** 2
            s.put('spic', x * e[:, None], t - .025 + s.rng.normal(0, .005) + i * .004, -24 * (1 - v) + db + s.rng.normal(0, .9) - 10 * np.log10(n), pan + (i - .5) * .3)

    def hit(s, k, t, v=1., m=None, db=0., pick=None, d=6., rel=.4, skip=0.):
        """打擊樂、撥弦、鋼琴"""
        z = s.zones(k); z = [q for q in z if pick in q['name']] if pick else z; q = min(z, key=lambda q: abs(q['midi'] - m) + s.rng.uniform(0, .8)) if m else z[s.rng.integers(len(z))]
        L = int(min(d, (len(q['x']) - q['on']) / SR / 2 ** (((m or q['midi']) - q['midi']) / 12) - skip - .02) * SR); x = s.read(q, m or q['midi'], L, skip, s.rng.normal(0, 4)); r = min(L, int(rel * SR)); x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r))[:, None] ** 2
        s.put(k, x, t, -24 * (1 - v) + db)

    def climb(s, t0, t1, pitch, dyn, low=40, high=96, mid=70, wide=11, trem=.35):
        """永遠爬不完的弦樂（謝巴德音階）：同一條往上滑的線疊在好幾個八度，最低的慢慢進來、最高的慢慢淡掉。每條線切成小段，換到最近的取樣，段與段交叉淡化"""
        step, w = .7, 1.4; L = int(w * SR); fade = np.sin(np.linspace(0, np.pi, L)); u = np.arange(L) / SR
        for t in np.arange(t0 - step, t1, step):
            for o in range(9):
                p = pitch(t + u); base = p[0] % 12 + 12 * o; line = p - p[0] + base; c = line[L // 2]
                if not low <= c <= high: continue
                g = np.exp(-.5 * ((c - mid) / wide) ** 2) * 10 ** (dyn(t + w / 2) / 20); k = 'vn' if c > 60 else 'va' if c > 52 else 'vc'
                for i, q in enumerate(s.pick(k, c, .9, 2)):
                    rate = 2 ** ((line - q['midi'] + s.rng.normal(0, 6) / 100) / 12); pos = q['on'] + s.rng.uniform(.8, 2.6 if k == 'va' else 5) * SR + np.cumsum(rate); pos = np.minimum(pos, len(q['x']) - 4)
                    s.put(k, cubic(q['x'], pos) * (fade * g * s.shake(L, trem) * (np.arange(L) / SR + t > t0) * .7)[:, None], t, 0, s.rng.uniform(-.2, .2) + (i - .5) * .5)

    def done(s):
        """跳板鬆開就全體停手，只剩大廳的餘音"""
        g = np.interp(np.arange(len(s.dry)) / SR, [0, END - .05, END], [1, 1, 0])[:, None]; ir = hall(); wet = np.stack([fftconvolve(s.wet[:, c] * g[:, 0], ir[:, c])[:len(s.dry)] for c in (0, 1)], 1)
        return (s.dry * g + wet)[:int(LAST * SR)]

def cubic(x, p):
    i = np.clip(p.astype(int), 1, len(x) - 3); f = (p - i)[:, None]; a, b, c, d = x[i - 1], x[i], x[i + 1], x[i + 2]
    return b + .5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))

def curve(*pts): return lambda t: np.interp(t, *zip(*pts))

def boom(o, t, v, brass, d=1., cym=0., tail=((0, 0), (.25, -7), (1, -16)), timp=48):
    """全體重擊：大鼓、定音鼓、鋼琴最低音、低音弦樂重弓、銅管。銅管起音比鼓慢，提早一點點吹"""
    o.hit('bd', t - .004, v, pick='fff', db=5); o.hit('timp', t, v, timp, db=5); o.hit('timp', t + .003, v - .1, 43, db=2); o.hit('pno', t, v, 24, db=-4, d=3); o.hit('pno', t, v - .1, 31, db=-6, d=3)
    for m in (36, 48): o.bow(m, t, 1, 3, .5)
    for m in brass:
        k = 'tu' if m < 44 else 'tb' if m < 59 else 'hn'; o.hold(k, m, t - .03, d, v, tail, .012, .35, 2 if k != 'tu' else 1, db=1 if k != 'tu' else -1)
    if cym: o.hit('cym', t, cym, pick='crash', db=-3)

def tension(o):
    """乙「緊張」：懷錶滴答、低音弦樂短弓固定節奏、一直往上爬的弦樂、低音銅管重擊。每拍 0.5 秒，1.9、8.4、13.4、14.9 都剛好在拍點上；最後一段一路加快"""
    T = PchipInterpolator(*zip((-3.8, 0), (0, 1.9), (13, 8.4), (23, 13.4), (26, 14.9), (30.6, 17.25), (35, 19.5), (39.1, 21.5), (43, 23.3), (44.4, 23.9), (48, 25.5)))
    # 懷錶
    for i in np.arange(-7, 88):
        b = i / 2; c = .84 if b < 0 or 16.5 <= b < 23 else .32 if b < 35 else .4
        for j in ((0, .5) if b >= 35 else (0,)):                                                                                             # 擒縱輪一下其實是兩小聲：先碰到，再卡住
            t = T(b + j / 2) + o.rng.normal(0, .0015)
            for late, soft in ((-.013, .3), (0, 0)): o.hit('tick', t + late, c - soft + o.rng.normal(0, .02), 80 if i % 2 else 85, pick='pp_rr1' if i % 2 else 'pp_rr3', d=.07, rel=.05)
    # 短弓固定節奏：3+3+2，重音往上一個半音一個半音爬
    top = curve((-4, 51), (0, 51), (13, 57), (23, 54), (26, 55), (35, 60), (43, 67))
    force = curve((-4, .56), (-.3, .64), (0, .78), (4, .8), (9, .86), (12.9, .95), (13, .86), (15, .8), (16.4, .62), (23, .86), (26, .7), (31, .72), (35, .86), (43, 1))
    for i in range(-14, 44 * 4):
        b = i / 4
        if 16.4 < b < 23 or b >= 44.2 or b in (12.75, 34.75, 42.75): continue                                                                  # 重擊前空一格，打下去才大
        p = i % 8; acc = p in (0, 3, 6); hi = int(round(top(b - b % 2))); v = force(b) * (1 if acc else .68); t = T(b)
        o.bow(hi if acc else 48, t, v, 2, .24 if acc else .18)
        if acc or b > 13: o.bow(36, t, v * .95, 0, .24, .25)
        if b >= 1.75: o.bow((hi if acc else 48) + 12, t, v * .92, -2 if b < 9 else 0, .2, -.35)
        if b >= 31 or 9.5 <= b < 13: o.bow((hi + 12 if p in (0, 1, 3, 4, 6) else 55) + (7 if b >= 35 else 0), t, v * .9, -2, .18, -.9)
    # 往上爬的弦樂：23.3 秒剛好爬到 G
    speed = curve((0, .75), (8.4, 1.05), (13.4, .8), (16.5, 1), (19.5, 1.5), (23.3, 2.2), (26, 2.2)); g = np.arange(0, 27, .01); path = np.cumsum(speed(g)) * .01; path += 79 - np.interp(23.3, g, path) + 1200
    o.climb(0, 24.2, lambda t: np.interp(t, g, path), curve((0, -5), (1.9, -7), (2.8, -4), (6.6, -1), (8.4, 0), (10.1, -5), (10.4, -9), (12.4, -8), (13.4, -5), (14.9, -7), (17.5, -5), (19.5, -2), (23.3, 3)))
    # 低音長音墊底
    for a, d in ((0, 1.9), (10.2, 3.2)): o.hold('cb', 36, a, d, .75, ((0, -3), (.6, -1), (1, 4)), .25); o.hold('vc', 48, a, d, .7, ((0, -4), (.6, -1), (1, 5)), .3, trem=.6); o.hold('va', 49, a, d, .68, ((0, -8), (.6, -3), (1, 5)), .4, trem=.6)
    # 重擊
    boom(o, T(0), .95, (36, 43, 48, 49), 1.0); boom(o, T(1.75), .85, (36, 48, 55, 60, 61), 2.2, .5, ((0, 0), (.15, -8), (.7, -5), (1, -14)))
    for b, v, c in ((13, 1, .55), (14, .8, 0), (14.75, .7, 0)): boom(o, T(b), v, (36, 42, 48, 54, 60) if b == 13 else (36, 48), .8, c)
    boom(o, T(23), 1, (37, 43, 49, 55, 61), 1.4, .6); boom(o, T(26), .9, (36, 43, 48), 1.); boom(o, T(35), .95, (39, 46, 51, 58, 63), .9, .6)
    # 心跳
    for b in (17, 19, 21): o.hit('bd', T(b), .72, pick='mp', db=3); o.hit('bd', T(b + .55), .6, pick='mp', db=3)
    # 定音鼓：重擊前的墊步與推進
    for b, v in ((-1, .35), (-.5, .45), (-.25, .55)): o.hit('timp', T(b), v, 48, db=2)
    for i, b in enumerate(np.concatenate([np.arange(9.5, 12, .5), np.arange(12, 13, .25)])): o.hit('timp', T(b), .45 + .035 * i, 48 if i % 2 else 43, db=2)
    for i, b in enumerate(np.concatenate([np.arange(31, 35, 1), np.arange(35.5, 39, .5), np.arange(39, 43, .25)])): o.hit('timp', T(b), .5 + .014 * i, 43 if i % 3 else 48, db=2)
    # 低音銅管：岸砲開火前的不祥、最後一段一步一步往上推
    for k, m in (('tu', 37), ('tb', 44), ('tb', 49), ('hn', 55)): o.hold(k, m, 11.9, 1.5, .9, ((0, -22), (.5, -13), (1, 0)), .25, .08)
    chords = ((9.5, 13, (43, 48, 54)), (31, 33, (36, 43, 51, 55)), (33, 35, (37, 44, 53, 56)), (35, 37, (39, 46, 54, 58, 63)), (37, 39, (40, 47, 55, 59, 64)), (39, 41, (41, 48, 56, 60, 65)), (41, 42, (42, 48, 57, 60, 66)), (42, 43, (42, 51, 57, 63, 66)))
    for i, (a, b, c) in enumerate(chords):
        for m in c: k = 'tu' if m < 43 else 'tb' if m < 59 else 'hn'; o.hold(k, m, T(a) - .03, T(b) - T(a), .62 + .045 * i, ((0, 0), (.3, -4), (1, 3)), .03, .12, 2 if k != 'tu' else 1)
    # 最高點：屬和弦加降二級音，不解決，留給戰場曲
    boom(o, T(43), 1, (31, 43, 50, 55, 56, 62, 65), .7, .85, ((0, 0), (.3, -2), (1, 0)), 43)
    for m in (67, 74, 77, 80, 86): o.hold('vn', m, T(43) - .06, .8, .95, None, .05, .2, 2, .3, trem=.4)
    o.hit('cym', T(43) - 3.25, .8, pick='swell', db=7)

def grief(o):
    """丙「悲壯」：C 小調，法國號與長號的主題壓在弦樂固定節奏上，大鼓、定音鼓像遠近的砲聲。每拍約 0.8 秒，8.4、13.4、14.9、19.5、23.3 都在拍點上"""
    T = PchipInterpolator(*zip((-2.34, 0), (0, 1.9), (8, 8.4), (14, 13.4), (16, 14.9), (19, 17.2), (22, 19.5), (27, 23.3), (27.8, 23.9), (30, 25.5)))
    # 和聲：第幾拍起、低音、弦樂和弦。能用小三和弦就不用大三和弦，主題往上走也不會變成凱旋
    harmony = ((-2.5, 36, (55, 60, 63)), (0, 36, (55, 60, 63)), (2, 44, (56, 60, 63)), (3, 46, (55, 58, 62)), (4, 39, (55, 60, 63)), (5.5, 44, (56, 60, 65)), (6, 43, (55, 60, 63)), (7, 43, (55, 59, 62)), (8, 44, (56, 60, 63)), (9, 41, (56, 60, 62)),
               (14, 43, (55, 56, 62)), (16, 36, (55, 60, 62)), (19, 36, (55, 60, 63)), (20.5, 38, (56, 59, 65)), (21, 39, (60, 63, 67)), (22, 41, (56, 61, 68)), (23, 43, (58, 62, 70)), (24, 44, (60, 65, 72)), (25, 45, (60, 66, 72)), (26, 47, (62, 65, 74)), (27, 36, (60, 63, 67)))
    ends = [h[0] for h in harmony[1:]] + [28]
    force = curve((-2.5, .62), (-.1, .68), (0, .7), (7, .72), (8, .8), (10, .55), (14, .8), (16, .6), (19, .7), (22, .82), (27, 1))
    for (a, bass, c), b in zip(harmony, ends):
        b = min(b, 10.1) if a == 9 else b
        for i in np.arange(np.ceil(a * 4), b * 4):                                                                                         # 固定節奏：一長兩短
            q = i / 4; p = i % 4
            if p == 1 or q >= 27.7: continue
            t = T(q); v = force(q) * (1 if p == 0 else .78); lo = bass + 12 if bass < 42 else bass
            o.bow(lo, t, v, 5, .42 if p == 0 else .28); o.bow(c[0 if p == 0 else int(p) - 1], t, v * .92, 2, .28, -.2); o.bow(c[1] if p != 3 else c[2], t, v * .9, 2, .26, -.75)
            if p == 0: o.bow(lo - 12, t, v, 4, .45, .3)
        v = force(a); d = T(b) - T(a)
        o.hold('cb', bass, T(a) - .05, d, v, None, .07, .25, db=2); o.hold('vc', bass + 12, T(a) - .05, d, v, None, .06, .25, db=2)
        if a >= 1.9 or a == 0:
            for m in c: o.hold('vn' if m > 57 else 'va', m + 12 if a < 14 or a > 18 else m, T(a) - .08, d, v * .95, ((0, -3), (.5, 0), (1, -1)), .1, .3, 2, .25, 4, .3)
    # 主題：法國號四把齊奏，長號低八度
    tune = ((-1, 55, .5, .62), (-.5, 58, .5, .68), (0, 60, 1.5, .8), (1.5, 62, .5, .75), (2, 63, 1, .82), (3, 62, 1, .78), (4, 67, 1.5, .88), (5.5, 65, .5, .8), (6, 63, 1, .82), (7, 62, 1, .8), (8, 60, 1.6, .9),
            (17.5, 55, .5, .55), (18, 60, .5, .6), (18.5, 62, .5, .65), (19, 63, 1.5, .85), (20.5, 65, .5, .82), (21, 67, 1, .86), (22, 68, 1, .92), (23, 70, 1, .92), (24, 72, 1.5, .95), (25.5, 72, .5, .93), (26, 74, 1, .97), (27, 75, 1, 1))
    for b, m, d, v in tune:
        t, L = T(b) - .035, (T(b + d) - T(b)) * .97; s = ((0, 0), (.2, -2), (.7, 0), (1, -3)) if d >= 1 else None
        o.hold('hn', m, t, L, v, s, .02, .18, 3, 0, 3)
        if b >= 0: o.hold('tb', m - 12, t, L, v, s, .02, .18, 2, 0, 0)
        if b >= 19: o.hold('tp', m, t, L, v * .95, s, .02, .18, 1, 0, -5); o.hold('vn', m + 12, t - .04, L, v, None, .06, .2, 2, .3, 4, .3)
    # 銅管低音
    for (a, bass, c), b in zip(harmony, ends):
        if 0 <= a < 9 or a >= 19: o.hold('tu', bass, T(a) - .03, (T(b) - T(a)) * .95, force(a), ((0, 0), (.3, -4), (1, -5)), .02, .2, 1, 0, -2); o.hold('tb', c[0] if c[0] < 57 else c[0] - 12, T(a) - .03, (T(b) - T(a)) * .95, force(a) * .9, ((0, 0), (.3, -4), (1, -4)), .02, .2, 1, 0, -3)
    # 砲聲
    for b, v, big in ((0, .95, 1), (1.1, .6, 0), (4, .7, 0), (8, 1, 1), (8.62, .8, 0), (9.3, .7, 0), (14, 1, 1), (16, .85, 0), (19, .75, 0), (22, .95, 1), (24, .8, 0), (26, .85, 0), (27, 1, 1)):
        o.hit('bd', T(b) - .004, v, pick='fff' if big else 'ff_1', db=5); o.hit('timp', T(b), v, 48 if b not in (14,) else 43, db=5)
        if big: o.hit('timp', T(b), v - .08, 43, db=3); o.hit('pno', T(b), v, 24, db=-4, d=3)
    for b in (8, 22, 27): o.hit('cym', T(b), .55 if b < 27 else .85, pick='crash', db=-3)
    for b, v in ((-2, .3), (-1, .36), (-.5, .42), (-.25, .5), (2, .5), (3, .5), (3.5, .45), (5.5, .5), (6, .52), (7, .6), (7.5, .66), (7.75, .72), (20, .55), (20.5, .5), (21, .6), (21.5, .62), (21.75, .7), (23, .7), (23.5, .66), (25, .75), (25.5, .75)): o.hit('timp', T(b), v, 48 if b % 1 == 0 else 43, db=3)
    for i, b in enumerate(np.arange(26, 27, .125)): o.hit('timp', T(b), .66 + i * .04, 43, db=2)
    o.hit('cym', T(27) - 3.25, .8, pick='swell', db=7)
    # 座機開機：只剩心跳、撥弦、低音長音
    for b in (10.5, 11.5, 12.5): o.hit('bd', T(b), .72, pick='mp', db=3); o.hit('bd', T(b) + .27, .6, pick='mp', db=3); o.hit('pizz', T(b), .85, 36, d=1.5); o.hit('pizz', T(b), .8, 48, d=1.5); o.hit('pizz', T(b + .5), .72, 43, d=1.2)
    o.hold('cb', 36, 10., 3.4, .75, ((0, -4), (.6, -1), (1, 4)), .4); o.hold('vc', 48, 10.2, 3.2, .62, ((0, -4), (.6, -1), (1, 4)), .5, trem=.5); o.hold('va', 55, 10.2, 3.2, .75, ((0, -4), (1, 4)), .5, trem=.5)
    # 岸砲：降二級和弦從很弱推上來，撞在屬音上
    for k, m in (('tu', 37), ('tb', 44), ('tb', 53), ('hn', 56), ('hn', 61)): o.hold(k, m, 11.9, 1.5, .9, ((0, -22), (.5, -13), (1, 0)), .25, .08)
    for m in (43, 50, 55, 56, 62): o.hold('tb' if m < 57 and m > 42 else 'hn', m, T(14) - .03, 1.4, 1, ((0, 0), (.3, -5), (1, -12)), .012, .4, 2)
    for m in (75, 72, 67, 63): o.hold('hn' if m < 70 else 'tp', m, T(27) - .03, .8, 1, None, .012, .2, 2, 0, -4)

def play(name, samples):
    o = Band(samples, 11 if name == 'b' else 12); (tension if name == 'b' else grief)(o); return o.done()
