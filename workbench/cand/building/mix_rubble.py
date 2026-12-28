#!/usr/bin/env python3
"""大型建築倒塌的聲音：磚石一路滾的循環（grind）、大塊砸到地上（fall_0～2）、小塊落地（chunk_0～3）。
用法：python mix_rubble.py 輸出資料夾 a|b|c（三組候選）。錄音都是 CC0：
381645 大石頭滾下短坡（實地錄音，四段）、703247／703248 工地磚瓦石塊整堆砸下、270300 幾噸重物從高處砸水泥地。"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "abendrot-godot/tools/sound"))
import cutter
from cutter import SR, clip, crisp, cut, dull, even, fade, glide, level, loop, mix, prompt, save
import numpy as np
KIND = sys.argv[2]
ROLL = [(0.25, 3.5), (8.75, 12.1), (20.05, 23.1), (28.0, 31.0)]      # 四段大石頭滾落
HIT = [(0.70, 3.4), (10.46, 12.4), (20.46, 23.1), (28.41, 31.0)]     # 從每一段最重的那一下開始
def roll(i, speed=1.0, sec=None, at=ROLL):
    a, b = at[i % 4]
    x = cut(clip("381645_5486695", a, b, speed), 45)
    x = x[:int(sec * SR)] if sec else x
    return x / np.abs(x).max()
def smash(i, speed=1.0, sec=None):
    return prompt(roll(i, speed, sec, HIT), 0.5, 0.004)
def heap(big=True, speed=1.0, sec=3.4):
    x = prompt(cut(clip("703247_13504080" if big else "703248_13504080", 0.0, sec * speed, speed), 40), 0.4, 0.006)
    return x / np.abs(x).max()
def drop(i, speed=1.0, high=None):
    a, b = ((15.12, 16.0), (55.72, 56.5))[i % 2]
    x = prompt(cut(clip("270300_1934171", a, b, speed), 28), 0.4, 0.004)
    x = dull(x, high) if high else x
    return fade(x / np.abs(x).max(), 0.001, 0.5)
def slam(x, keep=0.32, sec=0.1):
    """砸到地上那一下最響，之後馬上退下來，長長的尾音留著：聲音的重心才會落在畫面上砸地的那一刻"""
    n = np.arange(len(x)) / SR
    return x * (keep + (1 - keep) * np.exp(-np.maximum(0, n - 0.03) / sec))
def bed(speed, high=None):
    """四段滾落錯開疊成一整片，再接成循環：從哪裡開始播都差不多大聲"""
    n = int(5.0 * SR)
    y = np.zeros(n)
    for k in range(16):
        x = roll(k, speed * (0.88, 1.0, 1.1, 0.94)[(k // 4) % 4])
        at = int((k * 0.618 % 1) * n)
        y += np.roll(np.pad(fade(x, 0.02, 0.3), (0, max(0, n - len(x))))[:n], at)
    y = np.tile(y, 2)
    y = even(y, 0.25)[: n + int(0.4 * SR)]
    y = dull(y, high) if high else y
    save("grind", loop(y, 0.4), -20.0)
F, C = {"a": (-11.0, -13.0), "b": (-9.0, -16.0), "c": (-12.5, -14.0)}[KIND]
if KIND == "a":      # 磚瓦石塊整堆砸下，後面跟著石頭滾
    for i, s in enumerate((1.0, 0.9, 0.82)):
        save(f"fall_{i}", fade(slam(mix((0, 1.0, heap(True, s)), (0, 0.7, drop(i, 0.8, 400)), (0.45, 0.45, roll(i + 1, 0.9)))), 0.001, 1.0), F, 0.15)
    for i in range(4):
        save(f"chunk_{i}", fade(slam(mix((0, 0.8, smash(i, 1.0, 1.9)), (0, 0.4, heap(False, 1.1, 1.6)))), 0.001, 0.7), C, 0.15)
    bed(1.0)
elif KIND == "b":    # 全是大石頭：一塊一塊砸、一路滾
    for i, s in enumerate((0.8, 0.72, 0.76)):
        save(f"fall_{i}", fade(slam(mix((0, 1.0, smash(i + 2, s)), (0.06, 0.8, smash(i, s * 1.1)), (0, 0.8, drop(i, 0.75, 500)))), 0.001, 0.9), F, 0.15)
    for i in range(4):
        save(f"chunk_{i}", fade(slam(smash(i, 0.95, 2.2)), 0.001, 0.7), C, 0.15)
    bed(0.85)
else:                # 又重又悶：整面牆拍在地上
    for i, s in enumerate((0.72, 0.64, 0.68)):
        save(f"fall_{i}", fade(slam(mix((0, 1.0, drop(i, 0.7)), (0.02, 0.9, dull(heap(True, s, 3.8), 2600)), (0.5, 0.35, dull(roll(i, 0.75), 2500)))), 0.001, 1.1), F, 0.15)
    for i in range(4):
        save(f"chunk_{i}", fade(slam(mix((0, 0.7, drop(i, 1.0)), (0, 0.7, dull(smash(i, 0.8, 2.0), 3000)))), 0.001, 0.8), C, 0.15)
    bed(0.7, 1800)
for i in range(2):   # 打掉的零件、燈柱落地：重物砸到地上的一聲悶響
    save(f"thud_{i}", fade(cut(drop(i, 1.0, 1500), 60), 0.001, 0.4), -14.0, 0.1)
