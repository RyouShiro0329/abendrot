import numpy as np,cv2,math,sys
from PIL import Image,ImageDraw,ImageFont
exec(open('/tmp/logo/work/sky.py').read().split("Y,X=np.mgrid")[0]);mix=lambda a,b,t:a*(1-t[...,None])+b*t[...,None];G=lambda i,s:cv2.GaussianBlur(i,(0,0),s)
A0=np.load('A.npy');S0=1400
OX,OY=100,60;CW,CH=1600,1660
Y,X=np.mgrid[0:CH,0:CW].astype(np.float32)
def pad(i,v=0):
    o=np.full((CH,CW)+i.shape[2:],v,np.float32);o[OY:OY+S0,OX:OX+S0]=i[:CH-OY];return o
A=pad(A0);cx,cy,R=800,745,545
def font(f,sz,w=None):
    F=ImageFont.truetype('/tmp/logo/fonts/'+f,sz)
    if w:F.set_variation_by_axes([w])
    return F
def lay(txt,F,xc,y,track=0,fat=0):
    im=Image.new('L',(CW,CH));d=ImageDraw.Draw(im);ws=[F.getlength(c) for c in txt];x=xc-(sum(ws)+track*(len(txt)-1))/2
    for c,w in zip(txt,ws):d.text((x,y),c,font=F,fill=255,stroke_width=fat,stroke_fill=255);x+=w+track
    return np.asarray(im).astype(np.float32)/255
def rough(m,a,s,sd,sf=.8):
    q=cv2.remap(m,X+(fbm(CW,CH,s,s,4,sd)-.5)*a,Y+(fbm(CW,CH,s,s,4,sd+1)-.5)*a,cv2.INTER_LINEAR);return ss(.5-.22,.5+.22,G(q,sf))
def make(kind,art,title='yuji'):
    P=pad(cv2.imread(art)[...,::-1].astype(np.float32)/255,.1);ink=kind=='ink';RY=CH
    d=np.hypot(X-cx,Y-cy);th=np.arctan2(Y-cy,X-cx);wb=(fbm(CW,CH,9,9,5,31)-.5)
    dd=d+wb*(26 if ink else 14);disc=ss(R+2,R-2,dd)
    out=np.zeros((CH,CW,3),np.float32);al=np.zeros((CH,CW),np.float32)
    vig=1-(.0 if ink else .55)*ss(R-190,R,d);out=mix(out,P*vig[...,None],disc);al=np.maximum(al,disc)
    bone=np.array([.90,.84,.70],np.float32) if not ink else np.array([.10,.08,.08],np.float32)
    # ring
    st=fbm(CW,CH,30,30,5,33)
    if ink:
        for r0,w in((R+8,5),(R+36,2.6)):k=ss(w+1.2,w-1.2,np.abs(d-r0+wb*9)+(st-.5)*4);out=mix(out,np.array([.88,.82,.70],np.float32),k);al=np.maximum(al,k)
        tick_c=np.array([.88,.82,.70],np.float32);rt=R+36
    else:
        W=44;k=ss(W/2+1.5,W/2-1.5,np.abs(d-(R+W/2-4)+wb*5));u=np.clip((d-R+4)/W,0,1);lt=.5+.5*np.cos(th+2.3)
        met=(.10+.34*np.exp(-((u-.32)/.17)**2)*(.35+lt)+.12*np.exp(-((u-.86)/.1)**2)*(1-lt)+(st-.5)*.16);col=np.clip(met,0,1)[...,None]*np.array([1.05,1.0,.95],np.float32)
        warm=np.exp(-((th+1.0)/.75)**2);col+=warm[...,None]*np.exp(-((u-.18)/.2)**2)[...,None]*np.array([.75,.34,.10],np.float32)
        col=mix(col,np.array([.30,.15,.08],np.float32),ss(.58,.72,st)*.6);out=mix(out,np.clip(col,0,1),k);al=np.maximum(al,k)
        gr=ss(3,1,np.abs(d-(R+2)+wb*4));out=mix(out,np.array([.02,.02,.02],np.float32),gr*.8);tick_c=bone;rt=R+44
    t=Image.new('L',(CW,CH));D=ImageDraw.Draw(t)
    for a in range(-180,180,10):
        if 25<a<155:continue
        L=40 if a%30==0 else 20;w=9 if a%30==0 else 6;q=math.radians(a);r0=rt+12
        D.line([(cx+r0*math.cos(q),cy+r0*math.sin(q)),(cx+(r0+L)*math.cos(q),cy+(r0+L)*math.sin(q))],fill=255,width=w)
    t=rough(np.asarray(t).astype(np.float32)/255,7,24,41)*(.65+.35*ss(.3,.5,st));out=mix(out,tick_c,t);al=np.maximum(al,t)
    # legs break out in front of the ring
    pop=A*ss(R-60,R-20,d);pop*=(Y>640);sh=G(np.roll(pop,(8,-8),(0,1)),9)*al*(1-pop);out=out*(1-.6*sh)[...,None];out=mix(out,P,pop);al=np.maximum(al,pop)
    # reticle triangles
    t=Image.new('L',(CW,CH));D=ImageDraw.Draw(t);by=1062
    def tri(x,s,w):D.line([(x-s*.55,by+s),(x,by),(x+s*.55,by+s),(x-s*.55,by+s),(x,by)],fill=255,width=w,joint='curve')
    tri(cx,86,9)
    for dx in(92,162):tri(cx-dx,44,7);tri(cx+dx,44,7)
    t=rough(np.asarray(t).astype(np.float32)/255,6,24,51)*(.7+.3*ss(.35,.5,st))*(1-A);out=mix(out,np.array([.95,.88,.70],np.float32) if not ink else np.array([.09,.07,.07],np.float32),t*.92)
    # title
    if title=='yuji':T=lay('往日餘暉',font('YujiBoku-Regular.ttf',376),cx,1028,-6,7)
    else:T=lay('往日餘暉',font('NotoSerifTC%5Bwght%5D.ttf',360,900),cx,1078,6,0)
    ys=np.where(T.max(1)>.5)[0];y0,y1=ys[0],ys[-1]
    T=rough(T,13 if title=='yuji' else 9,34,61)
    fib=fbm(CW,CH,9,130,3,71)*.6+fbm(CW,CH,120,120,3,72)*.4
    dry=ss(.60,.68,fib)*.8*ss(.45,.62,fbm(CW,CH,7,7,3,74))
    halo=ss(.10,.55,G(T,17)*1.9+wb*.35);hc=np.array([.055,.042,.04],np.float32)
    out=mix(out,hc,halo*.94);al=np.maximum(al,halo*.94)
    u=np.clip((Y-y0)/(y1-y0),0,1);c=mix(np.array([1,.93,.76],np.float32),np.array([.96,.66,.32],np.float32),ss(.05,.5,u));c=mix(c,np.array([.70,.22,.10],np.float32),ss(.45,1,u))
    if ink:c=np.broadcast_to(np.array([.92,.86,.73],np.float32),out.shape)*(1-.10*u[...,None])
    c=c*(1+(fib-.5)*.75)[...,None]
    hl=np.clip(T-np.roll(G(T,1.5),(5,3),(0,1)),0,1);c=np.clip(c+(0 if ink else 1)*hl[...,None]*np.array([.35,.3,.2],np.float32),0,1)
    out=mix(out,c,T*(1-dry*.85))
    if ink: # red strike of dusk through the title base
        pass
    L=lay('ABENDROT',font('Cinzel%5Bwght%5D.ttf',66,700),cx,y1+22,34,1);L=rough(L,5,60,81,.6)
    h2=ss(.1,.6,G(L,9)*2.2);out=mix(out,hc,h2*.9*(1-T));al=np.maximum(al,h2*.9)
    out=mix(out,np.array([.86,.66,.40],np.float32) if not ink else np.array([.80,.20,.12],np.float32),L*(1-ss(.62,.72,fib)*.6))
    o=np.dstack([np.clip(out/np.maximum(al,1e-3)[...,None] if False else out,0,1),np.clip(al,0,1)]);print(kind,title,y0,y1)
    # un-premultiply (canvas started black)
    o[...,:3]=np.clip(o[...,:3]/np.maximum(o[...,3:],.02),0,1);im=Image.fromarray((o*255).astype(np.uint8));bb=im.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox();return im.crop(bb)
