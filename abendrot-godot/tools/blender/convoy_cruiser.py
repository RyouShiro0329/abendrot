# 英國巡洋艦貝爾法斯特號（C35），E 砲擊隊旗艦，1944 年 6 月 6 日清晨在黃金灘、朱諾灘外開火。用法見 convoy.py。
#   全長 187.0、寬 21（1942 年加了突出部）、吃水艏 5.8／艉 6.1 公尺；四軸四槳；舷側裝甲 114、主砲塔最厚 102 公釐；六吋 L/50 十二門、四吋雙聯裝六座、八聯裝砰砰砲兩座、20 公厘雙聯裝五座加單管八座（18 門）、三聯裝 21 吋魚雷管兩座
#     https://en.wikipedia.org/wiki/HMS_Belfast
#   位置與高度量自德文港船廠 1942 年 11 月 16 日的索具竣工圖與縱剖面圖（格林威治博物館）：砲塔、煙囪、桅杆、窗與舷窗、浮筏、錨孔、擋浪板、彈射器、吊車、小艇、水線以下的船尾與舵
#     https://www.rmg.co.uk/collections/objects/rmgc-object-50686
#   六吋砲管長 7.6 公尺：https://en.wikipedia.org/wiki/BL_6-inch_Mk_XXIII_naval_gun ；四吋砲管長 4.57 公尺、砲架俯仰 -10～80 度：https://en.wikipedia.org/wiki/QF_4-inch_naval_gun_Mk_XVI
#   雷達：六吋射控 284、四吋射控 285、對海 273（艦橋後面的燈籠）、對空 281（兩支桅頂）。水上飛機 1943 年 6 月就卸下岸了，所以彈射器是空的、機庫關著。
#   估計的：20 公厘砲每一座的位置（總數有依據；B 砲塔頂上那座照竣工圖）、螺旋槳與舵的大小、砲塔各面的斜度、小艇配色。砰砰砲比竣工圖往後挪 2 公尺（圖上 s108），圍牆才不會和旁邊的四吋砲轉到一起；魚雷管的轉軸偏後，轉出去時尾端才不會撞到甲板室；機艙裡鍋爐與汽輪機的排法（四座鍋爐、四具汽輪機有依據）。海軍部 25 型破碎迷彩只取大塊的深淺交錯，不是照原圖樣。中間那根六吋砲管實船退後 0.76 公尺，完整版三根齊平（遊戲的砲管只會往後座，不支援各根錯開）。
from convoy_kit import *
from ships_guns import extrude, tubes, rod_pom, rod_pom_g

DEEP, MID, LITE, LIGHT, PALE, DIM, DECKC = rgb(0x4e5a62), rgb(0x6f7b80), rgb(0x8a9493), rgb(0x99a19f), rgb(0xa2a9a5), rgb(0x7d8787), rgb(0x565d5e)
PLANK = [rgb(c) for c in (0x7c7564, 0x736c5d, 0x857d6b)]          # 風化的木甲板
SPAR = rgb(0x636d70)
BEL = Lines(187., [(0., .3, 1.7, .1, 9.5), (7., 2.6, 7.6, 1.2, 9.1), (15., 4.3, 15., 2.5, 8.6), (25., 6.1, 25., 4.4, 8.1), (37., 7.8, 37., 6.6, 8.), (55., 9.5, 55., 9.1, 8.), (75.2, 9.9, 75.2, 10.2, 8.), (75.6, 9.9, 75.6, 10.2, 5.3), (100., 9.9, 100., 10.4, 5.), (125., 9.8, 125., 10.1, 5.), (150., 8., 150., 7.6, 5.), (168., 6.1, 168., 4.6, 5.2), (180., 3.2, 180., 2., 5.5), (187., .8, 186., .4, 5.7)],
    draft=6., stem=[(0., 0.), (4., .6), (6., 2.4)], stern=[(0., 0.), (1.5, 6.), (3.5, 14.), (6., 21.)], flat=[(0., .1), (.1, .2), (.22, .5), (.36, .8), (.6, .82), (.75, .5), (.88, .14), (1., .3)], bilge=[(0., 1.), (.12, 1.4), (.28, 3.4), (.4, 6.), (.62, 6.), (.76, 2.4), (.88, 1.1), (1., .9)])
CAMO = [(LITE, [(-3., 2.6), (-3., 11.), (8., 11.), (2., 2.6)]), (DEEP, [(6., 2.6), (14., 11.), (38., 11.), (25., 2.6)]), (DEEP, [(57., 2.6), (51., 9.), (76., 9.), (98., 2.6)]), (LITE, [(98., 2.6), (90., 6.), (117., 6.), (127., 2.6)]), (DEEP, [(151., 2.6), (143., 7.), (170., 7.), (182., 2.6)])]
TURRETS = [(30., 8.3), (39.2, 11.3), (144.2, 10.7), (153.6, 8.4)]          # 四座主砲塔：離船頭、座圈頂高
FOUR = [(8.6, 93.7), (8.7, 106.4), (8., 120.6)]                             # 四吋砲：離中線、離船頭

def turret6(m, s, y, face, col):
    """背景版的六吋三聯裝砲塔 Mk XXIII：正面往後斜的八角形砲室，中間那根砲管退後 0.8 公尺；側面的測距儀罩、頂上的觀測蓋"""
    f = At(0, y, m.Z(s), 0. if face > 0 else AFT); plan = [(2.5, 3.5), (3.7, 1.), (3.7, -3.), (2.5, -4.7)]; plan += [(-u, w) for u, w in plan[::-1]]; h = (1.5, 2.5, 2.5, 2.4)
    vs = [f(u, -.05, w) for u, w in plan] + [f(u * .94, (h + h[::-1])[i], w * .95) for i, (u, w) in enumerate(plan)]
    solid(m, vs, [[i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i] for i in range(8)] + [list(range(8)), [8, 9, 14, 15], [9, 10, 11, 12, 13, 14]], [col] * 8 + [col, mul(col, .92), mul(col, .85)])
    for u in SIDES: slab(m, f, (1., .8, 1.2), (u * 3.8, 1.7, -2.3), col); plates(m, [flat(*f(u * 1.6, 2.44, -1.9), .9, .9, STEEL), tile(At(*f(u * 3.62, 1., -.8), f.yaw + u * OUT), 0, 0, .8, 1.5, STEEL)])
    slab(m, f, (1.1, .6, 1.3), (0, 2.6, -.6), col, taper=.8)
    for u in (-1.75, 0, 1.75): b = -.8 if u == 0 else 0.; spar(m, [f(u, 1.05, 2.2), f(u, 1.25, 3.9 + b), f(u, 1.26, 3.95 + b), f(u, 1.75, 9.2 + b)], [.46, .42, .27, .2], STEEL, 4, STL)

def twin4(m, x, y, s, yaw, col):
    """四吋雙聯裝高射砲 Mk XIX：圓座、前面斜的砲盾、兩根砲管"""
    f = At(x, y, m.Z(s), yaw)
    if FINE: post(m, x, m.Z(s), y - .1, y + .16, 2., DIM, 1.94, DARK, 12); return m.mount('heavy', x, y + .16, m.Z(s), yaw)
    prism(m, oval(x, m.Z(s), 1.9, 1.9, 6), y - .2, y + .4, DARK)
    solid(m, [f(u * w, v, d) for v, d, w in ((.35, 1.3, 1.5), (1.4, 1.5, 1.5), (2.5, .5, 1.25), (2.3, -1.3, 1.25), (.35, -1.3, 1.5)) for u in SIDES], [[j * 2, j * 2 + 1, (j + 1) % 5 * 2 + 1, (j + 1) % 5 * 2] for j in range(5)] + [[0, 2, 4, 6, 8], [1, 3, 5, 7, 9]], [col, col, col, mul(col, .6), col, col, col])
    for u in (-.55, .55): spar(m, [f(u, 1.5, .6), f(u, 3., 5.)], [.22, .13], STEEL, 3, STL)

def pompom(m, x, y, s, yaw, col):
    """八聯裝兩磅砰砰砲：圓形平台、方砲架、上下兩排各四根砲管"""
    f = At(x, y, m.Z(s), yaw); cup(m, ring(x, m.Z(s), 3.3 if FINE else 2.3, 3.3 if FINE else 2.3, 8, 14), y - .3, y + (.6 if FINE else .9), col, STEEL, .45 if FINE else .7)
    if FINE: post(m, x, m.Z(s), y + .1, y + .3, 2.1, DIM, 2., DARK, 16); return m.mount('pom', x, y + .3, m.Z(s), yaw)
    slab(m, f, (2.6, 1.7, 1.9), (0, 1.1, -.2), col, taper=.8); slab(m, f, (3.4, .9, 1.2), (0, 1., -.3), STEEL)
    for u in (-.9, -.3, .3, .9):
        for v in (1.2, 1.75): spar(m, [f(u, v, .5), f(u, v + .9, 2.5)], [.17, .13], STEEL, 3, STL)

def boat(m, kind, x, y, s, L, W, col, cabin):
    """艦載小艇：尖頭、方尾；cabin＝0 蓋帆布、1 有艙房"""
    if FINE: return m.mount(kind, x, y, m.Z(s), 0.)
    f = At(x, y, m.Z(s)); st = [(-.5, .7, .1), (0., 1., 0.), (.32, .74, .05), (.5, .06, .3)]; H = W * .5
    vs = [f(u * W / 2 * k * (.45 if v == 0 else 1.), lo if v == 0 else H + max(0., t) * .5, L * t) for t, k, lo in st for u, v in ((-1, 0), (-1, 1), (1, 1), (1, 0))]
    solid(m, vs, [[j * 4 + i, j * 4 + (i + 1) % 4, j * 4 + 4 + (i + 1) % 4, j * 4 + 4 + i] for j in range(3) for i in range(4)] + [[0, 1, 2, 3], [12, 13, 14, 15]], [col, COVER if not cabin else PLANKS, col, KEEL] * 3 + [col, col])
    if cabin: slab(m, f, (W * .62, .9, L * .32), (0, H + .35, -L * .02), col, taper=.86); plates(m, [tile(At(*f(u * W * .305, H + .45, -L * .02), u * OUT), 0, 0, L * .26, .32, WINDOW) for u in SIDES])

def finder(m, x, s, y0, y1, r, yaw, kind, col):
    """射控指揮儀：圓座、方頭、左右伸出去的測距儀"""
    post(m, x, m.Z(s), y0, y1, r * 1.1, col, r, None, 14 if FINE else 6 if r < 1.4 else 8)
    if FINE: m.last = len(m.parts) - 1; return m.mount(kind, x, y1, m.Z(s), yaw)
    g = At(x, y1 - .1, m.Z(s), yaw)
    if kind == 'control': post(m, x, m.Z(s), y1 - .1, y1 + 2., 2.1, PALE, 1.7, DIM, 8); spar(m, [g(-3.1, 1.1, 0), g(3.1, 1.1, 0)], .34, DIM, 4); return on_end(m, s - 2.1, [(0, y1 + 1.1, 1.6, .5)])
    slab(m, g, (2.3, 1.7, 2.3), (0, .8, 0), PALE, taper=.84); spar(m, [g(-2., .9, .2), g(2., .9, .2)], .26, DIM, 4); plates(m, [tile(g, 0, 1.1, 1.3, .4, WINDOW, 1.12)])

