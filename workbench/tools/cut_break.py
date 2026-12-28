"""把樹籬、石牆、木箱、大型建築「被打爛」的候選聲剪出來。全部是 CC0 錄音，只做剪輯、變速、濾低頻、疊在一起；出處見 workbench/cand/SOURCES.md。
用法：python3 -I cut_break.py 原始錄音資料夾
  資料夾裡要有 raw/<Freesound 編號>.wav（FSD50K 的副本）和 oga/z/bfh1_*.ogg（OpenGameArt「75 CC0 breaking / falling / hit sfx」）
每個候選三個變化（_0～_2），輸出 workbench/cand/<項目>_<候選><變化>.ogg。響度在 pack.py 才對齊。"""
import subprocess, sys, pathlib
import numpy as np
from scipy.signal import butter, sosfilt

SRC = pathlib.Path(sys.argv[1]); HERE = pathlib.Path(__file__).resolve().parent.parent; OUT = HERE / 'cand'
SFX = HERE.parent / 'abendrot-godot/assets/sfx'; SR = 48000

def load(p, a=0, d=9, rate=1.0):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(d), '-i', str(p), '-af', f'aresample={SR},asetrate={int(SR * rate)},aresample={SR}',
        '-f', 'f32le', '-ac', '1', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(b, '<f4').astype(float)
raw = lambda i, a=0, d=9, r=1.0: load(SRC / f'raw/{i}.wav', a, d, r)
oga = lambda n, r=1.0, a=0, d=9: load(SRC / f'oga/z/bfh1_{n}.ogg', a, d, r)
sfx = lambda n, r=1.0: load(SFX / f'{n}.ogg', 0, 9, r)
hp = lambda x, f, n=2: sosfilt(butter(n, f, 'highpass', fs=SR, output='sos'), x)
lp = lambda x, f, n=2: sosfilt(butter(n, f, 'lowpass', fs=SR, output='sos'), x)
def env(x, a=.003, r=.2, pw=1.5):
    n = len(x); t = np.arange(n) / SR
    return x * np.clip(t / a, 0, 1) * np.clip((n / SR - t) / r, 0, 1) ** pw
def mix(*parts):                    # (第幾秒, 大小, 聲音)…；每一段先拉到同樣的峰值再疊
    o = np.zeros(max(int(t * SR) + len(x) for t, _, x in parts))
    for t, g, x in parts:
        o[int(t * SR):int(t * SR) + len(x)] += g * x / np.abs(x).max()
    return o

R = lambda n, r=1.0: hp(oga(n, r), 45)
C = {
    # 石牆：甲＝先裂開、石塊一塊一塊掉；乙＝整段垮下來，比較重；丙＝只有一聲悶裂，最短
    'wall_a': [mix((0, .8, R('rock_breaking_01', .8)), (.12, 1, R('rock_falling_%s' % k, .85))) for k in ('01', '03', '09')],
    'wall_b': [mix((0, .9, R('rock_breaking_03', .6)), (.03, .7, lp(R(k, .6), 5000)), (.22, 1, R(q, .65)), (.5, .6, R(z, .7)))
               for k, q, z in (('breaking_01', 'rock_falling_01', 'rock_falling_05'), ('falling_01', 'rock_falling_03', 'rock_falling_08'), ('falling_02', 'rock_falling_09', 'rock_falling_02'))],
    'wall_c': [env(mix((0, 1, R(k, .62)), (.02, .5, R(q, .7))), .002, .25) for k, q in (('rock_breaking_03', 'rock_falling_05'), ('rock_falling_05', 'rock_falling_07'), ('rock_falling_06', 'rock_falling_08'))],
    # 樹籬：甲＝灌木整叢被壓斷（一段真的錄音）；乙＝好幾根細枝折斷加葉子散落；丙＝葉叢悶悶一聲，最短
    'hedge_a': [env(hp(raw(168423, a, d, r), 90), .004, .5) for a, d, r in ((.52, 1.1, .9), (.80, 1.0, .8), (.52, 1.1, 1.05))],
    'hedge_b': [mix((0, 1, env(hp(raw(354103, a, .75, .8), 150), .003, .3)), (.0, .55, env(hp(raw(106130, .10, .95, r), 120), .004, .6))) for a, r in ((1.02, .8), (1.40, .75), (.66, .85))],
    'hedge_c': [mix((0, .7, env(lp(R('rock_falling_06', .5), 900), .002, .2)), (0, 1, env(hp(raw(106130, .14, .7, r), 110), .003, .45)), (.02, .6, env(hp(raw(250842, a, .5, .8), 200), .003, .35))) for r, a in ((.7, .10), (.78, 1.35), (.65, 1.70))],
    # 木箱：甲＝木板裂開；乙＝裂開後板子散落；丙＝現在的樹幹裂聲（主人挑過的那一種）加板子落地
    'crates_a': [R('wood_breaking_%02d' % k, .8) for k in (1, 3, 4)],
    'crates_b': [mix((0, 1, R('wood_breaking_%02d' % k, .72)), (.14, .8, R('wood_falling_%02d' % q, .8))) for k, q in ((2, 1), (3, 2), (4, 1))],
    'crates_c': [mix((0, 1, sfx('crack_%d' % k, 1.1)), (.10, .7, R('wood_falling_%02d' % q, .85))) for k, q in ((3, 1), (5, 2), (8, 1))],
    # 大型建築（教堂、風車、彈藥庫）：甲＝重重一聲後大量石塊滾落；乙＝比較短的整面倒下；丙＝甲再加低沉的震動
    'building_a': [mix((0, 1, R('rock_breaking_01', .5)), (.10, .8, lp(R('falling_04', .5), 4500)), (.45, .8, R(a, .55)), (.95, .7, R(b, .6)), (1.5, .5, R(c, .65)), (1.95, .35, R(b, .8))) for a, b, c in (('rock_falling_01', 'rock_falling_03', 'rock_falling_09'), ('rock_falling_03', 'rock_falling_09', 'rock_falling_01'), ('rock_falling_09', 'rock_falling_01', 'rock_falling_03'))],
    'building_b': [mix((0, 1, R('breaking_01', .55)), (.2, .9, R(a, .6)), (.6, .6, R(b, .7))) for a, b in (('rock_falling_01', 'rock_falling_05'), ('rock_falling_03', 'rock_falling_02'), ('rock_falling_09', 'rock_falling_08'))],
}
C['building_c'] = [mix((0, .8, env(lp(load(SFX / 'thump.ogg', 0, 9, .5), 160), .004, .5)), (.02, 1, x)) for x in C['building_a']]

OUT.mkdir(exist_ok=True)
for k, xs in C.items():
    for n, x in enumerate(xs):
        x = np.trim_zeros(np.where(np.abs(x) < 1e-4, 0, x))
        x = env(x, .001, min(.12, len(x) / SR / 3), 1)
        x = x / np.abs(x).max() * .89
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', str(OUT / f'{k}{n}.ogg')], input=x.astype('<f4').tobytes(), check=True)
        xs[n] = x
    print(k, [round(len(x) / SR, 2) for x in xs])
