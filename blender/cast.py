# 鑄件工具：把車體、砲塔這種大件做成「一整塊」連續的殼，不是一片一片的板子拼起來。
# 做法：外形寫成距離函數（裡面是負的、外面是正的），凸起的座、帽簷、護圈用圓角接進去（join），開口用挖的（carve），最後一次變成一張網格再減面。
# 因為從頭到尾是同一張網格、同一個零件編號，光影會連續走過整個外形，中間不會冒出內部線；接縫用 seam() 貼一條細線，不把殼切開。
# 座標照遊戲：x 向左、y 向上、z 向前，單位公尺。函式的 p 是三個 numpy 陣列 (x,y,z)。
# 用法：from blib import *; from steel import *; from cast import *
from blib import *
from steel import put,multi,frame
# ---------------- 基本形 ----------------
def sm_step(t):t=np.clip(t,0,1);return t*t*(3-2*t)
def ball(p,c,r):return np.sqrt((p[0]-c[0])**2+(p[1]-c[1])**2+(p[2]-c[2])**2)-r
def rod(p,a,b,r0,r1=None):
    """兩端是圓頭的桿；r1＝另一頭的半徑"""
    r1=r0 if r1 is None else r1;a=np.array(a,float);d=np.array(b,float)-a;q=[p[i]-a[i] for i in range(3)];t=np.clip(sum(q[i]*d[i] for i in range(3))/(d@d),0,1)
    return np.sqrt(sum((q[i]-d[i]*t)**2 for i in range(3)))-(r0+(r1-r0)*t)
def spin(p,M):
    """M：把點轉進零件自己座標的 3×3（Euler(...).to_matrix().transposed()）"""
    return tuple(M[i][0]*p[0]+M[i][1]*p[1]+M[i][2]*p[2] for i in range(3))
def local(p,c,rot=(0,0,0)):
    """搬到中心在 c、轉了 rot 的零件座標（rot 和 box() 一樣是 YXZ）"""
    return spin((p[0]-c[0],p[1]-c[1],p[2]-c[2]),Euler(rot,'YXZ').to_matrix().transposed())
def block(p,c,h,r=.03,rot=(0,0,0)):
    """圓角方塊：h＝半寬、半高、半深"""
    q=[np.abs(v)-(h[i]-r) for i,v in enumerate(local(p,c,rot))];return np.sqrt(sum(np.maximum(v,0)**2 for v in q))+np.minimum(np.maximum(np.maximum(q[0],q[1]),q[2]),0)-r
def disc(p,c,ax,h,R,r=.02):
    """圓柱（沿 ax，半長 h、半徑 R，邊緣圓角 r）"""
    q=[p[i]-c[i] for i in range(3)];i='xyz'.index(ax);o=[j for j in range(3) if j!=i];a=np.sqrt(q[o[0]]**2+q[o[1]]**2)-(R-r);b=np.abs(q[i])-(h-r);return np.sqrt(np.maximum(a,0)**2+np.maximum(b,0)**2)+np.minimum(np.maximum(a,b),0)-r
def turned(p,c,prof):
    """繞 y 軸的旋轉體，prof＝[(高度, 半徑)…]：只管側面，上下用平面截"""
    y=p[1]-c[1];R=np.interp(y,[a for a,_ in prof],[b for _,b in prof]);a=np.sqrt((p[0]-c[0])**2+(p[2]-c[2])**2)-R;return np.maximum(a,np.maximum(prof[0][0]-y,y-prof[-1][0]))
