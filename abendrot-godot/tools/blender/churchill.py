# 英軍邱吉爾 Mk VII 步兵戰車（75 公厘砲，A22F），1944 年 6 月諾曼第、剛開下登陸艇的樣子。工具在 churchill_kit.py。
# 用法：blender --background --python abendrot-godot/tools/blender/churchill.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 尺寸根據：
#   長 24 呎 5 吋（7.44 公尺）、寬 11 呎 4 吋（3.45 公尺，含兩側進氣箱）、高約 9 呎（2.74 公尺，到指揮塔潛望鏡）：Mk VII 比舊型寬、砲塔也高。
#     （History of War 把 Mk VII 的寬和高兩欄寫反了，它的 Mk VI 也是；常見的 3.25 公尺是 Mk III～VI 的寬度）
#   兩條履帶外緣寬 9 呎 1 吋（2.77）、每側 72 節、節距 7.96 吋（0.202）、每側 11 個 10 吋路輪、砲塔滾珠座圈 58 吋半（1.49）、
#     俯仰 -12.5～+20 度：AFV Weapons Profile 01（B. T. White）的規格表。
#   各部位的位置照帝國戰爭博物館的 Mk VII 正側面照、四視圖（the-blueprints.com 44933、2971）與巴約諾曼第戰役紀念館的實車照片量出來。
# 表面的東西怎麼排，看實車近拍：
#   博文頓戰車博物館的 Mk VII：車首的圓形駕駛窗、機槍座八顆螺栓、潛望鏡罩、砲塔窗口與同軸機槍、護板的防滑條與螺栓片、側面的帆布旗筒
#     https://www.historyofwar.org/Pictures/pictures_churchill_VII_guns.html 、…_turret_left.html 、…_front.html
#   加拿大的鱷魚式（Mk VII 車體）：圓形側門的兩條三螺栓鉸鏈、焊道、懸吊的托架與彈簧、排氣管的方形法蘭、引擎蓋的把手與鉸鏈、履帶板的形狀
#     https://www.net-maquettes.com/pictures/churchill-crocodile-vol
#   Maple Leaf Up 的 Mk VII：砲塔頂、指揮塔蛤殼式艙蓋（內側是皮墊）、從艙口往下看的內部、兩支天線座
#     https://losthistory.net/mapleleafup/vehicles/cac/churchill.html 與 churchill2.html
# 早期的 Mk VII 砲塔底下有一圈外張的裙邊、砲口窗兩側還沒有鼓起來的「臉頰」；1944 年 6 月的車用早期的樣子（巴約那台也是）。
# 車尾的步兵電話盒：Doyle《The Churchill Tank: A Visual History》（2010）的 Mk VII 圖說。可拋式副油箱：規格表有列，但沒找到 1944 年 6 月 Mk VII 掛著它的照片，不做。
# 前段履帶護板拆掉、只留中段和後段：護板本來就分段可拆，加拿大檔案館 1944 年 6 月諾曼第的照片（MIKAN 5514351）就是這樣，翹起的履帶才看得到。
# 砲塔的零件以座圈中心為原點，主砲以耳軸為原點，車體機槍以球座為原點，其他以車體正中央的地面為原點。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ships_kit                                    # 只借 trim（拿掉埋在別的零件裡、看不到的面）
from churchill_kit import *

# SCC 15 橄欖綠：深綠偏褐、低彩度，比雪曼的橄欖褐暖一點
BODY = rgb(0x5c6144); BODY_D, BODY_L, FADE = rgb(0x454936), rgb(0x6f7255), rgb(0x7d7d60)
GAP, BLACK = rgb(0x24251d), rgb(0x151513)
MUD, WET = rgb(0x8f7a59), rgb(0x5d4d39)              # 乾掉的泥沙、還濕的泥
TRK, SHOE, WORN = rgb(0x35302b), rgb(0x5f5145), rgb(0x8d877c)       # 履帶的底、履帶板、磨亮的鋼
IRON, RUSTY, BURNT = rgb(0x4b4a46), rgb(0x7a5034), rgb(0x7d5138)
TARP, STRAP, NET, LEATHER, PAD = rgb(0x94855d), rgb(0x6d6243), rgb(0x4f5a3a), rgb(0x7a4a2c), rgb(0xb5794a)
ASH, CRATE, BRASS, TINNY = rgb(0xa87c4a), rgb(0x8d7347), rgb(0xb9943f), rgb(0x8c897b)            # 木柄、木箱、黃銅、馬口鐵
SHEET = rgb(0x7f8272)                                # 涉水風道的薄鋼板：只上了一層灰綠底漆
GLASS, RED, SILVER, CREAM = rgb(0x9cc3c6), rgb(0xa83a2c), rgb(0x86897f), rgb(0xb9b08d)           # 鏡面、紅漆、車內的銀漆、無線電的面板

# ---- 主要尺寸 ----
ROOF = 1.62                                          # 車體頂
TUR = (0., 1.68, .18)                                # 砲塔座圈中心（座圈平面）
GUN = (0., .36, .78)                                 # 耳軸（以座圈中心為原點）
MG = (.31, 1.33, 2.10)                               # 車體機槍球座
MUZZLE = 1.99                                        # 耳軸到砲口
CUP = (.42, -.41); HOLE = .26                        # 車長指揮塔中心（以座圈中心為原點）、艙口的半徑
FLOOR = -.46                                         # 砲塔吊籃的地板（以座圈平面為 0）
WHEELS = [(2.52, .446)] + [(1.92 - .4834 * i, .27) for i in range(9)] + [(-2.59, .434)]     # 路輪 (z, y)：頭尾兩個翹起來
IDLER, SPROCKET = (3.08, 1.15), (-3.0, 1.10)         # 前惰輪、後驅動輪
IN, OUT = .825, 1.385                                # 履帶內外緣

def shade_of(c, up=.09, down=.10):
    """同一片板子：朝上的面曬淡、朝下的面偏暗"""
    return lambda p, n: tone(c, up * max(0, n[1]) - down * max(0, -n[1]))

def link(f, w=.56, lite=False):
    """一節錳鋼履帶板：f 的 a 沿著寬度、b 沿著履帶、h 朝外。回傳 (著地齒, 兩塊板身, 內側的導齒)。
    著地齒中間高、兩端往後掃，一片搭一片（實車近照）"""
    st = [(-.5, .055, .03), (-.3, .015, .06), (.3, .015, .06), (.5, .055, .03)] if not lite else [(-.5, .03, .045), (.5, .03, .045)]
    vs = [f(x * w, b + s, h) for x, s, t in st for b, h in ((.02, .012), (.066, t + .012), (.135, .012))]; k = len(st)
    tooth = (vs, [[i * 3 + j, i * 3 + (j + 1) % 3, (i + 1) * 3 + (j + 1) % 3, (i + 1) * 3 + j] for i in range(k - 1) for j in range(3)] + [[0, 1, 2], [(k - 1) * 3 + j for j in range(3)]])
    box8 = lambda a0, a1, b0, b1, h0, h1, t=0.: ([f(a, b, h) for h, q in ((h0, 0.), (h1, t)) for a, b in ((a0 + q, b0 + q), (a1 - q, b0 + q), (a1 - q, b1 - q), (a0 + q, b1 - q))], [[0, 1, 2, 3], [4, 5, 6, 7]] + [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)])
    pads = [box8(-.19 * w / .56, .19 * w / .56, .142, .194, .01, .034, .008)]
    horn = box8(-.04, .04, .06, .15, -.09, -.02) if lite else ([f(a, b, h) for a, b, h in ((-.045, .05, -.02), (.045, .05, -.02), (.045, .16, -.02), (-.045, .16, -.02), (0, .085, -.09), (0, .125, -.09))], [[0, 1, 2, 3], [0, 1, 4], [1, 2, 5, 4], [2, 3, 5], [3, 0, 4, 5]])
    return tooth, pads, horn

def spare(m, f, n=1, step=.19):
    """掛著的備用履帶板：f 的 a 沿著板子的寬、b 沿著排列的方向，後面有橫擔、兩端有螺栓"""
    for i in range(n):
        g = f.at(0, (i - n / 2) * step + .02); t, p, _ = link(g, .5)
        slab(m, g, rect(-.2, .2, .02, .175), -.01, .02, tone(SHOE, -.25), STL, 0); many(m, [t], tone(SHOE, .12 * (i % 2)), STL, 25)
        slab(m, g, rect(-.16, .16, .14, .172), .016, .034, WORN, STL, 0)
    for a in (-.225, .225): slab(m, f, rect(a - .014, a + .014, -n / 2 * step - .03, n / 2 * step + .05), -.012, .012, BODY_D, PLAIN, .005); bolts(m, f, [(a, -n / 2 * step - .012), (a, n / 2 * step + .032)], .012, .013, .016, IRON)

def fillet(corners):
    """圓角多邊形：corners＝[(x, z, 圓角半徑, 切幾段)…]"""
    out = []; n = len(corners)
    for i, (x, z, r, k) in enumerate(corners):
        p = V((x, z, 0)); a = (V((*corners[i - 1][:2], 0)) - p); b = (V((*corners[(i + 1) % n][:2], 0)) - p); h = a.angle(b) / 2; a.normalize(); b.normalize(); d = r / math.tan(h); c = p + (a + b).normalized() * (r / math.sin(h)); k = max(1, k); s = p + a * d - c; e = p + b * d - c
        for j in range(k + 1): q = c + (s * (1 - j / k) + e * (j / k)).normalized() * r if r else p; out.append((q.x, q.y))
    return out

# ---- 砲塔 ----
PLAN = fillet([(.81, .97, .27, 3), (-.80, .97, .27, 3), (-.94, -.22, .7, 1), (-.80, -1.16, .22, 2), (.60, -1.16, .3, 1), (1.0, -.52, .42, 2), (.94, -.02, .8, 1)])
def lid_y(z): return .82 if z < .05 else .82 - .17 * (z - .05) / .92                                          # 車頂前半段往前斜下去

