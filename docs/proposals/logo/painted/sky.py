import numpy as np,cv2
rng=np.random.default_rng(11);W,H=2400,2000
def fbm(w,h,sx,sy,o=6,seed=0,p=.55):
    r=np.random.default_rng(seed);a=np.zeros((h,w),np.float32);amp=1;t=0
    for i in range(o):
        g=r.random((int(sy*2**i)+3,int(sx*2**i)+3)).astype(np.float32);a+=amp*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC);t+=amp;amp*=p
    return a/t
ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
Y,X=np.mgrid[0:H,0:W].astype(np.float32);hor=1630;sx,sy=1480,1050
C=lambda h:np.array([int(h[i:i+2],16)/255 for i in(1,3,5)],np.float32)
def mix(a,b,t):return a*(1-t[...,None])+b*t[...,None]
t=np.clip(Y/hor,0,1);im=mix(C('#1a1d26'),C('#4a3a3c'),ss(.15,.7,t));im=mix(im,C('#b8572a'),ss(.45,.95,t));im=mix(im,C('#e08a3c'),ss(.8,1.05,t)*.7)
d=np.hypot((X-sx),(Y-sy)*1.0);im=im+C('#ff9a45')*np.exp(-(d/520)**1.3)[...,None]*.75+C('#ffd08a')*np.exp(-(d/210)**2)[...,None]*.45
im=mix(im,C('#fff0c8'),1-ss(222,232,d))
# clouds: warped streaks
w1=fbm(W,H,3,5,5,3);n=fbm(W,H,3,11,8,5,.6);n=cv2.remap(n,X+(w1-.5)*420,Y+(w1-.5)*160,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
den=ss(.47,.66,n+.12*(1-t)-.05*np.exp(-(d/260)**2))
lit=np.clip((cv2.GaussianBlur(n,(0,0),14)-np.roll(cv2.GaussianBlur(n,(0,0),14),-26,0))*9+.35,0,1)*np.exp(-(d/760)**1.4)
cl=mix(C('#17171d'),C('#4b2f2b'),ss(.2,1,t));cl=mix(cl,C('#f0823a'),np.clip(lit*1.5,0,1));im=mix(im,cl,den*.93)
# smoke columns
for x0,k,seed,wd in((520,.55,21,60),(1880,-.35,22,85),(2140,-.5,23,50)):
    h=np.clip((hor-Y)/hor,0,1);cx=x0+k*900*h**1.5+(fbm(W,H,2,7,4,seed)-.5)*260*h;q=fbm(W,H,14,16,5,seed+9)
    m=ss(1.15,.1,np.abs(X-cx)/(wd*(.5+4*h)))*ss(.28,.62,q+.18)*(Y<hor)*ss(1.05,.35,h)
    im=mix(im,mix(C('#120f11'),C('#5a3024'),ss(.25,0,h)),m*.9)
    im+=C('#ff7a26')*(np.exp(-((X-x0)/90)**2-((Y-hor)/55)**2)*1.2)[...,None]
# skyline layers
def poly(im,pts,c,a=1.):
    m=np.zeros((H,W),np.uint8);cv2.fillPoly(m,[np.array(pts,np.int32)],255,cv2.LINE_AA);return mix(im,c,m.astype(np.float32)/255*a)
def ruins(im,c,base,sc,seed,n,skip=None):
    r=np.random.default_rng(seed);x=-40
    while x<W+50:
        w=int(r.uniform(35,190)*sc);h=int(r.uniform(18,95)*sc*(1.7 if r.random()<.15 else 1))
        if skip and skip[0]<x<skip[1]:x+=w;continue
        top=[(x,base),(x,base-h)]
        if r.random()<.22:top+=[(x+w*.3,base-h-int(22*sc)),(x+w*.45,base-h*.7),(x+w*.7,base-h*.9),(x+w,base-h*.45)]
        else:
            k=int(r.integers(5,12))
            for j in range(1,k):top.append((x+w*j/k,base-h*(r.uniform(.45,1.05))))
            top.append((x+w,base-h*r.uniform(.3,.9)))
        top.append((x+w,base));im=poly(im,top,c)
        for a in range(2):
            for b in range(2):
                if r.random()<.5 and h>62*sc:
                    wx=x+w*(.2+.4*a);wy=base-h*(.65-.35*b);im=poly(im,[(wx,wy),(wx+w*.14,wy),(wx+w*.14,wy+h*.16),(wx,wy+h*.16)],C('#d0692f'),.75)
        x+=w+int(r.uniform(0,90)*sc)
    return im
im=ruins(im,C('#7a4030'),hor,.75,4,20)
im=mix(im,C('#c8662f'),np.exp(-((Y-hor)/90)**2)*.4)
im=ruins(im,C('#4a2a26'),hor+14,1.05,8,20)
# church
c=C('#2a1a1c');b=hor+16;x=610;im=poly(im,[(x,b),(x,b-330),(x+12,b-345),(x+42,b-470),(x+70,b-350),(x+84,b-335),(x+84,b)],c)
im=poly(im,[(x+84,b),(x+84,b-150),(x+120,b-210),(x+150,b-170),(x+190,b-190),(x+215,b-120),(x+260,b-140),(x+275,b-60),(x+330,b-70),(x+330,b)],c)
for wx,wy,ww,wh in((x+30,b-300,24,64),(x+30,b-190,24,54),(x+112,b-120,20,56),(x+160,b-118,20,56)):
    im=poly(im,[(wx,wy+wh),(wx,wy+ww*.6),(wx+ww/2,wy),(wx+ww,wy+ww*.6),(wx+ww,wy+wh)],C('#c9662f'),.85)
im=np.where((Y>hor+12)[...,None],C('#2a1a18'),im)
im=mix(im,C('#a8572f'),np.exp(-((Y-hor)/120)**2)*.35);g=cv2.GaussianBlur(im,(0,0),2.2);im=np.clip(g+np.random.default_rng(1).normal(0,.004,im.shape).astype(np.float32),0,1);cv2.imwrite('sky.png',(im[...,::-1]*255).astype(np.uint8))