def tunnel(p,Z,blur=.10):
    """沿 z 的超橢圓斷面長條，Z＝[(z, 半寬, 頂, 底, 方圓度)…]，斷面之間順著過渡"""
    z=p[2];zz=np.linspace(Z[0][0],Z[-1][0],400);g=int(blur/(zz[1]-zz[0]))|1;ker=np.hanning(g+2)[1:-1];ker/=ker.sum();C=[]
    for i in range(1,5):
        v=np.interp(zz,[q[0] for q in Z],[q[i] for q in Z]);v=np.convolve(np.pad(v,g//2,'edge'),ker,'valid');C.append(np.interp(z,zz,v))
    w,t,b,n=C;h=(t-b)/2;u=np.abs(p[0])/w;v=np.abs(p[1]-(t+b)/2)/h;f=(u**n+v**n+1e-12)**(1/n);return (f-1)*np.minimum(w,h)
# ---------------- 接合 ----------------
def join(a,b,k=.06):
    """兩塊鑄在一起，交界是半徑約 k 的圓角"""
    h=np.maximum(k-np.abs(a-b),0)/k;return np.minimum(a,b)-h*h*k*.25
def both(a,b,k=.03):h=np.maximum(k-np.abs(a-b),0)/k;return np.maximum(a,b)+h*h*k*.25
def carve(a,b,k=.02):return both(a,-b,k)
def raised(body,region,h,k=.012):
    """從 body 表面均勻墊高 h 的一塊，形狀由 region 框住：艙蓋、座面順著弧面走，不會翹起來"""
    return both(body-h,region,k)
# ---------------- 變成網格 ----------------
def nets(f,lo,hi,h):
    """表面網格（surface nets）：回傳頂點、四邊形，外面朝外"""
    A=[np.arange(lo[i],hi[i]+h,h,dtype=np.float32) for i in range(3)];X=np.meshgrid(*A,indexing='ij');F=f(tuple(X)).astype(np.float32);del X;S=F<0;n=F.shape
    assert not(S[0].any() or S[-1].any() or S[:,0].any() or S[:,-1].any() or S[:,:,0].any() or S[:,:,-1].any()),'外形超出取樣範圍'
    c=np.zeros([k-1 for k in n],np.int8);O=[(a,b,d) for a in(0,1) for b in(0,1) for d in(0,1)];sl=lambda o:tuple(slice(q,k-1+q) for q,k in zip(o,n))
    for o in O:c+=S[sl(o)]
    act=(c>0)&(c<8);I=np.argwhere(act);idx=-np.ones(act.shape,np.int32);idx[act]=np.arange(len(I));acc=np.zeros((len(I),3));cnt=np.zeros(len(I))
    for a in O:
        for ax in range(3):
            if a[ax]:continue
            b=list(a);b[ax]=1;fa=F[tuple((I+a).T)];fb=F[tuple((I+b).T)];m=(fa<0)!=(fb<0);t=fa[m]/(fa[m]-fb[m]);q=np.array(a,float)[None].repeat(m.sum(),0);q[:,ax]+=t;acc[m]+=q;cnt[m]+=1
    V_=(I+acc/cnt[:,None])*h+np.array(lo);Q=[]
    for ax in range(3):
        u,v=(ax+1)%3,(ax+2)%3;s0=[slice(None)]*3;s1=[slice(None)]*3;s0[ax]=slice(0,-1);s1[ax]=slice(1,None);a,b=S[tuple(s0)],S[tuple(s1)];E=np.argwhere(a!=b);E=E[(E[:,u]>0)&(E[:,v]>0)];out=a[tuple(E.T)]
        def cell(du,dv):
            g=E.copy();g[:,u]-=du;g[:,v]-=dv;return idx[tuple(g.T)]
        q=np.stack([cell(1,1),cell(0,1),cell(0,0),cell(1,0)],1);q[~out]=q[~out][:,::-1];Q.append(q)
    return V_,np.concatenate(Q)
def slope(f,V_,e=.004):
    g=np.zeros_like(V_)
    for i in range(3):d=np.zeros(3);d[i]=e;g[:,i]=f(tuple((V_+d).T))-f(tuple((V_-d).T))
    return g/(2*e)
def snap(f,V_,n=4,lim=.012):
    """把頂點推到真正的表面上，消掉取樣格子的階梯"""
    for _ in range(n):g=slope(f,V_);d=f(tuple(V_.T))[:,None]*g/np.maximum((g*g).sum(1),.05)[:,None];V_=V_-np.clip(d,-lim,lim)
    return V_
def casting(name,f,lo,hi,tris,tone,h=.016,sm=50,id=None,paint=()):
    """整塊鑄件：tris＝減到幾個三角形；paint＝[(範圍函式, 色調)…]，落在範圍裡的面換色調（開口裡面塗黑用），仍是同一個零件編號。回傳表面函式，給 seam()、touch() 用"""
    V_,Q=nets(f,lo,hi,h);V_=snap(f,V_);o=mesh(name,[P(*v) for v in V_],[tuple(int(i) for i in q) for q in Q]);b=bmesh.new();b.from_mesh(o.data);bmesh.ops.triangulate(b,faces=b.faces);b.to_mesh(o.data);b.free()
    m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,tris/len(o.data.polygons));m.use_collapse_triangulate=True
    bpy.context.view_layer.update();me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()));bpy.data.objects.remove(o)
    W=np.array([v.co for v in me.vertices]);W=np.stack([W[:,0],W[:,2],-W[:,1]],1);W=snap(f,W,3,.006);T=[tuple(q.vertices) for q in me.polygons];C=W[np.array(T)].mean(1);tag=np.array([tone]*len(T),object)
    for rg,t in paint:tag[rg(tuple(C.T))]=t
    F={}
    for t,k in zip(T,tag):F.setdefault(k,[]).append(t)
    multi(name,[tuple(v) for v in W],F,sm,id);print(name,'鑄件',len(Q)*2,'→',len(T),'面',flush=True);return f
# ---------------- 貼在表面上的線 ----------------
def touch(f,p,d):
    """從外面的 p 沿 d 方向碰到表面的點"""
    p=np.array(p,float);d=np.array(d,float);d/=np.linalg.norm(d)
    for _ in range(200):
        v=float(f(tuple(p[:,None]))[0])
        if v<.0004:break
        p=p+d*max(v*.6,.0004)
    return p
def seam(f,pts,w=.02,tone='DK',id=None,lift=.0035,closed=False):
    """刻線：順著表面走的一條細帶。pts＝已經在表面上的點（touch() 找）"""
    q=np.array(pts,float);n=slope(f,q);n/=np.linalg.norm(n,axis=1)[:,None];t=np.roll(q,-1,0)-np.roll(q,1,0)
    if not closed:t[0]=q[1]-q[0];t[-1]=q[-1]-q[-2]
    s=np.cross(n,t);s/=np.linalg.norm(s,axis=1)[:,None];a=snap(f,q+s*w/2,2)+n*lift;b=snap(f,q-s*w/2,2)+n*lift;N=len(q);vs=[tuple(v) for v in a]+[tuple(v) for v in b]
    fs=[(i,N+i,N+(i+1)%N,(i+1)%N) for i in range(N if closed else N-1)];p=[np.array(vs[k]) for k in fs[0]]
    if np.cross(p[1]-p[0],p[2]-p[0])@n[0]<0:fs=[k[::-1] for k in fs]
    multi('seam',vs,{tone:fs},60,id)
