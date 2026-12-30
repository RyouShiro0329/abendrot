# 英軍邱吉爾車長，1944 年 6 月諾曼第，四十歲上下，留鬍子。右手壓著耳機聽無線電、左手拿地圖板。
# 史實來源：
#   裝甲兵黑色貝雷帽、諾曼第時多半穿戰鬥服（連身的戰車服 1944 年 9 月 23 日才開始發）：https://hmvf.co.uk/topic/17623-ww2-british-tankers-gear-in-normandy/ 、https://www.wikipedia.org/wiki/Royal_Tank_Corps
#   1940 型戰鬥服（毛呢、兩個胸袋、肩帶、暗釦門襟、腰帶）：https://www.awm.gov.au/collection/C317460
#   第 19 號無線電機的耳機與七號手持麥克風（橡皮防噪罩）：https://www.royalsignals.org.uk/mics.htm
# 取捨：耳機戴在貝雷帽外面、紅領巾、地圖板、肩上的手槍繩，都是照這個時期戰車長常見的樣子做的，沒有找到逐項寫明的文字來源。
#   帽徽只有一小塊金屬色，不做圖案；不放部隊章。
from wear import *

SERGE, BLACK, WEB, SCARF, SHIRT = srgb(0x7a6a42), srgb(0x25241f), srgb(0xa39a72), srgb(0x9a3b2c), srgb(0x9a8d62)
WOOL, LEATHER, BRASS, CORD = srgb(0x2f2d2c), srgb(0x6e4a2c), srgb(0xb08a3e), srgb(0x9c9067)

def pose(b):
    b.bend(['spine03', 'spine02', 'spine01'], 'x', 5); b.bend(['spine03', 'spine02', 'spine01'], 'y', 8); b.look(9, 2, -3)
    b.reach('R', (-.165, 1.545, .055), (-1, -.55, .25), (.20, .92, -.28), (1, -.12, -.10), (10, 2)); b.curl('R', [(16, 28, 14), (18, 30, 16), (22, 32, 16), (28, 36, 20)], (4, 18, 14), 3)
    b.reach('L', (.275, 1.135, .285), (1, -.45, -.7), (-.62, .05, .78), (-.1, 1, .05), (2, 6)); b.curl('L', [(20, 24, 12), (22, 26, 14), (24, 28, 14), (26, 28, 14)], (-14, 6, 8), 3)

