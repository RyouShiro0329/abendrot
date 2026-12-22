import json,math,os
from fontTools.ttLib import TTFont
from fontTools import subset
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
D='/tmp/logo/work/';F='/tmp/logo/fonts/'
def font(src,w=None,txt='往日餘暉ABENDROTabendrot',c={}):
    k=D+'c_'+os.path.basename(src).split('%')[0].split('.')[0]+str(w)+'.ttf'
    if not os.path.exists(k):
        f=TTFont(F+src);s=subset.Subsetter();s.populate(text=txt);s.subset(f)
        if w:f=instantiateVariableFont(f,{'wght':w})
        f.save(k)
    return TTFont(k)
def text(f,s,size,x=0,y=0,track=0):
    """returns list of (char,path,(x0,y0,x1,y1)) baseline at y"""
    gs=f.getGlyphSet();cm=f.getBestCmap();k=size/f['head'].unitsPerEm;o=[]
    for ch in s:
        g=gs[cm[ord(ch)]];p=SVGPathPen(gs,ntos=lambda v:f'{v:.2f}'.rstrip('0').rstrip('.'));g.draw(TransformPen(p,(k,0,0,-k,x,y)))
        b=BoundsPen(gs);g.draw(TransformPen(b,(k,0,0,-k,x,y)));o.append((ch,p.getCommands(),b.bounds));x+=g.width*k+track
    return o,x-track
SER=font('NotoSerifTC%5Bwght%5D.ttf',900);SEM=font('NotoSerifTC%5Bwght%5D.ttf',600);CIN=font('Cinzel%5Bwght%5D.ttf',600);UNI=font('UnifrakturCook-Bold.ttf')
BG='#12100e';BONE='#eadfc6';EMB='#d9743a';HOT='#f3c583';ASH='#6d4a38'
def P(d,fill,extra=''):return f'<path d="{d}" fill="{fill}" fill-rule="nonzero" {extra}/>'
def E(d,fill,extra=''):return f'<path d="{d}" fill="{fill}" fill-rule="evenodd" {extra}/>'
M=json.load(open(D+'mech.json'))['40']
def grad(i,y0,y1,stops):return f'<linearGradient id="{i}" gradientUnits="userSpaceOnUse" x1="0" x2="0" y1="{y0}" y2="{y1}">'+''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in stops)+'</linearGradient>'
SUN=[(0,'#f6cf92'),(.45,'#e58a45'),(1,'#a83f22')]
def svg(vb,body,defs=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}"><defs>{defs}</defs>{body}</svg>'
def latin(cx,y,size,track,fill,f=CIN,s='ABENDROT'):
    o,w=text(f,s,size,0,0,track);x0=o[0][2][0];x1=o[-1][2][2];dx=cx-(x0+x1)/2
    return f'<g transform="translate({dx:.2f} {y})">'+''.join(P(p,fill) for _,p,_ in o)+'</g>',(x1-x0)
marks={};locks={}
# ---------- A mech in sinking sun (512 canvas)
def mech(scale,cx,foot,dark,lit,litid=True):
    x0,y0,x1,y1=M['bb'];tx=cx-(x0+x1)/2*scale;ty=foot-y1*scale
    return f'<g transform="translate({tx:.2f} {ty:.2f}) scale({scale})">'+E(M['sil'],dark)+(E(M['lit'],lit) if lit else '')+'</g>'
def ridge(y,c,x0,x1,y1):
    # broken ground line, straight facets
    pts=[(0,6),(.07,2),(.15,4),(.24,-1),(.33,1),(.45,-1),(.6,0),(.7,-2),(.8,2),(.9,0),(1,5)]
    return f'<path fill="{c}" d="M{x0} {y1}'+''.join(f'L{x0+(x1-x0)*a:.1f} {y+b}' for a,b in pts)+f'L{x1} {y1}Z"/>'
def A(dark=BG,lit='#eda45c',sun='url(#s)'):
    R=196;cx,cy=256,246;hy=392;h=math.sqrt(R*R-(hy-cy)**2)
    sunp=f'<path fill="{sun}" d="M{cx-h:.2f} {hy}A{R} {R} 0 1 1 {cx+h:.2f} {hy}Z"/>'
    ground=ridge(hy-3,dark,60,452,hy+9)+f'<rect x="36" y="{hy+8}" width="440" height="11" fill="{sun if sun[0]=="#" else "#c25a2e"}"/>'
    return sunp+mech(.232,248,hy+3,dark,lit)+ground