def belfast():
    m = Boat('convoy_cruiser', 187.); m.least = dict(fore=.4, mast=.4); Z = m.Z; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw)
    # ---- 船殼：艏樓甲板到 75 公尺處下一階；三塊灰交錯的破碎迷彩 ----
    BEL.build(m, [(.6, SMOKE), (2.6, DEEP), (99., MID)], DECKC, [('engine', 88., 126., 4.2), ('steer', 160., 180., 4.2)], CAMO); m.mark('hull')
    LINE = rgb(0x434e55); strake(m, 2.7, 4., 184., LINE, .22); strake(m, 5.4, 3.4, 73.6, LINE, .22); seams(m, [(s, 2.8, 5.3) for s in (12., 29., 47., 65.)] + [(s, 2.8, 4.6) for s in (83., 101., 119., 137., 160.)] + [(s, .7, 2.6) for s in (38., 74., 110., 146.)], LINE, .2)
    ports(m, [(s, 6.6) for s in (10.4, 17.5, 24.8, 33.5, 41.6, 43.6, 46.8, 48., 50.2, 52.6, 55.1, 57.3, 59.7, 61.8, 63.7, 68., 69.2, 71.8)] + [(s, 3.8) for s in (16.7, 26.7, 36., 43.7, 51.5, 148.2, 157.5, 165.7, 174.2, 179.8)], .55)          # 位置照竣工圖
    rust(m, [(22., 7.4, 2.8, .5), (39., 7.2, 3., .55), (58.6, 7.2, 2.6, .5), (81., 4.6, 2.2, .45), (104., 4.4, 2.4, .5), (131., 4.4, 2., .45), (152., 4.4, 2.3, .5)]); anchor(m, 6., 7.4, SMOKE)
    slab(m, f(0, 6.7, 75.8), (19.4, 3., .4), (0, -.1, 0), LITE); on_end(m, 76., [(x, 6.4, 1.1, 1.9, SMOKE) for x in (-5.6, 5.6)], AFT)          # 艏樓後端的隔艙壁
    # ---- 前甲板：擋浪板、起錨機、錨鏈 ----
    m.go('deck', 'hull')
    for sd in SIDES:
        sweep(m, [[(sd * x, 8., Z(s)), (sd * x, 8., Z(s + .7)), (sd * x, 9.5, Z(s + .3))] for x, s in ((.05, 23.2), (5.4, 25.6))], MID); post(m, sd * 1.4, Z(14.6), 8.4, 9.7, .9, DIM, .6, SMOKE, 14 if FINE else 6)
        if not FINE: spar(m, [(sd * 1.4, 9., Z(13.6)), (sd * 1.5, 9.4, Z(6.6))], .2, SMOKE, 3, STL)
        bollard(m, 19.4, sd); bollard(m, 170., sd)
    hatch(m, 163.6, 166., 1.2, 5.2, .7, DIM, STEEL); hatch(m, 19., 21., 1., 8.4, .6, DIM, STEEL)
    # ---- 艦橋：前緣圓弧。下層和兩舷齊平的是空了的飛機庫 ----
    m.go('house', 'hull'); sh = side_plan(m, [(35.7, 3.2), (36.8, 4.4), (48., 4.8)]); tier(m, sh, 7.8, 11.1, LIGHT, DECKC, lip=.3); m.mark('fore'); on_side(m, 4.6, [(s, 9.4, .55, .55) for s in (38.4, 40.6, 42.8)])
    m.go('house', 'hangar'); hg = tier(m, side_plan(m, [(45.8, 1.6), (48., 4.6), (52., 6.4), (57., 7.4), (61., 9.4), (66.4, 9.4)]), 7.8, 14.1, LIGHT, DECKC, lip=.15); m.mark('hangar')
    glaze(m, hg, 12.6, .55, .55, 1.9, z0=Z(61.)); on_side(m, 9.4, [(62.4, 12.4, .55, .55), (64.8, 12.4, .55, .55)]); on_end(m, 66.4, [(-5.6, 10.8, 5.4, 5.4, DIM), (5.6, 10.8, 5.4, 5.4, DIM), (0, 9., 1.2, 2., SMOKE)], AFT); on_end(m, 66.4, [(x, 10.8, .2, 5.4, SMOKE, .16) for x in (-7., -5.6, -4.2, 4.2, 5.6, 7.)], AFT)
    m.go('bridge'); b = tier(m, side_plan(m, [(46.2, 1.8), (48.2, 4.1), (52., 5.), (62.6, 5.)]), 14., 17.7, PALE, DECKC); m.mark('b1'); glaze(m, b, 14.9, .7, .6, 1.05, z0=Z(52.)); on_side(m, 5., [(53.8, 15.6, .6, .6), (56., 15.6, .6, .6)] + door(60., 14.1, LIGHT))
    c = side_plan(m, [(45.6, 2.), (47.9, 4.8), (52., 5.6), (62.8, 5.6)]); cup(m, c, 17.4, 19.4, LIGHT, DECKC, 1.2); m.mark('b2'); glaze(m, c, 18.7, .62, .8, .95, z0=Z(60.)); slab(m, f(0, 18.2, 52.), (3.4, 1.9, 3.), (0, .5, 0), LIGHT, taper=.9)
    # 射控：六吋指揮塔、雷達燈籠、兩側的高射砲指揮儀
    m.go('directors', 'bridge'); finder(m, 0, 55.4, 18., 21.6, 1.7, 0., 'control', PALE)
    for x, s in ((-.9, 58.8), (.9, 58.8), (-.9, 60.8), (.9, 60.8)): spar(m, [(x, 18., Z(s)), (x * .8, 24.6, Z(59.8 + (s - 59.8) * .8))], .13, DIM)
    if FINE: post(m, 0, Z(59.8), 24.4, 24.7, 1.75, DIM, 1.7, DECKC, 12); m.mount('search', 0, 24.7, Z(59.8), 0.)
    else: post(m, 0, Z(59.8), 24.4, 27., 1.35, LIGHT, 1.2, SMOKE, 8); plates(m, [tile(At(0, 25.7, Z(59.8), i * OUT), 0, 0, .9, 1.7, STEEL, 1.3) for i in range(4)])
    for x, s, y in ((-7.9, 60., 13.9), (7.9, 60., 13.9), (0, 127.8, 14.)):
        if s > 90: m.go('directors', 'after')
        finder(m, x, s, y if s < 90 else 12.7, y + 1.7, 1.1, 0. if s < 90 else AFT, 'dual', LIGHT)
    finder(m, 0, 135.4, 12.7, 14.4, 1.4, AFT, 'control' if FINE else 'dual', LIGHT)
    # ---- 中段：彈射器那一段是低的露天甲板；後面是兩支煙囪之間的四吋砲甲板，底下兩側開口裡是魚雷管 ----
    m.go('house', 'waist'); tier(m, box_plan(m, 79.6, 124.6, 5.6), 4.8, 9.8, LIGHT, DECKC); m.mark('w1'); on_end(m, 79.6, [(-3.4, 6.2, 1.1, 2., SMOKE), (3.4, 6.2, 1.1, 2., SMOKE), (0, 7.6, 1.6, 1., STEEL)])
    tier(m, box_plan(m, 91.2, 124.6, 9.3), 7.4, 9.9, LIGHT, DECKC); m.mark('w2'); on_side(m, 9.3, [(s, 8.7, .55, .55) for s in (92.8, 96., 99., 102., 111.6, 114.6, 117.4)])
    tier(m, box_plan(m, 105.4, 124.5, 9.2), 4.8, 7.6, MID); m.mark('w3'); tier(m, box_plan(m, 91.3, 94., 9.2), 4.8, 7.6, MID); on_end(m, 91.3, [(-7.6, 6.2, 1.1, 2., SMOKE), (7.6, 6.2, 1.1, 2., SMOKE)])
    m.go('house', 'after'); j = tier(m, box_plan(m, 124.4, 141.7, 5.8), 4.8, 10.2, LIGHT, DECKC, lip=.25); m.mark('a1'); on_side(m, 5.8, [(s, 8.8, .5, .5) for s in (126.4, 130.4, 134., 137.5, 141.)] + door(128.6, 5., PALE))
    k = tier(m, box_plan(m, 125.6, 138.4, 4.2), 10., 12.9, PALE, DECKC, lip=.25); m.mark('a2'); on_side(m, 4.2, [(s, 11.6, .6, .6) for s in (127., 129.4, 131.8, 134.2, 136.6)]); on_end(m, 138.4, [(-2.4, 11.3, 1.1, 1.9, SMOKE), (2.4, 11.3, .6, .6)], AFT)
    tier(m, box_plan(m, 141., 148.1, 4.2), 4.8, 10.5, LIGHT, DECKC); on_side(m, 4.2, [(s, 7., .5, .5) for s in (144.8, 147.)]); m.mark('a3'); tier(m, box_plan(m, 148., 158.6, 3.9), 4.8, 8.2, LIGHT, DECKC); m.mark('a4'); on_side(m, 3.9, [(s, 6.6, .5, .5) for s in (151., 154.)]); on_end(m, 158.6, [(0, 6.2, 1.1, 2., SMOKE), (2.2, 6.7, .5, .5), (-2.2, 6.7, .5, .5)], AFT)
    # ---- 煙囪：微微後傾，頂上一圈深色的蓋、裡面凹下去 ----
    for s, y1, zone in ((89.9, 20.6, 'funnelf'), (116.4, 19.9, 'funnela')):
        m.go('funnel', zone); n = 16 if FINE else 10
        r = lambda q, y, w=2.1, l=3.: [(q * w * math.cos(t), y - q * l * math.sin(t) * .12, Z(s + (y - 9.6) * .1) + q * l * math.sin(t)) for t in ((i + .5) / n * math.tau for i in range(n))]
        v = [r(1.05, 9.4), r(1., y1 - 1.7), r(1.1, y1 - 1.6), r(1.08, y1), r(.86 if not FINE else 1., y1 - .15), r(.8 if not FINE else .97, y1 - 1.5)]; solid(m, [p for q in v for p in q], [[a * n + i, a * n + (i + 1) % n, a * n + n + (i + 1) % n, a * n + n + i] for a in range(5) for i in range(n)] + [list(range(n)), list(range(5 * n, 6 * n))], [PALE] * n + [SMOKE] * (4 * n + 2), PAINT, range(n)); m.last = len(m.parts) - 1; m.mark(zone)
        if not FINE: spar(m, [(0, 9.8, Z(s - 3.4)), (0, y1 + .6, Z(s - 2.3))], .22, DIM, 4); on_side(m, 2.16, [(s + .5, y1 - 3.4, 1.7, .9, STEEL), (s + .3, 13., .8, 1.8, DIM)])
        if s < 100: [vent(m, sd * 3.9, s + 2.6, 9.8, 1.7, .55, LIGHT) for sd in SIDES]
    # ---- 桅杆：三腳桅，主桿下端往前、兩根斜撐在後面叉開（竣工圖的側面與俯視都是這樣） ----
    for s, front, foot, back, y0, ys, y1, top, w, h2, zone in ((62.8, 61.3, 3., 65.7, 18., 14., 29.6, 39.4, 4.2, 32., 'fore'), (111., 109.2, 2.6, 114.2, 9.8, 9.8, 26., 34., 3., 28., 'mast')):
        m.go('rig', zone); spar(m, [(0, y0, Z(front)), (0, y1, Z(s + .4))], [.42, .3], SPAR, 9 if FINE else 6); spar(m, [(0, y1 - .2, Z(s + .4)), (0, top, Z(s + .7))], [.28, .1], SPAR, 5)
        for sd in SIDES: spar(m, [(sd * foot, ys, Z(back)), (0, y1 - .6, Z(s + .5))], [.3, .2], SPAR, 7 if FINE else 4)
        cup(m, ring(0, Z(s + .4), 1.6, 1.5, 6, 12), y1 - .4, y1 + 1., DIM, DECKC, .9); m.mark(zone); spar(m, [(-w, h2, Z(s + .6)), (w, h2, Z(s + .6))], .13, SPAR); spar(m, [(-w * .7, h2 - 4.4, Z(s + .5)), (w * .7, h2 - 4.4, Z(s + .5))], .12, SPAR); spar(m, [(-1.5, top - .4, Z(s + .7)), (1.5, top - .4, Z(s + .7))], .09, SPAR)
    # ---- 主砲、四吋砲、砰砰砲、20 公厘 ----
    m.go('main', 'hull')
    if FINE: [well(m, 0, Z(s), h - (2.4 if i in (0, 3) else .8), h, 3.35, LIGHT, 12, deep=.4) for i, (s, h) in enumerate(TURRETS)]
    else:
        post(m, 0, Z(30.), 7.8, 8.3, 3.3, LIGHT, None, None, 10); post(m, 0, Z(39.2), 11., 11.3, 3.3, LIGHT, None, None, 10)
        for (s, y), d in zip(TURRETS, (1, 1, -1, -1)): turret6(m, s, y, d, PALE)
    m.go('guns', 'waist')
    for sd in SIDES:
        for x, s in FOUR: twin4(m, sd * x, 9.9 + .1 * FINE, s, sd * ((.75 if s < 115 else 1.2) if not FINE else OUT), PALE)
        post(m, sd * 4.2, Z(110.3), 9.7, 10.7, 1.5, LIGHT, None, None, 10 if FINE else 6); pompom(m, sd * 4.2, 10.8, 110.3, sd * (1.3 if not FINE else OUT), LIGHT)
        # 20 公厘：機庫頂、後上層建築各一對雙聯裝（加上 B 砲塔頂一座），艏樓甲板兩對、後甲板兩對單管
        for x, s, y, a, k, zone in ((8.6, 64.2, 14.1, 1.2, 'light', 'hangar'), (4.6, 131.4, 12.9, 1.6, 'light', 'after'), (7.4, 47.4, 8., 1., 'single', 'hull'), (8.3, 52.2, 8., 1.2, 'single', 'hull'), (6.7, 143.6, 5., 1.9, 'single', 'hull'), (2.4, 175.6, 5.4, 2.4, 'single', 'hull')):
            if not FINE and s in (131.4, 47.4, 143.6): continue
            m.go('guns', zone); y < 6. or cup(m, ring(sd * x, Z(s), 1.5, 1.5, 6, 9), y - .1, y + 1.2, LIGHT, DECKC, .9 if not FINE else .95); twenty(m, f(sd * x, y + (.3 if y > 6. and not FINE else .25 if FINE and y > 6. else .1 if FINE else 0.), s, sd * a), LIGHT, kind=k)
        for x, s, y, zone in ((2.8, 122.6, 9.8, 'waist'), (5.8, 64.6, 14., 'hangar')):          # 探照燈
            m.go('guns', zone); post(m, sd * x, Z(s), y, y + 1.6, .8, DIM, .6, None, 9 if FINE else 5)
            if FINE: m.mount('lamp', sd * x, y + 1.6, Z(s), sd * OUT)
            else: g = f(sd * x, y + 1.4, s, sd * 1.2); spar(m, [g(0, 1., -.7), g(0, 1., .75)], [.6, .85], LIGHT, 6); plates(m, [tile(g, 0, 1., 1., 1., GLASS, .8)])
        m.go('guns', 'waist')
        if FINE: post(m, sd * 8., Z(102.9), 4.9, 5.5, 1.1, DIM, 1., DARK, 10); m.mount('tubes', sd * 8., 5.5, Z(102.9), 0.)          # 魚雷管
        else: spar(m, [(sd * 8.2, 6.2, Z(95.2)), (sd * 8.2, 6.2, Z(103.6))], .3, STEEL, 5, STL); spar(m, [(sd * 8.9, 6.2, Z(95.2)), (sd * 8.9, 6.2, Z(103.6))], .3, STEEL, 5, STL); slab(m, f(sd * 8.5, 5., 100.), (1.6, 1., 1.8), (0, .4, 0), DIM)
    # ---- 彈射器、兩具飛機吊車（收平、往前指） ----
    m.go('crane', 'catapult')
    if not FINE: slab(m, f(0, 5.4, 76.9), (18.6, .7, 1.3), (0, .6, 0), DIM); slab(m, f(0, 5.2, 76.9), (1.9, .8, 2.6), (0, .1, 0), STEEL); plates(m, [flat(0, 6.33, Z(76.9), 18., .35, SMOKE)])
    m.go('crane', 'waist')
    for sd in SIDES:
        post(m, sd * 5.2, Z(88.), 9.7, 12., 1.3, LIGHT, 1., None, 12 if FINE else 7)
        if FINE: m.mount('crane', sd * 5.2, 12., Z(88.), 0.); continue
        slab(m, f(sd * 5.2, 11.8, 88.4), (1.8, 1.6, 2.2), (0, .6, 0), LIGHT, taper=.9); a, e = V((sd * 5.4, 12.4, Z(87.4))), V((sd * 6.7, 13.4, Z(71.4)))
        for x, y in ((-.55, -.5), (.55, -.5), (0, .7)): spar(m, [a + V((x, y, 0)), e + V((x * .3, y * .3, 0))], .13, DIM)
        for i in range(4): u, w = i / 4, (i + 1) / 4; p, q = a.lerp(e, u), a.lerp(e, w); d = lambda t: 1 - .7 * t; spar(m, [p + V((0, .7 * d(u), 0)), q + V(((-.55 if i % 2 else .55) * d(w), -.5 * d(w), 0))], .09, DIM)
        spar(m, [e, (e.x, e.y - 2.4, e.z), (e.x, e.y - 2.6, e.z), (e.x, e.y - 3.3, e.z)], [.08, .08, .28, .2], SMOKE)
    # ---- 小艇：兩支煙囪之間、後煙囪兩旁、舷外吊著的兩艘 ----
    m.go('boats', 'waist')
    for x, s, L, W, y, c, k in ((1.55, 98.8, 10.6, 2.7, 10.3, 1, 'launch'), (4.1, 99.8, 8.4, 2., 10.2, 0, 'whaler'), (4.4, 117.6, 7.6, 1.9, 10.2, 0, 'whaler')):
        for sd in SIDES: boat(m, k, sd * x, y, s, L, W, LIGHT, c); (slab(m, f(sd * x, 9.8, s), (W * .5, .8, L * .6), (0, .2, 0), DIM) if not FINE else [slab(m, f(sd * x, 9.9, s + d), (W * .7, .5, .3), (0, .2, 0), DIM, taper=1.2) for d in (-L * .24, L * .2)])
    for sd in SIDES:
        boat(m, 'cutter', sd * 11.6, 6.2, 113.6, 9.8, 2.5, LIGHT, 0)
        for d in (-3.2, 3.2): spar(m, [(sd * 9.2, 7.8, Z(113.6 + d)), (sd * 10., 10.6, Z(113.6 + d)), (sd * 11.6, 10.9, Z(113.6 + d)), (sd * 11.6, 7.3 + .2 * FINE, Z(113.6 + d))], [.2, .18, .14, .07], DIM)
    # ---- 救生浮筏：一排排直掛在牆上（位置照竣工圖；背景版少掛幾個） ----
    m.go('rafts', 'hangar')
    for w, h, ss, few, zone in ((9.4, 9.7, [54.6 + 1.9 * i for i in range(7)][3:], (59.4, 61.2, 63., 64.8), 'hangar'), (5.8, 7.1, (132.2, 134.4, 136.6, 138.8), (132.6, 134.6, 136.6), 'after'), (9.3, 7.2, (119.6, 121.7, 123.8), (120.4, 122.4), 'waist')):
        m.zone = zone
        for sd in SIDES: [raft_on(m, f(sd * w, h, s, sd * OUT), 1.5, 2.9) for s in (ss if FINE else few)]
    if FINE: belfast_more(m)
    return m.seal()

