"""座機配件的穿模與懸空檢查：讀 workbench/tools/export_models.gd -- --mods=… 匯出的 mod_*.bin，只看配件（節點名稱 look_ 開頭）。
  一、手臂從 -26 度掃到 +54 度，主砲在原位與後座到底（-.60）各一次：配件有沒有碰到別的零件
  二、上半身轉一圈（每 15 度，砲管平放、壓到底、抬到底）：上半身的配件撞腿與骨盆、腿與骨盆的配件撞上半身
  三、走路整個循環：腿與骨盆的配件撞另一條腿、同一條腿的別節、骨盆、上半身
  四、懸空：配件和它裝的那一件合起來看，每一塊都要連得到主體（間隙 .02 公尺以內）
配件和它自己裝的那一件本來就要接觸，不算穿模。
用法：blender --background --python blender/check_fit.py -- 資料夾/mod_0.bin [更多]；有問題就回傳 1。看不到撞在哪裡時加 --all 會把每個角度都印出來"""
import sys,os,math,json
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from check_draft import load,mat,rot,world,tree,meet
def box(v):return v.min(0),v.max(0)
class Geo:
    """每個網格的三角面樹只建一次：把對方的頂點換到自己的座標再比，掃角度時快很多"""
    def __init__(s,M):s.M=M;s.T={}
    def at(s,m,W):return s.M[m][0]@W[:3,:3].T+W[:3,3]
    def hit(s,a,Wa,b,Wb):
        va,vb=s.at(a,Wa),s.at(b,Wb);la,ha=box(va);lb,hb=box(vb)
        if (la>hb).any() or (lb>ha).any():return None
        k=lambda v,f,l,h:f[((v[f].min(1)<=h)&(v[f].max(1)>=l)).all(1)]
        fa,fb=k(va,s.M[a][1],lb,hb),k(vb,s.M[b][1],la,ha)
        if not len(fa) or not len(fb):return None
        P=[meet(va[fa[i]],vb[fb[j]]) for i,j in tree(va,fa).overlap(tree(vb,fb))]
        return (len(P),np.mean(P,0).round(2).tolist()) if P else None
