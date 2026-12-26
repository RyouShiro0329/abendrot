#!/usr/bin/env python3
"""選單用的明體（照舊版的 Noto Serif CJK TC）與戰場儀表板用的黑體（Noto Sans TC 粗體）：從 @fontsource 取出遊戲用到的字，做成三個小字型檔。
用法：cd abendrot-godot && python3 tools/bake_font.py   （需要 fonttools、brotli、npm；新增介面文字後要重跑，不然新字會顯示不出來）
輸出：assets/fonts/serif.woff2（400）、assets/fonts/serif-semibold.woff2（600）、assets/fonts/sans-bold.woff2（700）。授權都是 SIL OFL 1.1，見 assets/fonts/serif-LICENSE.txt。"""
import glob, os, subprocess, tempfile
from fontTools.ttLib import TTFont
from fontTools import merge, subset

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
txt = set(chr(c) for c in range(32, 127))
txt |= set('　，。、：；！？「」『』（）《》〈〉…—－～／％＋−×÷→←↑↓▶▼▲◆●○■□★☆⇄·・°')
for pat in ['scripts/**/*.gd', 'assets/data/*.json', 'assets/maps/**/*.json', 'assets/units/*.json']:
    for f in glob.glob(os.path.join(root, pat), recursive=True):
        txt |= set(open(f, encoding='utf-8').read())
txt = {c for c in txt if c.isprintable() or c == '　'}
tmp = tempfile.mkdtemp()
for pack, weight, out in [('noto-serif-tc', 400, 'serif.woff2'), ('noto-serif-tc', 600, 'serif-semibold.woff2'), ('noto-sans-tc', 700, 'sans-bold.woff2')]:
    src = os.path.join(tmp, pack)
    if not os.path.exists(src):
        os.makedirs(src)
        subprocess.run(['npm', 'pack', '@fontsource/' + pack, '--silent'], cwd=src, check=True, stdout=subprocess.DEVNULL)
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
    font.flavor = 'woff2'
    dst = os.path.join(root, 'assets/fonts', out)
    font.save(dst)
    print(out, os.path.getsize(dst), '位元組')
