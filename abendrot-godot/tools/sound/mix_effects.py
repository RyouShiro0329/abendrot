#!/usr/bin/env python3
"""剪出戰場與介面的音效（槍聲、跳彈、彈殼、汽笛、警報、維修…），取代以前用程式算出來的聲音。
錄音全部是 CC0，會自動下載；出處見 assets/sfx/CREDITS.txt。
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_effects.py [輸出資料夾]"""
import numpy as np
from cutter import SR, clip, cut, dull, even, fade, glide, level, mix, save

rng = np.random.default_rng(7)
CAL50 = "dev/160355"          # 美軍 .50 機槍實彈，每一發都分得開


def shots():
    """把連發切成一發一發"""
    x = cut(clip(CAL50, 0.55, 2.36), 70)
    loud = np.abs(x)
    hits, at = [], 0
    while at < len(x) - int(0.07 * SR):
        w = loud[at:at + int(0.09 * SR)]
        if w.max() > 0.3:
            on = at + int(np.argmax(w > 0.6 * w.max()))
            hits.append(on)
            at = on + int(0.045 * SR)
        else:
            at += len(w)
    return [x[max(0, h - 60):h + int(0.066 * SR)] for h in hits]


def burst(rounds, count, gap, speed, tail):
    """照射速重排：每一發都用不同的錄音，間隔有一點點不準，最後接上原本的餘音"""
    pick = rng.permutation(len(rounds))
    out = []
    for i in range(count):
        s = rounds[pick[i % len(pick)]]
        s = np.interp(np.arange(0, len(s) - 1, speed), np.arange(len(s)), s)
        out.append((max(0.0, i * gap + rng.normal(0, 0.0015)), rng.uniform(0.86, 1.0), fade(s, 0.0003, 0.02)))
    end = clip(CAL50, 2.29, 2.62, speed)
    out.append(((count - 1) * gap + 0.045, 0.8, fade(cut(end, 70), 0.012, 0.24)))
    return mix(*out)


def guns():
    rounds = shots()
    print(f"切出 {len(rounds)} 發")
    for i in range(3):
        # 座機旋轉機砲三型，照各自的射速（arsenal.gd 的 cd）：標準、高速、重型。放慢讓口徑聽起來大一號，低音加厚
        for name, count, gap, speed in (("mgP", 4, 0.07, 0.86), ("mgPf", 6, 0.045, 0.98), ("mgPh", 2, 0.125, 0.72)):
            x = burst(rounds, count, gap, speed, 0.3)
            save(f"{name}_{i}", x + 1.3 * dull(x, 240), -9.0, 0.05)
        # 敵方 MG 42：每分鐘 1200 發，放快讓口徑聽起來小一號
        save(f"mgE_{i}", cut(burst(rounds, 8, 0.05, 1.22, 0.3), 160), -11.0, 0.05)


def impacts():
    for i, (a, b) in enumerate(((0.018, 0.40), (0.435, 0.82), (0.845, 1.33), (1.36, 1.78))):
        save(f"ping_{i}", fade(cut(clip("148840_2676248", a, b), 300), 0.001, 0.2), -11.0, 0.05)
    # 低頻砲響：120 公釐迫擊砲發射的低音部分，墊在火砲、爆炸、重物落地底下
    x = dull(clip("dev/162263", 2.795, 3.3, 0.75), 230)
    save("thump", fade(x * np.exp(-np.arange(len(x)) / SR / 0.14), 0.002, 0.2), -6.0, 0.05, phone=False)
    # 7.5 公分砲的大銅殼掉在地上：空心金屬管，放慢讓它聽起來又大又重，落地後再彈一下
    for i, (a, b, c, d) in enumerate(((1.765, 2.6, 3.655, 4.3), (3.655, 4.5, 5.515, 6.1), (5.515, 6.4, 1.765, 2.4))):
        big, small = clip("273650_2051721", a, b, 0.62), clip("273650_2051721", c, d, 0.68)
        save(f"case_{i}", cut(mix((0, 1.0, fade(big, 0.002, 0.8)), (0.30, 0.35, fade(small, 0.002, 0.6))), 70), -14.0, 0.05)


def flames():
    """噴火器：火焰一直噴的聲音切三段，每 0.22 秒接一段"""
    for i, t in enumerate((1.0, 2.3, 3.6)):
        save(f"flame_{i}", fade(cut(clip("dev/387924", t, t + 0.55), 220), 0.06, 0.3), -14.0, 0.1)


