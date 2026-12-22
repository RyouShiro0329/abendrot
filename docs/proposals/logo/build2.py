exec(open('/tmp/logo/work/build.py').read())
M2=json.load(open(D+'mech2.json'));GOT=font('NotoSansTC%5Bwght%5D.ttf',900);GOM=font('NotoSansTC%5Bwght%5D.ttf',500);DEL=font('DelaGothicOne-Regular.ttf');STC=font('BigShouldersStencil%5Bopsz,wght%5D.ttf') if 0 else font('StardosStencil-Bold.ttf')
m2={};l2={};mo={}
def rad(i,cx,cy,r,stops):return f'<radialGradient id="{i}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}">'+''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in stops)+'</radialGradient>'
def line(f,s,size,y,track,fill,W,cx=None):
    o,w=text(f,s,size,0,0,track);x0=o[0][2][0];x1=o[-1][2][2];dx=(cx or W/2)-(x0+x1)/2
    return f'<g transform="translate({dx:.1f} {y})">'+''.join(P(p,fill) for _,p,_ in o)+'</g>',x1-x0,o,dx
def put(k,s,x,y,dark,lit):
    v=M2[k];return f'<g transform="translate({x} {y}) scale({s})">'+(E(v['sil'],dark) if dark else '')+(E(v['lit'],lit) if lit else '')+'</g>'
def fcen(s,cx,foot):b=M2['f']['bb'];return cx-(b[0]+b[2])/2*s,foot-b[3]*s
# e: stencil unit insignia
def e_icon(w='#e4dcc6',bg='#4a4c3a'):
    x,y=fcen(.262,256,412)
    o=f'<path fill="{w}" fill-rule="evenodd" d="M256 24L452 92V286C452 392 366 452 256 492C146 452 60 392 60 286V92ZM256 45L80 106V286C80 380 160 434 256 470C352 434 432 380 432 286V106Z"/>'
    for r in((246,14,20,44),(246,455,20,50),(48,230,46,16),(418,230,46,16)):o+=f'<rect x="{r[0]}" y="{r[1]}" width="{r[2]}" height="{r[3]}" fill="{bg}"/>'
    o+=put('f',.262,round(x,1),round(y,1),None,w)
    return '',o
def lock_e():
    W=1240;d,b=e_icon('#e4dcc6','#0b0c0c');t,w,o,dx=line(GOT,'往日餘暉',255,745,18,'#e4dcc6',W)
    br=''
    for _,_,bb in o:
        c=dx+(bb[0]+bb[2])/2;br+=''
    y=745-.41*255;br=''
    la,*_=line(STC,'ABENDROT',74,850,40,'#c9b98f',W)
    return svg(f'0 0 {W} 880',f'<g transform="translate(372 0) scale(.97)">{b}</g>'+t+br+la,d)
# f: hurricane lantern, one flame
def f_icon(c='#d9b478',fl='url(#ff)',glow=True,dk='#12100e'):
    d=rad('fg',256,300,190,[(0,'#f0a04a'),(.35,'#9c4a1e'),(1,'#12100e')])+grad('ff',228,356,[(0,'#fff3cf'),(.55,'#f7b45a'),(1,'#d2521f')])
    o=''
    # globe
    o+=f'<path fill="{"url(#fg)" if glow else dk}" stroke="{c}" stroke-width="11" d="M212 206C160 246 160 330 206 376H306C352 330 352 246 300 206Z"/>'
    o+=f'<path fill="{fl}" d="M256 218C262 258 296 282 292 322C290 350 274 364 256 364C238 364 222 350 220 322C218 296 246 270 256 218Z"/>'
    # guard wires
    o+=f'<path fill="none" stroke="{c}" stroke-width="6" d="M178 262Q256 318 334 262M178 322Q256 372 334 322"/>'
    # cap, chimney, tank, frame tubes, bail
    o+=f'<path fill="{c}" d="M200 206L212 180H300L312 206ZM222 174V136H290V174ZM196 130L228 102H284L316 130ZM194 382H318L326 402H186ZM166 408H346L362 462H150Z"/>'
    o+=f'<path fill="none" stroke="{c}" stroke-width="15" stroke-linecap="round" d="M214 154H168C142 154 134 172 134 196V372C134 400 150 416 172 422M298 154H344C370 154 378 172 378 196V372C378 400 362 416 340 422"/>'
    o+=f'<path fill="none" stroke="{c}" stroke-width="8" d="M222 104C206 36 306 36 290 104"/>'
    return d,o