# ---- 完整版的細節 ----

def machinery(m, floor, boilers, turbines, shafts):
    """輪機艙裡面：鍋爐（圓頂的方箱、兩側的水鼓）、汽輪機（一大一小兩個圓筒）與減速齒輪箱、往後的大軸。艙頂掀開才看得到"""
    for x, s in boilers:
        i = len(m.parts); block(m, (4.4, 4.4, 5.6), (x, floor + 2.3, m.Z(s)), LAGGING, PLAIN, taper=.8); post(m, x, m.Z(s), floor + 4.4, floor + 6.6, 1.2, DIM, 1., SMOKE, 8); [tube(m, [P(x + d * 2.1, floor + .9, m.Z(s) - 2.9), P(x + d * 2.1, floor + .9, m.Z(s) + 2.9)], [.55 * K] * 2, STEEL, n=6, kind=STL) for d in SIDES]; block(m, (3., .8, .2), (x, floor + 1.4, m.Z(s) + 2.85), DARK, STL); group(m, i)
    for x, s in turbines:
        i = len(m.parts); rows = [(-2.6, .5), (-2.2, 1.), (.2, 1.3), (.9, 1.3), (1.2, .6)]; tube(m, [P(x - .9, floor + 1.7, m.Z(s) - d) for d, _ in rows], [r * K for _, r in rows], LAGGING, n=8, kind=PLAIN); bar(m, (x + 1.3, floor + 1.7, m.Z(s) + 1.9), (x + 1.3, floor + 1.7, m.Z(s) - 1.1), .75, LAGGING, n=7, kind=PLAIN); block(m, (3.8, 2.6, 1.7), (x, floor + 1.4, m.Z(s) - 2.1), rgb(0x59664f), taper=.86); block(m, (3.4, .5, 4.4), (x, floor + .2, m.Z(s) + .4), STEEL); group(m, i)
    for x, s0, s1 in shafts: bar(m, (x, floor + 1.1, m.Z(s0)), (x, floor + 1.1, m.Z(s1)), .22, STEEL, n=7)

