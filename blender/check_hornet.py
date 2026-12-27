# 大黃蜂的穿模與間距檢查：機砲塔轉一圈、兩層旋翼反向轉、風扇、每個零件自己有沒有斷開。
# 用真正的三角面算（不是外框）；零件的安裝位置讀 abendrot-godot/data/units/hornisse.json，所以改了 models.js 要先轉檔。
# 用法（專案根目錄）：blender --background --python blender/check_hornet.py
import os,sys,json,math
import numpy as np
from mathutils import Vector as V,Matrix,Quaternion
from mathutils.bvhtree import BVHTree
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'));SRC=os.path.join(ROOT,'abendrot-game','hornet.py')
g={'__file__':SRC,'__name__':'check'};exec(compile(open(SRC,encoding='utf-8').read(),SRC,'exec'),g)
import bpy
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
OB={}                                                    # 零件 → [(物件名, 頂點（遊戲座標）, 三角面)]
for o in g['objs']:
    e=o.evaluated_get(dg);m=e.to_mesh();m.calc_loop_triangles()
    OB.setdefault(o['part'],[]).append((o.name,np.array([[p.x,p.z,-p.y] for p in (o.matrix_world@v.co for v in m.vertices)]),[tuple(t.vertices) for t in m.loop_triangles]));e.to_mesh_clear()
print('三角面：',{k:sum(len(x[2]) for x in v) for k,v in OB.items()},'　畫出來的總數＝',sum(sum(len(x[2]) for x in v)*(2 if k in('v_blade','v_pod') else 1) for k,v in OB.items()))
U=json.load(open(os.path.join(ROOT,'abendrot-godot','data','units','hornisse.json')));N=U['nodes']
def world(i):
    M=Matrix.Identity(4)
    while i>=0:
        n=N[i];q=n['q'];L=Matrix.Translation(n['t'])@Quaternion((q[3],q[0],q[1],q[2])).to_matrix().to_4x4()
        if 's' in n:L=L@Matrix.Diagonal((*n['s'],1))
        M=L@M;i=n['p']
    return M
base=world(1).inverted()                                 # 1＝機身中心
AT={}
for i,n in enumerate(N):
    if n.get('bl'):AT.setdefault(n['bl'],[]).append((base@world(i),i))
tr=lambda pts,M:(np.c_[pts,np.ones(len(pts))]@np.array(M).T)[:,:3]
def tree(items,M=Matrix.Identity(4)):
    vs=[];fs=[]
    for _,p,f in items:k=len(vs);vs+=[tuple(x) for x in tr(p,M)];fs+=[tuple(k+i for i in t) for t in f]
    return BVHTree.FromPolygons(vs,fs),vs,fs
def dense(items,M,step=.06):
    """頂點加上三角面上的取樣點，量間距用。"""
    out=[]
    for _,p,f in items:
        q=tr(p,M)
        for a,b,c in f:
            A,B,C=q[a],q[b],q[c];k=min(40,max(1,int(max(np.linalg.norm(B-A),np.linalg.norm(C-A),np.linalg.norm(C-B))/step)))
            for i in range(k+1):
                for j in range(k+1-i):out.append(A+(B-A)*i/k+(C-A)*j/k)
    return np.unique(np.round(np.array(out),3),axis=0)
def gap(points,t):
    d=min((t.find_nearest(V(p))[3] for p in points),default=9);return d
bad=0
# ── 一、每個零件自己有沒有斷開（真正的三角面，不是外框）
for k,L in OB.items():
    T_=[tree([x]) for x in L];seen={0};st=[0]
    box_=[(np.min(x[1],0)-.012,np.max(x[1],0)+.012) for x in L]
    while st:
        i=st.pop()
        for j in range(len(L)):
            if j in seen or (box_[i][0]>box_[j][1]).any() or (box_[j][0]>box_[i][1]).any():continue
            if T_[i][0].overlap(T_[j][0]) or gap(L[i][1],T_[j][0])<.012 or gap(L[j][1],T_[i][0])<.012:seen.add(j);st.append(j)
    lost=[L[i][0]+str([round(float(v),2) for v in L[i][1].mean(0)]) for i in range(len(L)) if i not in seen];bad+=bool(lost)
    print(f'相連 {k}：{len(L)} 件',('斷開 '+'、'.join(lost)) if lost else '全部連在一起')