def lock_f():
    W=1240;d,b=f_icon();cx=620
    d+=rad('ft',cx,480,640,[(0,'#fff0cc'),(.35,'#f0b566'),(.7,'#9c5a34'),(1,'#4a3228')])
    o,w=text(SER,'往日餘暉',290,0,0,8);x0=o[0][2][0];x1=o[-1][2][2];dx=cx-(x0+x1)/2;o,_=text(SER,'往日餘暉',290,dx,740,8)
    la,*_=line(CIN,'ABENDROT',56,848,44,'#c08a52',W)
    return svg(f'0 0 {W} 880',f'<g transform="translate(365 -20) scale(1)">{b}</g>'+''.join(P(p,'url(#ft)') for _,p,_ in o)+la,d)
# g: sensor dome whose red lens is the setting sun
def g_icon(dome='url(#gd)',red='url(#gr)',ln='#b8b2a4',hole='#0c0b0b'):
    d=rad('gr',256,330,104,[(0,'#ffb27a'),(.3,'#ff4a2a'),(1,'#a3130d')])+rad('gd',256,350,211,[(0,'#7a1a12'),(.57,'#6a231a'),(.66,'#37302f'),(.93,'#46474b'),(.97,'#8d8e90'),(1,'#a9a8a4')])
    hy=350
    o=f'<path fill="{dome}" d="M46 {hy}A210 210 0 0 1 466 {hy}Z"/>'
    o+=f'<path fill="{hole}" d="M136 {hy}A120 120 0 0 1 376 {hy}Z"/>'
    o+=f'<path fill="{red}" d="M160 {hy}A96 96 0 0 1 352 {hy}Z" transform="translate(0 0)"/>'
    o+=f'<path fill="{ln}" d="M28 {hy}H484V{hy+18}H28ZM74 {hy+32}H438V{hy+58}H74Z"/>'
    o+=''.join(f'<rect x="{x}" y="{hy+32}" width="7" height="26" fill="{hole}"/>' for x in range(104,430,42))
    return d,o
def lock_g():
    W=1240;d,b=g_icon();t,*_=line(GOT,'往日餘暉',235,735,52,'#d6d1c4',W);la,*_=line(CIN,'ABENDROT',56,845,50,'#e0402a',W)
    return svg(f'0 0 {W} 880',f'<g transform="translate(350 -30) scale(1.06)">{b}</g>'+t+la,d)
# h: morse A = dot (sun) over dash (horizon)
def h_icon(a='#f2b25c',b='#eadfc6'):
    return '',f'<circle cx="256" cy="214" r="96" fill="{a}"/><rect x="64" y="342" width="384" height="58" rx="0" fill="{b}"/>'
MORSE={'A':'.-','B':'-...','E':'.','N':'-.','D':'-..','R':'.-.','O':'---','T':'-'}
def lock_h():
    W=1240;t,w,_,_=line(GOM,'往日餘暉',262,470,40,'#eadfc6',W);u=0;seq=[]
    for ch in 'ABENDROT':
        for s in MORSE[ch]:n=1 if s=='.' else 3;seq.append((u,n));u+=n+1
        u+=2
    u-=3;k=w/u;x=(W-w)/2;o=''
    for a,n in seq:
        o+=f'<circle cx="{x+(a+.5)*k:.1f}" cy="610" r="{k*.5:.1f}" fill="#f2b25c"/>' if n==1 else f'<rect x="{x+a*k:.1f}" y="{610-k*.4:.1f}" width="{n*k:.1f}" height="{k*.8:.1f}" fill="#eadfc6"/>'
    la,*_=line(GOM,'ABENDROT',50,725,(w-330)/7,'#a8967a',W)
    return svg(f'0 170 {W} 580',t+o+la)
# i: propaganda poster
RED='#a5301d';INK='#14100e';PAP='#e8d9b8'
def poster(x,y,s,ex=''):
    return put('l',s,x,y,INK,PAP)
