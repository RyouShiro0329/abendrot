# 登陸用的極低空防空氣球（美軍 VLA 氣球，第 320 防空氣球營與登陸艦用的那一種）。
# 用法：blender --background --python abendrot-godot/tools/blender/balloon.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 兩個網格，原點相同（吊繩收攏、接纜繩的繫點），直接疊在一起擺：balloon＝布囊與尾翼；balloon_rig＝吊繩與繫環。氣球被打破時兩個分開處理。纜繩由程式畫。
# 座標：x 左右（+x 是左舷）、y 向上、z 往氣球頭（迎風）。
# 尺寸：
#   長 10.7 公尺（約 35 呎）：https://airandspace.si.edu/stories/editorial/how-black-battalion-protected-d-day-troops-barrage-balloons
#   灌氫「3,000 立方呎出頭」：https://migflug.com/afterburner/barrage-balloons-explained-320th-battalion-omaha-beach-1944/
#   直徑查不到明文，量照片：LST-357 在猶他灘那張，拍到側面的一顆，直徑約是長度的 0.41～0.43 倍，取 4.4 公尺。照這個外形算出來 100 立方公尺（3,500 立方呎），是脹滿的大小，和 3,000 出頭相容（這種氣球會脹縮）。
#   外形、尾翼、環形接縫：同一張 LST-357，以及奧馬哈灘頭全景（NARA 342-FH-3A17185-71287AC，史密森那一頁有）、海峽上的登陸艇船隊（NHHC 26-G-2333）。
#   肚子底下那一道皺布與來回穿的彈性繩（照片是左右交叉，這裡只做一條）：通信兵 191713-S，第 320 營在奧馬哈灘頭整備氣球；氣體膨脹時這一道會撐開。https://www.army.mil/article/119639/
#   照片量的：最粗的地方在離頭三成、尾翼一片朝下兩片朝斜上，前緣後掠、後緣幾乎和軸線垂直，翼根弦長約 1.5、伸出布囊約 2 公尺。
#   估計：抬頭 10 度、繫點在肚子底下 2.3 公尺、吊繩六條的位置、尾翼厚度。照片裡只看得到布囊上的繩耳，看不清楚繩子怎麼收。
# 真的吊繩只有手指粗，這裡加粗到直徑 5 公分，近看才看得到。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boats import *
from ships_kit import trim

L, R, TILT = 10.7, 2.2, math.radians(10)
SILVER, DULL, FIN, LACE, FOLD, PATCH = rgb(0xacb0ae), rgb(0xa0a5a4), rgb(0x959b9c), rgb(0xcfc8b2), rgb(0x757a7b), rgb(0x7d8284)
CORD = rgb(0x5a5548)
# 布囊的外形：（離頭幾成，半徑是最粗處的幾成）
SHAPE = [(.0, .0), (.012, .30), (.045, .56), (.11, .82), (.2, .96), (.31, 1.), (.45, .975), (.6, .86), (.74, .655), (.87, .40), (.96, .19), (1., .07)]
SEAMS = (.2, .6)                         # 環形接縫：布囊拆成三節，接縫那一圈才會有線
HANG, LIFT = 2.3, .38                    # 繫點離肚子多遠；浮心大約在離頭幾成（擺在繫點正上方）

def radius(t):
    for (a, p), (b, q) in zip(SHAPE, SHAPE[1:]):
        if t <= b: return R * (p + (q - p) * (t - a) / (b - a))
    return 0.

def W(x, y, d):
    """氣球自己的座標（d＝離頭幾公尺，y＝離中軸多高）→ 抬頭之後的位置"""
    z = LIFT * L - d; return (x, HANG + R + y * math.cos(TILT) + z * math.sin(TILT), z * math.cos(TILT) - y * math.sin(TILT))

def skin(t, a, out=0.):
    """布囊表面的一點：a＝從正下方往左舷轉幾度，out＝離表面多遠"""
    r = radius(t) + out; a = math.radians(a); return W(r * math.sin(a), -r * math.cos(a), t * L)

