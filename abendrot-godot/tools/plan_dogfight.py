"""搶灘過場的空戰：算「護航機散開迎上去、噴火拉開 → 對頭交火 → 繞進各自的圈」那幾秒，每架飛機怎麼飛（scripts/battle/landing_flight.gd 的 SCATTER、SCATTER_FOE 與四個圈從哪裡開始）。
用法：python3 tools/plan_dogfight.py [起點幾組，預設 8] [亂數種子]　　需要 torch。編隊、圈、ROUTE、CLIMB、FLEE 都從 landing_flight.gd 讀，算完直接寫回去
做法：每架每半秒一個控制點，用 B 樣條連起來；一起調到全部飛機兩兩離 27 公尺以上、每秒 46～88 公尺、7 G 以內、滾轉每秒 140 度以內、不低於 46 公尺；護航機在交火前先往兩側和上方展開（SPREAD）（超過就扣分，不是硬性規定；同編隊的間隔本來就近）。
編隊、圈、帶頭那架禿鷲的航線都不動，只動中間那幾個點和圈的起點。"""
import ast, itertools, math, pathlib, re, sys, torch
FILE = pathlib.Path(__file__).resolve().parent.parent / 'scripts/battle/landing_flight.gd'
text = FILE.read_text(encoding='utf8'); D = torch.float64; torch.manual_seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
vec = lambda *a: torch.tensor(a, dtype=D)

def const(name):
    """讀 .gd 裡的常數：Vector3 換成 tensor，其他照 Python 的寫法"""
    body = re.search(r'^const %s := (.+?)(?:\s+# .*)?$(?=\n(?:const|##|var|\n))' % name, text, re.M | re.S).group(1)
    tree = ast.parse(re.sub(r'\s+#.*', '', body), mode='eval').body
    def value(n):
        if isinstance(n, ast.List): return [value(x) for x in n.elts]
        if isinstance(n, ast.Call): return vec(*(float(ast.literal_eval(x)) for x in n.args))
        return ast.literal_eval(n)
    return value(tree)

INBOUND, BOMBERS, ESCORT, PATROL, CLIMB, ROUTE, FLEE, ORBIT, RINGS = (const(n) for n in ('INBOUND', 'BOMBERS', 'ESCORT', 'PATROL', 'CLIMB', 'ROUTE', 'FLEE', 'ORBIT', 'RINGS'))
LAG, HIGHER, REJOIN, STEP, BREAK, OWN_RING, FOE_RING, LOST = (const(n) for n in ('LAG', 'HIGHER', 'REJOIN', 'STEP', 'BREAK', 'PATROL_RING', 'ESCORT_RING', 'LOST'))
JOIN = 3.5                                     # 第幾秒進到圈裡
SPREAD = {'own': [None, (32, 4, 6), (-32, 4, 6), (62, 0, 12), (-62, 0, 12)], 'foe': [(-72, 14, -34), (72, 14, -34), (-44, 40, -10), (44, 40, -10), (0, 34, -46)]}      # 第 MEET 秒要展開成什麼樣：格式同 PATROL、ESCORT（往後是正的）
MEET = -1.4
begins = {'own': BREAK[0], 'foe': BREAK[1]}; many = lambda who: round((JOIN - begins[who[0]]) / STEP) - 1; N = max(round((JOIN - b) / STEP) - 1 for b in BREAK)
WHO = [('own', i, *r) for i, r in enumerate(OWN_RING)] + [('foe', i, *r) for i, r in enumerate(FOE_RING)]

def along(t, path):
    n = len(path); slope = lambda k: (path[min(k + 1, n - 1)][1] - path[max(k - 1, 0)][1]) / (path[min(k + 1, n - 1)][0] - path[max(k - 1, 0)][0])
    for end in (0, n - 1):
        if (t - path[end][0]) * (1 if end else -1) >= 0: return path[end][1] + slope(end) * (t - path[end][0])
    i = max(k for k in range(n - 1) if path[k][0] <= t); span = path[i + 1][0] - path[i][0]; u = (t - path[i][0]) / span
    return path[i][1] * (2 * u**3 - 3 * u * u + 1) + slope(i) * span * (u**3 - 2 * u * u + u) + path[i + 1][1] * (3 * u * u - 2 * u**3) + slope(i + 1) * span * (u**3 - u * u)

