# 美國海軍登陸艇船員共同的部分，1944 年 6 月諾曼第：M1 鋼盔、木棉救生衣、藍色甲板夾克。舵手在 usn_coxswain.py，機槍手在 usn_gunner.py。
# 史實來源：
#   每人一件木棉救生衣、LCM(3) 的舵手在鋼板圍起來的駕駛室裡轉舵輪、機槍在駕駛室旁邊：海軍 1943 年登陸艇手冊 Skill in the Surf 第三章 https://ibiblio.org/hyperwar/USN/ref/SurfSkill/SurfSkill-3.html
#   登陸艇駕駛用的木棉救生衣（海軍藍、綁帶、有頸枕，人昏過去頭也不會沉下去）：https://www.ima-usa.com/products/original-u-s-wwii-united-states-navy-kapok-life-jacket-as-used-by-landing-craft-operators-during-d-day-rare
#   登陸艇隊的 M1 鋼盔（1941 年式、固定耳、整頂漆海軍灰）：https://www.ima-usa.com/products/original-u-s-wwii-navy-boat-pool-landing-craft-m1-fixed-bale-helmet
#   鋼盔下緣漆一圈藍灰色：https://www.usni.org/magazines/naval-history/1999/october/sailors-dressed-soldiers （頁面擋機器讀取，只讀到搜尋結果的摘要）
#   甲板夾克（深藍、前開拉鍊、針織袖口與立領，樣子接近陸軍的戰車兵夾克）：https://analogshift.com/blogs/transmissions/us-navy-n-1-deck-jacket-history
# 取捨：救生衣的縫線與綁帶位置查不到尺寸，照一般背心式木棉衣的樣子做；鋼盔不畫紅圈、紅弧、編號與軍階，夾克不放 USN 字樣。
from wear import *
from gear import _mean

BLUE, KNIT, GREY, OD, BAND, WEB = srgb(0x4a5468), srgb(0x39414f), srgb(0x6d787b), srgb(0x5a5c40), srgb(0x7f909c), srgb(0x807a55)
CENTRE_Y, SIZE, CUT, SPAN = .90, (1.125, 1.875), -1., .90                                # 全身；CUT＝高度多少以下不要；SPAN＝深度記到前後幾公尺（人高，俯看時頭腳差很多）
ROWS = LEAN = (0, 15, 30, 45, 60)                                                       # 每 15 度一排：再疏的話，手和模型上的握把、舵輪就對不齊
LEVELS = [64, 48, 32, 24, 16, 12, 8]                                                    # 過場鏡頭最近時每公尺 30 格，操作時也不到 50 格
BLACK, STEEL = srgb(0x26241f), srgb(0x8b8a80)

def jacket(p, st, col=BLUE):
    """深藍甲板夾克：棉布面、針織的袖口與立領，前面一條拉鍊"""
    b = p.b; V0, P, F = p.coat('usn', .93, 1.50, lambda V, a: .017 + .010 * step(1.30, 1.10, V[:, 1]) * (1 - a), loose=.18, bend=1.1); arm = step(.17, .21, np.abs(V0[:, 0])); al = np.where(V0[:, 0] > 0, np.linalg.norm(V0 - b.head['wrist.L'], axis=1), np.linalg.norm(V0 - b.head['wrist.R'], axis=1))
    knit = step(.062, .052, al) * (arm > .5); P = folds(P, F, .009, 11., 5., (1, 2.4, 1), 1 - knit); N = cloth.normals(P, F); P = P - N * (knit * .009)[:, None]; C = np.tile(col, (len(P), 1)); C = mix(C, col * 1.18, .6 * step(.5, .8, fbm(P, 7.))); C = mix(C, col * .66, .5 * step(.55, .8, fbm(P + 5, 9.))); C = mix(C, KNIT, knit)
    P, C = p.seams(V0, P, F, C); C = mix(C, col * .6, .8 * (np.abs(V0[:, 0]) < .008) * (V0[:, 2] > 0) * (V0[:, 1] > 1.03)); st.add((P, F), COAT, crease(P, F, C), .07, 40); p.shell = Skin((P, F))
    ring, collar = p.neckwear(st); collar(.074, .072, .008, .050, .30, srgb(0x8093a5), COAT, .004); collar(.088, .087, -.014, .046, .34, KNIT, COAT, .008, 60, 1); return V0, P, F

