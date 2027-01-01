# 出廠檢查：掃描 abendrot-game/*.py 所有 3D 建模腳本，偵測互不接觸的懸空零件（gap > 0.04m）
# 用法：
#   全部掃描：blender --background --python tests/check-floating.py
#   指定腳本：blender --background --python tests/check-floating.py -- pz3.py casemate.py r667.py
# 說明：以寫入攔截保護 bl.js／*_bl.js／mechs.blend，執行時不會改動倉庫檔案。
import os, sys, glob, io, json, re, builtins
import numpy as np
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
GAME = os.path.join(ROOT, 'abendrot-game')
sys.path.insert(0, os.path.join(ROOT, 'blender'))

# 已知刻意分離的元件（飛行旋翼／降落傘頂蓋／獨立動畫組件），不列入失敗
ALLOWED = {
    'sup_crate.py': {'canI', 'canO', 'shk'},
    'drone.py': {'duct', 'hubm'},
    'hornet.py': {'duct', 'strut', 'hub'},
    'quad.py': {'foot', 'ammo', 'ammo2', 'sheet', 'slit'},
    'th.py': {'bl', 'hub', 'cuff', 'dmp', 'drm', 'plate', 'srv', 'rcv', 'axl', 'mg', 'jhl', 'mgd'},      # 旋翼與槍塔：獨立模型，遊戲裡裝在旋翼桅上和機頭下（真正裝好之後有沒有懸空，由 check-heli.py 查）
}

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def obj_aabb(o):
    pts = np.array([tuple(o.matrix_world @ v.co) for v in o.data.vertices])
    if len(pts) == 0:
        return None
    return pts.min(axis=0), pts.max(axis=0)

def aabb_gap(a, b):
    d = np.maximum(0.0, np.maximum(a[0] - b[1], b[0] - a[1]))
    return float(np.linalg.norm(d))

def find_scripts(want):
    skip = {'build.py', 'addon.py', 'backgun.py', 'longgun.py', 'rkmount.py', 'newunits.py', 'indep.py',
            'eisen_kits.py'}                            # 座機的小件配件：零件是扣在本體上的，單獨看本來就各自分開；裝上去之後有沒有懸空、穿模由 blender/check_fit.py 查
    out = []
    for p in sorted(glob.glob(os.path.join(GAME, '*.py'))):
        bn = os.path.basename(p)
        if bn in skip:
            continue
        if want and bn not in want:
            continue
        txt = open(p, encoding='utf-8').read()
        if re.search(r'\b(blib|vkit|rkit|mekit|eisen_kit)\b.*\bimport\b|\bimport\b.*\b(blib|vkit|rkit|mekit|eisen_kit)\b', txt):      # 每個建模工具庫都要認得，不然用 vkit 的檔案會被悄悄跳過
            out.append(p)
    lost = want - {os.path.basename(p) for p in out}
    if lost:
        sys.exit('沒有檢查到：%s（檔名打錯、在略過清單裡，或沒有用建模工具庫）' % '、'.join(sorted(lost)))
    return out

