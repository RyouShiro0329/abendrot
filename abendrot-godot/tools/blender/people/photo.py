# 拍照與打包：每個人從八個方位、幾排仰角各拍一張「材料照片」（固有色、環境遮蔽、法線、深度、零件編號），再縮成各級像素圖集。
# 縮小不是平均：一格裡先投票選出是哪個零件，再取那個零件裡占多數的那一種明暗，邊界才會是硬的。
import bpy, math, os, zlib, struct
import numpy as np
from mathutils import Vector, Matrix

FINE = 768                                    # 原始照片每公尺幾點；每一級的密度都要能整除它
LEVELS = [128, 64, 48, 32, 24, 16, 12, 8]     # 圖集各級：每公尺幾格
PALETTE = 255
EYE = 8                                       # 眼球拍照時自己一個編號，縮圖投票才贏得過眼皮；存檔時併回臉（1）

class Stage:
    """蒐集一個人的所有零件。part：1 皮膚（臉、脖子）、2 帽子、3 衣服、4 手、5 皮帶與背帶、6 手上和身上的東西、7 護目鏡、面罩、救生衣這類第二層"""
    def __init__(self): self.items = []
    def add(self, mesh, part, col, mottle=.10, scale=22., flat=False, seed=0.):
        from gear import fbm
        V, F = mesh; V = np.asarray(V, float); c = np.asarray(col, float); c = np.tile(c, (len(V), 1)) if c.ndim == 1 else c.copy()
        if mottle: c = c * (1 + mottle * 2 * (fbm(V + seed, scale) - .5))[:, None]
        self.items.append((V, F, part, np.clip(c, 0, 1), flat)); return mesh
    def build(self):
        for k, (V, F, part, c, flat) in enumerate(self.items):
            me = bpy.data.meshes.new('p%d' % k); me.from_pydata(V.tolist(), [], [list(f) for f in F]); me.update(); me.polygons.foreach_set('use_smooth', [not flat] * len(me.polygons))
            a = me.color_attributes.new('col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.concatenate([c, np.ones((len(c), 1))], 1).astype(np.float32).ravel()); me.materials.append(material(part))
            o = bpy.data.objects.new('p%d' % k, me); bpy.context.scene.collection.objects.link(o)

def material(part):
    name = 'part%d' % part; m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.pass_index = part; t = m.node_tree; N = t.nodes; L = t.links; b = N['Principled BSDF']; b.inputs['Roughness'].default_value = .85; b.inputs['Specular IOR Level'].default_value = .15
    a = N.new('ShaderNodeAttribute'); a.attribute_name = 'col'; g = N.new('ShaderNodeGamma'); g.inputs[1].default_value = 2.2; L.new(a.outputs['Color'], g.inputs[0]); L.new(g.outputs[0], b.inputs['Base Color'])
    def aov(name, out): o = N.new('ShaderNodeOutputAOV'); o.aov_name = name; L.new(out, o.inputs['Color' if name == 'col' else 'Value'])
    aov('col', a.outputs['Color']); p = N.new('ShaderNodeNewGeometry'); aov('edge', p.outputs['Pointiness'])
    for name, d in (('ao1', .16), ('ao2', .022)): x = N.new('ShaderNodeAmbientOcclusion'); x.samples = 24; x.inputs['Distance'].default_value = d; aov(name, x.outputs['AO'])
    return m

def camera(az, el, centre, size):
    """正投影鏡頭：方位 0＝正前方、90＝人的左手邊"""
    sc = bpy.context.scene; cam = bpy.data.cameras.get('photo') or bpy.data.cameras.new('photo'); o = bpy.data.objects.get('photo') or bpy.data.objects.new('photo', cam)
    if o.name not in sc.collection.objects: sc.collection.objects.link(o)
    cam.type = 'ORTHO'; cam.ortho_scale = max(size); cam.clip_end = 20; sc.camera = o; a, e = math.radians(az), math.radians(el)
    z = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))); x = Vector((math.cos(a), 0, -math.sin(a))); y = z.cross(x)
    o.matrix_world = Matrix.Translation(Vector(centre) + z * 5) @ Matrix((x, y, z)).transposed().to_4x4(); return np.array(x), np.array(y), np.array(z)

