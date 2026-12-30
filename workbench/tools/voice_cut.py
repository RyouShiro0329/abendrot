"""聽寫 voice_say.py 念出來的整段語音，和稿子對齊，找出每一句從第幾秒到第幾秒，順便看有沒有念錯。
用法：voice_cut.py faster-whisper模型資料夾 cut.json 語音.wav …　　已經聽寫過的會跳過；需要 pip install faster-whisper torchaudio soundfile"""
import difflib, json, pathlib, re, sys, soundfile as sf, torch, torchaudio
from faster_whisper import WhisperModel
plan = json.loads((pathlib.Path(__file__).resolve().parent.parent / 'cand/voice/plan.json').read_text())
m = WhisperModel(sys.argv[1], device='cpu', compute_type='int8', cpu_threads=2); store = pathlib.Path(sys.argv[2]); out = json.loads(store.read_text()) if store.exists() else {}
HINT = 'Funkspruch, Flotte, Artillerie: Feuererlaubnis, Vollsalve, Salve deckend, Aufschlag, Mündungsfeuer, Küstenbatterie, Flottenkommando.'
def plain(w):                                  # 聽寫會把數字寫成阿拉伯數字
    w = w.lower()
    for a, b in (('50', 'fünfzig'), ('10', 'zehn'), ('1', 'eins'), ('2', 'zwei'), ('9', 'neun')): w = w.replace(a, b)
    return re.sub(r'[^a-zäöüß0-9]', '', w)
for f in map(pathlib.Path, sys.argv[3:]):
    if f.stem in out: continue
    part = next(p for p in plan['parts'] if f.stem.split('_', 1)[1].startswith(p))
    a, sr = sf.read(f, dtype='float32'); x = torchaudio.functional.resample(torch.from_numpy(a), sr, 16000).numpy()
    ws = [w for s in m.transcribe(x, language='de', beam_size=5, word_timestamps=True, initial_prompt=HINT, condition_on_previous_text=False)[0] for w in s.words]
    ref = [(k, plain(w)) for k, t in plan['parts'][part] for w in t.split()]; got = {}; hit = 0
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, [r[1] for r in ref], [plain(w.word) for w in ws], autojunk=False).get_opcodes():
        for d in range(min(i2 - i1, j2 - j1)): got[i1 + d] = j1 + d; hit += tag == 'equal'
    lines = {}
    for k, _ in plan['parts'][part]:
        at = [got[i] for i, r in enumerate(ref) if r[0] == k and i in got]
        if at: lines[k] = [round(float(ws[min(at)].start), 2), round(float(ws[max(at)].end), 2)]
    out[f.stem] = {'len': round(len(a) / sr, 2), 'right': round(hit / len(ref), 2), 'lines': lines, 'heard': ''.join(w.word for w in ws).strip()}
    print(f.stem, f'{len(a) / sr:.1f} 秒，對 {hit}/{len(ref)}', out[f.stem]['heard'], flush=True); store.write_text(json.dumps(out, ensure_ascii=False, indent=1))
