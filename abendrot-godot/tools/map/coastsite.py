# 海岸砲台（瓦勒岬）與兩座觀測所的配套建築：放在哪裡、為什麼放那裡。主人 2026-12-31：「順便把岸防砲 觀測所的配套建築都完善」「岸防砲那邊目前很空」。
# 由 build_map.py 引用；砲廓、指揮所、防空砲、機槍坑這些「單位」寫在 plan.py，這裡是場景物件和挖在地形上的交通壕。模型由 tools/blender/battery.py 產生，依據與出處寫在 docs/HISTORY_SOURCES.md「海岸砲台的配套建築」。
#
# 配置的道理（照隆格、梅西、梅維爾三座砲台的實地配置）：
#   一、四門砲與射擊指揮所用交通壕連起來；建築的門一律開在壕裡、背對海（探照燈站例外：燈要對著海），牆頂只比地面高一公尺多，上面覆土，從海上幾乎看不到。
#   二、彈藥庫在兩組砲的正後方各一座，離砲 40 公尺以上；每門砲旁邊另有一座小的雙室掩蔽部放待發彈。一座殉爆不會帶走另一座。
#   三、機電、廚房、蓄水在最後面，靠著土路和支線終點（油料、煤、糧食都從那裡來），也離砲最遠。水塔是蓋砲台的時候搭的。
#   四、探照燈一座照外海、一座照海灣，都放在側翼，不擋主砲的射界；測距儀與無線電室在指揮所旁邊。無線電室離觀測所幾公尺，天線才不會洩漏觀測所的位置。
#   五、中口徑砲的彈藥用卡車或手推車運，沒有窄軌。電纜埋在地下兩公尺，地面上只看得到接線井。
#   六、最外圈兩道鐵絲網，道路和鐵路通過的地方留缺口。
# 空間：建築之間至少留 4 公尺，座機（半徑 1.5）走得過去；壕底 3 公尺寬，座機走得下去也走得上來。
import math
import numpy as np
from scipy import ndimage

DEEP = 1.6                    # 壕深，和 tools/blender/works_kit.py 的 GROUND 一樣
CON_C, STEEL_C, WOOD_C, SAND_C, NET_C = 0x9d9785, 0x4d5a4a, 0x5d4a36, 0xa8976c, 0x5f6e3a
# 模型的外形（模型自己的座標：x 沿門面、y 朝門外）：半寬、門面、背面、含翼牆的半寬、門前要挖開多深（公尺）、擋路的半徑
DIM = {'ammo_607': (7.5, 5.5, -5.5, 11.0, 3.6, 7.5), 'shelter_622': (6.3, 5.75, -5.75, 10.6, 3.6, 7.5), 'kitchen_645': (5.75, 5.75, -5.75, 9.0, 4.2, 7.0), 'water_646': (4.2, 4.2, -4.2, 7.0, 4.0, 5.5),
       'power_183': (6.9, 6.0, -7.3, 9.4, 4.4, 8.0), 'light_277': (6.2, 5.5, -5.5, 9.4, 9.2, 7.5), 'shelter_twin': (4.0, 2.75, -2.75, 6.2, 3.2, 4.4), 'engine_283': (4.2, 4.0, -4.0, 6.4, 3.8, 5.0), 'radio_room': (3.2, 2.9, -2.9, 5.2, 3.2, 4.0)}

