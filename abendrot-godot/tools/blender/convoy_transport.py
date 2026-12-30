# 美國攻擊運輸艦貝菲爾德號（APA-33），1944 年 6 月 6 日猶他灘的旗艦。用法見 convoy.py。
#   全長 150.1、寬 21.2、滿載吃水 8.1 公尺；C3-S-A2 船體、齒輪蒸汽輪機 8,500 馬力、單軸單槳；LCVP 12 艘、LCM 4 艘、LCP(L) 3 艘；五吋 L/38 單管兩門（艏艉）、40 公厘雙聯裝兩座、20 公厘單管 18 門
#     https://en.wikipedia.org/wiki/Bayfield-class_attack_transport
#   位置與高度：美國海軍造船局的迷彩圖 80-G-177454（左舷、俯視、有英尺比例尺）https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/images/g100000/g177454c.htm
#   升起的吊桿、攀爬網、右舷舷梯、浮筏架、煙囪的黑蓋、前桅的床墊天線、塗裝（主甲板以下深藍、以上霧灰）：1944 年 6 月 6 日停在猶他灘外的照片 80-G-252377
#     https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/sh-usn/usnsh-b/apa33.htm ，與 1943 年 11 月 21 日的 19-N-55818 https://shipscribe.com/usnaux/APA/APA36-p.html
#   五吋砲全長 5.68、砲膛 4.83 公尺，俯仰 -15～85 度：https://en.wikipedia.org/wiki/5"/38_caliber_gun ；登陸艇與機砲的來源在 convoy_craft.py
#   估計的：甲板室之間的內側細節、吊艇架的結構（三層、每組掛三艘有依據）、20 公厘砲每一座的位置（總數有依據）、第三艘 LCP(L) 疊在 LCM 上、鍋爐兩座與輪機的排法、螺旋槳與舵的大小。
#   挪動的：前貨艙口的兩艘 LCM 用橫樑墊高到兩座桅樓的頂上（兩座桅樓之間只有 13.6 公尺，艇長 15.2）；最後面那座 40 公厘砲座縮小 0.3 公尺、艉部五吋砲往後 0.6 公尺，砲尾才不會碰到砲座。
from convoy_kit import *
from convoy_craft import BOFORS, FIVE, bofors, bofors_g, five38, five38_g, lcm_hull, lcm_ramp, lcpl, lcvp_hull, lcvp_ramp, oerlikon20
from ships_guns import extrude

NAVY, HAZE, PALE, DIM, DECKC, LC = rgb(0x47535f), rgb(0x98a1a3), rgb(0xa8b0b0), rgb(0x7e8a8e), rgb(0x56616a), rgb(0x6f7a7c); WELL = rgb(0x4d5550); SPAR = rgb(0x6d777a)
LINE, SEAM, FEND = rgb(0x363f49), rgb(0x3b4550), rgb(0x5f6c78)
BAY = Lines(150.1, [(1., .4, 3.2, .2, 12.), (4.4, 2.7, 6., 1.2, 11.3), (8., 4.6, 9., 2.4, 10.7), (15.5, 6.8, 16., 4.8, 10.), (18.7, 7.5, 18.9, 5.7, 7.4), (32., 9.7, 32., 8.7, 6.7), (48., 10.6, 48., 10.3, 5.9), (70., 10.6, 70., 10.6, 5.5), (92., 10.6, 92., 10.6, 5.5), (112., 10.6, 112., 10.3, 5.6), (130., 9., 130., 7., 6.1), (142., 6., 140.5, 3., 6.8), (147.6, 3.6, 143.6, 1., 7.), (150.1, 1.6, 145.4, .4, 7.1)],
    draft=8.1, stem=[(0., 0.), (5., .8), (8.1, 2.6)], stern=[(0., 0.), (1., 1.6), (2.2, 6.4), (4., 8.), (8.1, 8.6)], flat=[(0., .1), (.12, .25), (.25, .65), (.38, .86), (.62, .88), (.78, .5), (.9, .1), (1., .2)], bilge=[(0., 1.), (.12, 1.5), (.28, 4.), (.4, 7.), (.64, 7.), (.78, 2.6), (.9, 1.1), (1., .9)])
BOOMS = [((4.4, 9.8, 33.4), (5.4, 21.6, 24.2), (4.2, 22.6, 34.2)), ((.8, 11.9, 51.), (4.6, 21.2, 40.8), (1.6, 20., 51.2)), ((.8, 11.9, 52.6), (4.6, 20.8, 63.6), (1.6, 20., 52.4)), ((1.3, 8., 113.9), (3.4, 22.6, 125.6), (1.6, 23., 113.2))]          # 吊桿：根部、頭、頂索綁在桅上哪裡（離中線、離水線、離船頭）
TWENTY = [(4.1, 11., 10.1, .8), (8.3, 33.6, 6.5, 1.2), (7.8, 111.4, 10.5, 1.8)]; MORE20 = [(9.3, 51.8, 5.8, 1.3), (9.7, 74.4, 0, 1.2), (9.7, 79.8, 0, 1.6), (3.9, 99.6, 15.3, 1.5), (3.9, 106., 15.3, 1.9), (7.4, 128.6, 5.9, 1.9)]          # 20 公厘砲：離中線、離船頭、砲座底、平常朝哪邊；底高 0＝站在艦橋翼台上