def shell(m, rows, n=14):
    """布囊的一節。頭是一個點，其他的端面是平的（和下一節相接，看不到的面匯出時會拿掉）"""
    vs = []; ring = []
    for t in rows:
        if radius(t) < .01: ring.append([len(vs)] * n); vs.append(W(0, 0, t * L)); continue
        ring.append(range(len(vs), len(vs) + n)); vs += [skin(t, (i + .5) / n * 360) for i in range(n)]
    fs = [list(dict.fromkeys((p[i], p[(i + 1) % n], q[(i + 1) % n], q[i]))) for p, q in zip(ring, ring[1:]) for i in range(n)]
    solid(m, vs, fs + [list(r) for r in (ring[0], ring[-1]) if r[0] != r[1]], SILVER, PLAIN, True)

def fin(m, turn):
    """充氣的尾翼：turn＝從正下方轉幾度。前緣後掠、越往外越薄，翼尖斜切"""
    a = math.radians(turn); e = (math.sin(a), -math.cos(a)); s = (math.cos(a), math.sin(a)); vs = []; k = 6
    for r, lead, trail, thick in ((.1, 8.5, 10.3, .42), (1.0, 9.05, 10.5, .4), (2.05, 9.8, 10.85, .3), (2.8, 10.4, 11.02, .1)):
        for u, w in ((0, 0), (.3, 1), (.75, .7), (1, 0), (.75, -.7), (.3, -1)):
            d = lead + (trail - lead) * u; w *= thick / 2; vs.append(W(e[0] * r + s[0] * w, e[1] * r + s[1] * w, d))
    solid(m, vs, [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in range(3) for i in range(k)] + [list(range(k)), [3 * k + i for i in range(k)]], FIN, PLAIN, True)

EARS = [(.1, 34), (.33, 40), (.58, 38)]                  # 吊繩的繩耳在布囊上的位置：（離頭幾成，從正下方轉幾度），左右對稱

def bag():
    m = Model('balloon'); stops = [t for t, _ in SHAPE]
    for a, b in zip((0.,) + SEAMS, SEAMS + (1.,)): shell(m, [t for t in stops if a <= t <= b])
    for turn in (0, 120, 240): fin(m, turn)
    # 肚子底下的伸縮縫：一褶一褶的皺布，外面用彈性繩來回拉著
    k = 15; at = [(.085 + (.8 - .085) * i / (k - 1)) for i in range(k)]; wide = lambda t: math.degrees(.48 / max(.5, radius(t)))
    vs = [p for i, t in enumerate(at) for o in [(.03, .13)[i % 2]] for p in (skin(t, -wide(t), o * .5), skin(t, 0, o), skin(t, wide(t), o * .5), skin(t, 0, -.12))]
    solid(m, vs, [[j * 4 + i, j * 4 + (i + 1) % 4, j * 4 + 4 + (i + 1) % 4, j * 4 + 4 + i] for j in range(k - 1) for i in range(4)] + [[0, 1, 2, 3], [k * 4 - 4 + i for i in range(4)]], [FOLD if i // 4 % 2 == 0 else DULL for i in range(k * 4)], PLAIN, True)
    q = [(.1 + .68 * i / 18, (0, 1, 0, -1)[i % 4]) for i in range(19)]
    tube(m, [G(*skin(t, u * wide(t) * 1.12, .03 if u else .14)) for t, u in q], [.03] * 19, LACE, n=3, kind=PLAIN)
    for t, a in EARS:                                    # 繩耳：縫在布囊上的加強布
        for sd in (-1, 1):
            q = [skin(t + dt, sd * (a + da), .03) for dt, da in ((-.035, 0), (0, -9), (.035, 0), (0, 9))]; solid(m, q + [skin(t, sd * a, -.1)], [[0, 1, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], PATCH, PLAIN)
    return m

def rig():
    m = Model('balloon_rig')
    for t, a in EARS:
        for sd in (-1, 1): p = skin(t, sd * a, -.02); bar(m, p, tuple(c * .02 for c in p), .025, CORD, PLAIN, 3)
    drum(m, (0, .16, 0), (0, -.1, 0), .075, DARK, STL, 6)                 # 繫環
    return m

if __name__ == '__main__': export([bag(), rig()], 'allies', trim)
