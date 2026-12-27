#!/usr/bin/env python3
"""哨站（abendrot-game/wach.py）出廠檢查：機槍與探照燈轉一圈離固定結構多遠、每個零件有沒有懸空、砲口位置對不對。
用法：blender --background --python blender/check_wach.py
不會改到 bl.js：只跑建模的部分，不烘焙也不存檔。"""
import os,sys,math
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
static=[g for k in('wt_tower','wt_base','wt_gen') for g in G[k]]
def fixed(skip):return [(n,vs,BVHTree.FromPolygons(vs,fs)) for n,vs,fs in static if not n.startswith(skip) and max(v.z for v in vs)>4.9]
def sweep(title,part,skip,mats,need=.05):
    """mats＝[(標籤, 矩陣)…]，part 在每個姿勢下離固定結構最近多少。"""
    global bad
    vs,fs=merge(G[part]);pts=points(vs,fs);S=fixed(skip);best=(9,'','');hit=set()
    for tag,M in mats:
        mv=[M@v for v in vs];tree=BVHTree.FromPolygons(mv,fs);q=[M@p for p in pts]
        lo=[min(p[i] for p in q) for i in range(3)];hi=[max(p[i] for p in q) for i in range(3)]
        for n,sv,st in S:
            if any(min(v[i] for v in sv)>hi[i]+.4 or max(v[i] for v in sv)<lo[i]-.4 for i in range(3)):continue
            if tree.overlap(st):hit.add((n,tag))
            for p in q:
                r=st.find_nearest(p,.4)
                if r[0] is not None and r[3]<best[0]:best=(r[3],n,tag)
    ok=not hit and best[0]>=need;bad+=not ok
    print('%s %s：%d 個姿勢，離固定結構最近 %.3f 公尺（%s，%s）%s'%('PASS' if ok else 'FAIL',title,len(mats),best[0],best[1],best[2],' 穿模：'+str(sorted(hit)[:6]) if hit else ''))
YAW=range(0,360,10);PIT=(-25,-15,-5,5,15);LP=(-45,-35,-25,-15,-5)
off=V(F['wt_gun'])-V(F['wt_car'])
gunM=lambda y,p:T(F['wt_car'])@Rz(y)@T(off)@Rx(p)
sweep('槍架與防盾 方位每 10 度','wt_car',('fln','bolts','beam'),[('方位 %d'%y,T(F['wt_car'])@Rz(y)) for y in YAW],0)      # 立柱踩在固定座上，本來就貼著
up=[(n,v,f) for n,v,f in G['wt_car'] if min(p.z for p in v)>.35];keep=G['wt_car'];G['wt_car']=up
sweep('槍架上半部（防盾、彈藥箱、感測罩）','wt_car',('~',),[('方位 %d'%y,T(F['wt_car'])@Rz(y)) for y in YAW]);G['wt_car']=keep
sweep('機槍 方位每 10 度 × 俯仰 -25～+15','wt_gun',('~',),[('方位 %d 俯仰 %+d'%(y,p),gunM(y,p)) for y in YAW for p in PIT])
sweep('燈架 方位每 10 度','wt_yoke',('lbs','bolts'),[('方位 %d'%y,T(F['wt_yoke'])@Rz(y)) for y in YAW])
loff=V(F['wt_lamp'])-V(F['wt_yoke'])
sweep('燈筒 方位每 10 度 × 俯角 5～45','wt_lamp',('~',),[('方位 %d 俯仰 %+d'%(y,p),T(F['wt_yoke'])@Rz(y)@T(loff)@Rx(p)) for y in YAW for p in LP])
# 會動的零件對自己的架子：機槍對防盾與彈藥箱、燈筒對燈架
def pair(title,part,by,skipA,skipB,o,pits,need=.01):
    global bad
    A=[g for g in G[part] if not g[0].startswith(skipA)];B=[(n,BVHTree.FromPolygons(v,f)) for n,v,f in G[by] if not n.startswith(skipB)]
    vs,fs=merge(A);pts=points(vs,fs,.03);best=(9,'','');hit=[]
    for p in pits:
        M=T(o)@Rx(p);tr=BVHTree.FromPolygons([M@v for v in vs],fs)
        for n,b in B:
            if tr.overlap(b):hit.append((n,p))
            for q in pts:
                r=b.find_nearest(M@q,.4)
                if r[0] is not None and r[3]<best[0]:best=(r[3],n,'俯仰 %+d'%p)
    ok=not hit and best[0]>=need;bad+=not ok
    print('%s %s：最近 %.3f 公尺（%s，%s）%s'%('PASS' if ok else 'FAIL',title,*best,' 穿模：'+str(hit[:8]) if hit else ''))
