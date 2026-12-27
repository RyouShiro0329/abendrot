# 鐵路網的線形、縱坡與列車路線（build_map.py 呼叫；路線正本在 plan.py 的 TRACKS、ROUTES）。
# 線形照真的鐵路：直線接圓弧，支線從正線順著切線岔出去，不會有折角；三角線、環線讓列車不必掉頭就能換方向。
import math
import numpy as np

GRADE = .029                     # 縱坡上限 2.9%（檢查標準是 3%）

def dense(ln, step=1.0):
    """折線重新取樣成每公尺一點"""
    ln = np.asarray(ln, float)
    seg = np.hypot(np.diff(ln[:, 0]), np.diff(ln[:, 1])); s = np.concatenate([[0], np.cumsum(seg)])
    t = np.append(np.arange(0, s[-1] - step * .5, step), s[-1])
    return np.stack([np.interp(t, s, ln[:, 0]), np.interp(t, s, ln[:, 1])], 1)

def _arc(c, r, a0, a1):
    n = max(2, int(abs(a1 - a0) * r))
    return [(c[0] + r * math.cos(a), c[1] + r * math.sin(a)) for a in np.linspace(a0, a1, n + 1)]

def fillet(pts, r, head=False, tail=False):
    """折線的每個轉角換成半徑 r 的圓弧。head／tail＝第一段／最後一段只是用來定方向（在別條線上），從圓弧開始的地方剪掉"""
    p = [np.array(q, float) for q in pts]; out = [tuple(p[0])]; first = last = None
    for i in range(1, len(p) - 1):
        u = p[i] - p[i - 1]; v = p[i + 1] - p[i]; lu, lv = np.hypot(*u), np.hypot(*v); u, v = u / lu, v / lv
        turn = math.atan2(u[0] * v[1] - u[1] * v[0], float(u @ v))
        if abs(turn) < 1e-4: out.append(tuple(p[i])); continue
        tl = r * math.tan(abs(turn) / 2)
        if tl > min(lu, lv) + .01: raise SystemExit('轉彎半徑 %g 放不下：%s' % (r, pts[i]))
        s = 1 if turn > 0 else -1; a = p[i] - u * tl; c = a + np.array((-u[1], u[0])) * r * s
        a0 = math.atan2(a[1] - c[1], a[0] - c[0]); arc = _arc(c, r, a0, a0 + turn)
        if first is None: first = len(out)
        out += arc; last = len(out)
    out.append(tuple(p[-1]))
    if tail and last: out = out[:last]
    if head and first: out = out[first:]
    return dense(out)

def leave(p0, t, q, r):
    """從 p0 順著方向 t 出發，轉半徑 r 的圓弧，再直走到 q：回傳圓弧上的點（最後一點是直線開始的地方）"""
    p0, t, q = np.array(p0, float), np.array(t, float), np.array(q, float); t /= np.hypot(*t)
    s = 1 if t[0] * (q - p0)[1] - t[1] * (q - p0)[0] > 0 else -1
    c = p0 + np.array((-t[1], t[0])) * r * s; d = np.hypot(*(q - c))
    if d <= r: raise SystemExit('支線的第一個點太近：%s' % (q,))
    a1 = math.atan2(*(q - c)[::-1]) - s * math.acos(r / d); a0 = math.atan2(*(p0 - c)[::-1])
    while s * (a1 - a0) < 0: a1 += s * 2 * math.pi
    while s * (a1 - a0) > 2 * math.pi: a1 -= s * 2 * math.pi
    return _arc(c, r, a0, a1)

def near(ln, p): return int(np.argmin(np.hypot(ln[:, 0] - p[0], ln[:, 1] - p[1])))

