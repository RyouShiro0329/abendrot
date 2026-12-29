#!/usr/bin/env python3
"""選單用的明體（照舊版的 Noto Serif CJK TC）與戰場儀表板用的黑體（Noto Sans TC 粗體）：從 @fontsource 取出遊戲用到的字，做成三個小字型檔。
用法：cd abendrot-godot && python3 tools/bake_font.py   （需要 fonttools、brotli、npm；新增介面文字後要重跑，不然新字會顯示不出來）
輸出：assets/fonts/serif.woff2（400）、assets/fonts/serif-semibold.woff2（600）、assets/fonts/sans-bold.woff2（700）。授權都是 SIL OFL 1.1，見 assets/fonts/serif-LICENSE.txt。"""
import glob, os, subprocess, sys, tempfile
from fontTools.ttLib import TTFont
from fontTools import merge, subset

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
txt = set(chr(c) for c in range(32, 127))
txt |= set('　，。、：；！？「」『』（）《》〈〉…—－～／％＋−×÷→←↑↓▶▼▲◆●○■□★☆⇄·・°')
for pat in ['scripts/**/*.gd', 'assets/data/*.json', 'assets/maps/**/*.json', 'assets/units/*.json']:
    for f in glob.glob(os.path.join(root, pat), recursive=True):
        txt |= set(open(f, encoding='utf-8').read())
# 單位與部位的名稱在模型檔裡（.scn），由引擎讀出來。讀不到就停，不要做出缺字的字型
got = subprocess.run(['godot', '--headless', '--path', root, '-s', 'tools/unit_words.gd'], capture_output=True, text=True).stdout
words = [l[2:] for l in got.splitlines() if l.startswith('字 ')]
if not words or len(words[0]) < 100:
    sys.exit('讀不到單位名稱用到的字（tools/unit_words.gd），沒有寫入')
txt |= set(words[0])
txt = {c for c in txt if c.isprintable() or c == '　'}
# 來源版本要鎖住：6.0.0 把全形標點（，：；（）／！？）整區拿掉了，2026-12-26 沒鎖版本抓到新的，網頁版標點全變成方塊
VERSION = '5.3.2'
work = tempfile.TemporaryDirectory()      # 每次約 320 MB，跑完（包括中途停下）自動清掉，不然磁碟會被塞滿
tmp = work.name
for pack, weight, out in [('noto-serif-tc', 400, 'serif.woff2'), ('noto-serif-tc', 600, 'serif-semibold.woff2'), ('noto-sans-tc', 700, 'sans-bold.woff2')]:
    src = os.path.join(tmp, pack)
    if not os.path.exists(src):
        os.makedirs(src)
        subprocess.run(['npm', 'pack', '@fontsource/' + pack + '@' + VERSION, '--silent'], cwd=src, check=True, stdout=subprocess.DEVNULL)
        subprocess.run('tar xzf *.tgz', shell=True, cwd=src, check=True)
    parts = []
    for i, f in enumerate(sorted(glob.glob(f'{src}/package/files/{pack}-*-{weight}-normal.woff2'))):
        t = TTFont(f)
        if set(chr(c) for c in t.getBestCmap()) & txt:
            t.flavor = None
            p = f'{tmp}/{pack}-{weight}-{i}.ttf'
            t.save(p)
            parts.append(p)
    font = merge.Merger().merge(parts)
    o = subset.Options()
    o.flavor = 'woff2'
    o.layout_features = ['kern', 'palt']
    s = subset.Subsetter(o)
    s.populate(unicodes=[ord(c) for c in txt])
    s.subset(font)
    gone = sorted(c for c in txt if ord(c) not in font.getBestCmap() and ord(c) > 0x2E7F)      # 中文與全形標點一個都不能少
    if gone:
        sys.exit('%s 缺字，沒有寫入：%s' % (out, ''.join(gone)))
    font.flavor = 'woff2'
    dst = os.path.join(root, 'assets/fonts', out)
    font.save(dst)
    print(out, os.path.getsize(dst), '位元組')