def shoot(az, el, centre, size, tmp):
    """拍一張。size＝（寬, 高）公尺；回傳各項材料的陣列（列由上到下），法線在鏡頭座標、深度＝比畫面中心平面靠近鏡頭多少公尺"""
    import OpenImageIO as oiio
    sc = bpy.context.scene; r = sc.render; vl = sc.view_layers[0]; r.engine = 'CYCLES'; sc.cycles.samples = 1; sc.cycles.use_adaptive_sampling = False; sc.cycles.use_denoising = False; sc.cycles.pixel_filter_type = 'BOX'; sc.cycles.filter_width = .01
    sc.cycles.max_bounces = 0; r.film_transparent = True; r.resolution_x, r.resolution_y = (round(s * FINE) for s in size); r.resolution_percentage = 100; r.threads_mode = 'FIXED'; r.threads = 4
    vl.use_pass_normal = vl.use_pass_z = vl.use_pass_material_index = True
    for n, k in (('col', 'COLOR'), ('ao1', 'VALUE'), ('ao2', 'VALUE'), ('edge', 'VALUE')):
        if n not in vl.aovs: a = vl.aovs.add(); a.name = n; a.type = k
    f = r.image_settings
    if hasattr(f, 'media_type'): f.media_type = 'MULTI_LAYER_IMAGE'
    f.file_format = 'OPEN_EXR_MULTILAYER'; f.color_depth = '32'; X, Y, Z = camera(az, el, centre, size); r.filepath = tmp; bpy.ops.render.render(write_still=True)
    im = oiio.ImageInput.open(tmp); ch = {}
    while True:
        s = im.spec(); px = im.read_image('float').reshape(s.height, s.width, -1)
        for i, n in enumerate(s.channelnames): ch['.'.join(((s.getattribute('oiio:subimagename') or '') + '.' + n if '.' not in n else n).split('.')[-2:])] = px[..., i]
        if not im.seek_subimage(im.current_subimage() + 1, 0): break
    im.close(); g = lambda n: next(v for k, v in ch.items() if k.lower() == n.lower())
    n = np.stack([g('Normal.X'), g('Normal.Y'), g('Normal.Z')], -1); idx = next(v for k, v in ch.items() if k.lower().startswith('material index') or k.lower().startswith('indexma')); z = next(v for k, v in ch.items() if k.lower() in ('depth.z', 'z.z', 'depth.v', 'z.v'))
    part = np.round(idx).astype(int); return dict(part=part, col=np.stack([g('col.' + c) for c in 'RGB'], -1), ao1=_one(ch, 'ao1'), ao2=_one(ch, 'ao2'), edge=_one(ch, 'edge'), nrm=np.stack([n @ X, n @ Y, n @ Z], -1), dep=np.where(part > 0, 5 - z, 0))

FAR = {1: 1.5, 4: 1.25, 7: .8}                # 遠的幾級：臉和手多佔一點，護目鏡這類少一點，小小一個人才看得出是人

def _one(ch, n): return next(v for k, v in ch.items() if k.lower().startswith(n + '.'))

def develop(s, dark=.42):
    """固有色乘上環境遮蔽，凹處壓暗、磨到的邊提亮一點。遠的幾級 dark 給高一點，不然縮小以後黑成一團"""
    a = np.clip(s['ao1'], 0, 1); b = np.clip(s['ao2'], 0, 1); k = (dark + (1 - dark) * a ** .9) * (.62 + .38 * b); e = np.clip((s['edge'] - .5) * 5, -1, 1); return np.clip(s['col'] * (k * (1 + .16 * np.maximum(e, 0) + .22 * np.minimum(e, 0)))[..., None], 0, 1)

def trim(s, cy, el, y):
    """高度 y 以下不要：衣服底稿的下緣不平，在這裡切齊"""
    H = s['part'].shape[0]; v = ((H - 1) / 2 - np.arange(H)) / FINE; at = cy + v[:, None] * math.cos(math.radians(el)) + s['dep'] * math.sin(math.radians(el)); s['part'][at < y] = 0

def shrink(s, rgb, ppm, weight, cover=.5):
    """縮成每公尺 ppm 格。weight[零件]＝投票的分量（臉和手小，但要看得到）"""
    k = FINE // ppm; H, W = s['part'].shape; h, w = H // k, W // k; cut = lambda a: a[:h * k, :w * k].reshape((h, k, w, k) + a.shape[2:]).swapaxes(1, 2).reshape((h * w, k * k) + a.shape[2:])
    P = cut(s['part']); C = cut(rgb); N = cut(s['nrm']); D = cut(s['dep']); L = C @ np.array([.3, .5, .2]); part = np.zeros(h * w, int); col = np.zeros((h * w, 3)); nrm = np.zeros((h * w, 3)); dep = np.zeros(h * w)
    votes = np.stack([(P == i).mean(1) * weight.get(i, 1.) for i in range(1, EYE + 1)], 1); filled = (P > 0).mean(1) >= cover; part[filled] = votes[filled].argmax(1) + 1
    for i in np.nonzero(filled)[0]:
        m = P[i] == part[i]; l = L[i][m]; c = C[i][m]; mid = l.mean(); hi = l > mid
        if l.std() > .035: pick = hi if hi.mean() > .5 else ~hi; col[i] = c[pick].mean(0)          # 明暗差很多：取占多數的那一邊，不要攪在一起
        else: col[i] = c.mean(0)
        nrm[i] = N[i][m].mean(0); dep[i] = np.median(D[i][m])
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-6); part[part == EYE] = 1; return part.reshape(h, w), col.reshape(h, w, 3), nrm.reshape(h, w, 3), dep.reshape(h, w)

