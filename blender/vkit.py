# 車輛細節工具（2026-12-18，等級一機動部隊用）：履帶、輪胎、艙門、把手、拖鉤、車燈、工具、油桶、鉚釘列。
# 只提供造型函式，每個模型照樣各自建自己的零件（不拿別的單位零件拼湊）。座標同 blib：x 左、y 上、z 前（未縮放的公尺）。
from blib import *
def pill(z0,z1,r0,r1,yc,N=26):
    R=[]
    for i in range(N):
        a=2*pi*i/N;c=math.cos(a)
        R.append(((z1+c*r1) if c>=0 else (z0+c*r0),yc+math.sin(a)*(r1 if c>=0 else r0)))
    return R
def _resample(pr,step):
    seg=[];L=0
    for i in range(len(pr)):
        a=pr[i];b=pr[(i+1)%len(pr)];d=math.hypot(b[0]-a[0],b[1]-a[1]);seg.append((a,b,d));L+=d
    n=max(8,int(L/step));out=[];k=0;acc=0
    for j in range(n):
        s=j*L/n
        while acc+seg[k][2]<s:acc+=seg[k][2];k+=1
        a,b,d=seg[k];u=(s-acc)/d if d else 0
        out.append((a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u,(b[0]-a[0])/(d or 1),(b[1]-a[1])/(d or 1)))
    return out
def _hull(pts):
    pts=sorted(set(pts))
    def cr(o,a,b):return (a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    lo=[];up=[]
    for p in pts:
        while len(lo)>=2 and cr(lo[-2],lo[-1],p)<=0:lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up)>=2 and cr(up[-2],up[-1],p)<=0:up.pop()
        up.append(p)
    return lo[:-1]+up[:-1]
def _ray(poly,c,a):
    dz,dy=math.cos(a),math.sin(a);best=None
    for i in range(len(poly)):
        p=poly[i];q=poly[(i+1)%len(poly)];ez,ey=q[0]-p[0],q[1]-p[1]
        den=dz*ey-dy*ez
        if abs(den)<1e-12:continue
        t=((p[0]-c[0])*ey-(p[1]-c[1])*ez)/den;u=((p[0]-c[0])*dy-(p[1]-c[1])*dz)/den
        if t>0 and -1e-9<=u<=1+1e-9 and (best is None or t<best):best=t
    return (c[0]+dz*best,c[1]+dy*best)
def track(x,w,z0,z1,r0,r1,yc,step=.17,horn=True,wheels=(),yc0=None,yc1=None,th=.07,N=72):
    """履帶：繃緊在驅動輪、惰輪與每個路輪外面的帶身（凸包，不會被路輪穿出）＋外側履齒＋內側導齒。
    z0/r0/yc0＝後輪，z1/r1/yc1＝前輪（r 為外緣半徑），wheels＝路輪 (z, y, R)：帶身內緣貼著輪緣。"""
    y0=yc if yc0 is None else yc0;y1=yc if yc1 is None else yc1
    C=[(z0,y0,r0-th),(z1,y1,r1-th)]+[(z,y,R) for z,y,R in wheels]
    def hull(o):return _hull([(z+math.cos(2*pi*k/48)*(r+o),y+math.sin(2*pi*k/48)*(r+o)) for z,y,r in C for k in range(48)])
    ho=hull(th);hi=hull(0)
    c=(sum(p[0] for p in hi)/len(hi),sum(p[1] for p in hi)/len(hi))
    po=[_ray(ho,c,2*pi*k/N) for k in range(N)];pi_=[_ray(hi,c,2*pi*k/N) for k in range(N)]
    o=[[(x+dx,y,z) for z,y in po] for dx in(-w/2,w/2)];i=[[(x+dx,y,z) for z,y in pi_] for dx in(w/2,-w/2)]
    reg(loft('belt',o+i+[o[0]],cap=False),'dk')
    for z,y,tz,ty in _resample(ho,step):
        nz,ny=ty,-tz;a=math.atan2(-ty,tz)
        reg(box('gr',w*1.04,.045,step*.55,(x,y+ny*.02,z+nz*.02),(a,0,0),b=0),'m',id=21)
    if horn:
        for z,y,tz,ty in _resample(hi,step):
            nz,ny=ty,-tz;a=math.atan2(-ty,tz)
            reg(box('hn',.05,.08,step*.35,(x,y-ny*.04,z-nz*.04),(a,0,0),b=0),'m',id=23)
