# 內華達號（BB-36），1944 年 6 月 6 日諾曼第、猶他灘外的樣子：船身、主砲塔、砲管、五吋砲塔。會動的小東西在 ships_nevada_guns.py，由 ships.py 一起匯出（用法見那支的檔頭）。
# 尺寸全部照實船寫（公尺），s＝離艦艏幾公尺，h＝離水線幾公尺。
#   位置與高度：量自美國海軍造船局 1944 年 10 月 2 日的迷彩圖（Measure 31a-6B，NHHC 80-G-173630／173631，有比例的左舷、右舷、俯視、前後視圖；全長 583 呎＝177.7 公尺，一像素約 0.17 公尺）。
#     https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/sh-co-mk/camouflg/usn-wwii/31a-6b.htm
#   外觀：1944 年 5 月 14 日貝爾法斯特灣、6 月 6 日猶他灘外、9 月 17 日大西洋岸三張照片（NHHC 80-G-367897、80-G-231961、80-G-282709）。
#     https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/sh-usn/usnsh-n/bb36.htm
#   全長 177.7、加了防雷突出部之後最寬 32.9 公尺（107 呎 11 吋）、滿載吃水 9.0 公尺（29 呎 6 吋）、兩軸兩槳；裝甲：舷側 13.5 吋、砲塔座 13 吋、三聯裝砲塔正面 18 吋、雙聯裝 16 吋。
#     https://en.wikipedia.org/wiki/Nevada-class_battleship
#   砲：14 吋 L/45 十門（艏艉各一座三聯裝、一座雙聯裝，雙聯裝在上面）；5 吋 L/38 雙聯裝八座；40 公厘四聯裝八座；20 公厘單管 40 門。1942 年在普吉灣整個上層建築重做，拆掉司令塔與舊的三腳主檣。
#     https://en.wikipedia.org/wiki/USS_Nevada_(BB-36)　https://www.navweaps.com/Weapons/WNUS_14-45_mk10.php　https://www.navweaps.com/Weapons/WNUS_5-38_mk12.php
#     機砲數兩個來源不一樣：單艦條目寫 40 公厘 32 門、20 公厘 40 門，艦級條目寫 36 門與 38 門。40 公厘照迷彩圖數得到八座四聯裝（32 門），所以整組用單艦條目的。
#   塗裝：Measure 22。主甲板最低點以下是一條水平線的海軍藍，以上是霧灰，水平面（含柚木甲板）全漆成甲板藍；大色塊的 31a-6B 是 10 月才漆的，不能用。顏色照本作的畫風壓低彩度。
#   照圖或照片估的：防雷突出部在水線以下的形狀、艦艏艉的斷面、舵與螺旋槳的大小（資料只查到兩槳，單舵是照同時期美國戰艦）、20 公厘砲每一門的位置（只知道總數，照片看得到前甲板兩側那一排）、
#     上層建築每一層的門窗櫃子、砲塔頂的浮網籃。1944 年船殼的舷窗多半已經焊死，這裡照著戰前照片的排法留著，讓近看有東西。彈射器上的 OS2U 是照編制擺的：諾曼第那幾天，她的飛行員改飛岸上的噴火式。
from ships_kit import *
from ships_nevada_guns import bar

NAVY, HAZE, HD, HL, DECKC = rgb(0x44505d), rgb(0x99a3a8), rgb(0x828d95), rgb(0xabb3b5), rgb(0x515d68)          # 海軍藍、霧灰、暗一階與亮一階的霧灰、甲板藍
PLANK = [rgb(c) for c in (0x53606b, 0x4c5863, 0x5a6771)]                                                    # 漆成甲板藍的柚木甲板
MAIN = 5.2                                                                                                    # 主甲板的高度：海軍藍就漆到這條線

class Blistered(Hull):
    """兩側有防雷突出部的艦體。斷面由下往上：船底、突出部（到 h＝2.8，頂上是一條窄平台）、原本的舷側到主甲板、艏部砲廓拆掉之後留下的兩個缺口、艏樓甲板。
    t＝在主甲板高度量的 s；艏柱、艉端隨高度前後移，中段不動"""
    LEDGE, SHELF = 2.8, 5.75
    def __init__(self, end, outer, blister, bulge, **k):
        self.stops = k['us']; self.end = end; super().__init__(**{**k, 'us': [t / k['L'] for t in k['us']]}); self.outer, self.blister, self.bulge = table(outer), table(blister), table(bulge); self.span = blister[0][0], blister[-1][0]
    def along(self, t, h):
        if t < 30.: a = self.stem(h); return a + t * (30. - a) / 30.
        return 128. + (t - 128.) * (self.stern(h) - 128.) / (self.end - 128.) if t > 128. else t
    def back(self, s, h):
        if s < 30.: a = self.stem(h); return max(0., (s - a) * 30. / (30. - a))
        return min(self.end, 128. + (s - 128.) * (self.end - 128.) / (self.stern(h) - 128.)) if s > 128. else s
    def half(self, t, h, above=False):
        """半寬；above＝剛好在平台那個高度時取上面那一層"""
        top = self.high(t); w = self.water(t); u = t / self.L; fat = self.span[0] <= t <= self.span[1]
        if h < 0: x = w * (1 - (1 - self.flat(u)) * min(1., -h / self.draft) ** self.bilge(u))
        elif h > self.SHELF or (above and h == self.SHELF): a = min(self.outer(t), self.deck(t)); return a + (self.deck(t) - a) * (h - self.SHELF) / max(.1, top - self.SHELF)
        else: lim = min(self.SHELF, top); x = w + ((self.deck(t) if top < self.SHELF else self.outer(t)) - w) * min(1., h / lim) ** 1.35
        if fat and (h < self.LEDGE or (h == self.LEDGE and not above)):
            q = self.bulge(t) * (1. if h <= -3. else max(0., (self.LEDGE - h) / (self.LEDGE + 3.)) ** .7) * (1. if h > -6. else max(0., 1 + (h + 6.) / 3.)); x = max(x, self.blister(t) * (1. if h > -6. else 1 - .3 * min(1., (-6. - h) / 3.) ** 1.6) + q)
        return x
    def side(self, s, h): return self.half(self.back(s, h), h)
    def at(self, u, h): t = u * self.L; return self.half(t, h), h, self.z(self.along(t, h))
    def build(self, m):
        low = [(-self.draft, 0, RED), (-8.1, 0, RED), (-6., 0, RED), (-3., 0, RED)] if FINE else [(-3., 0, RED)]
        rows = low + [(-.9, 0, BOOT), (.8, 0, NAVY), (self.LEDGE, 0, DECKC), (self.LEDGE + .02, 1, NAVY), (MAIN, 0, HAZE), (self.SHELF, 0, HAZE), (self.SHELF, 1, HAZE), (99., 1, None)]; n = len(rows); vs = []; fs = []; cs = []; soft = []
        for t in self.stops:
            top = self.high(t)
            for h, up, _ in rows: h = min(h, top); x = self.deck(t) if h == top else self.half(t, h, bool(up)); z = self.z(self.along(t, h)); vs += [(x, h, z), (-x, h, z)]
        i = lambda a, b, sd: (a * n + b) * 2 + sd; k = len(self.stops)
        for a in range(k - 1):
            step = self.stops[a + 1] - self.stops[a] < .25; cut = step and self.high(self.stops[a]) != self.high(self.stops[a + 1]); gap = 23. < self.stops[a] < 40.            # 突出部的頭尾、艏樓甲板的斷面：直角
            hard = lambda b: cut or (step and rows[b][0] <= self.LEDGE) or (gap and rows[b][0] >= self.SHELF)                                       # 直角與砲廓缺口不平滑，其他的舷側連成一片
            for sd in (0, 1):
                for b in range(n - 1):
                    if not hard(b): soft.append(len(fs))
                    fs.append([i(a, b, sd), i(a + 1, b, sd), i(a + 1, b + 1, sd), i(a, b + 1, sd)]); cs.append(NAVY if step and rows[b][2] == DECKC else rows[b][2])
            fs.append([i(a, n - 1, 0), i(a + 1, n - 1, 0), i(a + 1, n - 1, 1), i(a, n - 1, 1)]); cs.append(HAZE if cut else DECKC); fs.append([i(a, 0, 0), i(a + 1, 0, 0), i(a + 1, 0, 1), i(a, 0, 1)]); cs.append(RED)
        for a in (0, k - 1):
            for b in range(n - 1): fs.append([i(a, b, 0), i(a, b, 1), i(a, b + 1, 1), i(a, b + 1, 0)]); cs.append(rows[b][2])
        solid(m, vs, fs, cs, PAINT, soft)

