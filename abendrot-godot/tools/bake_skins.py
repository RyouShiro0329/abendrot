#!/usr/bin/env python3
"""介面材質：戰場畫面「車內儀表板」的按鍵、面板、儀表、指示燈（一張圖集），以及天賦頁與戰地百科「技術手冊」的紙張。
風格是主人 2026-12-26 看樣張選的（docs/DESIGN.md「介面風格」）：戰場用丙（黑色皺紋漆、圓鍵、紅色主砲鍵），天賦與百科用乙（1944 年手冊的紙）。
用法：cd abendrot-godot && python3 tools/bake_skins.py        （需要 Pillow、numpy）
輸出：assets/ui/cockpit.png＋cockpit.json（名稱 → [x, y, 寬, 高, 九宮格邊寬]）、assets/ui/wrinkle.png（面板上鋪的皺紋漆，四邊接得起來）、assets/ui/paper.webp。遊戲用 ui/cockpit.gd、ui/paper.gd 畫。"""
import json, os
import numpy as np
from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets/ui')
rng = np.random.default_rng(1944)

def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
def grid(w, h): y, x = np.mgrid[0:h, 0:w].astype(float); return x + .5, y + .5
def cover(d): return np.clip(.5 - d, 0, 1)                     # 距離場 → 邊緣柔和的覆蓋率（負的在裡面）
def rrect(x, y, x0, y0, x1, y1, r):                            # 圓角方塊的距離場
    qx = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r; qy = np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
class Pic:
    def __init__(s, w, h): s.w, s.h = w, h; s.c = np.zeros((h, w, 3)); s.a = np.zeros((h, w)); s.x, s.y = grid(w, h)
    def put(s, col, m):                                        # 疊一層：col 是一個顏色或整張圖，m 是覆蓋率
        col = np.broadcast_to(col, s.c.shape); a = m + s.a * (1 - m)
        s.c = np.where(a[..., None] > 0, (col * m[..., None] + s.c * (s.a * (1 - m))[..., None]) / np.maximum(a, 1e-6)[..., None], 0); s.a = a; return s
    def out(s): return Image.fromarray((np.dstack([s.c, s.a]) * 255 + .5).clip(0, 255).astype('uint8'), 'RGBA')
def wrinkle(w, h, step=6):                                     # 皺紋漆：細小的凸點，加一點點不規則
    x, y = grid(w, h); n = np.zeros((h, w))
    for ox, oy, k in ((0, 0, .05), (step / 2, step / 2, -.10)):
        n += k * np.exp(-(((x + ox) % step - step / 2) ** 2 + ((y + oy) % step - step / 2) ** 2) / 1.7)
    return n
def paint(p, top, bot, y0, y1, mask, tex=1.0):                 # 上下漸層＋皺紋
    t = np.clip((p.y - y0) / (y1 - y0), 0, 1)[..., None]; col = rgb(top) * (1 - t) + rgb(bot) * t
    p.put(np.clip(col + wrinkle(p.w, p.h)[..., None] * tex, 0, 1), mask)

def key(n, on=False, down=False):                              # 圓鍵：黑框、亮邊、皺紋漆；按下去整顆往下沉
    p = Pic(n, n); c = n / 2; R = n / 2 - 7; dy = 3 if down else 0
    p.put(rgb('000000'), cover(np.hypot(p.x - c, p.y - c - 4) - R - 1) * .85)
    d = np.hypot(p.x - c, p.y - c + 2 - dy) - R + 2
    p.put(rgb('08090a'), cover(d - 3))
    if on: paint(p, '15180f', '262c1c', 6, n - 8, cover(d))
    elif down: paint(p, '191b1d', '2a2e31', 6, n - 8, cover(d))
    else: paint(p, '343a3d', '1a1d1f', 6, n - 8, cover(d))
    rim = np.clip(1 - np.abs(d + 1.6) / 1.5, 0, 1); up = np.clip((c - p.y) / R * .7 + .45, 0, 1)
    p.put(rgb('7ed07a' if on else ('565b5f' if down else '7c8287')), rim * ((.75 + .25 * up) if on else up))
    if on or down: p.put(rgb('000000'), np.clip(1 + d / 14, 0, 1) * cover(d) * .45 * np.clip((c - p.y) / R + .6, 0, 1))
    return p.out()