def belfast_more(m):
    Z = m.Z; D = m.high; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw); one = lambda sd, rows, y: [(sd * x, y, Z(s)) for s, x in rows]
    # ---- 水線以下：舭龍骨、四軸四槳與人字架、一片舵 ----
    m.go('steer')
    for sd in SIDES:
        for x, y, s0, s1, r in ((2.7, -4.4, 150., 171.6, 1.7), (6.2, -4., 134., 158.6, 1.7)):
            bar(m, (sd * x, y + .5, Z(s0)), (sd * x, y, Z(s1)), .27, RED, n=8, kind=PAINT); screw(m, sd * x, y, Z(s1 + .7), r, BRONZE, .38, 3, sd * .5); bar(m, (sd * x, y, Z(s1 - 1.)), (sd * max(.4, x - 1.8), -2.6, Z(s1 - 1.6)), .2, RED, n=5, kind=PAINT); bar(m, (sd * x, y, Z(s1 - 1.)), (sd * (x - .4), -2.4, Z(s1 - 1.6)), .2, RED, n=5, kind=PAINT)
    sweep(m, [[(d * k, y, Z(s)) for s, y in ((177.2, -1.), (181.6, -.8), (181.2, -5.2), (177.6, -5.7))] for d, k in ((-.26, 1.), (.26, 1.))], RED); machinery(m, -4.6, (), (), ())
    i = len(m.parts); post(m, 0, Z(178.6), -3., 3., .32, STEEL, n=8, kind=STL); block(m, (3.8, .4, .7), (0, 2.4, Z(178.2)), rgb(0x59664f)); [bar(m, (sd * 1.6, 2.4, Z(178.)), (sd * 1.6, 2.4, Z(173.6)), .24, STEEL, n=7) for sd in SIDES]; block(m, (4.4, 1.5, 1.5), (0, 1.9, Z(172.6)), LAGGING, PLAIN, taper=.9); block(m, (1.2, 1.6, 1.2), (0, 2., Z(168.)), DIM); group(m, i)
    m.go('engine'); machinery(m, -5.05, [(sd * 3., s) for s in (92.6, 113.) for sd in SIDES], [(sd * 3.4, s) for s in (101.6, 121.4) for sd in SIDES], [(sd * 6.6, 104., 125.) for sd in SIDES])
    m.zone = 'hull'; m.use('hull')
    for sd in SIDES: i = len(m.parts); sweep(m, [[(sd * (abs(skin(m, sd, s, -4.4, 0.)[0]) + o), -4.4 - d, Z(s)) for o, d in ((-.5, -.1), (e, .55), (-.5, .15))] for s, e in ((62., .0), (68., .6), (108., .6), (114., .0))], RED); stick(m, i)
    # ---- 舷側：爬梯、排水口、繫艇桿、裝甲帶的板縫、收起來的舷梯 ----
    for sd in SIDES:
        i = len(m.parts)
        for s, y0, y1 in ((44., .8, 7.6), (78.4, .8, 4.9), (128., .8, 4.7)): x = min(skin(m, sd, s, y, 0.)[0] * sd for y in (y0, y1)); n = round((y1 - y0) / .8); [block(m, (.2, .08, .6), (sd * (abs(skin(m, sd, s, y, 0.)[0]) + .06), y, Z(s)), DIM) for y in (y0 + (y1 - y0) * k / n for k in range(n + 1))]
        for s in range(30, 170, 12): block(m, (.26, .24, .42), (skin(m, sd, s, 1.5, .06)[0], 1.5, Z(s)), DARK, PLAIN)
        for s0, s1, y in ((52., 62., 4.4), (112., 122., 3.9)): bar(m, (skin(m, sd, s0, y, .22)[0], y, Z(s0)), (skin(m, sd, s1, y, .22)[0], y, Z(s1)), .13, DIM, n=5, kind=PAINT)
        slab(m, f(sd * (m.wide(132) + .1), 4.7, 132.), (.5, .5, 7.2), (0, 0, 0), DIM); stick(m, i)
    # ---- 甲板：木板、欄杆、錨鏈、纜樁、捲盤、通風筒、艙口、櫃子 ----
    planks(m, 1.6, 75., 20, PLANK); planks(m, 124.8, 184.6, 18, PLANK); m.use('hull'); deck_seams(m, 76., 91., mul(DECKC, .84), 3.)
    for sd in SIDES:
        fence(m, edge(m, sd, 1., 33., .25, 8.)); fence(m, edge(m, sd, 33., 73.4, .25, 14.)); fence(m, edge(m, sd, 78.8, 90.6, .25, 12.)); fence(m, edge(m, sd, 126.4, 168., .25, 14.)); fence(m, edge(m, sd, 168., 185.6, .25, 6.))
        i = len(m.parts); n = 13; pipe(m, [(sd * 2.4, 7.9, Z(5.4)), (sd * 2.2, D(6.6) + .5, Z(6.8))] + [(sd * (2.2 - .8 * k / n), D(6.8) + .36, Z(6.8 + 6.9 * k / n)) for k in range(1, n + 1)], [.2] * 2 + [.27 if k % 2 else .15 for k in range(n)], DARK, 4, STL)
        post(m, sd * 1.4, Z(14.6), 8.3, 8.8, 1.35, DIM, 1.3, DARK, 14); post(m, sd * 1.4, Z(14.6), 9.5, 9.95, 1.05, DIM, .9, DARK, 14); slab(m, f(sd * 2., D(9) + .1, 9.4), (.9, .6, 1.3), (0, .3, 0), DIM); slab(m, f(sd * 2., D(9) + .1, 9.4), (1.2, .22, .4), (0, .7, 0), DARK, STL); group(m, i)
        for s in (4.6, 32.4, 70.6): bollard(m, s, sd)
        for s in (81.4, 141., 156.4, 180.4): bollard(m, s, sd, inset=.85)
        for s, x, h in ((11.6, 2.4, .8), (43., 7.2, 1.2), (161.4, 3.4, .9), (172.6, 3.2, .8), (146., 5.6, 1.)): vent(m, sd * x, s, D(s) + .1, h, .3, DIM)
        reel(m, sd * 6.6, D(45) + .85, Z(45.2), .7, 1.1, DIM); reel(m, sd * 4.8, D(163) + .85, Z(161.), .7, 1.1, DIM)
        i = len(m.parts); rows = [(-2., .08), (-1.5, .32), (.6, .38), (1.9, .12)]; tube(m, [P(sd * 6.9, 8.75, Z(56.6) + d) for d, _ in rows], [r * K for _, r in rows], LIGHT, n=8, kind=PAINT); block(m, (2.2, .1, .8), (sd * 6.9, 8.78, Z(57.4)), LIGHT); block(m, (.5, .5, 1.6), (sd * 6.9, 8.4, Z(56.6)), DIM); group(m, i)          # 破雷衛
        boxes(m, [(sd * x, s, D(s) + .15, w, h, L, c) for x, s, w, h, L, c in ((6., 38., .8, .9, 1.6, LIGHT), (6.8, 50., .8, .9, 1.5, DIM), (8.8, 60.2, .7, .9, 1.6, LIGHT), (4.6, 152.4, .8, .9, 1.5, DIM), (8.4, 86., .8, .9, 1.5, DIM))], (1,))
        steps(m, (sd * 8.3, 5.4, Z(79.)), (sd * 8.3, 8.16, Z(76.1)), 1., DIM); steps(m, (sd * 5.4, 8.1, Z(41.4)), (sd * 4., 11.1, Z(44.4)), .9, DIM); i = len(m.parts); [sweep(m, [[(sd * x + d, 8., Z(s) - .3), (sd * x + d, 8., Z(s) - 1.4), (sd * x + d, 9.2, Z(s) - .35)] for d in (-.07, .07)], MID) for x, s in ((1.2, 23.7), (2.8, 24.4), (4.4, 25.1))]; group(m, i)
    m.use('hull'); fence(m, [(-.7, D(186.6), Z(186.4)), (0, D(187), Z(186.9)), (.7, D(186.6), Z(186.4))], 1.2); bar(m, (0, D(1) - .1, Z(1.2)), (0, D(1) + 4.6, Z(.6)), .1, STEEL, .05, n=5); bar(m, (0, D(186), Z(185.6)), (0, D(186) + 4., Z(186.6)), .1, STEEL, .05, n=5); [wire(m, (sd * .9, D(3) + .1, Z(3.2)), (0, D(1) + 3., Z(.8))) for sd in SIDES]
    post(m, 0, Z(172.4), 5.1, 6.1, .7, DIM, .55, DARK, 12); boxes(m, [(0, 159.8, 5.1, 1.6, .9, 1.2, DIM), (0, 178.6, 5.4, 1.4, .8, 1.6, DIM)])          # 艉絞盤、天窗
    # ---- 砲塔座之間的甲板室、機庫 ----
    m.use('fore'); on_side(m, 4.7, door(45.2, 8.1, PALE)); louvres(m, 4.55, [(40.1, 9.7, 1., .8)]); lockers(m, 4.5, [(37.6, 8.9, .4, 1.4, .9, DIM), (41.8, 8.9, .45, 1.2, .9, PALE)]); fence(m, side_plan3(m, [(44.6, 4.7), (46.4, 4.7)], 11.12)); [ladder(m, sd * 1.4, 35.7, 8.2, 11., 0.) for sd in SIDES]
    m.use('hangar'); panels(m, 9.4, 61.2, 66.4, 8., 14., LIGHT, 1.8, (11.2,)); plates(m, [([(sd * (x0 + (x1 - x0) * k + .04), y, Z(s0 + (s1 - s0) * k)) for k, y in q], (sd, 0, .4), mul(LIGHT, .8)) for sd in SIDES for s0, x0, s1, x1 in ((48., 4.6, 52., 6.4), (52., 6.4, 57., 7.4), (57., 7.4, 61., 9.4)) for q in ([(0, 11.15), (1, 11.15), (1, 11.24), (0, 11.24)], [(.5, 8.), (.52, 8.), (.52, 14.), (.5, 14.)])]); on_side(m, 9.4, door(65.6, 8.1, PALE)); lockers(m, 9.4, [(62.2, 11.7, .3, 1., 1.6, DIM)]); on_end(m, 66.4, door(0., 8., PALE)[3:] , AFT); i = len(m.parts)
    for sd in SIDES:
        for h in (9.2, 10.8, 12.4): block(m, (5.5, .12, .16), (sd * 5.6, h, Z(66.5)), SMOKE)                                                        # 機庫捲門的橫肋、門楣、滑軌
        block(m, (6., .4, .5), (sd * 5.6, 13.7, Z(66.6)), LIGHT); [block(m, (.3, 5.6, .36), (sd * x, 10.8, Z(66.56)), LIGHT) for x in (2.75, 8.45)]
    stick(m, i); [fence(m, one(sd, [(57.4, 7.5), (61., 9.2), (62.4, 9.2)], 14.12)) for sd in SIDES]; [fence(m, [(sd * 9.2, 14.12, Z(66.)), (sd * 1.2, 14.12, Z(66.2))]) for sd in SIDES]
    for sd in SIDES: ladder(m, sd * 8.6, 66.4, 8.2, 14., AFT); vent(m, sd * 6.9, 62.6, 14.1, .9, .34, DIM); boxes(m, [(sd * 1.4, 64.9, 14.1, .9, .9, 1.5, DIM)], (1,)); lifebuoy(m, At(sd * 9.44, 13.2, Z(66.), sd * OUT)); steps(m, (sd * 4.2, 14.1, Z(65.4)), (sd * 4.2, 17.4, Z(62.9)), .8, DIM)
    # ---- 艦橋：上層的窗與雨簷、露天艦橋裡的羅經與海圖桌、兩翼的信號燈與旗櫃 ----
    m.use('b1'); panels(m, 5., 52.2, 62.4, 14.1, 17.4, PALE, 2.6); pipes(m, 5., [[(57., 14.2), (57., 17.), (61., 17.)]], DIM); on_side(m, 5., [(58., 15.9, 1.4, 1., STEEL)]); louvres(m, 5., [(61.6, 16.2, 1., .8)]); lockers(m, 5., [(55., 15., .35, 1.2, .8, DIM)]); on_end(m, 62.6, door(0., 14.1, LIGHT) + [(2.6, 15.8, .6, .6), (-2.6, 15.8, .6, .6)], AFT)
    m.use('b2'); i = len(m.parts); post(m, 0, Z(48.6), 18.1, 19.4, .3, DIM, .34, BRONZE, 8); block(m, (1.6, 1., .8), (0, 18.6, Z(49.8)), DIM); [post(m, sd * 2.2, Z(48.8), 18.1, 19.3, .22, DIM, .3, DARK, 7) for sd in SIDES]; [block(m, (.9, 1.1, 1.), (sd * 4.2, 18.7, Z(51.4)), DIM, taper=.9) for sd in SIDES]; group(m, i)
    for sd in SIDES:
        post(m, sd * 5.7, Z(53.6), 18.9, 20., .16, STEEL, n=6); signal(m, At(sd * 5.6, 19.7, Z(53.6), sd * OUT), .42, DIM); i = len(m.parts); block(m, (.7, 1.3, 2.), (sd * 4.6, 18.8, Z(61.)), DIM)
        for k in range(4): [block(m, (.08, .24, .36), (sd * 4.24, 18.45 + r * .34, Z(60.3 + k * .46)), DARK, PLAIN) for r in range(3)]                          # 信號旗櫃（格子，不掛旗）
        stick(m, i); gusset(m, sd * 4.9, 17.42, Z(54.), .7, 1.2, sd, LIGHT); gusset(m, sd * 4.9, 17.42, Z(58.), .7, 1.2, sd, LIGHT); fence(m, one(sd, [(48.4, 5.), (52.2, 6.6), (55.6, 7.2)], 14.12)); boxes(m, [(sd * 6., 62.4, 14.1, .8, 1., 1.4, DIM)], (1,)); post(m, sd * 7.9, Z(60.), 13.86, 14.3, 1.7, DIM, 1.7, DECKC, 12)
        bar(m, (sd * .5, 18., Z(45.9)), (sd * .4, 17.2, Z(43.6)), .12, DIM, n=4)
    block(m, (1.3, .12, .9), (0, 17.2, Z(43.5)), DIM); block(m, (.12, 1.2, .8), (0, 17.8, Z(43.4)), STEEL, GRILLE); i = len(m.parts)                   # 艦橋前的測向天線架
    for y in (20., 22.2): [bar(m, (a[0], y, Z(a[1])), (b_[0], y + 2., Z(b_[1])), .06, DIM, n=3) for a, b_ in (((-.86, 58.9), (.82, 59.)), ((.86, 60.7), (-.82, 60.6)), ((-.86, 58.9), (-.8, 60.6)), ((.86, 60.7), (.8, 59.)))]
    group(m, i); ladder(m, 0, 60.75, 18.1, 24.4, AFT); lifebuoy(m, At(5.68, 18.4, Z(57.), OUT)); lifebuoy(m, At(-5.68, 18.4, Z(57.), -OUT))
    # ---- 中段：四吋砲甲板的外緣平台、支柱、欄杆、彈藥櫃 ----
    m.go('', 'waist'); m.use('w2'); deck_seams(m, 95., 124., mul(DECKC, .82), 4.8, (.62,), 9., 9.9); boxes(m, [(7.6, 99.6, 9.9, .8, .9, 1.4, DIM), (2.9, 106.2, 9.9, .8, .8, 1.2, LIGHT)]); panels(m, 9.3, 91.3, 124.5, 7.5, 9.8, LIGHT, 3.3)
    for sd in SIDES:
        for x, s in FOUR:
            i = len(m.parts); prism(m, oval(sd * x, Z(s), 2.85, 2.85, 14), 9.6, 10., LIGHT, DECKC); stick(m, i); [gusset(m, sd * 9.2, 9.62, Z(s + d), x - 7.2, 1.5, sd, DIM) for d in (-1.2, 1.2)]; q = [k / 6 * math.pi - OUT for k in range(7)]; fence(m, [(sd * (x + 2.7 * math.cos(a)), 10., Z(s) + 2.7 * math.sin(a)) for a in q], 3.)
        for s0, s1 in ((97.2, 102.9), (110.4, 117.2)): fence(m, one(sd, [(s0, 9.1), (s1, 9.1)], 9.92))
        for s in (94.4, 96.6): bar(m, (sd * 9.2, 4.9, Z(s)), (sd * 9.2, 7.5, Z(s)), .13, LIGHT, n=6, kind=PAINT)
        fence(m, one(sd, [(91.6, 9.5), (95., 9.5)], 5.1)); boxes(m, [(sd * 7.7, 113.6, 9.9, .8, 1., 1.3, DIM), (sd * 6.4, 97., 9.9, .8, .9, 1.4, LIGHT)], (1,)); vent(m, sd * 6.2, 104., 9.9, 1.2, .36, DIM); cowl(m, sd * 3.3, 93.4, 9.9, 2.6, .42, LIGHT, 0.); cowl(m, sd * 3.2, 119.6, 9.9, 2.4, .42, LIGHT, 0.)
        steps(m, (sd * 6.6, 5., Z(87.4)), (sd * 6.6, 9.9, Z(91.1)), .9, DIM)
    m.use('w1'); panels(m, 5.6, 79.7, 91.2, 4.9, 9.7, LIGHT, 2.3, (7.4,)); pipes(m, 5.6, [[(83.2, 5.), (83.2, 9.1), (90.8, 9.1)], [(87., 5.1), (87., 6.4), (91., 6.4)]], DIM); lockers(m, 5.6, [(85.2, 5.8, .5, 1.5, 1.6, DIM), (89.2, 5.7, .45, 1.2, 1.3, PALE)]); on_side(m, 5.6, door(81.6, 5., PALE) + [(84., 8., .5, .5), (86., 8., .5, .5), (88., 8., .5, .5)]); louvres(m, 5.6, [(90., 7.9, 1.2, 1.)]); [fence(m, one(sd, [(80., 5.4), (86.2, 5.4)], 9.82)) for sd in SIDES]; fence(m, [(-5.4, 9.82, Z(80.)), (5.4, 9.82, Z(80.))]); boxes(m, [(2.4, 82.6, 9.8, 1.2, .9, 1.8, DIM)]); vent(m, 0, 84.4, 9.8, 1., .4, DIM); deck_seams(m, 80.4, 91., mul(DECKC, .84), 3.5, (0., .6), 5.2, 9.8)
    m.use('w3'); panels(m, 9.2, 105.5, 124.4, 4.9, 7.4, MID, 3.1); on_side(m, 9.2, door(106.6, 5., PALE) + door(116.4, 5., PALE) + [(s, 6.4, .5, .5) for s in (108.6, 110.8, 113., 115.)]); louvres(m, 9.2, [(118.2, 6.4, 1.4, .9)]); lockers(m, 9.2, [(112., 5.7, .4, 1.2, 1.2, DIM)])
    # ---- 後上層建築、X 砲塔的底座室 ----
    m.use('a1'); panels(m, 5.8, 124.6, 141.6, 4.9, 10., LIGHT, 2.8, (7.6,)); pipes(m, 5.8, [[(125., 9.4), (133., 9.4), (133., 5.1)]], DIM); louvres(m, 5.8, [(126.2, 7., 1.2, .9)]); lockers(m, 5.8, [(130.6, 5.9, .4, 1.4, 1.4, DIM), (140.6, 6., .4, 1.3, 1.2, PALE)]); [fence(m, one(sd, [(125., 5.6), (129.6, 5.6)], 10.22)) for sd in SIDES]; [fence(m, one(sd, [(133.4, 5.6), (136.4, 5.6)], 10.22)) for sd in SIDES]
    m.use('a2'); on_side(m, 4.2, door(133.2, 10.2, LIGHT) + [(137.6, 11.4, 1., .9, STEEL)]); on_side(m, 4.2, [(s, 10.9, .5, .5) for s in (128.2, 130.6)])
    for sd in SIDES:
        fence(m, one(sd, [(126., 4.1), (129.4, 4.1)], 12.92)); fence(m, one(sd, [(133.4, 4.1), (138.2, 4.1), (138.2, 1.)], 12.92)); steps(m, (sd * 6.5, 5.1, Z(140.8)), (sd * 6.5, 10.2, Z(137.1)), .9, DIM); boxes(m, [(sd * 3.2, 125.4, 10.2, .8, .9, 1., DIM), (sd * 4.9, 131.6, 10.2, .8, 1., 1.4, LIGHT), (sd * 2.8, 131.6, 12.9, .8, .9, 1.4, DIM)], (1,)); vent(m, sd * 3.2, 137., 12.9, .9, .32, DIM); gusset(m, sd * 4.1, 12.8, Z(131.4), 1.7, 1.6, sd, LIGHT)
        ladder(m, sd * 2.6, 138.45, 10.3, 12.8, AFT)
    m.use('a4'); panels(m, 3.9, 148.2, 158.5, 4.9, 8.1, LIGHT, 2.6); on_side(m, 3.9, door(156.6, 5.1, PALE)); lockers(m, 3.9, [(152.6, 5.8, .4, 1.2, 1.3, DIM)])
    m.use('a3'); panels(m, 4.2, 141.8, 148., 4.9, 10.4, LIGHT, 2.1, (7.8,)); on_side(m, 4.2, [(142.8, 7.6, 1.2, .9, STEEL)]); on_side(m, 4.2, [(s, 9., .5, .5) for s in (143.4, 145.6)])
    # ---- 煙囪：蒸汽管、爬梯、格柵、汽笛、箍、拉索 ----
    for s, y1, zone in ((89.9, 20.6, 'funnelf'), (116.4, 19.9, 'funnela')):
        m.use(zone); c = lambda y: Z(s + (y - 9.6) * .1); i = len(m.parts)
        for x, r in ((-.85, .2), (0., .26), (.85, .2)): a = 3.12 * math.sqrt(1 - (x / 2.2) ** 2) + r; spar(m, [(x, 9.9, c(9.9) - a), (x, y1 - .4, c(y1 - .4) - a), (x, y1 + (.9 if x else 1.5), c(y1) - a - .1)], r, DIM, 6)
        spar(m, [(0, 9.9, c(9.9) + 3.3), (0, y1 - .6, c(y1 - .6) + 3.3), (0, y1 + .5, c(y1) + 3.4)], .22, DIM, 6); stick(m, i); i = len(m.parts)
        for y in (13.2, y1 - 2.2): q = [((2.1 + .07) * math.cos(t), y - 3.07 * math.sin(t) * .12, c(y) + 3.07 * math.sin(t)) for t in ((k + .5) / 16 * math.tau for k in range(16))]; sweep(m, [q, [(x, y0 + .16, z) for x, y0, z in q]], DIM)
        for d in (-1.7, -.6, .6, 1.7): w = 1.95 * math.sqrt(1 - (d / 2.9) ** 2); block(m, (2 * w, .16, .16), (0, y1 - .3 + d * .12 * -1, c(y1) + d), STEEL)
        block(m, (.16, .16, 5.4), (0, y1 - .28, c(y1)), STEEL); stick(m, i); i = len(m.parts)
        for sd in SIDES:
            f2 = At(sd * 2.14, 0, 0, sd * OUT); [block(m, (.14, .07, .6), (sd * 2.2, y, c(y) + .9), STEEL) for y in (10.6 + .95 * k for k in range(int((y1 - 12.2) / .95)))]; block(m, (.3, 1.9, 1.), (sd * 2.08, 11., c(11.) - 1.1), DIM); block(m, (.34, 1., 1.8), (sd * 1.98, y1 - 3.6, c(y1 - 3.6)), STEEL, GRILLE)
            [wire(m, (sd * 2.1, y1 - 2.1, c(y1 - 2.) + d), (sd * 2.8, 9.9, Z(s) + d * 2.4), .05) for d in (-1.3, 1.3)]; post(m, sd * .9, c(17.) + 3.4 - .5, 16.6, 17.8, .16, BRONZE, .24, n=7)
        stick(m, i); q = c(16.5) + 2.9; block(m, (2.8, .14, 1.1), (0, 16.5, q + .5), DIM); fence(m, [(-1.35, 16.56, q + .2), (-1.35, 16.56, q + 1.), (1.35, 16.56, q + 1.), (1.35, 16.56, q + .2)], 1.4, .9, 1)
    # ---- 桅杆：平台欄杆、爬梯、信號索、281 雷達的天線、拉索 ----
    for s, back, foot, ys, y1, top, w, h2, front, y0, zone in ((62.8, 65.7, 3., 14., 29.6, 39.4, 4.2, 32., 61.3, 18., 'fore'), (111., 114.2, 2.6, 9.8, 26., 34., 3., 28., 109.2, 9.8, 'mast')):
        m.use(zone) if zone == 'mast' else m.go('', 'fore'); i = len(m.parts)
        for k in range(int((y1 - y0 - 1.5) / 1.15)): t = (k + 1) * 1.15 / (y1 - y0); block(m, (.55, .07, .12), (0, y0 + (y1 - y0) * t, Z(front + (s + .4 - front) * t) - .42), STEEL)
        for y in (h2, h2 - 4.4): [block(m, (.09, .7, .09), (sd * w * k * (1. if y == h2 else .7), y + (.3 if k > .9 else -.3), Z(s + .6)), STEEL) for k in (.55, .97) for sd in SIDES]
        for sd in SIDES:
            for k in (.6, .93): wire(m, (sd * w * k, h2, Z(s + .6)), (sd * (4.4 * k + .8), 19.4 if zone == 'fore' else 10., Z(s + 1.4 if zone == 'fore' else s + 5.)), .035)
            wire(m, (0, top - 2., Z(s + .7)), (sd * 1.5, y1 + .9, Z(s + .4))); bar(m, (sd * .3, h2 + .1, Z(s + .6)), (sd * w * .5, h2 + 1.6, Z(s + .7)), .05, STEEL, n=3)
        for y in (top - .5, top - 2.3): bar(m, (-1.7, y, Z(s + .7)), (1.7, y, Z(s + .7)), .07, STEEL, n=4); [bar(m, (sd * x, y, Z(s + .7) - .9), (sd * x, y, Z(s + .7) + .9), .045, STEEL, n=3) for sd in SIDES for x in (.9, 1.7)]
        bar(m, (-1.7, top - 2.3, Z(s + .7)), (-1.7, top - .5, Z(s + .7)), .05, STEEL, n=3); bar(m, (1.7, top - 2.3, Z(s + .7)), (1.7, top - .5, Z(s + .7)), .05, STEEL, n=3); group(m, i); m.last = m.marks[zone if zone == 'mast' else 'fore']
        if zone == 'fore': bar(m, (0, 33.2, Z(63.4)), (0, 35.4, Z(60.2)), .1, SPAR, n=5); wire(m, (0, 35.3, Z(60.3)), (0, 37.6, Z(63.4)))
        else: bar(m, (0, 27.6, Z(111.6)), (0, 31.2, Z(116.4)), .11, SPAR, .07, n=5)
    # ---- 彈射器（空的）：兩道軌、桁架、兩頭的緩衝器、中間的滑車；甲板上通往機庫的軌道 ----
    m.go('', 'catapult'); post(m, 0, Z(76.9), 5., 5.9, 1.5, DIM, 1.4, DARK, 14); i = len(m.parts)
    for d in (-.62, .62): block(m, (18.6, .22, .2), (0, 6.75, Z(76.9) + d), LIGHT); block(m, (18.2, .18, .16), (0, 5.95, Z(76.9) + d), DIM); [bar(m, (-9. + 1.5 * k, 6. if k % 2 else 6.7, Z(76.9) + d), (-7.5 + 1.5 * k, 6.7 if k % 2 else 6., Z(76.9) + d), .07, DIM, n=3) for k in range(12)]
    [block(m, (.16, .14, 1.3), (-9. + 2.25 * k, 6.7, Z(76.9)), DIM) for k in range(9)]; [block(m, (.5, .6, 1.5), (sd * 9.2, 6.5, Z(76.9)), DIM) for sd in SIDES]; group(m, i); block(m, (1.8, .3, 1.9), (-5.6, 7., Z(76.9)), STEEL); [block(m, (.6, .8, 1.9), (sd * 6.4, 5.6, Z(76.9)), DIM, taper=.8) for sd in SIDES]
    m.use('hull'); plates(m, [([(sd * x + d, 8.2 if s0 < 74 else 5.3, Z(s)) for s, d in ((s0, -.08), (s0, .08), (s1, .08), (s1, -.08))], (0, 1, 0), STEEL) for sd in SIDES for x in (4.4, 6.8) for s0, s1 in ((66.8, 73.4),)])

