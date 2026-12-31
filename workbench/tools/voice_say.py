"""用 Qwen3-TTS 1.7B（Apache 2.0）念搶灘開場的稿子。德文（de）、英國腔（gb）、美國腔（us）三種。
一個位置一個人，聲音不能重複，不要女聲（主人 2026-12-30）；主人選的三個人給各國的主要指揮官。同一個人的一段一次念完，聲音才會一致，之後由 voice_cut.py 找出每一句在哪裡。
用法：voice_say.py 模型資料夾 design|like|as|from 語言_風格,… 種子,… 輸出資料夾 [只念這些段,逗號分開]　　輸出 <語言>_<風格>_<段>_<種子>.wav；段＝cmd 艦隊司令、gun 槍砲官、rod 羅德尼號、obs 觀測員
  plan.json 的 voice 寫每個人的聲音怎麼來：design＝用文字描述設計聲線（模型用 VoiceDesign）；like＝沿用 cand/voice 裡一段錄音（模型用 Base）；
  as＝和這種語言裡的哪一段是同一個人（模型用 Base，要先有那一段的錄音 cand/voice/<語言>_<風格>_<段>.ogg）。
  from＝先做範本：用 VoiceDesign 照 from 的描述念 says 那段平穩的報告，挑好存成 like 指的那個檔，再用 like 念正式稿。
    直接用 design 念口令會吼（一串驚嘆號），指定低沉也會飆到 300 赫茲以上，2026-12-30 量過三次都一樣；要低沉的聲音一律先做範本。
  英國腔一定要用 like：VoiceDesign 不管怎麼描述，念出來都是美國腔（2026-12-30 用 voice_accent.py 查過），所以範本改由 voice_gb.py 產生。
  以後要念別的句子：在 parts 加一段，voice 寫 as，出來就是同一個人。
  模型：https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign 與 https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-Base ，各約 4.3 GB
  需要 pip install qwen-tts soundfile 與 CPU 版 torch；記憶體約 5 GB，4 核一秒語音要念 3～10 秒。已經有的檔案會跳過。"""
import json, pathlib, sys, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'; plan = json.loads((HERE / 'plan.json').read_text())
model, how, who, seeds, out = sys.argv[1], sys.argv[2], [w.split('_') for w in sys.argv[3].split(',')], [int(s) for s in sys.argv[4].split(',')], pathlib.Path(sys.argv[5])
only = sys.argv[6].split(',') if len(sys.argv) > 6 else list(plan['parts'])
words = lambda part, lang: ' ... '.join(t[plan['speaks'][lang][1]] for t in plan['parts'][part].values())
out.mkdir(parents=True, exist_ok=True); m = Qwen3TTSModel.from_pretrained(model, device_map='cpu', dtype=torch.bfloat16, attn_implementation='sdpa')
for seed in seeds:
    for lang, v in who:
        for part in only:
            f = out / f'{lang}_{v}_{part}_{seed}.wav'; cast = plan['voice'][lang][v]; src = cast.get(part, {})      # 那個人不演這一段的跳過
            if f.exists() or how not in src: continue
            if how == 'as':
                same = src['as']; src = cast[same]
                if 'like' not in src: src = {'like': f'{lang}_{v}_{same}.ogg', 'says': src.get('says') or words(same, lang)}
            say = dict(text=words(part, lang), language=plan['speaks'][lang][0], max_new_tokens=plan['cap'][part])      # 沒有長度上限的話，偶爾會一直念不停
            torch.manual_seed(seed)
            if how == 'from': say['text'] = src['says']
            if how in ('design', 'from'): w, sr = m.generate_voice_design(instruct=src[how], **say)
            else: w, sr = m.generate_voice_clone(voice_clone_prompt=m.create_voice_clone_prompt(ref_audio=str(HERE / src['like']), ref_text=src['says']), **say)
            sf.write(f, w[0], sr); print(lang, v, part, seed, f'{len(w[0]) / sr:.1f} 秒', flush=True)
