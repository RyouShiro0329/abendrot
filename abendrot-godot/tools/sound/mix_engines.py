#!/usr/bin/env python3
"""剪出引擎聲：assets/sfx/heli.ogg（旋翼機，循環）、prop.ogg（螺旋槳機，循環）、diesel.ogg（登陸艇的柴油引擎，循環）、
roll.ogg（重型車輛在鐵軌上滾動，循環）、chuff_0～2.ogg（蒸汽機車排一口氣）。
錄音來自 FSD50K（Freesound 的授權整理版）裡標示 CC0 的片段，會自動下載；出處見 assets/sfx/CREDITS.txt。
用 tools/sound/setup.sh 裝好的 Python 執行：~/.cache/lunexia/earshot/bin/python tools/sound/mix_engines.py [輸出資料夾]"""
import numpy as np
from cutter import SR, clip, cut, even, loop, save


def main():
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
