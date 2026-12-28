"""把錄好的場面和 sounds.json 打包成工作台網頁讀的檔案。
用法：python3 -I pack.py 錄影資料夾 輸出資料夾 [只做這些場面,逗號分開]
  錄影資料夾：record.gd 的輸出（<場面>.json、<場面>_n.wav）＋影片 <批次>.avi 與 <批次>.log（從 log 查哪個場面在哪支影片）
輸出：v/<場面>.mp4 影片（沒有聲音）、v/<場面>.webp 封面、a/<項目>_base.mp3 場面裡其他的聲音、a/<項目>_<old|a|b|c>.mp3 要挑的聲音、
  a/battle.mp3 戰場背景聲、data.json 清單。每一條都和影片一樣長、從同一刻開始，網頁同時播、只切音量，所以換候選不會中斷，也不會對不上畫面。
候選會拉成和現在用的一樣響（量手機喇叭聽得到的 300 赫茲以上、最響的 0.4 秒）；每個變化各有一個倍數，寫在 data.json 的 gain，放進遊戲時照用。"""
import json, pathlib, re, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt

REC, OUT = map(pathlib.Path, sys.argv[1:3]); ONLY = sys.argv[3].split(',') if len(sys.argv) > 3 else None
HERE = pathlib.Path(__file__).resolve().parent.parent; SFX = HERE.parent / 'abendrot-godot/assets/sfx'
SR = 48000; FPS = 30; BINS = 180
PHONE = butter(2, 300, 'highpass', fs=SR, output='sos')

_got = {}
def sample(name):
    if name not in _got:
        p = REC / (name[1:] + '.wav') if name[0] == '*' else HERE / 'cand' / (name[1:] + '.ogg') if name[0] == '+' else SFX / (name + '.ogg')
        b = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(p), '-ar', str(SR), '-ac', '1', '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        _got[name] = np.frombuffer(b, '<f4').astype(float)
    return _got[name]

