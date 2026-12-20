// 模型烘焙：直接執行舊版 abendrot-game/models.js 的組裝程式，把結果轉成 Godot 讀的資料。
//   data/models.bin  所有 Blender 模型（bl.js 的每一把鑰匙），頂點格式已轉成 Godot 可以整塊讀進去的型別
//   data/units/<名稱>.json ＋ .bin  每種單位的節點樹、部位資料、腿部參數，以及命中判定用的方塊模型
// 用法：cd abendrot-godot/tools && node bake.mjs
// 需要 abendrot-game/node_modules（npm i）與 renderer/node_modules 連結（見 docs/RULES.md 第三節）。
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
globalThis.DEV = false;
const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(HERE, '..', 'data');
const T = await import('../../abendrot-game/node_modules/three/build/three.module.js');
const MD = await import('../../abendrot-game/models.js');
const {BL} = await import('../../abendrot-game/bl.js');
fs.mkdirSync(path.join(OUT, 'units'), {recursive: true});

const pad4 = n => (n + 3) & ~3;

/* ---- 一、Blender 模型包 ---- */
// 每筆：頂點數、索引數、位置 float32×3、法線 float32×3、資訊 uint8×4（色鍵、零件編號、材質種類、環境遮蔽）、索引 int32
function convBL(b64) {
  const b = Uint8Array.from(atob(b64), c => c.charCodeAt(0)).buffer;
  const [nv, ni] = new Uint32Array(b, 0, 2);
  const p = new Int16Array(b, 8, nv * 3), n = new Int8Array(b, 8 + nv * 6, nv * 3), q = new Uint8Array(b, 8 + nv * 9, nv * 4);
  let o = 8 + nv * 13; o += o % 2;
  const ix = new Uint16Array(b, o, ni);
  const out = Buffer.alloc(8 + nv * 24 + nv * 4 + ni * 4);
  out.writeUInt32LE(nv, 0); out.writeUInt32LE(ni, 4);
  let w = 8;
  for (let i = 0; i < nv * 3; i++, w += 4) out.writeFloatLE(p[i] / 4000, w);
  for (let i = 0; i < nv * 3; i++, w += 4) out.writeFloatLE(n[i] / 127, w);
  for (let i = 0; i < nv * 4; i++, w++) out[w] = q[i];
  // three.js 與 Godot 的正面繞向相反（Godot 以順時針為正面），所以每個三角形的後兩個索引對調
  for (let i = 0; i < ni; i += 3) { out.writeInt32LE(ix[i], w); out.writeInt32LE(ix[i + 2], w + 4); out.writeInt32LE(ix[i + 1], w + 8); w += 12; }
  return out;
}
{
  const keys = Object.keys(BL), blobs = keys.map(k => convBL(BL[k]));
  let dir = 8; for (const k of keys) dir += 1 + Buffer.byteLength(k) + 8;
  dir = pad4(dir);
  const total = dir + blobs.reduce((a, b) => a + pad4(b.length), 0);
  const out = Buffer.alloc(total); out.write('ABM1', 0); out.writeUInt32LE(keys.length, 4);
  let w = 8, off = dir;
  keys.forEach((k, i) => { const kb = Buffer.from(k); out[w++] = kb.length; kb.copy(out, w); w += kb.length; out.writeUInt32LE(off, w); out.writeUInt32LE(blobs[i].length, w + 4); w += 8; blobs[i].copy(out, off); off += pad4(blobs[i].length); });
  fs.writeFileSync(path.join(OUT, 'models.bin'), out);
  console.log('models.bin', keys.length, '把鑰匙', (total / 1048576).toFixed(1), 'MB');
}

