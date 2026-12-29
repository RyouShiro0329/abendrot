# 雷達站的機構檢查（改 tools/blender/radar.py 之後一定要跑，有問題會以錯誤結束）：
# 一、天線、操作艙每 5 度轉一圈，有沒有撞到圓牆、混凝土座、發電機掩體；床架天線左右掃的時候有沒有撞到屋頂上的東西、會不會和大天線互相打到。
# 二、打掉以後的姿勢：大天線往下垂、床架天線往後倒，過程每一步有沒有穿進操作艙、圓牆、掩體。
# 三、每一塊零件都要接得到地面或自己的軸（隔 3 公分以上就算懸空），缺角被打飛以後也一樣。
# 角度照遊戲的資料（tools/import_buildings.gd 的 slump、scripts/units/radar_set.gd 的 SCAN），這裡的數字要跟著改。
# 用法：blender --background --python abendrot-godot/tools/blender/check_radar.py
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
from mathutils import Matrix, Vector as V
from mathutils.bvhtree import BVHTree
import radar as r

DROOP = math.radians(float(os.environ.get('DROOP', -4)))      # 大天線垂到這個仰角
FLOP = math.radians(float(os.environ.get('FLOP', 104)))        # 床架天線往後倒幾度
SCAN = 18                        # 床架天線左右各掃幾度
GAP = .03
bad = []
M = {m.name.split('_', 1)[1]: m for m in r.station()}

def soup(name, mat=Matrix(), skip=None):
    """這個模型的所有零件：[(頂點, 面)]；skip＝不比的零件（本來就嵌在一起的軸承、轉盤）"""
    out = []
    for k, (vs, fs, *_ ) in enumerate(M[name].parts):
        if skip and skip(vs): continue
        out.append(([mat @ v for v in vs], fs))
    return out

def tree(parts):
    vs = []; fs = []
    for v, f in parts: n = len(vs); vs += v; fs += [[n + i for i in t] for t in f]
    return BVHTree.FromPolygons(vs, fs, epsilon=0.)

def hit(what, a, b):
    n = a.overlap(b)
    if n: bad.append(what); print('  撞到：', what, '（%d 處）' % len(n))
    return bool(n)

near = lambda vs, rr, z0, z1: all(math.hypot(v.x, v.y) < rr and z0 < v.z < z1 for v in vs)
ring = lambda vs: near(vs, 1.56, 2.4, 3.0)                     # 迴轉齒環：上下兩半本來就貼著
axle = lambda vs: all(math.hypot(v.y, v.z) < .5 for v in vs)    # 俯仰軸（天線自己的座標）
bearing = lambda vs: all(math.hypot(v.y - r.AXIS[1], v.z - r.AXIS[2]) < .36 for v in vs)
T = Matrix.Translation
pitch = lambda a: T(V(r.AXIS)) @ Matrix.Rotation(-a, 4, 'X')   # 正的仰角＝碟面往上抬（正面是 -y）
seat = lambda yaw: T(V(r.MOUNT)) @ Matrix.Rotation(yaw, 4, 'Z')
flop = lambda yaw, a: seat(yaw) @ T(V(r.HINGE)) @ Matrix.Rotation(-a, 4, 'X')      # 往後（+y）倒

static = tree(soup('hull', skip=ring) + soup('gen') + soup('freyb', seat(r.FACE)))
cab = soup('cab', skip=ring) + soup('eye', T(V(r.DOME)))
dish = lambda a, chip=True: soup('ant', pitch(a)) + (soup('chip', pitch(a)) if chip else [])
turn = lambda parts, deg: [([Matrix.Rotation(math.radians(deg), 4, 'Z') @ v for v in vs], fs) for vs, fs in parts]

# 一、轉一圈
move = cab + dish(r.TILT); n = 0
for deg in range(0, 360, 5): n += hit('轉到 %d 度' % deg, tree(turn(move, deg)), static)
pts = [v for vs, _ in dish(r.TILT) for v in vs]; reach = max(math.hypot(v.x, v.y) for v in pts); low = min(v.z for v in pts if math.hypot(v.x, v.y) > 2.6)
print('轉一圈：掃到離軸 %.2f 公尺，最低離地 %.2f 公尺，最高 %.2f 公尺' % (reach, low, max(v.z for v in pts)))
for d in range(-SCAN, SCAN + 1, 6):
    f = soup('frey', flop(r.FACE + math.radians(d), 0)); hit('床架天線掃到 %d 度' % d, tree(f), tree(soup('gen')))
    close = min(math.hypot(v.x, v.y) for vs, _ in f for v in vs)
    if close < reach + .15: bad.append('兩座天線太近'); print('  太近：床架天線掃到 %d 度時離塔 %.2f 公尺' % (d, close))