def fire(n, mode=''):                                          # 開火鍵：外面一圈黑色護環（裝填進度畫在這一圈），裡面是紅色大按鈕
    p = Pic(n, n); c = n / 2; R = n / 2 - 6; dy = 3 if mode == 'dn' else 0
    p.put(rgb('000000'), cover(np.hypot(p.x - c, p.y - c - 3) - R - 2) * .8)
    d = np.hypot(p.x - c, p.y - c) - R; paint(p, '3a3f43', '141617', 0, n, cover(d), .5)
    p.put(rgb('878d92'), np.clip(1 - np.abs(d + 1.4) / 1.4, 0, 1) * np.clip((c - p.y) / R * .7 + .5, .12, 1))
    g = d + 17; p.put(rgb('050606'), cover(g - 9))             # 護環內側的溝，裝填進度畫在溝裡
    k = np.hypot(p.x - c, p.y - c - dy) - R + 22
    t = np.clip(np.hypot(p.x - c * .8, p.y - c * .62 - dy) / (R * 1.25), 0, 1)[..., None]
    a, b = {'': ('ec6a4b', '8f1f0e'), 'dn': ('b8402a', '7a1809'), 'off': ('4b4441', '241f1d'), 'blk': ('474d51', '191c1e'), 'blkdn': ('2a2e31', '1b1e20')}[mode]
    col = rgb(a) * (1 - t) + rgb(b) * t
    if mode.startswith('blk'): col = np.clip(col + wrinkle(n, n)[..., None], 0, 1)
    p.put(col, cover(k))
    p.put(rgb({'': 'ffb39e', 'dn': '5a1206', 'off': '6a625e', 'blk': '80868b', 'blkdn': '3b4044'}[mode]), np.clip(1 - np.abs(k + 2.2) / 1.8, 0, 1) * np.clip((c - p.y) / R * 1.1 + .2, 0, 1))
    return p.out()
def plate(w, h, r, kind=''):                                   # 面板（九宮格，不含皺紋：中間會被拉長，皺紋另外用 wrinkle.png 鋪上去）
    p = Pic(w, h); d = rrect(p.x, p.y, 4, 3, w - 4, h - 7, r)
    p.put(rgb('000000'), cover(rrect(p.x, p.y, 3, 5, w - 3, h - 2, r + 1)) * .8)
    p.put(rgb('08090a'), cover(d - 1.5))
    top, bot = {'on': ('15180f', '252b1b'), 'dn': ('191b1d', '272b2e'), 'red': ('c04a31', '7d1c0c'), 'panel': ('1f2325', '1a1d1f')}.get(kind, ('32383b', '1b1e20')); paint(p, top, bot, 0, h, cover(d), 0)
    line = np.clip(1 - np.abs(d + 1.5) / 1.3, 0, 1)
    p.put(rgb({'on': '7ed07a', 'dn': '4a4f53', 'red': 'f09a82'}.get(kind, '737a7f')), line * (np.clip((h / 2 - p.y) / h * 2 + .25, 0, 1) if kind not in ('on', 'panel') else (.8 if kind == 'on' else .32)))
    return p.out()
def window(w, h, r):                                           # 凹下去的黑色視窗（數字與地圖放裡面）
    p = Pic(w, h); d = rrect(p.x, p.y, 2, 2, w - 2, h - 2, r)
    p.put(rgb('50565a'), cover(rrect(p.x, p.y, 1, 2.6, w - 1, h - .6, r + 1)) * .75); p.put(rgb('0a0c0d'), cover(d))
    p.put(rgb('000000'), cover(d) * np.clip(1 - (p.y - 2) / 9, 0, 1) * .8); return p.out()
def dial(n, red):                                              # 圓儀表：黑框、刻度 0～10；red＝紅色警戒區的起訖（0～1）
    q = 3; p = Pic(n * q, n * q); c = n * q / 2; R = c - 3 * q; d = np.hypot(p.x - c, p.y - c) - R
    p.put(rgb('000000'), cover(np.hypot(p.x - c, p.y - c - 2 * q) - R - q) * .8)
    t = np.clip(p.y / (n * q), 0, 1)[..., None]; p.put(rgb('7d8489') * (1 - t) + rgb('23272a') * t, cover(d))
    p.put(rgb('0b0d0e'), cover(d + 6 * q)); p.put(rgb('15181a'), cover(d + 8 * q))
    a = np.degrees(np.arctan2(p.x - c, c - p.y)); r = np.hypot(p.x - c, p.y - c); f = R - 9 * q
    if red: p.put(rgb('d8331b'), ((a > -120 + 240 * red[0]) & (a < -120 + 240 * red[1]) & (r < f) & (r > f - 6 * q)).astype(float))
    for i in range(21):
        th = np.radians(-120 + 12 * i); u = (p.x - c) * np.sin(th) - (p.y - c) * np.cos(th); v = np.abs((p.x - c) * np.cos(th) + (p.y - c) * np.sin(th))
        big = i % 2 == 0; p.put(rgb('ece9de'), np.clip((1.5 if big else .8) * q - v + .5, 0, 1) * ((u < f) & (u > f - (11 if big else 6) * q)))
    return p.out().resize((n, n), Image.LANCZOS)