def bayfield():
    m = Boat('convoy_transport', 150.1); m.least = dict(masta=.4, king=.4, mastf=.4); Z = m.Z; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw)
    # ---- 船殼：主甲板以下海軍藍、以上霧灰；水線一道污漬 ----
    BAY.build(m, [(.45, SMOKE), (.95, SCUM), (5.1, NAVY), (99., HAZE)], DECKC, [('engine', 74., 100., 3.6), ('steer', 131., 144., 3.6)], low=SMOKE); m.mark('hull')
    strake(m, 2.3, 8., 141., LINE); strake(m, 3.7, 6.4, 144., LINE)
    seams(m, [(s, 2.5, 3.7) for s in (27., 57., 86., 118.)] + [(s, 1., 2.3) for s in (40., 70., 101., 130.)] + [(s, 3.9, 5.) for s in (22., 49., 75., 98., 124.)], SEAM)
    seams(m, [(s, 1.3, 4.6) for s in (45., 61., 78., 94., 110., 125.)], FEND, .4 if not FINE else .7)                                 # 舷側的護條（照片裡一根一根直的）
    ports(m, [(s, 8.7) for s in (9., 11.6, 14.2)]); ports(m, [(s, 6.1) for s in (16.4, 20.5, 24., 134., 138., 142.)], .45)
    rust(m, [(22.6, 5.2, 2.6, .5), (55., 5., 3., .55), (71.4, 4.9, 2.2, .45), (97., 5., 3.2, .5), (116.4, 5., 2.4, .5), (136., 5.4, 2.6, .5)]); anchor(m, 4.6, 9.2, SMOKE)
    m.tag = 'rafts'; climb_net(m, 31., 4.4, 6.9, .7); climb_net(m, 106.6, 4.4, 5.8, .7)
    if not FINE: hullside(m, [([(66.6, 5.6), (67.6, 5.9), (73.4, 1.3), (72.6, .9)], PALE)], (-1,), out=.55); slab(m, f(-11.5, 1., 73.2), (1.2, .2, 1.4), (0, 0, 0), PALE)          # 右舷放下的舷梯
    # ---- 甲板：起錨機、艙口、桅樓、捲揚機 ----
    m.go('deck', 'hull')
    for sd in SIDES:
        post(m, sd * 1.5, Z(9.4), 10.4, 12., .8, DIM, .6, SMOKE, 12 if FINE else 7); bollard(m, 12.4, sd, inset=.7)
        if not FINE: spar(m, [(sd * 1.5, 11.1, Z(8.6)), (sd * 2.3, 11.5, Z(4.8))], .2, SMOKE, 3, STL)
    slab(m, f(0, 10.6, 7.6), (2.2, .9, 1.6), (0, .3, 0), DIM)
    for s0, s1, w, y, h in ((22.4, 30., 3.4, 6.9, 1.2), (37.4, 48.6, 5.4, 6.1, 1.4), (54.4, 68., 5.4, 5.6, 1.4), (115.6, 127., 4., 5.7, 1.3)): hatch(m, s0, s1, w, y, h, DIM)
    m.go('deck', 'king'); tier(m, [(5.2, Z(32.2)), (5.2, Z(36.4)), (-5.2, Z(36.4)), (-5.2, Z(32.2))], 6., 9.4, HAZE, DECKC); m.mark('king'); on_end(m, 36.4, [(0, 7.2, 1.1, 2., SMOKE)], AFT); on_side(m, 5.2, [(34.3, 8.2, .6, .6)]); [winch(m, x, 32.9, 9.4, DIM) for x in (2.4, -2.4)]
    m.go('deck', 'mastf'); tier(m, box_plan(m, 50., 53.6, 4.6), 5.6, 8.6, HAZE, DECKC); m.mark('mastf'); on_end(m, 53.6, [(2.6, 7., 1.1, 2., SMOKE), (-2.6, 7., 1.1, 2., SMOKE)], AFT); on_side(m, 4.6, [(52.7, 7.3, .6, .6)]); [winch(m, x, 52.97, 8.6, DIM, AFT) for x in (2.9, -2.9)]
    m.go('deck', 'hull'); [winch(m, x, 114.6, 5.7, DIM, AFT) for x in (2., -2.)]
    for x, s, y in ((7.6, 39.6, 6.3), (-7.6, 39.6, 6.3), (8., 66.6, 5.5), (-8., 66.6, 5.5)): (cowl if FINE else vent)(m, x, s, y, 1.9 if FINE else 1.6, .5, HAZE)
    # ---- 艦橋：前緣是圓弧，兩層橫貫全寬的翼台，中間夾著有窗的駕駛室 ----
    m.go('bridge'); bow = lambda w, s0, s1: side_plan(m, [(s0, w * .5), (s0 + .7, w * .82), (s0 + 1.8, w), (s1, w)])
    a = tier(m, bow(10.3, 69.8, 83.), 5., 10.9, HAZE, DECKC); m.mark('b1'); glaze(m, a, 9.4, .55, .55, 2., z0=Z(74.)); on_side(m, 10.3, door(76., 5.6, PALE) + door(81.9, 5.6, PALE))
    b = tier(m, bow(8.2, 71., 82.4), 10.7, 13.2, HAZE); m.mark('b2'); glaze(m, b, 11.9, .6, .6, 1.7); cup(m, bow(10.9, 70.2, 81.8), 12.9, 14.7, PALE, DECKC, 1.1); m.mark('wing1')
    c = tier(m, bow(6., 71., 80.6), 13.4, 16.2, HAZE); m.mark('b3'); glaze(m, c, 15.4, .8, .75, 1.12); cup(m, bow(10.9, 70.2, 77.6), 16.1, 17.3, PALE, DECKC, 1.); m.mark('wing2')
    m.go('house', 'bridge'); post(m, 0, Z(73.4), 15.6, 18.6, 1.9, DIM, 1.7, DECKC, 12 if FINE else 8)
    if FINE: m.mount('control', 0, 18.6, Z(73.4), 0.)
    else: slab(m, f(0, 18.5, 73.4), (3., 1.7, 2.2), (0, .8, 0), PALE, taper=.86); spar(m, [(-2.7, 19.5, Z(73.4)), (2.7, 19.5, Z(73.4))], .3, DIM, 5)                      # 射控指揮儀
    # ---- 煙囪後面的甲板室：加蓋的指揮室、敞開的走廊、通風筒 ----
    m.go('house', 'after'); tier(m, box_plan(m, 83., 97., 10.3), 5., 7.9, HAZE, DECKC); m.mark('a1'); on_side(m, 10.3, [(90.2, 6.8, 10., 1.7, SMOKE)]); on_side(m, 10.45, [(s, 6.8, .35, 1.9, PALE) for s in (86., 88., 90., 92., 94.)])
    tier(m, box_plan(m, 85., 95.8, 6.), 7.6, 19.6, PALE, DECKC); m.mark('a2'); on_side(m, 6., [(s, 18.5, .6, .6) for s in (86.6, 88.4, 90.2, 92.2, 94.1)] + door(94.6, 15.9, HAZE)); on_end(m, 95.8, [(-3., 17.4, 1.1, 1.9, SMOKE), (0, 17.9, 1.6, 1., STEEL), (3., 17.8, .6, .6)], AFT)
    tier(m, box_plan(m, 97.4, 108., 5.2), 5., 15.4, PALE, DECKC); m.mark('a3'); on_side(m, 5.2, [(s, 13.9, .6, .6) for s in (99., 101., 103., 105.)]); on_end(m, 108., [(-2.6, 6.8, 1.2, 2., SMOKE), (2.6, 6.8, 1.2, 2., SMOKE), (0., 11., 1.6, 1.1, STEEL), (-2.6, 11.2, .6, .6), (2.6, 11.2, .6, .6)], AFT)
    m.use('a2') if FINE else None; tier(m, box_plan(m, 82.6, 97.6, 6.5), 9.9, 10.3, DIM, DECKC)
    slab(m, f(0, 19.6, 92.4), (6., 1.7, 4.), (0, .8, 0), HAZE); m.mark('a4'); slab(m, f(-3.6, 19.6, 87.6), (2.4, 1.2, 2.6), (0, .5, 0), DIM); hatch(m, 99., 105., 1.3, 15.2, .8, DIM)
    for x, s, y in ((4.4, 87.6, 19.6), (-4.4, 95., 19.6), (4.2, 95., 19.6), (3.4, 97.9, 15.4), (-3.4, 97.9, 15.4)): vent(m, x, s, y, 1.3, .45, DIM)
    for sd in SIDES:                                                                  # 後桅兩旁的小甲板室，頂上一座機砲
        tier(m, box_plan(m, 109.2, 113.6, 1.9, sd * 7.8), 5.2, 10.6, HAZE, DECKC); m.mark('side%d' % sd); plates(m, [tile(At(sd * 7.8, y, Z(113.6), AFT), 0, 0, W, H, SMOKE) for y, W, H in ((6.9, 1.1, 1.9), (9.4, .6, .6))])
    # ---- 煙囪 ----
    m.go('funnel'); n = 16 if FINE else 10; o = lambda k, y, ds=0.: [(x * k, y - (z - Z(81.)) * .02, z + ds) for x, z in [(1.75 * math.cos(t), Z(81.) + 3.1 * math.sin(t)) for t in ((i + .5) / n * math.tau for i in range(n))]]
    sweep(m, [o(1.12, 9.), o(1.05, 13.6), o(1., 14.), o(1., 22.6)], HAZE, PLAIN if FINE else PAINT, soft=True); m.last = len(m.parts) - 1; m.mark('funnel'); FINE and fade(m, m.last, .72, 12., 22.); q = o(1., 22.4) + o(1.16, 22.9, -.25) + o(1.16, 24.6, -.35) + o(.86, 24.4, -.35) + o(.79, 22.75, -.3)
    solid(m, q, [[j * n + i, j * n + (i + 1) % n, j * n + n + (i + 1) % n, j * n + n + i] for j in range(4) for i in range(n)] + [list(range(n)), list(range(4 * n, 5 * n))], SMOKE, PAINT, range(n, 2 * n))
    spar(m, [(0, 14., Z(77.6)), (0, 25.4, Z(77.6)), (0, 26., Z(78.3))], .24, DIM, 4); on_side(m, 1.86, [(80.4, 20.6, 1.5, 1., STEEL), (82.4, 20.6, 1., 1., STEEL), (81., 16., .9, 1.8, DIM)])
    # ---- 吊艇架與登陸艇：前後兩組、每組三層，左右共 12 艘。吊艇架的位置往前挪一點點，匯入時才會先登記、小艇再掛上去 ----
    for sd in SIDES:
        for g, (s0, y) in enumerate(((89.8, 7.9), (103.2, 5.6))):
            m.go('davits', 'hull' if g else 'after'); side = 'L' if sd > 0 else 'R'
            if FINE: m.mount('davit', sd * 8.6, y, Z(s0 - .08), 0. if sd > 0 else AFT)
            else:
                for ds in (-5.95, 5.95):
                    slab(m, f(sd * 10.3, y, s0 + ds), (.42, 9.4, .5), (0, 4.6, 0), PALE); slab(m, f(sd * 8., y, s0 + ds), (6., .6, .6), (0, 9.2, 0), PALE)
                slab(m, f(sd * 9.7, y, s0), (.4, .5, 12.4), (0, 9.3, 0), PALE)
                for k in range(3): spar(m, [f(sd * 8.6, y, s0)(0, .34 + k * 2.75, d) for d in (-6., 6.)], .24, DIM)
            for k in range(3):
                m.tag = 'boats%d' % (k % 2)
                if FINE: m.mount('lcvp', sd * 8.6, y + .5 + k * 2.75, Z(s0 + .06 * k), 0., 'davit%s%d' % (side, g))
                else: lcvp(m, sd * 8.6, y + .5 + k * 2.75, s0, LC, WELL, 0., k == 2)
    # ---- 艙口上的大小登陸艇，底下兩根橫樑架在圍板上 ----
    m.go('deck', 'hull')
    for s, y, h in ((44.2, 8.65, 7.5), (61.4, 7.45, 7.)):
        for d in (-3.6, 3.4): slab(m, f(0, h, s + d), (11.4, y - h, .4), (0, (y - h) / 2, 0), DIM)
    for sd in SIDES:
        m.go('boats0', 'hull'); lcm(m, sd * 3.2, 8.65, 44.2, LC, WELL); m.tag = 'boats1'; lcm(m, sd * 3.2, 7.45, 61.4, LC, WELL); lcp(m, sd * 2.4, 7.3, 121.4, LC, rgb(0x605f55))
    m.tag = 'boats0'; m.mount('lcp', 3.2, 9.85, Z(61.5), 0., 'lcmL1') if FINE else lcp(m, 3.2, 9.85, 61.5, LC, rgb(0x605f55))
    if FINE: [slab(m, f(sd * 2.4, 6.95, 121.4 + d), (2.6, .4, .3), (0, .2, 0), DIM) for sd in SIDES for d in (-2.6, 2.4)]
    # ---- 桅杆、吊桿、滑車索 ----
    m.go('rig', 'king')
    for sd in SIDES: spar(m, [(sd * 4.2, 6., Z(34.4)), (sd * 4.2, 22.2, Z(34.4)), (sd * 4.2, 23., Z(34.4))], [.55, .48, .7], PALE, 8 if FINE else 6)
    m.zone = 'after'; [spar(m, [(sd * 5.2, 15.2 - 5. * FINE, Z(96.6)), (sd * 5.2, 20.7, Z(96.6))], [.45, .6], PALE, 6) for sd in SIDES]
    for i, (a, b, c) in enumerate(BOOMS):
        for sd in SIDES:
            m.zone = ('king', 'mastf', 'mastf', 'masta')[i]; p, q, r = (V((sd * u, v, Z(s))) for u, v, s in (a, b, c))
            if FINE: m.mount('boom', *p, math.atan2(q.x - p.x, q.z - p.z)); continue
            spar(m, [p, p.lerp(q, .5), q], [.24, .32, .2], HAZE, 3); spar(m, [r, q], .09, SPAR); e = max(q.y - 9.5, 10.2); spar(m, [q, (q.x, e, q.z), (q.x, e - .2, q.z), (q.x, e - 1., q.z)], [.09, .09, .34, .3], SMOKE)          # 吊桿、頂索、垂下來的滑車
    m.zone = 'mastf'; spar(m, [(0, 5.4, Z(51.8)), (0, 19.6, Z(51.8)), (0, 25., Z(51.8))], [.72, .52, .24], PALE, 8 + 2 * FINE); m.zone = 'masta'; spar(m, [(0, 5.4, Z(112.8)), (0, 23., Z(112.8))], [.72, .5], PALE, 8 + 2 * FINE); spar(m, [(0, 22.8, Z(112.8)), (0, 30.6, Z(112.8))], [.32, .14], SPAR, 4)
    for s, y, w, zone in ((51.8, 19.6, 3.4, 'mastf'), (112.8, 22.4, 2.8, 'masta')): m.zone = zone; prism(m, [(x * .42, z) for x, z in box_plan(m, s - 1.3, s + 1.3, w)], y - 1.3, y, DIM, top=1.); cup(m, box_plan(m, s - 1.4, s + 1.4, w), y - .1, y + .9, DIM, DECKC, .8, .2); m.mark('top_' + zone)
    m.zone = 'mastf'
    if FINE: post(m, 0, Z(51.8), 24.8, 25.1, .34, DIM, n=10); m.mount('search', 0, 25.1, Z(51.8), 0.)
    else: block(m, (3.4, 2.1, .18), (0, 26., Z(51.4)), STEEL, GRILLE); [block(m, (3.7, .16, .26), (0, y, Z(51.4)), DIM) for y in (24.9, 27.1)]                     # 對空搜索雷達的床墊天線
    m.zone = 'masta'; spar(m, [(-2.6, 27.6, Z(112.8)), (2.6, 27.6, Z(112.8))], .13, SPAR); spar(m, [(0, 26., Z(112.8)), (0, 28.4, Z(117.))], .13, SPAR)
    m.zone = 'bridge'; spar(m, [(0, 16.2, Z(77.3)), (0, 25., Z(77.3)), (0, 33.4, Z(77.3))], [.4, .3, .12], SPAR, 6); spar(m, [(-3.6, 29.6, Z(77.3)), (3.6, 29.6, Z(77.3))], .14, SPAR); slab(m, f(0, 32.6, 77.3), (.9, .7, .9), (0, 0, 0), SMOKE)
    # ---- 砲：艏艉各一門 5 吋、艉部兩座 40 公厘、兩舷的 20 公厘 ----
    m.go('guns', 'gunf'); tier(m, box_plan(m, 12.8, 20.4, 3.8), 7., 11.9, HAZE, DECKC); m.mark('gunf'); on_side(m, 3.8, [(19.4, 9.4, .6, .6), (17.6, 11., .6, .6)]); on_end(m, 20.4, [(-2., 8.6, 1.1, 2., SMOKE), (2., 8.6, 1.1, 2., SMOKE), (0, 10.6, .6, .6)], AFT)
    cup(m, ring(0, Z(16.2), 4.4, 3.9, 9, 18), 11.4, 13.1, PALE, DECKC, 1.1, foot=.9); m.mark('tubf'); five_inch(m, f(0, 12., 16.2), HAZE)
    m.go('guns', 'guna'); tier(m, box_plan(m, 130., 138.4, 5.3), 5.9, 9.2, HAZE, DECKC); m.mark('guna'); on_side(m, 5.3, [(s, 7.7, .6, .6) for s in (131.4, 133.4, 137.2)] + door(135.4, 6.2, PALE)); post(m, 0, Z(132.4), 9., 11.2, 2.4, HAZE, None, None, 14 if FINE else 8)
    cup(m, ring(0, Z(132.4), 3.6, 3.4, 8, 16), 10.6, 12.5, PALE, DECKC, 1.2, foot=.86); m.mark('tub1'); forty(m, f(0, 11.3, 132.4, AFT), HAZE, kind='twin', racks=2.7); cup(m, ring(0, Z(139.3), 3., 2.9, 8, 16), 7.6, 10.2, PALE, DECKC, 1.2, foot=.92); m.mark('tub2'); post(m, 0, Z(139.3), 6., 8., 1.6, DIM, None, None, 6 + 6 * FINE); forty(m, f(0, 9., 139.3, AFT), HAZE, kind='twin', racks=2.3)
    m.zone = 'hull'; five_inch(m, f(0, 6.9, 144.6, AFT), HAZE)
    for sd in SIDES:
        for i, (x, s, y, yaw) in enumerate(TWENTY + (MORE20 if FINE else [])):
            m.zone = ('hull', 'hull', 'after', 'mastf', 'bridge', 'bridge', 'after', 'after', 'hull')[i]
            if y: cup(m, ring(sd * x, Z(s), 1.7, 1.7, 6, 8), y, y + 1.3, PALE, DECKC, 1.); FINE and m.mark('t%d%d' % (i, sd)); twenty(m, f(sd * x, y + .3, s, sd * yaw), HAZE)
            else: twenty(m, f(sd * x, 13.6 if s > 78 else 16.3, s, sd * yaw), HAZE)
    # ---- 救生浮筏：艦橋側面靠牆的架子、後桅旁、艏部 ----
    m.go('rafts', 'hull')
    for sd in SIDES:
        for x, s, y, k in ((10.3, 73.6, 8.7, 'b1'), (10.3, 79., 8.7, 'b1'), (9.7, 111.4, 7.9, 'side%d' % sd)):
            if FINE: m.use(k)
            raft_on(m, f(sd * x, y, s, sd * math.pi / 2), 2.2, 3.6)
        m.zone = 'hull'; m.last = None; raft_on(m, f(sd * 9.1, 7.6, 26.2, sd * 1.3), 2.6, 1.8)
    if FINE: bayfield_more(m)
    return m.seal()

