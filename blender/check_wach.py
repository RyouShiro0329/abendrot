#!/usr/bin/env python3
"""哨站（abendrot-game/wach.py）出廠檢查，兩型都查（wach＝MG 42、wachp＝2.8 公分反坦克槍）：
武器與探照燈轉一圈離固定結構多遠、每一種打掉的組合有沒有東西懸空、砲口位置、vmodels.js 的支點、面數。
用法：blender --background --python blender/check_wach.py
不會改到 bl.js：只跑建模的部分，不烘焙也不存檔。"""
import os,sys,math,re,itertools
import numpy as np
import bpy
from mathutils import Matrix,Vector as V
from mathutils.bvhtree import BVHTree
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','abendrot-game','wach.py')
ns={'__file__':os.path.abspath(SRC)};exec(open(SRC,encoding='utf-8').read().replace('\nsave()','\n'),ns)
P,AT,objs=ns['P'],ns['AT'],ns['objs']
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();bad=0
# 每個物件的三角形（公尺；會轉的零件以自己的轉軸為原點）
G={}
for o in objs:
    m=o.evaluated_get(dg).to_mesh();m.calc_loop_triangles()
    G.setdefault(o['part'],[]).append((o.name,[o.matrix_world@v.co for v in m.vertices],[tuple(t.vertices) for t in m.loop_triangles]))
def merge(L):
    vs=[];fs=[]
    for _,v,f in L:n=len(vs);vs+=v;fs+=[tuple(n+i for i in t) for t in f]
    return vs,fs
def points(vs,fs,step=.04):                                                 # 表面取樣點：間距不超過 step
    out=[]
    for t in fs:
        a,b,c=(vs[i] for i in t);n=max(1,math.ceil(max((a-b).length,(b-c).length,(c-a).length)/step))
        for i in range(n+1):
            for j in range(n+1-i):out.append(a+(b-a)*(i/n)+(c-a)*(j/n))
    return out
F={k:(v[0],-v[2],v[1]) for k,v in AT.items()}                                # 轉軸，換成 Blender 座標
Rz=lambda d:Matrix.Rotation(math.radians(d),4,'Z');Rx=lambda d:Matrix.Rotation(math.radians(-d),4,'X')      # 正的俯仰＝往上抬（前方是 -Y）
T=lambda v:Matrix.Translation(v)
SHARED=('wt_tower','wt_base','wt_gen','wt_ctl','wt_amm','wt_yoke','wt_lamp');LIMIT=11500
static=[(k,*g) for k in SHARED[:5] for g in G[k]]
base=lambda n:n.split('.')[0]
def say(ok,text):
    global bad
    bad+=not ok;print('PASS' if ok else 'FAIL',text)
def nearest(vs,fs,pts,mats,S,need):
    """vs、fs 這組零件在每個姿勢下離 S 最近多少；S＝[(名字, 頂點, BVH)…]。"""
    best=(9,'','');hit=set()
    for tag,M in mats:
        mv=[M@v for v in vs];tree=BVHTree.FromPolygons(mv,fs);q=[M@p for p in pts]
        lo=[min(p[i] for p in q) for i in range(3)];hi=[max(p[i] for p in q) for i in range(3)]
        for n,sv,st in S:
            if any(min(v[i] for v in sv)>hi[i]+.3 or max(v[i] for v in sv)<lo[i]-.3 for i in range(3)):continue
            if tree.overlap(st):hit.add((n,tag))
            for p in q:
                r=st.find_nearest(p,.3)
                if r[0] is not None and r[3]<best[0]:best=(r[3],n,tag)
    return best,hit
def sweep(title,parts,skip,mats,need=.05):
    """parts＝[(零件名, 物件清單)…]；skip＝本來就咬在一起的固定零件（立柱、齒環）。"""
    vs,fs=merge(parts);S=[(k+':'+n,v,BVHTree.FromPolygons(v,f)) for k,n,v,f in static if base(n) not in skip and max(p.z for p in v)>4.9]
    best,hit=nearest(vs,fs,points(vs,fs),mats,S,need)
    say(not hit and best[0]>=need,'%s：%d 個姿勢，離固定結構最近 %.3f 公尺（%s，%s）%s'%(title,len(mats),*best,' 穿模：'+str(sorted(hit)[:6]) if hit else ''))
