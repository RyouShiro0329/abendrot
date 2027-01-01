# 前進基地的地勤共同的部分，1944 年夏天的美軍保修兵：人字斜紋布（HBT）連身工作服、布質工作帽。姿勢各自在 hq_welder.py、hq_loader.py、hq_clerk.py、hq_sitter.py、hq_sentry.py。
# 只在選單後面的基地出現，鏡頭高度固定（仰角 8～14 度），所以只拍一排仰角；多出來的排拿來放動作的每一格（BEATS，用法見 scripts/world/people.gd 的 beat）。
# 史實來源見 docs/HISTORY_SOURCES.md「前進基地的地勤」。取捨：工作服沒有師徽、編號、名條，帽子不放軍階。
from boat_crew import *

FINE = 384                                                                               # 最大一級才每公尺 48 格，拍這麼細就夠
HBT, HBT_D, HBT_F, CANVAS = srgb(0x7d8560), srgb(0x5b6244), srgb(0x979a78), srgb(0xa89c74)
CENTRE, BELT, ROWS, LEAN = (0, CENTRE_Y, .10), 1.05, (10,), (0,)
LEVELS = [48, 32, 24, 16, 12, 8]
MEN = {'a': ([('caucasian-male-young', 1.), ('universal-male-young-averagemuscle-averageweight', .7), ('universal-male-young-maxmuscle-averageweight', .3)], [('head/head-oval', .4), ('*cheek/cheek-bones-incr', .3), ('*eyes/eye-scale-incr', .2)], dict(skin=srgb(0xc28c6a), hair=srgb(0x51382a), iris=srgb(0x566a72), stubble=.25, grime=.35, brow=.0052)),
       'b': ([('caucasian-male-young', .8), ('caucasian-male-old', .2), ('universal-male-young-averagemuscle-averageweight', .5), ('universal-male-young-maxmuscle-averageweight', .5)], [('head/head-square', .5), ('chin/chin-width-incr', .5), ('nose/nose-hump-incr', .3), ('*eyes/eye-scale-incr', .2)], dict(skin=srgb(0xb47d5a), hair=srgb(0x2f241c), iris=srgb(0x4a3c2e), stubble=.45, grime=.40, brow=.0058))}

def man(data, kind): m, f, o = MEN[kind]; return Person(data, m, f), dict(o)

def dress(p, st, o, col=HBT, glove=None, cap=62):
    """連身工作服：上衣、褲子同一塊布，胸前兩個貼袋、腰上一條布帶。回傳外套（貼東西用）"""
    p.ready(); p.skin(st, o, (lambda a: cap) if cap else None); p.hands(st, glove if glove is not None else o['skin'] * .95, .004 if glove is not None else 0.)
    legs(p, st, col, srgb(0x5a3f2a)); V0, P, F = coverall(p, st, col); S = Skin((P, F)); b = p.b
    for sd in (-1, 1):
        q, n, _ = S.near(S.front(sd * .078, 1.285)); up = unit(b.at('neck01') - b.at('spine02')); st.add(patch(S, q, up, .088, .098, .006), COAT, col * .86, .1, 60); st.add(patch(S, q + up * .040, up, .092, .030, .009), COAT, col * 1.14, .1, 60)
    return S

def coverall(p, st, col):
    b = p.b; V0, P, F = p.coat('hq', .93, 1.50, lambda V, a: .016 + .010 * step(1.30, 1.10, V[:, 1]) * (1 - a), loose=.17, bend=1.1); arm = step(.17, .21, np.abs(V0[:, 0])); wl, wr = (np.linalg.norm(V0 - b.head['wrist.' + s], axis=1) for s in 'LR'); al = np.where(V0[:, 0] > 0, wl, wr)
    cuff = step(.055, .047, al) * (arm > .5); waist = step(.022, .016, np.abs(V0[:, 1] - 1.035)) * (1 - arm); P = folds(P, F, .009, 11., 7., (1, 2.4, 1), 1 - waist); N = cloth.normals(P, F); P = P - N * (waist * .007)[:, None]
    C = np.tile(col, (len(P), 1)); C = mix(C, col * 1.2, .6 * step(.5, .8, fbm(P, 7.))); C = mix(C, srgb(0x4a4432), .5 * step(.56, .8, fbm(P + 5, 7.)) * step(1.42, 1.1, P[:, 1])); C = mix(C, col * .74, .8 * waist); C = mix(C, col * .80, .7 * cuff)
    P, C = p.seams(V0, P, F, C); C = mix(C, col * .58, .8 * (np.abs(V0[:, 0]) < .008) * (V0[:, 2] > 0)); st.add((P, F), COAT, crease(P, F, C), .07, 40); p.shell = Skin((P, F)); ring, collar = p.neckwear(st)
    collar(0, 0, 0, 0, .34, col * 1.08, COAT, .005, prof=[(.080, -.012), (.078, .030), (.080, .046), (.094, .040), (.112, .010), (.118, -.004)]); collar(.072, .070, .008, .040, .24, srgb(0x8d8a72), COAT, .004); return V0, P, F

def cap(p, st, col=HBT, tilt=0.):
    """HBT 工作帽：圓筒帽身、短帽舌，車了幾圈線"""
    H = p.head; edge = lambda a: 76 + 8 * step(60, 170, abs((a + 180) % 360 - 180)); form = lambda a, q, r: max(r, .112) + .014 * step(95, 35, q) * step(0, 30, q) + .006
    V, F = H.shell(edge, .014, .005, 72, 26, 3, ears=False, fn=form); A, Q = H.AP.T; C = np.tile(col, (len(V), 1)); C = mix(C, col * .70, .8 * step(7, 4, np.abs(Q - 62))); C = mix(C, col * 1.18, .6 * step(.5, .8, fbm(H.dirv(A, Q), 6.))); C = mix(C, col * .72, .5 * step(.6, .8, fbm(H.dirv(A, Q) + 3, 9.)))
    st.add((V, F), HAT, C, .08, 50); S = Skin((V, F)); top, low = [], []
    for i in range(15):
        a = -62 + i * 124 / 14; q = H.on(S, a, edge(a) - 3)[0]; d = unit(H.R @ np.array([math.sin(math.radians(a)) * .55, -.26, 1.])); L = .066 * math.cos(math.radians(a) * 1.15) ** .6; up = H.R @ np.array([0, 1., 0]); row = [q - d * .006 + d * L * t - up * (.006 * t * t) for t in (0, .35, .7, 1)]; top.append([r + up * .005 for r in row]); low.append(row)
    st.add(slab(np.array(top), np.array(low)), HAT, col * .92, .1, 60)

def at_hand(b, s):
    """手心握著東西的位置、手指的方向"""
    k = b.at('finger3-1.' + s); w = b.at('wrist.' + s); m = (b.at('finger3-2.' + s) + b.at('finger3-3.' + s)) / 2; return k * .4 + m * .6, unit(k - w), unit(b.at('finger2-1.' + s) - b.at('finger5-1.' + s))

def crate(st, at, size, R=None, col=srgb(0xa4875c)):
    w, h, d = size; R = np.eye(3) if R is None else R; st.add(lump(at, size, R, 14, 14), KIT, col, .25, 30)
    for s in (-1, 1): st.add(lump(np.asarray(at) + R @ [s * (w / 2 - .05), 0, 0], (.045, h + .016, d + .016), R, 14, 10), KIT, col * .74, .2, 30)

WALK = [((-24, 5), (17, 12)), ((-3, 4), (-12, 52)), ((17, 12), (-24, 5)), ((-12, 52), (-3, 4))]      # 走路的四格：左右腿（大腿, 膝蓋）
