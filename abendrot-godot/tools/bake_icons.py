#!/usr/bin/env python3
"""介面圖示：在 24×24 的格子上用幾何形狀畫，輸出一張單色圖集（白色、透明底，顏色由遊戲上）。
用法：cd abendrot-godot && python3 tools/bake_icons.py            （需要 Pillow）
      python3 tools/bake_icons.py --sheet 圖檔                    另外輸出一張有名稱的對照表，改圖示時用眼睛看
輸出：assets/ui/icons.png（每格 96×96）、assets/ui/icons.json（名稱 → 第幾格）。遊戲用 ui/icons.gd 取圖。
新增圖示：在下面寫一個加了 @ico 的函式，函式名就是圖示名（和 Python 內建名撞到就在後面加底線）。"""
import json, math, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont
G=24; Q=32                       # 每格 32 個取樣點
class Ico:
    def __init__(s): s.im=Image.new('L',(G*Q,G*Q),0); s.d=ImageDraw.Draw(s.im)
    def _p(s,pts): return [(x*Q,y*Q) for x,y in pts]
    def poly(s,*pts,c=255): s.d.polygon(s._p(pts),fill=c); return s
    def rect(s,x,y,w,h,c=255): s.d.rectangle([x*Q,y*Q,(x+w)*Q-1,(y+h)*Q-1],fill=c); return s
    def dot(s,x,y,r,c=255): s.d.ellipse([(x-r)*Q,(y-r)*Q,(x+r)*Q,(y+r)*Q],fill=c); return s
    def ring(s,x,y,r,w,c=255):
        s.d.ellipse([(x-r)*Q,(y-r)*Q,(x+r)*Q,(y+r)*Q],outline=c,width=int(w*Q)); return s
    def arc(s,x,y,r,a,b,w,c=255):      # 角度：0 在右邊、順時針
        s.d.arc([(x-r)*Q,(y-r)*Q,(x+r)*Q,(y+r)*Q],a,b,fill=c,width=int(w*Q)); return s
    def pie(s,x,y,r,a,b,c=255): s.d.pieslice([(x-r)*Q,(y-r)*Q,(x+r)*Q,(y+r)*Q],a,b,fill=c); return s
    def line(s,w,*pts,c=255,cap=False):
        P=s._p(pts); s.d.line(P,fill=c,width=int(w*Q),joint='curve')
        if cap:
            for x,y in (pts[0],pts[-1]): s.dot(x,y,w/2,c)
        return s
    def rot(s,a,x=12,y=12): s.im=s.im.rotate(-a,resample=Image.BICUBIC,center=(x*Q,y*Q)); s.d=ImageDraw.Draw(s.im); return s
    def add(s,o): s.im=ImageChops.lighter(s.im,o.im); s.d=ImageDraw.Draw(s.im); return s
    def out(s,n=96): return s.im.resize((n,n),Image.LANCZOS)
def shell(x,y,w,h,s=None,band=True):  # 立著的砲彈：彈頭朝上
    s=s or Ico(); t=h*.42
    pts=[(x-w/2,y+h),(x-w/2,y+t)]
    for i in range(9):
        k=i/8; pts.append((x-w/2*math.cos(k*math.pi/2)**.75,y+t-t*math.sin(k*math.pi/2)))
    for i in range(8,-1,-1):
        k=i/8; pts.append((x+w/2*math.cos(k*math.pi/2)**.75,y+t-t*math.sin(k*math.pi/2)))
    pts+=[(x+w/2,y+t),(x+w/2,y+h)]
    s.poly(*pts)
    if band: s.rect(x-w/2-.1,y+t+h*.06,w+.2,h*.07,c=0).rect(x-w/2-.1,y+h-h*.14,w+.2,h*.06,c=0)
    return s
def burst(x,y,r,r2,n,s=None,c=255,a0=-90):
    s=s or Ico(); s.poly(*[(x+(r if i%2==0 else r2)*math.cos(math.radians(a0+i*180/n)),y+(r if i%2==0 else r2)*math.sin(math.radians(a0+i*180/n))) for i in range(n*2)],c=c); return s
def gear(x,y,r,hole,n=8,s=None):
    s=s or Ico(); s.dot(x,y,r*.76)
    for i in range(n):
        a=2*math.pi*i/n; u=(math.cos(a),math.sin(a)); v=(-u[1],u[0]); w=r*.2; w2=r*.27
        s.poly(*[(x+u[0]*q+v[0]*k,y+u[1]*q+v[1]*k) for q,k in ((r*.6,-w2),(r,-w),(r,w),(r*.6,w2))])
    return s.dot(x,y,hole,c=0)
def flame(x,y,h,s=None,c=255):
    s=s or Ico(); w=h*.36
    s.poly((x,y-h),(x+w*.9,y-h*.5),(x+w,y-h*.25),(x+w*.6,y),(x-w*.6,y),(x-w,y-h*.25),(x-w*.75,y-h*.5),(x-w*.35,y-h*.42),c=c)
    return s
def wrench(s=None,a=45):
    w=Ico(); w.dot(12,5.6,4.2).rect(10.4,8,3.2,11).dot(12,19.2,2.6).rect(10.5,.8,3,5,c=0).dot(12,19.2,1.1,c=0)
    return w.rot(a)
def chevrons(n,y=6,s=None,x=12,w=8,t=2.6,gap=4.6):
    s=s or Ico()
    for i in range(n):
        q=y+i*gap; s.poly((x,q),(x+w,q+w*.55),(x+w,q+w*.55+t),(x,q+t),(x-w,q+w*.55+t),(x-w,q+w*.55))
    return s
def plate(x,y,w,h,s=None,c=255):       # 裝甲板：切角
    s=s or Ico(); k=min(w,h)*.22; s.poly((x+k,y),(x+w-k,y),(x+w,y+k),(x+w,y+h-k),(x+w-k,y+h),(x+k,y+h),(x,y+h-k),(x,y+k),c=c); return s
def rivets(s,pts,r=.6):
    for x,y in pts: s.dot(x,y,r,c=0)
    return s
I={}
def ico(f):
    I[f.__name__.strip('_')]=f(); return f
@ico
def mech():
    s=Ico(); s.poly((8,4),(16,4),(18,7),(17.4,12),(6.6,12),(6,7))
    s.rect(9,6.4,6,1.5,c=0)
    s.rect(2.2,5.5,3,3.6).rect(3.1,9.6,1.2,4.6).rect(18.8,5.5,3,3.6).rect(19.3,9.6,2,4)
    s.poly((8,12.8),(11.2,12.8),(10.2,16.5),(11,20),(12,21.6),(5.6,21.6),(7.6,19.6),(6.6,16.4)).poly((16,12.8),(12.8,12.8),(13.8,16.5),(13,20),(12,21.6),(18.4,21.6),(16.4,19.6),(17.4,16.4))
    return s.rect(11.6,12.6,.8,9.2,c=0)
