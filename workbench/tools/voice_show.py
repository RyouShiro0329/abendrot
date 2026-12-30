"""把選好的語音照開場的先後順序接成一段影片，給工作台試聽：誰在講話就看到哪一艘船，下面是字幕。新的過場還沒做好之前，先用這個決定聲音。
用法：voice_show.py 語音資料夾 cut.json 船的圖片資料夾 輸出.mp4
  順序、船、說話的人、字幕寫在 cand/voice/plan.json 的 show；用哪個種子寫在 take。
  圖片是 <船>.png（bismarck、rodney、nevada），用 abendrot-godot/tools/look_asset.gd 拍的 800×360。需要 numpy、soundfile、ffmpeg（要有 libass 與中文字型）"""
import json, pathlib, subprocess, sys, tempfile, numpy as np, soundfile as sf
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from voice_radio import *
voices, cut, pics, out = pathlib.Path(sys.argv[1]), json.loads(pathlib.Path(sys.argv[2]).read_text()), pathlib.Path(sys.argv[3]).resolve(), pathlib.Path(sys.argv[4]).resolve()
plan = json.loads((pathlib.Path(__file__).resolve().parent.parent / 'cand/voice/plan.json').read_text())
part = {k: p for p, q in plan['parts'].items() for k in q}; tmp = pathlib.Path(tempfile.mkdtemp()); rng = np.random.default_rng(1)
GAP, HEAD = .45, .5                            # 兩句之間、開頭留幾秒
FONT = subprocess.run(['fc-match', '-f', '%{family[0]}', 'Noto Sans CJK TC:lang=zh-tw'], capture_output=True, text=True).stdout      # 沒裝這個字型的機器會拿到別的中文字型
stamp = lambda t: f'{int(t // 3600)}:{int(t // 60) % 60:02d}:{t % 60:05.2f}'
sound, subs, shots, t = [np.zeros(int(HEAD * SR), np.float32)], [], [], HEAD
for n, (key, ship, who, words) in enumerate(plan['show']):
    lang = plan['film'][part[key]]; src = f"{lang}_n_{part[key]}_{plan['take'][lang]['n'][part[key]]}"
    clip(voices / f'{src}.wav', cut[src], key, tmp); w = radio(tmp, 1.0, rng).astype(np.float32) * 1.6
    gap = np.zeros(int(GAP * SR), np.float32); sound += [w, gap]; long = (len(w) + len(gap)) / SR
    subs.append(f'Dialogue: 0,{stamp(t)},{stamp(t + long - .08)},A,,0,0,0,,{{\\c&H7FC8E8&}}{who}{{\\c&HFFFFFF&}}：{words}')
    shots.append((ship, long + (HEAD if n == 0 else 0))); t += long; print(f'{t - long:6.2f}  {len(w) / SR:.2f} 秒  {who}：{words}')
sf.write(tmp / 'a.wav', np.clip(np.concatenate(sound), -.98, .98), SR)
(tmp / 's.ass').write_text(f'[Script Info]\nPlayResX: 800\nPlayResY: 360\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, OutlineColour, BackColour, Bold, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV\nStyle: A,{FONT},24,&H00FFFFFF,&H00101010,&H00000000,1,1,2,0,2,20,20,16\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n' + '\n'.join(subs) + '\n')
(tmp / 'v.txt').write_text(''.join(f"file '{pics / s}.png'\nduration {d:.3f}\n" for s, d in shots) + f"file '{pics / shots[-1][0]}.png'\n")
ff('-f', 'concat', '-safe', 0, '-i', tmp / 'v.txt', '-i', tmp / 'a.wav', '-vf', f'fps=15,ass={tmp / "s.ass"},format=yuv420p', '-t', f'{t:.2f}', '-c:v', 'libx264', '-crf', 24, '-preset', 'slow', '-c:a', 'aac', '-b:a', '112k', '-movflags', '+faststart', out)
