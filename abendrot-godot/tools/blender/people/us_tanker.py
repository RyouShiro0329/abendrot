# 美軍雪曼車長，1944 年 6 月諾曼第，士官，三十歲上下。右手扶艙口邊緣、左手拿麥克風講無線電。
# 史實來源：
#   M1938 戰車帽（纖維硬殼、透氣孔、皮革滾邊、皮護耳、R-14 耳機）：https://ima-usa.com/products/original-u-s-wwii-service-worn-m38-tanker-helmet-by-sears-saddlery-co-with-t-30-throat-microphone-size-7
#     https://www.ima-usa.com/products/u-s-wwii-m-1938-tanker-helmet
#   T-17 手持麥克風可以代替 T-30 喉頭麥克風：TM 11-700（1942）https://www.radionerds.com/images/c/c8/TM_11-700_1942.pdf ；雪曼的 SCR-528 無線電配 T-17：https://en.wikipedia.org/wiki/SCR-528
#   戰車兵夾克（棉斜紋布、針織領口袖口腰帶、銅拉鍊、斜插口袋）：https://tankmuseumshop.org/products/us-ww2-1st-pattern-tankers-jacket 、https://www.wwiiimpressions.com/products/443a
#   M3 肩掛手槍套（1942 年採用、一條肩帶、皮革原色）：https://www.americanrifleman.org/content/preview-1791-gunleather-m3-tanker-holster 、https://www.ima-usa.com/products/original-u-s-wwii-m3-colt-1911-45-tanker-shoulder-holster-by-l-m-e-dated-1943
# 取捨：槍套的肩帶過右肩、槍在左胸下，查不到寫明戴法的資料，照右手拔槍的方向定。護目鏡與望遠鏡照一般 M1938 護目鏡、6×30 望遠鏡的樣子做，沒有另外找到尺寸。
#   臂章只有三道軍階斜槓，不放師徽、番號。
from wear import *

OD_SHELL, LEATHER, LEATHER_D, JACKET, KNIT = srgb(0x5b5a3a), srgb(0x8a5a34), srgb(0x5a3a22), srgb(0x877c56), srgb(0x5a4c30)
BRASS, BLACK, STRAP_G, SHIRT = srgb(0xb08a3e), srgb(0x26241f), srgb(0xa9a184), srgb(0x6b5c3c)

def pose(b):
    b.bend(['spine03', 'spine02', 'spine01'], 'x', 7); b.bend(['spine03', 'spine02', 'spine01'], 'y', -6); b.look(-10, -4, 2)
    b.reach('R', (-.31, 1.17, .33), (-1, -.15, -.55), (-.1, -.55, .85), (.05, -1, -.5), (5, 6)); b.curl('R', [(30, 45, 30), (28, 48, 30), (30, 48, 30), (34, 48, 30)], (5, 15, 15), 3)
    b.reach('L', (.128, 1.365, .300), (1, -.9, -.25), (-.62, .70, .12), (-.35, .1, -1), (4, 8)); b.curl('L', [(60, 80, 45), (62, 82, 45), (64, 82, 45), (66, 80, 45)], (30, 30, 20))

