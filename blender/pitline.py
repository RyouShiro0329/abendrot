# 挖在地裡的坑與坑道的內襯（主人 2026-12-28：8 公分迫擊砲坑整座埋在土裡，要挖一個坑讓它合理地擺在裡面）。
# 遊戲的地形會照 emplace.js 的 dig 把坑口開出來（godot 的 world/pits.gd），從坑口看下去要有坑壁和坑底，這裡就是做那一層：
# 坑壁木板（kind 6）、坑底泥土。檢視頁那塊展示用地面（gd，零件 id 70）遊戲不用，所以坑壁不能靠它。
# 用法：每個坑一組（外殼, 內部空間），line() 把所有內部空間從每個外殼挖掉，相連的坑和坑道自然就通了。
from blib import *
WALL=.09      # 坑壁厚
def prism(x0,x1,zy):                              # 側面是任意多邊形的長條：zy＝[(z,y)…]
    return loft('pr',[[(x,y,z) for z,y in zy] for x in(x0,x1)])
def round_pit(x,z,r,fy,top=0):
    return (lathe('po',[(fy-.1,r+WALL),(top,r+WALL)],(x,0,z),'y',28),lathe('pi',[(fy,r),(1,r)],(x,0,z),'y',28))
def trench(x,z,w,d,fy,rot=0,top=0,ends=(1,1)):    # ends：前端（+z）、後端（-z）要不要有牆
    zo=[-(d/2+(WALL if ends[1] else .02)),d/2+(WALL if ends[0] else .02)]
    o=box('to',w+2*WALL,top-fy+.1,zo[1]-zo[0],(x+math.sin(rot)*(zo[0]+zo[1])/2,(top+fy-.1)/2,z+math.cos(rot)*(zo[0]+zo[1])/2),(0,rot,0),b=0)
    e=[0 if k else .1 for k in ends];dd=d+e[0]+e[1];s=(e[0]-e[1])/2
    return (o,box('ti',w,3,dd,(x+math.sin(rot)*s,fy+1.5,z+math.cos(rot)*s),(0,rot,0),b=0))
def line(pairs,gid=88):
    for o,_ in pairs:
        for _,i in pairs:cut(o,i)
        reg(o,'w',25,kind=6,id=gid)
def slope(x,w,z0,y0,z1,y1,under=.12,gid=89):      # 坑道底的土坡：從 (z0,y0) 斜到 (z1,y1)，底下往下多填 under
    reg(prism(x-w/2,x+w/2,[(z0,y0),(z1,y1),(z1,min(y0,y1)-under),(z0,min(y0,y1)-under)]),'w',30,kind=0,id=gid)
def floor_disc(x,z,r,fy,gid=89):reg(lathe('fd',[(fy-.02,r),(fy+.012,r)],(x,0,z),'y',28),'w',30,kind=0,id=gid)
def floor_rect(x,z,w,d,fy,rot=0,gid=89):reg(box('fr',w,.03,d,(x,fy,z),(0,rot,0),b=0),'w',30,kind=0,id=gid)
