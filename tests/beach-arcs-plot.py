import json, math, sys
from PIL import Image, ImageDraw, ImageFont
d = json.load(open(sys.argv[1]))
out = sys.argv[2]
title = sys.argv[3] if len(sys.argv) > 3 else ''
S = 3.0
X0, X1, Z0, Z1 = -265, 265, -670, -395
W, H = int((X1 - X0) * S), int((Z1 - Z0) * S) + 60
img = Image.new('RGBA', (W, H), (34, 30, 26, 255))
ov = Image.new('RGBA', (W, H), (0, 0, 0, 0))
dr = ImageDraw.Draw(img); do = ImageDraw.Draw(ov)
F = ImageFont.truetype('/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc', 22)
Fs = ImageFont.truetype('/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc', 16)
def P(X, z): return ((X - X0) * S, (Z1 - z) * S + 60)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
shoreX = lambda X: -665 + 7 * math.sin(X * .021 + .4) + 75 * sm(215, 330, abs(X))
cliffF = lambda X: -440 + 5 * math.sin(X * .031 + .7) + 3 * math.sin(X * .083)
xs = list(range(X0, X1 + 1, 2))
# sea / tidal flat / shingle / flat / cliff
poly = lambda f, g: [P(x, f(x)) for x in xs] + [P(x, g(x)) for x in reversed(xs)]
dr.polygon(poly(lambda x: Z0, shoreX), fill=(40, 60, 72))
dr.polygon(poly(shoreX, lambda x: shoreX(x) + 137), fill=(120, 108, 80))
dr.polygon(poly(lambda x: shoreX(x) + 137, lambda x: shoreX(x) + 151), fill=(92, 88, 82))
dr.polygon(poly(lambda x: shoreX(x) + 151, cliffF), fill=(140, 124, 90))
dr.polygon(poly(cliffF, lambda x: Z1), fill=(84, 96, 62))
DR = [(-140, 7, '西谷口'), (10, 14, '中谷口'), (150, 9, '東谷口')]
for X, w0, n in DR:
    dr.polygon([P(X - w0 - 4, cliffF(X) + 2), P(X + w0 + 4, cliffF(X) + 2), P(X + w0 + 20, Z1), P(X - w0 - 20, Z1)], fill=(120, 110, 80))
    zw = cliffF(X) - 12; L = 38 if X < 0 else 22
    if X != 150:
        for sd in (-1, 1):
            dr.line([P(X + sd * 6.5, zw), P(X + sd * (6.5 + L), zw - 1)], fill=(210, 210, 200), width=5)
    else:
        dr.line([P(X - 15, zw - 4), P(X + 15, zw - 4)], fill=(60, 50, 40), width=8)
    dr.line([P(X, -524), P(X, Z1)], fill=(190, 170, 130), width=6)
    dr.text(P(X - 22, Z1 - 4), n, font=F, fill=(240, 230, 200))
# landing routes
for lx, (X, _, _) in zip([-150, -40, 110], DR):
    a, b = P(lx, -655), P(X, -524)
    n = 24
    for k in range(n):
        if k % 2 == 0:
            t0, t1 = k / n, (k + 1) / n
            dr.line([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], fill=(250, 240, 200), width=3)
    dr.rectangle([a[0] - 8, a[1] - 14, a[0] + 8, a[1] + 4], fill=(70, 80, 70), outline=(250, 240, 200))
    dr.text((a[0] + 12, a[1] - 12), '登陸艇', font=Fs, fill=(250, 240, 200))
COL = {'c677': (230, 90, 70), 'h669': (240, 160, 60), 'r667': (240, 220, 90), 'fmg': (150, 200, 240), 'tbmg': (150, 200, 240), 'tbr35': (200, 140, 240), 'tbmo': (180, 180, 180)}
NM = {'c677': '8.8 側射砲廓', 'h669': 'H669 野砲砲廓', 'r667': 'R667 小砲廓', 'tbr35': 'R35 砲塔', 'fmg': '野戰機槍', 'tbmg': '托布魯克機槍'}
for o in d['out']:
    if o['id'] not in ('c677', 'h669', 'r667', 'tbr35'): continue
    c = COL[o['id']]; cx, cz = o['X'], o['z']; yaw = o['yaw']; arc = o['arc']; R = min(o['rng'], 120)
    pts = [P(cx, cz)]
    if arc is None:
        dr_arc = [(-math.pi + i * 2 * math.pi / 40) for i in range(41)]
    else:
        dr_arc = [yaw - arc + i * 2 * arc / 20 for i in range(21)]
    for a in dr_arc: pts.append(P(cx + math.sin(a) * R, cz + math.cos(a) * R))
    do.polygon(pts, fill=c + (70,), outline=c + (200,))
for o in d['out']:
    if o['id'] not in ('c677', 'h669', 'r667', 'tbr35'): continue
    c = COL[o['id']]; cx, cz = o['X'], o['z']; yaw = o['yaw']
    # casemate box, long side perpendicular to facing
    fw, bw = (math.sin(yaw), math.cos(yaw)), (math.cos(yaw), -math.sin(yaw))
    hw, hd = (7, 4) if o['id'] != 'r667' else (5, 3.5)
    if o['id'] == 'tbr35': hw, hd = 2, 2
    corners = [(cx + bw[0] * sx * hw + fw[0] * sz * hd, cz + bw[1] * sx * hw + fw[1] * sz * hd) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    dr.polygon([P(*q) for q in corners], fill=(70, 70, 70), outline=c)
    dr.line([P(cx, cz), P(cx + fw[0] * 16, cz + fw[1] * 16)], fill=c, width=4)
    pct = round(100 * o['ok'] / o['inR']) if o['inR'] else 0
    p = P(cx, cz)
    dr.text((p[0] + 10, p[1] + 8), NM[o['id']], font=Fs, fill=c)
img = Image.alpha_composite(img, ov); dr = ImageDraw.Draw(img)
dr.rectangle([0, 0, W, 56], fill=(22, 19, 15))
dr.text((14, 14), title, font=F, fill=(240, 230, 200))
dr.text((W - 560, 18), '扇形＝射界與射程（上＝內陸、下＝海）', font=Fs, fill=(200, 190, 170))
img.convert('RGB').save(out)
