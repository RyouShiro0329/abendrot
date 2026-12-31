# 英國皇家空軍噴火飛行員，1944 年 6 月，二十出頭。坐姿，右手握桿、左手在油門；看得到的是胸口以上，做到腰。
# 史實來源：
#   C 型皮飛行帽（棕色皮、橡皮耳機座，1944 年起有線路改良版）：https://collections.rafmuseum.org.uk/collection/object/object-72003
#   Mk VIII 護目鏡：https://www.awm.gov.au/collection/C157512
#   G 型氧氣面罩（綠色橡膠、二六型麥克風、藍灰色鬆緊帶、麂皮襯）：https://www.awm.gov.au/collection/C234714 、https://www.ima-usa.com/products/original-british-wwii-raf-type-c-leather-flying-helmet-with-mk-viii-goggles-and-oxygen-mask
#   1941 型救生背心（黃色棉斜紋布、左右前片與領子都有木棉墊、三顆銅釦、兩條布帶、右下方二氧化碳瓶與拉桿）：https://www.awm.gov.au/collection/C1138767
#   座墊式降落傘的背帶（白色棉織帶、胸前中央四點式轉鎖）：https://www.awm.gov.au/collection/C115096
# 取捨：座艙的沙頓式安全帶（兩肩兩腰、插銷扣在肚子前）與棕色皮長手套照一般資料做，沒有查到可以引用的實物頁面；絲巾是自己加的，不放階級章、翼章、中隊碼。
from wear import *
from gear import _mean

BLUE, MAE, WEBB, WHITE_W, LEATHER, BLACK = srgb(0x566479), srgb(0xbf973c), srgb(0xa89b74), srgb(0xc8c1ab), srgb(0x5e3c26), srgb(0x25231f)
MASK, CHAMOIS, BRASS, GREY, SILK = srgb(0x76806a), srgb(0x9a7348), srgb(0xb08a3e), srgb(0x72797a), srgb(0xd3cbb6)

def pose(b):
    b.bend(['spine03', 'spine02', 'spine01'], 'x', -4); b.look(14, 1, 0)
    b.reach('R', (-.045, 1.115, .335), (-1, -.8, -.3), (.35, .35, .85), (.85, .1, -.35), (2, 6)); b.curl('R', [(48, 66, 34)] * 4, (24, 24, 16))
    b.reach('L', (.285, 1.10, .245), (1, -.7, -.7), (-.05, -.15, 1), (-.75, -.65, 0), (2, 4)); b.curl('L', [(40, 52, 26)] * 4, (14, 18, 12))

