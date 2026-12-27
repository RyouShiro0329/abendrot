# 任務目標建築的新模型（主人 2026-12-22 翻新指揮所、雷達站；主人 2026-12-27 整座從頭重做機庫與油槽）：
# 機庫（flugzeughalle，約 44×28 公尺）：拆成 hull（主體棚廠）、gen（外置發電機屋）、crane（龍門天車與維修臂）、
#   ammo（自動彈藥庫與填彈輸送軌）、fab（飛機組裝滑軌與半成品機身）。
# 油槽（treibstofflager，約 14×12 公尺）：拆成 hull（混凝土防爆圍堰）、tank（雙座大型壓力油槽）、
#   pump（AI 自動電動泵房）、pipe（高架輸油管架與裝油鶴管）。
# 指揮所與雷達站維持既有翻新版本（hull 與 ant）。
# 用法：blender --background --python abendrot-godot/tools/blender/buildings.py
#       godot --headless --path abendrot-godot -s tools/import_buildings.gd
# 方向：單位的正面是 Godot 的 +z，也就是 Blender 的 -y（機庫大門、油槽泵房與鶴管朝這邊）。原點在地面中心。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290)]; STONE = [rgb(c) for c in (0xb8ae98, 0xa99f88, 0xc2b8a0)]
SLATE = rgb(0x50545b); DARK = rgb(0x26241f); STEEL = rgb(0x4b4a46); RUST = rgb(0x6a4a38); WOOD = rgb(0x6b5540)
CAMO = [rgb(c) for c in (0x5a6248, 0x474d3a, 0x6c7050)]; TANK = [rgb(c) for c in (0x6c7f86, 0x596a70)]; SAND = [rgb(c) for c in (0xbba87a, 0xa99669)]
GREY = rgb(0x6c7f86); GLASS = rgb(0x2e3438); RED = rgb(0xe7604a); BRASS = rgb(0xb08a3e); YELLOW = rgb(0xc49c3a)
DOOR = rgb(0x55584f); HULL_DARK = rgb(0x46545c); HULL_LIGHT = rgb(0x8a9a9c); MARK = rgb(0xd8d2bd)
STL, WD, CN, CV = 2, 5, 6, 6

ROUND, BOLT = 10, .07       # 圓管最多幾邊、多小的螺栓不做：鏡頭在 44 公尺外，再細也看不到，只會拖慢手機（2026-12-27 四萬面降到兩萬多）
_tube = tube
def tube(m, pts, rad, col, n=8, **k): _tube(m, pts, rad, col, n=min(n, ROUND), **k)

def prism(m, poly, y0, y1, col, kind=STL):
    """xz 平面上的凸多邊形沿 y 拉成柱體（照屋頂斜度做的山牆、屋簷封板）。"""
    n = len(poly); area = sum(poly[i][0] * poly[(i + 1) % n][1] - poly[(i + 1) % n][0] * poly[i][1] for i in range(n))
    if area < 0: poly = poly[::-1]                      # 統一成逆時針，面才會朝外
    vs = [V((x, y, z)) for y in (y0, y1) for x, z in poly]; fs = []
    for i in range(1, n - 1): fs += [[0, i, i + 1], [n, n + i + 1, n + i]]
    for i in range(n): j = (i + 1) % n; fs += [[i, n + i, n + j], [i, n + j, j]]
    m.add(vs, fs, [col] * len(vs), kind, smooth=False)

def tube_axis(m, a, b, r0, r1, col, n=12, kind=STL, cap=True):
    """兩點間的平滑圓管（可指定段數）。"""
    tube(m, [a, b], [r0, r1], col, n=n, kind=kind, cap=cap)

def wheel(m, center, normal, radius, tube_r, col, n=16, spokes=4, kind=STL):
    """閥門手輪（環圈＋輪轂＋幅條）。"""
    c = V(center); ax = V(normal).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))).normalized()
    w = ax.cross(u)
    ring_segs = 6
    vs = []; fs = []; cols = []
    for i in range(n):
        a = i / n * math.tau
        rc = c + (u * math.cos(a) + w * math.sin(a)) * radius
        out = (rc - c).normalized()
        for j in range(ring_segs):
            b = j / ring_segs * math.tau
            vs.append(rc + (out * math.cos(b) + ax * math.sin(b)) * tube_r)
            cols.append(col)
    for i in range(n):
        i2 = (i + 1) % n
        for j in range(ring_segs):
            j2 = (j + 1) % ring_segs
            a0 = i * ring_segs + j; b0 = i2 * ring_segs + j
            c0 = i2 * ring_segs + j2; d0 = i * ring_segs + j2
            fs += [[a0, b0, c0], [a0, c0, d0]]
    m.add(vs, fs, cols, kind, smooth=True)
    # 輪轂與幅條
    tube(m, [c - ax * tube_r * 1.6, c + ax * tube_r * 1.6], [tube_r * 2.2, tube_r * 2.2], col, n=8, kind=kind)
    for s in range(spokes):
        a = s / spokes * math.tau
        p2 = c + (u * math.cos(a) + w * math.sin(a)) * radius
        tube(m, [c, p2], [tube_r * .75, tube_r * .75], col, n=6, kind=kind)

def bolt_ring(m, center, normal, ring_r, bolt_r, count, col, height=.06, n=6, kind=STL):
    """沿圓周排列一圈螺栓／鉚釘頭。太小的（小於 BOLT）不做。"""
    if bolt_r < BOLT: return
    c = V(center); ax = V(normal).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))).normalized()
    w = ax.cross(u)
    for i in range(count):
        a = i / count * math.tau
        p = c + (u * math.cos(a) + w * math.sin(a)) * ring_r
        tube(m, [p - ax * (height * .3), p + ax * height], [bolt_r, bolt_r * .85], col, n=n, kind=kind)

def flanged_pipe(m, pts, r, col, flange_col, n=12, kind=STL, flange_every=1):
    """多段法蘭管線：每個轉折與指定節點都有凸緣法蘭盤＋螺栓。"""
    for i in range(len(pts) - 1):
        a, b = V(pts[i]), V(pts[i + 1])
        d = b - a
        if d.length < 1e-4: continue
        tube(m, [a, b], [r, r], col, n=n, kind=kind)
        dir_n = d.normalized()
        if i % flange_every == 0:
            tube(m, [a, a + dir_n * (r * .55)], [r * 1.48, r * 1.48], flange_col, n=max(n, 10), kind=kind)
            bolt_ring(m, a + dir_n * (r * .55), dir_n, r * 1.24, r * .14, 6, STEEL, height=r * .18, n=5, kind=kind)
        if i == len(pts) - 2:
            tube(m, [b - dir_n * (r * .55), b], [r * 1.48, r * 1.48], flange_col, n=max(n, 10), kind=kind)
            bolt_ring(m, b - dir_n * (r * .55), -dir_n, r * 1.24, r * .14, 6, STEEL, height=r * .18, n=5, kind=kind)

def truss_x(m, x0, x1, y, z0, z1, chord_r, brace_r, bays, col, kind=STL):
    """沿 X 方向延伸的鋼構桁架（上下弦＋腹桿斜撐）。"""
    for z in (z0, z1):
        tube(m, [(x0, y, z), (x1, y, z)], [chord_r, chord_r], col, n=6, kind=kind)
    step = (x1 - x0) / bays
    for i in range(bays + 1):
        x = x0 + i * step
        tube(m, [(x, y, z0), (x, y, z1)], [brace_r, brace_r], col, n=6, kind=kind)
        if i < bays:
            nx = x + step
            if i % 2 == 0:
                tube(m, [(x, y, z0), (nx, y, z1)], [brace_r * .9, brace_r * .9], col, n=6, kind=kind)
            else:
                tube(m, [(x, y, z1), (nx, y, z0)], [brace_r * .9, brace_r * .9], col, n=6, kind=kind)

