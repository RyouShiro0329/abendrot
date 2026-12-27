"""砲座左右轉＋砲身俯仰的穿模檢查：真的拿三角面去比（check_turret_sweep.py 比的是外框，只管左右轉）。
用法（座標都是沒縮放的公尺，零件原點寫世界座標）：
  blender --background --python blender/check_gun_sweep.py -- abendrot-game/opel.py \
    --base op_truck,op_ctl --car op_car,op_eye=0,1.26,0 --gun op_gun=0,2.50,0 --pitch=-6,80 --ignore trn,fdl
--base、--car、--gun 都可以用逗號寫好幾個零件（跟著一起動的寫在同一組）。
--ignore：本來就要互相咬住的零件（砲耳軸、齒條、進彈口），比砲身和砲座時，任一邊在名單裡就略過；
砲座和底座比時，兩邊都在名單裡才略過（小齒輪咬齒環）；砲身和底座比時一律照算。
輸出：每 10 度方位最低能壓到幾度（往下多試到 -25 度）、範圍內碰到什麼、砲口實際位置。範圍內有碰到就回傳 1。
"""
import argparse, math, os, re, sys
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

def part(s):
    k, v = s.split('=')               # 零件名[,零件名…]=x,y,z
    return k, Vector(tuple(float(x) for x in v.split(',')))

ap = argparse.ArgumentParser()
ap.add_argument('py_file')
ap.add_argument('--base', required=True)
ap.add_argument('--car', type=part, required=True)
ap.add_argument('--gun', type=part, required=True)
ap.add_argument('--pitch', default='-5,80')
ap.add_argument('--yaw-step', type=int, default=10)
ap.add_argument('--ignore', default='')
a = ap.parse_args(sys.argv[sys.argv.index('--') + 1:])
LO, HI = (int(v) for v in a.pitch.split(','))
src = re.split(r"\n(?=if __name__|save\(\)|bpy\.context\.view_layer\.update\(\))", open(a.py_file, encoding='utf-8').read())[0]
exec(compile(src, a.py_file, 'exec'), {'__file__': os.path.abspath(a.py_file), '__name__': 'check'})
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()

def gather(names):
    """一組零件的全部三角面（遊戲座標），連同每一面屬於哪個物件。"""
    vs, fs, who = [], [], []
    names = names.split(',')
    lost = [n for n in names if not any(o.get('part') == n for o in bpy.data.objects)]
    if lost:
        sys.exit('沒有這個零件：' + '、'.join(lost))
    for o in bpy.data.objects:
        if o.get('part') not in names or o.get('cutter'):
            continue
        m = o.evaluated_get(dg).to_mesh()
        n = len(vs)
        vs += [Vector((p.x, p.z, -p.y)) for p in (o.matrix_world @ v.co for v in m.vertices)]
        for f in m.polygons:
            q = list(f.vertices)
            for i in range(1, len(q) - 1):
                fs.append((n + q[0], n + q[i], n + q[i + 1]))
                who.append(o['part'] + ':' + o.name.split('.')[0])
    return vs, fs, who

def tree(g, m=Matrix()):
    return BVHTree.FromPolygons([m @ v for v in g[0]], g[1])

base, car, gun = gather(a.base), gather(a.car[0]), gather(a.gun[0])
T = Matrix.Translation
base_t = tree(base)
skip = set(a.ignore.split(','))
bad = {}
def note(kind, x, y, at):
    bad.setdefault((kind, x, y), []).append(at)

def posed(yaw, pitch):
    r = Matrix.Rotation(math.radians(yaw), 4, 'Y')
    return T(a.car[1]) @ r @ T(a.gun[1] - a.car[1]) @ Matrix.Rotation(math.radians(-pitch), 4, 'X')

# 一、砲座對底座
for yaw in range(0, 360, a.yaw_step):
    m = T(a.car[1]) @ Matrix.Rotation(math.radians(yaw), 4, 'Y')
    for i, j in tree(car, m).overlap(base_t):
        if not (car[2][i].split(':')[1] in skip and base[2][j].split(':')[1] in skip):
            note('砲座碰底座', car[2][i], base[2][j], yaw)
# 二、砲身對底座：每個方位從最高往下壓，找最低能壓到哪
low = {}
for yaw in range(0, 360, a.yaw_step):
    clear = None
    for pitch in range(HI, -26, -1 if a.yaw_step >= 10 else -5):
        hit = tree(gun, posed(yaw, pitch)).overlap(base_t)
        if hit:
            if pitch >= LO:
                for i, j in hit:
                    note('砲身碰底座', gun[2][i], base[2][j], (yaw, pitch))
            break
        clear = pitch
    low[yaw] = clear
# 三、砲身對砲座：只跟俯仰有關
car_t = tree(car, T(a.car[1]))
for pitch in range(LO, HI + 1, 1):
    for i, j in tree(gun, posed(0, pitch)).overlap(car_t):
        if gun[2][i].split(':')[1] not in skip and car[2][j].split(':')[1] not in skip:
            note('砲身碰砲座', gun[2][i], car[2][j], pitch)

far = max(gun[0], key=lambda v: v.z)
xs, ys = [v.x for v in gun[0]], [v.y for v in gun[0]]
print('=== 砲座與砲身掃描：%s（方位每 %d 度，俯仰 %d～%d 度每 1 度） ===' % (a.py_file, a.yaw_step, LO, HI))
print('砲口：砲耳軸前方 %.2f 公尺；外框中心偏離砲管軸 左右 %+.3f、上下 %+.3f 公尺' % (far.z, (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2))
print('每個方位最低能壓到（往下只試到 -25）：', ' '.join('%d°:%s' % (y, p) for y, p in low.items()))
for (k, x, y), at in sorted(bad.items()):
    print('  碰到 %s：%s × %s，%d 次，例如 %s' % (k, x, y, len(at), at[0]))
print('不通過' if bad else '通過：範圍內沒有碰到')
sys.exit(1 if bad else 0)
