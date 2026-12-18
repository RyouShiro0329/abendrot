import sys
SRC=sys.argv[1] if len(sys.argv)>1 else 'tpl.html';OUT=sys.argv[2] if len(sys.argv)>2 else 'index.html'
import base64
from fontTools import subset
from fontTools.ttLib import TTFont
s=open('/tmp/mock/'+SRC+'').read()
s=s.replace(".port .me{left",".port .me{position:absolute;left")
s=s.replace("</body>","""<script>function fit(){for(const f of document.querySelectorAll('.fit'))f.firstElementChild.style.transform='scale('+f.clientWidth/800+')'}addEventListener('resize',fit);fit();
for(const t of['contextmenu','selectstart','dragstart'])addEventListener(t,e=>e.preventDefault())</script></body>""")
F='/home/claude/abendrot/abendrot-game/node_modules/@fontsource/fusion-pixel-12px-proportional-tc/files/fusion-pixel-12px-proportional-tc-latin-400-normal.woff2'
f=TTFont(F);o=subset.Options();o.flavor='woff2';o.layout_features=[];ss=subset.Subsetter(o);ss.populate(unicodes=[ord(c) for c in set(s)]);ss.subset(f);f.flavor='woff2';f.save('/tmp/mock/f.woff2')
b=lambda p:base64.b64encode(open(p,'rb').read()).decode()
s=s.replace('__FONT__',b('/tmp/mock/f.woff2')).replace('__BGF__',b('/tmp/bg_field.jpg')).replace('__BGH__',b('/tmp/bg_hq.jpg')).replace('__MM__',b('/tmp/mock/mm.png'))
open('/tmp/mock/'+OUT,'w').write(s)
