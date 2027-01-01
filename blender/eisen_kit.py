# 座機（鐵鷲）建模腳本共用的工具：abendrot-game/eisen.py（本體）、eisen_fit.py（大件配件）、eisen_kits.py（小件配件）都從這裡拿。
# 倒角鋼邊、螺栓、銅管、液壓缸、彎板這一套零件語言，加上「拿掉看不到的面」。座標一律用遊戲的（x 向左、y 向上、z 向前）。
# 用法：先把 blender/ 加進 sys.path，再 from eisen_kit import *（blib 的東西也一起帶進來）
from blib import *
# ---------------- 工具 ----------------
# 色調：色鍵、材質種類（7 會長鏽的漆、0 素面、2 砲鋼、6 帆布、3 發光）、明暗倍率
TONE=dict(A=('a',7,1),Af=('a',0,1),B=('b',7,1),Bf=('b',0,1),C=('c',7,1),Cf=('c',0,1),D=('d',0,1),M=('m',2,1),DK=('dk',0,1),
 GM=('d',2,1),ST=('x',2,.22),CH=('x',2,.8),X=('x',0,1),BR=('brass',2,.9),CU=('copper',2,1),CV=('canvas',6,.55),W=('w',6,1),RED=('red',0,.7),GL=('glow',3,1),LG=('glass',3,1),TE=('teal',3,1))
G=[1]                                    # 目前這一組的零件編號：編號不同的地方才畫內部線，所以同一個總成用同一個編號，遠看才不會整片黑線
def grp(n):G[0]=n
def put(o,tone,sm=35,id=None):
    k,kind,t=TONE[tone];reg(o,k,sm,kind,G[0] if id is None else id);o['tint']=float(t);return o
def multi(name,vs,F,sm=35,id=None):
    """F＝{色調:[面]}，頂點共用，拆成每種色調一個物件"""
    for tone,fs in F.items():
        used=sorted({i for f in fs for i in f});m={i:k for k,i in enumerate(used)}
        put(mesh(name,[P(*vs[i]) for i in used],[tuple(m[i] for i in f) for f in fs]),tone,sm,id)
def frame(d):
    w=V(d).normalized();u=V((0,1,0)).cross(w);u=u.normalized() if u.length>.05 else V((1,0,0));return u,w.cross(u),w
def orient(vs,F,c):
    """每個面都朝離開 c 的方向（凸形零件）"""
    for fs in F.values():
        for i,f in enumerate(fs):
            p=[V(vs[j]) for j in f];n=(p[1]-p[0]).cross(p[2]-p[0]) if len(f)==3 else (p[2]-p[0]).cross(p[3]-p[1]);m=sum(p,V((0,0,0)))/len(p)
            if n.dot(m-V(c))<0:fs[i]=tuple(reversed(f))
def cb(w,h,d,c,tone,rot=(0,0,0),ch=.014,edge=None,id=None,taper=1):
    """倒角方塊：六面一個色調、倒角另一個色調"""
    edge=edge or tone;M=Euler(rot,'YXZ').to_matrix();H=(w/2,h/2,d/2);q=sorted((w,h,d))
    if ch<=0 or q[0]<.036 or q[1]<.075:            # 太小的件倒角看不出來，省面
        vs=[tuple(M@V((a*H[0]*(taper if b>0 else 1),b*H[1],e*H[2]*(taper if b>0 else 1)))+V(c)) for a in(-1,1) for b in(-1,1) for e in(-1,1)];F={tone:[(0,1,3,2),(4,5,7,6),(0,1,5,4),(2,3,7,6),(0,2,6,4),(1,3,7,5)]};orient(vs,F,c);return multi('cb',vs,F,20,id)
    ch=min(ch,w*.4,h*.4,d*.4);vs=[];ix={}
    for s in[(a,b,e) for a in(-1,1) for b in(-1,1) for e in(-1,1)]:
        k=taper if s[1]>0 else 1
        for ax in range(3):
            p=[s[i]*(H[i]-(0 if i==ax else ch)) for i in range(3)];p[0]*=k;p[2]*=k;ix[s,ax]=len(vs);vs.append(tuple(M@V(p)+V(c)))
    S=(-1,1);f=[];e=[]
    for ax in range(3):
        o=[i for i in range(3) if i!=ax]
        for a in S:
            q=[]
            for u,v in((-1,-1),(1,-1),(1,1),(-1,1)):
                s=[0]*3;s[ax]=a;s[o[0]]=u;s[o[1]]=v;q.append(ix[tuple(s),ax])
            f.append(tuple(q))
        for u in S:
            for v in S:
                q=[]
                for a,t in((-1,o[0]),(1,o[0]),(1,o[1]),(-1,o[1])):
                    s=[0]*3;s[ax]=a;s[o[0]]=u;s[o[1]]=v;q.append(ix[tuple(s),t])
                e.append(tuple(q))
    e+=[tuple(ix[(a,b,g),ax] for ax in range(3)) for a in S for b in S for g in S]
    F={tone:f};F.setdefault(edge,[]);F[edge]=F[edge]+e if edge==tone else e;orient(vs,F,c);multi('cb',vs,F,20,id)
