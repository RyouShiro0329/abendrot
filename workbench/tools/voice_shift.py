"""兩個位置的聲音太像（voice_check.py 量出來超過 0.6）的時候：把其中一個範本的共鳴與音高調高或調低，聽起來就是另一個人。只動合成的聲音，不拿真人的。
用法：voice_shift.py　　做 plan.json 裡有寫 shift、範本檔還不存在的那幾個；shift＝[原本的範本檔, 共鳴倍數, 音高中位數（赫茲）]
  共鳴 0.84～0.9 變低沉、1.1～1.15 變年輕；再多就不自然，往上調也常被聽成女聲，做完一定要再量一次。需要 pip install praat-parselmouth soundfile numpy"""
import json, pathlib, numpy as np, parselmouth as pm, soundfile as sf
from parselmouth.praat import call
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'
for casts in json.loads((HERE / 'plan.json').read_text())['voice'].values():
    for c in (c for cast in casts.values() for c in cast.values() if 'shift' in c and not (HERE / c['like']).exists()):
        src, ratio, hz = c['shift']; a, sr = sf.read(HERE / src)
        t = call(pm.Sound(a if a.ndim == 1 else a.mean(1), sr), 'Change gender', 75, 450, ratio, hz, 1.0, 1.0)
        sf.write(HERE / c['like'], np.clip(t.values[0], -.99, .99), int(t.sampling_frequency), format='OGG', subtype='VORBIS'); print(c['like'])
