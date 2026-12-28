"""把煙幕彈、換彈種、打中裝甲、部位破壞的候選聲剪出來。全部是 CC0 錄音，只做剪輯、變速、濾波、疊在一起，沒有合成音；出處見 workbench/cand/SOURCES.md。
用法：python3 -I cut_metal.py 原始錄音資料夾
  資料夾裡要有 raw/<Freesound 編號>.wav（FSD50K 的副本）
每個候選三個變化（_0～_2），輸出 workbench/cand/<項目>_<候選><變化>.ogg。響度在 pack.py 才對齊。"""
import subprocess, sys, pathlib
import numpy as np
from scipy.signal import butter, sosfilt

SRC = pathlib.Path(sys.argv[1]); OUT = pathlib.Path(__file__).resolve().parent.parent / 'cand'; SR = 48000

def raw(i, a=0, d=9, rate=1.0):     # 從第 a 秒取 d 秒；rate 小於 1＝放慢、變低
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(SRC / f'raw/{i}.wav'), '-af', f'atrim={a}:{a + d},aresample={SR},asetrate={int(SR * rate)},aresample={SR}',
        '-f', 'f32le', '-ac', '1', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(b, '<f4').astype(float)
hp = lambda x, f, n=2: sosfilt(butter(n, f, 'highpass', fs=SR, output='sos'), x)
lp = lambda x, f, n=2: sosfilt(butter(n, f, 'lowpass', fs=SR, output='sos'), x)
def env(x, a=.002, r=.2, pw=1.5):   # 開頭 a 秒淡入、最後 r 秒淡出
    n = len(x); t = np.arange(n) / SR
    return x * np.clip(t / a, 0, 1) * np.clip((n / SR - t) / r, 0, 1) ** pw
def mix(*parts):                    # (第幾秒, 大小, 聲音)…；每一段先拉到同樣的峰值再疊
    o = np.zeros(max(int(t * SR) + len(x) for t, _, x in parts))
    for t, g, x in parts:
        o[int(t * SR):int(t * SR) + len(x)] += g * x / np.abs(x).max()
    return o

vent = lambda r=1.0: env(raw(386356, 0, .12, r), .0005, .08)                               # 氣動鎚排氣：噗一聲，補手機聽得到的中音
tube = lambda a, r, d=.25, top=2000: env(lp(hp(raw(162263, a, d, r), 90), top), .001, .18) # 迫擊砲出膛，截短、濾掉高音＝發射筒的悶響
def hiss(i, a, d, r, up=.05, top=5500):                                                    # 噴煙：先衝出來，再慢慢弱掉
    x = lp(hp(raw(i, a, d, r), 350), top); t = np.arange(len(x)) / len(x)
    return env(x, up, .25) * (1 - t) ** 1.6
bolt = lambda i, a, d, r, top=6000: env(lp(hp(raw(i, a, d, r), 120), top), .002, d * .6 / r)   # 槍機、滑套的一個動作
thud = lambda a, r=1.0, d=.45: env(hp(lp(raw(400866, a, d, r), 2500), 130), .001, .3)      # 沉重金屬悶響
steel = lambda a, r, d=.42: env(hp(raw(340493, a, d, r), 160), .001, .3)                   # 鋼塊敲鋼塊
disk = lambda a, r, d=.4: env(hp(raw(340583, a, d, r), 150), .0005, .3)                    # 重鋼盤砸下去
drum = lambda i, a, r, d=.45: env(hp(raw(i, a, d, r), 160), .001, .35)                     # 敲空心鐵筒
anvil = lambda i, r, d=.28: env(lp(raw(i, 0, d, r), 5000), .0005, .3, 2)                   # 鐵鎚敲砧上的鋼板
sheet = lambda a, r, d=.3: env(hp(raw(340494, a, d, r), 160), .001, .2)                    # 敲厚鐵皮
iron = lambda i, r, top=5000, d=.5: env(lp(raw(i, 0, d, r), top), .001, .5)                # 角鐵、廢鋼丟在地上
floor = lambda r, d=.8: env(hp(raw(414848, .03, d, r), 110), .001, .5)                     # 大鐵件砸在地板上
tear = lambda a, d, r: env(lp(hp(raw(340521, a, d, r), 250), 4500), .04, .25)              # 鐵件硬刮過去

