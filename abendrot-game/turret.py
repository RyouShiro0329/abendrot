import bpy,bmesh,math,random,base64,json,struct,sys
import numpy as np
from mathutils import Vector as V,Matrix,Euler
from mathutils.bvhtree import BVHTree
pi=math.pi;random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
KEYS='a b c d m dk x w brass red glass'.split()
KIND=dict(a=7,b=7,c=7,d=7,m=2,dk=0,x=0,w=6,brass=2,red=3,glass=3)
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

# ---------------- turret casting ----------------
cur[0]='tur'
# height, half width, front reach, rear reach, squareness, z shift
SEC=[(.10,.80,.86,1.12,2.5),(.17,.93,1.00,1.36,2.6),(.34,1.03,1.10,1.58,2.7),(.52,1.02,1.06,1.64,2.8),(.68,.95,.94,1.60,2.8),(.81,.83,.76,1.49,2.7),(.90,.68,.56,1.32,2.6),(.945,.52,.38,1.12,2.5),(.955,.30,.20,.80,2.3)]
def sec(y):
    for a,b in zip(SEC,SEC[1:]):
        if a[0]<=y<=b[0]:t=(y-a[0])/(b[0]-a[0]);t=t;return [p+(q-p)*t for p,q in zip(a,b)]
    return SEC[-1] if y>.9 else SEC[0]
def surf(a,y,off=0):                      # a: 0=front, + = left
    _,w,f,r,n=sec(y);s,c=math.sin(a),math.cos(a);d=f if c>0 else r
    k=(abs(s)**n+abs(c)**n)**(-1/n);x=s*k*w;z=c*k*d
    if c>0:x*=1-.16*c*c                    # narrow the nose
    x+=.05*math.sin(a*2+1)*(y>.2)           # hand-made asymmetry
    if off:
        e=.02;p=surf(a-e,y);q=surf(a+e,y);tx,tz=q[0]-p[0],q[2]-p[2];l=math.hypot(tx,tz);x-=tz/l*off;z+=tx/l*off
    return (x,y,z)
N=44
body=loft('casting',[[surf(2*pi*j/N,s[0]) for j in range(N)] for s in SEC])
for (a,y,r) in((.75,.42,.15),(-1.15,.6,.12),(2.3,.5,.13),(-.5,.74,.10)):   # shell gouges
    p=surf(a,y,.05);g=bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=P(*p));g=bpy.context.object;g.scale=(1.5,1,.7);g.rotation_euler=(0,.4,a);cut(body,g)
port=lathe('portcut',[(-.2,.1),(.2,.1)],surf(-2.0,.5),'x',12);cut(body,port)
reg(body,'a',50)
reg(lathe('ring',[(-.06,1.03),(.0,1.08),(.1,1.08),(.13,.98)],(0,0,0),'y',28),'m')
for j in range(20):
    a=2*pi*j/20;reg(lathe('rb',[(.09,.035),(.135,.035)],(math.sin(a)*1.03,0,math.cos(a)*1.03),'y',6),'dk',id=5)