def stand(b, left, right):
    """站姿：左右腿各（大腿, 膝蓋）轉幾度，大腿負的往前、膝蓋正的彎；腳掌轉回來踩平，再把整個人放低到腳底貼地。要在擺手臂之前叫"""
    for s, (hip, knee) in (('L', left), ('R', right)): b.R['upperleg01.' + s] = rot('x', math.radians(hip)); b.R['lowerleg01.' + s] = rot('x', math.radians(knee)); b.R['foot.' + s] = rot('x', math.radians(-hip - knee))
    P = b.posed(); low = [P[b.W[:, [k for k, n in enumerate(b.bones) if n.startswith(('foot', 'toe')) and n.endswith(s)]].sum(1) > .5, 1].min() for s in 'LR']; dy = min(low); print('腳底離地', np.round(np.array(low) - dy, 3)); b.V[:, 1] -= dy
    for d in (b.head, b.tail):
        for k in d: d[k] = d[k] - [0, dy, 0]

def legs(p, st, col=srgb(0x46526a), shoe=srgb(0x4a3526)):
    """牛仔布工作褲與高筒皮鞋。站在船上的人要做全身（主人 2026-12-30：「怎麼只有半身全身做好了 不是坐在坦克內」）"""
    V0, V1, F = p.piece(lambda c: .085 < c[1] < 1.06 and abs(c[0]) < .32, 1); hem = step(.30, .12, V0[:, 1]); P = cloth.smooth(V1, F, 5, .5); P = P + cloth.normals(P, F) * (.020 + .010 * step(.85, .55, V0[:, 1]) + .014 * hem)[:, None]; P = folds(P, F, .012, 9., 13., (1, 1.8, 1))
    C = np.tile(col, (len(P), 1)); C = mix(C, col * 1.25, .6 * step(.5, .8, fbm(P, 7.))); C = mix(C, col * .6, .5 * step(.55, .8, fbm(P + 5, 8.))); C = mix(C, col * .55, .8 * step(.012, .006, np.abs(V0[:, 1] - .125))); st.add((P, F), COAT, crease(P, F, C), .07, 40)
    b = p.b
    for s in 'LR':                                                                                # 高筒皮鞋：鞋面、圓鞋頭、鞋底、鞋跟、鞋筒、鞋帶
        w = b.W[:, [k for k, n in enumerate(b.bones) if n.startswith(('foot', 'toe')) and n.endswith(s)]].sum(1); Q = p.P[[i for i in b.group['body'] if w[i] > .6]]; a = b.at('foot.' + s); tip = Q[(Q - a)[:, 2].argmax()]; d = unit((tip - a) * [1, 0, 1]); x = np.cross([0, 1., 0], d); t = (Q - a) @ d; m = a * [1, 0, 1] + d * (t.min() + t.max()) / 2 + x * ((Q - a) @ x).mean(); L = t.max() - t.min() + .028; R = np.stack([x, [0, 1., 0], d], 1)
        wide = lambda z: .82 + .24 * step(-.6, .35, z) - .10 * step(.5, 1., z)
        st.add(lump(m + [0, .046, 0], (.098, .092, L), R, 2.8, 30, lambda x_, y_, z: (x_ * wide(z), y_ * (1 - .52 * step(-.25, .75, z)) - .42 * step(-.25, .75, z), z)), STRAP, shoe, .14, 50)
        st.add(lump(m + [0, .010, 0], (.106, .020, L + .010), R, 3.4, 30, lambda x_, y_, z: (x_ * wide(z), y_, z)), KIT, srgb(0x1f1b17), .05, 50); st.add(lump(m + [0, .016, 0] - d * L * .36, (.080, .032, L * .27), R, 4, 14), KIT, srgb(0x1f1b17), .05, 50)
        st.add(tube([a * [1, 0, 1] + [0, .060, 0] + d * .004, a * [1, 0, 1] + [0, .11, 0], a * [1, 0, 1] + [0, .175, 0] - d * .004], lambda q: .052 - .004 * q, 16), STRAP, shoe * .95, .14, 50)
        for k in range(4): c = m + d * (L * (.10 - .07 * k)) + [0, .064 + .013 * k, 0]; st.add(tube([c - x * .020, c + [0, .005, 0], c + x * .020], .0035, 5), STRAP, srgb(0x2b241c))

