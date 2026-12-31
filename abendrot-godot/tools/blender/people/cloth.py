# 衣服：從底稿附的貼身網格（helper-tights）裁一塊、撐鬆，再用 Blender 的布料模擬跟著身體從站姿動到擺好的姿勢，皺褶是真的擠出來的。
import bpy, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

def subdivide(V, F, attrs, times=1, relax=.0):
    """四邊形網格細分：attrs 是跟著頂點走的資料（權重、記號），一起內插"""
    for _ in range(times):
        mids = {}; newV = [V]; F2 = []; pairs = []; n = len(V); fc = n
        def mid(a, b):
            k = (a, b) if a < b else (b, a)
            if k not in mids: mids[k] = len(pairs); pairs.append(k)
            return mids[k]
        E = [[mid(f[i], f[(i + 1) % len(f)]) for i in range(len(f))] for f in F]
        P = np.array(pairs); m = len(P)
        cen = np.array([V[f].mean(0) for f in F]); out = np.concatenate([V, (V[P[:, 0]] + V[P[:, 1]]) / 2, cen])
        attrs = [np.concatenate([a, (a[P[:, 0]] + a[P[:, 1]]) / 2, np.array([a[f].mean(0) for f in F])]) for a in attrs]
        for j, (f, e) in enumerate(zip(F, E)):
            c = n + m + j; k = len(f)
            for i in range(k): F2.append([f[i], n + e[i], c, n + e[i - 1]])
        V, F = out, F2
        if relax: V = smooth(V, F, 2, relax)
    return V, F, attrs

def neighbours(n, F):
    a = []; b = []
    for f in F:
        for i in range(len(f)): a += [f[i], f[(i + 1) % len(f)]]; b += [f[(i + 1) % len(f)], f[i]]
    return np.array(a), np.array(b)

def border(F):
    """只屬於一個面的邊：開口的邊緣。回傳一圈一圈的頂點"""
    cnt = {}
    for f in F:
        for i in range(len(f)): k = (f[i], f[(i + 1) % len(f)]); cnt[k] = 1
    nxt = {a: b for (a, b) in cnt if (b, a) not in cnt}; loops = []
    while nxt:
        s, c = nxt.popitem(); L = [s]
        while c != s and c in nxt: L.append(c); c = nxt.pop(c)
        loops.append(L)
    return loops

def smooth(V, F, times, k=.5, hold=None):
    a, b = neighbours(len(V), F); deg = np.bincount(a, minlength=len(V))[:, None]; edge = np.zeros(len(V), bool)
    for L in border(F): edge[L] = True
    w = np.where(edge[:, None], 0., k) if hold is None else (k * (1 - hold))[:, None] * ~edge[:, None]
    for _ in range(times):
        s = np.zeros_like(V); np.add.at(s, a, V[b]); V = V + w * (s / np.maximum(deg, 1) - V)
    return V

def normals(V, F):
    N = np.zeros_like(V); Q = np.array([f if len(f) == 4 else list(f) + [f[-1]] for f in F])
    n = np.cross(V[Q[:, 2]] - V[Q[:, 0]], V[Q[:, 3]] - V[Q[:, 1]])
    for i in range(4): np.add.at(N, Q[:, i], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)

def make(name, V, F, smooth_shade=True):
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(V).tolist(), [], [list(f) for f in F]); me.update()
    if smooth_shade: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o

def coords(o, evaluated=False):
    if evaluated: o = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    a = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', a); return a.reshape(-1, 3).astype(float)

def cut(body, keep, times=2, relax=.35):
    """從貼身網格裁出 keep(面中心) 為真的那一塊，細分。回傳（底稿姿勢的頂點, 面, 權重）"""
    F = [f for f, g in zip(body.faces, body.fgroup) if g == 'helper-tights' and keep(body.V[f].mean(0))]
    used = sorted({i for f in F for i in f}); at = {i: k for k, i in enumerate(used)}
    V, F, (W,) = subdivide(body.V[used], [[at[i] for i in f] for f in F], [body.W[used]], times, relax); return V, F, W

def simulate(body, V, F, W, pin, loose, frames=(26, 26), bend=.6, stiff=12, mass=.35, collide=None, gravity=-9.8, press=0., keys=14, thick=.004):
    """跟著身體從站姿動到定位。pin：每個頂點跟著身體走的程度（0～1）；loose：布比身體大幾成（每個頂點）。
    frames＝（移動幾格, 停下來再垂幾格）"""
    sc = bpy.context.scene; sc.gravity = (0, gravity, 0); move, rest = frames; sc.frame_start = 1; sc.frame_end = move + rest
    def animated(name, at, FF):
        o = make(name, at(0.), FF); o.shape_key_add(name='Basis')
        for k in range(1, keys + 1):
            sk = o.shape_key_add(name='k%d' % k, from_mix=False); sk.data.foreach_set('co', at(k / keys).astype(np.float32).ravel()); f = lambda q: 1 + q / keys * move
            for q, v in ((k - 1, 0.), (k, 1.), (k + 1, 0.)):
                if q <= keys: sk.value = v; sk.keyframe_insert('value', frame=f(q))
        for lay in o.data.shape_keys.animation_data.action.layers:
            for st in lay.strips:
                for cb in st.channelbags:
                    for fc in cb.fcurves:
                        for kp in fc.keyframe_points: kp.interpolation = 'LINEAR'
        return o
    BF = [f for f, g in zip(body.faces, body.fgroup) if (g == 'body' if collide is None else collide(g, body.V[f].mean(0)))]
    used = sorted({i for f in BF for i in f}); at_ = {i: k for k, i in enumerate(used)}
    col = animated('collider', lambda t: body.posed(t, body.V[used], body.W[used]), [[at_[i] for i in f] for f in BF])
    c = col.modifiers.new('c', 'COLLISION'); col.collision.thickness_outer = thick; col.collision.cloth_friction = 12
    o = animated('cloth', lambda t: body.posed(t, V, W), F)
    g = o.vertex_groups.new(name='pin'); gs = o.vertex_groups.new(name='loose'); top = float(np.max(loose))
    for i, p in enumerate(pin):
        if p > .001: g.add([i], float(p), 'REPLACE')
    for i, p in enumerate(loose): gs.add([i], float(p / top) if top > 0 else 0., 'REPLACE')
    m = o.modifiers.new('cloth', 'CLOTH'); s = m.settings; s.quality = 7; s.mass = mass; s.air_damping = 2
    s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .5; s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 8; s.shear_damping = 5; s.bending_damping = .6
    s.vertex_group_mass = 'pin'; s.pin_stiffness = 1.
    s.vertex_group_shrink = 'loose'; s.shrink_min = 0.; s.shrink_max = -top
    if press: s.use_pressure = True; s.uniform_pressure_force = press
    q = m.collision_settings; q.use_collision = True; q.distance_min = thick; q.collision_quality = 4; q.use_self_collision = False
    m.point_cache.frame_start = 1; m.point_cache.frame_end = move + rest
    for f in range(1, move + rest + 1): sc.frame_set(f)
    out = coords(o, True)
    for x in (o, col): bpy.data.objects.remove(x)
    return out
