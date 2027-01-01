# 前進基地休息的兵：坐在木箱上、前臂擱在大腿上，手裡一個搪瓷杯。三格動作：端著、喝一口、轉頭看別處。箱子在場景的模型上（高 44 公分）。
from hq_crew import *
BEATS = 3
UP = .396                                                                                 # 坐著的姿勢沒有把人往下放（臉、衣服都照站著的高度裁），腳底就離原點這麼高；拍照的中心跟著抬，進遊戲後腳還是踩在地上
CENTRE, BELT = (0, CENTRE_Y + UP, .26), 1.05 + UP

def sit(b, left, right):
    for s, (hip, knee) in (('L', left), ('R', right)): b.R['upperleg01.' + s] = rot('x', math.radians(hip)); b.R['lowerleg01.' + s] = rot('x', math.radians(knee)); b.R['foot.' + s] = rot('x', math.radians(-hip - knee))
    P = b.posed(); print('腳底離地', [round(P[b.W[:, [k for k, n in enumerate(b.bones) if n.startswith(('foot', 'toe')) and n.endswith(s)]].sum(1) > .5, 1].min() - UP, 3) for s in 'LR'])

def make(data, st, beat):
    p, o = man(data, 'a'); b = p.b; sit(b, (-82, 74), (-82, 92))
    for s, k in (('L', 1), ('R', -1)): b.R['upperleg01.' + s] = rot('y', math.radians(13 * k)) @ b.R['upperleg01.' + s]
    hip = (b.at('upperleg01.L') + b.at('upperleg01.R')) / 2; print('坐的高度', (hip - UP).round(3)); y = hip[1]; b.bend(['spine03', 'spine02', 'spine01'], 'x', 12 if beat == 1 else 24); b.look(*((0, -4, 0), (0, -6, 0), (34, -8, 0))[beat])
    b.reach('L', (.10, y + .17, .40), (1, -.3, -.5), (-.45, -.35, .8), (-.2, -.9, 0), (2, 6)); b.curl('L', [(26, 36, 22)] * 4, (12, 14, 10))
    m = np.array([-.05, y + .56, .27]) if beat == 1 else np.array([-.10, y + .20, .42]); b.reach('R', m + [-.06, -.02, -.06], (-1, -.7, -.3), (.55, .25, .80), (.80, -.1, -.5), (2, 6)); b.curl('R', [(48, 60, 34)] * 4, (24, 26, 16))
    o['hairline'] = .058; dress(p, st, o, cap=None)
    for V, *_ in st.items:
        if V[:, 1].max() < .30: V[:, 1] += UP                                                 # 皮鞋是貼著高度 0 做的，跟著腳抬上來
    g, f, a = at_hand(b, 'R'); ax = unit(np.array([.05, 1, -.35 if beat == 1 else 0]))
    st.add(lathe([(-.045, .004), (-.045, .038), (.042, .042), (.046, .044), (.046, .038), (-.03, .034), (-.03, .002)], g, ax, 16), KIT, srgb(0xcfc8b2), .1)
