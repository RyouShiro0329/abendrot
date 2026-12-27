# 鬼臉天蛾（abendrot-game/th.py，加參數 thp 就查試做版本 thp.py）出廠檢查：交叉旋翼會不會互打、槍塔轉起來會不會撞機身、零件有沒有懸空、支點和 vmodels.js 對不對得上。
# 用法：blender --background --python tests/check-heli.py [-- thp]
# 量的是真正的三角面，不是外框。長度都是遊戲裡的公尺。不會改動倉庫檔案。
import os,re,sys,math
import bpy
from mathutils import Vector as V,Matrix,Euler
from mathutils.bvhtree import BVHTree
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'));GAME=os.path.join(ROOT,'abendrot-game')
os.chdir(GAME)
K=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'th'          # 哪一架
MAX={'th':10000,'thp':15000}[K];TOP={'th':0,'thp':-.10}[K]          # 三角面上限；槍座在這個高度以上是埋進座圈裡的轉盤，不量
g={'__file__':os.path.join(GAME,K+'.py'),'__name__':'check'}
exec(compile(open(K+'.py',encoding='utf-8').read(),K+'.py','exec'),g)
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
bad=[]
def say(ok,name,info=''):
    print('%s　%s　%s'%('通過' if ok else '沒過',name,info),flush=True)
    if not ok:bad.append(name)

# 每個零件的三角面，換回遊戲座標（x 左、y 上、z 前）
P={}                         # 部位 → [(零件名, 頂點, 三角)]；部位名一律記成 th_ 開頭
for o in g['objs']:
    m=o.evaluated_get(dg).to_mesh();m.calc_loop_triangles()
    vs=[(lambda p:V((p.x,p.z,-p.y)))(o.matrix_world@v.co) for v in m.vertices]
    P.setdefault('th_'+o['part'].split('_',1)[1],[]).append((o.name,vs,[tuple(t.vertices) for t in m.loop_triangles]))
n={k:sum(len(x[2]) for x in L) for k,L in P.items()}
say(sum(n.values())<=MAX and set(n)=={'th_body','th_eng','th_gunb','th_gun','th_r1','th_r2'},'部位名單與三角面','%s，合計 %d'%('、'.join('%s %d'%x for x in n.items()),sum(n.values())))
pts=[p for k in('th_body','th_eng') for x in P[k] for p in x[1]]
print('　　　機身尺寸（不含旋翼）：寬 %.2f、高 %.2f、長 %.2f（z %.2f～%.2f），最低點 y=%.3f'%(max(p.x for p in pts)-min(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)-min(p.z for p in pts),min(p.z for p in pts),max(p.z for p in pts),min(p.y for p in pts)))

# 支點：直接讀 vmodels.js（數值是公尺的一半）
js=open('vmodels.js',encoding='utf-8').read();js=js[js.index("{id:'%s',"%K):];js=js[:js.index("\n{id:",5)]
def vec(name,fn):return [float(x) for x in re.search(re.escape(name)+r'\.'+fn+r'\.set\(([^)]*)\)',js).group(1).split(',')]
GT=V(vec('gt','position'))*2;GP=V(vec('gp','position'))*2
def tilt(r):
    z=re.search(re.escape(r)+r'\.rotation\.z=([-.\d]+)',js);return [0,0,float(z.group(1))] if z else vec(r,'rotation')
R=[(V(vec(r,'position'))*2,Euler(tilt(r),'ZYX').to_matrix(),(20,-20)[i]) for i,r in enumerate(('r1','r2'))]      # three.js 的 XYZ 順序＝Rx·Ry·Rz，Blender 叫 ZYX
off=max((GT-V(g['GT'])).length,(GP-V(g['GP'])).length,*((R[i][0]+R[i][1]@V((0,.5,0))-V(g['rot'](s,(0,.5,0)))).length for i,s in enumerate([1 if q[0].x>0 else -1 for q in R])))
say(off<.002,'支點和 vmodels.js 一致','最多差 %.4f 公尺'%off)

def cat(parts,M=None):
    vs=[];fs=[]
    for L in parts:
        for _,v,f in L:
            k=len(vs);vs+=v if M is None else [M(p) for p in v];fs+=[tuple(i+k for i in t) for t in f]
    return vs,fs