def bayfield_more(m):
    Z = m.Z; D = m.high; f = lambda x, y, s, yaw=0.: At(x, y, Z(s), yaw); one = lambda sd, rows, y: [(sd * x, y, Z(s)) for s, x in rows]
    # ---- 水線以下：舭龍骨、單軸單槳、一片舵；艙裡的鍋爐、汽輪機、舵機 ----
    m.go('steer'); bar(m, (0, -5.1, Z(130.)), (0, -5.1, Z(139.4)), .42, RED, n=10, kind=PAINT); screw(m, 0, -5.1, Z(139.9), 2.6, BRONZE, .55, 4, .4); sweep(m, [[(d, y, Z(s)) for s, y in ((141.6, -1.3), (145., -1.1), (145.2, -7.4), (141.4, -7.7))] for d in (-.3, .3)], RED); block(m, (.5, .5, 5.6), (0, -7.8, Z(139.6)), RED); bar(m, (0, -7.7, Z(141.8)), (0, -.6, Z(141.8)), .2, RED, n=6, kind=PAINT)
    i = len(m.parts); post(m, 0, Z(141.8), -3., 3., .34, STEEL, n=8, kind=STL); block(m, (3.6, .4, .8), (0, 2.4, Z(141.6)), rgb(0x59664f)); [bar(m, (sd * 1.5, 2.4, Z(141.4)), (sd * 1.5, 2.4, Z(137.6)), .22, STEEL, n=7) for sd in SIDES]; block(m, (4.2, 1.4, 1.5), (0, 1.9, Z(136.8)), LAGGING, PLAIN, taper=.9); block(m, (1.2, 1.5, 1.2), (0, 1.9, Z(133.4)), DIM); group(m, i)
    m.go('engine'); machinery(m, -7.15, [(sd * 3.6, 79.2) for sd in SIDES], [(sd * 2.6, 90.6) for sd in SIDES], [(0, 93., 99.4)]); i = len(m.parts); block(m, (5.4, 3.6, 2.4), (0, -5.2, Z(94.6)), rgb(0x59664f), taper=.85); [block(m, (1.4, 1.5, 2.2), (sd * 7., -6.2, Z(95.6)), DIM) for sd in SIDES]; [bar(m, (sd * 6.6, -2., Z(76.)), (sd * 6.6, -2., Z(97.)), .2, LAGGING, n=6, kind=PLAIN) for sd in SIDES]; block(m, (15., .14, 2.2), (0, -1.9, Z(85.6)), STEEL, GRILLE); group(m, i)
    m.zone = 'hull'; m.use('hull')
    for sd in SIDES: i = len(m.parts); sweep(m, [[(sd * (abs(skin(m, sd, s, -6., 0.)[0]) + o), -6. - d, Z(s)) for o, d in ((-.5, -.1), (e, .5), (-.5, .15))] for s, e in ((50., .0), (56., .55), (92., .55), (98., .0))], RED); stick(m, i)
    # ---- 舷側：爬梯、排水口、舷梯、繫艇桿 ----
    for sd in SIDES:
        i = len(m.parts)
        for s, y0, y1 in ((48.6, .8, 5.6),): n = round((y1 - y0) / .8); [block(m, (.2, .08, .6), (sd * (abs(skin(m, sd, s, y, 0.)[0]) + .06), y, Z(s)), DIM) for y in (y0 + (y1 - y0) * k / n for k in range(n + 1))]
        for s in range(24, 142, 11): block(m, (.26, .26, .46), (skin(m, sd, s, 1.7, .06)[0], 1.7, Z(s)), DARK, PLAIN)
        bar(m, (skin(m, sd, 87., 4.3, .22)[0], 4.3, Z(87.)), (skin(m, sd, 97., 4.3, .22)[0], 4.3, Z(97.)), .14, DIM, n=5, kind=PAINT); stick(m, i)
    i = len(m.parts); block(m, (1.4, .16, 1.5), (-11.2, 5.4, Z(66.4)), DIM); steps(m, (-11.35, 5.3, Z(67.2)), (-11.35, 1.1, Z(73.4)), 1., PALE, 9); block(m, (1.3, .16, 1.6), (-11.35, 1.05, Z(74.2)), PALE); [bar(m, (-10.7, y, Z(s)), (-11.35, y - .4, Z(s)), .08, STEEL, n=4) for y, s in ((5., 66.4), (1.4, 74.2))]; [wire(m, (-11.35, 1.1, Z(74.8 - d)), (-10.8, 5.5, Z(74.4 - d)), .05) for d in (0., 1.2)]; group(m, i)          # 右舷放下的舷梯
    slab(m, f(10.75, 5., 70.4), (.5, .9, 7.), (0, 0, 0), DIM, taper=.9); [slab(m, f(10.75, 5., 70.4), (.6, 1., .2), (0, 0, d), STEEL) for d in (-2.4, 0., 2.4)]          # 左舷收起來的
    # ---- 甲板：板縫、欄杆、錨鏈、絞盤、纜樁、捲盤、通風筒 ----
    dk = mul(DECKC, .84); m.use('hull'); deck_seams(m, 2.6, 12.2, dk, 3.2, (0., .55)); deck_seams(m, 20.8, 69.4, dk, 4.4, (.3, .72)); deck_seams(m, 108.4, 129.6, dk, 4.4, (.3, .72)); deck_seams(m, 138.8, 148.8, dk, 3.4, (.5,))
    for sd in SIDES:
        fence(m, edge(m, sd, 1.4, 15., .25, 5.)); fence(m, edge(m, sd, 19.4, 31.6, .25, 6.)); fence(m, edge(m, sd, 35.8, 50., .25, 7.)); fence(m, edge(m, sd, 53.8, 65.2, .25, 12.)); fence(m, edge(m, sd, 114.2, 126.6, .25, 7.)); fence(m, edge(m, sd, 130.6, 149.4, .25, 6.))
        i = len(m.parts); n = 9; pipe(m, [(sd * 2.7, 9.9, Z(4.3)), (sd * 2.2, D(5.2) + .5, Z(5.4))] + [(sd * (2.2 - .7 * k / n), D(5.6) + .3 - .08 * k, Z(5.6 + 3. * k / n)) for k in range(1, n + 1)], [.2] * 2 + [.26 if k % 2 else .15 for k in range(n)], DARK, 4, STL)
        post(m, sd * 1.5, Z(9.4), 10.3, 10.9, 1.2, DIM, 1.15, DARK, 12); post(m, sd * 1.5, Z(9.4), 11.8, 12.2, .95, DIM, .8, DARK, 12); group(m, i)
        for s in (22., 47.4, 64.8, 118., 134.): bollard(m, s, sd)
        for s in (5.6, 147.): bollard(m, s, sd, inset=.7)
        for x, s, h in ((3.2, 13.6, .9), (9., 56.4, 1.1), (6.6, 121., 1.2), (4., 141.6, .9)): vent(m, sd * x, s, D(s) + .1, h, .3, DIM)
        reel(m, sd * 7.4, D(30) + .85, Z(30.6), .7, 1.2, DIM); reel(m, sd * 3.6, D(142) + .8, Z(140.6), .65, 1., DIM);
        boxes(m, [(sd * x, s, D(s), w, h, L, c) for x, s, w, h, L, c in ((6.4, 24.6, .9, .9, 1.7, DIM), (7.6, 44.6, .9, 1., 1.8, PALE), (7.4, 58.4, .8, .9, 1.5, DIM), (7.2, 116.4, .9, 1., 1.8, PALE), (7., 124.4, .8, .8, 1.5, DIM), (6., 131.4, .8, 1., 1.5, PALE))], (1,))
        i = len(m.parts); [slab(m, f(sd * 7.5, D(41), 41.4 + k * .75), (.62, .92, .62), (0, .44, 0), (OLIVE, OLIVE2)[k % 2], PLAIN, .96) for k in range(3)]; group(m, i)          # 綁在舷邊的油桶
        lifebuoy(m, At(sd * (m.wide(60.) - .2), D(60) + .6, Z(60.), sd * OUT)); lifebuoy(m, At(sd * (m.wide(122.) - .2), D(122) + .6, Z(122.), sd * OUT))
    bar(m, (0, D(1) - .1, Z(1.7)), (0, D(1) + 4.2, Z(1.3)), .1, STEEL, .05, n=5); bar(m, (0, D(149), Z(149.2)), (0, D(149) + 3.8, Z(149.9)), .1, STEEL, .05, n=5); post(m, 0, Z(147.6), 6.9, 7.9, .6, DIM, .5, DARK, 12); block(m, (1.7, .7, .9), (0, 10.95, Z(7.6)), DARK, STL); post(m, 0, Z(4.6), 11.2, 11.9, .3, DIM, .36, DARK, 8)
    hatchway(m, 11.2, 12.4, .7, 10.3, .6, DIM); hatchway(m, 128.2, 129.4, .7, 6., .7, DIM)
    # ---- 艏吊桿柱：甲板室的門與梯、柱上的爬梯、頂端的滑車座 ----
    m.use('king'); panels(m, 5.2, 32.4, 36.2, 6.6, 9.3, HAZE, 1.9); on_side(m, 5.2, door(33.2, 6.7, PALE)); on_end(m, 32.2, [(x, 8.2, .5, .5) for x in (-3.4, -1.2, 1.2, 3.4)] + [(0, 7.7, 1.1, 2., PALE), (0, 7.6, .8, 1.6, mul(PALE, .7), .16)]); lockers(m, 5.2, [(35.4, 7.2, .4, 1.1, .9, DIM)]); ladder(m, 3.6, 36.4, 6.3, 9.4, AFT)
    fence(m, [(5., 9.42, Z(36.2)), (5., 9.42, Z(32.4)), (-5., 9.42, Z(32.4)), (-5., 9.42, Z(36.2))])
    for sd in SIDES:
        i = len(m.parts); irons(m, sd * 4.2, 10., 21.6, Z(34.92), AFT, STEEL, .5, 12); block(m, (.5, .7, .9), (sd * 4.4, 9.8, Z(33.9)), DARK, STL); block(m, (1.5, .3, 1.), (sd * 4.2, 22.4, Z(34.4)), DIM); post(m, sd * 4.2, Z(34.4), 23., 23.5, .2, STEEL, .08, n=6); group(m, i)
        wire(m, (sd * 4.2, 22.4, Z(34.5)), (sd * 8.6, D(40) + .1, Z(40.4)), .06, SPAR); wire(m, (sd * 4.3, 22.4, Z(34.4)), (sd * 9., D(36) + .1, Z(33.)), .06, SPAR); wire(m, (sd * 4.1, 22.4, Z(34.3)), (sd * 2.6, D(20.6) + .1, Z(20.9)), .06, SPAR)
    wire(m, (4.2, 22.6, Z(34.4)), (-4.2, 22.6, Z(34.4)), .07, SPAR)
    # ---- 前桅與桅樓 ----
    m.use('mastf'); panels(m, 4.6, 50.2, 53.4, 6., 8.5, HAZE, 1.7); on_side(m, 4.6, door(50.9, 5.9, PALE)); ladder(m, 0., 53.6, 6., 8.6, AFT); fence(m, [(4.4, 8.62, Z(53.4)), (4.4, 8.62, Z(50.2)), (1.2, 8.62, Z(50.2))]); fence(m, [(-4.4, 8.62, Z(53.4)), (-4.4, 8.62, Z(50.2)), (-1.2, 8.62, Z(50.2))])
    i = len(m.parts); irons(m, 0, 9., 18.2, Z(52.5), AFT, STEEL, .5, 11); [block(m, (.5, .8, .8), (sd * .85, 11.9, Z(51.8)), DARK, STL) for sd in SIDES]; block(m, (2.1, .5, .8), (0, 11.4, Z(51.8)), DIM); [pipe(m, [(0, y, Z(51.8)), (0, y + .3, Z(51.8))], [.78, .78], DIM, 8) for y in (10.4, 15.2)]; [bar(m, (sd * 1.4, 18.4, Z(51.8)), (0, 16.4, Z(51.8)), .1, DIM, kind=PAINT, n=4) for sd in SIDES]; group(m, i)
    for sd in SIDES: [wire(m, (sd * .5, 19., Z(51.8)), (sd * 9.8, D(s) + .1, Z(s)), .06, SPAR) for s in (46.4, 57.6)]; bar(m, (sd * .2, 23.4, Z(51.8)), (sd * 2., 23.2, Z(51.8)), .07, SPAR, kind=PAINT, n=4)
    # ---- 艦橋：下層的門窗與櫃子、兩層翼台的支架、駕駛台設備、信號燈與旗櫃、雷達桅 ----
    m.use('b1'); panels(m, 10.3, 71.8, 83., 5.1, 10.8, HAZE, 2.8, (8.1,)); on_side(m, 10.3, [(s, 6.9, .5, .5) for s in (72.6, 74.2, 78.4, 80.2)]); on_end(m, 69.8, [(x, y, .5, .5) for x in (-3.6, -1.2, 1.2, 3.6) for y in (6.9, 9.4)]); lockers(m, 10.3, [(77.6, 6., .3, 1.1, .9, DIM)]); pipes(m, 10.3, [[(82.9, 5.2), (82.9, 10.4)], [(75., 5.2), (75., 8.), (72.4, 8.)]], DIM); fence(m, one(1, [(83., 10.1), (71.8, 10.1), (70.6, 8.3)], 10.92) + one(-1, [(70.6, 8.3), (71.8, 10.1), (83., 10.1)], 10.92))
    m.use('b2'); on_side(m, 8.2, door(80.4, 10.9, PALE, .8)); lockers(m, 8.2, [(78., 11.6, .35, 1.2, 1., DIM)]); on_end(m, 82.4, door(0, 10.8, PALE), AFT)
    m.use('wing1')
    for sd in SIDES:
        [gusset(m, sd * 8.2, 12.92, Z(s), 2.5, 1.7, sd, HAZE) for s in (72.6, 75.4, 78.2, 81.)]
        i = len(m.parts); post(m, sd * 9.9, Z(76.6), 13.6, 14.7, .16, STEEL, n=6); signal(m, At(sd * 9.9, 14.5, Z(76.6), sd * OUT), .4, DIM); block(m, (.6, 1.1, 1.8), (sd * 7.2, 14.1, Z(80.6)), DIM); [block(m, (.08, .24, .34), (sd * 7.52, 13.85 + r * .34, Z(79.95 + k * .43)), DARK, PLAIN) for k in range(4) for r in range(2)]; group(m, i)          # 信號燈、信號旗櫃（格子，不掛旗）
        lifebuoy(m, At(sd * 10.95, 13.9, Z(78.), sd * OUT)); boxes(m, [(sd * 7.4, 73., 13.6, .8, .9, 1.4, DIM)], (1,))
    m.use('b3'); on_side(m, 6., door(79.6, 13.6, PALE)); on_end(m, 80.6, door(0, 13.4, PALE), AFT); panels(m, 6., 73., 80.4, 13.5, 14.8, HAZE, 2.4)
    m.use('wing2'); i = len(m.parts); post(m, 0, Z(71.4), 16.2, 17.5, .28, DIM, .32, BRONZE, 8); [post(m, sd * 3., Z(71.6), 16.2, 17.4, .2, DIM, .28, DARK, 7) for sd in SIDES]; [block(m, (1.2, .9, .8), (sd * 4.6, 16.7, Z(72.4)), DIM, taper=.9) for sd in SIDES]; group(m, i)
    for sd in SIDES: [gusset(m, sd * 6., 16.12, Z(s), 4.6, 1.5, sd, HAZE) for s in (73., 76.6)]; post(m, sd * 7.6, Z(77.), 16.2, 17.2, .16, STEEL, n=6); signal(m, At(sd * 7.6, 17., Z(77.), sd * .9), .34, DIM); boxes(m, [(sd * 5.4, 75.6, 16.2, .8, .8, 1.3, DIM)], (1,)); wire(m, (sd * 3.5, 29.5, Z(77.3)), (sd * 6.4, 16.3, Z(77.5)), .045, SPAR); wire(m, (sd * 1.8, 29.5, Z(77.3)), (sd * 5.2, 16.3, Z(77.5)), .045, SPAR)
    i = len(m.parts); irons(m, 0, 18.8, 28.6, Z(77.72), AFT, STEEL, .4, 10); post(m, 0, Z(77.3), 24.6, 24.8, .9, DIM, .9, DECKC, 10); bar(m, (0, 24.7, Z(77.3)), (0, 24.7, Z(75.6)), .1, SPAR, kind=PAINT, n=4); post(m, 0, Z(75.6), 24.6, 25., .5, DIM, .5, n=8); post(m, 0, Z(75.6), 25., 25.9, .42, PALE, .24, n=8); [post(m, x, Z(77.3), 29.7, 30.1, .12, STEEL, n=5) for x in (-3.4, 3.4)]; group(m, i)          # 對海搜索雷達罩、桅桁上的燈
    # ---- 煙囪後的甲板室 ----
    m.use('a1'); on_side(m, 10.3, door(84.4, 5.1, PALE) + door(96.2, 5.1, PALE)); [fence(m, one(sd, [(83.2, 10.1), (84., 10.1)], 7.92)) for sd in SIDES]; [vent(m, sd * 9.2, 96.6, 7.9, .9, .3, DIM) for sd in SIDES]
    m.use('a2'); panels(m, 6., 85.2, 95.6, 10.5, 19.4, PALE, 2.1, (13.2, 16.4)); panels(m, 6., 85.2, 95.6, 8., 9.8, PALE, 2.6); on_side(m, 6., [(s, 14.8, .5, .5) for s in (87.2, 89.4, 91.6)] + [(s, 11.8, .5, .5) for s in (86.4, 90.4, 92.6)] + door(88.4, 10.4, HAZE)); louvres(m, 6., [(93.6, 12., 1.6, 1.2), (86.2, 14.8, 1., 1.2)]); pipes(m, 6., [[(95.2, 8.), (95.2, 15.), (92.8, 15.), (92.8, 19.2)], [(85.6, 10.4), (85.6, 17.2), (91., 17.2)]], DIM); lockers(m, 6., [(91.2, 11., .4, 1.2, 1., DIM)]); on_end(m, 85., [(x, 17.8, .6, .6) for x in (-4., -2., 2., 4.)] + door(0, 13., HAZE)); on_end(m, 95.8, [(x, y, .5, .5) for x in (-4.6, 4.6) for y in (12., 15.)], AFT)
    fence(m, one(1, [(95.6, 5.8), (85.2, 5.8)], 19.62) + one(-1, [(85.2, 5.8), (95.6, 5.8)], 19.62)); [ladder(m, sd * 5.2, 95.8, 15.5, 19.6, AFT) for sd in SIDES]
    for sd in SIDES: fence(m, one(sd, [(97.4, 6.4), (82.8, 6.4)], 10.32)); boxes(m, [(sd * 3.6, 86.4, 19.6, .9, .9, 1.4, DIM)] if sd > 0 else [(sd * 4.6, 91., 19.6, .8, .9, 1.4, DIM)], (1,)); lifebuoy(m, At(sd * 6.06, 13., Z(94.8), sd * OUT))
    m.use('b3'); fence(m, one(1, [(77.8, 5.8), (80.4, 5.8), (80.4, 0.)], 16.22) + one(-1, [(80.4, 5.8), (77.8, 5.8)], 16.22)); vent(m, 3.6, 79.2, 16.2, .8, .32, DIM); boxes(m, [(-3.4, 79.2, 16.2, 1., .9, 1.5, DIM)], (1,)); m.use('a2'); on_side(m, 6., [(s, 16.9, 1.1, .7, STEEL) for s in (89.8, 92.)]); lockers(m, 6., [(87.8, 13.9, .35, 1.1, 1.3, HAZE), (90.4, 17.7 - 6.4, .35, 1., .8, HAZE)]); m.use('a4'); on_side(m, 3., [(s, 20.6, .5, .5) for s in (91.4, 93.4)]); on_end(m, 94.4, door(0, 19.6, PALE), AFT); louvres(m, 3., [(92.4, 20.6, .8, .9)]); vent(m, 0, 91.4, 21.3, .8, .34, DIM); m.last = None; [bar(m, (sd * 2.6, 21.2, Z(94.)), (sd * 2.6, 25.4, Z(94.)), .07, STEEL, .03, n=4) for sd in SIDES]
    m.use('a3'); panels(m, 5.2, 97.6, 107.8, 5.8, 15.2, PALE, 2.05, (9.2, 12.4)); on_side(m, 5.2, [(s, 10.8, .5, .5) for s in (99., 101., 103., 105.)] + door(106.6, 5.7, HAZE) + [(s, 7.4, .5, .5) for s in (100., 102., 104.)]); louvres(m, 5.2, [(98.4, 7.6, .9, 1.2)]); pipes(m, 5.2, [[(107.2, 8.4), (107.2, 15.)]], DIM); on_end(m, 108., [(0, 8.4, .5, .5), (-4., 13.6, .5, .5), (4., 13.6, .5, .5)], AFT); ladder(m, 0, 108., 12., 15.4, AFT); fence(m, [(-2., 15.42, Z(107.8)), (2., 15.42, Z(107.8))]); fence(m, one(1, [(104., 5.), (101.6, 5.)], 15.42)); fence(m, one(-1, [(104., 5.), (101.6, 5.)], 15.42))
    for sd in SIDES:
        boxes(m, [(sd * 2.2, 100.6, 15.4, .8, .9, 1.3, DIM), (sd * 2.3, 106.6, 15.4, .8, .9, 1.3, DIM)], (1,)); i = len(m.parts); irons(m, sd * 5.2, 15.8, 20.2, Z(97.1), AFT, STEEL, .5, 5); post(m, sd * 5.2, Z(96.6), 20.7, 21.4, .85, DIM, .7, SMOKE, 10); group(m, i)
        m.use('side%d' % sd); x = sd * 7.8; panels(m, 9.7, 109.4, 113.4, 5.4, 10.5, HAZE, 1.9, (8.,), (sd,)); on_side(m, 9.7, [(110.3, 6.8, .5, .5), (112.6, 6.8, .5, .5)], (sd,)); on_end(m, 109.2, [(x, 9.2, .5, .5)] + door(x, 5.5, PALE)); ladder(m, sd * 6.5, 113.6, 5.8, 10.5, AFT); fence(m, one(sd, [(109.4, 6.2), (109.4, 9.4)], 10.62))
    # ---- 煙囪：箍、蒸汽管、爬梯、汽笛、頂上的格柵、拉索 ----
    m.use('funnel'); i = len(m.parts); n = 16; hoop = lambda k, y: [(1.75 * k * math.cos((j + .5) / n * math.tau), y - 3.1 * k * math.sin((j + .5) / n * math.tau) * .02, Z(81.) + 3.1 * k * math.sin((j + .5) / n * math.tau)) for j in range(n)]
    for y in (16.4, 19.6): solid(m, hoop(1., y) + hoop(1.035, y + .02) + hoop(1.035, y + .16) + hoop(1., y + .18), [[a * n + j, a * n + (j + 1) % n, a * n + n + (j + 1) % n, a * n + n + j] for a in range(3) for j in range(n)] + [list(range(n)), list(range(3 * n, 4 * n))], mul(HAZE, .84), PAINT, range(3 * n))
    stick(m, i); block(m, (2.4, .12, 4.4), (0, 24.05, Z(80.7)), STEEL, GRILLE); i = len(m.parts)
    for sd in SIDES: pipe(m, [(sd * .5, 14., Z(84.3)), (sd * .5, 24.4, Z(84.3)), (sd * .5, 25., Z(84.7))], .16, DIM, 6); irons(m, sd * 1.95, 14.6, 22.4, Z(81.), sd * OUT, STEEL, .5, 9); [wire(m, (sd * 1.7, 21.8, Z(s)), (sd * 6., 19.7 if s > 82 else 16.6, Z(s + (5. if s > 82 else -4.6))), .045, SPAR) for s in (79.6, 82.6)]
    group(m, i); i = len(m.parts); block(m, (1.3, .12, .9), (0, 18.7, Z(77.6)), DIM); [post(m, sd * .3, Z(77.4), 18.7, 19.5, .13, BRONZE, .16, n=6) for sd in SIDES]; group(m, i)
    # ---- 主桅 ----
    m.go('rig', 'masta'); i = len(m.parts); irons(m, 0, 6.4, 21., Z(113.5), AFT, STEEL, .5, 15); [block(m, (.55, .8, .8), (sd * 1.1, 8., Z(113.2)), DARK, STL) for sd in SIDES]; block(m, (2.6, .5, .9), (0, 7.5, Z(113.)), DIM); [pipe(m, [(0, y, Z(112.8)), (0, y + .3, Z(112.8))], [.76, .76], DIM, 8) for y in (12., 17.4)]; [bar(m, (sd * 1.1, 21.2, Z(112.8)), (0, 19.2, Z(112.8)), .1, DIM, kind=PAINT, n=4) for sd in SIDES]; [post(m, x, Z(112.8), 27.7, 28.1, .12, STEEL, n=5) for x in (-2.4, 2.4)]; group(m, i)
    for sd in SIDES: [wire(m, (sd * .5, 22., Z(112.8)), (sd * 9.4, D(s) + .1, Z(s)), .06, SPAR) for s in (115.2, 119.8)]; [wire(m, (sd * x, 27.5, Z(112.8)), (sd * (x + 1.4), 10.7, Z(110.4)), .045, SPAR) for x in (2.4,)]
    for x in (-.9, .9): wire(m, (x, 29.5, Z(77.3)), (x * .5, 27.6, Z(112.8)), .05, SPAR); wire(m, (x, 23.3, Z(51.8)), (x * 1.6, 29.5, Z(77.3)), .05, SPAR)          # 三根桅之間的無線電天線
    # ---- 艏艉的砲座：甲板室、圍牆底下的支架、待發彈藥櫃、上下的梯子 ----
    m.use('gunf'); panels(m, 3.8, 13., 20.2, 10.2, 11.4, HAZE, 1.8); panels(m, 3.8, 18.2, 20.2, 7.6, 10., HAZE, 1.); ladder(m, 3., 20.4, 7.6, 11.8, AFT); i = len(m.parts); [gusset(m, sd * 3.8, 11.42, Z(s), .5, .9, sd, HAZE) for sd in SIDES for s in (14.4, 17.2)]; group(m, i)
    m.use('tubf'); i = len(m.parts)
    for k in range(6): a = (k - 2.5) * .62 + math.pi; block(m, (1., .8, .42), (3.35 * math.sin(a) * 1.08, 12.4, Z(16.2) + 3.15 * math.cos(a)), PALE, rot=(0, a, 0))
    group(m, i); boxes(m, [(2.4, 19.7, 11.9, .8, .6, .7, DIM)]); m.use('guna'); panels(m, 5.3, 130.2, 138.2, 6.2, 9.1, HAZE, 2.); louvres(m, 5.3, [(134.3, 7.6, .8, .9)]); lockers(m, 5.3, [(136.6, 6.9, .4, 1.1, .9, DIM)]); on_end(m, 130., [(x, 7.8, .5, .5) for x in (-3.8, -1.6, 1.6)] + [(3.4, 7.2, 1.1, 2., PALE), (3.4, 7.1, .8, 1.6, mul(PALE, .7), .16)]); on_end(m, 138.4, [(3.6, 7.3, 1.1, 2., PALE), (-3.6, 7.3, 1.1, 2., PALE), (3.6, 7.2, .8, 1.6, SMOKE, .16), (-3.6, 7.2, .8, 1.6, SMOKE, .16)], AFT)
    for sd in SIDES: fence(m, one(sd, [(130.2, 1.), (130.2, 5.1), (138.2, 5.1), (138.2, 3.2)], 9.22)); ladder(m, sd * 4.9, 130., 6.2, 9.2, 0.); boxes(m, [(sd * 4.3, 136.6, 9.2, .8, .9, 1.4, DIM), (sd * 4.3, 131.6, 9.2, .8, .9, 1.4, DIM)], (1,)); vent(m, sd * 3.6, 137.4, 9.2, .8, .3, DIM)
    ladder(m, 0, 130.05, 9.3, 11.2, 0.) ; m.use('tub1'); i = len(m.parts); [bar(m, (3.1 * math.cos(a), 10.7, Z(132.4) + 2.95 * math.sin(a)), (2.35 * math.cos(a), 9.4, Z(132.4) + 2.35 * math.sin(a)), .1, DIM, kind=PAINT, n=4) for a in (k / 8 * math.tau for k in range(8))]; group(m, i)
    m.use('hull'); i = len(m.parts)
    for sd in SIDES: slab(m, f(sd * 3.4, 6.9, 142.4 + .4), (1., .9, .5), (0, .4, 0), PALE)
    group(m, i)

