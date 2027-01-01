"""把錄好的場面和 sounds.json 打包成工作台網頁讀的檔案。
用法：python3 -I pack.py 錄影資料夾 輸出資料夾 [只做這些場面,逗號分開]
  錄影資料夾：record.gd 的輸出（<場面>.json、<場面>_n.wav）＋影片 <批次>.avi 與 <批次>.log（從 log 查哪個場面在哪支影片）
輸出：v/<場面>.mp4 影片（沒有聲音）、v/<場面>.webp 封面、a/<項目>_base.mp3 場面裡其他的聲音、a/<項目>_<old|a|b|c>.mp3 要挑的聲音、
  a/battle.mp3 戰場背景聲（含戰場音樂）、data.json 清單。每一條都和影片一樣長、從同一刻開始，網頁同時播、只切音量，所以換候選不會中斷，也不會對不上畫面。
候選會拉成和現在用的一樣響（量手機喇叭聽得到的 300 赫茲以上、最響的 0.4 秒）；每個變化各有一個倍數，寫在 data.json 的 gain，放進遊戲時照用。"""
import json, pathlib, re, subprocess, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from mix import *

REC, OUT = map(pathlib.Path, sys.argv[1:3]); ONLY = sys.argv[3].split(',') if len(sys.argv) > 3 else None

for d in ('v', 'a'): (OUT / d).mkdir(parents=True, exist_ok=True)
where = films(REC)