NEV = Blistered(L=177.7, end=175.4, draft=9.,
    deck=[(0, .15), (1.2, 1.3), (2.7, 2.35), (5, 4.05), (6.9, 4.95), (10, 6.), (15.2, 7.1), (23.5, 7.55), (26.2, 7.75), (28.5, 9.42), (37, 9.85), (40.6, 12.3), (44, 12.6), (50, 13.), (55, 13.3), (60, 13.5), (65, 13.7), (70, 13.9), (75, 14.), (97, 14.05), (112, 14.05), (115, 14.), (120, 13.85), (125, 13.7), (130, 13.5), (135, 13.2), (140, 12.7), (145, 11.95), (150, 11.05), (155, 10.05), (157.2, 9.6), (160, 8.9), (165, 7.2), (170, 4.9), (172.5, 3.5), (174.2, 2.1), (175.1, 1.), (175.4, .3)],
    outer=[(0, .1), (1.2, .85), (2.7, 1.7), (5, 3.1), (6.9, 4.), (10, 5.1), (15.2, 6.4), (19.4, 7.), (23.5, 7.5), (28.5, 9.4), (31, 9.75), (35, 10.9), (39, 11.85), (40.6, 12.3), (44, 12.6), (50, 13.), (55, 13.3), (60, 13.5), (65, 13.7), (70, 13.9), (75, 14.), (112, 14.05)],
    water=[(0, .1), (2, .55), (5, 1.35), (10, 2.75), (15, 4.1), (19.4, 5.25), (25, 6.7), (30, 8.), (35, 9.2), (40, 10.3), (46, 11.5), (55, 12.9), (65, 13.6), (75, 13.95), (112, 14.05), (125, 13.6), (135, 13.), (145, 11.6), (150, 10.6), (157, 8.9), (162, 7.4), (166.5, 5.9), (170, 4.4), (172.5, 3.2), (174.2, 2.), (175.1, 1.), (175.4, .35)],
    blister=[(19.4, 6.), (25, 8.1), (30, 9.6), (35, 10.9), (40, 11.95), (45, 12.85), (50, 13.6), (55, 14.05), (60, 14.4), (65, 14.7), (70, 14.95), (75, 15.25), (97, 15.25), (110, 15.2), (120, 14.95), (130, 14.4), (140, 13.5), (145, 12.75), (150, 11.9), (155, 10.6), (157.2, 9.95)],
    bulge=[(19.4, .2), (35, .8), (55, 1.2), (115, 1.2), (135, .9), (157.2, .1)],
    high=[(0, 8.25), (12, 7.95), (25, 7.7), (45, 7.55), (103.3, 7.45), (103.4, MAIN), (175.4, MAIN)],
    stem=[(-9., 5.5), (-8.1, 2.4), (-6., .7), (-3., .15), (0., 0.), (2.8, .35), (4.4, .5), (6.2, .35), (8.25, 0.)], stern=[(-9., 148.), (-8.1, 154.), (-6., 160.5), (-3., 166.), (-.9, 173.), (0., 177.7), (2.8, 177.4), (2.82, 176.), (MAIN, 175.4), (8., 175.4)],
    us=[0, 1.2, 2.7, 5, 6.9, 10, 15.2, 19.3, 19.4, 23.5, 26.2, 28.5, 32, 37, 40.6, 46, 55, 65, 75, 86, 97, 103.3, 103.4, 112, 120, 128, 136, 143, 150, 157.2, 157.3, 162, 166.5, 170, 172.5, 174.2, 175.1, 175.4])
N_TUR = [(39.8, 8.75), (53.5, 12.1), (123., 10.1), (136.8, 6.6)]                                             # 四座主砲塔：離艦艏幾公尺、座圈頂高。第一、四座三聯裝，中間兩座雙聯裝、墊高
N_SIDE = [(67.9, 12., 7.75), (77.4, 11.9, 10.45), (90.6, 11.9, 10.45), (100.2, 12., 7.75)]                  # 五吋砲塔：離艦艏、離中線、座圈頂高（中間兩座高一層）

def tub(m, plan, y0, y1, floor, col, wall=.16, deck=DECKC):
    """圍牆圈起來的平台（機砲座、露天艦橋）：外牆、牆頂、內牆、比牆頂低的地板。plan 是凸的平面圖 [(x, z)…]"""
    n = len(plan); turn = 1. if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(plan, plan[1:] + plan[:1])) > 0 else -1.; inner = []
    for i in range(n):
        a, p, b = (V((*plan[j % n], 0)) for j in (i - 1, i, i + 1)); e, f = (p - a).normalized(), (b - p).normalized(); na, nb = V((-e.y, e.x, 0)) * turn, V((-f.y, f.x, 0)) * turn; q = p + (na + nb) * wall / max(.3, 1 + na.dot(nb)); inner.append((q.x, q.y))
    vs = [(x, y0, z) for x, z in plan] + [(x, y1, z) for x, z in plan] + [(x, y1, z) for x, z in inner] + [(x, floor, z) for x, z in inner]
    solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(3) for i in range(n)] + [list(range(n)), [3 * n + i for i in range(n)]], [col] * (3 * n + 1) + [deck])

def bofors(m, x, y, z, yaw, r=2.9, tall=1.35, n=14, drop=.3):
    """40 公厘四聯裝機砲與外面一圈圍牆。y＝地板高度"""
    tub(m, oval(x, z, r, r, n if FINE else 10), y - drop, y + tall, y, HD if y < 8 else HAZE)
    if FINE:
        a = len(m.parts); post(m, x, z, y - .1, y + .22, 1.55, HD, 1.5, DARK, 12)
        for i in range(5): q = yaw + math.pi + (i - 2) * .55; block(m, (.9, .62, .34), (x + (r - .42) * math.sin(q), y + .5, z + (r - .42) * math.cos(q)), HD, rot=(0, q, 0))                                # 圍牆內側的彈夾架
        group(m, a); return m.mount('quad', x, y + .22, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); post(m, x, z, y - .1, y + .5, 1.3, HD, n=8); slab(m, f, (2.4, 1., 1.5), (0, 1.1, -.2), HD, taper=.8)
    for u in (-.88, -.64, .64, .88): rod_steps(m, f, u, 1.45, .3, [(0, .14), (2.9, .09)], STEEL, .4, 4)
    group(m, a)

def oerlikon(m, x, y, z, yaw, lift=.5):
    """20 公厘單管機砲：錐座、砲管、小砲盾"""
    if FINE: post(m, x, z, y - .1, y + 1.05, .34, HD, .15, DARK, 5); return m.mount('single', x, y + 1.3, z, yaw)
    a = len(m.parts); f = At(x, y, z, yaw); slab(m, f, (.5, 1.3, .5), (0, .55, 0), HD, taper=.5); rod_steps(m, f, 0, 1.25, -.4, [(0, .16), (2.7, .08)], STEEL, lift, 3); slab(m, f, (1.3, .9, .1), (0, 1.35, .3), HAZE); group(m, a)

def sight(m, x, y, z, yaw, h0, r=1.1):
    """機砲指揮儀 Mk 51：柱子頂上一個小圍牆，裡面一具照準架"""
    post(m, x, z, h0, y - .1, .55, HD, .7, n=8); tub(m, oval(x, z, r, r, 9 if FINE else 7), y - .2, y + 1.05, y, HAZE); a = len(m.parts); f = At(x, y, z, yaw); post(m, x, z, y - .1, y + 1., .2, HD, .14, n=5); slab(m, f, (.7, .4, .5), (0, 1.15, 0), DARK, STL); slab(m, f, (.95, .12, .12), (0, 1.25, .3), STEEL); group(m, a)

def mk37(m, x, y0, y1, z, yaw, r=1.4):
    """高平兩用指揮儀 Mk 37：圓座、方頭、左右伸出的測距儀，頂上是 Mk 4 雷達的弧形天線"""
    post(m, x, z, y0, y1, r, HAZE, r, DARK, 14 if FINE else 10)
    if FINE: return m.mount('dual', x, y1, z, yaw)
    a = len(m.parts); f = At(x, y1, z, yaw); sweep(m, [[f(u, v, w) for w, v in ((1.5, 0.), (1.5, 1.2), (.7, 2.2), (-1.5, 2.2), (-1.5, 0.))] for u in (-1.55, 1.55)], HAZE); tube(m, [P(*f(u, 1.3, -.2)) for u in (-2.3, 2.3)], [.34 * K] * 2, HD, n=6, kind=PAINT); slab(m, f, (2.2, 1.5, .3), (0, 3.1, .5), STEEL, GRILLE); slab(m, f, (.5, .8, .5), (0, 2.4, .2), HD); group(m, a)