class Site:
    """一處陣地。houses＝(模型, 門面中心 x, z, 門朝哪裡)；trenches＝折線（兩頭加 1 的那一端做成斜坡走上地面）；其餘是散件 (模型, x, z, 朝向或 None)"""
    def __init__(self, name, houses, trenches, area, loose=(), wire=(), lights=(), tracks=(), paths=()):
        self.name, self.trenches, self.area, self.loose, self.wire, self.lights, self.tracks, self.paths = name, trenches, area, loose, wire, lights, tracks, paths; self.houses = []; self.base = {}
        for m, x, z, d in houses: L = math.hypot(*d); d = (d[0] / L, d[1] / L); self.houses.append((m, x - d[0] * DIM[m][1], z - d[1] * DIM[m][1], d))
    # 彈藥庫打掉有效果（scripts/battle/theater.gd、ai/coast_battery.gd）：x < -480 那一座供應朝外海的兩門砲，另一座供應朝海灣的兩門
    hits = {False: '岸砲彈藥（外海）', True: '岸砲彈藥（海灣）'}
    def clear(self):
        """要淨空的地方 [(x, z, 半徑)]：樹和樹籬不能長進來"""
        out = [(x, z, max(DIM[m][3], -DIM[m][2]) + 3) for m, x, z, d in self.houses]
        for t in self.trenches: out += [(p[0], p[1], 5) for p in dense(t['p'], 6)]
        return out + [(q[1], q[2], 5) for q in self.loose] + [(x, z, 6) for x, z, *_ in self.lights]

    def dig(self, h, X, Z, sm, on_road):
        """挖交通壕與門前的壕溝，並記下每棟建築的底面高度。回傳 (新的地面, 挖開的範圍)"""
        nat = ndimage.gaussian_filter(h, 4.0); dug = np.zeros(h.shape); x0, z0 = X[0, 0], Z[0, 0]; at = lambda x, z: float(nat[int(z - z0 + .5), int(x - x0 + .5)])
        for m, x, z, (dx, dz) in self.houses:
            W, FY, B, WW, yd, _r = DIM[m]; sl = window(X, Z, x, z, 34); lv = (X[sl] - x) * dx + (Z[sl] - z) * dz; lu = (X[sl] - x) * dz - (Z[sl] - z) * dx
            h0 = at(x + dx * FY, z + dz * FY); self.base[(m, x, z)] = h0 - DEEP; hh = h[sl]
            d = np.hypot(np.maximum(np.abs(lu) - WW - 1, 0), np.maximum(np.maximum(lv - FY - yd, B - 2 - lv), 0)); k = sm(7, 0, d); hh = hh * (1 - k) + h0 * k      # 先整平：門面和地面才會齊
            d = np.hypot(np.maximum(np.abs(lu) - WW + 1.6, 0), np.maximum(np.maximum(lv - FY - yd + 1.2, FY - .5 - lv), 0)); k = sm(1.7, .1, d); hh = hh * (1 - k) + np.minimum(hh, h0 - DEEP) * k; dug[sl] = np.maximum(dug[sl], k)
            inner = (np.abs(lu) < W - 1.0) & (lv > B + 1.0) & (lv < FY - .2); hh = np.where(inner, h0 - DEEP - (1.2 if m not in ('light_277',) else .1), hh)      # 房子裡面的地面壓低，不會從門洞裡冒出草來
            h[sl] = hh
        for t in self.trenches:
            q = dense(t['p'], .5); n = len(q); depth = np.full(n, DEEP); up = int(7 / .5)
            for i in range(min(up, n)):
                if t.get('a'): depth[i] = min(depth[i], DEEP * i / up)
                if t.get('b'): depth[n - 1 - i] = min(depth[n - 1 - i], DEEP * i / up)
            best = np.full(h.shape, 1e3); floor = np.zeros(h.shape)
            for (x, z), dp in zip(q, depth):
                sl = window(X, Z, x, z, 5); d = np.hypot(X[sl] - x, Z[sl] - z); near = d < best[sl]; best[sl] = np.where(near, d, best[sl]); floor[sl] = np.where(near, at(x, z) - dp, floor[sl])
            k = sm(2.9, 1.5, best) * (~on_road if on_road is not None else 1); h[:] = h * (1 - k) + np.minimum(h, floor) * k; dug = np.maximum(dug, k * (best < 90))
        for x, z, dx, dz in self.lights:                                                        # 探照燈平台：和車庫門前同一個高度的坑
            hb = self.base[next(q for q in self.base if q[0] == 'light_277' and math.hypot(q[1] - x, q[2] - z) < 30)]; sl = window(X, Z, x, z, 12); k = sm(6.0, 4.2, np.hypot(X[sl] - x, Z[sl] - z)); h[sl] = h[sl] * (1 - k) + np.minimum(h[sl], hb) * k; dug[sl] = np.maximum(dug[sl], k)
        self.earth = dug > .12
        return h

    def ground(self, X, Z, nse):
        """地表：(草地, 泥土, 碎石)。圍起來的範圍不種田；壕底、門前與走出來的小路是踩禿的泥土；卡車卸彈藥、油料的路是碎石。nse＝讓邊緣不要太整齊的雜訊"""
        inside = np.zeros(X.shape, bool); p = self.area
        for (ax, az), (bx, bz) in zip(p, p[1:] + p[:1]):
            if az != bz: inside ^= ((az > Z) != (bz > Z)) & (X < (bx - ax) * (Z - az) / (bz - az) + ax)
        def near(lines, w):
            d = np.full(X.shape, 1e3)
            for q in lines:
                for (x, z) in dense(q, .7): sl = window(X, Z, x, z, 6); d[sl] = np.minimum(d[sl], np.hypot(X[sl] - x, Z[sl] - z))
            return d + .7 * nse < w
        spots = near([[(x, z), (x + .1, z)] for m, x, z, *_ in self.loose], 3.6)
        return inside, self.earth | near(self.paths, 1.1) | spots, near(self.tracks, 2.1) & ~self.earth

    def props(self, thing, hgt):
        """有體積的設施。thing(模型, x, z, yaw, kind, r…) 同 build_map.py"""
        G = lambda x, z: float(hgt(np.array([x]), np.array([z]))[0]); yaw = lambda dx, dz: math.atan2(-dx, -dz)
        def put(m, x, z, d, y=None, **k):
            if y is not None: k['dy'] = round(y - G(x, z), 3)
            thing('battery/' + m, x, z, yaw(*d), grp=self.name, **k)
        for m, x, z, d in self.houses:
            y = self.base[(m, x, z)]; k = dict(sunk=DEEP)
            if m == 'ammo_607': k['boom'] = [16, 230]
            if m == 'shelter_twin': k['boom'] = [10, 150]
            put(m, x, z, d, y, kind='solid', r=DIM[m][5], col=CON_C, more=k, **({'ammo_607': dict(hp=900, hit=self.hits.get((x > -480), '')), 'shelter_twin': dict(hp=520)}.get(m, {}))); W, FY, B, WW, yd, _r = DIM[m]; s = (d[1], -d[0])
            if m == 'light_277' or m == 'water_646': continue
            n = max(1, round((WW * 2 - 4) / 4.1))                                             # 門對面的壕壁：背靠著對面的土坡，中間一段帶彈藥壁龕
            for i in range(n):
                u = (i - (n - 1) / 2) * 4.05; put('trench_b' if i == n // 2 and m != 'kitchen_645' else 'trench_a', x + d[0] * (FY + yd + .1) + s[0] * u, z + d[1] * (FY + yd + .1) + s[1] * u, (-d[0], -d[1]), y, kind='sand', r=0, hp=260, col=WOOD_C,
                                                                                                                    seg=[round(v, 2) for q in (-2, 2) for v in (x + d[0] * (FY + yd + .7) + s[0] * (u + q), z + d[1] * (FY + yd + .7) + s[1] * (u + q))])
            if m in ('ammo_607', 'shelter_622'): put('door_net', x + d[0] * FY + s[0] * (WW - 6.4), z + d[1] * FY + s[1] * (WW - 6.4), d, y, kind='net', r=2.2, hp=40, col=NET_C)
        for x, z, dx, dz in self.lights:
            y = G(x, z); put('light_stand', x, z, (dx, dz), y - .05, kind='solid', r=3.7, col=CON_C); put('light_base', x, z, (dx, dz), y + .16, kind='solid', r=1.1, col=STEEL_C); put('light_drum', x, z, (dx, dz), y + 2.36, kind='solid', r=.9, hp=60, col=STEEL_C)
        for q in self.loose:
            m, x, z, d = q[:4]; k = LOOSE[m]; put(m, x, z, d or (0, 1), **k)
            if m == 'range_post': put('range_tube', x, z, d or (0, 1), G(x, z) + 1.2, kind='solid', r=.8, hp=70, col=STEEL_C)
        for a, b in self.wire:                                                                 # 鐵絲網：沿折線一段一段接
            L = math.hypot(b[0] - a[0], b[1] - a[1]); n = max(1, round(L / 6.0)); dx, dz = (b[0] - a[0]) / L, (b[1] - a[1]) / L
            for i in range(n):
                cx, cz = a[0] + dx * L * (i + .5) / n, a[1] + dz * L * (i + .5) / n; thing('obstacles/wire_a', cx, cz, -math.atan2(dz, dx), kind='wire', r=0, hp=35, col=0x5d5a52, tilt=1, seg=[round(v, 2) for v in (cx - dx * 3, cz - dz * 3, cx + dx * 3, cz + dz * 3)])