def boat():
    save("sand", fade(cut(dull(clip("dev/340608", 1.9, 3.1, 0.55), 2200), 60), 0.15, 1.0), -14.0, 0.3)
    save("spray_0", fade(cut(clip("dev/417786", 0.18, 1.5, 0.9), 150), 0.03, 0.8), -14.0, 0.3)
    save("spray_1", fade(cut(clip("dev/417786", 0.45, 1.6, 1.15), 150), 0.06, 0.7), -14.0, 0.3)
    down, up = clip("dev/386173", 0.03, 0.56, 0.8), clip("dev/386172", 0.0, 0.42, 0.75)
    up = up * np.abs(down).max() / np.abs(up).max()
    save("chain", fade(mix((0, 1, down), (0.28, 0.6, up), (0.6, 0.9, down), (0.8, 0.6, up)), 0.002, 0.3), -14.0, 0.1)
    save("slam", fade(clip("dev/406197", 0.30, 1.5, 0.7), 0.002, 0.9), -9.0, 0.05)


def alarms():
    siren = even(cut(clip("dev/262278", 3.0, 10.0), 120), 0.5)
    save("horn", fade(cut(clip("dev/71778", 0.35, 3.1), 120), 0.15, 0.6), -12.0, 0.5)
    save("siren", fade(glide(siren[:int(3.4 * SR)], 0.55, 0.85, 1.0, 1.0, 0.95, 0.75), 0.25, 1.1), -13.0, 0.5)
    dive = glide(siren[:int(3.4 * SR)], 1.0, 1.2, 1.5, 1.85, 2.0)
    save("dive", fade(dive * np.linspace(0.35, 1.0, len(dive)), 0.1, 0.35), -13.0, 0.5)
    # 火箭砲的嚎叫：笛音煙火放慢，三枚錯開
    howl = [clip("dev/140721", 0.08, 0.62, s) for s in (0.20, 0.24, 0.17)]
    rush = clip("854476_71257", 0.0, 2.6)
    save("howl", fade(mix((0, 1, fade(howl[0], .05, 1.0)), (0.35, .8, fade(howl[1], .05, .8)), (0.7, .8, fade(howl[2], .05, 1.2)), (0, 0.22, fade(rush, .1, 1.5))), 0.02, 0.8), -13.0, 0.3)


def cues():
    # 無線電收到東西：調頻雜訊，只留通話頻寬
    for i, (name, a, b) in enumerate((("812929_9839964", 0.10, 0.62), ("812929_9839964", 1.62, 2.1), ("552160_716433", 3.0, 3.5))):
        save(f"radio_{i}", fade(dull(cut(clip(name, a, b), 320), 3400), 0.004, 0.10), -15.0, 0.1)
    save("wind", fade(even(cut(clip("dev/327771", 4.3, 9.4), 140), 0.8), 0.9, 2.0), -17.0, 0.5)
    save("bell", fade(cut(clip("dev/353233", 0.08, 2.3), 200), 0.001, 1.2), -14.0, 0.05)
    save("type", fade(cut(clip("eval/433596", 0.0, 0.75), 150), 0.001, 0.3), -14.0, 0.05)
    save("breech", fade(cut(clip("854481_71257", 0.08, 0.60, 0.85), 90), 0.01, 0.25), -13.0, 0.05)
    pop, hiss = clip("184382_71257", 4.0, 4.7, 1.5), clip("dev/327534", 2.6, 3.9, 0.85)
    save("smoke", mix((0, 1, fade(cut(pop, 180), 0.001, 0.3)), (0.04, 0.35, fade(hiss, 0.05, 1.1))), -12.0, 0.05)


def tools():
    for i, s in enumerate((0.8, 0.9)):
        save(f"tap_{i}", fade(cut(clip("dev/386113", 0.0, 0.35, s), 200), 0.0005, 0.25), -14.0, 0.05)
    for i, t in enumerate((0.105, 0.305)):
        save(f"tick_{i}", fade(cut(clip("dev/237210", t - 0.01, t + 0.06), 900), 0.002, 0.03), -14.0, 0.02)
    for i, (a, b) in enumerate(((0.74, 1.12), (1.58, 1.98), (2.35, 2.75))):
        save(f"weld_{i}", fade(cut(clip("dev/396240", a, b), 250), 0.004, 0.12), -15.0, 0.05)
    save("wrench", fade(cut(clip("dev/386206", 0.10, 0.62), 200), 0.002, 0.1), -14.0, 0.05)
    save("latch", fade(cut(clip("dev/386204", 0.0, 0.25, 0.85), 150), 0.0005, 0.12), -14.0, 0.05)
    save("clank", fade(cut(clip("dev/386215", 0.0, 0.45, 0.8), 90), 0.0005, 0.3), -13.0, 0.05)
    save("parts", fade(cut(clip("dev/434333", 6.15, 6.95), 150), 0.02, 0.3), -14.0, 0.05)


if __name__ == "__main__":
    guns()
    impacts()
    flames()
    boat()
    alarms()
    cues()
    tools()
