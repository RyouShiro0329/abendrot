"""英國腔從這裡來：用 Kokoro-82M（Apache 2.0）的英國男聲念一段範本，給 voice_say.py 沿用。聲音是合成的，不是哪個真人。
模型：https://huggingface.co/hexgrad/Kokoro-82M 。美國男聲（voices/am_*.pt）也能用同一個做法當範本，量過都是男聲
用法：voice_gb.py Kokoro資料夾（config.json、kokoro-v1_0.pth、voices/bm_*.pt）　　輸出 cand/voice/gb_<名字>.ogg；名字兩個用 + 連起來＝兩種聲音各半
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
HERE = pathlib.Path(__file__).resolve().parent.parent / 'cand/voice'; D = pathlib.Path(sys.argv[1]); say = misaki.espeak.EspeakG2P(language='en-gb')
m = KModel(config=str(D / 'config.json'), model=str(D / 'kokoro-v1_0.pth')).eval()
for name, words in {c['like']: c['says'] for cast in json.loads((HERE / 'plan.json').read_text())['voice']['gb'].values() for c in cast.values() if not (HERE / c['like']).exists()}.items():
    mix = [torch.load(D / f'voices/bm_{n}.pt', weights_only=True) for n in name[3:-4].split('+')]; sound = say(words)
    with torch.no_grad(): a = m(sound, (sum(mix) / len(mix))[len(sound) - 1], 1.0)
    sf.write(HERE / name, getattr(a, 'audio', a).numpy(), 24000, format='OGG', subtype='VORBIS'); print(name)