def wheel(x,y,z,R,W,key='m',spokes=0,bolts_n=6,dish=.55,id=None,side=1):
    """路輪／車輪：膠圈＋輪盤＋輪轂＋螺栓圈。side＝外側方向（+1 朝 +x）。"""
    reg(lathe('rim',[(-W/2,R*.86),(-W/2,R),(W/2,R),(W/2,R*.86)],(x,y,z),'x',20),'dk',id=id)
    reg(lathe('disc',[(-W/2+.01,R*.87),(side*W*.1,R*dish),(side*W*.15,R*.3),(side*W*.3,R*.22),(side*W*.34,0)],(x,y,z),'x',18),key,id=id)
    for i in range(bolts_n):
        a=2*pi*i/bolts_n;ico((x+side*W*.24,y+math.cos(a)*R*.3,z+math.sin(a)*R*.3),max(.02,R*.05),'dk',1,9)
def tire(x,y,z,R,W,side=1,tread=18,key='b'):
    """卡車輪胎：圓胖胎身＋交錯胎紋塊＋外露立體輪圈＋中心輪轂＋6 顆螺帽。side＝外側方向。"""
    reg(lathe('tire',[(-W*.45,R*.62),(-W*.5,R*.85),(-W*.42,R*.97),(W*.42,R*.97),(W*.5,R*.85),(W*.45,R*.62)],(x,y,z),'x',24),'dk')
    for i in range(tread):
        a=2*pi*(i+.5)/tread
        reg(box('tr',W*.4,.05,.1,(x+((i%2)-.5)*W*.4,y+math.sin(a)*R*.98,z+math.cos(a)*R*.98),(pi/2-a,0,0),b=0),'dk',id=22)
    reg(lathe('rim',[(side*W*.44,R*.62),(side*W*.51,R*.56),(side*W*.50,R*.42),(side*W*.46,R*.34),(side*W*.53,R*.24),(side*W*.56,R*.14),(side*W*.56,0)],(x,y,z),'x',16),key)
    for i in range(6):a=2*pi*i/6;ico((x+side*W*.53,y+math.cos(a)*R*.29,z+math.sin(a)*R*.29),max(.022,R*.065),'m',1,9)
def hatch(c,w,d,key='b',rot=(0,0,0),hinge='z'):
    """艙蓋：圓角板＋兩個鉸鏈＋把手。c＝中心（頂面高度），w×d。"""
    reg(box('hatch',w,.06,d,(c[0],c[1]+.03,c[2]),rot,b=.02),key)
    for s in(-1,1):
        if hinge=='z':reg(lathe('hg',[(-.06,.04),(.06,.04)],(c[0]+s*w*.3,c[1]+.06,c[2]-d/2),'x',8),'m')
        else:reg(lathe('hg',[(-.06,.04),(.06,.04)],(c[0]-w/2,c[1]+.06,c[2]+s*d*.3),'z',8),'m')
    reg(poly('hd',[(c[0]-w*.15,c[1]+.06,c[2]+d*.25),(c[0]-w*.15,c[1]+.12,c[2]+d*.25),(c[0]+w*.15,c[1]+.12,c[2]+d*.25),(c[0]+w*.15,c[1]+.06,c[2]+d*.25)],.015),'m')
def rail(pts,r=.02,key='m'):reg(poly('rail',pts,r),key)
def grab(c,L,ax='z',h=.1,r=.018):
    x,y,z=c
    if ax=='z':pts=[(x,y,z-L/2),(x+(h if x>=0 else -h),y,z-L/2),(x+(h if x>=0 else -h),y,z+L/2),(x,y,z+L/2)]
    elif ax=='x':pts=[(x-L/2,y,z),(x-L/2,y+h,z),(x+L/2,y+h,z),(x+L/2,y,z)]
    else:pts=[(x,y-L/2,z),(x,y-L/2,z+h),(x,y+L/2,z+h),(x,y+L/2,z)]
    reg(poly('grab',pts,r),'m')
def hook(c,face=1):
    x,y,z=c;reg(box('hkb',.16,.16,.1,(x,y,z),b=.02),'m');reg(poly('hk',[(x,y,z+face*.05),(x,y,z+face*.18),(x,y+.1,z+face*.22),(x,y+.14,z+face*.14)],.035),'m')