def slot(center, way, place):
    a = way * vec(1, 0, 1); a = a / a.norm(); return center + torch.stack([a[2], a[1] * 0, -a[0]]) * place[0] + vec(0, 1, 0) * place[1] - a * place[2]

inbound = lambda t, place: slot(INBOUND[0] + INBOUND[1] * (t - INBOUND[2]), INBOUND[1], place)
tail = lambda t: along(t - LAG, ROUTE) + HIGHER
early = lambda who, t: slot(along(t, CLIMB), CLIMB[-1][1] - CLIMB[-5][1], PATROL[who[1]]) if who[0] == 'own' else inbound(t, ESCORT[who[1]])

def ring(t, k, start):
    q = RINGS[k]; a = torch.as_tensor(t, dtype=D) * q[3] + start[k]; c, s = torch.cos(a), torch.sin(a * q[5])
    return q[0] + q[1] * c[..., None] + q[2] * s[..., None]

late = lambda who, t, start: tail(t) if who[2] < 0 else ring(t - who[3], who[2], start)

def fly(turns, start, times):
    """每架在每一刻的位置"""
    first = -5.0; count = int((float(times[-1]) - first) / STEP) + 4; out = {}
    for j, who in enumerate(WHO):
        knots = []
        for i in range(count):
            t = first + i * STEP; m = round((t - begins[who[0]]) / STEP) - 1
            knots.append(early(who, t) if m < 0 else turns[j, m] if m < many(who) else late(who, t, start))
        knots = torch.stack(knots); x = (times - first) / STEP; i = torch.floor(x).long(); u = (x - i)[:, None]
        out[who[:2]] = (knots[i - 1] * (1 - u)**3 + knots[i] * (3 * u**3 - 6 * u * u + 4) + knots[i + 1] * (-3 * u**3 + 3 * u * u + 3 * u + 1) + knots[i + 2] * u**3) / 6
    return out

def falling(t):
    s = max(0., t - LOST); p, w, d = inbound(LOST if s else t, BOMBERS[1]), INBOUND[1], const('FALLING'); a = w / w.norm(); side = torch.stack([a[2], a[1] * 0, -a[0]]); grip = s * s / (s + 1)
    return p + w * (1 - math.exp(-d[0] * s)) / d[0] + side * d[1] * grip - vec(0, 1, 0) * d[2] * s * grip
A = torch.arange(-3.6, 5.2, .1, dtype=D); B = torch.arange(5.0, 44, .12, dtype=D); AWAY = vec(0, -900, 0)
others = {'禿鷲一': torch.stack([along(float(t), ROUTE) for t in A]), '禿鷲二': torch.stack([falling(float(t)) for t in A]), '禿鷲三': torch.stack([along(float(t), FLEE) for t in A])}
def orbit(t): a = t * ORBIT[3] + ORBIT[4]; return ORBIT[0] + ORBIT[1] * math.cos(a) + ORBIT[2] * math.sin(a * ORBIT[5])
after = {'禿鷲一': torch.stack([along(float(t), ROUTE) if t < 5.7 else AWAY for t in B]), ('own', 0): torch.stack([tail(float(t)) if t < REJOIN else orbit(float(t)) for t in B])}

def pairs(where, limit, weight, times, seen):
    bad = 0
    for a, b in itertools.combinations(where, 2):
        d = (where[a] - where[b]).norm(dim=1); bad = bad + (torch.relu(limit - d)**2).mean() * weight
        if seen is not None: seen.append((round(float(d.min().detach()), 1), a, b, round(float(times[d.argmin()]), 1)))
    return bad

