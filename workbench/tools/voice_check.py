"""耳朵聽不到，用三個數字查語音：音高、男聲還是女聲、彼此像不像同一個人。要拿濾過無線電效果的檔案來量（濾過之後才被判成女聲的也有過）。
用法：voice_check.py campplus.onnx 男女聲模型資料夾 語音 …　　同一個人的幾句先接成一個檔，一個人至少兩秒，太短量不準
  同一個人念兩次，相似度約 0.85；不同人 0.6 以下。男聲要 0.9 以上才用。
  campplus.onnx：https://huggingface.co/gnehs/BreezyVoice-ONNX（Apache 2.0）；男女聲：https://huggingface.co/alefiury/wav2vec2-large-xlsr-53-gender-recognition-librispeech 的 config.json、model.safetensors
  需要 pip install praat-parselmouth onnxruntime transformers torch torchaudio soundfile numpy"""
import pathlib, sys, numpy as np, onnxruntime as ort, parselmouth as pm, soundfile as sf, torch, torchaudio
import torchaudio.compliance.kaldi as K
from transformers import Wav2Vec2ForSequenceClassification
who = ort.InferenceSession(sys.argv[1], providers=['CPUExecutionProvider']); sex = Wav2Vec2ForSequenceClassification.from_pretrained(sys.argv[2]).eval(); files = [pathlib.Path(f) for f in sys.argv[3:]]; prints = []
man = next(i for i, n in sex.config.id2label.items() if n == 'male')
for f in files:
    a, sr = sf.read(f, dtype='float32'); x = torchaudio.functional.resample(torch.from_numpy(a if a.ndim == 1 else a.mean(1)), sr, 16000)
    hz = pm.Sound(x.numpy().astype('float64'), 16000).to_pitch_ac(time_step=.01, pitch_floor=60, pitch_ceiling=450, very_accurate=True).selected_array['frequency']; hz = hz[hz > 0]
    m = K.fbank(x[None], num_mel_bins=80, dither=0, sample_frequency=16000); e = who.run(None, {who.get_inputs()[0].name: (m - m.mean(0, keepdim=True))[None].numpy()})[0].ravel(); prints.append(e / np.linalg.norm(e))
    y = x[:16000 * 8]
    with torch.no_grad(): p = sex(((y - y.mean()) / (y.std() + 1e-7))[None]).logits.softmax(-1)[0][man]
    print(f'{f.stem:16} {len(x) / 16000:5.1f} 秒　音高 {np.median(hz):.0f}（{np.percentile(hz, 10):.0f}～{np.percentile(hz, 90):.0f}）　男聲 {p:.2f}', flush=True)
print('\n' + ' ' * 14 + ' '.join(f'{f.stem[:10]:>10}' for f in files))
for f, row in zip(files, np.array(prints) @ np.array(prints).T): print(f'{f.stem[:14]:14}' + ' '.join(f'{v:10.2f}' for v in row))