marks['a']=svg('0 0 512 512',A(),grad('s',50,392,SUN))
# ---------- B sun character 日 with half sun on its middle stroke
def ri(size,x,y):return text(SER,'日',size,x,y)[0][0]
def wordB(size,y,mono=None,x=0,track=0,ext=60):
    o,w=text(SER,'往日餘暉',size,x,y,track);sb=o[1][2];return o,w,sb
# glyph geometry of 日 : inspect contours
gs=SER.getGlyphSet();from fontTools.pens.recordingPen import RecordingPen
rp=RecordingPen();gs[SER.getBestCmap()[ord('日')]].draw(rp)
open(D+'ri.txt','w').write('\n'.join(map(str,rp.value)))
UP=[(0,'#fbeed2'),(1,'#f0c88c')];LO=[(0,'#d0672f'),(1,'#6b2a1c')]
def split(paths,hy,x0,x1,y0,y1,i,gap=0,up=None,lo=None):
    d=f'<clipPath id="u{i}"><rect x="{x0}" y="{y0}" width="{x1-x0}" height="{hy-gap-y0}"/></clipPath><clipPath id="l{i}"><rect x="{x0}" y="{hy+gap}" width="{x1-x0}" height="{y1-hy-gap}"/></clipPath>'
    d+=grad('gu'+i,y0,hy,UP)+grad('gl'+i,hy,y1,LO)
    b=f'<g clip-path="url(#u{i})">'+''.join(P(p,up or f'url(#gu{i})') for p in paths)+f'</g><g clip-path="url(#l{i})">'+''.join(P(p,lo or f'url(#gl{i})') for p in paths)+'</g>'
    return d,b
def half(cx,hy,r,fill):return f'<path fill="{fill}" d="M{cx-r:.2f} {hy}A{r} {r} 0 0 1 {cx+r:.2f} {hy}Z"/>'
def B_icon(up=None,lo=None,sun='url(#sb)',line='#f6cf92'):
    s=430;x=256-.5285*s;y=256+.366*s;hy=y-.386*s
    p=text(SER,'日',s,x,y)[0][0][1]
    d,b=split([p],hy,0,512,60,460,'b',0,up,lo)
    r=.150*s;cx=x+.507*s
    return d+grad('sb',hy-r,hy,[(0,'#f7c67c'),(1,'#df6a2e')]),b+half(cx,hy-.014*s,r,sun)+f'<rect x="36" y="{hy-7:.2f}" width="440" height="14" fill="{line}"/>'
def B2(up=None,lo=None,sun='url(#sb)',line='#f6cf92'):
    s=440;x=256-.5*s;y=256+.375*s;o=text(SER,'暉',s,x,y)[0][0];bb=o[2];hy=y-.386*s
    d,b=split([o[1]],hy,0,512,bb[1],bb[3],'b2',0,up,lo)
    return d,b+f'<rect x="26" y="{hy-4:.1f}" width="460" height="8" fill="{line}"/>'
