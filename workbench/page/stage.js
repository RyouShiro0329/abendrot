// 模型台：用遊戲同一套像素渲染（renderer/gfx.js）把匯出的模型畫出來，可以轉、可以縮放、點得到部位。
// 模型檔的格式見 workbench/tools/export_models.gd。
import * as T from 'three';
import {mat, G, Pipe, groundMat, nextObj, setTerrain} from '../../renderer/gfx.js';

const FIX = [[.690, .541, .243], [.906, .376, .290], [.953, .851, .541], [.945, .776, .353], [.620, .831, .816], [.604, .420, .235], [.702, .635, .494]];
const GAME = {fov: 34, dist: 21, pitch: .62, rows: 360};      // 橫拿手機時的鏡頭：垂直視角 34 度、畫面 360 格高
const FIELD = [-86, 58];                                    // 樹籬區裡一整塊的草地，背景才不會花
const rgb = h => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255];

function decode(buf) {
  const n = new DataView(buf).getUint32(0, true), at = 4 + n;
  return {head: JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 4, n))), at, buf};
}

/* 一個網格＋一組色票 → three.js 幾何。色鍵：小於 8 查色票、8～14 固定色、更大的用頂點自己的顏色（不再乘遮蔽） */
function geometry({head, at, buf}, m, pal) {
  const k = head.meshes[m], n = k.v, o = at + k.at;
  const q = new Uint16Array(buf, o, n * 4), nor = new Int8Array(buf, o + n * 8, n * 4), inf = new Uint8Array(buf, o + n * 12, n * 4);
  const tint = k.tint ? new Uint8Array(buf, o + n * 16, n * 4) : null, i0 = o + n * (k.tint ? 20 : 16);
  const coat = pal.coat || 0, edge = new Float32Array(n * 2);
  const pos = new Float32Array(n * 3), col = new Float32Array(n * 3), info = new Float32Array(n * 2), nn = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) {
    const key = inf[i * 4], wear = inf[i * 4 + 2] >> 4, own = key > 14 && tint; let kind = inf[i * 4 + 2] & 15, c2 = null;
    const gone = kind === 8 && coat && !pal.dash;                                          // 虛線識別帶：有些塗裝才有
    if (kind === 9) { kind = key > 8 ? 3 : !coat || key < 8 && key !== 3 && key !== 7 ? 2 : 0; c2 = key === 3 ? [.33, .34, .2] : key === 7 ? [.85, .67, .18] : key < 8 ? [.6, .6, .575] : FIX[key - 8]; }      // 彈藥：固定原本的顏色，不跟著塗裝變；前 8 個色鍵是光亮的鋼，只有 d＝橄欖綠、w＝黃漆（打樁機的鋼樁、氣瓶）
    else if (kind === 8) { kind = gone || !coat ? 7 : 0; if (coat) c2 = pal[15]; } else if (coat && coat < 3 && key === 6 && kind === 0) c2 = pal[15];
    edge[i * 2] = wear / 15; edge[i * 2 + 1] = inf[i * 4 + 3] / 255;
    const c = c2 || (own ? [tint[i * 4] / 255, tint[i * 4 + 1] / 255, tint[i * 4 + 2] / 255] : pal[key] || FIX[key - 8] || (key < 8 ? pal[0] : FIX[0]));
    const ao = own || kind === 3 ? 1 : .42 + .58 * inf[i * 4 + 3] / 255;
    for (let a = 0; a < 3; a++) { pos[i * 3 + a] = gone ? 0 : k.min[a] + q[i * 4 + a] / 65535 * k.size[a]; nn[i * 3 + a] = nor[i * 4 + a] / 127; col[i * 3 + a] = c[a] * ao; }
    info[i * 2] = inf[i * 4 + 1]; info[i * 2 + 1] = kind;
  }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('normal', new T.BufferAttribute(nn, 3));
  g.setAttribute('aCol', new T.BufferAttribute(col, 3)); g.setAttribute('aInf', new T.BufferAttribute(info, 2));
  if (coat) g.setAttribute('aEdge', new T.BufferAttribute(edge, 2));
  g.setIndex(new T.BufferAttribute(k.wide ? new Uint32Array(buf, i0, k.i) : new Uint16Array(buf, i0, k.i), 1));
  g.computeBoundingSphere();
  return g;
}
/* 色票：座機的有 19 個，前 16 個是顏色，接著是哪一種漆面、要不要虛線識別帶、迷彩斑塊多濃（0～100）（同 scripts/battle/paints.gd） */
const palette = p => Object.assign(p.slice(0, 16).map(rgb), p.length > 16 ? {coat: p[16], dash: p[17], camo: (p[18] || 0) / 100} : p.length > 8 ? {coat: 3} : {});
const camo = p => p.camo ? new T.Vector4(...p[3], p.camo) : new T.Vector4(0, 0, 0, 0);      // 迷彩斑塊用 pal 的 d 色
const setT = (m, t, o = 0) => m.set(t[o], t[o + 3], t[o + 6], t[o + 9], t[o + 1], t[o + 4], t[o + 7], t[o + 10], t[o + 2], t[o + 5], t[o + 8], t[o + 11], 0, 0, 0, 1);