LOOSE = {'range_post': dict(kind='solid', r=3.5, col=CON_C), 'water_tower': dict(kind='solid', r=2.6, col=WOOD_C), 'shell_stack': dict(kind='solid', r=2.4, hp=120, col=WOOD_C, more=dict(boom=[7, 120])), 'cable_well': dict(kind='solid', r=1.2, hp=140, col=CON_C)}

def window(X, Z, x, z, r):
    i, j = int(x - X[0, 0] + .5), int(z - Z[0, 0] + .5); return slice(max(0, j - r), j + r + 1), slice(max(0, i - r), i + r + 1)
def dense(p, step):
    out = []
    for (ax, az), (bx, bz) in zip(p, p[1:]):
        n = max(1, round(math.hypot(bx - ax, bz - az) / step)); out += [(ax + (bx - ax) * i / n, az + (bz - az) * i / n) for i in range(n)]
    return out + [p[-1]]

S_, N_ = (0, 1), (0, -1)          # 門朝陸地、朝海
# 瓦勒岬砲台。砲在 (-570, -770)、(-510, -752) 朝外海，(-340, -748)、(-348, -692) 朝海灣，指揮所在 (-440, -735)（plan.py）
CAPE = Site('海岸砲台配套',
    houses=[('ammo_607', -565, -715, S_), ('shelter_622', -509, -711, S_), ('shelter_twin', -541, -741, (-.6, .8)), ('shelter_twin', -606, -752, (-.95, .3)),
            ('ammo_607', -398, -706.5, S_), ('shelter_twin', -355, -719, (-1, .1)), ('radio_room', -426, -711, S_),
            ('power_183', -487, -664, (1, 0)), ('kitchen_645', -428, -668, (-1, -.12)), ('water_646', -442, -640, (-.9, -.45)),
            ('light_277', -634, -786, N_), ('light_277', -322, -660, (1, -.12))],
    trenches=[dict(p=[(-592, -742), (-588, -724), (-578, -712.5), (-552, -712.5), (-536, -718), (-524, -708.5), (-498, -708.5), (-486, -712), (-478, -706)], b=1), dict(p=[(-533, -725), (-536, -718)]),
              dict(p=[(-611, -752), (-603, -735), (-588, -724)]), dict(p=[(-533, -725), (-546, -737)]),
              dict(p=[(-457, -704), (-446, -709), (-426, -708.5), (-412, -704), (-386, -704), (-374, -712), (-368.6, -726)], a=1), dict(p=[(-383, -696), (-386, -704)]), dict(p=[(-374, -712), (-358, -719)]),
              dict(p=[(-484.6, -662), (-484, -647)], b=1), dict(p=[(-430.4, -668), (-432, -652)], b=1), dict(p=[(-630, -790), (-617, -787)], b=1), dict(p=[(-315, -664), (-316, -679)], b=1)],
    area=[(-652, -636), (-560, -624), (-482, -612), (-432, -612), (-374, -606), (-316, -622), (-294, -700), (-298, -806), (-480, -832), (-660, -832)],
    tracks=[[(-467, -712), (-478, -701.5), (-500, -700.5), (-546, -704), (-572, -706)], [(-463, -697), (-440, -699.5), (-392, -699)], [(-452, -660), (-470, -653), (-484, -647), (-482, -638)]],
    paths=[[(-450, -655), (-432, -652), (-405, -658), (-360, -664), (-338, -674), (-316, -680)], [(-484, -647), (-560, -664), (-588, -684)], [(-470, -720), (-473, -743), (-456, -770), (-432, -781)], [(-473, -743), (-486, -775), (-500, -796)], [(-470, -722), (-448, -727)], [(-572, -706), (-600, -712), (-616, -718)], [(-617, -787), (-613, -768), (-611, -756)]],
    loose=[('range_post', -474, -748, (0, -1)), ('water_tower', -588, -690, (0, -1)), ('shell_stack', -545, -775, (0, 1)), ('shell_stack', -484, -758, (0, 1)), ('shell_stack', -365, -757, (-1, 0)), ('shell_stack', -372, -681, (-1, 0)), ('shell_stack', -480, -636, (1, 0)),
           ('cable_well', -505, -690, (0, 1)), ('cable_well', -451, -695, (0, 1)), ('cable_well', -412, -745, (0, 1)), ('cable_well', -385, -735, (1, 0))],
    lights=[(-632.3, -797.4, 0, 1), (-310.5, -659.7, -1, .12)],
    wire=[((-650, -646), (-560, -634)), ((-560, -634), (-482, -622)), ((-650, -638), (-558, -626)), ((-558, -626), (-482, -614)), ((-430, -622), (-375, -616)), ((-375, -616), (-318, -632)), ((-432, -614), (-374, -608)), ((-374, -608), (-318, -624))])
