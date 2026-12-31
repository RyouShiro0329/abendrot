"""把同一個場面的新舊兩版錄影做成「畫面」分頁的對照。
用法：python3 -I pack_look.py 新版錄影 舊版錄影 輸出資料夾 [只重切這些,逗號分開]
  兩個錄影資料夾都是 record.gd 的輸出，場面與起訖格數要一樣，網頁才能播到一半互換。舊版的音檔後來換掉的，在舊版錄影資料夾放一個 sfx（捷徑到那一版的 assets/sfx）。
  looks.json 的 solo＝只有新版（舊版沒有這種東西可以比），網頁不放新舊切換；要排在有新舊的後面。real＝用影片裡遊戲實際輸出的聲音（要比音樂、整體大小時用）；沒寫就照記下的聲音重混，才不會有錄影時的雜事。
  made＝影片不是遊戲錄的，由寫在這裡的那支工具先做好、放在輸出資料夾（例如 voice_show.py），這裡只補封面和清單。
  cuts＝同一支錄影裡的幾個場面照順序接成一支（只能配 real），scene 就只是名字。
  crf＝壓縮程度，沒寫是 36；鏡頭一直在轉的檔案特別大，調到 46 還看得清楚，大小剩三分之一。
輸出：v/look_<項目>_<old|new>.mp4（畫面加上那一版整個場面的聲音）、v/look_<項目>.webp 封面（新版）、look.json 清單。"""
import json, pathlib, subprocess, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from mix import *

NEW, OLD, OUT = map(pathlib.Path, sys.argv[1:4]); ONLY = sys.argv[4].split(',') if len(sys.argv) > 4 else None
(OUT / 'v').mkdir(parents=True, exist_ok=True); out = []
for it in json.loads((HERE / 'looks.json').read_text()):
    span = {}
    if it.get('made'):
        mp4 = OUT / f"v/look_{it['id']}_new.mp4"; span['new'] = FPS * float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', mp4], capture_output=True, text=True, check=True).stdout)
    for v, rec in () if it.get('made') else (('new', NEW),) if it.get('solo') else (('new', NEW), ('old', OLD)):
        rs = [json.loads((rec / f'{s}.json').read_text()) for s in it.get('cuts', [it['scene']])]; r = rs[0]; span[v] = sum(x['to'] - x['from'] for x in rs); mp4 = OUT / f"v/look_{it['id']}_{v}.mp4"
        if ONLY and it['id'] not in ONLY and mp4.exists(): continue
        src = films(rec)[it.get('cuts', [it['scene']])[0]]; spans = [(x['from'], x['to']) for x in rs]
        if it.get('real'): x = np.concatenate([real(src, *s) for s in spans])
        else:
            x = np.zeros(int(span[v] / FPS * SR))
            for c in r['cues']: put(x, c, rec)
            x = soft(x)
        a, b = (0, span[v]) if len(spans) > 1 else spans[0]; film(src, a, b, mp4, x, it.get('crf', 36), spans if len(spans) > 1 else None)
        long = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', mp4], capture_output=True, text=True, check=True).stdout)
        if abs(long - span[v] / FPS) > .2: sys.exit(f"{it['id']} 影片只有 {long:.1f} 秒，應該 {span[v] / FPS:.1f} 秒")
        print('［對照］', it['id'], v, f'{span[v] / FPS:.1f} 秒', mp4.stat().st_size // 1024, 'KB')
    if len(set(span.values())) > 1: sys.exit(f"{it['id']} 新舊長度不同：{span}")
    still(OUT / f"v/look_{it['id']}_new.mp4", it.get('still', 1.5), OUT / f"v/look_{it['id']}.webp")
    out.append({k: v for k, v in it.items() if k not in ('still', 'real', 'crf', 'made', 'cuts')} | {'sec': round(span['new'] / FPS, 3)})
(OUT / 'look.json').write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':'))); print('畫面', len(out), '項')