def check_script(path):
    bn = os.path.basename(path)
    clear_scene()
    for mod in list(sys.modules.keys()):
        if mod in ('blib', 'vkit', 'rkit', 'mekit', 'eisen_kit'):
            del sys.modules[mod]
    import blib
    blib.bake = lambda *a, **kw: {}
    # 防止 mechs.py 等腳本在檢查時存出 .blend 覆蓋原檔
    orig_save = bpy.ops.wm.save_as_mainfile
    bpy.ops.wm.save_as_mainfile = lambda *a, **kw: {'CANCELLED'}

    real_open = open
    def safe_open(f, mode='r', *a, **kw):
        if any(m in mode for m in ('w', 'a', '+')):
            return io.StringIO()
        return real_open(f, mode, *a, **kw)

    cwd = os.getcwd()
    os.chdir(GAME)
    g = {'__file__': path, '__name__': '__main__', 'open': safe_open}
    builtins.open = safe_open                    # vkit、rkit 裡面自己開檔存檔的也要攔下來
    try:
        code = real_open(path, encoding='utf-8').read()
        exec(compile(code, path, 'exec'), g)
    except SystemExit:
        pass
    except Exception as e:
        builtins.open = real_open
        bpy.ops.wm.save_as_mainfile = orig_save
        os.chdir(cwd)
        return {'script': bn, 'error': f'{type(e).__name__}: {e}', 'floating': []}
    builtins.open = real_open
    bpy.ops.wm.save_as_mainfile = orig_save
    os.chdir(cwd)

    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    objs = []
    for o in bpy.data.objects:
        if o.type not in ('MESH', 'CURVE') or not o.data:
            continue
        ev = o.evaluated_get(dg)
        m = ev.to_mesh()
        if m is None or len(m.vertices) == 0:
            ev.to_mesh_clear()
            continue
        pts = np.array([tuple(o.matrix_world @ v.co) for v in m.vertices])
        ev.to_mesh_clear()
        objs.append((o.name, (pts.min(axis=0), pts.max(axis=0)), o.get('part', '')))
    if len(objs) < 2:
        return {'script': bn, 'objs': len(objs), 'floating': []}

    txt = real_open(path, encoding='utf-8').read()
    scale = 0.5 if 'Matrix.Scale(.5' in txt or 'Matrix.Scale(0.5' in txt else 1.0
    thr = 0.04 * scale
    allow = ALLOWED.get(bn, set())

    def check_subset(sub, label=''):
        m = len(sub)
        if m < 2:
            return []
        mins = np.array([x[1][0] for x in sub])
        maxs = np.array([x[1][1] for x in sub])
        adj = [[] for _ in range(m)]
        for i in range(m):
            d = np.maximum(0.0, np.maximum(mins[i] - maxs, mins - maxs[i]))
            dist = np.linalg.norm(d, axis=1)
            for j in np.where(dist <= thr)[0]:
                if j != i:
                    adj[i].append(int(j))
        seen = [False] * m
        comps = []
        for i in range(m):
            if seen[i]:
                continue
            st = [i]; seen[i] = True; c = []
            while st:
                u = st.pop(); c.append(u)
                for w in adj[u]:
                    if not seen[w]:
                        seen[w] = True; st.append(w)
            comps.append(c)
        if len(comps) <= 1:
            return []
        comps.sort(key=len, reverse=True)
        main = set(comps[0])
        out = []
        for c in comps[1:]:
            base_names = {sub[i][0].split('.')[0] for i in c}
            if allow and base_names <= allow:
                continue
            best = 1e9; nearest = None
            for i in c:
                for j in main:
                    gap = aabb_gap(sub[i][1], sub[j][1])
                    if gap < best:
                        best = gap
                        nearest = (sub[i][0], sub[j][0])
            if best > thr:
                nm = f'{label}:' if label else ''
                out.append({'gap_m': round(best / scale, 3), 'names': [nm + sub[i][0] for i in c[:6]], 'near': nearest[1]})
        return out

    # For multi-unit scripts (e.g. pzug.py), check each 'part' group independently so overlapping origin parts never mask gaps!
    by_part = {}
    for x in objs:
        by_part.setdefault(x[2], []).append(x)
    floating = []
    if len(by_part) > 1 and (bn in ('pzug.py', 'tz.py', 'opel.py') or bn.startswith('me_b')):      # me_b*.py＝座機草模，腿三節各有自己的原點
        for pk, sub in sorted(by_part.items()):
            if pk == 'op_jack':                       # 千斤頂的螺桿：插在車斗支腳的套筒裡
                sub = sub + by_part.get('op_truck', [])
            if pk == 'tz_whl':                        # 兩根輪軸本來就各自分開，都架在車體底下：和車體放在一起看
                sub = sub + by_part.get('tz_body', [])
            floating.extend(check_subset(sub, pk))
    else:
        floating.extend(check_subset(objs))
    floating.sort(key=lambda x: -x['gap_m'])
    return {'script': bn, 'objs': len(objs), 'floating': floating}

def main():
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    scripts = find_scripts(set(args))
    bad = 0
    for sp in scripts:
        r = check_script(sp)
        if r.get('error'):
            print(f"ERR  {r['script']}: {r['error']}", flush=True)
            bad += 1
        elif r['floating']:
            print(f"FLAG {r['script']} ({len(r['floating'])} floating groups):", flush=True)
            for f in r['floating'][:6]:
                print(f"     gap={f['gap_m']:.3f}m {f['names']} near={f['near']}", flush=True)
            bad += 1
        else:
            print(f"OK   {r['script']} ({r.get('objs',0)} objs)", flush=True)
    print('ALL OK' if bad == 0 else f'ISSUES: {bad}', flush=True)

if __name__ == '__main__':
    main()
