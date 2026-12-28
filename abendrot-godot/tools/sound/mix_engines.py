#!/usr/bin/env python3
"""剪出引擎聲：assets/sfx/heli.ogg（旋翼機，循環）、prop.ogg（螺旋槳機，循環）、diesel.ogg（登陸艇的柴油引擎，循環）、
roll.ogg（重型車輛在鐵軌上滾動，循環）、chuff_0～2.ogg（蒸汽機車排一口氣）。
錄音來自 FSD50K（Freesound 的授權整理版）裡標示 CC0 的片段，會自動下載；出處見 assets/sfx/CREDITS.txt。
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_engines.py [輸出資料夾]"""
import subprocess, sys, urllib.request
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfiltfilt

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "assets/sfx"
KEEP = Path.home() / ".cache/abendrot/fsd"
URL = "https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/{}.wav"      # 編號就是 Freesound 的編號
SR = 44100


def clip(name, a, b):
    p = KEEP / (name.replace("/", "_") + ".wav")
    if not p.exists():
        KEEP.mkdir(parents=True, exist_ok=True)
        p.write_bytes(urllib.request.urlopen(URL.format(name), timeout=90).read())
    x, sr = sf.read(p, always_2d=True)
    assert sr == SR
    return x[int(a * SR):int(b * SR)].mean(1)


def cut(x, low):
    return sosfiltfilt(butter(2, low, "highpass", fs=SR, output="sos"), x)


def even(x, win):
    """把忽大忽小拉平（飛機從遠飛到近的那一段才能循環）"""
    n = int(win * SR)
    e = np.sqrt(np.convolve(np.pad(x ** 2, n, mode="reflect"), np.hanning(n) / np.hanning(n).sum(), "same")[n:-n])
    return x / (e + 1e-4)


def loop(x, fade):
    """尾巴疊到開頭，接起來聽不出斷點"""
    n = int(fade * SR)
    t = np.linspace(0, np.pi / 2, n)
    y = x[:-n].copy()
    y[:n] = x[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return y


def save(name, x, rms):
    """rms＝手機喇叭放得出來的部分（350 Hz 以上）要多響，單位分貝"""
    x = x * 10 ** (rms / 20) / np.sqrt((cut(x, 350) ** 2).mean())
    top = np.abs(x).max()
    x = np.tanh(x / 0.9) * 0.9 if top > 0.9 else x
    tmp = OUT / (name + ".tmp.wav")
    sf.write(tmp, x, SR)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", "3", str(OUT / (name + ".ogg"))], check=True)
    tmp.unlink()
    print(f"{name}.ogg　{len(x) / SR:.2f} 秒　原本最高 {top:.2f}")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    save("heli", loop(cut(clip("dev/187678", 0.0, 5.8), 45), 0.25), -15.5)
    save("prop", loop(even(cut(clip("dev/329616", 12.6, 14.5), 130), 0.35), 0.45), -15.5)
    save("diesel", loop(cut(clip("dev/187676", 0.0, 5.7), 45), 0.3), -18)
    save("roll", loop(even(cut(clip("eval/179349", 0.5, 5.5), 60), 1.2), 0.5), -18)
    for i, t in enumerate((1.00, 3.38, 4.98)):
        x = cut(clip("dev/203175", t - 0.09, t + 0.42), 90)
        n = len(x)
        x *= np.minimum(1, np.arange(n) / (0.012 * SR)) * np.clip((n - np.arange(n)) / (0.28 * SR), 0, 1) ** 1.5
        save(f"chuff_{i}", x, -18)


if __name__ == "__main__":
    main()
