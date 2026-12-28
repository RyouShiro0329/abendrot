"""剪煙幕彈、換彈種（主人 2026-12-28 選定，在遊戲裡）。全部是 CC0 錄音，只做剪輯、變速、濾波、疊在一起，沒有合成音；出處見 assets/sfx/CREDITS.txt。
打中裝甲做過兩輪候選，主人都選原聲，剪法已刪（要看就翻 git 紀錄 8e8b2b9）。
用法：python3 -I cut_metal.py 原始錄音資料夾 [只做這幾個,逗號分開]
  資料夾裡要有 raw/<Freesound 編號>.wav（FSD50K 的副本）。每個三個變化（0～2），輸出到 abendrot-godot/assets/sfx/"""
import subprocess, sys, pathlib
import numpy as np
from scipy.signal import butter, sosfilt

SRC = pathlib.Path(sys.argv[1]); SR = 48000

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
SHOT = (2.805, 8.385, 9.235, 13.155)
C = {
    # 主人 2026-12-28 選定，檔案在 assets/sfx/。煙幕彈：發射筒連著三發「砰砰砰」加短短的噴煙；換彈種：砲彈推進去，再關上
    'smoke': lambda: [mix(*[(t, g, mix((0, 1, tube(SHOT[(n + j) % 4], 1.7 * r * k)), (0, .5, vent(r * k)))) for j, (t, g, k) in enumerate(((0, 1, 1), (.12, .8, 1.06), (.25, .9, .96)))], (.10, .3, hiss(140716, s, 1.3, .9))) for n, (r, s) in enumerate(((1.0, .5), (.93, 1.4), (1.06, 2.0)))],
    'breech': lambda: [mix((0, .5, env(lp(raw(386195, .08, .26, r), 3500), .003, .1)), (.30, 1, bolt(149177, 1.335, .13, .85 * r, 5000)), (.30, .8, steel(a, .6, .2)), (.30, .4, thud(1.72, 1.1, .2))) for r, a in ((.7, 1.398), (.64, 2.592), (.76, 4.25))],
}

for k in sys.argv[2].split(',') if len(sys.argv) > 2 else C:
    xs = C[k](); to = SFX / f'{k}_'
    for n, x in enumerate(xs):
        i = np.flatnonzero(np.abs(x) > np.abs(x).max() * .004); x = x[i[0]:i[-1] + 1]
        x = env(x, .0005, min(.12, len(x) / SR / 3), 1); x = x / np.abs(x).max() * .89
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', f'{to}{n}.ogg'], input=x.astype('<f4').tobytes(), check=True)
        xs[n] = x
    print(k, [round(len(x) / SR, 2) for x in xs])
