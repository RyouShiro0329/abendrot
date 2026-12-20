# 獨立新模型：10.5 公分 leFH 18（lf_*）與 15 公分 sFH 18（sf_*）榴彈砲＋AI 改造
# 這兩門是嶺後間接射擊的砲：本來就看不到目標，所以「不加眼睛」。射擊諸元從前沿觀測所算好，經電話線／無線電送到
# 砲架上的兩個同步接收器（方向、高低），伺服馬達照著指針轉。改造重點：
#   1. 大架腳張開後只能轉 56°（sFH 60°）：AI 在車軸正下方焊一支「中央頂柱」把整門砲頂起來（輪子離地），
#      兩支大架腳尾端各裝一台「動力滾輪車」，跑在砲坑周圍的環形軌道上 → 整門砲可以 360° 轉。
#   2. 分裝彈（彈頭和藥筒分開）：砲閂右邊一支「兩段推彈器」擺臂，托盤上先推彈頭、再推藥筒，關閂、電擊發。
#      每發都要把砲身放回水平的裝填角再裝，所以射速受限（這是真實分裝彈榴彈砲的毛病）。
#   3. 裝藥選擇架：藥筒依裝藥號數（leFH 1～6 號、sFH 1～8 號）分欄預先裝好，欄上的布帶數＝裝藥號數；
#      選擇台車沿著架子跑，依觀測所算的距離挑一欄的藥筒。sFH 的彈頭 43.5 公斤，多一支液壓吊臂把彈頭吊上托盤。
#   4. 沒有發電機：電力由砲兵連共用的發電機碉堡（battgen.py）經地下電纜送來，砲坑只有控制櫃與電話／無線電箱。
# 座標：x 右、y 上（地面 y=0）、z 前（射擊方向）；原點＝中央頂柱（車軸正下方）。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import rifled_barrel
random.seed(18)
def make(p,k,RT,TH,BL,CAL,NCH,shield,crane):
    # k＝整體比例；RT＝架腳尾端半徑（環形軌道）；TH＝耳軸高；BL＝砲身長；CAL＝口徑（公尺）；NCH＝裝藥號數
    RP=RT+1.3
    # ================= 砲坑：地面、環形土堤、環形軌道、控制櫃、電話箱、彈藥龕 =================
    cur[0]=p+'_pit'
    reg(box('gd',2*RP+8,.1,2*RP+8,(0,-.05,0),b=0),'d',kind=0,id=70)
    R=[]
    N=44
    for i in range(N):
        a=2*pi*i/N;c,s=math.cos(a),math.sin(a);h=.32*k if s>.55 else 1.05*k   # 前方射界壓低成混凝土門檻
        R.append([
            (c*RP,-.05,s*RP),
            (c*RP,h-.08,s*RP),
            (c*(RP+.10),h,s*(RP+.10)),
            (c*(RP+.78),h,s*(RP+.78)),
            (c*(RP+.88),h-.08,s*(RP+.88)),
            (c*(RP+.90),-.05,s*(RP+.90)),
        ])
    reg(loft('berm',[[R[i][j] for i in range(N)] for j in range(6)],cap=False),'a',25)
    # 頂緣混凝土壓邊環（分段貼合兩側與後方胸牆）
    for i in range(N):
        a=2*pi*(i+.5)/N;c,s=math.cos(a),math.sin(a)
        if s>.55:continue
        reg(box('cap',.92,.09,(2*pi*(RP+.45)/N)*.96,(c*(RP+.44),1.05*k+.035,s*(RP+.44)),(0,-a+pi/2,0),b=.015),'c',25)
    reg(poly('rail',[(math.cos(i*pi/32)*RT,.07,math.sin(i*pi/32)*RT) for i in range(64)],.06,cyc=True),'dk')
    for i in range(48):a=i*pi/24;reg(box('tie',.18,.07,.8,(math.cos(a)*RT,.03,math.sin(a)*RT),(0,-a+pi/2,0),b=0),'w',kind=6,id=71)
    reg(lathe('base',[(0,.55*k),(.12,.5*k),(.16,.3*k)],(0,0,0),'y',18),'m')               # 頂柱底座＋滑環
    cx,cz=-(RP-.6)*.72,-(RP-.6)*.69
    reg(box('ctl',.7,1.3,.5,(cx,.65,cz),(0,-.8,0),b=.03,seg=2),'a')                       # 控制櫃（砲的大腦）
    for i in range(4):reg(box('lmp',.06,.06,.03,(cx+.1*i-.15,1.05,cz+.26),(0,-.8,0),b=0),'red',kind=3,id=72)
    tx,tz=cx+1.1,cz-.3
    reg(box('tel',.5,.4,.35,(tx,.5,tz),(0,-.8,0),b=.02),'dk');reg(box('tst',.1,.3,.1,(tx,.15,tz),b=0),'m')   # 野戰電話／無線電箱
    reg(lathe('antb',[(.68,.065),(.82,.045)],(tx+.15,0,tz),'y',8),'m')
    reg(poly('ant',[(tx+.15,.7,tz),(tx+.15,3.2*k,tz)],.030),'m')
    reg(tube('cc',[(cx,.1,cz),(cx*.5,.03,cz*.5),(0,.04,0)],.045,4),'dk')                 # 電纜：控制櫃→頂柱滑環
    reg(tube('ln',[(cx,.05,cz),(cx-1.5,.03,cz-1.2),(cx-RP*.4,-.15,cz-RP*.5)],.035,4),'dk')   # 地下電纜往發電機碉堡
    for s in(-1,1):                                                                         # 土堤裡的彈藥龕
        a=pi*1.5+s*.75;x,z=math.cos(a)*(RP+.5),math.sin(a)*(RP+.5)
        reg(box('nich',1.4,1.0*k,.9,(x,.5*k,z),(0,-a+pi/2,0),b=.04),'a')
        for j in range(3):reg(box('crt',.35,.25,.8,(x+math.cos(a+pi/2)*(j-1)*.4,.15,z+math.sin(a+pi/2)*(j-1)*.4),(0,-a+pi/2,0),b=.02),'w',kind=6,id=73)
    # ================= 會轉的部分：頂柱、車軸、輪子（離地）、大架腳＋動力滾輪車、上砲架、接收器、彈藥架 =================
    cur[0]=p+'_car'
    AY=.72*k                                        # 車軸高（頂柱頂起後輪子離地約 16 公分，比例接近實砲）
    WR=.56*k;TR=.82*k
    reg(lathe('jack',[(.0,.22*k),(.5*k,.2*k),(.55*k,.14*k),(AY,.14*k)],(0,0,0),'y',12),'d')
    piston((0,.2,.0),(0,AY-.05,0),.1*k,'d')
    reg(box('axl',2*TR,.20*k,.22*k,(0,AY,0),b=.03),'a')
    for s in(-1,1):
        reg(lathe('whl',[(-.095*k,WR*.72),(-.095*k,WR*.97),(-.06*k,WR),(.06*k,WR),(.095*k,WR*.97),(.095*k,WR*.72)],(s*TR,AY,0),'x',24),'dk')
        reg(lathe('rim',[(-.08*k,WR*.73),(.08*k,WR*.73)],(s*TR,AY,0),'x',20),'m')
        reg(lathe('hub',[(-.13*k,WR*.46),(.12*k,WR*.46),(.16*k,.12*k)],(s*TR,AY,0),'x',12),'m')
        for i in range(8):a=i*pi/4;reg(box('spk',.045*k,WR*.72,.045*k,(s*(TR+.06*k),AY+math.sin(a)*WR*.36,math.cos(a)*WR*.36),(-a,0,0),b=0),'m',id=74)
    TA=.36                                          # 架腳張開角（半角）
    for s in(-1,1):
        ex,ez=s*math.sin(TA)*RT,-math.cos(TA)*RT
        reg(loft('trl',[[(s*.25*k+dx,AY-.05+dy,-.2+dz) for dx,dy,dz in((-.14*k,-.12*k,0),(.14*k,-.12*k,0),(.14*k,.14*k,0),(-.14*k,.14*k,0))],
                        [(ex*.94+dx,.42*k+dy,ez*.94) for dx,dy,_ in((-.1*k,-.1*k,0),(.1*k,-.1*k,0),(.1*k,.1*k,0),(-.1*k,.1*k,0))]]),'a')
        reg(box('spd',.6*k,.5*k,.12,(ex*.96,.3*k,ez*.96),(.3,-s*TA,0),b=.02),'d')          # 原本的駐鋤（收起）
        reg(box('bog',.55*k,.35*k,.7*k,(ex,.32*k,ez),(0,-s*TA,0),b=.03,seg=2),'b')          # 動力滾輪車
        for d in(-.22,.22):
            q=(ex+math.cos(s*TA)*0+s*math.sin(TA)*d*k,.14,ez-math.cos(TA)*d*k)
            reg(lathe('rl',[(-.08,.12),(.08,.12)],(ex+s*math.sin(TA)*d*k,.16,ez-math.cos(TA)*d*k),'x',10),'dk')
        reg(box('mot',.3*k,.28*k,.3*k,(ex+s*.36*k,.48*k,ez),(0,-s*TA,0),b=.02),'b')
        reg(tube('mc',[(ex,.6*k,ez),(s*.6*k,AY+.1,-1.2*k),(s*.2,AY,-.3)],.03,4),'dk')
    # 上砲架與搖架支座
    for s in(-1,1):reg(box('chk',.14*k,(TH-AY)+.25*k,.9*k,(s*.32*k,(TH+AY)/2,-.05*k),b=.02,seg=2),'a')
    reg(box('uc',.8*k,.2*k,1.0*k,(0,AY+.17*k,0),b=.03),'d')
    if shield:                                                                             # leFH 防盾（置於輪胎前緣前方，零穿模＋微後傾＋下裙板＋固定支架）
        for s in(-1,1):
            sheet(lambda u,v,s=s:(s*(.26+.72*u)*k,AY-.24*k+1.16*v*k,(.72-.14*v-.04*u)*k),4,3,.038,'c')
            reg(box('shbr',.06*k,.08*k,.62*k,(s*.42*k,AY,.36*k),b=.01),'m')                 # 防盾固定支架（鎖在車軸前方）
            reg(box('shbr2',.06*k,.08*k,.52*k,(s*.42*k,AY+.38*k,.32*k),(.08,0,0),b=.01),'m')
            reg(box('shsk',.36*k,.18*k,.04*k,(s*.44*k,AY-.32*k,.71*k),(-.08,0,0),b=.01),'c') # 中央下方護裙
        sheet(lambda u,v:((u-.5)*.54*k,AY+.54*k+.42*v*k,(.63-.06*v)*k),2,2,.038,'c')        # 砲口上方滑動防盾
        reg(box('shcap',1.96*k,.045*k,.08*k,(0,AY+.92*k,.57*k),b=.01),'dk')                 # 防盾頂部壓條
    # 高低齒弧伺服、方向伺服（頂柱上的大齒輪）
    reg(box('emot',.28*k,.28*k,.34*k,(-.5*k,TH-.2*k,-.25*k),b=.02),'b')
    reg(lathe('tgr',[(-.06,.38*k),(.06,.38*k)],(0,AY-.25*k,0),'y',24),'m')
    reg(box('tmot',.26,.3,.3,(.42*k,AY-.25*k,.15),b=.02),'b')
    # 同步接收器（方向、高低）：兩個圓錶，一黑一紅指針
    for i,x in enumerate((-.62*k,-.62*k)):
        z=-.5*k-.35*i*k;y=TH+.05*k
        reg(lathe('rcv',[(-.06,.14*k),(.06,.14*k)],(x,y,z),'x',16),'a')
        reg(lathe('dial',[(-.07,.12*k),(-.068,.12*k)],(x,y,z),'x',16),'canvas',kind=3)
        reg(box('pt1',.01,.1*k,.015,(x-.075,y+.04*k,z),b=0),'dk',id=75);reg(box('pt2',.01,.015,.1*k,(x-.075,y,z+.03*k),b=0),'red',kind=3,id=76)
    cur[0]=p+'_mag'
    # 裝藥選擇架（架在兩支架腳之間，跟著砲轉）：上層彈頭、下層依號數分欄的藥筒
    RZ=-3.1*k;RW=(NCH*.22+.3)*k
    reg(box('sled',RW+.4,.08,1.2*k,(0,.62*k,RZ),b=.02),'d')
    for s in(-1,1):reg(box('rbr',.08,.5*k,1.1*k,(s*(RW/2+.15),.85*k,RZ),b=.01),'dk')
    for i in range(NCH):
        x=(-RW/2+.25*k+i*.22*k)
        reg(lathe('cs',[(-.3*k,CAL*.62),(.25*k,CAL*.62),(.3*k,CAL*.55)],(x,.78*k,RZ),'z',10),'brass',id=77)   # 藥筒
        for j in range(i+1):reg(lathe('bag',[(-.2*k+j*.06*k,CAL*.65),(-.17*k+j*.06*k,CAL*.65)],(x,.78*k,RZ),'z',10),'canvas',kind=3,id=78)  # 布帶＝號數
    for i in range(max(3,NCH//2)):
        x=-RW/2+.3*k+i*(RW-.6*k)/max(2,NCH//2-1)
        reg(lathe('sh',[(-.35*k,CAL*.5),(.1*k,CAL*.5),(.3*k,CAL*.38),(.42*k,.02)],(x,1.12*k,RZ),'z',10),'d',id=79)   # 彈頭
        reg(lathe('bd',[(-.2*k,CAL*.53),(-.15*k,CAL*.53)],(x,1.12*k,RZ),'z',10),'brass',id=79)
    reg(poly('srl',[(-RW/2,1.38*k,RZ-.45*k),(RW/2,1.38*k,RZ-.45*k)],.03),'m')               # 選擇台車軌道
    for s in(-1,1):reg(box('srlp',.05,.38*k,.05,(s*(RW/2+.02),1.22*k,RZ-.45*k),b=0),'dk')
    reg(box('selc',.3*k,.25*k,.3*k,(-RW/4,1.38*k,RZ-.45*k),b=.02),'b',id=80)
    reg(poly('chu',[(RW/2-.1,1.25*k,RZ+.3*k),(RW/2+.3,1.2*k,RZ+.9*k),(1.1*k,1.1*k,-1.6*k)],.09*k,n=4),'m')   # 斜槽：選好的彈頭＋藥筒滑到擺出位置的托盤
    reg(tube('pcb',[(0,.2,0),(.1,.5*k,-.8*k),(.2,.65*k,RZ+.5*k)],.03,4),'dk')
    if crane:                                                                              # sFH：液壓吊臂立柱
        reg(lathe('cpost',[(0,.12*k),(1.0*k,.1*k),(1.05*k,.13*k)],(RW/2+.35,.6*k,RZ+.4*k),'y',10),'d')
    # ================= 兩段推彈器（擺臂，原點＝砲閂右後方的立軸） =================
    cur[0]=p+'_ram'
    reg(box('arm',.12*k,.12*k,1.0*k,(-.45*k,0,0),(0,pi/2,0),b=.02),'d')
    reg(lathe('piv',[(-.25*k,.09*k),(.2*k,.09*k)],(0,-.05*k,0),'y',10),'m')
    sheet(lambda u,v:(-1.0*k+.18*k*(u-.5)*2-0,.05*k+.04*k*(2*u-1)**2,-.4*k+1.6*k*v),3,4,.025,'m')   # 托盤
    reg(lathe('tsh',[(-.1*k,CAL*.5),(.35*k,CAL*.5),(.55*k,CAL*.38),(.68*k,.02)],(-1.0*k,.05*k+CAL*.5,.35*k),'z',10),'d',id=81)   # 第一段：彈頭
    reg(lathe('tcs',[(-.35*k,CAL*.62),(.2*k,CAL*.62)],(-1.0*k,.05*k+CAL*.62,-.3*k),'z',10),'brass',id=82)                           # 第二段：藥筒
    piston((-1.0*k,.12*k+CAL*.5,-1.6*k),(-1.0*k,.12*k+CAL*.5,-.75*k),.07*k,'d')                                                         # 液壓推彈桿
    reg(box('rhd',.16*k,.16*k,.1*k,(-1.0*k,.12*k+CAL*.5,-.7*k),b=.02),'dk')
    # ================= 砲身（原點＝耳軸） =================
    cur[0]=p+'_gun'
    reg(rifled_barrel('brl',[(-.15,CAL*1.0),(.6*k,CAL*.95),(1.0*k,CAL*.8),(BL*.95,CAL*.72),(BL,CAL*.74)],(0,0,0),n=16,r_in=CAL*.48,depth=min(.55*k,BL*.45),twist=1.0,g_amp=CAL*.05),'b')
    mz=lathe('mzb',[(BL-.05,CAL*.9),(BL,CAL*1.25),(BL+.38*k,CAL*1.25),(BL+.42*k,CAL*.9)],(0,0,0),n=12)
    cut(mz,lathe('bo',[(BL-.1,CAL*.62),(BL+.48*k,CAL*.62)],(0,0,0),n=12));cut(mz,box('slot',2,CAL*.6,.25*k,(0,0,BL+.19*k),b=0));reg(mz,'dk')                  # 雙室砲口制退器
    reg(box('cr',.42*k,.36*k,1.9*k,(0,-.08*k,.25*k),b=.03,seg=2),'d')
    reg(box('br',.44*k,.46*k,.55*k,(0,0,-.85*k),b=.04,seg=2),'m')
    reg(box('wdg',.58*k,.12*k,.2*k,(.06*k,0,-.95*k),b=.01),'dk')                         # 橫楔砲閂
    for y in(.25*k,-.28*k):reg(lathe('rc',[(-.55*k,.08*k),(1.3*k,.08*k)],(0,y,0),n=10),'m')
    reg(box('arc',.08,.7*k,.9*k,(-.32*k,-.35*k,-.3*k),b=.01),'m')                         # 高低齒弧
    piston((.3*k,-.1*k,-.6*k),(.3*k,-.1*k,-1.05*k),.05*k,'d')                              # 液壓開閂器
    reg(box('fir',.14,.16,.18,(-.28*k,.0,-.9*k),b=.02),'dk')                              # 電擊發器
    if crane:
        # ================= sFH 液壓吊臂（原點＝立柱頂） =================
        cur[0]=p+'_crane'
        reg(box('jib',.16*k,.16*k,1.8*k,(0,.1*k,.8*k),b=.02),'d')
        piston((0,-.35*k,.1*k),(0,.12*k,.9*k),.06*k,'d')
        reg(poly('hk',[(0,.1*k,1.65*k),(0,-.35*k,1.65*k)],.02),'m')
        for s in(-1,1):reg(box('clw',.05,.2*k,.08,(s*CAL*.6,-.45*k,1.65*k),(0,0,s*.25),b=0),'m')
        reg(lathe('csh',[(-.35*k,CAL*.5),(.1*k,CAL*.5),(.3*k,CAL*.38),(.42*k,.02)],(0,-.58*k,1.65*k),'z',10),'d',id=83)
# 10.5 cm leFH 18M：砲身 L/28（約 2.94 m）＋砲口制退器；耳軸高約 1.15 m；架腳約 3.6 m；裝藥 1～6 號
make('lf',1.0,3.6,1.15,2.9,.105/2*1.9,6,True,False)
# 15 cm sFH 18：砲身 L/29.5（約 4.4 m）；耳軸高約 1.5 m；架腳約 5 m；裝藥 1～8 號；彈頭 43.5 kg → 吊臂
make('sf',1.3,5.0,1.5,4.4,.15/2*1.7,8,False,True)
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
