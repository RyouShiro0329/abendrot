# 前進基地「灰鴉」的場景（選單、整備、出擊頁後面）。主人 2027-01-01：「座機跟基礎基地還有玩家能選擇的配件那些比較需要先處理」。
# 用法：blender --background --factory-startup --python abendrot-godot/tools/blender/hq.py [-- --only=near,yard,far,bits --nocheck]
#       godot --headless --path abendrot-godot -s tools/import_hq.gd        → assets/maps/hq.scn
# 模型分在 hq_hangar.py（機棚、吊車、整備台）、hq_yard.py（車輛、物資、帳篷）、hq_land.py（遠景、地面遮罩），工具在 hq_kit.py。
# 鏡頭只在座機前方偏右的一小段弧上擺（scripts/ui/hangar_view.gd），看得到的是 -x、-z 那一角；+x、+z 那兩邊只放少少的東西。
#
# 查證過的來源：
#   跑道板 PSP（M8）：一片 10 呎 × 15 吋（3.05 × 0.38 公尺）、30 公斤，長邊一邊是鉤一邊是槽，錯縫鋪、洞口往上捲邊 https://en.wikipedia.org/wiki/Marston_Mat
#   諾曼第前進機場的 PSP、方格鋼絲網（SMT，整捲鋪開、底下有時墊麻布）、塗柏油麻布 https://www.dday-overlord.com/?p=167799
#   Blister 機棚：弧形、早期木肋，後來用鋼桁架肋加波浪鋼板，Miskins 1939 年專利；有 Over、Extra Over 等大小 https://en.wikipedia.org/wiki/Blister_hangar
#   GMC CCKW：長 6.50、寬 2.24～2.29、篷高 2.97 公尺，353 型軸距 4.17，輪胎 7.50-20 https://en.wikipedia.org/wiki/GMC_CCKW
#   M1A1 重型救援車：長 7.14、寬 2.51、高 2.97 公尺 https://en.wikipedia.org/wiki/Kenworth_10-ton_6x6_heavy_wrecking_truck ；單臂吊車 180 度、手輪操作、兩側外伸腳、兩瓶氧一瓶乙炔、後期彎臂 https://www.militarytrader.com/military-vehicles/m1-m1a1-wreckers
#   整備台 B-1：可攜、液壓升降的樓梯加平台，0.9～3 公尺 https://aviationmiscmanuals.tpub.com/TM-1-1500-204-23-9/css/TM-1-1500-204-23-9_177.htm
#   金字塔帳篷 M-1934：16 呎見方、11 呎高 https://a-i-m.forumotion.co.uk/t1327-ref-tent-fire-resistant-pyramidal-m-1934-olive-drab-stock-no-24-t-320
#   600 加侖兩輪加油拖車（A-1、A-3 型）https://www.cckw.org/forum/viewtopic.php?p=16290 ；Jerrycan 20 公升 https://en.wikipedia.org/wiki/Jerrycan
#   偽裝網：撐高離開車身、邊緣拉開釘在地上 https://lonesentry.com/camouflage_manual/useofnets.html
# 取捨：Blister 各型的確切跨距與高度查不到原始圖，照大型的量級取跨距 19.8、進深 13.7 公尺，為了座機再墊高 1.5 公尺的矮牆；油罐與發電機拖車、彈藥堆的尺寸查不到圖，照車輪和人的比例做。
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
from hq_kit import *
import hq_hangar as H, hq_yard as Y, hq_land as L

