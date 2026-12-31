# 洩了氣癱在沙灘上的防空氣球。1944-06-19～22 的大風暴、砲擊與夜間高射砲打掉不少顆；拉開撕裂片也會這樣洩光。由 balloon.py 一起匯出。
# 做法：把布囊的外形交給 Blender 的布料模擬，放掉大部分氣體、讓它自己垮到地上，所以皺褶是布自己摺出來的；顏色與接縫仍然查 balloon_kit.py。
# 原點在中央的地面上，頭朝 +z；肚子（伸縮縫）倒向左舷。模擬是固定的，每次跑結果一樣。
from balloon_kit import *

ROLL = 118                                       # 倒下時往側面滾了幾度；裡面還剩幾成氣體
NC, ROWS = 60, [.004, .016, .034, .055] + [.08 + .0245 * i for i in range(35)] + [.93, .955]

def collapse(air=.05, push=.2, wide=1.25, flat=.55, bend=.075, frames=130):
    """布料模擬，回傳每一列、每一欄頂點的位置（遊戲座標）。air＝剩幾成氣體，push＝氣體撐開布的力道，wide、flat＝開始時壓得多寬多扁，bend＝布多硬"""
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    def lay(t, a):                                          # 開始時已經壓成一片寬扁的橢圓（周長不變），不然布會往中間縮成一條
        q = math.radians(a + ROLL); return (wide * radius(t) * math.sin(q) + .25 * math.sin(t * 7), t * L * .97 - 5.1, flat * radius(t) * (1.5 - .9 * t) * -math.cos(q) + 1.75 + .06 * noise3(t * 9, math.sin(q) * 2, 5))
    vs = [lay(t, 360 * i / NC) for t in ROWS for i in range(NC)]; n = len(vs); vs += [lay(.0001, 0), lay(.962, 0)]; vs[-1] = (vs[-1][0] * .1, *vs[-1][1:]); k = len(ROWS)
    fs = [(j * NC + i, (j + 1) * NC + i, (j + 1) * NC + (i + 1) % NC, j * NC + (i + 1) % NC) for j in range(k - 1) for i in range(NC)] + [(n, i, (i + 1) % NC) for i in range(NC)] + [(n + 1, (k - 1) * NC + (i + 1) % NC, (k - 1) * NC + i) for i in range(NC)]
    me = bpy.data.meshes.new('bag'); me.from_pydata(vs, [], fs); ob = bpy.data.objects.new('bag', me); bpy.context.collection.objects.link(ob)
    b = bmesh.new(); b.from_mesh(me); vol = abs(b.calc_volume()); b.free()
    g = bpy.data.meshes.new('sand'); m, w = 24, 9.; g.from_pydata([(x * w * 2 / m - w, y * w * 2 / m - w, .10 * noise3(x * .5, y * .5, 2) - .05) for y in range(m + 1) for x in range(m + 1)], [], [(j * (m + 1) + i, j * (m + 1) + i + 1, (j + 1) * (m + 1) + i + 1, (j + 1) * (m + 1) + i) for j in range(m) for i in range(m)])
    go = bpy.data.objects.new('sand', g); bpy.context.collection.objects.link(go); go.modifiers.new('hit', 'COLLISION'); go.collision.cloth_friction = 40; go.collision.thickness_outer = .02
    cl = ob.modifiers.new('cloth', 'CLOTH'); s = cl.settings; s.quality = 7; s.mass = .5; s.tension_stiffness = 25; s.compression_stiffness = 12; s.shear_stiffness = 6; s.bending_stiffness = bend; s.air_damping = 2
    s.use_pressure = True; s.uniform_pressure_force = 0; s.use_pressure_volume = True; s.target_volume = vol * air; s.pressure_factor = push
    c = cl.collision_settings; c.use_self_collision = True; c.self_distance_min = .035; c.distance_min = .02; c.collision_quality = 4
    sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = cl.point_cache.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); q = [v.co.copy() for v in e.to_mesh().vertices]; e.to_mesh_clear()
    mx, my = [(min(p[i] for p in q) + max(p[i] for p in q)) / 2 for i in (0, 1)]; q = [V((p.x - mx, p.z, my - p.y)) for p in q]
    return [q[j * NC:(j + 1) * NC] for j in range(k)], q[n], q[n + 1]