def stick(n):                                                  # 搖桿座：黑色圓坑加刻痕
    p = Pic(n, n); c = n / 2; R = c - 5; d = np.hypot(p.x - c, p.y - c) - R
    p.put(rgb('000000'), cover(np.hypot(p.x - c, p.y - c - 3) - R - 1) * .6)
    t = np.clip(p.y / n, 0, 1)[..., None]; p.put(rgb('70777b') * (1 - t) + rgb('24282a') * t, cover(d)); p.put(rgb('08090a'), cover(d + 7))
    k = np.clip((d + R) / R, 0, 1)[..., None]; p.put(rgb('1b1e20') * (1 - k) + rgb('0d0f10') * k, cover(d + 9) * .86)
    p.a = np.where(d + 9 < 0, np.minimum(p.a, .80), p.a)       # 坑裡稍微透光，看得到後面的敵人
    for i in range(12):
        th = np.radians(30 * i); u = (p.x - c) * np.sin(th) - (p.y - c) * np.cos(th); v = np.abs((p.x - c) * np.cos(th) + (p.y - c) * np.sin(th))
        p.put(rgb('c9c6ba'), np.clip((2 if i % 3 == 0 else 1.1) - v + .5, 0, 1) * ((u < R - 13) & (u > R - (30 if i % 3 == 0 else 23))) * .8)
    return p.out()
def knob(n):
    p = Pic(n, n); c = n / 2; R = c - 10; p.put(rgb('000000'), np.clip(1 - (np.hypot(p.x - c, p.y - c - 3) - R + 1) / 8, 0, 1) * .7)
    d = np.hypot(p.x - c, p.y - c) - R; t = np.clip(np.hypot(p.x - c * .72, p.y - c * .58) / (R * 1.5), 0, 1)[..., None]
    p.put(np.clip(rgb('7c8388') * (1 - t) + rgb('16191b') * t + wrinkle(n, n)[..., None] * .8, 0, 1), cover(d)); p.put(rgb('9aa1a6'), np.clip(1 - np.abs(d + 1.6) / 1.4, 0, 1) * np.clip((c - p.y) / R, 0, 1) * .8)
    return p.out()
def needle(w, h):                                              # 儀表指針：朝上，軸心在底邊往上 h/6 的地方
    q = 4; p = Pic(w * q, h * q); c = w * q / 2; y = p.y / (h * q)
    d = np.abs(p.x - c) - (1.0 + y * 2.6) * q; tip = (c * .3 - p.y) * .6 + np.abs(p.x - c) * .8
    p.put(rgb('f4f0e4'), cover(np.maximum(np.maximum(d, tip - q), p.y - h * q + q))); return p.out().resize((w, h), Image.LANCZOS)
def lamp(n, col=None):                                         # 指示燈
    p = Pic(n, n); c = n / 2; r = np.hypot(p.x - c, p.y - c)
    if col: p.put(rgb(col), np.clip(1 - r / c, 0, 1) ** 1.6 * .75)
    p.put(rgb('6a7175'), cover(r - n * .27)); p.put(rgb('060708'), cover(r - n * .23))
    t = np.clip(np.hypot(p.x - c * .88, p.y - c * .82) / (n * .24), 0, 1)[..., None]
    p.put((rgb('ffffff') * .75 + rgb(col) * .25) * (1 - t) + rgb(col) * t if col else rgb('4a3f2a') * (1 - t) + rgb('221d14') * t, cover(r - n * .20)); return p.out()
