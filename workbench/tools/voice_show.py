"""把選好的語音照開場的先後順序接成一段影片，給工作台試聽：誰在講話就看到哪一艘船，下面是字幕。新的過場還沒做好之前，先用這個決定聲音。
用法：voice_show.py 語音資料夾 cut.json 船的圖片資料夾 輸出.mp4　　　　　　　整組接起來聽（looks.json 的 made 項目）
　　　voice_show.py 語音資料夾 cut.json 船的圖片資料夾 聲音資料夾 --pick=項目　　同一段畫面換不同的人念，給工作台挑（sounds.json 的項目，寫法見下面）
  順序、船、說話的人、字幕寫在 cand/voice/plan.json 的 show；用哪個種子寫在 take，還在讓主人挑的先用哪一個寫在 try。
  sounds.json 那一項寫 "mix": true、"swap": {"part": 換誰念, "ship": 只接這艘船的句子}（只有一兩句的人改寫 "show"：自己列要接哪幾句，格式和 plan.json 的 show 一樣，全部由那個人念），cand 每一個的 src＝語音檔名，「現在的」也可以寫 src。每一句留的時間取最長的那個人，畫面和字幕才能共用一支。
  圖片是 <船>.png（bismarck、rodney、nevada、spitfire），用 abendrot-godot/tools/look_asset.gd 拍的 800×360。需要 numpy、scipy、soundfile、ffmpeg（要有 libass 與中文字型）"""
import json, pathlib, subprocess, sys, tempfile, numpy as np, soundfile as sf
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from voice_radio import *; from mix import bars, save, still
args = [a for a in sys.argv[1:] if not a.startswith('--')]; pick = next((a[7:] for a in sys.argv if a.startswith('--pick=')), '')
voices, cut, pics, out = pathlib.Path(args[0]), json.loads(pathlib.Path(args[1]).read_text()), pathlib.Path(args[2]).resolve(), pathlib.Path(args[3]).resolve()
here = pathlib.Path(__file__).resolve().parent.parent; plan = json.loads((here / 'cand/voice/plan.json').read_text())
part = {k: p for p, q in plan['parts'].items() for k in q}; tmp = pathlib.Path(tempfile.mkdtemp()); film = tmp / 'v.mp4'
GAP, HEAD = .45, .5                            # 兩句之間、開頭留幾秒
FONT = subprocess.run(['fc-match', '-f', '%{family[0]}', 'Noto Sans CJK TC:lang=zh-tw'], capture_output=True, text=True).stdout      # 沒裝這個字型的機器會拿到別的中文字型
stamp = lambda t: f'{int(t // 3600)}:{int(t // 60) % 60:02d}:{t % 60:05.2f}'

spec = json.loads((here / 'sounds.json').read_text()); it = next((i for i in spec['items'] if i['id'] == pick), {}); swap = it.get('swap', {})
show = swap.get('show') or [s for s in plan['show'] if s[1] == swap.get('ship', s[1])]
if 'show' in swap: part |= {s[0]: swap['part'] for s in show}
sides = [{'v': 'old', 't': it.get('now', '')} | ({'src': it['src']} if 'src' in it else {})] + it.get('cand', [])
def say(src, key, rng): clip(voices / f'{src}.wav', cut[src], key, tmp); return radio(tmp, 1.0, rng).astype(np.float32) * 1.6
def lines(side):
    rng = np.random.default_rng(1); got = []
    for key, *_ in show:
        lang = plan['film'][part[key]]; mine = plan.get('try', {}).get(part[key]) or f"{lang}_n_{part[key]}_{plan['take'][lang]['n'][part[key]]}"
        got.append(say(side['src'] if 'src' in side and part[key] == swap['part'] else mine, key, rng))
    return got
said = [lines(s) for s in sides]; slot = [max(len(x[n]) for x in said) for n in range(len(show))]

subs, shots, t = [], [], HEAD
for n, (key, ship, who, words) in enumerate(show):
    long = slot[n] / SR + GAP; subs.append(f'Dialogue: 0,{stamp(t)},{stamp(t + long - .08)},A,,0,0,0,,{{\\c&H7FC8E8&}}{who}{{\\c&HFFFFFF&}}：{words}')
    shots.append((ship, long + (HEAD if n == 0 else 0))); print(f'{t:6.2f}  ' + '／'.join(f'{len(x[n]) / SR:.2f}' for x in said) + f' 秒  {who}：{words}'); t += long
total = int(t * SR); tracks = []
for x in said:
    a = np.zeros(total, np.float32); at = int(HEAD * SR)
    for n, w in enumerate(x): a[at:at + len(w)] = w; at += slot[n] + int(GAP * SR)
    tracks.append(np.clip(a, -.98, .98))
(tmp / 's.ass').write_text(f'[Script Info]\nPlayResX: 800\nPlayResY: 360\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, OutlineColour, BackColour, Bold, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV\nStyle: A,{FONT},24,&H00FFFFFF,&H00101010,&H00000000,1,1,2,0,2,20,20,16\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n' + '\n'.join(subs) + '\n')
(tmp / 'v.txt').write_text(''.join(f"file '{pics / s}.png'\nduration {d:.3f}\n" for s, d in shots) + f"file '{pics / shots[-1][0]}.png'\n")
ff('-f', 'concat', '-safe', 0, '-i', tmp / 'v.txt', '-vf', f'fps=15,ass={tmp / "s.ass"},format=yuv420p', '-t', f'{t:.2f}', '-c:v', 'libx264', '-crf', 24, '-preset', 'slow', '-movflags', '+faststart', film)
if not pick: sf.write(tmp / 'a.wav', tracks[0], SR); ff('-i', film, '-i', tmp / 'a.wav', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '112k', '-movflags', '+faststart', out); sys.exit()
(out / 'v').mkdir(parents=True, exist_ok=True); (out / 'a').mkdir(exist_ok=True); (out / f"v/{it['scene']}.mp4").write_bytes(film.read_bytes()); still(film, HEAD + 1, out / f"v/{it['scene']}.webp")
save(np.zeros(total), out / f'a/{pick}_base.mp3'); e = {k: v for k, v in it.items() if k not in ('cand', 'swap', 'src')} | {'sec': round(t, 3), 'hot': 0, 'o': []}
for s, a in zip(sides, tracks): save(a, out / f"a/{pick}_{s['v']}.mp3"); e['o'].append({'v': s['v'], 't': s['t'], 'w': bars(a)})
data = json.loads((out / 'data.json').read_text()); had = {i['id']: i for i in data['items']} | {pick: e}
data['cats'] = spec['cats']; data['items'] = [had[i['id']] for i in spec['items'] if i['id'] in had]; (out / 'data.json').write_text(json.dumps(data, ensure_ascii=False, separators=(',', ':'))); print('聲音', len(data['items']), '項')
