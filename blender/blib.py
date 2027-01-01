import bpy,bmesh,math,random,base64,json,struct,sys,os
import numpy as np
from mathutils import Vector as V,Matrix,Euler
from mathutils.bvhtree import BVHTree
pi=math.pi;random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
KEYS='a b c d m dk x w brass red glass glow teal copper canvas'.split()
KIND=dict(a=7,b=7,c=7,d=7,m=2,dk=0,x=0,w=6,brass=2,red=3,glass=3,glow=3,teal=3,copper=2,canvas=6)
cur=[None];objs=[]
# 高面數模式（座機用，主人 2027-01-02 要求提高面數）：HD[0]=True 之後做的零件，尺寸、位置、零件編號都和原本的數字一樣，只是分得更細：
# 圓的更圓、曲面板從原本的控制點之間平滑補點、板邊和圓筒邊緣有真的倒角。不加新零件，外形輪廓才不會走樣。
HD=[False]
def hd_ring(r,n):return max(n,12,min(44,4*round(2*pi*r/.05/4)))      # 圓周分幾段：大約每 5 公分一段
def slopes(Y,t):                         # 保形三次內插的斜率（Fritsch–Carlson）：一定通過原本的點，不會衝過頭鼓出去
    h=np.diff(t);d=np.diff(Y,axis=0)/h[:,None]
    if len(t)==2:return np.repeat(d,2,0)
    m=np.zeros_like(Y);a,b=d[:-1],d[1:];w1=(2*h[1:]+h[:-1])[:,None];w2=(h[1:]+2*h[:-1])[:,None];ok=a*b>0
    with np.errstate(divide='ignore',invalid='ignore'):m[1:-1]=np.where(ok,(w1+w2)/(w1/a+w2/b),0)
    for i,j,e,f,p,q in((0,1,d[0],d[1],h[0],h[1]),(-1,-2,d[-1],d[-2],h[-1],h[-2])):
        g=((2*p+q)*e-p*f)/(p+q);g=np.where(g*e<=0,0,g);m[i]=np.where((e*f<=0)&(abs(g)>3*abs(e)),3*e,g)
    return m
def refine(A,step,most=6,loop=False):    # A[第幾排][第幾點]=座標：沿著排的方向補點，每 step 公尺至少一排
    A=np.array(A,float)
    if loop:A=np.concatenate([A[-3:],A,A[:3]])
    g=np.linalg.norm(np.diff(A,axis=0),axis=2).max(1);g=np.maximum(g,1e-5);t=np.concatenate([[0],np.cumsum(g)]);Y=A.reshape(len(A),-1);m=slopes(Y,t);out=[]
    for i in range(3 if loop else 0,len(A)-(4 if loop else 1)+(1 if loop else 0)):
        k=int(min(most,max(1,math.ceil(g[i]/step))));h=t[i+1]-t[i]
        for q in range(k):u=q/k;out.append((2*u**3-3*u*u+1)*Y[i]+(u**3-2*u*u+u)*h*m[i]+(3*u*u-2*u**3)*Y[i+1]+(u**3-u*u)*h*m[i+1])
    if not loop:out.append(Y[-1])
    return np.array(out).reshape(-1,*A.shape[1:])
def soften(L,fillet,seg=2):              # 折線的尖角改成小圓角；L 是點（任意維），fillet(第幾點) 回傳圓角多大
    L=[np.array(p,float) for p in L];out=[L[0]]
    for i in range(1,len(L)-1):
        a,b=L[i-1]-L[i],L[i+1]-L[i];la,lb=np.linalg.norm(a),np.linalg.norm(b)
        if la<1e-6 or lb<1e-6 or a@b/(la*lb)<-.96:out.append(L[i]);continue
        d=min(fillet(i),la*.4,lb*.4);p,q=L[i]+a/la*d,L[i]+b/lb*d
        out+=[(1-u)**2*p+2*u*(1-u)*L[i]+u*u*q for u in[k/seg for k in range(seg+1)]]
    return out+[L[-1]]
def P(x,y,z):return V((x,-z,y))          # game (x,y up,z front) -> blender
def reg(o,key,smooth=35,kind=None,id=None):
    o['key']=key;o['kind']=KIND[key] if kind is None else kind;o['part']=cur[0];o['sm']=smooth;o['hd']=HD[0];o['gid']=id if id is not None else (17+len(objs)*61)%256;objs.append(o);return o
