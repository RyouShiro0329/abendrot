# 登陸船團的遠景小版：攻擊運輸艦、戰車登陸艦、巡洋艦。一艘一個網格，一次會排很多艘，剪影第一。
# 用法：blender --background --python abendrot-godot/tools/blender/convoy.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 全部用實船公尺寫，匯出縮成 K＝.2053，和戰艦的小版一樣（見 ships_kit.py）：擺在 200～500 公尺外，看起來像 1～2.5 公里外。
# 座標：x 左右（+x 是左舷）、y 向上（0＝水線）、z 往船頭；原點在水線正中央。s＝離船頭幾公尺，h＝離水線幾公尺，下面的數字都是照圖或照片量的。
#
# convoy_transport＝美國攻擊運輸艦貝菲爾德號（APA-33），猶他灘的旗艦。
#   全長 150.1、寬 21.2、滿載吃水 8.1 公尺，載 LCVP 12 艘、LCM 4 艘：https://en.wikipedia.org/wiki/Bayfield-class_attack_transport
#   位置與高度：美國海軍造船局的迷彩圖 80-G-177454（左舷、俯視、有英尺比例尺）https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/images/g100000/g177454c.htm
#   桅杆、斜伸的吊桿、煙囪後面加蓋的指揮室、塗裝（主甲板以下深藍、以上霧灰）：1944 年 6 月 6 日停在猶他灘外的照片 80-G-252377
#     https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/sh-usn/usnsh-b/apa33.htm ，與 1943 年 11 月 21 日的 19-N-55818 https://shipscribe.com/usnaux/APA/APA36-p.html
# convoy_lst＝戰車登陸艦 LST(2)：全長 99.9、寬 15.2 公尺，滿載吃水艏 2.5、艉 4.3 公尺。https://en.wikipedia.org/wiki/LST_Mk.2
#   上層結構的位置與高度量自 LST-388 的側面（諾曼第，1944 年 6 月 12 日，80-G-252797）https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/events/wwii-eur/normandy/normandy.htm
#   ，顏色與船頭的門看猶他灘上的 LST-357。甲板上的卡車是 CCKW 兩噸半（長 6.4、寬 2.2、高 2.8 公尺，估計）。
# convoy_cruiser＝英國巡洋艦貝爾法斯特號，E 砲擊隊旗艦，6 月 6 日清晨在黃金灘、朱諾灘外開火：全長 187.0、寬 21（1942 年加了突出部）、吃水約 6 公尺。https://en.wikipedia.org/wiki/HMS_Belfast
#   位置與高度量自德文港船廠 1942 年 11 月 16 日的索具竣工圖（格林威治博物館，側面與俯視）https://www.rmg.co.uk/collections/objects/rmgc-object-50686
#   水上飛機 1943 年 6 月就卸下岸了，所以艦橋和前煙囪之間是空的。
# 取捨：桅杆加粗到直徑 1.2～2.3 公尺、吊桿 1.0～1.2、砲管 0.6～0.8，不然 400 公尺外一條都畫不出來（那個距離一格像素約等於實船 3.3 公尺；深色那幾支用六角管，200 公尺外轉到哪一面都還有一格寬，不會斷成浮在半空的點）；欄杆、索具、機砲管、舷窗不做。
#   貝爾法斯特號當時漆的是海軍部 25 型破碎迷彩，這裡只留深淺兩塊灰的交錯，不是照原圖樣；兩具飛機吊車收放的樣子查不到，沒做。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ships_kit import *

OLIVE, TILT, SMOKE, SPAR = rgb(0x4a4a38), rgb(0x5f5d4c), rgb(0x2b2d2f), rgb(0x606a6e)       # 軍車、帆布、煙囪頂、細桅杆與橫桁（漆深一點：淺色的桅杆加橫桁或桅盤，看起來會像白十字）
SHIP = PLAIN                                                              # 船身用素色：漆面的鏽斑在這個縮尺下一塊有兩三公尺大

class Boat(Model):
    """一艘船：L＝全長，Z(s)＝離船頭 s 公尺的位置"""
    def __init__(self, name, L): super().__init__(name); self.L = L
    def Z(self, s): return self.L / 2 - s

