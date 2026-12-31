"""英國腔與部分美國腔的範本從這裡來：用 Kokoro-82M（Apache 2.0）的男聲念一段，給 voice_say.py 沿用。聲音是合成的，不是哪個真人。
英國腔不能用 voice_ref.py 做（念出來是美國腔）；美國人用 voice_ref.py 做多了彼此會太像，也改用這裡的。
模型：https://huggingface.co/hexgrad/Kokoro-82M
用法：voice_gb.py Kokoro資料夾（config.json、kokoro-v1_0.pth、voices/bm_*.pt、am_*.pt）
  做 plan.json 裡範本還不存在、而且沒有寫 from 的那幾個，輸出 cand/voice/<gb|us>_<名字>.ogg；名字兩個用 + 連起來＝兩種聲音各半（別國的寫全名，例如 am_liam）；@ 後面是備註，同一種聲音念不同的稿子時用；plan 寫 pace＝念多快
  需要 pip install torch soundfile numpy phonemizer-fork espeakng-loader，再 pip install --no-deps kokoro misaki 與 addict、regex、num2words、loguru、transformers。"""
import importlib.machinery, json, pathlib, sys, types
fake = types.ModuleType('spacy'); fake.__spec__ = importlib.machinery.ModuleSpec('spacy', None); sys.modules.setdefault('spacy', fake)      # 只用模型本體，音標另外算，用不到它；transformers 會檢查 __spec__
import espeakng_loader, soundfile as sf, torch
from phonemizer.backend.espeak.wrapper import EspeakWrapper
import misaki.espeak
from kokoro import KModel
EspeakWrapper.set_library(espeakng_loader.get_library_path())
try: EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
except AttributeError: EspeakWrapper.data_path = espeakng_loader.get_data_path()
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'; D = pathlib.Path(sys.argv[1]); KIND = {'gb': ('en-gb', 'bm'), 'us': ('en-us', 'am')}
m = KModel(config=str(D / 'config.json'), model=str(D / 'kokoro-v1_0.pth')).eval()
for lang, casts in json.loads((HERE / 'plan.json').read_text())['voice'].items():
    for c in (c for cast in casts.values() for c in cast.values() if 'like' in c and not {'from', 'shift'} & c.keys() and not (HERE / c['like']).exists()):
        mix = [torch.load(D / f'voices/{n if n[2:3] == "_" else KIND[lang][1] + "_" + n}.pt', weights_only=True) for n in c['like'][3:-4].split('@')[0].split('+')]; sound = misaki.espeak.EspeakG2P(language=KIND[lang][0])(c['says'])
        if isinstance(sound, tuple): sound = sound[0]
        with torch.no_grad(): a = m(sound, (sum(mix) / len(mix))[len(sound) - 1], c.get('pace', 1.0))
        sf.write(HERE / c['like'], getattr(a, 'audio', a).numpy(), 24000, format='OGG', subtype='VORBIS'); print(c['like'], flush=True)