def make(data, st):
    p = Person(data, [('caucasian-male-young', .62), ('caucasian-male-old', .38), ('universal-male-young-averagemuscle-averageweight', .8), ('universal-male-young-minmuscle-averageweight', .2)],
        [('head/head-rectangular', .7), ('head/head-scale-vert-incr', .3), ('nose/nose-hump-incr', .8), ('nose/nose-scale-vert-incr', .5), ('nose/nose-point-down', .4), ('*cheek/cheek-volume-decr', .6), ('*cheek/cheek-bones-incr', .5), ('chin/chin-height-incr', .4), ('*eyes/eye-bag-incr', .5), ('*eyes/eye-scale-incr', .4), ('mouth/mouth-laugh-lines-in', .6)])
    b = p.b; pose(b); p.ready(); HAIR = srgb(0x6b4a2a)
    p.skin(st, dict(skin=srgb(0xc48f70), red=srgb(0xb04f3c), hair=HAIR, iris=srgb(0x6b7f86), stubble=.12, grime=.25, brow=.0056, hairline=.055), lambda a: 66 + 12 * step(40, 150, abs(a))); p.hands(st, srgb(0xbd866a))
    # ---- 戰鬥服上衣：毛呢，束在腰帶裡、上面鼓出來 ----
    V0, P, F = p.coat('gb', .93, 1.50, lambda V, a: .014 + .012 * step(1.32, 1.10, V[:, 1]) * (1 - a), loose=.19, bend=.8, stiff=10); arm = step(.17, .21, np.abs(V0[:, 0])); al = np.where(V0[:, 0] > 0, np.linalg.norm(V0 - b.head['wrist.L'], axis=1), np.linalg.norm(V0 - b.head['wrist.R'], axis=1))
    cuff = step(.060, .054, al) * (arm > .5); band = step(1.040, 1.034, V0[:, 1]) * (1 - arm); P = folds(P, F, .0095, 11., 9., (1, 2.6, 1), (1 - np.maximum(cuff, band)) * (1 - .7 * step(.17, .15, np.abs(V0[:, 0])) * step(1.16, 1.19, V0[:, 1]) * step(1.36, 1.33, V0[:, 1]) * (V0[:, 2] > 0))); N = cloth.normals(P, F); P = P - N * (np.maximum(cuff, band) * .006)[:, None]
    C = np.tile(SERGE, (len(P), 1)); C = mix(C, SERGE * [1.15, 1.13, 1.08], .6 * step(.5, .8, fbm(P, 8.))); C = mix(C, srgb(0x55472c), .5 * step(.55, .8, fbm(P + 5, 9.))); P, C = p.seams(V0, P, F, C); C = mix(C, C * .8, np.maximum(cuff, band)); C = mix(C, C * .55, step(.004, .002, np.abs(al - .062)) * (arm > .5))
    C = mix(C, C * .6, .9 * (np.abs(V0[:, 0] - .012) < .004) * (V0[:, 2] > 0) * (V0[:, 1] > 1.04)); C = mix(C, SERGE * .72, step(1.0, .996, V0[:, 1]) * (1 - arm)); st.add((P, F), COAT, crease(P, F, C), .08, 45); S = p.shell = Skin((P, F)); front, back = S.front, S.back
    for sd in (-1, 1):                                                                            # 兩個有褶的胸袋、袋蓋、肩帶
        c = front(sd * .092, 1.255); st.add(patch(S, c, (0, 1, 0), .125, .135, .007, bulge=.008), COAT, SERGE * 1.04, .08, 45); st.add(patch(S, c + [0, -.012, 0], (0, 1, 0), .026, .108, .012, bulge=.004), COAT, SERGE * .90)
        st.add(patch(S, c + [0, .056, 0], (0, 1, 0), .132, .052, .014, shape=lambda u, v: (u, v - .28 * (.5 - abs(u) * 1.0) * (v < 0))), COAT, SERGE * 1.10, .08, 45); st.add(strap(S, [c + [x, .030 - .010 * (1 - abs(x) / .06), .01] for x in (-.062, 0, .062)], .006, .015, taut=0), COAT, SERGE * .55)
        s = 'L' if sd > 0 else 'R'; h = b.at('upperarm01.' + s); top = lambda x, z: (S.ray((x, 1.8, z), (0, -1, 0), 1.2) or [np.array([x, 1.45, z])])[0]; st.add(strap(S, [top(h[0] * .92, h[2] - .005), top(h[0] * .70, h[2] - .01), top(h[0] * .48, h[2] - .015)], .046, .005, .002, taut=3), COAT, SERGE * 1.12); q = top(h[0] * .52, h[2] - .013); st.add(lathe([(0, .008), (.004, .006)], q + [0, .007, 0], (0, 1, 0), 10), KIT, BRASS * .8)
    # 翻領、襯衫領與領巾
    ring, collar = p.neckwear(st)
    collar(0, 0, 0, 0, .34, SERGE * 1.06, COAT, .006, 60, prof=[(.082, -.020), (.083, .012), (.084, .040), (.090, .050), (.097, .044), (.105, .020), (.114, -.006), (.119, -.022)], dip=.042)
    collar(0, 0, 0, 0, .55, SERGE * .6, COAT, .003, 60, prof=[(.115, -.012), (.1205, -.026)], dip=.042)
    SK = Skin((p.P, p.bf)); a = [ring(.071, .008, .030 - .020 * math.cos(t), t) for t in np.arange(14) / 14 * math.tau]; st.add(strap(SK, a, .050, .010, .004, closed=True, taut=2, bulge=.010), STRAP, SCARF, .10, 60)
    k = ring(.092, .012, -.020, 0); st.add(lump(k, (.052, .038, .034), None, 3, 20), STRAP, SCARF * 1.1, .15, 60)
    for sd in (-1, 1): st.add(lump(k + [sd * .020, -.042, .002], (.044, .074, .020), rot('z', sd * .22), 3.2, 20), STRAP, SCARF * (1.0 if sd > 0 else .84), .2, 60)
    # 37 年式帆布腰帶、銅扣；卡其色手槍繩從左肩繞到左胸袋
    y = 1.022; loop = [S.ray((math.sin(t) * .5, y, math.cos(t) * .5 + .02), (-math.sin(t), 0, -math.cos(t)), 1) for t in np.arange(20) / 20 * math.tau]; st.add(strap(S, [h[0] for h in loop if h], .050, .005, .004, closed=True, taut=8), STRAP, WEB, .12, 60); q = front(0, y); st.add(lump(q + [0, 0, .010], (.050, .054, .010), None, 6), KIT, BRASS, .2, 60)
    hl = b.at('upperarm01.L'); st.add(tube([S.out(np.array(q_, float), .006) for q_ in ([hl[0] * .86, hl[1] + .045, hl[2] + .040], [hl[0] * .80, hl[1] - .035, hl[2] + .10], front(.125, 1.335), front(.105, 1.300))], .0052, 6), STRAP, CORD, .1, 200)
    beret(p, st, HAIR); mapboard(p, st)

