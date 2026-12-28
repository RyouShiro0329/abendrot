#!/usr/bin/env python3
"""剪出戰場與介面的音效（座機的旋轉機砲、汽笛、警報、維修…），取代以前用程式算出來的聲音。主人指定留著的 4 個在 mix_kept.py。
錄音全部是 CC0，會自動下載；出處見 assets/sfx/CREDITS.txt。
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_effects.py [輸出資料夾]"""
import numpy as np
from cutter import SR, clip, cut, dull, even, fade, glide, loop, mix, save

rng = np.random.default_rng(7)
CAL50 = "dev/160355"          # 美軍 .50 機槍實彈，每一發都分得開
SIREN = "239498_109726"       # 手搖警報器
STUKA = "437771_2524442"      # Ju 87 的引擎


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


def low():
    # 低頻砲響：120 公釐迫擊砲發射的低音部分，墊在火砲、爆炸、重物落地底下
    x = dull(clip("dev/162263", 2.795, 3.3, 0.75), 230)
    save("thump", fade(x * np.exp(-np.arange(len(x)) / SR / 0.14), 0.002, 0.2), -6.0, 0.05, phone=False)


def flames():
    """噴火器：火焰一直噴的聲音切三段，每 0.22 秒接一段"""
    for i, t in enumerate((1.0, 2.3, 3.6)):
        save(f"flame_{i}", fade(cut(clip("dev/387924", t, t + 0.55), 220), 0.06, 0.3), -14.0, 0.1)


def boat():
    save("spray_0", fade(cut(clip("dev/417786", 0.18, 1.5, 0.9), 150), 0.03, 0.8), -14.0, 0.3)
    save("spray_1", fade(cut(clip("dev/417786", 0.45, 1.6, 1.15), 150), 0.06, 0.7), -14.0, 0.3)
    down, up = clip("dev/386173", 0.03, 0.56, 0.8), clip("dev/386172", 0.0, 0.42, 0.75)
    up = up * np.abs(down).max() / np.abs(up).max()
    save("chain", fade(mix((0, 1, down), (0.28, 0.6, up), (0.6, 0.9, down), (0.8, 0.6, up)), 0.002, 0.3), -14.0, 0.1)
    save("slam", fade(clip("dev/406197", 0.30, 1.5, 0.7), 0.002, 0.9), -9.0, 0.05)


def attacks():
    """真正在攻擊的東西發出的聲音：汽笛、敵機俯衝（循環，跟著那架飛機）、火箭落下（一枚一聲）"""
    save("horn", fade(cut(clip("dev/71778", 0.35, 3.1), 120), 0.15, 0.6), -12.0, 0.5)
    engine = ring(cut(glide(even(clip(STUKA, 17, 34), 0.5), 1.7, 1.7), 170))
    whine = ring(cut(glide(even(cut(clip(SIREN, 5.5, 16.5), 200), 0.4), 1.5, 1.5), 300))
    save("dive", engine + 0.75 * whine, -18.0)
    save("fall", fade(cut(clip("dev/349794", 0.12, 0.9, 0.72), 180), 0.05, 0.18), -12.0, 0.3)


def ring(x):
    """接成 4 秒的循環，音量統一"""
    x = loop(x[:int(4.4 * SR)], 0.4)
    return x / np.sqrt((x ** 2).mean())


