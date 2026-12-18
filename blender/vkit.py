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
def track(x,w,z0,z1,r0,r1,yc,step=.17,horn=True):
    """履帶：帶身＋外側每節履齒（沿輪廓方向擺）＋中央導齒。輪廓 pill：後輪中心 z0 半徑 r0、前輪中心 z1 半徑 r1、輪心高 yc。"""
    pr=pill(z0,z1,r0,r1,yc,36);pi_=pill(z0,z1,r0-.07,r1-.07,yc,36)
    o=[[(x+dx,y,z) for z,y in pr] for dx in(-w/2,w/2)];i=[[(x+dx,y,z) for z,y in pi_] for dx in(w/2,-w/2)]
    reg(loft('belt',o+i+[o[0]],cap=False),'dk')
    for z,y,tz,ty in _resample(pr,step):
        nz,ny=ty,-tz;th=math.atan2(-ty,tz)
        reg(box('gr',w*1.04,.045,step*.55,(x,y+ny*.02,z+nz*.02),(th,0,0),b=0),'m',id=21)
        if horn:reg(box('hn',.05,.08,step*.35,(x,y-ny*.06,z-nz*.06),(th,0,0),b=0),'m',id=23)
def wheel(x,y,z,R,W,key='m',spokes=0,bolts_n=6,dish=.55,id=None,side=1):
    """路輪／車輪：膠圈＋輪盤＋輪轂＋螺栓圈。side＝外側方向（+1 朝 +x）。"""
    reg(lathe('rim',[(-W/2,R*.86),(-W/2,R),(W/2,R),(W/2,R*.86)],(x,y,z),'x',20),'dk',id=id)
    reg(lathe('disc',[(-W/2+.01,R*.87),(side*W*.1,R*dish),(side*W*.15,R*.3),(side*W*.3,R*.22),(side*W*.34,0)],(x,y,z),'x',18),key,id=id)
    for i in range(bolts_n):
        a=2*pi*i/bolts_n;ico((x+side*W*.24,y+math.cos(a)*R*.3,z+math.sin(a)*R*.3),max(.02,R*.05),'dk',1,9)
def tire(x,y,z,R,W,side=1,tread=18,key='b'):
    """卡車輪胎：圓胖胎身＋交錯胎紋塊＋輪圈＋螺帽。side＝外側方向。"""
    reg(lathe('tire',[(-W*.45,R*.62),(-W*.5,R*.85),(-W*.42,R*.97),(W*.42,R*.97),(W*.5,R*.85),(W*.45,R*.62)],(x,y,z),'x',24),'dk')
    for i in range(tread):
        a=2*pi*(i+.5)/tread
        reg(box('tr',W*.4,.05,.1,(x+((i%2)-.5)*W*.4,y+math.sin(a)*R*.98,z+math.cos(a)*R*.98),(pi/2-a,0,0),b=0),'dk',id=22)
    reg(lathe('rim',[(side*-.02,R*.62),(side*W*.25,R*.5),(side*W*.3,R*.25),(side*W*.38,R*.15)],(x,y,z),'x',16),key)
    for i in range(6):a=2*pi*i/6;ico((x+side*W*.34,y+math.cos(a)*R*.22,z+math.sin(a)*R*.22),.03,'m',1,9)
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
def lamp(c,r=.13,face=1,lens='red',guard=True,key='d'):
    x,y,z=c;reg(lathe('lp',[(-.1*face,r*.8),(0,r),(.08*face,r*.92)],(x,y,z),'z',12),key)
    reg(lathe('lg',[(.07*face,r*.75),(.09*face,r*.6)],(x,y,z),'z',12),lens,kind=3)
    if guard:
        for k in(-1,0,1):reg(poly('gd',[(x+k*r*.5,y-r,z+face*.02),(x+k*r*.5,y+r*1.05,z+face*(.16)),(x+k*r*.5,y+r*1.05,z+face*.02)],.012),'m')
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