def shell(m, rows, line, low, high, deck, patch=None):
    """艦體：rows＝[(甲板的 s, 甲板半寬, 水線的 s, 水線半寬, 甲板高)…]。line＝上下兩色的分界（水平線），patch(第幾段, 上下第幾帶)＝把那一塊換成別的顏色（兩個三角形各一個，邊緣才會是斜的）"""
    vs = []; fs = []; cs = []; n = 3; soft = []
    for s, w, q, u, h in rows:
        for y in (-1.6, min(line, h - .05), h): f = max(0., y) / h; x = u + (w - u) * f ** 1.4; z = m.Z(q + (s - q) * (f ** .45 if s > q else f)); vs += [(x, y, z), (-x, y, z)]          # 船尾是圓弧的，船頭是直的
    i = lambda a, b, sd: (a * n + b) * 2 + sd
    for a in range(len(rows) - 1):
        hard = rows[a + 1][0] - rows[a][0] < 2.
        for sd in (0, 1):
            for b, c in ((0, low), (1, high)):
                c1, c2 = (patch and patch(a, b)) or (c, c)
                if not hard: soft += [len(fs), len(fs) + 1]
                fs += [[i(a, b, sd), i(a + 1, b, sd), i(a + 1, b + 1, sd)], [i(a, b, sd), i(a + 1, b + 1, sd), i(a, b + 1, sd)]]; cs += [c1, c2]
        fs += [[i(a, 2, 0), i(a + 1, 2, 0), i(a + 1, 2, 1), i(a, 2, 1)], [i(a, 0, 0), i(a + 1, 0, 0), i(a + 1, 0, 1), i(a, 0, 1)]]; cs += [deck, low]
    for a in (0, len(rows) - 1):
        for b, c in ((0, low), (1, high)): fs.append([i(a, b, 0), i(a, b, 1), i(a, b + 1, 1), i(a, b + 1, 0)]); cs.append(c)
    solid(m, vs, fs, cs, SHIP, soft)

def tub(m, plan, y0, y1, col, roof=None): prism(m, plan, y0, y1, col, roof, kind=SHIP)
def slab(m, size, at, col, **k): block(m, size, at, col, SHIP, **k)
def column(m, x, z, y0, y1, r, col, r1=None, n=8): post(m, x, z, y0, y1, r, col, r1, None, n, SHIP)

def house(m, s0, s1, w, y0, y1, col, roof=None, top=1., x=0.):
    """方的甲板室：s0～s1、半寬 w"""
    z0, z1 = m.Z(s0), m.Z(s1); prism(m, [(x - w, z0), (x + w, z0), (x + w, z1), (x - w, z1)], y0, y1, col, roof, top, SHIP)

def sided(m, rows, y0, y1, col, roof=None, top=1.):
    """左右對稱的甲板室：rows＝[(s, 半寬)…]"""
    prism(m, [(w, m.Z(s)) for s, w in rows] + [(-w, m.Z(s)) for s, w in rows[::-1]], y0, y1, col, roof, top, SHIP)

def mast(m, pts, r, col, n=4):
    """桅杆、吊桿：pts＝[(x, h, s)…]，r＝每一點的半徑"""
    tube(m, [P(x, h, m.Z(s)) for x, h, s in pts], [q * K for q in r], col, n=n, kind=SHIP)

def craft(m, x, y, s, L=11., w=3.2, h=1.7, col=None):
    """登陸艇：方頭、往尾巴收一點；船頭朝前"""
    z = m.Z(s); solid(m, [(x + a * w / 2 * k, y + b, z + c * L / 2) for c, k in ((1, 1.), (-1, .86)) for a, b in ((-.8, 0. if c < 0 else h * .45), (.8, 0. if c < 0 else h * .45), (1, h), (-1, h))], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], [col, col, col, col, SMOKE, col], SHIP)

