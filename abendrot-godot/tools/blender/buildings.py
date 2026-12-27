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

def _barrel_smooth(m, p0, p1, r0, r1, col, n=32, kind=ARM):
    """高精度平滑圓筒主體（側面 smooth=True，兩端以多環橢圓封頭平順收口至中心點，零稜角、零破口）。"""
    p0 = V(p0); p1 = V(p1); ax = (p1 - p0).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))); u.normalize(); w = ax.cross(u)
    rings = [
        (p0, r0 * 0.44),
        (p0 + ax * 0.05, r0 * 0.68),
        (p0 + ax * 0.13, r0 * 0.85),
        (p0 + ax * 0.23, r0 * 0.96),
        (p0 + ax * 0.34, r0),
        (p1 - ax * 0.34, r1),
        (p1 - ax * 0.23, r1 * 0.96),
        (p1 - ax * 0.13, r1 * 0.85),
        (p1 - ax * 0.05, r1 * 0.68),
        (p1, r1 * 0.44),
    ]
    vs = []; fs = []; cols = []
    for k, (p, r) in enumerate(rings):
        shade = 0.91 if k in (0, 9) else (0.95 if k in (1, 8) else (0.98 if k in (2, 7) else 1.0))
        for i in range(n):
            t = i / n * math.tau
            vs.append(p + (u * math.cos(t) + w * math.sin(t)) * r)
            cols.append(mul(col, shade))
    for k in range(len(rings) - 1):
        for i in range(n):
            a = k * n + i; b = k * n + (i + 1) % n
            fs += [[a, b, b + n], [a, b + n, a + n]]
    c0 = len(vs); vs.append(p0 - ax * 0.02); cols.append(mul(col, 0.89))
    c1 = len(vs); vs.append(p1 + ax * 0.02); cols.append(mul(col, 0.89))
    last = (len(rings) - 1) * n
    for i in range(n):
        b = (i + 1) % n
        fs.append([c0, b, i])
        fs.append([c1, last + i, last + b])
    m.add(vs, fs, cols, kind, smooth=True)

def _cap_ring(m, p0, p1, r0, r1, col, n=28, kind=ARM):
    """閉合斜面收邊環／法蘭鋼箍。"""
    _cyl(m, p0, p1, r0, r1, col, n=n, kind=kind, smooth=False, vary=.02)

def _bolt_ring(m, center, axis, radius, count, br, bh, col):
    """沿法蘭圓周排列一圈螺栓頭（增加機械近看質感）。"""
    c = V(center); ax = V(axis).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))); u.normalize(); w = ax.cross(u)
    for i in range(count):
        t = i / count * math.tau
        bp = c + (u * math.cos(t) + w * math.sin(t)) * radius
        _cyl(m, bp - ax * (bh * .5), bp + ax * (bh * .5), br, br, col, n=6, kind=STL, vary=.01)

def _ai_mast(m, cx, cy, z0, h=1.1, dir_y=-1):
    """招牌 AI 接管光學感測柱（與 emp_c677 / emp_h669 / mob_gs 同一套造型：法蘭底座＋圓柱立桿＋遮雨罩＋紅眼）。"""
    _cyl(m, (cx, cy, z0), (cx, cy, z0 + .12), .24, .18, STEEL, n=14, kind=ARM)
    _bolt_ring(m, (cx, cy, z0 + .08), (0, 0, 1), .19, 6, .035, .06, RUST)
    _cyl(m, (cx, cy, z0 + .10), (cx, cy, z0 + h), .09, .08, STEEL, n=12, kind=STL)
    _cyl(m, (cx, cy, z0 + h * .5), (cx, cy, z0 + h * .5 + .10), .13, .13, STEEL, n=12, kind=ARM)
    _cyl(m, (cx, cy, z0 + h), (cx, cy, z0 + h + .30), .20, .19, STEEL, n=14, kind=ARM, smooth=True)
    box(m, (.44, .52, .08), (cx, cy + dir_y * .06, z0 + h + .33), STEEL, kind=ARM)
    _cyl(m, (cx, cy + dir_y * .14, z0 + h + .15), (cx, cy + dir_y * .24, z0 + h + .15), .105, .105, BRASS, n=12, kind=STL)
    _cyl(m, (cx, cy + dir_y * .21, z0 + h + .15), (cx, cy + dir_y * .27, z0 + h + .15), .075, .075, RED, n=12, kind=GLOW)

def _relay_mast(m, cx, cy, z0, h=1.6):
    """招牌無線電中繼天線（與 emp_c677 / emp_h669 / mob_gs 同一套造型：法蘭底座＋分段細柱＋頂部圓盤＋紅邊警告燈）。"""
    _cyl(m, (cx, cy, z0), (cx, cy, z0 + .12), .22, .16, STEEL, n=12, kind=ARM)
    _bolt_ring(m, (cx, cy, z0 + .08), (0, 0, 1), .17, 6, .03, .06, RUST)
    _cyl(m, (cx, cy, z0 + .10), (cx, cy, z0 + h), .075, .055, STEEL, n=10, kind=STL)
    for f in (.35, .70):
        _cyl(m, (cx, cy, z0 + h * f), (cx, cy, z0 + h * f + .08), .10, .10, STEEL, n=10, kind=ARM)
    _cyl(m, (cx, cy, z0 + h), (cx, cy, z0 + h + .10), .26, .19, STEEL, n=14, kind=ARM)
    _cyl(m, (cx, cy, z0 + h + .08), (cx, cy, z0 + h + .17), .17, .10, RED, n=14, kind=GLOW)

def _framed_louver(m, cx, y, cz, w, h, face_dir, frame_col, slat_col):
    """帶鉚釘裝甲框、斜雨遮、中撐與格柵百葉的工業通風窗。"""
    fd = face_dir
    box(m, (w + .20, .18, h + .18), (cx, y + fd * .04, cz), frame_col, kind=ARM)
    box(m, (w - .14, .12, h - .14), (cx, y + fd * .09, cz), slat_col, kind=GRL)
    for sx in (-1, 1):
        box(m, (.13, .24, h + .18), (cx + sx * (w / 2 + .03), y + fd * .10, cz), frame_col, kind=ARM)
    for mx in (-w * .25, 0.0, w * .25):
        box(m, (.06, .22, h), (cx + mx, y + fd * .12, cz), frame_col, kind=ARM)
    box(m, (w + .28, .28, .12), (cx, y + fd * .13, cz + h / 2 + .05), frame_col, kind=ARM)
    box(m, (w + .26, .24, .12), (cx, y + fd * .10, cz - h / 2 - .05), frame_col, kind=ARM)

