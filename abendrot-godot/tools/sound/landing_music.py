"""搶灘開場的配樂：把找來的曲子剪成剛好對上畫面的一段（assets/music/landing.ogg，或工作台要挑的候選）。
用法：python3 -I landing_music.py 下載資料夾 輸出資料夾 [只做哪些,逗號分開]        需要 numpy、scipy、ffmpeg
時間照 scripts/battle/landing.gd 實際演出來的（tests/landing-scene.gd 會印）：0.3 俾斯麥開砲、8.0 砲彈砸在岸上、10.3 座機感測器亮、15.6 岸砲還擊、19.1 旁邊的船中彈、
23.3 觸底、23.9 跳板鬆開、25.3 砸在沙灘上。配樂到 23.9 為止一路加強，之後只留餘音，25.3 由戰場曲接手。
出處寫在 assets/music/CREDITS.txt；全部是 CC0。"""
import pathlib, subprocess, sys
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt
SR = 44100; END = 23.9; LAST = 25.4
RISE = [(0, -16.5), (8, -15.5), (11.6, -15), (17, -13), (END, -11)]                  # 目標響度（分貝，只量手機喇叭放得出來的 300 赫茲以上）：和戰場曲差不多，再小就被艦砲和引擎蓋掉，等於沒有音樂
# 名稱：檔案、從原曲第幾秒開始、照目標響度拉多少（1＝完全照目標，0＝不動）、低音壓幾分貝（手機喇叭放不出來，只會吃掉音量）
CUTS = {
    'a': ('laments-of-the-war_1.mp3', 3.98, .8, 5),                                  # 原曲第 12 秒鼓進來，對上砲彈砸在岸上（8.0 秒）
    'b': ('adventure-intro-title-cinematic-epic_1.wav', 1.9, .9, 0),                # 原曲第 26 秒的最高點，對上跳板鬆開
    'c': ('war-horns_1.mp3', 13.1, .85, 11),                                           # 原曲最後一聲號角（37 秒）對上跳板鬆開
    'd': ('combat.ogg', 0, .95, 4),                                                   # 遊戲的戰場曲，像隔著船艙鋼板聽；跳板砸下才整個打開
}

def load(p, ss=0):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(ss), '-i', str(p), '-t', '32', '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
    return np.frombuffer(b, '<f4').reshape(-1, 2).astype(float)

def band(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=SR, output='sos'), x, axis=0)

def level(x, k):
    """照 RISE 調整響度：每 0.02 秒量一次，前後 1.2 秒平均，慢慢跟，曲子自己的強弱還在"""
    m = band(x, 'high', 300, 4); h = SR // 50; e = np.array([(m[i:i + h] ** 2).mean() for i in range(0, len(x) - h, h)]); w = np.hanning(121); w /= w.sum()
    db = 10 * np.log10(np.convolve(np.pad(e, 60, 'edge'), w, 'valid') + 1e-9); t = np.arange(len(db)) * h / SR
    want = np.interp(t, *zip(*RISE)); g = np.clip((want - db) * k, -10, 20)
    return x * 10 ** (np.interp(np.arange(len(x)) / SR, t, g)[:, None] / 20)

def muffle(x):
    """隔著鋼板：高音濾掉，越靠近岸邊開得越多"""
    out = np.zeros_like(x); t = np.arange(len(x)) / SR; steps = [(0, 420), (8, 560), (14, 760), (20, 1100), (END, 1700)]
    lows = [band(x, 'low', f, 3) for _, f in steps]
    for i, (a, _) in enumerate(steps):
        w = np.interp(t, [s[0] for s in steps], [float(i == j) for j in range(len(steps))]); out += lows[i] * w[:, None]
    return band(out, 'high', 70)

def soft(x):
    """尖峰超過 0.9 的地方先把那一小段壓低，再收掉剩下的一點點；整段用 tanh 硬壓會糊"""
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    w = SR // 100; need = np.minimum(1, .92 / np.maximum(maximum_filter1d(np.abs(x).max(1), 2 * w), 1e-6)); g = uniform_filter1d(need, w)
    return np.clip(x * g[:, None], -.95, .95)

def make(name, src):
    f, at, k, cut = CUTS[name]; x = load(src / f, at)[:int(LAST * SR)]; x = np.vstack([x, np.zeros((max(0, int(LAST * SR) - len(x)), 2))])
    if name == 'd': x = muffle(x)
    if cut: x = x - band(x, 'low', 170) * (1 - 10 ** (-cut / 20)) + band(x, 'high', 900) * .5
    x = level(x, k); n = int(END * SR); a = int(.02 * SR); x[:a] *= np.linspace(0, 1, a)[:, None]
    dry = x.copy(); fade = int(.12 * SR); dry[n - fade:n] *= np.linspace(1, 0, fade)[:, None] ** 1.5; dry[n:] = 0            # 音樂停在跳板鬆開的那一刻，只留空間的餘音
    rng = np.random.default_rng(7); tail = int(1.4 * SR); r = rng.standard_normal((tail, 2)) * np.exp(-np.arange(tail) / SR * 4.2)[:, None]; r = band(r, 'low', 3500); r /= np.sqrt((r ** 2).sum(0))
    hit = dry.copy(); hit[:n - int(.9 * SR)] = 0; wet = np.stack([fftconvolve(hit[:, c], r[:, c])[:len(x)] for c in (0, 1)], 1); x = dry + wet * .75
    x[-int(.1 * SR):] *= np.linspace(1, 0, int(.1 * SR))[:, None]; top = np.abs(x).max()
    return soft(x) if top > .9 else x

if __name__ == '__main__':
    src, out = map(pathlib.Path, sys.argv[1:3]); only = sys.argv[3].split(',') if len(sys.argv) > 3 else CUTS
    for c in only:
        x = make(c, src); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-i', '-', '-c:a', 'libvorbis', '-b:a', '96k', str(out / f'landing_{c}.ogg')], input=x.astype('<f4').tobytes(), check=True)
        m = band(x, 'high', 300); q = SR
        print(c, '每秒響度', ' '.join(f'{20 * np.log10(np.sqrt((x[i:i + q] ** 2).mean()) + 1e-6):.0f}' for i in range(0, len(x) - q // 3, q)), '｜手機聽得到', ' '.join(f'{20 * np.log10(np.sqrt((m[i:i + q] ** 2).mean()) + 1e-6):.0f}' for i in range(0, len(x) - q // 3, q)), '｜最高', round(float(np.abs(x).max()), 2))