def face_at(p, x, y, lift=0.):
    """臉上某一點（相對兩眼中間）的皮膚表面"""
    o = p.on_head([x, y, .25]); d = -(p.headR @ np.array([0, 0, 1.])); h = p.flesh.ray(o, d, .5); return (h[0] if h else p.on_head([x, y, 0])) - d * lift

def beret(p, st, HAIR):
    """黑色貝雷帽：皮邊壓在眉毛上方，帽身往右耳垂下去；耳機連頭帶戴在帽子外面"""
    H = p.head; n = 84; m = 20; A = np.arange(n) / n * 360; e = lambda a: 73 + 14 * step(40, 150, abs((a + 180) % 360 - 180)) + 5 * max(0, -math.sin(math.radians(a))); B = []
    for a in A: d = H.dirv(a, e(a)); B.append(d * (H.r(a, e(a)) + .009))
    B = np.array(B); y0 = B[:, 1].mean(); G = np.zeros((m + 1, n, 3)); s, c = np.sin(np.radians(A)), np.cos(np.radians(A)); right = np.maximum(0, -s)
    Eg = np.stack([-.026 + .112 * s - .016 * right, y0 + .054 - .090 * right ** 1.3 + .014 * np.maximum(0, s) + .016 * np.maximum(0, c) ** 2 - .026 * np.maximum(0, -c) ** 1.5, -.004 + .104 * c - .010 * np.maximum(0, c)], 1); top = np.array([.010, y0 + .076, -.004])
    for i in range(m + 1):
        t = i / m
        if t < .45: u = t / .45; ctrl = B * [1.0, 1, 1.0] + [0, .036, 0] + (Eg - B) * [.75, 0, .75]; Q = (1 - u) ** 2 * B + 2 * u * (1 - u) * ctrl + u * u * Eg
        else: u = (t - .45) / .55; ctrl = Eg + [0, .026, 0]; Q = (1 - u) ** 2 * Eg + 2 * u * (1 - u) * (ctrl * .75 + top * .25) + u * u * top
        G[i] = Q
    nz = fbm(np.stack([np.tile(A / 24, (m + 1, 1)), np.tile(np.arange(m + 1)[:, None] / 5., (1, n)), np.zeros((m + 1, n))], -1), 1.) - .5; G += np.stack([s, s * 0, c], 1)[None] * (nz * .016 * np.sin(np.arange(m + 1) / m * math.pi)[:, None])[..., None]; G[..., 1] += nz * .010 * np.sin(np.arange(m + 1) / m * math.pi)[:, None]
    for i in range(1, m + 1):
        for j in range(n):
            v = G[i, j]; r = np.linalg.norm(v); d = v / r; a, q = math.degrees(math.atan2(d[0], d[2])), math.degrees(math.acos(np.clip(d[1], -1, 1))); need = H.r(a, q) + .010; G[i, j] = d * max(r, need)
    V = H.place(G.reshape(-1, 3)); F = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(m) for j in range(n)]; V, F = cloth.smooth(V, F, 3, .5), F; ce = V.mean(0)
    f = F[n * (m // 2)]; F = F if np.dot(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]), V[f[0]] - ce) > 0 else [q[::-1] for q in F]; hi = step(.55, .8, fbm(V, 30.)); st.add((V, F), HAT, mix(np.tile(WOOL, (len(V), 1)), srgb(0x454241), .6 * hi), .10, 60); S = Skin((V, F), (p.P, p.bf))
    st.add(strap(S, [H.place(B[j] * 1.02 + [0, .005, 0]) for j in range(0, n, 5)], .018, .003, .001, closed=True, taut=2), HAT, srgb(0x1d1b1a), .1, 60)
    q = H.place(np.array([.034, y0 + .034, .098])); q, nn, _ = S.near(q); st.add(lump(q + nn * .004, (.024, .030, .008), basis(H.R @ np.array([0, 1, 0]), nn), 3, 14), KIT, srgb(0xc2b48a), .2, 100)      # 帽徽：只有一小塊金屬色，不做圖案
    cups = {}
    for sd in (-1, 1):                                                                            # 耳機：黑膠木杯、皮墊、鐵叉
        out = unit(H.R @ np.array([sd, .02, .08])); at = H.place([sd * .092, -.020, -.004]); cups[sd] = at + out * .02; st.add(lathe([(-.010, .034), (-.004, .040), (.008, .040), (.012, .036)], at, out, 24), KIT, srgb(0x5a3f28), .2, 60); st.add(lathe([(.012, .034), (.026, .034), (.030, .028), (.034, .016), (.0345, .004)], at, out, 24), KIT, BLACK * 1.15, .1, 60); st.add(lathe([(.034, .012), (.037, .010)], at, out, 12), KIT, srgb(0x8d8779), 0)
    tops = [H.on(S, *g, .006)[0] for g in ((90, 72), (90, 50), (90, 28), (0, 0), (-90, 28), (-90, 50), (-90, 72))]; st.add(strap(S, [cups[1]] + tops + [cups[-1]], .024, .005, .004, taut=14), STRAP, LEATHER * 1.15, .2, 50); st.add(strap(S, [cups[1]] + tops + [cups[-1]], .006, .0065, .004, taut=14), STRAP, srgb(0xb79a66), .2, 200)
    for sd in (-1, 1): st.add(tube([cups[sd] + H.R @ np.array([0, -.026, .0]), cups[sd] + H.R @ np.array([sd * .012, .010, 0]), cups[sd] + H.R @ np.array([sd * .004, .050, 0])], .0035, 6), KIT, srgb(0x8d8779), 0)
    # 鬍子、兩鬢
    for sd in (-1, 1):
        y = (p.tip0[1] * .42 + p.mouth0[1] * .58); a = [face_at(p, sd * x, y - dy, .0008) for x, dy in ((.001, .000), (.010, .001), (.019, .0045), (.027, .010))]; st.add(tube(a, lambda t: .0052 * (1 - t) ** .5 + .0014, 8, .003), FACE, HAIR * .92, .25, 200)
    # 線：兩邊耳機在胸前併成一條，手持麥克風（橡皮罩）掛在左胸
    k = p.shell; fr = lambda x, y, o=.008: k.front(x, y) + [0, 0, o]; L = lambda sd: cups[sd] + H.R @ np.array([0, -.036, -.004]); j = fr(.045, 1.315, .016)
    st.add(tube([L(1), H.place([.112, -.115, -.015]), p.b.at('neck01') + [.120, .005, .02], fr(.095, 1.385), j], .0045, 6), KIT, BLACK, 0); st.add(tube([L(-1), H.place([-.108, -.115, -.015]), p.b.at('neck01') + [-.112, .005, .025], fr(-.055, 1.375, .012), j], .0045, 6), KIT, BLACK, 0); st.add(lump(j, (.024, .034, .018), None, 4, 14), KIT, srgb(0x45413a))
    st.add(tube([j, fr(.030, 1.24, .012), fr(.018, 1.15), fr(.03, 1.06), fr(.04, 1.0)], .005, 6, on=k), KIT, BLACK, 0); e = fr(.0, 1.205, .030); st.add(tube([j, fr(.020, 1.285, .022), e + [0, .045, -.004]], .004, 6), KIT, BLACK, 0)
    ax = unit(np.array([-.25, -.55, .8])); st.add(lathe([(-.040, .010), (-.034, .019), (-.010, .021), (-.004, .024), (.016, .034), (.020, .034), (.021, .028), (.008, .018), (.007, .002)], e, ax, 22), KIT, srgb(0x2f2c28), .12, 60)

def mapboard(p, st):
    """左手托著的地圖板：木板夾一張摺好的地圖，蠟筆畫了進攻路線"""
    b = p.b; f = [b.at('finger%d-2.L' % i) for i in (2, 3, 4)]; n = unit(np.array([-.12, .80, -.58])); u = unit(np.array([.10, .58, .80]) - n * np.dot([.10, .58, .80], n)); x = np.cross(u, n); at = np.mean(f, 0) + n * .020 + x * -.045 * np.sign(x[0]) + u * .035; R = np.stack([x, u, n], 1); w, h = .235, .300
    st.add(lump(at, (w, h, .012), R, 14, 34), KIT, srgb(0x7d5f38), .2, 40); nu, nv = 60, 76; V = np.array([at + R @ np.array([(i / nu - .5) * (w - .018), (j / nv - .5) * (h - .020), .0085]) for j in range(nv + 1) for i in range(nu + 1)]); g = np.array([[(i / nu - .5) * w, (j / nv - .5) * h, 0] for j in range(nv + 1) for i in range(nu + 1)])
    C = np.tile(srgb(0xd2c49c), (len(V), 1)); C = mix(C, srgb(0x8f9c62), step(.50, .56, fbm(g + 3, 16.))); C = mix(C, srgb(0xb9c4bd), step(.62, .66, fbm(g + 8, 11.))); road = np.abs(noise(g * 13 + 2) - .5); C = mix(C, srgb(0xa3573a), .85 * step(.035, .015, road)); C = mix(C, srgb(0x9a9070), .6 * ((np.abs(g[:, 0]) < .002) | (np.abs(g[:, 1] - .03) < .002)))
    y = g[:, 1]; path = .035 * np.sin(y * 17) - .02; C = mix(C, srgb(0xb03424), 1. * (np.abs(g[:, 0] - path) < .0055) * (np.abs(y) < .10)); C = mix(C, srgb(0x35507a), 1. * (np.abs(np.hypot(g[:, 0] - .045, y - .085) - .020) < .0045)); F = [[j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i] for j in range(nv) for i in range(nu)]
    d = np.dot(np.cross(V[F[0][1]] - V[F[0][0]], V[F[0][2]] - V[F[0][0]]), n); st.add((V, F if d > 0 else [q[::-1] for q in F]), KIT, C, 0)
    st.add(lump(at + R @ np.array([0, h / 2 - .012, .012]), (.09, .024, .012), R, 5, 16), KIT, srgb(0x6e6c62), .2, 60); st.add(tube([at + R @ np.array([.07, -.05, .015]), at + R @ np.array([.035, .02, .016])], .0045, 6), KIT, srgb(0xb03424), 0)

ROWS, LEAN = (5, 35), (0, 0)
CENTRE, SIZE = (.025, 1.3125, .07), (1.125, 1.125)
BELT = 1.05