def make(data, st):
    p = Person(data, [('caucasian-male-young', .92), ('caucasian-male-old', .08), ('universal-male-young-averagemuscle-averageweight', .5), ('universal-male-young-maxmuscle-averageweight', .5)],
        [('chin/chin-width-incr', .7), ('chin/chin-prominent-incr', .5), ('head/head-square', .6), ('chin/chin-cleft-incr', .6), ('nose/nose-width1-incr', .3), ('nose/nose-hump-incr', .4), ('eyebrows/eyebrows-trans-forward', .6), ('*cheek/cheek-bones-incr', .4), ('neck/neck-scale-horiz-incr', .5), ('head/head-age-incr', .25), ('*eyes/eye-scale-incr', .35)])
    b = p.b; pose(b); p.ready()
    p.skin(st, dict(skin=srgb(0xbf8a68), hair=srgb(0x4a3322), iris=srgb(0x5b6f7c), stubble=.38, grime=.35, brow=.0052), lambda a: 62); p.hands(st, srgb(0xb9835f))
    # ---- 戰車兵夾克（Jacket, Combat, Winter）：棉斜紋布面、毛呢裡，針織的領口、袖口、腰帶 ----
    V0, P, F = p.coat('us', .93, 1.50, lambda V, a: .016 + .010 * step(1.30, 1.10, V[:, 1]) * (1 - a), loose=.17, bend=1.2); arm = step(.17, .21, np.abs(V0[:, 0])); al = np.linalg.norm(V0 - np.where(V0[:, :1] > 0, 1, -1) * 0 - b.head['wrist.L'] * np.where(V0[:, :1] > 0, 1, 0) - b.head['wrist.R'] * np.where(V0[:, :1] > 0, 0, 1), axis=1)
    knit = np.maximum(step(1.045, 1.035, V0[:, 1]) * (1 - arm), step(.062, .052, al)); P = folds(P, F, .0085, 11., 3., (1, 2.4, 1), (1 - knit)); N = cloth.normals(P, F)
    ribs = np.where(arm > .5, np.arctan2(V0[:, 1] - 1.1, V0[:, 2]) * 9, np.arctan2(V0[:, 0], V0[:, 2]) * 22); P = P - N * (knit * (.010 - .0025 * np.sign(np.sin(ribs * 2))))[:, None]
    C = np.tile(JACKET, (len(P), 1)); C = mix(C, JACKET * [1.16, 1.14, 1.1], .6 * step(.5, .8, fbm(P, 7.))); C = mix(C, srgb(0x4f4630), .55 * step(.55, .8, fbm(P + 5, 9.)) * step(1.35, 1.1, P[:, 1])); C = mix(C, KNIT, knit)
    P, C = p.seams(V0, P, F, C); cx = np.abs(V0[:, 0]); C = mix(C, srgb(0x4a432e), .8 * (cx < .010) * (V0[:, 2] > 0) * (V0[:, 1] > 1.03)); C = mix(C, srgb(0x4b4531), step(.988, .984, V0[:, 1]) * (1 - arm)); st.add((P, F), COAT, crease(P, F, C), .07, 40); S = p.shell = Skin((P, F))
    front, back = S.front, S.back
    # 拉鍊：兩條銅齒之間一道暗縫
    zx = lambda y: -.02 * (1.45 - y) / .4; ys = np.linspace(1.05, 1.44, 9)
    for sd in (-1, 1): st.add(strap(S, [front(zx(y) + sd * .017, y) for y in ys], .016, .003), COAT, JACKET * .80)
    st.add(strap(S, [front(zx(y), y) for y in ys], .009, .0045), KIT, BRASS * .8, .25, 200)
    # 針織立領：繞著脖子一圈，前面敞開一點，露出毛呢襯衫領子
    ring, collar = p.neckwear(st)
    collar(.072, .070, .010, .062, .16, SHIRT, COAT, .005); collar(.086, .083, -.012, .040, .30, KNIT, COAT, .008, 60, 1); E = Skin((P, F), st.items[-1][:2])
    # 斜插口袋的滾邊、肩線與袖攏的縫線、臂章（士官的斜槓，軍階，不是番號）
    for sd in (-1, 1): st.add(strap(S, [front(sd * .155, 1.10), front(sd * .125, 1.155), front(sd * .10, 1.215)], .020, .004), COAT, JACKET * .78)
    for sd, s in ((1, 'L'), (-1, 'R')):
        h, e = b.at('upperarm01.' + s), b.at('lowerarm01.' + s); d = unit(e - h); o = unit(np.array([sd, .25, .0]) - d * np.dot([sd, .25, 0], d)); w = np.cross(d, o)
        m = h + d * .115; at = S.ray(m + o * .3, -o, .4)
        if at:
            for i in range(3): st.add(patch(S, at[0] - d * (.030 - .021 * i), -d, .075, .012, .003, shape=lambda u, v: (u, v + (.5 - abs(u) * 2) * 1.1 - .2), relax=0), STRAP, srgb(0xb8aa7c), .1, 100)
    # ---- 肩掛手槍套 M3：帶子斜過右肩，槍套在左腋下前方，牛皮原色 ----
    a = [front(.125, 1.20), front(.06, 1.275), front(-.03, 1.355), front(-.085, 1.415), b.at('upperarm01.R') * [.62, 0, 0] + [0, 1.475, -.005], back(-.085, 1.41), back(.0, 1.31), back(.09, 1.22), S.ray((1, 1.17, .02), (-1, 0, 0), 2)[0], front(.165, 1.175)]
    st.add(strap(S, a, .030, .0045, .003, closed=True, taut=30, wide=lambda t: 1.0 + .9 * np.exp(-((t - .42) / .09) ** 2)), STRAP, LEATHER, .22, 30)
    hc = front(.135, 1.135); n = S.near(hc)[1]; dn = unit(np.array([-.25, -1, .05])); R = basis(-dn, n); R = np.stack([np.cross(R[:, 1], unit(n - R[:, 1] * n.dot(R[:, 1]))), R[:, 1], unit(n - R[:, 1] * n.dot(R[:, 1]))], 1)
    st.add(lump(hc + n * .012, (.105, .20, .034), R, 5, 26, lambda x, y, z: (x * (1.0 if y > .1 else .62 + .38 * (y + 1) / 1.1), y, z)), KIT, LEATHER * .95, .25, 35); st.add(lump(hc + n * .024 + R @ [.012, .062, 0], (.055, .085, .030), R, 4), KIT, srgb(0x3c3a36)); st.add(lump(hc + n * .034 + R @ [.0, .030, .0], (.028, .10, .012), R @ rot('z', .5), 5), STRAP, LEATHER * .72); st.add(lathe([(0, .008), (.005, .006)], hc + n * .040 + R @ [.02, .0, 0], n, 10), KIT, BRASS)
    over = lambda q: max((q, (S.ray(q + [0, .2, 0], (0, -1, 0), .4) or [q])[0] + [0, .005, 0]), key=lambda v: v[1])      # 至少擱在肩膀上面
    # ---- 6×30 望遠鏡掛在胸前 ----
    bc = front(-.045, 1.185) + np.array([0, 0, .035]); BR = rot('x', -.28)
    for sd in (-1, 1):
        q = lambda x, y, z: bc + BR @ np.array([x, y, z]); ax = BR @ np.array([0, -1, 0]); st.add(lathe([(-.055, .017), (-.050, .019), (-.034, .019), (-.030, .015), (-.012, .017), (.0, .026), (.030, .027), (.040, .024), (.052, .029), (.075, .030), (.078, .026), (.072, .0)], q(sd * .036, 0, 0), ax, 18), KIT, srgb(0x35352a), .2, 60)
        st.add(lathe([(0, .022), (.002, .021)], q(sd * .036, -.072, 0), ax, 16), KIT, srgb(0x6f8488), .3, 40); st.add(lathe([(0, .0145), (.002, .013)], q(sd * .036, .056, 0), -ax, 14), KIT, srgb(0x5d7074))
    st.add(lump(bc, (.055, .045, .020), BR, 5), KIT, srgb(0x3d3c30)); nk = lambda a_, r=.106, h=-.004: over(ring(r, .004, h, a_))
    st.add(strap(E, [bc + BR @ [.050, .02, 0], front(.055, 1.30), front(.082, 1.385), nk(1.2), nk(1.7), nk(2.5), nk(3.14), nk(3.8), nk(4.6), nk(5.08), front(-.090, 1.385), front(-.075, 1.30), bc + BR @ [-.050, .02, 0]], .013, .003, .004, taut=16), STRAP, LEATHER_D, .2, 40)
    helmet(p, st); mic(p, st, S)

