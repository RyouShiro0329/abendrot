#!/usr/bin/env python3
"""新模型出廠自動檢查工具（幾何接地、邊界框、浮空零件、弱點拆件、前燈護罩靜態檢查）
用法：python3 blender/check_model.py abendrot-game/pz4.py abendrot-game/pz4_bl.js [--kind tank]
"""
import argparse, base64, json, re, struct, sys

TANK_REQ = ['hull', 'eng', 'tur', 'feed', 'eye', 'gun']
MAX_TRIS = 44000

def load_bl(path):
    txt = open(path, encoding='utf-8').read()
    m = re.search(r'=\s*(\{.*\})\s*;?\s*$', txt, re.S)
    if not m:
        raise ValueError(f'無法解析 {path} 中的模型 JSON')
    return json.loads(m.group(1))

def decode_bbox(b64):
    raw = base64.b64decode(b64)
    nv, ni = struct.unpack_from('<II', raw, 0)
    ps = struct.unpack_from(f'<{nv*3}h', raw, 8)
    xs = [ps[i] / 4000.0 for i in range(0, len(ps), 3)]
    ys = [ps[i] / 4000.0 for i in range(1, len(ps), 3)]
    zs = [ps[i] / 4000.0 for i in range(2, len(ps), 3)]
    return nv, ni // 3, (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))