def turret(name, m=None, burnt=False):
    m = m or Part(name); rnd = random.Random(5); T = TOP()
    ring = lambda k, y: [(x * k, y(z) if callable(y) else y, z * k) for x, z in PLAN]
    # 鑄造的側壁：底下一圈外張的裙邊；裡面挖空，正面開砲口窗，車頂開車長艙口
    shell = solid_of(lambda q: rings(q, [ring(1.055, .0), ring(1.05, .055), ring(1.004, .15), ring(.985, lambda z: lid_y(z) * .72), ring(.965, lambda z: lid_y(z) - .035), ring(.945, lid_y)], BODY, PLAIN, 180))
    room = solid_of(lambda q: rings(q, [ring(.86, -.2), ring(.86, lambda z: lid_y(z) - .055)], BODY, PLAIN, 180))
    WIN = fillet([(-.27, -.17, .05, 2), (.31, -.17, .05, 2), (.31, .2, .07, 2), (-.27, .2, .07, 2)])
    win = solid_of(lambda q: rings(q, [[(x * k, GUN[1] + y * k, z) for x, y in WIN] for z, k in ((.5, .94), (.9, .94), (1.2, 1.18))], BODY, PLAIN, 180))
    well = solid_of(lambda q: turn(q, (CUP[0], .5, CUP[1]), (0, 1, 0), [(0, HOLE), (.8, HOLE)], BODY, n=16))
    def cast(p, n, deep):
        if deep: return BODY_D if p[2] > .75 and abs(p[0]) < .33 else tone(SILVER, -.25 + .2 * p[1])
        return tone(mix(BODY, FADE, max(0, min(1, (p[1] - .45) * 1.6)) * .45), .05 * noise.noise(V(p) * 3.1) - .10 * (p[1] < .1))
    with m.tie('turret'):
        carve(m, shell, [room, win, well], cast, PAINT, 38)
    with m.tie('roof'):
        # 車頂兩片焊接的裝甲板：前面斜的、後面平的（有車長艙口），四周一圈焊道
        g = T.at(0, .05, .82).tip(-math.atan(.17 / .92)); front = [(x * .915, z * .915) for x, z in PLAN if z * .915 > .06]; front = [(x, z - .05) for x, z in front]
        front.sort(key=lambda p: math.atan2(p[1] - .3, p[0])); ends = [(.88, .012), (-.872, .012)]
        slab(m, g, sorted(front + ends, key=lambda p: math.atan2(p[1] - .35, p[0])), -.02, .02, shade_of(mix(BODY, FADE, .55)), PLAIN, .012)
        back = sorted([(x * .915, z * .915) for x, z in PLAN if z * .915 < .02] + [(.88, .03), (-.872, .03)], key=lambda p: math.atan2(p[1] + .5, p[0]))
        plate = solid_of(lambda q: slab(q, T, back, .80, .842, BODY, PLAIN, .012, 180))
        carve(m, plate, [solid_of(lambda q: turn(q, (CUP[0], .5, CUP[1]), (0, 1, 0), [(0, HOLE + .006), (.8, HOLE + .006)], BODY, n=16))], lambda p, n, deep: BODY_D if deep else mix(BODY, FADE, .72), PLAIN, 20)
        bead(m, T, seam((-.86, .04), (.87, .04), 9), .838, .014, .012, BODY)
        bead(m, g, [(x * 1.018, z * 1.018) for x, z in sorted(front, key=lambda p: -math.atan2(p[1] - .3, p[0]))], -.006, .013, .014, tone(BODY, -.1))
        bead(m, T, [(x * 1.018, z * 1.018) for x, z in sorted(back[:], key=lambda p: math.atan2(p[1] + .5, p[0])) if z < 0], .816, .013, .014, tone(BODY, -.1), False)
    y = .84
    with m.tie('cupola'):
        # 指揮塔：焊在車頂的底圈、會轉的上圈（艙蓋掛在這上面）、八具潛望鏡，中間是真的洞
        o = (CUP[0], y, CUP[1]); up = (0, 1, 0)
        turn(m, o, up, [(.003, .45), (.03, .445), (.045, .40), (.075, .39), (.08, .365), (.125, .365), (.13, .385), (.15, .372), (.15, HOLE), (.003, HOLE)], [BODY_D, BODY, BODY_L, BODY_D, GAP, GAP, BODY, FADE, FADE, BODY_D], PLAIN, 16, 25, True)
        C = T.at(CUP[0], CUP[1], y)
        bolts(m, C, [(.423 * math.cos(a), .423 * math.sin(a)) for a in [i / 6 * math.tau for i in range(6)]], .036, .013, .013, IRON)
    with m.tie('scope'):
        for i in range(0, 8, 2 if m.lite else 1):
            a = (i + .5) / 8 * math.tau; f = C.spin(a - math.pi / 2).at(0, .345)          # b 往外
            slab(m, f, rect(-.07, .07, -.03, .046), .06, .135, BODY_L if i % 2 else BODY, PLAIN, .010)
            q = F(f(0, .046, .1), f.a, f.h, f.b); slab(m, q, rect(-.05, .05, -.02, .02), -.004, .006, GLASS, PLAIN, 0)
    # 裝填手的雙開艙門：門框、兩片門、四條帶狀鉸鏈、把手
    H = T.at(-.44, -.42, .842).spin(.28)
    with m.tie('loader'):
        slab(m, H, rect(-.29, .29, -.33, .33), -.01, .018, BODY_D, PLAIN, .008)
        for s, c in ((-1, BODY), (1, mix(BODY, FADE, .5))):
            slab(m, H, rect(-.255, .255, *(sorted((s * .008, s * .30)))), .012, .045, shade_of(c), PLAIN, .012)
            for a in (-.17, .17): slab(m, H, rect(a - .022, a + .022, *(sorted((s * .1, s * .33)))), .04, .056, BODY_L, PLAIN, .006); bolts(m, H, [(a, s * .13), (a, s * .2)], .056, .011, .008, IRON)
            turn(m, H(-.24, s * .318, .038), tuple(H.a), [(0, .018), (.48, .018)], BODY_D, PLAIN, 6)
            grip(m, H, 0, s * .06, .15, .085, .009, IRON)
    # 通風罩、兩具潛望鏡（馬蹄形座圈、可以轉的頭、擋雨的蓋）、兩吋煙幕彈發射器、瞄準用的前後照門
    def on(x, z): return F((x, lid_y(z) + .022, z), (1, 0, 0), V((0, -.17 / .92, 1)).normalized() if z > .05 else (0, 0, 1), V((0, 1, .185)).normalized() if z > .05 else (0, 1, 0))
    with m.tie('vent'):
        f = on(-.06, .36); turn(m, f(0, 0), tuple(f.h), [(-.01, .15), (.02, .15), (.03, .10), (.045, .14), (.075, .125), (.088, .06)], [BODY_D, BODY_D, GAP, BODY, FADE, FADE], PLAIN, 11, 40)
        bolts(m, f, [(.128 * math.cos(a), .128 * math.sin(a)) for a in (.4, 2., 3.5, 5.1)], .02, .012, .01, IRON)
    for x in (-.50, .52):
        with m.tie('scope'):
            f = on(x, .34).spin(.12 if x > 0 else -.1); turn(m, f(0, 0), tuple(f.h), [(-.01, .115), (.025, .11)], BODY_L, PLAIN, 10, 30)
            slab(m, f, fillet([(-.07, -.075, .0, 1), (.07, -.075, .0, 1), (.07, .055, .05, 1), (-.07, .055, .05, 1)]), .02, .105, BODY, PLAIN, .012)
            q = F(f(0, .056, .066), f.a, f.h, f.b); slab(m, q, rect(-.05, .05, -.022, .022), -.004, .008, GAP, PLAIN, 0); slab(m, q, rect(-.038, .038, -.013, .014), .004, .011, GLASS, PLAIN, 0)
            slab(m, f, rect(-.078, .078, -.08, .09), .102, .112, BODY_L, PLAIN, .004)
    with m.tie('vent'):
        f = on(-.63, .6); d = V((-.12, .62, .5)); turn(m, f(0, 0, -.02), (0, 1, .2), [(0, .075), (.03, .07)], BODY_D, PLAIN, 8, 30); turn(m, f(0, 0), tuple(d), [(0, .043), (.115, .043), (.12, .054), (.145, .054), (.145, .036), (.06, .033)], [IRON, IRON, WORN, WORN, BLACK, BLACK], STL, 8, 30)
        for x, z, h in () if m.lite else ((.55, .62, .085), (.5, .1, .06)): f = on(x, z); slab(m, F(f(0, 0), f.a, f.h, f.b), [(-.03, -.01), (.03, -.01), (.008, h), (-.008, h)], -.005, .005, RED if z > .5 else IRON, PLAIN, 0)
        if not m.lite: pipe(m, [on(.42, .52)(0, 0), on(.42, .52)(0, 0, .12), on(.62, .52)(0, 0, .12), on(.62, .52)(0, 0)], .008, IRON, STL, 4)       # 照門外面的護框
    # 吊環
    with m.tie('turret'):
        for x, z in ((-.7, .68), (.72, .66), (-.68, -.92), (.42, -1.0)):
            f = on(x, z).spin(math.atan2(z, x)); pipe(m, [f(0, -.05, -.02), f(0, -.045, .05), f(0, 0, .075), f(0, .045, .05), f(0, .05, -.02)], .015, IRON, STL, 3)
        # 側壁上緣一排小掛環（綁防水布、偽裝網用，實車近照看得到）
        for f, row in ((wall(-.91, -.18, -.82, .66, .655), (-.36, -.12, .12, .36)), (wall(.925, -.04, .835, .66, .635), (-.28, -.05, .18)), (FRONT(.945, -.02, .57), (-.45, -.15, .15, .45))): bolts(m, f, [(a, 0) for a in row], 0, .018, .022, IRON)
    # 兩支天線座：車頂右後方的 A 機（長天線）、中間後面的 B 機（短天線）
    with m.tie('aerial'):
        for x, z, L in ((-.62, -.88, 1.75), (.02, -.96, .62)):
            f = T.at(x, z, .84); turn(m, f(0, 0), (0, 1, 0), [(-.01, .07), (.02, .07), (.03, .045), (.09, .026), (.13, .02)], [BODY_D, BODY, BLACK, BLACK, IRON], PLAIN, 7, 30)
            if not burnt: pipe(m, [f(0, 0, .12), f(.0, -.02 * L, L * .5), f(.0, -.06 * L, L)], [.024, .021, .017], IRON, STL, 4)
    inside(m, burnt)
    bin_(m, burnt)
    if burnt: return m
    stowage(m)
    return m

def wall(x0, z0, x1, z1, y=0.):
    """砲塔側壁上兩點之間的面座標：a 沿著牆往前、b 往上、h 往外"""
    d = V((x1 - x0, 0, z1 - z0)).normalized(); n = V((d.z, 0, -d.x)); n = n if n.x * (x0 + x1) + n.z * (z0 + z1) > 0 else -n
    return F(((x0 + x1) / 2, y, (z0 + z1) / 2), d, (0, 1, 0), n)

def inside(m, burnt=False):
    """從艙口往下看得到的：吊籃地板與吊桿、砲手的皮座椅、車長的折椅、19 號無線電、彈架。照 Maple Leaf Up 從艙口往裡拍的照片"""
    with m.tie('inside'):
        turn(m, (0, FLOOR - .02, 0), (0, 1, 0), [(0, .64), (.02, .64)], tone(SILVER, -.45), PLAIN, 12); T = TOP(0, FLOOR, 0)
        for a in (.5, 2.2, 3.95, 5.0): pipe(m, [(.6 * math.cos(a), FLOOR, .6 * math.sin(a)), (.68 * math.cos(a), .02, .68 * math.sin(a))], .018, SILVER, STL, 4)
        turn(m, (0, -.035, 0), (0, 1, 0), [(0, .745), (.045, .745), (.045, .66), (0, .66)], IRON, STL, 14, 25, True)                                     # 座圈裡側的滾珠環，裙邊底下接著
        if burnt: return
        for s in (-.28, -.05, .2): slab(m, T, rect(s - .012, s + .012, -.4, .4), .0, .008, tone(SILVER, -.2), PLAIN, 0)
        turn(m, (.42, -.13, .08), (0, 1, 0), [(0, .13), (.02, .155), (.055, .15), (.07, .1)], LEATHER, CLOTH, 9, 50); pipe(m, [(.42, FLOOR, .08), (.42, -.12, .08)], .025, IRON, STL, 4)       # 砲手座
        slab(m, F((.44, .155, -.80), (1, 0, 0), (0, 1, 0), (0, 0, 1)), rect(-.14, .14, -.12, .14), 0, .05, LEATHER, CLOTH, .02)                              # 車長的椅背，折起來靠著後壁
        R = F((-.08, .42, -.93), (1, 0, 0), (0, 1, 0), (0, 0, 1)); slab(m, R, rect(-.3, .3, -.12, .12), 0, .17, tone(BODY, -.1), PLAIN, .01); slab(m, R, rect(-.275, .275, -.1, .1), .165, .178, CREAM, PLAIN, 0)   # 19 號無線電
        many(m, [stud(R, a, b, .176, r, .02, 5) for a, b, r in ((-.2, .03, .035), (-.09, .04, .028), (.02, .03, .04), (.15, .035, .045), (-.12, -.06, .018), (.08, -.06, .018))], [GAP, BLACK])
        pipe(m, [R(.24, -.05, .19), R(.38, -.12, .26), (.60, .1, -.6), (.72, .3, -.35)], .012, BRASS, PLAIN, 4)
        slab(m, wall(.84, -.4, .82, 0, .42), rect(-.1, .1, -.1, .1), -.14, -.05, SILVER, PLAIN, .008)
        B = TOP(-.44, FLOOR, -.12); slab(m, B, rect(-.15, .15, -.2, .2), 0, .27, tone(SILVER, -.3), PLAIN, .01)                                            # 彈架：一格一格，露出黃銅的藥筒底
        many(m, [stud(B, a, b, .268, .046, .012, 6, .9) for a in (-.095, 0, .095) for b in (-.135, 0, .135)], [BRASS, GAP, BRASS, BRASS, BRASS])

def bin_(m, burnt):
    """砲塔後面的置物箱：下緣斜切、補強肋、蓋子與扣件；上面綁帆布捲與偽裝網，背面綁圓鍬與十字鎬"""
    with m.tie('bin'):
        sec = [(-.46, .30), (-.36, .19), (.36, .19), (.46, .30), (.46, .69), (-.46, .69)]
        rings(m, [[(x * k, .44 + (y - .44) * k, z) for x, y in sec] for z, k in ((-1.12, 1), (-1.60, 1), (-1.615, .97))], lambda p, n: tone(BODY, -.12 if n[1] < -.3 else .03), PAINT, 20)
        for s in (-1, 1):
            f = SIDE(s, .46); slab(m, f, rect(-1.52, -1.22, .36, .62), -.002, .014, BODY_L, PLAIN, .008)
            slab(m, f, rect(-1.2, -1.06, .42, .56), -.004, .03, BODY_D, PLAIN, .008); bolts(m, f, [(-1.17, .45), (-1.17, .53), (-1.09, .45), (-1.09, .53)], .03, .012, .012, IRON)
        B = BACK(-1.615); 
        for a in (-.4, 0, .4): slab(m, B, rect(a - .022, a + .022, .22, .68), -.004, .02, BODY_D, PLAIN, .008)
        L = TOP(0, .69, -1.37); slab(m, L, rect(-.485, .485, -.275, .255), -.012, .032, shade_of(mix(BODY, FADE, .6)), PLAIN, .012)
        for a in (-.3, .3):
            hinge(m, L, a, .245, .12, .016, BODY); slab(m, B, rect(a - .03, a + .03, .60, .70), .0, .028, BODY_L, PLAIN, .006); turn(m, B(a - .028, .62, .03), (1, 0, 0), [(0, .012), (.056, .012)], WORN, STL, 5)
        for a in (-.16, .16): slab(m, L, rect(a - .018, a + .018, -.25, .23), .028, .042, BODY_D, PLAIN, .005)
    if burnt: return
    with m.tie('roll'):
        roll(m, (-.46, .82, -1.27), (.44, .82, -1.27), .095, TARP); roll(m, (-.40, .80, -1.47), (.38, .80, -1.47), .075, NET, True)
    with m.tie('tools'):
        B = BACK(-1.64); 
        pipe(m, [B(-.38, .30, .012), B(.18, .33, .012)], .016, ASH, WD, 6); slab(m, B, [(.17, .27), (.26, .245), (.40, .29), (.41, .36), (.27, .40), (.17, .38)], .0, .02, WORN, STL, .006)       # 圓鍬
        slab(m, B, rect(-.42, -.37, .25, .35), 0, .024, ASH, WD, .008)
        pipe(m, [B(-.34, .52, .014), B(.36, .47, .014)], .017, ASH, WD, 6); pipe(m, [B(-.38, .68, .02), B(-.32, .56, .03), B(-.31, .48, .03), B(-.36, .37, .02)], [.004, .02, .02, .005], IRON, STL, 5)     # 十字鎬
        for a in (-.2, .12): slab(m, B, rect(a - .014, a + .014, .26, .60), .022, .036, STRAP, CLOTH, .004)

