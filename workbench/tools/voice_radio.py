"""voice_fit.py（放進遊戲）與 voice_show.py（工作台試聽）共用：剪出一句、去掉頭尾的靜音、調速、加上戰鬥中無線電的質感。聽起來要一模一樣，所以只寫一份。需要 numpy、soundfile、ffmpeg"""
import pathlib, subprocess, numpy as np, soundfile as sf
SR = 48000; HP, LP, HISS = 330, 3600, .020      # 低切、高切、沙沙聲
QUIET = 'silenceremove=start_periods=1:start_threshold=-42dB,areverse,silenceremove=start_periods=1:start_threshold=-42dB,areverse'
def ff(*a): subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, a)], check=True)

def clip(wav, cut, key, tmp):
    """剪出一句，存成 tmp/raw.wav，回傳幾秒"""
    a, b = cut['lines'][key]; spans = cut['lines'].values()
    a, b = max([a - .12, 0] + [y for _, y in spans if y <= a]), min([b + .16, cut['len']] + [x for x, _ in spans if x >= b])      # 頭尾多留一點，但不切到隔壁句
    ff('-ss', a, '-t', b - a, '-i', wav, '-af', QUIET, tmp / 'raw.wav'); return sf.info(tmp / 'raw.wav').duration

def radio(tmp, tempo, rng):
    """tmp/raw.wav → 有無線電質感、頭尾帶沙沙聲的一句（48000 赫茲單聲道）"""
    ff('-i', tmp / 'raw.wav', '-af', f'atempo={tempo},aresample={SR},highpass=f={HP}:p=2,highpass=f={HP}:p=2,lowpass=f={LP}:p=2,lowpass=f={LP}:p=2,acompressor=threshold=-26dB:ratio=6:attack=3:release=80:makeup=8dB,volume=4dB,treble=g=4:f=2500,asoftclip=type=tanh:threshold=0.7,lowpass=f={LP + 500}', '-ac', 1, tmp / 'said.wav')
    v, _ = sf.read(tmp / 'said.wav', dtype='float32'); v = v / np.sqrt((v[abs(v) > .02] ** 2).mean()) * .16
    pad = int(.03 * SR); n = len(v) + pad + int(.10 * SR)
    sf.write(tmp / 'n.wav', rng.standard_normal(n).astype(np.float32) * .2, SR); ff('-i', tmp / 'n.wav', '-af', f'highpass=f={HP},lowpass=f={LP}', tmp / 'n2.wav')
    q, _ = sf.read(tmp / 'n2.wav', dtype='float32'); w = q[:n] / q.std() * HISS
    r = int(.006 * SR); w[:r] *= np.linspace(0, 1, r); w[-r:] *= np.linspace(1, 0, r)
    w[-int(.02 * SR):] *= 3                    # 放開通話鍵的那一下「沙」
    w[pad:pad + len(v)] += v; return w