def truss_y(m, x, y0, y1, z0, z1, chord_r, brace_r, bays, col, kind=STL):
    """沿 Y 方向延伸的鋼構桁架。"""
    for z in (z0, z1):
        tube(m, [(x, y0, z), (x, y1, z)], [chord_r, chord_r], col, n=6, kind=kind)
    step = (y1 - y0) / bays
    for i in range(bays + 1):
        y = y0 + i * step
        tube(m, [(x, y, z0), (x, y, z1)], [brace_r, brace_r], col, n=6, kind=kind)
        if i < bays:
            ny = y + step
            if i % 2 == 0:
                tube(m, [(x, y, z0), (x, ny, z1)], [brace_r * .9, brace_r * .9], col, n=6, kind=kind)
            else:
                tube(m, [(x, y, z1), (x, ny, z0)], [brace_r * .9, brace_r * .9], col, n=6, kind=kind)

def ladder(m, x, y, z0, z1, normal_dir, col, width=.55, cage=False, kind=STL):
    """垂直鋼爬梯（雙扶手＋橫階，可選配護籠環箍）。"""
    nx, ny = normal_dir
    tx, ty = -ny, nx
    for s in (-1, 1):
        tube(m, [(x + tx * s * width / 2, y + ty * s * width / 2, z0), (x + tx * s * width / 2, y + ty * s * width / 2, z1)], [.04, .04], col, n=6, kind=kind)
    rungs = max(3, int((z1 - z0) / .38))
    for k in range(rungs + 1):
        z = z0 + (z1 - z0) * k / rungs
        tube(m, [(x - tx * width / 2, y - ty * width / 2, z), (x + tx * width / 2, y + ty * width / 2, z)], [.028, .028], col, n=6, kind=kind)
    if cage:
        hoops = max(2, int((z1 - z0 - 1.6) / 1.1))
        for k in range(hoops + 1):
            z = z0 + 1.6 + (z1 - z0 - 1.6) * k / max(1, hoops)
            pts = []
            for j in range(9):
                ang = -math.pi * .65 + math.pi * 1.3 * j / 8
                px = x + (nx * math.cos(ang) * .48 + tx * math.sin(ang) * .48)
                py = y + (ny * math.cos(ang) * .48 + ty * math.sin(ang) * .48)
                pts.append((px, py, z))
            for j in range(len(pts) - 1):
                tube(m, [pts[j], pts[j + 1]], [.025, .025], col, n=5, kind=kind)

def railing_seg(m, p0, p1, z, h, col, posts=5, kind=STL):
    """護欄段落（立柱＋頂欄＋中欄）。"""
    a, b = V((p0[0], p0[1], z)), V((p1[0], p1[1], z))
    tube(m, [a + V((0, 0, h)), b + V((0, 0, h))], [.032, .032], col, n=6, kind=kind)
    tube(m, [a + V((0, 0, h * .5)), b + V((0, 0, h * .5))], [.024, .024], col, n=6, kind=kind)
    for k in range(posts + 1):
        p = a.lerp(b, k / max(1, posts))
        tube(m, [p, p + V((0, 0, h))], [.03, .03], col, n=6, kind=kind)

def louvers(m, center, width, height, depth, axis, count, col, frame_col, kind=STL):
    """多片百葉散熱窗框。axis='x' 表示法線朝 ±X；'y' 表示法線朝 ±Y。"""
    cx, cy, cz = center
    if axis == 'x':
        box(m, (depth, width, .08), (cx, cy, cz + height / 2), frame_col, kind=kind)
        box(m, (depth, width, .08), (cx, cy, cz - height / 2), frame_col, kind=kind)
        box(m, (depth, .08, height), (cx, cy - width / 2, cz), frame_col, kind=kind)
        box(m, (depth, .08, height), (cx, cy + width / 2, cz), frame_col, kind=kind)
        for i in range(count):
            z = cz - height / 2 + (i + .5) / count * height
            box(m, (depth * .85, width - .12, .04), (cx, cy, z), col, rot=(0, .42, 0), kind=kind)
    else:
        box(m, (width, depth, .08), (cx, cy, cz + height / 2), frame_col, kind=kind)
        box(m, (width, depth, .08), (cx, cy, cz - height / 2), frame_col, kind=kind)
        box(m, (.08, depth, height), (cx - width / 2, cy, cz), frame_col, kind=kind)
        box(m, (.08, depth, height), (cx + width / 2, cy, cz), frame_col, kind=kind)
        for i in range(count):
            z = cz - height / 2 + (i + .5) / count * height
            box(m, (width - .12, depth * .85, .04), (cx, cy, z), col, rot=(.42, 0, 0), kind=kind)

def fin_stack(m, center, axis, radius, length, count, col, n=12, kind=STL):
    """散熱鰭片組（柴油機／電動馬達外殼散熱環）。"""
    cx, cy, cz = center
    for i in range(count):
        t = (i / max(1, count - 1) - .5) * length
        if axis == 'y':
            tube(m, [(cx, cy + t - .02, cz), (cx, cy + t + .02, cz)], [radius, radius], col, n=n, kind=kind)
        elif axis == 'x':
            tube(m, [(cx + t - .02, cy, cz), (cx + t + .02, cy, cz)], [radius, radius], col, n=n, kind=kind)
        else:
            tube(m, [(cx, cy, cz + t - .02), (cx, cy, cz + t + .02)], [radius, radius], col, n=n, kind=kind)

def corrugated_ribs(m, cx, cy, cz, length, span, count, axis, rib_w, rib_h, cols, rot=(0, 0, 0), kind=STL):
    """屋頂或牆面波浪鐵皮肋條（立體高頻細節）。"""
    R = Euler(rot).to_matrix(); c = V((cx, cy, cz))
    for i in range(count):
        t = (i / max(1, count - 1) - .5) * span
        off = V((t, 0, 0)) if axis == 'x' else V((0, t, 0))
        sz = (rib_w, length, rib_h) if axis == 'x' else (length, rib_w, rib_h)
        col = cols[i % len(cols)]
        box(m, sz, c + R @ off, col, rot=rot, kind=kind)

def sandbag_course_wall(m, p0, p1, z0, rows, bag_h, bag_d, tone_list, kind=CN):
    """扁平交錯堆疊的軍用沙包防爆牆（硬邊斜角長方袋型＋壓實土芯，不浮誇像鵝卵石）。"""
    a, b = V((p0[0], p0[1], 0)), V((p1[0], p1[1], 0))
    d = b - a; L = d.length; dn = d.normalized()
    yaw = math.atan2(dn.y, dn.x)
    bag_len = 0.86
    rnd = random.Random(int(abs(p0[0] * 17 + p0[1] * 31 + p1[0] * 13)))
    mid = (a + b) * .5
    total_h = rows * bag_h * .76 + bag_h * .08
    box(m, (max(.2, L - .2), max(.2, bag_d * .72), total_h), (mid.x, mid.y, z0 + total_h * .5), mul(tone_list[0], .82), rot=(0, 0, yaw), kind=kind)
    for r in range(rows):
        z = z0 + r * bag_h * .76 + bag_h * .38
        n_bags = max(2, int(L / (bag_len * .90)))
        off = (bag_len * .45) if (r % 2 == 1) else 0.0
        for i in range(n_bags):
            s = off + (i + .5) / n_bags * (L - off * .6)
            if s < 0.25 or s > L - 0.25: continue
            p = a + dn * s
            c_col = tone_list[(i + r) % len(tone_list)]
            sx = bag_len * (.88 + rnd.uniform(-.03, .03))
            sy = bag_d * (.86 + rnd.uniform(-.03, .03))
            sz = bag_h * .78
            # 扁平沙包本體＋上下微收斜角（像真正裝滿壓平的麻布袋）
            box(m, (sx, sy, sz), (p.x, p.y, z), c_col, rot=(0, 0, yaw + rnd.uniform(-.03, .03)), kind=kind, taper=.90)
            box(m, (sx * .86, sy * .84, sz * .26), (p.x, p.y, z + sz * .50), mul(c_col, 1.04), rot=(0, 0, yaw + rnd.uniform(-.03, .03)), kind=kind, taper=.82)