d,b=B2();marks['b']=svg('0 0 512 512',b,d)
# ---------- C gunsight: sun disc, negative centre triangle = A
N=json.load(open(D+'mech.json'))['1']
def C_icon(sun='url(#sc)',dark=BG,lit='#e9945a',eye='#ff3b22',ring='#eadfc6'):
    cx=cy=256;R=186;x0,y0,x1,y1=N['bb'];k=348/(x1-x0);hy=356
    o=f'<circle cx="{cx}" cy="{cy}" r="{R}" fill="{sun}"/>'
    h=math.sqrt(R*R-(hy-10-cy)**2);h2=h
    o+=f'<path fill="{dark}" d="M{cx-h:.2f} {hy-10}A{R} {R} 0 0 0 {cx+h:.2f} {hy-10}Z"/>'
    tx=cx-(x0+x1)/2*k;ty=hy+6-y1*k
    o+=f'<g transform="translate({tx:.2f} {ty:.2f}) scale({k:.5f})">'+E(N['sil'],dark)+(E(N['lit'],lit) if lit else '')
    if eye:o+=f'<circle cx="{N["eye"][0]}" cy="{N["eye"][1]}" r="15" fill="{eye}"/><circle cx="{N["eye"][0]+34}" cy="{N["eye"][1]}" r="15" fill="{eye}"/>'
    o+='</g>'
    def tri(x,s,w):return f'<path fill="none" stroke="{ring}" stroke-width="{w}" stroke-linejoin="miter" d="M{x} {376}L{x+s*.6:.1f} {376+s}L{x-s*.6:.1f} {376+s}Z"/>'
    o+=tri(cx,40,6)
    for dx in(46,84):o+=tri(cx+dx,19,4)+tri(cx-dx,19,4)
    o+=f'<circle cx="{cx}" cy="{cy}" r="{R+12}" fill="none" stroke="{ring}" stroke-width="7"/>'
    for a in range(0,360,10):
        if 130<a<230:continue
        L=22 if a%30==0 else 11;w=5 if a%30==0 else 3.5;q=math.radians(a);r0=R+20
        o+=f'<path stroke="{ring}" stroke-width="{w}" d="M{cx+r0*math.sin(q):.2f} {cy-r0*math.cos(q):.2f}L{cx+(r0+L)*math.sin(q):.2f} {cy-(r0+L)*math.cos(q):.2f}"/>'
    return grad('sc',cy-R,hy,SUN),o
N['eye']=(607,527)
d,b=C_icon();marks['c']=svg('0 0 512 512',b,d)
# ---------- D blackletter A with sinking sun
def D_icon(up=None,lo=None,sun='url(#sd)'):
    s=400;o,_=text(UNI,'A',s,0,0);b0=o[0][2];x=256-(b0[0]+b0[2])/2;y=256-(b0[1]+b0[3])/2
    o,_=text(UNI,'A',s,x,y);bb=o[0][2];hy=256+60
    d,b=split([o[0][1]],hy,0,512,bb[1],bb[3],'d',4,up,lo)
    R=196;disc=f'<path fill="{sun}" d="M{256-R} {hy-4}A{R} {R} 0 0 1 {256+R} {hy-4}Z"/>'
    return d+grad('sd',hy-R,hy,[(0,'#c65a2c'),(1,'#6e2616')]),disc+f'<g stroke="{BG}" stroke-width="18" stroke-linejoin="round">{P(o[0][1],BG)}</g>'+b
d,b=D_icon();marks['d']=svg('0 0 512 512',b,d)
for k,v in marks.items():open(D+f'mark-{k}.svg','w').write(v)
# ---------- lockups (transparent, 1400 wide)
def lockB(ch='往日餘暉',size=300,bar=True):
    y=330;x=60;o,w=text(SER,ch,size,x,y,10);hy=y-.386*size;sb=o[1][2]
    x0=o[0][2][0];x1=o[-1][2][2]
    d,b=split([p for _,p,_ in o],hy,0,w+120,y-.86*size,y+.1*size,'k',0)
    r=.150*size;cx=(60+size+10)+.507*size
    ln=f'<rect x="{sb[0]-46:.1f}" y="{hy-4.5:.2f}" width="{sb[2]-sb[0]+80:.1f}" height="9" fill="#f6cf92"/>'
    lx=(x0+x1)/2;la,lw=latin(lx,y+118,62,44,'#c9a878')
    return svg(f'0 0 {w+60:.0f} 480',b+half(cx,hy-.014*size,r,'url(#kk)')+ln+la,d+grad('kk',hy-r,hy,[(0,'#f7c67c'),(1,'#df6a2e')]))
locks['b']=lockB()
def plain(size,x,y,track,fill,f=SER):
    o,w=text(f,'往日餘暉',size,x,y,track);return ''.join(P(p,fill) for _,p,_ in o),o[0][2][0],o[-1][2][2]
def side(mark_defs,mark_body,i,ms=.86):
    t,x0,x1=plain(210,500,280,14,BONE);la,lw=latin((x0+x1)/2,378,50,(x1-x0-318)/7,'#c9a878')
    # fit latin to exact width
    return svg(f'0 0 {x1+50:.0f} 480',f'<g transform="translate(10 0) scale(.9375)">{mark_body}</g>'+t+la,mark_defs)
