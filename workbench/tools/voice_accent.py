"""查英文語音像哪一國的腔調（耳朵聽不到，只能用辨識模型看）：分數最高的那一國就是。2026-12-30 對照過：真人英國樣本 england 0.62、真人美國樣本 us 0.76。
用法：voice_accent.py 模型資料夾 語音 …　　模型：https://huggingface.co/Jzuluaga/accent-id-commonaccent_ecapa 的 embedding_model.ckpt、classifier.ckpt
  需要 pip install speechbrain torchaudio soundfile。權重只用 weights_only 讀，不會執行檔案裡的程式。"""
import pathlib, sys, soundfile as sf, torch, torchaudio
from speechbrain.lobes.features import Fbank
from speechbrain.processing.features import InputNormalization
from speechbrain.lobes.models.ECAPA_TDNN import ECAPA_TDNN, Classifier
LAND = 'england us canada australia indian scotland ireland african malaysia newzealand southatlantic bermuda philippines hongkong wales singapore'.split()
feel, even = Fbank(n_mels=80), InputNormalization(norm_type='sentence', std_norm=False)
ear = ECAPA_TDNN(80, activation=torch.nn.LeakyReLU, channels=[1024] * 4 + [3072], kernel_sizes=[5, 3, 3, 3, 1], dilations=[1, 2, 3, 4, 1], attention_channels=128, lin_neurons=192); judge = Classifier(192, out_neurons=16)
for m, f in ((ear, 'embedding_model.ckpt'), (judge, 'classifier.ckpt')): m.load_state_dict(torch.load(pathlib.Path(sys.argv[1]) / f, weights_only=True, map_location='cpu')); m.eval()
for f in sys.argv[2:]:
    a, sr = sf.read(f, dtype='float32'); x = torchaudio.functional.resample(torch.from_numpy(a if a.ndim == 1 else a.mean(1)), sr, 16000)[None]; one = torch.ones(1)
    with torch.no_grad(): p = judge(ear(even(feel(x), one), one))[0, 0]
    print(f'{pathlib.Path(f).name:16}', '  '.join(f'{LAND[i]} {p[i]:.2f}' for i in p.argsort(descending=True)[:4]))
