# 機動部隊樣品 D 版：Trauergast 弔唁者（主人 2026-12-18 16:08：不參考真車，自己原創；定位是數量最多的量產骨幹中戰車）
# 剪影優先：車身低、長、寬，上車體蓋過履帶，大塊造型、少量小零件。
# 自己的招牌兩個：側面一整排垂下的鏈條帷幕（擋火箭彈，像弔唁的面紗）、砲塔後面的大彈藥艙。長砲管、圓頂感測罩。
# 動力源：車尾橫置的大消音器。裝填等機構收在車內，拿掉車殼才看得到。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
random.seed(44)
def prism(name,pts,x0,x1):          # 側面輪廓 (z,y) 沿 x 擠出
    n=len(pts);vs=[P(x,y,z) for x in(x0,x1) for z,y in pts]
    fs=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(j,(j+1)%n,n+(j+1)%n,n+j) for j in range(n)]
    return fix(mesh(name,vs,fs))
def weld(a,b,n,r=.022):              # 焊道（焊死的艙蓋）
    bolts([tuple(a[i]+(b[i]-a[i])*k/(n-1) for i in range(3)) for k in range(n)],r,'m',12)
TR=.27      # 砲塔座圈中心 z
cur[0]='tgd_gnd'
reg(box('gd',14,.1,14,(0,-.05,0),b=0),'d',kind=0,id=70)
# ---------- 下車體 ----------
cur[0]='tgd_hull'
HZ=[(3.05,.92,1.05,.5,2.6),(2.9,1.08,1.3,.44,3.0),(2.35,1.12,1.3,.42,3.4),(-2.45,1.12,1.3,.42,3.6),(-2.95,1.06,1.3,.46,3.0),(-3.08,.9,1.2,.52,2.6)]
reg(loft('lh',[sect(z,w,t,b,n,N=28,nb=n) for z,w,t,b,n in HZ]),'a',50,id=20)
reg(box('fen',3.2,.04,5.6,(0,1.28,-.1),b=.01),'a',id=21)                                    # 擋泥板
for s in(-1,1):reg(box('ff',.55,.04,.5,(s*1.33,1.16,2.82),(-.45,0,0),b=0),'a',id=21)
for s in(-1,1):reg(box('tow',.12,.16,.08,(s*.7,.7,3.0),b=.01),'m')                          # 拖鉤
for k in range(6):reg(box('spl',.26,.06,.3,(-.65+k*.26,1.5,2.78),(-.75,0,0),b=.01),'dk',id=28)      # 車鼻備用履帶片
# 生活感：引擎蓋上的帆布捲、擋泥板上的油桶、車燈
def roll(L,r,c,key):
    Rr=[]
    for i in range(9):
        t=i/8-.5;k=r*(1-.13*(i in(2,6))+.05*math.sin(i*2.3))*(.5 if i in(0,8) else 1)
        Rr.append([(c[0]+t*L,c[1]+math.sin(2*pi*j/12)*k*(1+.07*math.sin(2*pi*j/4+i))*.92,c[2]+math.cos(2*pi*j/12)*k*(1+.07*math.sin(2*pi*j/4+i))) for j in range(12)])
    reg(loft('roll',Rr),key,60)
    for t in(-.25,.25):reg(tube('strap',[(c[0]+t*L,c[1]+math.sin(a)*r*.93,c[2]+math.cos(a)*r*.96) for a in[2*pi*j/8 for j in range(8)]],.022,4,True,1),'dk')
for s in(-1,1):
    L_=(s*1.2,1.5,2.82);reg(lathe('lamp',[(-.12,.07),(-.08,.12),(.06,.14),(.08,.14)],L_,'z',12),'d');reg(lathe('lens',[(.05,.11),(.09,.1)],L_,'z',12),'glass' if s<0 else 'dk')
