# 前進基地的衛兵：M1 鋼盔、步槍背在右肩、右手扶著槍背帶。兩格動作：往前看、轉頭。
# M1 步槍全長 43.6 吋（1.11 公尺），見 docs/HISTORY_SOURCES.md「前進基地的地勤」。
from hq_crew import *
BEATS = 2

def make(data, st, beat):
    p, o = man(data, 'b'); b = p.b; stand(b, (-5, 5), (5, 3)); b.bend(['spine03', 'spine02', 'spine01'], 'x', -1); b.look((-6, 30)[beat], (-2, 0)[beat], 0)
    b.reach('R', (-.165, 1.235, .175), (-.8, -1, -.3), (.35, .88, .05), (.25, -.05, -.95), (3, 3)); b.curl('R', [(52, 70, 38)] * 4, (26, 28, 16))
    b.reach('L', (.265, .86, .045), (.6, 0, -1), (.02, -1, .10), (-.95, 0, .15)); b.curl('L', [(20, 28, 16)] * 4, (8, 12, 8))
    S = dress(p, st, o, srgb(0x77724f)); helmet(p, st, OD)
    st.add(strap(S, [h[0] for h in (S.ray((math.sin(t) * .5, 1.045, math.cos(t) * .5 + .02), (-math.sin(t), 0, -math.cos(t)), 1) for t in np.arange(24) / 24 * math.tau) if h], .060, .012, .004, closed=True, taut=30), STRAP, WEB, .12, 60)
    for x in (-.11, -.045, .045, .11): q = S.front(x, 1.045); st.add(lump(q + [0, 0, .020], (.052, .070, .030), None, 6, 10), KIT, WEB * .92)
    a, d = np.array([-.215, .745, -.105]), unit(np.array([.035, 1, -.06])); R = basis(d, np.array([0, 0, -1.])); q = lambda t, z=0.: a + d * t + np.array([0, 0, z]); wood = srgb(0x7a4f2c)      # 槍托朝下、槍口朝上，貼在右肩後面
    st.add(lump(q(.14), (.036, .30, .105), R, 5, 14, lambda x, y, z: (x, y, z * (1 - .30 * step(0, 1, y)))), KIT, wood, .2, 30); st.add(lump(q(.36), (.040, .22, .062), R, 6, 12), KIT, srgb(0x3d3d38)); st.add(lump(q(.62), (.042, .36, .050), R, 4, 14), KIT, wood, .2, 30); st.add(tube([q(.78), q(1.10)], .009, 8), KIT, srgb(0x33332f))
    st.add(lump(q(1.06, .012), (.008, .030, .018), R, 6, 8), KIT, srgb(0x33332f)); sh = b.at('upperarm01.R') * [.80, 0, 1] + [0, 1.475, 0]; h = b.at('finger3-1.R')
    st.add(strap(S, [q(.10, .05), S.back(-.17, 1.20), sh + [0, .012, -.05], sh + [0, .018, .02], h + [0, .03, .01], h + [-.01, -.06, -.02], S.ray((-.9, 1.05, .02), (1, 0, 0), 2)[0], q(.20, .05)], .030, .004, .004, taut=8), STRAP, WEB * .85, .1, 60)