YAW=range(0,360,10);PIT=(-25,-15,-5,5,15);LP=(-45,-35,-25,-15,-5)
def weapon(name,car,gun,skipA,skipB):
    off=V(F[gun])-V(F[car]);C=T(F[car])
    sweep(name+'　槍架整組 方位每 10 度',G[car],('col','gear'),[('方位 %d'%y,C@Rz(y)) for y in YAW])
    sweep(name+'　槍 方位每 10 度 × 俯仰 -25～+15',G[gun],(),[('方位 %d 俯仰 %+d'%(y,p),C@Rz(y)@T(off)@Rx(p)) for y in YAW for p in PIT])
    pair(name+'　槍對自己的槍架（扣掉耳軸、齒弧咬合、彈鏈進箱）',G[gun],G[car],skipA,skipB,off,range(-25,16,5))
def pair(title,A,B,skipA,skipB,o,pits,need=.01):
    vs,fs=merge([g for g in A if base(g[0]) not in skipA])
    S=[(n,v,BVHTree.FromPolygons(v,f)) for n,v,f in B if base(n) not in skipB]
    best,hit=nearest(vs,fs,points(vs,fs,.03),[('俯仰 %+d'%p,T(o)@Rx(p)) for p in pits],S,need)
    say(not hit and best[0]>=need,'%s：最近 %.3f 公尺（%s，%s）%s'%(title,*best,' 穿模：'+str(sorted(hit)[:8]) if hit else ''))
weapon('MG 型','wt_car','wt_gun',('trn','trx','sec','rnd','air'),('ept','pin','bho'))
weapon('反坦克槍型','wp_car','wp_gun',('trn','trx','sec'),('ept','pin'))
Y=T(F['wt_yoke']);loff=V(F['wt_lamp'])-V(F['wt_yoke'])
sweep('燈架 方位每 10 度',G['wt_yoke'],('lbs','gear'),[('方位 %d'%y,Y@Rz(y)) for y in YAW])
sweep('燈筒 方位每 10 度 × 俯角 5～45',G['wt_lamp'],(),[('方位 %d 俯仰 %+d'%(y,p),Y@Rz(y)@T(loff)@Rx(p)) for y in YAW for p in LP])
pair('燈筒對燈架（扣掉耳軸、齒弧咬合）',G['wt_lamp'],G['wt_yoke'],('trb','trx','sec'),('yhb','pin'),loff,range(-45,1,5))
# 齒弧在整個俯仰範圍裡都要咬得到小齒輪（兩者距離不超過 2 公分）
def mesh_ok(title,A,pin,o,pits):
    vs,fs=merge([g for g in A if base(g[0])=='sec']);pv,pf=pin;worst=0
    for p in pits:
        tr=BVHTree.FromPolygons([T(o)@Rx(p)@v for v in vs],fs);worst=max(worst,min(tr.find_nearest(q)[3] for q in points(pv,pf,.02)))
    say(worst<.02,'%s：齒弧與小齒輪最遠 %.3f 公尺'%(title,worst))
for name,car,gun in(('MG 型','wt_car','wt_gun'),('反坦克槍型','wp_car','wp_gun')):
    pins=[g for g in G[car] if base(g[0])=='pin'];mesh_ok(name+'　高低',G[gun],merge(pins[1:]),V(F[gun])-V(F[car]),range(-25,16,5))
