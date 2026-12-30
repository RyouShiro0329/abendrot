"""用 Qwen3-TTS VoiceDesign（Apache 2.0）照文字描述設計聲線、念稿。每個角色整段一次念完，聲音才會是同一個人，之後由 voice_mix.py 切開。
用法：voice_say.py 模型資料夾 cand/voice/plan.json a|b 輸出資料夾。需要 pip install qwen-tts soundfile 與 CPU 版 torch；一個角色約 10～60 秒，記憶體約 5 GB"""
import json, sys, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
m = Qwen3TTSModel.from_pretrained(sys.argv[1], device_map="cpu", dtype=torch.bfloat16, attn_implementation="sdpa")
plan = json.load(open(sys.argv[2])); seed = plan[sys.argv[3]]["seed"]
for who, text in plan["text"].items():
    torch.manual_seed(seed)
    w, sr = m.generate_voice_design(text=text, language=plan["lang"], instruct=plan["who"][who], max_new_tokens=220)
    sf.write(f"{sys.argv[4]}/{who}_{seed}.wav", w[0], sr)
