#!/usr/bin/env python3
"""剪出座機近距離重火力組（霰彈砲、噴火器、打樁機、多管火箭）的音效候選，放進工作台給主人挑；選定後才放進遊戲。
錄音全部是 CC0，會自動下載；出處見 workbench/cand/SOURCES.md。
用法：python3 tools/sound/mix_close.py ../workbench/cand（需要 numpy、scipy、soundfile、ffmpeg）
檔名 <項目>_<a|b><第幾個變化>.ogg，噴火器另有 flm_<a|b>_on.ogg＝點火那一下。"""
import numpy as np
from cutter import SR, clip, crisp, cut, dull, fade, hush, level, loop, mix, prompt, save, tidy

rng = np.random.default_rng(11)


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
        # 甲：真的霰彈槍放慢成大口徑，爆裂聲清楚，後面帶一點空曠的回音
        crack = prompt(cut(clip(src, a, b, k), 90))
        far = cut(clip("dev/431825", .58, 1.45, .85), 150)
        x = mix((0, 1.0, even_up(bloom(crack, .05, .30))), (.0, .55, even_up(bloom(low, .02, .15))), (.05, .28, even_up(fade(far, .03, .5))))
        save(f"sct_a{i}", tidy(fade(crisp(x, 2200, .6), .0005, .25), -10.0), q="5")
    for i, (at, k) in enumerate(((2.79, .92), (2.79, .84), (2.79, 1.0))):
        # 乙：榴彈發射筒那種悶重的「轟」，少一點爆裂、多一點身體感，收得快
        tube = prompt(clip("dev/162263", at, at + .75, k))
        gun = prompt(clip("dev/162258", 0, .75, .80 + .05 * i))
        x = mix((0, 1.0, even_up(bloom(tube, .04, .20))), (0, .75, even_up(bloom(gun, .03, .16))), (0, .6, even_up(bloom(low, .02, .12))))
        save(f"sct_b{i}", tidy(fade(crisp(x, 1500, .5), .0005, .2), -10.0), q="5")


def flame():
    roar = clip("dev/244230", 0.5, 14.5, .78)                                     # 大型瓦斯除草火槍：喉音很重的噴射聲
    hiss = clip("dev/182359", 9.0, 15.0)                                          # 高壓氣體噴出去的嘶聲
    fire = clip("dev/387924", 1.0, 18.0)                                          # 大火（遊戲現在用的那段錄音）
    air = clip("dev/176724", 0.1, 3.2, .9)                                        # 熱氣球的燃燒器
    lit = prompt(clip("dev/244229", 7.06, 8.2, .85))                              # 除草火槍點著的那一下
    lit2 = clip("dev/176724", 0.0, 1.0, .9)
    n = int(.55 * SR)
    part = lambda x, t: x[int(t * SR):int(t * SR) + n]
    for i in range(4):
        # 甲：高壓噴射，又緊又衝，像噴燈放大
        x = mix((0, 1.0, even_up(cut(part(roar, 1.0 + 3.1 * i), 140))), (0, .32, even_up(cut(part(hiss, .4 + 1.2 * i), 2500))))
        save(f"flm_a{i}", tidy(fade(x, .06, .30), -14.0, .1), q="5")
        # 乙：大火翻捲，比較寬、比較低，像一大團火一直往外滾
        x = mix((0, 1.0, even_up(cut(part(fire, 1.0 + 3.7 * i), 130))), (0, .7, even_up(cut(part(air, .2 + .6 * i), 110))))
        save(f"flm_b{i}", tidy(fade(x, .06, .30), -14.0, .1), q="5")
    pop = prompt(dull(clip("dev/162263", 2.795, 3.2, .9), 500))                   # 點著那一瞬間的「噗」；火一出來聲音就要到，不能先漏氣再點
    x = mix((0, .8, even_up(bloom(pop, .01, .05))), (0, 1.0, even_up(fade(cut(lit, 120), .002, .6))), (0, .35, even_up(fade(cut(hiss[:int(.5 * SR)], 2500), .002, .4))))
    save("flm_a_on", tidy(fade(x, .001, .45), -11.5, .1), q="5")
    x = mix((0, 1.0, even_up(bloom(pop, .03, .12))), (0, .9, even_up(fade(cut(lit2, 90), .01, .5))), (0, .4, even_up(fade(cut(lit, 120), .002, .6))))
    save("flm_b_on", tidy(fade(x, .001, .45), -11.5, .1), q="5")


