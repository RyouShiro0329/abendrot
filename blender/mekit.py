# 座機草模共用的建模工具（me_b1.py、me_b2.py、me_b3.py 用；2027-01-01）。底子是 blib.py，這裡只加草模用得到的。
# 座標：上半身全部寫在「砲塔座標」（原點＝車體 bodyH 再往上 .45，x 向左、y 向上、z 向前），save() 再換算成各部位自己的原點，
#   所以寫的時候看到的相對位置就是裝起來的位置。腿三節各自寫在自己的座標：大腿原點在髖、小腿在膝、腳掌在腳踝正下方的地面，y 朝上端，
#   大腿的 +z 朝膝蓋彎出去的方向，小腿相反（和 scripts/units/leg.gd 的 solve() 一致）。
# 輸出：<檔名>_bl.js（和別的 *_bl.js 同格式，不進 bl.js）、<檔名>.json（站姿、腿長、各部位的位置；abendrot-godot/tools/draft_units.gd 讀它組成單位）。
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from blib import *
ARM=(0,.62,.1);FAT=.72                       # FAT：旋轉體的邊數打幾折，草模抓 1.8 萬面以內用
ORG={}                                      # 部位 → 它的原點在砲塔座標的哪裡（位置, 旋轉 x, 旋轉 z）；沒寫的就是砲塔原點
def part(k,pos=(0,0,0),rx=0,rz=0):cur[0]=k;ORG[k]=(pos,rx,rz)
def put(o,key,id=None,sm=35,kind=None):
    if isinstance(key,tuple):key,kind=key
    return reg(o,key,sm,kind,id)
def frame(d):
    w=V(d).normalized();u=V((0,1,0)).cross(w);u=u.normalized() if u.length>.05 else V((1,0,0));return u,w.cross(u),w
def lat(prof,p,d,n,key,id=None,cap0=True,cap1=True,sm=40,turn=.5,kind=None):
    """沿 d 方向的旋轉體，prof＝[(沿軸距離, 半徑)…]；由後往前走，右手邊是外面，凹進去的孔可以直接接著寫"""
    if n>8:n=max(8,round(n*FAT))
    u,v,w=frame(d);p=V(p);vs=[];fs=[];R=[]
    for t,r in prof:
        if r<1e-4:R.append([len(vs)]*n);vs.append(P(*(p+w*t)));continue
        R.append(list(range(len(vs),len(vs)+n)))
        for j in range(n):a=2*pi*(j+turn)/n;vs.append(P(*(p+w*t+u*math.cos(a)*r+v*math.sin(a)*r)))
    for a,b in zip(R,R[1:]):
        for j in range(n):
            f=[]
            for k in(a[j],a[(j+1)%n],b[(j+1)%n],b[j]):
                if k not in f:f.append(k)
            if len(f)>2:fs.append(tuple(f))
    if cap0 and len(set(R[0]))>1:fs.append(tuple(reversed(R[0])))
    if cap1 and len(set(R[-1]))>1:fs.append(tuple(R[-1]))
    return put(mesh('lat',vs,fs),key,id,sm,kind)
def drum(a,b,r,n,key,id=None,ch=.03,kind=None,sm=40):
    """a 到 b 的圓柱，兩端倒角"""
    a,b=V(a),V(b);L=(b-a).length;return lat([(0,r-ch),(ch,r),(L-ch,r),(L,r-ch)],a,b-a,n,key,id,sm=sm,kind=kind)
def rod(a,b,r,key,id=None,n=6,kind=None):a,b=V(a),V(b);return lat([(0,r),((b-a).length,r)],a,b-a,n,key,id,sm=50,kind=kind)
def line(pts,r,key,id=None,n=6,cyc=False):return put(poly('ln',pts,r,cyc,n),key,id,50)
def hose(pts,r,key='copper',id=None,n=6):return put(tube('hs',pts,r,n,res=2),key,id,50)
def bx(w,h,d,c,key,id=None,rot=(0,0,0),b=.02,taper=1,kind=None,sm=35):
    if min(w,h,d)<.13 and max(w,h,d)<.5:b=0                                                  # 小方塊遠看不出倒角，省面
    return put(box('bx',w,h,d,c,rot,b=b,taper=taper),key,id,sm,kind)
def solid(pts,key,id=None,b=.02,kind=None,sm=30):
    """一群點的凸包：斜面裝甲、鑄件的楔形塊都用它，平的面自動併成一片"""
    bm=bmesh.new();[bm.verts.new(P(*p)) for p in pts];r=bmesh.ops.convex_hull(bm,input=bm.verts)
    for v in [v for v in bm.verts if not v.link_faces]:bm.verts.remove(v)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bmesh.ops.dissolve_limit(bm,angle_limit=.03,verts=bm.verts,edges=bm.edges)
    m=bpy.data.meshes.new('solid');bm.to_mesh(m);bm.free();o=bpy.data.objects.new('solid',m);bpy.context.collection.objects.link(o)
    if b:bev(o,b,1)
    return put(o,key,id,sm,kind)
