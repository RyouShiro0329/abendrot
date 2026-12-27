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

CON = [rgb(c) for c in (0x9d9785, 0x8c8776, 0xa8a290)]; STONE = [rgb(c) for c in (0xb8ae98, 0xa99f88, 0xc2b8a0)]
SLATE = rgb(0x50545b); DARK = rgb(0x26241f); STEEL = rgb(0x4b4a46); RUST = rgb(0x6a4a38); WOOD = rgb(0x6b5540)
CAMO = [rgb(c) for c in (0x5a6248, 0x474d3a, 0x6c7050)]; TANK = [rgb(c) for c in (0x6c7f86, 0x596a70)]; SAND = [rgb(c) for c in (0xbba87a, 0xa99669)]
GREY = rgb(0x6c7f86); GLASS = rgb(0x2e3438); RED = rgb(0xe7604a)
STL, WD, CN, CV = 2, 5, 6, 6

def _cyl(m, p0, p1, r0, r1, col, n=14, kind=2, smooth=False, vary=.08):
    """無風車放射陰影的閉合圓柱體：側面與前後端蓋在同一零件內但使用平直法線，邊緣銳利乾淨且零破口。"""
    p0 = V(p0); p1 = V(p1); ax = (p1 - p0).normalized()
    u = ax.cross(V((0, 0, 1)) if abs(ax.z) < .9 else V((1, 0, 0))); u.normalize(); w = ax.cross(u)
    vs = []; fs = []; cols = []
    # 側面頂點
    for k, (p, r) in enumerate(((p0, r0), (p1, r1))):
        for i in range(n):
            t = i / n * math.tau
            vs.append(p + (u * math.cos(t) + w * math.sin(t)) * r)
            cols.append(mul(col, 1.0 - vary * .5 + vary * ((i + k) % 2)))
    for i in range(n):
        a = i; b = (i + 1) % n; fs += [[a, b, b + n], [a, b + n, a + n]]
    # 端蓋（同一 m.add 閉合拓樸，但獨立頂點避免平滑法線拉出風車紋）
    for end_p, end_r, flip in ((p0, r0, True), (p1, r1, False)):
        base = len(vs)
        vs.append(end_p); cols.append(mul(col, .94 if flip else 1.04))
        for i in range(n):
            t = i / n * math.tau
            vs.append(end_p + (u * math.cos(t) + w * math.sin(t)) * end_r)
            cols.append(mul(col, .92 if flip else 1.02))
        for i in range(n):
            a = base + 1 + i; b = base + 1 + (i + 1) % n
            fs.append([base, b, a] if flip else [base, a, b])
    m.add(vs, fs, cols, kind, smooth=False)

def _cap_ring(m, p0, p1, r0, r1, col, n=14, kind=2):
    """閉合斜面收邊環（油槽穹頂法蘭與漆帶）。"""
    _cyl(m, p0, p1, r0, r1, col, n=n, kind=kind, smooth=False, vary=.05)

def _framed_louver(m, cx, y, cz, w, h, face_dir, frame_col, slat_col, kind_f=2, kind_s=2):
    """帶鋼框與百葉斜板的通風窗（取代假黑洞）。face_dir=+1 朝 +y（後方），-1 朝 -y（前方）。"""
    fd = face_dir
    box(m, (w, .14, h), (cx, y + fd * .04, cz), frame_col, kind=kind_f)
    # 內凹灰底板（不是純黑）
    box(m, (w - .24, .10, h - .22), (cx, y + fd * .07, cz), rgb(0x3a3d40), kind=0)
    # 四邊窗框
    box(m, (w + .10, .18, .12), (cx, y + fd * .08, cz + h / 2), frame_col, kind=kind_f)
    box(m, (w + .10, .18, .12), (cx, y + fd * .08, cz - h / 2), frame_col, kind=kind_f)
    for sx in (-1, 1):
        box(m, (.12, .18, h), (cx + sx * w / 2, y + fd * .08, cz), frame_col, kind=kind_f)
    # 水平百葉片
    ns = max(3, int(h / .24))
    for i in range(ns):
        sz = cz - h / 2 + .20 + i * (h - .40) / max(1, ns - 1)
        box(m, (w - .22, .14, .06), (cx, y + fd * .10, sz), slat_col, kind=kind_s)