def roll(m, a, b, r, col, net=False):
    """捲起來的帆布或偽裝網：兩端看得到一圈一圈，綁兩三條帶子"""
    a, b = V(a), V(b); L = (b - a).length; d = tuple((b - a) / L); rnd = random.Random(int(r * 1000)); n = 8; k = 4
    turn(m, a, d, [(0, r * .55), (.012, r * .92)] + [(L * i / k, r * rnd.uniform(.93, 1.06)) for i in range(1, k)] + [(L - .012, r * .92), (L, r * .55)], [tone(col, -.35)] + [tone(col, rnd.uniform(-.14, .1)) if net else tone(col, rnd.uniform(-.05, .05)) for _ in range(k + 1)] + [tone(col, -.35)], CLOTH, n, 60)
    for t in (.2, .5, .8) if L > .7 else (.25, .75): turn(m, a + (b - a) * (t - .014), d, [(0, r * 1.09), (.028, r * 1.09)], STRAP, CLOTH, n, 40)

def stowage(m):
    """砲塔兩側掛的：右邊四片備用履帶板、鋼盔；左邊兩片履帶板、背包、帆布旗筒"""
    with m.tie('links'):
        spare(m, wall(-.885, -.30, -.80, .62, .42).at(-.02, 0, .035).spin(math.pi / 2), 4, .2)
        spare(m, wall(.955, -.1, .855, .72, .42).at(.13, 0, .035).spin(math.pi / 2), 2, .2)
    with m.tie('pack'):
        f = wall(.955, -.1, .87, .6, .5).at(-.32, 0, .03); slab(m, f, fillet([(-.13, -.15, .03, 1), (.13, -.15, .03, 1), (.13, .13, .04, 1), (-.13, .13, .04, 1)]), -.03, .085, TARP, CLOTH, .025, 40)
        slab(m, f, [(-.125, .0), (.125, .0), (.13, .14), (-.13, .14)], .07, .1, tone(TARP, .1), CLOTH, .012); 
        for a in (-.07, .07): slab(m, f, rect(a - .011, a + .011, -.06, .16), .094, .106, STRAP, CLOTH, .003); slab(m, f, rect(a - .016, a + .016, -.06, -.035), .1, .112, BRASS, PLAIN, 0)
        pipe(m, [f(-.08, .13, .02), f(-.05, .24, .015), f(.05, .24, .015), f(.08, .13, .02)], .009, STRAP, CLOTH, 4)
    with m.tie('pack'):                                                                                        # 右後方掛一頂英軍的淺盤鋼盔
        f = wall(-.915, -.28, -.83, -.86, .47); turn(m, f(-.02, 0, -.004), tuple(f.h), [(0, .152), (.016, .147), (.056, .10), (.095, .035)], [BODY_D, tone(BODY, .12), BODY, tone(BODY_L, .1)], PLAIN, 9, 40); pipe(m, [f(-.09, .10, .01), f(-.02, .21, .012), f(.05, .10, .01)], .009, STRAP, CLOTH, 3)
    with m.tie('flag'):
        a, b = V((.985, .74, -.74)), V((.80, .13, -1.0)); d = tuple((b - a).normalized()); L = (b - a).length; o = V((.05, 0, -.03))
        turn(m, a + o, d, [(0, .045), (.02, .063), (L * .5, .058), (L - .02, .062), (L, .045)], [tone(NET, -.2), tone(NET, .15), NET, tone(NET, .12), tone(NET, -.3)], CLOTH, 7, 50)
        for t in (.14, .82): turn(m, a + o + (b - a) * t, d, [(0, .072), (.03, .072)], BODY_L, PLAIN, 7, 40)

def leaf(m, f, s, pad=False):
    """車長艙蓋的一片：半圓形，f 的 b 朝外（鉸鏈那一邊）、原點在艙口中心。外面有倒角與把手，裡面是皮墊"""
    r = HOLE + .035; pts = [(-r + .012, .006)] + [(-r * math.cos(t), max(.006, r * math.sin(t))) for t in [math.pi * i / 8 for i in range(1, 8)]] + [(r - .012, .006)]
    slab(m, f, pts, 0, .035, shade_of(BODY if s < 0 else mix(BODY, FADE, .45)), PLAIN, .012, 20)
    slab(m, f, [(a * .74, .02 + b * .74) for a, b in pts], .03, .044, BODY_L, PLAIN, .008)
    grip(m, f, 0, .075, .14, .09, .009, IRON); bolts(m, f, [(-.15, .05), (.15, .05), (-.11, .17), (.11, .17)], .044, .011, .009, IRON)
    slab(m, f, [(a * .84, .025 + b * .84) for a, b in pts], -.03, .002, PAD, CLOTH, .0); 
    if pad:
        g = F(f(0, 0, 0), f.a, f.b, -f.h); slab(m, g, [(a * .82, .03 + b * .82) for a, b in pts], .026, .042, tone(PAD, .06), CLOTH, .012); slab(m, g, rect(-.17, .17, .12, .15), .036, .05, LEATHER, CLOTH, .004)

def hatch(name, m=None, angle=0.):
    """車長艙門：兩片半圓蓋子往左右掀開。鉸鏈、平衡彈簧、扣住蓋子的彎臂都掛在會轉的上圈"""
    m = m or Part(name); y = .84 + .152; C = TOP(CUP[0], y, CUP[1])
    for s in (-1, 1):
        f = F(C(0, 0), (0, 0, s), (s, 0, 0), (0, 1, 0)); hy = HOLE + .055                                      # b 往鉸鏈
        with m.tie('lid'):
            g = f.at(0, hy, .012); t = rad(angle); leaf_f = F(g(0, -math.cos(t) * hy, math.sin(t) * hy), f.a, V(f.b) * math.cos(t) - V(f.h) * math.sin(t), V(f.h) * math.cos(t) + V(f.b) * math.sin(t))
            leaf(m, leaf_f, s, angle > 30)
        with m.tie('lidarm'):
            for a in (-.11, .11):
                slab(m, f, rect(a - .03, a + .03, hy - .03, hy + .055), -.004, .03, BODY_D, PLAIN, .008); turn(m, f(a - .035, hy, .022), tuple(f.a), [(0, .02), (.07, .02)], IRON, STL, 6)
                slab(m, leaf_f, rect(a - .02, a + .02, hy - .16, hy - .01), .034, .05, BODY_D, PLAIN, .006)
            if m.lite: continue
            turn(m, f(-.07, hy + .004, .022), tuple(f.a), [(.14 * i / 6, .026 if i % 2 else .018) for i in range(7)], WORN, STL, 5, 20)                    # 平衡彈簧
            q = f.at(-.2, .24); pipe(m, [q(-.03, .05, .0), q(-.02, .045, .03), q(.03, -.01, .045), q(.1, -.05, .04)], [.016, .016, .013, .009], IRON, STL, 4)    # 扣住蓋子的彎臂
    return m

def gun(name, m=None):
    """75 公厘 QF 砲：內縮的砲盾、方盒裡的同軸貝沙、單室制退器（兩側真的打通）；後面是砲尾"""
    m = m or Part(name); q = 0 if not m.lite else 5
    with m.tie('shield'):
        turn(m, (-.255, 0, 0), (1, 0, 0), [(0, .165), (.55, .165)], BODY_D, PLAIN, 10, 35)
        slab(m, FRONT(.12), fillet([(-.24, -.13, .05, 1), (.278, -.13, .05, 1), (.278, .14, .05, 1), (-.24, .14, .05, 1)]), -.1, .035, BODY, PLAIN, .018)
        bolts(m, FRONT(.155), [(-.2, -.085), (-.2, .095), (.245, -.085), (.245, .095)], 0, .017, .014, IRON)
        turn(m, (0, 0, .14), (0, 0, 1), [(0, .135), (.05, .13), (.07, .105), (.16, .10), (.18, .085)], [BODY_D, BODY, BODY, BODY_L, BODY], PLAIN, 12 - q, 35)
        slab(m, FRONT(.15, .175, .015), rect(-.055, .055, -.075, .085), 0, .13, BODY_L, PLAIN, .014)                                                   # 同軸機槍的方盒
        slab(m, FRONT(.155, .262, .03), disc(.02, 8), -.004, .004, BLACK, PLAIN, 0)                                                                     # 瞄準鏡孔
    with m.tie('barrel'):
        turn(m, (.175, .02, .27), (0, 0, 1), [(0, .024), (.05, .019), (.17, .018), (.18, .026), (.23, .03), (.23, .016), (.16, .014)], [IRON, IRON, IRON, IRON, WORN, BLACK, BLACK], STL, 7, 30)
        turn(m, (0, 0, .28), (0, 0, 1), [(0, .083), (.05, .083), (.06, .076), (.55, .070), (.56, .074), (.61, .066), (1.42, .059)], [tone(BODY_D, .1)] * 4 + [IRON] + [tone(BODY_D, .12)] * 2, STL, 12 - q, 30)
        b = MUZZLE; turn(m, (0, 0, b - .33), (0, 0, 1), [(0, .064), (.01, .08), (.07, .08), (.08, .068)], IRON, STL, 12 - q, 30); bolts(m, SIDE(1, .078), [(b - .29, 0)], 0, .012, .012, WORN); bolts(m, SIDE(-1, .078), [(b - .29, 0)], 0, .012, .012, WORN)
        body = solid_of(lambda p: turn(p, (0, 0, b - .26), (0, 0, 1), [(0, .068), (.02, .088), (.05, .096), (.2, .096), (.235, .088), (.26, .072)], IRON, n=12 - q))
        bore = solid_of(lambda p: turn(p, (0, 0, b - .24), (0, 0, 1), [(0, .042), (.19, .046), (.4, .046)], IRON, n=8)); port = solid_of(lambda p: slab(p, SIDE(1, 0), disc(.052, 8, (b - .13, 0)), -.3, .3, IRON, PLAIN, 0))
        carve(m, body, [bore, port], lambda p, n, deep: tone(BLACK, .3) if deep else mix(IRON, WORN, .35 if p[2] > b - .06 else 0), STL, 35)
    if m.lite: return m
    with m.tie('breech'):
        # 砲尾：從艙口看得到的一角
        turn(m, (0, 0, -.05), (0, 0, -1), [(0, .1), (.3, .1), (.32, .12)], tone(SILVER, -.1), STL, 10); slab(m, BACK(-.36), rect(-.12, .12, -.12, .13), 0, .2, SILVER, STL, .015); slab(m, BACK(-.44, .0, .13), rect(-.05, .05, 0, .05), 0, .1, WORN, STL, .01)
        for s in (-1, 1): pipe(m, [(s * .16, .02, -.12), (s * .17, .02, -.72), (s * .1, .02, -.76)], .012, SILVER, STL, 4)
        turn(m, (-.08, .16, -.1), (0, 0, -1), [(0, .04), (.3, .04)], tone(BODY, .1), STL, 8)
    return m

def besa(name, m=None):
    """車體的 7.92 公厘貝沙機槍：球座、方形的裝甲護罩、帶散熱筋的槍管、左邊的瞄準鏡"""
    m = m or Part(name)
    with m.tie('besa'):
        turn(m, (0, 0, -.12), (0, 0, 1), [(0, .10), (.08, .155), (.16, .15), (.215, .11), (.24, .06)], [BODY_D, BODY, BODY, BODY_L, BODY_L], PLAIN, 11, 50)
        slab(m, FRONT(.06, 0, .005), rect(-.075, .075, -.075, .095), 0, .16, BODY_L, PLAIN, .018); slab(m, FRONT(.2, 0, .01), rect(-.045, .045, -.045, .055), 0, .055, BODY, PLAIN, .008)
        bolts(m, SIDE(1, .075), [(.10, -.04), (.10, .07), (.18, .015)], 0, .01, .01, IRON); bolts(m, SIDE(-1, .075), [(.10, -.04), (.10, .07), (.18, .015)], 0, .01, .01, IRON)
        turn(m, (.105, .05, .02), (0, 0, 1), [(0, .026), (.13, .026), (.13, .018), (.10, .016)], [IRON, IRON, BLACK, BLACK], STL, 6, 30)
    with m.tie('barrel'):
        turn(m, (0, 0, .24), (0, 0, 1), [(0, .026)] + [(.03 + .03 * i, .03 if i % 2 else .021) for i in range(6)] + [(.33, .02), (.34, .029), (.385, .032), (.385, .016), (.30, .014)], [IRON] * 8 + [WORN, WORN, BLACK, BLACK], STL, 7, 25)
    return m