def headlamp(c,r=.11,face=1,lens='red',key='d'):
    """出廠規格前燈：加粗底座支架＋上方遮光帽簷＋正面兩道橫向護條（避免像素解析度下顯得懸空）"""
    x,y,z=c
    reg(box('lpb',r*1.25,r*1.25,r*1.45,(x,y-r*.80,z-face*.02),b=.01),'m',id=22)
    reg(lathe('lp',[(-.105*face,r*.82),(0,r),(.085*face,r*.94)],(x,y,z),'z',12),key)
    reg(lathe('lg',[(.075*face,r*.76),(.095*face,r*.62)],(x,y,z),'z',12),lens,kind=3)
    reg(box('lhood',r*1.9,max(.018,r*.22),r*1.05,(x,y+r*.92,z+face*r*.71),(face*.18,0,0),b=.005),'dk')
    for dy in(r*.22,-r*.29):
        reg(box('lbar',r*1.55,max(.013,r*.15),max(.016,r*.22),(x,y+dy,z+face*r*.98),b=0),'dk')
def lamp(c,r=.13,face=1,lens='red',guard=True,key='d'):
    if guard:
        headlamp(c,r,face,lens,key);return
    x,y,z=c;reg(lathe('lp',[(-.1*face,r*.8),(0,r),(.08*face,r*.92)],(x,y,z),'z',12),key)
    reg(lathe('lg',[(.07*face,r*.75),(.09*face,r*.6)],(x,y,z),'z',12),lens,kind=3)
def jerry(c,rot=0,key='w'):
    x,y,z=c;reg(box('jc',.16,.46,.34,(x,y,z),(0,rot,0),b=.03),key);reg(box('jh',.06,.06,.2,(x,y+.25,z),(0,rot,0),b=.01),'m')
def shovel(c,L=1.1,ax='z'):
    x,y,z=c
    if ax=='z':reg(lathe('sh',[(-L/2,.022),(L/2-.25,.022)],(x,y,z),'z',6),'w');reg(box('bl',.2,.03,.28,(x,y,z+L/2-.12),b=.01),'m')
    else:reg(lathe('sh',[(-L/2,.022),(L/2-.25,.022)],(x,y,z),'x',6),'w');reg(box('bl',.28,.03,.2,(x+L/2-.12,y,z),b=.01),'m')
def axe(c,L=.8,ax='z'):
    x,y,z=c
    if ax=='z':reg(lathe('ah',[(-L/2,.02),(L/2,.02)],(x,y,z),'z',6),'w');reg(box('ab',.04,.16,.12,(x,y+.06,z+L/2-.05),b=.01),'m')
    else:reg(lathe('ah',[(-L/2,.02),(L/2,.02)],(x,y,z),'x',6),'w');reg(box('ab',.12,.16,.04,(x+L/2-.05,y+.06,z),b=.01),'m')
def clamps(pts):
    for p in pts:reg(box('cl',.06,.06,.05,p,b=0),'m',id=9)
def rivets(a,b,n,r=.025):
    bolts([tuple(a[k]+(b[k]-a[k])*i/(n-1) for k in range(3)) for i in range(n)],r)
def cable(pts,r=.025):reg(tube('cab',pts,r,4),'dk')
def save():
    bpy.context.view_layer.update()
    for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
    out=bake()
    d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
    print({k:len(v) for k,v in out.items()})
def dome(c,R,face=1,up=1,key='b',lens=True):
    """胖墩墩的半球形感測罩：底座環＋圓頂＋正面紅色鏡片窗。face＝鏡片朝 +z(1)／-z(-1)，up＝-1 時倒掛在下方。
    取代橫桿雙鏡片測距儀：罩內是可轉的光學頭與短基線雙鏡，AI 用它測距。"""
    x,y,z=c;u=up
    reg(lathe('dbs',[(0,R*1.06),(u*.12*R,R*1.06),(u*.12*R,R*.98),(u*.32*R,R*.98)],(x,y,z),'y',22),'d')
    for i in range(8):a=2*pi*(i+.5)/8;ico((x+math.cos(a)*R*1.04,y+u*.06*R,z+math.sin(a)*R*1.04),max(.018,R*.05),'m',1,9)
    reg(lathe('dom',[(u*.32*R,R*.98),(u*.6*R,R*.93),(u*.9*R,R*.76),(u*1.12*R,R*.48),(u*1.24*R,0)],(x,y,z),'y',22),key)
    if lens:
        ly=y+u*.68*R;lz=z+face*R*.8
        reg(box('dlh',R*.62,R*.42,R*.3,(x,ly,lz),b=R*.08),'dk')
        reg(lathe('dlr',[(0,R*.2),(face*R*.06,R*.2)],(x,ly,lz+face*R*.15),'z',12),'red',kind=3)
        reg(box('dvz',R*.7,R*.06,R*.22,(x,ly+u*R*.25,lz+face*R*.05),b=0),'d')   # 遮光簷