def make(data, st):
    p = Person(data, [('caucasian-male-young', 1.), ('universal-male-young-averagemuscle-averageweight', .7), ('universal-male-young-minmuscle-averageweight', .3)],
        [('head/head-oval', .6), ('nose/nose-point-up', .4), ('nose/nose-scale-horiz-decr', .3), ('*cheek/cheek-volume-incr', .2), ('chin/chin-width-decr', .3), ('*eyes/eye-scale-incr', .3), ('head/head-age-decr', .3)])
    b = p.b; pose(b); p.ready(); p.skin(st, dict(skin=srgb(0xd0a283), hair=srgb(0x7a5a36), iris=srgb(0x4f7391), stubble=0, grime=.08, brow=.0050, nape=-.05), lambda a: 56 + 40 * step(45, 80, abs(a))); p.hands(st, srgb(0x6f4a2c), .0035)
    # ---- 藍灰色戰鬥服 ----
    V0, P, F = p.coat('raf', .93, 1.50, lambda V, a: .012 + .008 * step(1.32, 1.10, V[:, 1]) * (1 - a), loose=.16, bend=.8, stiff=10); arm = step(.17, .21, np.abs(V0[:, 0])); P = folds(P, F, .0085, 12., 21., (1, 2.6, 1)); C = np.tile(BLUE, (len(P), 1)); C = mix(C, BLUE * 1.16, .6 * step(.5, .8, fbm(P, 8.))); C = mix(C, srgb(0x3c4552), .5 * step(.55, .8, fbm(P + 5, 9.))); P, C = p.seams(V0, P, F, C); wd = np.minimum(np.linalg.norm(V0 - b.head['wrist.L'], axis=1), np.linalg.norm(V0 - b.head['wrist.R'], axis=1)); st.add((P, [f for f in F if wd[f].min() > .07]), COAT, crease(P, F, C), .08, 45)
    p.shell = Skin((P, F)); J = Skin((P, [f for f in F if np.abs(V0[f, 0]).max() < .20]))          # J＝只有身體：手臂擋在胸前時，背心才不會黏到袖子上
    SK = Skin((p.P, p.bf)); ring, collar = p.neckwear(st)
    a = [ring(.070, .006, .028 - .016 * math.cos(t), t) for t in np.arange(14) / 14 * math.tau]; st.add(strap(SK, a, .054, .008, .003, closed=True, taut=2, bulge=.009), SECOND, SILK, .14, 50); k = ring(.084, .012, -.012, .15); st.add(lump(k, (.060, .050, .034), rot('z', .3), 3, 20), SECOND, SILK * .95, .2, 40); st.add(lump(k + [.012, -.040, .004], (.070, .060, .024), rot('z', -.25), 3, 20), SECOND, SILK, .2, 40)
    collar(0, 0, 0, 0, .50, BLUE * 1.05, COAT, .005, 60, prof=[(.083, -.018), (.084, .012), (.086, .036), (.092, .044), (.102, .038), (.116, .012), (.128, -.012)], dip=.040)
    S = maewest(p, st, V0, P, F, J); harness(p, st, S)
    for s, sd in (('L', 1), ('R', -1)):                                                           # 長手套的喇叭口，套在袖子外面
        w, e = b.at('wrist.' + s), b.at('lowerarm01.' + s); d = unit(e - w); w0 = w - d * .012; q = lathe([(-.012, .034), (0, .038), (.02, .043), (.05, .052), (.10, .060), (.145, .067), (.150, .066), (.146, .058), (.05, .044)], w0, d, 28); st.add(q, HAND, srgb(0x7b5230), .22, 40); st.add(lathe([(.134, .0672), (.140, .0682), (.146, .0675)], w0, d, 28), HAND, srgb(0x4c3220)); st.add(lathe([(.018, .044), (.024, .047), (.034, .050), (.038, .049)], w0, d, 28), STRAP, srgb(0x4c3220))
    helmet(p, st); mask(p, st, S)