locks['a']=side(grad('s',50,392,SUN),A(),'a')
d,b=C_icon();locks['c']=side(d,b,'c')
def lockD():
    s=330;o,w=text(UNI,'Abendrot',s,40,300,4);x0=o[0][2][0];x1=max(q[2][2] for q in o);hy=300-.27*s
    d,b=split([p for _,p,_ in o],hy,0,x1+60,300-.8*s,300+.12*s,'q',2.5)
    t,a,c=plain(92,0,0,70,'#d9bd8d',SEM);dx=(x0+x1)/2-(a+c)/2
    return svg(f'0 0 {x1+40:.0f} 480',b+f'<g transform="translate({dx:.1f} 440)">{t}</g>',d)
locks['d']=lockD()
def lockA(ch='往日餘暉',size=300):
    y=760;x=50;o,w=text(SER,ch,size,x,y,10);hy=y-.386*size;sb=o[1][2]
    x0=o[0][2][0];x1=o[-1][2][2];lx=(x0+x1)/2;d,b=split([p for _,p,_ in o],hy,0,w+100,y-.86*size,y+.1*size,'k',0)
    r=.150*size;cx=(50+size+10)+.507*size
    R=300;cy=330;foot=496
    disc=f'<circle cx="{lx}" cy="{cy}" r="{R}" fill="url(#ka)"/>'
    m=mech(.312,lx-6,foot,BG,'#eda45c')
    g=''.join(P(p,BG) for _,p,_ in o)
    # dark ground under the feet: hill silhouette clipped to the disc
    gy=foot-4;gd=f'<clipPath id="cd"><circle cx="{lx}" cy="{cy}" r="{R+1}"/></clipPath>'
    hill='<g clip-path="url(#cd)">'+ridge(gy,BG,lx-R,lx+R,700)+'</g>'
    back=f'<g stroke="{BG}" stroke-width="26" stroke-linejoin="round">{g}</g>'
    ln=f'<rect x="{sb[0]-46:.1f}" y="{hy-4.5:.2f}" width="{sb[2]-sb[0]+80:.1f}" height="9" fill="#f6cf92"/>'
    la,_=latin(lx,y+112,60,44,'#c9a878')
    return svg(f'0 0 {w+50:.0f} 890',disc+m+hill+back+b+half(cx,hy-.014*size,r,'url(#kk)')+ln+la,d+gd+grad('ka',cy-R,gy,SUN)+grad('kk',hy-r,hy,[(0,'#f7c67c'),(1,'#df6a2e')]))
locks['a']=lockA()
for k,v in locks.items():open(D+f'lock-{k}.svg','w').write(v)
h=f'<body style="margin:0;background:{BG};color:#999;font:16px sans-serif"><div style="display:grid;grid-template-columns:380px 1fr;gap:10px;align-items:center">'
for k in 'abcd':h+=f'<img src="mark-{k}.svg" width=370 height=370><img src="lock-{k}.svg" style="height:330px">'
open(D+'prev.html','w').write(h)
# ---- stacked C, tuned A, mono, boards
def lockC():
    d,b=C_icon();t,x0,x1=plain(230,0,0,16,BONE);lx=(x0+x1)/2;W=x1-x0;la,_=latin(lx,96,48,(W-330)/9,'#c9a878')
    return svg(f'0 0 {W+60:.0f} 850',f'<g transform="translate({(W+60)/2-250:.1f} 0) scale(.977)">{b}</g><g transform="translate({30-x0:.1f} 725)">{t}{la}</g>',d)
locks['c']=lockC();open(D+'lock-c.svg','w').write(locks['c'])
def mono(k,fg,bg):
    if k=='a':return svg('0 0 512 512',A(bg,fg,fg))
    if k=='b':d,b=B2(fg,fg,fg,fg);return svg('0 0 512 512',b,d)
    if k=='c':d,b=C_icon(fg,bg,fg,bg,fg);return svg('0 0 512 512',b,d)
    d,b=D_icon(fg,fg,fg);return svg('0 0 512 512',b.replace(f'fill="{BG}"',f'fill="{bg}"').replace(f'stroke="{BG}"',f'stroke="{bg}"'),d)
