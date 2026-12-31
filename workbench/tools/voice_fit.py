"""把選好的語音剪成一句一個檔、調速、加無線電質感、照那一刻的背景調好大小：存成遊戲用的 ogg，同時混一份進開場的錄影，給工作台試聽。
用法：voice_fit.py 卡司 錄影.avi 過場在錄影第幾秒開始 時間表.json 語音資料夾 cut.json 輸出資料夾
  卡司：一種語言（de_c）＝整段都用那一組講，那一組四個段子都要有人；好幾種（de_c+gb_b+us_c）＝照 plan.json 的 film，哪個段子講哪種語言，和遊戲裡一樣。
  時間表.json 由 voice_times.gd 產生，cut.json 由 voice_cut.py 產生；用哪一個種子寫在 plan.json 的 take，還在讓主人挑的先用哪一個寫在 try（段 → 語音檔名）。錄影要是沒有語音的那一份。
  輸出 <代號>.ogg（選定後放進 abendrot-godot/assets/voice/landing/）與 mix.wav。需要 numpy、scipy、soundfile、ffmpeg"""
import json, pathlib, subprocess, sys, tempfile
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from voice_radio import *
cast, film, t0 = sys.argv[1], sys.argv[2], float(sys.argv[3]); times = json.loads(pathlib.Path(sys.argv[4]).read_text()); voices, cut, out = pathlib.Path(sys.argv[5]), json.loads(pathlib.Path(sys.argv[6]).read_text()), pathlib.Path(sys.argv[7])
plan = json.loads((pathlib.Path(__file__).resolve().parent.parent / 'cand/voice/plan.json').read_text()); cast = dict(c.split('_') for c in cast.split('+'))
OVER = 5.0                                     # 人聲聽得到的頻段（500～3000 赫茲）比背景大幾分貝
BAND = butter(4, [500, 3000], 'band', fs=SR, output='sos'); rms = lambda x: float(np.sqrt((sosfilt(BAND, x) ** 2).mean()))
out.mkdir(parents=True, exist_ok=True); tmp = pathlib.Path(tempfile.mkdtemp()); rng = np.random.default_rng(1)
ff('-i', film, '-vn', '-ar', SR, '-ac', 2, tmp / 'base.wav'); base, _ = sf.read(tmp / 'base.wav', dtype='float32'); dry = base.copy()
for part, lines in plan['parts'].items():
    lang = next(iter(cast)) if len(cast) == 1 else plan['film'][part]; src = plan.get('try', {}).get(part) or f"{lang}_{cast[lang]}_{part}_{plan['take'][lang][cast[lang]][part]}"
    for key in (k for k in lines if k in times):      # 底線開頭的只是讓那個人多講幾個字，聲紋才量得準
        at, room = times[key]['at'], times[key]['room']; raw = clip(voices / f'{src}.wav', cut[src], key, tmp)
        if raw > room * 1.1:                   # 太長的先把句子中間的停頓縮到 0.2 秒，再不夠才加快
            ff('-i', tmp / 'raw.wav', '-af', 'silenceremove=stop_periods=-1:stop_duration=0.2:stop_threshold=-38dB', tmp / 'tight.wav'); (tmp / 'tight.wav').replace(tmp / 'raw.wav'); raw = sf.info(tmp / 'raw.wav').duration
        tempo = float(np.clip(raw / room, .97, 1.08))      # 念太長的最多加快這麼多，再多就聽得出來了（主人 2026-12-31：「台詞好像有點快」），還是講不完就去挪時間；太短的不拉長，拖拖拉拉就不像在打仗
        w = radio(tmp, tempo, rng); n = len(w)
        s = int((t0 + at) * SR); back = rms(dry[s:s + n].mean(1)); g = float(np.clip(back * 10 ** (OVER / 20) / rms(w), 1.25, 2.1))      # 最小 1.25：開場第一句「放」背景只有海浪，照比例算會太小聲
        w = w * g; w = np.where(abs(w) > .8, np.sign(w) * (.8 + .18 * np.tanh((abs(w) - .8) / .18)), w)
        sf.write(tmp / 'w.wav', w, SR, subtype='PCM_16'); ff('-i', tmp / 'w.wav', '-ar', 32000, '-c:a', 'libvorbis', '-q:a', 4, out / f'{key}.ogg')
        m = min(n, len(base) - s); base[s:s + m] += w[:m, None]
        print(f'{key:9} {at:6.2f}～{at + n / SR:6.2f}  原本 {raw:.2f} 秒、可以講 {room:.2f} 秒，速度 {tempo:.2f}，大小 {g:.2f}（背景 {back:.3f}）', '★講不完' if raw / tempo > room + .05 else '')
base = np.where(abs(base) > .98, np.sign(base) * (.98 + .02 * np.tanh((abs(base) - .98) / .02)), base)
sf.write(out / 'mix.wav', base, SR, subtype='PCM_16')