def muddy(c, y0=.62, y1=1.22, k=.8):
    """越靠近履帶泥越厚，往上只剩濺到的幾塊；上緣曬淡"""
    def f(p, n):
        t = max(0., min(1., (y1 - p[1]) / (y1 - y0) + .4 * noise.noise(V(p) * 3.7))); return mix(mix(tone(c, .07 * noise.noise(V(p) * 2.1)), FADE, max(0, min(1, (p[1] - 1.25) * 4)) * .35), MUD, t ** 1.25 * k)
    return f

# ---- 履帶、懸吊、護板 ----

def track_path():
    """繃緊的履帶：路輪、惰輪、驅動輪的外切線（凸包），照節距切成一節一節。回傳 [(z, y)…]，從車頂前段開始往前、繞過車頭、走地面、繞過車尾"""
    pts = []
    for (z, y), r in [(w, .195) for w in WHEELS] + [(IDLER, .385), (SPROCKET, .36)]:
        pts += [(z + r * math.cos(i / 40 * math.tau), y + r * math.sin(i / 40 * math.tau)) for i in range(40)]
    pts.sort(); cross = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    def half(seq):
        h = []
        for p in seq:
            while len(h) > 1 and cross(h[-2], h[-1], p) <= 0: h.pop()
            h.append(p)
        return h[:-1]
    hull = half(pts) + half(pts[::-1]); hull = hull[::-1]                 # 順時針：車頂往前、下去、往後
    k = max(range(len(hull)), key=lambda i: (hull[i][1] > 1.3) * 10 - hull[i][0]); hull = hull[k:] + hull[:k + 1]
    total = sum(math.dist(a, b) for a, b in zip(hull, hull[1:])); n = round(total / .2022); out = []
    for i in range(n):
        s = i * total / n
        for a, b in zip(hull, hull[1:]):
            d = math.dist(a, b)
            if s <= d: out.append((a[0] + (b[0] - a[0]) * s / d, a[1] + (b[1] - a[1]) * s / d)); break
            s -= d
    return out, total

def belt(m, path, rnd, lite=False, x=None):
    """一段履帶：path＝[(z, y)…]，每一節是一塊鑄鋼板。相鄰兩節用不同編號，節與節之間才會描出縫"""
    sd = x[0] if x else 1; X = x[1] if x else 0
    for i in range(len(path) - 1):
        (z0, y0), (z1, y1) = path[i], path[i + 1]; d = math.dist(path[i], path[i + 1]); tz, ty = (z1 - z0) / d, (y1 - y0) / d; f = F((X, y0, z0), (sd, 0, 0), (0, ty, tz), (0, tz, -ty))
        flat = -tz > .985 and y0 < .2 or lite                                  # 壓在地上的那一段：只看得到側邊的齒，內外側都省掉
        t, pads, horn = link(f, .56, flat or m.lite); c = mix(mix(SHOE, RUSTY, rnd.random() * .5), MUD, (.55 if y0 < .5 else .12) * rnd.random())
        with m.tie('trackA' if i % 2 else 'trackB'):
            slab(m, f, rect(-.215, .215, .012, .19), -.028, .012, mix(TRK, WET, rnd.random() * .5), STL, 0)
            many(m, [t], c, STL, 25)
            if not flat and not m.lite: many(m, pads + ([horn] if y0 > 1.2 else []), [mix(TRK, SHOE, .6), WORN], STL, 20)

def guard_bits(m, f, a0, a1, b, col):
    """護板下緣的長條角鋼與螺栓"""
    slab(m, f, rect(a0, a1, b - .022, b + .022), -.004, .016, col, PLAIN, .006); n = max(2, int((a1 - a0) / .3)); bolts(m, f, [(a0 + (a1 - a0) * (i + .5) / n, b) for i in range(n)], .016, .012, .01, IRON)

def track(name, sd, m=None, lite=False, broken=False):
    """一側的履帶、懸吊、惰輪、驅動輪與護板"""
    m = m or Part(name, lite); rnd = random.Random(7 + sd); path, _ = track_path(); S = SIDE(sd, 0); X = sd * (IN + OUT) / 2
    top = [i for i, p in enumerate(path) if p[1] > 1.36 and -2.6 < p[0] < 2.12]           # 護板底下看不到的那一段不做
    run = [p for p in path[max(i for i in top if i < len(path) / 2):] if not (p[1] > 1.36 and -2.6 < p[0] < 1.95)]
    if broken: run = [p for p in run if p[1] < .11 and p[0] < 1.0]                          # 斷掉的那條只剩壓在輪子底下的一段，其他攤在前面（wreck 裡另外擺）
    belt(m, run, rnd, False, (sd, X))
    with m.tie('wheel'):
        if not broken:                                                                                           # 前惰輪：兩片輪盤夾一條溝，導齒從溝裡過
            turn(m, (sd * .93, IDLER[1], IDLER[0]), (sd, 0, 0), [(0, .335), (.11, .335), (.13, .22), (.21, .22), (.225, .335), (.335, .335)], [BODY_D, WORN, TRK, TRK, WORN, BODY_D], STL, 11, 30)
        z, y = SPROCKET[0], SPROCKET[1]; turn(m, (sd * .95, y, z), (sd, 0, 0), [(0, .31), (.06, .31), (.08, .21), (.24, .21), (.255, .31), (.31, .31)], [BODY_D, WORN, TRK, TRK, WORN, BODY_D], STL, 10, 30)
        many(m, [(lambda q: ([q(a, b, h) for a, b, h in ((-.05, -.02, 0), (.05, -.02, 0), (.05, .02, 0), (-.05, .02, 0), (-.018, 0, .06), (.018, 0, .06))], [[0, 1, 2, 3], [0, 1, 5, 4], [1, 2, 5], [2, 3, 4, 5], [3, 0, 4]]))(F((sd * (.98 + k * .25), y + .295 * math.cos(t), z + .295 * math.sin(t)), (0, -math.sin(t), math.cos(t)), (1, 0, 0), (0, math.cos(t), math.sin(t)))) for k in (1,) for t in [-2.9 + .55 * i for i in range(6)]], WORN, STL, 20)     # 齒圈，只做車尾露出來的那一半
    for i, (z, y) in enumerate(WHEELS):                                                                         # 每側 11 組：路輪、輪轂、螺旋彈簧、搖臂托架
        if lite and broken and i in (0, 3): continue
        c = mix(BODY, MUD, .25 + .45 * rnd.random()); f = SIDE(sd, 0, 0, z)
        with m.tie('wheelA' if i % 2 else 'wheelB'):
            turn(m, (sd * 1.13, y, z), (sd, 0, 0), [(0, .168), (.10, .168), (.105, .138), (.085, .06), (.14, .05)], [TRK, WORN, c, c, BODY_L], PLAIN, 9 if not lite else 7, 30)
            if i in (0, 1, 9, 10): turn(m, (sd * .94, y, z), (sd, 0, 0), [(0, .165), (.1, .165)], mix(c, WET, .6), PLAIN, 6, 30)
            if not lite: bolts(m, SIDE(sd, 1.215, y, z), [(.095 * math.cos(t), .095 * math.sin(t)) for t in (.5, 2.6, 4.7)], .006, .016, .014, IRON)
        with m.tie('bogie'):
            turn(m, (sd * 1.13, y + .13, z + .03), (0, .74 - y - .13, .03), [((.66 - y - .13) * k / 4, .06 if k % 2 else .09) for k in range(5)][::4 if m.lite else 1], IRON if m.lite else [TRK if k % 2 else IRON for k in range(5)], STL, 5, 20)
            # 托架：從大樑往下伸、繞過車輪前緣的一塊鑄件，中間挖一個拱
            slab(m, f, [(-.02, .75), (.33, .75), (.335, .56), (.31, y + .08), (.24, y - .02), (.17, y + .02), (.205, y + .16), (.17, .56), (.06, .62)][::2 if m.lite else 1], 1.2, 1.32, muddy(BODY, .2, .85, .75), PLAIN, 0)
            if not lite: bolts(m, f, [(.265, .66), (.27, y + .1)], 1.32, .02, .016, IRON)
    with m.tie('beam'):
        slab(m, S, [(2.74, .80), (2.62, .635), (-2.47, .635), (-2.74, .80)], 1.16, 1.345, muddy(BODY_D, .5, .9, .7), PLAIN, .012); slab(m, S, rect(-2.5, 2.45, .70, .735), 1.34, 1.37, MUD, PLAIN, .01)
    if broken: return m
    with m.tie('rail'):
        # 前段護板拆掉之後露出來的上滑軌：兩條磨亮的鋼軌一路接到惰輪，中間有橫撐
        P = [(1.95, 1.43), (2.45, 1.455), (2.80, 1.43)]
        for x in (.985, 1.225): slab(m, S, P + [(z, y - .05) for z, y in P[::-1]], x - .022, x + .022, WORN, STL, .008)
        for z in (2.3, 2.62): slab(m, S, rect(z - .03, z + .03, 1.36, 1.40), .85, 1.33, BODY_D, PLAIN, 0)
    # 護板：中段兩片、後段一片；片與片之間有直立的法蘭與螺栓，上面是防滑條
    sec = [(IN - .02, 1.45), (1.49, 1.45), (1.5, 1.46), (1.5, 1.585), (1.485, 1.62), (1.45, 1.635), (IN - .02, 1.635)]
    for k, (z0, z1, c) in enumerate(((2.14, .615, BODY), (.605, -.995, mix(BODY, BODY_L, .5)), (-1.005, -2.6, tone(BODY, -.05)))):
        with m.tie('guard' + 'ABA'[k]):
            zs = [z0 - (z0 - z1) * i / 4 for i in range(5)]; rings(m, [[(sd * x, y, z) for x, y in sec] for z in zs], muddy(c, 1.40, 1.55, .5), PAINT, 25)
            guard_bits(m, SIDE(sd, 1.5), z1 + .06, z0 - .06, 1.475, BODY_D)
            strip = []; z = z0 - .115
            while z > z1 + .05:
                dz = z - TUR[2]; x0 = max(IN + .02, math.sqrt(1.23 ** 2 - dz * dz) + .02 if abs(dz) < 1.23 else 0)
                if x0 < 1.36: strip.append(([(sd * x, y, z + w) for x in (x0, 1.455) for y, w in ((1.63, -.018), (1.63, .018), (1.652, .008), (1.652, -.008))], [[0, 1, 2, 3], [4, 5, 6, 7]] + [[j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j] for j in range(4)]))
                z -= .46 if lite else .23
            many(m, strip, BODY_L, PLAIN, 20)
            for z in (z0 - .012, z1 + .012):                                  # 接合的法蘭
                if z < -2.5: continue
                slab(m, SIDE(sd, 1.498), rect(z - .012, z + .012, 1.45, 1.61), 0, .03, BODY_D, PLAIN, .004)
                dz = z - TUR[2]; x0 = max(IN + .02, math.sqrt(1.23 ** 2 - dz * dz) + .02 if abs(dz) < 1.23 else 0)
                if x0 < 1.36: slab(m, TOP(0, 1.633, z), rect(*sorted((sd * x0, sd * 1.47)), -.012, .012), 0, .03, BODY_D, PLAIN, .004)
    with m.tie('skirt'):
        R = 1.21; arc = [(math.sqrt(R * R - t * t), TUR[2] + t) for t in [-.89 + 1.78 * i / 6 for i in range(7)]]      # 砲塔底下的弧形蓋板
        slab(m, TOP(0, 1.63, 0), [(sd * x, z) for x, z in arc] + [(sd * (IN - .02), TUR[2] + .89), (sd * (IN - .02), TUR[2] - .89)], 0, .032, mix(BODY_D, BODY, .5), PLAIN, .008)
        bolts(m, TOP(0, 1.662, TUR[2]), [(sd * 1.15 * math.cos(t), 1.15 * math.sin(t)) for t in (-.6, -.2, .2, .6)], 0, .013, .008, IRON)
    with m.tie('guardA'):
        slab(m, FRONT(2.14, sd * 1.155, 1.545), rect(-.3, .3, -.075, .06), -.0, .006, BLACK, PLAIN, 0)                       # 履帶鑽進護板的那個口
        for a in (-.33, .335): slab(m, FRONT(2.14, sd * 1.155, 1.54), rect(a - .012, a + .012, -.09, .09), 0, .035, BODY_D, PLAIN, .004)
    # 後段：沿著驅動輪彎下去的擋泥板，側面有一塊扇形板
    outer = [(-2.6, 1.635), (-2.95, 1.62), (-3.22, 1.5), (-3.42, 1.28), (-3.47, 1.02)]; inner = [(z + .035 * k, y - .035) for k, (z, y) in enumerate(outer)]
    with m.tie('guardB'):
        slab(m, S, outer + inner[::-1], IN - .02, 1.5, muddy(BODY, .9, 1.5, .6), PAINT, .008, 40)
        slab(m, S, [(-2.6, 1.45), (-2.6, 1.6), (-2.93, 1.59), (-3.18, 1.475), (-3.36, 1.265), (-3.4, 1.05), (-3.2, 1.16), (-2.95, 1.42)], 1.455, 1.497, BODY_D, PLAIN, .008)
        for (z0, y0), (z1, y1) in zip(outer[:-1], outer[1:]):                   # 橫的加強肋
            d = math.dist((z0, y0), (z1, y1)); g = F((0, y0, z0), (sd, 0, 0), (0, (y1 - y0) / d, (z1 - z0) / d), (0, -(z1 - z0) / d, (y1 - y0) / d)); slab(m, g, rect(.83, 1.49, .10, .13), -.002, .016, BODY_L, PLAIN, .005)
        slab(m, S, [(-3.40, 1.03), (-3.40, 1.075), (-3.62, 1.075), (-3.62, 1.03)], .86, 1.46, BODY_D, PLAIN, .008)                            # 托盤
        for x in (.88, 1.44): slab(m, S, [(-3.42, 1.08), (-3.62, 1.08), (-3.62, 1.20), (-3.45, 1.32)], x - .01, x + .01, BODY_D, PLAIN, 0)
    # 托盤上：左舷兩個傑瑞罐、右舷木箱與薄鐵皮油桶
    if sd > 0:
        for x, c in ((1.01, BODY_L), (1.29, mix(CREAM, STRAP, .45))): jerry(m, F((x, 1.075, -3.535), (1, 0, 0), (0, 0, -1), (0, 1, 0)), c)
    else:
        with m.tie('crate'):
            f = F((-1.03, 1.075, -3.535), (1, 0, 0), (0, 0, -1), (0, 1, 0))
            for i in range(3): slab(m, f, rect(-.165, .165, -.09, .09), .004 + .085 * i, .08 + .085 * i, tone(CRATE, (.08, -.07, .03)[i]), WD, .006)
            for a in (-.12, .12): slab(m, f, rect(a - .02, a + .02, -.103, .103), .008, .27, tone(ASH, .08), WD, .005)
            pipe(m, [f(-.07, .09, .17), f(-.05, .12, .11), f(.05, .12, .11), f(.07, .09, .17)], .008, STRAP, CLOTH, 4)
        with m.tie('jerry'):
            f = F((-1.33, 1.075, -3.535), (1, 0, 0), (0, 0, -1), (0, 1, 0)); slab(m, f, rect(-.105, .105, -.09, .09), 0, .3, TINNY, PLAIN, .012); turn(m, f(.05, .03, .3), (0, 1, 0), [(0, .03), (.02, .03)], BRASS, PLAIN, 6); grip(m, f, -.03, -.02, .11, .33, .007, IRON)
            slab(m, f, rect(-.108, .108, -.093, .093), .13, .165, RED, PLAIN, .003)
    return m

