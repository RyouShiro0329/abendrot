# 列車砲陣地的配套設施：放在哪裡、為什麼放那裡（主人 2026-12-27：「列車炮那個轉的臺，周圍需要的配套設施可以也一起做進去」）。
# 由 build_map.py 引用；轉車台的位置在 plan.py（TURNTABLE），這裡全部用「以轉車台為中心」的座標寫，轉車台搬家時整座陣地跟著走。
#   (u, v)：原點是轉車台中心，u 順著支線往砲車開進來的那一頭（西），v 是支線的北側。南側是往遠砲兵陣地的土路，不放東西。
#   極座標 P(角度, 半徑)：角度從 u 往 v 量，90 度是正北側。
# 模型由 tools/blender/gunsite.py 產生。依據與各設施的功能寫在那個檔頭。
#
# 動線：彈體庫、裝藥庫（分開 31 公尺，中間隔土堤：一座殉爆不會帶走另一座）→ 各自的窄軌 → 環形送彈軌（砲口朝南打灘頭時，砲尾就在這一側）→ 吊臂換到砲尾。
# 空間：砲車長 22 公尺連同鋼梁一起轉，轉動範圍（半徑 13）再加 2 公尺以內不能有高過軌面的東西，所以有體積的都在半徑 17 公尺以外；
#   設施之間至少留 4 公尺，座機（半徑 1.5）走得過去，也不會走進死角。
import math
import numpy as np

CLEAR = 2.0                  # 轉動範圍外再淨空幾公尺（build_map.py 的檢查也用這個數字）
RING = 15.9                  # 環形送彈軌的半徑
ARC = (22, 158)              # 環形送彈軌從幾度到幾度（兩頭離支線的鐵軌至少四公尺）
SPUR = (60, 120)             # 兩條窄軌的方向：彈體庫、裝藥庫
STORE = 31.0                 # 庫房中心的半徑
GAUGE = .3                   # 窄軌的半軌距（六十公分軌）
GRP = '列車砲陣地'
CON_C, STEEL_C, WOOD_C, SAND_C, NET_C = 0x9d9785, 0x4d5a4a, 0x5d4a36, 0xa8976c, 0x5f6e3a