WELD = (-9.4, -9.4)      # 焊接場：棚口裡面靠左，座機和左邊整備台中間的空隙看得到
def near():
    """機棚、吊車、整備台與座機周圍的東西"""
    m = Scene('near', 3); H.shell(m); H.inside(m); H.gantry(m); H.stand(m, -5.35, .95, math.pi / 2, 2.5); H.stand(m, 3.75, -5.15, -math.pi / 2, 3.2); H.service(m)
    with m.at(-12.9, 0, -4.3, yaw=-math.pi / 2): Y.generator(m)
    with m.at(WELD[0], 0, WELD[1], yaw=.55): Y.welding(m)
    with m.at(-9.3, 0, 4.9, yaw=.9): Y.missiles(m)
    m.new('待搬的箱子')
    for x, z, n in ((-5.9, -7.0, 3), (-14.3, -6.7, 4)):
        for i in range(n): m.crate((x + (i % 2) * .72 - .3, .31 * (i // 2), z + .04 * i), (.66, .30, .44), WOOD if i % 3 else OD, yaw=.06 * i, mark=rgb(0xb7ae8c))
    m.crate((1.9, 0, -7.35), (.9, .44, .5), WOOD, yaw=.3)                       # 休息的人坐的
    m.new('路障與樁')
    for x, z in ((-9.2, 8.6), (7.2, 8.6)): m.tube([(x, 0, z), (x, .8, z)], .05, mul(YEL, .9), 6); m.tube([(x, .5, z), (x, .68, z)], .056, BLK, 6)
    return m

def yard():
    """左邊的車輛、彈藥、崗哨與右邊的油料"""
    m = Scene('yard', 4)
    with m.at(-20.6, 0, -5.4, yaw=.22): Y.wrecker(m)
    with m.at(-30.2, 0, -10.8, yaw=.62): Y.cckw(m)
    with m.at(-23.9, 0, -16.2, yaw=.75):
        Y.ammo(m); m.new('偽裝網'); f = lambda u, v: (-4.6 + 8.6 * u, 2.9 + .42 * math.cos((u - .5) * 3) - 1.5 * abs(v - .42) ** 2 * 2.2 - .20 * abs(math.sin(u * math.pi * 3)) - 1.25 * max(0, v - .72) * 2, -2.3 + 6.4 * v); m.net(f, 30, 22, fill=.58)
        for u, v in ((0, .06), (.333, .06), (.666, .06), (1, .06), (0, .7), (.333, .7), (.666, .7), (1, .7)): p = V(f(u, v)); m.bar([(p.x, 0, p.z), p], .07, .07, WOOD_D, WD); e = p + V(((u - .5) * 2.6, -p.y, (v - .4) * 3.4)); m.tube([p, e], .014, CANVAS_L, 3, RAW, cap=False) if u in (0, 1) or v < .1 else None
    m.new('沙包胸牆'); m.sandbags([(-18.2, -4.9), (-18.2, -8.5)], 5); m.sandbags([(-32.5, -24.0), (-27.0, -28.6)], 5)
    Y.booth(m, -16.7, -6.7, .75)
    with m.at(-16.9, 0, -1.2, yaw=.5): Y.tracks(m)
    with m.at(9.8, 0, -11.6, yaw=-.5): Y.fuel(m)
    with m.at(13.0, 0, -17.6, yaw=-.35): Y.fuel_dump(m)
    with m.at(-15.4, 0, 1.9, yaw=1.15): Y.fuel_dump(m)
    Y.windsock_pole(m, -31.5, -20.5); m.new('草叢'); r = m.rnd
    for k in range(260):
        x, z = -46 + 62 * r.random(), -44 + 42 * r.random()
        if (-15.5 < x < 5.5 and z > -22.5) or (-36 < x < -15 and -19 < z < -1 and r.random() < .8): continue
        if z > -21 and x > -38: continue
        m.tuft((x, -.02, z), .28 + .3 * r.random(), mix(rgb(0x77803f), rgb(0x9a8f55), r.random()))
    return m

def far():
    """帳篷、天線塔與丘陵：不投影子"""
    m = Scene('far', 6); L.land(m)
    for x, z, a in ((-41.5, -17.5, .9), (-51, -18.5, 1.0), (-44, -27.5, .8), (-54, -28.5, 1.1)): Y.tent(m, x, z, a)
    Y.mess(m, -52.5, -5.0, .25); Y.mast(m, -36.5, -29.5); return m

KEEP = (V((-3.3, .45, -3.0)), V((3.3, 6.4, 5.6)))      # 座機連同各種配備、砲塔左右轉的活動範圍
def check(scenes):
    """一、不同的東西有沒有互相穿過  二、有沒有懸空  三、座機的活動範圍是空的  四、鏡頭到座機之間沒有東西擋著"""
    bad = []; parts = [(s, p) for s in scenes for p in s.parts]; groups = {}
    for s, p in parts: groups.setdefault((s.name, p[6], s.things[p[6] - 1]), []).append(p)
    tree = {}; bb = {}
    for g, ps in groups.items():
        vs, fs = [], []
        for p in ps: n0 = len(vs); vs += p[0]; fs += [[n0 + i for i in f] for f in p[1]]
        tree[g] = BVHTree.FromPolygons(vs, fs); a = np.array(vs); bb[g] = (a.min(0), a.max(0))
    free = {'丘陵', '遠樹', '草叢'}; ids = [g for g in groups if g[2] not in free]; joined = {frozenset(x) for x in (('桁架肋', '砌塊矮牆'), ('桁架肋', '桁條與拉索'), ('桁架肋', '波浪板'), ('桁條與拉索', '波浪板'), ('桁條與拉索', '砌塊矮牆'), ('砌塊矮牆', '波浪板'), ('後簾', '桁架肋'), ('後簾', '桁條與拉索'), ('後簾', '波浪板'), ('前簾', '桁架肋'), ('前簾', '桁條與拉索'), ('工作燈', '桁架肋'), ('工作燈', '桁條與拉索'), ('單軌', '桁架肋'), ('單軌', '前簾'), ('單軌', '吊著的手臂'), ('門型吊車', '吊車小車'), ('工作台', '工具牆'), ('液壓車', '油管電纜'), ('發電機拖車', '油管電纜'), ('油管電纜', '捲管盤'), ('工作台', '油管電纜'), ('單軌', '桁條與拉索'), ('工具牆', '桁架肋'), ('前簾', '波浪板'), ('彈藥箱', '偽裝網'), ('風向袋桿', '偽裝網'))}
    for i, a in enumerate(ids):
        for b in ids[i + 1:]:
            if (bb[a][0] > bb[b][1]).any() or (bb[b][0] > bb[a][1]).any() or frozenset((a[2], b[2])) in joined: continue
            n = len(tree[a].overlap(tree[b]))
            if n: bad.append('穿過：%s 和 %s（%d 處）' % (a[2], b[2], n))
    # 懸空：同一個場景裡的零件，隔 4 公分以內算接著；一串接不到地面就是懸空
    lst = [p for s, p in parts if s.things[p[6] - 1] not in free]; A = [np.array([v[:] for v in p[0]]) for p in lst]; lo, hi = np.array([a.min(0) for a in A]), np.array([a.max(0) for a in A]); T = [BVHTree.FromPolygons(p[0], p[1]) for p in lst]
    def fat(p):                  # 每個零件鼓出 2 公分：兩根只有中段碰到的桿子也算得出接著
        vn = [V((0, 0, 0)) for _ in p[0]]
        for f in p[1]:
            n = (p[0][f[1]] - p[0][f[0]]).cross(p[0][f[2]] - p[0][f[0]])
            if n.length > 1e-10:
                for i in f: vn[i] += n.normalized()
        return BVHTree.FromPolygons([v + (n.normalized() * .02 if n.length > 1e-6 else n) for v, n in zip(p[0], vn)], p[1])
    F = [fat(p) for p in lst]; up = list(range(len(lst)))
    def root(i):
        while up[i] != i: up[i] = up[up[i]]; i = up[i]
        return i
    G = .04
    for i in range(len(lst)):
        for j in np.nonzero(((lo[i] - G <= hi[i + 1:]) & (lo[i + 1:] - G <= hi[i])).all(1))[0] + i + 1:
            if root(i) == root(j): continue
            a, b = (i, j) if len(lst[i][0]) <= len(lst[j][0]) else (j, i)
            if F[a].overlap(F[b]) or any(T[b].find_nearest(v, G)[0] is not None for v in lst[a][0]) or any(T[a].find_nearest(v, G)[0] is not None for v in lst[b][0]): up[root(i)] = root(j)
    low = {}
    for i in range(len(lst)): r = root(i); low[r] = min(low.get(r, 9e9), lo[i][1])
    names = {id(p): s.things[p[6] - 1] for s, p in parts}; seen = {}
    for i in range(len(lst)):
        if low[root(i)] > .06: seen.setdefault(root(i), []).append(i)
    for r, k in seen.items(): c = (lo[k].min(0) + hi[k].max(0)) / 2; bad.append('懸空：%s %d 個零件，最低 %.2f 公尺，在 (%.1f, %.1f, %.1f)' % (names[id(lst[k[0]])], len(k), low[r], *c))
    a, b = KEEP; box = BVHTree.FromPolygons([(x, y, z) for x in (a.x, b.x) for y in (a.y, b.y) for z in (a.z, b.z)], [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]])
    if os.environ.get('HQ_DBG'):
        for r, k in seen.items(): [print('   ', lo[i].round(2), hi[i].round(2)) for i in k[:int(os.environ['HQ_DBG'])]]
    for i, p in enumerate(lst):
        if (lo[i] < np.array(KEEP[1])).all() and (hi[i] > np.array(KEEP[0])).all() and (((A[i] > np.array(KEEP[0])) & (A[i] < np.array(KEEP[1]))).all(1).any() or T[i].overlap(box)): bad.append('擋到座機的活動範圍：%s，(%s)～(%s)' % (names[id(p)], lo[i].round(2), hi[i].round(2)))
    hitby = {}
    for s in range(13):
        for d, side in ((13.6, 3.2), (13.6, 0), (19., 0)):
            a = .62 + math.sin(s / 12 * math.pi - math.pi / 2) * .32; e = V((math.sin(a) * d, 4.4, math.cos(a) * d)) - V((math.cos(a), 0, -math.sin(a))) * side
            for x in (-2.2, 0, 2.2):
                for y in (.3, 1.5, 3, 4.5, 5.6):
                    for z in (-1.5, 1, 4):
                        t = V((x, y, z)); q = t - e; L_ = q.length; q.normalize()
                        for g in ids:
                            h = tree[g].ray_cast(e, q, L_)
                            if h[0] is not None: hitby[g[2]] = hitby.get(g[2], 0) + 1
    for g, n in hitby.items(): bad.append('擋住鏡頭看座機：%s（%d 條視線）' % (g, n))
    return bad

def main():
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []; opt = dict((a[2:].split('=', 1) + ['1'])[:2] for a in args if a.startswith('--')); only = opt.get('only', 'near,yard,far,bits').split(','); out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'data', 'hq'); os.makedirs(out, exist_ok=True)
    t = time.time(); scenes = [near(), yard(), far()]; base = 60      # 物件編號從 60 開始：前面的留給座機和人
    for s in scenes: print('%s：%d 樣東西、%d 個零件、%d 面' % (s.name, len(s.things), len(s.parts), s.faces()), flush=True)
    if 'top' in opt:
        for s in scenes:
            n = {}
            for p in s.parts: n[s.things[p[6] - 1]] = n.get(s.things[p[6] - 1], 0) + len(p[1])
            print(s.name, sorted(n.items(), key=lambda q: -q[1])[:14])
    if 'nocheck' not in opt:
        bad = check(scenes); print('\n'.join(['［場景檢查］' + b for b in bad] or ['［場景檢查］全部通過']), '%.0f 秒' % (time.time() - t), flush=True)
    for s in scenes:
        s.parts = [(*p[:6], p[6] + base) for p in s.parts]; base += len(s.things)
        if s.name in only: b = s.build(rays=12, floor=s.name != 'far'); open(os.path.join(out, s.name + '.bin'), 'wb').write(pack(b)); print(s.name, len(b[0]), '個頂點', '%.0f 秒' % (time.time() - t), flush=True)
    assert base < 250, '物件編號用完了'
    if 'bits' in only:
        for s in (H.hook(), Y.windsock(), Y.beacon(-36.5, -29.5)): open(os.path.join(out, s.name + '.bin'), 'wb').write(pack(s.build(rays=12)))
        json.dump({'plants': L.plants(), 'hook': [.25, 7.17, -1.9], 'sock': [-31.5, 6.75, -20.5], 'weld': [round(q, 3) for q in Matrix.Translation((WELD[0], 0, WELD[1])) @ Matrix.Rotation(.55, 4, 'Y') @ V((.18, .93, -.12))], 'weld_yaw': .55}, open(os.path.join(out, 'hq.json'), 'w')); L.mask(os.path.join(out, '../../assets/maps/hq_ground.png'))

main()