def side_plan3(m, rows, y): return [(w, y, m.Z(s)) for s, w in rows] + [(-w, y, m.Z(s)) for s, w in rows[::-1]]

# ---- 會動的東西（原點在旋轉軸上、朝 +z；_g 結尾的跟著俯仰，原點＝耳軸） ----

AX = (0, 1.2, 1.9)                                                         # 六吋砲耳軸在砲塔裡的位置
def belfast_turret():
    """六吋三聯裝砲塔 Mk XXIII：正面往後斜、頂板往前低、背面圓角。三個砲眼、砲塔長的測距儀罩、觀測蓋、側門與爬梯。原點＝迴旋中心、座圈頂"""
    m = Model('ship_belfast_turret'); pl = [(3.55, 2.55, .1, 1.5), (3.2, 2.75, .1, 1.95), (.9, 3.65, .1, 2.45), (-3., 3.65, .1, 2.5), (-4.2, 3.1, .1, 2.45), (-4.75, 2.2, .3, 2.2)]
    house(m, [(z, [(w * .985, y0), (w, y0 + .9), (w * .93, y1)]) for z, w, y0, y1 in pl], PALE, mul(PALE, .8)); post(m, 0, 0, -.5, .2, 3.15, DIM, n=14); s = len(m.parts)
    for x in (-1.75, 0., 1.75): collar(m, [(2.9, .62, 0.), (3.62, .6, .02), (3.8, .52, .03)], x, 1.12, DIM, 8)
    group(m, s); s = len(m.parts)
    for x, w in ((-2.2, 2.1), (0., 2.1), (2.2, 2.1)): block(m, (w, .1, 3.7), (x, 2.5, -1.1), mul(PALE, .86)); block(m, (w * .9, .1, 1.5), (x * .82, 2.44, -3.8), mul(PALE, .86))          # 頂板：拼起來的裝甲板
    for sd in SIDES:
        block(m, (.95, .85, 1.5), (sd * 3.85, 1.75, -2.3), PALE, taper=.86); block(m, (.16, .4, .7), (sd * 4.3, 1.75, -2.2), DARK, PLAIN); block(m, (.1, 1.4, .8), (sd * 3.66, 1., -.2), DIM); block(m, (.14, .1, .5), (sd * 3.72, 1.3, .1), STEEL)
        post(m, sd * 1.7, -1.9, 2.4, 2.8, .42, DIM, .38, DARK, 8); post(m, sd * 2.2, .9, 2.3, 2.75, .34, DIM, .26, DARK, 6); rungs(m, sd * 1.4, .6, 2.1, -4.72, AFT, STEEL, .5, 3)
        slab(m, At(sd * 3.12, 1.6, 2.2, sd * 1.05), (.6, .3, .2), (0, 0, 0), DARK, PLAIN); rail(m, [(sd * 3.2, 2.5, -.4), (sd * 3.3, 2.52, -3.)], STEEL, .75, 1.3, None, 1); block(m, (.1, .1, 4.), (sd * 3.68, .95, -1.), DIM)
    block(m, (1.1, .55, 1.4), (0, 2.65, -.5), DIM, taper=.8); block(m, (.8, .22, .1), (0, 2.7, .2), DARK, PLAIN); block(m, (1.2, 1.4, .14), (0, 1.1, -4.74), DIM); block(m, (2.6, .5, .3), (0, 1.9, -4.7), DIM); group(m, s); return m