def jerry(m, f, col):
    """二十公升的傑瑞罐：f 的 a 是厚度方向、b 朝車尾、h 朝上。三支提把、斜肩、側面壓出 X 形的凹槽"""
    with m.tie('jerry'):
        q = [(-.165, 0), (.165, 0), (.17, .34), (.10, .41), (-.10, .43), (-.165, .36)]; g = F(f(0, .0, 0), f.a, f.h, f.b)
        g = F(f.o, f.b, f.h, f.a); W = [(b * .55, h * .82) for b, h in q]; slab(m, g, W, -.115, .115, shade_of(col), PLAIN, .02, 25)
        k = F(f(0, 0, 0), f.a, f.h, f.b)
        for t in (-1, 1) if not m.lite else (): pipe(m, [k(-.085, .17 - t * .11, .094), k(.085, .17 + t * .11, .094)], .012, tone(col, .12), PLAIN, 3)
        for a in (-.06, 0, .06): pipe(m, [f(a, .045, .33), f(a, .04, .385), f(a, -.04, .39), f(a, -.045, .33)], .010, tone(col, -.2), PLAIN, 3)
        slab(m, k, rect(-.118, .118, .15, .19), -.095, .1, STRAP, CLOTH, .003)

# ---- 車體 ----

def hull(name, m=None, burnt=False, lite=False):
    m = m or Part(name, lite); T = TOP(); inner = tone(SILVER, -.35)
    with m.tie('hull'):
        # 中間的車體：一整塊挖出砲塔座圈的洞和引擎室。車頭夾在兩條履帶中間、往後縮
        core = solid_of(lambda q: slab(q, SIDE(1, 0), [(2.70, .47), (2.80, .60), (2.80, .95), (1.98, 1.09), (1.98, 1.60), (-.97, 1.60), (-.97, 1.49), (-3.27, 1.49), (-3.27, .98), (-3.05, .62), (-2.8, .47)], -.784, .784, BODY, PLAIN, 0))
        ring = solid_of(lambda q: turn(q, (0, 1.17, TUR[2]), (0, 1, 0), [(0, .72), (.6, .72)], BODY, n=14)); bay = solid_of(lambda q: slab(q, TOP(0, .90, 0), rect(-.71, .71, -3.15, -1.05), 0, .9, BODY, PLAIN, 0))
        carve(m, core, [ring, bay], lambda p, n, deep: (inner if p[2] > -1 else tone(IRON, -.25)) if deep else muddy(BODY_D, .4, 1.1)(p, n), PLAIN)
        # 車頭：下面的直板、往上斜的首上、152 公厘的駕駛板，接縫都有焊道
        N = FRONT(2.80); sheet(m, N, -.79, .79, .60, .95, 0, .06, 4, 2, muddy(BODY, .5, 1.15, .7), PAINT, .018)
        g = F((0, .957, 2.855), (1, 0, 0), V((0, .15, -.79)).normalized(), V((0, .79, .15)).normalized()); sheet(m, g, -.79, .79, .01, .80, -.05, .008, 4, 3, muddy(mix(BODY, FADE, .3), .85, 1.35, .6), PAINT, .012)
        bead(m, g, seam((-.78, .0), (.78, .0), 9), .0, .016, .014, BODY_D)
        plate = solid_of(lambda q: slab(q, FRONT(1.99), rect(-.79, .79, 1.08, 1.612), 0, .12, BODY, PLAIN, .014, 180))
        eye = solid_of(lambda q: turn(q, (-.33, 1.37, 1.95), (0, 0, 1), [(0, .115), (.10, .115), (.19, .165)], BODY, n=12)); mg = solid_of(lambda q: turn(q, (MG[0], MG[1], 1.95), (0, 0, 1), [(0, .16), (.3, .16)], BODY, n=12))
        carve(m, plate, [eye, mg], lambda p, n, deep: tone(BODY_D, -.15) if deep else muddy(BODY, .95, 1.35, .45)(p, n), PLAIN, 32)
        bead(m, FRONT(2.11), seam((-.77, 1.10), (.77, 1.10), 7), .0, .018, .016, BODY_D)
    with m.tie('visor'):
        turn(m, (-.33, 1.37, 1.985), (0, 0, 1), [(0, .118), (.03, .118)], GAP, PLAIN, 10); slab(m, FRONT(2.012, -.33, 1.37), rect(-.07, .07, -.032, .032), 0, .012, GLASS, PLAIN, .004)
        # 厚厚的圓窗門：打開轉到右邊，用兩片鉸鏈臂掛著
        turn(m, (-.70, 1.37, 2.28), (1, 0, 0), [(0, .12), (.02, .15), (.10, .155), (.115, .115), (.17, .105)], [BODY, BODY, BODY_L, BODY_D, tone(IRON, .1)], PLAIN, 11, 30)
        for y in (1.30, 1.44): slab(m, F((0, y, 0), (1, 0, 0), (0, 0, 1), (0, 1, 0)), [(-.50, 2.10), (-.50, 2.135), (-.60, 2.17), (-.60, 2.24), (-.68, 2.24), (-.70, 2.10)], -.022, .022, BODY_D, PLAIN, .006)
        pipe(m, [(-.60, 1.25, 2.13), (-.60, 1.49, 2.13)], .02, IRON, STL, 6); bolts(m, FRONT(2.11), [(-.50, 1.40), (-.51, 1.34)], 0, .016, .012, IRON)
        turn(m, (MG[0], MG[1], 2.105), (0, 0, 1), [(0, .245), (.03, .24), (.035, .20), (.065, .195), (.065, .165), (0, .165)], [BODY_D, BODY_L, BODY, BODY_L, BODY_D, BLACK], PLAIN, 12, 25, True); bolts(m, FRONT(2.135, MG[0], MG[1]), [(.222 * math.cos(t), .222 * math.sin(t)) for t in [math.tau * (i + .5) / 8 for i in range(8)]], 0, .018, .018, IRON, True)
        turn(m, (MG[0], MG[1], 1.985), (0, 0, 1), [(0, .17), (.01, .17)], BLACK, PLAIN, 10)
        for x in (-.75, .75): bolts(m, FRONT(2.11), [(x, y) for y in (1.17, 1.29, 1.41, 1.53)], 0, .018, .016, IRON)
        slab(m, FRONT(2.11), rect(-.79, .79, 1.575, 1.61), -.002, .02, BODY_L, PLAIN, .006)
    with m.tie('roofplate'):
        slab(m, TOP(0, 1.598, 0), rect(-.79, .79, 1.0, 2.05), 0, .02, mix(BODY, FADE, .5), PLAIN, .006)
        bead(m, TOP(0, 1.617, 0), seam((-.78, 1.79), (.78, 1.79), 6), 0, .012, .01, BODY)
        for s in (-1, 1): slab(m, TOP(0, 1.598, 0), rect(*sorted((s * .795, s * .765)), -.95, 2.04), 0, .045, BODY_D, PLAIN, .008)
    for s in (-1, 1):                                                                                             # 駕駛與機槍手頭上：各一組雙片艙門
        with m.tie('deckA' if s > 0 else 'deckB'):
            H = TOP(s * .37, 1.617, 1.50); slab(m, H, rect(-.285, .285, -.265, .265), -.004, .012, BODY_D, PLAIN, .005)
            for q, c in ((-1, BODY), (1, mix(BODY, FADE, .6))):
                slab(m, H, rect(*sorted((q * .006, q * .262)), -.24, .24), .008, .034, shade_of(c), PLAIN, .01)
                for b in (-.15, .15): slab(m, H, rect(*sorted((q * .15, q * .29)), b - .022, b + .022), .03, .043, BODY_L, PLAIN, .004); turn(m, H(q * .275, b - .05, .026), (0, 0, 1), [(0, .017), (.10, .017)], IRON, STL, 6)
            grip(m, H.spin(math.pi / 2), 0, -.06, .16, .047, .009, IRON)                    # 壓低：砲塔轉過去時右後角會從上面掃過
        with m.tie('scope'):
            f = TOP(s * .52, 1.617, 1.90); turn(m, f(0, 0), (0, 1, 0), [(0, .10), (.02, .10), (.03, .072), (.10, .07)], [BODY_D, BODY, BODY, BODY_L], PLAIN, 8, 30)
            slab(m, FRONT(1.955, s * .52, 1.685), rect(-.05, .05, -.028, .026), 0, .024, GAP, PLAIN, .004); slab(m, FRONT(1.979, s * .52, 1.685), rect(-.038, .038, -.016, .014), -.002, .004, GLASS, PLAIN, 0); slab(m, f, rect(-.065, .065, -.02, .11), .10, .112, BODY_L, PLAIN, .004)
    with m.tie('vent'):
        turn(m, (.10, 1.615, 1.90), (0, 1, 0), [(0, .115), (.018, .115), (.028, .08), (.036, .105), (.065, .09), (.078, .04)], [BODY_D, BODY, GAP, BODY, FADE, FADE], PLAIN, 10, 40); f = TOP(-.17, 1.617, 1.90); slab(m, f, rect(-.06, .06, -.05, .05), 0, .055, BODY, PLAIN, .012); bolts(m, f, [(-.09, 0), (.09, 0)], 0, .013, .012, IRON)
    with m.tie('race'):
        # 座圈：砲塔拿掉後看得到的滾珠環、底下的彈架與油管
        turn(m, (0, 1.595, TUR[2]), (0, 1, 0), [(0, .87), (.055, .86), (.055, .765), (0, .765)], [IRON, IRON, WORN, WORN], STL, 16, 25, True)
        for x, z, w in ((-.36, .42, .26), (.38, -.18, .2)): slab(m, TOP(x, 1.165, z), rect(-w / 2, w / 2, -.18, .18), 0, .02, tone(SILVER, -.2), PLAIN, .008)
    if not (lite and burnt): lamps(m); 
    with m.tie('hook'):
        L = SIDE(1, 0); slab(m, L, [(2.85, .62), (2.85, .90), (2.89, .92), (2.95, .84), (2.95, .74), (2.90, .62)], -.045, .045, IRON, STL, .01); turn(m, (0, .653, 2.965), (1, 0, 0), [(-.022, .075), (.022, .075), (.022, .045), (-.022, .045)], WORN, STL, 7, 30, True)
        for s in (-1, 1):                                                                                          # 車首兩側的 U 形環
            slab(m, L, [(2.85, .60), (2.85, .74), (2.93, .70), (2.93, .63)], s * .70 - .025, s * .70 + .025, BODY_D, PLAIN, .006); pipe(m, [(s * .70 - .045, .66, 2.90), (s * .70 - .05, .55, 2.95), (s * .70, .50, 2.965), (s * .70 + .05, .55, 2.95), (s * .70 + .045, .66, 2.90)], .017, WORN, STL, 4)
    if not burnt:
        with m.tie('links'):
            for s in (-1, 1): spare(m, FRONT(2.875, s * .38, .755), 1, .2)
    for s in (-1, 1): flank(m, s, burnt)
    rear(m, burnt); guts(m)
    return m

