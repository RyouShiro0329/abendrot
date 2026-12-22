import numpy as np,cv2,potrace,json
from PIL import Image
out={}
for d,fn,K,T in((40,'lit_040',9,105),(1,'en_totengraeber_ausf_a_030',5,120)):
    a=np.array(Image.open(f'/tmp/logo/work/{fn}.png').convert('RGB')).astype(int)
    sil=(a[...,2]<128).astype('uint8')
    print(d,'touch edge',sil[:,0].sum(),sil[:,-1].sum(),sil[0].sum())
    # drop antenna-thin + pinholes: close then keep
    print(a.shape);sil=cv2.morphologyEx(sil,cv2.MORPH_CLOSE,np.ones((K,K),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(sil);sil=np.isin(l,[i for i in range(1,n) if st[i,4]>400]).astype('uint8')
    lit=((a[...,0]> T)&(a[...,2]<128)).astype('uint8')
    lit=cv2.medianBlur(lit*255,K)//255
    n,l,st,_=cv2.connectedComponentsWithStats(lit);lit=np.isin(l,[i for i in range(1,n) if st[i,4]>K*24]).astype('uint8')
    ys,xs=np.where(sil);bb=[int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())]
    def tr(m):
        p=potrace.Bitmap(~m.astype(bool)).trace(turdsize=40,alphamax=0.7,opttolerance=0.6);s=''
        for c in p:
            s+=f'M{c.start_point.x:.1f} {c.start_point.y:.1f}'
            for g in c.segments:
                q=lambda v:f'{v.x:.1f} {v.y:.1f}'
                s+=f'L{q(g.c)}L{q(g.end_point)}' if g.is_corner else f'C{q(g.c1)} {q(g.c2)} {q(g.end_point)}'
            s+='Z'
        return s
    out[d]=dict(bb=bb,sil=tr(sil),lit=tr(lit));print(d,bb,len(out[d]['sil']),len(out[d]['lit']))
json.dump(out,open('/tmp/logo/work/mech.json','w'))
W=Image.new('RGB',(1600,800),(200,110,50))