def maewest(p, st, V0, P, F, J):
    """1941 年式救生背心：黃色斜紋布，前胸左右兩大塊木棉浮墊、脖子後面一圈領墊，三顆銅扣、兩條布繩，右下方有二氧化碳瓶和拉桿"""
    b = p.b; keep = [f for f in F if abs(V0[f, 0]).max() < .146 + .02 * step(1.40, 1.30, V0[f, 1].mean()) and 1.02 < V0[f, 1].mean() < 1.462]; used = sorted({i for f in keep for i in f}); at = {i: k for k, i in enumerate(used)}; Q0, Q, G = V0[used].copy(), P[used], [[at[i] for i in f] for f in keep]
    for L in cloth.border(G):                                                                     # 沿著面裁出來的邊是鋸齒，順成一條線
        for _ in range(40): Q0[L] = Q0[L] * .4 + _mean(Q0[L], True) * .6; Q[L] = Q[L] * .4 + _mean(Q[L], True) * .6
    Q = cloth.smooth(Q, G, 14, .5); N = cloth.normals(Q, G); x, y, z = Q0.T; ax = np.abs(x); fr = step(-.02, .05, z); lobe = fr * step(.002, .050, ax) * step(.172, .110, ax) * step(1.075, 1.17, y) * step(1.47, 1.36, y); T = .008 + .054 * lobe ** .8 + .012 * (1 - fr) * step(1.10, 1.2, y)
    quilt = np.maximum(step(.007, .002, np.abs(y - 1.30 + .06 * ax)), step(.007, .002, np.abs(y - 1.19 + .06 * ax))) * step(.02, .05, ax) * fr; T = T * (1 - .30 * quilt) + (.012 * (fbm(Q0 * [1, 2.2, 1], 26.) - .5)) * lobe
    Z = np.array([J.out(q, .005) for q in Q]) + N * T[:, None]; Z = cloth.smooth(Z, G, 3, .5); Z = np.array([J.out(q, .005) for q in Z]); C = np.tile(MAE, (len(Z), 1)); C = mix(C, MAE * [1.12, 1.14, 1.2], .6 * step(.45, .8, fbm(Z, 9.))); C = mix(C, srgb(0x8a6a2a), .55 * step(.5, .8, fbm(Z + 3, 13.)))
    C = mix(C, srgb(0x6a4d20), .85 * step(.009, .003, ax) * fr); C = mix(C, srgb(0x7d5c25), .6 * quilt); st.add((Z, G), SECOND, crease(Z, G, C, 12), .08, 45); lo = Z - N * .010; S = Skin((Z, G), (P, F))
    for L in cloth.border(G): L = L + L[:1]; st.add(slab(np.stack([Z[L], lo[L]], 1), np.stack([Z[L] - N[L] * .002, lo[L]], 1)), SECOND, MAE * .62); st.add(tube(Z[L][::3], .0035, 6), SECOND, MAE * .70, .1, 60)
    ring, _ = p.neckwear(st); a = np.radians([28, 45, 65, 90, 120, 150, 180, 210, 240, 270, 295, 315, 332]); pts = [ring(.112 - .010 * math.cos(t) ** 2, .006, .004 - .050 * max(0, math.cos(t)) + .012 * max(0, -math.cos(t)), t) for t in a]      # 領墊
    puff = lambda q: .0285 * min(1, 3.2 * min(q, 1 - q) + .45) * (1 - .10 * max(0, math.cos(q * math.tau * 6)) ** 8); nk = tube([J.out(q, .016) for q in pts], puff, 16, .007); st.add(nk, SECOND, crease(nk[0], nk[1], np.tile(MAE * 1.05, (len(nk[0]), 1)), 8), .14, 40)
    S = Skin((Z, G), (P, F), nk); front = S.front
    for yy in (1.385, 1.27, 1.15): st.add(lathe([(0, .012), (.005, .012), (.007, .008), (.004, .003)], front(.0, yy) + [0, 0, .004], (0, 0, 1), 16), KIT, BRASS * 1.1)
    for yy in (1.33, 1.21):                                                                       # 布繩打的蝴蝶結
        q = front(0, yy) + [0, 0, .010]; st.add(tube([front(-.05, yy + .01) + [0, 0, .004], q + [-.024, .014, .006], q, q + [.024, .014, .006], front(.05, yy + .01) + [0, 0, .004]], .0045, 6), SECOND, srgb(0xd8c48a), .1, 90); st.add(tube([q, q + [-.014, -.022, .006], q + [-.018, -.044, .004]], .004, 6), SECOND, srgb(0xd8c48a)); st.add(tube([q, q + [.015, -.020, .006], q + [.024, -.040, .004]], .004, 6), SECOND, srgb(0xd8c48a))
    q = front(-.105, 1.095) + [0, 0, .010]; st.add(lathe([(-.045, .006), (-.040, .013), (.030, .013), (.036, .007), (.046, .007)], q, (.1, 1, 0), 14), KIT, srgb(0x7f8a86), .15, 60); st.add(lump(q + [-.004, .050, .008], (.012, .060, .008), rot('z', .3), 5, 12), KIT, srgb(0xc9c4b4), 0); return S