def wreck():
    m = Kit('balloon_wreck'); m.zone = 'wreck'; rnd = random.Random(77); P, nose, end = collapse()
    def at(t, a, out=0.):
        """模擬完的布面上 (t, a) 這一點"""
        j = next((i for i in range(len(ROWS) - 1) if t <= ROWS[i + 1]), len(ROWS) - 2); u = max(0., min(1., (t - ROWS[j]) / (ROWS[j + 1] - ROWS[j]))); f = (a % 360) / 360 * NC; i = int(f) % NC; f -= int(f); g = (i + 1) % NC
        p = (P[j][i] * (1 - f) + P[j][g] * f) * (1 - u) + (P[j + 1][i] * (1 - f) + P[j + 1][g] * f) * u; return p + (P[j + 1][i] - P[j][i]).cross(P[j][g] - P[j][i]).normalized() * out if out else p
    def fold(t, a):
        """這一點比四周高還是低：摺痕的谷底積灰、稜線磨白"""
        o = at(t, a); s_ = .32; q = [at(max(.004, t - s_ / L), a), at(min(.955, t + s_ / L), a), at(t, a - math.degrees(s_ / radius(t))), at(t, a + math.degrees(s_ / radius(t)))]; nor = (q[1] - q[0]).cross(q[3] - q[2]).normalized(); return max(-1., min(1., (o - sum(q, V((0, 0, 0))) / 4).dot(nor) * 9))
    m.tag = 'skin'; rows = ROWS[:4] + ROWS[4:-2:2][:-1] + ROWS[-3:]; k = len(rows); vs = []; cs = []; fs = []; tri = lambda a, b, c, d: [[a, b, c], [a, c, d]] if (vs[a] - vs[c]).length < (vs[b] - vs[d]).length else [[a, b, d], [b, c, d]]
    def strips(t):
        h = tape_w(t) * 1.2; e = [gap(t)] + list(SEAMS); half = []
        for i in range(6): a, b = e[i] + h, e[i + 1] - h; half += [('tape', [e[i] - h, a]), ('cloth', [a + (b - a) * q / 3 for q in range(4)])]
        return half + [('tape', [180 - h, 180 + h])] + [(q, [360 - a for a in w[::-1]]) for q, w in half[::-1]] + [('gore', [360 - e[0] + h, 360 - e[0] / 3, 360 + e[0] / 3, 360 + e[0] - h])]
    rim = [[], []]; worn = set()
    for q in range(len(strips(.5))):
        n0 = len(vs); w = 0
        for j, t in enumerate(rows):
            kind, line = strips(t)[q]; w = len(line)
            for i, a in enumerate(line):
                p = at(t, a); h = fold(t, a); c = mul(paint(t, a), 1 + (.14 if h > 0 else .42) * h); c = mix(c, GRIME, max(0., -h) * .4)
                if kind == 'tape': c = mix(c, TAPE, .75)
                if kind == 'gore' and .1 < t < .8: c = mul(mix(SILVER, GRIME, .5), .6 if (i + j) % 2 else .84)
                vs.append(G(*p)); cs.append(mix(c, rgb(0x75694c), max(0., min(.55, .48 - p.y * 1.7 + .7 * noise3(p.x * .7, 0, p.z * .7)))))          # 沾到的濕沙
        n1 = len(fs); fs += [f for j in range(k - 1) for i in range(w - 1) for f in tri(n0 + j * w + i, n0 + j * w + i + 1, n0 + (j + 1) * w + i + 1, n0 + (j + 1) * w + i)]
        if q in (3, 7, 11, 16, 21): worn |= set(range(n1, len(fs)))                              # 幾瓣磨舊的，和完整版同一種漆面
        rim[0] += [(n0 + i, n0 + i + 1) for i in range(w - 1)]; rim[1] += [(n0 + (k - 1) * w + i, n0 + (k - 1) * w + i + 1) for i in range(w - 1)]
    n = len(vs); vs += [G(*nose), G(*end)]; cs += [TAPE, GRIME]; fs += [[n, b_, a_] for a_, b_ in rim[0]] + [[n + 1, a_, b_] for a_, b_ in rim[1]]
    m.add(vs, fs, cs, PLAIN); f = m.parts[-1][1]; SCUFF[id(vs)] = (vs, worn); BACK[id(vs)] = (vs, {i for i, q in enumerate(f) if (vs[q[1]] - vs[q[0]]).cross(vs[q[2]] - vs[q[0]]).z < 0 and max(vs[x].z for x in q) < .16})         # 貼在沙上的底面不畫
    def curve(pts, n=3):
        p = [V(q) for q in pts]; p = [p[0]] + p + [p[-1]]; return [tuple(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * u + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * u * u + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * u ** 3)) for i in range(1, len(p) - 2) for u in [j / n for j in range(n)]] + [tuple(p[-1])]
    m.tag = 'gore'; b = Batch(); 
    def on(t, a, dz, dx, out):                               # 貼在布面上的東西用大範圍的平均方向往外推，才不會被小皺褶扭歪
        d = math.degrees(.4 / radius(t)); n = (at(min(.95, t + .035), a) - at(max(.01, t - .035), a)).cross(at(t, a + d) - at(t, a - d)).normalized(); return tuple(at(t + dz / L, a + math.degrees(dx / radius(t))) + n * out)
          # 砲彈破片撕開的長口：露出裡面深色的橡膠布，兩邊翻起來
    cut = [.31 + .034 * i for i in range(8)]; w = [.03, .13, .30, .22, .36, .29, .12, .03]; mid = 98
    b.put([on(t, mid, 0, sd * w[i], .085) for i, t in enumerate(cut) for sd in SIDES] + [on(t, mid, 0, 0, -.12) for t in cut], [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(7)] + [f for i in range(7) for f in ([2 * i, 2 * i + 2, 17 + i, 16 + i], [2 * i + 1, 2 * i + 3, 17 + i, 16 + i])] + [[0, 1, 16], [14, 15, 23]], [mul(LINER, .42 + .2 * (i % 3 == 0)) for i in range(24)], 16); b.done(m, smooth=False)
    m.tag = 'patch'; b = Batch()
    for sd in SIDES:
        curl = [.10 + .05 * math.sin(i * 2.3 + sd) + .03 * (i % 2) for i in range(8)]; vs = [on(t, mid, 0, sd * (w[i] + o), h) for i, t in enumerate(cut) for o, h in ((-.05, .075), (.02 + curl[i], .06 + curl[i]), (.09, -.06))]
        b.put(vs, [[3 * i + j, 3 * i + (j + 1) % 3, 3 * i + 3 + (j + 1) % 3, 3 * i + 3 + j] for i in range(7) for j in range(3)] + [[0, 1, 2], [21, 22, 23]], [c for i in range(8) for c in (mul(LINER, 1.05), mul(LINER, 2.0), mul(SILVER, .85))])
    for t, a in ((.165, 98), (.60, 95), (.74, 95), (.20, 60), (.165, 152), (.52, 150)):                                          # 繩耳的圓補片
        for o, c, h in ((.23, TAPE, .05), (.18, mix(SILVER, STRAP, .4), .064)): b.fan(on(t, a, 0, 0, h + .006), [on(t, a, z, x, h) for z, x in disc(o, 8)], on(t, a, 0, 0, -.12), c)
    b.done(m); m.tag = 'lace'; b = Batch()
    for i, t in enumerate(TOGGLES[2:-6:2]):                    # 伸縮縫上鬆掉的彈性繩
        e = gap(t); u = TOGGLES[2 + 2 * i + 1]; b.cord([tuple(at(t, -e, .04)), tuple(at((t + u) / 2, 0, .07 + rnd.uniform(0, .06))), tuple(at(u, e, .04))], .018, mul(CORD, rnd.uniform(.8, 1.05)))
    b.done(m); ground = lambda x, z: .028 + .012 * math.sin(x * 3 + z * 2)
    m.tag = 'rope'; b = Batch(); knot = V((4.3, .07, .9))      # 吊繩散在沙上，還連著收攏的鋼環和一截斷掉的鋼纜
    for sd in SIDES:
        for i, (_, t) in enumerate(LOAD):
            p = at(t, sd * load_a(t), .03); u = p.lerp(knot, .35) + V((rnd.uniform(-.1, .3), 0, rnd.uniform(-.35, .35))); v = p.lerp(knot, .7) + V((0, 0, rnd.uniform(-.4, .4))); u.y, v.y = max(.06, p.y * .25), ground(v.x, v.z) + .012 * i; b.cord(curve([p, u, v, knot], 2), .023, mul(CORD, rnd.uniform(.8, 1.04)))
        t, a = HAND[1][1:]; p = at(t + .04, sd * a if sd > 0 else 212, .04); s = 1 if p.x > 0 else -1; b.cord(curve([p] + [V((p.x + s * (.5 + .55 * i), max(p.y * .5, .1) if i == 0 else ground(p.x + i, p.z), p.z + .5 * math.sin(i * 1.7 + sd))) for i in range(5)], 2), .023, CORD)
    b.done(m); tyre(m, tuple(knot), .095, .024, 'x', rgb(0x777a78), STL, 8, 4); b = Batch(); m.tag = 'wire'; b.cord(curve([knot, (4.6, .05, 1.1), (5.1, .03, .9), (5.5, .03, 1.5), (5.3, .03, 2.2), (5.8, .10, 2.6)]), .018, WIRE); b.done(m, STL)
    m.tag = 'tail'; b = Batch(); d = (end - at(.9, 0).lerp(at(.9, 180), .5)); d.y = 0; d.normalize(); e = V((end.x, .16, end.z)); b.cord([tuple(e - d * .25), tuple(e + d * .05), tuple(e + d * .3), tuple(e + d * .62 + V((.08, -.05, 0)))], [.30, .27, .15, .16], [mul(q, 1 - .25 * (j % 2)) for q in (TAPE, TAPE, SILVER, mul(SILVER, 1.05)) for j in range(8)], 8); b.done(m)
    for name, turn, way, far_ in (('finB', 0, V((.99, 0, -.02)), 2.3), ('finL', 125, V((-.95, 0, -.3)), 2.4), ('finR', 220, V((.62, 0, -.78)), 2.3)):       # 癱軟的尾翼：順著布囊垂到沙上
        m.tag = name; b = Batch(); ch = [0, .17, .33, .5, .67, .83, 1.]; vv = [0, .12, .28, .46, .66, .86, 1.]; nu, nv = len(ch), len(vv); top = []; cs = []; r0, r1 = at(.826, turn, .02), at(.95, turn, .02); root = [r0.lerp(r1, c) for c in ch]; tip = root[3] + way * far_; tip.y = .05
        for j, v in enumerate(vv):
            for i, c in enumerate(ch):
                p = root[i].lerp(tip + (root[i] - root[3]) * .06, v); q = (c - .5) * math.sin(v * math.pi) * -.24; p += (root[6] - root[0]).normalized() * q; fold = .075 * math.sin(c * 13 + v * 3 + turn) * (1 - v * .6) * (1 if 0 < c < 1 else .3); p.y = max(.045 + abs(fold) + .02 * (j % 2), root[i].y * (1 - v) ** 1.4 + fold); top.append(p)
                cs.append(mix(mix(mul(SILVER, .93 + 1.6 * fold), TAPE, .75 if i in (0, nu - 1) or j == 0 else 0.), rgb(0x81765a), max(0., .35 * v - fold * 2)))
        n = len(top); low = [p - V((0, .06, 0)) for p in top]; idx = [i for i in range(nu)] + [j * nu + nu - 1 for j in range(1, nv)] + [(nv - 1) * nu + i for i in range(nu - 2, -1, -1)] + [j * nu for j in range(nv - 2, 0, -1)]; k = len(idx); face_ = [t for j in range(nv - 1) for i in range(nu - 1) for t in ([j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1], [j * nu + i, (j + 1) * nu + i + 1, (j + 1) * nu + i])]
        b.put([tuple(p) for p in top + low], face_ + [[idx[i], idx[(i + 1) % k], n + idx[(i + 1) % k], n + idx[i]] for i in range(k)] + [[n + q for q in f[::-1]] for f in face_], cs + [mul(c, .7) for c in cs], len(face_)); b.done(m)
    return m