spec = json.loads((HERE / 'sounds.json').read_text()); scenes = {}
had = {i['id']: i for i in json.loads((OUT / 'data.json').read_text())['items']} if (OUT / 'data.json').exists() else {}      # 只重錄幾段時，其他項目沿用輸出資料夾裡原本的（先把線上的 data.json 放進去）
for s in sorted({i['scene'] for i in spec['items']}):
    p = REC / f'{s}.json'
    if not p.exists(): print('［這次沒重錄］', s); continue
    r = json.loads(p.read_text()); scenes[s] = r; cut = spec.get('skip', {}).get(s, 0)
    for c in r['cues']:                        # skip：開頭鏡頭還沒跟上的場面，略過前幾秒
        if 't' in c: c['t'] -= cut
        else: c['c'] = [[k[0] - cut, *k[1:]] for k in c['c']]
    r['from'] += round(cut * FPS); a, b = r['from'], r['to']; r['sec'] = (b - a) / FPS
    if (ONLY and s not in ONLY) or s not in where or not where[s].exists(): continue
    film(where[s], a, b, OUT / f'v/{s}.mp4', crf=next((i['crf'] for i in spec['items'] if i['scene'] == s and 'crf' in i), 36))
    hot = next((c['t'] for c in r['cues'] if 't' in c and any(c['s'].startswith(k) for i in spec['items'] if i['scene'] == s for k in i.get('keys', []))), next((i['hot'] for i in spec['items'] if i['scene'] == s and 'hot' in i), .5))
    still(OUT / f'v/{s}.mp4', min(hot + .25, r['sec'] - .2), OUT / f'v/{s}.webp')
    print('［影片］', s, f"{r['sec']:.1f} 秒", (OUT / f'v/{s}.mp4').stat().st_size // 1024, 'KB')

if (REC / 'battle.json').exists():
    r = json.loads((REC / 'battle.json').read_text()); x = np.zeros(int((r['to'] - r['from']) / FPS * SR))
    for c in r['cues']: put(x, c, REC)
    tune = re.search(r'"combat": "(.+?)"', (SFX.parent.parent / 'scripts/audio/sound.gd').read_text())[1]      # 戰場音樂照遊戲裡的大小（檔案原本的大小）墊在底下，挑的聲音才知道會不會被蓋掉
    m = subprocess.run(['ffmpeg', '-v', 'error', '-ss', '40', '-i', str(SFX.parent / f'music/{tune}.ogg'), '-af', 'pan=mono|c0=.5*c0+.5*c1', '-ar', str(SR), '-t', str(len(x) / SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    save(soft(x + np.frombuffer(m, '<f4')[:len(x)]), OUT / 'a/battle.mp3')

out = []
for it in spec['items']:
    s = scenes.get(it['scene'])
    if not s:
        e = had.get(it['id'])
        if e and e.get('rev') == it.get('rev') and [o['v'] for o in e['o'][1:]] == [k['v'] for k in it.get('cand', [])]: out.append({k: v for k, v in it.items() if k not in ('keys', 'cand', 'only')} | {k: e[k] for k in ('sec', 'hot')} | {'o': [{**o, 't': t} for o, t in zip(e['o'], [it['now']] + [k['t'] for k in it.get('cand', [])])]})
        else: print('［沒有錄影，頁面上不會有這一項］', it['id'])
        continue
    if it.get('mix'):                          # 整段實況：每個候選都是遊戲真的錄下來的完整聲音，錄在 <錄影資料夾>/<場面>_<old|a|b|c>/，演出要一模一樣。同一個場面要挑好幾題的，寫 takes 分開放：<takes>_<a|b|c>/
        e = {k: v for k, v in it.items() if k != 'cand'}; e['sec'] = round(s['sec'], 3); e['o'] = []
        save(np.zeros(int(s['sec'] * SR)), OUT / f"a/{it['id']}_base.mp3")
        for k in [{'v': 'old', 't': it['now']}] + it.get('cand', []):
            d = REC / f"{it['scene'] if k['v'] == 'old' else it.get('takes', it['scene'])}_{k['v']}"; r = json.loads((d / f"{it['scene']}.json").read_text())
            if r['to'] - r['from'] != s['to'] - s['from']: sys.exit(f"{d} 的長度和影片不同")
            x = real(films(d)[it['scene']], r['from'], r['to']); save(x, OUT / f"a/{it['id']}_{k['v']}.mp3"); e['o'].append({'v': k['v'], 't': k['t'], 'w': bars(x)})
            print(' ', it['id'], k['v'], '最響', round(loud(x), 1), '最高', round(float(np.abs(x).max()), 2))
        e['hot'] = it.get('hot', 0); out.append(e); continue
    mine = [c for c in s['cues'] if (c['s'] == it['only'] if 'only' in it else any(c['s'].startswith(k) for k in it['keys']))]
    gone = [c for c in s['cues'] if c not in mine and any(c['s'].startswith(k) for k in it.get('drop', []))]      # drop：現在和 keys 疊在一起響、換成候選之後就不要的那一層
    if not mine: print('［沒有聲音］', it['id'], it['scene']); continue
    n = int(s['sec'] * SR); base = np.zeros(n); old = np.zeros(n)
    for c in s['cues']: put(old if c in mine or c in gone else base, c, REC)
    e = {k: v for k, v in it.items() if k not in ('keys', 'cand', 'only', 'drop')}
    e['sec'] = round(s['sec'], 3); e['hot'] = round(min(c['t'] if 't' in c else 0 for c in mine), 2)
    save(soft(base), OUT / f"a/{it['id']}_base.mp3"); save(soft(old), OUT / f"a/{it['id']}_old.mp3")
    e['o'] = [{'v': 'old', 't': it['now'], 'w': bars(old)}]
    for k in it.get('cand', []):
        files = k.get('f') or ['+' + p.stem for p in sorted((HERE / 'cand').glob(f"{it['id']}_{k['v']}?.ogg"))]
        ref = max(loud(sample(c['s'], REC)) for c in mine); gain = [float(min(10 ** ((ref - loud(sample(f, REC))) / 20), 1.3 / np.abs(sample(f, REC)).max())) for f in files]      # 每個變化各自對齊；尖峰最多超過 3 成，交給 soft 壓住
        on = HERE / 'cand' / f"{it['id']}_{k['v']}_on.ogg"      # 有 _on 的：停了超過 0.6 秒再響，先放這一下（噴火器點火）
        for again in range(2):                 # 連著響好幾聲的，疊起來會比單一聲大或小；第二次照整段再對齊一次
            x = np.zeros(n); last = -9.0
            for j, c in enumerate(mine):
                if on.exists() and c['t'] - last > .6: put(x, c, REC, '+' + on.stem, gain[0])
                last = c.get('t', 0); put(x, c, REC, files[j % len(files)], gain[j % len(files)])
            if not again: f = float(np.clip(10 ** ((loud(old) - loud(x)) / 20), .6, 1.7)); gain = [g * f for g in gain]
        x = soft(x); save(x, OUT / f"a/{it['id']}_{k['v']}.mp3")
        e['o'].append({'v': k['v'], 't': k['t'], 'w': bars(x), 'gain': [round(g, 2) for g in gain]})
        print(' ', it['id'], k['v'], '倍數', [round(g, 2) for g in gain], '現在', round(loud(old), 1), '候選', round(loud(x), 1), '最高', round(float(np.abs(x).max()), 2))
    out.append(e)
(OUT / 'data.json').write_text(json.dumps({'cats': spec['cats'], 'items': out}, ensure_ascii=False, separators=(',', ':')))
print('聲音', len(out), '項，等著挑', sum(len(e['o']) > 1 for e in out), '項')