def icon(art,ink):
    a=cv2.imread(art)[...,::-1].astype(np.float32)/255;x0,y0,w=395,215,760;q=cv2.resize(a[y0:y0+w,x0:x0+w],(1024,1024),interpolation=cv2.INTER_CUBIC)
    yy,xx=np.mgrid[0:1024,0:1024].astype(np.float32);d=np.hypot(xx-512,yy-512);w_=(fbm(1024,1024,9,9,5,31)-.5)
    if not ink:q=q*(1-.75*ss(400,640,d))[...,None]
    c=np.array([.92,.86,.70],np.float32) if not ink else np.array([.09,.07,.07],np.float32)
    k=ss(9,6,np.abs(d-440+w_*10))
    t=Image.new('L',(1024,1024));D=ImageDraw.Draw(t)
    for an in range(0,360,30):
        z=math.radians(an);D.line([(512+(385 if an%90==0 else 405)*math.cos(z),512+(385 if an%90==0 else 405)*math.sin(z)),(512+440*math.cos(z),512+440*math.sin(z))],fill=255,width=13)
    k=np.maximum(k,np.asarray(t)/255.);q=mix(q,c,(k*.9).astype(np.float32));return Image.fromarray((np.clip(q,0,1)*255).astype(np.uint8))
if __name__=='__main__':
    for k,a in(('paint','painted.png'),('ink','inked.png')):
        icon(a,k=='ink').save(f'icon-{k}.png')
        for t in('yuji','serif'):make(k,a,t).save(f'logo-{k}-{t}.png')
    W=Image.new('RGB',(2000,2120),(14,14,15));
    for i,k in enumerate(('paint','ink')):
        for j,t in enumerate(('yuji','serif')):
            q=Image.open(f'logo-{k}-{t}.png');q.thumbnail((980,1040));W.paste(q,(i*1000+10,j*1060+10),q)
    W.save('chk.png')