def alerts():
    """提示音：短短一聲就好，只提醒發生了什麼事（主人 2026-12-28）。單聲 1 秒內，全部達成與起霧 2 秒內"""
    whistle = clip("324539_2104797", 4.03, 4.36)
    save("siren", fade(glide(cut(clip(SIREN, 3.45, 7.35), 160), 3.2, 2.6, 2.2)[int(0.12 * SR):int(1.0 * SR)], 0.03, 0.3), -16.0, 0.3)
    save("howl", fade(whistle, 0.012, 0.05), -14.0, 0.2)
    save("toot", fade(cut(clip("dev/71778", 0.35, 1.25), 120), 0.1, 0.4), -12.0, 0.5)
    drum = clip("dev/424927", 4.9, 5.7)
    on = int(np.argmax(np.abs(drum) > 0.5 * np.abs(drum[:int(0.3 * SR)]).max()))
    save("bell", fade(cut(drum[max(0, on - 100):on + int(0.5 * SR)], 150), 0.001, 0.4), -14.0, 0.1)
    save("bell2", fade(cut(clip("855458_71257", 5.44, 7.07), 120), 0.02, 0.7), -13.0, 0.3)
    save("supply", fade(crate(), 0.002, 0.25), -15.0, 0.1)
    save("wind", fade(even(cut(clip("dev/327771", 4.3, 6.3), 140), 0.8), 0.5, 1.1), -17.0, 0.5)
    # 無線電收到東西：調頻雜訊，只留通話頻寬
    for i, (name, a, b) in enumerate((("812929_9839964", 0.10, 0.62), ("812929_9839964", 1.62, 2.1), ("552160_716433", 3.0, 3.5))):
        save(f"radio_{i}", fade(dull(cut(clip(name, a, b), 320), 3400), 0.004, 0.10), -15.0, 0.1)


def crate():
    """補給木箱落地：箱子、箱裡的東西、吊鏈"""
    top = lambda x: x / np.abs(x).max()
    box, rattle, chain = top(clip("dev/138084", 1.93, 2.6, 0.62)), top(clip("dev/164587", 0.0, 1.45, 0.85)), top(clip("dev/340534", 0.12, 0.42, 0.8))
    parts = ((0, 1, fade(box, 0.002, 0.5)), (0, 0.6, fade(top(dull(box, 300)), 0.002, 0.5)), (0.10, 0.35, fade(chain, 0.002, 0.2)), (0.28, 0.3, fade(rattle[int(0.2 * SR):], 0.002, 0.6)))
    return mix(*parts)[:int(0.8 * SR)]


def ticks(name, a, b, low, q, gap, long):
    """把鐘錶的滴答一下一下切出來"""
    x = cut(clip(name, a, b), low)
    loud = np.abs(x)
    want, out, at = q * np.percentile(loud, 99.9), [], 0
    while at < len(x) - int(long * SR):
        if loud[at] > want:
            out.append(fade(x[max(0, at - 80):at + int(long * SR)], 0.001, 0.03))
            at += int(gap * SR)
        else:
            at += 1
    return out


def loads():
    save("breech", fade(cut(clip("854481_71257", 0.08, 0.60, 0.85), 90), 0.01, 0.25), -13.0, 0.05)
    pop, hiss = clip("184382_71257", 4.0, 4.7, 1.5), clip("dev/327534", 2.6, 3.9, 0.85)
    save("smoke", mix((0, 1, fade(cut(pop, 180), 0.001, 0.3)), (0.04, 0.35, fade(hiss, 0.05, 1.1))), -12.0, 0.05)


def tools():
    save("tap", fade(cut(clip("414260_2422703", 0.28, 3.28), 120), 0.005, 0.15), -16.0, 0.5)      # 安裝炸藥要 3 秒，錄音也剛好 3 秒
    for i, x in enumerate(ticks("dev/132340", 0.0, 3.2, 350, 0.35, 0.12, 0.085)[1:9]):
        save(f"tick_{i}", x, -14.0, 0.02)
    for i, (a, b) in enumerate(((0.74, 1.12), (1.58, 1.98), (2.35, 2.75))):
        save(f"weld_{i}", fade(cut(clip("dev/396240", a, b), 250), 0.004, 0.12), -15.0, 0.05)
    save("wrench", fade(cut(clip("dev/386206", 0.10, 0.62), 200), 0.002, 0.1), -14.0, 0.05)
    save("latch", fade(cut(clip("dev/386204", 0.0, 0.25, 0.85), 150), 0.0005, 0.12), -14.0, 0.05)
    save("clank", fade(cut(clip("dev/386215", 0.0, 0.45, 0.8), 90), 0.0005, 0.3), -13.0, 0.05)
    save("parts", fade(cut(clip("dev/434333", 6.15, 6.95), 150), 0.02, 0.3), -14.0, 0.05)


if __name__ == "__main__":
    guns()
    low()
    flames()
    boat()
    attacks()
    alerts()
    loads()
    tools()