def nevada():
    m = Ship('ship_nevada'); S = NEV; Z = S.z; D = S.high; both = lambda rows: [(x, Z(s)) for s, x in rows] + [(-x, Z(s)) for s, x in rows[::-1]]; pair = (-1, 1); AFT, OUT = math.pi, math.pi / 2; one = lambda sd, rows: [(sd * x, Z(s)) for s, x in rows]
    S.build(m); n = 22 if FINE else 16; S.planks(m, 2.6, 103.1, strips=n, tones=PLANK); S.planks(m, 103.7, 174., strips=n, tones=PLANK)
    a = len(m.parts)                                                                                 # 艏樓甲板斷面兩側的弧形護板
    for sd in pair: sweep(m, [[(sd * x, y, Z(s)) for s, y in ((102.9, 7.44), (103.7, 7.1), (104.2, 6.2), (105., 5.6), (106.4, 5.22), (106.4, 5.), (102.9, 5.))] for x in (13.86, 14.02)], HAZE)
    group(m, a, 0); S.ports(m, [8.6 + i * 4.3 for i in range(4)] + [30.4, 34.2] + [43.4 + i * 4.25 for i in range(14)], 1.15); S.ports(m, [12.6 + i * 4.6 for i in range(20)], 3.6)
    studs(m, [(sd * S.side(s, 4.1), 4.1, Z(s), sd) for s in [106. + i * 4.4 for i in range(14)] for sd in pair]); S.streaks(m, [(6.4, 5.6, 3.6, 1.)] + [(s, h, L, w) for s, h, L, w in ((22, 5.4, 2., .5), (48, 7., 3.4, .6), (71, 7., 3., .5), (92, 7., 3.6, .6), (112, 4.8, 1.8, .5), (133, 4.8, 1.8, .6), (153, 4.8, 1.8, .5), (164, 4.8, 2.4, .5))])
    S.ground_tackle(m, 6.4, 16.4, 2.3, 2.1, HD); post(m, 0, Z(19.8), 7.6, 9., .85, HD, .7, None, 9); post(m, 0, Z(19.8), 8.9, 9.4, 1.05, HD, .85, DARK, 9)
    tub(m, both([(3.2, .7), (4.2, 1.5), (12., 1.5), (13., .8)]), D(8) - .1, D(8) + 1.15, D(8) + .24, HAZE); [oerlikon(m, 0, D(s) + .24, Z(s), 0) for s in (5.6, 10.2)]                # 艦艏中線上的機砲圍牆
    S.breakwater(m, [(0, 24.6), (3.4, 25.4), (7., 27.6)], .95, HD, 2)
    for i, (s, h) in enumerate(N_TUR):
        r = 5.05 if i in (0, 3) else 4.6; y = D(s); c = HAZE if i else HD
        if FINE: well(m, 0, Z(s), y - .5, h, r, c, 20, deep=max(.3, min(1.3, h - y - .42)))
        else: post(m, 0, Z(s), y - .5, h, r, c, roof=DECKC, n=18)
        post(m, 0, Z(s), y - .4, y + .27, r + .35, DECKC, n=18 if FINE else 14)
    # 艏樓甲板上的甲板室：前面圍著第二座砲塔的兩個側翼、中間一整塊、左右伸到舷邊的一段（上面是中間兩座五吋砲塔），後面縮窄
    w1 = len(m.parts); fore = [(59.7, 4.7), (60.3, 7.9), (61.6, 8.4), (63., 7.9), (73.8, 7.9)]; wide = [(73.8, 7.7), (73.8, 11.9), (74.8, 13.5), (94.2, 13.5), (95.1, 12.6), (95.1, 7.7)]; rear = [(95.1, 7.9), (103.2, 7.9)]; tail = [(103.2, 4.7), (112.6, 4.7)]
    for rows, y0, y1, c in ((fore, 7.2, 10.2, HAZE), (wide, 7.1, 10.2, HAZE), (rear, 7.2, 10.2, HAZE), (tail, 4.9, 10.2, HAZE)): prism(m, both(rows), y0, y1, c, DECKC)
    w0 = table([(59.7, 4.7), (60.3, 7.9), (61.6, 8.4), (63., 7.9), (73.8, 7.9), (73.81, 11.9), (74.8, 13.5), (94.2, 13.5), (95.1, 12.6), (95.11, 7.9), (103.15, 7.9), (103.16, 4.7), (112.6, 4.7)]); w3 = len(m.parts)
    up = [(60.5, 3.6), (61.5, 6.1), (62.8, 6.9), (92.4, 6.9), (93.6, 4.5)]; prism(m, both(up), 10., 12.3, HAZE, DECKC); prism(m, both([(93.4, 4.4), (111.4, 4.4)]), 10., 12.8, HAZE, DECKC); w2 = table(up + [(111.4, 4.4)])
    for sd in pair:
        tub(m, one(sd, [(56.4, 4.3), (53.7, 5.7), (53.7, 7.6), (57.2, 10.), (58.5, 10.), (59.9, 8.), (59.9, 4.6)]), 7.2, 11., 10., HAZE); [oerlikon(m, sd * x, 10., Z(s), sd * .5) for s, x in ((55.1, 7.), (57.8, 8.7))]
        tub(m, one(sd, [(82., 13.2), (82.4, 15.1), (86.9, 15.1), (87.3, 13.2)]), 9.7, 11.2, 10.24, HAZE); oerlikon(m, sd * 14.3, 10.24, Z(84.65), sd * OUT); [gusset(m, sd * 13.6, 9.8, Z(s), 1.4, 2., sd, HD) for s in (83., 86.3)]
        for i, (s, x, h) in enumerate(N_SIDE):
            if FINE: well(m, sd * x, Z(s), (7.2 if h < 9 else 10.), h, 2.35, HD, 10, .24, .16)
            else: post(m, sd * x, Z(s), (7.2 if h < 9 else 10.), h, 2.3, HD, n=12)
        post(m, sd * 5.95, Z(71.), 12.1, 15.7, 1.15, HD, 1.7, n=10); bofors(m, sd * 5.95, 15.9, Z(71.), sd * room(.6, OUT)); sight(m, sd * 6.05, 17.1, Z(room(74.9, 75.3)), 0, 12.1)
        post(m, sd * 10.6, Z(84.), 10., 12.8, 1.3, HD, 1.8, n=10); bofors(m, sd * 10.6, 13., Z(84.), sd * OUT)
        bofors(m, sd * 9.1, MAIN + .3, Z(121.9), sd * room(2.4, OUT), drop=.5); sight(m, sd * 8.9, 6.7, Z(117.7), AFT, 5.)
        # 煙囪兩旁高架的指揮儀
        post(m, sd * 6.05, Z(84.7), 12.1, 16.4, 1.05, HAZE, 1.25, n=10); prism(m, oval(sd * 6.05, Z(84.7), 2.05, 2.05, 10), 16.3, 16.55, HD, DECKC); mk37(m, sd * 6.05, 16.4, 18.6, Z(84.7), 0, 1.3)
        a = len(m.parts); [bar(m, (sd * (6.05 + dx * 1.7), 16.35, Z(84.7) + dz * 1.6), (sd * (6.05 + dx * (.75 if dx > 0 else 1.9)), 12.2, Z(84.7) + dz * 3.4), .16, HD, n=4) for dx in (-1, 1) for dz in (-1, 1)]; group(m, a)
        # 後段兩側的 20 公厘平台、砲塔後面的機砲
        post(m, sd * 7., Z(96.7), 10., 12.5, .8, HD, 1.2, n=8); tub(m, one(sd, [(94.4, 7.8), (96.6, 5.8), (98.7, 7.8), (98.4, 9.2), (97.2, 10.), (96.2, 10.)]), 12.3, 13.6, 12.55, HAZE); [oerlikon(m, sd * x, 12.55, Z(s), sd * OUT) for s, x in ((95.9, 8.), (97.6, 8.3))]
        [oerlikon(m, sd * 6.8, 10.2, Z(s), sd * OUT) for s in (99.6, 102.)]
        for s in (30.6, 34.6, 44.8, 48.6): oerlikon(m, sd * (S.deck(s) - 1.15), D(s) + .22, Z(s), sd * room(.7, .9))
        for s in (128.6, 132.6, 141.6, 145.4): oerlikon(m, sd * (S.deck(s) - 1.15), MAIN + .22, Z(s), sd * 2.2)
        tub(m, one(sd, [(147.2, 7.5), (148.8, 8.9), (150.6, 9.), (151.4, 7.8), (150.4, 5.7), (149.2, 5.7)]), 5., 6.6, MAIN + .26, HD); oerlikon(m, sd * 7.7, MAIN + .26, Z(149.8), sd * 2.4)
        tub(m, oval(sd * 3.5, Z(171.5), 1.6, 1.6, 10), 5., 6.4, MAIN + .26, HAZE); oerlikon(m, sd * 3.5, MAIN + .26, Z(171.5), sd * 2.7); post(m, sd * 3.7, Z(171.6), 3., 5.1, .3, HAZE, 1.45, n=8)      # 艉部懸出舷外的機砲座，底下是錐形托座
    # 艦橋：下面兩層寬、上面兩層是帶圍牆的艦橋甲板，頂上是前部指揮儀
    m.zone = 'bridge'; prism(m, both([(66.2, 3.3), (67., 4.3), (78.7, 4.3)]), 12.1, 15.45, HAZE, DECKC); b1 = m.zones.index('bridge'); bofors(m, 0, 15.6, Z(67.2), 0, 2.85)
    b2 = len(m.parts); prism(m, both([(70.2, 2.), (70.9, 2.9), (78.8, 2.9)]), 15.3, 19.4, HAZE, DECKC); prism(m, both([(70., 2.1), (70.7, 3.1), (79., 3.1)]), 16.85, 17.1, HD, DECKC)
    tub(m, both([(68.3, 2.9), (68.9, 4.1), (75., 4.1), (80., 3.)]), 19.3, 20.75, 19.55, HAZE); b3 = len(m.parts); prism(m, both([(70.3, 1.5), (71., 2.4), (79.4, 2.4)]), 19.4, 21.6, HAZE, DECKC)
    a = len(m.parts); prism(m, both([(70.24, 1.5), (70.95, 2.45), (76.2, 2.45), (76.2, 2.4)]), 20.75, 21.4, DARK, kind=PLAIN)                          # 操舵室的窗，隔著窗柱
    for sd in pair: [block(m, (.2, .74, .2), (sd * x, 21.07, Z(s)), HAZE) for s, x in ((70.3, .5), (70.3, 1.4), (70.7, 2.02), (71.2, 2.4), (72.4, 2.4), (73.6, 2.4), (74.8, 2.4))]
    group(m, a, b3); tub(m, both([(69.6, 2.4), (70.3, 3.9), (75.6, 3.9), (79.9, 2.7)]), 21.5, 23., 21.75, HAZE); prism(m, both([(75., 1.9), (79.4, 1.9)]), 21.6, 23.6, HAZE, DECKC); mk37(m, 0, 21.6, 23.9, Z(72.6), 0)
    for sd in pair: studs(m, [(sd * 4.3, h, Z(s), sd) for h in (13.8,) for s in (68.6, 70.2, 71.8, 73.4, 75., 76.6)] + [(sd * 2.9, 18.2, Z(s), sd) for s in (72.4, 74.2, 76., 77.6)], size=.34)
    # 前桅、主桅的上段與橫桁比圖上粗一點：照圖上的粗細，從遠處看會比一個像素還細，桿子不見、橫桁浮在半空（另外兩艘也是這樣放粗的）
    # 前桅：一根直柱、兩根往後斜的腿，頂上是主砲射控室；對空搜索雷達、射控雷達、桅頂的水面搜索雷達
    m.zone = 'fore'; bar(m, (0, 22., Z(77.6)), (0, 30., Z(77.6)), .62, HAZE, .55, kind=PAINT, n=10); f1 = m.zones.index('fore')
    for sd in pair:
        bar(m, (sd * 5., 12.2, Z(82.7)), (sd * 1.15, 30.1, Z(78.7)), .48, HAZE, .42, kind=PAINT, n=8)
        prism(m, one(sd, [(79., 1.4), (79., 3.3), (79.7, 4.), (81.4, 4.), (82.2, 3.3), (82.2, 2.35), (80.6, 1.9)]), 24.9, 25.15, HD, DECKC); lamp(m, At(sd * 3.05, 25.1, Z(80.9), sd * .7), .9, HD); bar(m, (sd * 3.6, 24.95, Z(80.6)), (sd * 2.95, 21.8, Z(80.6)), .13, HD, n=4)
        bar(m, (sd * 1.8, 31.3, Z(78.)), (sd * 9., 31.2, Z(78.)), .34, HD, .26, n=5); bar(m, (sd * 1.8, 33.3, Z(78.)), (sd * 6.6, 31.3, Z(78.)), .16, HD, n=4); block(m, (.3, .75, .3), (sd * 8.9, 31.5, Z(78.)), HD)
    post(m, 0, Z(78.05), 29.3, 30.1, 1.45, HD, 1.98, n=16); post(m, 0, Z(78.05), 30., 32.75, 1.98, HAZE, n=16); f2 = len(m.parts) - 1; post(m, 0, Z(78.05), 32.65, 33.7, 1.86, DARK, n=16, kind=PLAIN); a = len(m.parts)
    for i in range(8): q = i / 8 * math.tau; block(m, (.22, 1., .2), (1.9 * math.sin(q), 33.2, Z(78.05) + 1.9 * math.cos(q)), HAZE, rot=(0, q, 0))
    group(m, a, f2); post(m, 0, Z(78.05), 33.6, 34.1, 2.12, HAZE, 2.05, DECKC, 16); prism(m, both([(79.6, 1.5), (82.6, 1.25), (84.3, .55)]), 33.75, 34.05, HD, DECKC); prism(m, both([(79.45, .45), (80.35, .45)]), 34., 37.5, HD, HD, .8)
    for sd in pair: bar(m, (sd * .5, 33.8, Z(83.4)), (sd * .9, 30.6, Z(79.8)), .14, HD, n=4)
    bar(m, (0, 33.8, Z(83.7)), (0, 46.2, Z(83.9)), .36, HD, .26, n=6); block(m, (1.25, .4, .5), (0, 46.3, Z(83.9)), HD); a = len(m.parts); [bar(m, (-w, h, Z(83.8)), (w, h, Z(83.8)), .16, HD, n=4) for h, w in ((42.6, 1.6), (44.6, 1.))]; group(m, a)
    if FINE: post(m, 0, Z(77.35), 34., 35.1, .4, HD, .34, DARK, 8); m.mount('control', 0, 35.1, Z(77.35), 0); m.mount('search', 0, 37.5, Z(79.9), 0)
    else:
        a = len(m.parts); post(m, 0, Z(77.35), 34., 36.2, .3, HD, n=5); [block(m, (3.7, .5, .5), (0, h, Z(76.7)), STEEL, GRILLE) for h in (35.9, 36.6)]; group(m, a); a = len(m.parts); bar(m, (0, 37.2, Z(79.7)), (0, 42.6, Z(79.7)), .5, HD, n=5)
        [block(m, (5.4, .24, .3), (0, h, Z(79.4)), HD) for h in (38.4, 39.65, 40.9, 42.15, 43.4)]; [block(m, (.2, 5.1, .3), (x, 40.9, Z(79.4)), HD) for x in (-2.6, -1.3, 0., 1.3, 2.6)]; group(m, a)
    # 煙囪：下半是方角的外殼，上半往後斜，頂上是前緣翹起來的擋煙罩
    m.zone = 'funnel'; case = lambda k: both([(80.5 - k, 1.5), (81.4, 2.4 + k), (86.4, 2.4 + k), (87.3 + k, 1.5)]); prism(m, case(0), 12.1, 23.3, HAZE, DECKC); u1 = len(m.parts) - 1; prism(m, case(.35), 23.1, 23.4, HD, DECKC); n = 18; lean = lambda h: Z(84.75) - (h - 23.3) * .17
    rim = lambda q: 28. + 1.75 * max(0., math.sin(q)) ** 1.6; ring = lambda r, h: [(r * math.cos(i / n * math.tau), h(i / n * math.tau) if callable(h) else h, lean(h(i / n * math.tau) if callable(h) else h) + r * 1.08 * math.sin(i / n * math.tau)) for i in range(n)]
    rows = [ring(2.12, 23.2), ring(2.1, 26.9), ring(2.24, 27.1), ring(2.24, rim), ring(2.06, rim), ring(2., 26.6)]; vs = [p for g in rows for p in g]
    solid(m, vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(5) for i in range(n)] + [list(range(n)), [5 * n + i for i in range(n)]], [HAZE] * n + [DARK] * (n * 4) + [HAZE, DARK], PAINT, range(2 * n))
    a = len(m.parts); [block(m, (3.9 - abs(d) * .8, .2, .22), (0, 27.6, lean(27.6) + d), STEEL) for d in (-1.1, 0., 1.1)]; block(m, (.22, .2, 4.1), (0, 27.62, lean(27.6)), STEEL); group(m, a)
    for x, h in ((-.75, 28.6), (0., 29.2), (.75, 28.6)): bar(m, (x, 13., Z(87.7)), (x, 23.4, Z(87.7)), .2, HD, kind=PAINT, n=6); bar(m, (x, 23.3, Z(87.7)), (x, h, Z(88.6)), .19, HD, n=6)
    # 主桅：後段甲板室上的三腳桅、探照燈平台、第二個主砲射控室；後部指揮儀朝船尾
    m.zone = 'mast'; prism(m, both([(94., 2.2), (94.6, 3.), (102.8, 3.), (103.4, 2.4)]), 12.6, 14.75, HAZE, DECKC); t1 = m.zones.index('mast'); prism(m, both([(92.6, 3.6), (93.2, 4.9), (96.8, 4.9), (97.4, 3.2), (103.7, 3.2)]), 14.65, 14.9, HD, DECKC); prism(m, both([(93.5, 2.4), (94., 3.), (97.2, 3.)]), 14.8, 16.75, HAZE, DECKC)
    prism(m, both([(91.6, .9), (93., 1.3), (93.2, 4.6), (93.8, 5.), (95.8, 5.), (96.3, 4.4), (97.4, 3.1)]), 16.65, 16.9, HD, DECKC); lamp(m, At(0, 16.85, Z(92.5), 0), .85, HD); [lamp(m, At(sd * 3.9, 16.85, Z(94.7), sd * OUT), .85, HD) for sd in pair]
    bar(m, (0, 16.8, Z(96.4)), (0, 20.7, Z(95.8)), .5, HAZE, .46, kind=PAINT, n=9); [bar(m, (sd * 2.75, 12.7, Z(92.7)), (sd * .95, 20.7, Z(94.7)), .4, HAZE, .36, kind=PAINT, n=8) for sd in pair]
    post(m, 0, Z(95.3), 19.9, 20.6, 1.5, HD, 1.98, n=16); post(m, 0, Z(95.3), 20.5, 23.15, 1.98, HAZE, n=16); t2 = len(m.parts) - 1; post(m, 0, Z(95.3), 23.05, 24.1, 1.86, DARK, n=16, kind=PLAIN); a = len(m.parts)
    for i in range(8): q = i / 8 * math.tau; block(m, (.22, 1., .2), (1.9 * math.sin(q), 23.6, Z(95.3) + 1.9 * math.cos(q)), HAZE, rot=(0, q, 0))
    group(m, a, t2); post(m, 0, Z(95.3), 24., 24.5, 2.12, HAZE, 2.05, DECKC, 16); bar(m, (0, 24.3, Z(97.2)), (0, 37.4, Z(97.4)), .4, HD, .26, n=6); a = len(m.parts); [bar(m, (-w, h, Z(97.3)), (w, h, Z(97.3)), .16, HD, n=4) for h, w in ((33.4, 2.2), (35.6, 1.2))]; group(m, a)
    if FINE: post(m, 0, Z(94.75), 24.4, 25.4, .4, HD, .34, DARK, 8); m.mount('control', 0, 25.4, Z(94.75), 0)
    else: a = len(m.parts); post(m, 0, Z(95.1), 24.4, 26.5, .3, HD, n=5); [block(m, (3.7, .5, .5), (0, h, Z(94.5)), STEEL, GRILLE) for h in (26.2, 26.9)]; group(m, a)
    mk37(m, 0, 14.7, 16.9, Z(100.7), AFT)
    for sd in pair: lattice(m, (sd * 3.2, 15.2, Z(97.4)), (sd * 5.8, 18.4, Z(104.6)), .7, HD, 5, .11, kind=PAINT)          # 收起來的吊艇桿
    m.zone = 'hull'; sight(m, 0, 14.3, Z(104.7), AFT, 12.7); bofors(m, 0, 13., Z(108.4), AFT, 2.85); sight(m, 0, 14., Z(62.6), 0, 12.2)
    prism(m, both([(112.6, 3.4), (114.8, 3.4)]), 4.9, 10.2, HD, DECKC); tub(m, both([(112.4, 4.3), (113.8, 4.3), (115., 2.4)]), 10., 11.35, 10.24, HAZE); [oerlikon(m, sd * 2.7, 10.24, Z(113.4), sd * .9) for sd in pair]
    [oerlikon(m, sd * 5.6, 12.3, Z(s), sd * OUT) for s in (64.4,) for sd in pair]
    studs(m, [(sd * w0(s), h, Z(s), sd) for h, ss in ((9., (64.4, 66.6, 68.8, 71., 75.6, 77.6, 79.6, 81.6, 87.8, 89.6, 91.4, 93.2, 96.8, 98.6, 100.4)), (8.8, (104.6, 106.6, 108.6, 110.6)), (6.6, (105.6, 107.6, 109.6))) for s in ss for sd in pair] + [(sd * w2(s), 11.4, Z(s), sd) for s in (64., 65.8, 68., 73.6, 87.6, 89.4, 91.2, 95.4, 99., 101., 103., 106., 110.) for sd in pair], size=.36)
    a = len(m.parts); [block(m, (.3, 1.9, .95), (sd * w0(s), y, Z(s)), DARK, PLAIN) for s, y in ((65.5, 8.4), (72.6, 8.4), (85., 8.4), (102.2, 8.4), (111.6, 6.3)) for sd in pair]; group(m, a, w1)
    # 主甲板兩側的汽艇、艉部的彈射器與吊車、甲板設備
    for sd in pair:
        launch(m, sd * 11.9, 5.9, Z(108.4), 8.4, 2.5, 1.6, HAZE, cabin=sd > 0); [block(m, (1.9, .8, .4), (sd * 11.9, 5.7, Z(108.4) + d), HD, taper=.7) for d in (-2.5, 2.5)]
        for s, x, w, d in ((33., 4.6, 1.5, 2.), (46.6, 8.4, 1.6, 2.), (62., 10.8, 1.4, 1.8), (128.4, 7.2, 1.6, 2.2), (143.4, 5.2, 1.5, 2.), (154.6, 4.6, 1.6, 2.2), (165., 3.4, 1.3, 1.7)): hatch(m, sd * x, D(s) + .2, Z(s), w, d, HD, DECKC)
        for s, x, h in ((22., 4.4, 1.), (36.4, 7.4, 1.2), (71.6, 9.7, 1.3), (126., 10.4, 1.1), (134.6, 9.8, 1.2), (147.2, 3.7, 1.7), (168., 3.8, .9)): vent(m, sd * x, D(s) + .2, Z(s), h, .46, HD)
        for s in (18.6, 42.6, 72.6, 126.4, 156., 168.8): bitts(m, sd * (S.deck(s) - 1.05), D(s) + .1, Z(s), DECKC, -sd * .15 if s < 45 else sd * .3 if s > 150 else 0.)
        reel(m, sd * 9.6, D(57) + 1., Z(61.8), .8, 1.2, HD, sd * .3); reel(m, sd * 7.8, MAIN + 1., Z(139.6), .8, 1.2, HD); raft(m, (sd * 5.6, MAIN + .5, Z(153.6)), (0, 0, 1), (1, 0, 0), 2.8, 1.5, .3, HD)
        for s, x, y in ((76.2, 7.02, 11.2), (80.4, 7.02, 11.2), (97.2, 4.52, 11.4)): raft(m, (sd * x, y, Z(s)), (0, 0, 1), (0, 1, 0), 2.6, 1.4, .24, HD)
    m.zone = 'catapult'; post(m, 0, Z(160.3), 5.1, 5.75, 1.75, HD, 1.65, DARK, 16); a = len(m.parts)
    for sd in pair:
        block(m, (.24, .26, 19.), (sd * .62, 6.62, Z(161.2)), HAZE); block(m, (.2, .2, 18.4), (sd * .62, 5.82, Z(161.2)), HD)
        for i in range(12): z = Z(152.6) - 1.5 * i; bar(m, (sd * .62, 5.85, z - (.72 if i % 2 else -.72)), (sd * .62, 6.6, z + (.72 if i % 2 else -.72)), .07, HD, n=3)
    for i in range(7): block(m, (1.3, .16, .2), (0, 6.6, Z(152.6) - 3. * i), HD)
    group(m, a); [block(m, (1.7, .6, .5), (0, 5.55, Z(s)), HD) for s in (153.4, 169.)]
    if FINE: block(m, (1.5, .3, 1.7), (0, 6.85, Z(161.)), STEEL); m.mount('plane', 0, 6.95, Z(161.), 0)
    m.zone = 'hull'; post(m, 0, Z(173.3), 5., 6.2, .75, HD, .62, DARK, 10)
    if FINE: m.mount('crane', 0, 6.2, Z(173.3), 0)
    else: lattice(m, (0, 6.4, Z(173.3)), (0, 12.6, Z(169.2)), .9, HD, 5, .13, .9, PAINT); lattice(m, (0, 12.6, Z(169.2)), (0, 15.4, Z(161.7)), .7, HD, 5, .11, .6, PAINT); block(m, (.5, .8, .5), (0, 14.6, Z(161.7)), DARK)
    if FINE: nevada_more(m, S, w0, w1, w2, w3, dict(b1=b1, b2=b2, b3=b3, f1=f1, f2=f2, u1=u1, t1=t1, t2=t2))
    return m