def loud(x):
    y = sosfilt(PHONE, np.pad(x, (0, SR // 2))) ** 2
    n = int(.4 * SR); c = np.concatenate([[0], np.cumsum(y)])
    return 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-12)

def put(track, c, name=None, gain=1.0):
    n = len(track)
    if c.get('loop'):
        k = np.array(c['c'], float)
        if not len(k): return
        x = sample(c['s']); t = np.arange(n) / SR
        g = np.interp(t, k[:, 0], k[:, 1], left=0); r = np.interp(t, k[:, 0], k[:, 2])
        at = (np.cumsum(r) + c.get('at', 0) * SR) % (len(x) - 1); i = at.astype(int); f = at - i
        track += (x[i] * (1 - f) + x[i + 1] * f) * g
        return
    x = sample(name or c['s']); m = int(len(x) / c['r'])
    if 'd' in c: m = min(m, int(c['d'] * SR))
    y = np.interp(np.arange(m) * c['r'], np.arange(len(x)), x) * c['g'] * gain
    if 'd' in c: y[-min(m, 480):] *= np.linspace(1, 0, min(m, 480))
    a = int(c['t'] * SR); b = min(n, a + m)
    if a < 0: y = y[-a:]; a = 0                # 略過開頭時，已經在響的聲音從中間接著放
    if b > a: track[a:b] += y[:b - a]

def save(x, path):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libmp3lame', '-b:a', '112k', str(path)], input=x.astype('<f4').tobytes(), check=True)

def bars(x):
    s = len(x) // BINS
    return [round(float(np.abs(x[i * s:(i + 1) * s]).max()), 3) for i in range(BINS)]

def soft(x):                                 # 遊戲裡同時很多聲音時，匯流排會壓住；這裡只防單條音軌破音
    a = np.abs(x)
    return np.where(a < .8, x, np.sign(x) * (.8 + .18 * np.tanh((a - .8) / .18)))

for d in ('v', 'a'): (OUT / d).mkdir(parents=True, exist_ok=True)
where = {}
for log in sorted(REC.glob('*.log'), key=lambda p: p.stat().st_mtime):
    for m in re.finditer(r'^［(\w+)］\d+～\d+ 格', log.read_text(errors='ignore'), re.M): where[m[1]] = log.with_suffix('.avi')

spec = json.loads((HERE / 'sounds.json').read_text()); scenes = {}
for s in sorted({i['scene'] for i in spec['items']}):
    p = REC / f'{s}.json'
    if not p.exists(): print('［還沒錄］', s); continue
    r = json.loads(p.read_text()); scenes[s] = r; cut = spec.get('skip', {}).get(s, 0)
    for c in r['cues']:                        # skip：開頭鏡頭還沒跟上的場面，略過前幾秒
        if 't' in c: c['t'] -= cut
        else: c['c'] = [[k[0] - cut, *k[1:]] for k in c['c']]
    r['from'] += round(cut * FPS); a, b = r['from'], r['to']; r['sec'] = (b - a) / FPS
    if (ONLY and s not in ONLY) or s not in where or not where[s].exists(): continue
    cut = f'trim=start_frame={a}:end_frame={b},setpts=PTS-STARTPTS'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(where[s]), '-an', '-vf', cut, '-c:v', 'libvpx-vp9', '-crf', '36', '-b:v', '0', '-g', '60', '-row-mt', '1', '-cpu-used', '3', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(OUT / f'v/{s}.mp4')], check=True)
    hot = next((c['t'] for c in r['cues'] if 't' in c and any(c['s'].startswith(k) for i in spec['items'] if i['scene'] == s for k in i['keys'])), .5)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(OUT / f'v/{s}.mp4'), '-vf', f"select='gte(t,{min(hot + .25, r['sec'] - .2):.2f})',scale=400:-1:flags=area", '-frames:v', '1', '-quality', '70', str(OUT / f'v/{s}.webp')], check=True)
    print('［影片］', s, f"{r['sec']:.1f} 秒", (OUT / f'v/{s}.mp4').stat().st_size // 1024, 'KB')

if (REC / 'battle.json').exists():
    r = json.loads((REC / 'battle.json').read_text()); x = np.zeros(int((r['to'] - r['from']) / FPS * SR))
    for c in r['cues']: put(x, c)
    save(soft(x), OUT / 'a/battle.mp3')

out = []
for it in spec['items']:
    s = scenes.get(it['scene'])
    if not s: continue
    mine = [c for c in s['cues'] if (c['s'] == it['only'] if 'only' in it else any(c['s'].startswith(k) for k in it['keys']))]
    if not mine: print('［沒有聲音］', it['id'], it['scene']); continue
    n = int(s['sec'] * SR); base = np.zeros(n); old = np.zeros(n)
    for c in s['cues']: put(old if c in mine else base, c)
    e = {k: v for k, v in it.items() if k not in ('keys', 'cand', 'only')}
    e['sec'] = round(s['sec'], 3); e['hot'] = round(min(c['t'] if 't' in c else 0 for c in mine), 2)
    save(soft(base), OUT / f"a/{it['id']}_base.mp3"); save(soft(old), OUT / f"a/{it['id']}_old.mp3")
    e['o'] = [{'v': 'old', 't': it['now'], 'w': bars(old)}]
    for k in it.get('cand', []):
        files = k.get('f') or ['+' + p.stem for p in sorted((HERE / 'cand').glob(f"{it['id']}_{k['v']}?.ogg"))]
        ref = max(loud(sample(c['s'])) for c in mine); gain = [float(min(10 ** ((ref - loud(sample(f))) / 20), 1.3 / np.abs(sample(f)).max())) for f in files]      # 每個變化各自對齊；尖峰最多超過 3 成，交給 soft 壓住
        x = np.zeros(n)
        for j, c in enumerate(mine): put(x, c, files[j % len(files)], gain[j % len(files)])
        x = soft(x); save(x, OUT / f"a/{it['id']}_{k['v']}.mp3")
        e['o'].append({'v': k['v'], 't': k['t'], 'w': bars(x), 'gain': [round(g, 2) for g in gain]})
        print(' ', it['id'], k['v'], '倍數', [round(g, 2) for g in gain], '現在', round(loud(old), 1), '候選', round(loud(x), 1), '最高', round(float(np.abs(x).max()), 2))
    out.append(e)
(OUT / 'data.json').write_text(json.dumps({'cats': spec['cats'], 'items': out}, ensure_ascii=False, separators=(',', ':')))
print('聲音', len(out), '項，等著挑', sum(len(e['o']) > 1 for e in out), '項')
