#!/usr/bin/env python3
"""縮圖圖集：整備頁的裝備（金色調，assets/ui/gear.png）與戰地百科的每一台單位（線描圖，assets/ui/book.png），
名稱對位置在同名的 json。圖是產生出來的，不手改；單位或座機模型有更新、或目錄多了新單位時重跑：
    python3 tools/bake_thumbs.py            需要 godot、xvfb-run、Pillow，約一分鐘
原稿由 tools/thumbs.gd 用遊戲自己的模型拍，這裡只調色調、描線、排成圖集。"""
import glob, json, os, subprocess, sys, tempfile
from PIL import Image, ImageChops, ImageFilter, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); OUT = os.path.join(ROOT, 'assets', 'ui')
CELL = (208, 112)

def shoot(folder):
    env = dict(os.environ, XDG_DATA_HOME=os.path.join(folder, 'save'))
    jobs = [subprocess.Popen(['xvfb-run', '-a', '-s', '-screen 0 800x600x24', 'godot', '--path', ROOT, '--rendering-driver', 'opengl3', '-s', 'tools/thumbs.gd', '--',
                              '--out=' + folder, '--part=%d/3' % i], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for i in range(3)]
    for j in jobs: j.wait(timeout=100)

def gold(im):
    a = im.getchannel('A'); g = ImageOps.autocontrast(im.convert('L'), mask=a.point(lambda v: 255 if v > 128 else 0))
    c = ImageOps.colorize(g, (22, 18, 12), (244, 222, 172)); c.putalpha(a); return c.resize(CELL, Image.LANCZOS)

def ink(im):
    """線描：每個面的邊畫線，再加一點淡淡的調子。存成白色，顏色由遊戲上（紙本用墨色）"""
    a = im.getchannel('A'); g = ImageOps.autocontrast(im.convert('L'), mask=a.point(lambda v: 255 if v > 128 else 0))
    big = g.resize((im.width * 2, im.height * 2), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.0)); al = a.resize(big.size, Image.LANCZOS)
    base = Image.composite(big, Image.new('L', big.size, 255), al)
    edge = ImageChops.difference(base.filter(ImageFilter.MaxFilter(3)), base.filter(ImageFilter.MinFilter(3))).point(lambda v: min(255, int(max(0, v - 10) * 4.2)))
    tone = base.point(lambda v: int((255 - v) * .3))
    out = Image.new('RGBA', big.size, (255, 255, 255, 0)); out.putalpha(ImageChops.lighter(edge, tone)); return out.resize(CELL, Image.LANCZOS)

def sheet(name, pics, cols):
    rows = -(-len(pics) // cols); im = Image.new('RGBA', (cols * CELL[0], rows * CELL[1]), (255, 255, 255, 0)); at = {}
    for i, (key, p) in enumerate(pics):
        x, y = i % cols * CELL[0], i // cols * CELL[1]; im.paste(p, (x, y)); at[key] = [x, y, CELL[0], CELL[1]]
    im.save(os.path.join(OUT, name + '.png'), optimize=True); json.dump(at, open(os.path.join(OUT, name + '.json'), 'w'), separators=(',', ':'))
    print(name, len(pics), '張', im.size, os.path.getsize(os.path.join(OUT, name + '.png')), '位元組')

if __name__ == '__main__':
    work = tempfile.TemporaryDirectory()          # 跑完自動清掉
    folder = sys.argv[1] if len(sys.argv) > 1 else work.name          # 給資料夾就直接用裡面拍好的原稿
    if len(sys.argv) < 2: shoot(folder)
    for kind, how, cols in (('gear', gold, 6), ('book', ink, 8)):
        files = sorted(glob.glob(os.path.join(folder, kind + '_*.png')))
        pics = [(os.path.basename(f)[len(kind) + 1:-4], how(Image.open(f).convert('RGBA'))) for f in files]
        if not pics: sys.exit('沒有拍到 ' + kind)
        sheet(kind, pics, cols)