def mesh(name,vs,fs):
    m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);return o
def fix(o):
    b=bmesh.new();b.from_mesh(o.data);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o.data);b.free();return o
def bev(o,w,s=2,ang=35):
    m=o.modifiers.new('b','BEVEL');m.width=w;m.segments=max(s,3 if w>=.02 else 2) if HD[0] else s;m.limit_method='ANGLE';m.angle_limit=math.radians(ang);return o
def cut(o,c):
    m=o.modifiers.new('c','BOOLEAN');m.operation='DIFFERENCE';m.solver='EXACT';m.object=c;c['cutter']=1;return o
def loft(name,rings,cap=True,smooth=True):           # rings: list of equal-length point lists (game coords)
    if HD[0] and smooth:
        if 8<=len(rings[0])<=16:rings=refine(np.swapaxes(np.array(rings,float),0,1),.05,3,True).swapaxes(0,1)
        if len(rings[0])>4:rings=refine(rings,.09,4)
        rings=[[tuple(p) for p in r] for r in rings]
    n=len(rings[0]);vs=[P(*p) for r in rings for p in r];fs=[]
    for i in range(len(rings)-1):
        for j in range(n):a=i*n+j;b=i*n+(j+1)%n;fs.append((a,b,b+n,a+n))
    if cap:fs+= [tuple(range(n)),tuple(range((len(rings)-1)*n,len(rings)*n))]
    return fix(mesh(name,vs,fs))
def lathe(name,prof,c=(0,0,0),ax='z',n=16):
    if HD[0]:
        n=hd_ring(max(r for t,r in prof),n);e=[(prof[0][0],0)]+list(prof)+[(prof[-1][0],0)];prof=soften(e,lambda i:.006+.05*e[i][1])[1:-1]
    R=[]
    for t,r in prof:
        ring=[]
        for j in range(n):
            a=2*pi*(j+.5)/n;u,v=math.cos(a)*r,math.sin(a)*r
            ring.append({'z':(c[0]+u,c[1]+v,c[2]+t),'y':(c[0]+u,c[1]+t,c[2]+v),'x':(c[0]+t,c[1]+u,c[2]+v)}[ax])
        R.append(ring)
    return loft(name,R,smooth=False)
def box(name,w,h,d,c,rot=(0,0,0),b=.02,seg=1,taper=1):
    vs=[]
    for y in(-1,1):
        k=taper if y>0 else 1
        vs+=[(x*w/2*k,y*h/2,z*d/2*k) for x,z in((-1,-1),(1,-1),(1,1),(-1,1))]
    M=Euler(rot,'YXZ').to_matrix()
    vs=[P(*(M@V(p)+V(c))) for p in vs]
    o=fix(mesh(name,vs,[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]))
    if b:bev(o,b,seg)
    return o
def tube(name,pts,r,n=6,cyc=False,res=3):
    if HD[0]:n=max(n,hd_ring(r,8) if r>.03 else 10);res=max(res,3 if r<.03 else 5)
    c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=max(0,n//2-2);c.resolution_u=res;c.use_fill_caps=True
    s=c.splines.new('BEZIER');s.bezier_points.add(len(pts)-1);s.use_cyclic_u=cyc
    for q,p in zip(s.bezier_points,pts):q.co=P(*p);q.handle_left_type=q.handle_right_type='AUTO'
    o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);return o


def poly(name,pts,r,cyc=False,n=5):
    if HD[0] and not cyc and len(pts)>2:pts=[tuple(p) for p in soften([tuple(p) for p in pts],lambda i:r*2.2)]
    o=tube(name,pts,r,n,cyc,1)
    for q in o.data.splines[0].bezier_points:q.handle_left_type=q.handle_right_type='VECTOR'
    return o