def domed_tank(m, cx, cy_start, cy_end, cz, radius, col, n=32, rings=5, kind=STL):
    """高細節臥式壓力油槽：圓滑球面封頭＋多段筒身＋焊縫環帶。"""
    pts = []; rs = []
    # 後封頭 (-y 端為前，從 cy_start - radius*0.52 平滑接回 cy_start)
    for k in range(rings):
        ang = -math.pi * .5 + (math.pi * .5) * (k / rings)
        dy = math.sin(ang) * radius * .52
        pts.append((cx, cy_start + dy, cz))
        rs.append(max(radius * .14, math.cos(ang) * radius))
    # 筒身多段
    body_segs = 8
    for k in range(body_segs + 1):
        y = cy_start + (cy_end - cy_start) * (k / body_segs)
        pts.append((cx, y, cz))
        rs.append(radius)
    # 前封頭
    for k in range(1, rings + 1):
        ang = (math.pi * .5) * (k / rings)
        dy = math.sin(ang) * radius * .52
        pts.append((cx, cy_end + dy, cz))
        rs.append(max(radius * .14, math.cos(ang) * radius))
    tube(m, pts, rs, col, n=n, kind=kind)

def hangar():
    """AI 接管大型機庫（約 44×28 公尺，高細節 ≥ 30,000 面）：
    內部完整配置：
      - 左側（西）：內部待發彈藥庫、黃銅航空炸彈架與伸向機翼的自動裝填輸送臂（ammo）
      - 右側（東）：機庫內建雙座日用航空油槽、電動加油泵箱與高架自動加油鶴管（fab 區/內部支援）
      - 後方（北）：4 座 AI 訊號接收／調度伺服器機櫃＋天花板電纜橋，接屋頂碟形接收天線塔（hull）
      - 中央：重型組裝滑軌、半成品無人攻擊機、4 座 AI 焊接機械臂（fab）與上方龍門天車維修臂（crane）
      - 東側外附：柴油發電機屋＋雙散熱鰭片煙囪（gen）
    """
    SLAB_Z = .20
    # --- 1. 主體結構 hull（含後牆 AI 訊號機櫃與屋頂接收天線） ---
    m = Model('flugzeughalle_hull')
    box(m, (44.0, 28.0, .45), (0, 0, SLAB_Z - .225), CON[1], kind=CN)
    m.links.add(m.body)
    m.new_body()
    # 左／右／後主混凝土牆
    box(m, (.9, 21.4, 5.5), (-15.75, .7, SLAB_Z + 2.75), CON[0], kind=CN)
    box(m, (.9, 21.4, 5.5), (15.75, .7, SLAB_Z + 2.75), CON[0], kind=CN)
    box(m, (32.4, .9, 5.5), (0, 11.85, SLAB_Z + 2.75), CON[0], kind=CN)
    for sx in (-1, 1):
        box(m, (1.12, 21.6, .65), (sx * 15.75, .7, SLAB_Z + .325), mul(CON[1], .78), kind=CN)
        for y in (-8.5, -5.5, -2.5, 0.5, 3.5, 6.5, 9.5):
            box(m, (.75, .85, 5.3), (sx * 16.55, y, SLAB_Z + 2.65), CON[2], kind=CN)
            box(m, (.92, 1.05, .32), (sx * 16.55, y, SLAB_Z + 5.25), CON[1], kind=CN)
        for z_off in (1.2, 2.2, 3.2, 4.2, 5.0):
            box(m, (.14, 21.2, .16), (sx * 16.26, .7, SLAB_Z + z_off), STEEL, kind=STL)
        for y in (-7.0, -1.0, 5.0):
            louvers(m, (sx * 16.28, y, SLAB_Z + 4.35), 2.1, 1.15, .18, 'x', 6, HULL_DARK, STEEL, kind=STL)
    for x in (-12.5, -7.5, -2.5, 2.5, 7.5, 12.5):
        box(m, (.85, .75, 5.3), (x, 12.65, SLAB_Z + 2.65), CON[2], kind=CN)
    for x in (-10.0, 0.0, 10.0):
        louvers(m, (x, 12.35, SLAB_Z + 3.8), 3.4, 1.6, .2, 'y', 7, HULL_DARK, STEEL, kind=STL)
    # 內牆鋼構立柱＋屋頂橫跨桁架（完全收在斜屋頂內側）
    for sx in (-1, 1):
        for y in (-7.5, -3.5, 0.5, 4.5, 8.5):
            box(m, (.42, .42, 5.5), (sx * 15.1, y, SLAB_Z + 2.75), STEEL, kind=STL)
    for y in (-7.5, -3.5, 0.5, 4.5, 8.5):
        truss_x(m, -12.4, 12.4, y, SLAB_Z + 5.30, SLAB_Z + 6.15, .14, .09, 10, STEEL, kind=STL)
    # 正面門柱＋門楣＋導軌（拿掉突兀紅錐燈，改裝低調鋼殼探照燈）
    for sx in (-1, 1):
        box(m, (3.3, 1.0, 6.7), (sx * 13.65, -10.5, SLAB_Z + 3.35), CON[2], kind=CN)
        box(m, (3.5, 1.2, .45), (sx * 13.65, -10.5, SLAB_Z + .225), mul(CON[1], .72), kind=CN)
        for k in range(5):
            box(m, (.36, 1.06, .35), (sx * 12.02, -10.5, SLAB_Z + .65 + k * .62), YELLOW if k % 2 == 0 else DARK, kind=STL)
        box(m, (.55, .45, .38), (sx * 12.4, -11.2, SLAB_Z + 7.72), STEEL, kind=STL)
        box(m, (.42, .08, .26), (sx * 12.4, -11.46, SLAB_Z + 7.72), GLASS, kind=0)
    box(m, (32.4, 1.2, 1.15), (0, -10.5, SLAB_Z + 7.28), STEEL, kind=STL)
    box(m, (31.6, .45, .45), (0, -11.33, SLAB_Z + 6.95), RUST, kind=STL)
    for x in range(-15, 16, 2):
        box(m, (.18, .55, .36), (x, -11.15, SLAB_Z + 7.35), STEEL, kind=STL)
    # 敞開的雙扇大型鋼構滑門
    for sx in (-1, 1):
        dx = sx * 12.5
        box(m, (5.4, .35, 6.5), (dx, -11.3, SLAB_Z + 3.35), DOOR, kind=STL)
        for z_b in (1.0, 2.5, 4.0, 5.5):
            box(m, (5.2, .12, .18), (dx, -11.53, SLAB_Z + z_b), STEEL, kind=STL)
        for x_b in (-2.0, -0.7, 0.7, 2.0):
            box(m, (.14, .14, 6.3), (dx + x_b, -11.52, SLAB_Z + 3.35), DOOR, kind=STL)
            tube(m, [(dx + x_b, -11.45, SLAB_Z + 6.72), (dx + x_b, -11.45, SLAB_Z + 6.98)], [.16, .16], BRASS, n=10, kind=STL)
        box(m, (5.0, .14, .28), (dx, -11.55, SLAB_Z + 1.8), YELLOW, kind=STL)
        box(m, (5.0, .14, .28), (dx, -11.55, SLAB_Z + 4.9), YELLOW, kind=STL)
        bolt_ring(m, (dx - sx * 2.1, -11.56, SLAB_Z + 3.3), (0, -1, 0), .35, .04, 6, BRASS, n=6)
    # 雙坡主屋頂＋波浪鐵皮肋條
    roof_ang = math.atan2(4.7, 16.4)
    roof_len = math.hypot(16.4, 4.7) + 1.2
    for sx in (-1, 1):
        box(m, (roof_len, 24.4, .55), (sx * 8.4, .7, SLAB_Z + 8.15), CAMO[0 if sx < 0 else 1], rot=(0, sx * roof_ang, 0), kind=STL)
        corrugated_ribs(m, sx * 8.4, .7, SLAB_Z + 8.48, 24.0, roof_len - 1.0, 26, 'x', .18, .12, CAMO, rot=(0, sx * roof_ang, 0), kind=STL)
    box(m, (2.2, 24.8, .75), (0, .7, SLAB_Z + 10.62), CAMO[2], kind=STL)
    for y in (-7.2, -1.5, 4.2, 9.2):
        box(m, (2.8, 2.2, .95), (0, y, SLAB_Z + 11.45), DOOR, kind=STL)
        louvers(m, (1.42, y, SLAB_Z + 11.45), 1.8, .68, .12, 'x', 4, DARK, STEEL, kind=STL)
        louvers(m, (-1.42, y, SLAB_Z + 11.45), 1.8, .68, .12, 'x', 4, DARK, STEEL, kind=STL)
        box(m, (3.2, 2.6, .20), (0, y, SLAB_Z + 12.02), SLATE, kind=STL)
        tube(m, [(0, y, SLAB_Z + 12.12), (0, y, SLAB_Z + 12.9)], [.04, .02], STEEL, n=8, kind=STL)
    # 屋頂後方 AI 訊號接收天線塔＋碟形接收天線＋長距鞭狀天線
    rx, ry, rz = 6.2, 8.2, SLAB_Z + 9.2
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(m, [(rx + sx * .6, ry + sy * .6, rz - .2), (rx + sx * .22, ry + sy * .22, rz + 4.4)], [.06, .045], STEEL, n=6, kind=STL)
    for k in range(3):
        zt = rz + 1.0 + k * 1.25; hw = .5 - k * .11
        box(m, (hw * 2, .06, .06), (rx, ry - hw, zt), STEEL, kind=STL)
        box(m, (hw * 2, .06, .06), (rx, ry + hw, zt), STEEL, kind=STL)
    tube(m, [(rx, ry + .2, rz + 4.6), (rx, ry - .3, rz + 4.6), (rx, ry - .85, rz + 4.6)], [.35, 1.35, 1.85], GREY, n=18, kind=STL)
    tube(m, [(rx, ry - .82, rz + 4.6), (rx, ry - .88, rz + 4.6)], [1.85, 1.92], HULL_DARK, n=18, kind=STL)
    tube(m, [(rx, ry - .85, rz + 4.6), (rx, ry - 1.9, rz + 4.6)], [.06, .06], BRASS, n=8, kind=STL)
    tube(m, [(rx - 2.2, ry, rz - .4), (rx - 2.2, ry, rz + 6.4)], [.05, .025], STEEL, n=6, kind=STL)
    # 後牆安全爬梯
    ladder(m, 14.5, 12.42, SLAB_Z, SLAB_Z + 5.9, (0, 1), STEEL, cage=True, kind=STL)
    # 後山牆、前額牆與兩側屋簷：照屋頂的斜度做到頂，頂端埋進屋面裡。原本是一階一階的方塊，和斜屋頂之間留下三角形的洞，
    # 側牆頂和屋簷之間也有一條縫，從外面直接看穿（主人 2026-12-27：「補上那些奇怪的漏洞」）
    eave = lambda x: SLAB_Z + 10.52 - abs(x) * 4.7 / 16.4      # 屋面中心線的高度
    prism(m, [(-16.2, SLAB_Z + 5.4), (16.2, SLAB_Z + 5.4), (16.2, eave(16.2)), (0, eave(0)), (-16.2, eave(16.2))], 11.425, 12.275, CON[0], kind=CN)
    prism(m, [(-10.4, eave(10.4)), (10.4, eave(10.4)), (0, eave(0))], -10.925, -10.075, CAMO[1], kind=STL)
    for sx in (-1, 1): prism(m, [(sx * 15.3, SLAB_Z + 5.4), (sx * 16.2, SLAB_Z + 5.4), (sx * 16.2, eave(16.2)), (sx * 15.3, eave(15.3))], -10.9, 11.4, CON[1], kind=CN)
    for sx in (-1, 1): box(m, (.9, .95, 5.5), (sx * 15.75, -10.45, SLAB_Z + 2.75), CON[0], kind=CN)      # 門柱與側牆之間的轉角
    louvers(m, (0, 12.32, SLAB_Z + 7.0), 6.2, 1.15, .18, 'y', 5, DARK, STEEL, kind=STL)
    louvers(m, (0, -10.98, SLAB_Z + 8.15), 8.2, .95, .14, 'y', 4, HULL_DARK, STEEL, kind=STL)
    # 機庫後牆內部：4 座 AI 訊號接收／調度伺服器機櫃＋黃銅電纜橋（讓裡面看起來就是全自動 AI 中樞！）
    for i, x in enumerate((-6.2, -3.8, 3.8, 6.2)):
        box(m, (1.9, 1.1, 3.4), (x, 10.75, SLAB_Z + 1.7), HULL_DARK, kind=STL)
        box(m, (1.65, .08, 2.8), (x, 10.16, SLAB_Z + 1.75), DOOR, kind=STL)
        louvers(m, (x, 10.12, SLAB_Z + 1.1), 1.35, .9, .08, 'y', 5, DARK, STEEL, kind=STL)
        for k in range(3):
            box(m, (.28, .08, .12), (x - .42 + k * .42, 10.11, SLAB_Z + 2.45), YELLOW if k == 1 else BRASS, kind=STL)
        tube(m, [(x, 10.75, SLAB_Z + 3.4), (x, 10.75, SLAB_Z + 5.25)], [.11, .11], BRASS, n=10, kind=STL)
    # 機庫停機坪導引標線與防撞柱（拿掉紅錐帽）
    for x in (-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0):
        box(m, (1.8, .55, .05), (x, -12.8, SLAB_Z + .025), YELLOW, kind=STL)
    for sx in (-1, 1):
        box(m, (.55, 2.8, .05), (sx * 10.6, -12.4, SLAB_Z + .025), MARK, kind=STL)
        for k in range(3):
            px = sx * (19.5 - k * 1.4)
            tube(m, [(px, -13.3, SLAB_Z), (px, -13.3, SLAB_Z + 1.05)], [.16, .16], YELLOW if k % 2 == 0 else DARK, n=10, kind=STL)
            tube(m, [(px, -13.3, SLAB_Z + 1.05), (px, -13.3, SLAB_Z + 1.12)], [.18, .12], STEEL, n=10, kind=STL)

    # --- 2. 外置柴油發電機屋 gen ---
    g = Model('flugzeughalle_gen')
    box(g, (4.8, 10.6, 3.8), (19.6, 3.0, SLAB_Z + 1.9), CON[2], kind=CN)
    box(g, (5.2, 11.0, .28), (19.6, 3.0, SLAB_Z + 3.94), SLATE, kind=STL)
    corrugated_ribs(g, 19.6, 3.0, SLAB_Z + 4.14, 10.6, 4.4, 12, 'x', .14, .09, [SLATE, STEEL], kind=STL)
    railing_seg(g, (17.1, -2.3), (17.1, 8.3), SLAB_Z + 4.08, .9, STEEL, posts=6, kind=STL)
    railing_seg(g, (22.1, -2.3), (22.1, 8.3), SLAB_Z + 4.08, .9, STEEL, posts=6, kind=STL)
    for y in (5.0, 7.1):
        tube(g, [(19.6, y, SLAB_Z + 4.08), (19.6, y, SLAB_Z + 8.3)], [.42, .34], STEEL, n=20, kind=STL)
        fin_stack(g, (19.6, y, SLAB_Z + 5.6), 'z', .52, 1.4, 8, HULL_DARK, n=18, kind=STL)
        bolt_ring(g, (19.6, y, SLAB_Z + 4.25), (0, 0, 1), .52, .05, 8, BRASS, n=6)
        tube(g, [(19.6, y, SLAB_Z + 8.48), (19.6, y, SLAB_Z + 8.72)], [.58, .22], STEEL, n=18, kind=STL)
    for y in (-0.8, 1.6, 4.0, 6.4):
        louvers(g, (22.06, y, SLAB_Z + 2.05), 1.85, 2.05, .20, 'x', 8, DARK, STEEL, kind=STL)
    ladder(g, 19.6, 8.42, SLAB_Z, SLAB_Z + 4.2, (0, 1), STEEL, cage=True, kind=STL)
    # 前側裝甲配電控制櫃
    box(g, (2.9, 1.5, 2.3), (19.6, -3.05, SLAB_Z + 1.15), HULL_DARK, kind=STL)
    box(g, (2.4, .12, 1.8), (19.6, -3.84, SLAB_Z + 1.25), DOOR, kind=STL)
    for k in range(3):
        tube(g, [(18.8 + k * .8, -3.9, SLAB_Z + 1.75), (18.8 + k * .8, -3.98, SLAB_Z + 1.75)], [.16, .16], BRASS, n=12, kind=STL)
        box(g, (.18, .08, .18), (18.8 + k * .8, -3.94, SLAB_Z + 1.25), YELLOW, kind=STL)
    g.new_body(link=True)
    for y in (0.6, 3.0, 5.4):
        flanged_pipe(g, [(17.2, y, SLAB_Z + 2.85), (15.4, y, SLAB_Z + 2.85)], .18, BRASS, STEEL, n=12)
        flanged_pipe(g, [(17.2, y, SLAB_Z + .4), (17.2, y, SLAB_Z + 2.85)], .18, STEEL, HULL_DARK, n=12)

    # --- 3. 龍門天車與自動維修機械臂 crane ---
    c = Model('flugzeughalle_crane')
    for sx in (-1, 1):
        for y in (-8.2, -1.5, 5.2):
            box(c, (.65, .65, 4.7), (sx * 12.8, y, SLAB_Z + 2.35), STEEL, kind=STL)
            box(c, (1.1, 1.1, .28), (sx * 12.8, y, SLAB_Z + .14), CON[2], kind=CN)
            bolt_ring(c, (sx * 12.8, y, SLAB_Z + .30), (0, 0, 1), .44, .05, 8, BRASS, n=6)
        truss_y(c, sx * 12.8, -9.2, 6.4, SLAB_Z + 4.65, SLAB_Z + 5.25, .14, .08, 12, YELLOW, kind=STL)
    truss_x(c, -13.0, 13.0, -4.9, SLAB_Z + 5.35, SLAB_Z + 6.05, .15, .085, 18, YELLOW, kind=STL)
    truss_x(c, -13.0, 13.0, -3.9, SLAB_Z + 5.35, SLAB_Z + 6.05, .15, .085, 18, YELLOW, kind=STL)
    box(c, (25.8, 1.1, .14), (0, -4.4, SLAB_Z + 5.35), STEEL, kind=STL)
    railing_seg(c, (-12.4, -3.85), (12.4, -3.85), SLAB_Z + 5.4, .75, STEEL, posts=14, kind=STL)
    # 主捲揚滑車＋AI 關節維修機械臂（保留一顆內嵌小紅光學鏡頭）
    box(c, (3.2, 2.5, .95), (-3.8, -4.4, SLAB_Z + 4.88), HULL_DARK, kind=STL)
    for tx in (-4.8, -2.8):
        tube(c, [(tx, -5.4, SLAB_Z + 4.88), (tx, -3.4, SLAB_Z + 4.88)], [.36, .36], BRASS, n=16, kind=STL)
        fin_stack(c, (tx, -4.4, SLAB_Z + 4.88), 'y', .42, 1.6, 8, STEEL, n=14, kind=STL)
    tube(c, [(-3.8, -4.4, SLAB_Z + 4.45), (-3.8, -4.4, SLAB_Z + 3.15)], [.34, .26], BRASS, n=16, kind=STL)
    box(c, (1.5, 1.5, .85), (-3.8, -4.4, SLAB_Z + 2.95), STEEL, kind=STL)
    for sx in (-1, 1):
        flanged_pipe(c, [(-3.8 + sx * .42, -4.4, SLAB_Z + 2.65), (-3.8 + sx * 1.45, -5.6, SLAB_Z + 1.65)], .15, BRASS, STEEL, n=12)
        tube(c, [(-3.8 + sx * 1.45, -5.6, SLAB_Z + 1.65), (-3.8 + sx * 1.65, -5.9, SLAB_Z + 1.32)], [.18, .08], HULL_DARK, n=10, kind=STL)
    tube(c, [(-3.8, -5.18, SLAB_Z + 2.95), (-3.8, -5.32, SLAB_Z + 2.95)], [.22, .18], RED, n=14, kind=3)
    wheel(c, (-3.8, -5.18, SLAB_Z + 3.50), (0, -1, 0), .32, .04, YELLOW, n=16, spokes=4)
    tube(c, [(4.6, -4.4, SLAB_Z + 5.25), (4.6, -4.4, SLAB_Z + 3.55)], [.12, .12], STEEL, n=12, kind=STL)
    box(c, (1.25, 1.0, .62), (4.6, -4.4, SLAB_Z + 3.35), YELLOW, kind=STL)
    tube(c, [(4.6, -4.4, SLAB_Z + 3.04), (4.6, -4.4, SLAB_Z + 2.50)], [.14, .06], STEEL, n=10, kind=STL)

    # --- 4. 內／外部彈藥庫＋自動填彈機＋內部待發彈藥架 ammo ---
    am = Model('flugzeughalle_ammo')
    # 西側外部裝甲彈藥庫
    box(am, (4.8, 9.6, 3.6), (-19.6, -1.6, SLAB_Z + 1.8), CON[1], kind=CN)
    box(am, (5.2, 10.0, .32), (-19.6, -1.6, SLAB_Z + 3.76), SAND[0], kind=CN, taper=.88)
    sandbag_course_wall(am, (-21.8, -6.2), (-21.8, 3.0), SLAB_Z + 3.92, 2, .32, .52, SAND)
    sandbag_course_wall(am, (-17.4, -6.2), (-17.4, 3.0), SLAB_Z + 3.92, 2, .32, .52, SAND)
    box(am, (4.88, 9.68, .28), (-19.6, -1.6, SLAB_Z + 2.95), YELLOW, kind=STL)
    box(am, (1.8, .18, 2.2), (-19.6, -6.48, SLAB_Z + 1.15), DOOR, kind=STL)
    wheel(am, (-19.6, -6.64, SLAB_Z + 1.15), (0, -1, 0), .38, .045, BRASS, n=16, spokes=4)
    for y in (-4.0, -1.6, 0.8):
        louvers(am, (-22.05, y, SLAB_Z + 1.9), 1.6, 1.3, .16, 'x', 6, DARK, STEEL, kind=STL)
    # 停機坪西前方自動填彈吊臂＋黃銅炸彈架
    am.new_body()
    box(am, (2.2, 2.2, 1.35), (-14.2, -12.1, SLAB_Z + .675), CON[2], kind=CN)
    bolt_ring(am, (-14.2, -12.1, SLAB_Z + 1.38), (0, 0, 1), .82, .06, 10, STEEL, n=6)
    tube(am, [(-14.2, -12.1, SLAB_Z + 1.35), (-14.2, -12.1, SLAB_Z + 4.2)], [.44, .32], YELLOW, n=20, kind=STL)
    flanged_pipe(am, [(-14.2, -12.1, SLAB_Z + 4.1), (-10.6, -12.1, SLAB_Z + 4.8)], .24, BRASS, STEEL, n=14)
    box(am, (1.15, .95, .60), (-10.6, -12.1, SLAB_Z + 4.45), HULL_DARK, kind=STL)
    for row in range(2):
        for i in range(6):
            bx = -17.4 + i * .58; bz = SLAB_Z + .55 + row * .56
            tube(am, [(bx, -10.5, bz), (bx, -12.2, bz), (bx, -12.6, bz)], [.20, .20, .06], BRASS, n=14, kind=STL)
    # 機庫「內部左側」待發彈藥庫架櫃＋自動裝填輸送帶與填彈機械臂（走進機庫立刻看到！）
    am.new_body()
    for y_rack in (-1.2, 3.6):
        box(am, (3.2, 3.8, 2.4), (-10.2, y_rack, SLAB_Z + 1.2), HULL_DARK, kind=STL)
        box(am, (3.35, 3.95, .20), (-10.2, y_rack, SLAB_Z + 2.5), YELLOW, kind=STL)
        # 架上兩排清楚的黃銅航空炸彈
        for row in range(2):
            for k in range(4):
                by = y_rack - 1.2 + k * .8
                bz = SLAB_Z + .7 + row * .85
                tube(am, [(-8.6, by, bz), (-7.2, by, bz), (-6.85, by, bz)], [.22, .22, .07], BRASS, n=12, kind=STL)
    # 自動裝填機底座＋伸向飛機左翼的旋轉填彈臂
    box(am, (1.8, 1.8, 1.1), (-7.2, 0.8, SLAB_Z + .55), STEEL, kind=STL)
    tube(am, [(-7.2, 0.8, SLAB_Z + 1.1), (-7.2, 0.8, SLAB_Z + 2.9)], [.34, .26], YELLOW, n=14, kind=STL)
    flanged_pipe(am, [(-7.2, 0.8, SLAB_Z + 2.75), (-4.4, 0.8, SLAB_Z + 2.6)], .18, BRASS, STEEL, n=12)
    am.new_body(link=True)
    truss_x(am, -18.5, -11.4, -5.2, SLAB_Z + 1.55, SLAB_Z + 2.05, .10, .06, 8, STEEL, kind=STL)
    truss_y(am, -14.2, -11.8, -5.6, SLAB_Z + 1.55, SLAB_Z + 2.05, .10, .06, 8, STEEL, kind=STL)
    truss_x(am, -15.2, -10.2, 1.2, SLAB_Z + 1.55, SLAB_Z + 2.05, .09, .055, 6, STEEL, kind=STL)

    # --- 5. 飛機組裝滑軌＋半成品機身＋右側內部自動加油系統 fab ---
    f = Model('flugzeughalle_fab')
    for sx in (-1, 1):
        box(f, (.55, 17.5, .24), (sx * 2.2, 1.0, SLAB_Z + .12), STEEL, kind=STL)
        for y in range(-7, 10, 2):
            box(f, (.85, .36, .14), (sx * 2.2, y, SLAB_Z + .07), HULL_DARK, kind=STL)
    for sx in (-1, 1):
        for y in (-1.0, 4.2):
            box(f, (.62, .62, 1.85), (sx * 2.2, y, SLAB_Z + 1.16), YELLOW, kind=STL)
            tube(f, [(sx * 2.2, y, SLAB_Z + 1.1), (sx * 2.2, y, SLAB_Z + 2.15)], [.18, .12], BRASS, n=12, kind=STL)
        truss_y(f, sx * 2.2, -1.6, 4.8, SLAB_Z + 1.9, SLAB_Z + 2.3, .08, .05, 8, HULL_DARK, kind=STL)
    domed_tank(f, 0, -4.4, 5.2, SLAB_Z + 2.85, 1.12, HULL_DARK, n=28, rings=5, kind=STL)
    for y in (-3.0, -1.2, 0.6, 2.4, 4.2):
        tube(f, [(0, y - .06, SLAB_Z + 2.85), (0, y + .06, SLAB_Z + 2.85)], [1.16, 1.16], STEEL, n=28, kind=STL)
        bolt_ring(f, (0, y, SLAB_Z + 2.85), (0, 1, 0), 1.17, .035, 12, BRASS, n=5)
    tube(f, [(0, -5.25, SLAB_Z + 2.85), (0, -4.55, SLAB_Z + 2.85)], [.52, .78], BRASS, n=20, kind=STL)
    for k in range(9):
        a = k / 9 * math.tau
        tube(f, [(math.cos(a) * .45, -4.95, SLAB_Z + 2.85 + math.sin(a) * .45), (math.cos(a) * .92, -4.95, SLAB_Z + 2.85 + math.sin(a) * .92)], [.14, .11], STEEL, n=10, kind=STL)
    # 機身左翼（已蒙皮＋翼肋）與右翼（組裝中露出骨架）
    box(f, (6.2, 2.1, .28), (-3.8, .4, SLAB_Z + 2.85), HULL_LIGHT, kind=STL)
    for x in (-6.4, -5.2, -4.0, -2.8, -1.6):
        box(f, (.08, 2.0, .34), (x, .4, SLAB_Z + 2.85), HULL_DARK, kind=STL)
    for y in (-0.3, 0.4, 1.1):
        tube(f, [(1.0, y, SLAB_Z + 2.85), (3.8, y, SLAB_Z + 2.85)], [.09, .07], BRASS, n=8, kind=STL)
    for x in (1.4, 2.2, 3.0, 3.7):
        box(f, (.12, 1.85, .24), (x, .4, SLAB_Z + 2.85), YELLOW, kind=STL)
    box(f, (3.4, 1.2, .22), (0, 6.2, SLAB_Z + 2.75), HULL_LIGHT, kind=STL)
    box(f, (.22, 1.4, 1.65), (0, 6.3, SLAB_Z + 3.45), HULL_DARK, kind=STL)
    # 兩側 4 座 AI 自動焊接機械臂（移除過大的紅錐，改小鋼焊頭）
    for sx in (-1, 1):
        for y in (-2.4, 2.8):
            box(f, (.5, .5, 2.8), (sx * 4.8, y, SLAB_Z + 1.4), STEEL, kind=STL)
            flanged_pipe(f, [(sx * 4.8, y, SLAB_Z + 2.65), (sx * 2.4, y + .3, SLAB_Z + 2.95)], .12, BRASS, STEEL, n=10)
            tube(f, [(sx * 2.4, y + .3, SLAB_Z + 2.95), (sx * 1.95, y + .3, SLAB_Z + 2.9)], [.11, .05], STEEL, n=8, kind=STL)
    # 機庫「內部右側」內建自動航空加油站（雙日用油槽＋泵箱＋伸向飛機的自動加油鶴管！）
    f.new_body()
    for y_t in (-0.8, 3.4):
        domed_tank(f, 10.2, y_t - 1.2, y_t + 1.2, SLAB_Z + 1.65, 1.05, TANK[0], n=24, rings=4, kind=STL)
        for dy in (-.7, .7):
            box(f, (1.8, .48, .85), (10.2, y_t + dy, SLAB_Z + .425), CON[0], kind=CN)
        tube(f, [(10.2, y_t, SLAB_Z + 1.65 - 1.05), (10.2, y_t, SLAB_Z + 1.65 + 1.08)], [1.10, 1.10], STEEL, n=24, kind=STL)
    # 自動加油泵站與高架加油管臂（伸向中央飛機右翼）
    box(f, (2.2, 2.4, 2.0), (7.6, 1.3, SLAB_Z + 1.0), HULL_DARK, kind=STL)
    wheel(f, (6.46, 1.3, SLAB_Z + 1.3), (-1, 0, 0), .28, .035, YELLOW, n=14, spokes=4)
    flanged_pipe(f, [(7.6, 1.3, SLAB_Z + 2.0), (7.6, 1.3, SLAB_Z + 3.65), (4.6, 1.3, SLAB_Z + 3.65), (4.6, 1.3, SLAB_Z + 2.75)], .14, BRASS, STEEL, n=12)
    # 地面備品油桶組（讓機庫左右更滿更寫實）
    for dx, dy in ((8.8, -5.6), (9.8, -5.6), (9.3, -6.5), (10.6, -6.3)):
        tube(f, [(dx, dy, SLAB_Z), (dx, dy, SLAB_Z + 1.05)], [.34, .34], TANK[1] if dx < 9.5 else STEEL, n=12, kind=STL)
        tube(f, [(dx, dy, SLAB_Z + .34), (dx, dy, SLAB_Z + .39)], [.36, .36], HULL_DARK, n=12, kind=STL)
        tube(f, [(dx, dy, SLAB_Z + .68), (dx, dy, SLAB_Z + .73)], [.36, .36], HULL_DARK, n=12, kind=STL)

    return [m, g, c, am, f]

