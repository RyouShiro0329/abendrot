#!/usr/bin/env python3
"""剪出搶灘過場的聲音：戰艦主砲（naval_*、naval_far_*）、砲彈從頭上飛過去（flyover_*）、近失彈之後的耳鳴（daze）。主人 2026-12-29：「音效也要找真正艦炮的音效」。
戰艦主砲的兩個來源都是美國政府拍片時錄的，公有領域：
  實艦錄音：戰艦砲塔射擊的影片（Freesound 162365，CC0；頁面沒寫是哪一艘）
  紀錄片《FLOATING FORTRESS》（1952，韓戰中的戰艦，國防部編號 800824，archive.org 標 CC0）：406 公釐主砲在畫面上開火的那一聲，前後沒有旁白
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_naval.py [輸出資料夾] [--cand]
--cand 另外輸出工作台要挑的三種（naval_a0 實艦錄音、naval_b0 紀錄片、naval_c0 兩種疊起來）"""
import io, subprocess, sys, tarfile, urllib.request
import numpy as np
import soundfile as sf
CAND = "--cand" in sys.argv
if CAND:
    sys.argv.remove("--cand")
from cutter import KEEP, SR, clip, crisp, cut, dull, even, fade, mix, prompt, save, tidy

FILM = "https://archive.org/download/gov.dod.dimoc.800824/gov.dod.dimoc.800824.mpeg"
ORCHESTRA = "https://registry.npmjs.org/tiny-orchestra/-/tiny-orchestra-0.2.0.tgz"
REELS = {"94": (46474958, 56316714), "185": (96777267, 106072259)}      # 只抓有砲聲的那兩小段（位元組），整支 450 MB 不用下載


def reel(name, a, b):
    """紀錄片裡的第 a～b 秒（從那一小段的開頭算）"""
    p = KEEP / f"fortress_{name}.wav"
    if not p.exists():
        KEEP.mkdir(parents=True, exist_ok=True)
        raw = p.with_suffix(".mpg")
        ask = urllib.request.Request(FILM, headers={"User-Agent": "Mozilla/5.0 (compatible)", "Range": "bytes=%d-%d" % REELS[name]})
        raw.write_bytes(urllib.request.urlopen(ask, timeout=120).read())
        subprocess.run(["ffmpeg", "-v", "fatal", "-y", "-i", str(raw), "-vn", "-ar", str(SR), "-c:a", "pcm_s16le", str(p)], check=True)
        raw.unlink()
    x, _ = sf.read(p, always_2d=True)
    return x[int(a * SR):int(b * SR)].mean(1)


def top(x):
    return x / np.abs(x).max()


def struck():
    """敲三角鐵的實錄（VSCO-2 社群版管弦樂取樣，CC0）"""
    p = KEEP / "vsco_triangle.wav"
    if not p.exists():
        KEEP.mkdir(parents=True, exist_ok=True)
        box = tarfile.open(fileobj=io.BytesIO(urllib.request.urlopen(ORCHESTRA, timeout=120).read()))
        mp3 = p.with_suffix(".mp3")
        mp3.write_bytes(box.extractfile("package/samples/triangle/hit1.mp3").read())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(mp3), "-ar", str(SR), str(p)], check=True)
        mp3.unlink()
    x, _ = sf.read(p, always_2d=True)
    return x.mean(1)


def ship(a, b):
    return top(prompt(cut(clip("162365_71257", a, b), 35)))


def film(name, a, b):
    return top(prompt(cut(reel(name, a, b), 35)))


def settle(x, *points):
    """讓尾巴自然往下掉：points 是 (第幾秒, 降幾分貝)。錄音拉到夠響之後尾巴會跟著墊高，連著幾發就糊成一片，聽不出哪一下是開火"""
    t = np.arange(len(x)) / SR
    return x * 10 ** (-np.interp(t, *zip(*points)) / 20)


GUN = (0.2, 0), (0.9, 5), (2.5, 11), (5.0, 18)
ROLL = (0.6, 0), (2.0, 5), (5.0, 13)


def close():
    """近處：第一下要有爆裂的硬邊，後面是滾過海面的長尾巴。三種輪流用，幾座砲塔依序打才不會像同一聲重播"""
    long, short = ship(2.40, 6.66), ship(6.93, 8.60)
    muzzle, slope, roll = film("94", 14.95, 16.25), film("185", 1.35, 4.55), film("94", 6.95, 14.3)
    real = fade(long, 0.001, 1.6)
    reel_only = mix((0, 1, fade(muzzle, 0.001, 0.5)), (0.12, 0.8, fade(slope, 0.05, 1.6)))
    both = mix((0, 1, real), (0, 0.6, fade(muzzle, 0.001, 0.7)), (0.35, 0.4, fade(dull(roll, 900), 0.3, 3.0)[:int(5.6 * SR)]))
    other = mix((0, 0.9, fade(slope, 0.001, 1.8)), (0, 0.7, fade(short, 0.001, 0.9)), (0.4, 0.4, fade(dull(roll[int(1.2 * SR):], 900), 0.3, 2.6)[:int(4.6 * SR)]))
    third = mix((0, 0.8, fade(muzzle, 0.001, 0.6)), (0.03, 0.8, fade(film("94", 4.35, 6.9), 0.002, 1.4)), (0.3, 0.5, fade(dull(long, 700), 0.2, 1.8)))
    return real, reel_only, [both, other, third]


def main():
    real, reel_only, guns = close()
    if CAND:
        for name, x in (("naval_a0", real), ("naval_b0", reel_only), ("naval_c0", guns[0])):
            save(name, fade(settle(tidy(crisp(x, 1800, 0.5), -9.5, 0.3), *GUN), 0.001, 1.2), q="5")
        return
    for i, x in enumerate(guns):
        save(f"naval_{i}", fade(settle(tidy(crisp(x, 1800, 0.5), -9.5, 0.3), *GUN), 0.001, 1.4), q="4")
    # 遠處：空氣先吃掉高音，邊緣糊掉，只剩一聲悶的、滾很久的隆隆聲
    for i, x in enumerate((film("94", 6.95, 13.6), film("185", 1.35, 4.55))):
        far = mix((0, 1, dull(x, 1100)), (0.16, 0.5, dull(x, 700)), (0.37, 0.35, dull(x, 500)))
        save(f"naval_far_{i}", fade(settle(tidy(far, -13.0, 0.4), *ROLL), 0.02, 2.2), q="3")
    # 大口徑砲彈從頭上飛過去，由遠而近再遠去
    for i, (a, b) in enumerate(((4.3, 8.7), (21.4, 26.0))):
        x = fade(cut(clip("486027_2524442", a, b, 1.35), 260), 1.0, 1.0)
        save(f"flyover_{i}", tidy(x, -11.0, 0.4), q="3")
    # 耳鳴：砲彈在旁邊炸開後，耳朵裡那一聲又尖又細的長音。去掉敲下去的那一下，只留金屬餘音，拉平再慢慢淡掉
    ring = even(cut(struck()[int(0.12 * SR):int(3.2 * SR)], 3000), 0.25)
    save("daze", fade(ring, 0.06, 2.4), -24.0, 0.4)


if __name__ == "__main__":
    main()