@ico
def tools(): return wrench()
@ico
def rank(): return chevrons(3,3.4)
@ico
def book():
    s=Ico(); s.poly((2,5),(6,4),(11.4,5.8),(11.4,20.4),(6,18.6),(2,19.4)).poly((22,5),(18,4),(12.6,5.8),(12.6,20.4),(18,18.6),(22,19.4))
    for y in (8.4,11.4,14.4): s.line(1,(4,y),(9.4,y+.9),c=0).line(1,(20,y),(14.6,y+.9),c=0)
    return s
@ico
def set_(): return gear(12,12,10,3.6)
@ico
def arms():      # 武裝：砲彈與機砲彈
    s=shell(9,2.5,6.6,19); return shell(17.4,9.5,3.8,12,s)
@ico
def hull():
    s=plate(3,4,18,16); rivets(s,[(6,7.4),(18,7.4),(6,16.6),(18,16.6)],.9); return s.rect(8,10.8,8,2.4,c=0)
@ico
def fine():      # 細部改裝：齒輪加扳手
    s=gear(9.4,9.4,7.6,2.8); w=wrench(a=0); w.im=w.im.resize((G*Q*6//10,)*2,Image.LANCZOS); k=Ico(); k.im.paste(w.im,(int(12.4*Q),int(9.6*Q))); k.rot(-45,17,17); m=k.im.filter(ImageFilter.MaxFilter(1+2*int(.9*Q)//2*2+0 if False else 57)); s.im=ImageChops.subtract(s.im,m); s.d=ImageDraw.Draw(s.im); return s.add(k)
@ico
def crate():
    s=Ico(); s.rect(3,6,18,14); s.rect(3,9.2,18,.9,c=0).rect(3,15.9,18,.9,c=0).rect(6.4,6,.9,14,c=0).rect(16.7,6,.9,14,c=0); s.rect(9,3.4,6,1.5).rect(9,3.4,1.4,3).rect(13.6,3.4,1.4,3); return s
@ico
def shells():
    s=shell(6,6,5,15); shell(12,3,5,18,s); return shell(18,6,5,15,s)
# 數值
@ico
def weight():
    s=Ico(); s.poly((6.2,9),(17.8,9),(21,21),(3,21)).ring(12,6,3.8,1.8); return s.rect(8.4,13.6,7.2,1.8,c=0)
@ico
def engine():
    s=Ico(); s.rect(6,3,5,8).rect(13,3,5,8).rect(4,12,16,7).rect(1.6,14,1.8,3.4).rect(20.6,14,1.8,3.4)
    for x in (6,13):
        for y in (5,7.4): s.rect(x,y,5,.9,c=0)
    return s.dot(8.5,15.5,1.7,c=0).dot(15.5,15.5,1.7,c=0)
@ico
def speed():
    s=Ico(); s.arc(12,14,10,180,360,2.6); 
    for a in (200,240,300,340): pass
    s.poly((10.6,13.4),(17.6,7.6),(13,15.6)).dot(12,14.4,2.3).rect(2,16.4,4.4,1.8).rect(17.6,16.4,4.4,1.8); return s
@ico
def shield():
    s=Ico(); s.poly((12,2),(20.5,5),(20.5,12),(18,17.4),(12,22),(6,17.4),(3.5,12),(3.5,5)); return s.poly((12,5.4),(17.6,7.4),(17.6,11.6),(15.8,15.6),(12,18.6),c=0)
@ico
def ticket():
    s=Ico(); s.rect(2,6,20,12).dot(2,12,2.2,c=0).dot(22,12,2.2,c=0)
    for y in (7.4,10,12.6,15.2): s.rect(15.2,y,1,1.5,c=0)
    return s.rect(5.6,9,7,1.4,c=0).rect(5.6,13,5,1.4,c=0)
@ico
def medal():
    s=Ico(); s.poly((6,2),(10.4,2),(12.6,8.4),(9.6,9.6)).poly((18,2),(13.6,2),(11.4,8.4),(14.4,9.6)); s.dot(12,15.4,6.4); return burst(12,15.4,4.4,1.8,5,s,c=0)
# 天賦：火力管制
@ico
def f1():       # 精密裝填：砲彈推進砲膛
    s=Ico(); s.add(shell(12,9,7,13).rot(90)); s.rect(17.4,3,4.4,5).rect(17.4,16,4.4,5); s.poly((1.4,12),(1.4,12)); return s.rect(1.2,8.5,1.8,7).rect(3.2,11.2,2.2,1.6)
@ico
def f2():       # 砲管強化
    s=Ico(); s.rect(2,8,6.4,8).rect(9,9.2,8,5.6).rect(17.6,7.2,4.4,9.6).rect(19.2,7.2,.9,9.6,c=0).rect(11.6,9.2,1,5.6,c=0).rect(14,9.2,1,5.6,c=0); return chevrons(1,1.6,s,12,5,1.8)
@ico
def f3():       # 彈道修正
    s=Ico(); s.rect(1.6,17.6,5,3)
    for i in range(6):
        t=i/5; x=5+t*12; y=17-14.4*4*t*(1-t)*.72; s.dot(x,y,1.0+.12*i)
    s.ring(18.6,17.4,3.9,1.4).dot(18.6,17.4,1.2); return s
@ico
def f4(): return I['shells'] and shell(18,8,4.6,13,shell(12.4,8,4.6,13,shell(6.8,8,4.6,13).rect(2.6,3,18.8,2.6)))
@ico
def fA():       # 脫殼穿甲彈：細長彈芯，彈殼往兩邊剝開
    s=Ico(); s.poly((12,1.5),(13.5,6),(13.5,19),(15.6,22),(8.4,22),(10.5,19),(10.5,6))
    s.poly((8.8,7),(8.8,15),(6.4,16),(3.4,12),(4.4,8.4)).poly((15.2,7),(15.2,15),(17.6,16),(20.6,12),(19.6,8.4)); return s
@ico
def fB():       # 高爆
    s=burst(12,12,10.6,5.4,9); return burst(12,12,5,2.6,7,s,c=0,a0=-70)
@ico
def f5():       # 火控計算機：刻度盤與指針
    s=Ico(); s.rect(2.4,3,19.2,18).dot(9.4,11.4,5.4,c=0).ring(9.4,11.4,3.9,1).line(1.2,(9.4,11.4),(11.6,8.8)).rect(16.4,6,3,1.6,c=0).rect(16.4,9.4,3,1.6,c=0).rect(16.4,12.8,3,1.6,c=0).rect(5,18.2,14.4,1,c=0); return s
@ico
def f6():       # 弱點分析：裝甲板上的裂點
    s=plate(3,3,18,18); burst(13.4,10.8,5.4,2.2,7,s,c=0); s.dot(13.4,10.8,1.3); return s.line(1.1,(10.6,13.6),(8,16),(8.8,18.6),c=0)
@ico
def fX():       # 彈藥架獵手：起火的彈架
    s=shell(6,11,4.4,10.5); shell(12,11,4.4,10.5,s); shell(18,11,4.4,10.5,s); flame(12,10,8.6,s); return flame(6.4,10,5,flame(17.6,10,5,s))
@ico
def fY():       # 彈幕支援：斜著落下的砲彈
    s=Ico()
    for x,y in ((6.4,2),(12.4,4.6),(18.4,2.4)): s.add(shell(x,y,3.4,9.4,band=False).rot(180,x,y+4.7).rot(18,x,y+4.7))
    for x in (4.4,10.4,16.4): burst(x,18.6,3.6,1.6,6,s)
    return s.rect(1.4,20.6,21.2,1.6)
# 路線
@ico
def p_fire(): return I['arms']
@ico
def p_sup():    # 副武裝：旋轉機砲的砲口
    s=Ico(); s.dot(12,12,10.4).dot(12,12,8.6,c=0)
    for i in range(6): a=math.radians(i*60-90); s.dot(12+5.2*math.cos(a),12+5.2*math.sin(a),2.35).dot(12+5.2*math.cos(a),12+5.2*math.sin(a),1.05,c=0)
    return s.dot(12,12,1.7)
@ico
def p_arm():
    s=plate(3,3,18,18); w=wrench(); m=w.im.resize((int(G*Q*.62),)*2); k=Ico(); k.im.paste(m,(int(4.6*Q),int(4.6*Q))); s.im=ImageChops.subtract(s.im,k.im); return s
@ico
def p_move():   # 望遠鏡
    s=Ico(); s.poly((4.4,5),(9,5),(10.4,17),(9.6,20),(2.8,20),(2,17)).poly((19.6,5),(15,5),(13.6,17),(14.4,20),(21.2,20),(22,17)).rect(10,8,4,5).rect(4.8,2.6,3.8,1.6).rect(15.4,2.6,3.8,1.6); return s.dot(6.2,16.4,2,c=0).dot(17.8,16.4,2,c=0)
@ico
def lock():
    s=Ico(); s.rect(5,11,14,10).arc(12,9.6,5.4,180,360,2.2).rect(6.6,9,2.2,3).rect(15.2,9,2.2,3); return s.dot(12,15,1.6,c=0).rect(11.4,15,1.2,3.4,c=0)
@ico
def check():
    return Ico().line(3,(4.6,12.6),(10,18),(19.6,6.6),cap=True)

# ───────────── 戰場按鍵 ─────────────
@ico
def aim():      # 鎖定：準星
    s=Ico(); s.ring(12,12,8,2).dot(12,12,1.8)
    for a in range(4): s.add(Ico().rect(10.9,.8,2.2,6.4).rot(a*90))
    return s
@ico
def gun():      # 旋轉機砲：側面
    s=Ico(); s.rect(1,6.4,7,11.2).rect(9,5.4,1.8,13.2).rect(18.6,6,1.6,12)
    for y in (7,10.8,14.6): s.rect(10.8,y,12.4,2.2)
    return s
@ico
def tank():
    s=Ico(); s.poly((6.4,10),(8,6.4),(14.4,6.4),(16,10)).rect(14.4,7,8.6,1.7).rect(9.4,4.6,2.8,1.8).poly((2,13.6),(4,10.6),(19,10.6),(21,13.6)).poly((1.4,14.4),(22,14.4),(19.6,20),(3.8,20))
    for x in (5.4,9.6,13.8,18): s.dot(x,17,1.3,c=0)
    return s
@ico
def reload():   # 裝彈：砲彈外面繞一圈箭頭
    s=Ico(); s.arc(12,12,9,-50,230,2.4).poly((1.2,8.6),(9.2,7.6),(5,1.6)); return shell(12,6,5,12,s)
@ico
def next_():    # 換目標：兩支箭頭繞著一個點
    s=Ico(); s.arc(12,12,8.4,200,340,2.2).arc(12,12,8.4,20,160,2.2); s.poly((22.6,10.6),(16.6,10.2),(20.8,5.6)).poly((1.4,13.4),(7.4,13.8),(3.2,18.4)); return s.dot(12,12,2.6)
@ico
def part():     # 部位：座機少一隻手，那隻手用四角框框起來
    s=Ico(); s.poly((6.4,3.4),(13.2,3.4),(14,6),(13.6,11.4),(6,11.4),(5.6,6)).rect(1.6,4.6,3,8.4).poly((6.2,12.2),(9.4,12.2),(9,16.6),(10,20.8),(4.4,20.8),(5.8,16.6)).poly((13.4,12.2),(10.2,12.2),(10.8,16.6),(11.4,20.8),(15.4,20.8),(14,16.6)).rect(7.6,5.4,4.4,1.4,c=0)
    for x,k in ((15,1),(23.4,-1)):
        for y,q in ((1.6,1),(16,-1)): s.rect(min(x,x+k*3),min(y,y+q*1.5),3,1.5).rect(min(x,x+k*1.5),min(y,y+q*4),1.5,4)
    return s.rect(17.7,4.6,3,8.4)
@ico
def free():     # 自由瞄準：準星加四向箭頭
    s=Ico(); s.ring(12,12,5.2,1.6).dot(12,12,1.5)
    for a in range(4):
        k=Ico(); k.poly((12,.8),(15.4,5),(8.6,5)); s.add(k.rot(a*90))
    return s
@ico
def rkt():      # 火箭莢艙：正面看的發射管
    s=plate(2.4,4,19.2,16)
    for y in (8.6,15.4):
        for x in (6.8,12,17.2): s.dot(x,y,2.1,c=0).dot(x,y,.9)
    return s
@ico
def sct():      # 霰彈砲：砲口噴出一扇鋼珠
    s=Ico(); s.rect(.8,8.6,5.4,6.8).rect(6.2,9.8,3.6,4.4).rect(9.8,8.8,1.8,6.4)
    for x,ys in ((14.6,(9.4,14.6)),(18,(6.4,12,17.6)),(21.8,(3.2,9,15,20.8))):
        for y in ys: s.dot(x,y,1.5)
    return s
@ico
def flm():      # 噴火器：噴管與火舌
    s=Ico(); s.rect(.8,13.4,7.4,4).rect(2.2,17.4,2.2,3.6).rect(8.2,12.4,1.8,6)
    s.poly((10.8,14),(14.4,9.4),(15,11.2),(19.4,4.4),(19.2,8.4),(23.2,7.6),(20.8,12.4),(23.4,14),(19.2,17.4),(20.4,20),(14.6,18),(10.8,16.8)); return s.poly((14,15.2),(18.6,11.2),(18.2,14),(20,14.4),(16.6,16.4),c=0)
@ico
def pil():      # 打樁機：鋼樁打穿裝甲板
    s=Ico(); s.rect(.8,7.4,7,9.2).rect(7.8,10,7.4,4).poly((15.2,8.8),(21.4,12),(15.2,15.2)).poly((16.6,1.6),(20.4,1.6),(20.4,7.4),(18.2,9),(16.6,7)).poly((16.6,22.4),(20.4,22.4),(20.4,16.6),(18.2,15),(16.6,17))
    return s.rect(2.4,9.2,1.2,5.6,c=0).rect(5,9.2,1.2,5.6,c=0)
@ico
def mrl():      # 多管火箭：管架與飛出去的火箭
    s=Ico(); s.rect(2,11.4,13,10.4)
    for y in (14.1,18.9):
        for x in (4.9,8.5,12.1): s.dot(x,y,1.5,c=0)
    for x,y in ((13.6,3.4),(18.6,7.6)): s.add(Ico().poly((x,y-3),(x+1.5,y-.6),(x+1.5,y+3.4),(x+2.6,y+5.2),(x-2.6,y+5.2),(x-1.5,y+3.4),(x-1.5,y-.6)).rot(45,x,y))
    return s
@ico
def msl():      # 飛彈
    s=Ico(); s.poly((12,.8),(14.2,5),(14.2,18.6),(9.8,18.6),(9.8,5)).poly((9.8,8.4),(6.4,11.6),(9.8,11.6)).poly((14.2,8.4),(17.6,11.6),(14.2,11.6)).poly((9.8,14.4),(5,20),(9.8,19)).poly((14.2,14.4),(19,20),(14.2,19)).rect(9.8,6,4.4,.9,c=0)
    flame(12,23.6,4.4,s); return s.rot(45)
@ico
def how():      # 曲射砲
    s=Ico(); s.rect(9.6,2,4.8,14).rect(8.8,1.6,6.4,2.2).rect(8.8,11.6,6.4,1.2).rot(32,12,17); return s.rect(3.6,18.2,16,2.8).poly((9.4,18.4),(14,18.4),(15.4,12.4),(9.6,12.4))
@ico
def smoke():    # 煙幕：一團煙
    s=Ico(); s.dot(7,13,4.6).dot(12.4,8.6,5.6).dot(17.6,13.2,4.4).rect(6.4,11.6,11.6,6).dot(11.6,14.6,4)
    return s.arc(12.6,9.6,3,200,330,1.1,c=0).arc(7.4,13.6,2.2,190,320,1.1,c=0).rect(3.6,19.4,7.6,1.5).rect(13,19.4,7.4,1.5)
@ico
def swap():     # 換肩：左右兩支箭頭
    s=Ico(); s.rect(6.6,6.4,14.4,2.6).poly((7.4,2.6),(7.4,12.8),(1.4,7.7)); return s.rect(3,15,14.4,2.6).poly((16.6,11.2),(16.6,21.4),(22.6,16.3))
@ico
def scope():    # 瞄準鏡
    s=Ico(); s.rect(5.4,8.2,11,7.6).poly((16.4,8.2),(21.8,5.8),(21.8,18.2),(16.4,15.8)).rect(2,7,2.8,10).rect(9,4.6,3.8,3).rect(8.2,15.8,1.8,4.4).rect(13,15.8,1.8,4.4).rect(6.4,20,10,1.6); return s.rect(8.4,8.2,.9,7.6,c=0).rect(13,8.2,.9,7.6,c=0)
@ico
def plane():
    s=Ico(); s.poly((12,1.4),(13.6,5),(13.8,8.6),(23,13),(23,15.6),(13.6,13.6),(13.2,18.6),(16.8,21),(16.8,22.6),(12,21.6),(7.2,22.6),(7.2,21),(10.8,18.6),(10.4,13.6),(1,15.6),(1,13),(10.2,8.6),(10.4,5)); return s
@ico
def heli():     # 直升機（正面朝左的側影）：旋翼、機身、尾桁、滑橇
    s=Ico(); s.rect(1.4,4.2,17.4,1.7).rect(9.2,5.6,1.8,3).pie(9.6,13,7,90,270).rect(9.4,6.8,4.4,12.4).poly((13.4,8),(22.6,10.6),(22.6,12.2),(13.4,17)).poly((20.6,7.4),(23.2,7.4),(23.2,14.6),(21.8,14.6))
    return s.pie(8.6,12.6,4.4,180,270,c=0).rect(6.4,18.8,1.5,2.4).rect(12,18.8,1.5,2.4).rect(3.8,20.8,13,1.6)
@ico
def bomb():     # 航空炸彈：彈頭朝下
    s=Ico(); s.poly((9,7.6),(15,7.6),(17,11.4),(16.4,16.6),(12,22.8),(7.6,16.6),(7,11.4)).rect(9.6,4.6,4.8,2.2).poly((6.4,1.2),(17.6,1.2),(15.4,4.8),(8.6,4.8)); return s.rect(11.4,1.2,1.2,3.4,c=0).rect(7,11.4,10.2,1,c=0)
@ico
def charge():   # 炸藥包：三根綑在一起，引線冒火花
    s=Ico()
    for x in (1.6,7.4,13.2): s.rect(x,9.2,5.2,13.2).pie(x+2.6,9.4,2.6,180,360)
    s.rect(.6,13.4,19,4.6,c=0).rect(1,14.4,18.2,2.6).line(1.5,(10,7),(11.4,3.6),(15.6,3.2)); return burst(19,4.4,4.6,1.9,7,s)
def chute():
    s=Ico(); s.pie(12,10,9.6,180,360).dot(5.6,10,3.2,c=0).dot(12,10,3.3,c=0).dot(18.4,10,3.2,c=0).rect(0,10,24,4,c=0); s.line(1,(2.8,9.6),(9.4,16)).line(1,(21.2,9.6),(14.6,16)).line(1,(9,9.6),(11,16)).line(1,(15,9.6),(13,16)); return s
@ico
def drop():     # 空投
    return chute().rect(7.6,15.6,8.8,7).rect(7.6,17.6,8.8,.9,c=0).rect(11.5,15.6,1,7,c=0)
@ico
def fix():      # 空投維修箱：箱子上有扳手
    s=chute().rect(6.6,14.8,10.8,8.2); w=wrench(a=60); k=Ico(); k.im.paste(w.im.resize((int(9*Q),)*2),(int(7.5*Q),int(14.4*Q))); s.im=ImageChops.subtract(s.im,k.im); s.d=ImageDraw.Draw(s.im); return s
@ico
def recon(): return I['p_move']
@ico
def evac():     # 撤離：往外的箭頭加旗桿
    s=Ico(); s.rect(3,2.6,2,19).poly((5,3),(13.6,6.4),(5,10)); return s.rect(9,14.2,8,3.2).poly((16,10.4),(16,21.2),(22.6,15.8))
@ico
def plus(): return Ico().rect(10.2,3.6,3.6,16.8).rect(3.6,10.2,16.8,3.6)
@ico
def minus(): return Ico().rect(3.6,10.2,16.8,3.6)
@ico
def close(): return Ico().line(3.4,(5.4,5.4),(18.6,18.6),cap=True).line(3.4,(18.6,5.4),(5.4,18.6),cap=True)
@ico
def skip(): return Ico().poly((3,4),(11,12),(3,20)).poly((11,4),(19,12),(11,20)).rect(19.2,4,2.4,16)
@ico
def again(): return Ico().arc(12,12.6,8,300,600-60,2.8).poly((19.4,2.4),(19.6,10.6),(12.2,8.2))
@ico
def exit_(): return Ico().rect(2.6,2.6,10,2.4).rect(2.6,2.6,2.4,18.8).rect(2.6,19,10,2.4).rect(8.4,10.4,8,3.2).poly((15.4,6.4),(15.4,17.6),(22.2,12))
@ico
def map_():     # 折起來的地圖
    s=Ico(); s.poly((2,5),(8.2,2.6),(8.2,19),(2,21.4)).poly((9,2.6),(15,5),(15,21.4),(9,19)).poly((15.8,5),(22,2.6),(22,19),(15.8,21.4)); s.line(1.3,(3.4,16),(6.8,11.6),c=0).line(1.3,(10.2,9.6),(13.8,14),c=0); return s.poly((18.9,8),(21,10.6),(18.9,13.2),(16.8,10.6),c=0)
@ico
def list_():
    s=Ico()
    for y in (4,10.4,16.8): s.poly((4.6,y-1),(7,y+1.6),(4.6,y+4.2),(2.2,y+1.6)).rect(9.4,y+.3,12.4,2.6)
    return s
@ico
def ap():       # 穿甲彈
    s=shell(12,1.6,8,20.6); return s.poly((12,4.6),(13.8,9.4),(10.2,9.4),c=0)
@ico
def belt():     # 彈鏈
    s=Ico()
    for i,x in enumerate((4,9.3,14.6,19.9)): shell(x,4.6,3.9,15,s,band=False)
    return s.rect(1.4,12.4,21.2,1.1,c=0).rect(1,13.5,22,2.2).rect(1.4,15.7,21.2,1,c=0)
@ico
def clock(): return Ico().ring(12,12,10,2.2).line(2,(12,6),(12,12.4),(16.4,14.8),cap=True)
@ico
def warn(): return Ico().poly((12,1.8),(23,21.4),(1,21.4)).rect(10.8,8,2.4,7.4,c=0).dot(12,18.2,1.5,c=0)
@ico
def skull():    # 擊毀
    s=Ico(); s.dot(12,10,8.6).rect(7.4,14,9.2,7).dot(8.6,10.4,2.5,c=0).dot(15.4,10.4,2.5,c=0).poly((12,12.4),(13.4,15.4),(10.6,15.4),c=0)
    for x in (9.6,11.6,13.6): s.rect(x,17.6,.8,3.6,c=0)
    return s
# ───────────── 作戰目標 ─────────────
@ico
def bunker():   # 砲廓
    s=Ico(); s.poly((1.4,20.6),(3.4,11),(7.4,5.4),(16.6,5.4),(20.6,11),(22.6,20.6)); return s.poly((5.6,11),(18.4,11),(17,15.4),(7,15.4),c=0).rect(10.6,12.2,2.8,10.4).rect(9.4,20.6,5.2,2.2)
@ico
def coast():    # 海岸砲：長砲管對著海浪
    s=Ico(); s.poly((2,16.4),(3.4,9.4),(7,6.4),(12,6.4),(14,9.4),(14,16.4)).poly((12.6,8.8),(23,5.8),(23,8.2),(13.4,11.8))
    for x in (2,8.8,15.6): s.arc(x+3.4,17.8,3.4,20,160,1.7)
    return s
@ico
def battery():  # 野戰重砲
    s=Ico(); s.poly((8.6,13),(21.8,2.6),(23.2,4.6),(11.4,15.6)).poly((9,11.8),(12.4,8),(14.8,15.4),(11,16.6)).ring(9.6,16.6,4.9,1.9).dot(9.6,16.6,1.4); return s.poly((1,21.6),(1,19.4),(7,16),(7.6,17.6))
@ico
def hangar():   # 機場：機庫
    s=Ico(); s.pie(12,15,10.8,180,360).rect(1.2,15,21.6,5.6).pie(12,16,7.6,180,360,c=0).rect(4.4,16,15.2,4.6,c=0); k=Ico(); k.im.paste(I['plane'].im.resize((int(12*Q),)*2),(int(6*Q),int(9.6*Q))); return s.add(k)
@ico
def hq():       # 指揮中樞：天線與電波
    s=Ico(); s.poly((10.8,9),(13.2,9),(17,21.6),(14.2,21.6),(12,13.6),(9.8,21.6),(7,21.6)).rect(9,16.4,6,1.5).dot(12,7,2.2); return s.arc(12,7,5.6,300,420,1.7).arc(12,7,9.2,304,416,1.7).arc(12,7,5.6,120,240,1.7).arc(12,7,9.2,124,236,1.7)
@ico
def anchor():   # 登陸地點
    s=Ico(); s.ring(12,4.6,3,1.5).rect(10.9,7,2.2,14).rect(6.6,8.8,10.8,2).arc(12,12.4,8.8,20,160,2.3); return s.poly((1.8,11.6),(7.2,14.6),(2.4,17.4)).poly((22.2,11.6),(16.8,14.6),(21.6,17.4))
@ico
def star(): return burst(12,12.4,10.8,4.4,5)
@ico
def threat():   # 威脅
    s=Ico(); s.ring(12,12,10.4,1.9); return burst(12,12.6,7,2.9,5,s)
# ───────────── 百科分類 ─────────────
@ico
def train():
    s=Ico(); s.rect(1.6,8,12.4,8.6).rect(14.4,4.6,7.6,12).rect(3.6,3.6,2.8,4.4).rect(8.4,5.4,2.6,2.6).rect(16.2,6.6,4,3.6,c=0).poly((.6,16.6),(4,16.6),(4,20.4),(1.4,20.4))
    for x in (6.4,11.4,17.6): s.dot(x,18.6,2.5).dot(x,18.6,.9,c=0)
    return s
@ico
def facility(): # 設施：廠房與煙囪
    return Ico().poly((1.6,21),(1.6,11.4),(7.2,7.6),(7.2,11.4),(12.8,7.6),(12.8,11.4),(15.6,9.6),(16,2.4),(19.4,2.4),(20.2,11.4),(22.4,11.4),(22.4,21)).rect(4.4,14.6,3.2,2.6,c=0).rect(10.2,14.6,3.2,2.6,c=0).rect(16,14.6,3.4,6.4,c=0)
# ───────────── 天賦：副武裝與壓制 ─────────────
@ico
def s1(): return belt()
@ico
def sA():       # 高射速：砲口加速度線
    k=Ico(); k.im.paste(I['p_sup'].im.resize((int(15.6*Q),)*2),(int(8*Q),int(4.2*Q))); return k.rect(.8,6.4,6.4,1.8).rect(.2,11.1,5.6,1.8).rect(.8,15.8,6.4,1.8)
@ico
def sB():       # 重機砲：粗砲口
    s=Ico(); s.dot(12,12,10.4).dot(12,12,8.7,c=0)
    for i in range(3): a=math.radians(i*120-90); s.dot(12+4.4*math.cos(a),12+4.4*math.sin(a),4).dot(12+4.4*math.cos(a),12+4.4*math.sin(a),2,c=0)
    return s
def small(name,x,y,w,s=None):   # 把別的圖示縮小貼進來，四周留一圈空白
    s=s or Ico(); m=I[name].im.resize((int(w*Q),)*2,Image.LANCZOS); k=Ico(); k.im.paste(m,(int(x*Q),int(y*Q)))
    s.im=ImageChops.lighter(ImageChops.subtract(s.im,k.im.filter(ImageFilter.BoxBlur(int(.9*Q))).point(lambda v:255 if v>3 else 0)),k.im); s.d=ImageDraw.Draw(s.im); return s
@ico
def s2(): return small('clock',12.4,12.4,11.4,small('rkt',.4,1.2,17.4))
@ico
def s3(): return small('plus',13.6,13.4,9.8,small('msl',.6,.2,18.6))
@ico
def s4():       # 曳光指示：彈道打到的目標有外框
    s=Ico(); s.line(1.9,(1.6,22.4),(6,18.2)).line(1.9,(7.6,16.6),(11,13.4)); s.dot(16,8,2.4)
    for a in range(4):
        k=Ico(); k.poly((9.4,1.4),(13.8,1.4),(13.8,3.2),(11.2,3.2),(11.2,5.8),(9.4,5.8)); s.add(k.rot(a*90,16,8))
    return s
@ico
def sX():       # 壓制射擊：低頭的人與頭上的彈道
    s=Ico(); s.rect(1,3.2,9,1.8).rect(12,3.2,10.6,1.8).rect(4,7.4,12,1.8).rect(18,7.4,4.6,1.8); return s.pie(12,19,6.4,180,360).rect(4.4,18.6,15.2,2).rect(9,14.2,6,.9,c=0)
@ico
def sY():       # 穿甲彈鏈：第四發不一樣
    s=Ico()
    for x in (3.6,8.4,13.2): shell(x,8.4,3.4,10.6,s,band=False)
    s.poly((19.6,1.4),(22.2,8),(22.2,19),(17,19),(17,8)); return s.rect(1,14.4,22,1,c=0).rect(1,20.4,22,1.8)
# ───────────── 天賦：裝甲與損管 ─────────────
@ico
def a1():       # 焊接補強：鋼板上的焊道
    s=plate(3,3,18,18); s.rect(11.4,3,1.2,18,c=0)
    for y in range(5): s.ring(12,5.2+y*3.4,2.4,1,c=0).dot(12,5.2+y*3.4,1.4)
    return s
@ico
def aA():       # 重裝甲：厚盾
    s=I['shield']; k=Ico(); k.im=s.im.copy(); k.d=ImageDraw.Draw(k.im); k.poly((12,5.4),(17.6,7.4),(17.6,11.6),(15.8,15.6),(12,18.6),(8.2,15.6),(6.4,11.6),(6.4,7.4)); return k.rect(4,8,16,1.2,c=0).rect(4,13,16,1.2,c=0)
@ico
def aB():       # 輕裝甲：薄盾加羽毛
    s=Ico(); s.poly((12,2),(20.5,5),(20.5,12),(18,17.4),(12,22),(6,17.4),(3.5,12),(3.5,5)).poly((12,4.2),(18.6,6.4),(18.6,11.8),(16.6,16.2),(12,19.6),(7.4,16.2),(5.4,11.8),(5.4,6.4),c=0); return s.poly((15.4,7),(16,11.4),(12,15.6),(9.4,16.4),(8.6,15.6),(9.6,12.4)).line(.9,(9,16.2),(14.4,9),c=0)
@ico
def a2():       # 間隙裝甲：兩層板，中間空的
    s=Ico(); s.rect(3,2.6,4,18.8).rect(12,2.6,5.4,18.8).rect(7,5.6,5,1.8).rect(7,16.6,5,1.8); return s.poly((23.4,12),(18.6,9.4),(18.6,14.6))
@ico
def a3():       # 戰場損管：板子上的補丁與扳手
    return small('tools',10.4,10.4,13.2,plate(1.4,1.4,15.6,15.6))
@ico
def a4():       # 防爆艙：艙壁擋住爆炸
    s=burst(7.6,12,7,3.2,8); return s.rect(15.6,2.4,4.4,19.2).rect(15.6,8,4.4,1,c=0).rect(15.6,15,4.4,1,c=0)
@ico
def a5(): return small('shells',11.6,11.2,12.2,small('crate',.4,1.4,17.6))
@ico
def aX():       # 反應裝甲：板上的藥塊
    s=Ico(); s.rect(2.4,3,3.4,18)
    for y in (3,9.4,15.8): s.poly((7,y),(14,y),(16,y+1.4),(16,y+3.8),(14,y+5.2),(7,y+5.2))
    return burst(19.6,12,4.2,1.9,7,s)
@ico
def aY():       # 損管長：臂章加扳手
    return small('tools',5.4,10.2,13.2,chevrons(2,1,None,12,9.4,2.5,4.4))
# ───────────── 天賦：機動偵察與協同 ─────────────
@ico
def m1():       # 越野行走：寬腳掌
    s=Ico(); s.rect(9.8,2,4.4,8).dot(12,10.8,3.2).poly((9.6,12),(14.4,12),(22,18.4),(18.6,18.4),(14.4,16),(14.4,18.8),(9.6,18.8),(9.6,16),(5.4,18.4),(2,18.4)); return s.rect(1.4,20.2,21.2,1.7)
@ico
def leg():
    s=Ico(); s.poly((8,1.6),(13.2,2.4),(18.6,9.8),(15.8,12.2),(8.4,6.6)).dot(16.6,10.8,2.9).poly((15,12.6),(18.4,12.4),(11.8,19.2),(9.4,17.6)).poly((9.4,17.4),(12.2,17.8),(17.4,22),(3.6,22)); return s.dot(16.6,10.8,1.2,c=0)
@ico
def mA(): return small('weight',12.4,12,11.4,small('leg',-.6,.2,20.6))
@ico
def mB(): return small('leg',5.6,1.2,19.6).rect(.8,5.4,6,1.8).rect(.2,10.6,8,1.8).rect(.8,15.8,5.4,1.8)
@ico
def m2():       # 行進間射擊：移動的砲與水平線
    s=Ico(); s.poly((3,9),(5.4,5.8),(12,5.8),(13.6,8)).rect(13,6.4,10,1.9).rect(1.8,9.8,15.4,4.2); s.arc(6.4,14.8,5.8,20,160,1.8).arc(17.6,14.8,5.8,20,160,1.8); return s
@ico
def m3(): return I['p_move']
@ico
def m4():       # 低噪音：喇叭加斜線
    s=Ico(); s.rect(2,9,4.4,6).poly((6.4,9),(13,4),(13,20),(6.4,15)).arc(13,12,5,-50,50,1.7).arc(13,12,8.6,-46,46,1.7); return s.line(4.2,(3,3),(21.6,21.6),c=0).line(2,(3,3),(21.6,21.6))
@ico
def m5():       # 協同標定：兩方指向同一點
    s=Ico(); s.ring(12,7.4,4.8,1.6).dot(12,7.4,1.6); s.line(1.3,(4.6,17.4),(8.6,10.6)).line(1.3,(19.4,17.4),(15.4,10.6)); return s.pie(4.6,22,4,180,360).pie(19.4,22,4,180,360)
@ico
def mX():       # 急速脫離：引擎加箭頭
    return small('engine',8.4,4.6,15.4).poly((.6,12.6),(6,7.6),(6,11),(8,11),(8,14.2),(6,14.2),(6,17.6))
@ico
def mY():       # 電子反制：天線與被打散的電波
    s=Ico(); s.poly((10.6,11),(13.4,11),(15.4,21.6),(8.6,21.6)).dot(12,8.6,2.4)
    for r in (5.6,9.2):
        for a in (310,350,130,170): s.arc(12,8.6,r,a,a+24,1.8)
    return s
# ───────────── 改裝配件 ─────────────
@ico
def none(): return Ico().ring(12,12,9.6,2).line(2,(5.6,18.4),(18.4,5.6))
@ico
def brake():    # 砲口制退器
    s=Ico(); s.rect(1,9.6,9,4.8).poly((10,7),(20.4,7),(22.6,9),(22.6,15),(20.4,17),(10,17)); s.rect(12,8.6,2.4,6.8,c=0).rect(16.6,8.6,2.4,6.8,c=0); return s.poly((11.6,5.6),(14.6,5.6),(12.2,1.8),(10.4,1.8)).poly((11.6,18.4),(14.6,18.4),(12.2,22.2),(10.4,22.2))
@ico
def flash():    # 消焰器
    s=Ico(); s.rect(1,9.8,9,4.4).poly((10,8.6),(19,5.6),(19,18.4),(10,15.4)); s.poly((12.4,10.4),(19,8.8),(19,10.8),(12.4,11.4),c=0).poly((12.4,12.8),(19,13.4),(19,15.4),(12.4,13.8),c=0); return s.poly((20.4,10),(23.4,12),(20.4,14))
@ico
def ram(): return I['f1']
@ico
def rack():     # 濕式彈架：砲彈泡在水裡
    s=Ico()
    for x in (6.6,12,17.4): shell(x,3,4,14,s,band=False)
    s.rect(2.4,8.4,1.9,13).rect(19.7,8.4,1.9,13).rect(2.4,19.6,19.2,1.9)
    for x in (4.6,9.6,14.6): s.arc(x+2.5,11.4,2.6,20,160,1.3,c=0)
    return s
@ico
def reserve(): return small('plus',13.4,12.6,10.4,small('shells',.2,.6,18.6))
@ico
def field_us(): return belt()
@ico
def mesh():     # 鐵絲網
    s=Ico()
    for i in range(-3,5): s.line(1.2,(i*5-2,4),(i*5+14,20)).line(1.2,(i*5+14,4),(i*5-2,20))
    k=Ico(); k.rect(2.4,4,19.2,16); s.im=ImageChops.multiply(s.im,k.im); s.d=ImageDraw.Draw(s.im); return s.rect(1.6,3,20.8,1.8).rect(1.6,19.2,20.8,1.8).rect(1.6,3,1.8,18).rect(20.6,3,1.8,18)
@ico
def cover(): return small('msl',5.4,6.8,13.2).poly((1.6,9.6),(5,3),(19,3),(22.4,9.6),(19.8,9.6),(17.6,5.6),(6.4,5.6),(4.2,9.6)).rect(1.6,9.6,2.4,11).rect(20,9.6,2.4,11)
@ico
def boots():    # 腿部護套
    s=Ico(); s.poly((8.4,1.6),(15.6,1.6),(15.6,14.6),(21.4,18.6),(21.4,21.8),(6.4,21.8),(6.4,14.6)); return s.rect(8.4,5,7.2,1.2,c=0).rect(7.8,9,7.8,1.2,c=0).rect(7,13,8.4,1.2,c=0)
@ico
def field_su(): # 加強骨架：桁架
    s=Ico(); s.rect(2,3.4,20,2.6).rect(2,18,20,2.6).line(2,(3.4,19),(8,5),(12,19),(16,5),(20.6,19)); return s
@ico
def field_fr(): # 鑄造護板：圓弧厚板
    s=Ico(); s.pie(12,20,15.6,205,335).pie(12,21.4,8.6,195,345,c=0); s.rect(0,17.4,24,7,c=0); return rivets(s,[(6.4,12.4),(12,8.6),(17.6,12.4)],1)
@ico
def hi():       # 高壓液壓泵：壓力表
    s=Ico(); s.ring(12,10.4,8.8,2).line(1.9,(12,10.4),(16.4,6.4)).dot(12,10.4,1.9).rect(10.2,19,3.6,3.6)
    for a in (150,190,230,270,310,350,30): s.dot(12+5.6*math.cos(math.radians(a)),10.4+5.6*math.sin(math.radians(a)),.75)
    return s
@ico
def seal():     # 自封管路：管子與水滴
    s=Ico(); s.rect(1,6,22,5.4).rect(9.4,4.4,5.2,8.6).rect(8.4,4,.9,9.4,c=0).rect(14.7,4,.9,9.4,c=0); return s.poly((12,14.4),(15.4,19),(12,22.6),(8.6,19)).dot(12,19.4,3)
@ico
def quiet(): return I['m4']
@ico
def field_uk(): # 工兵步行架：腿跨過壕溝
    s=small('leg',2.8,-.6,18.6); return s.rect(.8,19.4,6.4,3.4).rect(16.8,19.4,6.4,3.4)
@ico
def field_jp(): # 靜音傳動：齒輪加葉子
    s=gear(9.4,9.6,8.2,2.8); return s.poly((22.6,11.6),(22,18.4),(17.6,22.4),(12.4,21.8),(13,17.6),(17,13.4),c=255).line(1,(13,21.6),(20.4,14),c=0)
@ico
def field_it(): # 快速傳動：齒輪加速度線
    return gear(15,12,8.4,3).rect(.6,6.4,5.4,1.8).rect(0,11.1,5,1.8).rect(.6,15.8,5.4,1.8)
@ico
def field_cz(): # 強化懸吊：避震彈簧
    s=Ico(); s.rect(5,1.6,14,2.4).rect(5,20,14,2.4).rect(11,3,2,18)
    for i in range(4): s.line(2.1,(6,8+i*3.6),(18,5.4+i*3.6),cap=True)
    return s
@ico
def radio():    # 無線電
    s=Ico(); s.rect(3,9.4,18,12.2).rect(16.6,1.4,1.7,8).dot(17.4,2,1.6); s.dot(8.6,15.4,3.6,c=0).dot(8.6,15.4,1.6).rect(14.4,12,4.8,1.4,c=0).rect(14.4,15,4.8,1.4,c=0); return s.rect(14.4,18,4.8,1.4,c=0)
@ico
def rig(): return small('crate',10.4,10.6,13,small('tools',-.4,-.4,17.6))
@ico
def stereo():   # 立體測距儀：橫著的長鏡筒
    s=Ico(); s.rect(1,8.4,22,5.2).dot(3.8,11,3.4).dot(20.2,11,3.4).dot(3.8,11,1.7,c=0).dot(20.2,11,1.7,c=0).rect(9.4,6.8,5.2,8.4); return s.rect(11.1,15,1.8,3).poly((11.4,17),(12.6,17),(16.6,22.4),(14.6,22.4),(12,19),(9.4,22.4),(7.4,22.4)).dot(12,11,1.5,c=0)
@ico
def ir():       # 探照燈
    s=Ico(); s.poly((2,8.4),(8.6,5.6),(8.6,16.4),(2,13.6)).rect(9.2,4.8,2.2,12.4).rect(4,14.6,2,5).rect(1.6,19.2,7,2); return s.poly((12.6,8),(23,3.6),(23,6.2),(12.6,9.6)).rect(12.6,10.3,10.4,1.6).poly((12.6,14),(23,18.4),(23,15.8),(12.6,12.4))
@ico
def field_de(): return I['f5']
@ico
def field_se(): # 行進瞄具：陀螺儀
    s=Ico(); s.ring(12,12,10.2,1.7).dot(12,12,2.6).rect(11.2,1.4,1.6,21.2); k=Ico(); k.d.ellipse([1.8*Q,8*Q,22.2*Q,16*Q],outline=255,width=int(1.6*Q)); return s.add(k)
# 野戰套件
@ico
def kit_de(): return I['f5']
@ico
def kit_su():   # 粗獷耐用：大螺帽
    s=Ico(); s.poly(*[(12+10.6*math.cos(math.radians(i*60)),12+10.6*math.sin(math.radians(i*60))) for i in range(6)]).dot(12,12,5,c=0); return s.ring(12,12,3.6,1.2)
@ico
def kit_us(): return belt()
@ico
def kit_uk():   # 工兵特化：推土鏟
    s=Ico(); s.poly((18.4,6),(22.4,5),(20.8,12.6),(22.8,20.6),(18.4,20.6),(16.8,12.6)).rect(9.6,11.4,8,2).rect(9.6,15.6,8,2).poly((1.4,14),(3.4,7.4),(9.4,7.4),(10,14)).rect(1.4,14.6,9,6); return s.rect(4.4,9,3.6,3,c=0)
@ico
def kit_fr(): return I['field_fr']
@ico
def kit_se(): return I['field_se']
@ico
def kit_jp(): return I['field_jp']
@ico
def kit_it(): return I['field_it']
@ico
def kit_cz(): return I['field_cz']
# ───────────── 設定 ─────────────
@ico
def cloud():
    s=Ico(); s.dot(6.6,13.6,4.6).dot(12.6,9.6,6).dot(18.4,13.8,4.2).rect(6.6,12.4,11.8,5.8); return s.poly((12,8.6),(16,13),(13.4,13),(13.4,22),(10.6,22),(10.6,13),(8,13),c=0).poly((12,10.6),(15.4,14.6),(13,14.6),(13,22.4),(11,22.4),(11,14.6),(8.6,14.6))
@ico
def screen():
    return Ico().rect(1.6,3.4,20.8,13.8).rect(3.6,5.4,16.8,9.8,c=0).rect(9.6,17.2,4.8,2.4).rect(6.4,19.6,11.2,1.8).poly((5,13.8),(9.4,8.6),(12.4,12),(14.6,10),(19,13.8))
@ico
def sound():
    return Ico().rect(2,9,4.4,6).poly((6.4,9),(13,4),(13,20),(6.4,15)).arc(13,12,5,-50,50,1.8).arc(13,12,8.8,-48,48,1.8)
@ico
def hand():     # 操作：手指按鍵
    s=Ico(); s.arc(9.4,6.8,5.6,160,380,1.6).rect(7.9,4.6,3,12).dot(9.4,4.8,1.5); s.poly((7.9,12.4),(4.2,11.4),(3.4,13.4),(8.4,21.8),(18,21.8),(20,13),(10.9,10.8)); return s
@ico
def more():
    return Ico().dot(4.6,12,2.6).dot(12,12,2.6).dot(19.4,12,2.6)
@ico
def info(): return Ico().dot(12,12,10.4).rect(10.7,10.4,2.6,7.4,c=0).dot(12,7,1.6,c=0)
@ico
def left(): return Ico().poly((15.8,3),(19,6),(12,12),(19,18),(15.8,21),(5.6,12))
@ico
def right(): return Ico().poly((8.2,3),(5,6),(12,12),(5,18),(8.2,21),(18.4,12))
@ico
def chart():    # 數據報告
    return Ico().rect(2.4,2.6,2,18.8).rect(2.4,19.4,19.6,2).rect(6.6,12,3.4,6).rect(11.6,7.6,3.4,10.4).rect(16.6,4,3.4,14)
@ico
def xray():     # 剖面：半邊實心、半邊只剩線條
    s=plate(2.6,4,18.8,16); s.rect(12,5.6,7.8,12.8,c=0).dot(16,12,3.2).rect(11.4,2,1.2,20); return s
@ico
def walk(): return I['leg']
@ico
def fire():     # 開火：砲口焰
    s=burst(16.6,12,6.8,2.9,8); return s.rect(1,9.6,7.4,4.8).rect(7.4,8.4,2.2,7.2)
@ico
def eye():
    s=Ico(); s.poly((1,12),(5,7.6),(12,4.8),(19,7.6),(23,12),(19,16.4),(12,19.2),(5,16.4)).dot(12,12,5,c=0); return s.dot(12,12,2.9)
@ico
def still():    # 靜止：停止鍵
    return Ico().rect(5,4,5,16).rect(14,4,5,16)
CELL=96; COLS=12
def main():
    here=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); names=sorted(I)
    rows=(len(names)+COLS-1)//COLS
    a=Image.new('L',(COLS*CELL,rows*CELL),0)
    for i,k in enumerate(names): a.paste(I[k].out(CELL-8),((i%COLS)*CELL+4,(i//COLS)*CELL+4))      # 四周留 4 點空白，縮小時才不會沾到隔壁
    im=Image.new('RGBA',a.size,(255,255,255,0)); im.putalpha(a); im.save(os.path.join(here,'assets/ui/icons.png'),optimize=True)
    json.dump({k:i for i,k in enumerate(names)},open(os.path.join(here,'assets/ui/icons.json'),'w'),separators=(',',':'),sort_keys=True)
    print(len(names),'個圖示',os.path.getsize(os.path.join(here,'assets/ui/icons.png')),'位元組')
    if '--sheet' in sys.argv:
        sh=Image.new('RGB',(COLS*124,rows*132),(22,21,18)); d=ImageDraw.Draw(sh)
        for i,k in enumerate(names):
            x,y=(i%COLS)*124,(i//COLS)*132; sh.paste((226,192,126),(x+14,y+6),I[k].out(96)); d.text((x+62,y+106),k,fill=(170,164,150),anchor='ma',font=ImageFont.load_default(16))
        sh.save(sys.argv[sys.argv.index('--sheet')+1])
if __name__=='__main__': main()
