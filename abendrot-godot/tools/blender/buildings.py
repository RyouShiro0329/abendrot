# 任務目標建築的新模型（主人 2026-12-22：把舊版的任務目標建築物翻新）：機庫、油庫、指揮所、雷達站。
# 這四座是「單位」（有零件、耐久，打得壞），不是場景物件：這裡只做外形，由 tools/import_buildings.gd 換掉 assets/units/ 裡原本的網格，
# 零件、耐久、名稱等資料不動。每座的零件：機庫與油庫只有 hull；指揮所與雷達站有 hull 與 ant（天線，可以單獨打掉）。
# 用法：blender --background --python abendrot-godot/tools/blender/buildings.py
#       godot --headless --path abendrot-godot -s tools/import_buildings.gd
# 方向：單位的正面是 Godot 的 +z，也就是 Blender 的 -y（機庫的大門、指揮所的正門朝這邊）。原點在地面中心。尺寸照舊模型的佔地，碰撞與擺放才不用改。
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from kit import *

# 對齊 shaders/unit.gdshader 的正確材質：
#   0 = 平滑烤漆/膠料  1 = 裝甲板（雨痕、鏽斑、板縫、鉚釘）  2 = 砲鋼（橫紋，只給小管件）
#   3 = 發光件        4 = 格柵/百葉                          5 = 木板/石材
#   6 = 帆布波紋      7 = 混凝土/抹灰（雨痕、細噪點、微鏽，emp_c677/h669 同款！）
CON = [rgb(c) for c in (0x989282, 0x8a8474, 0xa49e8e)]; STONE = [rgb(c) for c in (0xb2a892, 0xa49a84, 0xbcb29c)]
SLATE = rgb(0x4b5056); DARK = rgb(0x26241f); STEEL = rgb(0x484a4c); RUST = rgb(0x6b4733); WOOD = rgb(0x6b5540)
CAMO = [rgb(c) for c in (0x5d6452, 0x4f5646, 0x676d5b)]; TANK = [rgb(c) for c in (0x677980, 0x5b6c73)]; SAND = [rgb(c) for c in (0xb8a67d, 0xa6946b)]
GREY = rgb(0x677980); GLASS = rgb(0x2d353a); RED = rgb(0xe7604a); BRASS = rgb(0xb89642)
STL, ARM, GLOW, GRL, WD, CN, CV = 0, 1, 3, 4, 5, 7, 1

def _cyl(m, p0, p1, r0, r1, col, n=18, kind=ARM, smooth=False, vary=.03):
    """閉合圓柱體：側面與端蓋獨立頂點（無星狀風車陰影），零破口。"""
    p0 = V(p0); p1 = V(p1); ax = (p1 - p0).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))); u.normalize(); w = ax.cross(u)
    vs = []; fs = []; cols = []
    for k, (p, r) in enumerate(((p0, r0), (p1, r1))):
        for i in range(n):
            t = i / n * math.tau
            vs.append(p + (u * math.cos(t) + w * math.sin(t)) * r)
            cols.append(mul(col, 1.0 - vary * .5 + vary * ((i + k) % 2)))
    for i in range(n):
        a = i; b = (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
    for end_p, end_r, flip in ((p0, r0, True), (p1, r1, False)):
        base = len(vs)
        vs.append(end_p); cols.append(mul(col, .96 if flip else 1.03))
        for i in range(n):
            t = i / n * math.tau
            vs.append(end_p + (u * math.cos(t) + w * math.sin(t)) * end_r)
            cols.append(mul(col, .95 if flip else 1.02))
        for i in range(n):
            a = base + 1 + i; b = base + 1 + (i + 1) % n
            fs.append([base, b, a] if flip else [base, a, b])
    m.add(vs, fs, cols, kind, smooth=smooth)

def _barrel_smooth(m, p0, p1, r0, r1, col, n=24, kind=ARM):
    """高精度平滑圓筒主體（側面 smooth=True，兩端以橢圓封頭多環收口至中心點，零稜角、零破口）。"""
    p0 = V(p0); p1 = V(p1); ax = (p1 - p0).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))); u.normalize(); w = ax.cross(u)
    rings = [
        (p0, r0 * 0.68),
        (p0 + ax * 0.14, r0 * 0.92),
        (p0 + ax * 0.30, r0),
        (p1 - ax * 0.30, r1),
        (p1 - ax * 0.14, r1 * 0.92),
        (p1, r1 * 0.68),
    ]
    vs = []; fs = []; cols = []
    for k, (p, r) in enumerate(rings):
        shade = 0.92 if k in (0, 5) else (0.97 if k in (1, 4) else 1.0)
        for i in range(n):
            t = i / n * math.tau
            vs.append(p + (u * math.cos(t) + w * math.sin(t)) * r)
            cols.append(mul(col, shade))
    for k in range(len(rings) - 1):
        for i in range(n):
            a = k * n + i; b = k * n + (i + 1) % n
            fs += [[a, b, b + n], [a, b + n, a + n]]
    c0 = len(vs); vs.append(p0); cols.append(mul(col, 0.90))
    c1 = len(vs); vs.append(p1); cols.append(mul(col, 0.90))
    last = (len(rings) - 1) * n
    for i in range(n):
        b = (i + 1) % n
        fs.append([c0, b, i])
        fs.append([c1, last + i, last + b])
    m.add(vs, fs, cols, kind, smooth=True)

