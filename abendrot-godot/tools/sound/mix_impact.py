#!/usr/bin/env python3
"""剪出戰艦砲彈落地的爆炸聲（impact_*）。主人 2026-12-29：「艦炮落地後爆炸聲也需要找適合的」。
來源全部是 CC0 的實錄，沒有合成音（編號是 Freesound 的，出處與授權見 assets/sfx/CREDITS.txt）：
  189778 美軍引爆土製炸彈，三次不同的爆炸、《AIR FORCE TACTICAL FIREPOWER》（1963，美國國防部編號 26392）炸彈落在靶場的那一聲，前後沒有旁白和配樂
  165808 四公斤黃色炸藥引爆地雷（土石噴出去再落下來）、251401 山上炸岩石（山谷回聲）、768370 炸掉電廠煙囪、530163 樹林裡炸斷枯樹（碎木落地）
  182429 美國政府影片裡的爆炸（低頻厚）、381645 大石頭滾下坡
262436 不能用：頁面說是戰地實錄，量出來槍聲和爆炸是同一段重複貼上的，原始出處不明。
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_impact.py [輸出資料夾] [--cand]
--cand 輸出工作台要挑的三組：impact_a* 實彈與炸彈、impact_b* 工程爆破加落石、impact_c* 分層疊起來；不加就把丙組存成 impact_0～3"""
import subprocess, sys, urllib.request
import numpy as np
import soundfile as sf
CAND = "--cand" in sys.argv
if CAND:
    sys.argv.remove("--cand")
from cutter import KEEP, SR, clip, crisp, cut, dull, fade, glide, mix, prompt, save, tidy

FILM = "https://archive.org/download/gov.dod.dimoc.26392/gov.dod.dimoc.26392.mpeg"
BYTES = 330000000, 333200000      # 只抓有炸彈聲的那 6 秒，整支 398 MB 不用下載
LOUD = -14.0                      # 手機喇叭聽得到的部分，最響的 0.3 秒有多響。每段都一樣，工作台上比的才是音色，不是誰比較大聲


def film(a, b, speed=1.0):
    """紀錄片那一小段的第 a～b 秒"""
    p = KEEP / "firepower_606.wav"
    if not p.exists():
        KEEP.mkdir(parents=True, exist_ok=True)
        raw = p.with_suffix(".mpg")
        ask = urllib.request.Request(FILM, headers={"User-Agent": "Mozilla/5.0 (compatible)", "Range": "bytes=%d-%d" % BYTES})
        raw.write_bytes(urllib.request.urlopen(ask, timeout=120).read())
        subprocess.run(["ffmpeg", "-v", "fatal", "-y", "-i", str(raw), "-vn", "-ar", str(SR), "-c:a", "pcm_s16le", str(p)], check=True)
        raw.unlink()
    x, _ = sf.read(p, always_2d=True)
    x = x[int(a * SR):int(b * SR)].mean(1)
    return x if speed == 1.0 else glide(x, speed, speed)


def top(x):
    return x / np.abs(x).max()


def hit(x, low=45):
    """一聲爆炸：剪掉開頭的空白，太低的隆隆（手機放不出來，只會吃掉音量）拿掉"""
    return top(prompt(cut(x, low)))


def chest(x, g):
    """200～800 Hz 補厚。那一記「沉」在手機喇叭上靠這一段，不靠低音"""
    return x + g * dull(cut(x, 200), 800)


def fall(x, wait, long, under):
    """掀起來的土石：等 wait 秒才開始掉，越掉越少，long 秒掉完。under＝比爆炸小幾分貝"""
    x = cut(x, 300)[: int(long * SR)]
    t = np.arange(len(x)) / SR
    x = x * np.minimum(1, t / 0.15) * np.exp(-1.2 * t / long) * np.clip((long - t) / (0.5 * long), 0, 1)
    x = tidy(x, LOUD - under, 0.3, 0.22, 14)      # 石頭互敲的尖峰收住，不然一顆石頭比爆炸還突出
    return np.pad(x, (int(wait * SR), 0))


def shape(x, long, *dirt, edge=0.35, dip=0.0):
    """整段的形狀：最響的在最前面，之後一路往下掉，連著砸 7 發才不會糊成一片（做法同 mix_naval.py 的 settle）；土石另外加，不跟著被壓掉。
    dip＝炸開之後再多收幾分貝：疊了好幾層的比較厚，不多收的話下一發冒不出來"""
    x = x[: int(long * SR)]
    t = np.arange(len(x)) / SR
    x = x * 10 ** (-np.interp(t, (0.0, 0.03, 0.06, 0.12, 0.3, 0.8, 2.2), (0.0, 0.0, 1.8, 3.0 + dip * 0.4, 4.0 + dip, 8.0 + dip, 16.0 + dip)) / 20)
    x = tidy(crisp(x, 1800, edge), LOUD, 0.3, 0.92)
    x = mix((0, 1, x), *((0, 1, d) for d in dirt))[: int(long * SR)]
    return fade(tidy(x, LOUD, 0.3, 0.78, 9), 0.001, 0.8)


