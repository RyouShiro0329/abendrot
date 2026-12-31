"""搶灘過場的空戰：算「第五架噴火脫離纏鬥、被岬角的防空砲打下來」怎麼飛（scripts/battle/landing_flight.gd 的 DODGE）。三個登陸點鏡頭朝的方向不同，各算一條。
先用 tools/plan_loss.gd 存下鏡頭、飛機、船的位置，再 python3 tools/plan_loss.py 那個檔 登陸點編號 [試幾組，預設 3] [亂數種子]　　需要 torch。印出來的一串數字貼進 DODGE
每半秒一個控制點，用 B 樣條連起來。條件：從鏡頭轉到岬角起一直在畫面裡、每秒 52～84 公尺、6 G 以內、滾轉每秒 115 度以內、離別的飛機 28 公尺以上、中彈前不低於 34 公尺、
掉在離岸線 26 公尺以上的海裡、離船 44 公尺以上。東段的鏡頭正對著沙灘，海只剩前面一條，所以讓它朝鏡頭這邊掉；另外兩段橫著飛過去。"""
import ast, json, math, pathlib, re, sys, torch
D = torch.float64; data = json.load(open(sys.argv[1])); zone = int(sys.argv[2]); tries = int(sys.argv[3]) if len(sys.argv) > 3 else 3; torch.manual_seed(int(sys.argv[4]) if len(sys.argv) > 4 else 1)
text = (pathlib.Path(__file__).resolve().parent.parent / 'scripts/battle/landing_flight.gd').read_text(encoding='utf8')
num = lambda name: float(re.search(r'const %s := ([\d.]+)' % name, text)[1])
STEP, HIT, PLUNGE, K0 = num('STEP'), num('HIT'), num('PLUNGE'), int(re.search(r'const DODGE := \[(\d+)', text)[1]); END = HIT + PLUNGE; N = math.floor(HIT / STEP) + 3 - K0
vec = lambda *a: torch.tensor(a, dtype=D); UP = vec(0, 1, 0); HALF = 180 / math.tan(math.radians(13))      # 看岬角的鏡頭視角 26 度，畫面 800×360
q = re.findall(r'\[Vector3\((.+?)\), Vector3\((.+?)\), Vector3\((.+?)\), ([\d.]+), ([\d.]+), 1\]', text)[1]; C, X, Y = (vec(*map(float, p.split(','))) for p in q[:3]); W, P = float(q[3]), float(q[4])      # 第二個圈
home = vec(*data['home']); frames = data['frames']; clock = vec(*(f['c'] for f in frames)); dt = .1; T = torch.arange(K0 * STEP - .6, END + .001, dt, dtype=D)

def ring(t): a = t * W + P; return C + X * torch.cos(a)[..., None] + Y * torch.sin(a)[..., None]
def track(get):
    a = torch.tensor([get(f) for f in frames], dtype=D); j = torch.searchsorted(clock, T).clamp(1, len(frames) - 1); u = ((T - clock[j - 1]) / (clock[j] - clock[j - 1])).clamp(0, 1)[:, None]
    return a[j - 1] * (1 - u) + a[j] * u
others = [track(lambda f, i=i: f['sp'][i]) for i in range(4)] + [track(lambda f, i=i: f['ra'][i]) for i in range(5)]
eye, ahead = track(lambda f: f['eye']), track(lambda f: f['f']); ahead = ahead / ahead.norm(dim=1, keepdim=True); right = torch.linalg.cross(ahead, UP.expand_as(ahead)); right = right / right.norm(dim=1, keepdim=True); up = torch.linalg.cross(right, ahead)
boats = torch.tensor(min(frames, key=lambda f: abs(f['c'] - END))['boats'], dtype=D) * vec(1, 0, 1)

def spline(knots, t):
    x = t / STEP; i = torch.floor(x).long(); u = (x - i)[:, None]
    k = lambda j: torch.where(((j >= K0) & (j < K0 + N))[:, None], knots[(j - K0).clamp(0, N - 1)], torch.where((j >= K0 + N)[:, None], knots[N - 1], ring(j * STEP)))
    return (k(i - 1) * (1 - u)**3 + k(i) * (3 * u**3 - 6 * u * u + 4) + k(i + 1) * (-3 * u**3 + 3 * u * u + 3 * u + 1) + k(i + 2) * u**3) / 6

def path(knots):
    a, b, c = spline(knots, vec(HIT - .02, HIT, HIT + .02)); way = (c - a) / .04; s = (T - HIT).clamp(min=0)[:, None]; glide = lambda s: (1 - (torch.exp(-.06 * s) if torch.is_tensor(s) else math.exp(-.06 * s))) / .06; drop = lambda s: s**3 / (s + 1)
    sink = (b[1] + way[1] * glide(PLUNGE)) / drop(PLUNGE)
    return spline(knots, T.clamp(max=HIT)) + way * glide(s) - UP * sink * drop(s), sink, way