def bbox_gap(a, b):
    dx = max(0.0, a[0] - b[1], b[0] - a[1])
    dy = max(0.0, a[2] - b[3], b[2] - a[3])
    dz = max(0.0, a[4] - b[5], b[4] - a[5])
    return (dx*dx + dy*dy + dz*dz) ** 0.5

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('py_file')
    ap.add_argument('bl_file')
    ap.add_argument('--kind', default='tank', choices=['tank', 'any'])
    args = ap.parse_args()

    errs, warns = [], []
    src = open(args.py_file, encoding='utf-8').read()

    # 1. 靜態檢查：禁止舊版 vkit.lamp(..., guard=True) 反插三片鐵片
    for i, line in enumerate(src.splitlines(), 1):
        s = line.strip()
        if s.startswith('#'):
            continue
        if re.search(r'\blamp\s*\([^)]*True\s*\)', s):
            errs.append(f'第 {i} 行使用舊版 lamp(..., True) 反插三片護罩，請改用底座＋遮光帽簷＋雙橫條：{s}')

    # 2. 解析烘焙幾何與三角面
    bl = load_bl(args.bl_file)
    total_tris = 0
    boxes = {}
    print(f'=== 出廠檢查：{args.bl_file}（{len(bl)} 零件） ===')
    for k, b64 in bl.items():
        nv, nt, bb = decode_bbox(b64)
        total_tris += nt
        boxes[k] = bb
        print(f'  {k:10s}  {nv:5d} v  {nt:5d} tris  x[{bb[0]:+.2f},{bb[1]:+.2f}] y[{bb[2]:+.2f},{bb[3]:+.2f}] z[{bb[4]:+.2f},{bb[5]:+.2f}]')

    print(f'總三角面數：{total_tris}（敵機上限 {MAX_TRIS}）')
    if total_tris > MAX_TRIS:
        errs.append(f'總三角面數 {total_tris} 超過上限 {MAX_TRIS}')

    # 3. 必備獨立弱點拆件檢查（戰車）
    if args.kind == 'tank':
        suffixes = {k.split('_', 1)[1] if '_' in k else k for k in bl}
        for req in TANK_REQ:
            if req not in suffixes:
                errs.append(f'缺少戰車必備獨立零件：*_{req}')
        if not (('trkL' in suffixes and 'trkR' in suffixes) or 'trk' in suffixes):
            errs.append('缺少戰車履帶獨立零件：*_trkL/*_trkR 或 *_trk')

        # 履帶接地檢查
        trk_keys = [k for k in bl if k.endswith('_trkL') or k.endswith('_trkR') or k.endswith('_trk')]
        for tk in trk_keys:
            ymin = boxes[tk][2]
            if ymin < -0.10 or ymin > 0.08:
                warns.append(f'履帶 {tk} 底部 y={ymin:+.3f}，接地可能有落差（建議接近 0.00）')

        # 車體/配件異常外凸檢查（對照履帶最外側）
        if trk_keys:
            max_tx = max(max(abs(boxes[tk][0]), abs(boxes[tk][1])) for tk in trk_keys)
            for k, bb in boxes.items():
                if k.endswith('_hull'):
                    hx = max(abs(bb[0]), abs(bb[1]))
                    if hx > max_tx + 0.35:
                        warns.append(f'{k} 半寬 {hx:.2f}m 超出履帶外緣 ({max_tx:.2f}m) 超過 0.35m，請確認有無帆布捲／配件外凸')

    # 4. 浮空零件檢查（每個零件至少要與另一個零件邊界框相距 <= 0.03m）
    keys = list(boxes.keys())
    for k in keys:
        min_gap = min((bbox_gap(boxes[k], boxes[o]) for o in keys if o != k), default=0.0)
        if min_gap > 0.03:
            errs.append(f'零件 {k} 疑似懸空（與最近零件邊界框距離 {min_gap:.3f}m > 0.03m）')

    # 5. 砲口空心砲膛檢查（避免實心圓柱「木棍」）
    if args.kind == 'tank':
        gun_keys = [k for k in bl if k.endswith('_gun')]
        for gk in gun_keys:
            raw = base64.b64decode(bl[gk])
            nv, _ = struct.unpack_from('<II', raw, 0)
            ps = struct.unpack_from(f'<{nv*3}h', raw, 8)
            pts = [(ps[i]/4000.0, ps[i+1]/4000.0, ps[i+2]/4000.0) for i in range(0, len(ps), 3)]
            zmax = max(p[2] for p in pts)
            tip = [p for p in pts if p[2] >= zmax - 0.035]
            if tip:
                cx = sum(p[0] for p in tip) / len(tip)
                cy = sum(p[1] for p in tip) / len(tip)
                rs_tip = sorted(((p[0]-cx)**2 + (p[1]-cy)**2) ** 0.5 for p in tip)
                r_out = rs_tip[-1]
                # 檢查砲口端面是否有「外緣環＋內膛唇環」雙同心結構，以及實心封口
                center_cap = [p for p in tip if ((p[0]-cx)**2 + (p[1]-cy)**2) ** 0.5 < r_out * 0.18]
                inner_lip = [r for r in rs_tip if r_out * 0.25 <= r <= r_out * 0.80]
                # 檢查內凹砲膛壁（往內凹 >= 0.12m，且半徑小於內膛唇）
                r_lip_max = max(inner_lip) if inner_lip else 0.0
                recessed = [p for p in pts if zmax - 0.60 <= p[2] <= zmax - 0.12 and ((p[0]-cx)**2 + (p[1]-cy)**2) ** 0.5 <= r_lip_max + 0.008] if inner_lip else []
                if center_cap or len(inner_lip) < 6 or len(recessed) < 6:
                    errs.append(f'砲口 {gk} 疑似實心木棍（zmax={zmax:.2f}m, r_out={r_out:.3f}m, 中心封口={len(center_cap)}, 內唇頂點={len(inner_lip)}, 內膛壁={len(recessed)}）')
                else:
                    print(f'  砲口檢查 {gk}: 空心內膛 OK（外徑 {r_out*2:.3f}m，內唇 {len(inner_lip)} 點，內膛壁 {len(recessed)} 點）')

    for w in warns:
        print('WARN:', w)
    for e in errs:
        print('FAIL:', e)
    if errs:
        sys.exit(1)
    print('PASS: 所有自動檢查項目通過（請再配合多角度＋近拍截圖目視驗收）')

if __name__ == '__main__':
    main()