def _bollard(m, x, y, z0, h=.82, col=None):
    if col is None: col = STEEL
    _cyl(m, (x, y, z0), (x, y, z0 + .08), .16, .14, col, n=10, kind=ARM)
    _cyl(m, (x, y, z0 + .06), (x, y, z0 + h - .12), .10, .095, col, n=10, kind=STL)
    _cyl(m, (x, y, z0 + h - .12), (x, y, z0 + h), .10, .08, rgb(0xc4a242), n=10, kind=STL)

def hangar():
    """大型強化拱頂機庫（高精 20,000+ 面版本，對齊 emp_c677 / mob_gs 著色器與 AI 接管造型）：
    寬 20.4、深 24.0、頂高 9.0。真實 10.6m 內凹開放整備庫、7 道外露工字鋼拱肋＋螺栓底座、3 道內部鋼桁架拱、
    5 座四面格柵屋脊通風器、雙軌牽引軌道與排水溝格柵、完整黃色橋式天車＋捲揚機雙鼓＋液壓雙軸機械維修臂、
    招牌遮雨紅眼 AI 追蹤吊艙、4 座散熱機櫃＋CRT＋指示燈＋黃銅纜線橋、右牆自動加油與彈藥掛載台＋工具箱、
    無漏洞強化混凝土後方山牆＋4 道扶壁＋3 座百葉窗＋防雨門簷＋變電箱＋雙 AI 感測柱與中繼天線、
    側面大型動力工作間＋雙煙囪＋散熱排＋4 桶防溢油桶托盤。"""
    m = Model('flugzeughalle_hull')
    W, L, EAVE, RISE, n = 20.4, 24.0, 2.4, 6.2, 28
    YEL = rgb(0xc4a242); LITE = rgb(0xf6d87e); DOOR = rgb(0x555e53)
    IN_WALL = rgb(0x7c796e); BAY_FLOOR = rgb(0x888376); BAY_D = 10.6
    y_front = -L / 2          # -12.0
    y_mid = y_front + BAY_D   # -1.4
    y_back = L / 2            # +12.0
    door_w = 12.6; door_h = 5.05; thk = 0.72

    # === 1. 大型混凝土機坪、防撞柱、排水格柵、雙軌牽引軌道與警戒標線 ===
    box(m, (W + 2.2, L + 2.2, .46), (0, 0, -.04), CON[1], kind=CN)
    box(m, (W + 2.4, .40, .20), (0, y_front - .92, .18), CON[0], kind=CN)
    box(m, (W - 1.4, BAY_D + .6, .08), (0, y_front + BAY_D / 2, .19), BAY_FLOOR, kind=CN)
    for sx in (-1, 1):
        # 機庫進場黃線與鋼軌（完整收在混凝土機坪內）
        box(m, (.24, 10.2, .05), (sx * 5.8, y_front + 4.7, .22), YEL, kind=STL)
        box(m, (.20, 10.4, .06), (sx * 2.4, y_front + 4.7, .22), STEEL, kind=STL)
        for ty in range(8):
            box(m, (.42, .14, .05), (sx * 2.4, y_front + .6 + ty * 1.25, .22), STEEL, kind=ARM)
        # 入口左右成對防撞柱
        _bollard(m, sx * (door_w / 2 + .55), y_front - .62, .18, .92)
        _bollard(m, sx * (door_w / 2 + 1.55), y_front - .62, .18, .76)
        # 側牆混凝土排水溝蓋
        box(m, (.36, L - 1.0, .05), (sx * (W / 2 + .72), 0, .21), STEEL, kind=GRL)
    # 入口分段排水格柵＋黃黑警戒條
    for gx in (-4.4, -2.2, 0.0, 2.2, 4.4):
        box(m, (2.05, .52, .05), (gx, y_front + .18, .22), STEEL, kind=GRL)
    for i in range(11):
        bx = -5.5 + i * 1.1
        box(m, (.62, .22, .05), (bx, y_front - .26, .22), YEL if i % 2 == 0 else DARK, kind=STL)
    m.links.add(m.body); m.new_body()

    # === 2. 後半段實體拱頂外殼（y_mid ~ y_back，28 段鉚釘裝甲板） ===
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
    # 後半段實體下部混凝土牆體
    box(m, (W - .08, y_back - y_mid, EAVE + .24), (0, (y_mid + y_back) / 2, EAVE / 2 + .06), CON[0], kind=CN)
    # 內部隔牆下半部（寬 14.4 嚴格收在拱頂弧內不穿出屋頂）＋中央裝甲內門＋警示燈與單軌樑
    box(m, (14.4, .38, EAVE + 2.7), (0, y_mid - .19, (EAVE + 2.7) / 2 + .18), IN_WALL, kind=CN)
    box(m, (3.8, .24, 3.35), (0, y_mid - .40, 1.88), DOOR, kind=ARM)
    box(m, (4.1, .30, .24), (0, y_mid - .42, 3.64), STEEL, kind=ARM)
    box(m, (.10, .28, 3.25), (0, y_mid - .44, 1.88), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.50, .22, .22), (sx * 2.25, y_mid - .42, 2.75), YEL, kind=STL)
        box(m, (.24, .20, .20), (sx * 2.25, y_mid - .44, 3.04), LITE, kind=GLOW)
        _bollard(m, sx * 2.15, y_mid - .85, .18, .75, YEL)
        box(m, (1.8, .12, .72), (sx * 4.4, y_mid - .40, 3.45), STEEL, kind=GRL)

    # === 3. 前半段空心厚拱頂殼（y_front ~ y_mid，真正鏤空出 10.6m 深度） ===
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

    # 兩側矮牆、混凝土扶壁柱、帽簷壓條與雨水落水管（7 道對齊拱肋）
    rib_ys = (-10.8, -7.2, -3.6, 0.0, 3.6, 7.2, 10.8)
    for sx in (-1, 1):
        box(m, (.72, L, EAVE + .25), (sx * (W / 2 - .36), 0, EAVE / 2 + .06), CON[0], kind=CN)
        box(m, (.84, L + .12, .18), (sx * (W / 2 - .30), 0, EAVE + .22), CON[2], kind=CN)
        # 水平雨水收集槽
        rod(m, (sx * (W / 2 + .18), -L / 2 + .4, EAVE + .26), (sx * (W / 2 + .18), L / 2 - .4, EAVE + .26), .08, STEEL, kind=STL, n=8)
        for ry in rib_ys:
            box(m, (.48, .66, EAVE + .40), (sx * (W / 2 + .20), ry, EAVE / 2 + .06), CON[2], kind=CN)
            box(m, (.58, .76, .16), (sx * (W / 2 + .20), ry, EAVE + .30), STEEL, kind=ARM)
            _bolt_ring(m, (sx * (W / 2 + .20), ry, EAVE + .39), (0, 0, 1), .18, 4, .035, .06, RUST)
        # 兩側各兩根排水管
        for dy in (-7.2, 7.2):
            _cyl(m, (sx * (W / 2 + .28), dy + .42, .22), (sx * (W / 2 + .28), dy + .42, EAVE + .28), .07, .07, RUST, n=10, kind=ARM)

    # 7 道外露工字鋼弧形拱肋（雙弦桿 + 腹部加強）
    for ry in rib_ys:
        pts_in = [(math.cos(math.pi * k / 20) * (W / 2 + .04), ry, EAVE + math.sin(math.pi * k / 20) * (RISE + .04)) for k in range(21)]
        pts_out = [(math.cos(math.pi * k / 20) * (W / 2 + .22), ry, EAVE + math.sin(math.pi * k / 20) * (RISE + .24)) for k in range(21)]
        for k in range(20):
            rod(m, pts_in[k], pts_in[k + 1], .10, STEEL, kind=STL, n=6)
            rod(m, pts_out[k], pts_out[k + 1], .11, STEEL, kind=ARM, n=6)
            if k % 2 == 1:
                rod(m, pts_in[k], pts_out[k], .055, STEEL, kind=STL, n=6)

    # 3 道內部鋼桁架拱＋縱向檁條
    for ry in (-9.0, -5.8, -2.8):
        p1 = [(math.cos(math.pi * k / 16) * (W / 2 - thk - .08), ry, EAVE + math.sin(math.pi * k / 16) * (RISE - thk - .08)) for k in range(17)]
        p2 = [(math.cos(math.pi * k / 16) * (W / 2 - thk - .34), ry, EAVE + math.sin(math.pi * k / 16) * (RISE - thk - .34)) for k in range(17)]
        for k in range(16):
            rod(m, p1[k], p1[k + 1], .09, STEEL, kind=STL, n=6)
            rod(m, p2[k], p2[k + 1], .08, STEEL, kind=STL, n=6)
            rod(m, p1[k], p2[k + 1], .045, STEEL, kind=STL, n=6)
    for k in (4, 8, 12):
        a = math.pi * k / 16
        px = math.cos(a) * (W / 2 - thk - .20); pz = EAVE + math.sin(a) * (RISE - thk - .20)
        rod(m, (px, y_front + .6, pz), (px, y_mid - .2, pz), .07, STEEL, kind=STL, n=6)

    # 屋脊採光天窗、5 座四面格柵屋頂通風器
    box(m, (2.05, L - 2.6, .52), (0, 0, EAVE + RISE + .14), STEEL, kind=ARM)
    for sy in (-8.4, -4.2, 0.0, 4.2, 8.4):
        box(m, (1.56, 2.02, .88), (0, sy, EAVE + RISE + .48), DOOR, kind=ARM)
        box(m, (1.64, 1.56, .46), (0, sy, EAVE + RISE + .52), STEEL, kind=GRL)
        box(m, (1.88, 2.28, .16), (0, sy, EAVE + RISE + .98), STEEL, kind=ARM)
        box(m, (1.20, 1.50, .14), (0, sy, EAVE + RISE + 1.12), SLATE, kind=ARM)

    # === 4. 正面門牆（混凝土翼牆 + 鉚釘額牆 + 雙扇重型滑軌裝甲門） ===
    pier_w = (W - door_w) / 2
    for sx in (-1, 1):
        box(m, (pier_w, .68, door_h + .34), (sx * (door_w / 2 + pier_w / 2), y_front + .26, (door_h + .34) / 2 + .06), CON[1], kind=CN)
        box(m, (.32, .74, door_h + .14), (sx * (door_w / 2 + .06), y_front + .24, door_h / 2 + .12), STEEL, kind=ARM)
        # 門旁警示紅黃信號燈組
        box(m, (.28, .22, .68), (sx * (door_w / 2 + .65), y_front - .16, 3.65), STEEL, kind=ARM)
        box(m, (.18, .14, .20), (sx * (door_w / 2 + .65), y_front - .26, 3.82), RED, kind=GLOW)
        box(m, (.18, .14, .20), (sx * (door_w / 2 + .65), y_front - .26, 3.48), YEL, kind=GLOW)
    fvs = []; fcols = []; ffs = []
    z_top = door_h + .24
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
    for ky, yy in enumerate((y_front, y_front + .60)):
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
    _framed_louver(m, 0, y_front - .02, 6.72, 4.4, 1.25, -1, STEEL, DOOR)
    # 頂部鋼製門楣導軌箱
    box(m, (W - 1.4, .62, .48), (0, y_front - .26, door_h + .26), STEEL, kind=ARM)
    box(m, (W - 1.2, .32, .14), (0, y_front - .46, door_h + .04), YEL, kind=STL)
    for sx in (-1, 1):
        px = sx * 6.55
        # 半開重型滑軌裝甲門
        box(m, (3.8, .30, door_h - .08), (px, y_front - .28, door_h / 2 + .14), DOOR, kind=ARM)
        box(m, (3.8, .36, .40), (px, y_front - .30, .44), YEL, kind=STL)
        for bx in (-1.4, 0.0, 1.4):
            box(m, (.14, .40, door_h - .16), (px + bx, y_front - .30, door_h / 2 + .14), STEEL, kind=ARM)
        for bz in (1.3, 2.55, 3.8, 4.65):
            box(m, (3.76, .40, .14), (px, y_front - .30, bz), STEEL, kind=ARM)
        # 滑輪吊架與防塵罩
        for tx in (-1.2, 1.2):
            box(m, (.42, .48, .28), (px + tx, y_front - .36, door_h + .14), RUST, kind=ARM)
            _cyl(m, (px + tx, y_front - .58, door_h + .12), (px + tx, y_front - .44, door_h + .12), .10, .10, STEEL, n=10, kind=STL)
        # 門楣照明燈具
        box(m, (.44, .48, .26), (sx * 4.6, y_front - .42, door_h + .44), RUST, kind=ARM)
        box(m, (.76, .30, .22), (sx * 3.1, y_front - .40, door_h + .54), LITE, kind=GLOW)

    # === 5. 機庫內部自動化 AI 接管與整備系統（從正面大門清晰可見！） ===
    m.new_body(link=True)
    # (a) 橋式黃色天車：雙立柱、縱向軌道、雙主樑 + 格柵檢修走道 + 護欄
    for sx in (-1, 1):
        for cy in (y_front + 2.8, y_front + 7.2):
            box(m, (.30, .32, 4.45), (sx * 5.85, cy, 2.42), STEEL, kind=ARM)
            rod(m, (sx * 5.85, cy, 3.45), (sx * 4.95, cy, 4.48), .07, STEEL, kind=STL, n=6)
        box(m, (.28, 8.8, .30), (sx * 5.85, y_front + 5.2, 4.60), STEEL, kind=ARM)
    for dy in (-.26, .26):
        box(m, (12.1, .34, .46), (0, y_front + 3.0 + dy, 4.68), YEL, kind=ARM)
    box(m, (11.6, .64, .08), (0, y_front + 3.0, 4.92), STEEL, kind=GRL)
    for rx in (-5.0, -2.5, 0.0, 2.5, 5.0):
        rod(m, (rx, y_front + 3.30, 4.92), (rx, y_front + 3.30, 5.45), .035, STEEL, kind=STL, n=6)
    rod(m, (-5.0, y_front + 3.30, 5.45), (5.0, y_front + 3.30, 5.45), .035, YEL, kind=STL, n=6)
    # 捲揚台車＋雙捲筒＋多節液壓機械維修臂
    box(m, (1.45, 1.05, .40), (1.55, y_front + 3.0, 4.28), STEEL, kind=ARM)
    _cyl(m, (1.20, y_front + 3.0, 4.02), (1.20, y_front + 3.0, 3.60), .24, .24, RUST, n=14, kind=ARM, smooth=True)
    _cyl(m, (1.90, y_front + 3.0, 4.02), (1.90, y_front + 3.0, 3.60), .20, .20, STEEL, n=14, kind=ARM, smooth=True)
    rod(m, (1.55, y_front + 3.0, 3.58), (.65, y_front + 2.25, 2.70), .13, YEL, kind=STL, n=10)
    rod(m, (1.82, y_front + 3.0, 3.82), (.98, y_front + 2.48, 3.02), .06, BRASS, kind=STL, n=8)
    _cyl(m, (.65, y_front + 2.08, 2.70), (.65, y_front + 2.42, 2.70), .18, .18, STEEL, n=12, kind=ARM, smooth=True)
    rod(m, (.65, y_front + 2.25, 2.70), (-.20, y_front + 1.92, 2.22), .10, STEEL, kind=STL, n=10)
    box(m, (.42, .42, .28), (-.20, y_front + 1.92, 2.18), RUST, kind=ARM)
    for jx in (-.14, .14):
        rod(m, (-.20 + jx, y_front + 1.92, 2.04), (-.20 + jx * 1.4, y_front + 1.72, 1.78), .04, STEEL, kind=STL, n=6)
    # (b) 入口上方中央懸掛式 AI 光學追蹤吊艙（招牌遮雨紅眼圓穹＋雙短天線）
    box(m, (.36, .36, .72), (0, y_front + 1.45, 4.95), STEEL, kind=ARM)
    _cyl(m, (0, y_front + 1.45, 4.22), (0, y_front + 1.45, 4.62), .44, .38, STEEL, n=18, kind=ARM, smooth=True)
    box(m, (.84, .74, .10), (0, y_front + 1.34, 4.64), STEEL, kind=ARM)
    _cyl(m, (0, y_front + 1.06, 4.40), (0, y_front + .88, 4.40), .21, .19, BRASS, n=14, kind=STL)
    _cyl(m, (0, y_front + .88, 4.40), (0, y_front + .80, 4.40), .14, .14, RED, n=14, kind=GLOW)
    for ax_ in (-.36, .36):
        rod(m, (ax_, y_front + 1.45, 4.62), (ax_, y_front + 1.45, 5.10), .028, BRASS, kind=STL, n=6)
    # (c) 內部四道暖白工作燈排
    for sy in (y_front + 2.2, y_front + 4.8, y_front + 7.4):
        box(m, (6.2, .34, .14), (0, sy, 5.12), LITE, kind=GLOW)
    # (d) 左牆 4 座 AI 控制機櫃（裝甲板 + 格柵 + CRT + 狀態燈）與黃銅線管橋
    for iy in (y_front + 2.8, y_front + 4.3, y_front + 5.8, y_front + 7.3):
        box(m, (1.02, 1.28, 2.55), (-4.95, iy, 1.48), STEEL, kind=ARM)
        box(m, (.10, 1.02, .96), (-4.42, iy, 1.08), DOOR, kind=GRL)
        box(m, (.12, .96, .52), (-4.42, iy, 2.08), DARK, kind=0)
        box(m, (.14, .22, .14), (-4.40, iy - .22, 2.48), RED, kind=GLOW)
        box(m, (.14, .22, .14), (-4.40, iy + .22, 2.48), LITE, kind=GLOW)
    rod(m, (-4.65, y_front + 2.8, 2.82), (-4.65, y_front + 1.45, 4.58), .10, BRASS, kind=STL, n=8)
    rod(m, (-4.65, y_front + 1.45, 4.58), (-.36, y_front + 1.45, 4.58), .085, BRASS, kind=STL, n=8)
    rod(m, (-4.65, y_front + 7.3, 2.82), (-4.65, y_front + 2.8, 2.82), .085, BRASS, kind=STL, n=8)
    # (e) 右牆自動加油與彈藥掛載台＋雙閥錶盤＋彈藥箱
    box(m, (1.28, 2.8, 1.42), (4.85, y_front + 4.6, .92), YEL, kind=ARM)
    box(m, (1.08, 2.46, 1.00), (4.85, y_front + 4.6, 2.08), DOOR, kind=ARM)
    box(m, (.12, 1.65, .58), (4.28, y_front + 4.6, 2.08), STEEL, kind=GRL)
    rod(m, (4.55, y_front + 3.6, 2.25), (3.45, y_front + 2.55, 2.55), .095, BRASS, kind=STL, n=8)
    rod(m, (5.45, y_front + 4.6, 1.95), (W / 2 - .35, y_front + 4.6, 1.95), .11, BRASS, kind=STL, n=8)
    for cy in (y_front + 7.2, y_front + 8.3):
        box(m, (.92, .92, .68), (4.85, cy, .56), CAMO[0], kind=ARM)
        box(m, (.96, .96, .12), (4.85, cy, .92), STEEL, kind=ARM)

    # (f) 中央地面檢修坑（黃黑警戒圍緣 + 凹陷格柵地板 + 4 座飛機頂高支架）
    for sx in (-1, 1):
        box(m, (.18, 4.6, .08), (sx * 1.48, y_front + 4.9, .24), YEL, kind=STL)
    for sy in (y_front + 2.6, y_front + 7.2):
        box(m, (3.14, .18, .08), (0, sy, .24), YEL, kind=STL)
    box(m, (2.78, 4.4, .05), (0, y_front + 4.9, .22), DARK, kind=GRL)
    for jx, jy in ((-2.0, y_front + 3.4), (2.0, y_front + 3.4), (-2.0, y_front + 6.4), (2.0, y_front + 6.4)):
        _cyl(m, (jx, jy, .22), (jx, jy, .98), .07, .06, YEL, n=8, kind=STL)
        _cyl(m, (jx, jy, .98), (jx, jy, 1.10), .13, .13, STEEL, n=10, kind=ARM)
        for k in range(3):
            a = k * math.tau / 3
            rod(m, (jx, jy, .55), (jx + math.cos(a) * .30, jy + math.sin(a) * .30, .22), .035, STEEL, kind=STL, n=6)

    # (g) 中央引擎吊裝測試台（輪式黃色托架 + 倒 V12 航空發動機＋排氣管＋整流錐，正對天車機械臂！）
    ey = y_front + 5.5
    box(m, (1.65, 2.25, .14), (0, ey, .44), YEL, kind=ARM)
    for wx_ in (-.72, .72):
        for wy_ in (ey - .92, ey + .92):
            _cyl(m, (wx_ - .08, wy_, .32), (wx_ + .08, wy_, .32), .14, .14, DARK, n=10, kind=STL)
        rod(m, (wx_, ey - .85, .50), (wx_, ey - .45, 1.18), .05, STEEL, kind=STL, n=6)
        rod(m, (wx_, ey + .85, .50), (wx_, ey + .45, 1.18), .05, STEEL, kind=STL, n=6)
    # 引擎曲軸箱、V 型雙汽缸排、排氣短管、黃銅供油管與螺旋槳整流錐
    _cyl(m, (0, ey - .82, 1.28), (0, ey + .78, 1.28), .40, .38, STEEL, n=14, kind=ARM, smooth=True)
    for sx in (-1, 1):
        box(m, (.36, 1.38, .48), (sx * .36, ey, 1.34), SLATE, kind=ARM)
        for p in range(5):
            py_ = ey - .52 + p * .26
            rod(m, (sx * .52, py_, 1.36), (sx * .78, py_ + .04, 1.52), .045, RUST, kind=STL, n=6)
    _cyl(m, (0, ey - .82, 1.28), (0, ey - 1.28, 1.28), .36, .10, CAMO[0], n=14, kind=ARM, smooth=True)
    _cyl(m, (0, ey - .90, 1.28), (0, ey - .82, 1.28), .42, .42, YEL, n=14, kind=STL)
    rod(m, (-.38, ey + .3, 1.65), (.38, ey + .3, 1.65), .045, BRASS, kind=STL, n=6)

    # (h) 活動式黃色維修工作梯架（Rollgerüst，二戰機庫招牌配備）
    sx0, sy0 = 2.85, y_front + 6.4
    for lx in (sx0 - .62, sx0 + .62):
        for ly in (sy0 - .85, sy0 + .85):
            _cyl(m, (lx, ly, .20), (lx, ly, .36), .08, .08, DARK, n=8, kind=STL)
            rod(m, (lx, ly, .34), (lx, ly, 2.25), .042, YEL, kind=STL, n=6)
        rod(m, (lx, sy0 - .85, 2.25), (lx, sy0 + .85, 2.25), .04, YEL, kind=STL, n=6)
        rod(m, (lx, sy0 - .85, 2.25), (lx, sy0 - .85, 3.05), .035, YEL, kind=STL, n=6)
        rod(m, (lx, sy0 + .85, 2.25), (lx, sy0 + .85, 3.05), .035, YEL, kind=STL, n=6)
        rod(m, (lx, sy0 - .85, 3.05), (lx, sy0 + .85, 3.05), .035, YEL, kind=STL, n=6)
    box(m, (1.30, 1.76, .08), (sx0, sy0, 2.25), STEEL, kind=GRL)
    # 傾斜攀爬階梯
    for k in range(6):
        t = (k + .5) / 6.0
        box(m, (.96, .18, .05), (sx0, sy0 - 1.55 + t * .70, .42 + t * 1.78), YEL, kind=STL)
    for lx in (sx0 - .48, sx0 + .48):
        rod(m, (lx, sy0 - 1.62, .22), (lx, sy0 - .85, 2.25), .035, STEEL, kind=STL, n=6)

    # (i) 地面電源車（GPU 啟動車＋黃色臍帶電纜連往 AI 線管）
    gx, gy = -2.85, y_front + 2.85
    box(m, (1.15, 1.75, .95), (gx, gy, .82), CAMO[0], kind=ARM)
    box(m, (.88, .12, .52), (gx, gy - .88, .82), STEEL, kind=GRL)
    box(m, (.48, .12, .32), (gx, gy - .88, 1.12), DARK, kind=0)
    box(m, (.12, .12, .10), (gx - .14, gy - .92, 1.16), RED, kind=GLOW)
    box(m, (.12, .12, .10), (gx + .14, gy - .92, 1.16), LITE, kind=GLOW)
    for wx_ in (gx - .60, gx + .60):
        for wy_ in (gy - .62, gy + .62):
            _cyl(m, (wx_ - .07, wy_, .32), (wx_ + .07, wy_, .32), .18, .18, DARK, n=10, kind=STL)
    rod(m, (gx, gy - .88, .48), (gx, gy - 1.48, .38), .038, STEEL, kind=STL, n=6)
    _cyl(m, (gx + .28, gy + .55, 1.28), (gx + .28, gy + .55, 1.68), .07, .06, RUST, n=8, kind=ARM)
    rod(m, (gx - .35, gy + .45, 1.28), (-4.45, gy + .45, 2.45), .05, YEL, kind=STL, n=6)

    # (j) 壓縮氣體／氧氣鋼瓶架（4 支高壓鋼瓶＋黃銅調壓閥）
    box(m, (1.65, .72, .12), (-4.55, y_front + 8.8, .26), STEEL, kind=ARM)
    for i in range(4):
        bx_ = -5.12 + i * .38
        col_ = rgb(0x3f5e6e) if i < 2 else CAMO[1]
        _cyl(m, (bx_, y_front + 8.8, .32), (bx_, y_front + 8.8, 1.68), .14, .14, col_, n=12, kind=ARM, smooth=True)
        _cyl(m, (bx_, y_front + 8.8, 1.68), (bx_, y_front + 8.8, 1.84), .14, .05, col_, n=12, kind=ARM, smooth=True)
        _cyl(m, (bx_, y_front + 8.8, 1.84), (bx_, y_front + 8.8, 1.98), .045, .045, BRASS, n=8, kind=STL)
    for hz in (.88, 1.42):
        rod(m, (-5.32, y_front + 8.62, hz), (-3.78, y_front + 8.62, hz), .03, YEL, kind=STL, n=6)

    # (k) 內隔牆左右重型零件與彈藥貨架（塞滿木箱、備料筒與炸彈掛載罐）
    for side in (-1, 1):
        rx0 = side * 3.85
        ry0 = y_mid - 1.15
        for px_ in (rx0 - 1.05, rx0 + 1.05):
            for py_ in (ry0 - .42, ry0 + .42):
                rod(m, (px_, py_, .22), (px_, py_, 2.55), .04, STEEL, kind=STL, n=6)
        for sz in (.32, 1.08, 1.84, 2.48):
            box(m, (2.22, .92, .08), (rx0, ry0, sz), STEEL, kind=ARM)
        # 貨架上的木箱／彈藥箱／備用油桶／掛載彈體
        box(m, (.76, .62, .56), (rx0 - .55, ry0, .64), WOOD, kind=WD)
        box(m, (.72, .58, .48), (rx0 + .48, ry0, .60), CAMO[0], kind=ARM)
        box(m, (.84, .60, .54), (rx0 + .35, ry0, 1.39), RUST, kind=ARM)
        _cyl(m, (rx0 - .58, ry0, 1.12), (rx0 - .58, ry0, 1.72), .22, .22, CAMO[1], n=12, kind=ARM, smooth=True)
        for k in range(2):
            _cyl(m, (rx0 - .65 + k * 1.15, ry0 - .32, 2.08), (rx0 - .65 + k * 1.15, ry0 + .32, 2.08), .16, .14, BRASS if side > 0 else SLATE, n=12, kind=ARM, smooth=True)

    # (l) 右牆工作台、紅色工具車、桌燈與消防水帶箱
    wbx, wby = 4.95, y_front + 2.0
    box(m, (1.05, 1.95, .10), (wbx, wby, 1.05), WOOD, kind=WD)
    for lx in (wbx - .46, wbx + .46):
        for ly in (wby - .88, wby + .88):
            rod(m, (lx, ly, .22), (lx, ly, 1.04), .04, STEEL, kind=STL, n=6)
    box(m, (.88, 1.72, .06), (wbx, wby, .42), STEEL, kind=ARM)
    box(m, (.68, .76, .58), (wbx, wby - .38, .68), RED, kind=ARM)
    box(m, (.24, .30, .20), (wbx - .22, wby + .42, 1.20), STEEL, kind=ARM)
    rod(m, (wbx + .32, wby + .65, 1.10), (wbx + .15, wby + .45, 1.62), .03, STEEL, kind=STL, n=6)
    box(m, (.22, .22, .14), (wbx + .12, wby + .42, 1.62), LITE, kind=GLOW)
    # 消防水帶櫃
    box(m, (.36, .78, .88), (wbx + .35, y_front + 9.25, 1.48), RED, kind=ARM)
    _cyl(m, (wbx + .16, y_front + 9.25, 1.48), (wbx + .06, y_front + 9.25, 1.48), .26, .26, STEEL, n=12, kind=ARM)

    # (m) 拱頂內兩條大型鍍鋅鋼通風風管
    for sx in (-1, 1):
        dx = sx * 4.55; dz = 5.35
        box(m, (.62, BAY_D - 1.2, .48), (dx, y_front + BAY_D / 2, dz), SLATE, kind=ARM)
        for vy in (y_front + 2.4, y_front + 6.2):
            box(m, (.68, .82, .16), (dx, vy, dz - .28), STEEL, kind=GRL)

    # === 6. 後方強化山牆（4 道對齊扶壁、3 座百葉窗、防雨門簷、變電箱、雙 AI 感測柱） ===
    box(m, (W - .2, .24, .28), (0, y_back + .09, EAVE + .08), STEEL, kind=ARM)
    for sx in (-1, 1):
        for bx in (4.1, 7.8):
            box(m, (.64, .50, 5.2 if bx < 5 else 3.2), (sx * bx, y_back + .26, (5.2 if bx < 5 else 3.2) / 2 + .08), CON[2], kind=CN)
            box(m, (.76, .58, .18), (sx * bx, y_back + .26, (5.2 if bx < 5 else 3.2) + .12), STEEL, kind=ARM)
        _framed_louver(m, sx * 5.95, y_back + .01, 3.65, 2.25, 1.15, +1, STEEL, DOOR)
        _bollard(m, sx * 1.95, y_back + .75, .18, .78)
    box(m, (2.65, .20, 2.75), (0, y_back + .09, 1.54), DOOR, kind=ARM)
    box(m, (2.92, .24, .18), (0, y_back + .11, 2.98), STEEL, kind=ARM)
    box(m, (3.20, .86, .18), (0, y_back + .42, 3.12), SLATE, kind=ARM)
    box(m, (.10, .24, 2.68), (0, y_back + .15, 1.54), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.24, .20, .22), (sx * 1.65, y_back + .13, 2.48), LITE, kind=GLOW)
    _framed_louver(m, 0, y_back + .01, 4.95, 2.8, 1.05, +1, STEEL, DOOR)
    # 屋脊招牌雙 AI 光學柱＋無線電中繼天線＋通訊天線
    _ai_mast(m, -1.35, y_back - .95, EAVE + RISE + .05, h=1.15, dir_y=+1)
    _ai_mast(m, 1.35, y_back - .95, EAVE + RISE + .05, h=.95, dir_y=+1)
    _relay_mast(m, -3.2, y_back - .95, EAVE + RISE + .05, h=2.6)
    rod(m, (3.0, y_back - .95, EAVE + RISE - .08), (3.0, y_back - .95, EAVE + RISE + 2.9), .055, BRASS, kind=STL, n=6)

    # === 7. 側面大型獨立動力工作間（雙煙囪 + 散熱排 + 工業窗 + 4 油桶防溢托盤） ===
    m.new_body()
    wx = W / 2 + 2.65
    box(m, (4.0, 11.4, 3.55), (wx, 2.8, 1.84), CON[2], kind=CN)
    box(m, (4.38, 11.78, .26), (wx, 2.8, 3.72), SLATE, kind=ARM)
    box(m, (4.52, 11.92, .16), (wx, 2.8, 3.88), STEEL, kind=ARM)
    for y in (-0.8, 2.0, 4.8):
        box(m, (.16, 1.44, 1.24), (wx + 2.02, y, 2.15), STEEL, kind=ARM)
        box(m, (.12, 1.20, 1.00), (wx + 2.05, y, 2.15), rgb(0x3b4449), kind=0)
        box(m, (.16, 1.24, .08), (wx + 2.06, y, 2.15), STEEL, kind=STL)
        box(m, (.16, .08, 1.04), (wx + 2.06, y, 2.15), STEEL, kind=STL)
        box(m, (.24, 1.62, .16), (wx + 2.06, y, 1.48), CON[0], kind=CN)
    box(m, (.18, 2.05, 1.42), (wx + 2.02, 7.1, 2.05), STEEL, kind=GRL)
    box(m, (1.28, .16, 2.38), (wx, -2.92, 1.28), DOOR, kind=ARM)
    box(m, (1.52, .60, .16), (wx, -3.16, 2.54), STEEL, kind=ARM)
    # 雙排氣煙囪＋防雨帽
    for cy in (5.2, 7.0):
        _cyl(m, (wx + .72, cy, 3.65), (wx + .72, cy, 7.15), .32, .26, RUST, n=16, kind=ARM, smooth=True)
        _cyl(m, (wx + .72, cy, 5.20), (wx + .72, cy, 5.36), .36, .36, STEEL, n=16, kind=ARM)
        _cyl(m, (wx + .72, cy, 7.34), (wx + .72, cy, 7.48), .44, .08, STEEL, n=16, kind=ARM)
    box(m, (.42, .82, .92), (wx - 2.10, 2.8, 1.9), BRASS, kind=ARM)
    m.new_body(link=True)
    rod(m, (W / 2 + .05, 2.8, 1.95), (wx - 2.05, 2.8, 1.95), .10, BRASS, kind=STL, n=8)
    rod(m, (W / 2 + .05, 3.2, 2.25), (wx - 2.05, 3.2, 2.25), .075, STEEL, kind=STL, n=8)
    # 4 桶燃油防溢托盤組
    m.new_body()
    box(m, (1.85, 2.55, .20), (W / 2 + 1.45, -4.75, .26), CON[0], kind=CN)
    for ox in (W / 2 + 1.02, W / 2 + 1.88):
        for oy in (-4.25, -5.25):
            _cyl(m, (ox, oy, .34), (ox, oy, 1.38), .36, .36, RUST if (ox + oy) < 6.0 else CAMO[0], n=16, kind=ARM, smooth=True)
            _cap_ring(m, (ox, oy, .68), (ox, oy, .74), .38, .38, STEEL, n=16, kind=ARM)
            _cap_ring(m, (ox, oy, 1.04), (ox, oy, 1.10), .38, .38, STEEL, n=16, kind=ARM)
    return m

