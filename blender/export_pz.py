#!/usr/bin/env python3
"""將 pz3_bl.js / pz4_bl.js 縮放為遊戲的 1/2 比例、調整 eye/gun 局部旋轉軸心，並合併進 abendrot-game/bl.js。"""
import base64, json, os, re, struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAME = os.path.join(ROOT, 'abendrot-game')

# 局部軸心偏移（原始公尺座標）：使 gun 繞耳軸俯仰、eye 繞圓頂座旋轉
PIVOTS = {
    'p3_eye': (0.28, 1.58 + 0.80, -0.22),
    'p3_gun': (0.00, 1.58 + 0.33,  0.76),
    'p4_eye': (0.32, 1.64 + 0.89, -0.26),
    'p4_gun': (0.00, 1.64 + 0.37,  0.84),
    'tg_eye': (0.42, 1.88 + 1.34, -0.28),
    'tg_gun': (0.00, 1.88 + 0.50,  0.95),
}

def load_js_dict(path):
    txt = open(path, encoding='utf-8').read()
    m = re.search(r'=\s*(\{.*\})\s*;?\s*$', txt, re.S)
    return json.loads(m.group(1))

def transform_part(b64, scale=0.5, pivot=(0.0, 0.0, 0.0)):
    raw = bytearray(base64.b64decode(b64))
    nv, _ = struct.unpack_from('<II', raw, 0)
    ps = list(struct.unpack_from(f'<{nv*3}h', raw, 8))
    px, py, pz = pivot
    for i in range(nv):
        x = (ps[i*3]   / 4000.0 - px) * scale
        y = (ps[i*3+1] / 4000.0 - py) * scale
        z = (ps[i*3+2] / 4000.0 - pz) * scale
        ps[i*3]   = max(-32767, min(32767, round(x * 4000.0)))
        ps[i*3+1] = max(-32767, min(32767, round(y * 4000.0)))
        ps[i*3+2] = max(-32767, min(32767, round(z * 4000.0)))
    struct.pack_into(f'<{nv*3}h', raw, 8, *ps)
    return base64.b64encode(raw).decode('ascii')

def main():
    bl_path = os.path.join(GAME, 'bl.js')
    bl = load_js_dict(bl_path)
    for fn in ('pz3_bl.js', 'pz4_bl.js', 'tg_bl.js'):
        sub = load_js_dict(os.path.join(GAME, fn))
        for k, v in sub.items():
            piv = PIVOTS.get(k, (0.0, 0.0, 0.0))
            bl[k] = transform_part(v, 0.5, piv)
            print(f'Merged {k} (pivot={piv}, scale=0.5)')
    with open(bl_path, 'w', encoding='utf-8') as f:
        f.write('export const BL=' + json.dumps(bl, separators=(',', ':')))
    print(f'Updated {bl_path} ({len(bl)} total keys)')

if __name__ == '__main__':
    main()
