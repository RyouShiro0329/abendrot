"""搶灘開場的配樂（assets/music/landing.ogg，或工作台要挑的候選）：甲、丁把真的樂團錄音剪到對上畫面，乙、丙叫 landing_score.py 照畫面演奏；四首最後都在這裡調響度、收尾、存檔。
用法：python3 -I landing_music.py 錄音資料夾 取樣資料夾 輸出資料夾 [只做哪些,逗號分開]        需要 numpy、scipy、ffmpeg（要有 rubberband）
畫面時間：1.9 主砲齊射、2.8 遠景、8.4 岸上連續爆炸、10.2 座機開機（安靜）、13.4 岸砲開火、14.9 近失彈（耳鳴，音樂退到很遠）、17.5 灘頭看船隊、19.5 旁邊的船中彈、23.3 觸底、23.9 跳板鬆開（音樂停）、25.3 戰場曲接手。
錄音資料夾要有：
  mars.ogg     霍爾斯特〈火星，戰爭使者〉，美國空軍樂隊 1998 年錄音，公有領域。opengameart.org/content/holst-the-planets-suite 的「1. Mars.ogg」
  brahms1.mp3  布拉姆斯第一號交響曲第一樂章，Musopen 錄音，CC0。archive.org/details/MusopenKickstarterRecordings 的 Musopen DVD.zip"""
import pathlib, subprocess, sys
import numpy as np
from scipy.ndimage import minimum_filter1d
from scipy.signal import butter, fftconvolve, sosfilt
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import landing_score
SR = 44100; END = 23.9; LAST = 25.4; N = int(LAST * SR)
# 目標響度（分貝，只量手機喇叭放得出來的 300 赫茲以上）。跟著現場聲一起起伏：齊射打開、3 到 6 秒退下來、落彈再頂上去、座機開機和耳鳴收小、最後一路推到觸底
RISE = [(0, -21), (1.86, -20), (1.9, -13), (2.8, -13.5), (4.2, -17), (6.6, -16.5), (8.38, -15), (8.4, -12), (9.2, -13), (10.1, -16), (10.5, -22), (12.5, -21.5), (13.36, -19), (13.4, -12), (14.2, -14.5), (14.88, -14.5), (15, -22), (16.5, -20.5), (17.5, -18), (19.48, -15.5), (19.5, -13.5), (20.5, -14.5), (22, -13), (23.3, -10.5), (LAST, -10.5)]
# 重擊那一下推音量推桿：前 0.3 秒讓一點，打下去加幾分貝，0.6 秒退回
PUNCH = [(1.9, 4), (8.4, 5.5), (13.4, 3), (19.5, 3), (23.3, 3)]
# 耳鳴：低通濾波從很悶慢慢打開，剛炸的那一下音量也掉下去（秒、赫茲、分貝）
DULL = [(0, 20000, 0), (14.88, 20000, 0), (14.93, 520, -6), (15.3, 540, -5), (15.9, 700, -1), (16.5, 1300, 0), (17.5, 5000, 0), (18.2, 20000, 0)]
# 每一刀：檔案、原曲從哪秒到哪秒、放在第幾秒、速度、照目標響度拉多少（1＝完全照目標）、低音（170 赫茲以下）減幾分貝、淡入秒、淡出秒、結尾補多少大廳餘音
CUTS = {
    # 〈火星〉：開頭的木桿敲弦 → 再現部全體齊奏 → 退回木桿敲弦 → 中段那一聲大鑼大鼓 → 尾聲弦樂亂竄爬到最後四下，樂團自己停、廳堂自己收
    'a': [('mars.ogg', 7.37, 9.31, -.04, 1, .4, 9, .03, .06, 0), ('mars.ogg', 289.79, 298.46, 1.848, 1.03, .5, 5, .03, .1, .5), ('mars.ogg', 16.98, 20.2, 10.2, 1, .5, 9, .12, .1, 0),
          ('mars.ogg', 204.44, 207.3, 13.362, 1, .5, 14, .004, .9, 0), ('mars.ogg', 440.0, 450.95, 14.485, 1, .75, 9, .7, .3, 0)],
    # 布拉姆斯：屬音持續音 → 開頭的定音鼓重擊 → 樂句結尾收掉，只剩木管和撥弦 → 快板第一擊 → 漸強回到全奏 → 樂句結尾
    'd': [('brahms1.mp3', 105.5, 107.47, -.06, 1, .4, 7, .03, .06, 0), ('brahms1.mp3', .33, 6.13, 1.88, 1.015, .5, 5, .004, .04, 0), ('brahms1.mp3', 36.44, 42.2, 7.55, 1, .7, 7, .04, .25, 0),
          ('brahms1.mp3', 172.46, 175.3, 13.372, 1, .3, 3, .004, .5, 0), ('brahms1.mp3', 107.65, 114.3, 14.58, 1, .4, 6, .5, .06, 0), ('brahms1.mp3', 128.67, 133, 21.17, 1, .6, 7, .06, 1.4, 0)],
}
# 加重：大鑼大鼓那一聲只留沒有音高的部分（最低的鼓、最高的鑼），同一個樂團同一場錄音，疊在 8.4 和 23.3 底下（檔案、原曲秒數、放在第幾秒、倍數）
WEIGHT = {'a': [('mars.ogg', 204.44, 8.362, 1.1), ('mars.ogg', 204.44, 23.262, 1.1)]}