# ---- 會動的、拆得下來的（每一種一個模型） ----
def bay_heavy(c, d, roof): return five38('bay_heavy', c, d)
def bay_heavy_g(c, d, roof): return five38_g('bay_heavy_g', c, d)
def bay_twin(c, d, roof): return bofors('bay_twin', 2, c, d)
def bay_twin_g(c, d, roof): return bofors_g('bay_twin_g', 2, c, d)
def bay_single(c, d, roof): return oerlikon20('bay_single', (0.,), c, d)
def bay_lcvp(c, d, roof): return lcvp_hull('bay_lcvp', LC, DIM)
def bay_lcvp_g(c, d, roof): return lcvp_ramp('bay_lcvp_g', LC, DIM)
def bay_lcm(c, d, roof): return lcm_hull('bay_lcm', LC, DIM)
def bay_lcm_g(c, d, roof): return lcm_ramp('bay_lcm_g', LC, DIM)
def bay_lcp(c, d, roof): return lcpl('bay_lcp', LC, DIM)

def bay_davit(c, d, roof):
    """三層吊艇架：前後兩座門形的架子（舷外、舷內各一根工字柱）、每層兩根托艇的縱樑、頂上往外彎的吊臂與吊索、絞車。+x 朝舷外"""
    m = Model('bay_davit')
    for z in (-5.95, 5.95):
        i = len(m.parts)
        for x in (1.75, -1.75): block(m, (.4, 9.3, .5), (x, 4.6, z), c); plates(m, [tile(At(x, 0, z, a), 0, 4.7, .24, 8.8, d, .215) for a in (OUT, -OUT)])          # 柱子的腹板凹在裡面，看起來是工字鋼
        for k in range(3): block(m, (3.8, .26, .4), (0, .2 + k * 2.75, z), c)
        pipe(m, [(-2.3, 9.2, z), (1.7, 9.35, z), (2.3, 9.15, z), (2.6, 8.7, z)], [.3, .28, .24, .18], c, 5); [bar(m, (-1.6, y0, z), (1.6, y1, z), .07, d, kind=PAINT, n=4) for y0, y1 in ((.4, 2.8), (3.1, 5.5), (5.9, 8.9))]; block(m, (.5, .5, .3), (1.6, 9.7, z), DARK, STL); block(m, (.5, .5, .3), (-1.7, 9.6, z), DARK, STL); group(m, i)
        i = len(m.parts); q = -1 if z > 0 else 1; [wire(m, (x, 9.4, z), (0, 8.35, z + q * 1.6), .05) for x in (-1.6, 1.6)]; block(m, (.3, .5, .3), (0, 8.4, z + q * 1.65), DARK, STL, taper=.7); wire(m, (-1.75, 9.6, z + q * .3), (-1.75, 1.2, z + q * .9), .05); group(m, i)
    i = len(m.parts)
    for k in range(3): [block(m, (.2, .24, 11.7), (x, .33 + k * 2.75, 0), d) for x in (-.85, .85)]
    for x in (-1.75, 1.75): block(m, (.3, .34, 11.9), (x, 9.15, 0), c)
    group(m, i); i = len(m.parts); tube(m, [P(-1.7, .75, z) for z in (-1., -.99, -.8, -.79, .79, .8, .99, 1.)], [q * K for q in (.1, .55, .55, .34, .34, .55, .55, .1)], DARK, n=8, kind=STL); block(m, (.8, .9, .8), (-1.7, .5, 1.5), d); block(m, (.9, .14, 2.8), (-1.7, .1, .2), STEEL); group(m, i)          # 絞車
    return m