def harness(p, st, S):
    """兩套帶子：座艙的沙頓式安全帶（兩肩兩腰，在肚子上用一根插銷扣住）、降落傘背帶與圓形快卸扣"""
    front, back = S.front, S.back; top = lambda x, z: (S.ray((x, 1.9, z), (0, -1, 0), 1.2) or [np.array([x, 1.47, z])])[0]
    for sd in (-1, 1):
        zt = p.b.at('upperarm01.L')[2]; st.add(strap(S, [front(sd * .012, 1.075), front(sd * .040, 1.18), front(sd * .062, 1.30), front(sd * .078, 1.40), top(sd * .092, zt), back(sd * .085, 1.40), back(sd * .06, 1.28), back(sd * .04, 1.15), back(sd * .03, 1.05)], .046, .004, .003, taut=22), STRAP, WEBB, .16, 60)
        st.add(strap(S, [front(sd * .112, 1.03), front(sd * .118, 1.14), front(sd * .122, 1.26), front(sd * .124, 1.37), top(sd * .132, zt), back(sd * .120, 1.38), back(sd * .10, 1.27), back(sd * .10, 1.12)], .040, .004, .002, taut=22), STRAP, WHITE_W, .14, 60)
        q, n, _ = S.near(front(sd * .061, 1.29)); st.add(lump(q + n * .008, (.056, .034, .010), basis((sd * .1, 1, 0), n), 6, 18), KIT, srgb(0x8b8a80), .2, 90); q, n, _ = S.near(front(sd * .121, 1.235)); st.add(lump(q + n * .008, (.050, .042, .010), basis((0, 1, 0), n), 6, 18), KIT, srgb(0x9a9688), .2, 90)
    q, n, _ = S.near(front(0, 1.075)); st.add(lathe([(.004, .036), (.016, .036), (.020, .030), (.022, .012), (.026, .011), (.027, .004)], q, n, 26), KIT, srgb(0x9b978a), .15, 90); st.add(lump(q + n * .024, (.050, .012, .006), basis(rot(n, .5) @ np.array([0, 1., 0]), n), 5, 12), KIT, srgb(0xa43c2c), 0)

def helmet(p, st):
    """C 型皮飛行帽（棕色羊皮、六片拼縫、橡皮耳機座）；Mk VIII 護目鏡推在額頭上"""
    H = p.head; f = lambda a: abs((a + 180) % 360 - 180); edge = lambda a: 69 + 61 * step(34, 66, f(a)) - 8 * step(120, 180, f(a)); V, F = H.shell(edge, .0075, .005, 110, 44, 3); A, Q = H.AP.T; D = H.dirv(A, Q); LX = np.abs(D[:, 0]); C = np.tile(LEATHER, (len(V), 1)); C = mix(C, srgb(0x75492e), .6 * step(.4, .8, fbm(D, 7.))); C = mix(C, srgb(0x43291a), .5 * step(.45, .85, fbm(D + 7, 9.)))
    seam = np.maximum(step(.028, .012, np.abs(LX - .30)) * (D[:, 1] > .15), step(.026, .010, np.abs(D[:, 2] - .02 - .1 * LX)) * (D[:, 1] > .30) * (LX > .3)); seam = np.maximum(seam, step(.03, .012, np.abs(D[:, 1] - .16)) * (D[:, 2] < .4)); C = mix(C, srgb(0x2c1a10), .85 * seam); st.add((V, F), HAT, C, .10, 60); S = Skin((V, F))
    st.add(strap(S, [H.on(S, a, edge(a) - 3)[0] for a in range(-62, 63, 8)], .012, .003, .001, taut=2), HAT, srgb(0x8a5f3c), .2, 60)
    for sd in (-1, 1):
        out = unit(H.R @ np.array([sd, .0, .06])); at = H.place([sd * .088, -.026, -.006]); st.add(lathe([(-.012, .046), (-.002, .046), (.002, .042)], at, out, 26), HAT, srgb(0x6d472c), .2, 60); st.add(lathe([(0, .036), (.026, .034), (.032, .030), (.034, .022), (.028, .016), (.028, .002)], at, out, 26), KIT, BLACK, .12, 60); p.cup = getattr(p, 'cup', {}); p.cup[sd] = (at, out)
    c = dict(frame=GREY, pad=srgb(0x7a4a2c), band=srgb(0x6f7466), line=srgb(0xa8a58f)); goggles(st, H, S, lambda a: 66 + 18 * step(30, 170, min(a, 360 - a)), 55, 22, c, (.082, .062), .012, 4.2)

