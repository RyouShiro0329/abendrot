"""聽寫 voice_say.py 念出來的整段語音，和稿子對齊，找出每一句從第幾秒到第幾秒，順便看有沒有念錯。
用法：voice_cut.py faster-whisper模型資料夾 cut.json 語音.wav …　　已經聽寫過的會跳過；模型：https://huggingface.co/deepdml/faster-whisper-large-v3-turbo-ct2 ；需要 pip install faster-whisper torchaudio soundfile"""
import difflib, json, pathlib, re, sys, numpy as np, soundfile as sf, torch, torchaudio
from faster_whisper import WhisperModel
plan = json.loads((pathlib.Path(__file__).resolve().parent.parent / 'cand/voice/plan.json').read_text())
m = WhisperModel(sys.argv[1], device='cpu', compute_type='int8', cpu_threads=2); store = pathlib.Path(sys.argv[2]); out = json.loads(store.read_text()) if store.exists() else {}
EAR = {'de': ('Funkspruch, Artillerie: Feuererlaubnis, Vollsalve, Geladen, Feuer, Nachladen.', {'1': 'eins', '2': 'zwei', '10': 'zehn', '30': 'dreißig', '50': 'fünfzig'}),
       'en': ('Naval gunfire radio: HMS Rodney, broadside, splash, straddle, fifty over, muzzle flash, shore battery.', {'1': 'one', '2': 'two', '9': 'nine', '10': 'ten', '30': 'thirty', '50': 'fifty'})}
def plain(text, digits):                       # 拆成一個一個字；聽寫會把數字寫成阿拉伯數字、把兩個字黏在一起
    return [digits.get(w, w) for w in re.sub(r'[^a-zäöüß0-9 ]', '', text.lower().replace('-', ' ').replace('standby', 'stand by')).split()]
def snap(a, sr, lines):                        # 聽寫給的時間會偏（整段的第一個字常常晚半秒，切下去就少掉前半句），改成對準離它最近的靜音
    n = int(sr * .02); e = np.sqrt((a[:len(a) // n * n].reshape(-1, n) ** 2).mean(1)); loud = np.flatnonzero(e > .006 + e.max() * .012)
    gaps = [(i * .02 + .02, j * .02) for i, j in zip(loud, loud[1:]) if j - i > 3] + [(loud[-1] * .02 + .02, len(a) / sr)]
    far = lambda g, t: max(g[0] - t, t - g[1], 0)
    near = lambda t: min((g for g in gaps if far(g, t) < .4), key=lambda g: far(g, t), default=(t, t))        # 兩句連著講、附近沒有停頓的，就切在中間
    ks = list(lines); out = {k: list(v) for k, v in lines.items()}; out[ks[0]][0] = loud[0] * .02
    for k, q in zip(ks, ks[1:]): out[k][1], out[q][0] = near((lines[k][1] + lines[q][0]) / 2)
    out[ks[-1]][1] = near(lines[ks[-1]][1] + .2)[0]        # 最後一句的尾音也常常少算
    return {k: [round(float(t), 2) for t in v] for k, v in out.items()}
for f in map(pathlib.Path, sys.argv[3:]):
    if f.stem in out: continue
    lang, _, part, _ = f.stem.split('_'); tongue = plan['speaks'][lang][1]; hint, digits = EAR[tongue]; said = {k: t[tongue] for k, t in plan['parts'][part].items()}
    a, sr = sf.read(f, dtype='float32'); x = torchaudio.functional.resample(torch.from_numpy(a), sr, 16000).numpy()
    ws = [(q, w.start, w.end) for s in m.transcribe(x, language=tongue, beam_size=5, word_timestamps=True, initial_prompt=hint, condition_on_previous_text=False)[0] for w in s.words for q in plain(w.word, digits)]
    ref = [(k, w) for k, t in said.items() for w in plain(t, digits)]; got = {}; hit = 0
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, [r[1] for r in ref], [w[0] for w in ws], autojunk=False).get_opcodes():
        for d in range(min(i2 - i1, j2 - j1)): got[i1 + d] = j1 + d; hit += tag == 'equal'
    lines = {}
    for k in said:
        at = [got[i] for i, r in enumerate(ref) if r[0] == k and i in got]
        if at: lines[k] = [round(float(ws[min(at)][1]), 2), round(float(ws[max(at)][2]), 2)]
    lines = snap(a, sr, lines)
    out[f.stem] = {'len': round(len(a) / sr, 2), 'right': round(hit / len(ref), 2), 'lines': lines, 'heard': ' '.join(w[0] for w in ws)}
    print(f.stem, f'{len(a) / sr:.1f} 秒，對 {hit}/{len(ref)}', out[f.stem]['heard'], flush=True); store.write_text(json.dumps(out, ensure_ascii=False, indent=1))