SHOT = (2.805, 8.385, 9.235, 13.155)
C = {
    # 煙幕彈：甲＝發射筒連著三發「砰砰砰」加短短的噴煙；乙＝一聲悶響後長長放氣；丙＝砰一聲帶著咻，後面是火藥燒的沙沙聲
    'smoke_a': [mix(*[(t, g, mix((0, 1, tube(SHOT[(n + j) % 4], 1.7 * r * k)), (0, .5, vent(r * k)))) for j, (t, g, k) in enumerate(((0, 1, 1), (.12, .8, 1.06), (.25, .9, .96)))], (.10, .3, hiss(140716, s, 1.3, .9))) for n, (r, s) in enumerate(((1.0, .5), (.93, 1.4), (1.06, 2.0)))],
    'smoke_b': [mix((0, 1, tube(a, 1.0, .45, 2500)), (0, .4, vent(.6)), (.04, .25, hiss(398077, s, .95, .5, .06, 3800))) for a, s in ((2.805, 1.0), (13.155, 1.2), (8.385, .9))],
    'smoke_c': [mix((0, 1, tube(a, 1.4 * r, .3, 3000)), (0, .7, env(lp(hp(raw(349814, .27, .62, .75 * r), 200), 5000), .004, .7, 1.6)), (.18, .22, hiss(140716, s, 1.0, .75, .15, 4500))) for a, r, s in ((13.155, 1.0, 2.2), (2.805, .92, 2.6), (9.235, 1.08, 1.7))],
    # 換彈種：甲＝厚重砲閂「喀咚」兩段；乙＝拉機槓「喀嚓」，最脆最短；丙＝砲彈推進去，再關上
    'breech_a': [mix((0, .8, env(hp(raw(117556, .53, .13, 1.2 * r), 160), .001, .06)), (0, .6, bolt(159710, 1.29, .09, .6 * r)), (.16, 1, env(hp(raw(117556, .66, .22, 1.2 * r), 160), .001, .12)), (.16, .7, bolt(i, b, .13, .6 * r)), (.16, .7, lp(steel(a, .55, .2), 2000))) for r, i, b, a in ((1.0, 159710, 1.70, .814), (.92, 159705, 2.83, 2.022), (1.08, 159710, 1.70, 3.148))],
    'breech_b': [mix((0, .9, env(raw(i, a, .11, r), .002, .08)), (.15, 1, env(raw(i, b, .16, r), .002, .1)), (.15, .4, thud(1.72, 1.3, .16))) for i, a, b, r in ((159710, 1.275, 1.68, .7), (159705, 1.46, 2.81, .7), (159710, 1.275, 1.68, .62))],
    'breech_c': [mix((0, .5, env(lp(raw(386195, .08, .26, r), 3500), .003, .1)), (.30, 1, bolt(149177, 1.335, .13, .85 * r, 5000)), (.30, .8, steel(a, .6, .2)), (.30, .4, thud(1.72, 1.1, .2))) for r, a in ((.7, 1.398), (.64, 2.592), (.76, 4.25))],
    # 打中裝甲：甲＝厚鋼板悶悶一聲「咚」，最低；乙＝硬脆的「鏗」；丙＝「匡」一聲帶一點鐵件顫動
    'hit_a': [env(lp(mix((0, 1, steel(a, .62)), (0, .4, thud(q, 1.1, .3))), 3500), .0005, .3) for a, q in ((1.398, 1.72), (2.592, 3.498), (3.148, 5.266))],
    'hit_b': [env(lp(mix((0, 1, anvil(i, r)), (0, .6, sheet(a, .9, .2))), 4000), .0005, .22) for i, r, a in ((386113, .65, .5), (386114, .6, .833), (386114, .68, 1.175))],
    'hit_c': [env(lp(mix((0, 1, iron(386215, r, 4000, .22)), (0, .8, disk(a, .6))), 3200), .0005, .25) for r, a in ((.5, 3.96), (.46, 2.926), (.55, 1.952))],
    # 部位破壞：甲＝啪地斷開、鋼材扯開、再砸到地上；乙＝整塊鋼板重摔、彈兩下；丙＝一堆鐵件嘩啦垮下來
    'part_a': [mix((0, 1, iron(386215, .5)), (0, .9, steel(q, .55)), (0, .5, thud(1.72, 1.0, .3)), (.06, .6, tear(a, .5, .75)), (.80, 1, floor(.85)), (.80, .6, steel(q, .5)), (.90, .4, iron(386218, .55))) for a, q in ((.82, 1.398), (4.6, 2.592), (6.2, 3.148))],
    'part_b': [mix((0, 1, floor(r, .9)), (0, .9, env(hp(raw(334683, .8, .6, .6), 110), .001, .5)), (0, .6, steel(a, .5)), (.55, .8, steel(a, .5)), (.55, .4, thud(q, .9)), (.95, .5, steel(b, .55)), (1.2, .3, steel(a, .6))) for r, a, b, q in ((.75, 2.592, 1.398, 1.72), (.68, 3.148, 2.022, 3.498), (.82, 1.398, 2.592, 5.266))],
    'part_c': [mix((0, .8, thud(q, .8)), (0, .8, drum(340496, a, .55)), (0, .7, iron(386218, .6)), (.05, .9, env(lp(raw(340574, .30, 1.3, .8), 5000), .002, 1.2)), (.35, .7, env(lp(hp(raw(340579, .1, .8, .8), 150), 4500), .002, .6)), (.42, .5, iron(386214, .5)), (.75, .8, steel(b, .55)), (.75, .5, iron(386218, .5)), (1.05, .4, iron(386215, .6))) for q, a, b in ((1.72, 1.08, 2.592), (3.498, 3.43, 1.398), (5.266, 6.548, 3.148))],
}

OUT.mkdir(exist_ok=True)
for k, xs in C.items():
    for n, x in enumerate(xs):
        i = np.flatnonzero(np.abs(x) > np.abs(x).max() * .004); x = x[i[0]:i[-1] + 1]
        x = env(x, .0005, min(.12, len(x) / SR / 3), 1); x = x / np.abs(x).max() * .89
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', str(OUT / f'{k}{n}.ogg')], input=x.astype('<f4').tobytes(), check=True)
        xs[n] = x
    print(k, [round(len(x) / SR, 2) for x in xs])