def kapok(p, st, V0, P, F, col):
    """背心式木棉救生衣：前胸左右、背後各一塊厚墊，脖子後面一個頸枕，前面三對布帶打結，腰上再繞一條帆布帶"""
    J = Skin((P, [f for f in F if np.abs(V0[f, 0]).max() < .20])); keep = [f for f in F if abs(V0[f, 0]).max() < .150 + .02 * step(1.40, 1.30, V0[f, 1].mean()) and 1.00 < V0[f, 1].mean() < 1.462]; used = sorted({i for f in keep for i in f}); at = {i: k for k, i in enumerate(used)}; Q0, Q, G = V0[used].copy(), P[used], [[at[i] for i in f] for f in keep]
    for L in cloth.border(G):
        for _ in range(40): Q0[L] = Q0[L] * .4 + _mean(Q0[L], True) * .6; Q[L] = Q[L] * .4 + _mean(Q[L], True) * .6
    Q = cloth.smooth(Q, G, 14, .5); N = cloth.normals(Q, G); x, y, z = Q0.T; ax = np.abs(x); fr = step(-.02, .05, z); up = step(1.015, 1.055, y) * step(1.46, 1.40, y)
    pad = fr * step(.003, .024, ax) * step(.176, .135, ax) * up * .052 + (1 - fr) * step(.170, .120, ax) * step(1.06, 1.11, y) * step(1.46, 1.40, y) * .036
    stitch = np.maximum.reduce([step(.008, .002, np.abs(y - h)) for h in (1.125, 1.225, 1.325)]) * np.maximum(fr * step(.01, .03, ax), 1 - fr); T = .008 + pad * (1 - .34 * stitch) + .010 * (fbm(Q0 * [1, 1.6, 1], 24.) - .5) * (pad > .01)
    Z = np.array([J.out(q, .005) for q in Q]) + N * T[:, None]; Z = cloth.smooth(Z, G, 2, .5); Z = np.array([J.out(q, .006) for q in Z]); C = np.tile(col, (len(Z), 1)); C = mix(C, col * 1.24, .6 * step(.45, .8, fbm(Z, 8.))); C = mix(C, col * .66, .5 * step(.5, .8, fbm(Z + 3, 12.)))
    C = mix(C, col * .42, .85 * step(.009, .003, ax) * fr); C = mix(C, col * .55, .7 * stitch); st.add((Z, G), SECOND, crease(Z, G, C, 12), .08, 45); lo = Z - N * .010
    for L in cloth.border(G): L = L + L[:1]; st.add(slab(np.stack([Z[L], lo[L]], 1), np.stack([Z[L] - N[L] * .002, lo[L]], 1)), SECOND, col * .55); st.add(tube(Z[L][::3], .0038, 6), SECOND, col * .62, .1, 60)
    ring, _ = p.neckwear(st); a = np.radians([62, 80, 100, 125, 150, 180, 210, 235, 260, 280, 298]); pts = [ring(.116, .004, .010 - .046 * max(0, math.cos(t)) + .030 * max(0, -math.cos(t)), t) for t in a]      # 頸枕
    puff = lambda q: .036 * min(1, 3. * min(q, 1 - q) + .5) * (1 - .10 * max(0, math.cos(q * math.tau * 4)) ** 8); nk = tube([J.out(q, .018) for q in pts], puff, 16, .007); st.add(nk, SECOND, crease(nk[0], nk[1], np.tile(col * 1.08, (len(nk[0]), 1)), 8), .14, 40)
    S = Skin((Z, G), (P, F), nk); front = S.front; tape = srgb(0xb5ae95)
    for yy in (1.375, 1.275, 1.175):                                                              # 布帶：橫過兩片，中間打結、垂下兩截
        q = front(0, yy) + [0, 0, .014]; st.add(strap(S, [front(sd * w, yy) for sd, w in ((-1, .085), (-1, .045), (1, .0), (1, .045), (1, .085))], .016, .004, .003, taut=20), STRAP, tape, .12, 80); st.add(lump(q, (.026, .022, .016), None, 3, 14), STRAP, tape * 1.05, .1, 80)
        for sd in (-1, 1): st.add(tube([q, q + [sd * .012, -.022, .006], q + [sd * .020, -.050, .002]], .0055, 6), STRAP, tape * .9)
    y = 1.075; loop = [S.ray((math.sin(t) * .5, y, math.cos(t) * .5 + .02), (-math.sin(t), 0, -math.cos(t)), 1) for t in np.arange(24) / 24 * math.tau]; st.add(strap(S, [h[0] for h in loop if h], .034, .005, .003, closed=True, taut=30), STRAP, WEB, .12, 60); q = front(.03, y); st.add(lump(q + [0, 0, .010], (.046, .044, .010), None, 6), KIT, STEEL, .2, 60)
    return S