def nevada_more(m, S, w0, w1, w2, w3, i):
    """大版才有的近看細節：水線以下、舷側、欄杆、門窗櫃子、管線、爬梯、拉索"""
    Z = S.z; D = S.high; pair = (-1, 1); AFT, OUT = math.pi, math.pi / 2; one = lambda sd, rows, y: [(sd * x, y, Z(s)) for s, x in rows]
    for sd in pair:                                                                                  # 水線以下：舭龍骨、兩軸兩槳、中間一片舵
        sweep(m, [[(sd * (S.side(s, -7.) - .4), -7., Z(s)), (sd * (S.side(s, -7.4) + o), -7.5 - o * .8, Z(s)), (sd * (S.side(s, -7.4) - .4), -7.5, Z(s))] for s, o in ((62, .1), (68, .7), (112, .7), (118, .1))], RED)
        bar(m, (sd * 3.7, -5.2, Z(140)), (sd * 3.7, -5.9, Z(159.6)), .5, RED, .45, n=8, kind=PAINT); screw(m, sd * 3.7, -5.9, Z(160.2), 2.4, rgb(0x9a7a3a), .55, turn=sd * .4)
        for s in (150.6, 158.2): bar(m, (sd * 3.7, -5.7, Z(s)), (sd * 1.6, -2.6, Z(s - 1.)), .3, RED, n=4)
    sweep(m, [[(d, y, Z(s)) for s, y in ((164.6, -2.6), (170.6, -1.2), (170., -7.8), (164.9, -7.8))] for d in (-.3, .3)], RED); a = len(m.parts)
    for sd in pair:                                                                                  # 舷側：爬梯、排水口、繫艇桿、突出部頂上的踏環
        for s in (50, 98): rungs(m, sd * (S.side(s, 5.) + .06), 3.1, D(s) - .3, Z(s), sd * OUT, HD, .62, 6)
        rungs(m, sd * (S.side(147, 4.) + .06), 3.1, 5., Z(147), sd * OUT, HD, .62, 3)
        for s in range(24, 156, 12): block(m, (.3, .26, .5), (sd * (S.side(s, 1.4) + .1), 1.5, Z(s)), DARK, PLAIN)
        for s0, s1 in ((54, 65), (112, 124)): sweep(m, [[(sd * (S.side(s, 4.6) + o), 4.6 + v, Z(s)) for o, v in ((-.3, -.12), (.3, 0.), (-.3, .12))] for s in (s0, (s0 + s1) / 2, s1)], HD)
    group(m, a, 0)
    for sd in pair:
        rail(m, S.edge(sd, .8, 25.8, 6.), STEEL, 1.1, 4.4, 0); rail(m, S.edge(sd, 28.8, 36.8, 8.), STEEL, 1.1, 4.4, 0); rail(m, S.edge(sd, 40.8, 64.2, 12.), STEEL, 1.1, 4.8, 0); rail(m, S.edge(sd, 106.8, 146.6, 10.), STEEL, 1.1, 5., 0); rail(m, S.edge(sd, 152., 169.2, 6.), STEEL, 1.1, 3.8, 0)
    rail(m, [(-1.9, MAIN + .1, Z(173.7)), (0, MAIN + .1, Z(175.1)), (1.9, MAIN + .1, Z(173.7))], STEEL, 1.1, 2., 0)
    for sd in pair:                                                                                  # 艙面：彈藥箱、電纜輪、導纜器、絞車、錨鏈管
        drum(m, sd * 6.4, D(51) + .2, Z(47.6), 1.1, .9, HD, .4 * sd); drum(m, sd * 10.4, MAIN + .2, Z(113.6), 1.1, .9, HD)
        for s, x in ((37.6, 7.8), (50.6, 10.8), (52.2, 11.2), (63.4, 11.6), (72.4, 11.4), (96., 11.4), (115.4, 11.6), (127.4, 11.4), (134.8, 11.2), (143.6, 9.6)): block(m, (1., .9, 1.5), (sd * x, D(s) + .64, Z(s)), HAZE if int(s) % 2 else HD, taper=.94)
        for s in (13., 27., 54., 110., 137., 161.):
            a = len(m.parts)
            for d in (-.42, .42): post(m, sd * (S.deck(s) - .75), Z(s) + d, D(s) + .1, D(s) + .58, .26, DECKC, .18, n=4)
            group(m, a)
        for s, x in ((28.4, 3.), (44.2, 4.8), (57.6, 11.4), (131., 8.6), (159.4, 6.2)): vent(m, sd * x, D(s) + .2, Z(s), .65, .34, HD)
        bar(m, (sd * 2.1, D(17) + .3, Z(17.6)), (sd * 2.1, D(19) - .2, Z(19.)), .3, DARK, n=6)
        stairs(m, (sd * 6., MAIN + .1, Z(114.)), (sd * 4.9, 10.2, Z(109.4)), 1., HD, 7); stairs(m, (sd * 9.9, D(72) + .1, Z(71.)), (sd * 9.9, 10.2, Z(73.75)), 1., HD, 5); stairs(m, (sd * 8.2, 10.2, Z(86.)), (sd * 6.6, 12.3, Z(88.6)), .9, HD, 4)
        block(m, (.5, 2., .9), (sd * 9.2, 6.3, Z(103.52)), DARK, PLAIN); block(m, (2.2, 1.1, .4), (sd * 11.4, 6.5, Z(103.5)), HD)                                  # 艏樓甲板斷面上的門與櫃子
    block(m, (1.1, .8, 1.3), (0, D(1.6) + .4, Z(2.1)), HD, taper=.8); bar(m, (0, D(1), Z(.7)), (0, D(1) + 3., Z(.4)), .09, STEEL, .05, n=4); post(m, 0, Z(31.), D(31), D(31) + .8, .6, HD, .45, DARK, 9)
    # 甲板室：門、舷窗、櫃子、百葉，頂上一圈欄杆與待發彈藥箱
    doors(m, Z, w0, [(s, 7.55) for s in (69.8, 80.6, 90.5, 97.7)], w1, HAZE); doors(m, Z, w2, [(s, 10.3) for s in (66.9, 78.2, 90.2)], w3, HAZE); twin_ports(m, Z, w0, [(s, 8.7) for s in (76.4, 88.8)] + [(107.4, 8.6)], w1)
    wall_bits(m, Z, w0, [(67.6, 8.4, .4, 1.4, 1.2, HD, PAINT), (78.6, 8.6, .08, .9, 1.3, STEEL, GRILLE), (82.6, 8.3, .4, 1.2, 1.5, HD, PAINT), (86.75, 8.3, .4, 1.4, 1.1, HAZE, PAINT), (92.3, 8.6, .08, .9, 1.2, STEEL, GRILLE), (99.6, 8.4, .4, 1.3, 1.2, HD, PAINT), (108.8, 7.6, .5, 1.5, 1.4, HD, PAINT)], w1, HD, PAINT)
    wall_bits(m, Z, w2, [(70.2, 11.2, .08, .8, 1.5, STEEL, GRILLE), (82.4, 11.2, .4, 1.2, 1.3, HD, PAINT), (100., 11.5, .4, 1.3, 1.2, HD, PAINT), (104.4, 11.5, .08, .9, 1.6, STEEL, GRILLE)], w3, HD, PAINT)
    for sd in pair:
        for s, y in ((101.2, 9.2), (94., 8.7)): lifebuoy(m, At(sd * (w0(s) + .02), y, Z(s), sd * OUT))
        rail(m, one(sd, [(62.6, 7.8), (73.3, 7.8)], 10.18), STEEL, 1.05, 3., w1); rail(m, one(sd, [(95.4, 7.75), (103., 7.75), (103.1, 4.6)], 10.18), STEEL, 1.05, 3.2, w1); rail(m, one(sd, [(61.4, 5.9), (62.8, 6.75), (68., 6.75)], 12.28), STEEL, 1.05, 2.8, w3); rail(m, one(sd, [(77., 6.75), (81.8, 6.75)], 12.28), STEEL, 1.05, 2.4, w3); rail(m, one(sd, [(87.4, 6.75), (92.2, 6.75)], 12.28), STEEL, 1.05, 2.4, w3)
        rail(m, one(sd, [(96.6, 4.3), (105.2, 4.3)], 12.78), STEEL, 1.05, 3., w3)
        for s, x, y in ((69.4, 5.8, 10.7), (80.8, 9.2, 10.7), (87.4, 9.2, 10.7), (97.6, 6.2, 10.7), (78.6, 5.6, 12.75), (90.6, 5.8, 12.75), (110.8, 3.6, 13.2)): block(m, (.9, .95, 1.6), (sd * x, y, Z(s)), HAZE if y < 12 else HD, taper=.95)
        for s, x, h in ((81.2, 5.9, 1.4), (88.6, 4.2, 1.7), (91.4, 3.4, 1.4)): vent(m, sd * x, 12.3, Z(s), h, .4, HD)
        # 高架指揮儀：平台欄杆、爬梯、通往艦橋的走道
        rail(m, [(sd * (6.05 + 1.95 * math.cos(q)), 16.53, Z(84.7) + 1.95 * math.sin(q)) for q in ((-2.2, -1.1, 0., 1.1, 2.2) if sd > 0 else (math.pi + 2.2, math.pi + 1.1, math.pi, math.pi - 1.1, math.pi - 2.2))], STEEL, .95, 1.8, None, 1); rungs(m, sd * 6.05, 12.6, 16.2, Z(85.72), AFT, STEEL, .6, 6)
        sweep(m, [[(sd * x + d * .3, 16.5 + e, Z(s) + d * .4) for d, e in ((-1, 0), (1, 0), (1, .12), (-1, .12))] for s, x in ((78.4, 3.), (83.6, 5.2))], HD); rail(m, one(sd, [(78.9, 2.9), (83.4, 4.8)], 16.6), STEEL, .9, 1.6, None, 1)
    # 艦橋：門、櫃子、信號燈、旗櫃、前面的舷窗
    m.zone = 'bridge'; bw, bv = (lambda s: 4.3), (lambda s: 2.9); doors(m, Z, bw, [(77.8, 12.4)], i['b1'], HAZE); wall_bits(m, Z, bw, [(75.8, 14.4, .08, .8, 1.5, STEEL, GRILLE), (69.4, 13., .35, 1.2, 1.1, HD, PAINT)], i['b1']); wall_bits(m, Z, bv, [(73.4, 16.1, .3, 1., 1.2, HD, PAINT), (76.8, 16.1, .08, .7, 1.6, STEEL, GRILLE)], i['b2'])
    studs(m, [(sd * (3.3 + (s - 66.2) * 1.25), 13.9, Z(s), sd, .67) for s in (66.6,) for sd in pair], size=.3)
    for sd in pair:
        rail(m, one(sd, [(76.4, 4.2), (78.6, 4.2), (78.6, 3.)], 15.43), STEEL, 1., 2., i['b1'], 1); rungs(m, sd * 1.1, 12.6, 19., Z(78.83), AFT, STEEL, .6, 9); block(m, (1.5, 1., .7), (sd * 3., 20.0, Z(79.)), HD); post(m, sd * 3.5, Z(73.4), 19.5, 20.7, .16, STEEL, n=5); lamp(m, At(sd * 3.5, 20.6, Z(73.4), sd * 1.1), .45, HD)
        rail(m, one(sd, [(75.4, 1.8), (79.3, 1.8)], 23.58), STEEL, .95, 1.9, i['b3'], 1); gusset(m, sd * 2.9, 19.35, Z(72.6), 1., 1.3, sd, HD); gusset(m, sd * 2.9, 19.35, Z(76.6), .7, 1.1, sd, HD); post(m, sd * 2.9, Z(71.6), 21.7, 23., .24, HD, .3, DARK, 6); block(m, (.55, .4, .7), (sd * 2.9, 23.15, Z(71.6)), DARK, STL)
        block(m, (.3, .75, .5), (sd * 3.98, 20.2, Z(76.)), rgb(0x8c3b30) if sd > 0 else rgb(0x3f6b4a), PLAIN)
    block(m, (.9, 1.8, .16), (0, 20.55, Z(79.45)), DARK, PLAIN); block(m, (2.6, .8, .16), (0, 13.9, Z(66.16)), HD)
    # 前桅：爬梯、橫桁上的信號索、射控室四周的扶手
    m.zone = 'fore'; rungs(m, 0, 23.8, 29.2, Z(77.6) - .62, AFT, STEEL, .6, 8); a = len(m.parts)
    for sd in pair:
        for x, x1 in ((4.2, 2.7), (6.6, 3.5), (8.4, 3.9)): bar(m, (sd * x, 31.2, Z(78.05)), (sd * x1, 20.75, Z(78.3)), .035, STEEL, n=3)
        bar(m, (sd * 1., 42.6, Z(83.8)), (sd * 1.05, 34., Z(82.9)), .045, STEEL, n=3); bar(m, (sd * 2.3, 24.95, Z(79.2)), (sd * 2.35, 22.6, Z(80.5)), .13, HD, n=4)
    group(m, a); rail(m, [(2. * math.cos(q), 34.08, Z(78.05) + 2. * math.sin(q)) for q in (k / 7 * math.tau for k in range(7))], STEEL, .95, 1.8, i['f2'], 1, True)
    for sd in pair: rail(m, [(sd * x, 25.13, Z(s)) for s, x in ((79.1, 3.2), (79.8, 3.88), (81.3, 3.88), (82.1, 3.2))], STEEL, .9, 1.7, i['f2'], 1); block(m, (.35, .35, .35), (sd * 7.2, 31.5, Z(78.)), DARK, PLAIN)
    # 煙囪：平台欄杆、爬梯、門、百葉、汽笛
    m.zone = 'funnel'; fw = lambda s: 2.4; doors(m, Z, fw, [(83.2, 12.4)], i['u1'], HAZE); wall_bits(m, Z, fw, [(84.8, 14.2, .1, 1.5, 2., STEEL, GRILLE), (84.8, 18.6, .1, 1.1, 1.8, STEEL, GRILLE)], i['u1'])
    for sd in pair:
        rail(m, one(sd, [(80.6, 1.6), (81.4, 2.65), (86.4, 2.65), (87.3, 1.7)], 23.38), STEEL, 1., 2.2, i['u1'], 1); rungs(m, sd * 2.42, 16.2, 22.8, Z(82.2), sd * OUT, STEEL, .6, 8); bar(m, (sd * 2.52, 12.4, Z(86.)), (sd * 2.52, 23.2, Z(86.)), .15, HD, kind=PAINT, n=5)
        for h in (24.6, 26.):
            if sd > 0: post(m, 0, Z(84.75) - (h - 23.3) * .17, h, h + .16, 2.2, HD, n=16)
        bar(m, (sd * 2.1, 25.4, Z(84.9)), (sd * 2.9, 23.4, Z(82.6)), .05, STEEL, n=3)
    post(m, 0, Z(82.5), 24.4, 25.8, .18, rgb(0xa98a4a), .26, n=6)
    # 主桅：平台欄杆、爬梯、櫃子、桅桿的拉索
    m.zone = 'mast'; mw = lambda s: 3.; doors(m, Z, mw, [(98.4, 12.9)], i['t1'], HAZE); wall_bits(m, Z, mw, [(100.6, 13.7, .35, 1.1, 1.3, HD, PAINT), (96.4, 13.8, .08, .8, 1.4, STEEL, GRILLE)], i['t1']); rungs(m, 0, 17.2, 20., Z(96.95), AFT, STEEL, .6, 5)
    for sd in pair:
        rail(m, one(sd, [(93.3, 4.7), (93.9, 4.9), (95.7, 4.9), (96.2, 4.4)], 16.88), STEEL, .95, 1.8, i['t1'], 1); rail(m, one(sd, [(98.6, 3.1), (103.6, 3.1), (103.6, .8)], 14.88), STEEL, .95, 2.4, i['t1'], 1); block(m, (.8, .8, 1.3), (sd * 4.1, 15.25, Z(95.2)), HD, taper=.95); bar(m, (sd * 1.4, 33.4, Z(97.3)), (sd * 1.5, 24.5, Z(96.7)), .045, STEEL, n=3)
        bar(m, (sd * 4.6, 14.75, Z(94.)), (sd * 4.1, 12.4, Z(93.)), .13, HD, n=4)
    rail(m, [(2. * math.cos(q), 24.48, Z(95.3) + 2. * math.sin(q)) for q in (k / 7 * math.tau for k in range(7))], STEEL, .95, 1.8, i['t2'], 1, True); m.zone = 'hull'