def dmount(c,R,h=.16,key='m',motor=True):
    """圓頂感測罩的安裝座：鋼座圈（螺栓鎖在下面的結構上）＋電動旋轉環＋驅動馬達。回傳圓頂該放的中心點。
    在目前的零件群組裡建；圓頂本體請另外切到 *_eye 零件再呼叫 dome()，好讓它單獨轉動盯著目標。"""
    x,y,z=c
    reg(lathe('dmb',[(-.04,R*1.3),(h*.6,R*1.28),(h*.65,R*1.12),(h,R*1.1)],(x,y,z),'y',22),key)
    for i in range(10):a=2*pi*(i+.5)/10;ico((x+math.cos(a)*R*1.22,y+h*.62,z+math.sin(a)*R*1.22),max(.02,R*.05),'dk',1,9)
    reg(lathe('dmr',[(h,R*1.1),(h+R*.06,R*1.13),(h+R*.12,R*1.1)],(x,y,z),'y',22),'d')
    if motor:reg(box('dmm',R*.42,R*.36,R*.36,(x+R*1.0,y+h+R*.1,z-R*.75),b=.02),'d')
    return (x,y+h+R*.12,z)
def stack(x,z,y0,y1,r=.08,shield=True,key='m'):
    """看得到的動力源：直立排氣煙囪（管身＋固定箍＋隔熱護罩＋防雨帽）。x、z＝位置，y0～y1＝管底到管頂。"""
    reg(lathe('stk',[(y0,r),(y1,r),(y1+r*.2,r*1.15)],(x,0,z),'y',12),'dk')
    for t in(.25,.7):y=y0+(y1-y0)*t;reg(lathe('stb',[(y-r*.4,r*1.25),(y+r*.4,r*1.25)],(x,0,z),'y',12),key)
    if shield:reg(lathe('sts',[(y0+(y1-y0)*.35,r*1.6),(y0+(y1-y0)*.62,r*1.6)],(x,0,z),'y',12),key)
    reg(box('stc',r*2.6,r*.3,r*2.6,(x,y1+r*.9,z-r*.3),(-.35,0,0),b=.01),'d')          # 防雨帽（斜蓋）
    reg(box('sth',r*.5,r*.9,r*.5,(x,y1+r*.45,z-r*1.2),b=0),'m')                       # 帽鉸鏈
def rifled_barrel(name,prof,c=(0,0,0),ax='z',n=16,r_in=None,depth=None,twist=1.0,g_amp=None,rifled=True):
    """空心倒角砲口＋螺旋膛線砲管（rifled=False 為滑膛迫擊砲）。與 lathe() 相同座標慣例。"""
    if n%2:n+=1
    t_start=prof[0][0];t_tip,r_tip=prof[-1]
    if r_in is None:r_in=r_tip*.62
    if depth is None:depth=min(max(.28,r_tip*4.5),max(.18,(t_tip-t_start)*.65))
    if g_amp is None:g_amp=r_in*.10 if rifled else 0.0
    ext=list(prof)+[(t_tip+.008,r_tip*.93)]
    R=[]
    def pt(t,a,r):
        u,v=math.cos(a)*r,math.sin(a)*r
        return {'z':(c[0]+u,c[1]+v,c[2]+t),'y':(c[0]+u,c[1]+t,c[2]+v),'x':(c[0]+t,c[1]+u,c[2]+v)}[ax]
    for t,r in ext:
        R.append([pt(t,2*pi*(j+.5)/n,r) for j in range(n)])
    steps=6 if rifled else 3
    for i in range(steps):
        f=i/max(1,steps-1)
        t=t_tip-.006-f*depth
        ang=f*twist if rifled else 0.0
        ring=[]
        for j in range(n):
            a=2*pi*(j+.5)/n+ang
            gr=(g_amp if j%2 else -g_amp)*(1.0 if i>0 else .4) if rifled else 0.0
            ring.append(pt(t,a,r_in+gr))
        R.append(ring)
    return loft(name,R)
