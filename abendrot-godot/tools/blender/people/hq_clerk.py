# 前進基地的保修士官：左手托著夾板、右手拿鉛筆對清單。三格動作：寫、寫、抬頭看座機。
from hq_crew import *
BEATS = 3

def make(data, st, beat):
    p, o = man(data, 'b'); b = p.b; stand(b, (-3, 4), (4, 3)); b.bend(['spine03', 'spine02', 'spine01'], 'x', 3); b.look(4, -14, 0) if beat == 2 else b.look(6, 17, 0)
    b.reach('L', (.19, 1.085, .25), (1, -.9, -.2), (-.80, .18, .55), (.05, .95, .0), (3, 4)); b.curl('L', [(16, 30, 20)] * 4, (20, 10, 10))
    b.reach('R', [(-.085, 1.215, .325), (-.055, 1.205, .335), (-.12, 1.13, .33)][beat], (-1, -.8, -.2), (.62, -.25, .72), (.25, -.95, .0), (3, 4)); b.curl('R', [(38, 50, 30), (42, 54, 30), (50, 60, 30), (56, 62, 30)], (26, 22, 14))
    dress(p, st, o, HBT_F); cap(p, st, HBT_F)
    R = rot('x', math.radians(-52)) @ rot('z', .10); c = np.array([.035, 1.165, .365]); q = lambda x, y, z: c + R @ np.array([x, y, z])      # 夾板：木板、白紙、鐵夾
    R = np.stack([R[:, 0], R[:, 1], R[:, 2]], 1); st.add(lump(c, (.235, .330, .010), R, 12, 12), KIT, srgb(0x8a6238), .2, 40); st.add(lump(q(0, -.010, .008), (.205, .285, .006), R, 12, 12), SECOND, srgb(0xddd5b8), .05); st.add(lump(q(0, .145, .014), (.10, .030, .014), R, 8, 10), KIT, STEEL)
    for i in range(5): st.add(lump(q(-.01, .085 - i * .040, .0115), (.15, .007, .003), R, 12, 6), KIT, srgb(0x77705e))
    g, f, a = at_hand(b, 'R'); d = unit(np.array([.25, -.72, .35])); st.add(tube([g - d * .07, g + d * .085], .006, 6), KIT, srgb(0xc79a35))
