"""剪煙幕彈、換彈種（主人已選定，在遊戲裡）與打中裝甲的候選。全部是 CC0 錄音，只做剪輯、變速、濾波、疊在一起，沒有合成音；出處見 workbench/cand/SOURCES.md 與 assets/sfx/CREDITS.txt。
打中裝甲第二輪：主人要「符合遊戲風格」。量過主人留下的聲音：從低音到高音都有、像沙礫一樣雜、0.2 秒內就收掉；第一輪退回的都是會鏗鏗響的乾淨金屬。所以用 fit() 把頻譜往原本的命中聲收。
用法：python3 -I cut_metal.py 原始錄音資料夾 [只做這幾個,逗號分開]
  資料夾裡要有 raw/<Freesound 編號>.wav（FSD50K 的副本）
每個三個變化（0～2）。候選輸出到 workbench/cand/，選定的輸出到 abendrot-godot/assets/sfx/。響度在 pack.py 才對齊。"""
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

SFX = pathlib.Path(__file__).resolve().parents[2] / 'abendrot-godot/assets/sfx'
def sfx(name):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(SFX / f'{name}.ogg'), '-ar', str(SR), '-ac', '1', '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(b, '<f4').astype(float)
BANDS = np.geomspace(60, 16000, 19)
def tone(x):                        # 各頻段的大小（分貝）
    F = np.abs(np.fft.rfft(x)) ** 2; f = np.fft.rfftfreq(len(x), 1 / SR)
    b = np.array([F[(f >= lo) & (f < hi)].sum() / F.sum() for lo, hi in zip(BANDS, BANDS[1:])])
    return 10 * np.log10(b + 1e-7)
LIKE = np.mean([tone(sfx(f'hit_{i}')) for i in range(3)], 0)
def fit(x, k, dirt=1.4, hold=.12):  # 開頭切齊、收短，頻譜往原本的命中聲靠 k 成，再壓厚一點（像舊錄音帶過載的顆粒感）
    a = np.abs(x); x = x[max(0, int(np.argmax(a > .25 * a.max())) - 24):]; x = x * np.exp(-np.arange(len(x)) / SR / hold)
    d = np.clip((LIKE - tone(x)) * k, -12, 14); mid = np.sqrt(BANDS[1:] * BANDS[:-1]); n = len(x) + SR // 4
    f = np.fft.rfftfreq(n, 1 / SR); y = np.fft.irfft(np.fft.rfft(x, n) * 10 ** (np.interp(np.log(f + 1), np.log(mid + 1), d) / 20), n)[:len(x)]
    return np.tanh(y / np.abs(y).max() * dirt)
punch = lambda a, r=1.0: env(lp(raw(162263, a, .22, r), 260), .001, .16)                    # 迫擊砲的低音：打進去那一下的重量
bang = lambda a, r, d=.32: env(raw(340495, a, d, r), .0005, .22)                            # 重擊鐵板，整塊悶響、沒有清脆的尾音
target = lambda i, a, r, d=.26: env(raw(i, a, d, r), .0005, .2)                             # 手槍實彈打在鋼靶上，從靶後面錄
grit = lambda a, d, r=1.0: env(hp(raw(171971, a, d, r), 900), .004, d * .8 / r, 2)          # 爆破後碎石落下的沙沙聲
rust = lambda a, d, r=1.0: env(hp(raw(340579, a, d, r), 500), .002, d * .7 / r, 2)          # 翻動廢鐵

snap = lambda n: env(hp(raw(148838, (.281, 1.301, 2.611)[n], .03, 1.15), 500), .0002, .025)    # 彈頭撞上鋼板的那一下，最脆的 30 毫秒

SHOT = (2.805, 8.385, 9.235, 13.155)
C = {
    # 主人 2026-12-28 選定，檔案在 assets/sfx/。煙幕彈：發射筒連著三發「砰砰砰」加短短的噴煙；換彈種：砲彈推進去，再關上
    'smoke': lambda: [mix(*[(t, g, mix((0, 1, tube(SHOT[(n + j) % 4], 1.7 * r * k)), (0, .5, vent(r * k)))) for j, (t, g, k) in enumerate(((0, 1, 1), (.12, .8, 1.06), (.25, .9, .96)))], (.10, .3, hiss(140716, s, 1.3, .9))) for n, (r, s) in enumerate(((1.0, .5), (.93, 1.4), (1.06, 2.0)))],
    'breech': lambda: [mix((0, .5, env(lp(raw(386195, .08, .26, r), 3500), .003, .1)), (.30, 1, bolt(149177, 1.335, .13, .85 * r, 5000)), (.30, .8, steel(a, .6, .2)), (.30, .4, thud(1.72, 1.1, .2))) for r, a in ((.7, 1.398), (.64, 2.592), (.76, 4.25))],
    # 打中裝甲第二輪：甲＝原本的命中聲墊上整塊鐵板的悶響，最接近現在、更厚；乙＝真槍打在鋼靶上放慢，加火藥爆開；丙＝鐵板重擊帶著碎鐵片噴開
    'hit_a': lambda: [fit(mix((0, 1, env(sfx(f'hit_{n}')[:int(.5 * SR)], .0002, .3)), (0, .9, bang(a, .72)), (0, .5, punch(SHOT[n]))), .6) for n, a in enumerate((.167, .797, 1.457))],
    'hit_b': lambda: [fit(mix((0, 1.3, snap(n)), (0, 1, target(i, a, r)), (0, .6, punch(SHOT[n], 1.2)), (.012, .35, grit(.05 + n * .1, .3))), .75) for n, (i, a, r) in enumerate(((148838, .283, .62), (148837, 1.803, .58), (148838, 2.613, .66)))],
    'hit_c': lambda: [fit(mix((0, 1.4, snap(n)), (0, 1, bang(a, .6, .28)), (0, .55, punch(SHOT[n], .9)), (.012, .3, rust(q, .3, .85)), (.03, .2, grit(.2 + n * .1, .3))), .7) for n, (a, q) in enumerate(((.797, .02), (1.457, .3), (.167, .55)))],
}

OUT.mkdir(exist_ok=True)
for k in sys.argv[2].split(',') if len(sys.argv) > 2 else C:
    xs = C[k](); to = OUT / k if k.startswith('hit') else SFX / f'{k}_'
    for n, x in enumerate(xs):
        i = np.flatnonzero(np.abs(x) > np.abs(x).max() * .004); x = x[i[0]:i[-1] + 1]
        x = env(x, .0005, min(.12, len(x) / SR / 3), 1); x = x / np.abs(x).max() * .89
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', f'{to}{n}.ogg'], input=x.astype('<f4').tobytes(), check=True)
        xs[n] = x
    print(k, [round(len(x) / SR, 2) for x in xs])
