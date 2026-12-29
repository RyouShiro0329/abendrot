#!/usr/bin/env python3
"""剪出戰場與介面的音效（座機的旋轉機砲、汽笛、警報、維修…），取代以前用程式算出來的聲音。煙幕彈、換彈種由 workbench/tools/cut_metal.py 剪。主人指定用合成音的 8 個在 mix_kept.py。
錄音全部是 CC0，會自動下載；出處見 assets/sfx/CREDITS.txt。
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_effects.py [輸出資料夾]"""
import subprocess
from pathlib import Path
import numpy as np
from cutter import SR, clip, crisp, cut, dull, even, fade, glide, hush, level, loop, mix, prompt, save, tidy

rng = np.random.default_rng(7)
SFX = Path(__file__).resolve().parents[2] / "assets/sfx"
CAL50 = "dev/160355"          # 美軍 .50 機槍實彈，每一發都分得開
GUN = -11.5                    # 座機機砲的音量（手機喇叭放得出來的部分）：連射時要在音樂之上、主砲之下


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
        # 座機旋轉機砲三型，照各自的射速（arsenal.gd 的 cd）：標準、高速、重型。放慢讓口徑聽起來大一號。一段幾發要和 scripts/audio/autofire.gd 的 OWN 一致
        for name, count, gap, speed in (("mgP", 4, 0.07, 0.86), ("mgPf", 6, 0.045, 0.98), ("mgPh", 2, 0.125, 0.72)):
            x = burst(rounds, count, gap, speed, 0.3)
            save(f"{name}_{i}", tidy(crisp(x, 1500, 1.3) + 0.5 * dull(x, 220), GUN), q="5")      # 低音只加一點：手機喇叭放不出來，還會占掉音量


def low():
    # 低頻砲響：120 公釐迫擊砲發射的低音部分，墊在火砲、爆炸、重物落地底下
    x = dull(clip("dev/162263", 2.795, 3.3, 0.75), 230)
    save("thump", fade(x * np.exp(-np.arange(len(x)) / SR / 0.14), 0.002, 0.2), -6.0, 0.05, phone=False)


def flames():
    """噴火器：火焰一直噴的聲音切三段，每 0.22 秒接一段"""
    for i, t in enumerate((1.0, 2.3, 3.6)):
        save(f"flame_{i}", fade(cut(clip("dev/387924", t, t + 0.55), 220), 0.06, 0.3), -14.0, 0.1)


def boat():
    save("spray_0", fade(prompt(cut(clip("dev/417786", 0.18, 1.5, 0.9), 150)), 0.002, 0.8), -14.0, 0.3)
    save("spray_1", fade(cut(clip("dev/417786", 0.45, 1.6, 1.15), 150), 0.06, 0.7), -14.0, 0.3)
    # 絞盤鬆開到跳板落地約 1.5 秒（world/landing_craft.gd 的 FALL），鏈條剛好一路響到落地
    down, up = clip("dev/386173", 0.03, 0.56, 0.8), clip("dev/386172", 0.0, 0.42, 0.75)
    up = up * np.abs(down).max() / np.abs(up).max()
    save("chain", fade(mix((0, 1, down), (0.33, 0.6, up), (0.70, 0.9, down), (0.97, 0.6, up)), 0.002, 0.3), -14.0, 0.1)
    save("slam", fade(prompt(clip("dev/406197", 0.30, 1.5, 0.7)), 0.002, 0.9), -9.0, 0.05)


def attacks():
    """真正在攻擊、在移動的東西發出的聲音：汽笛、敵機俯衝（循環，跟著那架飛機）、空投箱落地"""
    save("horn", fade(cut(clip("dev/71778", 0.35, 3.1), 120), 0.15, 0.6), -12.0, 0.5)
    save("dive", loop(cut(glide(even(clip("437796_2524442", 9.0, 17.5), 0.5), 1.5, 1.5), 170)[:int(4.4 * SR)], 0.4), -17.0)
    save("crate", fade(prompt(crate()), 0.002, 0.7), -14.0, 0.1)


def alerts():
    """提示音裡用錄音的：小號、起霧的風（這兩個很久才一次，完整播放）、無線電；武裝列車出動用的是同一支汽笛 horn。空襲、火箭齊射、完成目標、補給箱在 mix_kept.py"""
    save("bell2", fade(cut(clip("855458_71257", 4.62, 8.83), 120), 0.02, 0.8), -14.0, 0.5)
    save("wind", fade(even(cut(clip("dev/327771", 4.3, 9.4), 140), 0.8), 0.9, 2.0), -17.0, 0.5)
    # 無線電收到東西：調頻雜訊，只留通話頻寬
    for i, (name, a, b) in enumerate((("812929_9839964", 0.10, 0.62), ("812929_9839964", 1.62, 2.1), ("552160_716433", 3.0, 3.5))):
        save(f"radio_{i}", fade(dull(cut(clip(name, a, b), 320), 3400), 0.004, 0.10), -15.0, 0.1)


def crate():
    """補給木箱落地：箱子、箱裡的東西、吊鏈"""
    top = lambda x: x / np.abs(x).max()
    box, rattle, chain = top(clip("dev/138084", 1.93, 2.6, 0.62)), top(clip("dev/164587", 0.0, 1.45, 0.85)), top(clip("dev/340534", 0.12, 0.42, 0.8))
    parts = ((0, 1, fade(box, 0.002, 0.5)), (0, 0.6, fade(top(dull(box, 300)), 0.002, 0.5)), (0.10, 0.35, fade(chain, 0.002, 0.2)), (0.28, 0.3, fade(rattle[int(0.2 * SR):], 0.002, 0.6)))
    return mix(*parts)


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