def dense(vs,fs,step=.08):
    """在三角面上均勻取點，量間距用。"""
    out=[]
    for t in fs:
        a,b,c=(vs[i] for i in t);m=max(1,math.ceil(max((a-b).length,(b-c).length,(c-a).length)/step))
        out+=[a+(b-a)*(i/m)+(c-a)*(j/m) for i in range(m+1) for j in range(m+1-i)]
    seen={(round(p.x,3),round(p.y,3),round(p.z,3)):p for p in out};return list(seen.values())
def near(ps,tree):
    best=(9.,None)
    for p in ps:
        h=tree.find_nearest(p,best[0])
        if h[0] is not None and h[3]<best[0]:best=(h[3],p)
    return best

# 一、兩副旋翼：r1 每秒 +20 弧度、r2 每秒 -20 弧度，初始差 90 度；轉一整圈，每 3 度一格
def turned(vs,i,a):
    c,m,_=R[i];q=m@Matrix.Rotation(a,3,'Y');return [c+q@p for p in vs]
A=cat([P['th_r1']]);B=cat([P['th_r2']]);da=dense(*A);db=dense(*B)
# 和機身比的時候只扣掉它自己套著的那支桅管與傾斜盤（本來就同軸套在一起）
base=lambda x:x[0].split('.')[0]
def hull(i):                                                   # i＝0 是 r1、1 是 r2
    own={nm:[x[0] for x in P['th_body'] if base(x)==nm and (x[1][0].x>0)==(R[i][0].x>0)][0] for nm in('mst','swp')}
    return BVHTree.FromPolygons(*cat([[x for x in P['th_body'] if x[0] not in own.values()],P['th_eng'],[(n_,[GT+p for p in v_],f_) for n_,v_,f_ in P['th_gunb']]]))
ha,hb=hull(0),hull(1)
hit=[];hit2=[];mm=(9.,None,0);mb=(9.,None,0);tip=9.
for k in range(120):
    a=math.radians(k*3);va=turned(A[0],0,a);vb=turned(B[0],1,-a+math.pi/2)
    ta=BVHTree.FromPolygons(va,A[1]);tb=BVHTree.FromPolygons(vb,B[1])
    if ta.overlap(tb):hit.append('兩副旋翼 %d 度'%(k*3))
    d=min(near(turned(da,0,a),tb),near(turned(db,1,-a+math.pi/2),ta),key=lambda x:x[0])
    if d[0]<mm[0]:mm=(d[0],d[1],k*3)
    d=min(near(turned(da,0,a),ha),near(turned(db,1,-a+math.pi/2),hb),key=lambda x:x[0])
    if d[0]<mb[0]:mb=(d[0],d[1],k*3)
    if ta.overlap(ha) or tb.overlap(hb):hit2.append(k*3)
    tip=min(tip,min(p.y for p in va),min(p.y for p in vb))
f=lambda x:'%.3f 公尺（轉到 %d 度，位置 x %.2f、y %.2f、z %.2f）'%(x[0],x[2],*x[1])
say(not hit and mm[0]>.05,'兩副旋翼轉一圈互不相交',f(mm)+('；相交：'+'、'.join(hit[:5]) if hit else ''))
say(not hit2 and mb[0]>.02,'旋翼不打到機身、尾翼、天線、槍塔',f(mb)+'；停在地上時翼尖最低離地 %.2f 公尺'%tip)

# 二、槍塔：左右 70 度、俯 45 度、仰 20 度
gun=cat([P['th_gun']]);gb=cat([P['th_gunb']]);fix_=[x for x in P['th_body'] if x[0].split('.')[0]!='col'];ft=BVHTree.FromPolygons(*cat([fix_]))
dg_=dense(*gun,step=.05);db_=[p for p in dense(*gb,step=.05) if p.y<TOP];mg=(9.,None,'');mt=(9.,None,'');hits=[]
yoke=BVHTree.FromPolygons(*cat([[x for x in P['th_gunb'] if x[0].split('.')[0]!='trn']]));core=cat([[x for x in P['th_gun'] if x[0].split('.')[0]!='axl']]);self_=[]
allb=BVHTree.FromPolygons(*cat([P['th_body']]))
for yaw in range(-70,71,10):
    q=Matrix.Rotation(math.radians(yaw),3,'Y')
    d=near([GT+q@p for p in db_],ft)
    if d[0]<mt[0]:mt=(d[0],d[1],'方向 %d'%yaw)
    for pit in(-20,-10,0,15,30,45):
        w=Matrix.Rotation(math.radians(pit),3,'X');vs=[GT+q@(GP+w@p) for p in gun[0]]        # 繞 +x 轉正的角度＝槍口往下
        if BVHTree.FromPolygons(vs,gun[1]).overlap(allb):hits.append((yaw,pit))
        d=near([GT+q@(GP+w@p) for p in dg_],allb)
        if d[0]<mg[0]:mg=(d[0],d[1],'方向 %d、俯角 %d'%(yaw,pit))