# 車尾：主引擎消音器（左）、排氣管
# 車尾橫置大消音器（四號的特徵）＋兩支短排氣口
reg(lathe('muf',[(-1.05,.16),(-1.0,.24),(1.0,.24),(1.05,.16)],(0,1.0,-3.28),'x',16),'m',id=22)
for x in(.6,-.6):reg(box('mfb',.1,.32,.22,(x,1.12,-3.16),b=.01),'dk');reg(poly('mx',[(x*1.5,1.0,-3.3),(x*1.6,.9,-3.45),(x*1.6,.78,-3.5)],.07,n=8),'dk')
reg(box('rp',1.6,.35,.05,(0,.62,-2.99),b=.01),'a',id=23)
# 天線座＋摩斯收發機（右後）
reg(lathe('ains',[(0,.05),(.12,.05)],(-1.2,1.88,-2.2),'y',8),'brass',kind=2)
reg(lathe('ant',[(.12,.022),(2.9,.013)],(-1.2,1.88,-2.2),'y',5),'m',id=25)
# 車體機槍球座（右前，無線電手位置）改伺服
cur[0]='tgd_hmg'
ico((-.55,1.6,2.64),.14,'a',2,26)
reg(lathe('hmg',[(2.7,.035),(3.1,.026)],(-.55,1.6,0),'z',8),'dk')
reg(box('hsv',.16,.16,.2,(-.84,1.58,2.6),b=.02),'b',id=27);reg(poly('hcb',[(-.84,1.6,2.32),(-.84,1.4,2.36),(-.6,1.32,2.37)],.02,n=4),'dk')
# ---------- 上車體（車頂群組）----------
cur[0]='tgd_sup'
SZ_=[(2.95,1.3,1.42,1.29,2.8),(2.7,1.48,1.66,1.29,3.0),(2.35,1.55,1.86,1.29,3.4),(-.9,1.55,1.88,1.29,3.6),(-2.6,1.55,1.82,1.29,3.4),(-2.98,1.45,1.66,1.29,2.8),(-3.06,1.3,1.4,1.29,2.4)]
reg(loft('sp',[sect(z,w,t,b,n,N=28,nb=12) for z,w,t,b,n in SZ_]),'a',50,id=30)
for k in range(9):reg(box('gr',.78,.03,.05,(.5,1.82,-1.25-k*.17),b=0),'dk',id=31)   # 引擎室散熱格柵（左）
for k in range(9):reg(box('gr',.78,.03,.05,(-.5,1.82,-1.25-k*.17),b=0),'dk',id=31)              # （右）
for s in(-1,1):reg(box('gh',.92,.04,1.65,(s*.5,1.81,-1.95),b=.01),'a',id=32)
weld((.25,1.88,1.65),(.75,1.88,1.65),5);weld((-.25,1.88,1.65),(-.75,1.88,1.65),5)               # 前方兩個艙蓋焊死
for s in(-1,1):
    reg(box('hat',.5,.04,.5,(s*.5,1.885,1.9),b=.01),'a',id=34)
reg(lathe('ring',[(0,.92),(.06,.92)],(0,1.86,TR),'y',24),'m',id=35)
# ---------- 駕駛：紅色立體鏡頭＋蓄壓器＋拉桿致動器 ----------
cur[0]='tgd_drv'
reg(box('vis',.66,.26,.14,(.55,1.62,2.66),b=.02),'dk',id=40)
for dx in(-.13,.13):reg(lathe('ln',[(.0,.075),(.06,.075),(.07,.055)],(.55+dx,1.62,2.72),'z',10),'red',kind=3)
reg(box('acb',.34,.34,.7,(1.4,1.47,1.75),b=.03,seg=2),'b',id=41)                              # 左前擋泥板蓄壓器盒
for dz in(-.18,.18):reg(lathe('acc',[(.17,.11),(.2,.06)],(1.4,1.47,1.75+dz),'y',10),'m')
reg(poly('hose',[(1.22,1.4,1.55),(1.1,1.45,1.4),(.9,1.5,1.35)],.025,n=4),'dk')
for dx in(-.18,.18):                                                                            # 兩根轉向桿＋拉桿液壓缸
    reg(poly('lev',[(.55+dx,1.27,1.95),(.55+dx,1.62,1.82)],.025,n=5),'m')
    piston((.55+dx,1.38,1.3),(.55+dx,1.55,1.85),.035,'d')
