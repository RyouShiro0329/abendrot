"""把選好的語音剪成一句一個檔、調速、加無線電質感、照那一刻的背景調好大小：存成遊戲用的 ogg，同時混一份進開場的錄影，給工作台試聽。
用法：voice_fit.py 卡司 錄影.avi 過場在錄影第幾秒開始 時間表.json 語音資料夾 cut.json 輸出資料夾
  卡司：一種語言（de_c）＝整段都用那一組講，那一組四個段子都要有人；好幾種（de_c+gb_b+us_c）＝照 plan.json 的 film，哪個段子講哪種語言，和遊戲裡一樣。
  時間表.json 由 voice_times.gd 產生，cut.json 由 voice_cut.py 產生；用哪一個種子寫在 plan.json 的 take。錄影要是沒有語音的那一份。
  輸出 <代號>.ogg（選定後放進 abendrot-godot/assets/voice/landing/）與 mix.wav。需要 numpy、scipy、soundfile、ffmpeg"""
import json, pathlib, subprocess, sys, tempfile
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
cast, film, t0 = sys.argv[1], sys.argv[2], float(sys.argv[3]); times = json.loads(pathlib.Path(sys.argv[4]).read_text()); voices, cut, out = pathlib.Path(sys.argv[5]), json.loads(pathlib.Path(sys.argv[6]).read_text()), pathlib.Path(sys.argv[7])
plan = json.loads((pathlib.Path(__file__).resolve().parent.parent / 'cand/voice/plan.json').read_text()); cast = dict(c.split('_') for c in cast.split('+'))
SR = 48000; OVER = 5.0                         # 人聲聽得到的頻段（500～3000 赫茲）比背景大幾分貝
hp, lp, hiss = 330, 3600, .020                 # 低切、高切、沙沙聲：戰鬥中的無線電
QUIET = 'silenceremove=start_periods=1:start_threshold=-42dB,areverse,silenceremove=start_periods=1:start_threshold=-42dB,areverse'
BAND = butter(4, [500, 3000], 'band', fs=SR, output='sos'); rms = lambda x: float(np.sqrt((sosfilt(BAND, x) ** 2).mean()))
def ff(*a): subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, a)], check=True)
out.mkdir(parents=True, exist_ok=True); tmp = pathlib.Path(tempfile.mkdtemp()); rng = np.random.default_rng(1)
ff('-i', film, '-vn', '-ar', SR, '-ac', 2, tmp / 'base.wav'); base, _ = sf.read(tmp / 'base.wav', dtype='float32'); dry = base.copy()
for part, lines in plan['parts'].items():
    lang = next(iter(cast)) if len(cast) == 1 else plan['film'][part]; src = f"{lang}_{cast[lang]}_{part}_{plan['take'][lang][cast[lang]][part]}"
    for key in lines:
        at, room = times[key]['at'], times[key]['room']; spans = cut[src]['lines'].values(); a, b = cut[src]['lines'][key]
        a, b = max([a - .12, 0] + [y for _, y in spans if y <= a]), min([b + .16, cut[src]['len']] + [x for x, _ in spans if x >= b])      # 頭尾多留一點，但不切到隔壁句
        ff('-ss', a, '-t', b - a, '-i', voices / f'{src}.wav', '-af', QUIET, tmp / 'raw.wav'); raw = sf.info(tmp / 'raw.wav').duration
        if raw > room * 1.1:                   # 太長的先把句子中間的停頓縮到 0.2 秒，再不夠才加快
            ff('-i', tmp / 'raw.wav', '-af', 'silenceremove=stop_periods=-1:stop_duration=0.2:stop_threshold=-38dB', tmp / 'tight.wav'); (tmp / 'tight.wav').replace(tmp / 'raw.wav'); raw = sf.info(tmp / 'raw.wav').duration
        tempo = float(np.clip(raw / room, .92, 1.25))      # 念太長的加快一點，太短的放慢一點；再多就聽得出來了
        ff('-i', tmp / 'raw.wav', '-af', f'atempo={tempo},aresample={SR},highpass=f={hp}:p=2,highpass=f={hp}:p=2,lowpass=f={lp}:p=2,lowpass=f={lp}:p=2,acompressor=threshold=-26dB:ratio=6:attack=3:release=80:makeup=8dB,volume=4dB,treble=g=4:f=2500,asoftclip=type=tanh:threshold=0.7,lowpass=f={lp + 500}', '-ac', 1, tmp / 'said.wav')
        v, _ = sf.read(tmp / 'said.wav', dtype='float32'); v = v / np.sqrt((v[abs(v) > .02] ** 2).mean()) * .16
        pad = int(.03 * SR); n = len(v) + pad + int(.10 * SR)
        sf.write(tmp / 'n.wav', rng.standard_normal(n).astype(np.float32) * .2, SR); ff('-i', tmp / 'n.wav', '-af', f'highpass=f={hp},lowpass=f={lp}', tmp / 'n2.wav')
        q, _ = sf.read(tmp / 'n2.wav', dtype='float32'); w = q[:n] / q.std() * hiss
        r = int(.006 * SR); w[:r] *= np.linspace(0, 1, r); w[-r:] *= np.linspace(1, 0, r)
        w[-int(.02 * SR):] *= 3                # 放開通話鍵的那一下「沙」
        w[pad:pad + len(v)] += v
        s = int((t0 + at) * SR); back = rms(dry[s:s + n].mean(1)); g = float(np.clip(back * 10 ** (OVER / 20) / rms(w), .8, 2.1))
        w = w * g; w = np.where(abs(w) > .8, np.sign(w) * (.8 + .18 * np.tanh((abs(w) - .8) / .18)), w)
        sf.write(tmp / 'w.wav', w, SR, subtype='PCM_16'); ff('-i', tmp / 'w.wav', '-ar', 32000, '-c:a', 'libvorbis', '-q:a', 4, out / f'{key}.ogg')
        m = min(n, len(base) - s); base[s:s + m] += w[:m, None]
        print(f'{key:9} {at:6.2f}～{at + n / SR:6.2f}  原本 {raw:.2f} 秒、可以講 {room:.2f} 秒，速度 {tempo:.2f}，大小 {g:.2f}（背景 {back:.3f}）', '★講不完' if raw / tempo > room + .05 else '')
base = np.where(abs(base) > .98, np.sign(base) * (.98 + .02 * np.tanh((abs(base) - .98) / .02)), base)
sf.write(out / 'mix.wav', base, SR, subtype='PCM_16')
