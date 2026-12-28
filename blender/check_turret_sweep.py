#!/usr/bin/env python3
"""砲塔 360° 旋轉穿模出廠檢查（Blender 無頭執行）。
用法：
  blender --background --python blender/check_turret_sweep.py -- \
    abendrot-game/sh.py \
    --tur-origin 0,1.75,0 \
    --tur-parts sh_tur,sh_eye,sh_fl \
    --child-offset sh_fl=0,0.40,0.80 \
    --static-parts sh_hull,sh_eng,sh_trl \
    --static-offset sh_trl=0,0.90,-2.75
"""
import argparse, math, os, re, sys
import bpy

def parse_vec(s):
    return tuple(float(v) for v in s.split(','))

def parse_offsets(items):
    out = {}
    for it in items or []:
        k, v = it.split('=', 1)
        out[k.strip()] = parse_vec(v)
    return out

def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument('py_file')
    ap.add_argument('--tur-origin', required=True, help='砲塔旋轉中心 (x,y,z)，模型未縮放座標')
    ap.add_argument('--tur-parts', required=True, help='逗號分隔的砲塔旋轉零件名稱')
    ap.add_argument('--static-parts', required=True, help='逗號分隔的靜態車體零件名稱')
    ap.add_argument('--child-offset', action='append', default=[], help='砲塔子零件相對於砲塔原點的偏移 part=x,y,z')
    ap.add_argument('--static-offset', action='append', default=[], help='靜態零件的世界偏移 part=x,y,z')
    ap.add_argument('--ignore-prefix', action='append', default=['trg'], help='忽略的砲塔座環物件前綴')
    ap.add_argument('--step', type=int, default=5, help='掃描步進角度（預設每 5°）')
    ap.add_argument('--tol', type=float, default=0.02, help='相切容許誤差（預設 0.02）')
    ap.add_argument('--min-y-pad', type=float, default=0.02, help='砲塔底面淨空容許誤差（預設 0.02）')
    args = ap.parse_args(argv)

    ox, oy, oz = parse_vec(args.tur_origin)
    tur_parts = set(p.strip() for p in args.tur_parts.split(',') if p.strip())
    static_parts = set(p.strip() for p in args.static_parts.split(',') if p.strip())
    child_off = parse_offsets(args.child_offset)
    static_off = parse_offsets(args.static_offset)
    ignore_pf = tuple(args.ignore_prefix)

    # 只跑建模的部分，不跑最後的烘焙與存檔：存檔會把整台縮成一半，量出來的就不對，還會改到 bl.js
    src = re.split(r"\n(?=if __name__|save\(\)|bpy\.context\.view_layer\.update\(\))", open(args.py_file, encoding='utf-8').read())[0]
    ns = {'__file__': os.path.abspath(args.py_file)}
    exec(src, ns)
    bpy.context.view_layer.update()

    def to_game(o):
        # blib.P(x, y, z) -> (x, -z, y)，反轉為 (bx, bz, -by)
        return [(p.x, p.z, -p.y) for p in (o.matrix_world @ v.co for v in o.data.vertices)]

    static_objs = []
    tur_objs = []
    for o in bpy.data.objects:
        if o.type != 'MESH' or o.get('cutter'):
            continue
        p = o.get('part', '')
        if p in static_parts:
            pts = to_game(o)
            if p in static_off:
                dx, dy, dz = static_off[p]
                pts = [(x + dx, y + dy, z + dz) for x, y, z in pts]
            xs = [q[0] for q in pts]; ys = [q[1] for q in pts]; zs = [q[2] for q in pts]
            static_objs.append((f'{p}:{o.name}', (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))))
        elif p in tur_parts:
            if ignore_pf and o.name.startswith(ignore_pf):
                continue
            pts = to_game(o)
            if p in child_off:
                dx, dy, dz = child_off[p]
                pts = [(x + dx, y + dy, z + dz) for x, y, z in pts]
            tur_objs.append((f'{p}:{o.name}', pts))

    hits = {}
    for deg in range(0, 360, args.step):
        ang = math.radians(deg)
        ca, sa = math.cos(ang), math.sin(ang)
        for tname, pts in tur_objs:
            rpts = [(ox + x * ca + z * sa, oy + y, oz - x * sa + z * ca) for x, y, z in pts]
            tx0 = min(q[0] for q in rpts); tx1 = max(q[0] for q in rpts)
            ty0 = min(q[1] for q in rpts); ty1 = max(q[1] for q in rpts)
            tz0 = min(q[2] for q in rpts); tz1 = max(q[2] for q in rpts)
            if ty1 < oy + args.min_y_pad:
                continue
            for sname, (sx0, sx1, sy0, sy1, sz0, sz1) in static_objs:
                if sy1 <= oy + args.min_y_pad:
                    continue
                if (tx1 > sx0 + args.tol and tx0 < sx1 - args.tol and
                    ty1 > sy0 + args.tol and ty0 < sy1 - args.tol and
                    tz1 > sz0 + args.tol and tz0 < sz1 - args.tol):
                    key = (tname, sname)
                    ov = (min(tx1, sx1) - max(tx0, sx0), min(ty1, sy1) - max(ty0, sy0), min(tz1, sz1) - max(tz0, sz0))
                    if key not in hits:
                        hits[key] = [deg, deg, 1, ov]
                    else:
                        hits[key][1] = deg
                        hits[key][2] += 1

    if not tur_objs or not static_objs:
        sys.exit('沒有東西可以檢查：零件名稱打錯了（砲塔 %d 個、車體 %d 個）' % (len(tur_objs), len(static_objs)))
    n_ang = len(range(0, 360, args.step))
    print(f'=== 砲塔 360° 旋轉穿模檢查：{args.py_file}（{n_ang} 角度） ===')
    if hits:
        print(f'FAIL: 發現 {len(hits)} 組穿模碰撞：')
        for (t, s), (d0, d1, cnt, ov) in sorted(hits.items()):
            print(f'  {t:22s} vs {s:22s} | {d0:3d}..{d1:3d}° ({cnt:2d}) | ov=({ov[0]:.2f},{ov[1]:.2f},{ov[2]:.2f})')
        sys.exit(1)
    print('PASS: 360° 旋轉無穿模碰撞')

if __name__ == '__main__':
    main()