# curved applique plates, offset from the casting
def plate(a0,a1,y0,y1,off,key,torn=False,nu=9,nv=4):
    vs=[]
    for i in range(nv+1):
        for j in range(nu+1):
            a=a0+(a1-a0)*j/nu;y=y0+(y1-y0)*i/nv;p=list(surf(a,y,off))
            if torn:
                t=max(0,(j/nu-.6)/.4)*max(0,(i/nv-.4)/.6);n=surf(a,y,off+.5);p=[p[k]+(n[k]-p[k])*t*.75 for k in range(3)];p[1]+=.12*t
            vs.append(P(*p))
    w=nu+1;o=mesh('plate',vs,[(i*w+j,i*w+j+1,(i+1)*w+j+1,(i+1)*w+j) for i in range(nv) for j in range(nu)])
    m=o.modifiers.new('s','SOLIDIFY');m.thickness=.065;m.offset=0;bev(o,.014,1,50);reg(o,key,40)
    for i,j in((0,0),(0,nu),(nv,0),(nv,nu),(0,nu//2),(nv,nu//2)):
        if torn and i==nv and j==nu:continue
        a=a0+(a1-a0)*(.07+.86*j/nu);y=y0+(y1-y0)*(.14+.72*i/nv);p=surf(a,y,off+.03)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.042,location=P(*p));reg(bpy.context.object,'m',id=9)
plate(.42,1.12,.2,.66,.10,'c');plate(-1.12,-.42,.2,.66,.10,'c',torn=True)
plate(1.25,1.95,.2,.64,.09,'b');plate(-2.75,-2.2,.22,.66,.08,'b')
reg(lathe('portplug',[(-.06,.085),(.03,.085),(.05,.06)],surf(-2.0,.5),'x',10),'m')
# cupola
cx,cz=.40,-.30
reg(lathe('cup',[(0,.42),(.1,.40),(.16,.36),(.27,.35),(.30,.31)],(cx,.88,cz),'y',18),'b')
for j in range(7):
    a=2*pi*j/7;reg(box('peri',.17,.1,.1,(cx+math.sin(a)*.35,1.1,cz+math.cos(a)*.35),(0,a,0),.015),'c',id=40+j*9);reg(box('pg',.12,.05,.03,(cx+math.sin(a)*.405,1.105,cz+math.cos(a)*.405),(0,a,0),0),'dk',id=40+j*9)
reg(lathe('hole',[(0,.27),(.02,.27)],(cx,1.175,cz),'y',16),'dk')
lid=lathe('lid',[(-.03,.28),(.02,.29),(.05,.24),(.06,.05)],(0,0,0),'y',16);lid.rotation_euler=(math.radians(68),0,0);lid.location=P(cx,1.40,cz-.36);reg(lid,'c')
reg(tube('lidh',[(cx-.1,1.42,cz-.29),(cx-.07,1.46,cz-.2),(cx+.07,1.46,cz-.2),(cx+.1,1.42,cz-.29)],.02,5),'dk')
# loader hatch, vent dome
reg(box('hatch',.52,.06,.56,(-.38,.955,-.55),(0,.1,0),.025,2),'b');reg(tube('hh',[(-.5,.98,-.5),(-.48,1.05,-.5),(-.3,1.05,-.5),(-.28,.98,-.5)],.02,5),'dk')
for s in(-.17,.17):reg(lathe('hinge',[(-.07,.045),(.07,.045)],(-.38+s,.98,-.85),'x',8),'m')
reg(lathe('vent',[(0,.17),(.05,.19),(.1,.17),(.14,.08)],(.02,.94,-.92),'y',14),'c');reg(lathe('ventn',[(-.04,.12),(.02,.12)],(.02,.94,-.92),'y',12),'dk')
# lifting hooks
for a,y in((.85,.82),(-.85,.82),(2.7,.80),(-2.7,.80)):
    p=surf(a,y,.0);q=surf(a,y,.16);reg(tube('hook',[p,(q[0],q[1]+.03,q[2]),(q[0],q[1]+.14,q[2]),(p[0],p[1]+.12,p[2])],.03,6),'m',id=77)
# smoke dischargers
for s in(-1,1):
    for i in range(3):
        a=s*(1.28+i*.16);p=surf(a,.74,.1);d=V((math.sin(s*.55),.5,math.cos(.55))).normalized()
        o=lathe('smk',[(-.16,.055),(-.14,.075),(.16,.075),(.16,.05),(.05,.05)],(0,0,0),'z',10);o.rotation_mode='QUATERNION';o.rotation_quaternion=P(0,0,1).rotation_difference(P(*d));o.location=P(p[0],p[1]+.1,p[2]);reg(o,'m' if i%2 else 'd')
    p=surf(s*1.44,.72,.06);reg(box('smkb',.1,.1,.5,(p[0],p[1]+.02,p[2]),(0,s*.1,0),.02),'dk')
# rear rack and stowage
rk=[(-.82,.30,-1.45),(-.80,.30,-2.02),(.80,.30,-2.02),(.82,.30,-1.45)]
def poly(name,pts,r,cyc=False):
    o=tube(name,pts,r,5,cyc,1)
    for q in o.data.splines[0].bezier_points:q.handle_left_type=q.handle_right_type='VECTOR'
    return o
for y in(.28,.62):reg(poly('rack',[(x,y,z) for x,_,z in rk],.026),'dk',id=30)
for x,z in((-.81,-1.7),(-.8,-2.02),(-.27,-2.02),(.27,-2.02),(.8,-2.02),(.81,-1.7)):reg(poly('rackv',[(x,.28,z),(x,.62,z)],.024),'dk',id=30)
for x in(-.55,-.2,.2,.55):reg(poly('rackf',[(x,.28,-1.5),(x,.28,-2.02)],.02),'dk',id=30)
def roll(L,r,c,key,yaw=0):
    R=[]
    for i in range(9):
        t=i/8-.5;k=r*(1-.13*(i in(2,6))+.05*math.sin(i*2.3));s=.5 if i in(0,8) else 1;ring=[]
        for j in range(12):
            a=2*pi*j/12;q=k*s*(1+.07*math.sin(a*3+i));x=t*L;y=math.sin(a)*q*.92-.04*(1-4*t*t)*-1;z=math.cos(a)*q
            ring.append((c[0]+x*math.cos(yaw)+z*math.sin(yaw),c[1]+y,c[2]-x*math.sin(yaw)+z*math.cos(yaw)))
        R.append(ring)
    reg(loft('roll',R),key,60)
    for t in(-.25,.25):
        ring=[(c[0]+t*L*math.cos(yaw)+math.cos(a)*r*.95*math.sin(yaw),c[1]+math.sin(a)*r*.92,c[2]-t*L*math.sin(yaw)+math.cos(a)*r*.95*math.cos(yaw)) for a in[2*pi*j/8 for j in range(8)]]
        reg(tube('strap',ring,.022,4,True,1),'dk')
roll(1.35,.19,(-.06,.70,-1.80),'w');roll(.8,.14,(.26,.96,-1.66),'x',.12)
def jerry(x,y,z,key,ry=0):
    reg(box('jerry',.34,.46,.18,(x,y,z),(0,ry,0),.035,2),key,id=100+int(x*40));reg(tube('jh',[(x-.1,y+.23,z),(x-.08,y+.3,z),(x+.08,y+.3,z),(x+.1,y+.23,z)],.02,5),'dk')
    for s in(-1,1):reg(box('jx',.3,.035,.02,(x,y,z-.09),(0,ry,s*.8),0),'dk',id=100+int(x*40))
jerry(.56,.53,-1.9,'d');jerry(-.6,.53,-1.9,'b',.08)
# spare track links on the side
for i in range(3):
    p=surf(-1.42-i*.2,.42,.12);a=-1.5
    reg(box('link',.07,.36,.22,p,(0,-.02,.1),.02),'m');q=(p[0]-.05,p[1],p[2]);reg(box('linkg',.07,.12,.1,q,(0,0,.1),.02),'dk')
# tow cable
cb=[surf(a,y,.07) for a,y in((1.3,.74),(1.7,.63),(2.0,.70),(2.35,.60),(2.7,.68),(3.0,.60))];reg(tube('cable',cb,.033,6,res=5),'m');reg(tube('cableeye',[(cb[0][0]+.02,cb[0][1]+.08*math.sin(t),cb[0][2]+.08+.08*math.cos(t)) for t in(0,1.57,3.14,4.71)],.026,5,True),'dk')
# antenna + spring, armoured light with cage
reg(lathe('antb',[(0,.08),(.07,.08),(.09,.05),(.2,.045)],(-.62,.83,-.95),'y',10),'m');reg(poly('ant',[(-.62,1.0,-.95),(-.66,1.8,-1.0),(-.78,2.65,-1.12)],.02),'dk')
L=(-.70,.80,.60)
reg(lathe('lamp',[(-.17,.07),(-.12,.14),(.08,.17),(.1,.17)],L,'z',14),'d');reg(lathe('lens',[(.07,.14),(.11,.13)],L,'z',12),'glass')
reg(poly('cage',[(L[0]-.16,L[1],L[2]+.1),(L[0]-.09,L[1],L[2]+.18),(L[0]+.09,L[1],L[2]+.18),(L[0]+.16,L[1],L[2]+.1)],.014),'dk',id=3);reg(poly('cage',[(L[0],L[1]-.16,L[2]+.1),(L[0],L[1]-.09,L[2]+.18),(L[0],L[1]+.09,L[2]+.18),(L[0],L[1]+.16,L[2]+.1)],.014),'dk',id=3)
# optic pedestal (the optic itself stays a separate part) and painted numeral bars
reg(lathe('ped',[(-.1,.2),(.03,.18),(.06,.14)],(-.42,.90,.22),'y',12),'d')
# ---------------- gun ----------------
cur[0]='gun'
def rr(w,h,n,z,y=0,N=24):return [(math.copysign(abs(math.cos(a))**(2/n),math.cos(a))*w,y+math.copysign(abs(math.sin(a))**(2/n),math.sin(a))*h,z) for a in[2*pi*(j+.5)/N for j in range(N)]]
man=loft('mantlet',[rr(.50,.30,3.4,.02),rr(.62,.40,3.6,.10),rr(.63,.41,3.4,.24),rr(.55,.36,3,.36),rr(.39,.30,2.5,.48),rr(.31,.27,2.1,.64),rr(.27,.255,2,.86),rr(.25,.24,2,1.0),rr(.21,.21,2,1.04)])
g=bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=.13,location=P(.36,.3,.36));g=bpy.context.object;g.scale=(1.6,1,.7);cut(man,g)
coax=lathe('cxc',[(-.2,.06),(.3,.06)],(-.43,.04,.3),'z',10);cut(man,coax);reg(man,'a',55)
reg(lathe('cx',[(-.1,.035),(.24,.035)],(-.43,.04,.3),'z',8),'dk');reg(lathe('trun',[(-.60,.30),(-.56,.35),(.56,.35),(.60,.30)],(0,0,-.05),'x',16),'d')
for x,y in((.5,.25),(-.5,.25),(.5,-.25),(-.5,-.25)):reg(lathe('mb',[(0,.05),(.05,.05)],(x,y,.22),'z',6),'m',id=12)
reg(lathe('brl',[(.95,.195),(1.3,.185),(1.34,.15),(1.62,.145),(2.06,.14),(2.10,.115),(2.95,.10)],n=16),'m')
reg(lathe('evac',[(1.60,.15),(1.68,.215),(1.98,.215),(2.06,.15)],n=16),'b')
for z in(1.12,1.24):reg(lathe('clamp',[(z-.025,.2),(z-.025,.215),(z+.025,.215),(z+.025,.2)],n=14),'dk',id=21)
for z in(2.28,2.38,2.48):reg(lathe('kill',[(z-.025,.118),(z+.025,.116)],n=12),'x',id=22)
reg(lathe('recup',[(.5,.06),(.55,.085),(1.25,.085),(1.3,.05)],(0,.29,0),n=10),'d')
mz=lathe('muz',[(2.86,.12),(2.90,.165),(3.0,.17),(3.02,.22),(3.10,.225),(3.12,.17),(3.2,.17),(3.22,.215),(3.31,.21),(3.35,.17)],n=16)
for z in(3.05,3.265):pass
for z in(3.0,3.17):c=box('slot',.6,.15,.09,(0,0,z+.03),b=0);cut(mz,c)
bore=lathe('bore',[(2.9,.085),(3.5,.085)],n=12);cut(mz,bore);reg(mz,'dk',35,2);reg(lathe('in',[(2.84,.08),(2.95,.08)],n=10),'dk')

