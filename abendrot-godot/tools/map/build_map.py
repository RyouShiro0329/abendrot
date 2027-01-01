# 地形產生工具：把 plan.py（地圖正本）變成地面高度、地面底圖、細圖、通行資料，放在 data/map/<代號>/，再由 tools/import_map.gd 轉成 Godot 資源。
# 用法：python3 abendrot-godot/tools/map/build_map.py        需要 numpy、scipy、pillow
# 另外輸出一張俯視預覽圖 data/map/<代號>/preview.png（顏色加陰影），改完先看這張。
# 做法：全部在每格 1 公尺的格子上算（含地圖外 20 公尺），線狀地物用「到線的距離」，所以邊緣是連續的。
# 目前做到：海岸與灘頭、崖與谷口、丘陵、河谷與沼澤、森林、田塊、機場整平、道路與鐵路的底圖。
# 工事地基、場景物件（樹籬、樹、房屋、障礙物）的擺放、射界與邏輯檢查也在這支；敵軍配置與任務寫在 plan.py。
import os, sys, json, struct, math, subprocess
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import plan as P
import rails as RL
import gunsite as GS
import coastsite as CS

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'data', 'map', P.KEY)
os.makedirs(OUT, exist_ok=True)
M = P.MARGIN
GX0, GZ0 = P.X0 - M, P.Z0 - M
GW, GH = P.X1 - P.X0 + 2 * M, P.Z1 - P.Z0 + 2 * M          # 整個計算範圍的格數（每格 1 公尺）
X, Z = np.meshgrid(GX0 + np.arange(GW) + .5, GZ0 + np.arange(GH) + .5)
rng = np.random.default_rng(7)