/* ---- 二、單位藍圖 ---- */
// 方塊模型（aCol 直接是顏色）：位置、法線、資訊 uint8×4（255＝直接用頂點色、零件編號、材質種類、255）、顏色 float32×4；不用索引
function convBox(g) {
  const P = g.attributes.position.array, N = g.attributes.normal.array, C = g.attributes.aCol.array, I = g.attributes.aInf.array, nv = P.length / 3;
  const ix = g.index ? g.index.array : null, ni = ix ? ix.length : 0;
  const out = Buffer.alloc(8 + nv * 24 + nv * 4 + nv * 16 + ni * 4);
  out.writeUInt32LE(nv, 0); out.writeUInt32LE(ni, 4);
  let w = 8;
  const tri = i => ix ? i : (i % 3 == 1 ? i + 1 : i % 3 == 2 ? i - 1 : i);   // 沒有索引時直接對調頂點順序
  for (let i = 0; i < nv; i++) for (let j = 0; j < 3; j++, w += 4) out.writeFloatLE(P[tri(i) * 3 + j], w);
  for (let i = 0; i < nv; i++) for (let j = 0; j < 3; j++, w += 4) out.writeFloatLE(N[tri(i) * 3 + j], w);
  for (let i = 0; i < nv; i++) { const t = tri(i); out[w++] = 255; out[w++] = I[t * 2] & 255; out[w++] = I[t * 2 + 1] & 255; out[w++] = 255; }
  for (let i = 0; i < nv; i++) { const t = tri(i); for (let j = 0; j < 3; j++, w += 4) out.writeFloatLE(C[t * 3 + j], w); out.writeFloatLE(1, w); w += 4; }
  for (let i = 0; i < ni; i += 3) { out.writeInt32LE(ix[i], w); out.writeInt32LE(ix[i + 2], w + 4); out.writeInt32LE(ix[i + 1], w + 8); w += 12; }
  return out;
}
const r5 = x => Math.round(x * 1e5) / 1e5;
function dumpUnit(file, make) {
  const scene = new T.Scene();
  const M = make(scene);
  MD.useBlender(M, true);
  const blKey = new Map(MD.blMap(M).map(([m, k]) => [m, k]));
  const nodes = [], idx = new Map(), geos = [], geoIdx = new Map();
  const geo = g => { if (!geoIdx.has(g)) { geoIdx.set(g, geos.length); geos.push(convBox(g)); } return geoIdx.get(g); };
  const walk = (o, parent) => {
    const i = nodes.length, n = {p: parent, t: o.position.toArray().map(r5), q: o.quaternion.toArray().map(r5)};
    if (o.scale.x != 1 || o.scale.y != 1 || o.scale.z != 1) n.s = o.scale.toArray().map(r5);
    if (!o.visible) n.hide = 1;
    if (o.isMesh) {
      const k = blKey.get(o);
      if (k) { n.bl = k; if (o.userData.box) n.hit = geo(o.userData.box); } else n.geo = geo(o.geometry);
      const u = o.material.uniforms;
      if (u && u.uObj) { n.obj = u.uObj.value; n.flag = u.uFlag.value; }
      if (o.userData.part) n.part = o.userData.part.key;
      if (!o.layers.isEnabled(1)) n.noshadow = 1;
    }
    nodes.push(n); idx.set(o, i);
    for (const c of o.children) walk(c, i);
  };
  for (const c of scene.children) walk(c, -1);
  // 把 M 上的欄位原樣存下來：節點變成 {"$n":編號}，向量變成陣列，材質、函式、回頭指向自己的欄位略過
  const seen = new Set();
  const ser = (v, d) => {
    if (v == null || typeof v == 'function') return undefined;
    if (typeof v != 'object') return typeof v == 'number' ? r5(v) : v;
    if (v.isObject3D) return idx.has(v) ? {$n: idx.get(v)} : undefined;
    if (v.isVector3 || v.isVector2) return v.toArray().map(r5);
    if (v.isMaterial || v.isBufferGeometry || v.isColor || ArrayBuffer.isView(v)) return undefined;
    if (d > 6 || seen.has(v)) return undefined;
    seen.add(v);
    let out;
    if (Array.isArray(v)) out = v.map(x => { const s = ser(x, d + 1); return s === undefined ? null : s; });
    else { out = {}; for (const k in v) { if (k == 'mech' || k == 'bl' || k == 'blx') continue; const s = ser(v[k], d + 1); if (s !== undefined) out[k] = s; } }
    seen.delete(v);
    return out;
  };
  const data = ser(M, 0);
  data.pal = [M.C.a, M.C.b, M.C.c, M.C.d, M.C.m, M.C.dk, M.C.x, M.C.w]; delete data.C;
  let off = 0; const tab = geos.map(g => { const e = [off, g.length]; off += pad4(g.length); return e; });
  const bin = Buffer.alloc(off); geos.forEach((g, i) => g.copy(bin, tab[i][0]));
  fs.writeFileSync(path.join(OUT, 'units', file + '.json'), JSON.stringify({nodes, geos: tab, data}));
  fs.writeFileSync(path.join(OUT, 'units', file + '.bin'), bin);
  console.log(file, nodes.length, '個節點', geos.length, '個方塊模型');
}
const P = MD.PAL;
// 座機用舊版的預設配備：右臂主砲、左臂機砲、背部飛彈、標準引擎
dumpUnit('player', s => MD.player(s, P.blk, {R: 'can', L: 'gat'}, 'msl', 'std', {R: 'std', L: 'std'}, 'none'));
dumpUnit('totengraeber_a', s => MD.enemy(s, P.slate, 'Totengräber Ausf.A', ''));
dumpUnit('totengraeber_b', s => MD.enemy(s, P.rust, 'Totengräber Ausf.B', ''));
dumpUnit('bestatter', s => MD.enemy(s, P.moss, 'Bestatter', 'u'));
dumpUnit('grabwaechter', s => MD.tank(s, P.slate, 'Grabwächter'));
dumpUnit('totenglocke', s => MD.artillery(s, P.rust, 'Totenglocke'));
dumpUnit('mg_bunker', s => MD.bunker(s, P.conc, 'MG-Bunker'));