# ── 二、裝上去的地方真的碰得到
one=lambda k,n=0:tree(OB[k],AT[k][n][0])[0]
for a,b,n in(('v_rot','v_hull',0),('v_tur','v_hull',0),('v_gun','v_tur',0),('v_pod','v_hull',0),('v_pod','v_hull',1),('v_blade','v_rot',0),('v_blade','v_rot',1)):
    ok=bool(one(a,n).overlap(one(b)));bad+=not ok;print(f'接合 {a}[{n}]→{b}：','碰到' if ok else '沒有碰到')
# ── 三、機砲塔：每 10 度一格，俯仰 -25.8 度（往下）到 +28.6 度（往上）
st_=[('機身',one('v_hull')),('左莢艙',one('v_pod',0)),('右莢艙',one('v_pod',1))]
mt=AT['v_tur'][0][0];mg=mt.inverted()@AT['v_gun'][0][0]
tur=[x for x in OB['v_tur'] if not x[0].startswith(('trg','ttp'))]
PI_=[-25.8,-20,-15,-10,-5,0,5,10,15,20,25,28.6];gp=lambda p:Matrix.Rotation(math.radians(-p),4,'X')
print('機砲塔　方位（0＝正前、90＝左）：仰角可用到幾度（往下都到 -25.8）｜水平與往下時的最小間距')
turd=dense(tur,Matrix.Identity(4));gund=dense(OB['v_gun'],Matrix.Identity(4));lim=[];mn=9
for y in range(0,360,10):
    R=mt@Matrix.Rotation(math.radians(y),4,'Y');hit=[]
    t=tree(tur,R)[0]
    for n,s in st_:
        if t.overlap(s):hit.append('砲塔碰'+n)
    up=-99;down=[]
    for p in PI_:
        G=R@mg@gp(p);t=tree(OB['v_gun'],G)[0];h=[n for n,s in st_ if t.overlap(s)]
        if h and p<=0:down.append(f'{p}度碰{"、".join(h)}')
        if h:break
        up=p
    d=min(min(gap(tr(gund[::3],R@mg@gp(p)),s) for _,s in st_) for p in(-25.8,-10,0));d=min(d,min(gap(tr(turd[::3],R),s) for _,s in st_));mn=min(mn,d)
    lim.append(up);bad+=bool(hit or down);print(f'  {y:3d}：{up:+5.1f} 度｜{d:.2f} 公尺 {"、".join(hit+down)}')
print(f'  結論：俯角 0～-25.8 度全周{"不碰" if not bad else "見上"}；最小間距 {mn:.2f} 公尺；仰角全開（+28.6）的方位 {sum(x>28 for x in lim)}/36，最小的上限 {min(lim)} 度')
# 機砲在砲架裡俯仰
own=tree([x for x in OB['v_tur']],Matrix.Identity(4))[0];gun=[x for x in OB['v_gun']]
for p in PI_:
    h=sorted({x[0].split('.')[0] for x in gun if tree([x],mg@gp(p))[0].overlap(own)});print(f'  砲架內 {p:+5.1f} 度碰到砲架的零件：',h)
# ── 四、旋翼：上下層反向轉，相對角度每 5 度
ma,mb=AT['v_blade'][0][0],AT['v_blade'][1][0];rot=lambda M,a:M@Matrix.Identity(4) if a==0 else Matrix.Translation(M.translation)@Matrix.Rotation(math.radians(a),4,'Y')@Matrix.Translation(-M.translation)@M
B0=OB['v_blade'];blade=[x for x in B0 if x[0].startswith('foil')]
A_=dense(B0,ma,.12);best=min((gap(A_[::2],tree(B0,rot(mb,a))[0]),a) for a in range(0,120,5));print(f'兩層旋翼最小間距 {best[0]:.2f} 公尺（相對角度 {best[1]} 度）')
stat=[x for x in OB['v_rot']];hu=OB['v_hull']
hull=tree(hu)[0];tail=tree([x for x in hu if x[1][:,2].max()<-3.6])[0]
for n,M in(('下層',ma),('上層',mb)):
    a_=min((gap(dense(B0,rot(M,a),.15)[::2],hull),a) for a in range(0,120,10));b_=min((gap(dense(blade,rot(M,a),.15)[::2],tail),a) for a in range(0,120,5))
    print(f'  {n}：離機身（含整流罩）{a_[0]:.2f} 公尺、離尾翼與導管 {b_[0]:.2f} 公尺')
    fixed=tree([x for x in stat if not x[0].startswith('mst')],AT['v_rot'][0][0])[0];mv=[x for x in B0 if not x[0].startswith('hub')]
    h=sorted({x[0].split('.')[0] for a in range(0,120,5) for x in mv if tree([x],rot(M,a))[0].overlap(fixed)});print('   轉動件碰到固定的操縱機構：',h or '沒有')
    mast=tree([x for x in stat if x[0].startswith('mst')],AT['v_rot'][0][0])[0];h=sorted({x[0].split('.')[0] for a in range(0,120,5) for x in mv if tree([x],rot(M,a))[0].overlap(mast)});print('   轉動件碰到主軸：',h or '沒有')