def pile():
    vent = cut(clip("dev/386356", 0.03, .5), 300)                                 # 空氣錘排氣：噗嘶
    back = clip("dev/340493", 2.95, 3.5, .7)                                      # 鋼撞鋼：樁收回來卡住
    low = dull(clip("dev/162263", 2.795, 3.3, .7), 200)
    for i, (h, k) in enumerate(((.34, .62), (.74, .58), (1.29, .66))):
        # 甲：火藥炸開、鋼樁砸進去、洩氣、收回來鎖住，四個動作分得清楚
        boom = prompt(clip("dev/67507", 0, .3, .8))
        hit = prompt(clip("dev/386374", h, h + .17, k))                           # 50 公斤動力錘砸燒紅的鋼
        x = mix((0, .9, even_up(bloom(boom, .03, .09))), (.035, 1.0, even_up(bloom(hit, .05, .16))), (0, .7, even_up(bloom(low, .03, .14))),
                (.26, .22, even_up(fade(vent, .004, .25))), (.95, .20, even_up(fade(prompt(back), .001, .3))))
        save(f"pil_a{i}", tidy(fade(crisp(x, 1800, .4), .0005, .3), -9.0), q="5")
    for i, (at, k) in enumerate(((0.0, .80), (2.10, .74), (4.21, .78))):
        # 乙：真的打樁機，一下悶重的「鏗——」帶著餘震，不拖後面的機械聲
        ram = prompt(clip("dev/412401", at, at + .75, k))
        hit = prompt(clip("dev/386374", .74, .91, .5))
        x = mix((0, 1.0, even_up(bloom(ram, .06, .30))), (0, .6, even_up(bloom(hit, .05, .2))), (0, .8, even_up(bloom(low, .03, .16))))
        save(f"pil_b{i}", tidy(fade(crisp(x, 1500, .5), .0005, .35), -9.0), q="5")


def rockets():
    push = clip("dev/387924", 3.0, 9.0, 1.25)                                     # 推進藥燃燒的身體
    for i, (src, a, b, k) in enumerate((("dev/349788", .42, 1.15, .42), ("dev/349787", .42, 1.15, .46), ("dev/349786", .40, 1.1, .40), ("dev/349788", .42, 1.15, .50))):
        # 甲：固體火箭「咻——」，一支一支聽得出來，尾巴往遠處收
        fly = prompt(cut(clip(src, a, b, k), 250))
        body = cut(push[int((.3 + i) * SR):int((.95 + i) * SR)], 120)
        x = mix((0, 1.0, even_up(bloom(fly, .10, .35))), (0, .6, even_up(bloom(body, .06, .22))))
        save(f"mrl_a{i}", tidy(fade(x, .002, .35), -11.5), q="5")
        # 乙：發射管「砰」一聲推出去，再接短短的噴焰，八發連起來像打鼓
        pop = prompt(clip("eval/161405", 5.93, 6.6, .62 + .05 * i))
        tube = prompt(dull(clip("dev/162263", 2.795, 3.2, 1.0 + .06 * i), 700))
        x = mix((0, 1.0, even_up(bloom(pop, .05, .16))), (0, .7, even_up(bloom(tube, .02, .10))), (.03, .35, even_up(bloom(fly, .05, .18))))
        save(f"mrl_b{i}", tidy(fade(x, .001, .25), -11.5), q="5")


if __name__ == "__main__":
    shotgun(); flame(); pile(); rockets()
