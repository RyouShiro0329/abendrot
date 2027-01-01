// 基地機庫場景（舊版 hq.js 的 hqWorld，用積木拼的機庫、整備架、帳篷、無線電塔、遠山）轉成 Godot 讀的模型資料：data/hq.bin、data/hq.json。
// 轉出來的是 2026 年的舊場景，已經存成 assets/maps/hq_old.scn（開發參數 --oldhq）。現在的前進基地是 tools/blender/hq.py 做的，import_hq.gd 也改成讀那一份，這支留著查舊版用。
// 用法：cd abendrot-godot/tools && node bake_hq.mjs
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
globalThis.DEV = false;
const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(HERE, '..', 'data');
const T = await import('../../abendrot-game/node_modules/three/build/three.module.js');
const HQ = await import('../../abendrot-game/hq.js');
const scene = new T.Scene();
HQ.hqWorld(scene);
scene.updateMatrixWorld(true);
// 模型格式和 bake_map.mjs 的場景物件相同：位置、法線、資訊（255、零件編號、材質種類、255）、顏色、索引
const pack = (geo, m) => {
  geo = geo.clone().applyMatrix4(m);
  if (!geo.attributes.normal) geo.computeVertexNormals();
  const P = geo.attributes.position.array, N = geo.attributes.normal.array, C = geo.attributes.aCol ? geo.attributes.aCol.array : null, I = geo.attributes.aInf ? geo.attributes.aInf.array : null, ix = geo.index ? geo.index.array : null;
  const n = ix ? ix.length : P.length / 3, map = new Map(), vp = [], vn = [], vi = [], vc = [], idx = new Int32Array(n);
  for (let k = 0; k < n; k++) {
    const s = ix ? ix[k] : k;
    const key = [P[s * 3], P[s * 3 + 1], P[s * 3 + 2]].map(v => Math.round(v * 1e3)).join() + '|' + [N[s * 3], N[s * 3 + 1], N[s * 3 + 2]].map(v => Math.round(v * 100)).join() + '|' + (C ? [C[s * 3], C[s * 3 + 1], C[s * 3 + 2]].map(v => Math.round(v * 255)).join() : '') + '|' + (I ? I[s * 2] + ',' + I[s * 2 + 1] : '');
    let v = map.get(key);
    if (v === undefined) { v = vp.length / 3; map.set(key, v); vp.push(P[s * 3], P[s * 3 + 1], P[s * 3 + 2]); vn.push(N[s * 3], N[s * 3 + 1], N[s * 3 + 2]); vi.push(255, I ? I[s * 2] & 255 : 0, I ? I[s * 2 + 1] & 255 : 0, 255); if (C) vc.push(C[s * 3], C[s * 3 + 1], C[s * 3 + 2], 1); else vc.push(.5, .5, .5, 1); }
    idx[k] = v;
  }
  for (let k = 0; k < n; k += 3) { const t = idx[k + 1]; idx[k + 1] = idx[k + 2]; idx[k + 2] = t; }   // Godot 以順時針為正面
  const nv = vp.length / 3, buf = new ArrayBuffer(8 + nv * 44 + n * 4), dv = new DataView(buf);
  dv.setUint32(0, nv, true); dv.setUint32(4, n, true);
  new Float32Array(buf, 8, nv * 3).set(vp); new Float32Array(buf, 8 + nv * 12, nv * 3).set(vn); new Uint8Array(buf, 8 + nv * 24, nv * 4).set(vi); new Float32Array(buf, 8 + nv * 28, nv * 4).set(vc); new Int32Array(buf, 8 + nv * 44, n).set(idx);
  return Buffer.from(buf);
};
const chunks = [], list = [];
let off = 0;
scene.traverse(o => {
  if (!o.isMesh) return;
  const b = pack(o.geometry, o.matrixWorld);
  list.push(off); chunks.push(b); off += b.length;
});
fs.mkdirSync(OUT, {recursive: true});
fs.writeFileSync(path.join(OUT, 'hq.bin'), Buffer.concat(chunks));
fs.writeFileSync(path.join(OUT, 'hq.json'), JSON.stringify(list));
console.log('基地場景', list.length, '個模型，', off, '位元組');
