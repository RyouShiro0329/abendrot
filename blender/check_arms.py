"""座機每一種武器、手臂、裝甲的穿模檢查：砲管從 -26 度掃到 +54 度（遊戲的俯仰範圍），上半身左右轉一圈，兩條腿站著和走路各幀，
手臂上的東西（武器、側裝甲）有沒有碰到大腿、小腿、骨盆、車體、背部。拿遊戲裡真的三角面去比。
先匯出：godot --headless --fixed-fps 30 --path abendrot-godot -s ../workbench/tools/export_models.gd -- --out=資料夾 --units=player,pm_R_c88_std,…
用法：blender --background --python blender/check_arms.py -- 資料夾/*.bin（一次可以給很多個，撞到就回傳 1）"""
import sys,os,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import check_draft as D
YAW=range(0,360,30);PITCH=[-26,-14,0,14,26,34,40,46,50,54.4]
def run(path):
    h,M=D.load(path);N=h['nodes'];base=[D.mat(n['t']) for n in N];mesh=[i for i,n in enumerate(N) if n['m']>=0]
    def under(i,a):return i==a or (N[i]['p']>=0 and under(N[i]['p'],a))
    arm=[i for i in mesh if under(i,h['arm'])];up=[i for i in mesh if under(i,h['tur']) and i not in arm];low=[i for i in mesh if not under(i,h['tur'])]
    legs={s:[i for i in low if N[i]['k']=='leg'+s] for s in 'LR'}
    def nm(i):
        k=N[i]['k'];return k+('大腿','小腿','腳')[legs[k[3]].index(i)] if k.startswith('leg') else k or '骨盆'
    def geo(W,ids):return [((M[N[i]['m']][0]@W[i][:3,:3].T)+W[i][:3,3],M[N[i]['m']][1],nm(i)+('' if nm(i)!='hull' else ('骨盆' if i in low else '車體'))) for i in ids]
    W0=D.world(h,base);ax=W0[h['arm']][:3,3];axis=W0[h['tur']][:3,3];w=h['walk'];F=w['frames'];tot={}
    skip=lambda p:np.hypot(p[1]-ax[1],p[2]-ax[2])<D.JOINT['arm'] and abs(p[0])<1.12       # 砲耳軸本來就插進車體
    flat={i:s*np.interp(0,*zip(*t)) for i,s,t in h.get('slide',[])};rest={i:base[i][0,3]-x for i,x in flat.items()}     # 匯出時砲管是平的，已經滑了這麼多
    def add(tag,res):
        for k,v in res.items():tot.setdefault(k,[]).append((tag,*v))
    poses=[base]
    for fi in range(0,len(F),max(1,len(F)//6)):
        L=list(base)
        for j,i in enumerate(w['nodes']):L[i]=D.mat(F[fi][j*12:j*12+12])
        poses.append(L)
    for d in PITCH:
        L=list(base);L[h['arm']]=base[h['arm']]@D.rot(0,-math.radians(d))
        for i,s,t in h.get('slide',[]):L[i]=L[i].copy();L[i][0,3]=rest[i]+s*np.interp(d,*zip(*t))       # 武器沿砲耳軸往外滑（scripts/units/gun_slide.gd）
        A=geo(D.world(h,L),arm)
        add(f'{d}度',D.hits(A,geo(W0,up),skip))
        for y in YAW:
            c,s=math.cos(math.radians(y)),math.sin(math.radians(y));R=np.array([[c,0,s],[0,1,0],[-s,0,c]])
            B=[((v-axis)@R.T+axis,f,n) for v,f,n in A];lo=min(v[:,1].min() for v,_,_ in B)
            for pi,P in enumerate(poses if y%90==0 or d>40 else poses[:1]):
                W=D.world(h,P);dy=W[h['tur']][:3,3]-axis                                     # 走路時車身上下晃，手臂跟著
                G=[g for g in geo(W,low) if g[0][:,1].max()>lo+dy[1]]
                add(f'{d}度 轉{y} 步{pi}',D.hits([(v+dy,f,n) for v,f,n in B],G,lambda p:False))
    print(f'=== {os.path.basename(path)[:-4]}：','沒有穿模' if not tot else '')
    for k,v in sorted(tot.items()):
        ds=sorted({float(x[0].split('度')[0]) for x in v});print('   撞',*k,f'{len(v)} 個姿勢，{ds[0]:g}～{ds[-1]:g} 度，最多 {max(x[1] for x in v)} 面，例：',max(v,key=lambda x:x[1]))
    return len(tot)
if __name__=='__main__':
    n=sum(run(p) for p in sys.argv[sys.argv.index('--')+1:]);print('全部通過' if not n else f'有 {n} 項要看');sys.exit(bool(n))