# 觀測所一：中谷口東側崖頂 (-70, -590)
POST_A = Site('崖頂觀測所配套', houses=[('radio_room', -84, -548, S_), ('engine_283', -108, -566, (1, .1))], trenches=[dict(p=[(-79.5, -560), (-74.5, -552), (-75.5, -544.5), (-68, -538)], b=1), dict(p=[(-75.5, -544.5), (-92, -544.5), (-97, -553), (-104, -563)])], area=[(-134, -510), (-104, -504), (-72, -506), (-58, -560), (-80, -606), (-134, -606)],
    paths=[[(-82, -578), (-94, -585)], [(-68, -538), (-74, -530), (-90, -522)]],
    loose=[('range_post', -98, -588, (0, -1)), ('cable_well', -74, -532, (0, 1))], wire=[((-130, -514), (-104, -508)), ((-104, -508), (-74, -510))])
# 觀測所二：西岸高地的觀測岬 (566, -716)
POST_B = Site('觀測岬配套', houses=[('radio_room', 552, -668, S_), ('engine_283', 590, -684, (-1, .1)), ('shelter_twin', 532, -690, S_)], trenches=[dict(p=[(556.5, -686), (545, -679), (532, -686.5), (522, -682)], b=1), dict(p=[(556.5, -686), (568, -679), (584, -684)]), dict(p=[(568, -679), (566, -664), (552, -664), (542, -658)], b=1)], area=[(512, -644), (530, -636), (560, -630), (600, -636), (612, -668), (604, -712), (580, -728), (530, -728), (512, -712)],
    paths=[[(522, -682), (521, -692), (538, -708)], [(542, -658), (532, -652)]],
    loose=[('range_post', 540, -712, (0, -1)), ('shell_stack', 520, -696, (0, 1)), ('cable_well', 578, -672, (0, 1))], wire=[((530, -640), (560, -634)), ((560, -634), (596, -640)), ((596, -640), (608, -668))])
SITES = [CAPE, POST_A, POST_B]