const reach = (t, d) => { let i = 1; while (i < t.length - 1 && d > t[i][0]) i++; const [a, b] = t.length > 1 ? [t[i - 1], t[i]] : [t[0], t[0]]; return b[0] === a[0] ? a[1] : a[1] + (b[1] - a[1]) * Math.min(1, Math.max(0, (d - a[0]) / (b[0] - a[0]))); };      // 同 scripts/units/gun_slide.gd

/* 一台模型：節點樹照遊戲原樣，砲塔、砲管、旋翼、腿都能動 */
class Model {
  constructor(data) {
    const {head} = data; this.head = head; this.group = new T.Group(); this.mats = new Map(); this.meshes = [];
    const pals = head.pals.map(palette), geos = new Map(), obj = nextObj();
    this.nodes = head.nodes.map((n, i) => {
      let o;
      if (n.m < 0) o = new T.Object3D();
      else {
        const gk = n.m + '/' + n.c; if (!geos.has(gk)) geos.set(gk, geometry(data, n.m, pals[n.c]));
        if (!this.mats.has(n.k)) { const c = pals[n.c].coat, m = mat(obj, 0, c ? {COAT: ''} : {}); m.uniforms.uCoat = {value: c || 0}; m.uniforms.uCamo = {value: camo(pals[n.c])}; this.mats.set(n.k, m); }
        o = new T.Mesh(geos.get(gk), this.mats.get(n.k)); o.layers.enable(1); o.userData = {i, k: n.k, model: this}; this.meshes.push(o);
      }
      o.matrixAutoUpdate = false; setT(o.matrix, n.t); return o;
    });
    head.nodes.forEach((n, i) => (n.p < 0 ? this.group : this.nodes[n.p]).add(this.nodes[i]));
    this.rest = this.nodes.map(o => o.matrix.clone()); this.geos = geos; this.data = data;
    this.group.updateMatrixWorld(true); this.box = new T.Box3().setFromObject(this.group);
    this.time = 0; this.yaw = 0; this.pitch = 0; this.steps = 0;
  }
  get can() { const h = this.head; return {tur: h.tur >= 0, arm: h.arm >= 0, walk: !!h.walk, spin: !!h.spin?.length}; }
  pose(walk) {
    const h = this.head, R = new T.Matrix4();
    this.rest?.forEach((m, i) => this.nodes[i].matrix.copy(m));
    if (walk && h.walk) {
      const w = h.walk, f = w.frames[Math.floor(this.time * 30) % w.frames.length];
      w.nodes.forEach((n, i) => setT(this.nodes[n].matrix, f, i * 12));
    }
    let level = 1;
    if (this.act) {                                                       // 裝填動作：播一次就停
      const w = this.act, at = Math.min(w.frames.length - 1, this.actT * (w.fps || 30)), k = Math.floor(at), f = w.frames[k], g = w.frames[k + 1]; level = w.level?.[k] ?? 1;
      w.nodes.forEach((n, i) => {
        const e = this.nodes[n].matrix.elements; setT(this.nodes[n].matrix, f, i * 12);
        if (w.fps && g && f[i * 12] ** 2 + f[i * 12 + 1] ** 2 + f[i * 12 + 2] ** 2 > .5 && g[i * 12] ** 2 + g[i * 12 + 1] ** 2 + g[i * 12 + 2] ** 2 > .5) {      // 記得比較疏的動作：兩格中間補起來（藏起來的不補）
          const a = e.slice(); setT(this.nodes[n].matrix, g, i * 12); for (let q = 0; q < 16; q++) e[q] = a[q] + (e[q] - a[q]) * (at - k);
        }
      });
    }
    if (h.tur >= 0) this.nodes[h.tur].matrix.multiply(R.makeRotationY(this.yaw));
    if (h.arm >= 0) this.nodes[h.arm].matrix.multiply(R.makeRotationX(-this.pitch * level));
    for (const [n, s, t] of h.slide || []) this.nodes[n].matrix.elements[12] += s * (reach(t, this.pitch * 180 / Math.PI) - reach(t, 0));      // 座機的武器抬高時往外滑，讓開大腿
    for (const [n, axis, v] of h.spin || []) this.nodes[n].matrix.multiply(axis === 1 ? R.makeRotationY(this.steps * v) : R.makeRotationZ(this.steps * v));
    this.group.updateMatrixWorld(true);
  }
  /* 換塗裝：顏色寫在頂點上，重做每個網格的顏色 */
  paint(pal) {
    const p = palette(pal), was = this.geos, geos = new Map();
    for (const o of this.meshes) { const n = this.head.nodes[o.userData.i], k = n.m + '/' + n.c; if (!geos.has(k)) geos.set(k, geometry(this.data, n.m, p)); o.geometry = geos.get(k); o.material.uniforms.uCoat.value = p.coat; o.material.uniforms.uCamo.value = camo(p); }
    was.forEach(g => g.dispose()); this.geos = geos;
  }
  free() { this.geos.forEach(g => g.dispose()); this.mats.forEach(m => m.dispose()); }
}