def lamps(m):
    """車頭燈：左大右小，裝在首上兩側的支架上，外面有護框，上面有遮光的鴨舌"""
    for s in (-1, 1):
        with m.tie('lamp'):
            r = .085 if s > 0 else .06; o = V((s * .60, 1.17, 2.40)); turn(m, o, (0, 0, 1), [(0, r * .5), (.03, r * .85), (.09, r), (.12, r * 1.05)], [BODY_D, BODY, BODY, WORN], PLAIN, 8, 40)
            turn(m, o + V((0, 0, .118)), (0, 0, 1), [(0, r * .92), (.012, r * .6)], [GLASS, rgb(0xe8e2c0)], PLAIN, 8, 60); slab(m, FRONT(2.42, s * .60, 1.17), [(-r * 1.15, r * .4), (r * 1.15, r * .4), (r * .9, r * 1.18), (-r * .9, r * 1.18)], .06, .17, BODY_D, PLAIN, .006)
            slab(m, SIDE(1, 0), [(2.36, 1.02), (2.36, 1.13), (2.44, 1.13), (2.48, 1.02)], s * .60 - .02, s * .60 + .02, BODY_D, PLAIN, .004)
            pipe(m, [(s * .60 - .13, 1.03, 2.52), (s * .60 - .13, 1.24, 2.56), (s * .60, 1.30, 2.56), (s * .60 + .13, 1.24, 2.56), (s * .60 + .13, 1.03, 2.52)], .012, IRON, STL, 3)

def flank(m, sd, burnt):
    """一側的彈藥與油箱艙：外面四片裝甲板、圓形側門、備用履帶、拖車鋼索；前後各兩片往外伸、托住惰輪與驅動輪的支架"""
    S = SIDE(sd, 1.39); I = SIDE(sd, 0); tag = 'flankL' if sd > 0 else 'flankR'
    with m.tie(tag):
        slab(m, I, [(2.55, .75), (2.55, 1.0), (2.14, 1.415), (-2.6, 1.415), (-2.66, .75)], .78, 1.392, muddy(BODY_D, .6, 1.2), PLAIN, 0)
        for x in (.985, 1.225): slab(m, I, rect(-2.55, 2.08, 1.41, 1.44), x - .022, x + .022, WORN, STL, 0)                    # 履帶上回程的滑軌：平常蓋在護板底下，履帶被打掉才看得到
        k = [1.55, -.50, -2.10]; slab(m, S, [(2.62, .73), (2.62, 1.03), (2.20, 1.435), (k[0] + .006, 1.435), (k[0] + .006, 1.08), (k[0] + .006, .73)], 0, .065, muddy(tone(BODY, -.06)), PAINT, .014)
        for a0, a1, n, c in ((k[1], k[0], 4, mix(BODY, BODY_L, .4)), (k[2], k[1], 2, BODY), (-2.64, k[2], 2, mix(BODY, BODY_L, .55))): sheet(m, S, a0 + .006, a1 - .006, .73, 1.435, 0, .065, n, 3, muddy(c), PAINT, .012, 20, [.73, .88, 1.10, 1.435])
        for z in k: bead(m, S, seam((z, .74), (z, 1.42), 4), .058, .018, .018, tone(BODY, -.08))
        slab(m, S, [(-2.6, .722), (2.55, .722), (2.55, .765), (-2.6, .765)], .06, .086, muddy(BODY_D), PLAIN, .008); bolts(m, S, [(-2.3 + .66 * i, .744) for i in range(8)], .086, .015, .014, IRON)
    with m.tie('door'):
        # 圓形逃生門（Mk VII 改成圓的）：凸緣、門板、兩條各三顆螺栓的鉸鏈臂、直立的鉸鏈銷、門上的滴水簷
        c = (1.06, 1.08); o = S(c[1], c[0], .06); d = tuple(S.h); f = S.at(c[1], c[0], .065)
        turn(m, o, d, [(0, .292), (.022, .287), (.022, .262), (0, .262)], [BODY_D, BODY_L, BODY_L, GAP], PLAIN, 14, 25, True); turn(m, o, d, [(-.01, .254), (.03, .252), (.042, .238)], shade_of(mix(BODY, FADE, .35)), PLAIN, 14, 25)
        for b in (-.105, .105):
            slab(m, f, [(-.10, b - .036), (.34, b - .042), (.34, b + .042), (-.10, b + .036)], .034, .062, BODY_L, PLAIN, 0); bolts(m, f, [(-.05 + .11 * i, b) for i in range(3)], .062, .017, .014, IRON)
            slab(m, f, rect(.31, .41, b - .055, b + .055), -.002, .06, BODY_D, PLAIN, 0)
        turn(m, f(.345, -.18, .05), (0, 1, 0), [(0, .02), (.36, .02)], IRON, STL, 5); bead(m, f, [(.33 * math.cos(t), .33 * math.sin(t)) for t in [.75 + 1.64 * i / 5 for i in range(6)]], 0, .012, .03, BODY_L)
        slab(m, f, rect(-.21, -.17, -.05, .05), .036, .055, IRON, STL, .006)
    with m.tie(tag):
        for z, b in ((1.72, 1.22), (1.88, .92)): slab(m, S, rect(z - .05, z + .05, b - .045, b + .045), .062, .082, BODY_L, PLAIN, .008); bolts(m, S, [(z - .03, b), (z + .03, b)], .082, .014, .012, IRON)
        for z, b in ((.02, 1.30), (-.30, .92)): turn(m, S(z, b, .06), tuple(S.h), [(0, .018), (.05, .016), (.06, .028)], IRON, STL, 5, 30)      # 掛東西的短柱
        slab(m, S, rect(-1.98, -.66, 1.19, 1.43), .062, .07, BLACK, GRILLE, 0)                                        # 進氣口：進氣箱拿掉後看得到的洞
        for z in (-1.9, -1.62, -1.32, -1.02, -.74): slab(m, S, rect(z - .02, z + .02, 1.19, 1.43), .066, .085, BODY_D, PLAIN, .004)
    if not burnt:
        with m.tie('links'): spare(m, S.at(.37, 1.03, .085).spin(math.pi / 2), 3, .19)
        with m.tie('cable'):
            q = [(2.32, 1.14), (2.05, 1.24), (1.70, 1.375), (1.05, 1.392), (.74, 1.35), (.04, 1.32), (-.20, 1.10), (-.36, .92), (-.62, .84), (-1.9, .82), (-2.30, .92), (-2.42, 1.08)]; P = [S(z, b, .092 if not .0 < z < .72 else .15) for z, b in q]
            pipe(m, P, .017, ([tone(WORN, -.25), tone(IRON, .1)] * 7)[:len(P)], STL, 4, 60)
            for i, z in ((0, (.06, -.03)), (-1, (-.03, .06))): turn(m, tuple(V(P[i]) + V((0, z[1], z[0]))), tuple(S.h), [(-.012, .055), (.012, .055), (.012, .03), (-.012, .03)], WORN, STL, 6, 30, True)
            for z, b in ((1.70, 1.375), (-.62, .84), (-1.9, .82)): slab(m, S, rect(z - .02, z + .02, b - .032, b + .032), .06, .118, BODY_D, PLAIN, .006)
    with m.tie('horn'):
        A = [(2.10, 1.36), (2.75, 1.33), (3.08, 1.31), (3.24, 1.2), (3.22, 1.05), (3.02, .98), (2.8, .86), (2.62, .74), (2.10, .74)]; B = [(-2.5, 1.42), (-2.85, 1.38), (-3.2, 1.2), (-3.26, 1.02), (-3.05, .86), (-2.75, .74), (-2.5, .74)]
        for a, b, c in ((1.275, 1.37, BODY), (.80, .895, BODY_D)): slab(m, I, A, a, b, muddy(c, .7, 1.3, .7), PLAIN, .012 if a > 1 else 0); slab(m, I, B, a, b, muddy(c, .7, 1.3, .7), PLAIN, .012 if a > 1 else 0)
        # 惰輪調整器：長槽、調整螺桿、大螺帽
        J = SIDE(sd, 1.37); slab(m, J, rect(2.78, 3.12, 1.06, 1.235), -.002, .026, BODY_L, PLAIN, .010); turn(m, J(IDLER[0] - .06, IDLER[1], .02), tuple(J.h), [(0, .088), (.03, .085), (.055, .045)], [IRON, IRON, WORN], STL, 7, 25)
        pipe(m, [J(2.70, 1.147, .03), J(2.95, 1.147, .03)], .02, WORN, STL, 6); slab(m, J, rect(2.64, 2.71, 1.09, 1.205), -.002, .06, BODY_D, PLAIN, .008); bolts(m, J, [(2.81, 1.215), (3.095, 1.08)], .026, .016, .013, IRON)
        bolts(m, J, [(2.45, .86), (2.55, 1.25)], 0, .018, .014, IRON)
        turn(m, J(SPROCKET[0], SPROCKET[1], -.01), tuple(J.h), [(0, .215), (.04, .205), (.05, .15), (.075, .13)], [BODY_D, BODY, BODY_L, BODY_L], PLAIN, 11, 25); bolts(m, J, [(SPROCKET[0] + .178 * math.cos(t), SPROCKET[1] + .178 * math.sin(t)) for t in [math.tau * i / 6 for i in range(6)]], .032, .014, .013, IRON)      # 末級減速的圓蓋

def rear(m, burnt):
    """車尾板：兩側有孔的拖曳耳板、中央拖鉤、步兵電話盒、變速箱的圓形檢修蓋、下緣角鋼"""
    B = BACK(-3.27)
    with m.tie('rear'):
        sheet(m, B, -.76, .76, 1.0, 1.44, 0, .03, 4, 2, muddy(BODY, .8, 1.4, .6), PAINT, .012); slab(m, B, rect(-.76, .76, .965, 1.01), .02, .07, BODY_D, PLAIN, .010); bolts(m, B, [(-.66 + .22 * i, .988) for i in range(7)], .07, .014, .012, IRON)
        g = F((0, .98, -3.26), (1, 0, 0), V((0, -.36, .22)).normalized(), V((0, -.22, -.36)).normalized()); slab(m, g, rect(-.74, .74, .02, .40), -.01, .02, muddy(BODY_D, .5, 1.1), PLAIN, .010)
        for x in (-.34, .34): turn(m, tuple(g(x, .2, .015)), tuple(g.h), [(0, .125), (.02, .12)], BODY, PLAIN, 10, 25); bolts(m, g, [(x + .10 * math.cos(t), .2 + .10 * math.sin(t)) for t in (.5, 1.55, 2.6, 3.65, 4.7, 5.75)], .032, .012, .012, IRON)
    for s in (-1, 1):
        with m.tie('beam'):
            turn(m, (s * .775 - .022, 1.30, -3.50), (1, 0, 0), [(0, .13), (.044, .13), (.044, .055), (0, .055)], [BODY, BODY, BODY_D, BODY_D], PLAIN, 9, 30, True); slab(m, SIDE(1, 0), [(-3.24, .92), (-3.24, 1.45), (-3.45, 1.41), (-3.40, 1.22), (-3.33, .98)], s * .775 - .017, s * .775 + .017, BODY, PLAIN, .006); bolts(m, SIDE(s, .797), [(-3.30, 1.08), (-3.30, 1.2), (-3.30, 1.32)], 0, .016, .014, IRON)
    with m.tie('hook'):
        slab(m, B, rect(-.15, .15, 1.02, 1.24), .02, .06, IRON, PLAIN, .012); bolts(m, B, [(-.12, 1.05), (.12, 1.05), (-.12, 1.21), (.12, 1.21)], .06, .018, .016, WORN)
        turn(m, (0, 1.13, -3.32), (0, 0, -1), [(0, .055), (.08, .05), (.09, .035), (.14, .035)], IRON, STL, 7, 30); pipe(m, [(0, 1.13, -3.44), (0, 1.10, -3.52), (0, 1.14, -3.585), (0, 1.21, -3.575)], [.03, .034, .03, .014], WORN, STL, 5)
    with m.tie('crate'):
        f = B.at(-.46, 1.20, .03); slab(m, f, rect(-.15, .15, -.13, .15), 0, .15, mix(BODY, BODY_L, .5), PLAIN, .012); slab(m, f, rect(-.135, .135, -.10, .13), .146, .166, BODY_L, PLAIN, .010)
        for a in (-.08, .08): hinge(m, f.at(0, 0, .15), a, -.11, .06, .011, BODY_D, 'a', .022)
        slab(m, f, rect(-.02, .02, .085, .125), .16, .185, BRASS, PLAIN, .005); pipe(m, [f(.10, -.13, .08), f(.14, -.20, .07), f(.20, -.16, .03)], .011, BLACK, PLAIN, 4)
    with m.tie('lamp'): turn(m, B(.62, 1.36, .02), (0, 0, -1), [(0, .035), (.05, .035), (.06, .03)], [BODY_D, BODY_D, RED], PLAIN, 8, 30)

