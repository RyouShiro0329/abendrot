"""剪音效共用的工具：下載 CC0 錄音、切段、變速、接循環、存檔。mix_engines.py（引擎聲）與 mix_effects.py（其他音效）都用它。
來源寫法：「dev/187678」「eval/179349」＝FSD50K（Freesound 的授權整理版）；「148840_2676248」＝Freesound 的試聽檔（編號_作者編號）。"""
import subprocess, sys, urllib.request
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, sosfiltfilt

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "assets/sfx"
KEEP = Path.home() / ".cache/abendrot/fsd"
SR = 44100


def clip(name, a, b, speed=1.0):
    """第 a～b 秒。speed＝放快幾倍（音高跟著變，跟錄音帶一樣）"""
    p = KEEP / (name.replace("/", "_") + ".wav")
    if not p.exists():
        KEEP.mkdir(parents=True, exist_ok=True)
        if "/" in name:
            p.write_bytes(get(f"https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/{name}.wav"))
        else:
            mp3 = p.with_suffix(".mp3")
            mp3.write_bytes(get(f"https://cdn.freesound.org/previews/{int(name.split('_')[0]) // 1000}/{name}-hq.mp3"))
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(mp3), "-ar", str(SR), str(p)], check=True)
            mp3.unlink()
    x, sr = sf.read(p, always_2d=True)
    assert sr == SR
    x = x[int(a * SR):int(b * SR)].mean(1)
    return x if speed == 1.0 else glide(x, speed, speed)


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (compatible)"}), timeout=90).read()


def glide(x, *speeds):
    """播放速度沿著 speeds 平滑變化（警報器轉快轉慢、俯衝時越來越尖）"""
    at = np.arange(len(x))
    when = np.cumsum(1.0 / np.interp(at, np.linspace(0, len(x) - 1, len(speeds)), speeds))      # 原本的每一格改在什麼時候播到
    return np.interp(np.interp(np.arange(0, when[-1]), when, at), at, x)


def cut(x, low):
    return sosfiltfilt(butter(2, low, "highpass", fs=SR, output="sos"), x)


def dull(x, high):
    return sosfiltfilt(butter(2, high, "lowpass", fs=SR, output="sos"), x)


def hush(x, floor, depth):
    """壓掉背景雜音：比最大聲小 floor 倍以下的地方再壓低，最多壓到 depth；裂響、敲擊本身不動"""
    keep, now, env = np.exp(-1 / (0.03 * SR)), 0.0, np.zeros(len(x))
    for i, v in enumerate(np.abs(x)):
        now = max(v, now * keep)
        env[i] = now
    return x * np.clip(env / (floor * np.abs(x).max()), depth, 1) ** 1.5


def fade(x, a, b):
    """頭 a 秒漸強、尾 b 秒漸弱"""
    n = np.arange(len(x)) / SR
    return x * np.minimum(1, n / max(a, 1e-4)) * np.clip((n[-1] - n) / max(b, 1e-4), 0, 1) ** 1.5


def even(x, win):
    """把忽大忽小拉平（飛機從遠飛到近的那一段才能循環）"""
    n = int(win * SR)
    e = np.sqrt(np.maximum(0, fftconvolve(np.pad(x ** 2, n, mode="reflect"), np.hanning(n) / np.hanning(n).sum(), "same")[n:-n]))
    return x / (e + 1e-4)


def loop(x, over):
    """尾巴疊到開頭，接起來聽不出斷點"""
    n = int(over * SR)
    t = np.linspace(0, np.pi / 2, n)
    y = x[:-n].copy()
    y[:n] = x[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return y


def mix(*parts):
    """疊起來。每一份是 (幾秒開始, 多大聲, 波形)"""
    out = np.zeros(max(int(t * SR) + len(x) for t, _, x in parts))
    for t, g, x in parts:
        out[int(t * SR):int(t * SR) + len(x)] += g * x
    return out


def level(x, win=None):
    """多響（分貝）。win＝只看最響的那幾秒，不給就看整段"""
    if win is None or len(x) <= int(win * SR):
        return 10 * np.log10((x ** 2).mean() + 1e-12)
    n = int(win * SR)
    s = np.cumsum(np.concatenate([[0], x ** 2]))
    return 10 * np.log10((s[n:] - s[:-n]).max() / n + 1e-12)


def crisp(x, f, g):
    """高音補一點，手機喇叭才聽得到每一發「噠」的那一下"""
    return x + g * cut(x, f)


def tidy(x, db, win=0.05, top=0.88, soft=4.0):
    """放大到 db，只收住最尖的瞬間，最多收 soft 分貝。收太多的話一發一發會糊成一片（2026-12-28 試過一版，主人說要改回來）"""
    n = int(SR * 0.001) * 2 + 1
    x = x * 10 ** ((db - level(cut(x, 350), win)) / 20)
    need = np.maximum(np.minimum(1, top / np.maximum(maximum_filter1d(np.abs(x), n), 1e-9)), 10 ** (-soft / 20))
    g, now, up = np.empty_like(need), 1.0, 1 - np.exp(-1 / (SR * 0.012))      # 12 毫秒回到原本大小，下一發才不會被連累
    for i, k in enumerate(need):
        now = k if k < now else now + (k - now) * up
        g[i] = now
    y = x * uniform_filter1d(g, n // 2)
    return np.tanh(y / 1.1) * 1.1 if np.abs(y).max() > 1.1 else y


def prompt(x, share=0.45, lead=0.008):
    """把開頭還沒出聲的那一段剪掉：最響的 share 成出現之前只留 lead 秒。聲音要和畫面上的動作同時（主人 2026-12-28）"""
    n = int(0.005 * SR)
    e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same"))
    at = max(0, int(np.argmax(e >= share * e[: int(0.4 * SR)].max())) - int(lead * SR))
    y = x[at:].copy()
    y[: int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    return y


def save(name, x, db=None, win=None, phone=True, q="3"):
    """把音量調到 db 再存檔（不給就照原樣）。phone＝只算手機喇叭放得出來的部分（350 Hz 以上）；q＝壓縮品質"""
    if db is not None:
        x = x * 10 ** ((db - level(cut(x, 350) if phone else x, win)) / 20)
    top = np.abs(x).max()
    x = np.tanh(x / 0.9) * 0.9 if db is not None and top > 0.9 else x
    OUT.mkdir(parents=True, exist_ok=True)
    tmp = OUT / (name + ".tmp.wav")
    sf.write(tmp, x, SR)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", q, str(OUT / (name + ".ogg"))], check=True)
    tmp.unlink()
    print(f"{name}.ogg　{len(x) / SR:.2f} 秒　原本最高 {top:.2f}")