def run(path,every=False):
    h,M=load(path);N=h['nodes'];base=[mat(n['t']) for n in N];g=Geo(M);name=h['name'];bad=0;out={}
    mesh=[i for i,n in enumerate(N) if n['m']>=0];look=[i for i in mesh if n_(N,i).startswith('look_')]
    under=lambda i,a:i==a or (N[i]['p']>=0 and under(N[i]['p'],a))
    up={i for i in mesh if under(i,h['tur'])};arm={i for i in mesh if under(i,h['arm'])};low=set(mesh)-up
    leg={i for i in low if str(N[i]['k']).startswith('leg')};side=lambda i:N[i]['k']
    host=lambda i:N[i]['p']
    barrel=[i for i in arm if N[i]['n'].endswith('_meshes1')]
    def pairs(A,B):return [(a,b) for a in A for b in B if a in look and b!=host(a) and host(b)!=a and not (b in look and host(a)==host(b) and slot(N,a)==slot(N,b))]
    W0=world(h,base)
    def go(tag,W,P):
        for a,b in P:
            r=g.hit(N[a]['m'],W[a],N[b]['m'],W[b])
            if r:out.setdefault((n_(N,a),n_(N,b) if b in look else N[b]['n']),[]).append((tag,*r))
    A=look;al=[i for i in look if i in arm];ot=[i for i in look if i not in arm and i in up]
    near=[i for i in mesh if i not in leg]
    Parm=pairs(al,mesh)+pairs(ot,mesh)
    Pfix=pairs(ot,[i for i in up if i not in arm])
    go('靜止',W0,Pfix)
    Parm=[p for p in Parm if (p[0] in arm)!=(p[1] in arm)]+[p for p in Parm if p[0] in arm and p[1] in arm]
    for d in list(range(-26,55,8))+[54]:
        for back in(0,-.6):
            L=list(base);L[h['arm']]=base[h['arm']]@rot(0,-math.radians(d))
            for b in barrel:L[b]=base[b]@mat([1,0,0,0,1,0,0,0,1,0,0,back])
            go(f'俯仰{d}'+('後座' if back else ''),world(h,L),Parm if not back else [p for p in Parm if p[0] in barrel or p[1] in barrel or host(p[0]) in barrel or host(p[1]) in barrel])
    Pt=pairs([i for i in look if i in up],low)+pairs([i for i in look if i in low],up)
    for d in range(0,360,15):
        for e in(0,-26,54):
            L=list(base);L[h['tur']]=base[h['tur']]@rot(1,math.radians(d));L[h['arm']]=base[h['arm']]@rot(0,-math.radians(e));go(f'轉{d}俯仰{e}',world(h,L),Pt)
    w=h['walk'];Pw=pairs([i for i in look if i in low],mesh)+pairs([i for i in look if i in up],leg)
    for fi,fr in enumerate(w['frames']):
        L=list(base)
        for j,i in enumerate(w['nodes']):L[i]=mat(fr[j*12:j*12+12])
        go(f'走路{fi}',world(h,L),Pw)
    tri=sum(len(M[N[i]['m']][1]) for i in mesh);own=sum(len(M[N[i]['m']][1]) for i in look)
    print(f'=== {name}：整台 {tri} 面，配件 {own} 面（{len(look)} 件）')
    for k,v in out.items():print('   撞',k[0],'×',k[1],len(v),'次',v if every else [max(v,key=lambda x:x[1]),v[0]][:2])
    bad+=len(out);fl=[]
    for i in look:
        j=host(i);v=M[N[i]['m']];a=M[N[j]['m']];va=v[0]@base[i][:3,:3].T+base[i][:3,3]
        for d,c in lonely(a,(va,v[1])):fl.append((n_(N,i),d,c))
    for x in fl:print('   懸空',*x)
    bad+=len(fl)
    if not bad:print('   沒有穿模、沒有懸空')
    return bad
def n_(N,i):return N[i]['n']
def slot(N,i):return '_'.join(N[i]['n'].split('_')[1:3])
def split(v,f):
    _,inv=np.unique(v.round(3),axis=0,return_inverse=True);inv=inv.ravel();p=list(range(inv.max()+1))
    def r(x):
        while p[x]!=x:p[x]=p[p[x]];x=p[x]
        return x
    for t in inv[f]:
        for q in t[1:]:p[r(q)]=r(t[0])
    c=np.array([r(inv[t[0]]) for t in f]);return [f[c==k] for k in sorted(set(c.tolist()))]
def lonely(host,own,gap=.02):
    """配件裡沒有連到主體的零件：[(離最近的零件多遠, 位置)]"""
    from mathutils import Vector
    K=split(*own);T=[tree(*host)]+[tree(own[0],k) for k in K];P=[None]+[own[0][np.unique(k)] for k in K];n=len(T);ok={0};near=[9.]*n
    def dist(i,j):
        if i and j and (np.maximum(P[i].min(0)-P[j].max(0),P[j].min(0)-P[i].max(0))>gap).any():return 9
        if T[i].overlap(T[j]):return 0
        q=[x for a,b in((i,j),(j,i)) if b and P[b] is not None for x in [T[a].find_nearest(Vector(p))[3] for p in P[b]] if x is not None];return min(q) if q else 9
    todo=set(range(1,n));front=[0]
    while front:
        i=front.pop()
        for j in list(todo):
            d=dist(i,j);near[j]=min(near[j],d)
            if d<gap:todo.discard(j);front.append(j)
    return [(round(near[j],3),P[j].mean(0).round(2).tolist()) for j in sorted(todo)]
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:];n=sum(run(p,'--all' in a) for p in a if not p.startswith('--'));print('全部通過' if not n else f'有 {n} 項要看');sys.exit(bool(n))