def cost(knots, say=False):
    p, sink, way = path(knots); v = (p[2:] - p[:-2]) / (2 * dt); a = (p[2:] - 2 * p[1:-1] + p[:-2]) / dt**2; s = v.norm(dim=1); g = (a + UP * 9.8).norm(dim=1) / 9.8; world = p + home; fly = T <= HIT + 1e-6; mid = fly[1:-1]
    nose = v / s[:, None]; lift = a + UP * 9.8; lift = lift - nose * (lift * nose).sum(1, keepdim=True); size = lift.norm(dim=1); back = lift / (size[:, None] + 1e-6)
    turn = (back[1:] - back[:-1] - nose[1:] * ((back[1:] - back[:-1]) * nose[1:]).sum(1, keepdim=True)).norm(dim=1) / dt; near = torch.stack([(world - o).norm(dim=1) for o in others])
    d = world - eye; z = (d * ahead).sum(1); x = 400 + (d * right).sum(1) / z * HALF; y = 180 - (d * up).sum(1) / z * HALF; see = T > (8.4 if zone == 0 else 7.9); e = world[-1]; shore = -880. if e[0] < -255 else -856.; far = int(fly.sum()) - 1; over = torch.relu
    bad = (over(52 - s)**2).mean() * 6 + (over(s - 84)**2).mean() * 2 + (over(g - 6)**2)[mid].mean() * 60 + (over(turn - 2)**2)[fly[2:-1]].mean() * 14 + (over(6 - size)**2)[mid].mean() * 2 + (over(28 - near)**2).mean(1).sum() * 2
    bad = bad + (over(95 - x)**2 + over(x - 705)**2)[see].mean() * .02 + (over(34 - y)**2)[see].mean() * .06 + (over(95 - z)**2).mean() + (over(34 - p[:, 1])**2)[fly].mean() * 2 + over(p[far, 1] - 44)**2 * .5 + (way[1] + 5)**2 * .4 + over(sink - 14)**2
    bad = bad + over(e[2] - shore + 26)**2 * .2 + (over(44 - (boats - e * vec(1, 0, 1)).norm(dim=1))**2).sum() * .3 + over((360 if zone == 0 else 430) - x[-1])**2 * .004 + over(x[-1] - 590)**2 * .004 + over(z[far] - 220)**2 * .01 + over(z[-1] - 215)**2 * .02 + over(95 - z[-1])**2 * .02
    if zone: bad = bad + (over(.75 - ((v * right[1:-1]).sum(1) / s).abs())**2)[T[1:-1] > 8.3].mean() * 60
    if say: print('離別架最近 %.0f 公尺、每秒 %.0f～%.0f 公尺、最大 %.1f G、中彈時高 %.0f 公尺、掉在 (%.0f, %.0f)、離船 %.0f 公尺；畫面上 ' % (near.min(), s.min(), s.max(), g[mid].max(), p[far, 1], e[0], e[2], (boats - e * vec(1, 0, 1)).norm(dim=1).min()) + ' '.join('%.1f秒(%.0f,%.0f)' % (T[i], x[i], y[i]) for i in range(int((8 - float(T[0])) / dt), len(T), 4)))
    return bad

best = None
for go in range(tries):
    r = torch.rand(4).tolist(); x0, x1, z0, z1 = (560 + 140 * r[0], 330 + 120 * r[1], 150 + 50 * r[2], 100 + 20 * r[3]) if zone == 0 else (130 + 80 * r[0], 520 + 80 * r[1], 150 + 40 * r[2], 160 + 50 * r[3]); knots = []
    for i in range(N):
        t = (K0 + i) * STEP; w = (t - 7.5) / (END - 7.5); j = int((T - max(t, 8.4)).abs().argmin()); far = z0 + (z1 - z0) * w; to = eye[j] + (ahead[j] + right[j] * ((x0 + (x1 - x0) * w - 400) / HALF)) * far - home; to[1] = 38; m = min(1, max(0, (t - K0 * STEP - .1) / 1.7)); knots.append(ring(vec(t))[0] * (1 - m) + to * m)
    knots = (torch.stack(knots) + torch.randn(N, 3, dtype=D) * 8).requires_grad_(); opt = torch.optim.Adam([knots], lr=2.)
    for it in range(1500):
        opt.zero_grad(); c = cost(knots); c.backward(); opt.step()
        if it in (1000, 1300): opt.param_groups[0]['lr'] *= .3
    done = knots.detach().round(); c = float(cost(done)); print('第 %d 組：扣 %.1f 分' % (go + 1, c), flush=True)
    if best is None or c < best[0]: best = (c, done)
cost(best[1], True); print('[' + ', '.join('%d, %d, %d' % tuple(p) for p in best[1].tolist()) + '],')
