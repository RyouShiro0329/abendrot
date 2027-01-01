import bpy,bmesh,math,random,base64,json,struct,sys
import numpy as np
from mathutils import Vector as V,Matrix,Euler
from mathutils.bvhtree import BVHTree
pi=math.pi;random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
KEYS='a b c d m dk x w brass red glass glow teal copper canvas'.split()
KIND=dict(a=7,b=7,c=7,d=7,m=2,dk=0,x=0,w=6,brass=2,red=3,glass=3,glow=3,teal=3,copper=2,canvas=6)
cur=[None];objs=[]
def P(x,y,z):return V((x,-z,y))          # game (x,y up,z front) -> blender
def reg(o,key,smooth=35,kind=None,id=None):
    o['key']=key;o['kind']=KIND[key] if kind is None else kind;o['part']=cur[0];o['sm']=smooth;o['gid']=id if id is not None else (17+len(objs)*61)%256;objs.append(o);return o
def mesh(name,vs,fs):
    m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);return o
def fix(o):
    b=bmesh.new();b.from_mesh(o.data);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o.data);b.free();return o
def bev(o,w,s=2,ang=35):
    m=o.modifiers.new('b','BEVEL');m.width=w;m.segments=s;m.limit_method='ANGLE';m.angle_limit=math.radians(ang);return o
def cut(o,c):
    m=o.modifiers.new('c','BOOLEAN');m.operation='DIFFERENCE';m.solver='EXACT';m.object=c;c['cutter']=1;return o
def loft(name,rings,cap=True):           # rings: list of equal-length point lists (game coords)
    n=len(rings[0]);vs=[P(*p) for r in rings for p in r];fs=[]
    for i in range(len(rings)-1):
        for j in range(n):a=i*n+j;b=i*n+(j+1)%n;fs.append((a,b,b+n,a+n))
    if cap:fs+= [tuple(range(n)),tuple(range((len(rings)-1)*n,len(rings)*n))]
    return fix(mesh(name,vs,fs))
def lathe(name,prof,c=(0,0,0),ax='z',n=16):
    R=[]
    for t,r in prof:
        ring=[]
        for j in range(n):
            a=2*pi*(j+.5)/n;u,v=math.cos(a)*r,math.sin(a)*r
            ring.append({'z':(c[0]+u,c[1]+v,c[2]+t),'y':(c[0]+u,c[1]+t,c[2]+v),'x':(c[0]+t,c[1]+u,c[2]+v)}[ax])
        R.append(ring)
    return loft(name,R)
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
    c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=max(0,n//2-2);c.resolution_u=res;c.use_fill_caps=True
    s=c.splines.new('BEZIER');s.bezier_points.add(len(pts)-1);s.use_cyclic_u=cyc
    for q,p in zip(s.bezier_points,pts):q.co=P(*p);q.handle_left_type=q.handle_right_type='AUTO'
    o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);return o


def poly(name,pts,r,cyc=False,n=5):
    o=tube(name,pts,r,n,cyc,1)
    for q in o.data.splines[0].bezier_points:q.handle_left_type=q.handle_right_type='VECTOR'
    return o
