exec(open('/tmp/logo/work/paint.py').read().split("# ---- strokes")[0])
rng=np.random.default_rng(5)
paper=np.array([.905,.85,.735],np.float32)*(1+(fbm(S,S,5,5,6,1)-.5)[...,None]*.22+(fbm(S,S,300,300,2,2)-.5)[...,None]*.07)
wob=lambda s,a,sd:(fbm(S,S,s,s,3,sd)-.5)*a
g=(m@np.array([.3,.59,.11],np.float32));g=np.clip(g*1.25,0,1)**.72
bgl=(im@np.array([.3,.59,.11],np.float32));T=np.where(A>.5,g,np.clip(bgl*1.15+.18,0,1));T=np.where((A<.5)&(Y>985),np.clip(bgl*1.5+.12,0,1),T);T=G(T,1.2)
# hatching: layered line fields, width driven by tone
def hatch(ang,per,lo,hi,sd,jit=9):
    c,s_=math.cos(ang),math.sin(ang);u=X*c+Y*s_+wob(7,jit*2,sd)+wob(40,2.2,sd+1);ph=np.abs(((u/per)%1)-.5)*2;w=ss(hi,lo,T)*.80
    pr=.75+.5*fbm(S,S,26,26,3,sd+2);return ss(.0,.22,w*pr-(1-ph)*0-ph*1.0+.02*0)*(w>.01)
I=np.zeros((S,S),np.float32);mk=A
for a,p,lo,hi,sd in((.85,9.5,.12,.60,10),(2.35,9,.06,.34,20),(1.6,8,.0,.17,30)):I=np.maximum(I,hatch(a,p,lo,hi,sd)*.93)
sk=1-A;hs=np.maximum(hatch(1.57+.06,11,.10,.50,40,26),hatch(2.0,10,.02,.30,50,20));I=I*A+hs*sk*.8*np.where(Y>985,1,.75)
I=np.maximum(I,ss(.12,.06,T)*A)
# contours: normals + silhouette, pressed-pen width
def edge(src,s):return sum(np.abs(cv2.Sobel(G(src[...,i],s),cv2.CV_32F,1,0))+np.abs(cv2.Sobel(G(src[...,i],s),cv2.CV_32F,0,1)) for i in range(src.shape[-1]))
mx=X+wob(18,5,60);my=Y+wob(18,5,61);rp=lambda q:cv2.remap(q,mx,my,cv2.INTER_LINEAR)
e=ss(.55,1.3,rp(edge(Nn,1.3)*1.))*rp(A);sil=ss(.35,.9,rp(edge(A[...,None],1.9))*1.35)
press=ss(.25,.55,fbm(S,S,22,22,3,70));I=np.maximum(I,e*(.45+.55*press));I=np.maximum(I,sil*(.75+.25*press))
rl=ss(.3,.8,rp(edge((G(rm,1))[...,None],1.2)));I=np.maximum(I,np.maximum(rl*.8,rm*hatch(1.2,6,.9,1.5,80,4)*.0+rm*.35)*(1-A))
sr=np.abs(d-R-wob(9,10,90));I=np.maximum(I,ss(2.6,1.0,sr)*(1-A)*sky*.9)
# watercolour wash
wash=paper.copy();warm=np.exp(-(np.hypot(X-sunx,(Y-suny)*1.15)/470)**2)*ss(.2,.75,fbm(S,S,4,4,5,91)+.32)*sky
wash*=1-(warm*.9)[...,None]*(1-np.array([1.0,.60,.26],np.float32));wash*=1-(disc*.75)[...,None]*(1-np.array([1,.62,.30],np.float32))
hw=np.exp(-((Y-900)/130)**2)*ss(.3,.6,fbm(S,S,6,5,5,92));wash*=1-(hw*(1-A)*.7)[...,None]*(1-np.array([.86,.42,.22],np.float32))
smk=ss(.42,.22,bgl)*sky*(1-A);wash*=1-(G(smk,5)*.62)[...,None]*(1-np.array([.42,.38,.42],np.float32))
gw=ss(985,1050,Y)*(1-A)*ss(.25,.7,fbm(S,S,5,9,5,93));wash*=1-(gw*.75)[...,None]*(1-np.array([.45,.33,.25],np.float32))
bw=A*(.45+.5*ss(.6,.1,T))*(.75+.5*fbm(S,S,9,9,4,94));wash*=1-np.clip(bw,0,1)[...,None]*(1-np.array([.47,.52,.56],np.float32))
rimw=A*ss(.38,.75,T);wash=mix(wash,wash*np.array([1.25,.95,.62],np.float32),rimw*.8)
out=wash*(1-np.clip(I,0,1)[...,None]*(1-np.array([.085,.065,.07],np.float32)))
er=np.clip(G(r,1)*1.1,0,1);out=mix(out,np.array([.86,.07,.04],np.float32),er*.95);out=mix(out,np.array([.84,.10,.05],np.float32)*paper,np.clip(G(r,16)*1.6,0,.6)*(1-er));out=mix(out,np.array([1,.75,.6],np.float32),core*.8)
for i in range(170):
    x,y=rng.uniform(0,S,2);cv2.circle(out,(int(x),int(y)),int(abs(rng.normal(0,1.7)))+1,(.1,.08,.08),-1,cv2.LINE_AA)
cv2.imwrite('inked.png',np.clip(out,0,1)[...,::-1]*255)