for pit in range(-20,46,5):
    w=Matrix.Rotation(math.radians(pit),3,'X')
    if BVHTree.FromPolygons([GP+w@p for p in core[0]],core[1]).overlap(yoke):self_.append(pit)
say(not self_,'機槍俯仰時不碰自己的槍架','俯角 %s 度碰到'%self_ if self_ else '')
say(not hits and mg[0]>.02,'機槍左右 70 度、俯 45 度、仰 20 度不撞機身','最近 %.3f 公尺（%s）%s'%(mg[0],mg[2],hits[:4] or ''))
say(mt[0]>.02,'槍塔左右 70 度不撞機身','最近 %.3f 公尺（%s）'%(mt[0],mt[2]))
xs=[p for p in gun[0]];z=max(p.z for p in xs);tipc=[p for p in xs if p.z>z-.002]
c=V(((min(p.x for p in tipc)+max(p.x for p in tipc))/2,(min(p.y for p in tipc)+max(p.y for p in tipc))/2,z));bc=V(((min(p.x for p in xs)+max(p.x for p in xs))/2,(min(p.y for p in xs)+max(p.y for p in xs))/2,z))
say((c-bc).length<.004,'槍口在 th_gun 外框的正中央','差 %.4f 公尺，槍口在俯仰軸前 %.2f 公尺'%((c-bc).length,z))

# 三、懸空：每個零件真的碰到別的零件（表面相交或相距 1.5 公分以內）；每種部位打掉以後再算一次
ident=lambda p:p
place={'th_body':ident,'th_eng':ident,'th_gunb':lambda p:GT+p,'th_gun':lambda p:GT+GP+p,'th_r1':lambda p:R[0][0]+R[0][1]@p,'th_r2':lambda p:R[1][0]+R[1][1]@(Matrix.Rotation(math.pi/2,3,'Y')@p)}
O=[]
for k,L in P.items():
    for nm,vs,fs in L:
        w=[place[k](p) for p in vs];lo=V([min(p[i] for p in w) for i in range(3)]);hi=V([max(p[i] for p in w) for i in range(3)]);O.append((k,nm,w,fs,lo,hi,BVHTree.FromPolygons(w,fs),dense(w,fs,.04)))
E={i:set() for i in range(len(O))};GAP=.015
def inside(p,o):
    """點在封閉的零件裡面（整顆埋進去也算接觸）。"""
    c=0;q=p.copy();d=V((.137,.911,.389)).normalized()
    for _ in range(40):
        h=o[6].ray_cast(q,d)
        if h[0] is None:break
        c+=1;q=h[0]+d*1e-4
    return c%2==1
for i in range(len(O)):
    for j in range(i):
        a,b=O[i],O[j]
        if any(a[4][x]>b[5][x]+GAP or b[4][x]>a[5][x]+GAP for x in range(3)):continue
        if a[6].overlap(b[6]) or near(a[7],b[6])[0]<GAP or near(b[7],a[6])[0]<GAP or inside(a[2][0],b) or inside(b[2][0],a):E[i].add(j);E[j].add(i)
for kill in((),('th_eng',),('th_gunb','th_gun'),('th_r1',),('th_r2',)):
    use=[i for i in range(len(O)) if O[i][0] not in kill];main=max(use,key=lambda i:(O[i][5]-O[i][4]).length if O[i][0]=='th_body' else 0);seen={main};st=[main]
    while st:
        u=st.pop()
        for w in E[u]:
            if w not in seen and O[w][0] not in kill:seen.add(w);st.append(w)
    lost=[O[i] for i in use if i not in seen]
    say(not lost,'沒有懸空：'+('完整' if not kill else '打掉 '+'＋'.join(kill)),'%d 件都連著'%len(use) if not lost else '；'.join('%s:%s(%.2f,%.2f,%.2f)'%(o[0],o[1],*((o[4]+o[5])/2)) for o in lost[:14]))
print('全部通過' if not bad else '有 %d 項沒過：%s'%(len(bad),'、'.join(bad)))