def transport():
    NAVY, HAZE, PALE, DECKC, LC = rgb(0x47535f), rgb(0x98a1a3), rgb(0xa8b0b0), rgb(0x56616a), rgb(0x7f898c)
    m = Boat('convoy_transport', 150.1); a = len(m.parts)
    shell(m, [(1., .4, 3.2, .2, 12.), (8., 4.6, 9., 2.4, 10.7), (15.5, 6.8, 16., 4.8, 10.), (18.7, 7.5, 18.9, 5.7, 7.4), (32., 9.7, 32., 8.7, 6.7), (48., 10.6, 48., 10.3, 5.9), (70., 10.6, 70., 10.6, 5.5), (112., 10.6, 112., 10.3, 5.6), (130., 9., 130., 7., 6.1), (142., 6., 140.5, 3., 6.8), (150.1, 1.8, 145.4, .4, 7.1)], 5.1, NAVY, HAZE, DECKC)
    # 中段：和舷側齊平的一層、艦橋、橫貫全寬的駕駛台、煙囪後面加蓋的指揮室
    house(m, 70., 96.8, 10.3, 5., 10.3, HAZE, DECKC)
    for sd in (-1, 1): slab(m, (.5, 2.4, 15.), (sd * 10.2, 7.3, m.Z(87.)), SMOKE)             # 舷側敞開的走廊
    sided(m, [(71.2, 5.), (72.6, 8.4), (81.5, 8.4)], 10., 15.9, HAZE, DECKC); sided(m, [(70.4, 6.), (71.8, 10.5), (77.5, 10.5)], 15.5, 17.2, PALE, DECKC)
    house(m, 72., 75.6, 2.4, 17., 20.4, HAZE, DECKC)
    house(m, 85., 95.6, 6.2, 10., 19.6, PALE, DECKC); house(m, 98., 108., 5.2, 5., 15.4, PALE, DECKC); house(m, 105.8, 112.6, 9.4, 5., 10.7, HAZE, DECKC)
    tub(m, oval(0, m.Z(81.), 1.7, 3., 8), 14., 23.6, HAZE); tub(m, oval(0, m.Z(81.), 1.85, 3.2, 8), 23.4, 24.8, SMOKE)
    # 舷側的吊艇架與登陸艇：前後兩組，一組上下兩艘
    for sd in (-1, 1):
        for s0, y in ((89.3, 10.6), (102.6, 8.)):
            for k in range(2): craft(m, sd * 8.9, y + k * 2.6, s0, col=LC)
            for ds in (-5.3, 5.3): slab(m, (2.6, 6.4, .8), (sd * 8.6, y + 2.6, m.Z(s0 + ds)), PALE, taper=.7)
        craft(m, sd * 3.6, 7.6, 43.5, 15., 4.2, 2.4, LC); craft(m, sd * 3.6, 7.1, 61., 15., 4.2, 2.4, LC)          # 前甲板艙口上的 LCM
        for s in (73.6, 78.): slab(m, (.7, 3.6, 2.2), (sd * 10.4, 8.6, m.Z(s)), LC)                             # 掛在艦橋側面的救生筏
    house(m, 37.4, 50., 5.4, 5.6, 7.7, HAZE); house(m, 54., 68., 5.4, 5.3, 7.2, HAZE)                       # 艙口圍板
    # 前後的桅杆、吊桿柱、斜伸的吊桿
    house(m, 32., 36.8, 5.6, 6., 9.8, HAZE, DECKC); top = .85
    for sd in (-1, 1):
        mast(m, [(sd * 4.2, 6.5, 34.4), (sd * 4.2, 23., 34.4)], (top, top), PALE); mast(m, [(sd * 5.4, 10., 96.), (sd * 5.4, 20.7, 96.)], (top, top), PALE)
        mast(m, [(sd * 4.2, 9.8, 33.6), (sd * 4.8, 21.5, 24.)], (.5, .45), HAZE, 3)
    mast(m, [(0, 5.8, 51.8), (0, 19., 51.8), (0, 26.6, 51.8)], (1., .85, .6), PALE); tub(m, oval(0, m.Z(51.8), 2.6, 2., 6), 19., 20.6, SPAR); slab(m, (3., 1.6, .5), (0, 26., m.Z(51.8)), SMOKE)
    mast(m, [(0, 5.8, 112.8), (0, 22.6, 112.8), (0, 30.6, 112.8)], (1.05, .85, .6), PALE); tub(m, oval(0, m.Z(112.8), 2.6, 2., 6), 22.4, 24., SPAR)
    for s, h, e, t in ((50.8, 7., 40.5, 22.), (52.8, 7., 64.5, 21.5), (113.8, 7., 127., 23.)): mast(m, [(0, h, s), (0, t, e)], (.55, .5), HAZE, 3)
    mast(m, [(0, 17., 77.3), (0, 33.4, 77.3)], (1., .9), SPAR, 6); slab(m, (6.4, .6, .6), (0, 29.2, m.Z(77.3)), SPAR)
    # 砲座
    house(m, 13., 20.6, 3.6, 7., 12., HAZE, DECKC); tub(m, oval(0, m.Z(16.2), 4.2, 3.4, 8), 11.6, 13.7, PALE, SMOKE)
    tub(m, oval(0, m.Z(120.5), 5.2, 3.2, 8), 5.6, 11.2, HAZE, SMOKE); tub(m, oval(0, m.Z(127.), 4., 2.6, 8), 5.8, 10.2, PALE, SMOKE); tub(m, oval(0, m.Z(134.), 5., 3.8, 8), 6., 12., HAZE, SMOKE)
    house(m, 141.4, 144.4, 1.6, 6.6, 9.2, PALE, None, .8); mast(m, [(0, 8.4, 144.), (0, 9.4, 149.6)], (.4, .3), SMOKE, 3); mast(m, [(0, 13.6, 15.), (0, 15.2, 9.6)], (.4, .3), SMOKE, 3)
    return m