class Site:
    def __init__(self, x, z, tx, tz):
        """x, z：轉車台中心；tx, tz：支線往外（往砲車開進來那一頭）的方向"""
        L = math.hypot(tx, tz); self.c = (float(x), float(z)); self.U = (tx / L, tz / L)
        self.V = (-self.U[1], self.U[0]) if self.U[0] > 0 else (self.U[1], -self.U[0])          # 北側
    def w(self, u, v): return self.c[0] + self.U[0] * u + self.V[0] * v, self.c[1] + self.U[1] * u + self.V[1] * v
    def polar(self, deg, r): return r * math.cos(math.radians(deg)), r * math.sin(math.radians(deg))
    def dir(self, du, dv): return self.U[0] * du + self.V[0] * dv, self.U[1] * du + self.V[1] * dv
    def door(self, du, dv):
        """建築的門（模型的 -z）朝 (du, dv) 時的 yaw"""
        x, z = self.dir(du, dv); return math.atan2(-x, -z)
    def along(self, du, dv):
        """長邊沿模型 x 的東西，讓 +x 朝 (du, dv) 時的 yaw"""
        x, z = self.dir(du, dv); return -math.atan2(z, x)
    def local(self, X, Z):
        dx, dz = X - self.c[0], Z - self.c[1]; return dx * self.U[0] + dz * self.U[1], dx * self.V[0] + dz * self.V[1]

    # ---------- 單位（用現成的種類）----------
    def groups(self):
        """柴油發電機房：打掉之後轉車台只剩砲車自己帶的小發電機，轉得很慢（scripts/battle/ai/rail_gun.gd）。防空砲位在北邊的高處，管整座陣地上空。"""
        def A(u, uv, d): return dict(u=u, band='abs', p=tuple(round(q, 2) for q in self.w(*uv)), dir=self.dir(*d))
        return [dict(n='列車砲陣地發電機', hit='轉台供電', units=[A('emp_battgen', GEN, (0, 1))]),
                dict(n='列車砲陣地防空', units=[A('emp_fv38', FLAK, (0, -1))])]

    # ---------- 地形 ----------
    def pads(self, X, Z):
        """離整平的地坪多遠（公尺）：庫房、吊臂、配電房、指揮掩體、發電機都和轉車台同一個高度，窄軌與電纜才接得平"""
        u, v = self.local(X, Z); rect = lambda a, b, cu, cv, hu, hv: np.hypot(np.maximum(np.abs(a - cu) - hu, 0), np.maximum(np.abs(b - cv) - hv, 0))
        d = np.maximum(np.hypot(u, v) - np.where(v > 2, 18.6, 16.0), 0)                          # 南側不動：再出去就是土路
        for deg in SPUR:                                                                       # 兩條窄軌與庫房前的卸貨坪
            c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); a, b = u * c + v * s, -u * s + v * c
            d = np.minimum(d, rect(a, b, 24.0, 0, 10.5, 5.4))
        d = np.minimum(d, rect(u, v, 0, 25, 4.6, 13.5)); d = np.minimum(d, np.maximum(np.hypot(u - GEN[0], v - GEN[1]) - 7.5, 0))
        d = np.minimum(d, rect(u, v, -21, 10, 6, 5)); d = np.minimum(d, rect(u, v, 27.4, 6.4, 11.0, 2.6))      # 往發電機的通道；備用砲管架（在支線旁邊，同一個高度）
        return d
    def banks(self, X, Z):
        """防爆土堤：兩座庫房和中間的吊臂、配電房之間各一道，高 1.9 公尺。回傳每一格的堤高（沒有堤的地方是負的）。一比二的坡，座機走得上去"""
        u, v = self.local(X, Z); out = np.full(X.shape, -9.0)
        for s in (-1, 1):
            t = np.clip((v - 28.5) / 6.0, 0, 1); d = np.hypot(u - s * (9.4 + .4 * t), v - 28.5 - 6.0 * t)
            out = np.maximum(out, 1.9 - .55 * np.maximum(d - .7, 0))
        return out
    def ground(self, X, Z):
        """地表：(混凝土, 碎石, 草地)。混凝土＝轉車台的圓盤、庫房前與吊臂旁的卸貨坪；碎石＝車輛與台車走的地方；其餘動過土的田改回草地。"""
        u, v = self.local(X, Z); r = np.hypot(u, v); con = r < 14.2; grav = r < np.where(v > 2, 18.2, 16.2); keep = self.pads(X, Z) < 7
        for deg in SPUR:
            c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); a, b = u * c + v * s, -u * s + v * c
            con |= (np.abs(b) < 3.9) & (a > 17.5) & (a < 28); grav |= (np.abs(b) < 4.6) & (a > 14) & (a < 28)
        con |= (np.abs(u) < 3.6) & (v > 16.8) & (v < 31.5); grav |= (np.abs(u) < 4.4) & (v > 14) & (v < 34)
        grav |= (np.hypot(u - GEN[0], v - GEN[1]) < 6.5) | ((np.abs(u + 21) < 6) & (np.abs(v - 10) < 3.4)) | ((np.abs(u - 27.4) < 10.6) & (np.abs(v - 6.4) < 2.2))
        return con, grav & ~con, keep & ~grav & ~con

    # ---------- 有體積的設施 ----------
    def props(self, thing):
        """thing(模型, x, z, yaw, kind, r, hp…)。hit＝打掉有效果（theater.gd），boom＝打掉會殉爆（範圍, 傷害），ruin＝打掉後換成哪個模型"""
        def put(m, u, v, yaw, **k): thing('gunsite/' + m, *self.w(u, v), yaw, grp=GRP, level=1, **k)
        for deg, m, hit in ((SPUR[0], 'shell_magazine', '列車砲彈體'), (SPUR[1], 'charge_magazine', '列車砲裝藥')):
            u, v = self.polar(deg, STORE); put(m, u, v, self.door(-u, -v), kind='solid', r=5.4, hp=700, col=CON_C, hit=hit, more=dict(boom=[16, 230], ruin='gunsite/magazine_ruin'))
        for deg, m, net, flip in ((SPUR[0], 'shell_cart', 'camo_net_a', 0), (SPUR[1], 'charge_cart', 'camo_net_b', 1)):
            u, v = self.polar(deg, 21.8); put(net, u, v, self.door(-u, -v), kind='solid', r=3.6, hp=60, col=NET_C); put(m, u, v, self.door(-u, -v), kind='solid', r=.9, hp=90, col=STEEL_C)
        put('jib_crane', 0, 17.6, self.along(1, 0), kind='solid', r=1.2, col=STEEL_C)
        put('drive_house', -.4, 26.0, self.door(0, -1), kind='solid', r=3.5, col=CON_C)
        put('fire_control', 0, 37.4, self.door(0, -1), kind='solid', r=5.0, col=CON_C)
        put('spare_barrel', 27.4, 6.4, self.along(1, 0), kind='solid', r=4.0, col=STEEL_C)
        for u, v, du, dv in LAMPS: put('lamp_post', u, v, self.door(du, dv), kind='tree', r=.25, hp=30, col=STEEL_C)
        for u, v, du, dv in BAGS: self.line(thing, 'gunsite/sandbags', u, v, du, dv, 4.0, kind='sand', hp=220, col=SAND_C, grp=GRP, level=1)
        for u, v, du, dv in WIRE: self.line(thing, 'obstacles/wire_a', u, v, du, dv, 6.0, kind='wire', hp=35, col=0x5d5a52, tilt=1)
    def line(self, thing, model, u, v, du, dv, L, **k):
        """線狀的障礙（沙包牆、鐵絲網）：中心 (u, v)、方向 (du, dv)、長 L"""
        q = math.hypot(du, dv); du, dv = du / q * L / 2, dv / q * L / 2
        seg = [round(float(t), 2) for p in ((u - du, v - dv), (u + du, v + dv)) for t in self.w(*p)]
        thing(model, *self.w(u, v), self.along(du, dv), r=0, seg=seg, **k)

    # ---------- 貼地的網格：窄軌、轉盤、電纜溝蓋板 ----------
    def flats(self, y, quad, add_mesh):
        """y：地坪高度。全部低於 0.32（轉車台的軌面），砲車從上面掃過去不會碰到"""
        SHINE, RUST, WOOD, CON, CON2, IRON = (.66, .67, .65), (.36, .25, .185), (.31, .245, .18), (.6, .585, .53), (.52, .505, .455), (.33, .335, .315)
        pt = lambda u, v, h: (self.w(u, v)[0], y + h, self.w(u, v)[1])
        def slab(tris, c, a, ha, hb, h0, h1, col, gid, kind):
            """矩形薄塊：中心 c、長軸方向 a（度）、半長 ha、半寬 hb、高 h0～h1；只做看得到的頂面與四邊"""
            e = (math.cos(math.radians(a)), math.sin(math.radians(a))); f = (-e[1], e[0]); q = lambda i, j, h: pt(c[0] + e[0] * ha * i + f[0] * hb * j, c[1] + e[1] * ha * i + f[1] * hb * j, h)
            for F in ([q(-1, -1, h1), q(1, -1, h1), q(1, 1, h1), q(-1, 1, h1)], [q(-1, -1, h0), q(1, -1, h0), q(1, -1, h1), q(-1, -1, h1)], [q(1, 1, h0), q(-1, 1, h0), q(-1, 1, h1), q(1, 1, h1)], [q(1, -1, h0), q(1, 1, h0), q(1, 1, h1), q(1, -1, h1)], [q(-1, 1, h0), q(-1, -1, h0), q(-1, -1, h1), q(-1, 1, h1)]):
                self.out(tris, F, quad, col, gid, kind, (*pt(c[0], c[1], h0),))
        tris = []; rail = lambda c, a, ha: (slab(tris, c, a, ha, .05, .05, .13, RUST, 41, 0), slab(tris, c, a, ha, .035, .12, .15, SHINE, 40, 0))
        n = round((ARC[1] - ARC[0]) / 4); st = math.radians((ARC[1] - ARC[0]) / n)
        for k in range(n):                                                                     # 環形送彈軌
            a = ARC[0] + (k + .5) * (ARC[1] - ARC[0]) / n
            for s in (-1, 1): rail(self.polar(a, RING + s * GAUGE), a + 90, (RING + s * GAUGE) * math.tan(st / 2) + .01)
        n = round(math.radians(ARC[1] - ARC[0]) * RING / .8)
        for k in range(n + 1): a = ARC[0] + k * (ARC[1] - ARC[0]) / n; slab(tris, self.polar(a, RING), a, .55, .09, 0, .06, WOOD, 90, 5)
        for a in ARC: slab(tris, self.polar(a, RING), a, .6, .12, 0, .3, IRON, 42, 0)             # 兩頭的車擋：也低於軌面
        door = STORE - 4.3
        for a in SPUR:
            m_ = (RING + 1.0 + door) / 2; h_ = (door - RING - 1.0) / 2; c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            for o in (-GAUGE, GAUGE): rail((c * m_ - s * o, s * m_ + c * o), a, h_)
            for k in range(round(h_ * 2 / .8)): slab(tris, self.polar(a, RING + 1.4 + k * .8), a, .09, .55, 0, .06, WOOD, 90, 5)
            for k in range(12): b = k * 30; slab(tris, tuple(p + q for p, q in zip(self.polar(a, RING), self.polar(b, .52))), b, .52, .29, .02, .155, IRON, 43 + k % 2, 0)      # 小轉盤：台車在這裡從直線轉上環形軌
        add_mesh(tris, pt(0, RING, 0), bare=1)
        tris = []                                                                              # 電纜溝：發電機 → 配電房 → 轉車台邊，蓋一片一片的水泥板
        for (ua, va), (ub, vb) in CABLE:
            L = math.hypot(ub - ua, vb - va); a = math.degrees(math.atan2(vb - va, ub - ua)); n = max(1, round(L / 1.1))
            for k in range(n): t = (k + .5) / n; slab(tris, (ua + (ub - ua) * t, va + (vb - va) * t), a, L / n / 2 - .04, .34, 0, .07, CON if k % 3 else CON2, 30, 5)
        add_mesh(tris, pt(-8, 19, 0), bare=1)
    @staticmethod
    def out(tris, F, quad, col, gid, kind, base):
        """四邊形的正面朝外：頂面朝上，側面背向薄塊中心"""
        n = np.cross(np.subtract(F[1], F[0]), np.subtract(F[2], F[0])); o = np.mean(F, 0) - np.array(base)
        if float(np.dot(n, o)) < 0: F = F[::-1]
        quad(tris, *F, col, gid, kind)

