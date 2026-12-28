#!/usr/bin/env python3
"""主人試聽後指定用的 8 個電子合成音（2026-12-28）：敵方 MG 42、跳彈、登陸艇擱淺、投入天賦，
以及四種提示音：空襲來襲、火箭齊射來襲、完成一項目標、補給箱到了（三輪錄音都不適合，「真的找不到適合的就直接用合成音就好」）。
其他聲音一律用錄音（mix_effects.py）。這 8 個都是本專案自己算出來的波形，沒有外面的素材。
執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_kept.py [輸出資料夾]"""
import subprocess
from pathlib import Path
import numpy as np
from scipy.signal import resample_poly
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


def write(name, x):
    """照原本的音量存，不另外調"""
    x = resample_poly(x, SR // RATE, 1).astype("<f4")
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
    write("bell", tone(523, 784, 0.25, "square"))
    write("supply", tone(440, 660, 0.4, "triangle"))