CRACKS = (0.119, 0.446, 0.605, 0.656, 0.770, 0.851, 0.896, 0.965, 1.073, 1.160, 1.232, 1.45)      # 每一聲裂響從第幾秒開始（最後一個是結尾）


def tree():
    """樹折斷：真的把大樹鋸倒的錄音，照每一聲裂響切開。遊戲裡樹倒到哪個角度就放哪一聲（fx/tree_fall.gd 的 CRACKS），聲音才跟得上動畫。
    整段用同一個音量，不要一聲一聲各自調大小"""
    x = fade(hush(cut(clip("eval/169127", 12.945, 14.395), 130), 0.3, 0.22), 0.004, 0.4)
    x = np.tanh(x / np.abs(x).max() * 0.95 / 0.9) * 0.9
    for i, (a, b) in enumerate(zip(CRACKS, CRACKS[1:])):
        s = fade(x[int(a * SR):int(b * SR)], 0.0008, 0.02)
        save(f"crack_{i}", s, level(cut(s, 350), 0.05), 0.05)
    # 樹冠著地：腳步那種悶響，加同一段錄音裡整棵樹倒地掃過地面
    raw = sfx("step_0")
    thud = np.interp(np.arange(0, len(raw) - 1, 0.85), np.arange(len(raw)), raw)
    sweep = cut(clip("eval/169127", 17.0, 18.9), 55)
    sweep *= np.minimum(1, np.arange(len(sweep)) / SR / 0.03) * np.clip((1.9 - np.arange(len(sweep)) / SR) / 1.5, 0, 1) ** 2
    x = mix((0, 0.8, thud / np.abs(thud).max()), (0, 0.62, sweep / np.abs(sweep).max()))
    x = x / np.abs(x).max() * 0.245                                # 和折斷聲的比例照主人試聽時的樣子
    save("timber", x, level(cut(x, 350)))


def sfx(name):
    """已經在 assets/sfx/ 裡的錄音"""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(SFX / (name + ".ogg")), "-f", "f32le", "-ar", str(SR), "-ac", "1", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def olds():
    """舊版搬來的錄音（沒有留原始檔）：開頭的空白剪掉，按下去、炸開的那一刻就出聲。已經剪過的再跑一次不會變"""
    for name in ("click", "xboom_1", "xboom_2", "xboom_3"):
        x = sfx(name)
        y = prompt(x, 0.3, 0.004)
        if len(x) - len(y) > 0.012 * SR:
            save(name, y, q="5")


def thud():
    """打掉的零件、燈柱掉到地上：重物從高處砸在水泥地的一聲悶響，只留低音。以前誤用座機的腳步聲（主人 2026-12-28 在工作台選定）"""
    for i, (a, b) in enumerate(((15.12, 16.0), (55.72, 56.5))):
        x = dull(prompt(cut(clip("270300_1934171", a, b), 28), 0.4, 0.004), 1500)
        save(f"thud_{i}", fade(cut(fade(x / np.abs(x).max(), 0.001, 0.5), 60), 0.001, 0.4), -14.0, 0.1)


def grind():
    """建築倒塌時磚石磨動的循環：主人選的石頭滾落聲（pd_6），把忽大忽小拉平再接成循環，音量由 scripts/audio/ruin_sound.gd 跟著磚石的動作調"""
    x = loop(cut(even(sfx("pd_6")[int(0.05 * SR):int(1.85 * SR)], 0.12), 160), 0.4)
    save("grind", x + 0.9 * np.roll(x, len(x) // 2) + 0.6 * np.roll(x, len(x) // 5), -20.0)      # 錯開疊幾份，從哪裡開始播都差不多大聲


def tools():
    save("tap", fade(cut(clip("414260_2422703", 0.28, 3.28), 120), 0.005, 0.15), -16.0, 0.5)      # 安裝炸藥要 3 秒，錄音也剛好 3 秒
    for i, x in enumerate(ticks("dev/132340", 0.0, 3.2, 350, 0.35, 0.12, 0.085)[1:9]):
        save(f"tick_{i}", x, -14.0, 0.02)
    for i, (a, b) in enumerate(((0.74, 1.12), (1.58, 1.98), (2.35, 2.75))):
        save(f"weld_{i}", fade(prompt(cut(clip("dev/396240", a, b), 250)), 0.001, 0.12), -15.0, 0.05)
    save("wrench", fade(cut(clip("dev/386206", 0.10, 0.62), 200), 0.002, 0.1), -14.0, 0.05)
    save("latch", fade(cut(clip("dev/386204", 0.0, 0.25, 0.85), 150), 0.0005, 0.12), -14.0, 0.05)
    save("clank", fade(cut(clip("dev/386215", 0.0, 0.45, 0.8), 90), 0.0005, 0.3), -13.0, 0.05)
    save("parts", fade(prompt(cut(clip("dev/434333", 6.15, 6.95), 150)), 0.002, 0.3), -14.0, 0.05)


if __name__ == "__main__":
    guns()
    low()
    flames()
    boat()
    attacks()
    alerts()
    tree()
    olds()
    thud()
    grind()
    tools()
