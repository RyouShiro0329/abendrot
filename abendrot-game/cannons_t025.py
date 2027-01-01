# T-025 各國真實主砲樣品腳本（高面數 HD[0]=True）：
#   p_b17p：英國 QF 17-pounder（76.2mm L/55）—— 修長管身＋大型圓柱雙室制退器
#   p_b85z：蘇聯 85mm ZiS-S-53 —— 粗壯砲根＋無制退器厚壁素口
#   p_b75p：德國 7.5cm KwK 42 L/70 —— 超長細管＋雙室扁圓魚嘴制退器
# 皆直接接在座機現有 p_cannon 機匣（X = -1.42, y = 0.04, z = 0.55 起），全部真實空心砲膛！
# 預覽匯出（不覆蓋 bl.js）：blender --background --python abendrot-game/cannons_t025.py -- --out <json路徑>
import os,sys,math,json
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','blender'))
from blib import *

HD[0]=True
X=-1.42
C=(X,.04,0)

# ---------------- 1. 英國 QF 17-pounder（p_b17p） ----------------
cur[0]='p_b17p'
reg(lathe('b17',[
    (.55,.18),
    (.78,.215),
    (1.22,.20),
    (1.28,.155),
    (1.98,.142),
    (2.04,.168),   # 經典中段防震/配重箍
    (2.20,.168),
    (2.24,.132),
    (3.32,.108),
    (3.40,.108),
],C,'z',20),'b',id=20)
for z in(.96,1.16):
    reg(lathe('cl17',[(z-.03,.21),(z-.025,.23),(z+.025,.23),(z+.03,.21)],C,'z',18),'dk',id=21)
# 17 磅砲招牌：大型圓柱雙室制退器（真正空心砲膛！）
mz17=lathe('mz17',[
    (3.36,.125),
    (3.44,.205),
    (3.72,.205),
    (3.76,.170),
    (3.84,.205),
    (4.06,.200),
    (4.10,.155),
],C,'z',22)
cut(mz17,box('s1',.60,.16,.095,(X,.04,3.58),b=0))
cut(mz17,box('s2',.60,.16,.095,(X,.04,3.92),b=0))
cut(mz17,lathe('bo17',[(3.32,.082),(4.20,.082)],C,'z',18))
reg(mz17,'dk',35,2,id=24)
reg(lathe('in17',[(3.22,.080),(3.34,.080)],C,'z',14),'dk',kind=0,id=25)

# ---------------- 2. 蘇聯 85mm ZiS-S-53（p_b85z） ----------------
cur[0]='p_b85z'
b85=lathe('b85',[
    (.55,.19),
    (.82,.235),
    (1.36,.220),
    (1.42,.175),
    (2.38,.152),
    (2.44,.138),
    (3.42,.122),
    (3.46,.145),   # 厚壁素口微擴，無制退器！
    (3.60,.145),
    (3.63,.128),
],C,'z',22)
cut(b85,lathe('bo85',[(3.22,.088),(3.72,.088)],C,'z',18))
reg(b85,'b',35,id=30)
for z in(1.02,1.26,2.10):
    rb=.232 if z<1.3 else .166
    reg(lathe('cl85',[(z-.032,rb-.015),(z-.026,rb),(z+.026,rb),(z+.032,rb-.015)],C,'z',18),'dk',id=31)
reg(lathe('in85',[(3.12,.085),(3.24,.085)],C,'z',14),'dk',kind=0,id=32)

# ---------------- 3. 德國 7.5cm KwK 42 L/70（p_b75p） ----------------
cur[0]='p_b75p'
reg(lathe('b75',[
    (.55,.185),
    (.80,.220),
    (1.30,.205),
    (1.36,.152),
    (2.22,.135),
    (2.26,.118),
    (3.88,.094),
    (3.96,.094),
],C,'z',20),'b',id=40)
for z in(.98,1.20):
    reg(lathe('cl75',[(z-.028,.215),(z-.022,.232),(z+.022,.232),(z+.028,.215)],C,'z',18),'dk',id=41)
for z in(2.75,3.25):
    reg(lathe('kl75',[(z-.022,.116),(z+.022,.114)],C,'z',16),'x',kind=2,id=42)
# 雙室扁圓魚嘴制退器（豹式招牌！真正空心砲膛！）
mz75=lathe('mz75',[
    (3.92,.115),
    (4.00,.185),
    (4.24,.190),
    (4.28,.150),
    (4.36,.182),
    (4.56,.176),
    (4.60,.135),
],C,'z',22)
cut(mz75,box('s1',.56,.15,.095,(X,.04,4.12),b=0))
cut(mz75,box('s2',.56,.15,.095,(X,.04,4.44),b=0))
cut(mz75,lathe('bo75',[(3.88,.072),(4.70,.072)],C,'z',18))
reg(mz75,'dk',35,2,id=44)
reg(lathe('in75',[(3.78,.070),(3.90,.070)],C,'z',14),'dk',kind=0,id=45)

out=bake()
argv=sys.argv
if '--out' in argv:
    path=argv[argv.index('--out')+1]
    os.makedirs(os.path.dirname(os.path.abspath(path)),exist_ok=True)
    open(path,'w').write(json.dumps(out))
    print('PREVIEW_SAVED',path)
    if '--blend' in argv:
        bpy.ops.wm.save_as_mainfile(filepath=argv[argv.index('--blend')+1])
else:
    d=json.loads(open('bl.js').read().split('=',1)[1])
    d.update(out)
    open('bl.js','w').write('export const BL='+json.dumps(d))
