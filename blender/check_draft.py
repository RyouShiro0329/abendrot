"""座機草模的檢查：讀工作台的 .bin（workbench/tools/export_models.gd 匯出的），拿真的三角面去比。
  一、手臂從 -26 度掃到 +54 度（遊戲的俯仰範圍），手臂、砲、側裝甲有沒有插進車體、骨盆、腿、飛彈架
  二、上半身左右轉一圈（每 15 度、砲管平放），車體、手臂有沒有撞到腿和骨盆
  三、走路整個循環：兩條腿互相、腿和車體骨盆有沒有相撞；同一條腿的三節只在關節半徑以內可以重疊
  四、懸空：每個部位拆成一塊塊連通的零件，用真的三角面量距離，離主體超過 GAP 就算懸空（tests/check-floating.py 用外框盒量，斜的桿子量不準）
  五、重心、接地壓力、膝關節液壓缸的力（算式都印出來；各部位重量見 docs/DESIGN.md「彈藥與改裝」的重量表）
用法：blender --background --python blender/check_draft.py -- 資料夾/me_b1.bin [更多 .bin]
撞到就回傳 1。本來就要咬在一起的關節（砲耳軸、髖、膝、踝）在 JOINT 的半徑以內不算。"""
import json,struct,sys,math,os
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
JOINT=dict(arm=.52,hip=.46,knee=.50,ank=.36)
GAP=.02
ARMS={'cannon','gat','plR','plL'}
def load(p):
    b=open(p,'rb').read();n=struct.unpack_from('<I',b)[0];h=json.loads(b[4:4+n]);d=b[4+n:];M=[]
    for m in h['meshes']:
        v,i,a=m['v'],m['i'],m['at'];q=np.frombuffer(d,'<u2',v*4,a).reshape(-1,4)[:,:3]/65535*np.array(m['size'])+np.array(m['min'])
        f=np.frombuffer(d,'<u4' if m['wide'] else '<u2',i,a+v*(20 if m['tint'] else 16)).reshape(-1,3);M.append((q,f.astype(int)))
    return h,M
def mat(t):A=np.eye(4);A[:3,0],A[:3,1],A[:3,2],A[:3,3]=t[0:3],t[3:6],t[6:9],t[9:12];return A
def rot(ax,a):
    A=np.eye(4);c,s=math.cos(a),math.sin(a);i,j=((1,2),(2,0),(0,1))[ax];A[i,i]=c;A[i,j]=-s;A[j,i]=s;A[j,j]=c;return A
def world(h,local):
    W=[]
    for i,n in enumerate(h['nodes']):W.append(W[n['p']]@local[i] if n['p']>=0 else local[i])
    return W
def tree(v,f):return BVHTree.FromPolygons(v.tolist(),f.tolist())
def meet(a,b):
    """兩個三角面實際相交的位置（互相穿過的邊的交點平均）。長條的面很大，用形心會把關節裡的接觸誤算到外面去"""
    P=[]
    for s,t in((a,b),(b,a)):
        n=np.cross(t[1]-t[0],t[2]-t[0]);d=(s-t[0])@n
        for i in range(3):
            j=(i+1)%3
            if d[i]*d[j]<0:
                p=s[i]+(s[j]-s[i])*d[i]/(d[i]-d[j])
                if all(np.cross(t[(k+1)%3]-t[k],p-t[k])@n>=-1e-9 for k in range(3)):P.append(p)
    return np.mean(P,0) if P else (a.mean(0)+b.mean(0))/2
def hits(A,B,skip):
    """A、B＝[(頂點, 面, 名稱)]；回傳 {(a,b): 相交的面數}，skip(點)＝這一處是關節，不算"""
    out={}
    TB=[(tree(v,f),v,f,n) for v,f,n in B]
    for v,f,n in A:
        ta=tree(v,f)
        for tb,vb,fb,m in TB:
            k=[p for p in(meet(v[f[i]],vb[fb[j]]) for i,j in ta.overlap(tb)) if not skip(p)]
            if k:out[(n,m)]=(len(k),np.mean(k,0).round(2).tolist())
    return out
def loose(v,f):
    """一個部位裡沒有碰到主體的零件：回傳 [(離最近的零件多遠, 中心)]"""
    _,inv=np.unique(v.round(3),axis=0,return_inverse=True);inv=inv.ravel();p=list(range(inv.max()+1))
    def r(q,x):
        while q[x]!=x:q[x]=q[q[x]];x=q[x]
        return x
    for t in inv[f]:
        for q in t[1:]:p[r(p,q)]=r(p,t[0])
    c=np.array([r(p,inv[t[0]]) for t in f]);K=[f[c==k] for k in sorted(set(c.tolist()))];T=[tree(v,k) for k in K];P=[v[np.unique(k)] for k in K];q=list(range(len(K)));near=[9.]*len(K)
    for i in range(len(K)):
        for j in range(i):
            if (np.maximum(P[i].min(0)-P[j].max(0),P[j].min(0)-P[i].max(0))>.3).any():continue
            d=0 if T[i].overlap(T[j]) else min(min(T[j].find_nearest(Vector(x))[3] for x in P[i]),min(T[i].find_nearest(Vector(x))[3] for x in P[j]))
            near[i],near[j]=min(near[i],d),min(near[j],d)
            if d<GAP:q[r(q,i)]=r(q,j)
    R=[r(q,i) for i in range(len(K))];size={k:sum(len(K[i]) for i in range(len(K)) if R[i]==k) for k in set(R)};main=max(size,key=size.get)
    return [(round(near[i],3),P[i].mean(0).round(2).tolist()) for i in range(len(K)) if R[i]!=main]