def i_icon(red=RED,pap=PAP,ink=INK):
    s=.262
    return '<clipPath id="ic"><rect width="512" height="512"/></clipPath>',f'<g clip-path="url(#ic)"><rect width="512" height="512" fill="{red}"/><path fill="{ink}" d="M0 452L512 418V512H0Z"/>'+put('l',.29,-34,-56,ink,pap)+'</g>'
def lock_i():
    W=1240;d='<clipPath id="pc"><path d="M150 0H1090V560L150 620Z"/></clipPath>'
    b=f'<g clip-path="url(#pc)"><rect x="150" width="940" height="640" fill="{RED}"/>'+put('l',.47,150,-70,INK,PAP)+'</g>'
    o=[text(DEL,c,270,0,0)[0][0] for c in '往日餘暉'];sx=[1,.8,1,1];wd=[(q[2][2]-q[2][0])*k for q,k in zip(o,sx)];x=620-(sum(wd)+66)/2;t=''
    for q,k,wq in zip(o,sx,wd):t+=f'<g transform="translate({x-q[2][0]*k:.1f} 0) scale({k} 1)">{P(q[1],PAP)}</g>';x+=wq+22
    b+=f'<g transform="translate(0 790) skewY(-3.6)"><g transform="translate(0 36)"><rect x="40" y="-262" width="1160" height="312" fill="{INK}"/>{t}</g></g>'
    la,*_=line(DEL,'ABENDROT',60,0,36,INK,W)
    b+=f'<g transform="translate(0 930) skewY(-3.6)"><g transform="translate(0 36)"><rect x="240" y="-64" width="760" height="82" fill="{RED}"/>{la}</g></g>'
    return svg(f'0 0 {W} 990',b,d)
# j: cartridge case head
def arc(f,s,size,R,a0,step,fill,inv=False):
    o=''
    for i,ch in enumerate(s):
        g,_=text(f,ch,size,0,0);b=g[0][2];a=a0+i*step
        o+=f'<g transform="translate(256 256) rotate({a}) translate({-(b[0]+b[2])/2:.1f} {(-R if not inv else R)})">{P(g[0][1],fill)}</g>'
    return o
def j_icon(mono=None):
    if mono:
        fg,bg=mono;br=rim=face=prim=fg;ink=gr=bg
    else:br='url(#jb)';rim='url(#jr)';face='url(#jf)';prim='url(#jp)';ink='#3d2710';gr='#2a1a0b'
    d=''.join(f'<linearGradient id="{i}" x1="{a}" y1="0" x2="{b}" y2="1">'+''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in st)+'</linearGradient>' for i,a,b,st in(
     ('jr',.1,.9,[(0,'#f3d58d'),(.3,'#a9762f'),(.55,'#6b4517'),(.8,'#c4934a'),(1,'#5a3a14')]),
     ('jf',.2,.8,[(0,'#dcb463'),(.35,'#b98a3e'),(.6,'#8f6528'),(1,'#c29a52')])))+rad('jp',256,256,78,[(0,'#ffd998'),(.3,'#f0803a'),(.75,'#b23a1c'),(1,'#5a1c10')])
    o=f'<circle cx="256" cy="256" r="236" fill="{rim}"/><circle cx="256" cy="256" r="214" fill="{gr}"/><circle cx="256" cy="256" r="207" fill="{face}"/>'
    o+=f'<circle cx="256" cy="256" r="92" fill="{gr}"/><circle cx="256" cy="256" r="84" fill="{prim}"/>'
    o+=f'<path fill="{gr}" d="M190 247H214V265H190ZM298 247H322V265H298Z"/>'
    for off,c in(((1.6,'#f0d596'),(0,ink)) if not mono else ((0,ink),)):
        o+=f'<g transform="translate({off} {off})">'+arc(CIN,'ABENDROT',56,128,-77,22,c)+arc(SER,'暉餘日往',58,170,-50,33.4,c,True)+'</g>'
    return d,o
def lock_j():
    W=1240;d,b=j_icon();d+=grad('jt',480,770,[(0,'#f6dc9c'),(.45,'#c4934a'),(.52,'#7d5420'),(1,'#d9ae62')])
    o,w=text(SER,'往日餘暉',280,0,0,10);dx=620-(o[0][2][0]+o[-1][2][2])/2;o,_=text(SER,'往日餘暉',280,dx,752,10)
    la,*_=line(CIN,'ABENDROT',56,856,44,'#c4a05c',W)
    return svg(f'0 0 {W} 880',f'<g transform="translate(378 0) scale(.945)">{b}</g>'+''.join(P(p,'url(#jt)') for _,p,_ in o)+la,d)