# 二、打掉以後
fixed = tree([p for p in soup('cab') if not bearing(p[0])] + soup('eye', T(V(r.DOME))))
steps = 14
for k in range(steps + 1):
    a = r.TILT + (DROOP - r.TILT) * k / steps; body = [p for p in soup('ant', pitch(a), axle)] + soup('chip', pitch(a))
    hit('大天線垂到 %.0f 度碰到操作艙' % math.degrees(a), tree(body), fixed)
for deg in range(0, 360, 5): hit('垂下的天線在 %d 度碰到圓牆或掩體' % deg, tree(turn(dish(DROOP), deg)), static)
print('垂下後最低離地 %.2f 公尺' % min(v.z for vs, _ in dish(DROOP) for v in vs))
for d in range(-SCAN, SCAN + 1, 6):
    yaw = r.FACE + math.radians(d)
    for k in range(steps + 1):
        a = FLOP * k / steps; f = tree(soup('frey', flop(yaw, a), lambda vs: all(math.hypot(v.y, v.z) < .2 for v in vs)))
        hit('床架天線從 %d 度倒到 %.0f 度碰到掩體' % (d, math.degrees(a)), f, tree(soup('gen'))); hit('床架天線倒到 %.0f 度碰到轉盤' % math.degrees(a), f, tree(soup('freyb', seat(yaw))))
    end = [v for vs, _ in soup('frey', flop(yaw, FLOP)) for v in vs]; close = min(math.hypot(v.x, v.y) for v in end)
    if close < reach + .1: bad.append('倒下的床架天線擋到大天線'); print('  太近：從 %d 度倒下離塔 %.2f 公尺' % (d, close))

# 三、懸空
def loose(what, parts, root):
    """從 root 說的那些零件開始，一路接過去；接不到的就是懸空"""
    trees = [BVHTree.FromPolygons(v, f, epsilon=0.) for v, f in parts]; box = [(V(map(min, zip(*v))), V(map(max, zip(*v)))) for v, _ in parts]
    def touch(i, j):
        if any(box[i][0][k] > box[j][1][k] + GAP or box[j][0][k] > box[i][1][k] + GAP for k in range(3)): return False
        if trees[i].overlap(trees[j]): return True
        for a, b in ((i, j), (j, i)):
            for v in parts[a][0]:
                if trees[b].find_nearest(v, GAP)[0] is not None: return True
        for v in parts[i][0][:1]:                                # 整個包在裡面的
            if trees[j].ray_cast(v, V((0, 0, 1)))[0] is not None and trees[j].ray_cast(v, V((0, 0, -1)))[0] is not None: return True
        return False
    seen = {i for i, p in enumerate(parts) if root(p[0])}; todo = list(seen)
    while todo:
        i = todo.pop()
        for j in range(len(parts)):
            if j not in seen and touch(i, j): seen.add(j); todo.append(j)
    for j in range(len(parts)):
        if j not in seen: c = (box[j][0] + box[j][1]) / 2; bad.append('懸空'); print('  懸空：%s 第 %d 塊，在 (%.2f, %.2f, %.2f)' % (what, j, *c))
    return len(parts)

ground = lambda vs: min(v.z for v in vs) < .1
total = loose('圓牆與底座', soup('hull'), ground) + loose('發電機掩體', soup('gen'), ground)
total += loose('操作艙', soup('cab') + soup('eye', T(V(r.DOME))), lambda vs: near(vs, 1.56, 2.4, 3.0))
total += loose('大天線', soup('ant') + soup('chip'), lambda vs: axle(vs) and max(v.x for v in vs) > 1.4) + loose('缺了角的大天線', soup('ant'), lambda vs: axle(vs) and max(v.x for v in vs) > 1.4)
total += loose('床架天線', soup('freyb') + soup('frey', T(V(r.HINGE))), ground)
print('懸空：看了 %d 塊零件' % total)
print('雷達站檢查', '通過' if not bad else '失敗：%d 處' % len(bad)); sys.stdout.flush()
if bad: os._exit(1)
