#!/usr/bin/env python3
"""剪出座機近距離重火力組的音效：霰彈砲 sct、噴火器 flm（flare＝點著那一下）、打樁機 pil、多管火箭 mrl。
主人 2027-01-02 在工作台從每種兩個候選裡挑的；沒選上的剪法在提交 49b62d77。
錄音全部是 CC0，會自動下載；出處見 assets/sfx/CREDITS.txt。
用法：python3 tools/sound/mix_close.py（需要 numpy、scipy、soundfile、ffmpeg），存進 assets/sfx/，再跑一次 --import
變化之間差多少（EVEN）照試聽時對齊過的倍數：同一種聲音每一段要一樣響，播放的音量寫在 scripts/audio/sound.gd。"""
import numpy as np
from cutter import SR, clip, crisp, cut, dull, fade, level, mix, prompt, save, tidy

EVEN = {"sct": (1, .99, 1), "flm": (.947, 1, .947, 1), "pil": (1, .974, .882), "mrl": (.918, .918, 1, .951)}


def keep(name, i, x, **more):
    save(f"{name}_{i}", x * EVEN[name][i], **more)


def even_up(x, db=-12.0, win=0.05):
    """每一層先調成一樣響，疊的比例才看得懂"""
    return x * 10 ** ((db - level(x, win)) / 20)


def bloom(x, a, tail):
    """砲聲：開頭要在，後面照 tail 秒衰減"""
    n = np.arange(len(x)) / SR
    return fade(x * np.exp(-np.maximum(0, n - a) / tail), 0.001, 0.12)


def shotgun():
    low = dull(clip("dev/162263", 2.795, 3.3, 0.8), 260)                          # 120 迫擊砲發射的低音
    for i, (src, a, b, k) in enumerate((("dev/164646", .07, .66, .74), ("dev/164667", .04, .66, .70), ("dev/164646", .07, .66, .66))):
        # 真的霰彈槍放慢成大口徑，爆裂聲清楚，後面帶一點空曠的回音
        crack = prompt(cut(clip(src, a, b, k), 90))
        far = cut(clip("dev/431825", .58, 1.45, .85), 150)
        x = mix((0, 1.0, even_up(bloom(crack, .05, .30))), (.0, .55, even_up(bloom(low, .02, .15))), (.05, .28, even_up(fade(far, .03, .5))))
        keep("sct", i, tidy(fade(crisp(x, 2200, .6), .0005, .25), -10.0), q="5")


def flame():
    fire = clip("dev/387924", 1.0, 18.0)                                          # 大火（遊戲現在用的那段錄音）
    air = clip("dev/176724", 0.1, 3.2, .9)                                        # 熱氣球的燃燒器
    lit = prompt(clip("dev/244229", 7.06, 8.2, .85))                              # 除草火槍點著的那一下
    lit2 = clip("dev/176724", 0.0, 1.0, .9)
    n = int(.55 * SR)
    part = lambda x, t: x[int(t * SR):int(t * SR) + n]
    for i in range(4):
        # 大火翻捲，比較寬、比較低，像一大團火一直往外滾
        x = mix((0, 1.0, even_up(cut(part(fire, 1.0 + 3.7 * i), 130))), (0, .7, even_up(cut(part(air, .2 + .6 * i), 110))))
        keep("flm", i, tidy(fade(x, .06, .30), -14.0, .1), q="5")
    pop = prompt(dull(clip("dev/162263", 2.795, 3.2, .9), 500))                   # 點著那一瞬間的「噗」；火一出來聲音就要到，不能先漏氣再點
    x = mix((0, 1.0, even_up(bloom(pop, .03, .12))), (0, .9, even_up(fade(cut(lit2, 90), .01, .5))), (0, .4, even_up(fade(cut(lit, 120), .002, .6))))
    save("flare", tidy(fade(x, .001, .45), -11.5, .1), q="5")


def pile():
    vent = cut(clip("dev/386356", 0.03, .5), 300)                                 # 空氣錘排氣：噗嘶
    back = clip("dev/340493", 2.95, 3.5, .7)                                      # 鋼撞鋼：樁收回來卡住
    low = dull(clip("dev/162263", 2.795, 3.3, .7), 200)
    for i, (h, k) in enumerate(((.34, .62), (.74, .58), (1.29, .66))):
        # 火藥炸開、鋼樁砸進去、洩氣、收回來鎖住，四個動作分得清楚
        boom = prompt(clip("dev/67507", 0, .3, .8))
        hit = prompt(clip("dev/386374", h, h + .17, k))                           # 50 公斤動力錘砸燒紅的鋼
        x = mix((0, .9, even_up(bloom(boom, .03, .09))), (.035, 1.0, even_up(bloom(hit, .05, .16))), (0, .7, even_up(bloom(low, .03, .14))),
                (.26, .22, even_up(fade(vent, .004, .25))), (.95, .20, even_up(fade(prompt(back), .001, .3))))
        keep("pil", i, tidy(fade(crisp(x, 1800, .4), .0005, .3), -9.0), q="5")


def rockets():
    push = clip("dev/387924", 3.0, 9.0, 1.25)                                     # 推進藥燃燒的身體
    for i, (src, a, b, k) in enumerate((("dev/349788", .42, 1.15, .42), ("dev/349787", .42, 1.15, .46), ("dev/349786", .40, 1.1, .40), ("dev/349788", .42, 1.15, .50))):
        # 固體火箭「咻——」，一支一支聽得出來，尾巴往遠處收
        fly = prompt(cut(clip(src, a, b, k), 250))
        body = cut(push[int((.3 + i) * SR):int((.95 + i) * SR)], 120)
        x = mix((0, 1.0, even_up(bloom(fly, .10, .35))), (0, .6, even_up(bloom(body, .06, .22))))
        keep("mrl", i, tidy(fade(x, .002, .35), -11.5), q="5")


if __name__ == "__main__":
    shotgun(); flame(); pile(); rockets()