def belfast_gun():
    """一根六吋 L/50 砲管（全長 7.9 公尺，露出約 5.5 公尺），根部是深色的帆布砲衣。原點＝耳軸"""
    m = Model('ship_belfast_gun'); tube_gun(m, [(-1., .3), (3.4, .27), (3.42, .235), (5., .19), (7., .135), (7.05, .165), (7.3, .16)], .077, STEEL, 7); bag(m, lambda u, v, w: (u, v, w), [(1.1, .42, 0.), (2.1, .45, .02), (2.9, .32, .01)], KEEL, 7); return m

def belfast_roof():
    """B 砲塔頂上的 20 公厘雙聯裝機砲與矮圍牆，跟著砲塔轉（竣工圖上標著）"""
    m = Ship('ship_belfast_roof_b'); y = 2.5; well(m, 0, -2.9, y - .1, y + 1.1, 1.65, LIGHT, 14, .12, 1.05, 1.55); post(m, 0, -2.9, y, y + .3, .7, DIM, .66, DARK, 10); m.mount('light', 0, y + .3, -2.9, 0., 'hull'); return m

def bel_heavy(c, d, roof):
    """四吋雙聯裝 Mk XIX：轉盤、兩片托架、前盾分三片（中間兩道縫給砲管抬高）、後面的裝填平台與引信設定機"""
    m = Model('bel_heavy'); post(m, 0, 0, 0, .3, 1.9, d, 1.86, STEEL, 10); s = len(m.parts)
    for x in (-1.02, 1.02): extrude(m, x, [(-.8, .28), (.8, .28), (.42, 1.72), (-.42, 1.72)], .18, d)
    group(m, s); s = len(m.parts); face = [(1.45, .35), (1.5, 1.4), (1.05, 2.3), (.35, 2.62)]
    for x0, x1 in ((-1.75, -.78), (-.28, .28), (.78, 1.75)): sweep(m, [[(x0, y, z), (x1, y, z), (x1, y - .02, z - .1), (x0, y - .02, z - .1)] for z, y in face], c)
    for x in (-1.75, 1.75): extrude(m, x, [(-1.2, .4), (1.45, .36), (1.5, 1.4), (1.05, 2.3), (.35, 2.62), (-.7, 2.5), (-1.2, 1.7)], .09, c)
    block(m, (3.5, .08, .95), (0, 2.58, -.15), c); group(m, s); s = len(m.parts); block(m, (2.9, .1, 1.2), (0, .34, -1.35), d); [block(m, (.55, 1.05, .8), (x, .86, -.85), DARK, STL) for x in (-1.4, 1.4)]; [block(m, (.5, .12, .5), (x, .9, .3), DARK, PLAIN) for x in (-1.4, 1.4)]; [block(m, (.4, .3, .06), (x, 1.75, 1.42), DARK, PLAIN) for x in (-1.3, 1.3)]
    rail(m, [(-1.4, .38, -1.2), (-1.4, .38, -1.9), (1.4, .38, -1.9), (1.4, .38, -1.2)], STEEL, .9, 1.7, None, 1); [bar(m, (x, 1.3, .2), (x, 1.3, .6), .22, STEEL, n=6) for x in (-1.45, 1.45)]; group(m, s); return m