def lay(tracks, smooth):
    """照正本把每條線排出來，回傳 {名稱: 每公尺一點的曲線}。先寫的先排，支線才接得上"""
    out = {}
    for tr in tracks:
        if tr.get('smooth'): out[tr['n']] = dense(smooth(tr['p'])); continue
        if 'side' in tr: out[tr['n']] = beside(out[tr['side']], tr['z'], tr['off']); continue
        if 'at' in tr:                                            # 從別條線岔出去
            base = out[tr['on']]; k = near(base, tr['at']); a, b = base[max(k - 2, 0)], base[min(k + 2, len(base) - 1)]
            t = b - a; t = t if float(t @ np.array(tr['dir'], float)) > 0 else -t
            arc = leave(base[k], t, tr['p'][0], tr['r'])
            rest = fillet([arc[-1]] + list(tr['p']), tr.get('r2', tr['r']), tail=tr.get('tail')) if len(tr['p']) > 1 else dense([arc[-1], tr['p'][0]])
            out[tr['n']] = dense(np.concatenate([arc[:-1], rest]))
        else: out[tr['n']] = fillet(tr['p'], tr['r'], tr.get('head'), tr.get('tail'))
    return out

def beside(base, zr, off):
    """側線：和主線平行、往 +x 那一側隔 off 公尺，兩頭各用 34 公尺的平滑曲線接回主線"""
    seg = base[(base[:, 1] >= zr[0]) & (base[:, 1] <= zr[1])]; seg = seg if seg[0, 1] < seg[-1, 1] else seg[::-1]
    t = np.gradient(seg, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None]
    i = np.arange(len(seg)); k = np.clip(np.minimum(i, len(seg) - 1 - i) / 34.0, 0, 1); k = k * k * (3 - 2 * k)
    return dense(seg + np.stack([t[:, 1], -t[:, 0]], 1) * (off * k)[:, None])

# ---------------- 縱坡 ----------------
def _cone(v, sign):
    """斜率上限的包絡線：sign=1 取最高的、-1 取最低的"""
    v = v * sign
    for r in (range(1, len(v)), range(len(v) - 2, -1, -1)):
        for i in r:
            j = i - 1 if r.step == 1 else i + 1
            v[i] = max(v[i], v[j] - GRADE)
    return v * sign

def profile(ground, pins, floor=None):
    """沿線的軌面高度：坡度不超過 GRADE，挖方與填方差不多。pins＝[(遮罩, 高度)] 一定要等於這個高度的地方；floor＝至少要這麼高（跨河）"""
    from scipy.ndimage import gaussian_filter1d as blur
    g = blur(np.asarray(ground, float), 5, mode='nearest')
    m = (_cone(g.copy(), 1) + _cone(g.copy(), -1)) / 2
    if floor is not None: m = np.maximum(m, _cone(np.where(np.isfinite(floor), floor, -1e3), 1))
    lo, hi = np.full(len(m), -1e3), np.full(len(m), 1e3)
    for mask, lv in pins: lo[mask] = lv; hi[mask] = lv
    lo, hi = _cone(lo, 1), _cone(hi, -1); clash = float((lo - hi).max())
    m = np.clip(m, lo, np.maximum(lo, hi)); m = blur(m, 9, mode='nearest')
    if floor is not None: m = np.maximum(m, _cone(np.where(np.isfinite(floor), floor, -1e3), 1))
    return np.clip(m, lo, np.maximum(lo, hi)), clash

# ---------------- 列車路線 ----------------
def route(lines, legs):
    """把幾條線接成一條列車走得通的路線。legs＝[(線名, 從哪裡, 到哪裡)]；接點要對得上、方向要順（差 12 度以內）"""
    out = []
    for n, a, b in legs:
        ln = lines[n]; i, j = near(ln, a), near(ln, b); part = ln[i:j + 1] if i <= j else ln[j:i + 1][::-1]
        if out:
            gap = float(np.hypot(*(part[0] - out[-1]))); u, v = out[-1] - out[-4], part[3] - part[0]
            ang = math.degrees(abs(math.atan2(u[0] * v[1] - u[1] * v[0], float(u @ v))))
            if gap > 2.0 or ang > 12: raise SystemExit('路線接不起來：%s 的 %s，差 %.1f 公尺、%.0f 度' % (n, a, gap, ang))
            out.pop(); part = part[1:]                            # 接點前後各少一點：兩條線的取樣點對不齊，不剪會折回頭
        out += list(part)
    return dense(np.array(out))