def helmet(p, st):
    """M1938：硬纖維外殼、頂上一圈透氣孔、皮革滾邊，兩側皮護耳裡面是 R-14 耳機；護目鏡推在前面"""
    H = p.head; edge = lambda a: 78 + 14 * step(35, 80, abs((a + 180) % 360 - 180)) + 6 * step(120, 180, abs((a + 180) % 360 - 180))
    dome = lambda a, q, r: max(r, .126) if q > 12 else max(r, .124); V, F = H.shell(edge, .019, .006, 96, 34, 14, ears=False, fn=dome); A, Q = H.AP.T; C = np.tile(OD_SHELL, (len(V), 1)); hole = np.zeros(len(V)); D = H.dirv(A, Q)
    for a, q in [(0, 38), (45, 40), (-45, 40), (90, 42), (-90, 42), (135, 42), (-135, 42), (180, 42), (22, 12), (-158, 12)]: hole = np.maximum(hole, step(7.0, 5.2, np.degrees(np.arccos(np.clip(D @ H.dirv(a, q), -1, 1)))))
    C = mix(C, srgb(0x8f8a63), .5 * step(.62, .8, fbm(D, 9.))); C = mix(C, srgb(0x3a3826), .4 * step(.55, .8, fbm(D + 4, 5.))); C = mix(C, srgb(0x1c1912), hole); V = V - (H.R @ D.T).T * (hole * .006)[:, None]; st.add((V, F), HAT, C, .08, 50); S = Skin((V, F))
    # 前後與左右的皮條、下緣一圈皮革滾邊（淺色的車線）
    arc = lambda f: [H.on(S, *q)[0] for q in f]
    st.add(strap(S, arc([(90, 86), (90, 60), (90, 30), (0, 0), (-90, 30), (-90, 60), (-90, 86)]), .024, .0035, taut=4), HAT, LEATHER * .72, .2, 40); st.add(strap(S, arc([(0, 74), (0, 50), (0, 25), (0, 0), (180, 25), (180, 50), (180, 92)]), .020, .003, taut=4), HAT, LEATHER * .66, .2, 40)
    rim = [H.on(S, a, edge(a) - 4.5)[0] for a in range(0, 360, 12)]; st.add(strap(S, rim, .026, .0045, .001, closed=True, taut=3), HAT, LEATHER, .25, 45); st.add(strap(S, [H.on(S, a, edge(a) - 7.8)[0] for a in range(0, 360, 12)], .005, .006, .001, closed=True, taut=3), HAT, srgb(0xc0a56c), .3, 300)
    for sd in (-1, 1):                                                                            # 兩側斜的皮帶扣（夾護目鏡鬆緊帶）
        st.add(strap(S, arc([(sd * 62, 66), (sd * 88, 74), (sd * 112, 82)]), .022, .006, .004, taut=3), STRAP, srgb(0xa98550), .25, 40)
        # 護耳：皮革墊片往下包住耳朵，外面一片橄欖綠硬板，中間是耳機的黑膠座
        out = H.R @ np.array([sd * .96, -.10, .06]); out = unit(out); dn = unit(H.R @ np.array([sd * -.05, -1, .13])); R = basis(-dn, out); R[:, 2] = unit(np.cross(R[:, 0], R[:, 1])); at = H.place([sd * .083, -.052, -.006])
        shape = lambda x, y, z: (x * (1 if y > 0 else 1 - .30 * abs(y) ** 1.5), y, z); st.add(lump(at, (.088, .145, .024), R, 5, 30, shape), HAT, LEATHER * 1.05, .22, 40); st.add(lump(at + out * .009 + dn * -.004, (.064, .108, .016), R, 6, 26, shape), HAT, OD_SHELL * .9, .15, 50)
        st.add(lathe([(0, .033), (.010, .033), (.014, .028), (.018, .024), (.019, .010)], at + out * .013 + dn * -.004, out, 22), KIT, BLACK, .15, 50); st.add(lathe([(0, .013), (.004, .011)], at + out * .031 + dn * -.004, out, 14), KIT, srgb(0x6b675c))
        st.add(strap(Skin((p.P, p.bf)), [at + dn * .062 + out * -.004, p.on_head([sd * .050, p.chin0[1] + .012, -.038]), p.on_head([sd * .024, p.chin0[1] - .012, -.022]), p.on_head([0, p.chin0[1] - .014, -.012])], .012, .003, .002, taut=8), STRAP, LEATHER_D, .2, 40)      # 下巴帶
    # 後頸護片與鬆緊帶
    bk = unit(H.R @ np.array([0, -.12, -1.])); dn = unit(H.R @ np.array([0, -1, .10])); R = basis(-dn, bk); st.add(lump(H.place([0, -.066, -.084]), (.135, .080, .018), R, 4.5, 30, lambda x, y, z: (x, y, z - .55 * x * x * 1.0)), HAT, LEATHER * .92, .22, 40)
    st_ = dict(frame=srgb(0x77765e), pad=srgb(0x4b3a2a), band=STRAP_G, line=srgb(0x6d674f)); goggles(st, H, S, lambda a: 64 + 12 * step(30, 170, min(a, 360 - a)), 62, 20, st_)      # M1938 雙片護目鏡：灰綠金屬框、深色鏡片
    # 耳機線：兩邊各一條，在左後方併成一條垂到胸前
    SK = Skin((p.P, p.bf)); L = lambda sd: H.place([sd * .100, -.075, -.018]); j = p.b.at('neck01') + np.array([.075, .035, -.075]); st.add(tube([L(-1), H.place([-.085, -.135, -.060]), p.b.at('neck01') + [-.05, .05, -.085], p.b.at('neck01') + [.03, .045, -.092], j], .0042, 6), KIT, BLACK, 0)
    k = p.shell; fr = lambda x, y: k.front(x, y) + [0, 0, .008]; st.add(tube([L(1), H.place([.098, -.125, -.035]), j + [.022, .02, .03], (k.ray((.115, 1.8, .03), (0, -1, 0), .6) or [fr(.115, 1.41)])[0] + [0, .006, 0], fr(.105, 1.395), fr(.098, 1.33), fr(.088, 1.24), fr(.075, 1.15), fr(.07, 1.06), fr(.07, 1.005)], .0045, 6, on=k), KIT, BLACK, 0)
    st.add(lump(fr(.088, 1.255), (.024, .052, .022), None, 5, 14), KIT, srgb(0x3a3631)); 