# ── 五、風扇
mf=AT['v_fan'][0][0];F=OB['v_fan'];h=sorted({x[0].split('.')[0] for a in range(0,52,4) for x in F if tree([x],mf@Matrix.Rotation(math.radians(a),4,'Z'))[0].overlap(hull)})
fb=[x for x in F if x[0].startswith('foil')];d=min(gap(dense(fb,mf@Matrix.Rotation(math.radians(a),4,'Z')),hull) for a in range(0,52,8));print(f'風扇葉片離導管、靜子與舵片 {d:.3f} 公尺；碰到機身的零件：{h or "沒有"}')
# ── 六、砲口位置：砲口標記離真正的砲管前端多遠
D=U['data'];pos=lambda r:(base@world(r['$n'])).translation
for k in('muzQ','muzP'):
    v=D[k];it=v.items() if isinstance(v,dict) else enumerate(v)
    for n,r in it:
        p=pos(r);src=('v_gun',0) if k=='muzQ' else ('v_pod',0 if p.x>0 else 1);q=tr(np.concatenate([x[1] for x in OB[src[0]]]),AT[src[0]][src[1]][0]);near=q[np.hypot(q[:,0]-p.x,q[:,1]-p.y)<.13]
        print(f'砲口 {k}[{n}] 在 {[round(c,2) for c in p]}，模型前端 z＝{near[:,2].max():.2f}')
print('檢查結果：','全部通過' if not bad else f'有 {bad} 項要處理')
# ── 七、命中外形和看得見的差多少：六個方向各打一片平行線，打得到命中外形、卻離看得見的模型超過 0.2 公尺的，就是「空氣也會中彈」
import struct
raw=open(os.path.join(ROOT,'abendrot-godot','data','units','hornisse.bin'),'rb').read()
for i,n in enumerate(N):
    if 'hit' not in n:continue
    k,M=n['bl'],base@world(i);o=U['geos'][n['hit']][0];nv,ni=struct.unpack_from('<II',raw,o);p=np.frombuffer(raw,'<f4',nv*3,o+8).reshape(-1,3).astype(float)
    ht=tree([('hit',p,[(j,j+1,j+2) for j in range(0,nv,3)])],M)[0];mod=[(a_,tr(p_,M),f_) for a_,p_,f_ in OB[k]]+([(a_,tr(p_,m_),f_) for m_ in(ma,mb) for a_,p_,f_ in OB['v_blade'] if not a_.startswith('foil')] if k=='v_rot' else []);vt=tree(mod)[0]   # 旋翼的命中外形包含兩層槳轂，不含槳葉
    q=tr(p,M);lo,hi=q.min(0)-.05,q.max(0)+.05;vq=np.concatenate([x[1] for x in mod]);lo=np.minimum(lo,vq.min(0)-.05);hi=np.maximum(hi,vq.max(0)+.05);tot=air=miss=vis=0;worst=0
    for ax in range(3):
        a,b=[j for j in range(3) if j!=ax]
        for u in np.arange(lo[a],hi[a],.06):
            for v in np.arange(lo[b],hi[b],.06):
                s=[0,0,0];s[ax]=lo[ax]-1;s[a]=u;s[b]=v;d=[0,0,0];d[ax]=1;h=ht.ray_cast(V(s),V(d));w=vt.ray_cast(V(s),V(d))
                if w[0]:vis+=1;miss+=h[0] is None
                if h[0]:
                    tot+=1
                    if not w[0]:
                        g_=min(vt.find_nearest(V([x+(hi[ax]-lo[ax]+2)*t_*(j==ax) for j,x in enumerate(s)]))[3] for t_ in np.linspace(0,1,40));worst=max(worst,g_);air+=g_>.2
    print(f'命中外形 {k}（{n["part"]}）：打得到的線 {tot} 條，其中離看得見的模型超過 0.2 公尺的 {air} 條（最遠 {worst:.2f}）；看得見卻打不到的 {miss}/{vis} 條')