reg(box('ped',.3,.12,.25,(.55,1.33,2.2),b=.01),'b')                                             # 油門離合器致動器
# ---------- 大腦（無線電手座位）----------
cur[0]='tgd_ctl'
reg(box('cab',.58,.52,.62,(-.55,1.52,1.55),b=.03,seg=2),'a',id=45)
for k in range(5):reg(box('lv',.5,.025,.03,(-.55,1.4+k*.06,1.25),b=0),'dk',id=46)
reg(poly('cb',[(-.55,1.8,1.25),(-.3,1.7,.9),(0,1.55,.6)],.035,n=4),'dk')
# ---------- 主引擎（車尾，拿掉車頂可見）----------
cur[0]='tgd_eng'
reg(box('blk',.75,.42,1.25,(0,1.47,-1.95),b=.03,seg=2),'dk',id=50)
for s in(-1,1):
    reg(box('hd',.22,.14,1.15,(s*.36,1.66,-1.95),(0,0,s*.55),b=.02),'m',id=51)
    reg(box('rad',.5,.45,1.4,(s*.85,1.5,-1.95),b=.02),'d',id=52)                                 # 兩側散熱器
reg(box('fan',.9,.4,.15,(0,1.48,-2.75),b=.02),'m')
# ---------- DKW 輔助發電機（車尾右側裝甲盒）----------
cur[0]='tgd_aux'
reg(box('axb',.6,.42,.7,(-.86,2.02,-2.4),b=.03,seg=2),'b',id=55)
for k in range(6):reg(box('axg',.5,.02,.03,(-.86,2.24,-2.2-k*.07),b=0),'dk',id=56)
reg(poly('axp',[(-1.15,2.0,-2.72),(-1.2,2.0,-3.0),(-1.2,2.45,-3.05)],.045,n=6),'m')
reg(lathe('axe',[(2.45,.06),(2.52,.065)],(-1.2,0,-3.05),'y',8),'dk')
reg(poly('axc',[(-.6,1.9,-2.1),(-.3,1.88,-1.2),(-.1,1.87,-.5)],.03,n=4),'dk')
# ---------- 行走機構與履帶 ----------
cur[0]='tgd_run'
for s in(-1,1):
    X=s*1.3
    for wz in(2.05,1.03,0,-1.03,-2.05):
        reg(lathe('rw',[(-.15,.34),(-.16,.42),(.16,.42),(.15,.34)],(X,.45,wz),'x',18),'dk',id=60)
        reg(lathe('hub',[(-.17,.24),(.17,.24),(.19,.1)],(X,.45,wz),'x',12),'d',id=61)
        bolts([(X+s*.18,.45+math.sin(2*pi*k/6)*.15,wz+math.cos(2*pi*k/6)*.15) for k in range(6)],.025,'m',9)
        reg(box('arm',.1,.1,.42,(X-s*.24,.62,wz-.2),(.5,0,0),b=.02),'m',id=62)
    reg(lathe('spk',[(-.13,.3),(-.13,.38),(.13,.38),(.13,.3)],(X,.72,2.85),'x',16),'d',id=64)        # 驅動輪（前）
    for k in range(12):a=2*pi*k/12;reg(box('th',.22,.07,.06,(X,.72+math.sin(a)*.41,2.85+math.cos(a)*.41),(a,0,0),b=0),'m',id=65)
    reg(lathe('idl',[(-.12,.26),(-.12,.33),(.12,.33),(.12,.26)],(X,.62,-2.9),'x',14),'d',id=66)          # 惰輪（後）
    # 履帶路徑（z,y）
    pts=[];arc=lambda cz,cy,r,a0,a1,n:[(cz+math.cos(a0+(a1-a0)*i/n)*r,cy+math.sin(a0+(a1-a0)*i/n)*r) for i in range(n+1)]
    pts+=[(2.4-k*.32,.03) for k in range(16)]
    pts+=arc(-2.9,.62,.38,-pi/2-.85,-pi*1.5+.2,8)[1:]
    pts+=[(-2.55+k*.34,.9+.03*abs(math.sin(k*.9))) for k in range(16)]
    pts+=arc(2.85,.72,.46,pi/2-.25,-pi/2+1.0,7)[1:]
    R=[]
    for i,(z,y) in enumerate(pts):
        z0,y0=pts[i-1];z1,y1=pts[(i+1)%len(pts)];tz,ty=z1-z0,y1-y0;L=math.hypot(tz,ty);nz,ny=ty/L,-tz/L   # 往外的法線
        R.append([(X+.27,y-ny*.03,z-nz*.03),(X-.27,y-ny*.03,z-nz*.03),(X-.27,y+ny*.035,z+nz*.035),(X+.27,y+ny*.035,z+nz*.035)])
        if i%1==0:reg(box('gro',.54,.04,.07,(X,y+ny*.05,z+nz*.05),(-math.atan2(ty,tz),0,0),b=0),'m',id=68)
    R.append(R[0]);reg(loft('trk',R,cap=False),'dk',30,id=67)