# ---- 砲塔、砲管 ----

AX, BORE3, BORE2 = (0, 1.22, 1.75), 1.42, 1.32                    # 耳軸在砲塔裡的位置、三聯裝與雙聯裝的砲管離中線幾公尺（量自迷彩圖的俯視）
def fourteen(name, bores, wide, top, nose, tail):
    """14 吋砲塔：正面是一整片往後斜的平板，兩側往外鼓、頂板窄，後段底下往上收。wide＝最寬處的半寬、top＝頂板多高、nose／tail＝前後端離中心多遠。原點＝迴旋中心、座圈頂"""
    m = Model(name); k = wide / 5.; R = 3.02; y = top
    house(m, [(nose, [(2.95, .1), (3., .3), (2.9, .46)]), (nose - 2.75, [(4.55 * k, .1), (4.25 * k, 1.3), (R, y - .1)]), (.2, [(wide, .1), (wide * .95, 1.35), (R, y)]), (-1.6, [(wide * .97, .1), (wide * .92, 1.35), (R, y + .02)]), (-4.3, [(3.9 * k, .1), (3.75 * k, 1.35), (R, y + .02)]), (tail + .5, [(3.02, y - 1.25), (3.05, y - .8), (2.95, y)]), (tail, [(2.8, y - 1.), (2.85, y - .75), (2.75, y - .15)])], HAZE, DECKC)
    a = len(m.parts); slope = lambda h: nose - 2.75 * (h - .46) / (top - .56)                                        # 正面斜板在高度 h 的前後位置
    for x in bores:
        n = 10 if FINE else 8; rows = [(-.12, .68, .92), (.1, .66, .9), (.13, .58, .82)] if FINE else [(-.1, .68, .92), (.12, .62, .85)]; vs = []     # 砲眼：貼著斜板的直長框，中間是黑的；上半留得長，砲管抬起來才不會跟框邊交錯
        for d, rx, ry in rows: vs += [(x + rx * math.cos(i / n * math.tau), (h := AX[1] + .22 + ry * math.sin(i / n * math.tau)), slope(h) + d) for i in range(n)]
        j = len(rows) - 1; solid(m, vs, [[b * n + i, b * n + (i + 1) % n, (b + 1) * n + (i + 1) % n, (b + 1) * n + i] for b in range(j) for i in range(n)] + [list(range(n)), [j * n + i for i in range(n)]], [HD] * (n * j + 1) + [DARK], PAINT, range(j * n))
    group(m, a); post(m, 0, 0, -.6, .25, 3.95 if wide < 4.9 else 4.35, HD, n=16 if FINE else 12); a = len(m.parts)
    for sd in (-1, 1):                                                                               # 兩側各三個橢圓救生筏、測距儀兩端的方罩、頂上的浮網籃
        block(m, (.9, .75, 1.3), (sd * 3.3, y - .55, tail + 1.7), HD, taper=.9)
        for z in (-.2, -2.1, -4.) if FINE else (-.4, -3.):
            w = 3.05 + (wide - 3.05) * max(0., 1 - abs(z + .4) / 6.) * .55; raft(m, (sd * (w + .28), y - .85, z), (0, 0, 1), (-sd * .62, .78, 0), 1.75, 1.05, .17, HL)
        block(m, (1.5, .5, 2.3), (sd * 1.75, y + .24, -1.7), NET, CLOTH, taper=.94); block(m, (.75, .45, .8), (sd * 2.2, y + .15, .7), HD, taper=.8)
    block(m, (1.1, .3, 1.1), (0, y + .1, -4.2), HD, taper=.85); vent(m, 0, y, -5.4, .2, .3, HD, 6); block(m, (1.2, 1., .2), (0, y - .65, tail - .02), HD); group(m, a)
    if not FINE: return m
    a = len(m.parts)                                                                                 # 裝甲板的接縫、側門、爬梯、頂上的欄杆、瞄準鏡、螺栓條
    for sd in (-1, 1):
        for z in (-3.1,): block(m, (.1, 1.05, .1), (sd * (wide * .955), .72, z * .4), HD)
        rungs(m, sd * 1.7, y - 1., y - .1, tail + .02, math.pi, STEEL, .6, 2); rail(m, [(sd * 2.85, y, .2), (sd * 2.85, y + .02, -3.), (sd * 2.75, y, tail + .7)], STEEL, .85, 2.3, None, 1); rungs(m, sd * 3.92 * k, .3, 1.35, -4.25, sd * 1.25, STEEL, .6, 3)
        slab(m, At(sd * 4.42 * k, 1.2, nose - 2.45, sd * 1.05), (.6, .34, .24), (0, 0, 0), DARK, PLAIN); block(m, (.12, .12, 3.2), (sd * 2.55, y + .06, -4.9), HD)
        block(m, (.5, .34, .2), (sd * 2.3, 1.95, slope(1.95) + .02), DARK, PLAIN, rot=(-.86, 0, 0))
    block(m, (5.6, .1, .14), (0, y - .02, nose - 2.85), HD); block(m, (1., .4, .6), (0, y + .15, nose - 3.6), HD, taper=.8); block(m, (.8, .2, .1), (0, y + .17, nose - 3.29), DARK, PLAIN); group(m, a); return m