def boom(name, i, c, d):
    """一根吊桿：根部的鵝頸、三段粗細的桿身、桿頭的滑車組、綁到桅頂的頂索、垂下來的吊索與吊鉤"""
    a, b, t = BOOMS[i]; m = Model(name); r, h = math.hypot(b[0] - a[0], b[2] - a[2]), b[1] - a[1]; top = V((0, t[1] - a[1], -.35)); p, q = V((0, 0, .1)), V((0, h, r)); at = lambda k: tuple(p.lerp(q, k)); L = (q - p).length
    pipe(m, [at(0), at(.06), at(.5), at(.97), at(1.)], [.14, .24, .34, .2, .2], c, 7); s = len(m.parts); block(m, (.5, .7, .5), (0, -.1, -.05), DARK, STL); [pipe(m, [at(k - .006), at(k + .006)], [.4 - .1 * abs(k - .5)] * 2, d, 7) for k in (.12, .93)]; group(m, s)
    s = len(m.parts); block(m, (.36, .6, .5), (0, h - .35, r), DARK, STL); block(m, (.3, .5, .4), (0, h + .3, r - .15), DARK, STL); [wire(m, (x, h + .4, r - .1), tuple(top + V((x, 0, 0))), .05) for x in (-.14, .14)]; block(m, (.5, .4, .4), tuple(top), DARK, STL); [wire(m, (x, h - .5, r), (x, h - 6.6, r), .045) for x in (-.12, .12)]; block(m, (.4, .75, .3), (0, h - 6.9, r), DARK, STL); pipe(m, [(0, h - 7.2, r), (0, h - 7.6, r), (0, h - 7.8, r + .16), (0, h - 7.6, r + .3)], .07, STEEL, 4, STL); wire(m, (.22, .3, .3), tuple(p.lerp(q, .97) + V((.22, .1, 0))), .04); group(m, s); return m