def tidy(part, col, nrm, dep):
    """拿掉孤單的一格（遠處會閃）、補掉一格的破洞"""
    h, w = part.shape; pad = np.pad(part, 1); near = np.stack([pad[1 + a:h + 1 + a, 1 + b:w + 1 + b] for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1))]); full = (near > 0).sum(0)
    part = np.where((part > 0) & (full == 0), 0, part)
    for y, x in np.argwhere((part == 0) & (full == 4)):
        part[y, x] = part[y, x - 1]; col[y, x] = col[y, x - 1]; nrm[y, x] = nrm[y, x - 1]; dep[y, x] = dep[y, x - 1]
    return part, col, nrm, dep

def palette(cols, n=PALETTE):
    """中位切割法挑代表色"""
    boxes = [cols]
    while len(boxes) < n:
        k = max(range(len(boxes)), key=lambda i: (boxes[i].max(0) - boxes[i].min(0)).max() * len(boxes[i]) ** .35 if len(boxes[i]) > 1 else -1); b = boxes.pop(k)
        if len(b) < 2: boxes.append(b); break
        ax = (b.max(0) - b.min(0)).argmax(); b = b[b[:, ax].argsort(kind='stable')]; m = len(b) // 2; boxes += [b[:m], b[m:]]
    p = np.array([b.mean(0) for b in boxes]); return p[np.argsort(p.argmax(1) * 1000 + (p[:, 0] - p[:, 2]) * 255 // 24 * 300 + p @ [.3, .5, .2] * 255, kind='stable')]      # 相近的顏色排在一起，檔案小一成

def png(path, a):
    h, w, c = a.shape; raw = b''
    rows = a.astype(np.uint8); prev = np.zeros((w, c), np.uint8); out = []
    for y in range(h):
        cur = rows[y]; left = np.concatenate([np.zeros((1, c), np.uint8), cur[:-1]]); cand = [(0, cur), (1, cur - left), (2, cur - prev)]; t, d = min(cand, key=lambda q: np.abs(q[1].astype(np.int8).astype(int)).sum()); out.append(bytes([t]) + d.tobytes()); prev = cur
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d)); z = zlib.compress(b''.join(out), 9)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0)) + ch(b'IDAT', z) + ch(b'IEND', b''))

def pack(frames, rows, size, path, weight, span=.55, levels=LEVELS):
    """frames[仰角排][方位]＝shoot 的結果。圖集一格：紅＝色票編號、綠＝法線（橫 16 × 直 16）、藍＝深度（±span 公尺）、透明＝零件編號 ×32（0＝空的）。
    色票排在圖集最下面一列。回傳給遊戲用的資料"""
    cells = []; info = []; y0 = 0; ncol = len(frames[0]); widths = []
    for ppm in levels:
        k = FINE // ppm; w, h = (round(s * FINE) // k for s in size); lv = []
        far = ppm < 40; vote = {k: v * (FAR.get(k, 1.) if far else 1.) for k, v in weight.items()}
        for r in frames: lv.append([tidy(*shrink(s, s['far' if far else 'rgb'], ppm, vote)) for s in r])
        cells.append(lv); info.append([0, y0, w, h, ppm]); widths.append(w * ncol); y0 += h * len(rows)
    W = (max(widths) + 3) // 4 * 4; W = max(W, PALETTE + 1); x = y = 0; info = []; shelf = 0; H = 0; place = []
    for lv, ppm in zip(cells, levels):                       # 最大的一級占滿寬度，小的往右邊排
        h, w = lv[0][0][0].shape; bw, bh = w * ncol, h * len(rows)
        if x + bw > W: x = 0; y += shelf; shelf = 0
        info.append([x, y, w, h, ppm]); x += bw; shelf = max(shelf, bh); H = y + shelf
    A = np.zeros((H + 1, W, 4), np.uint8); everything = np.concatenate([c[1][c[0] > 0] for lv in cells for r in lv for c in r]); pal = palette(everything)
    for lv, (x, y, w, h, ppm) in zip(cells, info):
        for i, r in enumerate(lv):
            for j, (part, col, nrm, dep) in enumerate(r):
                m = part > 0; idx = np.zeros(part.shape, int)
                if m.any(): idx[m] = ((col[m][:, None] - pal[None]) ** 2 @ np.array([.35, .5, .25])).argmin(1)
                q = lambda v: np.clip(np.round((v * .5 + .5) * 15), 0, 15).astype(int); B = np.zeros(part.shape + (4,), np.uint8); B[..., 0] = idx; B[..., 1] = q(nrm[..., 0]) * 16 + q(nrm[..., 1]); B[..., 2] = np.clip(np.round((dep / span * .5 + .5) * 63), 0, 63) * 4; B[..., 3] = part * 32; B[~m] = 0
                A[y + i * h:y + (i + 1) * h, x + j * w:x + (j + 1) * w] = B
    A[H, :len(pal), :3] = np.round(pal * 255); A[H, :len(pal), 3] = 255; png(path, A); return dict(size=[W, H + 1], levels=info, rows=list(rows), span=span)