def _cap_ring(m, p0, p1, r0, r1, col, n=24, kind=ARM):
    """閉合斜面收邊環／法蘭鋼箍。"""
    _cyl(m, p0, p1, r0, r1, col, n=n, kind=kind, smooth=False, vary=.02)

def _ai_mast(m, cx, cy, z0, h=1.1, dir_y=-1):
    """招牌 AI 接管光學感測柱（與 emp_c677 / emp_h669 / mob_gs 同一套造型：法蘭底座＋圓柱立桿＋遮雨罩＋紅眼）。"""
    _cyl(m, (cx, cy, z0), (cx, cy, z0 + .12), .22, .18, STEEL, n=12, kind=ARM)
    _cyl(m, (cx, cy, z0 + .10), (cx, cy, z0 + h), .09, .08, STEEL, n=10, kind=STL)
    _cyl(m, (cx, cy, z0 + h), (cx, cy, z0 + h + .28), .19, .18, STEEL, n=12, kind=ARM)
    box(m, (.42, .48, .08), (cx, cy + dir_y * .06, z0 + h + .31), STEEL, kind=ARM)
    _cyl(m, (cx, cy + dir_y * .14, z0 + h + .14), (cx, cy + dir_y * .22, z0 + h + .14), .10, .10, BRASS, n=10, kind=STL)
    _cyl(m, (cx, cy + dir_y * .20, z0 + h + .14), (cx, cy + dir_y * .25, z0 + h + .14), .07, .07, RED, n=10, kind=GLOW)

def _relay_mast(m, cx, cy, z0, h=1.6):
    """招牌無線電中繼天線（與 emp_c677 / emp_h669 / mob_gs 同一套造型：法蘭底座＋細柱＋頂部圓盤＋紅邊警告燈）。"""
    _cyl(m, (cx, cy, z0), (cx, cy, z0 + .12), .20, .15, STEEL, n=10, kind=ARM)
    _cyl(m, (cx, cy, z0 + .10), (cx, cy, z0 + h), .075, .055, STEEL, n=8, kind=STL)
    _cyl(m, (cx, cy, z0 + h), (cx, cy, z0 + h + .10), .24, .18, STEEL, n=12, kind=ARM)
    _cyl(m, (cx, cy, z0 + h + .08), (cx, cy, z0 + h + .16), .16, .10, RED, n=12, kind=GLOW)

def _framed_louver(m, cx, y, cz, w, h, face_dir, frame_col, slat_col):
    """帶鉚釘裝甲框與格柵百葉的通風窗（使用 GRL=4 著色器，銳利無黑洞）。"""
    fd = face_dir
    box(m, (w + .18, .18, h + .16), (cx, y + fd * .04, cz), frame_col, kind=ARM)
    box(m, (w - .14, .12, h - .14), (cx, y + fd * .09, cz), slat_col, kind=GRL)
    for sx in (-1, 1):
        box(m, (.12, .22, h + .16), (cx + sx * (w / 2 + .02), y + fd * .09, cz), frame_col, kind=ARM)
    box(m, (.08, .22, h), (cx, y + fd * .11, cz), frame_col, kind=ARM)
    box(m, (w + .22, .24, .12), (cx, y + fd * .10, cz + h / 2 + .04), frame_col, kind=ARM)
    box(m, (w + .22, .24, .12), (cx, y + fd * .10, cz - h / 2 - .04), frame_col, kind=ARM)

