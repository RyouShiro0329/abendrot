# 獨立新模型：8.8 公分 PaK 43（十字砲架）＋AI 改造的彈藥拖車（p43_*），守灰柳石橋
# 改造重點：十字砲架本來就能 360° 轉，問題是沒人搬彈。AI 在砲尾掛一台「彈藥拖車」：車上有柴油發電機（排氣管朝後）、
# 彈架與鏈條輸送槽，輸送槽接到砲閂旁的彈盤，液壓推彈器推彈入膛。拖車的輪子跑在砲位外圈的環形軌道上，砲轉，拖車跟著繞。
# 座標：x 右、y 上（地面 y=0）、z 前；原點＝砲架旋轉中心。1/2 比例烘進 bl.js，使用時 scale 2。
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
from vkit import rifled_barrel
random.seed(43)
RR=3.7
# ================= 砲位：淺坑、環形土堤、環形軌道 =================
cur[0]='p43_pos'
reg(box('gd',24,.1,24,(0,-.05,0),b=0),'d',kind=0,id=70)
R=[]
N=40
for k in range(N):
    a=2*pi*k/N;c,s=math.cos(a),math.sin(a)
    R.append([
        (c*5.35,-.05,s*5.35),
        (c*5.35,.78,s*5.35),
        (c*5.45,.86,s*5.45),
        (c*6.05,.86,s*6.05),
        (c*6.15,.78,s*6.15),
        (c*6.18,-.05,s*6.18),
    ])
P=[[R[k][j] for k in range(N)] for j in range(6)]
reg(loft('berm',P,cap=False),'a',25)
for k in range(N):
    a=2*pi*(k+.5)/N;c,s=math.cos(a),math.sin(a)
    reg(box('cap',.88,.08,(2*pi*5.75/N)*.96,(c*5.75,.89,s*5.75),(0,-a+pi/2,0),b=.015),'c',25)
for r0 in(RR-.35,RR+.35):reg(poly('rail',[(math.cos(i*pi/24)*r0,.06,math.sin(i*pi/24)*r0) for i in range(48)],.05,cyc=True),'dk')
for i in range(48):a=i*pi/24;reg(box('tie',.15,.06,1.0,(math.cos(a)*RR,.02,math.sin(a)*RR),(0,-a+pi/2,0),b=0),'w',kind=6,id=71)
reg(lathe('slip',[(0,.5),(.1,.48),(.12,.3)],(0,0,0),'y',18),'m')                       # 中央滑環座
reg(box('ctl',.6,1.2,.5,(5.0,.6,-2.0),(0,.6,0),b=.03,seg=2),'a');[reg(box('lv',.5,.03,.03,(4.8,.8+i*.08,-1.8),(0,.6,0),b=0),'dk',id=72) for i in range(5)]   # 控制櫃（土堤內側）
reg(tube('cc',[(4.8,.2,-1.7),(2.5,.04,-.9),(.4,.06,-.1)],.04,4),'dk')
# ================= 會轉的部分：十字砲架、上砲架、防盾、伺服、彈盤、推彈器、拖車 =================
cur[0]='p43_car'
for a in(0,pi/2,pi,3*pi/2):
    c,s=math.cos(a),math.sin(a)
    reg(loft('arm',[[(c*.3-s*w,y,s*.3+c*w) for w,y in((-.2,.05),(.2,.05),(.2,.3),(-.2,.3))],[(c*2.6-s*w,y,s*2.6+c*w) for w,y in((-.15,.05),(.15,.05),(.15,.22),(-.15,.22))]]),'a')
    reg(box('pad',.5,.06,.5,(c*2.6,.03,s*2.6),b=.01),'dk')