def nevada_turret(): return fourteen('ship_nevada_turret', (-BORE3, 0., BORE3), 5., 2.75, 4.75, -7.5)
def nevada_twin(): return fourteen('ship_nevada_twin', (-BORE2, BORE2), 4.6, 2.5, 4.45, -6.9)

def nevada_gun():
    """一根 14 吋 L/45 砲管（全長 16.3 公尺，露出約 10 公尺），根部是漆成灰色的帆布砲衣。原點＝耳軸"""
    m = Model('ship_nevada_gun')
    tube_gun(m, [(-1.2, .46), (3.6, .5), (5.4, .48), (5.45, .43), (8.4, .38), (8.45, .345), (11.4, .27), (11.5, .32), (12.3, .31)][1 if FINE else 0:], .178, HD, 10 if FINE else 8, PAINT)
    bag(m, lambda u, v, w: (u, v, w), [(1.5, .55, 0.), (2.4, .57, .01), (2.75, .535, .01), (3.1, .565, .01), (3.72, .55, 0.)], rgb(0x7f8583), 9 if FINE else 7)
    if FINE: a = len(m.parts); tube(m, [P(0, 0, 3.64), P(0, 0, 3.84)], [.615 * K] * 2, STEEL, n=9, kind=STL); group(m, a, 0)
    return m