def bel_heavy_g(c, d, roof):
    m = Model('bel_heavy_g'); block(m, (1.55, .5, 1.5), (0, -.05, -.1), d); s = len(m.parts); tubes(m, (-.53, .53), 0, 0, [(-1.1, .25), (1.4, .22), (1.5, .15), (3.75, .1), (4., .13)], STEEL, 6)
    for x in (-.53, .53): block(m, (.5, .62, .55), (x, 0, -1.05), DARK, STL); bar(m, (x, .34, -.8), (x, .34, 1.1), .12, d, n=5, kind=PAINT)
    block(m, (1.5, .3, .5), (0, -.35, -.9), STEEL, STL); group(m, s); return m

def bel_pom(c, d, roof): m = rod_pom(c, d, roof); m.name = 'bel_pom'; return m
def bel_pom_g(c, d, roof): m = rod_pom_g(c, d, roof); m.name = 'bel_pom_g'; return m

def oerlikon20(name, xs, c, d):
    """20 公厘厄利空的俯仰部分：機匣、砲管、彈鼓、砲盾、肩托"""
    m = Model(name); s = len(m.parts)
    for x in xs: block(m, (.2, .26, 1.05), (x, 0, -.1), STEEL, STL); tubes(m, (x,), .03, 0, [(.35, .09), (.9, .07), (.92, .05), (1.75, .045)], STEEL, 5); post(m, x, -.1, .13, .4, .24, DARK, n=8)
    group(m, s); s = len(m.parts); w = max(xs)
    for sd in SIDES: block(m, (.52, 1., .05), (sd * (w + .42), .1, .42), c, taper=.85); block(m, (.5, .05, .1), (sd * (w + .42), .1, .46), d); bar(m, (sd * (w + .1), -.05, -.85), (sd * (w + .22), -.05, -1.2), .04, DARK, n=3)
    block(m, (2 * w + .5, .16, .3), (0, -.16, .1), d); group(m, s); return m
def bel_single(c, d, roof): return oerlikon20('bel_single', (0.,), c, d)
def bel_light(c, d, roof):
    """20 公厘雙聯裝 Mk V 動力砲架：轉盤、兩側托架、射手的座位"""
    m = Model('bel_light'); post(m, 0, 0, 0, .22, .85, d, .8, STEEL, 12); s = len(m.parts); [extrude(m, x, [(-.5, .2), (.45, .2), (.22, 1.25), (-.22, 1.25)], .12, c) for x in (-.62, .62)]; block(m, (.5, .1, .45), (0, .6, -.75), DARK, PLAIN); bar(m, (0, .2, -.7), (0, .6, -.75), .06, STEEL, n=4); block(m, (.7, .45, .4), (0, .45, .5), d); group(m, s); return m
def bel_light_g(c, d, roof): return oerlikon20('bel_light_g', (-.26, .26), c, d)

def bel_control(c, d, roof):
    """六吋砲的射控指揮塔：圓轉座、前低後高的塔身、左右伸出的測距儀、284 雷達的兩排長天線"""
    m = Model('bel_control'); post(m, 0, 0, 0, .3, 1.72, d, n=18); pl = [(1.9, 1.35), (1.2, 1.95), (-1.5, 1.95), (-2.1, 1.4)]; prism(m, pl_ := [(w, z) for z, w in pl] + [(-w, z) for z, w in pl[::-1]], .25, 1.75, c, roof, .97, PLAIN); fade(m, len(m.parts) - 1, .84); s = len(m.parts); prism(m, [(x * .82, z * .7 - .4) for x, z in pl_], 1.7, 2.35, c, roof, .92)
    e = 3.3; tube(m, [P(u, 1.1, -.2) for u in (-e, -e + .6, -e + .62, -1.9, 1.9, e - .62, e - .6, e)], [q * K for q in (.38, .38, .28, .31, .31, .28, .38, .38)], c, n=9, kind=PAINT); [block(m, (.42, .34, .12), (sd * (e - .32), 1.1, .17), DARK, PLAIN) for sd in SIDES]
    for x in (-.8, 0., .8): block(m, (.5, .3, .1), (x, 1.2, 1.86), DARK, PLAIN)
    for sd in SIDES: block(m, (.12, .26, .7), (sd * 1.93, 1.25, .4), DARK, PLAIN); block(m, (.1, 1.2, .7), (sd * 1.95, .85, -.9), d); post(m, sd * .8, -.6, 2.3, 2.6, .3, d, .24, DARK, 8)
    rungs(m, 0, .4, 1.7, -2.1, AFT, STEEL, .5, 4); group(m, s); s = len(m.parts)
    for y in (2.75, 3.3): block(m, (4.4, .28, .3), (0, y, .55), STEEL, GRILLE); [block(m, (4.5, .06, .36), (0, y + q, .5), d) for q in (-.17, .17)]; [block(m, (.07, .36, .36), (x, y, .5), d) for x in (-2.2, 0., 2.2)]
    for x in (-1.2, 1.2): block(m, (.12, 1.3, .12), (x, 2.8, .2), d); bar(m, (x, 2.4, -.6), (x, 3.2, .2), .05, STEEL, n=4)
    group(m, s); return m

def bel_dual(c, d, roof):
    """四吋砲的高射指揮儀：敞頂的圓塔、橫的測高儀、285 雷達一排魚骨天線"""
    m = Model('bel_dual'); well(m, 0, 0, 0, 1.45, 1.35, c, 10, .1, 1., 1.2); s = len(m.parts); e = 1.8; tube(m, [P(u, 1.55, .3) for u in (-e, -e + .5, -e + .52, e - .52, e - .5, e)], [q * K for q in (.27, .27, .2, .2, .27, .27)], d, n=7, kind=PAINT); [block(m, (.3, .24, .1), (sd * (e - .26), 1.55, .56), DARK, PLAIN) for sd in SIDES]
    block(m, (1.3, .7, .8), (0, 1.1, -.2), d); [post(m, sd * .7, -.5, .5, 1.75, .14, STEEL, .1, DARK, 6) for sd in SIDES]; block(m, (.9, .5, .1), (0, .8, 1.33), d); group(m, s); s = len(m.parts); block(m, (2.6, .1, .1), (0, 2.15, .5), d); [bar(m, (sd * .5, 1.6, .2), (sd * .5, 2.15, .5), .05, STEEL, n=4) for sd in SIDES]
    for x in (-1.1, -.37, .37, 1.1): bar(m, (x, 2.2, .5), (x, 2.3, 1.75), .045, STEEL, n=3); [bar(m, (x, 1.95 + .06 * k, .8 + .36 * k), (x, 2.5 - .04 * k, .8 + .36 * k), .035, STEEL, n=3) for k in range(3)]
    group(m, s); return m

def bel_search(c, d, roof):
    """273 對海雷達的燈籠：透明板圍起來的圓筒、六根骨架、圓頂；裡面上下兩個天線盤"""
    m = Model('bel_search'); post(m, 0, 0, 0, .3, 1.4, d, n=12); post(m, 0, 0, .28, 2.4, 1.12, rgb(0x5d676a), n=12, kind=PLAIN); s = len(m.parts); post(m, 0, 0, 2.35, 2.55, 1.35, c, n=12); post(m, 0, 0, 2.5, 2.95, 1.3, c, .3, n=12); group(m, s); s = len(m.parts); [block(m, (.12, 2.1, .14), (1.14 * math.sin(q), 1.34, 1.14 * math.cos(q)), c, rot=(0, q, 0)) for q in (k / 8 * math.tau for k in range(8))]
    post(m, 0, 0, 1.28, 1.42, 1.18, c, n=12); bar(m, (0, 2.9, 0), (0, 3.9, 0), .05, STEEL, n=4); group(m, s); return m

def bel_lamp(c, d, roof):
    """44 吋探照燈：圓筒燈身、玻璃與百葉、U 形架、後面的通風帽"""
    m = Model('bel_lamp'); post(m, 0, 0, 0, .25, .7, d, .66, n=12); [extrude(m, sd * .86, [(-.35, .2), (.35, .2), (.18, 1.35), (-.18, 1.35)], .12, d) for sd in SIDES]; s = len(m.parts); rows = [(-.72, .45), (-.5, .72), (.75, .78)]; tube(m, [P(0, 1.2, q) for q, _ in rows], [r * K for _, r in rows], c, n=10, kind=PAINT); bar(m, (0, 1.2, .7), (0, 1.2, .8), .68, GLASS, n=10, kind=PLAIN)
    [block(m, (.05, 1.25, .06), (x, 1.2, .82), d) for x in (-.36, 0., .36)]; post(m, 0, -.1, 1.9, 2.15, .2, d, .24, n=7); group(m, s); return m

def bel_tubes(c, d, roof):
    """三聯裝 21 吋魚雷管：轉盤、三根並排的圓管、中間的瞄準手座與管口蓋"""
    m = Model('bel_tubes'); post(m, 0, 0, 0, .35, 1., d, .95, STEEL, 12); block(m, (2.2, .3, 3.2), (0, .45, .2), d); s = len(m.parts)          # 轉軸偏後：收著的時候往前，轉出去後端才不會撞到甲板室
    for x in (-.72, 0., .72): rows = [(-2., .3), (-1.8, .36), (-1.48, .31), (5.5, .31), (5.52, .35), (5.9, .35)]; tube(m, [P(x, .98, q) for q, _ in rows], [r * K for _, r in rows], STEEL, n=8, kind=STL); bar(m, (x, .98, 5.85), (x, .98, 5.93), .27, DARK, n=8, kind=PLAIN)
    group(m, s); s = len(m.parts); [block(m, (2.25, .72, .16), (0, .95, z), d) for z in (-1., .8, 2.8, 4.6)]; block(m, (.7, .55, .7), (0, 1.5, .4), c, taper=.8); block(m, (.4, .5, .3), (.9, 1.4, -.4), DARK, STL); group(m, s); return m