def band(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=SR, output='sos'), x, axis=0)

def load(p, a, b, tempo=1):
    """讀一段；要改速度就用 rubberband，音高不變"""
    f = [] if tempo == 1 else ['-af', f'rubberband=tempo={tempo}:transients=crisp:channels=together:pitchq=quality']
    r = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(b - a), '-i', str(p), '-map', '0:a', *f, '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
    return np.frombuffer(r, '<f4').reshape(-1, 2).astype(float)

def smooth(e): w = np.hanning(61); return np.convolve(np.pad(e, 30, 'reflect' if len(e) > 31 else 'edge'), w / w.sum(), 'valid')

def level(x, at, k):
    """照目標響度拉：量 300 赫茲以上，前後 1.2 秒平均。一刀一刀分開調，前一刀的響度不會漏到下一刀；k 小於 1，樂團自己的強弱還在"""
    m = band(x, 'high', 300, 4); h = SR // 50; e = np.array([(m[i:i + h] ** 2).mean() for i in range(0, max(1, len(x) - h), h)]); t = np.arange(len(e)) * h / SR
    want = np.interp(t + at, *zip(*RISE)); off = 10 * np.log10(smooth(10 ** (want / 10)) / (smooth(e) + 1e-9)); base = np.median(off)
    off[t + at > END - .5] = off[max(0, np.searchsorted(t + at, END - .5) - 1)]                                                     # 樂團停手之後推桿不再動，餘音自己消失
    return x * 10 ** (np.interp(np.arange(len(x)) / SR, t, base + (off - base) * k)[:, None] / 20)

def punch(x):
    t = np.arange(len(x)) / SR; g = np.zeros(len(x))
    for at, p in PUNCH: g += np.interp(t, [at - .3, at - .03, at - .012, at + .08, at + .6], [0, -p * .7, p * .5, p * .5, 0])
    return x * 10 ** (g[:, None] / 20)

def cuts(name, src):
    out = np.zeros((N + SR * 4, 2))
    for f, a, b, at, tempo, k, low, fi, fo, tail in CUTS[name]:
        x = load(src / f, a, b, tempo); x = level(x - band(x, 'low', 170) * (1 - 10 ** (-low / 20)), at, k); i, o = int(fi * SR), int(fo * SR)
        x[:i] *= np.sin(np.linspace(0, np.pi / 2, i))[:, None]; x[-o:] *= np.cos(np.linspace(0, np.pi / 2, o))[:, None]                  # 等功率交叉淡化
        if tail: w = x.copy(); w[:-SR] = 0; ir = landing_score.hall(); x = np.vstack([x, np.zeros((2 * SR, 2))]) + tail * np.stack([fftconvolve(w[:, c], ir[:, c])[:len(x) + 2 * SR] for c in (0, 1)], 1)
        s = int(at * SR); x = x[max(0, -s):]; s = max(0, s); out[s:s + len(x)] += x[:len(out) - s]
    for f, a, at, g in WEIGHT.get(name, ()):
        x = load(src / f, a, a + 2.6); x = band(x, 'low', 85) + band(x, 'high', 1800) * 2.2; x *= g * np.cos(np.linspace(0, np.pi / 2, len(x)))[:, None]; s = int(at * SR); x = x[:int((END + .05) * SR) - s]; x[-2000:] *= np.linspace(1, 0, 2000)[:, None]; out[s:s + len(x)] += x
    return out[:N]

