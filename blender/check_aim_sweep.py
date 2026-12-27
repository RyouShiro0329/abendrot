#!/usr/bin/env python3
"""砲架轉動檢查：真的網格（含倒角、布林）逐一方位、俯仰比對，報穿模和最小間隙。不寫檔。
用法：blender --background --python blender/check_aim_sweep.py -- abendrot-game/mgb.py \
  --fixed mb_shell,mb_base,mb_net,mb_gen --car mb_ring@0,1.10,0 --gun mb_gun@0,1.49,1.80 --pitch -8,10 --near mb_shell \
  --skip rol/rail,shf/brg
--car／--gun：零件[,零件]@轉軸位置（公尺，方位 0 時的世界座標）。--skip：本來就該貼在一起的（物件名前綴／物件名前綴）。
--near：這些固定零件要量最小間隙（槍與防盾離它最近多少）。"""
import argparse,math,os,sys
import bpy
from mathutils import Vector as V,Matrix
from mathutils.bvhtree import BVHTree
ap=argparse.ArgumentParser();ap.add_argument('file')
for k in('fixed','car','gun','pitch','near','skip'):ap.add_argument('--'+k,default='')
ap.add_argument('--yaw',type=int,default=10);ap.add_argument('--dp',type=float,default=2);ap.add_argument('--gap',type=float,default=.02)
a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
f=os.path.abspath(a.file);src=open(f,encoding='utf-8').read().split("if __name__=='__main__'")[0]
os.chdir(os.path.dirname(f));g={'__file__':f,'__name__':'check'};exec(compile(src,f,'exec'),g)
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
def split(s):
    p,_,o=s.partition('@');return p.split(','),V([float(x) for x in o.split(',')]) if o else V((0,0,0))
B=lambda v:V((v.x,-v.z,v.y))                                    # 遊戲座標 → Blender
fixed=a.fixed.split(',');car,co=split(a.car);gun,go=split(a.gun);skip=[s.split('/') for s in a.skip.split(',') if s]
G={'fix':[],'car':[],'gun':[]}
for o in g['objs']:
    p=o['part'];k='fix' if p in fixed else 'car' if p in car else 'gun' if p in gun else None
    if not k:sys.exit('沒列到的零件：'+p)
    m=o.evaluated_get(dg).to_mesh();m.calc_loop_triangles();G[k].append((o.name.split('.')[0],p,[o.matrix_world@v.co for v in m.vertices],[tuple(t.vertices) for t in m.loop_triangles]))
print('物件：固定 %d、左右轉 %d、上下轉 %d'%tuple(len(G[k]) for k in('fix','car','gun')))
def ok(n1,n2):return any((n1.startswith(x) and n2.startswith(y)) or (n1.startswith(y) and n2.startswith(x)) for x,y in skip)
def boxof(vs):return [min(v[i] for v in vs) for i in range(3)],[max(v[i] for v in vs) for i in range(3)]
def far(b,c,d=0):return any(b[0][i]>c[1][i]+d or c[0][i]>b[1][i]+d for i in range(3))
def tree(L):return [(n,p,vs,BVHTree.FromPolygons(vs,fs),boxof(vs),fs) for n,p,vs,fs in L]
def moved(L,M):return [(n,p,[M@v for v in vs],fs) for n,p,vs,fs in L]
hits={}
def test(A,B_,tag):
    for n1,p1,v1,t1,b1,_ in A:
        for n2,p2,v2,t2,b2,_ in B_:
            if far(b1,b2) or ok(n1,n2):continue
            if t1.overlap(t2):hits.setdefault((p1+':'+n1,p2+':'+n2),[]).append(tag)
FX=tree(G['fix']);near=[x for x in FX if x[1] in a.near.split(',')];best=(9,'')
p0,p1=(float(x) for x in a.pitch.split(','));PS=[p0+i*a.dp for i in range(int((p1-p0)/a.dp)+1)]
if PS[-1]<p1:PS.append(p1)
C0=[(n,p,[v+B(co) for v in vs],fs) for n,p,vs,fs in G['car']];cnt=0
GP={p:moved(G['gun'],Matrix.Translation(B(go))@Matrix.Rotation(-math.radians(p),4,'X')) for p in PS}
def nose(p):return max(-v.y for _,_,vs,_ in GP[p] for v in vs)
hi=max(v.z for _,_,vs,_ in GP[p1] for v in vs if -v.y>nose(p1)-.15)
if hi<go.y:                                                       # 抬高的時候槍口要在俯仰軸上面，不然就是正負號弄反了
    GP={p:moved(G['gun'],Matrix.Translation(B(go))@Matrix.Rotation(math.radians(p),4,'X')) for p in PS}
hi=max(v.z for _,_,vs,_ in GP[p1] for v in vs);print('俯仰 %g 度時最高點 y=%.2f'%(p1,hi))
CT=tree(C0)
for p in PS:test(tree(GP[p]),CT,'俯仰%g'%p)                        # 槍對旋轉座：和方位無關
for y in range(0,360,a.yaw):
    R=Matrix.Rotation(math.radians(y),4,'Z');test(tree(moved(C0,R)),FX,'方位%d'%y)
    for p in PS:
        T=tree(moved(GP[p],R));cnt+=1;test(T,FX,'方位%d俯仰%g'%(y,p))
        for n1,_,v1,t1,b1,fs in T:
            for n2,_,v2,t2,b2,fs2 in near:
                if far(b1,b2,best[0]):continue
                for v in v1:
                    q=t2.find_nearest(v,best[0])
                    if q[0] is not None and q[3]<best[0]:best=(q[3],'%s 對 %s，方位 %d 俯仰 %g'%(n1,n2,y,p))
                for v in v2:
                    if all(b1[0][i]-best[0]<=v[i]<=b1[1][i]+best[0] for i in range(3)):
                        q=t1.find_nearest(v,best[0])
                        if q[0] is not None and q[3]<best[0]:best=(q[3],'%s 對 %s，方位 %d 俯仰 %g'%(n1,n2,y,p))
print('=== 轉動檢查 %s：方位每 %d 度、俯仰 %g～%g 度，共 %d 個姿勢 ==='%(os.path.basename(f),a.yaw,p0,p1,cnt))
if near:print('槍與防盾離固定結構最近：%.3f 公尺（%s）'%best)
for (x,y),L in sorted(hits.items()):print('  碰到 %-18s × %-18s %d 次，例：%s'%(x,y,len(L),L[0]))
bad=bool(hits) or (near and best[0]<a.gap);print('FAIL' if bad else 'PASS：沒有穿模');sys.exit(1 if bad else 0)