# ---------------- evaluate, AO, export ----------------
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
T={'tur':[],'gun':[]};bv=[];off=P(0,.55,.85);allv=[];allf=[]
for o in objs:
    e=o.evaluated_get(dg);m=e.to_mesh();m.transform(o.matrix_world);b=bmesh.new();b.from_mesh(m);bmesh.ops.triangulate(b,faces=b.faces);b.normal_update()
    cs=math.cos(math.radians(o['sm']));d=off if o['part']=='gun' else V((0,0,0));n0=len(allv);b.verts.index_update();allv+=[v.co+d for v in b.verts];allf+=[[n0+v.index for v in f.verts] for f in b.faces]
    for f in b.faces:
        for v in f.verts:
            n=V((0,0,0))
            for g in v.link_faces:
                if g.normal.dot(f.normal)>cs:n+=g.normal*g.calc_area()
            n=n.normalized() if n.length>1e-9 else f.normal;T[o['part']].append((v.co.copy(),n,KEYS.index(o['key']),o['gid'],o['kind'],d))
    b.free();e.to_mesh_clear()
w=3;n0=len(allv);allv+=[V((-w,-w,0)),V((w,-w,0)),V((w,w,0)),V((-w,w,0))];allf.append([n0,n0+1,n0+2,n0+3])
tree=BVHTree.FromPolygons(allv,allf)
dirs=[]
for i in range(28):
    z=1-(i+.5)/28;r=math.sqrt(1-z*z);a=i*2.39996;dirs.append(V((r*math.cos(a),r*math.sin(a),z)))