def fuel():
    """AI 接管自動儲油站（約 14×12 公尺，高細節 ≥ 24,000 面）：扁平軍用沙包圍堰、無紅錐、正交法蘭管線與零穿模檢修橋。"""
    SLAB_Z = .20
    # --- 1. 混凝土防爆圍堰與地坪 hull ---
    m = Model('treibstofflager_hull')
    box(m, (13.8, 11.8, .45), (0, 0, SLAB_Z - .225), CON[1], kind=CN)
    m.links.add(m.body)
    m.new_body()
    box(m, (1.1, 10.6, .85), (-6.35, .5, SLAB_Z + .425), CON[0], kind=CN)
    box(m, (1.1, 10.6, .85), (6.35, .5, SLAB_Z + .425), CON[0], kind=CN)
    box(m, (13.8, 1.1, .85), (0, 5.35, SLAB_Z + .425), CON[0], kind=CN)
    sandbag_course_wall(m, (-6.35, -4.6), (-6.35, 5.6), SLAB_Z + .85, 5, .36, .68, SAND)
    sandbag_course_wall(m, (6.35, -4.6), (6.35, 5.6), SLAB_Z + .85, 5, .36, .68, SAND)
    sandbag_course_wall(m, (-6.0, 5.35), (6.0, 5.35), SLAB_Z + .85, 5, .36, .68, SAND)
    # 前緣警示防撞柱（拿掉紅錐，改鋼圓蓋）
    for sx in (-1, 1):
        tube(m, [(sx * 6.3, -5.25, SLAB_Z), (sx * 6.3, -5.25, SLAB_Z + 1.25)], [.24, .22], YELLOW, n=16, kind=STL)
        bolt_ring(m, (sx * 6.3, -5.25, SLAB_Z + .08), (0, 0, 1), .30, .04, 6, STEEL, n=6)
        tube(m, [(sx * 6.3, -5.25, SLAB_Z + 1.25), (sx * 6.3, -5.25, SLAB_Z + 1.38)], [.26, .18], STEEL, n=14, kind=STL)

    # --- 2. 雙座高細節壓力油槽 tank ---
    t = Model('treibstofflager_tank')
    for i, x in enumerate((-2.55, 2.55)):
        t.new_body()
        domed_tank(t, x, -1.7, 3.3, SLAB_Z + 2.48, 1.72, TANK[i], n=36, rings=6, kind=STL)
        for y in (-1.3, -0.2, 0.9, 2.0, 3.1):
            tube(t, [(x, y - .12, SLAB_Z + 2.48), (x, y + .12, SLAB_Z + 2.48)], [1.80, 1.80], RUST, n=36, kind=STL)
            bolt_ring(t, (x, y - .14, SLAB_Z + 2.48), (0, -1, 0), 1.82, .042, 18, STEEL, height=.05, n=6)
        for y in (-0.6, 2.2):
            box(t, (3.2, .76, 1.28), (x, y, SLAB_Z + .64), CON[0], kind=CN)
            box(t, (3.5, 1.05, .20), (x, y, SLAB_Z + .10), CON[2], kind=CN)
            bolt_ring(t, (x, y, SLAB_Z + .22), (0, 0, 1), .55, .04, 8, STEEL, n=6)
        # 壓力釋放閥塔（在後方 y=2.2，避開檢修橋）
        tube(t, [(x, 2.2, SLAB_Z + 4.12), (x, 2.2, SLAB_Z + 4.92)], [.42, .32], BRASS, n=20, kind=STL)
        bolt_ring(t, (x, 2.2, SLAB_Z + 4.92), (0, 0, 1), .36, .035, 10, STEEL, n=6)
        wheel(t, (x, 1.80, SLAB_Z + 4.65), (0, -1, 0), .26, .032, RED, n=16, spokes=4)
        # 正面壓力法蘭人孔蓋
        tube(t, [(x, -2.56, SLAB_Z + 2.48), (x, -2.72, SLAB_Z + 2.48)], [.52, .52], STEEL, n=20, kind=STL)
        bolt_ring(t, (x, -2.72, SLAB_Z + 2.48), (0, -1, 0), .44, .035, 12, BRASS, n=6)
        ladder(t, x + (1.92 if i == 1 else -1.92), .8, SLAB_Z, SLAB_Z + 4.35, (1 if i == 1 else -1, 0), RUST, cage=False, kind=STL)
    # 兩槽頂部檢修聯絡橋（架在 y=0.8，完全高於槽頂且不穿過閥塔）
    t.new_body(link=True)
    for x in (-2.55, 2.55):
        box(t, (.35, .8, .28), (x, .8, SLAB_Z + 4.24), STEEL, kind=STL)
    box(t, (5.5, 1.0, .14), (0, .8, SLAB_Z + 4.44), STEEL, kind=STL)
    railing_seg(t, (-2.6, .35), (2.6, .35), SLAB_Z + 4.51, .82, YELLOW, posts=8, kind=STL)
    railing_seg(t, (-2.6, 1.25), (2.6, 1.25), SLAB_Z + 4.51, .82, YELLOW, posts=8, kind=STL)

    # --- 3. AI 自動電動泵房 pump ---
    p = Model('treibstofflager_pump')
    box(p, (4.2, 2.9, 2.6), (-3.1, -3.9, SLAB_Z + 1.3), CON[2], kind=CN)
    box(p, (4.6, 3.2, .22), (-3.1, -3.9, SLAB_Z + 2.71), SLATE, kind=STL)
    corrugated_ribs(p, -3.1, -3.9, SLAB_Z + 2.86, 2.9, 4.0, 10, 'x', .14, .08, [SLATE, STEEL], kind=STL)
    # 雙組電動幫浦馬達（與上方歧管完全拉開間距，零穿模）
    for x in (-4.0, -2.2):
        tube(p, [(x, -5.35, SLAB_Z + .95), (x, -5.98, SLAB_Z + .95)], [.44, .40], HULL_DARK, n=20, kind=STL)
        fin_stack(p, (x, -5.66, SLAB_Z + .95), 'y', .50, .48, 8, STEEL, n=18, kind=STL)
        bolt_ring(p, (x, -5.99, SLAB_Z + .95), (0, -1, 0), .32, .035, 8, BRASS, n=6)
    # 黃銅壓力歧管箱移高至馬達上方（z=1.92±0.31），兩個紅色閥門轉輪用短閥桿裝在箱體正前方（完全不穿模！）
    box(p, (1.5, .42, .62), (-3.1, -5.56, SLAB_Z + 1.92), BRASS, kind=STL)
    for x in (-3.48, -2.72):
        tube(p, [(x, -5.77, SLAB_Z + 1.92), (x, -5.92, SLAB_Z + 1.92)], [.06, .06], STEEL, n=10, kind=STL)
        wheel(p, (x, -5.92, SLAB_Z + 1.92), (0, -1, 0), .22, .028, RED, n=16, spokes=4)
    louvers(p, (-5.24, -3.9, SLAB_Z + 1.4), 1.9, 1.5, .14, 'x', 7, DARK, STEEL, kind=STL)
    tube(p, [(-1.8, -3.6, SLAB_Z + 2.82), (-1.8, -3.6, SLAB_Z + 4.18)], [.24, .18], RUST, n=18, kind=STL)
    fin_stack(p, (-1.8, -3.6, SLAB_Z + 3.45), 'z', .32, .65, 6, STEEL, n=16, kind=STL)

    # --- 4. 高架自動輸油管架＋電動閥門＋鶴管 pipe ---
    pp = Model('treibstofflager_pipe')
    for sx in (-1, 1):
        box(pp, (.35, .35, 3.8), (3.1 + sx * 1.1, -4.1, SLAB_Z + 1.9), STEEL, kind=STL)
        box(pp, (.68, .68, .22), (3.1 + sx * 1.1, -4.1, SLAB_Z + .11), CON[2], kind=CN)
        bolt_ring(pp, (3.1 + sx * 1.1, -4.1, SLAB_Z + .24), (0, 0, 1), .28, .035, 6, BRASS, n=5)
    truss_x(pp, 1.85, 4.35, -4.1, SLAB_Z + 3.72, SLAB_Z + 4.22, .10, .06, 6, YELLOW, kind=STL)
    ladder(pp, 4.48, -4.1, SLAB_Z, SLAB_Z + 4.1, (1, 0), RUST, cage=False, kind=STL)
    box(pp, (1.4, 1.4, .22), (3.1, -5.55, SLAB_Z + .11), CON[2], kind=CN)
    box(pp, (1.1, 1.1, .16), (3.1, -5.55, SLAB_Z + .26), HULL_DARK, kind=STL)
    flanged_pipe(pp, [(3.1, -4.1, SLAB_Z + 4.15), (3.1, -5.55, SLAB_Z + 4.15), (3.1, -5.55, SLAB_Z + 1.95)], .17, BRASS, STEEL, n=18)
    box(pp, (.64, .64, .64), (3.1, -4.1, SLAB_Z + 3.35), HULL_DARK, kind=STL)
    wheel(pp, (3.1, -4.48, SLAB_Z + 3.35), (0, -1, 0), .28, .032, RED, n=16, spokes=4)
    wheel(pp, (3.48, -4.1, SLAB_Z + 3.35), (1, 0, 0), .26, .032, YELLOW, n=16, spokes=4)
    pp.new_body(link=True)
    flanged_pipe(pp, [(-2.55, -1.65, SLAB_Z + .78), (-2.55, -2.55, SLAB_Z + .78)], .16, RUST, STEEL, n=16)
    flanged_pipe(pp, [(2.55, -1.65, SLAB_Z + .78), (2.55, -3.55, SLAB_Z + .78), (2.55, -4.1, SLAB_Z + .78)], .16, RUST, STEEL, n=16)
    flanged_pipe(pp, [(2.55, -4.1, SLAB_Z + .78), (2.55, -4.1, SLAB_Z + 3.35), (3.1, -4.1, SLAB_Z + 3.35)], .15, RUST, STEEL, n=16)
    flanged_pipe(pp, [(-1.0, -4.1, SLAB_Z + 1.45), (2.55, -4.1, SLAB_Z + 1.45)], .15, BRASS, STEEL, n=16)
    box(pp, (.34, .34, 1.32), (0.75, -4.1, SLAB_Z + .66), CON[0], kind=CN)
    bolt_ring(pp, (0.75, -4.1, SLAB_Z + 1.34), (0, 0, 1), .16, .03, 6, STEEL, n=5)

    return [m, t, p, pp]