for k in 'abcd':
    open(D+f'mono-{k}-b.svg','w').write(mono(k,'#111','#fff'));open(D+f'mono-{k}-w.svg','w').write(mono(k,'#fff','#111'))
INF={'a':('甲','殘陽鐵鷺','座機站在沉落的夕陽前，剪影直接取自遊戲裡的鐵鷺模型'),'b':('乙','沉日','「日」字中間那一橫是地平線，太陽正沉下去，光只剩上半截'),
'c':('丙','瞄準鏡中的敵影','從戰車瞄準鏡看出去，掘墓者擋在夕陽前，紅色感測眼盯著你'),'d':('丁','德文哥德體','用老式德文哥德體寫 Abendrot，被地平線切成明暗兩半')}
F0='<svg width=0 height=0 style="position:absolute"><filter id="w" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".09 .13" numOctaves="4" seed="8" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -11 6.9" result="m"/><feComposite in="SourceGraphic" in2="m" operator="in" result="c"/><feTurbulence type="fractalNoise" baseFrequency=".8" numOctaves="2" seed="3"/><feColorMatrix type="matrix" values="0 0 0 0 .05  0 0 0 0 .03  0 0 0 0 .02  0 0 0 1.5 -.62" result="g"/><feComposite in="g" in2="c" operator="in" result="g2"/><feMerge><feMergeNode in="c"/><feMergeNode in="g2"/></feMerge></filter></svg>'
CSS=f'''<meta charset=utf8><style>@font-face{{font-family:S;src:url(/tmp/logo/fonts/NotoSerifTC%255Bwght%255D.ttf);font-weight:200 900}}*{{box-sizing:border-box;margin:0}}body{{width:1080px;background:#1b1815;color:{BONE};font-family:S}}
.ic{{background:radial-gradient(circle at 50% 40%,#2a221c,#0e0c0b);border-radius:22%;display:grid;place-items:center;overflow:hidden;flex:none}}.ic img{{width:92%}}.t{{position:relative;width:1080px;height:499px;background:url(title_blank.png) 0 0/1080px auto}}
.t img{{position:absolute;object-fit:contain;object-position:50% 100%;filter:drop-shadow(0 2px 5px #000)}}.r{{display:flex;gap:26px;align-items:center}}small{{font-size:22px;color:#a8967a}}</style>'''+F0
def ic(k,s):return f'<div class=ic style="width:{s}px;height:{s}px"><img src="mark-{k}.svg"></div>'
for k,(n,t,i) in INF.items():
    y=dict(a=(8,232),b=(60,176),c=(8,232),d=(48,188))[k]
    h=CSS+f'''<div style="padding:34px 44px 26px"><div style="font-size:50px;font-weight:800">{n}　{t}</div><div style="font-size:25px;color:#c9b594;margin-top:6px">{i}</div></div>
<div class=t><img src="lock-{k}.svg" style="left:95px;width:318px;top:{y[0]}px;height:{y[1]}px"></div>
<div style="padding:34px 44px"><div class=r style="justify-content:space-between">{ic(k,330)}<div style="width:620px"><small>圖示縮小後的樣子</small><div class=r style="margin:12px 0 22px">{ic(k,144)}{ic(k,96)}{ic(k,72)}{ic(k,48)}</div>
<small>單色（印刷、浮水印）</small><div class=r style="margin-top:12px"><div style="background:#fff;padding:10px"><img src="mono-{k}-b.svg" width=120 height=120 style="display:block"></div><div style="background:#111;padding:10px"><img src="mono-{k}-w.svg" width=120 height=120 style="display:block"></div></div></div></div></div>'''
    open(D+f'board-{k}.html','w').write(h)
h=CSS+'<div style="display:grid;grid-template-columns:1fr 1fr;gap:2px;background:#3a3028">'
for k,(n,t,_) in INF.items():h+=f'<div style="background:#12100e;height:520px;padding:22px 26px;position:relative"><div style="font-size:32px;font-weight:700">{n}　{t}</div><img src="lock-{k}.svg" style="position:absolute;left:30px;top:84px;width:478px;height:400px;object-fit:contain"></div>'
open(D+'over.html','w').write(h+'</div>')