def guts(m):
    """引擎蓋掀掉才看得到的：水平對臥 12 缸引擎（Bedford 雙六）、化油器與進氣歧管、變速箱、兩側散熱器"""
    with m.tie('guts'):
        slab(m, TOP(0, .90, -1.62), rect(-.24, .24, -.5, .5), 0, .26, IRON, STL, 0); f = TOP(0, 1.16, -1.62)
        for s in (-1, 1):
            slab(m, TOP(s * .40, .90, -1.62), rect(-.15, .15, -.48, .48), 0, .20, tone(IRON, -.2), STL, 0); many(m, [stud(TOP(s * .40, 1.10, -1.62), 0, -.38 + .152 * i, 0, .03, .05, 4) for i in range(6)], [BRASS, IRON], PLAIN)
            pipe(m, [(s * .56, 1.06, -1.2), (s * .60, 1.10, -1.5), (s * .60, 1.10, -2.05)], .045, BURNT, STL, 5); slab(m, TOP(s * .62, .95, -2.62), rect(-.07, .07, -.36, .36), 0, .42, tone(IRON, -.3), GRILLE, 0)
        for z in (-.25, .2): turn(m, f(0, z), (0, 1, 0), [(0, .07), (.05, .07), (.06, .10), (.14, .09)], [WORN, WORN, IRON, IRON], STL, 7, 30)
        turn(m, (-.48, 1.06, -2.62), (1, 0, 0), [(0, .12), (.10, .13), (.12, .21), (.84, .21), (.86, .13), (.96, .12)], tone(IRON, -.1), STL, 7, 30); slab(m, TOP(0, 1.24, -2.62), rect(-.18, .18, -.14, .14), 0, .05, WORN, STL, .01)

# ---- 引擎艙 ----

def engine(name, m=None, burnt=False, lite=False):
    """引擎甲板（一片一片的檢修蓋）、排氣管、車尾出風口、兩側凸出的進氣箱"""
    m = m or Part(name, lite); D = TOP(0, 1.488, 0); y = 1.60; T = TOP(0, y, 0); c2 = mix(BODY, FADE, .45)
    with m.tie('deck'): slab(m, D, rect(-.788, .788, -3.27, -.975), 0, .11, BODY_D, PLAIN, .006)
    # 甲板的分片：前面一片、中間兩扇引擎門與中樑、最後兩片變速箱蓋
    def door(x0, x1, z0, z1, c, tag, grips=(), side=0):
        with m.tie(tag):
            slab(m, T, rect(x0 + .008, x1 - .008, z0 + .008, z1 - .008), -.004, .030, shade_of(c), PLAIN, .010)
            for x, z, a in grips: grip(m, T.spin(a) if a else T, *((x, z) if not a else (z, -x)), .17, .060 if z1 > -1 else .085, .010, IRON)
            if side:
                xh = x1 - .03 if side > 0 else x0 + .03
                for z in (z0 + (z1 - z0) * .22, z0 + (z1 - z0) * .78): hinge(m, T.at(0, 0, .03), xh, z, .11, .015, BODY, 'b', .035)
            n = 3; bolts(m, T, [(x, z) for z in [z0 + .045 + (z1 - z0 - .09) * i / (n - 1) for i in range(n)] for x in ((x0 + .04, x1 - .04) if not side else (x0 + .04,) if side > 0 else (x1 - .04,))], .03, .013, .010, IRON)
    door(-.50, .50, -1.47, -.99, c2, 'deckA', ((-.30, -1.23, math.pi / 2), (.30, -1.23, math.pi / 2)))
    for s in (-1, 1):
        with m.tie('deckB'): slab(m, T, rect(*sorted((s * .508, s * .765)), -1.47, -.99), -.004, .022, BODY, PLAIN, .008); turn(m, T(s * .64, -1.12, .02), (0, 1, 0), [(0, .055), (.018, .055), (.04, .035)], [BODY_D, BODY_L, IRON], PLAIN, 7, 30)     # 加油口蓋
        if not (burnt and s > 0): door(*sorted((s * .085, s * .56)), -2.11, -1.48, mix(BODY, FADE, .6 if s > 0 else .25), 'deckC' if s > 0 else 'deckD', ((s * .30, -1.80, 0),), s)
        door(*sorted((s * .30, s * .765)), -3.26, -2.43, mix(BODY, FADE, .2 if s > 0 else .5), 'deckD' if s > 0 else 'deckC', ((s * .55, -2.68, math.pi / 2), (s * .55, -3.05, math.pi / 2)))
        with m.tie('lid'):                                                                                     # 排氣歧管的裝甲罩：沿著甲板兩側，前端露出法蘭與彎頭
            rings(m, [[(s * a, y + b, z) for a, b in ((.585, 0), (.585, .055), (.62, .088), (.735, .088), (.765, .055), (.765, 0))] for z in (-1.62, -2.10)], shade_of(BODY), PLAIN, 20)
            slab(m, BACK(-1.60, s * .675, y + .05), rect(-.065, .065, -.045, .055), -.0, .022, IRON, STL, .006); pipe(m, [(s * .675, y + .05, -1.62), (s * .675, y + .05, -1.53), (s * .675, y - .01, -1.49)], .042, BURNT, STL, 6); bolts(m, SIDE(s, .765), [(-1.70, y + .028), (-1.86, y + .028), (-2.02, y + .028)], 0, .012, .012, IRON)
    if burnt:
        with m.tie('deckC'): f = F((.70, 1.66, -1.80), V((-.35, .93, 0)).normalized(), (0, 0, 1), V((-.93, -.35, 0)).normalized()); slab(m, f, rect(0, .47, -.31, .31), -.015, .015, BURNT, PLAIN, .008)          # 引擎門炸開掛在鉸鏈上
    with m.tie('vent'):
        slab(m, T, rect(-.078, .078, -2.11, -1.48), -.004, .045, BODY, PLAIN, .010); many(m, [([T(a, z + b, h) for h, w in ((.04, .014), (.062, .008)) for a, b in ((-.055, -w), (.055, -w), (.055, w), (-.055, w))], [[0, 1, 2, 3], [4, 5, 6, 7]] + [[j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j] for j in range(4)]) for z in [-2.05 + .085 * i for i in range(7)]], [GAP, BODY_L], PLAIN, 20)
    with m.tie('door'):
        # 橫在中間的裝甲風道：前後斜面，側面有螺栓
        rings(m, [[(s * .79, y + b, z) for b, z in ((-.01, -2.125), (.10, -2.15), (.135, -2.19), (.135, -2.35), (.10, -2.39), (-.01, -2.415))] for s in (-1, 1)], shade_of(mix(BODY, FADE, .3)), PAINT, 20)
        bolts(m, T, [(-.70 + .28 * i, z) for i in range(6) for z in (-2.225, -2.315)], .135, .013, .012, IRON)
        for a in (-.26, .26): bead(m, T, seam((a, -2.20), (a, -2.34), 2), .132, .010, .010, BODY_D)
    with m.tie('exhaust'):
        # 兩根排氣管並排伸到車尾，尾端壓成魚尾形；燒成褐色，接頭是方形法蘭
        for s in (-1, 1):
            x = s * .145; P = [(-2.40, .10, 1), (-2.95, .10, 1), (-3.08, .098, 1.15), (-3.26, .092, 1.9), (-3.26, .092, 1.5), (-3.12, .098, 1.)][:6 if not burnt else 4]
            rings(m, [[(x + .058 * k * math.cos((j + .5) / 8 * math.tau) * (1 if i < 4 else .8), y + h + .058 / max(1, k ** .7) * math.sin((j + .5) / 8 * math.tau) * (1 if i < 4 else .7), z) for j in range(8)] for i, (z, h, k) in enumerate(P)], [BURNT, RUSTY, BURNT, IRON, BLACK, BLACK][:len(P)], STL, 45)
            for z in (-2.44, -2.76): slab(m, BACK(z, x, y + .10), rect(-.082, .082, -.082, .082), -.014, .014, IRON, STL, .005); bolts(m, BACK(z, x, y + .10), [(-.062, .062), (.062, .062)], .014, .012, .012, WORN)
        slab(m, T, rect(-.245, .245, -3.0, -2.93), .0, .045, BODY_D, PLAIN, .006); slab(m, T, rect(-.285, .285, -3.26, -2.43), -.004, .014, BODY, PLAIN, .006)
    with m.tie('loader'):
        # 車尾往下斜的出風口：外框加一條一條的導風板
        L = F((0, 1.60, -3.27), (1, 0, 0), V((0, -.17, -.34)).normalized(), V((0, .34, -.17)).normalized()); slab(m, L, rect(-.765, .765, 0, .385), -.10, -.045, BLACK, GRILLE, 0)
        many(m, [([L(a, b + q, h) for h, q in ((-.05, .0), (.015, .035), (.028, .025), (-.04, -.012)) for a in (-.75, .75)], [[0, 1, 3, 2], [2, 3, 5, 4], [4, 5, 7, 6], [6, 7, 1, 0], [0, 2, 4, 6], [1, 3, 5, 7]]) for b in [.03 + .055 * i for i in range(6)]], [BODY_L, BODY], PLAIN, 20)
        for a in (-.775, -.26, .26, .775): slab(m, L, rect(a - .018, a + .018, -.01, .395), -.088, .034, BODY_D, PLAIN, .006)
        slab(m, L, rect(-.79, .79, .372, .405), -.092, .026, BODY, PLAIN, .006)
    for s in (-1, 1):
        if not (burnt and s < 0): intake(m, s)
    return m

def intake(m, s):
    """側面的進氣箱：上半是朝上開口的斗，口上一條一條的百葉；下半是一條凸出的箱子，邊緣一圈螺栓"""
    z0, z1 = -.60, -2.05; f = SIDE(s, 0)
    with m.tie('intakeL' if s > 0 else 'intakeR'):
        up = [(1.462, 1.24), (1.60, 1.24), (1.72, 1.44), (1.725, 1.555), (1.462, 1.555)]; low = [(1.462, .98), (1.62, .98), (1.725, 1.05), (1.725, 1.17), (1.62, 1.235), (1.462, 1.235)]
        rings(m, [[(s * x, y, z) for x, y in up] for z in (z0, (z0 + z1) / 2 + .003)], muddy(mix(BODY, BODY_L, .4), 1.1, 1.35, .3), PAINT, 20); rings(m, [[(s * x, y, z) for x, y in up] for z in ((z0 + z1) / 2 - .003, z1)], muddy(BODY, 1.1, 1.35, .3), PAINT, 20)
        rings(m, [[(s * x, y, z) for x, y in low] for z in (z0 - .04, z1 + .04)], muddy(mix(BODY, BODY_L, .5), .92, 1.25, .75), PLAIN, 20)
        T = TOP(0, 1.552, 0); slab(m, T, rect(*sorted((s * 1.485, s * 1.70)), z1 + .04, z0 - .04), 0, .008, BLACK, GRILLE, 0); n = 10
        many(m, [([(s * x, y, z + w) for x in (1.49, 1.70) for y, w in ((1.556, .0), (1.592, -.034), (1.60, -.028), (1.564, .010))], [[0, 1, 2, 3], [4, 5, 6, 7]] + [[j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j] for j in range(4)]) for z in [z1 + .10 + (z0 - z1 - .17) * i / (n - 1) for i in range(n)]], [BODY_L, BODY], PLAIN, 20)
        for a, b in ((1.462, 1.492), (1.698, 1.728)): slab(m, T, rect(*sorted((s * a, s * b)), z1, z0), -.004, .052, mix(BODY, FADE, .4), PLAIN, .008)
        for z in (z0 - .015, (z0 + z1) / 2, z1 + .015): slab(m, T, rect(*sorted((s * 1.462, s * 1.728)), z - .018, z + .018), .0, .062, BODY_D, PLAIN, .006)
        g = F((s * 1.72, 1.05, 0), (0, 0, 1), (0, 1, 0), (s, 0, 0)); bolts(m, g.at(0, .455, 0), [(z0 - .10 - .25 * i, 0) for i in range(6)], .006, .014, .013, IRON); bolts(m, g, [(z0 - .12 - .24 * i, .06) for i in range(6)], .004, .013, .013, IRON)
        for z in (z0 - .04, z1 + .04): slab(m, FRONT(z, s * 1.55, 1.1), rect(-.085, .085, -.10, .12), -.014, .014, BODY_D, PLAIN, .005)