cache={};out={}
for k,L in T.items():
    S=4000;idx={};P_,N_,I_,F=[],[],[],[]
    for co,n,key,gid,kind,d in L:
        kk=(round(co.x*S),round(co.y*S),round(co.z*S),round(n.x*12),round(n.y*12),round(n.z*12),key,gid)
        j=idx.get(kk)
        if j is None:
            q=V((0,0,1)).rotation_difference(n);hit=0
            for dr in dirs:
                h=tree.ray_cast(co+d+n*.006,q@dr,.55)
                if h[0] is not None:hit+=(1-h[3]/.55)**.6*(dr.z+.15)
            ao=max(0,1-hit/sum(x.z+.15 for x in dirs)*1.15)
            j=idx[kk]=len(P_);P_.append((round(co.x*S),round(co.z*S),round(-co.y*S)));N_.append((round(n.x*127),round(n.z*127),round(-n.y*127)));I_.append((key,gid,kind,round(ao*255)))
        F.append(j)
    F=[f for t in zip(*[iter(F)]*3) if len(set(t))==3 for f in t]
    raw=struct.pack('<II',len(P_),len(F))+np.array(P_,'<i2').tobytes()+np.array(N_,'i1').tobytes()+np.array(I_,'u1').tobytes()
    raw+=b'\0'*(-len(raw)%2)+np.array(F,'<u2').tobytes();out[k]=base64.b64encode(raw).decode();print(k,len(P_),'verts',len(F)//3,'tris',len(raw)//1024,'KB')
open('bl0.js','w').write('export const BL='+json.dumps(out))
for o in bpy.data.objects:
    if o.get('cutter'):o.hide_set(True);o.hide_render=True
    elif o.get('part')=='gun':o.location=o.location+off
bpy.ops.wm.save_as_mainfile(filepath=''+__import__('os').getcwd()+'/turret.blend')