IC=dict(e=e_icon,f=f_icon,g=g_icon,h=h_icon,i=i_icon,j=j_icon);LK=dict(e=lock_e,f=lock_f,g=lock_g,h=lock_h,i=lock_i,j=lock_j)
MO=dict(e=lambda f,b:e_icon(f,b),f=lambda f,b:f_icon(f,f,False,b),g=lambda f,b:g_icon(f,f,f,b),h=lambda f,b:h_icon(f,f),i=lambda f,b:i_icon('#fff','#fff','#111'),j=lambda f,b:j_icon((f,b)))
for k in IC:
    d,b=IC[k]();open(D+f'mark-{k}.svg','w').write(svg('0 0 512 512',b,d));open(D+f'lock-{k}.svg','w').write(LK[k]())
    for n,f,g in(('b','#111','#fff'),('w','#fff','#111')):d,b=MO[k](f,g);open(D+f'mono-{k}-{n}.svg','w').write(svg('0 0 512 512',b,d))
INF2={'e':('戊','裝甲噴漆隊徽','用鏤空模板噴在裝甲上的部隊徽章，中間是鐵鷺正面'),'f':('己','最後一盞燈','標題畫面那盞煤油燈，字由近到遠被火光照亮再暗下去'),
'g':('庚','夕陽是敵人的眼睛','遠看是落日，近看是敵機圓頂感測罩裡的紅色鏡片'),'h':('辛','摩斯電碼的 A','A 的摩斯碼是一點一劃：點是太陽，劃是地平線'),
'i':('壬','戰時宣傳海報','從地面仰望鐵鷺，紅黑米三色版畫風，字最粗最有力'),'j':('癸','砲彈底部','黃銅彈殼底部的刻字，中央底火燒成夕陽的顏色')}
def ic(k,s):
    bg={'e':'background:linear-gradient(160deg,#565944,#3c3e2f)','i':'background:#a5301d'}.get(k,'');w='width:100%' if k=='i' else 'width:86%'
    return f'<div class=ic style="width:{s}px;height:{s}px;{bg}"><img src="mark-{k}.svg" style="{w}"></div>'
for k,(n,t,i) in INF2.items():
    y=dict(h=(66,170),i=(4,224)).get(k,(8,232))
    h=CSS+f'''<div style="padding:34px 44px 26px"><div style="font-size:50px;font-weight:800">{n}　{t}</div><div style="font-size:25px;color:#c9b594;margin-top:6px">{i}</div></div>
<div class=t><img src="lock-{k}.svg" style="left:95px;width:318px;top:{y[0]}px;height:{y[1]}px"></div>
<div style="padding:34px 44px"><div class=r style="justify-content:space-between">{ic(k,330)}<div style="width:620px"><small>圖示縮小後的樣子</small><div class=r style="margin:12px 0 22px">{ic(k,144)}{ic(k,96)}{ic(k,72)}{ic(k,48)}</div>
<small>單色（印刷、浮水印）</small><div class=r style="margin-top:12px"><div style="background:#fff;padding:10px"><img src="mono-{k}-b.svg" width=120 height=120 style="display:block"></div><div style="background:#111;padding:10px"><img src="mono-{k}-w.svg" width=120 height=120 style="display:block"></div></div></div></div></div>'''
    open(D+f'board-{k}.html','w').write(h)
ALL={**{k:v for k,v in INF.items()},**INF2}
h=CSS+'<div style="display:grid;grid-template-columns:1fr 1fr;gap:2px;background:#3a3028">'
for k,(n,t,_) in ALL.items():h+=f'<div style="background:#0e0d0c;height:480px;padding:20px 26px;position:relative"><div style="font-size:32px;font-weight:700">{n}　{t}</div><img src="lock-{k}.svg" style="position:absolute;left:40px;top:78px;width:458px;height:380px;object-fit:contain"></div>'
open(D+'over2.html','w').write(h+'</div>')