def bay_boom(c, d, roof): return boom('bay_boom', 0, c, d)
def bay_boom1(c, d, roof): return boom('bay_boom1', 1, c, d)
def bay_boom2(c, d, roof): return boom('bay_boom2', 2, c, d)
def bay_boom3(c, d, roof): return boom('bay_boom3', 3, c, d)

def bay_cover(c, d, roof):
    """艙蓋：帆布蓋著的艙板，邊緣垂下來用木楔壓住，上面三道壓條。長寬是 1，擺的時候照艙口放大"""
    m = Model('bay_cover'); col = rgb(0x55564e); w = .53
    sweep(m, [[(-w, -.28, z), (w, -.28, z), (w, .12, z), (.25, .24, z), (0, .27, z), (-.25, .24, z), (-w, .12, z)] for z in (-w * .97, w * .97)], col, CLOTH); i = len(m.parts); [block(m, (.012, .12, 1.), (sd * (w + .004), -.12, 0), STEEL) for sd in SIDES]; [block(m, (1.06, .12, .012), (0, -.12, sd * (w * .97 + .004)), STEEL) for sd in SIDES]; group(m, i)
    i = len(m.parts); [plates(m, [([(x0, y0, z - .008), (x1, y1, z - .008), (x1, y1, z + .008), (x0, y0, z + .008)], (0, 1, 0), mul(col, .72)) for x0, y0, x1, y1 in ((-w, .15, -.25, .27), (-.25, .27, 0, .3), (0, .3, .25, .27), (.25, .27, w, .15)) for z in (-.3, -.1, .1, .3)])]; group(m, i, 0); return m