def ext(ring,d,key,id=None,b=0,kind=None,sm=30):
    """一圈點沿 d 拉出厚度（可以是凹多邊形）"""
    n=len(ring);d=V(d);vs=[P(*p) for p in ring]+[P(*(V(p)+d)) for p in ring]
    o=fix(mesh('ext',vs,[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]))
    if b:bev(o,b,1)
    return put(o,key,id,sm,kind)
def beam(a,b,w,h,key,id=None,up=(0,1,0),kind=None,bev_=0):
    """方管：a 到 b，寬 w、高 h"""
    a,b=V(a),V(b);d=(b-a).normalized();u=V(up)-d*V(up).dot(d);u=(u if u.length>.05 else V((1,0,0))-d*d.x).normalized();r=u.cross(d)
    R=[[tuple(p+r*x*w/2+u*y*h/2) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))] for p in(a,b)]
    o=loft('beam',R)
    if bev_:bev(o,bev_,1)
    return put(o,key,id,30,kind)
def ibeam(a,b,w,h,t,key,id=None,up=(0,1,0),kind=None):
    a,b=V(a),V(b);d=(b-a).normalized();u=V(up)-d*V(up).dot(d);u=(u if u.length>.05 else V((1,0,0))-d*d.x).normalized();r=u.cross(d)
    pr=[(-w/2,-h/2),(w/2,-h/2),(w/2,-h/2+t),(t/2,-h/2+t),(t/2,h/2-t),(w/2,h/2-t),(w/2,h/2),(-w/2,h/2),(-w/2,h/2-t),(-t/2,h/2-t),(-t/2,-h/2+t),(-w/2,-h/2+t)]
    return put(loft('ib',[[tuple(p+r*x+u*y) for x,y in pr] for p in(a,b)]),key,id,30,kind)
def plate(c,n,w,h,t,key,id=None,up=(0,1,0),b=.012,corner=0,kind=None):
    """貼在面上的鋼板：中心 c、朝 n、寬 w、高 h、厚 t（往 n 長出去，往裡埋 2 公分）"""
    n=V(n).normalized();u=V(up)-n*V(up).dot(n);u.normalize();r=u.cross(n);c=V(c);q=[]
    k=corner or 0;pts=[(-w/2+k,-h/2),(w/2-k,-h/2),(w/2,-h/2+k),(w/2,h/2-k),(w/2-k,h/2),(-w/2+k,h/2),(-w/2,h/2-k),(-w/2,-h/2+k)] if k else [(-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)]
    return ext([tuple(c-n*.02+r*x+u*y) for x,y in pts],n*(t+.02),key,id,b,kind)
def grid(c,n,w,h,m,key='dk',bar='m',up=(0,1,0),t=.05,frame_='b'):
    """格柵：深色底板、m 條擋板、外框"""
    n=V(n).normalized();u=V(up)-n*V(up).dot(n);u.normalize();r=u.cross(n);c=V(c);plate(c,n,w,h,.005,'dk',60,up,0,kind=0)
    for i in range(m):
        p=c+u*(h*((i+.5)/m-.5));a=(u*.8+n*.6)
        ext([tuple(p+r*x*w/2+a*y*(h/m*.42)+n*t*.5) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))],(n*.8-u*.6)*.014,bar,61+i%2)
    if frame_:
        for s in(-1,1):beam(c+r*s*w/2-u*h/2,c+r*s*w/2+u*h/2,.05,t*2,frame_,64,up=n);beam(c+u*s*h/2-r*(w/2+.025),c+u*s*h/2+r*(w/2+.025),.05,t*2,frame_,64,up=n)
def caps(ps,d,r=.035,h=.03,key='m',n=4):
    """大螺栓頭：只用在看得見的大法蘭"""
    for p in ps:lat([(-.01,r),(h,r*.85)],p,d,n,key,9,cap0=False,sm=20,kind=2)
def ringcaps(c,d,R,m,r=.035,h=.03,key='m',a0=0):
    u,v,w=frame(d);c=V(c);caps([c+u*math.cos(2*pi*i/m+a0)*R+v*math.sin(2*pi*i/m+a0)*R for i in range(m)],d,r,h,key)
def cyl(a,b,r,key='d',id=None,part_=.62,n=12,rod_='c'):
    """液壓缸：缸筒、兩端的缸蓋、密封壓蓋、活塞桿（亮鋼）。a＝缸底、b＝桿端"""
    a,b=V(a),V(b);d=b-a;L=d.length;q=L*part_
    lat([(0,r*1.12),(.09,r*1.12),(.09,r),(q-.09,r),(q-.09,r*1.14),(q,r*1.10)],a,d,n,key,id,cap0=False)
    lat([(q-.02,r*.56),(L,r*.56)],a,d,max(6,n-4),(rod_,2),id,sm=50);return (b-a).normalized()