def dull(x):
    """近失彈之後的耳鳴：幾個低通濾波的版本依時間交叉淡化"""
    t = np.arange(len(x)) / SR; at, hz, db = zip(*DULL); f = np.interp(t, at, np.log(hz)); grid = np.log([420, 650, 1000, 1700, 3000, 6000, 20000]); out = np.zeros_like(x)
    a, b = int(14.5 * SR), int(18.5 * SR)
    for i, g in enumerate(grid):
        w = np.interp(f, grid, np.eye(len(grid))[i]); w[f <= grid[0]] = i == 0
        out += (x if i == len(grid) - 1 else np.vstack([np.zeros((a, 2)), band(x[a:b], 'low', np.exp(g), 2), np.zeros((len(x) - b, 2))])) * w[:, None]
    return out * 10 ** (np.interp(t, at, db)[:, None] / 20)

def limit(x, top=.86):
    """鼓的尖峰先柔和地削圓（超過 0.6 才開始，聽不出來），剩下的先看 6 毫秒把那一小段壓低，再用 0.12 秒慢慢放開"""
    a = np.abs(x); x = np.sign(x) * np.where(a > .6, .6 + .55 * np.tanh((a - .6) / .55), a)
    n = int(.006 * SR); need = np.minimum(1, top / np.maximum(np.abs(x).max(1), 1e-6)); g = minimum_filter1d(need, 2 * n + 1); r = np.exp(-32 / (.12 * SR)); q = np.empty_like(g); v = 1.
    for i in range(0, len(g), 32): v = min(g[i:i + 32].min(), 1 - (1 - v) * r); q[i:i + 32] = v
    w = np.hanning(n); q = np.convolve(np.pad(minimum_filter1d(q, n), n // 2, 'edge'), w / w.sum(), 'same')[n // 2:n // 2 + len(x)]
    return np.clip(x * q[:, None], -.9, .9)

def make(name, src, samples):
    x = cuts(name, src) if name in CUTS else level(landing_score.play(name, samples)[:N], 0, .55)
    x = punch(band(dull(x), 'high', 32))
    x[:400] *= np.linspace(0, 1, 400)[:, None]; x[-int(.35 * SR):] *= np.linspace(1, 0, int(.35 * SR))[:, None] ** 2
    return limit(x)

def save(x, path):
    """存成 ogg 再讀回來量：壓縮之後尖峰會長高，超過 0.95 就整體降一點重存"""
    for _ in range(4):
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-i', '-', '-c:a', 'libvorbis', '-b:a', '96k', str(path)], input=x.astype('<f4').tobytes(), check=True)
        y = load(path, 0, LAST); top = np.abs(y).max()
        if top <= .95: break
        x = x * .94 / top
    m = band(y, 'high', 300, 4); f = lambda y: ' '.join(f'{20 * np.log10(np.sqrt((y[i:i + SR] ** 2).mean()) + 1e-6):.0f}' for i in range(0, len(y) - SR // 3, SR))
    print(path.name, '每秒響度', f(y), '｜手機聽得到', f(m), '｜最高', round(float(top), 2))

if __name__ == '__main__':
    src, samples, out = map(pathlib.Path, sys.argv[1:4]); out.mkdir(parents=True, exist_ok=True)
    for c in sys.argv[4].split(',') if len(sys.argv) > 4 else 'abcd': save(make(c, src, samples), out / f'landing_{c}.ogg')
