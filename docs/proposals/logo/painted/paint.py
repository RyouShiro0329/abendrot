import numpy as np,cv2,math,time
exec(open('sky.py').read().split("Y,X=np.mgrid")[0]);t0=time.time()
mix=lambda a,b,t:a*(1-t[...,None])+b*t[...,None]
B=cv2.imread('beauty.png')[...,::-1].astype(np.float32)/255;Nn=cv2.imread('pass_n.png',-1).astype(np.float32);Nn/=Nn.max();A=Nn[...,3];Nn=Nn[...,2::-1]
S=B.shape[0];Y,X=np.mgrid[0:S,0:S].astype(np.float32);hsv=lambda i:cv2.cvtColor(i,cv2.COLOR_RGB2HSV)
def sat(i,k):g=(i@np.array([.3,.59,.11],np.float32))[...,None];return np.clip(g+(i-g)*k,0,1)
G=lambda i,s:cv2.GaussianBlur(i,(0,0),s)
# ---- grade
m=sat(np.clip((B-.02)*1.12,0,1),1.15);m=np.clip(m**1.12*1.18,0,1)
bg=sat(np.clip(B*1.05,0,1),1.38)
sunx,suny,R=918,548,168;d=np.hypot(X-sunx,Y-suny)
sky=(Y<985).astype(np.float32);sky=G(sky,3)
bg=bg*(1-.0);disc=ss(R+3,R-5,d)*(1-A)*sky
lum=B@np.array([.3,.59,.11],np.float32);cloud=ss(.62,.38,G(lum,2))
bg=mix(bg,np.array([1,.80,.50],np.float32),disc*(1-cloud*.6))
bg=1-(1-bg)*(1-np.array([1,.42,.12],np.float32)*(np.exp(-(d/330)**1.5)*.62*sky)[...,None])*(1)
low=ss(985,1400,Y);bg=np.where((Y>985)[...,None],np.clip(bg*(1-.62*low)[...,None]*.80,0,1),bg)
bg=bg*(1-.42*ss(420,0,Y))[...,None]
im=mix(bg,m,A)
# atmosphere on far legs + light wrap from the sun
rm=(lum<G(lum,40)-.018)&(Y>860)&(Y<985);rm=G(rm.astype(np.float32),1)*(1-A);im=mix(im,np.array([.20,.09,.07],np.float32),rm*.62)
hz=np.exp(-((Y-960)/70)**2)*(1-.75*A);im=mix(im,np.array([.86,.42,.18],np.float32),hz*.30)
wrap=G((1-A)*np.exp(-(d/420)**1.6),13)*A;im=np.clip(im+wrap[...,None]*np.array([1,.5,.18],np.float32)*.85,0,1)
# eyes
r=cv2.imread('pass_e.png')[...,0].astype(np.float32)/255;r=(r>.4).astype(np.float32);r=G(r,1.1)
im=mix(im,np.array([1,.10,.05],np.float32),np.clip(r*1.1,0,1));core=ss(.80,1.0,G(r,3.2));im=mix(im,np.array([1,.62,.42],np.float32),core*.8)
for s,k in((8,.8),(26,1.5),(80,1.8)):im=1-(1-im)*(1-np.clip(G(r,s)*k,0,1)[...,None]*np.array([1,.05,.02],np.float32))
im=np.clip(im,0,1).astype(np.float32);cv2.imwrite('comp.png',im[...,::-1]*255)
# ---- strokes
def brush(L,W,a,seed):
    r=np.random.default_rng(seed);P=int(math.hypot(L,W))//2+2;yy,xx=np.mgrid[-P:P+1,-P:P+1].astype(np.float32);c,s=math.cos(a),math.sin(a);u=(xx*c+yy*s)/(L/2);v=(-xx*s+yy*c)/(W/2)
    v=v+.18*np.sin(u*2+seed);br=r.random(64).astype(np.float32);tex=np.interp((v+1.3)/2.6*63,np.arange(64),br)
    e=np.clip((1-np.abs(v))*W*.35,0,1)*np.clip((1-u-tex*.55)*3,0,1)*np.clip((1+u-tex*.2)*5,0,1);return e*(.62+.38*tex),P
