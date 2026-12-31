"""混音與切影片的共用工具：照 record.gd 記下的時間、大小、音高，把每個聲音放回同一條時間軸。pack.py（挑聲音）和 pack_look.py（看畫面）都用這一份。"""
import json, pathlib, re, subprocess
import numpy as np
from scipy.signal import butter, sosfilt

HERE = pathlib.Path(__file__).resolve().parent.parent; SFX = HERE.parent / 'abendrot-godot/assets/sfx'
SR = 48000; FPS = 30; BINS = 180
PHONE = butter(2, 300, 'highpass', fs=SR, output='sos')

_got = {}
def sample(name, rec):
    key = (name, rec)
    if key not in _got:
        p = rec / (name[1:] + '.wav') if name[0] == '*' else HERE / 'cand' / (name[1:] + '.ogg') if name[0] == '+' else (rec / 'sfx' if (rec / 'sfx').exists() else SFX) / (name + '.ogg')      # 錄影資料夾裡有 sfx 就用那一版的音檔（舊版的檔案現在可能已經換掉）
        b = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(p), '-ar', str(SR), '-ac', '1', '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        _got[key] = np.frombuffer(b, '<f4').astype(float)
    return _got[key]

def loud(x):
    y = sosfilt(PHONE, np.pad(x, (0, SR // 2))) ** 2
    n = int(.4 * SR); c = np.concatenate([[0], np.cumsum(y)])
    return 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-12)

def put(track, c, rec, name=None, gain=1.0):
    n = len(track)
    if c.get('loop'):
        k = np.array(c['c'], float)
        if not len(k): return
        x = sample(c['s'], rec); t = np.arange(n) / SR
        g = np.interp(t, k[:, 0], k[:, 1], left=0); r = np.interp(t, k[:, 0], k[:, 2])
        at = (np.cumsum(r) + c.get('at', 0) * SR) % (len(x) - 1); i = at.astype(int); f = at - i
        track += (x[i] * (1 - f) + x[i + 1] * f) * g
        return
    x = sample(name or c['s'], rec); m = int(len(x) / c['r'])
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

def films(rec):                              # 哪個場面在哪支影片：看 record.gd 印在 log 裡的那一行，後錄的優先
    where = {}
    for log in sorted(rec.glob('*.log'), key=lambda p: p.stat().st_mtime):
        for m in re.finditer(r'^［(\w+)］\d+～\d+ 格', log.read_text(errors='ignore'), re.M): where[m[1]] = log.with_suffix('.avi')
    return where

def film(src, a, b, out, sound=None, crf=36, spans=None):        # 切 a～b 格成網頁影片；spans＝[(從, 到)…] 同一支錄影裡切好幾段接起來（a、b 填 0 和總格數）；sound 給了就把整條聲音一起放進去。crf 越大檔案越小、越糊。壓縮會把最尖的那一下再往上推兩成，所以先留 1.5 分貝，手機才不會破音
    more = ['-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-map', '0:v', '-map', '1:a', '-c:a', 'libopus', '-b:a', '96k', '-t', str((b - a) / FPS)] if sound is not None else ['-an']
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(src), *more, '-vf', f"select='{'+'.join(f'between(n,{x},{y - 1})' for x, y in spans)}',setpts=N/{FPS}/TB" if spans else f'trim=start_frame={a}:end_frame={b},setpts=PTS-STARTPTS', '-c:v', 'libvpx-vp9', '-crf', str(crf), '-b:v', '0', '-g', '60', '-row-mt', '1', '-cpu-used', '3', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(out)], input=(sound * .84).astype('<f4').tobytes() if sound is not None else None, check=True)

def real(src, a, b):                         # a～b 格遊戲實際輸出的聲音（音樂、壓縮、限制都在裡面）。左右各半混成一條，不能用 -ac 1（會大聲 3 分貝，超過上限）
    x = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(src), '-vn', '-af', 'pan=mono|c0=.5*c0+.5*c1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(x, '<f4').astype(float)[a * SR // FPS:b * SR // FPS]

def still(mp4, t, out):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(mp4), '-vf', f"select='gte(t,{t:.2f})',scale=400:-1:flags=area", '-frames:v', '1', '-quality', '70', str(out)], check=True)
