# 座機砲耳軸 p_shaft：鍍鉻鋼軸加三道油封環，平常藏在車體和臂座裡，砲管抬高、武器往外滑開時才露出來（Godot 版 scripts/units/gun_slide.gd）
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *
cur[0]='p_shaft'
reg(lathe('ax',[(-.54,.17),(-.52,.2),(.52,.2),(.54,.17)],ax='x',n=32),'x',kind=2)
for x in(-.5,-.44,-.38):reg(lathe('sl',[(x-.02,.2),(x-.012,.215),(x+.012,.215),(x+.02,.2)],ax='x',n=32),'dk',id=21)
for a in range(4):reg(box('key',.9,.03,.05,(0,math.cos(a*pi/2+.4)*.2,math.sin(a*pi/2+.4)*.2),(-(a*pi/2+.4),0,0),.006),'m',id=30)      # 導鍵：讓砲身不會繞著軸打轉，扭力才傳得到車體
out=bake()
d=json.loads(open('bl.js').read().split('=',1)[1]);d.update(out);open('bl.js','w').write('export const BL='+json.dumps(d))