def hq():
    """指揮所：徵用的石造莊園主屋，兩層樓、四坡屋頂、兩根煙囪；正門堆了沙包，屋後接一間混凝土通訊室。天線（ant）是屋後的格子塔與屋頂的鞭狀天線。"""
    m = Model('gefechtsstand_hull'); rnd = random.Random(5); W, D, H = 11.6, 8.0, 5.6
    box(m, (W, D, H + .4), (0, -1.6, H / 2 - .2), STONE[0], kind=WD); box(m, (W + .2, D + .2, .5), (0, -1.6, .15), mul(STONE[1], .82), kind=WD)
    box(m, (W + .9, D + .9, 2.4), (0, -1.6, H + 1.2), SLATE, kind=WD, taper=.38)                    # 四坡屋頂
    box(m, (W + 1.0, D + 1.0, .2), (0, -1.6, H + .05), mul(STONE[2], .85), kind=WD)                 # 簷口
    for cx in (-3.6, 3.6): box(m, (.8, .8, 1.9), (cx, -1.6, H + 2.2), STONE[1], kind=WD)
    for f in range(2):
        for k in range(5):
            x = -4.4 + k * 2.2
            if f == 0 and k == 2: continue
            box(m, (.9, .08, 1.4), (x, -1.6 - D / 2 - .02, 1.7 + f * 2.7), GLASS, kind=0); box(m, (.9, .08, 1.4), (x, -1.6 + D / 2 + .02, 1.7 + f * 2.7), GLASS, kind=0)
    box(m, (1.4, .1, 2.3), (0, -1.6 - D / 2 - .03, 1.15), WOOD, kind=WD); box(m, (3.0, 1.2, .35), (0, -1.6 - D / 2 - .6, .1), STONE[2], kind=WD)   # 正門與台階
    for sx in (-1, 1): box(m, (1.3, .8, 1.2), (sx * 1.6, -1.6 - D / 2 - 1.0, .55), rgb(0xbba87a), kind=CN, taper=.85)   # 門口的沙包
    box(m, (2.0, .3, 2.2), (0, -1.6 - D / 2 - .1, H + .9), STONE[2], kind=WD)                       # 正面的老虎窗
    m.new_body()
    box(m, (8.0, 3.4, 3.0), (0, 4.25, 1.4), CON[0], kind=CN); box(m, (8.3, 3.6, .25), (0, 4.3, 3.0), CON[2], kind=CN)   # 屋後的通訊室（貼著主屋的後牆）
    box(m, (.08, 1.0, .5), (4.02, 4.25, 2.0), DARK, kind=0); box(m, (.08, 1.0, .5), (-4.02, 4.25, 2.0), DARK, kind=0)
    a = Model('gefechtsstand_ant')
    bx, by = 4.6, 3.6                                                                             # 格子天線塔（屋後右側）
    for sx in (-1, 1):
        for sy in (-1, 1): rod(a, (bx + sx * .55, by + sy * .55, 3.1), (bx + sx * .12, by + sy * .12, 11.6), .06, STEEL, kind=STL, n=4)
    for k in range(5):
        z = 4.2 + k * 1.6; w_ = .5 - k * .085
        box(a, (w_ * 2, .05, .05), (bx, by - w_, z), STEEL, kind=STL); box(a, (w_ * 2, .05, .05), (bx, by + w_, z), STEEL, kind=STL); box(a, (.05, w_ * 2, .05), (bx - w_, by, z), STEEL, kind=STL); box(a, (.05, w_ * 2, .05), (bx + w_, by, z), STEEL, kind=STL)
    box(a, (1.8, .06, .06), (bx, by, 11.2), RUST, kind=STL); box(a, (.06, 1.8, .06), (bx, by, 10.6), RUST, kind=STL)
    box(a, (.16, .16, .16), (bx, by, 11.75), RED, kind=3)                                           # 塔頂警示燈
    for x, y in ((-4.4, 3.0), (-2.6, 5.0)): rod(a, (x, y, 3.1), (x + .1, y, 8.2), .04, STEEL, kind=STL, n=4)   # 鞭狀天線
    rod(a, (-5.2, -1.6, 7.9), (5.2, -1.6, 7.9), .03, RUST, kind=STL, n=3)                           # 屋脊上的橫拉天線
    for cx in (-5.2, 5.2): rod(a, (cx, -1.6, 6.6), (cx, -1.6, 7.9), .04, STEEL, kind=STL, n=4)
    return m, a