def ico(c,r,key,sub=1,id=None,sc=(1,1,1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=r,location=P(*c));o=bpy.context.object;o.scale=(sc[0],sc[2],sc[1]);return reg(o,key,60,None,id)
def bolts(ps,r=.04,key='m',id=9):
    for p in ps:ico(p,r,key,2 if HD[0] else 1,id)
def gouge(o,c,r,sc=(1.4,.8,1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=P(*c));g=bpy.context.object;g.scale=(sc[0],sc[2],sc[1]);cut(o,g)
def sect(z,w,top,bot,n=3.4,cx=0,N=24,ax='z',nb=None):   # superellipse ring, separate top and bottom reach
    R=[];N=N*2 if HD[0] else N
    for j in range(N):
        a=2*pi*(j+.5)/N;s,c=math.sin(a),math.cos(a);q=n if s>0 or nb is None else nb;x=math.copysign(abs(c)**(2/q),c)*w;y=math.copysign(abs(s)**(2/q),s)
        y=y*(top-bot)/2+(top+bot)/2;R.append((cx+x,y,z) if ax=='z' else (z,y,cx+x) if ax=='x' else (cx+x,z,y))
    return R
def sheet(f,nu,nv,th,key,b=.014,sm=40,id=None):
    G=[[f(j/nu,i/nv) for j in range(nu+1)] for i in range(nv+1)]
    if HD[0]:G=refine(G,.08,4);G=refine(np.swapaxes(G,0,1),.08,4).swapaxes(0,1);nv,nu=len(G)-1,len(G[0])-1      # 先照原本的格子取點，再從中間補：輪廓和原本同一條
    vs=[P(*map(float,p)) for r in G for p in r];w=nu+1
    o=mesh('sheet',vs,[(i*w+j,i*w+j+1,(i+1)*w+j+1,(i+1)*w+j) for i in range(nv) for j in range(nu)]);m=o.modifiers.new('s','SOLIDIFY');m.thickness=th;m.offset=0
    if b:bev(o,b*1.3 if HD[0] else b,1,50)
    return reg(o,key,sm,id=id)
def piston(p,q,r,key='d'):
    p,q=V(p),V(q);m=p+(q-p)*.58;reg(poly('cyl',[p,m],r,n=8),key);reg(poly('rod',[m,q],r*.55,n=6),'x',kind=2);reg(poly('collar',[m-(q-p)*.04,m+(q-p)*.02],r*1.2,n=8),'dk');ico(p,r*1.15,'m');ico(q,r*1.05,'m')
def ring(c,R,n,r,ax,key='m',id=9):
    bolts([(c[0]+(math.cos(2*pi*i/n)*R if ax!='x' else 0),c[1]+(math.sin(2*pi*i/n)*R if ax!='y' else 0),c[2]+(0 if ax=='z' else (math.cos(2*pi*i/n) if ax=='x' else math.sin(2*pi*i/n))*R)) for i in range(n)],r,key,id)
def dashes(o,at,key,id,cells,lift=.012):    # 虛線識別帶：每一段都貼著 o 的表面。cells＝每段的 (u0,u1)，at(u,v) 回傳 (從哪裡, 往哪個方向) 找表面，v 是 0～1
    bpy.context.view_layer.update();e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());tree=BVHTree.FromObject(e,bpy.context.evaluated_depsgraph_get())
    for a,b in cells:
        n=max(1,round((b-a)/.05));vs=[]
        for v in(0,1):
            for j in range(n+1):
                p,d=at(a+(b-a)*j/n,v);p,d=P(*p),P(*d).normalized();h=tree.ray_cast(p,d)
                if h[0] is None:break
                vs.append(h[0]-d*lift)
        if len(vs)==2*n+2:
            m=mesh('dash',vs,[(j,j+1,n+2+j,n+1+j) for j in range(n)]);q=m.modifiers.new('s','SOLIDIFY');q.thickness=lift*1.6;q.offset=0;reg(m,key,35,8,id)
def legloft(prof,N=14,n=2.6):  # along -y: (y, half width x, z front, z back)
    R=[];N=N*2+8 if HD[0] else N
    for y,w,zf,zb in prof:
        r=[]
        for j in range(N):
            a=2*pi*(j+.5)/N;s,c=math.sin(a),math.cos(a);r.append((math.copysign(abs(c)**(2/n),c)*w,y,(zf+zb)/2+math.copysign(abs(s)**(2/n),s)*(zf-zb)/2))
        R.append(r)
    return loft('leg',R)
def edge_wear(b):                         # 凸起的稜邊有多尖（0～15），寫在材質種類那個位元組的高 4 位；塗裝著色器拿來磨掉稜邊的漆、露出鋼（shaders/unit.gdshader）
    b.faces.index_update();top={}
    for e in b.edges:
        if len(e.link_faces)!=2:continue
        f,g=e.link_faces;l=e.calc_length();a=e.calc_face_angle_signed(0)
        if a<.04 or l<1e-5:continue
        r=min(f.calc_area(),g.calc_area())*2/l                       # 兩側窄的那一片有多寬；角度÷寬度＝曲率
        if r>.07:continue
        k=min(1,max(0,(a/max(r,.004)-20)/25))
        for v in e.verts:top[v.index]=max(top.get(v.index,0),k)
    W=[];flat=b.faces.layers.int.get('flat')
    for f in b.faces:
        m=f.calc_area()*2/max(1e-6,max(e.calc_length() for e in f.edges));W.append({v.index:round(15*top.get(v.index,0)) if m<.07 and not (flat and f[flat]) else 0 for v in f.verts})     # 大片平面的角落不算，不然整片都會變成磨損
    return W
def bake(ao_floor=False):
    bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();out={};parts={}
    if os.environ.get('COUNT'):
        N={}
        for o in objs:e=o.evaluated_get(dg);N.setdefault((o['part'],o.name.split('.')[0]),[]).append(sum(len(f.vertices)-2 for f in e.to_mesh().polygons))
        for k,v in sorted(N.items(),key=lambda a:-sum(a[1]))[:int(os.environ['COUNT'])]:print('面數',k,len(v),sum(v))
    only=os.environ.get('ONLY','').split(',')
    for o in objs:
        if o['part'].startswith(tuple(only)):parts.setdefault(o['part'],[]).append(o)      # 只重做某幾個部位：ONLY=p_hull,p_plF
    dirs=[]
    for i in range(28):z=1-(i+.5)/28;r=math.sqrt(1-z*z);a=i*2.39996;dirs.append(V((r*math.cos(a),r*math.sin(a),z)))
    tot=sum(x.z+.15 for x in dirs);S=4000
    for k,L in parts.items():
        allv=[];allf=[];T=[]
        for o in L:
            e=o.evaluated_get(dg);m=e.to_mesh();m.transform(o.matrix_world);b=bmesh.new();b.from_mesh(m);flat=b.faces.layers.int.new('flat')
            for f in b.faces:f[flat]=len(f.verts)>4                          # 圓筒的端面：整片是平的，不算稜邊
            bmesh.ops.triangulate(b,faces=b.faces);b.normal_update();cs=math.cos(math.radians(o['sm']));n0=len(allv);b.verts.index_update();
            if o['kind']!=8:allv+=[v.co.copy() for v in b.verts];allf+=[[n0+v.index for v in f.verts] for f in b.faces]      # 識別帶是漆，不擋光
            W=edge_wear(b) if o.get('hd') and o.type=='MESH' and o['gid']!=9 and o['kind']!=8 else None
            for f in b.faces:
                for v in f.verts:
                    n=V((0,0,0))
                    for g in v.link_faces:
                        if g.normal.dot(f.normal)>cs:n+=g.normal*g.calc_area()
                    T.append((v.co.copy(),n.normalized() if n.length>1e-9 else f.normal.copy(),KEYS.index(o['key']),o['gid'],o['kind']+(16*W[f.index][v.index] if W else 0)))
            b.free();e.to_mesh_clear()
        tree=BVHTree.FromPolygons(allv,allf);idx={};P_,N_,I_,F=[],[],[],[]
        for co,n,key,gid,kind in T:
            kk=(round(co.x*S),round(co.y*S),round(co.z*S),round(n.x*12),round(n.y*12),round(n.z*12),key,gid,kind);j=idx.get(kk)
            if j is None:
                q=V((0,0,1)).rotation_difference(n);hit=0
                for dr in dirs:
                    h=tree.ray_cast(co+n*.006,q@dr,.5)
                    if h[0] is not None:hit+=(1-h[3]/.5)**.6*(dr.z+.15)
                j=idx[kk]=len(P_);P_.append((round(co.x*S),round(co.z*S),round(-co.y*S)));N_.append((round(n.x*127),round(n.z*127),round(-n.y*127)));I_.append((key,gid,kind,round(max(0,1-hit/tot*1.15)*255)))
            F.append(j)
        F=[f for t in zip(*[iter(F)]*3) if len(set(t))==3 for f in t];assert len(P_)<65536
        raw=struct.pack('<II',len(P_),len(F))+np.array(P_,'<i2').tobytes()+np.array(N_,'i1').tobytes()+np.array(I_,'u1').tobytes();raw+=b'\0'*(-len(raw)%2)+np.array(F,'<u2').tobytes();out[k]=base64.b64encode(raw).decode();print(k,len(F)//3,'tris',flush=True)
    return out