def mic(p, st, S):
    """手持麥克風 T-17：黑色膠木，圓頭加長柄，線從柄底出來"""
    b = p.b; h = b.at('finger3-1.L'); w = b.at('wrist.L'); m = (b.at('finger3-2.L') + b.at('finger3-3.L')) / 2; f = unit(h - w); side = unit(b.at('finger2-1.L') - b.at('finger5-1.L')); grip = (h * .35 + m * .65); ax = unit(side * .95 + np.array([-.15, .5, -.1])); mouth = p.on_head(p.mouth0)
    head = grip + ax * .085; fc = unit(mouth - head); st.add(tube([grip - ax * .055, grip - ax * .02, grip + ax * .04, head - ax * .015], lambda t: .0125 + .003 * abs(t - .4), 12), KIT, BLACK, .1, 60); st.add(lathe([(-.016, .020), (-.013, .030), (.004, .032), (.010, .028), (.014, .020), (.0145, .004)], head, fc, 22), KIT, srgb(0x2e2b26), .1, 60); st.add(lathe([(0, .017), (.003, .015)], head + fc * .0135, fc, 14), KIT, srgb(0x77736a), .2, 200)
    k = lambda x, y, o=.010: S.front(x, y) + [0, 0, o]; e = grip - ax * .055; st.add(tube([e, e + [.0, -.05, .012], (e + k(.07, 1.24)) / 2 + [.01, -.045, .045], k(.05, 1.20, .03), k(.04, 1.10), k(.045, 1.04), k(.05, 1.005)], .0045, 6, on=S), KIT, BLACK, 0)

ROWS, LEAN = (5, 35), (0, 0)                  # 拍哪幾排仰角；LEAN＝那一排的圖在遊戲裡往後倒幾度（0＝直立）
CENTRE, SIZE = (-.02, 1.3125, .08), (1.125, 1.125)  # 畫面中心與寬高（公尺）。左右、前後對準頭：換方向、換仰角時頭才不會跳
BELT = 1.05                                   # 腰的高度：遊戲裡的原點
