# 座機車體的兩項檢查：碎不碎（互不相連的塊數）、大燈與觀察鏡的視線有沒有被自己的車體擋住（HANDOFF T-034）。
# 執行（cwd＝abendrot-game）：blender --background --python ../blender/check_cast.py -- eisen_hull.py 的輸出檔 [要一起比塊數的 bl.js …]
import json,struct,base64,math,sys
import numpy as np
from mathutils import Vector as V,Euler
from mathutils.bvhtree import BVHTree
FILES=sys.argv[sys.argv.index('--')+1:]
def geo(d,k):
    b=base64.b64decode(d[k]);n,m=struct.unpack('<II',b[:8]);v=np.frombuffer(b,'<i2',n*3,8).reshape(-1,3);q=np.frombuffer(b,'u1',n*4,8+n*9).reshape(-1,4);o=8+n*13;o+=o%2
    return v,np.frombuffer(b,'<u2',m,o).reshape(-1,3),q
def pieces(v,f,q):
    """共用頂點的面算同一塊；回傳塊數、小於 25 公分的塊數、面數、零件編號有幾種"""
    _,inv=np.unique(v,axis=0,return_inverse=True);inv=inv.ravel();p=list(range(inv.max()+1))
    def r(x):
        while p[x]!=x:p[x]=p[p[x]];x=p[x]
        return x
    for t in inv[f]:
        for k in t[1:]:p[r(k)]=r(t[0])
    c=np.array([r(inv[t[0]]) for t in f]);big=[np.ptp(v[f[c==k]].reshape(-1,3),0).max()/4000 for k in set(c.tolist())]
    return len(big),sum(x<.25 for x in big),len(f),len(set((q[:,1]&63).tolist()))
D=[json.loads(open(f).read().split('=',1)[1]) for f in FILES]
for name,d in zip(FILES,D):
    for k in('p_hull','p_plF'):print(name,k,'互不相連 %d 塊、其中小於 25 公分 %d 塊、%d 面、零件編號 %d 種'%pieces(*geo(d,k)))
# ---------------- 視線：前裝甲裝在 (0,.28,1.5)、後仰 .30 ----------------
a,fa,_=geo(D[0],'p_hull');p,fp,_=geo(D[0],'p_plF');M=np.array(Euler((-.3,0,0),'XYZ').to_matrix());p=p/4000@M.T+np.array([0,.28,1.5])
T=BVHTree.FromPolygons(np.vstack([a/4000,p]).tolist(),np.vstack([fa,fp+len(a)]).tolist())
def see(name,o,az,el):
    """從 o 往左右 az、上下 el（度）的每個方向看出去，數有幾條被擋"""
    tot=hit=0
    for A in range(az[0],az[1]+1,5):
        for E in range(el[0],el[1]+1,2):
            r=V((math.sin(math.radians(A))*math.cos(math.radians(E)),math.sin(math.radians(E)),math.cos(math.radians(A))*math.cos(math.radians(E))));tot+=1
            hit+=T.ray_cast(V(o)+r*.03,r)[0] is not None
    print('視線',name,'擋住 %d/%d'%(hit,tot))
see('大燈',(.80,.80,1.20),(-25,25),(-6,6))
for i in range(6):
    t=i*math.pi/3+.5;c=int((math.degrees(t)+180)%360-180);see('車長塔潛望鏡（朝 %d 度）'%c,(.36+math.sin(t)*.425,1.172,.05+math.cos(t)*.425),(c-25,c+25),(-6,10))
see('觀察縫（中）',(0,.822,1.26),(-40,40),(-6,2));see('觀察縫（左）',(.40,.822,1.17),(-10,50),(-6,2));see('觀測鏡',(-.42,1.30,.70),(-45,45),(-8,15))
