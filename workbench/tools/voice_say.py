"""用 Qwen3-TTS 1.7B（Apache 2.0）念搶灘開場的稿子：俾斯麥號講德文，羅德尼號講英國腔英文，觀測員講美國腔英文。同一個角色整段一次念完，聲音才會是同一個人，之後由 voice_cut.py 找出每一句在哪裡。
用法：voice_say.py 模型資料夾 like|design 風格,風格 種子,種子 輸出資料夾 [只念這些角色,逗號分開]　　輸出 <風格>_<角色>_<種子>.wav
  plan.json 的 voice 寫每個風格、每個角色怎麼來：design＝用文字描述設計聲線（模型用 VoiceDesign）；like＝沿用 cand/voice 裡一段錄音的聲音（模型用 Base）。一次只念其中一種。
  羅德尼號一定要用 like：VoiceDesign 不管怎麼描述，念出來都是美國腔（2026-12-30 用 voice_accent.py 查過），所以範本改由 voice_gb.py 產生。
  需要 pip install qwen-tts soundfile 與 CPU 版 torch；記憶體約 5 GB，4 核一秒語音要念 3～10 秒。已經有的檔案會跳過。"""
import json, pathlib, sys, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'; plan = json.loads((HERE / 'plan.json').read_text())
model, how, styles, seeds, out = sys.argv[1], sys.argv[2], sys.argv[3].split(','), [int(s) for s in sys.argv[4].split(',')], pathlib.Path(sys.argv[5])
only = sys.argv[6].split(',') if len(sys.argv) > 6 else list(plan['parts'])
out.mkdir(parents=True, exist_ok=True); m = Qwen3TTSModel.from_pretrained(model, device_map='cpu', dtype=torch.bfloat16, attn_implementation='sdpa')
for seed in seeds:
    for v in styles:
        for who in only:
            f = out / f'{v}_{who}_{seed}.wav'; src = plan['voice'][v][who]
            if f.exists() or how not in src: continue
            say = dict(text=' ... '.join(t for _, t in plan['parts'][who]), language=plan['lang'][who], max_new_tokens=plan['cap'][who])      # 沒有長度上限的話，偶爾會一直念不停
            torch.manual_seed(seed)
            if how == 'like': w, sr = m.generate_voice_clone(voice_clone_prompt=m.create_voice_clone_prompt(ref_audio=str(HERE / src['like']), ref_text=src['says']), **say)
            else: w, sr = m.generate_voice_design(instruct=src['design'], **say)
            sf.write(f, w[0], sr); print(v, who, seed, f'{len(w[0]) / sr:.1f} 秒', flush=True)
