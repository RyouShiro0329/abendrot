# 海岸砲台與觀測所的配套建築（Blender 腳本）。主人 2026-12-31：「順便把岸防砲 觀測所的配套建築都完善 面數不要太低 就跟列車炮配套建築一樣」。
# 用法：blender --background --python abendrot-godot/tools/blender/battery.py [-- 只做哪幾個，逗號隔開]
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- battery        成品是 assets/battery/*.res
# 共用工具在 works_kit.py。正面（門）朝 Blender 的 +y（Godot 的 -z）；高度 0＝門前壕底，原本的地面在 1.6（works_kit.GROUND）。
# 尺寸、開口位置照標準工事（Regelbau）的原始平面圖與剖面圖；出處逐條寫在 docs/HISTORY_SOURCES.md「海岸砲台的配套建築」。
#   ammo_607     R607 彈藥庫：門面 15、深 11、高 5.1 公尺，兩頭各一個入口，門楣一階一階往下，兩側斜翼牆
#   shelter_622  R622 掩蔽部（原本住二十人）：門面 12.6、深 11.5，兩個入口中間六個通風孔，左邊連著一座八角的露天觀測井
#   kitchen_645  R645 廚房：11.5 見方，一大（野戰炊事車進出）一小兩個入口，門前有水槽
#   water_646    R646 蓄水掩體：8.4 見方，水箱 14 立方公尺，門前是半圓形的下沉階梯井，牆外有取水口
#   power_183    M183 機電掩體：13.8×13.3，三部柴油機，門邊一道斜翼牆
#   light_277    V277 探照燈站：車庫 12.8×11，混凝土拉門；light_stand 是八角平台（寬 6.7）；light_base、light_drum 是一百五十公分探照燈的座和燈筒
#   shelter_twin 隆格砲台的雙室掩蔽部兼彈藥庫：頂和地面齊平、上面長草，兩個入口都在交通壕裡
#   engine_283   M283 小機電掩體（觀測所用，一部發電機）；radio_room 無線電室與搖把升降的天線；range_post 測距儀座（range_tube 是測距儀本體）
#   water_tower  木造水塔；trench_a、trench_b 壕壁（編條與木板；帶混凝土彈藥壁龕）；door_net 斜張在壕溝上的偽裝網；shell_stack 彈藥堆；cable_well 電纜接線井
# 設定上這裡沒有人，全部由 AI 接管：建築照原樣，加裝的（鏡頭、推桿、配電箱、輸送機）一律藍灰色，看得出是後來加的。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from works_kit import *

BASE = -.9                          # 混凝土往壕底以下多深（標準圖還要再深一公尺多，看不到，不做）

def under(x0, x1, fy, top):
    """蓋在土底下看不到的混凝土面：屋頂（門面後面 1.2 公尺起）、兩側與背後。"""
    return lambda x, y, z: (y < fy - 1.3 and z > top - .6) or ((x < x0 + .05 or x > x1 - .05 or y < fy - 5) and y < fy - 1.6)
def wing(m, sx, x, fy, L, z0, z1, th=1.0, back=0.0):
    """翼牆：沿著門面往外延伸，頂面往外降，擋住兩側的土。back＝往後斜多少（弧度）。"""
    a, b = V((x, fy, 0)), V((x + sx * L * math.cos(back), fy - L * math.sin(back), 0)); d = (b - a).normalized(); n = V((-d.y, d.x, 0)) * th; n = -n if n.y > 0 else n; k = 5
    pts = [a.lerp(b, i / k) for i in range(k + 1)]; vs, fs, cs = [], [], []
    for i, p in enumerate(pts):
        z = z0 + (z1 - z0) * i / k; vs += [p + V((0, 0, BASE)), p + V((0, 0, .5)), p + V((0, 0, z - .15)), p + n * .15 + V((0, 0, z)), p + n + V((0, 0, z)), p + n + V((0, 0, BASE))]; cs += [mul(CON[1], .8), mul(CON[1], .97 + .06 * (i % 2)), CON[1], CON[2], CON[1], CON[1]]
    for i in range(k):
        for j in range(6): q = (j + 1) % 6; A, B, C, D = i * 6 + j, i * 6 + q, i * 6 + 6 + q, i * 6 + 6 + j; fs += [[A, D, C], [A, C, B]]
    e = k * 6; fs += [[0, i, i + 1] for i in range(1, 5)] + [[e, e + i + 1, e + i] for i in range(1, 5)]
    if (vs[fs[0][1]] - vs[fs[0][0]]).cross(vs[fs[0][2]] - vs[fs[0][0]]).y * 1 < 0: fs = [f[::-1] for f in fs]
    m.add(vs, fs, cs, CN, smooth=False)

def ammo_607(name):
    """彈藥庫。左邊一間放藥筒、右邊一間放彈體，兩頭各一個入口。AI 加裝：右門伸出一條滾輪輸送機，把彈筐一筐一筐送到壕邊；左門上方一根吊軌。"""
    m = Works(name); W, FY, B, T = 7.5, 5.5, -5.5, 3.2; doors = (-5.0, 5.0)
    out = [(-W, B), (W, B), (W, FY - 2.9), (W + 1.4, FY - 1.5), (W + 1.4, FY), (-W - 1.4, FY), (-W - 1.4, FY - 1.5), (-W, FY - 2.9)]
    concrete(m, out, BASE, T, [passage(x, 1.3, FY, .02, 2.15, 2.4, 5, .2) for x in doors], col=CON[0], buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W - 1.2, W + 1.2, FY - .75, T); hooks(m, -W - .8, W + .8, FY - .42, T + .12)
    for sx in (-1, 1): wing(m, sx, sx * (W + 1.4), FY, 2.6, 2.5, 1.75)
    cover(m, -W - .6, W + .6, B, FY, T, 3, front=FY - .95, ends=2.3, keep=[(-3.2, -.6, .5), (3.2, -.6, .5), (0, 1.8, .5)], tufts=34)
    for x in doors: steel_door(m, x, FY - 2.36, -.78, 1.16, 1.95, col=GREEN); lamp(m, x, FY, 2.62)
    for x, y in ((-3.2, -.6), (3.2, -.6), (0, 1.8)): mushroom(m, x, y, T + .1, 1.15)
    for x in (-2.6, 2.6): grille(m, x, FY, 2.0, .62, .4)
    for x in (-5.0, 5.0):                                                          # 門外側的薄鋼板門（平面圖上那兩道弧線），平常往外開著、貼在牆上
        s = 1 if x < 0 else -1
        with m.iron(): slab(m, x + s * .75, x + s * 2.0, FY + .02, FY + .09, .1, 2.2, GREEN_D, STL); [slab(m, x + s * .8, x + s * 1.95, FY + .09, FY + .14, z, z + .1, mul(GREEN_D, .85), STL) for z in (.35, 1.1, 1.85)]
    eye(m, -3.6, FY, 2.75); eye(m, 6.35, FY, 2.75); junction(m, .1, FY, 1.35, .7, .9); junction(m, -.75, FY, 1.45, .4, .55, GREEN_D, live=False)
    pipe(m, [(-2.2, FY + .07, 2.5), (.3, FY + .07, 2.5), (.3, FY + .07, 1.8)], .045); pipe(m, [(.3, FY + .07, 2.5), (3.5, FY + .07, 2.5), (6.2, FY + .07, 2.6)], .045)
    rungs(m, -7.7, FY, .4, 2.9)
    with m.iron():                                                                 # 右門：滾輪輸送機
        for s in (-1, 1): box(m, (.09, 3.5, .14), (5.0 + s * .42, FY + .75, .78), GREY, kind=STL)
        for k in range(9): y = FY - .85 + k * .4; tube(m, [(4.6, y, .84), (5.4, y, .84)], [.055, .055], STEEL, n=6, kind=STL)
        for y in (FY - .6, FY + 1.0, FY + 2.3):
            for s in (-1, 1): rod(m, (5.0 + s * .42, y, .75), (5.0 + s * .5, y, -.1), .045, GREY_D, kind=STL, n=5)
        slab(m, 5.5, 5.85, FY + 1.6, FY + 2.2, .45, .85, GREY, STL)
    for k in range(3): basket(m, 5.0, FY + 1.95 - k * .75, .9, tilt=math.pi / 2)
    with m.iron():                                                                 # 左門：吊軌與電動葫蘆
        box(m, (.16, 2.7, .24), (-5.0, FY + .95, 2.36), YEL, kind=STL); box(m, (.4, .46, .32), (-5.0, FY + 1.5, 2.12), GREY, kind=STL); rod(m, (-5.0, FY + 1.5, 2.0), (-5.0, FY + 1.5, 1.35), .025, STEEL_D, kind=STL, n=4); box(m, (.5, .1, .1), (-5.0, FY + 1.5, 1.3), RUST, kind=STL)
        for s in (-1, 1): rod(m, (-5.0 + s * .5, FY, 2.95), (-5.0, FY + 2.1, 2.46), .035, STEEL_D, kind=STL, n=4)
    for k, (x, y) in enumerate(((-2.4, .5), (-1.95, .55), (-1.5, .48), (-2.2, .95), (-1.72, 1.0), (1.3, .5), (1.75, .52), (2.2, .5))): basket(m, x, FY + y, 0, k * 1.3)
    slab(m, -2.75, -1.2, FY + .25, FY + 1.3, -.06, .05, WOOD_D, WD); [crate(m, 3.0, FY + .55, z, turn=t) for z, t in ((0, 0), (.38, .06))]; crate(m, 3.1, FY + 1.15, 0, turn=.2, col=mul(WOOD, .9))
    return m

def shelter_622(name):
    """掩蔽部。照標準圖：兩個入口、入口之間六個通風孔（中間一對是假的）、屋頂的潛望鏡；一側連著觀測井。住人的地方現在放備用模組，潛望鏡的位置換成鏡頭桅杆。"""
    m = Works(name); W, FY, B, T = 6.3, 5.75, -5.75, 3.2; doors = (-4.0, 4.0); ox, oy = 8.15, FY - 1.75
    out = [(-W, B), (W, B), (W + .3, FY - 4.1), (W + .9, FY - 3.6), (W + 3.5, FY - 3.2), (W + 3.5, FY), (-W - 2.4, FY), (-W - 2.4, FY - 1.3), (-W, FY - 3.0)]
    well = prism(ngon(ox, oy, .62), .6, 9); lip = prism(ngon(ox, oy, .95), T - .22, 9)
    concrete(m, out, BASE, T, [passage(x, 1.15, FY, .02, 2.1, 2.3, 5, .2) for x in doors] + [well, lip, passage(8.15, .85, FY, .1, 1.95, .9)], buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W - 2.2, W + .6, FY - .75, T); hooks(m, -W - 1.8, W + .3, FY - .42, T + .12); wing(m, -1, -W - 2.4, FY, 1.8, 2.5, 1.75); wing(m, 1, W + 3.5, FY, 1.8, 2.5, 1.75)
    cover(m, -W - 1.4, W + 2.6, B, FY, T, 7, front=FY - .95, ends=2.3, keep=[(ox, oy, 1.75), (0, 3.2, .45), (-2.6, .2, .5), (2.6, .2, .5)], tufts=34, spread=4.4)
    for x in doors: steel_door(m, x, FY - 2.26, -.78, 1.02, 1.92); lamp(m, x, FY, 2.55)
    for k in range(6): x = -2.05 + k * .82; grille(m, x, FY, 1.75, .42, .3, STEEL if k not in (2, 3) else mul(CON[1], .8))      # 中間一對是假的（只有框、後面沒打通）
    steel_door(m, 8.15, FY - .86, .1, .78, 1.75, col=GREEN_D)
    with m.iron():                                                                 # 觀測井：圓口的角鋼軌、偽裝蓋板掀在旁邊；井裡裝了一具會轉的鏡頭
        lathe(m, (ox, oy, T - .26), (0, 0, 1), [(0, .72, RUST), (.07, .72, RUST), (.07, .6, RUST), (.02, .6, DARK)], n=12)
        lathe(m, (ox, oy, 2.2), (0, 0, 1), [(0, .1, STEEL_D), (1.35, .09, STEEL)], n=7); box(m, (.5, .42, .34), (ox, oy, 3.62), GREY, kind=STL); lathe(m, (ox, oy + .2, 3.62), (0, 1, 0), [(0, .13, STEEL_D), (.1, .13, STEEL_D), (.1, .1, EYE), (.14, .06, EYE)], n=8, kind=0)
        slab(m, ox - .3, ox + .3, oy - .26, oy + .3, 3.8, 3.85, GREY_D, STL)
    with m.iron():                                                                 # 潛望鏡的位置：鏡頭桅杆
        lathe(m, (0, 3.2, T - .1), (0, 0, 1), [(0, .3, STEEL_D), (.35, .3, STEEL_D), (.37, .13, STEEL), (1.5, .11, STEEL), (1.5, .2, GREY), (1.95, .2, GREY), (2.0, .08, GREY_D)], n=10); lathe(m, (0, 3.36, T + 1.63), (0, 1, 0), [(0, .13, STEEL_D), (.09, .12, STEEL_D), (.09, .09, EYE), (.13, .05, EYE)], n=8, kind=0)
    mushroom(m, -2.6, .2, T + .1, 1.1); mushroom(m, 2.6, .2, T + .1, 1.1); eye(m, -5.4, FY, 2.7); eye(m, 5.5, FY, 2.7); junction(m, -5.5, FY, 1.35, .55, .8)
    pipe(m, [(-5.3, FY + .07, 1.8), (-5.3, FY + .07, 2.45), (-2.3, FY + .07, 2.45), (2.4, FY + .07, 2.45), (5.4, FY + .07, 2.45)], .045); pipe(m, [(5.6, FY + .1, -.1), (5.6, FY + .1, 1.6), (5.6, FY - .2, 1.6)], .1, RUST)
    rungs(m, 6.9, FY, .4, 2.9); [crate(m, *p) for p in ((-1.4, FY + .45, 0), (-1.35, FY + .45, .37), (-.3, FY + .5, 0))]
    with m.iron(): slab(m, .7, 2.3, FY + .15, FY + .85, 0, 1.05, GREY, STL); [slab(m, .75 + k * .52, 1.2 + k * .52, FY + .85, FY + .9, .1, .95, mul(GREY, .9 + .1 * (k % 2)), STL) for k in range(3)]; slab(m, .6, 2.4, FY + .1, FY + .92, 1.05, 1.12, GREY_D, STL)      # 備用模組櫃
    return m

def power_183(name):
    """機電掩體。三部柴油機：屋頂三支排氣管各帶一個消音筒，旁邊兩座進氣井；門邊斜翼牆。發電機的電從左牆的出線口走電纜溝到各砲廓。"""
    m = Works(name); W, FY, B, T = 6.9, 6.0, -7.3, 3.4
    out = [(-W - 1.5, B + 6), (-W, B + 4.5), (-W, B), (W, B), (W, FY), (-W - .2, FY), (-W - 1.5, FY - 1.4)]
    concrete(m, out, BASE, T, [passage(-1.9, 1.35, FY, .02, 2.2, 2.3, 5, .2), passage(3.4, 2.5, FY, .06, 2.55, 1.6)], buried=under(-W - 1.0, W, FY, T), inside=INSIDE)
    ridge(m, -W + .1, W - .3, FY - .75, T); hooks(m, -W + .6, W - .6, FY - .42, T + .12); wing(m, -1, -W - .1, FY - .05, 3.6, 2.9, 1.75, back=-.95); wing(m, 1, W, FY, 2.4, 2.7, 1.75)
    keep = [(-3.4, -3.4, 1.3), (0, -3.4, 1.3), (3.4, -3.4, 1.3), (-3.2, 1.4, .95), (3.2, 1.4, .95), (0, 2.6, .5)]
    cover(m, -W - .4, W, B, FY, T, 11, front=FY - .95, ends=2.4, keep=keep, tufts=30, spread=4.6)
    steel_door(m, -1.9, FY - 2.26, -.78, 1.2, 2.0); steel_door(m, 3.4, FY - 1.5, .08, 2.36, 2.4, leaves=2); lamp(m, -1.9, FY, 2.75); lamp(m, 3.4, FY, 2.95)
    for x in (-3.4, 0, 3.4):                                                       # 排氣：混凝土座 → 消音筒（躺著）→ 立管、防雨蓋
        slab(m, x - .95, x + .95, -4.15, -2.65, T - .4, T + .3, CON[2])
        with m.iron():
            for s in (-1, 1): slab(m, x + s * .55 - .08, x + s * .55 + .08, -3.75, -3.05, T + .3, T + .55, STEEL_D, STL)
            lathe(m, (x - .9, -3.4, T + .85), (1, 0, 0), [(0, .16, RUST), (.12, .16, RUST), (.16, .36, RUST), (.8, .37, mul(RUST, .9)), (1.62, .36, RUST), (1.66, .14, RUST), (1.8, .14, RUST)], n=10)
            for q in (.45, 1.25): lathe(m, (x - .9 + q, -3.4, T + .85), (1, 0, 0), [(0, .4, STEEL_D), (.07, .4, STEEL_D)], n=10)
            tube(m, [(x + .8, -3.4, T + .85), (x + 1.08, -3.4, T + 1.0), (x + 1.08, -3.4, T + 2.3)], [.13, .13, .12], RUST, n=8, kind=STL); box(m, (.4, .34, .05), (x + 1.02, -3.4, T + 2.42), STEEL_D, rot=(0, -.55, 0), kind=STL)
            tube(m, [(x - .8, -3.4, T + .85), (x - 1.12, -3.4, T + .65), (x - 1.12, -3.4, T - .3)], [.15] * 3, RUST, n=8, kind=STL)
    for x in (-3.2, 3.2):                                                          # 進氣井：混凝土方井，四面鋼百葉，上面一片厚蓋
        slab(m, x - .75, x + .75, .65, 2.15, T - .4, T + .35, CON[1]); slab(m, x - .85, x + .85, .55, 2.25, T + .95, T + 1.2, CON[2])
        with m.iron():
            for sx in (-1, 1):
                for sy in (-1, 1): slab(m, x + sx * .62 - .1, x + sx * .62 + .1, 1.4 + sy * .62 - .1, 1.4 + sy * .62 + .1, T + .3, T + 1.0, STEEL_D, STL)
            slab(m, x - .5, x + .5, .9, 1.9, T + .3, T + .95, DARK, STL)
            for k in range(3):
                z = T + .44 + k * .2
                for s in (-1, 1): box(m, (1.1, .16, .03), (x, 1.4 + s * .62, z), STEEL, rot=(s * -.7, 0, 0), kind=STL); box(m, (.16, 1.1, .03), (x + s * .62, 1.4, z), STEEL, rot=(0, s * .7, 0), kind=STL)
    mushroom(m, 0, 2.6, T + .1, 1.0); eye(m, -3.3, FY, 2.85); eye(m, 5.4, FY, 2.85); junction(m, -4.6, FY, 1.35, .8, 1.0); junction(m, -5.6, FY, 1.4, .5, .8, GREEN_D)
    with m.iron():                                                                 # 出線口：三支瓷套管；加油口：立管、閥、蓋
        slab(m, -.35, 1.45, FY, FY + .1, 1.45, 2.35, STEEL_D, STL)
        for k in range(3): lathe(m, (.0 + k * .55, FY + .1, 1.95), (0, 1, -.25), [(0, .13, rgb(0xb9ae98)), (.1, .13, rgb(0xb9ae98)), (.1, .08, rgb(0xa79c86)), (.18, .08, rgb(0xa79c86)), (.18, .12, rgb(0xb9ae98)), (.26, .12, rgb(0xb9ae98)), (.26, .05, BRASS_D), (.4, .05, BRASS_D)], n=8, kind=0)
    pipe(m, [(5.9, FY + .3, .0), (5.9, FY + .3, 1.0), (5.9, FY - .1, 1.0)], .09, RUST)
    with m.iron(): lathe(m, (5.9, FY + .42, .72), (0, 1, 0), [(0, .04, STEEL_D), (.12, .04, STEEL_D), (.12, .2, rgb(0x8e3b2c)), (.16, .2, rgb(0x8e3b2c))], n=10)
    drum(m, 5.2, FY + .75, 0); drum(m, 5.85, FY + .95, 0, GREEN_D); drum(m, 5.0, FY + 1.55, 0, RUST, tip=True, turn=.5); rungs(m, 6.5, FY, .4, 3.0)
    return m

def kitchen_645(name):
    """廚房。大門讓野戰炊事車整台推進去，門前是洗滌用的水槽；屋頂一支粗煙囪、一支細的。沒有人要吃飯之後，AI 拿來放冷卻水泵，水管從水槽旁邊出來。"""
    m = Works(name); W, FY, B, T = 5.75, 5.75, -5.75, 3.2
    out = [(-W, B), (W, B), (W, FY), (-W - 2.6, FY), (-W - 2.3, FY - 2.1), (-W, FY - 3.0)]; ox, oy = -W - 1.05, FY - 1.35
    concrete(m, out, BASE, T, [passage(2.9, 2.4, FY, .06, 2.4, 1.6), passage(-1.9, 1.1, FY, .02, 2.1, 2.3, 5, .2), prism(ngon(ox, oy, .6), .6, 9), prism(ngon(ox, oy, .9), T - .2, 9)], buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W + .1, W - .2, FY - .75, T); hooks(m, -W + .5, W - .5, FY - .42, T + .12); wing(m, -1, -W - 2.6, FY, 2.0, 2.5, 1.75); wing(m, 1, W, FY, 2.8, 2.6, 1.75)
    cover(m, -W - 1.0, W, B, FY, T, 17, front=FY - .95, ends=2.3, keep=[(ox, oy, 1.55), (2.9, .2, .8), (-2.2, -.8, .5), (1.0, -1.6, .5)], tufts=30, spread=4.4)
    steel_door(m, 2.9, FY - 1.5, .08, 2.26, 2.25, leaves=2); steel_door(m, -1.9, FY - 2.26, -.78, .98, 1.92); lamp(m, 2.9, FY, 2.8); lamp(m, -1.9, FY, 2.55)
    slab(m, 2.45, 3.35, -.25, .65, T - .4, T + .5, CON[1])
    with m.iron():                                                                 # 煙囪：磚灰的混凝土座、鐵皮管、兩道箍、錐形帽、拉索
        lathe(m, (2.9, .2, T + .5), (0, 0, 1), [(0, .24, STEEL_D), (.1, .24, STEEL_D), (.12, .19, RUST), (1.9, .18, RUST), (1.9, .3, STEEL_D), (1.95, .3, STEEL_D), (2.2, .05, STEEL_D)], n=10)
        for z in (.8, 1.4): lathe(m, (2.9, .2, T + .5 + z), (0, 0, 1), [(0, .215, STEEL_D), (.06, .215, STEEL_D)], n=10)
        for a in (.4, 2.5, 4.6): rod(m, (2.9, .2, T + 1.95), (2.9 + 1.5 * math.cos(a), .2 + 1.5 * math.sin(a), T + .35), .022, DARK, kind=0, n=3)
    mushroom(m, -2.2, -.8, T + .1, 1.1); mushroom(m, 1.0, -1.6, T + .1, .9, .12)
    with m.iron(): lathe(m, (ox, oy, T - .24), (0, 0, 1), [(0, .7, RUST), (.07, .7, RUST), (.07, .58, RUST), (.02, .58, DARK)], n=12); lathe(m, (ox, oy, 2.2), (0, 0, 1), [(0, .1, STEEL_D), (1.2, .09, STEEL)], n=7); box(m, (.5, .42, .34), (ox, oy, 3.5), GREY, kind=STL); lathe(m, (ox, oy + .2, 3.5), (0, 1, 0), [(0, .13, STEEL_D), (.1, .13, STEEL_D), (.1, .1, EYE), (.14, .06, EYE)], n=8, kind=0)
    for a, b, c, d, z in ((-.2, 1.2, FY + .1, FY + .24, .85), (-.2, 1.2, FY + .8, FY + .94, .85), (-.2, -.06, FY + .24, FY + .8, .85), (1.06, 1.2, FY + .24, FY + .8, .85), (-.06, 1.06, FY + .24, FY + .8, .3)): slab(m, a, b, c, d, 0, z, CON[2])      # 水槽
    slab(m, -.06, 1.06, FY + .24, FY + .8, .3, .66, rgb(0x56707a), 0)
    pipe(m, [(.5, FY + .07, 2.4), (.5, FY + .07, 1.3)], .045)
    with m.iron(): tube(m, [(.5, FY + .05, 1.3), (.5, FY + .3, 1.32), (.5, FY + .34, 1.15)], [.045] * 3, BRASS_D, n=6, kind=STL); lathe(m, (.5, FY + .2, 1.36), (0, 0, 1), [(0, .1, rgb(0x8e3b2c)), (.05, .1, rgb(0x8e3b2c))], n=8)
    pipe(m, [(-.9, FY + .12, 0), (-.9, FY + .12, 1.5), (-.5, FY + .12, 1.5), (-.5, FY - .1, 1.5)], .1, GREY); eye(m, .5, FY, 2.72); eye(m, -3.0, FY, 2.7); junction(m, -3.6, FY, 1.35, .6, .85); grille(m, 4.8, FY, 2.0, .7, .45); grille(m, -4.7, FY, 1.9, .5, .35)
    rnd = random.Random(4)                                                         # 門邊的煤箱、柴堆、兩個桶
    for a, b, c, d in ((4.6, 5.9, FY + .12, FY + .2), (4.6, 5.9, FY + .95, FY + 1.03), (4.6, 4.68, FY + .2, FY + .95), (5.82, 5.9, FY + .2, FY + .95)): slab(m, a, b, c, d, 0, .62, WOOD, WD)
    clump(m, (5.25, FY + .58, .5), .5, [DARK, mul(DARK, 1.25)], rnd, sub=1, sc=(1.05, .65, .5), lump=.5)
    with m.iron(): [tube(m, [(-6.6 + (k % 4) * .21 + (k // 4) * .1, FY + .15, .1 + (k // 4) * .18), (-6.6 + (k % 4) * .21 + (k // 4) * .1, FY + 1.05, .1 + (k // 4) * .18)], [.1, .1], mul(WOOD, .85 + .07 * (k % 4)), n=6, kind=WD) for k in range(9)]
    drum(m, -5.2, FY + .5, 0, GREEN_D); drum(m, -4.75, FY + .95, 0, RUST); rungs(m, -6.9, FY, .4, 2.9)
    return m

def water_646(name):
    """蓄水掩體。門面兩側往外斜成翼牆；門前是半圓形的下沉井（沿著牆的階梯走下去），牆外有取水口，屋頂有加水口。砲管、柴油機的冷卻水從這裡供應。"""
    m = Works(name); W, FY, B, T = 4.2, 4.2, -4.2, 3.4
    out = [(-W, B), (W, B), (W, FY - 2.4), (W + 1.45, FY - .95), (W + 1.45, FY), (-W - 1.45, FY), (-W - 1.45, FY - .95), (-W, FY - 2.4)]
    concrete(m, out, BASE, T, [passage(1.55, 1.05, FY, .02, 2.05, 2.1, 5, .2), hole(-.75, .15, FY - .32, FY + 1, .85, 1.6)], buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W - 1.2, W + 1.2, FY - .75, T); hooks(m, -W - .8, W + .8, FY - .42, T + .12); wing(m, -1, -W - 1.45, FY, 1.6, 2.6, 1.75); wing(m, 1, W + 1.45, FY, 1.6, 2.6, 1.75)
    cover(m, -W - .7, W + .7, B, FY, T, 23, front=FY - .95, ends=2.3, keep=[(-1.6, -.6, .95), (1.9, -.9, .5)], tufts=24, spread=4.2)
    steel_door(m, 1.55, FY - 2.06, -.78, .92, 1.88); lamp(m, 1.55, FY, 2.5); mushroom(m, 1.9, -.9, T + .1, 1.0)
    slab(m, -2.3, -.9, -1.3, .1, T - .4, T + .28, CON[2])                            # 加水口：座、人孔蓋、快速接頭、浮筒水位標尺
    with m.iron():
        lathe(m, (-1.75, -.6, T + .28), (0, 0, 1), [(0, .42, STEEL_D), (.12, .42, STEEL_D), (.12, .36, STEEL), (.2, .34, STEEL)], n=12); slab(m, -1.8, -1.7, -.9, -.3, T + .48, T + .54, STEEL_D, STL)
        tube(m, [(-1.1, -.2, T + .2), (-1.1, -.2, T + .75), (-1.1, .15, T + .85)], [.09] * 3, GREY, n=7, kind=STL); lathe(m, (-1.1, .12, T + .84), (0, 1, .25), [(0, .13, BRASS), (.14, .13, BRASS), (.14, .08, BRASS_D), (.2, .08, BRASS_D)], n=8)
        slab(m, -2.2, -2.12, -.2, -.12, T + .2, T + 1.7, WOOD, WD); [slab(m, -2.24, -2.08, -.11, -.09, T + .5 + k * .3, T + .56 + k * .3, DARK if k % 2 else rgb(0xb8b2a2), 0) for k in range(4)]
    with m.iron():                                                                 # 取水口：壁龕裡兩支閥
        slab(m, -.72, .12, FY - .3, FY - .24, .88, 1.57, STEEL_D, STL)
        for x, c in ((-.52, rgb(0x8e3b2c)), (-.08, GREY)):
            tube(m, [(x, FY - .25, 1.25), (x, FY + .1, 1.25), (x, FY + .16, 1.05)], [.06] * 3, BRASS_D, n=6, kind=STL); lathe(m, (x, FY - .02, 1.3), (0, 0, 1), [(0, .03, STEEL), (.1, .03, STEEL), (.1, .12, c), (.15, .12, c)], n=8)
    slab(m, -.95, .35, FY, FY + .65, -.05, .14, CON[2]); R = 3.1                       # 半圓井壁：從左邊繞到右邊，右前方留一段開口接交通壕
    with m.same():
        n = 11; a0, a1 = math.radians(181), math.radians(48)
        for k in range(n):
            p, q = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n; r1 = R + .45; vs = []
            for z, k2 in ((BASE, 0), (1.72, 0)): vs += [V((R * math.cos(p), FY + R * math.sin(p) * .95, z)), V((R * math.cos(q), FY + R * math.sin(q) * .95, z)), V((r1 * math.cos(q), FY + r1 * math.sin(q) * .95, z)), V((r1 * math.cos(p), FY + r1 * math.sin(p) * .95, z))]
            f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]]
            m.add(vs, [g[::-1] for g in f], [mul(CON[k % 2], .82)] * 4 + [CON[k % 2]] * 4, CN, smooth=False)
    with m.iron():                                                                 # 井口的欄杆
        ps = [(3.32 * math.cos(a0 + (a1 - a0) * k / 6), FY + 3.32 * .95 * math.sin(a0 + (a1 - a0) * k / 6)) for k in range(7)]
        for x, y in ps[1:]: rod(m, (x, y, 1.6), (x, y, 2.65), .035, STEEL_D, kind=STL, n=5)
        for z in (2.2, 2.62): tube(m, [(x, y, z) for x, y in ps[1:]], [.03] * 6, STEEL_D, n=4, kind=STL)
    pipe(m, [(-1.6, FY + .1, 0), (-1.6, FY + .1, 2.2), (-1.6, FY - .1, 2.2)], .1, GREY); pipe(m, [(-3.3, FY + .08, 2.5), (-.3, FY + .08, 2.5), (2.6, FY + .08, 2.5)], .045); junction(m, -2.5, FY, 1.35, .55, .8); eye(m, .5, FY, 2.75); eye(m, 3.3, FY, 2.75); rungs(m, 4.6, FY, .4, 3.0)
    with m.iron(): slab(m, -3.9, -3.0, FY + .15, FY + .8, .12, .3, STEEL_D, STL); lathe(m, (-3.8, FY + .47, .58), (1, 0, 0), [(0, .2, GREY), (.42, .2, GREY), (.42, .1, STEEL), (.55, .1, STEEL), (.55, .24, GREY_D), (.75, .24, GREY_D)], n=10); tube(m, [(-3.15, FY + .47, .75), (-3.15, FY + .47, 1.4), (-3.15, FY - .1, 1.4)], [.08] * 3, GREY, n=6, kind=STL)      # 水泵
    return m

def light_277(name):
    """探照燈站的車庫：平常燈車停在裡面，要用的時候開混凝土拉門，順著鐵軌用絞盤拉到前面的八角平台上。旁邊的小門進發電機室。"""
    m = Works(name); W, FY, B, T = 6.2, 5.5, -5.5, 4.1; dx = -1.7
    out = [(-W, B), (W, B), (W, FY), (-W - .9, FY), (-W - .9, FY - 1.2), (-W, FY - 2.2)]
    concrete(m, out, BASE, T, [passage(dx, 3.3, FY, .03, 3.05, 3.4), passage(4.1, 1.1, FY, .02, 2.05, 2.2, 5, .2)], buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W - .6, W - .2, FY - .75, T); hooks(m, -W - .2, W - .5, FY - .42, T + .12); wing(m, -1, -W - .9, FY, 2.4, 3.2, 1.75); wing(m, 1, W, FY, 2.8, 3.2, 1.75)
    cover(m, -W - .4, W, B, FY, T, 31, front=FY - .95, ends=2.8, keep=[(3.6, -1.8, 1.15), (-2.6, -1.6, .5), (3.4, 1.8, .5)], tufts=30, spread=5.0)
    slab(m, dx - 5.15, dx - 1.75, FY + .12, FY + .52, .16, 3.2, CON[1])               # 混凝土拉門：推到左邊開著；上軌、吊輪、下導軌
    with m.iron():
        slab(m, dx - 5.4, dx + 1.9, FY + .02, FY + .5, 3.42, 3.6, STEEL_D, STL); slab(m, dx - 5.4, dx + 1.9, FY + .1, FY + .54, .0, .1, RUST, STL)
        for x in (dx - 4.6, dx - 2.3): lathe(m, (x, FY + .26, 3.34), (0, 1, 0), [(0, .16, STEEL), (.12, .16, STEEL)], n=10); slab(m, x - .06, x + .06, FY + .5, FY + .56, 2.6, 3.4, STEEL_D, STL)
        for z in (.7, 1.7, 2.7): slab(m, dx - 5.1, dx - 1.8, FY + .52, FY + .57, z - .06, z + .06, RUST, STL)
        slab(m, dx - 2.05, dx - 1.95, FY + .57, FY + .72, 1.2, 1.9, STEEL_D, STL); slab(m, dx + 1.95, dx + 2.5, FY + .02, FY + .4, 3.3, 3.75, GREY, STL)
    for s in (-.72, .72):
        with m.iron(): slab(m, dx + s - .05, dx + s + .05, FY - 3.2, FY + 2.2, .03, .13, STEEL, STL)
    for k in range(6): slab(m, dx - 1.1, dx + 1.1, FY - 2.9 + k * .95, FY - 2.68 + k * .95, .0, .06, WOOD_D, WD)
    slab(m, dx - 1.55, dx + 1.55, FY - 3.38, FY - 3.3, .03, 3.0, DARK, 0)
    steel_door(m, 4.1, FY - 2.16, -.78, .98, 1.9); lamp(m, 4.1, FY, 2.5); lamp(m, dx, FY, 3.9); eye(m, 2.7, FY, 3.2); eye(m, 5.4, FY, 2.7); junction(m, 2.2, FY, 1.35, .7, .95); grille(m, 2.9, FY, 2.3, .6, .4)
    slab(m, 2.7, 4.5, -2.4, -1.2, T - .4, T + .3, CON[2])
    with m.iron(): lathe(m, (2.85, -1.8, T + .8), (1, 0, 0), [(0, .14, RUST), (.12, .14, RUST), (.16, .32, RUST), (1.2, .32, RUST), (1.24, .13, RUST), (1.4, .13, RUST)], n=10); tube(m, [(4.2, -1.8, T + .8), (4.36, -1.8, T + .88), (4.4, -1.8, T + 1.9)], [.12] * 3, RUST, n=8, kind=STL)
    mushroom(m, -2.6, -1.6, T + .1, 1.1); mushroom(m, 3.4, 1.8, T + .1, 1.0); rungs(m, 5.85, FY, .4, 3.8); drum(m, 3.0, FY + .5, 0); drum(m, 3.62, FY + .6, 0, GREEN_D)
    return m

def light_stand(name):
    """探照燈的八角平台：矮牆圍一圈，後面開口讓燈車進來；地上兩條鐵軌、中央的定位銷，旁邊一台絞盤和接電纜的插座箱。開口朝 Blender 的 -y（對著車庫）。"""
    m = Works(name); R = 3.62; fl = GROUND - 1.5
    with m.same(): concrete(m, ngon(0, 0, R), -1.0, .12, soft=0, col=CON[1], panel=1.8)
    o, i = ngon(0, 0, R), ngon(0, 0, R - .42)
    with m.same():
        for k in range(8):
            j = (k + 1) % 8; mid = V((o[k][0] + o[j][0], o[k][1] + o[j][1], 0)) / 2
            if mid.y < -2.8: continue
            for t in range(2):
                p = lambda r, u, z: V((*(V((*r[k], 0)).lerp(V((*r[j], 0)), u)).to_2d(), z)); a, b = t / 2, (t + 1) / 2
                vs = [p(o, a, -1), p(o, b, -1), p(i, b, -1), p(i, a, -1), p(o, a, 1.0), p(o, b, 1.0), p(i, b, 1.08), p(i, a, 1.08)]
                f = [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7]]
                m.add(vs, f, [mul(CON[t], .85)] * 4 + [CON[2]] * 4, CN, smooth=False)
    for s in (-.72, .72):
        with m.iron(): slab(m, s - .05, s + .05, -7.4, 1.5, .1, .21, STEEL, STL); slab(m, s - .14, s + .14, 1.5, 1.66, .1, .5, RUST, STL)
    for k in range(5): slab(m, -1.1, 1.1, -7.2 + k * .85, -6.98 + k * .85, .03, .13, WOOD_D, WD)
    with m.iron(): lathe(m, (0, 0, .1), (0, 0, 1), [(0, .5, STEEL_D), (.06, .5, STEEL_D), (.06, .16, STEEL), (.12, .16, STEEL)], n=12)
    with m.iron():                                                                 # 絞盤與插座箱
        slab(m, 1.6, 2.5, -2.3, -1.6, .1, .3, STEEL_D, STL); lathe(m, (1.72, -1.95, .62), (1, 0, 0), [(0, .3, GREY), (.05, .3, GREY), (.05, .17, STEEL), (.45, .17, STEEL), (.45, .3, GREY), (.5, .3, GREY)], n=10); slab(m, 2.26, 2.6, -2.2, -1.7, .3, .85, GREY, STL)
    with m.at(-2.55, 1.5, 0, 2.2): junction(m, 0, 0, .75, .5, .6)
    with m.iron(): tube(m, [(-2.4, 1.4, .5), (-1.9, .9, .16), (-1.0, .5, .15), (-.5, -.2, .2)], [.05] * 4, DARK, n=5, kind=0)
    rnd = random.Random(6)
    for k in (1, 2, 5): a = math.tau * (k + 1) / 8; bags(m, (3.95 * math.cos(a) - .8 * math.sin(a), 3.95 * math.sin(a) + .8 * math.cos(a), 0), (3.95 * math.cos(a) + .8 * math.sin(a), 3.95 * math.sin(a) - .8 * math.cos(a), 0), GROUND - 1.62, 4, rnd)
    return m

def light_base(name):
    """一百五十公分探照燈的下半部：四輪燈車、轉盤、叉架。左右轉的時候整件繞 z 轉（輪子留在軌上的那部分在 light_base，叉架也在這裡，跟著轉的只差輪子，遠看分不出來，所以不再拆）。"""
    m = Works(name)
    with m.iron():
        for sx in (-.72, .72):
            for sy in (-.75, .75): lathe(m, (sx - .06, sy, .38), (1, 0, 0), [(0, .19, STEEL_D), (.03, .24, STEEL_D), (.03, .19, STEEL), (.12, .19, STEEL)], n=10)
        for sy in (-.75, .75): slab(m, -.8, .8, sy - .06, sy + .06, .32, .44, STEEL_D, STL)
        for sx in (-.55, .55): slab(m, sx - .07, sx + .07, -1.15, 1.15, .44, .62, GREEN, STL)
        slab(m, -.62, .62, -1.1, 1.1, .62, .68, GREEN_D, STL)
    with m.iron(): lathe(m, (0, 0, .68), (0, 0, 1), [(0, .62, STEEL_D), (.1, .62, STEEL_D), (.1, .54, GREEN), (.26, .5, GREEN)], n=14); lathe(m, (.42, -.42, .94), (0, 0, 1), [(0, .16, GREY), (.36, .16, GREY), (.38, .1, GREY_D), (.44, .1, GREY_D)], n=9)
    with m.iron():
        slab(m, -1.0, 1.0, -.22, .22, .94, 1.1, GREEN, STL)
        for s in (-1, 1):
            box(m, (.13, .5, 1.25), (s * .93, 0, 1.68), GREEN, kind=STL, taper=.62); lathe(m, (s * .86, 0, 2.2), (s, 0, 0), [(0, .19, GREEN_D), (.2, .19, GREEN_D), (.2, .1, STEEL), (.27, .1, STEEL)], n=10); box(m, (.05, .3, .8), (s * 1.01, 0, 1.6), GREEN_D, kind=STL)
        slab(m, .99, 1.24, -.3, .3, 1.35, 1.85, GREY, STL); tube(m, [(1.1, -.2, 1.4), (1.05, -.5, 1.0), (.6, -.7, .8)], [.04] * 3, DARK, n=5, kind=0)
    return m

def light_drum(name):
    """燈筒：直徑一百五十公分。原點在俯仰軸，燈朝 +y。前面是玻璃片，後面是反射鏡背、弧光燈的碳棒座、散熱頂蓋。"""
    m = Works(name)
    with m.iron():
        lathe(m, (0, -.5, 0), (0, 1, 0), [(0, .3, GREEN_D), (.06, .52, GREEN), (.2, .72, GREEN), (.32, .77, GREEN), (.32, .8, GREEN_D), (.4, .8, GREEN_D), (.4, .77, GREEN), (1.02, .77, GREEN), (1.02, .82, GREEN_D), (1.12, .82, GREEN_D), (1.12, .74, STEEL_D), (1.07, .73, GLASS)], n=18)
        for x in (-.5, -.25, 0, .25, .5): h = math.sqrt(.74 ** 2 - x * x); slab(m, x - .015, x + .015, .57, .6, -h, h, STEEL_D, STL)
    with m.iron():
        lathe(m, (0, -.5, 0), (0, -1, 0), [(0, .2, STEEL_D), (.16, .2, STEEL_D), (.16, .12, STEEL), (.34, .1, STEEL)], n=10)
        slab(m, -.3, .3, -.28, .32, .72, .9, GREEN, STL); slab(m, -.36, .36, -.34, .38, .94, .99, GREEN_D, STL)
        for sx in (-.26, .26):
            for sy in (-.24, .28): slab(m, sx - .03, sx + .03, sy - .03, sy + .03, .88, .95, STEEL_D, STL)
        slab(m, -.2, .2, -.2, .24, -.95, -.72, GREEN_D, STL)
        for s in (-1, 1): lathe(m, (s * .74, 0, 0), (s, 0, 0), [(0, .24, GREEN_D), (.08, .24, GREEN_D)], n=10)
        slab(m, .32, .56, .1, .42, .62, .88, GREY, STL); lathe(m, (.44, .42, .75), (0, 1, 0), [(0, .1, STEEL_D), (.08, .1, STEEL_D), (.08, .075, EYE), (.12, .04, EYE)], n=8, kind=0)
    return m

def shelter_twin(name):
    """隆格砲台的雙室掩蔽部兼彈藥庫（工兵自己設計的加強型野戰工事，不是標準圖）：頂蓋和原本的地面齊平、上面長草，從天上幾乎看不到；兩個入口都開在交通壕裡，牆是壕壁的一部分。"""
    m = Works(name); W, FY, B, T = 4.0, 2.75, -2.75, 2.3
    concrete(m, [(-W, B), (W, B), (W, FY), (-W, FY)], BASE, T, [passage(x, 1.05, FY, .02, 1.75, 1.7, 3, .14) for x in (-2.2, 2.2)] + [hole(-.8, .8, FY - .7, FY + 1, .55, 1.5)], soft=.25, buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W + .1, W - .1, FY - .45, T, h=.22, w=.55); hooks(m, -W + .4, W - .4, FY - .2, T + .06); wing(m, -1, -W, FY, 2.4, 2.0, 1.75, th=.6); wing(m, 1, W, FY, 2.4, 2.0, 1.75, th=.6)
    cover(m, -W, W, B, FY, T, 41, front=FY - .62, ends=1.9, keep=[(-1.9, -.5, .4), (1.9, -.5, .4)], tufts=22, spread=3.6, flat=.3)
    for x in (-2.2, 2.2): steel_door(m, x, FY - 1.66, -.26, .9, 1.7); mushroom(m, x * .86, -.5, T + .05, .8, .12); lamp(m, x, FY, 2.02)
    for z in (.55, 1.02):                                                           # 中間的壁龕：兩層待發的砲彈（彈頭朝外）
        with m.iron():
            slab(m, -.78, .78, FY - .66, FY - .04, z, z + .04, STEEL_D, STL)
            for k in range(7): shell(m, (-.66 + k * .22, FY - .66, z + .13), (0, 1, 0), .62, .078, n=7)
    eye(m, -.95, FY, 1.95, .11); junction(m, 3.35, FY, 1.15, .45, .65); pipe(m, [(3.2, FY + .06, 1.5), (3.2, FY + .06, 1.95), (-.6, FY + .06, 1.95)], .04)
    crate(m, -3.35, FY + .4, 0, turn=.1); crate(m, -3.3, FY + .4, .37, turn=-.05, col=mul(WOOD, .88)); basket(m, 1.15, FY + .3, 0); basket(m, -1.2, FY + .32, 0, .7)
    return m

def engine_283(name):
    """小機電掩體（觀測所用）：一部發電機，單一入口，門邊一道擋土的短牆。排氣管從側邊上來。"""
    m = Works(name); W, FY, B, T = 4.2, 4.0, -4.0, 3.3
    concrete(m, [(-W, B), (W, B), (W, FY), (-W, FY)], BASE, T, [passage(-1.7, 1.25, FY, .02, 2.1, 2.2, 5, .2), hole(.6, 2.4, FY - .3, FY + 1, 1.0, 1.9)], buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W + .1, W - .1, FY - .75, T); hooks(m, -W + .5, W - .5, FY - .42, T + .12); wing(m, -1, -W, FY, 2.6, 2.7, 1.75, back=-.5); wing(m, 1, W, FY, 2.2, 2.7, 1.75)
    cover(m, -W, W, B, FY, T, 43, front=FY - .95, ends=2.4, keep=[(2.2, -.6, 1.05), (-1.8, -.4, .5)], tufts=22, spread=4.2)
    steel_door(m, -1.7, FY - 2.16, -.78, 1.1, 1.92); lamp(m, -1.7, FY, 2.55); mushroom(m, -1.8, -.4, T + .1, 1.0)
    with m.iron():                                                                 # 冷卻風口：大百葉、裡面的風扇
        lathe(m, (1.5, FY - .28, 1.45), (0, 1, 0), [(0, .4, STEEL_D), (.06, .4, STEEL_D), (.06, .1, STEEL), (.14, .08, STEEL)], n=12)
        for k in range(5): box(m, (1.8, .14, .035), (1.5, FY - .06, 1.08 + k * .18), STEEL, rot=(.65, 0, 0), kind=STL)
        for x in (.6, 2.4): slab(m, x - .05, x + .05, FY - .1, FY + .06, .95, 1.95, STEEL_D, STL)
        for z in (.98, 1.92): slab(m, .55, 2.45, FY - .1, FY + .06, z - .05, z + .05, STEEL_D, STL)
    slab(m, 1.4, 3.0, -1.2, .0, T - .4, T + .3, CON[2])
    with m.iron(): lathe(m, (1.45, -.6, T + .78), (1, 0, 0), [(0, .13, RUST), (.1, .13, RUST), (.14, .3, RUST), (1.05, .3, RUST), (1.1, .12, RUST), (1.25, .12, RUST)], n=10); tube(m, [(2.66, -.6, T + .78), (2.82, -.6, T + .86), (2.86, -.6, T + 1.8)], [.11] * 3, RUST, n=8, kind=STL); box(m, (.34, .3, .05), (2.8, -.6, T + 1.9), STEEL_D, rot=(0, -.5, 0), kind=STL)
    junction(m, 3.2, FY, 1.35, .6, .9); eye(m, -.4, FY, 2.65); pipe(m, [(3.1, FY + .07, 1.8), (3.1, FY + .07, 2.4), (-.2, FY + .07, 2.4)], .045); rungs(m, -3.6, FY, .4, 2.9); drum(m, .1, FY + .45, 0); drum(m, 2.9, FY + .95, 0, GREEN_D); drum(m, 2.3, FY + 1.1, 0, RUST, tip=True, turn=2.6)
    return m

def mast(m, x, y, z0, h, w=.34, stages=3):
    """搖把升降的格子天線：三節往上收，頂上的橫桿、四條拉索。"""
    with m.iron():
        lathe(m, (x, y, z0 - .1), (0, 0, 1), [(0, .42, STEEL_D), (.16, .42, STEEL_D), (.16, .3, STEEL), (.3, .3, STEEL)], n=10); z = z0 + .15
        for s in range(stages):
            L = h / stages; r = w * (1 - .27 * s) / 2; q = [(x + r * math.cos(a), y + r * math.sin(a)) for a in (.5, 2.6, 4.7)]
            for px, py in q: rod(m, (px, py, z), (px, py, z + L * 1.04), .035, STEEL_D, kind=STL, n=4)
            n = max(3, round(L / .62))
            for k in range(n):
                a, b = z + L * k / n, z + L * (k + 1) / n
                for i in range(3): p, t = q[i], q[(i + 1) % 3]; rod(m, (*p, a), (*t, b), .02, STEEL, kind=STL, n=3)
            if s: lathe(m, (x, y, z - .05), (0, 0, 1), [(0, w * .62, STEEL_D), (.12, w * .62, STEEL_D)], n=8)
            z += L
        lathe(m, (x, y, z), (0, 0, 1), [(0, .07, STEEL), (1.1, .03, STEEL)], n=6)
        for a in (.2, 1.77): c, s = math.cos(a), math.sin(a); rod(m, (x - 1.3 * c, y - 1.3 * s, z + .1), (x + 1.3 * c, y + 1.3 * s, z + .1), .028, STEEL, kind=STL, n=4)
        for k in range(4): a = .8 + k * math.pi / 2; rod(m, (x + .1 * math.cos(a), y + .1 * math.sin(a), z0 + h * .7), (x + h * .42 * math.cos(a), y + h * .42 * math.sin(a), z0 - .55), .018, DARK, kind=0, n=3)
        slab(m, x + .3, x + .72, y - .16, y + .16, z0 + .3, z0 + .85, GREY, STL)

def radio_room(name):
    """無線電室：觀測所上坡幾公尺外獨立的小掩體，天線才不會洩漏觀測所的位置。頂上是搖把升降的格子天線（平常降下去），旁邊一支裝甲套管保護的備用天線；電話線從絞盤牽出去。"""
    m = Works(name); W, FY, B, T = 3.2, 2.9, -2.9, 2.7
    concrete(m, [(-W, B), (W, B), (W, FY), (-W, FY)], BASE, T, [passage(-1.2, 1.05, FY, .02, 1.95, 1.9, 4, .18), hole(1.0, 2.2, FY - .35, FY + 1, .7, 1.65)], soft=.35, buried=under(-W, W, FY, T), inside=INSIDE)
    ridge(m, -W + .1, W - .1, FY - .6, T, h=.26, w=.6); hooks(m, -W + .4, W - .4, FY - .32, T + .08); wing(m, -1, -W, FY, 2.2, 2.3, 1.75, th=.7); wing(m, 1, W, FY, 2.2, 2.3, 1.75, th=.7)
    cover(m, -W, W, B, FY, T, 47, front=FY - .8, ends=2.05, keep=[(1.2, -.9, .75), (-1.7, -1.2, .45)], tufts=20, spread=3.8, flat=.32)
    steel_door(m, -1.2, FY - 1.86, -.52, .9, 1.75); lamp(m, -1.2, FY, 2.25); mushroom(m, -1.7, -1.2, T + .1, .85, .13)
    mast(m, 1.2, -.9, T + .3, 7.4)
    with m.iron():
        lathe(m, (2.6, .9, T - .2), (0, 0, 1), [(0, .3, STEEL_D), (.7, .3, STEEL_D), (.7, .2, STEEL), (.95, .16, STEEL), (.95, .05, STEEL_D), (3.6, .025, STEEL_D)], n=9)
        slab(m, 1.02, 2.18, FY - .33, FY - .27, .72, 1.63, STEEL_D, STL)              # 接線盤：兩排端子
        for i in range(5):
            for z in (1.0, 1.35): lathe(m, (1.2 + i * .2, FY - .27, z), (0, 1, 0), [(0, .06, rgb(0xb9ae98)), (.08, .05, rgb(0xb9ae98)), (.08, .025, BRASS_D), (.14, .025, BRASS_D)], n=6, kind=0)
    for i in range(5): pipe(m, [(1.2 + i * .2, FY + .04, .72), (1.2 + i * .2, FY + .06 + .03 * i, .03), (1.6 + i * .2, FY + 1.0, .02)], .025, DARK, clamps=False, n=4)
    for x, t in ((.0, .1), (.62, -.15)):                                           # 電話線絞盤
        with m.at(x, FY + .55, .36, t), m.iron(): lathe(m, (-.25, 0, 0), (1, 0, 0), [(0, .34, GREEN_D), (.04, .34, GREEN_D), (.04, .24, DARK), (.42, .24, DARK), (.42, .34, GREEN_D), (.46, .34, GREEN_D)], n=11); [box(m, (.05, .5, .06), (s, 0, -.32), STEEL_D, kind=STL) for s in (-.3, .3)]
    eye(m, 0, FY, 2.25, .11); junction(m, 2.75, FY, 1.3, .5, .75)
    return m

def range_post(name):
    """測距儀座：露天的圓形淺坑，混凝土矮牆，中央一座鋼柱，柱頂的叉架托著四公尺基線的測距儀（range_tube，另外一件，可以左右轉）。牆外疊沙包，一側張偽裝網。"""
    m = Works(name); R = 3.4; rnd = random.Random(12); n = 14
    with m.same(): concrete(m, ngon(0, 0, R, 14), -1.0, .1, soft=0, col=CON[1], panel=1.7)
    with m.same():
        for k in range(n):
            if k in (3, 4): continue                                               # 入口
            p, q = math.tau * (k + .5) / n, math.tau * (k + 1.5) / n; c = lambda r, a, z: V((r * math.cos(a), r * math.sin(a), z)); H = 1.15
            vs = [c(R, p, -1), c(R, q, -1), c(R - .4, q, -1), c(R - .4, p, -1), c(R, p, H), c(R, q, H), c(R - .4, q, H + .06), c(R - .4, p, H + .06)]
            m.add(vs, [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7]], [mul(CON[k % 2], .84)] * 4 + [CON[2]] * 4, CN, smooth=False)
    for k in (0, 6, 8, 10, 12):
        a, b = math.tau * (k + .5) / n, math.tau * (k + 2.3) / n; bags(m, ((R + .3) * math.cos(a), (R + .3) * math.sin(a), 0), ((R + .3) * math.cos(b), (R + .3) * math.sin(b), 0), 0, 5, rnd)
    with m.iron(): lathe(m, (0, 0, .1), (0, 0, 1), [(0, .62, STEEL_D), (.08, .62, STEEL_D), (.08, .34, GREEN), (.3, .26, GREEN), (.98, .2, GREEN), (.98, .36, GREEN_D), (1.1, .36, GREEN_D)], n=12); [lathe(m, (.5 * math.cos(a), .5 * math.sin(a), .16), (0, 0, 1), [(0, .06, STEEL), (.07, .06, STEEL)], n=6) for a in (0, 1.05, 2.1, 3.14, 4.19, 5.24)]
    with m.at(-2.6, -1.0, .1, 1.95): junction(m, 0, 0, .85, .5, .7)
    crate(m, 1.9, 1.75, .1, turn=.8); crate(m, 2.05, 1.6, .47, L=.8, turn=.7, col=GREEN)
    for x, y in ((-3.6, -3.4), (3.6, -3.4), (-3.9, .3), (3.9, .3)): tube(m, [(x, y, -.4), (x * .98, y * .98, 2.75 if y < 0 else 3.15)], [.08, .06], WOOD_D, n=6); rod(m, (x, y, 2.7), (x * 1.32, y * 1.25, -.05), .02, DARK, kind=0, n=3)
    netting(m, [(-3.6, -3.4, 2.7), (3.6, -3.4, 2.7), (3.85, .3, 3.1), (-3.85, .3, 3.1)], 5, nu=9, nv=5, sag=.42, gap=.2)
    return m

def range_tube(name):
    """四公尺基線的光學測距儀：原點在柱頂。兩端各一個進光口，中間是接目鏡（現在接一只鏡頭盒，讀數直接送射擊指揮所）。朝 +y 看。"""
    m = Works(name)
    with m.iron():
        for s in (-1, 1): box(m, (.1, .3, .52), (s * .42, 0, .24), GREEN_D, kind=STL, taper=.7)
        slab(m, -.5, .5, -.2, .2, 0, .08, GREEN_D, STL)
        lathe(m, (-2.1, 0, .52), (1, 0, 0), [(0, .12, STEEL_D), (.05, .16, STEEL_D), (.05, .17, GREEN), (.5, .17, GREEN), (.5, .14, GREEN), (1.35, .15, GREEN), (1.4, .2, GREEN), (2.8, .2, GREEN), (2.85, .15, GREEN), (3.7, .14, GREEN), (3.7, .17, GREEN), (4.15, .17, GREEN), (4.15, .16, STEEL_D), (4.2, .12, STEEL_D)], n=12)
        for s in (-1, 1): slab(m, s * 1.86 - .13, s * 1.86 + .13, .1, .24, .4, .64, GREEN_D, STL); lathe(m, (s * 1.86, .24, .52), (0, 1, 0), [(0, .1, STEEL_D), (.03, .1, STEEL_D), (.03, .085, GLASS), (.05, .06, GLASS)], n=8, kind=0)
    with m.iron(): slab(m, -.26, .26, -.42, -.16, .36, .7, GREY, STL); lathe(m, (.42, 0, .7), (0, 0, 1), [(0, .07, STEEL_D), (.16, .07, STEEL_D)], n=8); lathe(m, (.0, .18, .66), (0, 1, 0), [(0, .11, STEEL_D), (.1, .11, STEEL_D), (.1, .08, EYE), (.14, .04, EYE)], n=8, kind=0); tube(m, [(0, -.38, .38), (0, -.45, .1), (.2, -.2, -.3)], [.035] * 3, DARK, n=5, kind=0)
    return m

def water_tower(name):
    """木造水塔：建造砲台時就搭起來的，之後兼當瞭望。四根方木柱、兩層斜撐、箍桶式的木水箱、錐形木瓦頂、梯子；朝內陸的兩側垂著偽裝網。"""
    m = Works(name); H = 8.2; R = 1.75; m.links.add(0)
    leg = lambda sx, sy, z: (sx * (2.05 - .55 * z / H), sy * (2.05 - .55 * z / H), z)
    for sx in (-1, 1):
        for sy in (-1, 1): slab(m, sx * 2.05 - .42, sx * 2.05 + .42, sy * 2.05 - .42, sy * 2.05 + .42, -.6, .28, CON[1]); tube(m, [leg(sx, sy, .2), leg(sx, sy, H)], [.17, .15], WOOD_D, n=4, kind=WD)
    lv = (.5, 3.2, 5.8, H - .1)
    for a, b in zip(lv, lv[1:]):
        for p, q in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            rod(m, leg(*p, a), leg(*q, b), .075, WOOD, kind=WD, n=4); rod(m, leg(*q, a), leg(*p, b), .075, mul(WOOD, .92), kind=WD, n=4); rod(m, leg(*p, b), leg(*q, b), .1, WOOD_D, kind=WD, n=4)
    for k in range(7): slab(m, -2.35, 2.35, -2.3 + k * .76, -2.3 + k * .76 + .16, H, H + .22, WOOD_D, WD)
    with m.same(): [slab(m, -2.4 + k * .4, -2.4 + k * .4 + .37, -2.45, 2.45, H + .22, H + .3, mul(WOOD, .9 + .06 * (k % 3)), WD) for k in range(12)]
    z0 = H + .3; n = 20                                                            # 水箱：一片一片的桶板、四道鐵箍
    with m.same():
        for k in range(n):
            a, b = math.tau * (k + .03) / n, math.tau * (k + .97) / n; c = lambda r, t, z: V((r * math.cos(t), r * math.sin(t), z)); vs = [c(R, a, z0), c(R, b, z0), V((0, 0, z0)), c(R * .95, a, z0 + 2.7), c(R * .95, b, z0 + 2.7), V((0, 0, z0 + 2.7))]
            m.add(vs, [[0, 2, 1], [3, 4, 5], [0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]], [mul(WOOD, .82 + .3 * ((k * 7) % 5) / 5)] * 6, WD, smooth=False)
    with m.iron(): [lathe(m, (0, 0, z0 + q), (0, 0, 1), [(0, R * (1 - .05 * q / 2.7) + .035, RUST), (.09, R * (1 - .05 * q / 2.7) + .033, RUST)], n=20) for q in (.25, .95, 1.7, 2.4)]
    lathe(m, (0, 0, z0 + 2.65), (0, 0, 1), [(0, R + .32, WOOD_D), (.1, R + .34, WOOD_D), (.5, R * .72, WOOD), (.52, R * .76, WOOD_D), (.95, R * .3, WOOD), (1.25, .08, WOOD_D)], n=16, kind=WD)
    with m.iron(): tube(m, [(0, 0, z0 + .05), (0, 0, .2)], [.12, .12], RUST, n=8, kind=STL); tube(m, [(0, 0, 1.2), (.9, .3, 1.15), (1.6, .5, .2)], [.09] * 3, GREY, n=7, kind=STL); lathe(m, (.45, .15, 1.24), (0, 0, 1), [(0, .04, STEEL), (.14, .04, STEEL), (.14, .18, rgb(0x8e3b2c)), (.19, .18, rgb(0x8e3b2c))], n=9)
    with m.iron():                                                                 # 梯子
        A, B2 = V((-.28, 2.55, 0)), V((-.28, 1.98, z0 + 2.6)); D = V((.56, 0, 0)); rod(m, A, B2, .045, WOOD_D, kind=WD, n=4); rod(m, A + D, B2 + D, .045, WOOD_D, kind=WD, n=4)
        for k in range(28): p = A.lerp(B2, (k + .7) / 28.4); rod(m, p, p + D, .03, WOOD, kind=WD, n=4)
    for x, y in ((-2.35, -2.4), (2.35, -2.4), (2.35, 2.4), (-2.35, 2.4), (-2.35, 0), (2.35, 0)): rod(m, (x, y, H + .25), (x, y, H + 1.25), .05, WOOD_D, kind=WD, n=4)
    for a, b in (((-2.35, 2.4), (-2.35, -2.4)), ((-2.35, -2.4), (2.35, -2.4)), ((2.35, -2.4), (2.35, 2.4)), ((-2.35, 2.4), (-.5, 2.4)), ((.5, 2.4), (2.35, 2.4))): [rod(m, (*a, z), (*b, z), .04, WOOD, kind=WD, n=4) for z in (H + .75, H + 1.2)]
    with m.iron(): slab(m, .9, 1.35, 2.2, 2.6, H + .3, H + 1.0, GREY, STL); lathe(m, (1.12, 2.45, H + 1.0), (0, 0, 1), [(0, .07, STEEL_D), (.35, .07, STEEL), (.35, .17, GREY), (.62, .17, GREY)], n=9); lathe(m, (1.12, 2.58, H + 1.48), (0, 1, 0), [(0, .12, STEEL_D), (.1, .12, STEEL_D), (.1, .09, EYE), (.14, .05, EYE)], n=8, kind=0)
    netting(m, [(-2.42, -2.5, H + 1.2), (-2.42, 2.4, H + 1.2), (-2.75, 2.7, 3.0), (-2.75, -2.8, 3.0)], 8, nu=6, nv=7, sag=-.25, gap=.22); netting(m, [(2.4, -2.48, H + 1.2), (-2.4, -2.48, H + 1.2), (-2.7, -2.8, 4.6), (2.7, -2.8, 4.6)], 19, nu=6, nv=5, sag=-.25, gap=.24)
    return m

def trench_wall(m, seed, niche=False):
    """壕壁：木樁、編條（樹枝編的）、上緣一排沙包。長 4 公尺，長邊沿 x，露出來的那一面朝 +y，高 1.75 公尺。"""
    rnd = random.Random(seed); xs = [-1.95, -1.3, -.65, 0, .65, 1.3, 1.95]
    for x in xs:
        if niche and abs(x) < .9: continue
        tube(m, [(x, .02, -.5), (x + (rnd.random() - .5) * .05, -.05, 1.85 + rnd.random() * .15)], [.07, .06], WOOD_D, n=6, kind=WD)
    spans = ((-2.0, -.95), (.95, 2.0)) if niche else ((-2.0, 2.0),)
    with m.same():
        for a, b in spans:
            for k in range(11):                                                    # 編條：一根在樁前、一根在樁後
                z = .08 + k * .155; n = 12 if not niche else 4; pts = [(a + (b - a) * i / n, .05 * (-1) ** (i // 1 + k) - .05 * z / 1.7, z + (rnd.random() - .5) * .035) for i in range(n + 1)]
                tube(m, pts, [.075] * (n + 1), mul(WICKER, .74 + .28 * rnd.random()), n=4, kind=WD)
    a = [(-.12, -.5), (-.12, 1.68), (-.62, 1.7), (-1.2, 1.5), (-1.9, 1.15), (-1.9, -.5)]; vs = [(x, y, z) for x in (-2.0, 2.0) for y, z in a]      # 挖出來的土堆在壕壁背後，緩緩斜到地面
    m.add(vs, [f for i in range(6) for q in ((i + 1) % 6,) for f in ([i, q, 6 + q], [i, 6 + q, i + 6])] + [[0, i + 1, i] for i in range(1, 5)] + [[6, i + 6, i + 7] for i in range(1, 5)], [EARTH, EARTH, TURF[1], TURF[0], TURF[0], TURF[0]] * 2, 0); bags(m, (-2.0, -.3, 0), (2.0, -.3, 0), 1.6, 2, rnd, short=0)
    return rnd
def trench_a(name): m = Works(name); trench_wall(m, 3); pipe(m, [(-2.0, .16, .95), (0, .15, .9), (2.0, .16, .95)], .035, DARK, clamps=False, n=5); return m
def trench_b(name):
    """帶彈藥壁龕的壕壁：混凝土框、一扇半開的鐵門，裡面疊著彈箱；旁邊一具野戰電話箱。"""
    m = Works(name); trench_wall(m, 8, niche=True)
    for a, b, c, d in ((-.9, -.62, 0, 1.75), (.62, .9, 0, 1.75), (-.62, .62, 1.35, 1.75), (-.62, .62, 0, .3)): slab(m, a, b, -.62, .12, c - (.5 if c == 0 else 0), d, CON[0] if a < 0 else CON[1])
    slab(m, -.62, .62, -.62, -.55, .3, 1.35, INSIDE, 0); [crate(m, *p) for p in ((-.05, -.26, .3), (-.02, -.26, .67), (.0, -.27, 1.03))]
    with m.at(.66, .12, 0, 2.05), m.iron(): slab(m, 0, 1.2, -.03, .03, .32, 1.33, GREEN, STL); [slab(m, .08, 1.12, .03, .07, z, z + .08, GREEN_D, STL) for z in (.5, .8, 1.1)]
    junction(m, -1.45, .1, 1.05, .42, .5, GREEN_D); lamp(m, 0, .12, 1.62)
    return m

def door_net(name):
    """壕溝上的偽裝網：一頭掛在門面頂上的鐵鉤，一頭釘在對面的地上（標準圖畫虛線的那一片）。寬 6、跨 4.6 公尺；原點在門面腳下的正中央。"""
    m = Works(name); netting(m, [(-3.0, .2, 3.45), (3.0, .2, 3.45), (3.2, 4.7, 1.68), (-3.2, 4.7, 1.68)], 14, nu=10, nv=7, sag=.35, gap=.2)
    for x in (-3.1, -1.05, 1.05, 3.1): rod(m, (x, 4.6, 1.9), (x * 1.03, 4.95, 1.35), .05, WOOD_D, kind=WD, n=5)
    for x in (-2.9, 2.9): tube(m, [(x, 2.5, -.3), (x, 2.45, 2.65)], [.08, .06], WOOD_D, n=6, kind=WD)
    return m

def shell_stack(name):
    """露天的彈藥堆：墊木上兩排柳條彈筐、一疊裝藥箱、三發拆出來的砲彈，帆布掀開一半，外圈沙包。"""
    m = Works(name); rnd = random.Random(9)
    for x in (-1.6, -.5, .6, 1.7): slab(m, x - .09, x + .09, -1.0, 1.0, -.1, .1, WOOD_D, WD)
    for i in range(6):
        for j in range(2): basket(m, -1.65 + i * .37, -.42 + j * .4, .1, rnd.random() * 3)
    for i, (x, z) in enumerate(((1.15, .1), (1.18, .47), (1.12, .84))): crate(m, x, -.2, z, turn=(rnd.random() - .5) * .12, col=mul(WOOD, .86 + .1 * i))
    for k in range(3): shell(m, (.3 + k * .24, .55, .19), (0, 1, 0), .68, .08)
    vs = [V((x, y + (rnd.random() - .5) * .1, z)) for x in (-1.95, -1.1, -.25) for y, z in ((-.85, .12), (-.72, .85), (-.4, 1.06), (.05, 1.0 + rnd.random() * .06))]; n = len(vs); fs = []
    for i in range(2):
        for j in range(3): a = i * 4 + j; fs += [[a, a + 4, a + 5], [a, a + 5, a + 1]]
    vs += [v + V((0, .02, -.05)) for v in vs]; fs += [[f[0] + n, f[2] + n, f[1] + n] for f in fs]; rim = [0, 4, 8, 9, 10, 11, 7, 3, 2, 1]
    for a, b in zip(rim, rim[1:] + rim[:1]): fs += [[b, a, a + n], [b, a + n, b + n]]
    m.add(vs, fs, [mul(TARP, .92 + .16 * rnd.random()) for _ in range(n)] + [mul(TARP, .6)] * n, CV)
    bags(m, (-2.3, -1.35, 0), (2.3, -1.35, 0), 0, 4, rnd); bags(m, (-2.55, -1.0, 0), (-2.55, 1.0, 0), 0, 3, rnd); bags(m, (2.4, -1.0, 0), (2.4, .4, 0), 0, 3, rnd)
    return m

def cable_well(name):
    """電纜接線井：混凝土方井、對開的鐵蓋（一扇掀著），旁邊一支野戰線桿把電話線接過來。"""
    m = Works(name); [slab(m, *q, -.6, .34, CON[0]) for q in ((-.85, .85, -.85, -.6), (-.85, .85, .6, .85), (-.85, -.6, -.6, .6), (.6, .85, -.6, .6))]; slab(m, -.6, .6, -.6, .6, -.6, -.1, DARK, 0)
    with m.iron(): slab(m, -.66, 0, -.66, .66, .34, .4, GREEN, STL); [slab(m, -.6, -.06, y, y + .07, .4, .45, GREEN_D, STL) for y in (-.4, .3)]; box(m, (.06, 1.3, .66), (.76, 0, .66), GREEN, rot=(0, .25, 0), kind=STL); lathe(m, (-.2, 0, .4), (0, 0, 1), [(0, .06, STEEL_D), (.08, .06, STEEL_D)], n=7)
    with m.iron(): slab(m, .05, .5, -.4, .3, -.1, .2, GREY, STL); [lathe(m, (.15 + k * .13, -.05, .2), (0, 0, 1), [(0, .045, rgb(0xb9ae98)), (.08, .045, rgb(0xb9ae98))], n=6, kind=0) for k in range(3)]
    tube(m, [(-1.35, -.5, -.6), (-1.35, -.5, 4.6)], [.12, .09], WOOD_D, n=7, kind=WD)
    with m.iron():
        box(m, (1.3, .1, .12), (-1.35, -.5, 4.2), WOOD_D, kind=WD); [lathe(m, (-1.35 + x, -.5, 4.26), (0, 0, 1), [(0, .03, STEEL_D), (.08, .03, STEEL_D), (.08, .06, rgb(0xb9ae98)), (.2, .045, rgb(0xb9ae98))], n=6, kind=0) for x in (-.55, -.2, .2, .55)]
        slab(m, -1.6, -1.12, -.42, -.2, 1.2, 1.75, GREEN_D, STL); tube(m, [(-1.35, -.38, 4.2), (-1.35, -.36, 1.7)], [.03, .03], DARK, n=4, kind=0); tube(m, [(-1.35, -.32, 1.2), (-1.3, -.3, .1), (-.7, -.2, .36)], [.035] * 3, DARK, n=4, kind=0)
    return m

ALL = [ammo_607, shelter_622, power_183, kitchen_645, water_646, light_277, light_stand, light_base, light_drum,
       shelter_twin, engine_283, radio_room, range_post, range_tube, water_tower, trench_a, trench_b, door_net, shell_stack, cable_well]
if __name__ == '__main__':
    want = sys.argv[sys.argv.index('--') + 1].split(',') if '--' in sys.argv else []
    export([f(f.__name__) for f in ALL if not want or f.__name__ in want], 'battery')