def hangar():
    """拱頂機庫（重做）：寬 18、深 21、頂高 8.0。真正 9.2m 內凹機庫空間（不再用假黑板擋門）、內部鋼骨拱肋與牽引軌道、黃色自動化天車與雙軸機械維修臂、AI 紅眼感測器吊艙、左牆自動化控制機櫃與黃銅電纜管、右牆自動加油掛載座、半開淺灰綠肋板推拉門＋頂/底導軌與照明燈；後方重做成無漏洞混凝土山牆＋鋼框百葉通風窗＋防雨門簷＋對齊扶壁。"""
    m = Model('flugzeughalle_hull'); W, L, EAVE, RISE, n = 18.0, 21.0, 2.2, 5.6, 16
    YEL = rgb(0xc8a43e); LITE = rgb(0xf6d87e); DOOR = rgb(0x5c6457); BRASS = rgb(0xb89642)
    IN_WALL = rgb(0x6e6c62); BAY_FLOOR = rgb(0x7c796e); BAY_D = 9.2
    y_front = -L / 2          # -10.5
    y_mid = y_front + BAY_D   # -1.3（內部隔牆位置）
    y_back = L / 2            # +10.5
    door_w = 11.2; door_h = 4.65; thk = 0.65

    # === 1. 機坪混凝土底座、黃色警示線與牽引軌道 ===
    box(m, (W + 1.4, L + 1.4, .44), (0, 0, -.04), CON[1], kind=CN)
    box(m, (W + 1.6, .34, .18), (0, y_front - .55, .19), CON[0], kind=CN)
    # 內凹機庫地坪（略淺混凝土）＋進庫雙導軌＋黃色警戒線
    box(m, (W - 1.2, BAY_D + .6, .08), (0, y_front + BAY_D / 2, .19), BAY_FLOOR, kind=CN)
    for sx in (-1, 1):
        box(m, (.22, 8.6, .05), (sx * 5.2, y_front + 4.0, .22), YEL, kind=CN)
        box(m, (.18, 8.8, .06), (sx * 2.1, y_front + 4.0, .22), STEEL, kind=STL)
    # 入口橫向黃黑警戒條
    for i in range(9):
        bx = -4.8 + i * 1.2
        box(m, (.72, .28, .05), (bx, y_front + .08, .22), YEL if i % 2 == 0 else DARK, kind=CN)
    m.links.add(m.body); m.new_body()

    # === 2. 後半段實體拱頂外殼（y_mid ~ y_back，閉合無破口） ===
    vs = []; cols = []; fs = []
    for ky, y in enumerate((y_mid, y_back)):
        for k in range(n + 1):
            a = math.pi * k / n
            vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(CAMO[(k * 2 // 3 + (0 if k < n / 2 else 1)) % 3])
    for k in range(n):
        fs += [[k, n + 1 + k, k + 1], [k + 1, n + 1 + k, n + 2 + k]]
    c0, c1 = 2 * n + 2, 2 * n + 3
    vs.append(V((0, y_mid, EAVE))); cols.append(CON[0])
    vs.append(V((0, y_back, EAVE))); cols.append(CON[0])
    fs += [[0, c0, c1], [0, c1, n + 1], [c0, n, 2 * n + 1], [c0, 2 * n + 1, c1]]
    # 前後山牆（獨立頂點避免放射陰影，放同一 m.add 保持閉合）
    for ky, y in enumerate((y_mid, y_back)):
        base = len(vs)
        vs.append(V((0, y, EAVE))); cols.append(IN_WALL if ky == 0 else CON[0])
        for k in range(n + 1):
            a = math.pi * k / n
            vs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            cols.append(IN_WALL if ky == 0 else CON[k % 2])
        for k in range(n):
            fs.append([base, base + 1 + k, base + 2 + k] if ky == 0 else [base, base + 2 + k, base + 1 + k])
    m.add(vs, fs, cols, CV, smooth=False)
    # 後半段實體下部牆體（y_mid ~ y_back，z=0..EAVE）
    box(m, (W - .08, y_back - y_mid, EAVE + .24), (0, (y_mid + y_back) / 2, EAVE / 2 + .06), CON[0], kind=CN)
    # 內部隔牆下半部（寬 13.0 嚴格收在拱頂弧內不穿出屋頂；面向機庫開口＋中央裝甲內門）
    box(m, (13.0, .35, EAVE + 2.6), (0, y_mid - .18, (EAVE + 2.6) / 2 + .18), IN_WALL, kind=CN)
    box(m, (3.2, .22, 3.0), (0, y_mid - .38, 1.70), DOOR, kind=STL)
    box(m, (3.4, .28, .22), (0, y_mid - .40, 3.25), STEEL, kind=STL)
    box(m, (.55, .18, .20), (-1.9, y_mid - .40, 2.55), YEL, kind=STL)
    box(m, (.55, .18, .20), (1.9, y_mid - .40, 2.55), YEL, kind=STL)

    # === 3. 前半段空心厚拱頂殼（y_front ~ y_mid，真正鏤空出 9.2m 內部空間） ===
    hvs = []; hcols = []; hfs = []
    # 每圈 2*(n+1) 點：外弧 0..n，內弧 n+1..2n+1
    def _ring(y):
        b = len(hvs)
        for k in range(n + 1):
            a = math.pi * k / n
            hvs.append(V((math.cos(a) * W / 2, y, EAVE + math.sin(a) * RISE)))
            hcols.append(CAMO[(k * 2 // 3 + (0 if k < n / 2 else 1)) % 3])
        for k in range(n + 1):
            a = math.pi * k / n
            hvs.append(V((math.cos(a) * (W / 2 - thk), y, EAVE + math.sin(a) * (RISE - thk))))
            hcols.append(IN_WALL)
        return b
    r0 = _ring(y_front)
    r1 = _ring(y_mid)
    off = n + 1
    for k in range(n):
        # 外殼
        hfs += [[r0 + k, r1 + k, r0 + k + 1], [r0 + k + 1, r1 + k, r1 + k + 1]]
        # 內殼（法線朝內空間）
        hfs += [[r0 + off + k, r0 + off + k + 1, r1 + off + k], [r0 + off + k + 1, r1 + off + k + 1, r1 + off + k]]
        # 前端面
        hfs += [[r0 + k, r0 + k + 1, r0 + off + k], [r0 + k + 1, r0 + off + k + 1, r0 + off + k]]
        # 後端面
        hfs += [[r1 + k, r1 + off + k, r1 + k + 1], [r1 + k + 1, r1 + off + k, r1 + off + k + 1]]
    # 兩側底緣封口
    hfs += [[r0, r0 + off, r1], [r1, r0 + off, r1 + off]]
    hfs += [[r0 + n, r1 + n, r0 + off + n], [r1 + n, r1 + off + n, r0 + off + n]]
    m.add(hvs, hfs, hcols, CV, smooth=False)

    # 兩側矮牆與混凝土扶壁柱（全棟統一對齊）
    for sx in (-1, 1):
        box(m, (.65, L, EAVE + .25), (sx * (W / 2 - .32), 0, EAVE / 2 + .06), CON[0], kind=CN)
        for ry in (-9.0, -4.5, 0.0, 4.5, 9.0):
            box(m, (.42, .62, EAVE + .38), (sx * (W / 2 + .18), ry, EAVE / 2 + .06), CON[2], kind=CN)
    # 外露弧形鋼筋拱肋（每 4.5 公尺一道）
    for ry in (-9.0, -4.5, 0.0, 4.5, 9.0):
        pts = [(math.cos(math.pi * k / 12) * (W / 2 + .10), ry, EAVE + math.sin(math.pi * k / 12) * (RISE + .12)) for k in range(13)]
        for k in range(12):
            rod(m, pts[k], pts[k + 1], .13, STEEL, kind=STL, n=5)
    # 內部鋼骨拱肋（在開放機庫內清楚可見）
    for ry in (-7.2, -4.2):
        pts = [(math.cos(math.pi * k / 10) * (W / 2 - thk - .12), ry, EAVE + math.sin(math.pi * k / 10) * (RISE - thk - .12)) for k in range(11)]
        for k in range(10):
            rod(m, pts[k], pts[k + 1], .14, STEEL, kind=STL, n=5)

    # 屋脊採光天窗、三座百葉通風器
    box(m, (1.8, L - 3.0, .48), (0, 0, EAVE + RISE + .14), STEEL, kind=STL)
    for y in (-6.5, 0.0, 6.5):
        box(m, (1.35, 1.85, .82), (0, y, EAVE + RISE + .44), DOOR, kind=STL)
        box(m, (1.60, 2.05, .14), (0, y, EAVE + RISE + .90), STEEL, kind=STL)

    # === 4. 正面門牆（左右實牆 + 上方半圓額牆，中央真正開口無黑板） ===
    # 左右門柱牆（x = ±(door_w/2 .. W/2 - 0.1)）
    pier_w = (W - door_w) / 2
    for sx in (-1, 1):
        box(m, (pier_w, .60, door_h + .30), (sx * (door_w / 2 + pier_w / 2), y_front + .24, (door_h + .30) / 2 + .06), CON[1], kind=CN)
        # 門洞垂直鋼框
        box(m, (.28, .66, door_h + .10), (sx * (door_w / 2 + .06), y_front + .22, door_h / 2 + .12), STEEL, kind=STL)
    # 門楣上方實牆（用梯形/扇形填補 door_h ~ 拱頂內弧，讓正面像真實裝甲機庫）
    fvs = []; fcols = []; ffs = []
    # 上緣沿拱頂（k=0..n，只取高於 door_h 的部分）
    z_top = door_h + .22
    top_pts = []
    for k in range(n + 1):
        a = math.pi * k / n
        px = math.cos(a) * (W / 2 - .08)
        pz = EAVE + math.sin(a) * (RISE - .08)
        if pz >= z_top:
            top_pts.append((px, pz))
    # 建前額牆薄盒（厚度 0.55，從 y_front 到 y_front + 0.55）
    x_l = top_pts[-1][0]; x_r = top_pts[0][0]
    bot_pts = [(x_r - (x_r - x_l) * i / (len(top_pts) - 1), z_top) for i in range(len(top_pts))]
    nt = len(top_pts)
    for ky, yy in enumerate((y_front, y_front + .55)):
        for i in range(nt):
            fvs.append(V((top_pts[i][0], yy, top_pts[i][1]))); fcols.append(CON[i % 2])
        for i in range(nt):
            fvs.append(V((bot_pts[i][0], yy, bot_pts[i][1]))); fcols.append(CON[0])
    s = 2 * nt
    for i in range(nt - 1):
        # 前面
        ffs += [[i, i + 1, nt + i], [i + 1, nt + i + 1, nt + i]]
        # 後面
        ffs += [[s + i, s + nt + i, s + i + 1], [s + i + 1, s + nt + i, s + nt + i + 1]]
        # 上緣與下緣
        ffs += [[i, s + i, i + 1], [i + 1, s + i, s + i + 1]]
        ffs += [[nt + i, nt + i + 1, s + nt + i], [nt + i + 1, s + nt + i + 1, s + nt + i]]
    ffs += [[0, nt, s], [s, nt, s + nt]]
    ffs += [[nt - 1, s + nt - 1, 2 * nt - 1], [2 * nt - 1, s + nt - 1, s + 2 * nt - 1]]
    m.add(fvs, ffs, fcols, CN, smooth=False)
    # 額牆中央上方鋼製通風百葉＋鋼製門楣導軌箱＋兩盞工作燈
    _framed_louver(m, 0, y_front - .02, 6.05, 3.4, 1.05, -1, STEEL, DOOR)
    box(m, (W - .8, .55, .44), (0, y_front - .22, door_h + .22), STEEL, kind=STL)
    box(m, (W - .6, .26, .14), (0, y_front - .40, door_h + .02), YEL, kind=STL)
    for sx in (-1, 1):
        # 兩扇半開淺灰綠加強肋推拉門（清楚停在兩側，露出整個內部空間）
        px = sx * 5.85
        box(m, (3.4, .28, door_h - .10), (px, y_front - .26, door_h / 2 + .14), DOOR, kind=STL)
        box(m, (3.4, .32, .36), (px, y_front - .28, .44), YEL, kind=STL)
        for bx in (-1.2, 0.0, 1.2):
            box(m, (.12, .36, door_h - .18), (px + bx, y_front - .28, door_h / 2 + .14), STEEL, kind=STL)
        for bz in (1.4, 2.75, 4.05):
            box(m, (3.35, .36, .12), (px, y_front - .28, bz), STEEL, kind=STL)
        # 門楣照明燈具
        box(m, (.42, .44, .24), (sx * 4.3, y_front - .38, door_h + .40), RUST, kind=STL)
        box(m, (.62, .26, .20), (sx * 2.8, y_front - .36, door_h + .48), LITE, kind=3)

    # === 5. 機庫內部自動化 AI 接管與維修系統（從正面大門清晰可見！） ===
    m.new_body(link=True)
    # (a) 黃色自動化天車橫樑與兩側鋼柱軌道
    for sx in (-1, 1):
        box(m, (.28, .30, 4.05), (sx * 5.25, y_front + 2.8, 2.22), STEEL, kind=STL)
        box(m, (.26, 7.6, .26), (sx * 5.25, y_front + 4.9, 4.20), STEEL, kind=STL)
    box(m, (10.9, .46, .42), (0, y_front + 2.8, 4.25), YEL, kind=STL)
    # 天車行走台車與雙軸機械維修臂
    box(m, (1.15, .82, .34), (1.35, y_front + 2.8, 3.92), STEEL, kind=STL)
    _cyl(m, (1.35, y_front + 2.8, 3.75), (1.35, y_front + 2.8, 3.25), .20, .20, RUST, n=8, kind=STL, smooth=False)
    rod(m, (1.35, y_front + 2.8, 3.25), (.55, y_front + 2.15, 2.45), .12, YEL, kind=STL, n=6)
    rod(m, (.55, y_front + 2.15, 2.45), (-.15, y_front + 1.85, 2.10), .09, STEEL, kind=STL, n=6)
    box(m, (.36, .36, .26), (-.15, y_front + 1.85, 2.05), RUST, kind=STL)
    # (b) 入口上方中央懸掛式 AI 光學／追蹤感測吊艙（紅眼鏡頭）
    box(m, (.30, .30, .75), (0, y_front + 1.35, 4.55), STEEL, kind=STL)
    _cyl(m, (0, y_front + 1.35, 3.92), (0, y_front + 1.35, 4.26), .46, .38, STEEL, n=8, kind=STL, smooth=False)
    _cyl(m, (0, y_front + 1.00, 4.06), (0, y_front + .84, 4.06), .20, .18, BRASS, n=8, kind=STL, smooth=False)
    _cyl(m, (0, y_front + .84, 4.06), (0, y_front + .76, 4.06), .13, .13, RED, n=8, kind=3, smooth=False)
    # (c) 機庫內照明燈排（沿拱頂內側兩條暖白燈帶）
    for sy in (y_front + 2.2, y_front + 5.6):
        box(m, (5.2, .32, .16), (0, sy, 4.62), LITE, kind=3)
    # (d) 左牆 AI 控制機櫃與黃銅控制線管（清楚連往天車與感測器）
    for iy in (y_front + 3.6, y_front + 5.1, y_front + 6.6):
        box(m, (.95, 1.25, 2.45), (-4.45, iy, 1.42), STEEL, kind=STL)
        box(m, (.12, .92, .45), (-3.95, iy, 2.05), DARK, kind=0)
        box(m, (.14, .22, .16), (-3.92, iy - .22, 2.38), RED, kind=3)
        box(m, (.14, .22, .16), (-3.92, iy + .22, 2.38), LITE, kind=3)
    rod(m, (-4.2, y_front + 3.6, 2.68), (-4.2, y_front + 1.35, 4.22), .09, BRASS, kind=STL, n=6)
    rod(m, (-4.2, y_front + 1.35, 4.22), (-.32, y_front + 1.35, 4.22), .08, BRASS, kind=STL, n=6)
    # (e) 右牆自動加油與掛載基座＋短懸臂（接往側面動力間）
    box(m, (1.15, 2.4, 1.35), (4.25, y_front + 4.4, .88), YEL, kind=STL)
    box(m, (.95, 2.1, .92), (4.25, y_front + 4.4, 1.98), DOOR, kind=STL)
    rod(m, (4.0, y_front + 3.6, 2.15), (3.1, y_front + 2.7, 2.40), .09, BRASS, kind=STL, n=6)
    rod(m, (4.8, y_front + 4.4, 1.85), (W / 2 - .35, y_front + 4.4, 1.85), .10, BRASS, kind=STL, n=6)

    # === 6. 後方山牆（重新設計：對齊扶壁、鋼框百葉窗、防雨門簷、零黑洞零穿模） ===
    # 鋼製水平腰線
    box(m, (W - .2, .20, .24), (0, y_back + .08, EAVE + .08), STEEL, kind=STL)
    # 左右鋼筋混凝土扶壁柱（x = ±3.8，與百葉窗完全錯開不重疊！）
    for sx in (-1, 1):
        box(m, (.62, .48, 4.85), (sx * 3.8, y_back + .24, 2.52), CON[2], kind=CN)
        box(m, (.70, .54, .18), (sx * 3.8, y_back + .25, 4.98), CON[0], kind=CN)
        # 鋼框百葉高窗（移到 x = ±6.15，遠離扶壁柱，有完整灰框與百葉片）
        _framed_louver(m, sx * 6.05, y_back + .01, 3.45, 2.15, 1.05, +1, STEEL, DOOR)
    # 中央雙開裝甲檢修門＋鋼框＋防雨簷篷
    box(m, (2.35, .16, 2.45), (0, y_back + .08, 1.38), DOOR, kind=STL)
    box(m, (2.55, .20, .14), (0, y_back + .10, 2.66), STEEL, kind=STL)
    box(m, (2.75, .72, .16), (0, y_back + .36, 2.80), SLATE, kind=STL)
    box(m, (.08, .18, 2.38), (0, y_back + .14, 1.38), STEEL, kind=STL)
    for sx in (-1, 1):
        box(m, (.22, .18, .22), (sx * 1.45, y_back + .12, 2.30), LITE, kind=3)
    # 屋脊上方中央百葉排氣口
    _framed_louver(m, 0, y_back + .01, 4.45, 2.4, .95, +1, STEEL, DOOR)
    # 後方屋脊 AI 接管感測底座＋紅燈＋雙天線＋沿牆纜線管
    box(m, (.82, .82, .36), (0, y_back - .8, EAVE + RISE + .20), STEEL, kind=STL)
    _cyl(m, (0, y_back - .8, EAVE + RISE + .38), (0, y_back - .8, EAVE + RISE + .66), .18, .16, RED, n=8, kind=3, smooth=False)
    rod(m, (-1.8, y_back - .8, EAVE + RISE - .08), (-1.8, y_back - .8, EAVE + RISE + 3.6), .06, STEEL, kind=STL, n=5)
    rod(m, (1.6, y_back - .8, EAVE + RISE - .08), (1.6, y_back - .8, EAVE + RISE + 2.2), .05, BRASS, kind=STL, n=5)

    # === 7. 側面獨立動力工作間（與主牆留 0.15m 淨距，並以纜線管橋相連） ===
    m.new_body()
    wx = W / 2 + 2.25
    box(m, (3.6, 9.4, 3.25), (wx, 2.8, 1.68), CON[2], kind=CN)
    box(m, (3.95, 9.75, .24), (wx, 2.8, 3.40), SLATE, kind=WD)
    box(m, (4.05, 9.85, .14), (wx, 2.8, 3.55), STEEL, kind=STL)
    # 帶鋼框與窗欞的側面工業窗（不留假黑洞）
    for y in (0.1, 2.8, 5.5):
        box(m, (.12, 1.32, 1.12), (wx + 1.82, y, 2.0), STEEL, kind=STL)
        box(m, (.10, 1.12, .92), (wx + 1.85, y, 2.0), rgb(0x3b4449), kind=0)
        box(m, (.14, 1.16, .07), (wx + 1.86, y, 2.0), STEEL, kind=STL)
        box(m, (.14, .07, .96), (wx + 1.86, y, 2.0), STEEL, kind=STL)
        box(m, (.22, 1.48, .14), (wx + 1.86, y, 1.40), CON[0], kind=CN)
    box(m, (1.15, .14, 2.18), (wx, -1.94, 1.18), DOOR, kind=STL)
    box(m, (1.35, .52, .14), (wx, -2.14, 2.34), STEEL, kind=STL)
    _cyl(m, (wx + .65, 6.2, 3.35), (wx + .65, 6.2, 6.55), .30, .24, RUST, n=8, kind=STL, smooth=False)
    _cyl(m, (wx + .65, 6.2, 6.72), (wx + .65, 6.2, 6.84), .42, .08, STEEL, n=8, kind=STL, smooth=False)
    box(m, (.36, .62, .72), (wx - 1.90, 2.8, 1.8), BRASS, kind=STL)
    m.new_body(link=True)
    rod(m, (W / 2 + .05, 2.8, 1.85), (wx - 1.85, 2.8, 1.85), .09, BRASS, kind=STL, n=5)
    m.new_body()
    for oy in (-3.2, -4.3):
        _cyl(m, (W / 2 + 1.35, oy, .20), (W / 2 + 1.35, oy, 1.22), .38, .38, RUST if oy < -3.8 else CAMO[0], n=10, kind=STL, smooth=False)
    return m

def fuel():
    """油庫（翻新）：兩座銳利鋼製橫臥油槽（無星狀放射陰影，三道混凝土鞍座＋鋼箍＋螺栓法蘭端蓋＋檢修走道與護欄）、多層分塊防爆牆＋混凝土壓頂、防溢圍堤地坪、前方泵房＋AI 控制紅燈、雙黃銅管線閥組與消防／油桶組。"""
    m = Model('treibstofflager_hull')
    YEL = rgb(0xc4a448); BRASS = rgb(0xb89642)
    # 混凝土防溢地坪與低矮圍堤（links 底座）
    box(m, (9.0, 8.4, .32), (.9, -.4, .04), CON[1], kind=CN)
    box(m, (9.0, .32, .42), (.9, -4.44, .18), CON[0], kind=CN)
    m.links.add(m.body)
    # 兩座橫臥油槽（獨立端蓋與斜面倒角法蘭，徹底消除星狀陰影）
    for i, x in enumerate((-.95, 2.55)):
        m.new_body()
        _cyl(m, (x, -2.10, 1.78), (x, 2.20, 1.78), 1.22, 1.22, TANK[i], n=14, kind=STL, smooth=False, vary=.06)
        _cap_ring(m, (x, -2.10, 1.78), (x, -2.42, 1.78), 1.22, .88, mul(TANK[i], .96), n=14, kind=STL)
        _cyl(m, (x, -2.42, 1.78), (x, -2.56, 1.78), .88, .88, mul(TANK[i], .88), n=14, kind=STL, smooth=False, vary=.04)
        _cap_ring(m, (x, 2.20, 1.78), (x, 2.52, 1.78), 1.22, .88, mul(TANK[i], .96), n=14, kind=STL)
        _cyl(m, (x, 2.52, 1.78), (x, 2.66, 1.78), .88, .88, mul(TANK[i], .88), n=14, kind=STL, smooth=False, vary=.04)
        # 黃色燃料警示環與三道外鋼箍
        _cap_ring(m, (x, -1.68, 1.78), (x, -1.42, 1.78), 1.255, 1.255, YEL, n=14, kind=STL)
        for hy in (-1.0, .1, 1.2):
            _cap_ring(m, (x, hy - .06, 1.78), (x, hy + .06, 1.78), 1.26, 1.26, STEEL, n=14, kind=STL)
        # 三座混凝土鞍座
        for sy in (-1.55, .10, 1.65):
            box(m, (2.28, .48, 1.08), (x, sy, .56), CON[0], kind=CN)
        # 頂部人孔法蘭與洩壓閥柱
        _cyl(m, (x, -.25, 2.95), (x, -.25, 3.30), .34, .34, STEEL, n=10, kind=STL, smooth=False)
        _cyl(m, (x, -.25, 3.30), (x, -.25, 3.40), .42, .42, RUST, n=10, kind=STL, smooth=False)
        _cyl(m, (x, .85, 2.95), (x, .85, 3.55), .11, .11, BRASS, n=8, kind=STL, smooth=False)
    # 頂部檢修走道與護欄（link=True）
    m.new_body(link=True)
    box(m, (4.3, .62, .10), (.80, .10, 3.12), STEEL, kind=STL)
    for sx in (-1, 1):
        rod(m, (-1.2, .10 + sx * .28, 3.15), (2.8, .10 + sx * .28, 3.15), .035, STEEL, kind=STL, n=4)
    for lx in (-1.2, .8, 2.8):
        rod(m, (lx, .10 - .28, 3.15), (lx, .10 - .28, 3.85), .035, STEEL, kind=STL, n=4)
    rod(m, (-1.2, -.18, 3.85), (2.8, -.18, 3.85), .035, STEEL, kind=STL, n=4)
    # 三面分層防爆牆＋混凝土壓頂與扶壁（更有層次感，不死板）
    m.new_body()
    for sx, wx_b, tone in ((-1, -3.15, SAND[0]), (1, 4.95, SAND[1])):
        box(m, (.76, 6.6, .75), (wx_b, .05, .42), mul(tone, .88), kind=CN)
        box(m, (.64, 6.6, .72), (wx_b, .05, 1.15), tone, kind=CN)
        box(m, (.54, 6.6, .68), (wx_b, .05, 1.82), mul(tone, 1.06), kind=CN)
        box(m, (.66, 6.72, .14), (wx_b, .05, 2.22), CON[2], kind=CN)                            # 混凝土壓頂
        for by in (-2.0, .1, 2.2):
            box(m, (.88, .40, 2.22), (wx_b, by, 1.11), CON[1], kind=CN)
    box(m, (8.75, .78, .75), (.90, 3.50, .42), mul(SAND[0], .88), kind=CN)
    box(m, (8.75, .66, .72), (.90, 3.50, 1.15), SAND[0], kind=CN)
    box(m, (8.75, .56, .68), (.90, 3.50, 1.82), mul(SAND[0], 1.06), kind=CN)
    box(m, (8.88, .68, .14), (.90, 3.50, 2.22), CON[2], kind=CN)
    for bx in (-1.8, .9, 3.6):
        box(m, (.44, .92, 2.24), (bx, 3.55, 1.12), CON[1], kind=CN)
    # 前方獨立泵房（加 AI 控制盒與紅眼、屋簷壓條）
    m.new_body()
    box(m, (1.65, 1.25, 1.78), (.80, -3.65, .92), CON[2], kind=CN)
    box(m, (1.92, 1.48, .18), (.80, -3.65, 1.88), SLATE, kind=WD)
    box(m, (2.00, 1.56, .08), (.80, -3.65, 1.98), STEEL, kind=STL)
    box(m, (.78, .08, 1.32), (.80, -4.29, .78), STEEL, kind=STL)
    box(m, (.42, .16, .52), (1.35, -4.29, 1.28), BRASS, kind=STL)
    box(m, (.14, .10, .14), (1.35, -4.36, 1.35), RED, kind=3)
    # 消防器材箱與備用油桶
    m.new_body()
    box(m, (.72, .52, .95), (-2.10, -3.65, .62), RED, kind=STL)
    _cyl(m, (-1.25, -3.65, .20), (-1.25, -3.65, 1.05), .28, .28, CAMO[0], n=10, kind=STL, smooth=False)
    # 雙黃銅輸油主管＋紅色截止閥輪（link=True）
    m.new_body(link=True)
    for sx, tx in ((-1, -.95), (1, 2.55)):
        rod(m, (tx, -2.55, 1.12), (tx, -3.35, 1.12), .10, BRASS, kind=STL, n=6)
        rod(m, (tx, -3.35, 1.12), (.80 + sx * .72, -3.35, 1.12), .10, BRASS, kind=STL, n=6)
        _cyl(m, (tx, -3.05, 1.12), (tx, -3.05, 1.38), .06, .06, STEEL, n=6, kind=STL, smooth=False)
        _cyl(m, (tx, -3.05, 1.38), (tx, -3.05, 1.44), .18, .18, RED, n=8, kind=STL, smooth=False)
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