def helmet(p, st, col, band=None):
    """M1 鋼盔：前面一點帽簷、兩側往下包、後面再低一些，下緣一圈鋼捲邊；帆布帽帶扣在下巴。band＝下緣漆一圈的顏色"""
    H = p.head; f = lambda a: abs((a + 180) % 360 - 180); edge = lambda a: 80 + 15 * step(18, 100, f(a)) + 10 * step(100, 178, f(a))
    def form(a, q, r):
        d = H.dirv(a, q); k = 2.25; s = (abs(d[0] / .119) ** k + abs(d[1] / .136) ** k + abs(d[2] / (.146 if d[2] > 0 else .150)) ** k) ** (-1 / k); e = edge(a); return s + .009 * step(e - 9, e, q) * (1 + .5 * step(60, 20, f(a)))
    V, F = H.shell(edge, .02, .005, 96, 36, 2, ears=False, fn=form); A, Q = H.AP.T; D = H.dirv(A, Q); C = np.tile(col, (len(V), 1)); C = mix(C, col * 1.22, .5 * step(.55, .8, fbm(D, 8.))); C = mix(C, col * .62, .45 * step(.52, .8, fbm(D + 4, 5.)))
    if band is not None: C = mix(C, band * (1 - .25 * step(.5, .8, fbm(D + 9, 7.)))[:, None], step(.047, .043, ((V - H.c) @ H.R)[:, 1]))
    C = mix(C, srgb(0x6a4a34), .6 * step(.70, .84, fbm(D + 11, 10.))); st.add((V, F), HAT, C, .06, 60); S = Skin((V, F)); st.add(strap(S, [H.on(S, a, edge(a) - 1.2)[0] for a in range(0, 360, 8)], .007, .005, .001, closed=True, taut=1), HAT, col * .62, .1, 80)
    SF = Skin((p.P, p.bf))
    for sd in (-1, 1):
        t = H.place([sd * .110, -.012, .004]); st.add(lump(t, (.010, .024, .030), H.R, 5, 10), KIT, STEEL * .7); cy = p.chin0[1]
        st.add(strap(SF, [H.place([sd * .100, -.022, .004]), p.on_head([sd * .078, -.055, -.055]), p.on_head([sd * .058, cy + .018, -.040]), p.on_head([sd * .030, cy - .010, -.022]), p.on_head([0, cy - .014, -.012])], .018, .003, .003, taut=8), STRAP, WEB * .95, .15, 60)
    b = p.on_head([.050, p.chin0[1] + .012, -.030]); q, n, _ = SF.near(b); st.add(lump(q + n * .008, (.024, .026, .007), basis((0, 1, .2), n), 6, 12), KIT, srgb(0xb08a3e))