# ---------- 側裙（群組 skirts）----------
cur[0]='tgd_skirt'
for s in(-1,1):
    reg(box('crail',.12,.1,5.4,(s*1.72,1.47,-.2),b=.02),'m',id=70)                         # 吊軌
    for k in range(30):
        z=2.4-k*.18;L=.66+.05*math.sin(k*1.7)+(.12 if k%7==3 else 0);sw=.03*math.sin(k*2.3)
        pts=[(s*(1.74+sw*t*t),1.42-L*t,z+.02*math.sin(t*9+k)) for t in(0,.25,.5,.75,1)]
        reg(poly('ch',pts,.03,n=4),'dk' if k%2 else 'm',id=71+k%2)
        reg(box('cw',.07,.07,.07,(pts[-1][0],pts[-1][1]-.03,pts[-1][2]),b=.01),'m',id=73)   # 末端配重
# ---------- 砲塔（會轉）----------
cur[0]='tgd_tur'
def tring(y,k,zt):                    # 平面六角形（x 左, z 前），k＝寬度縮放、zt＝前緣往後縮
    return [(x*k,y,z) for x,z in[(.62,.98-zt),(.84,.62),(.84,-1.05),(.6,-1.28),(-.6,-1.28),(-.84,-1.05),(-.84,.62),(-.62,.98-zt)]]
reg(loft('tb',[sect(z,w,t,1.86,n,N=28,nb=10) for z,w,t,n in[(1.05,.6,2.45,2.2),(.85,.88,2.62,2.6),(.3,1.0,2.72,2.8),(-.6,1.0,2.72,2.8),(-1.05,.86,2.62,2.6),(-1.2,.55,2.45,2.2)]]),'a',50,id=80)
reg(loft('bus',[sect(z,w,2.62,1.95,n,N=24,nb=4) for z,w,n in[(-1.05,.82,3.0),(-1.6,.9,3.4),(-2.05,.86,3.2),(-2.2,.72,2.6)]]),'a',50,id=83)
for x in(.45,-.45):reg(box('bst',.08,.42,.5,(x,2.3,-2.18),b=.01),'m')                             # 洩壓板
reg(box('bsp',.8,.3,.04,(0,2.3,-2.22),b=.01),'dk')                                       # 後方雜物箱
reg(box('ej',.3,.16,.1,(.82,2.15,-1.5),(0,-.3,0),b=0),'dk',id=84)
reg(lathe('cs1',[(-.12,.045),(.12,.045)],(.9,2.0,-1.62),'x',8),'brass',kind=2)                  # 剛拋出的彈殼
# 感測罩（會轉）
cur[0]='tgd_dome'
reg(lathe('db',[(0,.4),(.16,.4),(.16,.36)],(0,2.72,-.55),'y',16),'a',id=88)
reg(lathe('dm',[(.16,.36),(.3,.33),(.44,.22),(.52,0)],(0,2.72,-.55),'y',16),'b',id=89)
reg(box('dlh',.26,.18,.12,(0,3.05,-.23),b=.03),'dk')
reg(lathe('dln',[(0,.08),(.05,.08)],(0,3.05,-.17),'z',10),'red',kind=3)
# 自動裝填：彈盤（另轉）、提彈臂、推彈器（另動）、砲尾托盤
cur[0]='tgd_load'
reg(lathe('basf',[(0,.86),(.04,.86)],(0,1.3,TR),'y',20),'m',id=92)                             # 砲塔籃地板
reg(poly('lift',[(.32,1.75,TR-.25),(.3,2.05,TR+.05),(.22,2.2,TR+.25)],.05,n=6),'b',id=93)
piston((.42,1.6,TR-.5),(.3,2.05,TR+.05),.04,'d')
reg(box('tray',.16,.05,.6,(.12,2.13,TR+.18),b=.01),'m')
cur[0]='tgd_drum'      # 原點＝彈盤中心
reg(lathe('dc',[(0,.6),(.05,.6),(.05,.08),(.72,.08),(.72,.6),(.76,.6)],(0,0,0),'y',20),'b',id=94)
for k in range(16):
    a=2*pi*k/16
    if k in(0,1):continue                                                                          # 已經打掉兩發
    reg(lathe('rd',[(.06,.04),(.5,.04),(.52,.032),(.7,.028),(.76,0)],(math.cos(a)*.5,0,math.sin(a)*.5),'y',8),'brass',kind=2,id=95)