/* 地面：同一種草地；坑裡的工事照坑口把地面挖開 */
const holes = {uDig: {value: Array.from({length: 6}, () => new T.Vector4())}, uDigA: {value: new Float32Array(6)}};
function ground() {
  const m = groundMat.clone(); m.uniforms = {...G, ...holes};
  m.fragmentShader = groundMat.fragmentShader.replace('void main(){', `uniform vec4 uDig[6];uniform float uDigA[6];
void main(){for(int i=0;i<6;i++){vec4 d=uDig[i];if(d.z<=0.)break;vec2 q=vW.xz-d.xy;if(d.w<0.){if(length(q)<d.z)discard;}
else{float c=cos(uDigA[i]),s=sin(uDigA[i]);q=vec2(q.x*c-q.y*s,q.x*s+q.y*c);if(abs(q.x)<d.z*.5&&abs(q.y)<d.w*.5)discard;}}`);
  const g = new T.PlaneGeometry(240, 240); g.rotateX(-Math.PI / 2);
  return new T.Mesh(g, m);
}

export class Stage {
  constructor(canvas, fetcher) {
    this.cv = canvas; this.get = fetcher; this.pipe = new Pipe(canvas);
    this.pipe.q.material.uniforms.uDith.value = 0; G.uDith.value = 0;           // 遊戲預設：網點關、描邊開
    setTerrain('bocage', ...FIELD);
    this.scene = new T.Scene(); this.cam = new T.PerspectiveCamera(34, 1, .5, 170); this.scene.add(ground());
    this.view = {yaw: .7, pitch: .45, dist: 12, x: 0, y: 1.5, z: 0, near: true}; this.cache = new Map();
    this.main = null; this.alt = null; this.mate = null; this.walk = false; this.spin = true; this.flash = null; this.onframe = null; this.dirty = true; this.live = false;
    this.ray = new T.Raycaster(); this.last = 0; this.touch(); this.off = new T.Vector2(...FIELD);
  }
  async load(name) {
    if (!this.cache.has(name)) this.cache.set(name, this.get(name).then(b => new Model(decode(b))).catch(e => { this.cache.delete(name); throw e; }));
    return this.cache.get(name);
  }
  /* 換一台。tag＝要比較的新版（檔名後面加 __tag） */
  async show(name, {tag = '', mate = false} = {}) {
    const turn = this.turn = (this.turn || 0) + 1;
    const [a, b, p] = await Promise.all([this.load(name), tag ? this.load(name + '__' + tag) : null, mate && name !== 'player' ? this.load('player') : null]);
    if (turn !== this.turn) return false;
    for (const m of [this.main, this.alt, this.mate]) if (m) this.scene.remove(m.group);
    this.main = a; this.alt = b; this.mate = p; this.useAlt = false; this.name = name;
    for (const m of [a, b]) if (m) { m.yaw = m.pitch = 0; this.scene.add(m.group); }
    if (p) { p.group.position.set(a.box.min.x - 3.6, 0, 0); p.pose(false); this.scene.add(p.group); }
    const dig = a.head.dig || [];
    holes.uDig.value.forEach((v, i) => { const d = dig[i]; d ? v.set(d[0], d[1], d[2], d.length > 3 ? d[3] : -1) : v.set(0, 0, 0, 0); holes.uDigA.value[i] = d?.[4] || 0; });
    for (const k of [...this.cache.keys()]) if (this.cache.size > 6 && k !== name && k !== 'player' && k !== name + '__' + tag) { this.cache.get(k).then(m => m.free()); this.cache.delete(k); }
    this.swap(false); this.dirty = true; return true;
  }
  get cur() { return this.useAlt && this.alt ? this.alt : this.main; }
  swap(on) { this.useAlt = on; if (this.main) this.main.group.visible = !(on && this.alt); if (this.alt) this.alt.group.visible = on; this.dirty = true; }
  /* near＝整台剛好塞滿畫面；否則照遊戲裡的大小 */
  frame(near) {
    const b = this.main.box.clone(); if (this.mate) b.union(new T.Box3().setFromObject(this.mate.group));
    b.min.y = Math.max(b.min.y, -.6); const c = b.getCenter(new T.Vector3()), v = this.view, up = Math.tan(this.cam.fov * Math.PI / 360);
    if (near) {
      if (!this.framed) Object.assign(v, {yaw: .7, pitch: .38});
      const cy = Math.cos(v.yaw), sy = Math.sin(v.yaw), cp = Math.cos(v.pitch), sp = Math.sin(v.pitch); let d = 3;
      for (let i = 0; i < 8; i++) {                                              // 八個角都要在畫面裡
        const x = (i & 1 ? b.max.x : b.min.x) - c.x, y = (i & 2 ? b.max.y : b.min.y) - c.y, z = (i & 4 ? b.max.z : b.min.z) - c.z, f = x * sy + z * cy;
        d = Math.max(d, f * cp + y * sp + 1.06 * Math.max(Math.abs(x * cy - z * sy) / this.cam.aspect, Math.abs(y * cp - f * sp)) / up);
      }
      Object.assign(v, {near: true, x: c.x, y: c.y, z: c.z, dist: Math.min(150, d)});
    } else Object.assign(v, {near: false, x: c.x, y: 1.5, z: c.z, pitch: GAME.pitch, dist: GAME.dist * this.rows / GAME.rows * Math.tan(GAME.fov * Math.PI / 360) / up});
    this.framed = true; this.dirty = true;
  }
  size(w, h, dpr) {
    if (!w || !h) return;
    const k = Math.max(1, Math.round(Math.min(w, h * 1.4) * dpr / GAME.rows)), W = Math.ceil(w * dpr / k), H = Math.ceil(h * dpr / k);
    if (W === this.W && H === this.H) return;
    this.W = W; this.H = this.rows = H; this.pipe.size(W, H); this.cv.style.width = W * k / dpr + 'px'; this.cv.style.height = H * k / dpr + 'px';
    this.cam.aspect = W / H; this.cam.updateProjectionMatrix(); this.dirty = true;
  }
  aim() {
    const v = this.view, c = Math.cos(v.pitch);
    this.cam.position.set(v.x + Math.sin(v.yaw) * c * v.dist, Math.max(.4, v.y + Math.sin(v.pitch) * v.dist), v.z + Math.cos(v.yaw) * c * v.dist);
    this.cam.far = Math.max(170, v.dist * 2.4); this.cam.lookAt(v.x, v.y, v.z); this.cam.updateProjectionMatrix(); this.cam.updateMatrixWorld();
  }
  tick(now) {
    if (!this.live) return;
    requestAnimationFrame(t => this.tick(t));
    const dt = Math.min(.1, (now - this.last) / 1000 || 0), m = this.cur; if (!m || now - this.last < 30) return;
    this.last = now;
    const moving = this.walk && m.can.walk || this.spin && m.can.spin || m.act || this.flash;
    if (!moving && !this.dirty) return;
    if (this.walk && m.can.walk) { m.time += dt; this.off.y += (m.head.walk.speed || 3) * dt; }
    if (this.spin) m.steps += dt;
    if (m.act && (m.actT += dt) * (m.act.fps || 30) >= m.act.frames.length) m.act = null;
    if (this.flash) { const f = this.flash; f.t += dt; const v = f.t < .9 ? Math.max(0, .9 * Math.cos(f.t * 14) ** 2) : 0; f.m.uniforms.uHit.value = v; if (f.t >= .9) this.flash = null; }
    this.render();
  }
  render() {
    const m = this.cur; if (!m || !this.W) return;
    this.dirty = false; m.pose(this.walk); G.uOff.value.copy(this.off); this.aim();
    this.pipe.draw(this.scene, this.cam, new T.Vector3(this.view.x, 1, this.view.z)); this.onframe?.();
  }
  start() { if (!this.live) { this.live = true; this.dirty = true; requestAnimationFrame(t => this.tick(t)); } }
  stop() { this.live = false; }
  paint(p) { const m = this.cur; if (m?.head.paints) { m.paint(p.pal); this.dirty = true; } }
  play(a) { const m = this.cur; if (m) { m.act = a; m.actT = 0; this.dirty = true; } }
  turn_to(yaw, pitch) { for (const m of [this.main, this.alt]) if (m) { if (yaw != null) m.yaw = yaw; if (pitch != null) m.pitch = pitch; } this.dirty = true; }
  /* 畫面上的點 → 打到哪個部位、在那個節點上的哪一點 */
  pick(x, y) {
    const r = this.cv.getBoundingClientRect(); this.aim();
    this.ray.setFromCamera(new T.Vector2((x - r.left) / r.width * 2 - 1, 1 - (y - r.top) / r.height * 2), this.cam);
    const hit = this.ray.intersectObjects(this.cur.meshes, false)[0]; if (!hit) return null;
    const {i, k} = hit.object.userData, p = hit.object.worldToLocal(hit.point.clone());
    return {node: i, key: k, at: [p.x, p.y, p.z].map(v => +v.toFixed(3)), part: this.cur.head.parts[k] || null};
  }
  blink(key) { const m = this.cur.mats.get(key); if (this.flash) this.flash.m.uniforms.uHit.value = 0; this.flash = m ? {m, t: 0} : null; this.dirty = true; }
  /* 留言的位置 → 畫面上的百分比；轉到背面就算看不到 */
  spot(node, at) {
    const o = this.cur.nodes[node]; if (!o) return null;
    const p = o.localToWorld(new T.Vector3(...at)), d = p.distanceTo(this.cam.position), s = p.clone().project(this.cam); if (s.z > 1) return null;
    this.ray.set(this.cam.position, p.sub(this.cam.position).normalize());
    const hit = this.ray.intersectObjects(this.cur.meshes, false)[0];
    return {x: (s.x + 1) / 2, y: (1 - s.y) / 2, back: !!hit && hit.distance < d - .35};
  }
  touch() {
    const on = new Map(), v = this.view; let start = null, gap = 0, mid = null;
    const centre = () => { const p = [...on.values()]; return [p.reduce((a, q) => a + q[0], 0) / p.length, p.reduce((a, q) => a + q[1], 0) / p.length]; };
    const span = () => { const [a, b] = [...on.values()]; return Math.hypot(a[0] - b[0], a[1] - b[1]); };
    const zoom = k => { v.dist = Math.min(150, Math.max(2.5, v.dist * k)); this.dirty = true; };
    this.cv.addEventListener('pointerdown', e => { this.cv.setPointerCapture(e.pointerId); on.set(e.pointerId, [e.clientX, e.clientY]); start = on.size === 1 ? {x: e.clientX, y: e.clientY, t: e.timeStamp} : null; if (on.size === 2) { gap = span(); mid = centre(); } });
    this.cv.addEventListener('pointermove', e => {
      const was = on.get(e.pointerId); if (!was) return; const dx = e.clientX - was[0], dy = e.clientY - was[1]; on.set(e.pointerId, [e.clientX, e.clientY]);
      if (on.size === 1) { if (start && Math.hypot(e.clientX - start.x, e.clientY - start.y) < 7) return; start = null; v.yaw -= dx * .009; v.pitch = Math.min(1.45, Math.max(-.12, v.pitch + dy * .007)); }
      else if (on.size === 2) {
        const g = span(), c = centre(); if (gap > 0) zoom(gap / g); gap = g;
        const s = v.dist * Math.tan(this.cam.fov * Math.PI / 360) * 2 / this.cv.clientHeight, a = c[0] - mid[0], b = c[1] - mid[1]; mid = c;
        v.x -= Math.cos(v.yaw) * a * s; v.z += Math.sin(v.yaw) * a * s; v.y = Math.max(-1, v.y + b * s);
      }
      this.dirty = true;
    });
    const up = e => { on.delete(e.pointerId); gap = 0; if (e.type === 'pointerup' && start && e.timeStamp - start.t < 450) this.ontap?.(e.clientX, e.clientY); start = null; };
    this.cv.addEventListener('pointerup', up); this.cv.addEventListener('pointercancel', up);
    this.cv.addEventListener('wheel', e => { e.preventDefault(); zoom(Math.exp(e.deltaY * .001)); }, {passive: false});
  }
}
