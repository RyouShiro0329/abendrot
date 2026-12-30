# 登陸艇的機槍手（美國海軍甲板兵，1944 年 6 月諾曼第），身體往前壓、雙手握住 .50 機槍尾端的兩個握把。來源與取捨寫在 boat_crew.py。機槍在船的模型上（tools/blender/boats.py）。
from boat_crew import *

def pose(b):
    stand(b, (-15, 14), (8, 7))
    b.bend(['spine03', 'spine02', 'spine01'], 'x', 13); b.look(0, -9, -3)
    b.reach('R', (-.075, 1.205, .345), (-1, -.55, -.30), (.05, .55, .85), (.95, -.05, -.30), (6, 9)); b.curl('R', [(52, 74, 40)] * 4, (22, 26, 16))
    b.reach('L', (.075, 1.205, .345), (1, -.55, -.30), (-.05, .55, .85), (-.95, -.05, -.30), (6, 9)); b.curl('L', [(52, 74, 40)] * 4, (22, 26, 16))

def make(data, st):
    p = Person(data, [('caucasian-male-young', .85), ('caucasian-male-old', .15), ('universal-male-young-averagemuscle-averageweight', .6), ('universal-male-young-maxmuscle-averageweight', .4)],
        [('head/head-square', .5), ('chin/chin-prominent-incr', .4), ('nose/nose-hump-incr', .3), ('neck/neck-scale-horiz-incr', .4), ('*eyes/eye-scale-incr', .2)])
    pose(p.b); p.ready(); p.skin(st, dict(skin=srgb(0xb98260), hair=srgb(0x35271e), iris=srgb(0x5a4a38), stubble=.35, grime=.30, brow=.0056), lambda a: 62); p.hands(st, srgb(0xb27d5e))
    legs(p, st); S = kapok(p, st, *jacket(p, st, srgb(0x55607a)), srgb(0x7d8589)); helmet(p, st, OD, BAND)

CENTRE = (0, CENTRE_Y, .10)
BELT = 1.05