def prism(poly,ax,a0,a1,tone,edge=None,ch=.014,id=None):
    """多邊形往 ax 方向長成一塊，兩面外緣倒角。poly：ax='x' 時是 (z,y)，'y' 時是 (x,z)，'z' 時是 (x,y)"""
    edge=edge or tone;at=lambda p,t:{'x':(t,p[1],p[0]),'y':(p[0],t,p[1]),'z':(p[0],p[1],t)}[ax];n=len(poly);c=(sum(p[0] for p in poly)/n,sum(p[1] for p in poly)/n)
    ins=[]
    for p in poly:
        L=math.dist(p,c) or 1;k=max(.2,1-ch*1.3/L);ins.append((c[0]+(p[0]-c[0])*k,c[1]+(p[1]-c[1])*k))
    a0,a1=min(a0,a1),max(a0,a1);ch=min(ch,(a1-a0)*.4);vs=[at(p,a0) for p in ins]+[at(p,a0+ch) for p in poly]+[at(p,a1-ch) for p in poly]+[at(p,a1) for p in ins]
    R=lambda k,i:k*n+i%n;side=[(R(1,i),R(1,i+1),R(2,i+1),R(2,i)) for i in range(n)];e=[(R(k,i),R(k,i+1),R(k+1,i+1),R(k+1,i)) for k in(0,2) for i in range(n)]
    F={tone:[tuple(R(0,i) for i in range(n)),tuple(R(3,i) for i in range(n))]+side};F.setdefault(edge,[]);F[edge]=F[edge]+e
    # 多邊形可能是凹的：用有向面積決定朝向
    o=mesh('tmp',[P(*v) for v in vs],[f for fs in F.values() for f in fs]);fix(o);fl=[tuple(q.vertices) for q in o.data.polygons];bpy.data.objects.remove(o);i=0
    for k in F:m=len(F[k]);F[k]=fl[i:i+m];i+=m
    multi('prism',vs,F,20,id)
def rev(prof,c,ax,tone,n=14,closed=False,arc=None,sm=40,id=None,turn=.5,tones=None,open_=False):
    """旋轉體。prof＝[(沿軸, 半徑)…]；closed＝輪廓首尾相接（空心環）；arc＝(起, 迄) 度，x 軸的角度從正上方往 +z 算；tones＝每一段輪廓各自的色調"""
    c=V(c);full=arc is None;A=[2*pi*(j+turn)/n for j in range(n)] if full else [math.radians(arc[0]+(arc[1]-arc[0])*j/n) for j in range(n+1)];m=len(A);vs=[];R=[]
    for t,r in prof:
        if r<1e-4:R.append([len(vs)]*m);vs.append(tuple(c+V({'x':(t,0,0),'y':(0,t,0),'z':(0,0,t)}[ax])));continue
        R.append(list(range(len(vs),len(vs)+m)))
        for a in A:u,v=math.cos(a)*r,math.sin(a)*r;vs.append(tuple(c+V({'x':(t,u,v),'y':(u,t,v),'z':(u,v,t)}[ax])))
    k=len(prof);segs=[(i,(i+1)%k) for i in range(k if closed else k-1)];fs=[];tg=[]
    for si,(i,j) in enumerate(segs):
        for q in range(m if full else m-1):
            f=[]
            for w in(R[i][q],R[i][(q+1)%m],R[j][(q+1)%m],R[j][q]):
                if w not in f:f.append(w)
            if len(f)>2:fs.append(tuple(f));tg.append(tones[si] if tones else tone)
    if closed and not full:
        for q in(0,-1):fs.append(tuple(R[i][q] for i in range(k)));tg.append(tone)
    if not closed and not open_:
        for i in(0,-1):
            if prof[i][1]>1e-4:fs.append(tuple(R[i]));tg.append(tone)
    o=mesh('tmp',[P(*v) for v in vs],fs);fix(o);fl=[tuple(q.vertices) for q in o.data.polygons];bpy.data.objects.remove(o);F={}
    for f,t in zip(fl,tg):F.setdefault(t,[]).append(f)
    multi('rev',vs,F,sm,id)