def bay_search(c, d, roof):
    """前桅頂的對空搜索雷達：床墊形的格網天線、後面的撐架"""
    m = Model('bay_search'); post(m, 0, 0, 0, .5, .24, d, .2, n=8); i = len(m.parts); bar(m, (0, .4, 0), (0, 2.1, 0), .12, d, n=5, kind=PAINT); block(m, (3.4, 2., .06), (0, 1.35, .42), STEEL, GRILLE); [block(m, (3.6, .1, .14), (0, y, .42), c) for y in (.32, 1., 1.7, 2.38)]; [block(m, (.1, 2.1, .14), (x, 1.35, .42), c) for x in (-1.75, -.6, .6, 1.75)]; [bar(m, (0, y, 0), (x, y, .4), .05, STEEL, n=3) for y in (.8, 1.9) for x in (-1., 1.)]
    for y in (.66, 1.35, 2.04): block(m, (3., .05, .05), (0, y, .66), STEEL); [block(m, (.04, .04, .2), (x, y, .56), STEEL) for x in (-1.2, 0., 1.2)]
    group(m, i); return m

def bay_control(c, d, roof):
    """艦橋頂上的射控指揮儀：方頭的小室、左右伸出的測距儀、前面的觀測窗"""
    m = Model('bay_control'); post(m, 0, 0, 0, .3, 1.45, STEEL, n=14); prof = [(1.1, .28), (1.1, 1.1), (.8, 1.75), (-1., 1.75), (-1.1, 1.5), (-1.1, .28)]; sweep(m, [[(x * (1. if y < 1.4 else .92), y, z) for z, y in prof] for x in (-1.4, 1.4)], c); i = len(m.parts); tube(m, [P(u, 1.1, .1) for u in (-2.7, -2.3, -2.26, -1.4, 1.4, 2.26, 2.3, 2.7)], [q * K for q in (.32, .32, .24, .27, .27, .24, .32, .32)], d, n=8, kind=PAINT)
    [block(m, (.3, .26, .1), (sd * 2.5, 1.1, .38), DARK, PLAIN) for sd in SIDES]; [block(m, (.5, .34, .1), (x, 1.42, .97), DARK, PLAIN, rot=(-.42, 0, 0)) for x in (-.8, 0, .8)]; block(m, (.7, 1.1, .1), (0, .9, -1.12), DARK, PLAIN); block(m, (.8, .16, .7), (.5, 1.8, -.4), d); rail(m, [(-1.2, 1.7, .5), (-1.2, 1.72, -.9), (1.2, 1.72, -.9), (1.2, 1.7, .5)], STEEL, .6, 2., None, 1); group(m, i); return m

