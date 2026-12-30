# 登陸艇的舵手（美國海軍，1944 年 6 月諾曼第），二十出頭：雙手握著舵輪，半瞇著眼往灘頭看。來源與取捨寫在 boat_crew.py。舵輪在船的模型上（tools/blender/boats.py）。
from boat_crew import *

def pose(b):
    stand(b, (-7, 6), (3, 5))
    b.bend(['spine03', 'spine02', 'spine01'], 'x', 5); b.look(6, -2, 1)
    b.reach('R', (-.185, 1.185, .330), (-1, -.75, -.35), (.30, .62, .72), (.90, -.05, -.42), (3, 5)); b.curl('R', [(46, 64, 34)] * 4, (38, 34, 24))
    b.reach('L', (.180, 1.245, .325), (1, -.75, -.35), (-.35, .60, .72), (-.90, -.10, -.42), (4, 5)); b.curl('L', [(46, 64, 34)] * 4, (38, 34, 24))

def make(data, st):
    p = Person(data, [('caucasian-male-young', 1.), ('universal-male-young-averagemuscle-averageweight', .8), ('universal-male-young-maxmuscle-averageweight', .2)],
        [('head/head-oval', .4), ('chin/chin-width-incr', .4), ('nose/nose-width1-incr', .3), ('*cheek/cheek-bones-incr', .3), ('*eyes/eye-scale-incr', .2)])
    pose(p.b); p.ready(); p.skin(st, dict(skin=srgb(0xc28c6a), hair=srgb(0x51382a), iris=srgb(0x566a72), stubble=.22, grime=.20, brow=.0052), lambda a: 62); p.hands(st, srgb(0xba866a))
    legs(p, st); S = kapok(p, st, *jacket(p, st), srgb(0x5d6c84)); helmet(p, st, GREY)

CENTRE = (0, CENTRE_Y, .07)
BELT = 1.05