def hangar():
    """拱頂機庫（對齊 emp_c677 / mob_gs 品質）：使用真實風化混凝土 (kind=7) 與鉚釘裝甲板 (kind=1) 著色器；真正 9.2m 內凹空間、外露鋼肋、雙道牽引軌道與排水格柵、黃色天車＋液壓雙軸機械維修臂、招牌 AI 遮雨紅眼吊艙、三座格柵控制機櫃與黃銅線管、右牆自動加油基座；後方無漏洞混凝土山牆＋鋼框百葉窗＋防雨門簷＋招牌 AI 感測柱與中繼天線。"""
    m = Model('flugzeughalle_hull'); W, L, EAVE, RISE, n = 18.0, 21.0, 2.2, 5.6, 20
    YEL = rgb(0xc4a242); LITE = rgb(0xf6d87e); DOOR = rgb(0x555e53)
    IN_WALL = rgb(0x7c796e); BAY_FLOOR = rgb(0x888376); BAY_D = 9.2
    y_front = -L / 2          # -10.5
    y_mid = y_front + BAY_D   # -1.3
    y_back = L / 2            # +10.5
    door_w = 11.2; door_h = 4.65; thk = 0.65

    # === 1. 混凝土機坪（kind=7 真實風化水泥）、黃線、排水格柵與牽引軌道 ===
    box(m, (W + 1.4, L + 1.4, .44), (0, 0, -.04), CON[1], kind=CN)
    box(m, (W + 1.6, .34, .18), (0, y_front - .55, .19), CON[0], kind=CN)
    box(m, (W - 1.2, BAY_D + .6, .08), (0, y_front + BAY_D / 2, .19), BAY_FLOOR, kind=CN)
    for sx in (-1, 1):
        box(m, (.22, 8.6, .05), (sx * 5.2, y_front + 4.0, .22), YEL, kind=STL)
        box(m, (.18, 8.8, .06), (sx * 2.1, y_front + 4.0, .22), STEEL, kind=STL)
    box(m, (door_w - .2, .48, .05), (0, y_front + .18, .22), STEEL, kind=GRL)
    for i in range(9):
        bx = -4.8 + i * 1.2
        box(m, (.66, .20, .05), (bx, y_front - .20, .22), YEL if i % 2 == 0 else DARK, kind=STL)
    m.links.add(m.body); m.new_body()

    # === 2. 後半段實體拱頂外殼（y_mid ~ y_back，裝甲板 kind=1） ===
    vs = []; cols = []; fs = []
    for ky, y in enumerate((y_mid, y_back)):
        for k in range(n + 1):
            a = math.pi * k / n
            vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(CAMO[0] if k % 2 == 0 else CAMO[1])
    for k in range(n):
        fs += [[k, n + 1 + k, k + 1], [k + 1, n + 1 + k, n + 2 + k]]
    c0, c1 = 2 * n + 2, 2 * n + 3
    vs.append(V((0, y_mid, EAVE))); cols.append(IN_WALL)
    vs.append(V((0, y_back, EAVE))); cols.append(CON[0])
    fs += [[0, c0, c1], [0, c1, n + 1], [c0, n, 2 * n + 1], [c0, 2 * n + 1, c1]]
    for ky, y in enumerate((y_mid, y_back)):
        base = len(vs)
        vs.append(V((0, y, EAVE))); cols.append(IN_WALL if ky == 0 else CON[0])
        for k in range(n + 1):
            a = math.pi * k / n
            vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(IN_WALL if ky == 0 else CON[0])
        for k in range(n):
            fs.append([base, base + 1 + k, base + 2 + k] if ky == 0 else [base, base + 2 + k, base + 1 + k])
    m.add(vs, fs, cols, ARM, smooth=False)
    box(m, (W - .08, y_back - y_mid, EAVE + .24), (0, (y_mid + y_back) / 2, EAVE / 2 + .06), CON[0], kind=CN)
    box(m, (13.0, .35, EAVE + 2.6), (0, y_mid - .18, (EAVE + 2.6) / 2 + .18), IN_WALL, kind=CN)
    box(m, (3.2, .22, 3.0), (0, y_mid - .38, 1.70), DOOR, kind=ARM)
    box(m, (3.4, .28, .22), (0, y_mid - .40, 3.25), STEEL, kind=ARM)
    box(m, (.08, .26, 2.9), (0, y_mid - .42, 1.70), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.42, .20, .20), (sx * 1.9, y_mid - .40, 2.55), YEL, kind=STL)
        box(m, (.22, .18, .18), (sx * 1.9, y_mid - .42, 2.82), LITE, kind=GLOW)

    # === 3. 前半段空心厚拱頂殼（y_front ~ y_mid，真正鏤空出 9.2m 內部空間） ===
    hvs = []; hcols = []; hfs = []
    def _ring(y):
        b = len(hvs)
        for k in range(n + 1):
            a = math.pi * k / n
            hvs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            hcols.append(CAMO[0] if k % 2 == 0 else CAMO[1])
        for k in range(n + 1):
            a = math.pi * k / n
            hvs.append(V((math.cos(a) * (W / 2 - thk), y, EAVE + math.sin(a) * (RISE - thk))))
            hcols.append(IN_WALL)
        return b
    r0 = _ring(y_front); r1 = _ring(y_mid); off = n + 1
    for k in range(n):
        hfs += [[r0 + k, r1 + k, r0 + k + 1], [r0 + k + 1, r1 + k, r1 + k + 1]]
        hfs += [[r0 + off + k, r0 + off + k + 1, r1 + off + k], [r0 + off + k + 1, r1 + off + k + 1, r1 + off + k]]
        hfs += [[r0 + k, r0 + k + 1, r0 + off + k], [r0 + k + 1, r0 + off + k + 1, r0 + off + k]]
        hfs += [[r1 + k, r1 + off + k, r1 + k + 1], [r1 + k + 1, r1 + off + k, r1 + off + k + 1]]
    hfs += [[r0, r0 + off, r1], [r1, r0 + off, r1 + off]]
    hfs += [[r0 + n, r1 + n, r0 + off + n], [r1 + n, r1 + off + n, r0 + off + n]]
    m.add(hvs, hfs, hcols, ARM, smooth=False)

    for sx in (-1, 1):
        box(m, (.65, L, EAVE + .25), (sx * (W / 2 - .32), 0, EAVE / 2 + .06), CON[0], kind=CN)
        box(m, (.76, L + .1, .16), (sx * (W / 2 - .28), 0, EAVE + .22), CON[2], kind=CN)
        for ry in (-9.0, -4.5, 0.0, 4.5, 9.0):
            box(m, (.44, .64, EAVE + .38), (sx * (W / 2 + .18), ry, EAVE / 2 + .06), CON[2], kind=CN)
            box(m, (.52, .72, .14), (sx * (W / 2 + .18), ry, EAVE + .28), STEEL, kind=ARM)
    for ry in (-9.0, -4.5, 0.0, 4.5, 9.0):
        pts = [(math.cos(math.pi * k / 14) * (W / 2 + .10), ry, EAVE + math.sin(math.pi * k / 14) * (RISE + .12)) for k in range(15)]
        for k in range(14):
            rod(m, pts[k], pts[k + 1], .13, STEEL, kind=STL, n=6)
    for ry in (-7.2, -4.2):
        pts = [(math.cos(math.pi * k / 12) * (W / 2 - thk - .12), ry, EAVE + math.sin(math.pi * k / 12) * (RISE - thk - .12)) for k in range(13)]
        for k in range(12):
            rod(m, pts[k], pts[k + 1], .14, STEEL, kind=STL, n=6)

    box(m, (1.85, L - 3.0, .48), (0, 0, EAVE + RISE + .14), STEEL, kind=ARM)
    for y in (-6.5, 0.0, 6.5):
        box(m, (1.42, 1.92, .84), (0, y, EAVE + RISE + .44), DOOR, kind=ARM)
        box(m, (1.48, 1.45, .44), (0, y, EAVE + RISE + .48), STEEL, kind=GRL)
        box(m, (1.72, 2.16, .16), (0, y, EAVE + RISE + .92), STEEL, kind=ARM)

    # === 4. 正面門牆（混凝土翼牆 + 鉚釘額牆 + 淺灰綠裝甲推拉門） ===
    pier_w = (W - door_w) / 2
    for sx in (-1, 1):
        box(m, (pier_w, .60, door_h + .30), (sx * (door_w / 2 + pier_w / 2), y_front + .24, (door_h + .30) / 2 + .06), CON[1], kind=CN)
        box(m, (.28, .66, door_h + .10), (sx * (door_w / 2 + .06), y_front + .22, door_h / 2 + .12), STEEL, kind=ARM)
    fvs = []; fcols = []; ffs = []
    z_top = door_h + .22
    top_pts = []
    for k in range(n + 1):
        a = math.pi * k / n
        px = math.cos(a) * (W / 2 - .08)
        pz = EAVE + math.sin(a) * (RISE - .08)
        if pz >= z_top:
            top_pts.append((px, pz))
    x_l = top_pts[-1][0]; x_r = top_pts[0][0]
    bot_pts = [(x_r - (x_r - x_l) * i / (len(top_pts) - 1), z_top) for i in range(len(top_pts))]
    nt = len(top_pts)
    for ky, yy in enumerate((y_front, y_front + .55)):
        for i in range(nt):
            fvs.append(V((top_pts[i][0], yy, top_pts[i][1]))); fcols.append(CON[0])
        for i in range(nt):
            fvs.append(V((bot_pts[i][0], yy, bot_pts[i][1]))); fcols.append(CON[0])
    s = 2 * nt
    for i in range(nt - 1):
        ffs += [[i, i + 1, nt + i], [i + 1, nt + i + 1, nt + i]]
        ffs += [[s + i, s + nt + i, s + i + 1], [s + i + 1, s + nt + i, s + nt + i + 1]]
        ffs += [[i, s + i, i + 1], [i + 1, s + i, s + i + 1]]
        ffs += [[nt + i, nt + i + 1, s + nt + i], [nt + i + 1, s + nt + i + 1, s + nt + i]]
    ffs += [[0, nt, s], [s, nt, s + nt]]
    ffs += [[nt - 1, s + nt - 1, 2 * nt - 1], [2 * nt - 1, s + nt - 1, s + 2 * nt - 1]]
    m.add(fvs, ffs, fcols, CN, smooth=False)
    _framed_louver(m, 0, y_front - .02, 6.08, 3.6, 1.05, -1, STEEL, DOOR)
    box(m, (W - 1.2, .56, .44), (0, y_front - .22, door_h + .22), STEEL, kind=ARM)
    box(m, (W - 1.0, .28, .12), (0, y_front - .40, door_h + .02), YEL, kind=STL)
    for sx in (-1, 1):
        px = sx * 5.85
        box(m, (3.4, .28, door_h - .10), (px, y_front - .26, door_h / 2 + .14), DOOR, kind=ARM)
        box(m, (3.4, .32, .36), (px, y_front - .28, .44), YEL, kind=STL)
        for bx in (-1.2, 0.0, 1.2):
            box(m, (.12, .36, door_h - .18), (px + bx, y_front - .28, door_h / 2 + .14), STEEL, kind=STL)
        for bz in (1.4, 2.75, 4.05):
            box(m, (3.35, .36, .12), (px, y_front - .28, bz), STEEL, kind=STL)
        box(m, (.42, .44, .24), (sx * 4.3, y_front - .38, door_h + .40), RUST, kind=ARM)
        box(m, (.68, .28, .20), (sx * 2.8, y_front - .36, door_h + .48), LITE, kind=GLOW)

    # === 5. 機庫內部自動化 AI 接管與維修系統 ===
    m.new_body(link=True)
    for sx in (-1, 1):
        box(m, (.28, .32, 4.05), (sx * 5.25, y_front + 2.8, 2.22), STEEL, kind=ARM)
        box(m, (.26, 7.6, .28), (sx * 5.25, y_front + 4.9, 4.20), STEEL, kind=ARM)
        rod(m, (sx * 5.25, y_front + 2.8, 3.15), (sx * 4.45, y_front + 2.8, 4.08), .07, STEEL, kind=STL, n=6)
    box(m, (10.9, .48, .44), (0, y_front + 2.8, 4.25), YEL, kind=ARM)
    box(m, (1.25, .86, .38), (1.35, y_front + 2.8, 3.90), STEEL, kind=ARM)
    _cyl(m, (1.35, y_front + 2.8, 3.72), (1.35, y_front + 2.8, 3.22), .22, .22, RUST, n=12, kind=ARM)
    rod(m, (1.35, y_front + 2.8, 3.22), (.55, y_front + 2.15, 2.45), .12, YEL, kind=STL, n=8)
    rod(m, (1.58, y_front + 2.8, 3.45), (.85, y_front + 2.35, 2.75), .055, BRASS, kind=STL, n=8)
    rod(m, (.55, y_front + 2.15, 2.45), (-.15, y_front + 1.85, 2.10), .095, STEEL, kind=STL, n=8)
    _cyl(m, (.55, y_front + 2.00, 2.45), (.55, y_front + 2.30, 2.45), .16, .16, STEEL, n=10, kind=ARM)
    box(m, (.38, .38, .28), (-.15, y_front + 1.85, 2.05), RUST, kind=ARM)
    box(m, (.32, .32, .68), (0, y_front + 1.35, 4.55), STEEL, kind=ARM)
    _cyl(m, (0, y_front + 1.35, 3.94), (0, y_front + 1.35, 4.24), .40, .36, STEEL, n=14, kind=ARM, smooth=True)
    box(m, (.76, .66, .10), (0, y_front + 1.24, 4.28), STEEL, kind=ARM)
    _cyl(m, (0, y_front + .98, 4.08), (0, y_front + .84, 4.08), .19, .17, BRASS, n=12, kind=STL)
    _cyl(m, (0, y_front + .84, 4.08), (0, y_front + .78, 4.08), .13, .13, RED, n=12, kind=GLOW)
    for sy in (y_front + 2.2, y_front + 5.6):
        box(m, (5.4, .34, .14), (0, sy, 4.62), LITE, kind=GLOW)
    for iy in (y_front + 3.6, y_front + 5.1, y_front + 6.6):
        box(m, (.96, 1.26, 2.45), (-4.45, iy, 1.42), STEEL, kind=ARM)
        box(m, (.10, .98, .92), (-3.95, iy, 1.05), DOOR, kind=GRL)
        box(m, (.12, .92, .48), (-3.95, iy, 2.02), DARK, kind=0)
        box(m, (.14, .22, .14), (-3.92, iy - .22, 2.38), RED, kind=GLOW)
        box(m, (.14, .22, .14), (-3.92, iy + .22, 2.38), LITE, kind=GLOW)
    rod(m, (-4.2, y_front + 3.6, 2.68), (-4.2, y_front + 1.35, 4.22), .09, BRASS, kind=STL, n=8)
    rod(m, (-4.2, y_front + 1.35, 4.22), (-.32, y_front + 1.35, 4.22), .08, BRASS, kind=STL, n=8)
    box(m, (1.15, 2.4, 1.35), (4.25, y_front + 4.4, .88), YEL, kind=ARM)
    box(m, (.98, 2.12, .94), (4.25, y_front + 4.4, 1.98), DOOR, kind=ARM)
    box(m, (.10, 1.4, .56), (3.74, y_front + 4.4, 1.98), STEEL, kind=GRL)
    rod(m, (4.0, y_front + 3.6, 2.15), (3.1, y_front + 2.7, 2.40), .09, BRASS, kind=STL, n=8)
    rod(m, (4.8, y_front + 4.4, 1.85), (W / 2 - .35, y_front + 4.4, 1.85), .10, BRASS, kind=STL, n=8)

    # === 6. 後方山牆（無漏洞混凝土山牆、對齊扶壁、鋼框百葉窗、招牌 AI 雙天線） ===
    box(m, (W - .2, .22, .26), (0, y_back + .08, EAVE + .08), STEEL, kind=ARM)
    for sx in (-1, 1):
        box(m, (.62, .48, 4.85), (sx * 3.8, y_back + .24, 2.52), CON[2], kind=CN)
        box(m, (.72, .56, .18), (sx * 3.8, y_back + .25, 4.98), STEEL, kind=ARM)
        _framed_louver(m, sx * 6.05, y_back + .01, 3.45, 2.15, 1.05, +1, STEEL, DOOR)
    box(m, (2.35, .18, 2.45), (0, y_back + .08, 1.38), DOOR, kind=ARM)
    box(m, (2.58, .22, .16), (0, y_back + .10, 2.66), STEEL, kind=ARM)
    box(m, (2.82, .76, .16), (0, y_back + .36, 2.80), SLATE, kind=ARM)
    box(m, (.08, .22, 2.38), (0, y_back + .14, 1.38), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.22, .18, .20), (sx * 1.45, y_back + .12, 2.30), LITE, kind=GLOW)
    _framed_louver(m, 0, y_back + .01, 4.45, 2.4, .95, +1, STEEL, DOOR)
    _ai_mast(m, 0, y_back - .85, EAVE + RISE + .05, h=1.0, dir_y=+1)
    _relay_mast(m, -2.0, y_back - .85, EAVE + RISE + .05, h=2.4)
    rod(m, (1.8, y_back - .85, EAVE + RISE - .08), (1.8, y_back - .85, EAVE + RISE + 2.6), .05, BRASS, kind=STL, n=6)

    # === 7. 側面獨立動力工作間（混凝土牆 + 裝甲屋頂 + 散熱格柵 + 鋼框工業窗） ===
    m.new_body()
    wx = W / 2 + 2.25
    box(m, (3.6, 9.4, 3.25), (wx, 2.8, 1.68), CON[2], kind=CN)
    box(m, (3.95, 9.75, .24), (wx, 2.8, 3.40), SLATE, kind=ARM)
    box(m, (4.08, 9.88, .14), (wx, 2.8, 3.55), STEEL, kind=ARM)
    for y in (0.1, 2.8, 5.5):
        box(m, (.14, 1.34, 1.14), (wx + 1.82, y, 2.0), STEEL, kind=ARM)
        box(m, (.10, 1.12, .92), (wx + 1.85, y, 2.0), rgb(0x3b4449), kind=0)
        box(m, (.14, 1.16, .07), (wx + 1.86, y, 2.0), STEEL, kind=STL)
        box(m, (.14, .07, .96), (wx + 1.86, y, 2.0), STEEL, kind=STL)
        box(m, (.22, 1.50, .14), (wx + 1.86, y, 1.40), CON[0], kind=CN)
    box(m, (.16, 1.8, 1.25), (wx + 1.82, 7.0, 1.95), STEEL, kind=GRL)
    box(m, (1.15, .14, 2.18), (wx, -1.94, 1.18), DOOR, kind=ARM)
    box(m, (1.38, .54, .14), (wx, -2.14, 2.34), STEEL, kind=ARM)
    _cyl(m, (wx + .65, 6.2, 3.35), (wx + .65, 6.2, 6.55), .30, .24, RUST, n=12, kind=ARM, smooth=True)
    _cyl(m, (wx + .65, 6.2, 6.72), (wx + .65, 6.2, 6.84), .42, .08, STEEL, n=12, kind=ARM)
    box(m, (.36, .62, .72), (wx - 1.90, 2.8, 1.8), BRASS, kind=ARM)
    m.new_body(link=True)
    rod(m, (W / 2 + .05, 2.8, 1.85), (wx - 1.85, 2.8, 1.85), .09, BRASS, kind=STL, n=6)
    m.new_body()
    for oy in (-3.2, -4.3):
        _cyl(m, (W / 2 + 1.35, oy, .20), (W / 2 + 1.35, oy, 1.22), .38, .38, RUST if oy < -3.8 else CAMO[0], n=14, kind=ARM, smooth=True)
    return m