def eye(c,ax,r,w,key='m',n=10,id=None):
    """鉸接耳：一段短圓筒加銷頭"""
    c,ax=V(c),V(ax).normalized();drum(c-ax*w/2,c+ax*w/2,r,n,key,id,.015);lat([(0,r*.5),(w/2+.03,r*.5)],c,ax,8,'brass',cap0=False);lat([(0,r*.5),(w/2+.03,r*.5)],c,-ax,8,'brass',cap0=False)
def joint(w,r,n=18,key='b',cap='m',s=1,m=8):
    """腿關節的軸承殼：沿 x，外側的軸承蓋加一圈大螺栓"""
    lat([(-w,r*.80),(-w+.05,r),(w-.05,r),(w,r*.80)],(0,0,0),(1,0,0),n,key)
    for q in(s,-s):
        lat([(w-.01,r*.74),(w+.035,r*.70),(w+.04,r*.36),(w+.07,r*.33)],(0,0,0),(q,0,0),n,cap,cap0=False,kind=2)
        if q==s:ringcaps((q*(w+.03),0,0),(q,0,0),r*.55,m,.03,.025,'c')
def edge(pts,r=.016,key='c'):
    """磨到露鋼的稜線"""
    for a,b in zip(pts,pts[1:]):beam(a,b,r*2,r*2,(key,2),200,up=(.3,1,.2))
def gun75(x=-1.42,y=.04,z0=.55,key='b',sleeve='m',brake=1,fat=1.0):
    """75 公釐砲管（手臂座標換成砲塔座標後寫）：砲套、砲管、制退器，砲口是空的。砲口在手臂座標 z 3.35，和現在的座機一樣"""
    c=(x+ARM[0],y+ARM[1],ARM[2]);n=14;f=fat
    lat([(z0,.17*f),(z0+.06,.20*f),(1.15,.19*f),(1.18,.165*f),(1.7,.15),(1.73,.128),(2.4,.118),(2.95,.108)],c,(0,0,1),n,key)
    bore=[(3.35,.075),(3.02,.066),(3.02,0)]
    if brake:                              # 雙室制退器：兩道擋盤，中間的側窗挖空
        pr=[(2.88,.108),(2.90,.165),(2.99,.170),(3.00,.118),(3.09,.118),(3.10,.205),(3.17,.210),(3.18,.118),(3.25,.118),(3.26,.190),(3.34,.185),(3.35,.15)]
        lat(pr+bore,c,(0,0,1),n,('m',2),sm=30,cap1=False,cap0=False)
        for s in(-1,1):beam((c[0],c[1]+s*.15,c[2]+2.95),(c[0],c[1]+s*.15,c[2]+3.3),.13,.06,('m',2))
    else:lat([(2.9,.108),(2.96,.145),(3.33,.14),(3.35,.12)]+bore,c,(0,0,1),n,('m',2),sm=30,cap1=False,cap0=False)
    for z in(2.3,2.42):lat([(z-.022,.13),(z+.022,.128)],c,(0,0,1),12,'x',22,kind=0)
    return c
def rotor(key='m'):
    """旋轉機砲的六根砲管，原點在轉軸（手臂座標 1.42, .02, .75），長 1.75"""
    o=(1.42,ARM[1]+.02,ARM[2]+.75);part('rot',o)
    for i in range(6):
        a=i/6*2*pi;p=(o[0]+math.cos(a)*.165,o[1]+math.sin(a)*.165,o[2]);lat([(0,.052),(1.58,.048),(1.60,.066),(1.75,.064),(1.75,.036),(1.60,.030),(1.60,0)],p,(0,0,1),7,('m' if i%2 else 'd',2),10+i*40,cap0=False,cap1=False)
    for z,r,k in((.30,.25,'b'),(.95,.24,'d'),(1.48,.24,'b')):lat([(z-.05,r-.02),(z-.035,r),(z+.035,r),(z+.05,r-.02)],o,(0,0,1),14,k)
    lat([(0,.08),(1.5,.07),(1.56,.03)],o,(0,0,1),8,'d')
def save(path,meta):
    """換算原點、烘焙、寫檔"""
    bpy.context.view_layer.update()
    for o in objs:
        pos,rx,rz=ORG.get(o['part'],((0,0,0),0,0));M=Matrix.Translation(P(*pos))@Euler((rx,-0.0,0)).to_matrix().to_4x4()@Matrix.Rotation(-rz,4,'Y')
        M=M.inverted();o.matrix_world=M@o.matrix_world
    bpy.context.view_layer.update();out=bake();n=os.path.splitext(path)[0]
    open(n+'_bl.js','w').write('export const ME='+json.dumps(out))
    meta['org']={k:[list(p),rx,rz] for k,(p,rx,rz) in ORG.items()};open(n+'.json','w').write(json.dumps(meta,ensure_ascii=False,indent=1)+'\n')