pair('機槍對槍架（扣掉耳軸與彈鏈）','wt_gun','wt_car',('trn','rnd'),('ept','emt'),off,range(-25,16,5))
pair('彈鏈對防盾','wt_gun','wt_car',tuple(sorted({g[0].split('.')[0] for g in G['wt_gun']}-{'rnd'})),('am',),off,range(-25,16,5))
pair('燈筒對燈架（扣掉耳軸）','wt_lamp','wt_yoke',('trb',),('yhb',),loff,range(-45,1,5))
# 懸空：每個零件放回塔上的位置，表面距離 4 公分以內算接著；從地面開始往外找，找不到的就是懸空。逐一拿掉會被打掉的部位再查一次
def world(gone):
    L=[]
    for k,g in G.items():
        if k in gone:continue
        M=T(F[k]) if k in F else Matrix()
        for n,v,f in g:w=[M@x for x in v];L.append((k+':'+n,w,f,BVHTree.FromPolygons(w,f)))
    return L
ALL=world(())
box_=[(np.min([tuple(p) for p in v],0),np.max([tuple(p) for p in v],0)) for _,v,_,_ in ALL];PT=[points(v,f,.05) for _,v,f,_ in ALL]
link=set()
for i in range(len(ALL)):
    for j in range(i+1,len(ALL)):
        if np.any(box_[i][0]>box_[j][1]+.04) or np.any(box_[j][0]>box_[i][1]+.04):continue
        if ALL[i][3].overlap(ALL[j][3]) or any(ALL[j][3].find_nearest(p,.04)[0] is not None for p in PT[i]) or any(ALL[i][3].find_nearest(p,.04)[0] is not None for p in PT[j]):link.add((i,j))
for name,gone in(('完整',()),('打掉槍架',('wt_car','wt_gun')),('打掉機槍',('wt_gun',)),('打掉探照燈',('wt_lamp','wt_yoke')),('打掉發電機',('wt_gen',))):
    live=[i for i,o in enumerate(ALL) if o[0].split(':')[0] not in gone];seen={i for i in live if box_[i][0][2]<.02};st=list(seen)
    nb={i:[] for i in live}
    for a,b in link:
        if a in nb and b in nb:nb[a].append(b);nb[b].append(a)
    while st:
        for j in nb[st.pop()]:
            if j not in seen:seen.add(j);st.append(j)
    lost=[ALL[i][0] for i in live if i not in seen];bad+=bool(lost)
    print('%s 懸空檢查（%s）：%d 個物件%s'%('FAIL' if lost else 'PASS',name,len(live),'，懸空：'+str(lost[:10]) if lost else '，全部接得到地面'))
# 尺寸與砲口
vs=merge([(n,v,f) for n,v,f,_ in ALL])[0];print('總高 %.2f 公尺，最低 %.2f，地面範圍半徑 %.2f'%(max(v.z for v in vs),min(v.z for v in vs),max(math.hypot(v.x,v.y) for v in vs if v.z<3)))
g=merge(G['wt_gun'])[0];z=max(-v.y for v in g);tip=[v for v in g if -v.y>z-.02];c=[(min(f(v) for v in tip)+max(f(v) for v in tip))/2 for f in(lambda v:v.x,lambda v:v.z)]
b=[(min(f(v) for v in g)+max(f(v) for v in g))/2 for f in(lambda v:v.x,lambda v:v.z)]
print('砲口：z=%.3f，最前面一圈的中心 (%.3f, %.3f)，整個零件外框的中心 (%.3f, %.3f)，離塔中心 %.2f 公尺'%(z,*c,*b,z+AT['wt_gun'][2]))
# vmodels.js 的群組位置（公尺的一半）要和腳本的轉軸一致
import re
js=open(os.path.join(os.path.dirname(SRC),'vmodels.js'),encoding='utf-8').read();js=js[js.index("{id:'wach'"):];js=js[:js.index('INFO')]
pos={k:tuple(2*float(x) for x in v.split(',')) for k,v in re.findall(r'(\w+)\.position\.set\(([^)]*)\)',js)}
want={'car':AT['wt_car'],'gun':tuple(a-b for a,b in zip(AT['wt_gun'],AT['wt_car'])),'pan':AT['wt_yoke'],'tilt':tuple(a-b for a,b in zip(AT['wt_lamp'],AT['wt_yoke']))}
for k,w in want.items():
    ok=k in pos and max(abs(a-b) for a,b in zip(pos[k],w))<1e-6;bad+=not ok
    if not ok:print('FAIL vmodels.js 的 %s 位置 %s，腳本是 %s'%(k,pos.get(k),w))
face=max(-v.y for v in merge(G['wt_lamp'])[0]);ok=abs(pos['eye'][2]-face)<.011;bad+=not ok
print('%s vmodels.js 支點和腳本一致；燈面最前緣 z=%.3f，eye z=%.3f'%('PASS' if ok else 'FAIL',face,pos['eye'][2]))
print('全部通過' if not bad else '有 %d 項沒過'%bad)
