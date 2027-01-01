# 人物圖集：先做高細節的 3D 人，再從八個方位（TURNS 可以加倍）、幾排仰角拍成 2D（主人 2026-12-30：「做成3d然後轉八方向2d」）。3D 模型只拿來拍照，不進遊戲。
# 用法：blender --background --factory-startup --python abendrot-godot/tools/blender/people.py -- --mh=底稿資料夾 [--cache=暫存資料夾] [us_tanker gb_tanker raf_pilot usn_coxswain usn_gunner hq_welder hq_loader hq_clerk hq_sitter hq_sentry]
#   → assets/people/<名稱>.png（圖集）與 people.json（各級的位置），接著 godot --headless --path abendrot-godot --import
# 底稿：MakeHuman 的 hm08 基礎網格、變形檔、骨架權重，CC0（檔頭寫明 2020 年 9 月釋出）。取自 Blender 擴充 MPFB 2.0.18 的 data 資料夾：
#   https://extensions.blender.org/add-ons/mpfb/（add-on-mpfb-v2.0.18.zip，解開後 --mh 指到裡面的 data）。只用資料，沒有用它的程式。
# 圖集裡是「材料」不是照片：固有色（含環境遮蔽）、法線、深度、零件編號，光影在遊戲裡用 px_shade 現算，所以和車子一致。格式見 people/photo.py 的 pack()。
# 各人的裝備與史實來源寫在 people/us_tanker.py、gb_tanker.py、raf_pilot.py、boat_crew.py、hq_crew.py 檔頭。一次只拍一個人要接著跑，不要兩個同時跑（都會寫 people.json）。
import os, sys, json, importlib, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, 'people')); sys.dont_write_bytecode = True
import bpy
import numpy as np
import photo, wear

OUT = os.path.join(HERE, '../../assets/people')
WEIGHT = {1: 1.5, 2: 1., 3: .85, 4: 1.35, 5: 1.1, 6: 1.15, 7: 1.2, photo.EYE: 3.2}      # 縮圖時各零件的分量：臉、手、裝備小，要投得贏衣服

def main():
    args = sys.argv[sys.argv.index('--') + 1:]; opt = dict(a[2:].split('=', 1) for a in args if a.startswith('--')); names = [a for a in args if not a.startswith('--')] or ['us_tanker', 'gb_tanker', 'raf_pilot', 'usn_coxswain', 'usn_gunner', 'hq_welder', 'hq_loader', 'hq_clerk', 'hq_sitter', 'hq_sentry']
    wear.CACHE[0] = opt.get('cache', bpy.app.tempdir); os.makedirs(OUT, exist_ok=True); book = os.path.join(OUT, 'people.json'); data = json.load(open(book)) if os.path.exists(book) else {}
    for name in names:
        t = time.time(); who = importlib.import_module(name); beats = getattr(who, 'BEATS', 1); rows = list(who.ROWS) * beats; photo.FINE = getattr(who, 'FINE', 768); turns = getattr(who, 'TURNS', 8); fr = []      # BEATS＝會動的人有幾格動作，一格接一格往下排
        for beat in range(beats):
            for o in list(bpy.data.objects): bpy.data.objects.remove(o)
            st = photo.Stage(); who.make(opt['mh'], st, beat) if beats > 1 else who.make(opt['mh'], st); st.build(); faces = sum(len(i[1]) for i in st.items)
            for el in who.ROWS: fr.append([photo.shoot(k * 360 / turns, el, who.CENTRE, who.SIZE, os.path.join(wear.CACHE[0], '_photo%d.exr' % os.getpid())) for k in range(turns)])
        for r, el in zip(fr, rows):
            for s in r:
                photo.trim(s, who.CENTRE[1], el, getattr(who, 'CUT', who.BELT - .075)); s['rgb'] = photo.develop(s); s['far'] = photo.develop(s, .66); e = s['part']; edge = [int((q > 0).sum()) for q in (e[0], e[-1], e[:, 0], e[:, -1])]
                if edge[0] or edge[2] or edge[3]: print('注意：%s 超出畫面' % name, edge)
        info = photo.pack(fr, rows, who.SIZE, os.path.join(OUT, name + '.png'), WEIGHT, levels=getattr(who, 'LEVELS', photo.LEVELS), span=getattr(who, 'SPAN', .55)); info.update(belt=who.BELT, centre=list(who.CENTRE), frame=list(who.SIZE), lean=list(who.LEAN) * beats, turns=turns); data[name] = info | (dict(beats=beats) if beats > 1 else {})
        print('%s：%d 個零件、%d 面，圖集 %d×%d，%d KB，%d 秒' % (name, len(st.items), faces, *info['size'], os.path.getsize(os.path.join(OUT, name + '.png')) // 1024, time.time() - t))
    json.dump(data, open(book, 'w'), separators=(',', ':'), sort_keys=True)

main()