def truck(m, x, s, y, kind):
    """甲板上的車：0＝有帆布篷的兩噸半卡車、1＝沒有篷的半履帶車"""
    z = m.Z(s); a = len(m.parts)
    if kind == 0: slab(m, (2.2, 2.4, 4.), (x, y + 1.7, z - 1.2), TILT, taper=.9); slab(m, (2.1, 1.7, 2.2), (x, y + 1.2, z + 2.), OLIVE, taper=.75)
    else: slab(m, (2.2, 1.6, 6.), (x, y + 1.1, z), OLIVE, taper=.84)
    group(m, a)

def lst():
    HULLC, TUB, UP, PALE, DECKC = rgb(0x5d6971), rgb(0x717d84), rgb(0x8c9698), rgb(0x9fa7a6), rgb(0x59636a)
    m = Boat('convoy_lst', 99.9)
    shell(m, [(0., 1.6, 3.6, 1.2, 6.9), (2., 3.4, 5., 2.6, 6.7), (6., 5.6, 9., 4.8, 6.1), (12., 7.2, 14., 6.8, 5.4), (22., 7.6, 22., 7.6, 4.6), (90., 7.6, 90., 7.5, 4.5), (96.5, 7., 96.2, 6.3, 4.6), (99.9, 5.2, 98.8, 4.2, 4.7)], .7, SMOKE, HULLC, DECKC)
    # 船艏兩扇門：關著，左右各一片，中間與後緣有縫
    for sd in (-1, 1):
        solid(m, [(sd * x, y, m.Z(s)) for s, x, y in ((3.3, .05, -.6), (4.7, 2.7, -.6), (8.6, 5.05, -.6), (.75, .05, 5.2), (2.2, 3.35, 5.2), (6.2, 5.75, 5.2), (6., .05, -.6), (4., .05, 5.2))], [[0, 1, 4, 3], [1, 2, 5, 4], [0, 1, 2, 6], [3, 4, 5, 7], [0, 3, 7, 6], [2, 5, 7, 6]], TUB, SHIP)
    # 船頭與前甲板的機砲座
    tub(m, oval(0, m.Z(4.4), 2.7, 2.7, 8), 6., 8.3, TUB, SMOKE)
    for sd in (-1, 1): tub(m, oval(sd * 4.6, m.Z(11.), 1.9, 1.9, 6), 5., 7.2, TUB, SMOKE)
    mast(m, [(0, 7.6, 4.4), (0, 9.4, .6)], (.35, .3), SMOKE, 3)
    # 艉部：甲板室、突出兩舷的艦橋甲板、駕駛台、桅杆、後面一圈機砲座
    house(m, 70.6, 86., 4.8, 4.3, 8.4, UP, DECKC); house(m, 73.2, 85., 6.4, 8.2, 10.3, PALE, DECKC); house(m, 72.6, 77.4, 2.6, 10., 12.2, PALE, DECKC)
    mast(m, [(0, 10., 80.), (0, 23., 80.)], (1.15, 1.), SPAR, 6); slab(m, (4.6, .5, .5), (0, 18.6, m.Z(80.)), SPAR); slab(m, (1.7, 1.3, 1.7), (0, 20.6, m.Z(80.)), SPAR)
    for sd in (-1, 1):
        craft(m, sd * 6.9, 5.3, 80.4, 11., 2.9, 2., TUB); [slab(m, (2.2, 3.7, .7), (sd * 6.2, 6.3, m.Z(s)), UP) for s in (76., 84.6)]; column(m, sd * 4.4, m.Z(66.6), 4.3, 7.2, 1.1, UP, n=6)      # 吊艇架上的 LCVP、甲板通風筒
        tub(m, oval(sd * 4.6, m.Z(88.8), 2., 2., 6), 4.3, 8.3, TUB, SMOKE)
    tub(m, oval(0, m.Z(92.), 2., 2., 6), 4.3, 10.2, TUB, SMOKE); house(m, 91., 97.6, 3.6, 4.3, 7., HULLC); tub(m, oval(0, m.Z(96.4), 5.2, 3.2, 8), 6.8, 8.4, TUB, SMOKE)
    mast(m, [(0, 7.8, 97.), (0, 9.4, 101.)], (.35, .3), SMOKE, 3)
    # 甲板上的車輛，三排
    for i, s in enumerate((17.6, 25.4, 33.2, 41., 48.8, 56.6)):
        for j, x in enumerate((-4.6, 0., 4.6)):
            if (i, j) not in ((0, 0), (0, 2), (2, 1), (5, 1)): truck(m, x, s, 4.55, 1 if (i + j * 2) % 4 == 3 else 0)
    return m

