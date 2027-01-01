# 前進基地搬彈藥的兵。八格動作：0～3 抱著一箱砲彈走路，4～7 空手走回去（hangar_base.gd 讓他在彈藥堆和座機旁邊之間來回）。
from hq_crew import *
BEATS = 8

def make(data, st, beat):
    p, o = man(data, 'a'); b = p.b; k = beat % 4; full = beat < 4; stand(b, *WALK[k]); sw = (1, 0, -1, 0)[k]
    if full:
        b.bend(['spine03', 'spine02', 'spine01'], 'x', -5); b.look(0, 4, 0); c = np.array([0, 1.06 + .012 * (k % 2), .345])
        b.reach('R', (-.27, 1.00 + .012 * (k % 2), .30), (-1, -.5, -.6), (.20, -.10, .97), (.70, .70, .0), (2, 4)); b.reach('L', (.27, 1.00 + .012 * (k % 2), .30), (1, -.5, -.6), (-.20, -.10, .97), (-.70, .70, .0), (2, 4))
        for s in 'LR': b.curl(s, [(20, 32, 18)] * 4, (10, 14, 10))
    else:
        b.bend(['spine03', 'spine02', 'spine01'], 'x', 4); b.look(3, 3, 0)
        b.reach('R', (-.27, .86, .04 + .20 * sw), (-.6, 0, -1), (.0, -1, .15 + .15 * sw), (.95, 0, .1)); b.reach('L', (.27, .86, .04 - .20 * sw), (.6, 0, -1), (.0, -1, .15 - .15 * sw), (-.95, 0, .1))
        for s in 'LR': b.curl(s, [(24, 32, 18)] * 4, (8, 12, 8))
    dress(p, st, o, glove=srgb(0xb09a68)); cap(p, st)
    if full: crate(st, c, (.56, .25, .26))