def mask(p, st, S):
    """G 型氧氣面罩：灰綠橡皮，正面是黑色的麥克風；蛇管接到胸前，棕色編織線接到帽子"""
    H = p.head; R = H.R; m = p.on_head([0, (p.tip0[1] + p.chin0[1]) / 2 + .010, p.tip0[2] - .020]); fw = unit(R @ np.array([0, -.10, 1.])); B = np.stack([unit(R @ np.array([1., 0, 0])), unit(np.cross(fw, R @ np.array([1., 0, 0]))), fw], 1); taper = lambda x, y, z: (x * (.86 - .30 * max(0, y) - .10 * max(0, z)), y, z * (1 - .22 * y))
    st.add(lump(m - fw * .010, (.098, .118, .070), B, 2.8, 34, taper), SECOND, CHAMOIS, .2, 60); st.add(lump(m, (.090, .108, .076), B, 2.9, 36, taper), SECOND, MASK, .12, 40); q = m + fw * .030 + B[:, 1] * -.010; st.add(lathe([(0, .030), (.012, .030), (.016, .027), (.018, .018), (.0185, .003)], q, fw, 26), KIT, BLACK, .10, 60); st.add(lump(q + fw * .020 + B[:, 1] * -.002, (.008, .024, .008), B, 4, 10), KIT, srgb(0x8d8a80), 0); st.add(lathe([(.0, .006), (.004, .005)], q + fw * .017 + B[:, 0] * .014, fw, 10), KIT, srgb(0xd0ccbc), 0)
    for sd in (-1, 1):
        at, out = p.cup[sd]; side = lambda y, k: m + B[:, 0] * sd * k + B[:, 1] * y - fw * .012; far = at + out * .012 + R @ np.array([0, 0, .034]); SF = Skin((p.P, p.bf)); st.add(strap(SF, [side(.016, .036), (side(.016, .05) + far) / 2 + out * .006, far + R @ np.array([0, .010, 0])], .016, .003, .003, taut=6), STRAP, srgb(0x8c948c), .15, 60); st.add(strap(SF, [side(-.024, .038), (side(-.024, .05) + far) / 2 + out * .006 - B[:, 1] * .010, far - R @ np.array([0, .022, 0])], .016, .003, .003, taut=6), STRAP, srgb(0x8c948c), .15, 60)
    fr = lambda x, y, o: S.front(x, y) + [0, 0, o]; h0 = m + B[:, 1] * -.046 + fw * .004; rib = lambda s: 1 + .16 * math.sin(s * math.tau / .012); pts = [h0, h0 + B[:, 1] * -.030 + fw * .004, fr(-.030, 1.40, .032), fr(-.060, 1.31, .022), fr(-.085, 1.21, .020), fr(-.095, 1.12, .020), fr(-.10, 1.03, .018)]; st.add(lathe([(0, .017), (.022, .017)], h0 + B[:, 1] * .006, -B[:, 1], 16), SECOND, MASK * .8); st.add(tube(pts, .0140, 12, .003, rib), KIT, srgb(0x3c423a), .08, 60)
    at, out = p.cup[1]; e = at + out * .012 - R @ np.array([0, .036, 0]); st.add(tube([q + B[:, 1] * -.024 + fw * .008, q + B[:, 1] * -.050 + B[:, 0] * .030, q + B[:, 1] * -.052 + B[:, 0] * .066 - fw * .04, e - R @ np.array([0, .02, -.02]), e], .0042, 7), KIT, srgb(0xa87a3e), .2, 200)

TURNS = 16                                    # 座艙前後很明顯：八個方位最多差 22 度，看起來身體和座艙沒對齊
ROWS = LEAN = (5, 25, 45, 65, 85)             # 飛機側傾轉彎時從側面到正上方都看得到，每 20 度一排；圖面正對那一排的方向，差幾度也不會拉長
LEVELS = [96, 64, 48, 32, 24, 16, 12, 8]       # 拍的張數多，最細的一級小一點，檔案才不會太大；飛機平常也不會靠那麼近
CENTRE, SIZE = (0, 1.375, .01), (1.0, 1.0)
BELT = 1.05
