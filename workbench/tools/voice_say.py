"""用 Qwen3-TTS 1.7B（Apache 2.0）念搶灘開場的德文稿。同一個角色整段一次念完，聲音才會是同一個人，之後由 voice_cut.py 找出每一句在哪裡。
用法：voice_say.py 模型資料夾 風格,風格 種子,種子 輸出資料夾 [只念這些段,逗號分開]　　輸出 <風格>_<段>_<種子>.wav
  甲、乙（plan.json 的 clone）沿用第一輪設計好的聲線：模型用 Base，拿 cand/voice 裡第一輪的錄音當範本。其他風格照 plan.json 的 who 用文字描述設計：模型用 VoiceDesign。
  需要 pip install qwen-tts soundfile 與 CPU 版 torch；記憶體約 5 GB，4 核一秒語音要念 3～10 秒。已經有的檔案會跳過。"""
import json, pathlib, sys, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'; plan = json.loads((HERE / 'plan.json').read_text())
model, styles, seeds, out = sys.argv[1], sys.argv[2].split(','), [int(s) for s in sys.argv[3].split(',')], pathlib.Path(sys.argv[4])
text = {p: ' '.join(t for _, t in lines) for p, lines in plan['parts'].items()}; only = sys.argv[5].split(',') if len(sys.argv) > 5 else list(text)
out.mkdir(parents=True, exist_ok=True); m = Qwen3TTSModel.from_pretrained(model, device_map='cpu', dtype=torch.bfloat16, attn_implementation='sdpa')
for seed in seeds:
    for v in styles:
        for part in only:
            f = out / f'{v}_{part}_{seed}.wav'; who = part[:3]
            if f.exists(): continue
            say = dict(text=text[part], language=plan['lang'], max_new_tokens=plan['cap'][part])      # 沒有長度上限的話，偶爾會一直念不停
            if v in plan['clone']:
                name, words = plan['ref'][who]
                say['voice_clone_prompt'] = m.create_voice_clone_prompt(ref_audio=str(HERE / f"{name}_{plan['clone'][v]}.ogg"), ref_text=words)
            torch.manual_seed(seed)
            w, sr = m.generate_voice_clone(**say) if v in plan['clone'] else m.generate_voice_design(instruct=plan['who'][v][who], **say)
            sf.write(f, w[0], sr); print(v, part, seed, f'{len(w[0]) / sr:.1f} 秒', flush=True)
