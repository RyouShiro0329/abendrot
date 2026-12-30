# 登陸船團：攻擊運輸艦貝菲爾德號、戰車登陸艦 LST(2)、巡洋艦貝爾法斯特號。每一艘的史實來源、量法、估計的地方寫在各自的檔案開頭（convoy_transport.py、convoy_lst.py、convoy_cruiser.py）。
# 背景版（一艘一個網格，每艘 4,000～5,000 面，手機同時會有五、六艘）：
#   blender --background --python abendrot-godot/tools/blender/convoy.py
#   godot --headless --path abendrot-godot -s tools/import_flora.gd -- allies
# 完整版（部位分開，格式同內華達號，擺在 assets/units/）：
#   blender --background --python abendrot-godot/tools/blender/convoy.py -- --fine [--only=belfast,bayfield,lst]
#   godot --headless --path abendrot-godot -s tools/import_warships.gd
#   godot --headless --path abendrot-godot -s tools/bake_aim.gd -- belfast（換了部位的外形才要重算瞄準點）
# 兩版是同一支腳本：背景版是完整版拿掉細節（convoy_kit.py 的 FINE），改位置只要改一個地方。
# 全部用實船公尺寫，背景版匯出縮成 K＝.2053、完整版 .44，和戰艦的小版、參戰版一樣（見 ships_kit.py）：背景版擺在 200～500 公尺外，看起來像 1～2.5 公里外。
# 座標：x 左右（+x 是左舷）、y 向上（0＝水線）、z 往船頭；原點在水線正中央。s＝離船頭幾公尺，h＝離水線幾公尺。
# 背景版的取捨：欄杆和大部分的索具不做，桅桁、撐條比實物粗；浮筏、舷窗與 20 公厘砲比完整版少，LST 的 40 公厘砲六門做五門。
# 編號：背景版一大塊結構一個（船殼、甲板、艦橋、煙囪、吊桿、砲……11～13 組，見 Boat.tag）。零件各自編號的話，400 公尺外整艘只剩描線，會糊成一條黑線。
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from convoy_kit import FINE
from ships_kit import export, trim
import convoy_cruiser, convoy_lst, convoy_transport

FULL = {'belfast': convoy_cruiser.ENTRY, 'bayfield': convoy_transport.ENTRY, 'lst': convoy_lst.ENTRY}
only = [a[7:].split(',') for a in sys.argv if a.startswith('--only=')]          # 完整版只重做其中幾艘
if __name__ == '__main__' and FINE: import ships; ships.fine({k: v for k, v in FULL.items() if not only or k in only[0]})
elif __name__ == '__main__': export([f() for f in (convoy_transport.bayfield, convoy_lst.lst, convoy_cruiser.belfast)], 'allies', trim)