def bel_crane(c, d, roof):
    """飛機吊車：轉盤上的機房、三根弦桿的格構吊臂（長約 16 公尺）收平往前、吊鉤"""
    m = Model('bel_crane'); post(m, 0, 0, 0, .3, 1.15, STEEL, n=14); block(m, (1.9, 1.7, 2.3), (0, 1.05, -.5), c, PLAIN, taper=.9); s = len(m.parts); [block(m, (.1, .6, .7), (sd * .95, 1.3, -.2), DARK, PLAIN) for sd in SIDES]; block(m, (1.4, .7, .6), (0, .7, -1.7), d); block(m, (.8, .5, .1), (0, 1.35, .62), DARK, PLAIN); [slab(m, At(0, 0, 0), (.18, 1.5, .5), (sd * .6, 1.4, .7), d, taper=.5) for sd in SIDES]; group(m, s)
    a, e = V((0, .7, .9)), V((0, 1.7, 16.4)); corner = lambda t, k: a.lerp(e, t) + V(((-.55, .55, 0)[k], (-.45, -.45, .65)[k], 0)) * (1 - .72 * t); s = len(m.parts); n = 9
    for k in range(3): bar(m, corner(0, k), corner(1, k), .09, c, .07, PAINT, 5)
    for i in range(n):
        for k in range(3): bar(m, corner(i / n, k), corner((i + 1) / n, (k + 1 + i % 2) % 3 if i % 2 else (k + 1) % 3), .05, c, kind=PAINT, n=3)
    group(m, s); s = len(m.parts); block(m, (.5, .6, .5), tuple(e), d); post(m, 0, -.6, 1.8, 3.4, .22, d, .16, n=6); wire(m, (0, 3.3, -.6), (0, 2., 16.)); wire(m, (0, 3.3, -.6), (0, 1.9, 8.)); wire(m, (0, 1.5, 16.5), (0, -.9, 16.5), .05); block(m, (.36, .6, .36), (0, -1.1, 16.5), DARK, STL, taper=.6); group(m, s); return m

def hull_boat(m, L, W, H, st, col, low, deck, inner=None, well_=None):
    """小艇的船殼：st＝[(前後位置佔全長幾成, 寬度倍數, 龍骨高, 舷緣高的倍數)…]。well_＝(從, 到, 艙底高)：中間挖空的艙"""
    rows = []
    for t, k, lo, hi in st: w = W / 2 * k; rows.append([(w * .1 + .02, lo, L * t), (w * .72, lo + (H * hi - lo) * .3, L * t), (w, H * hi * .72, L * t), (w, H * hi, L * t)])
    vs = []; n = 8
    for r in rows: vs += r + [(-x, y, z) for x, y, z in r[::-1]]
    fs = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(len(rows) - 1) for i in range(n)]; cs = [low, low, col, deck, col, low, low, low] * (len(rows) - 1)
    solid(m, vs, fs + [list(range(n)), [(len(rows) - 1) * n + i for i in range(n)]], cs + [col, col], PAINT, [i for i in range(len(fs)) if i % n in (0, 1, 2, 4, 5, 6)])

def open_boat(name, L, W, H, thwarts, col, double):
    """敞口的划艇：挖空的船身、坐板、槳、桅杆收在中間、舵、帆布捲。double＝兩頭尖（捕鯨艇），不然是方尾"""
    m = Model(name); st = [(-.5, .1 if double else .62, .35 if double else .2, 1.12), (-.36, .7 if double else .9, .1, 1.02), (-.02, 1., 0., .96), (.3, .78, .06, 1.03), (.45, .36, .2, 1.13), (.5, .08, .42, 1.2)]; vs = []; n = 10
    for t, k, lo, hi in st:
        w = W / 2 * k; y = H * hi; half = [(w * .08 + .02, lo), (w * .7, lo + (y - lo) * .32), (w, y * .74), (w + .03, y), (max(.02, w - .13), y)]; inn = [(max(.015, w - .16), max(lo + .22, y * .72)), (max(.01, w * .5), lo + .24)]
        vs += [(x, v, L * t) for x, v in half + inn] + [(-x, v, L * t) for x, v in (half + inn)[::-1]]
    q = 14; fs = [[j * q + i, j * q + (i + 1) % q, (j + 1) * q + (i + 1) % q, (j + 1) * q + i] for j in range(len(st) - 1) for i in range(q)]; tone = [KEEL, col, col, PLANKS, PLANKS, PLANKS, PLANKS, PLANKS, PLANKS, PLANKS, col, col, KEEL, KEEL]
    solid(m, vs, fs + [list(range(q)), [(len(st) - 1) * q + i for i in range(q)]], tone * (len(st) - 1) + [col, col], PAINT, [i for i in range(len(fs)) if i % q in (0, 1, 11, 12)]); s = len(m.parts)
    for t in thwarts: w = W * .5 * (1. - abs(t) ** 2 * 2.4) - .12; block(m, (2 * w, .06, .3), (0, H * .68, L * t), TEAK[2], WD)
    group(m, s); s = len(m.parts); [bar(m, (x, H * .8, -L * .36), (x * .7, H * .82, L * .34), .05, TEAK[1], n=3, kind=WD) for x in (-.5, -.36, .36, .5)]; bar(m, (0, H * .86, -L * .34), (0, H * .88, L * .36), .1, TEAK[0], .07, n=4, kind=WD); sweep(m, [[(.24 * math.cos(a) * k, H * .98 + .2 * math.sin(a) * k, z) for a in (i / 6 * math.tau for i in range(6))] for z, k in ((-L * .22, .5), (-L * .2, 1.), (L * .16, .9), (L * .18, .4))], COVER, CLOTH); group(m, s)
    s = len(m.parts); block(m, (.06, H * .95, .4), (0, H * .5, -L * .5 - .18), TEAK[1], WD); [block(m, (.05, .16, .1), (sd * W * .47 * k, H * 1.02, L * t), STEEL) for t, k in ((-.2, .97), (0., 1.), (.18, .93)) for sd in SIDES]; group(m, s); return m
def bel_cutter(c, d, roof): return open_boat('bel_cutter', 9.8, 2.6, 1.15, (-.34, -.2, -.07, .06, .19, .31), c, False)
def bel_whaler(c, d, roof): return open_boat('bel_whaler', 8.2, 1.85, .95, (-.32, -.17, -.02, .13, .27), c, True)
def bel_launch(c, d, roof):
    """35 呎汽艇：尖頭方尾、前後兩個艙房、中間露天的駕駛座"""
    m = Model('bel_launch'); L, W, H = 10.6, 2.7, 1.45; hull_boat(m, L, W, H, [(-.5, .8, .3, .96), (-.3, .95, .08, .94), (0., 1., 0., .96), (.24, .84, .06, 1.02), (.4, .46, .2, 1.12), (.5, .06, .5, 1.2)], c, KEEL, TEAK[1])
    for z0, z1, w, h in ((.4, 3.1, .74, .85), (-4.2, -1.5, .84, .75)):
        a = len(m.parts); prism(m, [(W / 2 * w, z0), (W / 2 * w * (.72 if z1 > 2 else .96), z1), (-W / 2 * w * (.72 if z1 > 2 else .96), z1), (-W / 2 * w, z0)], H * .9, H + h, c, mul(c, .84), .92, PLAIN); [block(m, (.08, .3, .55), (sd * W / 2 * w * k, H + h * .52, z), DARK, PLAIN) for sd in SIDES for z, k in (((z0 + .55), .99), ((z0 + 1.5), .92 if z1 > 2 else .98))]; block(m, (.7, .1, .6), (0, H + h, (z0 + z1) / 2), TEAK[0], WD); group(m, a)
    a = len(m.parts); block(m, (1.7, .5, .1), (0, H + .95, .42), GLASS, PLAIN); block(m, (.5, .7, .3), (.4, H + .2, .1), TEAK[1], WD); block(m, (1.6, .12, .5), (0, H + .1, -1.1), TEAK[2], WD); bar(m, (0, H + .8, 2.4), (0, H + 2., 2.2), .05, STEEL, n=4); bar(m, (0, H, -5.), (0, H + 1.1, -5.4), .04, STEEL, n=3); group(m, a)
    a = len(m.parts); [rail(m, [(sd * 1.1, H, -1.3), (sd * 1.2, H, .3)], STEEL, .6, 1.5, None, 1) for sd in SIDES]; screw(m, 0, .25, -L * .46, .34, BRONZE, .09, 3); block(m, (.07, .8, .4), (0, .4, -L * .5 - .1), KEEL); [post(m, sd * .3, 4.4, H * 1.1, H * 1.1 + .3, .07, STEEL, n=5) for sd in SIDES]; group(m, a); return m

# 零件表（每一欄的意思見 ships.py 的 FLEET）；數字是實船公尺
ENTRY = dict(build=belfast, pre='bel_', guns=sys.modules[__name__], tints=(PALE, DIM, DECKC), hull=dict(length=187., beam=21., draft=6.), models=[belfast_turret, belfast_gun], roofs=[(1, belfast_roof)],
    seats=(BEL, TURRETS, (0., 0., AFT, AFT), []), kinds=dict(
        main=dict(yaw='bel_turret', gun='bel_gun', axis=AX, bores=[-1.75, 0., 1.75], reach=7.3, scar=(3.2, -.2), tops={'1': 'roof_b'}), heavy=dict(yaw='bel_heavy', pitch='bel_heavy_g', axis=(0, 1.5, .2), muz=[(-.53, 0), (.53, 0)], reach=4., scar=(1.9, .02)),
        pom=dict(yaw='bel_pom', pitch='bel_pom_g', axis=(0, 1.75, 0), muz=[(x, y) for y in (-.3, .3) for x in (-1.17, -.42, .42, 1.17)], reach=2.7, scar=(1.9, .04)), light=dict(yaw='bel_light', pitch='bel_light_g', axis=(0, 1.15, 0), muz=[(-.26, .03), (.26, .03)], reach=1.75), single=dict(pitch='bel_single', axis=(0, 0, .28), muz=[(0, .03)], reach=1.75),
        control=dict(yaw='bel_control', scar=(1.6, .02)), dual=dict(yaw='bel_dual', scar=(1.1, .02)), search=dict(yaw='bel_search', scar=(1.3, .02)), lamp=dict(yaw='bel_lamp'), tubes=dict(yaw='bel_tubes', scar=(.95, .02)), crane=dict(yaw='bel_crane', scar=(1., .02)),
        launch=dict(yaw='bel_launch'), cutter=dict(yaw='bel_cutter'), whaler=dict(yaw='bel_whaler')))