def sm(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def noise(scale, seed):
    """平滑雜訊（-1～1）：白雜訊做高斯模糊。scale 是起伏的大小（公尺）。"""
    n = ndimage.gaussian_filter(np.random.default_rng(seed).standard_normal((GH, GW)), scale / 2.0, mode='reflect')
    return n / (np.abs(n).max() + 1e-9)

def smooth_line(pts, step=4.0):
    """折線 → 圓滑曲線（Catmull-Rom），每 step 公尺一點。"""
    p = np.array([pts[0]] + list(pts) + [pts[-1]], float); out = []
    for i in range(1, len(p) - 2):
        n = max(2, int(np.hypot(*(p[i + 1] - p[i])) / step))
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * ((2 * p[i]) + (-p[i - 1] + p[i + 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (-p[i - 1] + 3 * p[i] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    out.append(p[-2]); return np.array(out)

def dist_to(lines):
    """每一格到這些折線的距離（公尺）。"""
    im = Image.new('L', (GW, GH), 0); d = ImageDraw.Draw(im)
    for ln in lines:
        d.line([(x - GX0 - .5, z - GZ0 - .5) for x, z in ln], fill=255, width=1)
    return ndimage.distance_transform_edt(np.asarray(im) == 0)

def ellipse(cx, cz, rx, rz):
    return np.hypot((X - cx) / rx, (Z - cz) / rz)

# ================= 道路與鐵道（先算好：後面的橋、擺放、檢查都要用） =================
roads = [dict(r, q=smooth_line(r['p'])) for r in P.ROADS]
lines = RL.lay(P.TRACKS, smooth_line)                                              # 鐵路網：{線名: 每公尺一點的曲線}（rails.py）
d_road = np.full((GH, GW), 999.); w_road = np.full((GH, GW), 2.4)
for rd in roads:
    d_ = dist_to([rd['q']]); nearer = d_ < d_road
    w_road = np.where(nearer, rd['w'], w_road); d_road = np.minimum(d_road, d_)
d_rail = dist_to(lines.values())
TT = P.TURNTABLE; tt_ln = lines[TT['on']]; tt_k = RL.near(tt_ln, TT['at']); TX, TZ = tt_ln[tt_k]      # 列車砲的轉車台
d_tt = np.hypot(X - TX, Z - TZ)
GSITE = GS.Site(TX, TZ, *(np.array(tt_ln[tt_k + 6]) - np.array(tt_ln[tt_k - 6])))      # 列車砲陣地的配套設施（gunsite.py）：支線往砲車開進來的那一頭當基準
d_rail = np.where(d_tt < TT['r'] + 1.5, np.minimum(d_rail, np.maximum(0, d_tt - TT['r'])), d_rail)      # 轉車台整塊都算鐵道：上面不能放東西
on_road = d_road < w_road + 2.8
on_way = on_road | (d_rail < 3.4)                                  # 路面與路基（含路肩）。多留一點：距離是從格子算的，斜向的路會有將近一公尺的誤差，留太少橋邊的護欄會掉到橋面外
def cell(a, x, z): return a[int(np.clip(z - GZ0, 0, GH - 1)), int(np.clip(x - GX0, 0, GW - 1))]
def way_hit(x, z, r):
    """這個位置（半徑 r）有沒有壓到道路或鐵道。回傳壓到的是哪一種，沒壓到回傳空字串。"""
    if float(cell(d_road, x, z)) < float(cell(w_road, x, z)) + r + .6: return '道路'
    if float(cell(d_rail, x, z)) < 2.6 + r: return '鐵道'
    return ''

# ================= 海岸 =================
b0, b1 = P.BAY
XB = X + 16 * np.sin(Z * .021 + 1.3) + 22 * noise(55, 21)                           # 海灣兩端的邊界不要是直線：隨南北位置左右擺動
bay_k = sm(b0 - 8, b0 + 8, XB) * (1 - sm(b1 - 14, b1 + 14, XB))                     # 1＝在海灣裡（有沙灘），0＝兩邊的岬與河口
cx = (b0 + b1) / 2
CZ = P.COAST
zw = np.where(X < b0, CZ - 40 + 5 * np.sin(X * .03) - 14 * sm(-420, -640, X), np.where(X > b1, CZ - 28 + 4 * np.sin(X * .04), CZ - 22 * ((X - cx) / ((b1 - b0) / 2)) ** 2))
zw = ndimage.gaussian_filter1d(zw, 12, axis=1)                                     # 低潮線（海灣中間最往內陸凹）
u = Z - zw                                                                         # 離低潮線多遠（往內陸為正）
tide = 112 + 16 * np.cos(np.pi * (X - cx) / (b1 - b0)) + 6 * np.sin(X * .035)      # 潮間帶寬度
shelf = 52 + 26 * np.cos(np.pi * (X - cx) / (b1 - b0)) + 8 * np.sin(X * .027 + 1)  # 堤後到崖腳的寬度
RUN = 42.0                                                                         # 崖坡的水平寬度
foot = tide + shelf                                                                # 崖腳的 u
# ================= 內陸台地 =================
base = 17 + 2.6 * noise(170, 1) + 1.2 * noise(60, 2) + .35 * noise(18, 3)
for hx, hz, rx, rz, hh, _ in P.HILLS:
    base += hh * np.exp(-ellipse(hx, hz, rx, rz) ** 2 * 1.4)
coast_h = 15 + 13 * sm(130, -270, X)                                               # 崖頂的高度：東高西低
base = base + (coast_h - 17) * sm(260, 40, u - foot)                               # 靠海的台地跟著崖頂高度走
h = base.copy()
# 海灣的斷面：潮間帶 → 堤 → 堤後 → 崖
flat = .15 + 2.75 * np.clip(u / tide, 0, 1)
for k, ph in ((.36, 0.), (.66, 2.1)):                                              # 兩道斜的潮溝
    flat -= .55 * sm(3.2, 1.2, np.abs(u - tide * k - 13 * np.sin(X * .018 + ph)))
back = 3.6 + 1.9 * sm(0, shelf, u - tide) + .5 * noise(25, 4)                      # 堤後的草沙地
bank = np.zeros_like(X)
w_sh = 1 - sm(P.SEAWALL[0] - 6, P.SEAWALL[0] + 6, X); w_du = sm(P.SEAWALL[1] - 6, P.SEAWALL[1] + 6, X); w_wall = 1 - w_sh - w_du
bank += w_sh * 2.4 * np.exp(-((u - tide) / 4.2) ** 2)                              # 東段：卵石堤（高 2.4，機甲爬不過）
bank += w_wall * 2.4 * sm(-.8, .8, u - tide) * (1 - sm(0, 30, u - tide) * .0)      # 中段：海堤（一道直壁，壁頂是平的）
bank += w_du * np.clip(1.6 + 2.2 * noise(9, 5) + 1.2 * noise(4, 6), .2, 4.2) * np.exp(-((u - tide - 12) / 14) ** 2)   # 西段：沙丘
prof = np.where(u < tide, flat, back) + bank
rise = sm(0, RUN, u - foot)
prof = prof * (1 - rise) + base * rise
h = np.where(u < foot + RUN, prof, base)
# 谷口：把崖坡換成一路往內陸爬的緩坡
for dr in P.DRAWS:
    t = np.clip((u - foot + 6) / dr['len'], 0, 1)
    ramp = 5.2 + (base - 5.2) * sm(0, 1, t) ** 1.15
    wgt = np.exp(-((X - dr['x'] - 6 * np.sin(u * .04)) / (dr['w'] * (1 + .5 * t))) ** 2) * sm(-12, 6, u - foot) * (1 - sm(.85, 1.25, (u - foot) / dr['len']))
    h = h * (1 - wgt) + np.minimum(h, ramp) * wgt
# 兩邊的岬：台地直接到海邊，崖壁垂直
cape = base * sm(2, 9, u) + (-1.6) * (1 - sm(2, 9, u))
h = h * bay_k + cape * (1 - bay_k)
# 海底
sea = np.clip(-1.6 * sm(0, -14, u), -1.6, 0)
h = np.where(u < 0, np.where(bay_k > .5, sea, np.minimum(h, sea + 0 * h) * 0 + np.where(u < 2, -1.6, h)), h)
# ================= 河谷 =================
river = smooth_line(P.RIVER)
d_riv = dist_to([river])
wr = 6.5 + 2.6 * noise(40, 8) + 3.5 * sm(CZ + 270, CZ + 30, Z)                             # 河的半寬：有寬有窄，河口變寬
wl = np.clip(10.0 * (Z - (CZ + 50)) / (P.Z1 - CZ - 50), 0, 10)                                         # 水面高度：北高南低
mx, mz, mrx, mrz = P.MARSH
marsh = sm(1.15, .75, ellipse(mx, mz, mrx, mrz) + .18 * noise(30, 9))              # 沼澤（邊緣不規則）
valley = wl + 1.4 * sm(0, 3.5, d_riv - wr) + 15 * sm(4, 150, d_riv - wr) ** 1.6
valley = np.where(d_riv < wr, wl - 1.25, valley)
on_land = (u > -4)
h_dry = h.copy()
h = np.where(on_land, np.minimum(h, valley), h)
h = np.where(on_land, h * (1 - marsh) + np.minimum(h, wl + .15 + .25 * noise(8, 10)) * marsh, h)
# 橋與堤道：道路跨過河和沼澤的地方（鐵路橋的高度照縱坡，另外算），路基不挖掉——橋面比水面高 1.8 公尺（沼澤上的堤道高 0.9），兩頭順著接回岸上
span = on_road & on_land & (d_riv < wr + 9)                                        # 河上的橋身（含兩岸橋台）：橋面是平的
bridge = on_road & on_land & ((d_riv < wr + 9) | (marsh > .15))
deck = wl + np.where(d_riv < wr + 9, 1.8, .9)
k_app = sm(34.0, 9.0, d_riv - wr) * (on_road & on_land)                             # 引道：離河 9～34 公尺之間，從原本的地面慢慢接到橋面高度
h = np.where(on_road & on_land & ~span, h * (1 - k_app) + np.maximum(h, np.minimum(h_dry, deck) * 0 + (wl + 1.8)) * k_app * (h_dry < wl + 1.8) + h * k_app * (h_dry >= wl + 1.8), h)
span_open = span & (d_riv < wr + 1.6)                                               # 橋下：河道不填，橋面是另外的模型（遊戲裡這塊範圍的高度算橋面）
h = np.where(span & ~span_open, wl + 1.8, h)                                         # 兩岸的橋台
h = np.where(bridge & ~span, np.maximum(h, np.minimum(h_dry, deck)), h)
rail_open = (d_rail < 3.4) & on_land & (d_riv < wr + 1.6)                           # 鐵路橋下：河道不填
# 小溪：窄而淺，走得過去但會慢
stream = smooth_line(P.STREAM)
d_str = dist_to([stream])
h = np.where(on_land & (d_riv > wr + 2) & ~on_way, np.minimum(h, h - 1.1 * sm(5.5, 1.2, d_str) - 1.6 * sm(60, 0, d_str) ** 2), h)      # 路基不挖：溪從路下的涵洞過
creek = (d_str < 2.2 + .6 * noise(20, 15)) & on_land & (d_riv > wr) & ~on_way
# 池塘
pond = np.zeros((GH, GW), bool)
for px, pz, prx, prz in P.PONDS:
    e = ellipse(px, pz, prx, prz) + .2 * noise(10, 16)
    h = h - 1.4 * sm(1.5, .7, e); pond |= e < 1
# 第二道防線的反戰車壕：深 2.2 公尺、底寬約 3 公尺，挖出來的土堆在北側（守軍那邊）
ditches = [smooth_line(d) for d in P.DITCH]
d_dit = dist_to(ditches)
h = h - 2.2 * sm(3.6, 1.4, d_dit) + .9 * np.exp(-((d_dit - 5.6) / 1.5) ** 2) * (ndimage.gaussian_filter((Z > 0).astype(float), 1) > -1)
# ================= 整平 =================
ax0, az0, ax1, az1 = P.AIRFIELD['clear']
air_k = sm(-14, 4, -np.maximum(np.maximum(ax0 - X, X - ax1), np.maximum(az0 - Z, Z - az1)))
air_h = float((h * air_k).sum() / air_k.sum())
h = h * (1 - air_k) + air_h * air_k
h = np.clip(h, -1.6, None)

# ================= 工事：算出位置，並把地形做成它的地基 =================
CAT = {u['file']: int(u['id']) for u in json.load(open(os.path.join(OUT, '..', '..', '..', 'assets', 'units', 'catalog.json')))}
def band_z(x, band, off):
    i = int(np.clip(x - GX0, 0, GW - 1)); row = GH // 2
    b = {'bank': tide[row, i], 'foot': foot[row, i], 'top': foot[row, i] + RUN}[band]
    return float(zw[row, i] + b + off)

# 地基的種類：casemate 砲廓、pit 火砲與機槍坑（整平，外圈一道胸牆，前方留射口、背後留出入口）、flush 托布魯克坑（和地面齊平）
# 砲廓（主人 2026-12-21：不能單純圍起來，碉堡背後有門和通道，要留路）：整平地坪 → 兩側與背後堆土堤 → 砲口前方清出射界 →
#   背後挖出一塊和地坪同高的「後院」（門、擋爆牆都在裡面），再從後院挖一條轉一個彎的交通壕穿過土堤接回原本的地面（轉彎是為了擋破片）。
# 數字是實際尺寸（模型在遊戲裡放大 2 倍）：半寬、前緣、後緣、高度
BASE = {'emp_c677': ('casemate', 5.8, 9.6, -10.8, 6.2), 'emp_h669': ('casemate', 6.6, 7.6, -8.4, 5.2), 'emp_r667': ('casemate', 4.8, 4.0, -12.0, 5.0), 'emp_m272': ('casemate', 6.6, 6.8, -9.8, 5.6),
        'emp_fcp': ('flush', 14.5), 'emp_ost': ('casemate', 4.0, 3.2, -6.6, 3.0),
        'emp_tbmg': ('flush', 6.0), 'emp_tbmo': ('flush', 6.0), 'emp_tbr35': ('flush', 6.0),      # 後面的坑道長 5.6 公尺，整塊都要平
        'emp_wach': ('flush', 5.0), 'emp_wachp': ('flush', 5.0), 'emp_mgb': ('flush', 5.0), 'emp_q151': ('pit', 5.6),
        'emp_fmg': ('pit', 7.2), 'emp_gw34': ('pit', 6.4), 'emp_fv38': ('pit', 8.4), 'emp_opel': ('pit', 8.0),
        'emp_pak40': ('pit', 8.0), 'emp_pak43': ('pit', 10.5), 'emp_flak88': ('pit', 11.5), 'emp_sfh': ('pit', 10.0), 'emp_nw41': ('pit', 9.0),
        'emp_battgen': ('flush', 9.0), 'flugzeughalle': ('flush', 26.0), 'treibstofflager': ('flush', 10.0), 'gefechtsstand': ('flush', 18.0), 'radarstation': ('flush', 8.0), 'mob_ms': ('flush', 0.1)}   # flush＝整平成地坪

def stamp(h, x, z, yaw, spec):
    R = 34; i0, j0 = int(x - GX0), int(z - GZ0)
    sl = (slice(max(0, j0 - R), min(GH, j0 + R)), slice(max(0, i0 - R), min(GW, i0 + R)))
    dx, dz_ = X[sl] - x, Z[sl] - z; fx, fz = math.sin(yaw), math.cos(yaw)
    lz = dx * fx + dz_ * fz; lx = dx * fz - dz_ * fx; hh = h[sl]
    h0 = float(h[j0, i0])
    nat = hh.copy()                                                                                      # 動工前的地面
    if spec[0] == 'casemate':
        _, hw, zf, zb, hc = spec
        d = np.hypot(np.maximum(np.abs(lx) - hw, 0), np.maximum(np.maximum(lz - zf, zb - lz), 0))       # 離外牆多遠
        rear = sm(zf - 1.5, zf - 6, lz)                                                                   # 1＝側面與背後，0＝正面
        hh = hh * (1 - sm(2.5, 0, d)) + h0 * sm(2.5, 0, d)                                               # 地坪
        bh = hc * .74 * sm(10, 1, d) * rear * (d > 0)                                                    # 土堤：堆到牆高的七成多，往外緩降
        hh = np.where(bh > .05, np.maximum(hh, h0 + bh), hh)                                              # 只在有土堤的地方墊高（不能把周圍比地坪低的地面全部墊平：那會在砲口前面墊出一個平台，把射界擋住）
        fan = (lz > zf - 1) & (np.abs(lx) < hw + (lz - zf) * .75)                                         # 砲口前方的射界
        hh = np.where(fan, np.minimum(hh, h0 + .25 + np.maximum(lz - zf, 0) * .03), hh)
        yard = sm(1.6, 0, np.hypot(np.maximum(np.abs(lx) - hw - .6, 0), np.maximum(np.maximum(lz - zb - .5, zb - 5.5 - lz), 0)))   # 後院
        hh = hh * (1 - yard) + np.minimum(hh, h0) * yard
        sd = 1.0 if math.sin(x * 12.9898 + z * 78.233) > 0 else -1.0                                      # 交通壕往哪一側拐（每座不同）
        pts = [(sd * hw * .4, zb - 4.5), (sd * (hw + 5.5), zb - 10.5), (sd * (hw + 5.5), zb - 24)]
        dT = np.full(lx.shape, 99.); tT = np.zeros(lx.shape)
        for k in range(2):
            (ax, az), (bx, bz) = pts[k], pts[k + 1]; ex, ez = bx - ax, bz - az; L2 = ex * ex + ez * ez
            t = np.clip(((lx - ax) * ex + (lz - az) * ez) / L2, 0, 1); dd = np.hypot(lx - ax - ex * t, lz - az - ez * t)
            tT = np.where(dd < dT, t if k else 0 * t, tT); dT = np.minimum(dT, dd)
        floor = h0 + sm(.15, 1, tT) * (nat - h0)                                                          # 壕底：從地坪高度慢慢接回原本的地面
        k = sm(3.0, 1.5, dT)
        hh = hh * (1 - k) + np.minimum(hh, floor) * k
    elif spec[0] == 'pit':
        r = spec[1]; d = np.hypot(lx, lz)
        hh = hh * (1 - sm(r + 2, r - 1, d)) + h0 * sm(r + 2, r - 1, d)
        front = sm(.55, .8, lz / np.maximum(d, .1))                                                       # 正前方留射口
        back = sm(.72, .9, -lz / np.maximum(d, .1))                                                       # 正後方留出入口
        hh = hh + .7 * np.exp(-((d - r - .6) / 1.1) ** 2) * (1 - front * .8) * (1 - back)
    else:
        r = spec[1]; d = np.hypot(lx, lz); hh = hh * (1 - sm(r + 2, r - 1, d)) + h0 * sm(r + 2, r - 1, d)
    h[sl] = hh

h_before = h.copy()                                # 動工前的地面：之後用來判斷哪裡被堆高、哪裡被挖開
site_xy = []; site_r = []                           # 每座工事的位置與要淨空的半徑（機庫這類大的要留大一點，樹和房子才不會長進去）
ID2FILE_EARLY = {v: k for k, v in CAT.items()}
patrols = []
def place(g, units, **extra):
    ps, ts, ys = [], [], []
    for e in units:
        x, z = e['p'] if e['band'] == 'abs' else (e['x'], band_z(e['x'], e['band'], e['off']))
        yaw = math.atan2(e['dir'][0], e['dir'][1])
        if e['u'] in BASE: stamp(h, x, z, yaw, BASE[e['u']])
        ps.append([x, round(z, 2)]); ts.append(CAT[e['u']]); ys.append(round(yaw, 4)); site_xy.append((x, z)); site_r.append(max(16.0, float(BASE.get(e['u'], ('', 6.0))[1]) + 8.0))
    patrols.append(dict(n=g, fixed=1, r=[ps[0]], p=ps, t=ts, y=ys, **extra))
for g in P.BEACH_GROUPS + P.INLAND_GROUPS: place(g['n'], g['units'], **{k: g[k] for k in ('goal', 'hit') if g.get(k)})
for o in P.BEACH_OPTIONAL:
    for k, x in enumerate(o['xs']):
        place('%s %d' % (o['n'], k + 1), [dict(u=o['u'], x=x, band=o['band'], off=o['off'], dir=P.SEA)], opt=.6, **({o['flag']: True} if o.get('flag') else {}))
for g in P.MOBILE_GROUPS:                             # 機動部隊：只記編成與巡邏路線
    patrols.append(dict(n=g['n'], t=[CAT[u_] for u_ in g['u']], r=[list(q_) for q_ in g['r']], **{k: g[k] for k in ('opt', 'amb', 'lure', 'hit') if g.get(k)}))
for g in GSITE.groups(): place(g['n'], g['units'], **{k: g[k] for k in ('hit',) if g.get(k)})      # 列車砲陣地的發電機與防空（排在最後，前面各隊的序號才不會變）
for g in P.LATE_GROUPS: place(g['n'], g['units'])
patrols += [dict(n=g['n'], t=[CAT[u_] for u_ in g['u']], r=[list(q_) for q_ in g['r']]) for g in P.LATE_MOBILE]      # 刺蝟自爆車
# 採石場：往山裡挖一個平底坑（坑底和最低的那一側等高，所以一邊開口、三邊是坑壁）
qx, qz = P.QUARRY['p']; qr = P.QUARRY['r']
dq = np.hypot(X - qx, Z - qz) + 2.5 * noise(12, 41)
q_floor = float(h[dq < qr + 4].min()) + .3
h = np.where(dq < qr + 3, h * (1 - sm(qr + 3, qr - 1, dq)) + np.minimum(h, q_floor) * sm(qr + 3, qr - 1, dq), h)
site_xy.append((qx, qz)); site_r.append(qr + 6)
# 中谷口的反戰車壕：橫切谷口，深 1.6 公尺，邊坡不陡（走得過去，但會慢）
ad = P.AT_DITCH; az = band_z(ad['x'], ad['band'], ad['off'])
d_at = np.hypot(np.maximum(np.abs(X - ad['x']) - ad['half'], 0), Z - az)
h = h - 1.6 * sm(4.2, 1.2, d_at)
at_ditch = d_at < 4.2
# 海岸砲台、觀測所的交通壕與門前的壕溝（coastsite.py）
for st_ in CS.SITES: h = st_.dig(h, X, Z, sm, on_way)

# ================= 地表種類與顏色 =================
# 種類編號照舊：0 草、1 田、2 沙、3 海、4 河與淺水、5 路、6 鐵道、7 混凝土、8 小徑與壕、9 鎮上鋪石、10 卵石、11 林地
T = np.zeros((GH, GW), np.uint8)
C = np.zeros((GH, GW, 3), np.float32); C[:] = (118, 138, 82)
# 田塊：不規則的多邊形（最近的種子點），東邊樹籬區小塊、其他地方大塊
seeds = []
for gz in range(P.Z0 - 40, P.Z1 + 40, 20):
    for gx in range(P.X0 - 40, P.X1 + 40, 20):
        bocage = gx < -60 and -430 < gz < 30
        sp = 64 if bocage else 96
        if (gx // 20) % (sp // 20) == 0 and (gz // 20) % (sp // 20) == 0:
            seeds.append((gx + rng.uniform(-.38, .38) * sp, gz + rng.uniform(-.38, .38) * sp))
seeds = np.array(seeds)
warp = np.stack([X, Z], -1).reshape(-1, 2)                                        # 田是直邊的多邊形（現實的田界也是直的）；樹籬沿同一組邊種，兩者才會完全對上
dd, lab = cKDTree(seeds).query(warp, k=2)
parcel = lab[:, 0].reshape(GH, GW); edge = (dd[:, 1] - dd[:, 0]).reshape(GH, GW) * .5   # edge＝離田界多遠
ph = (np.sin(parcel * 12.9898) * 43758.5453) % 1.0
# 每塊田的犁溝方向：順著田塊最長的方向（用田塊內所有格子的分布算主軸）
cnt = np.bincount(parcel.ravel(), minlength=len(seeds)).astype(float) + 1e-9
mx_p = np.bincount(parcel.ravel(), X.ravel(), len(seeds)) / cnt; mz_p = np.bincount(parcel.ravel(), Z.ravel(), len(seeds)) / cnt
dxp, dzp = X - mx_p[parcel], Z - mz_p[parcel]
sxx = np.bincount(parcel.ravel(), (dxp * dxp).ravel(), len(seeds)) / cnt; szz = np.bincount(parcel.ravel(), (dzp * dzp).ravel(), len(seeds)) / cnt; sxz = np.bincount(parcel.ravel(), (dxp * dzp).ravel(), len(seeds)) / cnt
furrow = (.5 * np.arctan2(2 * sxz, sxx - szz)) % math.pi                              # 0～π
bocage = (X < -60) & (Z > -430) & (Z < 30)
C[ph < .5] = (136, 152, 92); C[(ph >= .5)] = (118, 138, 82)
fld = (ph < (.34 if True else 0)) | (bocage & (ph < .42))
C[fld & (ph < .14)] = (178, 160, 104); C[fld & (ph >= .14) & (ph < .30)] = (148, 128, 88); C[fld & (ph >= .30)] = (164, 150, 100)
T[fld] = 1
C *= (1 + (h - 16) * .012)[..., None]
# 森林
fk = np.full((GH, GW), 9.0)
for fx, fz, rx, rz in P.FORESTS: fk = np.minimum(fk, ellipse(fx, fz, rx, rz))
forest = (fk + .34 * noise(55, 13) + .12 * noise(14, 14)) < 1
T[forest] = 11; C[forest] = (74, 88, 58)
# 河邊的草比較深
C[d_riv < wr + 14] = (100, 116, 78); T[d_riv < wr + 14] = 0
# 機場
T[air_k > .5] = 0; C[air_k > .5] = (124, 140, 86)
rx0, rz0, rx1, rz1 = P.AIRFIELD['run']
run = (X > rx0) & (X < rx1) & (Z > rz0) & (Z < rz1); T[run] = 7; C[run] = (146, 142, 132)
# 海灣：崖坡、堤後、堤、沙灘
inbay = bay_k > .5
slope = inbay & (u > foot - 4) & (u < foot + RUN + 6)
C[slope] = (104, 116, 72); T[slope] = 0
backz = inbay & (u >= tide) & (u <= foot - 4)
C[backz] = (150, 150, 98); T[backz] = 0
dune = backz & (w_du > .5) & (u < tide + 34); C[dune] = (196, 182, 136); T[dune] = 2
sh = inbay & (np.abs(u - tide) < 7) & (w_sh > .5); C[sh] = (150, 146, 138); T[sh] = 10
wall = inbay & (u > tide - 1.2) & (u < tide + 9) & (w_wall > .5); C[wall] = (150, 146, 136); T[wall] = 7
sand = inbay & (u >= 0) & (u < tide) & ~sh
tt = np.clip(u / tide, 0, 1)[..., None]
C[sand] = (np.array((150, 140, 110)) + np.array((34, 28, 14)) * tt)[sand]; T[sand] = 2
gully = sand & (flat < .15 + 2.75 * np.clip(u / tide, 0, 1) - .3) & ~on_way; C[gully] = (118, 132, 124); T[gully] = 4
# 岬的崖壁：白堊
cliff = (bay_k < .5) & (u > -2) & (u < 12) & (d_riv > 40); C[cliff] = (196, 190, 172)
# 沼澤與河、海
T[(marsh > .55) & on_land & ~bridge] = 4; C[(marsh > .55) & on_land & ~bridge] = (92, 114, 110)
C[(marsh > .2) & (marsh <= .55) & on_land] = (108, 122, 80)
# 動過土的地方不會還是田（主人 2026-12-21）：堆高的土堤是草皮，挖開的後院、交通壕、壕溝是裸土，工事周圍一圈與陡坡上的田改成草地
gy_, gx_s = np.gradient(h)
near_site = np.zeros((GH, GW), bool)
for sx_, sz_ in site_xy: near_site |= np.hypot(X - sx_, Z - sz_) < 22
to_grass = (T == 1) & (near_site | (np.hypot(gx_s, gy_) > .3) | ((bay_k > .5) & (u < foot + RUN + 30)))
C[to_grass] = (118, 134, 80); T[to_grass] = 0
dh = ndimage.gaussian_filter(h - h_before, 1.0)
land_ok = (T != 3) & (T != 4) & (T != 2) & (T != 10) & (T != 7)
turf = (dh > .3) & land_ok; C[turf] = (106, 122, 72); T[turf] = 0
dug = (dh < -.3) & land_ok; C[dug] = (116, 100, 74); T[dug] = 8
C[at_ditch] = (104, 86, 64); T[at_ditch] = 8
T[creek | pond] = 4; C[creek] = (96, 118, 116); C[pond] = (84, 108, 112)
riv = (d_riv < wr) & on_land & ~bridge & ~rail_open
riv_under = (d_riv < wr) & on_land & (span_open | rail_open)                                        # 橋下的河面（畫面上是水，遊戲規則上是橋）
ford = np.zeros_like(riv)
for fz in P.FORDS: ford |= riv & (np.abs(Z - fz) < 9)
T[riv | riv_under] = 4; C[riv | riv_under] = (86, 112, 124); C[ford] = (112, 122, 110)
seam = (u < 0) & ~riv
T[seam] = 3; C[seam & (u > -2.5)] = (200, 206, 196); C[seam & (u <= -2.5) & (u > -20)] = (104, 136, 134); C[seam & (u <= -20)] = (60, 92, 108)
C = np.clip(C, 0, 255)

# ================= 線狀地物 =================
feat = np.full((GH, GW, 3), 255, np.uint8); feat[..., 1] = 0
feat[..., 2] = np.where(on_land, np.clip(d_riv * 10, 0, 250), 255).astype(np.uint8)
TG = T.copy(); CG = C.copy()                                                         # 給遊戲規則用的底圖：道路也畫上去
TG[span_open | rail_open] = 5; CG[span_open | rail_open] = (122, 116, 104)                                    # 橋面算路
water = (T == 3) | ((T == 4) & (d_riv < wr) & ~span_open & ~rail_open)
for lns, w, kind, typ, col in [([r['q'] for r in roads if not r['pv'] and r['w'] > 2], 2.4, 1, 5, (128, 104, 78)), ([r['q'] for r in roads if not r['pv'] and r['w'] <= 2], 1.8, 1, 5, (128, 104, 78)),
                                 ([r['q'] for r in roads if r['pv'] and r['w'] < 3], 2.6, 2, 5, (122, 116, 104)), ([r['q'] for r in roads if r['pv'] and r['w'] >= 3], 3.2, 2, 5, (122, 116, 104)),
                                 (list(lines.values()), 2.6, 3, 6, (96, 88, 80)), (ditches, 3.6, 5, 8, (104, 86, 64))]:
    if not lns: continue
    d = dist_to(lns); v = np.clip(d / w * 100, 0, 255)
    take = (v < 250) & ~water & ((feat[..., 1] == 0) | (v < feat[..., 0]))
    feat[..., 0][take] = v[take].astype(np.uint8); feat[..., 1][take] = kind
    on = (d <= w) & ~water; TG[on] = typ; CG[on] = col
    if kind == 3: continue                                                          # 鐵路的高度照縱坡另外整（下一段）
    # 路面整平：橫斷面拉平，路才不會斜一邊
    hs = ndimage.gaussian_filter(h, 5)
    k = sm(w + 5, w, d) * (~water) * (kind != 5) * (~ndimage.binary_dilation(bridge, iterations=8))    # 橋與堤道不整：不然橋面邊緣會被旁邊低的河面拉下去
    h = h * (1 - k) + hs * k

# ================= 鐵路的縱坡與站場（主人 2026-12-22：模型要有邏輯的連結，而且在同一個平面） =================
# 鐵路不能跟著地面的小起伏走：沿線取高度、拉成平滑的縱坡，路基照縱坡整平；站場（月台、站房、貨棚、側線）整塊壓成同一個高度。
def hgt(x, z):
    return ndimage.map_coordinates(h, [np.atleast_1d(np.asarray(z, float)) - GZ0 - .5, np.atleast_1d(np.asarray(x, float)) - GX0 - .5], order=1, mode='nearest')
main = lines['正線']                                     # 站場、月台、機務段都在正線上
# 一條一條排：先排的線高度定了，後排的線在接點附近（離不到 4 公尺）要一樣高；站場、轉車台壓成水平；過河的地方至少比水面高 3.2 公尺、橋面是平的。
lines_p = {}; yard_lv = {}
for nm, ln in lines.items():
    g_ = hgt(ln[:, 0], ln[:, 1]); at_ = lambda a_: np.array([cell(a_, x_, z_) for x_, z_ in ln])
    over = at_(d_riv) < at_(wr) + 9; wl_ = at_(wl); pins = []
    if over.any(): i_ = np.arange(len(ln)); g_ = np.where(over, np.interp(i_, i_[~over], g_[~over]), g_)          # 河床不算地面
    if lines_p:
        kn_xy = np.concatenate([lines[k_] for k_ in lines_p]); kn_y = np.concatenate(list(lines_p.values())); dk, ik = cKDTree(kn_xy).query(ln)
        for k_ in np.nonzero(dk < (6.5 if nm.endswith('側線') else 4))[0]: pins.append((np.arange(len(ln)) == k_, float(kn_y[ik[k_]])))
    for yd in P.YARDS:
        m_ = (np.abs(ln[:, 1] - yd['z']) < yd['half'] + 4) & (np.abs(ln[:, 0] - np.interp(ln[:, 1], main[::-1, 1], main[::-1, 0])) < 1)
        if nm == '正線': yard_lv[yd['n']] = float(g_[m_].mean()); pins.append((m_, yard_lv[yd['n']]))
    tr_ = [t_ for t_ in P.TRACKS if t_['n'] == nm][0]
    limit = [(RL.near(ln, a_), float(lines_p[o_][RL.near(lines[o_], b_)]), 60 * RL.GRADE) for a_, o_, b_ in tr_.get('tie', [])]
    floor = np.where(over, wl_ + tr_.get('deck', 3.2), np.nan)
    pr, clash = RL.profile(g_, pins, floor)
    for k_, lv_, d_ in limit:                             # 先看自然的高度，差太多才拉近
        if abs(pr[k_] - lv_) > d_: pins.append((np.arange(len(ln)) == k_, lv_ + math.copysign(d_, pr[k_] - lv_)))
    if nm == TT['on']: m_ = np.abs(np.arange(len(ln)) - tt_k) < TT['r'] + 6; pins.append((m_, float(pr[m_].mean())))
    if over.any(): pins.append((over, max(float(pr[over].mean()), float((wl_[over] + tr_.get('deck', 3.2)).max()))))
    pr, clash = RL.profile(g_, pins, floor)
    lines_p[nm] = pr
    print('  %s：%d 公尺　最深的路塹 %.1f　最高的路堤 %.1f%s' % (nm, len(ln), float((g_ - pr).max()), float((pr - g_).max()), '　接點高度湊不攏 %.1f' % clash if clash > .05 else ''))
all_pts = np.concatenate(list(lines.values())); all_pr = np.concatenate([lines_p[k_] for k_ in lines])
dd_, ii_ = cKDTree(all_pts).query(np.stack([X.ravel(), Z.ravel()], 1), distance_upper_bound=60)
near_pr = np.where(ii_ < len(all_pr), all_pr[np.minimum(ii_, len(all_pr) - 1)], 0).reshape(GH, GW); dd_ = dd_.reshape(GH, GW)
tt_y = float(lines_p[TT['on']][tt_k])
SIDE = .5                                                # 路堤、路塹的邊坡：一比二，座機走得上去
def graded(a, lv, d, slope=SIDE):
    """把地面 a 修成：離線 d＝0 的地方等於 lv，往外的邊坡不超過 slope；原本就在範圍內的地面不動"""
    return np.clip(a, lv - slope * d, lv + slope * d)
h_wild = h.copy()                                        # 還沒動鐵路土方的地面（平交道的引道要接回這個高度）
near_l = dd_ < 60
cut = np.where(near_l, graded(h, near_pr, np.maximum(0, dd_ - 3.4)), h)
bank_top = np.where(dd_ > 4.4, np.maximum(h, wl + .2 + 1.2 * np.maximum(0, d_riv - wr - 1.6)), 1e3)      # 橋台兩側的填土往河邊收下去，不會在河岸上豎一道土牆
h = np.where(on_land & (d_riv < wr + 1.6), h, np.minimum(cut, np.maximum(bank_top, h)))
h = graded(h, tt_y, np.maximum(0, d_tt - TT['r'] - 3))   # 轉車台周圍整平
h = graded(h, tt_y, GSITE.pads(X, Z)); bank_ = GSITE.banks(X, Z); h = np.where(bank_ > 0, np.maximum(h, tt_y + bank_), h)      # 配套設施的地坪與防爆土堤
# 平交道：路面順著一成的緩坡接到軌面，鐵路兩邊不會有一道擋路的土坎
ROAD_G = .1
crossings = []                                           # [線名, 起點序號, 終點序號]：鐵軌被道路穿過的那一段
for nm, ln in lines.items():
    on_ = np.array([cell(d_road, x_, z_) < cell(w_road, x_, z_) + .4 for x_, z_ in ln]); k_ = 0
    while k_ < len(ln):
        if not on_[k_]: k_ += 1; continue
        e_ = k_
        while e_ + 1 < len(ln) and on_[e_ + 1]: e_ += 1
        crossings.append((nm, k_, e_)); k_ = e_ + 1
rp_xy, rp_y = [], []
for rd in roads:
    q_ = RL.dense(rd['q']); y0 = hgt(q_[:, 0], q_[:, 1]) * 0 + ndimage.map_coordinates(h_wild, [q_[:, 1] - GZ0 - .5, q_[:, 0] - GX0 - .5], order=1, mode='nearest')
    dr_ = np.array([cell(dd_, x_, z_) for x_, z_ in q_]); lv_ = np.array([cell(near_pr, x_, z_) for x_, z_ in q_]); hit_ = dr_ < 4.2
    if not hit_.any(): continue
    lo_ = np.where(hit_, lv_, -1e3); hi_ = np.where(hit_, lv_, 1e3)
    for r_ in (range(1, len(q_)), range(len(q_) - 2, -1, -1)):
        for i_ in r_:
            j_ = i_ - r_.step; lo_[i_] = max(lo_[i_], lo_[j_] - ROAD_G); hi_[i_] = min(hi_[i_], hi_[j_] + ROAD_G)
    y1 = np.clip(y0, lo_, np.maximum(lo_, hi_)); mv = (np.abs(y1 - y0) > .02) | (dr_ < 9)
    rp_xy.append(q_[mv]); rp_y.append(y1[mv])
    if (np.abs(y1 - y0) > 1.5).any(): print('  平交道的引道最多墊高或挖低 %.1f 公尺（%d, %d）' % (float(np.abs(y1 - y0).max()), *q_[int(np.abs(y1 - y0).argmax())]))
if rp_xy:
    rp_xy = np.concatenate(rp_xy); rp_y = np.concatenate(rp_y); d2_, i2_ = cKDTree(rp_xy).query(np.stack([X.ravel(), Z.ravel()], 1), distance_upper_bound=26)
    d2_ = d2_.reshape(GH, GW); ry_ = np.where(i2_ < len(rp_y), rp_y[np.minimum(i2_, len(rp_y) - 1)], 0).reshape(GH, GW); keep_ = (d2_ < 26) & (dd_ > 3.4) & ~(d_riv < wr + 11)
    h = np.where(keep_, graded(h, ry_, np.maximum(0, d2_ - w_road - 1.2)), h)
RX = np.interp(Z, main[::-1, 1], main[::-1, 0])          # 每一格同緯度的正線 x
for yd in P.YARDS:
    out_ = np.maximum(np.maximum(np.abs(Z - yd['z']) - yd['half'], 0), np.maximum(np.maximum((RX - 24) - X, X - (RX + 13)), 0))
    k_y = sm(7.0, 0.0, out_)
    h = h * (1 - k_y) + yard_lv[yd['n']] * k_y

h_game = np.where(rail_open, near_pr, np.where(span_open, wl + 1.8, h))
gy, gxx = np.gradient(h_game)
steep = np.hypot(gxx, gy) > .75                                                     # 坡度超過約 37 度
# ================= 灘頭的障礙物 =================
# 四帶反登陸障礙（由海往岸：比利時門 → 木樁，三根有一根綁地雷 → 斜坡障礙，頂端掛地雷 → 捷克刺蝟），對著谷口的地方密、其他地方疏，避開潮溝。
# 朝向 yaw＝0 是正對海。地雷的位置另外記在 map.json 的 mines。
props = []; mines = []
orng = np.random.default_rng(11)
row = GH // 2
def at_x(a, x): return float(a[row, int(np.clip(x - GX0, 0, GW - 1))])
def draw_w(x): return max(math.exp(-((x - d['x']) / 55.0) ** 2) for d in P.DRAWS)
STEEL_C, WOOD_C, CON_C = 0x4b4a46, 0x6b5540, 0x9d9785
BELTS = [('gate', .16, .23, 10, 4, .15), ('stake', .39, .50, 5, 4, .18), ('ramp', .54, .63, 9, 5, .25), ('hog', .79, .93, 4.5, 3, .2)]
for kind, f0, f1, sp0, spj, skip in BELTS:
    x = b0 + 14.0
    while x < b1 - 14:
        k = 1.45 - .75 * draw_w(x)
        x += (sp0 + orng.random() * spj) * k
        if orng.random() < skip: continue
        z = at_x(zw, x) + at_x(tide, x) * (f0 + orng.random() * (f1 - f0))
        if cell(bay_k, x, z) < .9 or cell(T, x, z) == 4 or way_hit(x, z, 1.2): continue     # 不擺在潮溝裡，也不擺在通往灘頭的路上
        j = float(orng.random())
        if kind == 'gate': props.append(dict(model='obstacles/belgian_gate', x=x, z=z, yaw=(j - .5) * .2, kind='brick', r=1.6, hp=160, col=STEEL_C))
        elif kind == 'stake':
            mine = j < .33
            props.append(dict(model='obstacles/stake_mine' if mine else 'obstacles/stake', x=x, z=z, yaw=(j - .5) * .3, kind='tree', r=.3, hp=30, col=WOOD_C))
            if mine: mines.append([round(x, 1), round(z - 1.2, 1)])
        elif kind == 'ramp':
            props.append(dict(model='obstacles/ramp', x=x, z=z, yaw=(j - .5) * .3, kind='tree', r=.5, hp=40, col=WOOD_C)); mines.append([round(x, 1), round(z, 1)])
        else: props.append(dict(model='obstacles/hedgehog_a' if j < .5 else 'obstacles/hedgehog_b', x=x, z=z, yaw=j * 6.28, kind='brick', r=.9, hp=90, col=STEEL_C, tilt=1))
# 谷口：東谷口一道反戰車牆（路口留缺口，用比利時門與刺蝟堵住，打掉就能過）；西谷口兩排龍牙加雷區；堤後拉鐵絲網（谷口前不拉）
dW, dC, dE = P.DRAWS
def zband(x, band, off): return band_z(x, band, off)
x = dW['x'] - dW['w'] - 8.0; zwall = zband(dW['x'], 'foot', 10)
wall_k = sm(6.0, 2.0, np.hypot(np.maximum(np.abs(X - dW['x']) - dW['w'] - 10, 0), Z - zwall))          # 牆腳整成同一個高度
h = h * (1 - wall_k) + float(np.median(h[wall_k > .9])) * wall_k
while x < dW['x'] + dW['w'] + 8:
    if abs(x + 2 - dW['x']) < 4.5:                                         # 路口的缺口
        props.append(dict(model='obstacles/belgian_gate', x=x + 2, z=zwall - .5, yaw=0, kind='brick', r=1.6, hp=160, col=STEEL_C, block=1))
        for dx_ in (-1.6, 1.8): props.append(dict(model='obstacles/hedgehog_a', x=x + 2 + dx_, z=zwall - 3.2, yaw=dx_, kind='brick', r=.9, hp=90, col=STEEL_C, tilt=1, block=1))
        x += 8.0; continue
    props.append(dict(model='obstacles/at_wall_a' if int(x) % 2 else 'obstacles/at_wall_b', x=x + 2, z=zwall, yaw=0, kind='brick', r=2.0, hp=700, col=CON_C, seg=[x, zwall, x + 4, zwall], block=1, grp='東谷口反戰車牆', level=1))
    x += 4.0
for r_, zoff in enumerate((6.0, 9.4)):
    zt = zband(dE['x'], 'foot', zoff); x = dE['x'] - dE['w'] - 6.0 + r_ * 1.3
    while x < dE['x'] + dE['w'] + 6:
        if abs(x - dE['x']) > 3.6: props.append(dict(model='obstacles/dragon_tooth', x=x, z=zt, yaw=float(orng.random()) * .4, kind='solid', r=.8, col=CON_C, block=1))
        x += 2.6
zt = zband(dE['x'], 'foot', 7.7)
for dx_, dz2 in ((-1.8, -1.5), (1.6, .2), (-.6, 2.4), (1.9, 4.6), (-2.1, 6.2), (.4, 9.0)): mines.append([round(dE['x'] + dx_, 1), round(zt + dz2, 1)])
for sx_ in (-1, 1): props.append(dict(model='obstacles/mine_sign', x=dE['x'] + sx_ * 5.2, z=zt + 14, yaw=3.14, kind='tree', r=.2, hp=10, col=WOOD_C))
x = b0 + 20.0
while x < b1 - 20:
    if all(abs(x + 3 - d['x']) > d['w'] + 9 for d in P.DRAWS) and cell(bay_k, x + 3, zband(x + 3, 'bank', 9)) > .9:
        za, zb_ = zband(x, 'bank', 9), zband(x + 6, 'bank', 9)
        props.append(dict(model='obstacles/wire_a' if int(x) % 12 < 6 else 'obstacles/wire_b', x=x + 3, z=(za + zb_) / 2, yaw=math.atan2(zb_ - za, 6.0) * -1, kind='wire', r=0, hp=35, col=0x5d5a52, seg=[x, za, x + 6, zb_]))
    x += 6.0
# 工事的坑口與槍口前面不擺障礙物：坑的形狀在 abendrot-game/emplace.js 的 dig（遊戲照它把地面剪開，scripts/world/pits.gd）
DIG = json.loads(subprocess.check_output(['node', '--no-warnings', '--input-type=module', '-e', "import {EMP} from '%s';console.log(JSON.stringify(Object.fromEntries(Object.entries(EMP).map(([k,v])=>['emp_'+k,v.dig||[]]))))" % os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..', 'abendrot-game', 'emplace.js'))]))
def on_pit(e, pad=.6):
    """這個物件有沒有壓在哪座工事的坑口上"""
    if e.get('seg'): (a_, b_, c_, d_) = e['seg']; ps_ = [(a_ + (c_ - a_) * k / 12, b_ + (d_ - b_) * k / 12) for k in range(13)]
    elif 'wall' in e.get('model', ''): ps_ = [(e['x'] + math.cos(e['yaw']) * k * .5, e['z'] - math.sin(e['yaw']) * k * .5) for k in range(-4, 5)]
    else: ps_ = [(e['x'], e['z'])]; pad = max(pad, min(float(e.get('r') or 0), 6))
    for g in patrols:
        if not g.get('fixed'): continue
        for (sx, sz), uid, yw in zip(g['p'], g['t'], g['y']):
            if abs(sx - ps_[0][0]) > 24 or abs(sz - ps_[0][1]) > 24: continue
            for px, pz in ps_:
                dx, dz_ = px - sx, pz - sz; lx, lz = dx * math.cos(yw) - dz_ * math.sin(yw), dx * math.sin(yw) + dz_ * math.cos(yw)
                for s in DIG.get(ID2FILE_EARLY[uid], []):
                    if (math.hypot(lx - s[0], lz - s[1]) < s[2] + pad) if len(s) == 3 else (abs(lx - s[0]) < s[2] / 2 + pad and abs(lz - s[1]) < s[3] / 2 + pad): return g['n']
    return None
props = [e for e in props if e.get('kind') == 'flat' or not on_pit(e)]
print('障礙物', len(props), '個　地雷', len(mines), '顆')
n_obst = len(props)

# ================= 內陸的景：民房、農莊、地標、樹籬、森林、果園、行道樹 =================
taken = []                                             # 已經佔用的位置（x, z, 半徑），新東西不能疊上去
for (sx_, sz_), sr_ in zip(site_xy, site_r): taken.append((sx_, sz_, sr_))
def free(x, z, r):
    if not (P.X0 + 6 < x < P.X1 - 6 and P.Z0 + 6 < z < P.Z1 - 6): return False
    if cell(T, x, z) in (3, 4) or cell(steep, x, z) or way_hit(x, z, r): return False       # 不能在水裡、陡坡上，也不能壓到道路與鐵道
    return all(math.hypot(x - a, z - b_) > r + c for a, b_, c in taken)
HOUSES = [('houses/cottage_a', 5.2), ('houses/cottage_b', 5.6), ('houses/house_a', 6.4), ('houses/house_b', 6.6), ('houses/longhouse', 8.2)]
STONE_C, LEAF_C, HEDGE_C = 0xb8ae98, 0x55693a, 0x4d5f34
def building(model, x, z, yaw, r, **kw):
    props.append(dict(model=model, x=round(x, 2), z=round(z, 2), yaw=round(yaw, 3), kind='solid', r=r, col=STONE_C, **kw)); taken.append((x, z, r))
# ---------- 鐵路：鐵軌、止衝擋、車站、前進卸貨場、貨車廂 ----------
def along(pl, step):
    """沿折線每 step 公尺給一個點與方向：(x, z, 方向x, 方向z)"""
    acc = 0.0; nxt = step / 2
    for i in range(len(pl) - 1):
        (ax_, az_), (bx_, bz_) = pl[i], pl[i + 1]; L_ = math.hypot(bx_ - ax_, bz_ - az_)
        if L_ < 1e-6: continue
        while nxt <= acc + L_:
            t = (nxt - acc) / L_; yield ax_ + (bx_ - ax_) * t, az_ + (bz_ - az_) * t, (bx_ - ax_) / L_, (bz_ - az_) / L_; nxt += step
        acc += L_
def thing(model, x, z, yaw, kind='solid', r=0.0, col=STONE_C, **kw):
    props.append(dict(model=model, x=round(float(x), 2), z=round(float(z), 2), yaw=round(float(yaw), 3), kind=kind, r=r, col=col, **kw))
    if r > 0: taken.append((x, z, r))
# 鐵軌是沿著曲線連續產生的網格（兩條鋼軌是連續的長條、枕木照切線方向排），高度照整平後的地面：轉彎處不會有縫，也不會一段高一段低。
# 粗細是照畫面調的（主人 2026-12-27 問「是不是忘記佈置鐵軌」：原本鋼軌 9 公分寬又和枕木一樣暗、枕木一根貼一根，44 公尺外的鏡頭只看得到一條咖啡色帶子）：
# 軌頭加寬到 20 公分、頂面是車輪磨亮的鋼色、側面生鏽；枕木一公尺一根，中間露出淺色道碴。
prop_bin = bytearray()
def add_mesh(tris, origin, **kw):
    """tris：[(三個頂點, 顏色, 零件編號, 材質種類)]，頂點是世界座標；寫進 props.bin（排法同 tools/mesh_io.gd），回傳物件資料。三角形給的是逆時針朝外，寫出去時反過來（Godot 的正面是順時針）。"""
    Pn, Nn, In, Cn = [], [], [], []
    for (a_, b_, c_), col, gid, kind in tris:
        n_ = np.cross(np.subtract(b_, a_), np.subtract(c_, a_)); n_ = n_ / (np.linalg.norm(n_) or 1)
        for v in (a_, c_, b_):
            Pn.append(np.subtract(v, origin)); Nn.append(n_); In.append((15, gid, kind, 255)); Cn.append((*col, 1.0))
    off = len(prop_bin)
    prop_bin.extend(struct.pack('<II', len(Pn), len(Pn)) + np.array(Pn, '<f4').tobytes() + np.array(Nn, '<f4').tobytes() + np.array(In, 'u1').tobytes() + np.array(Cn, '<f4').tobytes() + np.arange(len(Pn), dtype='<i4').tobytes())
    props.append(dict(kind='flat', r=0, col=0x4b4a46, x=round(float(origin[0]), 2), z=round(float(origin[2]), 2), t=[float(origin[0]), float(origin[1]), float(origin[2])], q=[0, 0, 0, 1], geo=[off], **kw))
def quad(tris, a_, b_, c_, d_, col, gid, kind): tris.append(((a_, b_, c_), col, gid, kind)); tris.append(((a_, c_, d_), col, gid, kind))
SHINE_F, RUST_F, WOOD_F, WOOD_F2 = (0.70, 0.71, 0.70), (0.36, 0.25, 0.185), (0.365, 0.29, 0.212), (0.29, 0.227, 0.165)
n_track = 0
for nm, ln in lines.items():
    ys = np.maximum(hgt(ln[:, 0], ln[:, 1]), lines_p[nm])
    skip = np.abs(np.arange(len(ln)) - tt_k) < TT['r'] - .5 if nm == TT['on'] else np.zeros(len(ln), bool)      # 轉車台中間的鐵軌裝在會轉的鋼梁上（砲車的程式畫）
    tan = np.gradient(ln, axis=0); tan /= np.maximum(np.hypot(tan[:, 0], tan[:, 1]), 1e-9)[:, None]; nor = np.stack([tan[:, 1], -tan[:, 0]], 1)
    for c0 in range(0, len(ln) - 1, 48):                                 # 每 48 公尺一塊（看不到的塊不會畫）
        c1 = min(c0 + 48, len(ln) - 1); tris = []
        for sd in (-.75, .75):                                           # 兩條鋼軌：頂面與兩個側面
            for i in range(c0, c1):
                if skip[i]: continue
                pt = lambda k, o, y: (ln[k, 0] + nor[k, 0] * (sd + o), ys[k] + y, ln[k, 1] + nor[k, 1] * (sd + o))
                quad(tris, pt(i, -.10, .32), pt(i, .10, .32), pt(i + 1, .10, .32), pt(i + 1, -.10, .32), SHINE_F, 40, 0)
                quad(tris, pt(i, .10, .14), pt(i + 1, .10, .14), pt(i + 1, .10, .32), pt(i, .10, .32), RUST_F, 41, 0)
                quad(tris, pt(i + 1, -.10, .14), pt(i, -.10, .14), pt(i, -.10, .32), pt(i + 1, -.10, .32), RUST_F, 41, 0)
        for i in range(c0, c1):                                          # 枕木：每公尺一根，垂直於鋼軌
            if skip[i]: continue
            for f_ in (.5,):
                cx_ = ln[i] + (ln[i + 1] - ln[i]) * f_; cy_ = ys[i] + (ys[i + 1] - ys[i]) * f_; t_, n_ = tan[i], nor[i]
                cn = lambda a_, b_, y: (cx_[0] + n_[0] * a_ + t_[0] * b_, cy_ + y, cx_[1] + n_[1] * a_ + t_[1] * b_)
                col = WOOD_F if i % 3 else WOOD_F2
                quad(tris, cn(-1.3, -.15, .14), cn(1.3, -.15, .14), cn(1.3, .15, .14), cn(-1.3, .15, .14), col, 90, 5)
                quad(tris, cn(-1.3, .15, 0), cn(-1.3, .15, .14), cn(1.3, .15, .14), cn(1.3, .15, 0), col, 90, 5)
                quad(tris, cn(1.3, -.15, 0), cn(1.3, -.15, .14), cn(-1.3, -.15, .14), cn(-1.3, -.15, 0), col, 90, 5)
        add_mesh(tris, (ln[c0, 0], ys[c0], ln[c0, 1]), bare=1); n_track += 1      # bare：和地面算同一個東西、不描邊（鋼軌只有一像素寬，描邊會把它整條蓋掉）
for tr in P.TRACKS:                                                       # 盡頭線的止衝擋
    if not tr.get('stop'): continue
    (ex, ez), (px_, pz_) = lines[tr['n']][-1], lines[tr['n']][-4]
    thing('railway/buffer_stop', ex, ez, math.atan2(ex - px_, ez - pz_) + math.pi, r=1.0, col=0x9a4f3d, block=1)
# 平交道的鋪板：鋼軌之間與兩側鋪木板，和軌面齊平
def plank(tris, ln, ys, i0, i1, o0, o1, col):
    t_ = np.gradient(ln, axis=0); t_ /= np.maximum(np.hypot(t_[:, 0], t_[:, 1]), 1e-9)[:, None]; pt = lambda k, o, y: (ln[k, 0] + t_[k, 1] * o, ys[k] + y, ln[k, 1] - t_[k, 0] * o)
    for i in range(i0, i1): quad(tris, pt(i, o0, .3), pt(i, o1, .3), pt(i + 1, o1, .3), pt(i + 1, o0, .3), col, 90, 5)
for nm, i0, i1 in crossings:
    ln = lines[nm]; ys = np.maximum(hgt(ln[:, 0], ln[:, 1]), lines_p[nm]); i0, i1 = max(i0 - 1, 0), min(i1 + 1, len(ln) - 1); tris = []
    if not (P.X0 < ln[i0, 0] < P.X1 and P.Z0 < ln[i0, 1] < P.Z1): continue
    for o0, o1, c_ in ((-.6, -.22, WOOD_F), (-.19, .19, WOOD_F2), (.22, .6, WOOD_F), (-1.4, -.9, WOOD_F2), (.9, 1.4, WOOD_F2)): plank(tris, ln, ys, i0, i1, o0, o1, c_)
    add_mesh(tris, (ln[i0, 0], ys[i0], ln[i0, 1]), bare=1)
# 轉車台固定的部分：混凝土圓盤、外圈的環形軌、中央的支座（主梁與上面的鐵軌跟著砲車轉，由遊戲程式畫）
tris = []; n_ = 48; CON_F, CON_F2 = (0.6, 0.585, 0.53), (0.52, 0.505, 0.455)
ring = lambda r0, r1, y0, y1, col, gid, kind: [quad(tris, *[(TX + r_ * math.cos(a_), tt_y + y_, TZ + r_ * math.sin(a_)) for r_, a_, y_ in ((r1, a0, y1), (r0, a0, y0), (r0, a1, y0), (r1, a1, y1))], col, gid, kind)
                                               for a0, a1 in ((2 * math.pi * k2 / n_, 2 * math.pi * (k2 + 1) / n_) for k2 in range(n_))]
TR = TT['r']
ring(0, TR + .9, .05, .05, CON_F, 30, 5); ring(TR + .9, TR + 1.1, .05, -.3, CON_F2, 30, 5)
ring(TR - 1.1, TR - .9, .16, .16, SHINE_F, 40, 0); ring(TR - .9, TR - .88, .16, .05, RUST_F, 41, 0); ring(TR - 1.12, TR - 1.1, .05, .16, RUST_F, 41, 0)
ring(0, 1.5, .2, .2, CON_F2, 31, 5); ring(1.5, 1.52, .2, .05, CON_F2, 31, 5)
add_mesh(tris, (TX, tt_y, TZ), bare=1)
GSITE.props(thing); GSITE.flats(tt_y, quad, add_mesh)                                         # 列車砲陣地的配套設施
def rail_at(z):
    """正線在這個緯度的位置與方向：(x, 切線x, 切線z, 法線x, 法線z)；法線指向東側（月台、站房那一側）"""
    k = int(np.argmin(np.abs(main[:, 1] - z))); a_, b_ = main[max(k - 2, 0)], main[min(k + 2, len(main) - 1)]
    tx, tz = b_[0] - a_[0], b_[1] - a_[1]; L_ = math.hypot(tx, tz) or 1; tx, tz = tx / L_, tz / L_
    nx_, nz_ = (tz, -tx) if tz * 1 - 0 < 0 else (-tz, tx)
    if nx_ > 0: nx_, nz_ = -nx_, -nz_
    return float(main[k, 0]), tx, tz, nx_, nz_
def rail_x(z): return rail_at(z)[0]
for yd in P.YARDS:
    zc = yd['z']; g_ = yd['n']
    for k_ in (-1, 0, 1):                                                                       # 月台：邊緣離正線中心 1.6 公尺，沿著鐵軌的方向
        xr_, tx, tz, nx_, nz_ = rail_at(zc + k_ * 8)
        thing('railway/platform', xr_ + nx_ * 3.3, zc + k_ * 8 + nz_ * 3.3, math.atan2(tx, tz) + (math.pi if nx_ * tz - nz_ * tx > 0 else 0), r=1.7, col=0x9d9785, block=1, grp=g_, level=1, rail_gap=3.3)
    xr_, tx, tz, nx_, nz_ = rail_at(zc)
    if yd.get('station'):
        thing('railway/station', xr_ + nx_ * 11.4, zc + nz_ * 11.4, math.atan2(-nx_, -nz_) + math.pi, r=6.2, grp=g_, level=1)      # 站房正面（雨棚）朝鐵道
        xs_, _, _, nxs, nzs = rail_at(zc + 38); thing('railway/goods_shed', xs_ + nxs * 10.6, zc + 38 + nzs * 10.6, 0, r=5.5, grp=g_, level=1)
        for dz_, yw in ((60, 0), (-60, math.pi)):                                                   # 信號機在側線範圍之外
            xg, _, _, nxg, nzg = rail_at(zc + dz_); thing('railway/signal', xg - nxg * 3.2, zc + dz_ - nzg * 3.2, yw, kind='tree', r=.2, hp=20, col=0x4b4a46)
    else:
        xs_, _, _, nxs, nzs = rail_at(zc + 28); thing('railway/goods_shed', xs_ + nxs * 10.6, zc + 28 + nzs * 10.6, 0, r=5.5, grp=g_, level=1)
    xs_, _, _, nxs, nzs = rail_at(zc - 20)
    thing('railway/crates_a', xs_ + nxs * 7.5, zc - 20 + nzs * 7.5, .4, kind='brick', r=1.8, hp=60, col=0x6b5540, grp=g_, level=1); thing('railway/crates_b', xs_ + nxs * 12.5, zc - 24, 2.1, kind='brick', r=1.8, hp=60, col=0x6b5540, grp=g_, level=1)
wt = [s_['p'] for s_ in P.SITES if '水塔' in s_['n']][0]
thing('railway/water_tower', rail_x(wt[1]) - 7.5, wt[1], 0, r=3.0)
for tr in P.TRACKS:                                                                             # 側線上停幾節貨車廂
    if not tr.get('wagons'): continue
    k_ = 0; ln = lines[tr['n']]; top_ = np.maximum(hgt(ln[:, 0], ln[:, 1]), lines_p[tr['n']]) + .32      # 鋼軌頂面：車輪要踩在上面，不是踩在路基上
    for x, z, tx, tz in along(ln[19:-19], 9.4):
        if k_ in (0, 1, 2, 4): thing(('railway/wagon_flat', 'railway/wagon_box_a', 'railway/wagon_flat', 'railway/wagon_box_a', 'railway/wagon_box_b')[k_], x, z, math.atan2(tx, tz), r=2.4, col=0x6a5a48, block=1,
                                      dy=round(float(top_[RL.near(ln, (x, z))] - hgt(np.array([x]), np.array([z]))[0]), 3))
        k_ += 1
# ---------- 橋：石拱橋的側牆與護欄；沼澤堤道的木欄；溪上的矮石欄 ----------
# 橋身是照每座橋的跨度現做的網格：橋面板、兩側的石拱與橋墩、護欄。橋下是真的橋洞，河從下面流過。
STN = [(0.722, 0.682, 0.596), (0.663, 0.624, 0.533), (0.761, 0.722, 0.627), (0.69, 0.643, 0.541)]
def face(tris, pts, outward, col, gid, kind):
    n_ = np.cross(np.subtract(pts[1], pts[0]), np.subtract(pts[2], pts[0]))
    if float(np.dot(n_, outward)) < 0: pts = pts[::-1]
    quad(tris, pts[0], pts[1], pts[2], pts[3], col, gid, kind)
bridges = []; n_bridge = 0
for way, w_way, open_, deck_y in [(rd['q'], rd['w'], span_open, None) for rd in roads] + [(ln, 1.4, rail_open, lines_p[nm]) for nm, ln in lines.items()]:
    run = []
    pts_ = [(x, z, tx, tz) for x, z, tx, tz in along(way, 1.0)]
    for k_, pt_ in enumerate(pts_ + [None]):
        inside = pt_ is not None and P.X0 + 8 < pt_[0] < P.X1 - 8 and P.Z0 + 8 < pt_[1] < P.Z1 - 8 and bool(cell(open_, pt_[0], pt_[1]))
        if inside: run.append(pts_[k_]); continue
        if len(run) < 6: run = []; continue
        (ax_, az_), (bx_, bz_) = run[0][:2], run[-1][:2]; run = []
        cx_, cz_ = (ax_ + bx_) / 2, (az_ + bz_) / 2; L_ = math.hypot(bx_ - ax_, bz_ - az_); ux, uz = (bx_ - ax_) / L_, (bz_ - az_) / L_; vx, vz = uz, -ux
        hl = L_ / 2 + (2.2 if deck_y is None else 3.4); hw = w_way + 1.5; y = float(cell(wl, cx_, cz_)) + 1.8 if deck_y is None else float(deck_y[RL.near(way, (cx_, cz_))]); bed = float(cell(wl, cx_, cz_)) - 1.6
        bridges.append([round(cx_, 2), round(cz_, 2), round(ux, 4), round(uz, 4), round(hl, 2), round(hw, 2), round(y, 2)])
        W3 = lambda u_, v_, yy: (cx_ + ux * u_ + vx * v_, yy, cz_ + uz * u_ + vz * v_)
        U, Vv, UP = np.array((ux, 0, uz)), np.array((vx, 0, vz)), np.array((0, 1.0, 0))
        tris = []
        def obox(u0, u1, v0, v1, y0, y1, col, gid, kind=5):
            face(tris, [W3(u0, v0, y1), W3(u1, v0, y1), W3(u1, v1, y1), W3(u0, v1, y1)], UP, col, gid, kind); face(tris, [W3(u0, v0, y0), W3(u1, v0, y0), W3(u1, v1, y0), W3(u0, v1, y0)], -UP, col, gid, kind)
            face(tris, [W3(u0, v0, y0), W3(u1, v0, y0), W3(u1, v0, y1), W3(u0, v0, y1)], -Vv, col, gid, kind); face(tris, [W3(u0, v1, y0), W3(u1, v1, y0), W3(u1, v1, y1), W3(u0, v1, y1)], Vv, col, gid, kind)
            face(tris, [W3(u0, v0, y0), W3(u0, v1, y0), W3(u0, v1, y1), W3(u0, v0, y1)], -U, col, gid, kind); face(tris, [W3(u1, v0, y0), W3(u1, v1, y0), W3(u1, v1, y1), W3(u1, v0, y1)], U, col, gid, kind)
        obox(-hl, hl, -hw, hw, y - .5, y, (0.478, 0.455, 0.408), 30)                                   # 橋面板（頂面是鋪石路面）
        for sv in (-1, 1):                                                                         # 護欄與壓頂：兩頭多伸出去 3 公尺蓋到橋台上
            obox(-hl - 3, hl + 3, sv * hw - .2, sv * hw + .2, y, y + 1.0, STN[0], 31 + (sv > 0)); obox(-hl - 3, hl + 3, sv * hw - .3, sv * hw + .3, y + 1.0, y + 1.14, STN[2], 33 + (sv > 0))
        nb = max(1, int(round(2 * (hl - 2.2) / 8.0))); bay = 2 * hl / nb                             # 拱：每孔約 8 公尺
        for b_ in range(nb + 1):                                                                     # 橋墩（兩端的貼著橋台）
            up_ = -hl + b_ * bay; obox(up_ - .7, up_ + .7, -hw - .15, hw + .15, bed, y - .5, STN[3], 40 + b_)
        for b_ in range(nb):
            u0, u1 = -hl + b_ * bay + .7, -hl + (b_ + 1) * bay - .7; rise = min(2.3, (u1 - u0) / 2); n_a = 8
            cur = [(u0 + (u1 - u0) * k2 / n_a, y - .85 - rise * (1 - math.sin(math.pi * k2 / n_a))) for k2 in range(n_a + 1)]
            for k2 in range(n_a):
                (ua, ya), (ub, yb) = cur[k2], cur[k2 + 1]
                for sv in (-1, 1): face(tris, [W3(ua, sv * hw, ya), W3(ub, sv * hw, yb), W3(ub, sv * hw, y - .5), W3(ua, sv * hw, y - .5)], Vv * sv, STN[(k2 + b_) % 3], 50 + b_, 5)   # 拱肩牆
                face(tris, [W3(ua, -hw, ya), W3(ub, -hw, yb), W3(ub, hw, yb), W3(ua, hw, ya)], -UP, (0.42, 0.40, 0.35), 60 + b_, 5)                                             # 拱腹（底面，暗一點）
        add_mesh(tris, (cx_, y, cz_), grp='橋（%d,%d）' % (round(cx_), round(cz_))); n_bridge += 1
for rd in roads:                                                                               # 沼澤堤道的木欄、溪上的矮石欄
    for kind_, test, step, off_ in (('causeway', lambda x, z: bool(cell(bridge, x, z)) and cell(d_riv, x, z) >= cell(wr, x, z) + 9, 6.0, .9),
                                   ('culvert', lambda x, z: cell(d_str, x, z) < 3.2 and cell(d_riv, x, z) > cell(wr, x, z) + 11, 4.0, .8)):
        for x, z, tx, tz in along(rd['q'], step):
            if not (P.X0 + 8 < x < P.X1 - 8 and P.Z0 + 8 < z < P.Z1 - 8) or not test(x, z): continue
            nx_, nz_ = tz, -tx; yw = math.atan2(tx, tz)
            for sd in (1, -1):
                px_, pz_ = x + nx_ * sd * (rd['w'] + off_), z + nz_ * sd * (rd['w'] + off_)
                if kind_ == 'causeway': thing('railway/causeway_rail', px_, pz_, yw, kind='flat', col=0x6b5540)
                else: thing('houses/stone_wall_a', px_, pz_, yw + math.pi / 2, r=.5, block=1)
# ---------- 採石場的彈藥掩體（可以打，打掉有效果）；指揮所莊園的圍牆與門柱 ----------
for k_, ang in enumerate((2.5, 3.6, 4.7)):
    bx2, bz2 = qx + math.cos(ang) * (qr - 7), qz + math.sin(ang) * (qr - 7)
    thing('railway/ammo_bunker_a' if k_ % 2 else 'railway/ammo_bunker_b', bx2, bz2, math.atan2(bx2 - qx, bz2 - qz), kind='solid', r=4.0, hp=700, col=0x9d9785, hit='彈藥')
thing('railway/crates_a', qx + 4, qz + 3, 1.0, kind='brick', r=1.8, hp=60, col=0x6b5540)
mx0, mz0 = P.MANOR['p']; mhx, mhz = P.MANOR['hx'], P.MANOR['hz']
wall_gaps = []                                                                                 # 圍牆除了大門以外被道路穿過的地方（邏輯檢查會列出來：公路不該穿過有圍牆的院子）
yard_k = sm(8.0, 0.0, np.maximum(np.maximum(np.abs(X - mx0) - mhx - 2, np.abs(Z - mz0) - mhz - 2), 0)) * (d_road > w_road + 2)     # 莊園的院子整平（路面不動）
h = h * (1 - yard_k) + float(hgt(mx0, mz0)[0]) * yard_k
for k_ in range(-int(mhx // 4), int(mhx // 4) + 1):
    for wz_ in (mz0 - mhz, mz0 + mhz):
        if way_hit(mx0 + k_ * 4, wz_, 2.4): wall_gaps.append(('莊園圍牆被路穿過', round(mx0 + k_ * 4), round(wz_)))
        elif cell(T, mx0 + k_ * 4, wz_) not in (3, 4): thing('houses/stone_wall_a' if k_ % 2 else 'houses/stone_wall_b', mx0 + k_ * 4, wz_, 0, kind='brick', r=2.0, hp=260, grp='莊園圍牆', level=1)
for k_ in range(-int(mhz // 4) + 1, int(mhz // 4)):
    for wx_ in (mx0 - mhx, mx0 + mhx):
        if wx_ > mx0 and abs(k_) <= 1: continue                                                 # 西側留大門（朝公路）
        if way_hit(wx_, mz0 + k_ * 4, 2.4): wall_gaps.append(('莊園圍牆被路穿過', round(wx_), round(mz0 + k_ * 4)))
        else: thing('houses/stone_wall_a' if k_ % 2 else 'houses/stone_wall_b', wx_, mz0 + k_ * 4, math.pi / 2, kind='brick', r=2.0, hp=260, grp='莊園圍牆', level=1)
for sgn in (-1, 1): thing('railway/gate_pillar', mx0 + mhx, mz0 + sgn * 6.4, 0, r=.7)
# 莊園裡面（被徵用當指揮所的莊園，主屋朝南）：大門進來的碎石車道繞到屋前的噴水池前院；東北角是馬車房（當車庫），前面停卡車；
# 大門內側是門房；屋前停軍官座車；北牆內一排白楊；東南角是果園。所有東西都在圍牆裡、不壓車道。
MAN_FOUNT = (mx0, mz0 - 17); MAN_DRIVE = [(mx0 + mhx, mz0), (mx0 + 22, mz0), (mx0 + 14, mz0 - 12), (mx0 + 8, mz0 - 17)]
MAN_BARN = (mx0 - 24, mz0 + 19); MAN_LODGE = (mx0 + 27, mz0 + 18)
thing('manor/fountain', MAN_FOUNT[0], MAN_FOUNT[1], 0, r=2.9, grp='莊園前院', level=1)
building('houses/barn', MAN_BARN[0], MAN_BARN[1], 0, 8.0, grp='莊園前院', level=1)
building('houses/cottage_a', MAN_LODGE[0], MAN_LODGE[1], math.pi / 2, 5.0, grp='莊園前院', level=1)
for k_, (dx_, mdl_) in enumerate(((-9.5, 'manor/truck_a'), (-5.5, 'manor/truck_b'))):                    # 車庫前並排停的卡車（車頭朝南）
    thing(mdl_, MAN_BARN[0] + 13 + k_ * 4.0, MAN_BARN[1] - 1, 0, kind='brick', r=2.6, hp=160, col=0x5a5f58, grp='莊園前院', level=1)
for k_, mdl_ in enumerate(('manor/staff_car_a', 'manor/staff_car_b')):                                   # 屋前斜停的軍官座車
    thing(mdl_, mx0 + 13.5 + k_ * 3.4, mz0 - 22.5 - k_ * .6, .5, kind='brick', r=1.9, hp=90, col=0x5a5f58, grp='莊園前院', level=1)
thing('railway/crates_a', MAN_BARN[0] - 4, MAN_BARN[1] - 10.5, .4, kind='flat', col=0x6b5540)
for k_ in range(5): thing('flora/poplar_a' if k_ % 2 else 'flora/poplar_b', mx0 - 4 + k_ * 6.5, mz0 + mhz - 3.5, k_ * 1.7, kind='tree', r=.5, col=0x6a7c3a)     # 北牆內的白楊
for ix_ in range(3):
    for iz_ in range(3): thing('flora/apple_a' if (ix_ + iz_) % 2 else 'flora/apple_b', mx0 - 30 + ix_ * 6.5, mz0 - 25 + iz_ * 6.5, ix_ * 2.1 + iz_, kind='tree', r=.45, col=0x6a7c3a)   # 東南角的果園
for sx_ in (-1, 1): thing('flora/bush_a', mx0 + sx_ * 6.5, mz0 - 8.6, sx_, kind='bush', r=0, col=0x6a7c3a)     # 屋門兩側的灌木
taken.append((mx0, mz0, max(mhx, mhz) + 4))
print('鐵軌', n_track, '塊（連續網格）　橋', n_bridge, '座', [(b_[0], b_[1], '長 %.0f' % (b_[4] * 2)) for b_ in bridges])

# 地標建築放在正本指定的位置
LANDMARK = {'教堂鐘樓（觀測所）': ('houses/church', 10, 3.14), '河西村教堂（觀測所）': ('houses/church', 10, -1.57), '風車（觀測所）': ('houses/windmill', 4.5, 0), '嶺上墓園小教堂': ('houses/church', 10, 0)}
for st_ in P.SITES:
    if st_['n'] in LANDMARK:
        mdl, r_, yw = LANDMARK[st_['n']]
        building(mdl, st_['p'][0], st_['p'][1], yw, r_, name=st_['n'], **(dict(op=st_['op'], hp=900) if st_.get('op') else {}))     # 當觀測所的打得壞（打掉後它指揮的砲兵陣地就打不準）
# 聚落：沿著穿過聚落的道路兩側排房子，門朝路
for tw in P.TOWNS:
    cx_, cz_ = tw['p']; n_h = 0
    for rd in roads:
        q = rd['q']
        for i in range(0, len(q) - 1, 3):
            x, z = q[i]
            if math.hypot(x - cx_, z - cz_) > tw['r']: continue
            tx_, tz_ = q[i + 1][0] - x, q[i + 1][1] - z; L_ = math.hypot(tx_, tz_) or 1; nx_, nz_ = -tz_ / L_, tx_ / L_
            for sd in (-1, 1):
                if orng.random() < .25: continue
                mdl, r_ = HOUSES[int(orng.integers(len(HOUSES)))]
                off_ = rd['w'] + r_ + 1.5 + orng.random() * 3
                hx_, hz_ = x + nx_ * off_ * sd, z + nz_ * off_ * sd
                if not free(hx_, hz_, r_ + 1.0): continue
                building(mdl, hx_, hz_, math.atan2(nx_ * sd, nz_ * sd), r_); n_h += 1     # 門（模型的 -z）朝路
    tw['houses'] = n_h
# 農莊：主屋、穀倉、石牆圍出的院子（石牆打得壞）
for st_ in P.SITES:
    if '農莊' in st_['n'] or '酒莊' in st_['n'] or '醫院' in st_['n']:
        fx_, fz_ = st_['p']; a0 = float(orng.random()) * 6.28
        farm_k = sm(8.0, 0.0, np.maximum(np.maximum(np.abs(X - fx_ + 1) - 20, np.abs(Z - fz_ - 1) - 19), 0)) * (d_road > w_road + 2)      # 農莊的院子整平
        h = h * (1 - farm_k) + float(hgt(fx_, fz_)[0]) * farm_k
        for mdl_, bx2, bz2, yw2, r2 in (('houses/longhouse', fx_, fz_ - 11, 0, 8.2), ('houses/barn', fx_ + 14, fz_ + 4, 1.57, 8.0)):
            if not way_hit(bx2, bz2, r2): building(mdl_, bx2, bz2, yw2, r2)
        for k_ in range(-4, 5):
            for wx, wz, wy in ((fx_ + k_ * 4, fz_ + 16, 0.0), (fx_ - 18, fz_ + k_ * 4 - 2, 1.57)):
                if (abs(k_) <= 0 and wy == 0) or way_hit(wx, wz, 2.2) or cell(T, wx, wz) in (3, 4): continue   # 院門；有路穿過的地方也不砌牆
                props.append(dict(model='houses/stone_wall_a' if k_ % 2 else 'houses/stone_wall_b', x=wx, z=wz, yaw=wy, kind='brick', r=2.0, hp=260, col=STONE_C, grp=st_['n'], level=1))
        taken.append((fx_, fz_, 24))
# 海濱別墅廢墟：中段海堤後面
x = P.SEAWALL[0] + 12.0
while x < P.SEAWALL[1] - 8:
    zv = band_z(x, 'bank', 26)
    if free(x, zv, 7) and all(abs(x - d['x']) > d['w'] + 10 for d in P.DRAWS): building('houses/ruin_a' if int(x) % 2 else 'houses/ruin_b', x, zv, 0, 6.0)
    x += 24 + orng.random() * 8
# 樹籬：樹籬區沿田界種滿（每塊田留缺口），其他農地只有三成的田界有；路、鐵道、工事附近不種
from scipy.spatial import Voronoi
vor = Voronoi(seeds)
def unwarp(px, pz): return px, pz
n_hedge = 0
for (a_, b_), (p1, p2) in zip(vor.ridge_vertices, vor.ridge_points):
    if a_ < 0 or b_ < 0: continue
    (ax_, az_), (bx_, bz_) = vor.vertices[a_], vor.vertices[b_]
    mx_, mz_ = (ax_ + bx_) / 2, (az_ + bz_) / 2
    if not (P.X0 + 10 < mx_ < P.X1 - 10 and P.Z0 + 10 < mz_ < P.Z1 - 10): continue
    boc_ = bool(cell(bocage, mx_, mz_))
    if not boc_ and orng.random() > .3: continue
    L_ = math.hypot(bx_ - ax_, bz_ - az_); n_ = max(1, int(round(L_ / 10)))
    if L_ < 8: continue                                                                         # 太短的田界不種：孤零零一小段樹籬像一根柱子
    gap = int(orng.integers(n_)) if n_ > 2 else -1                                              # 每條田界留一段缺口
    for k_ in range(n_):
        if k_ == gap: continue
        s0 = unwarp(ax_ + (bx_ - ax_) * k_ / n_, az_ + (bz_ - az_) * k_ / n_); s1 = unwarp(ax_ + (bx_ - ax_) * (k_ + 1) / n_, az_ + (bz_ - az_) * (k_ + 1) / n_)
        hx_, hz_ = (s0[0] + s1[0]) / 2, (s0[1] + s1[1]) / 2
        if not (P.X0 + 4 < hx_ < P.X1 - 4 and P.Z0 + 4 < hz_ < P.Z1 - 4): continue
        if cell(T, hx_, hz_) not in (0, 1) or cell(d_road, hx_, hz_) < 7 or cell(d_rail, hx_, hz_) < 7 or cell(d_riv, hx_, hz_) < 16 or cell(u, hx_, hz_) < cell(foot, hx_, hz_) + RUN + 25: continue
        if cell(d_str, hx_, hz_) < 7 or any(cell(T, px2, pz2) in (3, 4) for px2, pz2 in (s0, s1)) or any(cell(pond, px2, pz2) for px2, pz2 in (s0, s1, (hx_, hz_))): continue   # 不跨溪、不進池塘
        if cell(air_k, hx_, hz_) > .2 or cell(d_dit, hx_, hz_) < 10 or not all(math.hypot(hx_ - a2, hz_ - b2) > c2 + 4 for a2, b2, c2 in taken): continue
        props.append(dict(kind='hedge', x=round(hx_, 2), z=round(hz_, 2), r=1.2, hp=520, col=HEDGE_C, seg=[round(s0[0], 2), round(s0[1], 2), round(s1[0], 2), round(s1[1], 2)])); n_hedge += 1
# 森林：每 13 公尺左右一叢（四棵一個模型）；林緣疏一點
n_grove = 0
for gz_ in np.arange(P.Z0 + 8, P.Z1 - 8, 13.0):
    for gx_ in np.arange(P.X0 + 8, P.X1 - 8, 13.0):
        x, z = gx_ + (orng.random() - .5) * 8, gz_ + (orng.random() - .5) * 8
        if not cell(forest, x, z) or cell(d_road, x, z) < 9 or cell(d_rail, x, z) < 9 or not free(x, z, 5): continue
        props.append(dict(model='flora/grove_' + 'abc'[int(orng.integers(3))], x=round(x, 2), z=round(z, 2), yaw=round(float(orng.random()) * 6.28, 2), s=round(.9 + float(orng.random()) * .3, 2), kind='solid', r=3.2, hp=300, col=LEAF_C)); n_grove += 1
# 單棵的樹：果園（蘋果樹，9 公尺一棵）、河邊的白楊、公路的行道樹、零星的橡樹與灌木
def tree(model, x, z, r=.5, hp=60):
    props.append(dict(model='flora/' + model, x=round(x, 2), z=round(z, 2), yaw=round(float(orng.random()) * 6.28, 2), s=round(.9 + float(orng.random()) * .25, 2), kind='tree', r=r, hp=hp, col=LEAF_C)); taken.append((x, z, 1.5))
n_tree = 0
ox_, oz_ = [s_['p'] for s_ in P.SITES if '蘋果園' in s_['n']][0]
for az2 in np.arange(oz_ + 22, oz_ + 82, 9.0):
    for ax2 in np.arange(ox_ - 45, ox_ + 45, 9.0):
        x, z = ax2 + (orng.random() - .5) * 2, az2 + (orng.random() - .5) * 2
        if free(x, z, 2) and cell(T, x, z) in (0, 1) and cell(d_road, x, z) > 5: tree('apple_a' if orng.random() < .5 else 'apple_b', x, z); n_tree += 1
for i in range(0, len(river) - 1, 5):
    x, z = river[i]; tx_, tz_ = river[i + 1][0] - x, river[i + 1][1] - z; L_ = math.hypot(tx_, tz_) or 1
    for sd in (-1, 1):
        if orng.random() < .5: continue
        o_ = float(cell(wr, x, z)) + 7 + orng.random() * 6; px_, pz_ = x - tz_ / L_ * o_ * sd, z + tx_ / L_ * o_ * sd
        if free(px_, pz_, 2) and cell(marsh, px_, pz_) < .2 and cell(d_road, px_, pz_) > 6: tree('poplar_a' if orng.random() < .5 else 'poplar_b', px_, pz_); n_tree += 1
q = roads[0]['q']
for i in range(0, len(q) - 1, 5):
    x, z = q[i]; tx_, tz_ = q[i + 1][0] - x, q[i + 1][1] - z; L_ = math.hypot(tx_, tz_) or 1
    for sd in (-1, 1):
        px_, pz_ = x - tz_ / L_ * 7.5 * sd, z + tx_ / L_ * 7.5 * sd
        if z > band_z(x, 'top', 120) and free(px_, pz_, 2.5) and cell(d_rail, px_, pz_) > 6 and orng.random() < .7: tree('oak_' + 'abc'[int(orng.integers(3))], px_, pz_); n_tree += 1
for _ in range(700):
    x, z = P.X0 + orng.random() * (P.X1 - P.X0), P.Z0 + orng.random() * (P.Z1 - P.Z0)
    if cell(T, x, z) != 0 or not free(x, z, 3) or cell(d_road, x, z) < 6 or cell(d_rail, x, z) < 6 or cell(air_k, x, z) > .1 or cell(u, x, z) < cell(foot, x, z): continue
    if orng.random() < .45: tree('oak_' + 'abc'[int(orng.integers(3))], x, z)
    else: props.append(dict(model='flora/bush_a' if orng.random() < .5 else 'flora/bush_b', x=round(x, 2), z=round(z, 2), yaw=round(float(orng.random()) * 6.28, 2), s=round(.9 + float(orng.random()) * .5, 2), kind='tree', r=.8, hp=40, col=HEDGE_C))
    n_tree += 1
print('民房', sum(t.get('houses', 0) for t in P.TOWNS), [(t['n'], t.get('houses')) for t in P.TOWNS], '　樹籬段', n_hedge, '　森林樹叢', n_grove, '　單棵樹與灌木', n_tree, '　物件總數', len(props))

# ================= 地面跟著上面的東西走（主人 2026-12-21：院子旁可以有田，但房子不能直接蓋在田上，要合邏輯） =================
# 房子：腳下與周圍一圈是院子（踩實的草地），門前到路邊是泥土地。農莊：石牆圍的範圍是土院子。果園：樹下是草。田只能在這些範圍外面。
def repaint(mask, col, typ=0):
    m_ = mask & (T != 3) & (T != 4)
    C[m_] = col; T[m_] = typ
    g_ = m_ & (TG != 5) & (TG != 6)                    # 遊戲規則用的底圖一起改；路面不蓋掉
    CG[g_] = col; TG[g_] = typ
yard_n = noise(9, 31)
# 村鎮：有兩棟以上房子的田塊，整塊是牧草地與菜園，不犁（只改房子腳下一圈的話，外面緊接著就是犁溝，不像有人住的地方）。整塊改，田界才會維持直邊
town_n = np.zeros(len(seeds), int)
for e in props:
    if e.get('kind') == 'solid' and str(e.get('model', '')).startswith('houses/') and any(math.hypot(e['x'] - t['p'][0], e['z'] - t['p'][1]) < t['r'] + 25 for t in P.TOWNS): town_n[int(cell(parcel, e['x'], e['z']))] += 1
pasture = (town_n[parcel] >= 2) & (T == 1)
repaint(pasture, (124, 140, 84))
print('村鎮裡改成牧草地的田塊', int((town_n >= 2).sum()), '塊', int(pasture.sum()), '平方公尺')
for e in props:
    if e.get('kind') != 'solid' or not str(e.get('model', '')).startswith('houses/'): continue
    R_ = int(e['r'] + 14); i0, j0 = int(e['x'] - GX0), int(e['z'] - GZ0)
    sl = (slice(max(0, j0 - R_), min(GH, j0 + R_)), slice(max(0, i0 - R_), min(GW, i0 + R_)))
    dd_ = np.hypot(X[sl] - e['x'], Z[sl] - e['z']) + 1.6 * yard_n[sl]
    full = np.zeros((GH, GW), bool); full[sl] = dd_ < e['r'] + 4.5
    repaint(full, (126, 136, 86))
    fx2, fz2 = -math.sin(e['yaw']), -math.cos(e['yaw'])                                   # 門的方向（模型的 -z）
    front = np.zeros((GH, GW), bool)
    front[sl] = (np.abs((X[sl] - e['x']) * fz2 - (Z[sl] - e['z']) * fx2) < 2.2 + .8 * yard_n[sl]) & (((X[sl] - e['x']) * fx2 + (Z[sl] - e['z']) * fz2) > 0) & (dd_ < e['r'] + 9) & (d_road[sl] < w_road[sl] + 11)
    repaint(front, (140, 122, 92))
# 莊園：圍牆裡整片是草坪；車道、噴水池前院、車庫前是碎石地
in_manor = (np.abs(X - mx0) < mhx - .5) & (np.abs(Z - mz0) < mhz - .5)
repaint(in_manor, (118, 142, 82))
d_drive = np.full(X.shape, 1e9)
for (ax_, az_), (bx_, bz_) in zip(MAN_DRIVE[:-1], MAN_DRIVE[1:]):
    t_ = np.clip(((X - ax_) * (bx_ - ax_) + (Z - az_) * (bz_ - az_)) / ((bx_ - ax_) ** 2 + (bz_ - az_) ** 2), 0, 1); d_drive = np.minimum(d_drive, np.hypot(X - ax_ - (bx_ - ax_) * t_, Z - az_ - (bz_ - az_) * t_))
gravel = (d_drive < 2.3 + .5 * yard_n) | (np.hypot(X - MAN_FOUNT[0], Z - MAN_FOUNT[1]) < 9.5 + yard_n) | ((np.abs(X - MAN_BARN[0] - 8) < 15 + yard_n) & (np.abs(Z - MAN_BARN[1] + 4) < 9 + yard_n))
gravel |= (np.abs(X - mx0 - 15) < 6.5) & (np.abs(Z - mz0 + 22) < 4.5)                                   # 座車停的地方
repaint(gravel & in_manor, (158, 150, 128))
for st_ in P.SITES:
    if '農莊' in st_['n'] or '酒莊' in st_['n'] or '醫院' in st_['n']:
        fx_, fz_ = st_['p']; repaint((np.abs(X - fx_ + 1) < 18.5 + yard_n) & (np.abs(Z - fz_ - 1) < 17.5 + yard_n), (148, 132, 100))
repaint((np.abs(X - ox_) < 50 + 3 * yard_n) & (Z > oz_ + 16) & (Z < oz_ + 88 + 3 * yard_n) & (T == 1), (120, 138, 84))

# 列車砲陣地：轉車台圓盤與卸貨坪是混凝土，台車與車輛走的地方是碎石（主人 2026-12-27：混凝土上不該長草；圓盤原本只是蓋在草地上的網格，草從底下穿出來）
gs_con, gs_grav, gs_turf = GSITE.ground(X, Z)
repaint(gs_turf & (T == 1), (124, 140, 84)); repaint(gs_grav & (d_road > w_road + 1), (146, 139, 120), 10); repaint(gs_con, (146, 142, 132), 7)

# 海岸砲台與觀測所的配套建築（coastsite.py）：排在最後，前面各物件的序號才不會變；長在陣地裡的樹和樹籬拿掉
CLEAR = [q_ for st_ in CS.SITES for q_ in st_.clear()]
def in_site(e): return str(e.get('model', '')).startswith('flora/') or e.get('kind') == 'hedge'
props[:] = [e for e in props if not (in_site(e) and any(math.hypot(px_ - a_, pz_ - b_) < r_ + (2 if e.get('seg') else 1) for a_, b_, r_ in CLEAR for px_, pz_ in ([(e['x'], e['z'])] if not e.get('seg') else [e['seg'][:2], (e['x'], e['z']), e['seg'][2:]])))]
for st_ in CS.SITES:
    st_.props(thing, hgt); in_, earth_, grav_ = st_.ground(X, Z, yard_n); off_way = d_road > w_road + .5
    repaint(in_ & (T == 1), (124, 140, 84)); repaint(grav_ & off_way, (146, 139, 120), 10); repaint(earth_ & off_way, (112, 95, 70), 8)

# ================= 邏輯檢查：東西有沒有擺在不該擺的地面上 =================
odd = list(wall_gaps)
FIELD, ROADT, RAILT, CONC = 1, 5, 6, 7
for e in props:
    t_ = int(cell(TG, e['x'], e['z'])); nm = e.get('model', e['kind'])
    if e.get('block'): continue
    if t_ in (3, 4) and not str(nm).startswith('obstacles/') and e.get('kind') != 'flat': odd.append(('在水裡', nm, round(e['x']), round(e['z'])))
    elif str(nm).startswith('houses/') and e.get('kind') == 'solid' and t_ == FIELD: odd.append(('房子蓋在田上', nm, round(e['x']), round(e['z'])))
    elif (str(nm).startswith('flora/') or e.get('kind') == 'hedge') and t_ == CONC: odd.append(('樹長在跑道或混凝土上', nm, round(e['x']), round(e['z'])))
    elif e.get('kind') == 'solid' and str(nm).startswith('houses/') and bool(cell(steep, e['x'], e['z'])): odd.append(('房子在陡坡上', nm, round(e['x']), round(e['z'])))
for e in props:
    if e.get('kind') == 'hedge' and float(cell(edge, e['x'], e['z'])) > 2.5: odd.append(('樹籬不在田界上', '樹籬', round(e['x']), round(e['z'])))
for mx_, mz_ in mines:
    if way_hit(mx_, mz_, 0) and not any(abs(mx_ - d['x']) < d['w'] + 8 for d in P.DRAWS): odd.append(('地雷埋在路上', '地雷', mx_, mz_))
for g in patrols:
    for (x, z) in g.get('p', []):
        if int(cell(TG, x, z)) in (3, 4, FIELD): odd.append(('工事在水裡或田上', g['n'], round(x), round(z)))
print('不合邏輯的擺放：', len(odd), '處', odd[:12])

# ================= 道路檢查（主人 2026-12-21：擺放要合邏輯，道路不能被擋住，要事先規劃好） =================
# 每個有體積的物件與每座固定工事，離道路中心線的距離要大於「路的半寬＋自己的半徑」；鐵道同理。故意擋路的（谷口的門、龍牙、反戰車牆）標 block，不算錯。
# 另外列出道路、鐵道跨過河與溪的位置：那些地方要有橋（還沒蓋的會列出來）。
blocked = []
def road_hit(x, z, r): return way_hit(x, z, max(r - 1.0, 0))            # 檢查時放寬 1 公尺（擺放時已經多留了）
for e in props:
    if e.get('block') or e.get('kind') in ('hedge', 'wire') or not e.get('r'): continue
    hit = road_hit(e['x'], e['z'], min(float(e['r']), 9))
    if hit: blocked.append((hit, e.get('model', e['kind']), round(e['x']), round(e['z'])))
for e in props:
    if e.get('kind') == 'hedge':
        hit = road_hit(e['x'], e['z'], 1.4)
        if hit: blocked.append((hit, '樹籬', round(e['x']), round(e['z'])))
for g in patrols:
    if not g.get('fixed'): continue
    for (x, z), uid in zip(g['p'], g['t']):
        if ID2FILE_EARLY[uid] == 'mob_ms': continue      # 列車砲本來就在鐵道上
        hit = road_hit(x, z, {'casemate': 7.0, 'pit': 6.0, 'flush': 4.0}.get(BASE.get(ID2FILE_EARLY[uid], ('', 0))[0], 4.0))
        if hit: blocked.append((hit, g['n'], round(x), round(z)))
# 轉車台：砲車連同鋼梁轉一圈會掃到的範圍再加兩公尺，裡面不能有任何有體積的東西（貼地的窄軌、蓋板不算）。線狀的看最近的一點，其他的看中心減半徑
def tt_gap(e):
    if not e.get('seg'): return math.hypot(e['x'] - TX, e['z'] - TZ) - float(e.get('r') or 0)
    (ax_, az_, bx_, bz_) = e['seg']; L2_ = (bx_ - ax_) ** 2 + (bz_ - az_) ** 2; t_ = min(1.0, max(0.0, ((TX - ax_) * (bx_ - ax_) + (TZ - az_) * (bz_ - az_)) / L2_)); return math.hypot(ax_ + (bx_ - ax_) * t_ - TX, az_ + (bz_ - az_) * t_ - TZ)
for e in props:
    if e['kind'] != 'flat' and tt_gap(e) < TT['r'] + GS.CLEAR: blocked.append(('轉車台的轉動範圍', e.get('model', e['kind']), round(e['x']), round(e['z'])))
for e in props:
    if e['kind'] != 'flat' and on_pit(e, .3): blocked.append(('坑口：' + on_pit(e, .3), e.get('model', e['kind']), round(e['x']), round(e['z'])))
for (sx_, sz_) in site_xy:
    if math.hypot(sx_ - TX, sz_ - TZ) < TT['r'] + GS.CLEAR + 5: blocked.append(('轉車台的轉動範圍', '工事', round(sx_), round(sz_)))
print('擋到道路或鐵道的物件：', len(blocked), '個', blocked[:12])
need_bridge = []
for nm, ln in [('道路', rd['q']) for rd in roads] + [(nm, ln) for nm, ln in lines.items()]:
    prev = False
    for x, z in ln:
        wet = (P.X0 < x < P.X1 and P.Z0 < z < P.Z1) and (cell(TG, x, z) == 4)
        if wet and not prev: need_bridge.append((nm, round(float(x)), round(float(z)), '河' if cell(d_riv, x, z) < cell(wr, x, z) + 2 else ('沼澤' if cell(marsh, x, z) > .5 else '溪')))
        prev = wet
print('道路、鐵道跨水的位置（要有橋或堤道）：', need_bridge)

# ================= 連結與水平檢查（主人 2026-12-22：模型要有邏輯的連結，而且在同一個平面） =================
# 一、同一組的東西（一座站場的月台、站房、貨棚；一道牆的各段；一座橋的側牆）腳下的地面要一樣高：高低差超過 10 公分就列出來。
# 二、鐵路：縱坡不能太陡（超過 3%）、不能有折角（相鄰一公尺方向差超過 3 度）；鐵軌是連續網格，所以沒有接縫。
# 三、月台要貼著鐵軌：月台中心離最近的鐵道中心線要是設定的距離（差超過 0.3 公尺就列出來）。
uneven = []; grp_h = {}
for e in props:
    if e.get('level'): grp_h.setdefault(e['grp'], []).append(float(hgt(e['x'], e['z'])[0]))
for g_, hs in grp_h.items():
    if max(hs) - min(hs) > .1: uneven.append((g_, len(hs), round(max(hs) - min(hs), 2)))
for nm, ln in lines.items():
    ys_ = np.where([bool(cell(rail_open, x_, z_)) for x_, z_ in ln], lines_p[nm], hgt(ln[:, 0], ln[:, 1])); off_ = np.abs(ys_ - lines_p[nm]) * np.array([cell(d_riv, x_, z_) > cell(wr, x_, z_) + 4 for x_, z_ in ln]); drift = float(off_.max())      # 橋頭那幾公尺蓋在橋身底下，不算
    if drift > .12: uneven.append((nm, '路基和軌面差 %.2f 公尺' % drift, tuple(float(v_) for v_ in ln[int(off_.argmax())].round()))) 
    ys_ = lines_p[nm]; grade = np.abs(np.diff(ys_)).max() * 100
    ang = np.degrees(np.abs(np.diff(np.unwrap(np.arctan2(np.diff(ln[:, 0]), np.diff(ln[:, 1])))))).max() if len(ln) > 2 else 0
    if grade > 3.0 or ang > 3.0: uneven.append((nm, '最大坡度 %.1f%%' % grade, '最大折角 %.1f 度' % ang))
    else: print('  %s：最大坡度 %.1f%%　最大折角 %.1f 度' % (nm, grade, ang))
for e in props:
    if e.get('rail_gap'):
        dgap = float(np.hypot(main[:, 0] - e['x'], main[:, 1] - e['z']).min())
        if abs(dgap - e['rail_gap']) > .3: uneven.append(('月台離鐵軌', round(e['x']), round(e['z']), round(dgap, 2)))
# 四、橋：橋面兩頭要和橋台、路面接平（橋頭外 1、4 公尺處的地面和橋面差超過 15 公分就列出來）；橋下要真的是空的（河心的地面比橋面低至少 2 公尺）。
for bx, bz, bux, buz, bhl, bhw, by in bridges:
    for sg_ in (-1, 1):
        for out_ in (1.0, 4.0):
            g_ = float(hgt(bx + bux * sg_ * (bhl + out_), bz + buz * sg_ * (bhl + out_))[0])
            if abs(g_ - by) > .15: uneven.append(('橋頭沒接平', round(bx), round(bz), '橋面 %.2f 地面 %.2f（橋頭外 %d 公尺）' % (by, g_, out_)))
    under = float(hgt(bx, bz)[0])
    if by - under < 2.0: uneven.append(('橋下不是空的', round(bx), round(bz), round(by - under, 2)))
    else: print('  橋 (%d, %d)：橋面高 %.2f　橋下淨高 %.1f 公尺' % (round(bx), round(bz), by, by - under - .5))
print('連結與水平的問題：', len(uneven), '處', uneven[:12])
if os.environ.get('DEBUG_BRIDGE'):
    for e in props:
        if str(e.get('grp', '')).startswith('橋（z=-540'):
            print('   橋側牆 (%.1f, %.1f) 高 %.2f　水面 %.2f　離河心 %.1f　河半寬 %.1f　在橋身 %s　離路心 %.1f　路半寬 %.1f' % (e['x'], e['z'], float(hgt(e['x'], e['z'])[0]), float(cell(wl, e['x'], e['z'])), float(cell(d_riv, e['x'], e['z'])), float(cell(wr, e['x'], e['z'])), bool(cell(span, e['x'], e['z'])), float(cell(d_road, e['x'], e['z'])), float(cell(w_road, e['x'], e['z']))))

# ================= 輸出 =================
def crop(a): return a[M:-M, M:-M]
PW, PH = P.X1 - P.X0, P.Z1 - P.Z0
# 高度格點：每 1.5 公尺一點
STEP = 1.5
nx = int((PW + 2 * M) / STEP) + 1; nz = int((PH + 2 * M) / STEP) + 1
gx = (np.arange(nx) * STEP) - .5; gz = (np.arange(nz) * STEP) - .5
hh = ndimage.map_coordinates(h, np.meshgrid(gz, gx, indexing='ij'), order=1, mode='nearest').astype('<f4')
open(os.path.join(OUT, 'terrain.bin'), 'wb').write(struct.pack('<IIffff', nx, nz, GX0, GZ0, STEP, STEP) + hh.tobytes())
def rgba(c, t): return np.concatenate([np.round(c).astype(np.uint8), t[..., None]], -1)
paint = rgba(crop(C), crop(T))
open(os.path.join(OUT, 'paint.bin'), 'wb').write(struct.pack('<II', PW, PH) + paint.tobytes())
fld_img = np.stack([np.clip(edge * 10, 0, 255).astype(np.uint8), np.round(furrow[parcel] / math.pi * 255).astype(np.uint8)], -1)   # 田：離田界多遠（0.1 公尺一格）、犁溝方向
open(os.path.join(OUT, 'field.bin'), 'wb').write(struct.pack('<II', PW, PH) + np.ascontiguousarray(crop(fld_img)).tobytes())
open(os.path.join(OUT, 'shore.bin'), 'wb').write(zw[GH // 2, M:-M].astype('<f4').tobytes())          # 低潮線：每公尺一個 z
open(os.path.join(OUT, 'feat.bin'), 'wb').write(struct.pack('<II', PW, PH) + crop(feat).tobytes())
g2 = rgba(crop(CG), crop(TG))[1::2, 1::2]
open(os.path.join(OUT, 'ground.bin'), 'wb').write(struct.pack('<II', PW // 2, PH // 2) + np.ascontiguousarray(g2).tobytes())
# 通行資料（每 2 公尺一格）：減速×100、旗標（1 深水、2 爬不上去的陡坡）、減速原因
# 橋下挖空的河道比橋面寬一點：橋面以外的那一圈是水，不是路，不然走下橋緣就卡在橋和深水之間。
# 橋面兩側的格子只要碰到一點水就算深水（通行資料一格 2 公尺，取中間那點會漏掉）；站在橋面上的時候遊戲不看這個（terrain_data.gd 的 deep）
on_deck = np.zeros_like(riv); by_deck = np.zeros_like(riv)
for bx_, bz_, bux_, buz_, bhl_, bhw_, _y in bridges:
    du_, dv_ = np.abs((X - bx_) * bux_ + (Z - bz_) * buz_), np.abs((X - bx_) * buz_ - (Z - bz_) * bux_)
    on_deck |= (du_ < bhl_) & (dv_ < bhw_); by_deck |= (du_ < bhl_) & (dv_ < bhw_ + 3)
deep = ((T == 3) & (u < -18)) | (riv & ~ford) | (riv_under & ~on_deck)
deep |= by_deck & ndimage.maximum_filter(deep, size=3)
names = ['', '涉水', '沼澤', '鬆沙', '反戰車壕']
slow = np.zeros((GH, GW)); why = np.zeros((GH, GW), np.uint8)
m_ = (T == 3) | riv; slow[m_] = 1.; why[m_] = 1
m_ = (marsh > .2) & on_land & ~riv; slow[m_] = np.maximum(slow, marsh)[m_]; why[m_] = 2
m_ = dune; slow[m_] = .5; why[m_] = 3
m_ = creek | pond; slow[m_] = .8; why[m_] = 1
m_ = at_ditch | (d_dit < 3.6); slow[m_] = .7; why[m_] = 4
mk = np.stack([np.clip(slow * 100, 0, 255).astype(np.uint8), (deep * 1 + steep * 2).astype(np.uint8), why], -1)
open(os.path.join(OUT, 'masks.bin'), 'wb').write(struct.pack('<II', PW // 2, PH // 2) + np.ascontiguousarray(crop(mk)[1::2, 1::2]).tobytes())
json.dump({'slow_names': names}, open(os.path.join(OUT, 'masks.json'), 'w'), ensure_ascii=False)
json.dump(props, open(os.path.join(OUT, 'props.json'), 'w')); open(os.path.join(OUT, 'props.bin'), 'wb').write(bytes(prop_bin))
# 地理資料：給遊戲程式用（scripts/world/map_geo.gd），以前這些都寫死在各個程式裡
rowc = GH // 2
def track(q, step=2): return [[round(float(a_), 2), round(float(b_), 2)] for a_, b_ in list(q)[:-1:step] + [q[-1]]]
rail_xy = np.concatenate(list(lines.values())); rail_y = np.concatenate([np.maximum(hgt(ln[:, 0], ln[:, 1]), lines_p[nm]) for nm, ln in lines.items()]); rail_near = cKDTree(rail_xy)
def rail_track(q):
    """列車走的路線：[x, z, 路基面高度]。高度和畫鐵軌的網格同一份，不是地面高度（路肩、平交道、鐵橋接縫的地面會差到二十公分），車輪才真的踩在軌面上"""
    return [[a_, b_, round(float(rail_y[rail_near.query((a_, b_))[1]]), 3)] for a_, b_ in track(q, 3)]
geo = dict(bay=[b0, b1], seawall=list(P.SEAWALL), draws=[[d['x'], d['w'] * 2.0] for d in P.DRAWS], beach_back=CZ + 450,
           foot=[round(float(v), 1) for v in (zw + foot)[rowc, M:-M]], tide=[round(float(v), 1) for v in tide[rowc, M:-M]],
           rail=rail_track(RL.route(lines, [P.PATROL])), tracks=[track(ln, 4) for ln in lines.values()], mines=mines,      # 鐵路照鋪好的曲線（不是正本的直折線，不然列車在彎道會離開鐵軌一公尺多）
           routes=[dict(n=r_['n'], q=rail_track(RL.route(lines, r_['p']))) for r_ in P.ROUTES], turntable=[round(float(TX), 2), round(float(TZ), 2), TT['r']], gun_track=track(tt_ln[tt_k:][::-1], 2),
           zones=[[P.X0, P.Z0, P.X1, CZ + 430, 'c9c24a'], [P.X0, CZ + 430, -60, 60, '9ebf6b'], [-60, CZ + 430, P.X1, 60, '80b0bf'], [P.X0, 60, -60, 560, 'c7b8a1'], [-60, 60, P.X1, 560, 'e08a6b'], [P.X0, 560, P.X1, P.Z1, 'b79ad6']],
           bridges=bridges, observer_route=[[-250, 900], [200, 500]],
           roads=[[[round(float(a_), 1), round(float(b_), 1)] for a_, b_ in list(r['q'])[:-1:2] + [r['q'][-1]]] for r in roads])      # 道路折線，每 8 公尺一點（沿路行軍用）
# 裝甲增援的出發點：從集結地開上最近的公路；座機剛好在那附近時，改從聖阿芒北側的公路來
def on_road(x, z): return min((p for r in geo['roads'] for p in r), key=lambda p: math.hypot(p[0] - x, p[1] - z))
geo['reinforce'] = [['預備隊集結地', *on_road(-160, 210)], ['聖阿芒北側', *on_road(118, 780)]]
print('裝甲增援的出發點', geo['reinforce'], '道路點數', sum(len(r) for r in geo['roads']))
labels = [[t['n'], t['p'][0], t['p'][1]] for t in P.TOWNS] + [[s['n'], s['p'][0], s['p'][1]] for s in P.SITES]
dz = [{'n': n, 'p': [x, float(zw[0, int(x - GX0)]) + 4], 'land': 1} for n, x in P.LANDINGS]
json.dump({'k': P.KEY, 'sn': '布雷瓦勒戰區', 'n': '布雷瓦勒戰區', 'thn': '布雷瓦勒戰區', 'lv': '等級一', 'rank': 0, 'th': 'L1U', 'intel': 1, 'uni': 1, 'half': P.Z1, 'hx': P.X1, 'grid': STEP, 'mir': 0, 'patrols': patrols, 'ms': [{'id': 'brvop', 'n': '布雷瓦勒戰役', 'th': '高', 'tp': 16, 'xp': 450, 'dz': 0, 'obj': '作戰目標', 'op': [dict({'n': n_, 'g': g_}, **({'e': e_} if e_ else {})) for n_, g_, e_ in P.OBJECTIVES], 'd': P.BRIEFING}], 'dz': dz, 'labels': labels, 'boxes': [], 'fog': 0, 'geo': geo}, open(os.path.join(OUT, 'map.json'), 'w'), ensure_ascii=False)
# 俯視預覽：顏色加陰影（光從東北來），北在上
shade = np.clip(.78 + (gxx - gy) * .55, .45, 1.25)[..., None]
pv = np.clip(CG * shade, 0, 255).astype(np.uint8)
im = Image.fromarray(pv[::-1]); dr = ImageDraw.Draw(im)
for q, col in [(ln, (20, 20, 20)) for ln in lines.values()]:
    dr.line([(x - GX0, GH - (z - GZ0)) for x, z in q], fill=col, width=2)
for s in P.SITES:
    x, z = s['p'][0] - GX0, GH - (s['p'][1] - GZ0); c = (214, 60, 40) if s.get('goal') else ((232, 186, 60) if s.get('hit') else (236, 236, 228))
    dr.ellipse([x - 5, z - 5, x + 5, z + 5], fill=c, outline=(20, 16, 12))
im.save(os.path.join(OUT, 'preview.png'))
print('高度格點', nx, '×', nz, ' 高度', round(float(h.min()), 1), '～', round(float(h.max()), 1), ' 機場高度', round(air_h, 1), ' 田塊', len(seeds))

# ================= 射界檢查（主人 2026-12-21：要確定打得到，以前很多陣地被地形擋住） =================
# 每座直射火砲從砲口高度，往射界內每個方向、每隔幾公尺拉一條視線到「座機軀幹的高度」，照遊戲的規則判斷（每 2 公尺取樣，視線低於地面 0.2 公尺就算被擋）。
# 報告每座砲在自己射界與射程內「看得到的比例」，以及灘頭上每個位置有幾座砲打得到（fire.png）。比例太低的會標出來，要回頭調位置或地基。
# 各種工事的規格（射擊方式、射界、射程、砲口高度）存在 tools/map/unit_specs.json，產生工具才不必依賴不進倉庫的 data/units/。
# data/units/ 在的時候（剛從舊版轉過單位資料）順便更新這份檔。
SPEC_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'unit_specs.json')
udir = os.path.join(OUT, '..', '..', 'units')
if os.path.isdir(udir):
    sp_all = {}
    for f_ in sorted(CAT):
        pth = os.path.join(udir, f_ + '.json')
        if os.path.exists(pth):
            d_ = json.load(open(pth))['data']; sp_ = d_.get('sp') or {}
            sp_all[f_] = dict(sp={k: sp_[k] for k in ('n', 'mode', 'arc', 'rng', 'see') if k in sp_}, fireP=d_.get('fireP') or [0, 1.5, 0])
    json.dump(sp_all, open(SPEC_FILE, 'w'), ensure_ascii=False, indent=0, sort_keys=True)
SPECS = json.load(open(SPEC_FILE))
def spec_of(file):
    e_ = SPECS.get(file, {}); return e_.get('sp', {}), e_.get('fireP', [0, 1.5, 0])
def hat(x, z):
    return ndimage.map_coordinates(h, [np.atleast_1d(np.asarray(z, float)) - GZ0 - .5, np.atleast_1d(np.asarray(x, float)) - GX0 - .5], order=1, mode='nearest')
ID2FILE = {v: k for k, v in CAT.items()}
cover = np.zeros((GH, GW), np.uint8); report = []; bad = 0
for g in patrols:
    if not g.get('fixed'): continue
    for (x, z), uid, yaw in zip(g['p'], g['t'], g['y']):
        sp, fp = spec_of(ID2FILE[uid])
        if sp.get('mode') not in ('gun', 'mg', 'coast', 'flak', 'auto') or not sp.get('rng'): continue
        arc = float(sp.get('arc') or math.pi); rng_ = float(sp['rng'])
        mz = float(hat(x, z)[0]) + max(1.0, float(fp[1]) * 2.0)
        seen = tot = 0
        for a in np.linspace(-arc, arc, max(9, int(arc * 2 / .035))):
            dx_, dz2 = math.sin(yaw + a), math.cos(yaw + a)
            ds = np.arange(14.0, rng_, 4.0)
            tx, tz = x + dx_ * ds, z + dz2 * ds
            inside = (tx > P.X0) & (tx < P.X1) & (tz > P.Z0) & (tz < P.Z1)
            tgt = hat(tx, tz) + 2.2
            ok = np.ones(len(ds), bool)
            for k, d_ in enumerate(ds):                                  # 每個目標點各拉一條視線
                ss = np.arange(2.0, d_ - 2.0, 2.0)
                if len(ss) == 0: continue
                ry = mz + (tgt[k] - mz) * ss / d_
                ok[k] = bool(np.all(ry >= hat(x + dx_ * ss, z + dz2 * ss) + .2))
            land = inside & (hat(tx, tz) > -.3)                          # 只算陸地與淺水（海面上的不算）
            tot += int(land.sum()); seen += int((ok & land).sum())
            ii = (tx[ok & land] - GX0).astype(int); jj = (tz[ok & land] - GZ0).astype(int)
            np.add.at(cover, (jj, ii), 1)
        if os.environ.get('DEBUG_FIRE') and 'H669' in sp.get('n', ''):
            ds2 = np.arange(0, 90, 6.0); print('  砲口高', round(mz, 1), 'fireP', fp, ' 沿正前方的地面高度：', [round(float(v), 1) for v in hat(x + math.sin(yaw) * ds2, z + math.cos(yaw) * ds2)])
        pct = 100.0 * seen / max(tot, 1)
        need = 40 if rng_ > 300 else 55                                  # 遠程砲的射界掃過大片內陸，本來就有一半看不到，門檻放低
        flag = '' if pct >= need else '  ← 射界被擋'
        bad += pct < need
        report.append('%-10s %-22s (%5.0f,%5.0f) 射界±%2.0f° 射程%3.0f  看得到 %3.0f%%%s' % (g['n'][:10], sp.get('n', '')[:22], x, z, math.degrees(arc), rng_, pct, flag))
print('\n'.join(report)); print('射界被擋的陣地：', bad, '座')
# 灘頭各帶被幾座直射火砲涵蓋：每 6 公尺取一個點，對每座在射程與射界內的砲各拉一條視線（不用上面的放射線結果：遠距離時放射線之間的空隙太大，會少算）
guns = []
for g in patrols:
    if not g.get('fixed'): continue
    for (x, z), uid, yaw in zip(g['p'], g['t'], g['y']):
        sp, fp = spec_of(ID2FILE[uid])
        if sp.get('mode') in ('gun', 'mg', 'coast', 'flak', 'auto') and sp.get('rng'):
            guns.append((x, z, yaw, float(sp.get('arc') or math.pi), float(sp['rng']), float(hat(x, z)[0]) + max(1.0, float(fp[1]) * 2.0)))
def n_guns(px, pz):
    n = 0; tg = float(hat(px, pz)[0]) + 2.2
    for x, z, yaw, arc, rg, mz in guns:
        d_ = math.hypot(px - x, pz - z)
        if d_ > rg or d_ < 6: continue
        if abs((math.atan2(px - x, pz - z) - yaw + math.pi) % (2 * math.pi) - math.pi) > arc: continue
        ss = np.arange(2.0, d_ - 2.0, 2.0)
        if len(ss) == 0 or np.all(mz + (tg - mz) * ss / d_ >= hat(x + (px - x) * ss / d_, z + (pz - z) * ss / d_) + .2): n += 1
    return n
count = np.zeros((GH, GW), np.uint8); sampled = np.zeros((GH, GW), bool)
for jz in range(0, GH, 6):
    for ix in range(0, GW, 6):
        if inbay[jz, ix] and 0 <= u[jz, ix] < foot[jz, ix] + RUN:
            count[jz, ix] = n_guns(float(X[jz, ix]), float(Z[jz, ix])); sampled[jz, ix] = True
for nm, msk in (('潮間帶（低潮線到堤）', (u >= 0) & (u < tide)), ('堤後到崖腳', (u >= tide) & (u < foot)), ('崖坡', (u >= foot) & (u < foot + RUN))):
    v = count[sampled & msk]
    print('  %s：至少 1 座打得到 %2.0f%%，至少 2 座 %2.0f%%，平均 %.1f 座' % (nm, 100 * (v >= 1).mean(), 100 * (v >= 2).mean(), v.mean()))
cover = ndimage.maximum_filter(count, 7)
cv = np.clip(cover, 0, 6)[..., None] / 6.0
fi = (np.clip(CG * shade, 0, 255) * (1 - .55 * (cv > 0)) + np.array((255, 60, 30)) * cv * .55 * 1.6).clip(0, 255).astype(np.uint8)
Image.fromarray(fi[::-1]).crop((0, GH - 620, GW, GH)).save(os.path.join(OUT, 'fire.png'))