ALT = lambda a: {str(i): dict(yaw='bay_boom%d' % i) for i in a}
# 零件表（每一欄的意思見 ships.py 的 FLEET）；數字是實船公尺
ENTRY = dict(build=bayfield, pre='bay_', guns=sys.modules[__name__], tints=(PALE, DIM, DECKC), hull=dict(length=150.1, beam=21.2, draft=8.1), models=[], roofs=[], seats=(BAY, [], (), []), kinds=dict(
    heavy=dict(yaw='bay_heavy', pitch='bay_heavy_g', axis=FIVE, muz=[(0, 0)], reach=4.3, scar=(1.6, .02)), twin=dict(yaw='bay_twin', pitch='bay_twin_g', muz=[(-.24, 0), (.24, 0)], scar=(1.3, .02), **BOFORS), single=dict(pitch='bay_single', axis=(0, 0, .28), muz=[(0, .03)], reach=1.75),
    davit=dict(yaw='bay_davit'), lcvp=dict(yaw='bay_lcvp', pitch='bay_lcvp_g', axis=(0, .56, 5.02), muz=[], reach=0.), lcm=dict(yaw='bay_lcm', pitch='bay_lcm_g', axis=(0, .82, 6.87), muz=[], reach=0.), lcp=dict(yaw='bay_lcp'),
    boom=dict(yaw='bay_boom', alt=ALT((1, 2, 3))), cover=dict(yaw='bay_cover'), search=dict(yaw='bay_search', scar=(.4, .02)), control=dict(yaw='bay_control', scar=(1.3, .02))))