def turret(m, s, y, face):
    """六吋三聯裝砲塔：y＝座圈頂高，face＝1 朝前、-1 朝後"""
    z = m.Z(s); q = lambda x, h, d: (x, y + h, z + d * face)
    solid(m, [q(-3.3, 0, 3.4), (3.3, y, z + 3.4 * face), q(3.6, 0, -4.2), q(-3.6, 0, -4.2), q(-2.6, 2.5, 1.7), q(2.6, 2.5, 1.7), q(3.1, 2.5, -4.), q(-3.1, 2.5, -4.)], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], m.tone, SHIP)
    a = len(m.parts)
    for x in (-1.9, 0, 1.9): tube(m, [P(x, y + 1.35, z + 2. * face), P(x, y + 1.7, z + 8.4 * face)], [.42 * K, .38 * K], SMOKE, n=3, kind=STL)
    group(m, a)

def cruiser():
    DEEP, MID, LIGHT, PALE, DECKC = rgb(0x4e5a62), rgb(0x6f7b80), rgb(0x99a19f), rgb(0xabb1ac), rgb(0x565d5e)
    m = Boat('convoy_cruiser', 187.); m.tone = PALE
    swap = {(1, 1): (DEEP, MID), (2, 1): (DEEP, DEEP), (2, 0): (MID, DEEP), (3, 1): (MID, DEEP), (5, 1): (MID, DEEP), (6, 1): (DEEP, DEEP), (7, 1): (DEEP, DEEP), (8, 1): (DEEP, MID), (10, 1): (MID, DEEP), (11, 1): (DEEP, DEEP)}
    shell(m, [(0., .3, 1.7, .1, 9.5), (7., 2.6, 7.6, 1.2, 9.1), (15., 4.3, 15., 2.5, 8.6), (25., 6.1, 25., 4.4, 8.1), (37., 7.8, 37., 6.6, 8.), (55., 9.5, 55., 9.1, 8.), (74., 9.9, 74., 10.2, 8.), (75.6, 9.9, 75.6, 10.2, 5.3), (100., 9.9, 100., 10.4, 5.), (125., 9.8, 125., 10.1, 5.), (150., 8., 150., 7.6, 5.), (168., 6.1, 168., 4.6, 5.2), (180., 3.2, 180., 2., 5.5), (187., .8, 186., .4, 5.7)], 2.6, DEEP, MID, DECKC, lambda a, b: swap.get((a, b)))
    # 前段：兩座砲塔、上面那座墊高一層；艦橋前緣是圓弧，下層和兩舷齊平（原本的飛機庫）
    turret(m, 30., 8.1, 1); turret(m, 39.2, 11.1, 1); column(m, 0, m.Z(30.), 7.8, 8.3, 3.2, LIGHT, n=8)
    sided(m, [(34.6, 3.2), (36., 4.4), (48., 4.8)], 7.8, 11.1, LIGHT, DECKC)
    sided(m, [(45.8, 1.6), (48., 4.6), (52., 6.4), (57., 7.4), (61., 9.4), (66.4, 9.4)], 7.8, 14.1, LIGHT, DECKC)
    sided(m, [(46.2, 1.8), (48.2, 4.1), (52., 5.), (62.6, 5.)], 14., 18.4, PALE, DECKC); sided(m, [(45.8, 2.), (48., 4.8), (62.8, 5.4)], 18., 19.4, LIGHT, SMOKE)
    column(m, 0, m.Z(55.4), 19., 23.6, 1.9, PALE, 1.5, n=8); house(m, 58.6, 61.4, 1., 19., 24.6, LIGHT); house(m, 58., 62., 1.6, 24.4, 26.8, PALE, SMOKE)
    for sd in (-1, 1): column(m, sd * 6.6, m.Z(59.6), 14., 17.6, 1.3, LIGHT, 1.7, n=6)
    def tripod(s, foot, y0, y1, y2, top, back):
        mast(m, [(0, y0, s), (0, y1, s + .4), (0, top, s + .4)], (1.05, .95, .9), SPAR, 6)
        for sd in (-1, 1): mast(m, [(sd * foot, y0 - (4. if back > 0 else 0.), s + back), (0, y1 - 3., s + .4)], (.6, .55), LIGHT, 3)
        tub(m, oval(0, m.Z(s + .4), 2.2, 1.6, 6), y2, y2 + 1.5, LIGHT, SMOKE)
    tripod(63., 3.4, 17., 32., 27., 39.4, 3.6); slab(m, (7.6, .6, .6), (0, 31.4, m.Z(63.4)), SPAR); slab(m, (2.6, 1.8, .5), (0, 38.6, m.Z(63.4)), SMOKE)
    # 中段：飛機彈射器那一段是低的露天甲板，再來才是兩支煙囪與四吋高射砲甲板
    house(m, 79.6, 124., 5.6, 4.8, 9.8, LIGHT, DECKC); house(m, 91.6, 124.6, 9.2, 4.8, 7.6, MID, DECKC)
    for s, y0, y1 in ((89.9, 9.6, 20.6), (116.4, 9.6, 19.9)):
        f = [[(x, y, m.Z(c) + z) for x, z in oval(0, 0, w, l, 10)] for y, c, w, l in ((y0, s, 2.2, 3.1), (y1 - 1.4, s + 1., 2., 2.9))]
        sweep(m, f, PALE, SHIP, True); sweep(m, [[(x, y + (z - m.Z(s)) * .16, z) for x, y, z in [(x, y, m.Z(s + 1.1) + z) for x, z in oval(0, 0, w, l, 10)]] for y, w, l in ((y1 - 1.7, 2.2, 3.1), (y1, 2.15, 3.05))], SMOKE, SHIP, True)
    for sd in (-1, 1):
        for s in (94.9, 107.6, 121.9):
            slab(m, (3., 2.4, 3.2), (sd * 7.9, 8.7, m.Z(s)), PALE, taper=.8); mast(m, [(sd * 8., 9.4, s), (sd * 10.4, 10.6, s - 3.4 if s < 120 else s + 3.4)], (.4, .3), STEEL, 3)
        column(m, sd * 3.9, m.Z(108.6), 9.6, 11.8, 1.8, LIGHT, n=6); craft(m, sd * 2.4, 9.8, 101.4, 10., 2.8, 2., LIGHT)
        slab(m, (.5, 2.2, 10.5), (sd * 9.5, 9.2, m.Z(62.)), MID)                                              # 飛機庫外牆上一排救生筏
    tripod(111., 3., 9.6, 28., 23.4, 34., -4.6); slab(m, (5., .5, .5), (0, 27.4, m.Z(111.4)), SPAR)
    # 後段：甲板室、射控台、兩座朝後的砲塔（這一型的後砲塔整個比前面的城鎮級高一層）
    house(m, 125., 141.7, 5.8, 4.8, 10.2, LIGHT, DECKC); house(m, 125.6, 138.4, 4.2, 10., 12.9, PALE, DECKC)
    column(m, 0, m.Z(135.4), 12.7, 16.6, 1.8, PALE, 1.4, n=8); column(m, 0, m.Z(127.8), 12.7, 18.4, 1.1, LIGHT, 1.7, n=6)
    house(m, 141., 149., 4.2, 4.8, 10.6, LIGHT, DECKC); house(m, 148.6, 158.6, 3.9, 4.8, 8.3, LIGHT, DECKC); turret(m, 144.2, 10.6, -1); turret(m, 153.6, 8.3, -1)
    return m

if __name__ == '__main__':
    fleet = [transport(), lst(), cruiser()]
    for m in fleet: group(m, 0)                  # 整艘同一個編號：零件之間不描線，只有前後差兩公尺半以上（實船）才有。不然上層結構貼著船舷的那一排全是黑線，四百公尺外整層不見
    export(fleet, 'allies', trim)