def sink(x, a, b, db):
    """把第 a～b 秒壓低 db：山谷的第二聲回音太突出，連著砸的時候會像多打了一發"""
    return x * 10 ** (-db * np.interp(np.arange(len(x)) / SR, (a - 0.1, a, b, b + 0.3), (0, 1, 1, 0)) / 20)


def ied(i, speed=1.0):
    """美軍引爆土製炸彈的三聲"""
    a, b = ((0.0, 2.0), (1.95, 4.05), (4.03, 8.4))[i]
    return clip("189778_71257", a, b, speed)


def real():
    """甲：實彈與炸彈。只剪、濾波、放慢一點，不混別的錄音"""
    return [shape(chest(hit(film(0.9, 6.0, 0.9)), 0.8), 2.5, edge=0.9), shape(chest(hit(ied(2, 0.8)), 1.0), 2.5),
            shape(chest(hit(ied(0, 0.72)), 1.0), 2.4), shape(chest(hit(ied(1, 0.78)), 1.0), 2.4)]


def quarry():
    """乙：工程爆破，落石重一點"""
    tnt, cliff, wood, stack = (hit(clip(*k)) for k in (("165808_2872744", 2.05, 7.0, 0.9), ("251401_1661766", 0.0, 5.0, 0.9),
                                                       ("530163_8338966", 0.0, 5.0, 0.85), ("768370_8058339", 5.1, 8.0, 0.8)))
    rocks = [clip("381645_5486695", a, b, v) for a, b, v in ((0.6, 3.4, 0.9), (9.2, 12.0, 0.9), (20.0, 23.0, 0.85))]
    return [shape(chest(tnt, 0.8), 2.5, fall(rocks[0], 0.35, 2.0, 9)), shape(sink(chest(cut(cliff, 90), 0.6), 0.7, 1.4, 4), 2.5, fall(rocks[2], 0.4, 2.0, 9), edge=1.2),
            shape(chest(wood, 0.6), 2.5, fall(rocks[1], 0.5, 1.9, 11)), shape(chest(stack, 0.8), 2.4, fall(rocks[0][int(0.7 * SR):], 0.3, 2.0, 9), edge=0.9)]


def layered():
    """丙：爆裂＋沉的一記＋滾開的回聲＋土石，四段各用不同的組合，連著砸才不像同一聲重播"""
    def one(crack, thump, roll, *dirt):
        x = mix((0, 1, hit(crack, 120)), (0, 0.85, dull(hit(thump, 60), 1200)), (0.1, 0.4, fade(dull(hit(roll), 2500), 0.1, 1.0)))
        return shape(chest(x, 0.8), 2.5, *dirt, edge=0.6, dip=3.5)
    tnt, cliff, wood, stack, rocks = "165808_2872744", "251401_1661766", "530163_8338966", "768370_8058339", "381645_5486695"
    return [one(ied(2, 0.85), clip(tnt, 2.05, 6.5, 0.75), film(0.9, 6.0, 0.9), fall(clip(wood, 1.0, 4.0, 0.9), 0.35, 2.1, 10)),
            one(clip(wood, 0.0, 4.0, 0.85), clip("182429_71257", 0.0, 1.6, 0.8), clip(cliff, 0.0, 5.0, 0.85), fall(clip(rocks, 0.6, 3.4), 0.4, 2.0, 11)),
            one(clip(tnt, 2.05, 6.5, 0.92), film(0.9, 6.0, 0.75), clip(cliff, 1.0, 6.0, 0.75), fall(clip(wood, 2.0, 5.0, 0.8), 0.3, 2.1, 10)),
            one(ied(0, 0.8), clip(stack, 5.1, 8.0, 0.8), film(1.4, 6.0, 0.8), fall(clip(rocks, 20.0, 23.0), 0.4, 2.0, 11))]


def main():
    if CAND:
        for tag, group in (("a", real()), ("b", quarry()), ("c", layered())):
            for i, x in enumerate(group):
                save(f"impact_{tag}{i}", x, q="4")
        return
    for i, x in enumerate(layered()):
        save(f"impact_{i}", x, q="4")


if __name__ == "__main__":
    main()