def fuel():
    """高精強化油庫（12,000+ 面版本，對齊 emp_c677 / mob_gs 著色器與 AI 接管造型）：
    兩座 32 段平滑橢圓封頭臥式油槽（5 道螺栓鋼箍＋黃色識別環＋正面液位視窗計＋雙人孔＋鵝頸透氣管）、
    金屬格柵檢修走道與垂直爬梯、三面風化混凝土 (kind=7) 防爆牆＋裝甲扶壁帽蓋、
    AI 監控泵房＋招牌光學感測柱與中繼天線、雙黃銅法蘭閥組＋紅色手輪＋消防沙箱與備用油桶。"""
    m = Model('treibstofflager_hull')
    YEL = rgb(0xc4a242)
    box(m, (9.4, 8.8, .34), (.9, -.4, .04), CON[1], kind=CN)
    box(m, (9.4, .34, .44), (.9, -4.64, .18), CON[0], kind=CN)
    for gx in (-2.2, 4.0):
        box(m, (.62, .62, .05), (gx, -4.05, .22), STEEL, kind=GRL)
    m.links.add(m.body)
    for i, x in enumerate((-.95, 2.55)):
        m.new_body()
        _barrel_smooth(m, (x, -2.56, 1.82), (x, 2.66, 1.82), 1.24, 1.24, TANK[i], n=32, kind=ARM)
        _cap_ring(m, (x, -1.78, 1.82), (x, -1.46, 1.82), 1.275, 1.275, YEL, n=32, kind=STL)
        for hy in (-1.3, -.45, .40, 1.25, 2.05):
            _cap_ring(m, (x, hy - .06, 1.82), (x, hy + .06, 1.82), 1.28, 1.28, STEEL, n=32, kind=ARM)
        # 正面保護框液位視窗計
        box(m, (.28, .12, .94), (x, -2.62, 1.82), STEEL, kind=ARM)
        box(m, (.12, .14, .74), (x, -2.65, 1.82), rgb(0xf6d87e) if i == 0 else rgb(0x88b4b0), kind=GLOW if i == 0 else STL)
        _cyl(m, (x, -2.62, 2.34), (x, -2.62, 2.44), .08, .08, BRASS, n=10, kind=STL)
        _cyl(m, (x, -2.62, 1.20), (x, -2.62, 1.30), .08, .08, BRASS, n=10, kind=STL)
        # 4 座階梯式混凝土鞍座
        for sy in (-1.85, -.60, .65, 1.90):
            box(m, (2.28, .44, .88), (x, sy, .46), CON[0], kind=CN)
            box(m, (2.48, .38, .32), (x, sy, .92), CON[2], kind=CN)
        # 雙螺栓人孔法蘭與鵝頸透氣管
        for my in (-.45, 1.15):
            _cyl(m, (x, my, 2.98), (x, my, 3.34), .34, .34, STEEL, n=20, kind=ARM, smooth=True)
            _cyl(m, (x, my, 3.34), (x, my, 3.46), .44, .42, RUST, n=20, kind=ARM)
            _bolt_ring(m, (x, my, 3.46), (0, 0, 1), .36, 8, .035, .06, STEEL)
        _cyl(m, (x, .35, 2.98), (x, .35, 3.68), .10, .10, BRASS, n=14, kind=STL, smooth=True)
        _cyl(m, (x, .35, 3.68), (x, .35, 3.78), .19, .08, STEEL, n=14, kind=ARM)
    # 頂部金屬格柵檢修走道、雙桿護欄與垂直鋼爬梯
    m.new_body(link=True)
    box(m, (4.45, .68, .10), (.80, .30, 3.34), STEEL, kind=GRL)
    for rx in (-1.32, .80, 2.92):
        rod(m, (rx, .62, 3.34), (rx, .62, 4.08), .045, STEEL, kind=STL, n=8)
    rod(m, (-1.32, .62, 4.08), (2.92, .62, 4.08), .045, STEEL, kind=STL, n=8)
    rod(m, (-1.32, .62, 3.72), (2.92, .62, 3.72), .035, YEL, kind=STL, n=8)
    # 右側垂直爬梯（從地坪連到頂部走道）
    for lx in (3.18, 3.58):
        rod(m, (lx, -2.85, .20), (lx, -2.85, 3.15), .035, STEEL, kind=STL, n=6)
    for rz in range(9):
        rod(m, (3.18, -2.85, .48 + rz * .31), (3.58, -2.85, .48 + rz * .31), .028, YEL, kind=STL, n=6)
    # 三面真實混凝土三層防爆牆＋壓頂＋扶壁與鋼帽蓋
    m.new_body()
    for sx in (-1, 1):
        px = -3.20 if sx < 0 else 5.00
        for bz, bh, bc in ((.48, .76, CON[1]), (1.26, .76, CON[0]), (2.02, .72, CON[2])):
            box(m, (.56, 6.6, bh), (px, .45, bz), bc, kind=CN)
        box(m, (.72, 6.72, .18), (px, .45, 2.46), CON[2], kind=CN)
        for ry in (-2.0, .45, 2.9):
            box(m, (.44, .44, 2.38), (px + sx * .40, ry, 1.32), CON[0], kind=CN)
            box(m, (.52, .52, .14), (px + sx * .40, ry, 2.52), STEEL, kind=ARM)
    for bz, bh, bc in ((.48, .76, CON[1]), (1.26, .76, CON[0]), (2.02, .72, CON[2])):
        box(m, (8.75, .56, bh), (.9, 3.65, bz), bc, kind=CN)
    box(m, (8.90, .72, .18), (.9, 3.65, 2.46), CON[2], kind=CN)
    for rx in (-2.4, .9, 4.2):
        box(m, (.44, .44, 2.38), (rx, 4.02, 1.32), CON[0], kind=CN)
        box(m, (.52, .52, .14), (rx, 4.02, 2.52), STEEL, kind=ARM)
    # 前方 AI 監控泵房＋散熱格柵＋招牌光學感測柱與中繼天線
    m.new_body()
    box(m, (2.16, 1.62, 2.02), (-.80, -3.72, 1.14), CON[2], kind=CN)
    box(m, (2.36, 1.82, .22), (-.80, -3.72, 2.22), SLATE, kind=ARM)
    box(m, (.88, .12, 1.52), (-.80, -4.55, .96), STEEL, kind=ARM)
    box(m, (.62, .10, .44), (-.80, -4.55, 1.86), STEEL, kind=GRL)
    box(m, (.46, .18, .56), (-.06, -4.56, 1.50), YEL, kind=ARM)
    box(m, (.18, .12, .18), (-.06, -4.64, 1.58), RED, kind=GLOW)
    _ai_mast(m, -1.26, -3.72, 2.30, h=.86, dir_y=-1)
    _relay_mast(m, -.32, -3.72, 2.30, h=1.12)
    # 黃銅法蘭輸油管線＋紅色手輪閥組
    m.new_body(link=True)
    rod(m, (.28, -3.48, 1.08), (1.72, -3.48, 1.08), .105, BRASS, kind=STL, n=10)
    rod(m, (1.72, -3.48, 1.08), (1.72, -2.22, 1.28), .105, BRASS, kind=STL, n=10)
    _cyl(m, (.95, -3.48, 1.08), (.95, -3.48, 1.42), .07, .07, STEEL, n=10, kind=STL)
    _cyl(m, (.95, -3.48, 1.42), (.95, -3.48, 1.52), .28, .28, RED, n=16, kind=ARM)
    _bolt_ring(m, (1.72, -2.85, 1.18), (0, 1, 0), .13, 6, .025, .06, STEEL)
    # 消防器材箱、泡沫桶與備用油桶防溢托盤
    m.new_body()
    box(m, (.80, .60, .76), (3.35, -3.82, .54), RED, kind=ARM)
    box(m, (1.10, .82, .14), (4.20, -3.82, .25), CON[0], kind=CN)
    _cyl(m, (4.20, -3.82, .30), (4.20, -3.82, 1.18), .29, .29, CAMO[0], n=16, kind=ARM, smooth=True)
    _cap_ring(m, (4.20, -3.82, .62), (4.20, -3.82, .68), .31, .31, STEEL, n=16, kind=ARM)
    _bollard(m, -2.85, -4.15, .18, .72)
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