def radar():
    """雷達站：八角形混凝土基座、鋼筒轉台、旁邊一間操作室；天線（ant）是一面大碟形天線，掛在轉台頂上會轉。碟面朝 Blender 的 -y（Godot 的 +z）。"""
    m = Model('radarstation_hull')
    tube(m, [(0, 0, -.2), (0, 0, 2.2)], [1.25, 1.15], CON[0], n=8, kind=CN); tube(m, [(0, 0, 2.2), (0, 0, 2.5)], [1.3, 1.3], CON[2], n=8, kind=CN)
    tube(m, [(0, 0, 2.5), (0, 0, 5.2), (0, 0, 6.1)], [.62, .55, .8], GREY, n=8, kind=STL)           # 鋼筒與頂上的轉盤
    box(m, (2.2, 2.2, 2.3), (2.6, 0, 1.15), CON[1], kind=CN); box(m, (2.4, 2.4, .2), (2.6, 0, 2.4), CON[2], kind=CN)   # 操作室
    box(m, (.08, .8, 1.7), (3.72, 0, .85), rgb(0x3f4a44), kind=STL); box(m, (.9, .08, .5), (2.6, -1.12, 1.6), DARK, kind=0)
    rod(m, (1.5, 0, 2.3), (.5, 0, 3.4), .08, RUST, kind=STL, n=4)                                   # 往轉台的電纜管
    for k in range(6): box(m, (.5, .06, .06), (0, -.7, 2.9 + k * .45), STEEL, kind=STL)             # 檢修梯
    a = Model('radarstation_ant')
    tube(a, [(0, .55, 0), (0, .25, 0), (0, -.15, 0), (0, -.6, 0)], [.35, 1.3, 2.0, 2.35], GREY, n=14, kind=STL)   # 碟面（從背面的轂往前張開）
    tube(a, [(0, -.6, 0), (0, -.66, 0)], [2.35, 2.42], rgb(0x46545c), n=14, kind=STL)                # 碟緣
    tube(a, [(0, -.52, 0), (0, -.56, 0)], [1.9, 1.9], rgb(0x7f9096), n=14, kind=STL)                 # 碟面內側的淺色反射面
    for k in range(3):
        an = k * 2.094 + .5; rod(a, (math.cos(an) * 1.7, -.6, math.sin(an) * 1.7), (0, -1.9, 0), .04, STEEL, kind=STL, n=3)
    box(a, (.3, .3, .3), (0, -1.95, 0), RED, kind=3)                                                # 饋源
    box(a, (.5, .9, .5), (0, .9, 0), rgb(0x46545c), kind=STL)                                       # 背面的配重
    return m, a

h1, a1 = hq(); h2, a2 = radar()
export(hangar() + fuel() + [h1, a1, h2, a2], 'buildings')
