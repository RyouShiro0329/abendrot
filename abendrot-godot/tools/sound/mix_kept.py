#!/usr/bin/env python3
"""主人試聽後指定用的 8 個電子合成音（2026-12-28）：敵方 MG 42、跳彈、登陸艇擱淺、投入天賦，
以及四種提示音：空襲來襲、火箭齊射來襲（舊版原本的）、完成一項目標（叮咚）、補給箱到了（對講機開機聲）。
提示音找過三輪錄音都不適合，第四輪改聽合成音選的；主人說新做的合成音「風格跟我遊戲很不搭」，所以不要再往這個方向加新的。
其他聲音一律用錄音（mix_effects.py）。這 8 個都是本專案自己算出來的波形，沒有外面的素材。
執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_kept.py [輸出資料夾]"""
import subprocess
from pathlib import Path
import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
from cutter import OUT, SR, save

RATE = 22050
GUN = Path(__file__).resolve().parents[3] / "sfx/ogg/mg_s1.ogg"      # 舊版的機槍聲，由 sfx/synth_gen.py 產生


def tone(f, f2, dur, wave):
    """一聲滑音：頻率從 f 滑到 f2，音量一路變小"""
    n = int(dur * RATE)
    t = np.arange(n) / n
    x = np.cumsum(f * (f2 / f) ** t / RATE) % 1.0
    v = {"square": np.where(x < 0.5, 0.6, -0.6), "sawtooth": 0.7 * (2.0 * x - 1.0), "triangle": 1.0 - 4.0 * np.abs(x - 0.5)}[wave]
    return v * 0.001 ** t * np.minimum(1, np.arange(n) / 60)


def rumble(f, f2, dur):
    """一陣低沉的雜音：越來越悶、越來越小聲"""
    n = int(dur * RATE)
    white = np.random.default_rng(3).uniform(-1, 1, n)
    out = np.zeros(n)
    low = band = 0.0
    for k in range(n):
        t = k / n
        c = min(0.9, 2.0 * np.sin(np.pi * f * (f2 / f) ** t / RATE))
        low += c * band
        band += c * (white[k] - low - 0.7 * band)
        out[k] = low * 0.001 ** t * min(1.0, k / 200)
    return out


def hold(x, a=0.005, r=0.02):
    """頭 a 秒漸強、尾 r 秒漸弱"""
    t = np.arange(len(x)) / SR
    return x * np.clip(t / a, 0, 1) * np.clip((len(x) / SR - t) / r, 0, 1) ** 1.3


def lay(*parts):
    """照時間疊起來：（第幾秒, 多大聲, 波形）"""
    out = np.zeros(max(int(t * SR) + len(x) for t, _, x in parts))
    for t, g, x in parts:
        out[int(t * SR):int(t * SR) + len(x)] += g * x
    return out


def ding(f, dur):
    """敲一下：三個泛音，越高的越快消失"""
    t = np.arange(int(dur * SR)) / SR
    return hold(sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t / d) for k, g, d in ((1, 1, 0.16), (2, 0.5, 0.1), (3.01, 0.22, 0.06))), 0.002, 0.04)


def beep(f, dur):
    t = np.arange(int(dur * SR)) / SR
    return hold(np.sin(2 * np.pi * f * t) + 0.28 * np.sin(6 * np.pi * f * t) + 0.1 * np.sin(10 * np.pi * f * t))


def hiss(dur):
    """對講機放開按鍵的一小段雜訊"""
    x = np.random.default_rng(5).normal(size=int(dur * SR))
    return hold(sosfilt(butter(2, [900, 3000], "bandpass", fs=SR, output="sos"), x), 0.002, 0.04)


def write(name, x):
    """照原本的音量存，不另外調"""
    put(name, resample_poly(x, SR // RATE, 1))


def put(name, x):
    x = x.astype("<f4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(OUT / (name + ".ogg"))], input=x.tobytes(), check=True)
    print(f"{name}.ogg　{len(x) / SR:.2f} 秒　最高 {np.abs(x).max():.2f}")


if __name__ == "__main__":
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(GUN), "-f", "f32le", "-ar", str(SR), "-ac", "1", "-"], capture_output=True, check=True).stdout
    save("mgE", np.frombuffer(raw, "<f4").astype(float), -11.0, 0.05)      # 只有這個調小：原本比座機的主砲還搶耳
    write("ping", tone(2400, 900, 0.22, "triangle"))
    write("sand", rumble(210, 70, 1.1))
    write("type", tone(660, 990, 0.12, "square"))
    write("siren", tone(660, 330, 0.6, "square"))
    write("howl", tone(300, 140, 0.8, "sawtooth"))
    put("bell", 0.45 * lay((0, 0.8, ding(659, 0.2)), (0.1, 1, ding(988, 0.45))))
    put("supply", 0.4 * lay((0, 1, beep(880, 0.07)), (0.085, 1, beep(1174, 0.1)), (0.19, 0.35, hiss(0.07))))