def run(path):
    h,M=load(path);N=h['nodes'];base=[mat(n['t']) for n in N];name=os.path.basename(path)[:-4];bad=0
    legs={s:[i for i,n in enumerate(N) if n['k']=='leg'+s and n['m']>=0] for s in 'LR'}        # 大腿、小腿、腳掌的順序
    key=[n['k'] for n in N]
    def geo(W,ids):return [((M[N[i]['m']][0]@W[i][:3,:3].T)+W[i][:3,3],M[N[i]['m']][1],key[i] if not key[i].startswith('leg') else key[i]+str(legs[key[i][3]].index(i))) for i in ids]
    mesh=[i for i,n in enumerate(N) if n['m']>=0];arm=[i for i in mesh if N[i]['k'] in ARMS]
    under=lambda i,a:i==a or (N[i]['p']>=0 and under(N[i]['p'],a));up=[i for i in mesh if under(i,h['tur'])];leg=legs['L']+legs['R'];pel=[i for i in mesh if i not in up and i not in leg]
    W0=world(h,base);ax=W0[h['arm']][:3,3];C=geo(W0,mesh)
    allv=np.vstack([c[0] for c in C]);tri=sum(len(c[1]) for c in C)
    print(f'=== {name}：{tri} 面，寬 {np.ptp(allv[:,0]):.2f} 高 {allv[:,1].max():.2f}（不含天線 {max(c[0][c[0][:,0].argsort()][:,1].max() if c[2]!="hull" else 0 for c in C):.2f} 以飛彈架、手臂計） 長 {np.ptp(allv[:,2]):.2f}，最低點 {allv[:,1].min():+.3f}')
    body=[i for i in mesh if i not in arm]
    skip=lambda p:np.hypot(p[1]-ax[1],p[2]-ax[2])<JOINT['arm'] and abs(p[0])<1.12
    tot={}
    for d in range(-26,55,8):
        L=list(base);L[h['arm']]=base[h['arm']]@rot(0,-math.radians(min(d,54.4)))
        for i,s,t in h.get('slide',[]):L[i]=L[i].copy();L[i][0,3]+=s*(np.interp(min(d,54.4),*zip(*t))-np.interp(0,*zip(*t)))      # 武器抬高時往外滑（scripts/units/gun_slide.gd）
        for k,v in hits(geo(world(h,L),arm),geo(W0,body),skip).items():tot.setdefault(k,[]).append((d,*v))
    print(' 手臂俯仰 -26～54：','沒有穿模' if not tot else '');[print('   撞',k,v[:4]) for k,v in tot.items()];bad+=len(tot)
    tot={}
    for d in range(0,360,15):
        L=list(base);L[h['tur']]=base[h['tur']]@rot(1,math.radians(d));r0=lambda p:np.hypot(p[0],p[2])<.92 and p[1]>W0[h['tur']][1,3]-.16
        for k,v in hits(geo(world(h,L),up),geo(W0,leg+pel),r0).items():tot.setdefault(k,[]).append((d,*v))
    print(' 上半身轉一圈：','沒有穿模' if not tot else '');[print('   撞',k,len(v),v[:3]) for k,v in tot.items()];bad+=len(tot)
    tot={};w=h['walk']
    for fi,fr in enumerate(w['frames']):
        L=list(base)
        for j,i in enumerate(w['nodes']):L[i]=mat(fr[j*12:j*12+12])
        W=world(h,L);J={s:[W[i][:3,3] for i in legs[s]] for s in 'LR'}
        for s in 'LR':J[s][2]=W[legs[s][2]][:3,:3]@np.array([0,h.get('ank',.38),0])+J[s][2]
        jo=lambda p:any(np.linalg.norm(p[1:]-J[s][k][1:])<r and abs(p[0]-J[s][k][0])<.5 for s in 'LR' for k,r in enumerate((JOINT['hip'],JOINT['knee'],JOINT['ank'])))
        for A,B in((geo(W,legs['L']),geo(W,legs['R'])),(geo(W,leg),geo(W,pel+[i for i in up if i not in arm])),*[(geo(W,[legs[s][a]]),geo(W,[legs[s][a+1]])) for s in 'LR' for a in(0,1)],*[(geo(W,[legs[s][0]]),geo(W,[legs[s][2]])) for s in 'LR']):
            for k,v in hits(A,B,jo).items():tot.setdefault(k,[]).append((fi,*v))
    print(f' 走路 {len(w["frames"])} 幀：','沒有穿模' if not tot else '');[print('   撞',k,len(v),v[:3]) for k,v in tot.items()];bad+=len(tot)
    fl=[(key[i],*x) for i in mesh for x in loose(*M[N[i]['m']])];print(' 懸空：','沒有' if not fl else '');[print('   ',*x) for x in fl];bad+=len(fl)
    # ---- 重心與接地 ----
    G={}                                                     # 表面積加權的形心：鋼板件的重量大致跟著表面走
    for v,f,n in C:
        t=v[f];a=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)/2;G.setdefault(n,[]).append((a.sum(),(t.mean(1)*a[:,None]).sum(0)/a.sum()))
    cen=lambda *ks:(lambda L:sum(a*c for a,c in L)/sum(a for a,_ in L))([x for k in ks for x in G.get(k,[])])
    Tz=W0[h['tur']][:3,3];eng=Tz+np.array([0,.5,-1.35]);amm=Tz+np.array([0,.45,-.95])
    parts=[('車體裝甲、平台',13.0,cen('hull')),('骨盆',3.0,cen('hull')*0+np.array([0,W0[h['root']+1][1,3]-.05,0])),('前裝甲',1.0,cen('plF')),('側裝甲',1.0,cen('plL','plR')),('腿',8.0,cen(*[f'leg{s}{k}' for s in 'LR' for k in range(3)])),('柴油引擎',3.0,eng),('75 砲含砲臂',4.5,cen('cannon')),('旋轉機砲',2.4,cen('gat')),('飛彈架',2.6,cen('podL','podR')),('彈藥、油',1.65,amm)]
    m=sum(p[1] for p in parts);c=sum(p[1]*p[2] for p in parts)/m
    foot=[geo(W0,[legs[s][2]])[0] for s in 'LR'];ar=0;zz=[];xx=[]
    import bpy,bmesh
    from mathutils.geometry import convex_hull_2d,tessellate_polygon
    for v,f,_ in foot:                                       # 接地面積：離地 7 公分以內的零件投影，兩公分一格
        t=v[f];low=t[(t[:,:,1]<.13).all(1)];g=set()
        for q in low:
            a,b,d=q[:,[0,2]];n=max(2,int(max(np.linalg.norm(b-a),np.linalg.norm(d-a))/.015))
            for i in range(n+1):
                for j in range(n+1-i):p=a+(b-a)*i/n+(d-a)*j/n;g.add((int(p[0]//.02),int(p[1]//.02)))
        ar+=len(g)*.0004;zz+=[v[v[:,1]<.13][:,2].min(),v[v[:,1]<.13][:,2].max()];xx+=[np.abs(v[v[:,1]<.13][:,0]).min(),np.abs(v[v[:,1]<.13][:,0]).max()]
    F=m*9.81
    print(f' 重量 {m:.2f} 噸，重心 x {c[0]:+.2f} 高 {c[1]:.2f} z {c[2]:+.2f}；腳掌前後 z {min(zz):+.2f}～{max(zz):+.2f}，離前緣 {max(zz)-c[2]:.2f}、後緣 {c[2]-min(zz):.2f} 公尺 →','在腳掌裡' if min(zz)<c[2]<max(zz) else '倒')
    print('   '+'、'.join(f'{a} {b} 噸 z{p[2]:+.2f}' for a,b,p in parts))
    print(f' 接地：兩腳共 {ar:.2f} 平方公尺 → {m:.2f}×9.81÷{ar:.2f}＝{F/ar:.0f} kPa（站立），單腳 {2*F/ar:.0f} kPa（跨步）；M26 是 86 kPa（12.5 psi）')
    if not min(zz)+.2<c[2]<max(zz)-.2:bad+=1
    for s in 'L':
        hip,kn=W0[legs[s][0]][:3,3],W0[legs[s][1]][:3,3];lev=abs(kn[2]-c[2]);T=F*lev
        print(f' 膝：離重心線 {lev:.2f} 公尺，單腳支撐的力矩 {F:.0f} kN×{lev:.2f}＝{T:.0f} kN·m')
        for r,n,bore in HYD.get(name,[]):p=T/r/(n*math.pi/4*bore**2)/1000;print(f'   {n} 支內徑 {bore*100:.0f} 公分的缸、力臂 {r:.2f} 公尺 → {p:.1f} MPa（{p*145:.0f} psi）；兩腳站立減半 {p*72.5:.0f} psi')
    return bad
HYD={'me_b1':[(.28,2,.24)],'me_b2':[(.33,2,.26)],'me_b3':[(.25,2,.20)]}        # 模型上看得到的缸：力臂、支數、內徑
if __name__=='__main__':
    n=sum(run(p) for p in sys.argv[sys.argv.index('--')+1:]);print('全部通過' if not n else f'有 {n} 項要看');sys.exit(bool(n))