def fuel():
    """油庫（對齊 emp_c677 / mob_gs 品質）：兩座 24 段平滑高精橫臥油槽（橢圓封頭無稜角、無星狀陰影）、真實混凝土 (kind=7) 防爆牆＋壓頂＋扶壁、鉚釘裝甲人孔與液位計、金屬格柵檢修走道、招牌 AI 感測柱與無線電中繼天線、雙黃銅法蘭閥組與消防油桶。"""
    m = Model('treibstofflager_hull')
    YEL = rgb(0xc4a242)
    box(m, (9.0, 8.4, .32), (.9, -.4, .04), CON[1], kind=CN)
    box(m, (9.0, .32, .42), (.9, -4.44, .18), CON[0], kind=CN)
    m.links.add(m.body)
    for i, x in enumerate((-.95, 2.55)):
        m.new_body()
        _barrel_smooth(m, (x, -2.54, 1.80), (x, 2.64, 1.80), 1.22, 1.22, TANK[i], n=24, kind=ARM)
        _cap_ring(m, (x, -1.72, 1.80), (x, -1.42, 1.80), 1.255, 1.255, YEL, n=24, kind=STL)
        for hy in (-1.0, .1, 1.2):
            _cap_ring(m, (x, hy - .06, 1.80), (x, hy + .06, 1.80), 1.26, 1.26, STEEL, n=24, kind=ARM)
        box(m, (.24, .10, .86), (x, -2.56, 1.80), STEEL, kind=ARM)
        box(m, (.10, .12, .68), (x, -2.58, 1.80), rgb(0xf6d87e) if i == 0 else rgb(0x88b4b0), kind=GLOW if i == 0 else STL)
        for sy in (-1.55, .10, 1.65):
            box(m, (2.24, .50, .88), (x, sy, .46), CON[0], kind=CN)
            box(m, (2.42, .42, .30), (x, sy, .92), CON[2], kind=CN)
        _cyl(m, (x, -.25, 2.94), (x, -.25, 3.30), .34, .34, STEEL, n=16, kind=ARM, smooth=True)
        _cyl(m, (x, -.25, 3.30), (x, -.25, 3.42), .44, .42, RUST, n=16, kind=ARM)
        _cyl(m, (x, .85, 2.94), (x, .85, 3.55), .10, .10, BRASS, n=12, kind=STL, smooth=True)
        _cyl(m, (x, .85, 3.55), (x, .85, 3.63), .17, .08, STEEL, n=12, kind=ARM)
    m.new_body(link=True)
    box(m, (4.35, .64, .10), (.80, .30, 3.30), STEEL, kind=GRL)
    for rx in (-1.28, .80, 2.88):
        rod(m, (rx, .60, 3.30), (rx, .60, 4.02), .045, STEEL, kind=STL, n=6)
    rod(m, (-1.28, .60, 4.02), (2.88, .60, 4.02), .045, STEEL, kind=STL, n=6)
    rod(m, (-1.28, .60, 3.68), (2.88, .60, 3.68), .035, YEL, kind=STL, n=6)
    m.new_body()
    for sx in (-1, 1):
        px = -3.10 if sx < 0 else 4.90
        for bz, bh, bc in ((.48, .76, CON[1]), (1.26, .76, CON[0]), (2.02, .72, CON[2])):
            box(m, (.54, 6.4, bh), (px, .45, bz), bc, kind=CN)
        box(m, (.70, 6.52, .18), (px, .45, 2.46), CON[2], kind=CN)
        for ry in (-2.0, .45, 2.9):
            box(m, (.42, .42, 2.38), (px + sx * .38, ry, 1.32), CON[0], kind=CN)
            box(m, (.48, .48, .12), (px + sx * .38, ry, 2.52), STEEL, kind=ARM)
    for bz, bh, bc in ((.48, .76, CON[1]), (1.26, .76, CON[0]), (2.02, .72, CON[2])):
        box(m, (8.55, .54, bh), (.9, 3.55, bz), bc, kind=CN)
    box(m, (8.68, .70, .18), (.9, 3.55, 2.46), CON[2], kind=CN)
    for rx in (-2.4, .9, 4.2):
        box(m, (.42, .42, 2.38), (rx, 3.92, 1.32), CON[0], kind=CN)
        box(m, (.48, .48, .12), (rx, 3.92, 2.52), STEEL, kind=ARM)
    m.new_body()
    box(m, (2.10, 1.56, 1.98), (-.75, -3.62, 1.12), CON[2], kind=CN)
    box(m, (2.28, 1.76, .20), (-.75, -3.62, 2.18), SLATE, kind=ARM)
    box(m, (.84, .12, 1.48), (-.75, -4.42, .94), STEEL, kind=ARM)
    box(m, (.44, .18, .54), (-.05, -4.43, 1.48), YEL, kind=ARM)
    box(m, (.18, .12, .18), (-.05, -4.51, 1.56), RED, kind=GLOW)
    _ai_mast(m, -1.20, -3.62, 2.26, h=.82, dir_y=-1)
    _relay_mast(m, -.28, -3.62, 2.26, h=1.05)
    m.new_body(link=True)
    rod(m, (.28, -3.38, 1.05), (1.72, -3.38, 1.05), .10, BRASS, kind=STL, n=8)
    rod(m, (1.72, -3.38, 1.05), (1.72, -2.18, 1.25), .10, BRASS, kind=STL, n=8)
    _cyl(m, (.95, -3.38, 1.05), (.95, -3.38, 1.38), .07, .07, STEEL, n=8, kind=STL)
    _cyl(m, (.95, -3.38, 1.38), (.95, -3.38, 1.48), .26, .26, RED, n=12, kind=ARM)
    m.new_body()
    box(m, (.76, .58, .72), (3.30, -3.72, .52), RED, kind=ARM)
    _cyl(m, (4.15, -3.72, .18), (4.15, -3.72, 1.06), .28, .28, CAMO[0], n=14, kind=ARM, smooth=True)
    return m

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
export([hangar(), fuel(), h1, a1, h2, a2], 'buildings')