def band(t0,t1,r,c,ax,tone,n=14,edge=None,h=.022,id=None):
    """箍在圓柱上的環：外圈一個色調、兩側面露鋼，裡面那一面不做"""
    edge=edge or tone;c=V(c);vs=[];F={}
    for t,q in((t0,r-h),(t0,r),(t1,r),(t1,r-h)):
        for j in range(n):a=2*pi*(j+.5)/n;u,v=math.cos(a)*q,math.sin(a)*q;vs.append(tuple(c+V({'x':(t,u,v),'y':(u,t,v),'z':(u,v,t)}[ax])))
    for i,tn in enumerate((edge,tone,edge)):
        for j in range(n):
            f=(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j);p=[V(vs[k]) for k in f];m=(p[0]+p[1]+p[2]+p[3])/4;nn=(p[2]-p[0]).cross(p[3]-p[1]);ou=(m-c);ou-=V({'x':(ou.x,0,0),'y':(0,ou.y,0),'z':(0,0,ou.z)}[ax]);A=V({'x':(1,0,0),'y':(0,1,0),'z':(0,0,1)}[ax]);w=(-A,ou,A)[i]
            F.setdefault(tn,[]).append(f if nn.dot(w)>0 else f[::-1])
    multi('band',vs,F,40,id)
def cyl(a,b,r0,tone,r1=None,n=8,ch=0,edge=None,id=None,sm=45):
    """任意方向的圓柱，兩端封口；ch＝端面倒角"""
    edge=edge or tone;a,b=V(a),V(b);r1=r0 if r1 is None else r1;u,v,w=frame(b-a);L=(b-a).length;pr=[(0,r0),(L,r1)];T=[tone]
    if ch:ch=min(ch,L*.3);pr=[(0,r0-ch),(ch,r0),(L-ch,r1),(L,r1-ch)];T=[edge,tone,edge]
    vs=[tuple(a+w*t+u*math.cos(2*pi*(j+.5)/n)*r+v*math.sin(2*pi*(j+.5)/n)*r) for t,r in pr for j in range(n)];F={}
    for i,t in enumerate(T):F.setdefault(t,[]).extend((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for j in range(n))
    F.setdefault(tone,[]).extend([tuple(range(n)),tuple(range(len(vs)-n,len(vs)))]);orient(vs,F,(a+b)/2);multi('cyl',vs,F,sm,id)
def pipe(pts,r,tone,n=6,id=None,cyc=False):
    """折彎的管子，轉角斜接"""
    pts=[V(p) for p in pts];vs=[];u,v,_=frame(pts[1]-pts[0]);N=len(pts)
    for i,p in enumerate(pts):
        d=((pts[(i+1)%N if cyc else min(i+1,N-1)]-p).normalized()+(p-pts[i-1 if cyc else max(i-1,0)]).normalized()).normalized();u=(u-d*u.dot(d)).normalized();v=d.cross(u)
        vs+=[tuple(p+u*math.cos(2*pi*j/n)*r+v*math.sin(2*pi*j/n)*r) for j in range(n)]
    fs=[(i*n+j,i*n+(j+1)%n,((i+1)%N)*n+(j+1)%n,((i+1)%N)*n+j) for i in range(N if cyc else N-1) for j in range(n)]
    if not cyc:fs+=[tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))]
    multi('pipe',vs,{tone:fs},50,id)