def screw(n):
    p = Pic(n, n); c = n / 2; r = np.hypot(p.x - c, p.y - c); p.put(rgb('050606'), cover(r - c + 1)); t = np.clip(p.y / n, 0, 1)[..., None]
    p.put(rgb('8a9195') * (1 - t) + rgb('33383b') * t, cover(r - c + 3)); v = np.abs((p.x - c) * .8 - (p.y - c) * .6); p.put(rgb('0c0e0f'), np.clip(n * .07 - v + .5, 0, 1) * (r < c - 3.5)); return p.out()

def cockpit():
    parts = {
        'key': (key(168), 0), 'key_dn': (key(168, down=True), 0), 'key_on': (key(168, on=True), 0),
        'fire': (fire(264), 0), 'fire_dn': (fire(264, 'dn'), 0), 'fire_off': (fire(264, 'off'), 0), 'gun': (fire(264, 'blk'), 0), 'gun_dn': (fire(264, 'blkdn'), 0),
        'plate': (plate(96, 96, 12), 24), 'plate_dn': (plate(96, 96, 12, 'dn'), 24), 'plate_on': (plate(96, 96, 12, 'on'), 24), 'plate_red': (plate(96, 96, 12, 'red'), 24),
        'panel': (plate(96, 96, 14, 'panel'), 24), 'window': (window(60, 60, 6), 15),
        'dial_hp': (dial(224, (0, .35)), 0), 'dial': (dial(224, None), 0), 'stick': (stick(300), 0), 'knob': (knob(144), 0),
        'lamp': (lamp(48), 0), 'lamp_g': (lamp(48, '6fe068'), 0), 'lamp_y': (lamp(48, 'f7a834'), 0), 'lamp_r': (lamp(48, 'ff4a2e'), 0), 'screw': (screw(28), 0), 'needle': (needle(14, 84), 0)}
    W = 1100; x = y = row = 0; at = {}
    for k, (im, m) in sorted(parts.items(), key=lambda e: -e[1][0].height):
        if x + im.width + 2 > W: x, y, row = 0, y + row + 2, 0
        at[k] = [x, y, im.width, im.height, m]; x += im.width + 2; row = max(row, im.height)
    sheet = Image.new('RGBA', (W, y + row))
    for k, v in at.items(): sheet.paste(parts[k][0], (v[0], v[1]))
    sheet.save(os.path.join(HERE, 'cockpit.png'), optimize=True); json.dump(at, open(os.path.join(HERE, 'cockpit.json'), 'w'), separators=(',', ':'), sort_keys=True); print('cockpit', sheet.size)
    n = wrinkle(48, 48); w = np.dstack([np.where(n[..., None] > 0, 255, 0).repeat(3, 2), np.abs(n) * 255 * 1.15]); Image.fromarray(w.clip(0, 255).astype('uint8'), 'RGBA').save(os.path.join(HERE, 'wrinkle.png'))

def blur(a, r):                                                # 高斯模糊，在頻率上做：四邊自然接得起來（紙要能平鋪）
    f = np.fft.fftfreq(a.shape[0]); g = np.exp(-2 * (np.pi * r) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2)); return np.fft.ifft2(np.fft.fft2(a) * g).real
def paper(n=768):
    """紙張：米黃底、細纖維與雜點、很淡的水漬。四邊接得起來，整頁平鋪用；書頁邊緣的陰影由遊戲畫。"""
    fine = blur(rng.standard_normal((n, n)), .8); fine /= fine.std(); mid = blur(rng.standard_normal((n, n)), 5); mid /= mid.std(); big = blur(rng.standard_normal((n, n)), 90); big = (big - big.mean()) / big.std()
    v = fine * .011 + mid * .006; col = rgb('e8dec0')[None, None] + v[..., None] * np.array([1, 1, .95]) - np.clip(big, 0, 3)[..., None] * np.array([.014, .021, .034])
    for _ in range(260):                                       # 纖維
        x, y = rng.random(2) * n; a = rng.random() * np.pi; k = rng.normal() * .02
        for i in range(rng.integers(6, 22)):
            a += k; x += np.cos(a); y += np.sin(a); col[int(y) % n, int(x) % n] -= .05
    Image.fromarray((np.clip(col, 0, 1) * 255 + .5).astype('uint8')).save(os.path.join(HERE, 'paper.webp'), quality=88, method=6); print('paper', n, os.path.getsize(os.path.join(HERE, 'paper.webp')))

if __name__ == '__main__': cockpit(); paper()
