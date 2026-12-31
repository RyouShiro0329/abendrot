"""量切好的對照影片：建築垮掉的聲音有沒有符合整個動畫（docs/DESIGN.md「坍塌的聲音要符合整個動畫」）。tests/sync.gd 量的是遊戲內部，這裡量的是主人真正會聽到、看到的成品。
用法：python3 -I fall_sync.py 新版錄影 舊版錄影 聲音資料夾 [--line]
  只量 record.gd 有記到 stir 的項目（stir＝每一幀磚石平均每秒動幾公尺）。聲音與畫面都從 v/look_<項目>_new.mp4 解出來；--line＝每 0.1 秒印一行。
  開砲和彈藥殉爆本來就很響，會蓋過坍塌聲，所以分兩種報：「整段」＝全部混在一起；「坍塌」＝扣掉舊版同一刻的能量（舊版同一發砲、同一聲爆炸，但是不垮），剩下的就是垮的聲音。兩版都經過遊戲的壓縮，是估計值。
  看得出在動＝stir 過 0.05，正在垮＝過 0.3，聲音還在＝整段的聲音過坍塌聲最響的一成，和 tests/sync.gd 同一套標準。畫面＝整張圖和上一格差多少，含煙和火。
  「合」＝坍塌聲最響時正在垮，而且聲音收的時刻和看不出在動的時刻差不到 0.6 秒。整段最響的是不是爆炸另外印出來，不算在合不合裡。"""
import json, pathlib, subprocess, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from mix import *

REC, OLD, OUT = map(pathlib.Path, sys.argv[1:4]); bad = 0; k = SR // FPS

def level(x, n):                             # 每一格多響（前後三格平均）
    x = np.pad(x, (0, max(0, n * k - len(x))))[:n * k]
    return np.sqrt(np.convolve((x.reshape(n, k) ** 2).mean(1), np.ones(3) / 3, 'same'))

for it in json.loads((OUT / 'look.json').read_text()):
    log = json.loads((REC / f"{it['scene']}.json").read_text()) if (REC / f"{it['scene']}.json").exists() else {}
    if 'stir' not in log or it.get('solo'): continue      # 只有新版的沒有舊版可以扣
    mp4 = OUT / f"v/look_{it['id']}_new.mp4"; n = log['to'] - log['from']; stir = np.zeros(n); was = json.loads((OLD / f"{it['scene']}.json").read_text())
    for t, v in log['stir']: stir[min(n - 1, round(t * FPS))] = v
    get = lambda *a: subprocess.run(['ffmpeg', '-v', 'error', '-i', str(mp4), *a, '-'], capture_output=True, check=True).stdout
    hear = level(np.frombuffer(get('-ac', '1', '-ar', str(SR), '-f', 'f32le'), '<f4').astype(float), n)
    fall = np.sqrt(np.maximum(0, hear ** 2 - level(real(films(OLD)[it['scene']], was['from'], was['to']), n) ** 2))
    p = np.frombuffer(get('-vf', 'scale=400:180:flags=area,format=gray', '-f', 'rawvideo'), 'u1').reshape(-1, 180, 400).astype(float); see = np.concatenate([[0], np.abs(np.diff(p, axis=0)).mean((1, 2))])[:n]
    if '--line' in sys.argv:
        for i in range(0, n, 3): print(f'  {i / FPS:5.1f} 秒　磚石 {stir[i]:.2f}　畫面 {see[i:i + 3].mean():5.2f}　整段 {hear[i:i + 3].max():.3f}　坍塌 {fall[i:i + 3].max():.3f}')
    move = np.flatnonzero(stir > .05); a, b = move[0], move[-1]; hit = np.flatnonzero(stir > 0)[0] - 1; top = hit + hear[hit:].argmax(); peak = hit + fall[hit:].argmax(); end = hit + np.flatnonzero(hear[hit:] > fall[peak] * .1)[-1]
    calm = np.median(see[-FPS:]); still_at = hit + np.flatnonzero(np.convolve(see, np.ones(5) / 5, 'same')[hit:-3] > calm * 2)[-1]
    ok = stir[max(0, peak - 3):peak + 4].max() > .3 and abs(end - b) / FPS < .6; bad += not ok; s = lambda i: f'{i / FPS:.2f} 秒'
    print(f"［坍塌］{'合' if ok else '不合'}　{it['id']}：中彈 {s(hit)}；磚石看得出在動 {s(a)}～{s(b)}，動最快 {s(stir.argmax())}；坍塌聲最響 {s(peak)}（{fall[peak]:.3f}，磚石 {stir[peak]:.2f}）；聲音收在 {s(end)}（差 {(end - b) / FPS:+.2f}）；連煙也不太動 {s(still_at)}；片長 {s(n)}")
    print(f"　　　　整段最響 {s(top)}（{hear[top]:.3f}，磚石 {stir[top]:.2f}），比坍塌聲最響時大 {20 * np.log10(hear[top] / hear[peak]):.1f} 分貝")
sys.exit(bad > 0)