def nevada_side():
    """5 吋 L/38 雙聯裝砲塔（Mk 32 砲架，左右各四座共用）：正面平、頂上前緣往後斜、後面圓角。長 5.1、寬 4.9、高 3 公尺（量自迷彩圖）。原點＝迴旋中心、底面"""
    m = Model('ship_nevada_side'); r = 1.065
    house(m, [(2.2, [(2.2, .12), (2.25, 1.9), (2.1, 2.2)]), (1.35, [(2.38, .12), (2.42, 2.15), (2.15, 2.95)]), (-1.3, [(2.38, .12), (2.42, 2.15), (2.2, 3.)]), (-2.25, [(1.85, .12), (1.9, 2.1), (1.7, 2.92)]), (-2.75, [(.9, .16), (.95, 2.), (.85, 2.75)])], HAZE, DECKC)
    a = len(m.parts); post(m, 0, 0, -.5, .2, 2.05, HD, n=12)
    for sd in (-1, 1):
        sweep(m, [[(sd * r + d, 1.05, 2.23), (sd * r + d, 1.97, 2.27), (sd * r + d, 2.26, 2.24), (sd * r + d, 3.0, 1.32), (sd * r + d, 3.03, .75), (sd * r + d, 2.7, .75), (sd * r + d, 1.05, 1.9)] for d in (-.33, .33)], DARK, PLAIN)              # 砲管上下動的長縫：從正面一直開到頂上
        block(m, (.5, .42, .6), (sd * 1.75, 3.05, .35), HD, taper=.8)
    block(m, (.7, .5, .9), (0, 3.1, .1), HD, taper=.8); block(m, (1., .16, 1.), (0, 3.04, -1.5), HD); group(m, a)
    if FINE:                                                                                         # 側門、爬梯、扶手、頂上的艙蓋、通風罩；砲管另外一個模型（跟著俯仰）
        a = len(m.parts)
        for sd in (-1, 1):
            block(m, (.12, 1.5, .85), (sd * 2.43, 1.1, -.55), HD); rungs(m, sd * 2.42, .4, 2., .75, sd * math.pi / 2, HD, .55, 3); block(m, (.8, .14, .8), (sd * 1.45, 3.04, -1.2), HD); block(m, (.1, .3, .1), (sd * 2.46, 2.45, -1.6), HD)
            bar(m, (sd * 2.05, 3.3, .1), (sd * 2.05, 3.32, -1.9), .045, STEEL, n=3); [bar(m, (sd * 2.05, 2.8, z), (sd * 2.05, 3.31, z), .045, STEEL, n=3) for z in (.1, -1.9)]; block(m, (.7, .3, .16), (sd * 1.75, 3.07, .68), DARK, PLAIN)
        block(m, (.9, 1.5, .16), (0, 1.1, -2.72), HD); block(m, (.7, .22, .12), (0, 3.14, .56), DARK, PLAIN); group(m, a); return m
    a = len(m.parts)
    for x in (-r, r): rod_steps(m, lambda u, v, w: (u, v, w), x, 1.75, 1.6, [(0, .27), (1.2, .25), (1.25, .19), (3.4, .13)], STEEL, .16, 6)
    group(m, a); return m