reg(lathe('top',[(.3,.75),(.45,.7),(.55,.5)],(0,0,0),'y',20),'d')
for s in(-1,1):reg(box('ck',.12,.7,1.3,(s*.38,.95,.0),b=.02),'a')
sheet(lambda u,v:((u-.5)*2.4,.45+1.1*v,1.0-.35*v+.1*(2*u-1)**2),6,3,.05,'c')          # 低矮後傾避彈防盾
reg(box('tmot',.3,.3,.35,(-.6,.7,.4),b=.02),'b');reg(box('emot',.25,.25,.3,(.54,1.05,-.2),b=.02),'b')
# 彈盤與液壓推彈器（砲閂右後方）
sheet(lambda u,v:(.15+.25*u,1.05,-1.5+.7*v),3,2,.03,'m')
reg(lathe('rd',[(-.5,.075),(.12,.075),(.16,.06)],(.27,1.15,-1.1),'z',8),'brass');reg(lathe('rp',[(.16,.044),(.45,.044),(.6,0)],(.27,1.15,-1.1),'z',8),'d')
piston((.27,1.15,-2.6),(.27,1.15,-1.6),.08,'d')
# 拖車拉桿與彈藥拖車（輪子在環形軌道上）
reg(poly('bar',[(0,.4,-.5),(0,.45,-RR+.8)],.06),'dk')
TZ=-RR
reg(box('bed',1.6,.12,1.5,(0,.6,TZ),b=.02),'d')
for s in(-1,1):reg(lathe('wh',[(-.08,.28),(.08,.28)],(s*.7,.3,TZ),'x',14),'dk');reg(lathe('hb',[(-.1,.1),(.1,.1)],(s*.7,.3,TZ),'x',8),'m')
reg(box('eng',.7,.6,.6,(-.4,1.0,TZ-.35),b=.03,seg=2),'a');reg(box('gen',.5,.45,.45,(-.4,.95,TZ+.25),b=.03),'b')
reg(box('rad',.7,.5,.06,(-.4,1.0,TZ-.7),b=.01),'dk')
reg(lathe('ex',[(1.3,.05),(2.2,.045),(2.25,.07)],(-.75,0,TZ-.55),'y',8),'m')
for r in range(2):
    for i in range(4):reg(lathe('ar',[(-.4,.075),(.25,.075),(.3,.06),(.55,.044),(.7,0)],(.25+i*.14,.82+r*.17,TZ-.1),'z',8),'brass' if r==0 else 'd',id=73)
reg(box('rack',.65,.45,.9,(.45,.95,TZ+.1),b=.01),'dk',id=74)
CV=[(.45,1.25,TZ+.6),(.4,1.4,-2.4),(.3,1.25,-1.5)]
reg(poly('cv',CV,.1,n=4),'m');[reg(box('lk',.22,.04,.04,(p[0],p[1]+.08,p[2]),b=0),'dk',id=75) for p in CV]
reg(tube('pc',[(-.4,.7,TZ+.5),(-.2,.45,-2.0),(0,.3,-.6)],.04,4),'dk')                 # 電纜：拖車發電機→砲
# 瞄準鏡（紅色鏡片）
reg(lathe('sg',[(-.3,.06),(.2,.06)],(-.45,1.5,.6),'z',10),'dk');reg(lathe('ln',[(.2,.055),(.23,.055)],(-.45,1.5,.6),'z',10),'red',kind=3)
cur[0]='p43_gun'      # 原點＝耳軸（y 1.2）
reg(rifled_barrel('brl',[(-.1,.17),(1.0,.16),(1.5,.13),(1.55,.11),(5.4,.095),(6.0,.09)],(0,0,0),n=16,r_in=.062,depth=.58,twist=1.0,g_amp=.007),'b')
mz=lathe('mz',[(5.95,.13),(6.0,.17),(6.35,.17),(6.4,.13)],(0,0,0),n=12);cut(mz,lathe('bo',[(5.85,.075),(6.5,.075)],(0,0,0),n=12));cut(mz,box('sl',.45,.09,.12,(0,0,6.18),b=0));reg(mz,'dk')
reg(box('cr',.4,.36,1.8,(0,-.03,.3),b=.03,seg=2),'d');reg(box('br',.38,.4,.6,(0,0,-.65),b=.04,seg=2),'m')
for y in(.24,-.22):reg(lathe('rc',[(-.45,.075),(1.1,.075)],(0,y,0),n=10),'m')
reg(box('fir',.14,.16,.2,(.26,.05,-.75),b=.02),'dk')
bpy.context.view_layer.update()
for o in bpy.data.objects:o.matrix_world=Matrix.Scale(.5,4)@o.matrix_world
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
print({k:len(v) for k,v in out.items()})
