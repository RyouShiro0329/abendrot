"""搶灘過場跟拍的 38 公分艦砲砲彈（assets/ships/shell_38.res）。
俾斯麥號 38 cm SK C/34 的 L/4,5 高爆彈：長 1.71 公尺、彈徑 0.38 公尺、重 800 公斤（http://www.navweaps.com/Weapons/WNGER_15-52_skc34.php）。
尖細的是風帽，靠尾巴兩道銅色的是彈帶。遊戲的砲彈朝 +z 飛（blender 是 z 向上，匯出時 -y 變成 +z）；原點在重心。"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from kit import *
STEEL, HOOD, BAND, BASE, FIRE = rgb(0x7d837a), rgb(0x565d56), rgb(0xb98446), rgb(0x3a3733), rgb(0xffb050)
def shell():
    m = Model('shell_38'); L, R = 1.71, .19; at = lambda z: (0, -(z - .72), 0)                           # z＝離彈底多遠
    tube(m, [at(0), at(.10)], [R * .88, R], BASE, n=12); tube(m, [at(-.03), at(.01)], [R * .4, R * .45], FIRE, n=8, kind=3)      # 彈底的曳光管（發光件）
    for a, b, c in ((.10, .17, STEEL), (.17, .24, BAND), (.24, .30, STEEL), (.30, .36, BAND), (.36, .92, STEEL)):
        tube(m, [at(a), at(b)], [R * (1.05 if c == BAND else 1)] * 2, c, n=12, cap=False)
    tube(m, [at(.92), at(1.10), at(1.28), at(1.45), at(1.60), at(L)], [R, R * .95, R * .8, R * .55, R * .3, R * .06], HOOD, n=12)
    return m
if __name__ == '__main__': export([shell()], 'ships')