GEN = (-28.0, 14.0)          # 發電機房：離兩座庫房最遠的一側，不會被殉爆波及
FLAK = (34.0, 36.0)
# (u, v, 朝向 du, dv)
LAMPS = [(16.6, 8.0, -.6, .8), (-16.9, 8.0, .6, .8), (4.4, 25.0, .2, -1), (-4.4, 25.0, -.2, -1)]
BAGS = [(4.1, 31.8, 1, 0), (-4.1, 31.8, 1, 0)]      # 中間留四公尺多，座機（寬三公尺）走得進指揮掩體前面也走得出來
WIRE = [(u, 47.0, 1, 0) for u in (-21, -15, -3, 3, 15, 21)] + [(-33.5, 32, .35, 1), (-31.4, 38, .35, 1), (-40.0, 20, .2, 1), (-28.5, 43.5, .8, .6)]
# 電纜溝：從發電機房出來，貼著環形送彈軌外側（半徑 17.5，全是整平的地）繞到配電房和轉車台邊；直接切過去會鑽進兩塊坪中間的土坡
_ARC = [(17.5 * math.cos(math.radians(a)), 17.5 * math.sin(math.radians(a))) for a in (145, 133, 121, 109, 97)]
CABLE = [((-24.2, 14.0), _ARC[0]), *zip(_ARC, _ARC[1:]), (_ARC[-1], (-1.4, 17.4)), ((-1.4, 24.2), (-1.4, 14.3))]
