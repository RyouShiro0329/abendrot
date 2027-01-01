# 前進基地的焊工：彎著腰在鐵架上焊一塊裝甲板，戴焊接面罩、皮手套、皮圍裙。兩格動作：焊槍沿著焊道移一點。
from hq_crew import *
BEATS, CENTRE = 2, (0, CENTRE_Y, .28)

def make(data, st, beat):
    p, o = man(data, 'b'); b = p.b; stand(b, (-16, 16), (6, 8)); b.bend(['spine03', 'spine02', 'spine01'], 'x', 26); b.look(-4, 20, 0); dx = .035 * beat
    b.reach('R', (-.11 + dx, 1.07, .47), (-1, -.3, -.3), (.35, -.35, .87), (.55, -.75, -.1), (4, 8)); b.curl('R', [(40, 60, 35)] * 4, (30, 28, 18))
    b.reach('L', (.20 + dx, 1.05, .43), (1, -.3, -.3), (-.45, -.40, .80), (-.30, -.9, .0), (4, 8)); b.curl('L', [(22, 34, 20)] * 4, (12, 18, 12))
    leather = srgb(0x9a6a40); S = dress(p, st, o, glove=srgb(0xa0794c)); cap(p, st, HBT_D)
    ys = np.linspace(1.33, .62, 9)                                                            # 皮圍裙：胸口到膝蓋上面
    rows_ = [[S.front(x * (1. if y < 1.2 else .72), y) + [0, 0, .012] if y > 1.02 else np.array([x * 1.12, y, S.front(0, 1.03)[2] + .016 + (.185 - S.front(0, 1.03)[2]) * (1.02 - y) / .40]) for x in np.linspace(-.145, .145, 11)] for y in ys]; top = np.array(rows_); st.add(slab(top + [0, 0, .006], top), SECOND, leather, .2, 30)
    H = p.head; R = H.R; c = H.place([0, -.055, .118])                                         # 面罩：往前弧的硬板，中間一片深色玻璃
    st.add(lump(c, (.215, .265, .125), R, 3.2, 30, lambda x, y, z: (x * (1 - .18 * (y < -.3) * (-y - .3)), y, z)), SECOND, srgb(0x3c3a34), .12, 40); st.add(lump(c + R @ [0, .050, .060], (.118, .062, .016), R, 6, 14), KIT, srgb(0x8b8a7c)); st.add(lump(c + R @ [0, .050, .067], (.094, .040, .010), R, 6, 14), KIT, srgb(0x2c4038), .2)
    g, f, a = at_hand(b, 'R'); d = unit(np.array([.25, -.62, .74])); st.add(tube([g - d * .14, g, g + d * .10, g + d * .155 + [0, -.02, .0]], .011, 9), KIT, BRASS * .9); st.add(tube([g - d * .14, g - d * .20 + [-.02, -.05, 0], g + [-.10, -.40, -.16], g + [-.16, -.95, -.05]], .014, 7), KIT, srgb(0x6e3a30))
BRASS = srgb(0xb8903f)