def bend(pts,k=3):
    """折線的轉角磨圓（Catmull-Rom）"""
    q=[V(p) for p in pts];q=[q[0]*2-q[1]]+q+[q[-1]*2-q[-2]];out=[]
    for i in range(1,len(q)-2):
        for j in range(k):
            t=j/k;a,b,c,d=q[i-1:i+3];out.append(tuple(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    return out+[tuple(q[-2])]
def hose(pts,r,tone,n=5,id=None,k=2):
    """軟管：兩端有接頭"""
    p=bend(pts,k);pipe(p,r,tone,n,id)
    for a,b in((p[0],p[1]),(p[-1],p[-2])):a,b=V(a),V(b);cyl(a,a+(b-a).normalized()*r*1.8,r*1.5,'M',n=5,id=id)
def bolt(p,d,r=.026,h=.016,tone='M',n=5,id=None):
    n=4 if r<.031 else n
    p=V(p);d=V(d).normalized();u,v,_=frame(d);vs=[tuple(p+d*(t*h)+u*math.cos(2*pi*j/n)*r*k+v*math.sin(2*pi*j/n)*r*k) for t,k in((-.5,1),(1,.72)) for j in range(n)]
    multi('bolt',vs,{tone:[(j,(j+1)%n,n+(j+1)%n,n+j) for j in range(n)]+[tuple(range(n,2*n))]},15,id)
def boltring(c,R,ax,n,r=.026,tone='M',sgn=1,turn=0,id=None,h=.016):
    for i in range(n):
        a=2*pi*(i+turn)/n;u,v=math.cos(a)*R,math.sin(a)*R;bolt(V(c)+V({'x':(0,u,v),'y':(u,0,v),'z':(u,v,0)}[ax]),{'x':(sgn,0,0),'y':(0,sgn,0),'z':(0,0,sgn)}[ax],r,h,tone,id=id)
def pan(f,nu,nv,th,tone,out,bw=.03,edge=None,back='D',lift=0,id=None,bolts_=(),br=.024,sm=40,worn=''):
    """順著曲面 f(u,v) 貼的鋼板，四邊倒角。倒角和板面同色；worn＝哪幾邊磨到露鋼（b 是 v=0、t 是 v=1、l 是 u=0、r 是 u=1），只給真正的主稜線用。out＝哪一邊是外面（方向，或從哪個點往外）；bolts_＝[(u,v)…]"""
    edge=edge or tone;f0=lambda u,v:V(f(u,v));Lu=(f0(1,.5)-f0(.5,.5)).length+(f0(.5,.5)-f0(0,.5)).length;Lv=(f0(.5,1)-f0(.5,.5)).length+(f0(.5,.5)-f0(.5,0)).length;bu,bv=min(.3,bw/Lu),min(.3,bw/Lv);e=.01
    def nrm(u,v):
        u,v=min(max(u,e),1-e),min(max(v,e),1-e);n=(f0(u+e,v)-f0(u-e,v)).cross(f0(u,v+e)-f0(u,v-e)).normalized();return n
    o=V(out) if not callable(out) else None;s=1 if (nrm(.5,.5).dot(o) if o is not None else nrm(.5,.5).dot(f0(.5,.5)-V(out())))>0 else -1
    at=lambda u,v,h:tuple(f0(u,v)+nrm(u,v)*s*(h+lift));U=[bu+(1-2*bu)*i/nu for i in range(nu+1)];W=[bv+(1-2*bv)*i/nv for i in range(nv+1)]
    vs=[at(u,v,th/2) for v in W for u in U];w=nu+1;F={tone:[(i*w+j,i*w+j+1,(i+1)*w+j+1,(i+1)*w+j) for i in range(nv) for j in range(nu)]}
    loop=[(j,0) for j in range(nu)]+[(nu,i) for i in range(nv)]+[(nu-j,nv) for j in range(nu)]+[(0,nv-i) for i in range(nv)];L=len(loop);b0=len(vs)
    ex=lambda j,i:(0 if j==0 else 1 if j==nu else U[j],0 if i==0 else 1 if i==nv else W[i])
    vs+=[at(*ex(j,i),th/2-bw*.55) for j,i in loop]+[at(*ex(j,i),-th/2) for j,i in loop]
    sd=['b']*nu+['r']*nv+['t']*nu+['l']*nv
    for k in range(L):
        k1=(k+1)%L;t_='ST' if sd[k] in worn else edge;F.setdefault(t_,[]).append((loop[k][1]*w+loop[k][0],b0+k,b0+k1,loop[k1][1]*w+loop[k1][0]));F.setdefault(edge,[]).append((b0+k,b0+L+k,b0+L+k1,b0+k1))
    if back:
        bu_,bv_=max(1,(nu+1)//2),max(1,(nv+1)//2);c0=len(vs);w2=bu_+1;vs+=[at(j/bu_,i/bv_,-th/2) for i in range(bv_+1) for j in range(bu_+1)];F.setdefault(back,[]);F[back]=F[back]+[(c0+i*w2+j,c0+(i+1)*w2+j,c0+(i+1)*w2+j+1,c0+i*w2+j+1) for i in range(bv_) for j in range(bu_)]
    if s<0:F={k:[tuple(reversed(q)) for q in fs] for k,fs in F.items()}
    multi('pan',vs,F,sm,id)
    for u,v in bolts_:bolt(at(u,v,th/2),nrm(u,v)*s,br,id=id)
def ram(a,b,r,tone='M',k=.58,n=7,eye=True,id=None):
    """液壓缸：缸筒、封蓋、鍍鉻桿、兩端耳環"""
    a,b=V(a),V(b);d=(b-a).normalized();m=a+(b-a)*k;cyl(a+d*r*.6,m,r,tone,n=n,id=id);cyl(m-d*r*.5,m+d*r*.35,r*1.18,'M',n=n,id=id);cyl(m,b,r*.5,'CH',n=6,id=id)
    if eye:
        for p in(a,b):cyl(V(p)-V((r*.8,0,0)),V(p)+V((r*.8,0,0)),r*.85,'M',n=7,id=id)
def spring(c,y0,y1,R,r,turns,tone,n=9,id=None):
    pipe([(c[0]+math.cos(2*pi*i/n)*R,y0+(y1-y0)*i/(n*turns),c[2]+math.sin(2*pi*i/n)*R) for i in range(int(n*turns)+1)],r,tone,4,id)
def roll(c,L,r,tone,id,ax='x'):
    n=10;R=[]
    for i in range(7):
        t=i/6-.5;k=r*(.55 if i in(0,6) else 1-.10*(i in(2,4))+.04*math.sin(i*2.3));R.append([(c[0]+t*L,c[1]+math.sin(2*pi*j/n)*k*.95*(1+.05*math.sin(j*3+i)),c[2]+math.cos(2*pi*j/n)*k) for j in range(n)])
    put(loft('roll',R),tone,60,id)
    for t in(-.25,.25):band(-.022,.022,r*1.0,(c[0]+t*L,c[1],c[2]),'x','DK',9,id=id)
def hooke(p,d,r=.05,t=.018,tone='M',id=None,ax='x'):
    """吊環：兩腳立在面上的半圈"""
    p=V(p);d=V(d).normalized();s=V((1,0,0)) if ax=='x' else V((0,0,1));pipe([tuple(p+s*r*math.cos(a)+d*(r*1.3*math.sin(a))) for a in(0,.7,pi/2,pi-.7,pi)],t,tone,5,id)
def cylx(n_,hw,r,c):return lathe(n_,[(-hw,r),(hw,r)],c,"x",24)      # 沿 x 的圓柱，挖孔用
def vec(*a):return V(a)

# ---------------- 拿掉看不到的面 ----------------
def cull():
    """整個埋在同一件裡面的面不要：從面上好幾個點往外看，每個方向都撞到自己這一件才算看不到"""
    bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();parts={};D_=[]
    for i in range(72):z=1-(i+.5)/72;r=math.sqrt(1-z*z);a=i*2.39996;D_.append(V((r*math.cos(a),r*math.sin(a),z)))
    for q in objs:parts.setdefault(q['part'],[]).append(q)
    for L in parts.values():
        vs=[];fs=[];M=[]
        for q in L:m=bpy.data.meshes.new_from_object(q.evaluated_get(dg),depsgraph=dg);m.transform(q.matrix_world);n=len(vs);vs+=[v.co.copy() for v in m.vertices];fs+=[[n+i for i in f.vertices] for f in m.polygons];M.append((q,m))
        tree=BVHTree.FromPolygons(vs,fs)
        for k,(q,m) in enumerate(M):
            b=bmesh.new();b.from_mesh(m);b.normal_update();dead=[]
            for f in b.faces:
                c=f.calc_center_median();pts=[c]+[c.lerp(v.co,t) for v in f.verts for t in(.55,.94)];R=V((0,0,1)).rotation_difference(f.normal);seen=False
                for p in pts:
                    for d in D_:
                        if tree.ray_cast(p+f.normal*.002,R@d)[0] is None:seen=True;break
                    if seen:break
                if not seen and not q.get('keep'):dead.append(f)
            bmesh.ops.delete(b,geom=dead,context='FACES');b.to_mesh(m);b.free()
            o=bpy.data.objects.new('c_'+q.name.split('.')[0],m);bpy.context.collection.objects.link(o)
            for a in('key','kind','part','sm','gid','tint'):o[a]=q[a]
            objs[objs.index(q)]=o;bpy.data.objects.remove(q)
# ---------------- 輸出 ----------------
def export():
    """烘焙後寫進 bl.js；加 -- --out=檔名 就只寫到那個檔，不動 bl.js"""
    out=bake();f=[a[6:] for a in sys.argv if a.startswith('--out=')]
    if f:open(f[0],'w').write('export const BL='+json.dumps(out))
    else:d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