cur[0]='tgd_ram'       # 原點＝推彈器尾端
piston((0,0,0),(0,0,.62),.05,'d')
reg(box('rh',.12,.12,.08,(0,0,.66),b=.01),'m')
# ---------- 砲（會俯仰，原點＝耳軸）----------
cur[0]='tgd_gun'
reg(box('man',.72,.54,.3,(0,0,.2),b=.08,seg=3),'a',id=100)
reg(lathe('brl',[(.2,.13),(.5,.11),(.6,.088),(3.42,.072),(3.46,.078)],(0,0,0),'z',12),'b',id=101)
reg(lathe('mzb',[(3.4,.1),(3.45,.16),(3.78,.16),(3.82,.1)],(0,0,0),'z',10),'dk',id=102)
reg(box('brc',.36,.32,.55,(0,0,-.3),b=.03,seg=2),'m',id=103)
reg(lathe('cax',[(.3,.03),(.55,.025)],(-.24,-.04,0),'z',8),'dk')
reg(box('fir',.1,.1,.12,(.2,.0,-.45),b=.01),'dk')
reg(box('elm',.18,.2,.24,(-.25,-.18,-.25),b=.02),'b',id=104)                                   # 高低伺服馬達
reg(lathe('sg',[(-.05,.035),(.2,.035)],(.34,.1,.2),'z',8),'dk');reg(lathe('sgl',[(.2,.03),(.23,.03)],(.34,.1,.2),'z',8),'red',kind=3)
bpy.context.view_layer.update()
HULL={'tgd_gnd','tgd_hull','tgd_hmg','tgd_sup','tgd_drv','tgd_ctl','tgd_eng','tgd_aux','tgd_run','tgd_skirt'}
K=.62;Y0=1.3;DY=(1.88-Y0)*(1-K)     # 剪影優先：上車體壓低（y>1.3 的部分壓成 62%），車體不再縮短
dg=bpy.context.evaluated_depsgraph_get()
for i,o in enumerate(objs):
    if o['part'] in HULL:
        m=bpy.data.meshes.new_from_object(o.evaluated_get(dg));m.transform(o.matrix_world)
        for v in m.vertices:
            if v.co.z>Y0:v.co.z=Y0+(v.co.z-Y0)*K
        n=bpy.data.objects.new(o.name,m);bpy.context.collection.objects.link(n)
        for k in('key','kind','part','sm','gid'):n[k]=o[k]
        o.hide_render=True;objs[i]=n;bpy.data.objects.remove(o)
    elif o['part'] in('tgd_tur','tgd_dome','tgd_load'):o.location.z-=DY
bpy.context.view_layer.update()
print('DY',DY)
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