def trunk(name, m=None):
    """涉水裝置：兩側進氣箱上面各接一根薄鋼板風道、車尾出風口上面再一根，都高過砲塔頂、開口朝後；兩根排氣管接彎頭往上。
    推估的：Doyle《The Churchill Tank》寫到 79 裝甲師 1944 年的車「引擎進氣口上裝了深涉水風道」、狄厄普那批車尾有排氣加長管，
    但沒找到 Mk VII 裝著整套的清楚照片，三根風道的外形與尺寸自己定。做成鐵工廠趕出來的樣子：摺邊的薄板、角鋼框、對角壓筋、接縫抹防水膏、接頭包帆布"""
    m = m or Part(name); A, B_, GREASE = SHEET, tone(SHEET, -.13), rgb(0x4a4a40)
    def duct(tag, rows, deep, ribs, face=(0, 3)):
        """rows＝[四個角…] 由下往上；頂端往內折出空心的開口。四個角：外前、內前、內後、外後；face＝要壓筋的那一面是哪兩個角"""
        c = [sum(q[i] for q in rows[-1]) / 4 for i in range(3)]; rim = [tuple(p[i] + (c[i] - p[i]) * .10 for i in range(3)) for p in rows[-1]]; low = [tuple(p[i] + deep[i] for i in range(3)) for p in rim]; n = len(rows)
        with m.tie(tag):
            rings(m, rows + [rim, low], [mix(A if i % 2 else B_, mix(RUSTY, WET, .5), max(0, min(.5, (2.0 - rows[i][0][1]) * .9))) for i in range(n)] + [BLACK, BLACK], PLAIN, 20)
            for i in ribs:                                                                                       # 角鋼框：上下兩節風道對接的地方，一圈螺栓
                for a, b in zip(rows[i], rows[i][1:] + rows[i][:1]):
                    a, b = V(a), V(b); ctr = V([sum(q[k] for q in rows[i]) / 4 for k in range(3)]); d = (b - a); L = d.length; d.normalize(); up = V((0, 1, 0)); out = d.cross(up); out = out if out.dot((a + b) / 2 - ctr) > 0 else -out
                    f = F(a + d * L / 2, d, up, out.normalized()); slab(m, f, rect(-L / 2 - .012, L / 2 + .012, -.028, .028), -.006, .024, IRON, PLAIN, .005); k = max(2, int(L / .45))
                    if f.h.z < .8: bolts(m, f, [(-L / 2 + L * (j + .5) / k, 0) for j in range(k)], .024, .011, .010, WORN)
            for i in range(len(rows) - 1):                                                                       # 立著的摺邊
                for j in face: pipe(m, [rows[i][j], rows[i + 1][j]], .011, tone(A, .12), PLAIN, 4)
            for i in range(n - 1):                                                                               # 外側面的對角壓筋
                q = [V(p) for p in (rows[i][face[0]], rows[i][face[1]], rows[i + 1][face[1]], rows[i + 1][face[0]])]
                if min((q[1] - q[0]).length, (q[3] - q[0]).length) > .26 and i > 0:
                    for a, b in ((q[0], q[2]), (q[1], q[3])): pipe(m, [a + (b - a) * .1, b + (a - b) * .1], .009, tone(A, .1), PLAIN, 3)
    for s in (-1, 1):
        q = lambda a, b, f, r: [(s * b, *f), (s * a, *f), (s * a, *r), (s * b, *r)]                          # f、r＝前緣與後緣的 (y, z)
        duct('ductL' if s > 0 else 'ductR', [q(1.47, 1.72, (1.612, -.625), (1.612, -2.03)), q(1.47, 1.72, (1.76, -.625), (1.76, -2.03)), q(1.475, 1.70, (2.16, -1.0), (2.16, -2.0)), q(1.475, 1.70, (2.56, -1.1), (2.50, -2.0)), q(1.475, 1.70, (2.76, -1.24), (2.58, -2.05)), q(1.475, 1.70, (2.86, -1.52), (2.60, -2.12))], (0, -.12, .16), (1, 2, 3))
        with m.tie('roll'):                                                                                  # 風道跟進氣箱的接縫：帆布裙加兩條鐵箍
            rings(m, [[(s * x, y, z) for x, z in ((1.735 + e, -.60 + e), (1.455, -.60 + e), (1.455, -2.05 - e), (1.735 + e, -2.05 - e))] for y, e in ((1.60, .008), (1.64, .022), (1.68, .006), (1.72, .018), (1.735, -.004))], [tone(TARP, -.25), TARP, tone(TARP, -.12), TARP, tone(TARP, -.2)], CLOTH, 60)
        with m.tie('lidarm'):
            pipe(m, [(s * 1.47, 2.32, -1.92), (s * .60, 2.20, -3.36)], .014, IRON, STL, 4); pipe(m, [(s * 1.60, 2.52, -2.02), (s * 1.40, 1.66, -2.55)], .012, IRON, STL, 4); slab(m, TOP(s * 1.40, 1.633, -2.55), rect(-.035, .035, -.05, .05), 0, .03, BODY_D, PLAIN, .005)
        with m.tie('stack'):
            x = s * .145; P = [((x, 1.69, -3.04), .072), ((x, 1.69, -3.18), .076), ((x, 1.72, -3.27), .072), ((x, 1.82, -3.31), .066), ((x, 2.20, -3.31), .066), ((x, 2.64, -3.31), .066)]
            pipe(m, [p for p, _ in P], [r for _, r in P], [IRON, IRON, BURNT, RUSTY, BURNT, tone(BURNT, -.2)], STL, 7, 45); turn(m, (x, 2.62, -3.31), (0, 1, 0), [(0, .08), (.10, .085), (.10, .062), (.05, .055)], [IRON, IRON, BLACK, BLACK], STL, 7, 35)
            for y in (2.05,): turn(m, (x, y, -3.31), (0, 1, 0), [(0, .082), (.045, .082)], IRON, STL, 8)
            slab(m, BACK(-3.02, x, 1.695), rect(-.125, .125, -.085, .085), 0, .25, GREASE, CLOTH, .03)
    with m.tie('lidarm'): pipe(m, [(-.20, 2.42, -3.31), (.20, 2.42, -3.31)], .012, IRON, STL, 4)
    r = lambda w, f, b: [(-w, *b), (w, *b), (w, *f), (-w, *f)]                                                    # 車尾那根：貼在出風口外面，排氣管從它前面往上走
    duct('ductR', [r(.74, (1.50, -3.40), (1.34, -3.70)), r(.74, (1.76, -3.40), (1.72, -3.74)), r(.56, (2.10, -3.40), (2.10, -3.72)), r(.56, (2.46, -3.40), (2.36, -3.74)), r(.56, (2.62, -3.47), (2.42, -3.80)), r(.56, (2.66, -3.60), (2.44, -3.86))], (0, -.08, .14), (1, 2, 3), (0, 1))
    with m.tie('ductR'):                                                                                       # 車尾那面最寬：中間兩道立摺、一塊補上去的鐵皮、兩個吊耳
        for x in (-.25, .25): pipe(m, [(x, 1.40, -3.705), (x, 1.72, -3.745), (x * .8, 2.10, -3.725), (x * .8, 2.36, -3.745)], .012, tone(A, .12), PLAIN, 4)
        f = F((-.42, 1.56, -3.722), (1, 0, 0), V((0, .38, -.04)).normalized(), V((0, -.04, -.38)).normalized()); slab(m, f, rect(-.12, .12, -.09, .09), -.004, .014, mix(BODY, A, .3), PLAIN, 0); bolts(m, f, [(a, b) for a in (-.1, .1) for b in (-.07, .07)], .014, .010, .009, WORN)
        for x in (-.45, .45): pipe(m, [(x, 2.20, -3.72), (x, 2.24, -3.78), (x, 2.28, -3.735)], .012, IRON, STL, 4)
    with m.tie('roll'): slab(m, F((0, 1.575, -3.30), (1, 0, 0), V((0, -.12, -.22)).normalized(), V((0, .22, -.12)).normalized()), rect(-.72, .72, .0, .15), .03, .06, TARP, CLOTH, .012)
    return m

# ---- 殘骸 ----

def wreck(name):
    """打壞燒毀的整車：左側履帶斷掉攤在前面、砲塔歪一邊、艙門炸開、砲管垂下來。燒焦的黑由程式的材質（burn）加，這裡只用鏽褐與深色"""
    m = Part(name); rnd = random.Random(21)
    def soot(k): return lambda c: mix(mix(c, RUSTY, k), rgb(0x211c18), .35)
    base = Part('b', True); hull('b', base, True, True); engine('b', base, True, True); track('b', -1, base, True); track('b', 1, base, True, True)
    for i, p in enumerate(base.parts): one = Part('p'); one.parts = [p]; lay(m, one, (0, -.034, 0), roll=.025, col=soot((i * 7 % 5) * .15 + .12))         # 左邊沒了履帶，車身往左沉
    # 斷掉的履帶：從前面的路輪底下拖出來攤在地上，末端捲起來
    path = [(1.0, .075), (1.4, .06), (1.9, .05)] + [(2.1 + .2 * i, .05 + (.03 if i % 3 == 0 else 0)) for i in range(11)] + [(4.3, .12), (4.46, .24), (4.5, .4), (4.4, .54), (4.22, .58)]
    lying = Part('t', True); belt(lying, path[::-1], rnd, False, (1, (IN + OUT) / 2)); lay(m, lying, (.04, 0, 0), yaw=.06, col=soot(.3))
    # 砲塔：被殉爆頂起來又落下，轉了 25 度、往右前方傾
    top = Part('g', True); turret('g', top, True); g = Part('g', True); gun('g', g); lay(top, g, GUN, pitch=.2); hatch('g', top, 128); lay(m, top, (-.12, 1.74, .2), yaw=-.45, pitch=.05, roll=.11, col=soot(.25))
    # 掉在旁邊的路輪與一片護板
    with m.tie('wheelA'): turn(m, (1.95, .0, 1.3), (.1, 1, .05), [(0, .168), (.10, .168), (.105, .14), (.085, .125), (.085, .06), (.14, .052)], [soot(.4)(c) for c in (TRK, WORN, BODY, BODY, BODY, BODY_L)], PLAIN, 10, 30)
    with m.tie('guardA'): f = F((-1.98, .10, -.5), V((1, .28, .1)).normalized(), (-.1, 0, 1), V((-.28, 1, 0)).normalized()); slab(m, f, rect(-.32, .32, -.5, .5), -.02, .015, soot(.3)(BODY), PLAIN, .01); many(m, [([f(a, z + w, h) for a in (-.3, .3) for h, w in ((.0, -.018), (.0, .018), (.034, .008), (.034, -.008))], [[0, 1, 2, 3], [4, 5, 6, 7]] + [[j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j] for j in range(4)]) for z in (-.36, -.12, .12, .36)], soot(.3)(BODY_L), PLAIN, 20)
    return m

def assemble():
    n = lambda k: 'churchill_' + k
    return {n('hull'): hull(n('hull')), n('eng'): engine(n('eng')), n('trkL'): track(n('trkL'), 1), n('trkR'): track(n('trkR'), -1), n('tur'): turret(n('tur')), n('gun'): gun(n('gun')), n('mg'): besa(n('mg')),
        n('hatch'): hatch(n('hatch')), n('hatch_open'): hatch(n('hatch_open'), angle=105), n('trunk'): trunk(n('trunk'))}

def shade(parts):
    """陰影照裝好的樣子一起算：車體、履帶、引擎同一套座標；艙門跟砲塔同一套"""
    g = lambda *k: [p for i in k for p in parts['churchill_' + i].parts]
    for k in ('hull', 'eng', 'trkL', 'trkR'): parts['churchill_' + k].around = g('hull', 'eng', 'trkL', 'trkR')
    parts['churchill_tur'].around = g('tur')
    for k in ('hatch', 'hatch_open'): parts['churchill_' + k].around = g('tur', k)

def trim(m):
    """只看自己這個部位：別的部位遮住的面要留著，那個部位被打掉時才不會破洞。貼著地面、朝下的面也省掉"""
    keep = m.__dict__.pop('around', None); out = []
    for v, f, *rest in ships_kit.trim(m):
        if 'trk' in m.name or 'wreck' in m.name: f = [t for t in f if max(v[i].z for i in t) > .1 or (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]]).normalized().z > -.8]
        if f: out.append((v, f, *rest))
    if keep: m.around = keep
    return out

if __name__ == '__main__':
    parts = assemble(); shade(parts)
    export(list(parts.values()) + [wreck('churchill_wreck')], 'allies', trim)
