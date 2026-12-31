"""新位置要一個新的人：照 plan.json 裡 from 的描述，用 VoiceDesign 念 says 那一段，做成範本給 voice_say.py 的 like 沿用。只做範本檔還不存在的那幾個。
用法：voice_ref.py VoiceDesign模型資料夾 種子,… 輸出資料夾　　輸出 <範本名>_<種子>.wav；用 voice_check.py 挑一個（男聲 0.9 以上、和別人的相似度 0.6 以下），轉成 cand/voice/<範本名>.ogg
  英國腔不能這樣做（念出來都是美國腔），用 voice_gb.py。"""
import json, pathlib, sys, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'; plan = json.loads((HERE / 'plan.json').read_text()); out = pathlib.Path(sys.argv[3]); out.mkdir(parents=True, exist_ok=True)
new = [(lang, c) for lang, casts in plan['voice'].items() for cast in casts.values() for c in cast.values() if 'from' in c and not (HERE / c['like']).exists()]
m = Qwen3TTSModel.from_pretrained(sys.argv[1], device_map='cpu', dtype=torch.bfloat16, attn_implementation='sdpa')
for seed in map(int, sys.argv[2].split(',')):
    for lang, c in new:
        f = out / f"{c['like'][:-4]}_{seed}.wav"
        if f.exists(): continue
        torch.manual_seed(seed); w, sr = m.generate_voice_design(instruct=c['from'], text=c['says'], language=plan['speaks'][lang][0], max_new_tokens=300)
        sf.write(f, w[0], sr); print(f.name, f'{len(w[0]) / sr:.1f} 秒', flush=True)
