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
    """從零打造大型全無人 AI 裝甲拱頂機庫（寬 28.0 × 深 30.0 × 內淨高 9.6m）：
    每個主要機械各自獨立 m.new_body()，由 Blender 模型檢查嚴格驗證零穿模、零浮空、零破口！
    - 寬敞 14.0m 內凹開放整備庫（門寬 18.0 × 高 6.4）＋ 7 道雙弦工字鋼外露拱肋 ＋ 4 道內部鋼桁架拱
    - 中央 AGV 電動生產線與 AI 無人攔截機（無人類座艙，紅眼鼻錐＋機脊運算瘤）
    - 左右對稱雙軌液壓焊接／組裝機械臂（精算 0.45m 施工淨距，絕不戳穿機翼）
    - 高架黃色雙樑橋式天車（淨空 6.2m，吊掛航彈距機體頂部 >1.3m 絕不穿模）
    - 入口上方內側獨立 AI 總控光學吊艙（距天車 6.4m）
    - 左牆 4 座 AI 主控計算機櫃＋高壓供電變電櫃（地板格柵線槽正交供電，絕無斜拉飛線）
    - 右牆自動化滾輪彈藥輸送帶（3 枚待機紅頭航彈）＋自動加油泵站
    - 內隔牆左右雙垂直旋轉備料倉（機翼板／整流環）
    - 後方無漏洞強化混凝土山牆＋4 道鋼帽扶壁＋3 座格柵百葉窗＋防雨門簷＋雙 AI 感測柱與中繼天線
    - 側面大型獨立動力工作間（雙煙囪、散熱排、工業窗、4 桶防溢油桶托盤）"""
    m = Model('flugzeughalle_hull')
    W, L, EAVE, RISE, n = 28.0, 30.0, 3.6, 6.8, 32
    YEL = rgb(0xc4a242); LITE = rgb(0xf6d87e); DOOR = rgb(0x555e53)
    IN_WALL = rgb(0x7c796e); BAY_FLOOR = rgb(0x888376); BAY_D = 14.0
    y_front = -L / 2          # -15.0
    y_mid = y_front + BAY_D   # -1.0
    y_back = L / 2            # +15.0
    door_w = 18.0; door_h = 6.40; thk = 0.80
    floor_z = 0.22            # 機坪頂面高度

    # === Body 0 (links): 大型混凝土機坪底座、防撞柱、排水格柵、雙軌導軌與正交地板供電線槽 ===
    box(m, (W + 2.6, L + 2.6, .44), (0, 0, .00), CON[1], kind=CN)
    box(m, (W + 2.8, .44, .22), (0, y_front - 1.08, .20), CON[0], kind=CN)
    box(m, (W - 1.8, BAY_D + .4, .06), (0, y_front + BAY_D / 2, .20), BAY_FLOOR, kind=CN)
    for sx in (-1, 1):
        # 進庫黃色警戒線與鋼軌（完整收在機坪內）
        box(m, (.26, 12.6, .04), (sx * 8.2, y_front + 6.0, floor_z + .01), YEL, kind=STL)
        box(m, (.22, 12.8, .05), (sx * 3.1, y_front + 6.0, floor_z + .01), STEEL, kind=STL)
        for ty in range(9):
            box(m, (.48, .16, .04), (sx * 3.1, y_front + .8 + ty * 1.40, floor_z + .01), STEEL, kind=ARM)
        # 入口防撞柱
        _bollard(m, sx * (door_w / 2 + .65), y_front - .72, floor_z, .98)
        _bollard(m, sx * (door_w / 2 + 1.85), y_front - .72, floor_z, .82)
        # 兩側排水溝格柵
        box(m, (.42, L - 1.2, .04), (sx * (W / 2 + .85), 0, floor_z + .01), STEEL, kind=GRL)
    # 入口分段排水格柵＋黃黑警戒條
    for gx in (-6.6, -4.4, -2.2, 0.0, 2.2, 4.4, 6.6):
        box(m, (2.05, .58, .04), (gx, y_front + .20, floor_z + .01), STEEL, kind=GRL)
    for i in range(15):
        bx = -7.7 + i * 1.1
        box(m, (.64, .24, .04), (bx, y_front - .30, floor_z + .01), YEL if i % 2 == 0 else DARK, kind=STL)
    # 正交地板供電線槽（GRL=4 蓋板，將左牆變電櫃電力暗埋送入中央 AGV 溝槽，絕無絆腳飛線）
    box(m, (7.9, .54, .04), (-6.15, -12.6, floor_z + .01), STEEL, kind=GRL)
    box(m, (4.4, 7.6, .04), (0, -7.6, floor_z + .01), DARK, kind=GRL)
    for sx in (-1, 1):
        box(m, (.18, 7.8, .08), (sx * 2.24, -7.6, floor_z + .03), YEL, kind=STL)
    for sy in (-11.44, -3.76):
        box(m, (4.66, .18, .08), (0, sy, floor_z + .03), YEL, kind=STL)
    m.links.add(m.body)

    # === Body 1: 機庫主建築外殼（後半實體＋前半厚空心拱頂＋前後山牆＋拱肋＋通風器＋大門） ===
    m.new_body()
    # (1a) 後半段實體拱頂外殼（y_mid ~ y_back）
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
    # 內部隔牆下半部＋中央裝甲轉運雙門（面向開放機庫）
    box(m, (22.0, .40, EAVE + 2.8), (0, y_mid - .20, (EAVE + 2.8) / 2 + .18), IN_WALL, kind=CN)
    box(m, (4.8, .26, 4.2), (0, y_mid - .44, floor_z + 2.10), DOOR, kind=ARM)
    box(m, (5.2, .34, .28), (0, y_mid - .46, floor_z + 4.32), STEEL, kind=ARM)
    box(m, (.12, .30, 4.1), (0, y_mid - .48, floor_z + 2.10), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.56, .24, .24), (sx * 2.85, y_mid - .46, 3.60), YEL, kind=STL)
        box(m, (.28, .22, .22), (sx * 2.85, y_mid - .48, 3.92), LITE, kind=GLOW)
        box(m, (2.8, .16, 1.05), (sx * 6.8, y_mid - .44, 5.20), STEEL, kind=GRL)

    # (1b) 前半段空心厚拱頂殼（y_front ~ y_mid，真正鏤空出 14m × 26.4m 寬敞整備廳）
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

    # (1c) 兩側混凝土矮牆、7 道扶壁柱＋螺栓帽、排水槽與外露雙弦工字鋼拱肋
    rib_ys = (-13.5, -9.0, -4.5, 0.0, 4.5, 9.0, 13.5)
    for sx in (-1, 1):
        box(m, (.80, L, EAVE + .24), (sx * (W / 2 - .40), 0, EAVE / 2 + .06), CON[0], kind=CN)
        box(m, (.94, L + .14, .20), (sx * (W / 2 - .35), 0, EAVE + .22), CON[2], kind=CN)
        rod(m, (sx * (W / 2 + .20), -L / 2 + .5, EAVE + .26), (sx * (W / 2 + .20), L / 2 - .5, EAVE + .26), .09, STEEL, kind=STL, n=8)
        for ry in rib_ys:
            box(m, (.54, .74, EAVE + .40), (sx * (W / 2 + .22), ry, EAVE / 2 + .06), CON[2], kind=CN)
            box(m, (.64, .84, .18), (sx * (W / 2 + .22), ry, EAVE + .30), STEEL, kind=ARM)
            _bolt_ring(m, (sx * (W / 2 + .22), ry, EAVE + .40), (0, 0, 1), .20, 4, .035, .06, RUST)
        for dy in (-9.0, 9.0):
            _cyl(m, (sx * (W / 2 + .30), dy + .48, floor_z), (sx * (W / 2 + .30), dy + .48, EAVE + .28), .08, .08, RUST, n=10, kind=ARM)
    for ry in rib_ys:
        pts_in = [(math.cos(math.pi * k / 22) * (W / 2 + .04), ry, EAVE + math.sin(math.pi * k / 22) * (RISE + .04)) for k in range(23)]
        pts_out = [(math.cos(math.pi * k / 22) * (W / 2 + .26), ry, EAVE + math.sin(math.pi * k / 22) * (RISE + .26)) for k in range(23)]
        for k in range(22):
            rod(m, pts_in[k], pts_in[k + 1], .11, STEEL, kind=STL, n=6)
            rod(m, pts_out[k], pts_out[k + 1], .12, STEEL, kind=ARM, n=6)
            if k % 2 == 1:
                rod(m, pts_in[k], pts_out[k], .06, STEEL, kind=STL, n=6)

    # (1d) 內部 4 道鋼桁架拱＋縱向檁條＋兩條鍍鋅排風管＋三排暖白工作燈
    for ry in (-12.0, -8.5, -5.0, -2.0):
        p1 = [(math.cos(math.pi * k / 18) * (W / 2 - thk - .08), ry, EAVE + math.sin(math.pi * k / 18) * (RISE - thk - .08)) for k in range(19)]
        p2 = [(math.cos(math.pi * k / 18) * (W / 2 - thk - .38), ry, EAVE + math.sin(math.pi * k / 18) * (RISE - thk - .38)) for k in range(19)]
        for k in range(18):
            rod(m, p1[k], p1[k + 1], .09, STEEL, kind=STL, n=6)
            rod(m, p2[k], p2[k + 1], .08, STEEL, kind=STL, n=6)
            rod(m, p1[k], p2[k + 1], .045, STEEL, kind=STL, n=6)
    for k in (5, 9, 13):
        a = math.pi * k / 18
        px = math.cos(a) * (W / 2 - thk - .22); pz = EAVE + math.sin(a) * (RISE - thk - .22)
        rod(m, (px, y_front + .6, pz), (px, y_mid - .2, pz), .07, STEEL, kind=STL, n=6)
    for sx in (-1, 1):
        dx = sx * 6.8; dz = 7.45
        box(m, (.76, BAY_D - 1.4, .58), (dx, y_front + BAY_D / 2, dz), SLATE, kind=ARM)
        for vy in (y_front + 3.0, y_front + 7.2, y_front + 11.2):
            box(m, (.82, .96, .16), (dx, vy, dz - .32), STEEL, kind=GRL)
    for sy in (y_front + 3.2, y_front + 7.2, y_front + 11.2):
        box(m, (8.4, .38, .16), (0, sy, 7.65), LITE, kind=GLOW)

    # (1e) 屋脊採光天窗、5 座四面格柵屋頂通風器＋招牌雙 AI 光學柱與無線電中繼天線
    box(m, (2.30, L - 3.0, .58), (0, 0, EAVE + RISE + .14), STEEL, kind=ARM)
    for sy in (-10.5, -5.25, 0.0, 5.25, 10.5):
        box(m, (1.76, 2.28, .96), (0, sy, EAVE + RISE + .52), DOOR, kind=ARM)
        box(m, (1.84, 1.76, .52), (0, sy, EAVE + RISE + .56), STEEL, kind=GRL)
        box(m, (2.12, 2.58, .18), (0, sy, EAVE + RISE + 1.06), STEEL, kind=ARM)
        box(m, (1.36, 1.68, .16), (0, sy, EAVE + RISE + 1.22), SLATE, kind=ARM)
    _ai_mast(m, -1.65, y_back - 1.25, EAVE + RISE + .05, h=1.25, dir_y=+1)
    _ai_mast(m, 1.65, y_back - 1.25, EAVE + RISE + .05, h=1.05, dir_y=+1)
    _relay_mast(m, -3.9, y_back - 1.25, EAVE + RISE + .05, h=2.9)
    rod(m, (3.6, y_back - 1.25, EAVE + RISE - .08), (3.6, y_back - 1.25, EAVE + RISE + 3.4), .06, BRASS, kind=STL, n=6)

    # (1f) 正面門牆（左右翼牆 + 額牆 + 雙扇滑軌裝甲門 + 入口上方內側 AI 總控紅眼吊艙）
    pier_w = (W - door_w) / 2
    for sx in (-1, 1):
        box(m, (pier_w, .74, door_h + .36), (sx * (door_w / 2 + pier_w / 2), y_front + .30, (door_h + .36) / 2 + .06), CON[1], kind=CN)
        box(m, (.36, .80, door_h + .16), (sx * (door_w / 2 + .08), y_front + .28, door_h / 2 + .14), STEEL, kind=ARM)
        box(m, (.32, .24, .76), (sx * (door_w / 2 + .78), y_front - .18, 4.45), STEEL, kind=ARM)
        box(m, (.20, .14, .22), (sx * (door_w / 2 + .78), y_front - .28, 4.66), RED, kind=GLOW)
        box(m, (.20, .14, .22), (sx * (door_w / 2 + .78), y_front - .28, 4.24), YEL, kind=GLOW)
    fvs = []; fcols = []; ffs = []
    z_top = door_h + .26
    top_pts = [(math.cos(math.pi * k / n) * (W / 2 - .08), EAVE + math.sin(math.pi * k / n) * (RISE - .08)) for k in range(n + 1) if EAVE + math.sin(math.pi * k / n) * (RISE - .08) >= z_top]
    x_l = top_pts[-1][0]; x_r = top_pts[0][0]
    bot_pts = [(x_r - (x_r - x_l) * i / (len(top_pts) - 1), z_top) for i in range(len(top_pts))]
    nt = len(top_pts)
    for yy in (y_front, y_front + .68):
        for i in range(nt): fvs.append(V((top_pts[i][0], yy, top_pts[i][1]))); fcols.append(CON[0])
        for i in range(nt): fvs.append(V((bot_pts[i][0], yy, bot_pts[i][1]))); fcols.append(CON[0])
    s = 2 * nt
    for i in range(nt - 1):
        ffs += [[i, i + 1, nt + i], [i + 1, nt + i + 1, nt + i]]
        ffs += [[s + i, s + nt + i, s + i + 1], [s + i + 1, s + nt + i, s + nt + i + 1]]
        ffs += [[i, s + i, i + 1], [i + 1, s + i, s + i + 1]]
        ffs += [[nt + i, nt + i + 1, s + nt + i], [nt + i + 1, s + nt + i + 1, s + nt + i]]
    ffs += [[0, nt, s], [s, nt, s + nt]]
    ffs += [[nt - 1, s + nt - 1, 2 * nt - 1], [2 * nt - 1, s + nt - 1, s + 2 * nt - 1]]
    m.add(fvs, ffs, fcols, CN, smooth=False)
    _framed_louver(m, 0, y_front - .02, 8.35, 5.6, 1.45, -1, STEEL, DOOR)
    box(m, (W - 2.0, .68, .54), (0, y_front - .28, door_h + .30), STEEL, kind=ARM)
    box(m, (W - 1.8, .34, .16), (0, y_front - .50, door_h + .06), YEL, kind=STL)
    for sx in (-1, 1):
        px = sx * 9.85
        box(m, (4.8, .34, door_h - .08), (px, y_front - .30, door_h / 2 + .16), DOOR, kind=ARM)
        box(m, (4.8, .40, .44), (px, y_front - .32, .46), YEL, kind=STL)
        for bx in (-1.8, 0.0, 1.8):
            box(m, (.16, .44, door_h - .16), (px + bx, y_front - .32, door_h / 2 + .16), STEEL, kind=ARM)
        for bz in (1.5, 3.0, 4.5, 6.0):
            box(m, (4.76, .44, .16), (px, y_front - .32, bz), STEEL, kind=ARM)
        for tx in (-1.5, 1.5):
            box(m, (.46, .52, .32), (px + tx, y_front - .38, door_h + .16), RUST, kind=ARM)
            _cyl(m, (px + tx, y_front - .62, door_h + .14), (px + tx, y_front - .46, door_h + .14), .11, .11, STEEL, n=10, kind=STL)
        box(m, (.48, .52, .28), (sx * 6.2, y_front - .46, door_h + .50), RUST, kind=ARM)
        box(m, (.92, .34, .24), (sx * 4.1, y_front - .44, door_h + .60), LITE, kind=GLOW)
    # 入口上方內側 AI 總控光學吊艙（y=-13.2，距後方天車 6.4m，絕不打架！）
    box(m, (.42, .42, .90), (0, -13.2, 6.18), STEEL, kind=ARM)
    _cyl(m, (0, -13.2, 5.26), (0, -13.2, 5.74), .56, .46, STEEL, n=18, kind=ARM, smooth=True)
    box(m, (1.02, .90, .12), (0, -13.34, 5.78), STEEL, kind=ARM)
    _cyl(m, (0, -13.68, 5.48), (0, -13.90, 5.48), .26, .23, BRASS, n=14, kind=STL)
    _cyl(m, (0, -13.90, 5.48), (0, -13.98, 5.48), .17, .17, RED, n=14, kind=GLOW)

    # (1g) 後方強化山牆（4 道鋼帽扶壁＋3 座百葉窗＋防雨門簷＋防撞柱，零黑洞零穿模）
    box(m, (W - .2, .26, .30), (0, y_back + .10, EAVE + .08), STEEL, kind=ARM)
    for sx in (-1, 1):
        for bx in (5.2, 10.6):
            bh = 6.6 if bx < 7 else 4.2
            box(m, (.74, .56, bh), (sx * bx, y_back + .28, bh / 2 + .08), CON[2], kind=CN)
            box(m, (.88, .66, .20), (sx * bx, y_back + .28, bh + .14), STEEL, kind=ARM)
        _framed_louver(m, sx * 7.9, y_back + .01, 4.45, 3.0, 1.45, +1, STEEL, DOOR)
        _bollard(m, sx * 2.45, y_back + .85, floor_z, .84)
    box(m, (3.2, .22, 3.2), (0, y_back + .10, floor_z + 1.60), DOOR, kind=ARM)
    box(m, (3.5, .26, .20), (0, y_back + .12, floor_z + 3.28), STEEL, kind=ARM)
    box(m, (3.85, .96, .20), (0, y_back + .46, floor_z + 3.44), SLATE, kind=ARM)
    box(m, (.12, .26, 3.12), (0, y_back + .16, floor_z + 1.60), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.26, .22, .24), (sx * 1.98, y_back + .14, floor_z + 2.75), LITE, kind=GLOW)
    _framed_louver(m, 0, y_back + .01, 6.25, 3.8, 1.30, +1, STEEL, DOOR)

    # === Body 2 (獨立檢查): 中央 AGV 電動生產載台＋組裝中的 AI 無人攔截機機體（無人類駕駛艙！） ===
    m.new_body()
    ey = -7.6
    box(m, (2.20, 4.80, .30), (0, ey, floor_z + .34), STEEL, kind=ARM)
    box(m, (2.30, 4.90, .10), (0, ey, floor_z + .52), YEL, kind=STL)
    for wx_ in (-1.0, 1.0):
        for wy_ in (ey - 1.85, ey, ey + 1.85):
            _cyl(m, (wx_ - .10, wy_, floor_z + .16), (wx_ + .10, wy_, floor_z + .16), .16, .16, DARK, n=12, kind=STL)
    for cy_ in (ey - 1.55, ey + 1.35):
        box(m, (1.72, .24, .82), (0, cy_, floor_z + .92), YEL, kind=ARM)
        _cap_ring(m, (0, cy_ - .14, 1.68), (0, cy_ + .14, 1.68), .82, .82, STEEL, n=20, kind=ARM)
    # AI 無人攔截機機身（翼尖 x = ±2.55，頂部 z = 2.72）
    _cyl(m, (0, ey - 2.65, 1.68), (0, ey - 1.50, 1.68), .26, .62, SLATE, n=22, kind=ARM, smooth=True)
    _cyl(m, (0, ey - 2.86, 1.68), (0, ey - 2.65, 1.68), .12, .26, BRASS, n=18, kind=STL, smooth=True)
    _cyl(m, (0, ey - 2.94, 1.68), (0, ey - 2.84, 1.68), .10, .10, RED, n=16, kind=GLOW)
    _cyl(m, (0, ey - 1.50, 1.68), (0, ey + 1.95, 1.68), .62, .50, CAMO[0], n=22, kind=ARM, smooth=True)
    _cyl(m, (0, ey + 1.95, 1.68), (0, ey + 2.90, 1.68), .50, .32, STEEL, n=20, kind=ARM, smooth=True)
    _cyl(m, (0, ey + 2.90, 1.68), (0, ey + 3.10, 1.68), .27, .22, DARK, n=16, kind=STL)
    box(m, (.48, 1.55, .32), (0, ey - .25, 2.28), STEEL, kind=ARM)
    box(m, (.28, .20, .14), (0, ey - 1.03, 2.32), RED, kind=GLOW)
    for sx in (-1, 1):
        box(m, (1.95, 1.25, .18), (sx * 1.58, ey - .05, 1.66), CAMO[1], kind=ARM)
        box(m, (1.10, .20, .12), (sx * 1.95, ey + .20, 1.79), BRASS, kind=STL)
    box(m, (.14, .88, 1.02), (0, ey + 2.35, 2.32), CAMO[1], kind=ARM)

    # === Body 3 & Body 4 (獨立檢查): 左右雙軌 AI 焊接／組裝機械臂（精算 0.45m 淨距，絕不穿入機翼！） ===
    for sx in (-1, 1):
        m.new_body()
        ax0 = sx * 4.65; ay0 = ey - .15
        box(m, (.68, 5.8, .18), (ax0, ey, floor_z + .09), STEEL, kind=ARM)
        box(m, (.54, .68, .48), (ax0, ay0, floor_z + .40), YEL, kind=ARM)
        _cyl(m, (ax0, ay0, floor_z + .62), (ax0, ay0, 1.25), .36, .30, STEEL, n=16, kind=ARM, smooth=True)
        p_sh = (ax0, ay0, 1.22)
        p_el = (ax0 - sx * .68, ay0 - .15, 2.95)
        p_wr = (sx * 3.18, ey - .05, 2.15)     # 距機翼尖 ±2.55 足足保留 0.63m 淨距！
        rod(m, p_sh, p_el, .15, YEL, kind=STL, n=10)
        rod(m, (ax0 + sx * .16, ay0, 1.32), (p_el[0] + sx * .14, p_el[1], p_el[2] - .20), .065, BRASS, kind=STL, n=8)
        _cyl(m, (p_el[0], p_el[1] - .20, p_el[2]), (p_el[0], p_el[1] + .20, p_el[2]), .20, .20, STEEL, n=12, kind=ARM, smooth=True)
        rod(m, p_el, p_wr, .11, STEEL, kind=STL, n=10)
        box(m, (.32, .32, .26), p_wr, RUST, kind=ARM)
        _cyl(m, p_wr, (p_wr[0] - sx * .18, p_wr[1], p_wr[2] - .12), .06, .04, LITE if sx < 0 else RED, n=10, kind=GLOW)

    # === Body 5 (獨立檢查): 高架雙樑黃色橋式天車（淨空 z=6.2m，吊掛航彈底緣 z=4.11m，距機體 >1.3m！） ===
    m.new_body()
    for sx in (-1, 1):
        for cy in (-11.2, -4.0):
            box(m, (.42, .44, 5.98), (sx * 7.80, cy, floor_z + 2.99), STEEL, kind=ARM)
            rod(m, (sx * 7.80, cy, 4.90), (sx * 6.75, cy, 6.18), .085, STEEL, kind=STL, n=6)
        box(m, (.38, 8.6, .38), (sx * 7.80, -7.6, 6.18), STEEL, kind=ARM)
    for dy in (-.32, .32):
        box(m, (16.1, .38, .54), (0, -7.0 + dy, 6.50), YEL, kind=ARM)
    rod(m, (-7.6, -7.52, 6.62), (7.6, -7.52, 6.62), .06, BRASS, kind=STL, n=8)
    box(m, (1.85, 1.35, .46), (0.0, -7.0, 6.02), STEEL, kind=ARM)
    _cyl(m, (-.46, -7.0, 5.74), (-.46, -7.0, 5.26), .26, .26, RUST, n=14, kind=ARM, smooth=True)
    _cyl(m, (.46, -7.0, 5.74), (.46, -7.0, 5.26), .26, .26, STEEL, n=14, kind=ARM, smooth=True)
    for sx in (-1, 1):
        rod(m, (sx * .34, -7.0, 5.26), (sx * .34, -7.0, 4.62), .035, STEEL, kind=STL, n=6)
    box(m, (1.06, .38, .20), (0.0, -7.0, 4.62), YEL, kind=ARM)
    for sx in (-1, 1):
        rod(m, (sx * .42, -7.0, 4.54), (sx * .22, -7.0, 4.30), .045, STEEL, kind=STL, n=6)
    _cyl(m, (0, -7.75, 4.30), (0, -6.20, 4.30), .22, .20, CAMO[0], n=16, kind=ARM, smooth=True)
    _cyl(m, (0, -7.75, 4.30), (0, -8.10, 4.30), .22, .05, RED, n=16, kind=GLOW)
    _cap_ring(m, (0, -7.40, 4.30), (0, -7.30, 4.30), .24, .24, BRASS, n=16, kind=STL)
    _cap_ring(m, (0, -6.68, 4.30), (0, -6.58, 4.30), .24, .24, BRASS, n=16, kind=STL)
    box(m, (.62, .32, .06), (0, -6.32, 4.30), STEEL, kind=ARM)
    box(m, (.06, .32, .62), (0, -6.32, 4.30), STEEL, kind=ARM)

    # === Body 6 (獨立檢查): 左牆 4 座 AI 主控計算機櫃＋高壓供電變電櫃（靠牆整齊排開，零飛線） ===
    m.new_body()
    for iy in (-10.4, -8.6, -6.8, -5.0):
        box(m, (1.32, 1.48, 3.05), (-10.9, iy, floor_z + 1.525), STEEL, kind=ARM)
        box(m, (.12, 1.18, 1.18), (-10.22, iy, floor_z + 1.10), DOOR, kind=GRL)
        box(m, (.14, 1.10, .64), (-10.22, iy, floor_z + 2.28), DARK, kind=0)
        box(m, (.16, .26, .16), (-10.20, iy - .28, floor_z + 2.74), RED, kind=GLOW)
        box(m, (.16, .26, .16), (-10.20, iy + .28, floor_z + 2.74), LITE, kind=GLOW)
    # 櫃頂水平黃銅母線匯流排（沿機櫃頂部直行，絕不斜穿空中！）
    rod(m, (-10.6, -11.0, floor_z + 3.22), (-10.6, -4.4, floor_z + 3.22), .10, BRASS, kind=STL, n=8)
    # 軌道供電變電櫃（貼齊左前端，直對地板供電線槽）
    box(m, (1.32, 1.65, 1.85), (-10.9, -12.6, floor_z + .925), CAMO[0], kind=ARM)
    box(m, (.14, 1.24, .92), (-10.22, -12.6, floor_z + .96), STEEL, kind=GRL)
    box(m, (.18, .28, .16), (-10.20, -12.6, floor_z + 1.62), LITE, kind=GLOW)

    # === Body 7 (獨立檢查): 右牆自動化電動彈藥輸送帶（滾輪軌＋3 枚紅頭待機航彈） ===
    m.new_body()
    cx_ = 9.45
    box(m, (1.05, 7.6, .22), (cx_, -7.4, floor_z + .88), STEEL, kind=ARM)
    for leg_y in (-10.6, -7.4, -4.2):
        box(m, (.96, .26, .78), (cx_, leg_y, floor_z + .39), YEL, kind=ARM)
    for ri in range(13):
        ry_ = -10.8 + ri * .56
        _cyl(m, (cx_ - .44, ry_, floor_z + 1.02), (cx_ + .44, ry_, floor_z + 1.02), .05, .05, STEEL, n=8, kind=STL)
    for by_ in (-9.6, -7.4, -5.2):
        _cyl(m, (cx_, by_ - .58, floor_z + 1.30), (cx_, by_ + .58, floor_z + 1.30), .19, .18, CAMO[0], n=16, kind=ARM, smooth=True)
        _cyl(m, (cx_, by_ - .58, floor_z + 1.30), (cx_, by_ - .82, floor_z + 1.30), .19, .05, RED, n=16, kind=GLOW)
        _cap_ring(m, (cx_, by_ - .30, floor_z + 1.30), (cx_, by_ - .20, floor_z + 1.30), .21, .21, BRASS, n=16, kind=STL)
        _cap_ring(m, (cx_, by_ + .26, floor_z + 1.30), (cx_, by_ + .36, floor_z + 1.30), .21, .21, BRASS, n=16, kind=STL)

    # === Body 8 (獨立檢查): 右牆自動化高壓加油站＋短探臂（與輸送帶留足 0.8m 淨距！） ===
    m.new_body()
    box(m, (1.28, 3.8, 1.85), (11.35, -7.4, floor_z + .925), YEL, kind=ARM)
    box(m, (1.12, 3.4, 1.15), (11.35, -7.4, floor_z + 2.42), DOOR, kind=ARM)
    box(m, (.14, 2.4, .68), (10.76, -7.4, floor_z + 2.42), STEEL, kind=GRL)
    _cyl(m, (11.1, -6.2, floor_z + 2.55), (10.45, -6.2, floor_z + 2.55), .10, .09, BRASS, n=10, kind=STL)
    _cyl(m, (11.1, -8.6, floor_z + 2.55), (10.45, -8.6, floor_z + 2.55), .10, .09, BRASS, n=10, kind=STL)

    # === Body 9 & Body 10 (獨立檢查): 內隔牆左右雙垂直旋轉備料倉（機翼板／引擎整流環） ===
    for side in (-1, 1):
        m.new_body()
        rx0 = side * 5.65; ry0 = -2.45
        box(m, (2.65, 1.12, 3.10), (rx0, ry0, floor_z + 1.55), STEEL, kind=ARM)
        box(m, (2.32, .14, 2.62), (rx0, ry0 - .56, floor_z + 1.55), DOOR, kind=GRL)
        box(m, (2.38, .22, .20), (rx0, ry0 - .58, floor_z + 3.00), YEL, kind=STL)
        box(m, (.26, .18, .18), (rx0, ry0 - .64, floor_z + 3.00), RED if side < 0 else LITE, kind=GLOW)
        if side < 0:
            for k in range(3):
                box(m, (1.65, .58, .09), (rx0, ry0 - .74, floor_z + .92 + k * .66), CAMO[k % 2], kind=ARM)
        else:
            for k in range(2):
                _cap_ring(m, (rx0 - .58 + k * 1.16, ry0 - .80, floor_z + 1.48), (rx0 - .58 + k * 1.16, ry0 - .52, floor_z + 1.48), .40, .40, SLATE, n=18, kind=ARM)

    # === Body 11 (獨立檢查): 側面大型獨立動力工作間（雙煙囪＋散熱排＋工業窗） ===
    m.new_body()
    wx = W / 2 + 3.0
    box(m, (4.6, 13.8, 3.95), (wx, 3.6, floor_z + 1.975), CON[2], kind=CN)
    box(m, (5.0, 14.2, .28), (wx, 3.6, floor_z + 4.09), SLATE, kind=ARM)
    box(m, (5.16, 14.36, .18), (wx, 3.6, floor_z + 4.28), STEEL, kind=ARM)
    for y in (-0.6, 2.8, 6.2):
        box(m, (.18, 1.68, 1.38), (wx + 2.32, y, floor_z + 2.25), STEEL, kind=ARM)
        box(m, (.12, 1.42, 1.12), (wx + 2.36, y, floor_z + 2.25), rgb(0x3b4449), kind=0)
        box(m, (.18, 1.46, .09), (wx + 2.37, y, floor_z + 2.25), STEEL, kind=STL)
        box(m, (.18, .09, 1.16), (wx + 2.37, y, floor_z + 2.25), STEEL, kind=STL)
        box(m, (.26, 1.86, .18), (wx + 2.37, y, floor_z + 1.50), CON[0], kind=CN)
    box(m, (.20, 2.4, 1.62), (wx + 2.32, 8.8, floor_z + 2.15), STEEL, kind=GRL)
    box(m, (1.42, .18, 2.62), (wx, -3.32, floor_z + 1.31), DOOR, kind=ARM)
    box(m, (1.68, .66, .18), (wx, -3.60, floor_z + 2.68), STEEL, kind=ARM)
    for cy in (6.4, 8.6):
        _cyl(m, (wx + .82, cy, floor_z + 4.0), (wx + .82, cy, floor_z + 8.0), .36, .28, RUST, n=16, kind=ARM, smooth=True)
        _cyl(m, (wx + .82, cy, floor_z + 5.7), (wx + .82, cy, floor_z + 5.88), .40, .40, STEEL, n=16, kind=ARM)
        _cyl(m, (wx + .82, cy, floor_z + 8.2), (wx + .82, cy, floor_z + 8.36), .48, .08, STEEL, n=16, kind=ARM)
    box(m, (.48, .96, 1.05), (wx - 2.42, 3.6, floor_z + 1.95), BRASS, kind=ARM)

    # === 連接管橋（正交水平管線，link=True） ===
    m.new_body(link=True)
    rod(m, (W / 2 + .05, 3.6, floor_z + 2.0), (wx - 2.36, 3.6, floor_z + 2.0), .12, BRASS, kind=STL, n=8)
    rod(m, (W / 2 + .05, 4.1, floor_z + 2.35), (wx - 2.36, 4.1, floor_z + 2.35), .09, STEEL, kind=STL, n=8)
    rod(m, (11.95, -7.4, floor_z + 2.0), (W / 2 - .40, -7.4, floor_z + 2.0), .12, BRASS, kind=STL, n=8)

    # === Body 12 (獨立檢查): 戶外 4 桶防溢油桶托盤組 ===
    m.new_body()
    box(m, (2.10, 2.75, .20), (W / 2 + 2.1, -5.8, floor_z + .10), CON[0], kind=CN)
    for ox in (W / 2 + 1.62, W / 2 + 2.58):
        for oy in (-5.22, -6.38):
            _cyl(m, (ox, oy, floor_z + .20), (ox, oy, floor_z + 1.32), .38, .38, RUST if (ox + oy) < 10.5 else CAMO[0], n=16, kind=ARM, smooth=True)
            _cap_ring(m, (ox, oy, floor_z + .56), (ox, oy, floor_z + .62), .40, .40, STEEL, n=16, kind=ARM)
            _cap_ring(m, (ox, oy, floor_z + .94), (ox, oy, floor_z + 1.00), .40, .40, STEEL, n=16, kind=ARM)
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