def ico(c,r,key,sub=1,id=None,sc=(1,1,1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=r,location=P(*c));o=bpy.context.object;o.scale=(sc[0],sc[2],sc[1]);return reg(o,key,60,None,id)
def bolts(ps,r=.04,key='m',id=9):
    for p in ps:ico(p,r,key,1,id)
def gouge(o,c,r,sc=(1.4,.8,1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=P(*c));g=bpy.context.object;g.scale=(sc[0],sc[2],sc[1]);cut(o,g)
def sect(z,w,top,bot,n=3.4,cx=0,N=24,ax='z',nb=None):   # superellipse ring, separate top and bottom reach
    R=[]
    for j in range(N):
        a=2*pi*(j+.5)/N;s,c=math.sin(a),math.cos(a);q=n if s>0 or nb is None else nb;x=math.copysign(abs(c)**(2/q),c)*w;y=math.copysign(abs(s)**(2/q),s)
        y=y*(top-bot)/2+(top+bot)/2;R.append((cx+x,y,z) if ax=='z' else (z,y,cx+x) if ax=='x' else (cx+x,z,y))
    return R
def sheet(f,nu,nv,th,key,b=.014,sm=40,id=None):
    vs=[P(*f(j/nu,i/nv)) for i in range(nv+1) for j in range(nu+1)];w=nu+1
    o=mesh('sheet',vs,[(i*w+j,i*w+j+1,(i+1)*w+j+1,(i+1)*w+j) for i in range(nv) for j in range(nu)]);m=o.modifiers.new('s','SOLIDIFY');m.thickness=th;m.offset=0
    if b:bev(o,b,1,50)
    return reg(o,key,sm,id=id)
def piston(p,q,r,key='d'):
    p,q=V(p),V(q);m=p+(q-p)*.58;reg(poly('cyl',[p,m],r,n=8),key);reg(poly('rod',[m,q],r*.55,n=6),'x',kind=2);reg(poly('collar',[m-(q-p)*.04,m+(q-p)*.02],r*1.2,n=8),'dk');ico(p,r*1.15,'m');ico(q,r*1.05,'m')
def ring(c,R,n,r,ax,key='m',id=9):
    bolts([(c[0]+(math.cos(2*pi*i/n)*R if ax!='x' else 0),c[1]+(math.sin(2*pi*i/n)*R if ax!='y' else 0),c[2]+(0 if ax=='z' else (math.cos(2*pi*i/n) if ax=='x' else math.sin(2*pi*i/n))*R)) for i in range(n)],r,key,id)
def legloft(prof,N=14,n=2.6):  # along -y: (y, half width x, z front, z back)
    R=[]
    for y,w,zf,zb in prof:
        r=[]
        for j in range(N):
            a=2*pi*(j+.5)/N;s,c=math.sin(a),math.cos(a);r.append((math.copysign(abs(c)**(2/n),c)*w,y,(zf+zb)/2+math.copysign(abs(s)**(2/n),s)*(zf-zb)/2))
        R.append(r)
    return loft('leg',R)
def bake(ao_floor=False):                 # 零件可以帶 o['tint']（0～1）：把那一件的明暗整個壓低，例如用淺色 x 壓成磨亮的鋼
    bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();out={};parts={}
    for o in objs:parts.setdefault(o['part'],[]).append(o)
    dirs=[]
    for i in range(28):z=1-(i+.5)/28;r=math.sqrt(1-z*z);a=i*2.39996;dirs.append(V((r*math.cos(a),r*math.sin(a),z)))
    tot=sum(x.z+.15 for x in dirs);S=4000
    for k,L in parts.items():
        allv=[];allf=[];T=[]
        for o in L:
            e=o.evaluated_get(dg);m=e.to_mesh();m.transform(o.matrix_world);b=bmesh.new();b.from_mesh(m);bmesh.ops.triangulate(b,faces=b.faces);b.normal_update();cs=math.cos(math.radians(o['sm']));n0=len(allv);b.verts.index_update();allv+=[v.co.copy() for v in b.verts];allf+=[[n0+v.index for v in f.verts] for f in b.faces]
            for f in b.faces:
                for v in f.verts:
                    n=V((0,0,0))
                    for g in v.link_faces:
                        if g.normal.dot(f.normal)>cs:n+=g.normal*g.calc_area()
                    T.append((v.co.copy(),n.normalized() if n.length>1e-9 else f.normal.copy(),KEYS.index(o['key']),o['gid'],o['kind'],o.get('tint',1.0)))
            b.free();e.to_mesh_clear()
        tree=BVHTree.FromPolygons(allv,allf);idx={};P_,N_,I_,F=[],[],[],[]
        for co,n,key,gid,kind,tint in T:
            kk=(round(co.x*S),round(co.y*S),round(co.z*S),round(n.x*12),round(n.y*12),round(n.z*12),key,gid);j=idx.get(kk)
            if j is None:
                q=V((0,0,1)).rotation_difference(n);hit=0
                for dr in dirs:
                    h=tree.ray_cast(co+n*.006,q@dr,.5)
                    if h[0] is not None:hit+=(1-h[3]/.5)**.6*(dr.z+.15)
                j=idx[kk]=len(P_);P_.append((round(co.x*S),round(co.z*S),round(-co.y*S)));N_.append((round(n.x*127),round(n.z*127),round(-n.y*127)));I_.append((key,gid,kind,round(max(0,1-hit/tot*1.15)*255*tint)))
            F.append(j)
        F=[f for t in zip(*[iter(F)]*3) if len(set(t))==3 for f in t];assert len(P_)<65536
        raw=struct.pack('<II',len(P_),len(F))+np.array(P_,'<i2').tobytes()+np.array(N_,'i1').tobytes()+np.array(I_,'u1').tobytes();raw+=b'\0'*(-len(raw)%2)+np.array(F,'<u2').tobytes();out[k]=base64.b64encode(raw).decode();print(k,len(F)//3,'tris',flush=True)
    return out