def cost(turns, start, seen=None, how=None):
    where = fly(turns, start, A); dt = .1; bad = 0
    for who, p in where.items():
        v = (p[2:] - p[:-2]) / (2 * dt); a = (p[2:] - 2 * p[1:-1] + p[:-2]) / dt**2; s = v.norm(dim=1); g = (a + vec(0, 9.8, 0)).norm(dim=1) / 9.8
        bad = bad + ((torch.relu(46 - s)**2).mean() + (torch.relu(s - 88)**2).mean()) * .6 + (torch.relu(g - 6.5)**2).mean() * 8 + ((torch.relu(46 - p[:, 1])**2).mean() + (torch.relu(p[:, 1] - 150)**2).mean()) * .3 + (((a[1:] - a[:-1]) / dt)**2).sum(1).mean() * 2e-5
        way = v / s[:, None]; lift = a + vec(0, 9.8, 0); lift = lift - way * (lift * way).sum(1, keepdim=True); size = lift.norm(dim=1); up = lift / (size[:, None] + 1e-6)
        turn = (up[1:] - up[:-1] - way[1:] * ((up[1:] - up[:-1]) * way[1:]).sum(1, keepdim=True)).norm(dim=1) / dt      # 機背繞著機頭轉多快
        bad = bad + (torch.relu(turn - 1.9)**2).mean() * 14 + (torch.relu(6 - size)**2).mean() * 2
        want = SPREAD[who[0]][who[1]]
        if want is not None:
            k = round((MEET - float(A[0])) / .1); lead = early(('own', 0), MEET) if who[0] == 'own' else inbound(MEET, vec(0, 0, 0)); course = CLIMB[-1][1] - CLIMB[-5][1] if who[0] == 'own' else INBOUND[1]
            bad = bad + ((torch.relu((p[k] - slot(lead, course, want)).norm() - 6))**2) * .02
        if how is not None: how.append('%s %d：每秒 %.0f～%.0f 公尺，最大 %.1f G、滾轉每秒 %.0f 度' % (*who, s.min(), s.max(), g.max(), math.degrees(((lambda w, l: (lambda u: (u[1:] - u[:-1]).norm(dim=1).max() / dt)(l / l.norm(dim=1, keepdim=True)))(v / s[:, None], (a + vec(0, 9.8, 0)) - (v / s[:, None]) * ((a + vec(0, 9.8, 0)) * v / s[:, None]).sum(1, keepdim=True))))))
    then = {**after, **{who[:2]: ring(B - who[3], who[2], start) for who in WHO if who[2] >= 0}}
    return bad + pairs({**where, **others}, torch.where(A < begins['own'], 17., 27.), 1.5, A, seen)      # 還在編隊裡的時候本來就靠得近 + pairs(then, 26, 30, B, seen)

best = None
for go in range(int(sys.argv[1]) if len(sys.argv) > 1 else 8):
    start = torch.rand(len(RINGS), dtype=D) * math.tau; turns = torch.zeros(len(WHO), N, 3, dtype=D)
    for j, who in enumerate(WHO):
        n = many(who); a, b = early(who, begins[who[0]]), late(who, JOIN, start)
        for m in range(n): turns[j, m] = a + (b - a) * (m + 1) / (n + 1) + torch.randn(3, dtype=D) * 18
    turns.requires_grad_(); start.requires_grad_(); opt = torch.optim.Adam([{'params': [turns], 'lr': 2.5}, {'params': [start], 'lr': .03}])
    for it in range(1600):
        opt.zero_grad(); c = cost(turns, start); c.backward(); opt.step()
        if it in (900, 1300):
            for g in opt.param_groups: g['lr'] *= .3
    c = float(c.detach()); print('第 %d 組：扣 %.1f 分' % (go + 1, c), flush=True)
    if best is None or c < best[0]: best = (c, turns.detach().round(), start.detach() % math.tau)
seen, how = [], []; cost(best[1], best[2], seen, how); print('\n'.join(how)); print('最近的幾對：', sorted(seen, key=lambda s: s[0])[:8])
rows = ['\t[' + ', '.join('%d, %d, %d' % tuple(p) for p in r.tolist()[:many(who)]) + '],' for who, r in zip(WHO, best[1])]
for name, part in (('SCATTER', rows[:len(OWN_RING)]), ('SCATTER_FOE', rows[len(OWN_RING):])):
    text = re.sub(r'(?<=const %s := \[\n).*?(?=\n\]\n)' % name, lambda m: '\n'.join(part), text, flags=re.S)
rings = re.search(r'const RINGS := \[\n.*?\n\]\n', text, re.S).group(0); k = iter(best[2].tolist())
text = text.replace(rings, re.sub(r'[\d.]+(?=, \d\],)', lambda m: '%.2f' % next(k), rings)); FILE.write_text(text, encoding='utf8')