rng=np.random.default_rng(3)
g=cv2.cvtColor(im,cv2.COLOR_RGB2GRAY);can=mix(np.full_like(im,.1),G(im,30),np.ones_like(g))
det=G(A,4);eye=G(r,14);eye/=eye.max()
layers=[(120,34,40,1.),(70,19,14,1.),(38,10,6,.95),(20,5.5,3,.9),(11,3,1.4,.85)]
NA=20
for li,(L,W,sg,op) in enumerate(layers):
    ref=G(im,sg*.6);gx=cv2.Sobel(G(g,sg*.7),cv2.CV_32F,1,0);gy=cv2.Sobel(G(g,sg*.7),cv2.CV_32F,0,1)
    J=[G(q,sg*2.2) for q in(gx*gx,gy*gy,gx*gy)];th=.5*np.arctan2(2*J[2],J[0]-J[1])+np.pi/2
    brs=[[brush(L*f,W,a*np.pi/NA,z*7+a) for a in range(NA)] for z,f in enumerate((1,.7,1.3))]
    st=W*.62;gy_,gx_=np.meshgrid(np.arange(0,S,st),np.arange(0,S,st),indexing='ij');p=np.stack([gx_.ravel(),gy_.ravel()],1)+rng.uniform(-st/2,st/2,(gx_.size,2));p=np.clip(p,0,S-1).astype(int)
    err=G(np.abs(can-ref).sum(2),max(1,W*.35));hf=G(np.abs(g-G(g,W)),W*.6)
    thr=[0,.05,.05,.055,.06][li];w=[1,1,1,.62+.38*0,0][li]
    keep=(err[p[:,1],p[:,0]]>thr)|((li in(2,3))&(np.abs(p[:,1]-950)<75)&(hf[p[:,1],p[:,0]]>.006))
    if li==3:keep&=(np.abs(p[:,1]-950)<75)|(det[p[:,1],p[:,0]]>.3)|(hf[p[:,1],p[:,0]]>.030)
    if li==4:keep&=(det[p[:,1],p[:,0]]>.5)&(hf[p[:,1],p[:,0]]>.022)
    p=p[keep];rng.shuffle(p)
    for x,y in p:
        a=th[y,x]+rng.normal(0,.16);b,P=brs[rng.integers(3)][int(round(a/np.pi*NA))%NA]
        y0,y1,x0,x1=max(0,y-P),min(S,y+P+1),max(0,x-P),min(S,x+P+1);bb=b[y0-y+P:y1-y+P,x0-x+P:x1-x+P,None]*op
        c=ref[y,x]*(1+rng.normal(0,.045))+rng.normal(0,.012,3);can[y0:y1,x0:x1]=can[y0:y1,x0:x1]*(1-bb)+c.astype(np.float32)*bb
    print(li,len(p),round(time.time()-t0,1))
# line accents (soft dark pencil) from normals
e=sum(np.abs(cv2.Sobel(G(Nn[...,i],1.1),cv2.CV_32F,1,0))+np.abs(cv2.Sobel(G(Nn[...,i],1.1),cv2.CV_32F,0,1)) for i in range(3));e=ss(.55,1.7,e)*A
br=fbm(S,S,60,60,3,9);can=mix(can,np.array([.045,.035,.04],np.float32),np.clip(e*ss(.3,.6,br)*.62,0,1))
# rim light strokes + eye re-emphasis + embers
can=mix(can,im,np.clip(eye*1.1,0,.85))
yy=G(A,2.2);rim=np.clip((yy-np.roll(yy,5,0))*5,0,1)*A*np.exp(-(d/620)**2);can=np.clip(can+(rim*ss(.35,.55,br))[...,None]*np.array([1,.62,.28],np.float32)*.75,0,1)
for i in range(110):
    x,y=rng.uniform(0,S),rng.uniform(250,1250);l=rng.uniform(2,9);a=rng.uniform(-1.1,-.3);k=rng.uniform(.5,1)
    cv2.line(can,(int(x),int(y)),(int(x+l*math.cos(a)),int(y+l*math.sin(a))),(1.0*k,.55*k,.18*k),1 if k<.85 else 2,cv2.LINE_AA)
cv=fbm(S,S,350,350,2,5)-.5;can=np.clip(can*(1+cv[...,None]*.10),0,1);cv2.imwrite('painted.png',can[...,::-1]*255);np.save('A.npy',A)
print(time.time()-t0)