mesh_ok('探照燈　高低',G['wt_lamp'],merge([g for g in G['wt_yoke'] if base(g[0])=='pin'][1:]),loff,range(-45,-4,5))
# 懸空：每個零件放回塔上的位置，表面距離 4 公分以內算接著；從塔身與地面開始往外找，找不到的就是懸空。每一種「打掉」的組合都查（遊戲規則：槍還在的時候槍架不會飛走，見 battle/hanging.gd）
for name,car,gun in(('MG 型','wt_car','wt_gun'),('反坦克槍型','wp_car','wp_gun')):
    ALL=[]
    for k in SHARED+(car,gun):
        M=T(F[k]) if k in F else Matrix()
        for n,v,f in G[k]:w=[M@x for x in v];ALL.append((k+':'+n,w,f,BVHTree.FromPolygons(w,f)))
    box_=[(np.min([tuple(p) for p in v],0),np.max([tuple(p) for p in v],0)) for _,v,_,_ in ALL];PT=[points(v,f,.05) for _,v,f,_ in ALL];link=[]
    for i in range(len(ALL)):
        for j in range(i+1,len(ALL)):
            if np.any(box_[i][0]>box_[j][1]+.04) or np.any(box_[j][0]>box_[i][1]+.04):continue
            if ALL[i][3].overlap(ALL[j][3]) or any(ALL[j][3].find_nearest(p,.04)[0] is not None for p in PT[i]) or any(ALL[i][3].find_nearest(p,.04)[0] is not None for p in PT[j]):link.append((i,j))
    KEY={'gun':(gun,),'car':(car,),'lamp':('wt_lamp','wt_yoke'),'gen':('wt_gen',),'ctl':('wt_ctl',),'amm':('wt_amm',)};n=0;lost={}
    for r in range(len(KEY)+1):
        for combo in itertools.combinations(KEY,r):
            if 'car' in combo and 'gun' not in combo:continue
            gone={p for k in combo for p in KEY[k]};live={i for i,o in enumerate(ALL) if o[0].split(':')[0] not in gone};seen={i for i in live if box_[i][0][2]<.02};st=list(seen);n+=1
            nb={i:[] for i in live}
            for a,b in link:
                if a in live and b in live:nb[a].append(b);nb[b].append(a)
            while st:
                for j in nb[st.pop()]:
                    if j not in seen:seen.add(j);st.append(j)
            if live-seen:lost['＋'.join(combo) or '完整']=[ALL[i][0] for i in live-seen][:6]
    say(not lost,'%s　懸空：%d 種打掉的組合，%d 個物件%s'%(name,n,len(ALL),'，懸空：'+str(dict(list(lost.items())[:4])) if lost else '，全部接得到地面'))
    vs=merge([o[:3] for o in ALL])[0];tri=sum(len(o[2]) for o in ALL)
    say(tri<=LIMIT,'%s　面數 %d（上限 %d）；總高 %.2f 公尺，最低 %.2f，地面範圍半徑 %.2f'%(name,tri,LIMIT,max(v.z for v in vs),min(v.z for v in vs),max(math.hypot(v.x,v.y) for v in vs if v.z<3)))
    g=merge(G[gun])[0];z=max(-v.y for v in g);tip=[v for v in g if -v.y>z-.12]
    mid=lambda L:tuple((min(f(v) for v in L)+max(f(v) for v in L))/2 for f in(lambda v:v.x,lambda v:v.z))
    print('　　 %s　砲口：z=%.3f，最前面一圈的中心 (%.3f, %.3f)，整個零件外框的中心 (%.3f, %.3f)，離塔中心 %.2f 公尺'%(name,z,*mid(tip),*mid(g),z+AT[gun][2]))
# vmodels.js 的群組位置（公尺的一半）要和腳本的轉軸一致
js=open(os.path.join(os.path.dirname(SRC),'vmodels.js'),encoding='utf-8').read()
for id_,car,gun in(('wach','wt_car','wt_gun'),('wachp','wp_car','wp_gun')):
    t=js[js.index("{id:'%s'"%id_):];t=t[:t.index('INFO')]
    pos={k:tuple(2*float(x) for x in v.split(',')) for k,v in re.findall(r'(\w+)\.position\.set\(([^)]*)\)',t)};sub=lambda a,b:tuple(x-y for x,y in zip(AT[a],AT[b]))
    want={'car':AT[car],'gun':sub(gun,car),'pan':AT['wt_yoke'],'tilt':sub('wt_lamp','wt_yoke'),'eye':(0,0,.2)}
    wrong=[k for k,w in want.items() if k not in pos or max(abs(a-b) for a,b in zip(pos[k],w))>1e-6]
    say(not wrong and car in t and gun in t,'vmodels.js 的 %s：支點和腳本一致'%id_+('，不對的：'+str(wrong) if wrong else ''))
print('全部通過' if not bad else '有 %d 項沒過'%bad)