# ---- 大版：零件表（每一欄的意思見 ships.py 的 FLEET） ----
# 部位位置、轉軸、砲口；數字是實船公尺。alt＝第幾座主砲塔換成另一款（中間兩座是雙聯裝），spec＝耐久與裝甲看 import_warships.gd 的哪一行
import ships_nevada_guns as NG
ENTRY = dict(build=nevada, pre='nev_', guns=NG, tints=(HAZE, HD, DECKC), hull=dict(length=177.7, beam=32.9, draft=9.), models=[nevada_turret, nevada_twin, nevada_gun, nevada_side],
    seats=(NEV, N_TUR, (0., 0., math.pi, math.pi), N_SIDE), side_yaws=(0., 0., math.pi, math.pi), kinds=dict(
        main=dict(yaw='nev_turret', gun='nev_gun', axis=AX, bores=[-BORE3, 0., BORE3], reach=12.3, scar=(4.6, -.24), alt={str(i): dict(yaw='nev_twin', bores=[-BORE2, BORE2], scar=(4.15, -.24), spec='twin') for i in (1, 2)}),
        side=dict(yaw='nev_side', pitch='nev_side_g', axis=(0, 1.75, .75), muz=[(-1.065, 0), (1.065, 0)], reach=4.4, scar=(2.1, -.12)),
        quad=dict(yaw='nev_quad', pitch='nev_quad_g', axis=(0, 1.35, .1), muz=[(x, 0) for x in (-.884, -.64, .64, .884)], reach=2.95, scar=(1.45, .04)), single=dict(pitch='nev_single', axis=(0, 0, .28), muz=[(0, .03)], reach=1.5),
        dual=dict(yaw='nev_dual', scar=(1.3, .04)), control=dict(yaw='nev_control', scar=(.32, .02)), search=dict(yaw='nev_search', scar=(.45, .02)), crane=dict(yaw='nev_crane', scar=(.75, .04)), plane=dict(yaw='nev_plane')))
