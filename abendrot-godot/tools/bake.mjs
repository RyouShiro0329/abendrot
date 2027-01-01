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
  const keys = Object.keys(BL).filter(k => !/^(k|x|xb|xr|xc)_/.test(k)),      // k_＝舊 Pak 88、x 開頭＝舊的支援機與補給箱，只有舊版網頁還在用
     blobs = keys.map(k => convBL(BL[k]));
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
  if (!g.attributes.normal) g.computeVertexNormals();
  const P = g.attributes.position.array, N = g.attributes.normal.array, nv = P.length / 3;
  // 只當命中範圍用的模型沒有顏色資料，補上灰色（它不會被畫出來）
  const C = g.attributes.aCol ? g.attributes.aCol.array : new Float32Array(nv * 3).fill(.5), I = g.attributes.aInf ? g.attributes.aInf.array : new Float32Array(nv * 2);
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
// 有些單位（接管火砲、機動載具）直接拿 Blender 模型來用，沒有登記在對照表裡。
// 用「頂點數＋前幾個頂點位置」認出它是哪一把鑰匙，並從頂點顏色反推它用的是哪一組色票。
const RAW = {}, SIG = new Map();
const KEYS8 = ['a', 'b', 'c', 'd', 'm', 'dk', 'x', 'w'], FIX = [0xb08a3e, 0xe7604a, 0xf3d98a, 0xf1c65a, 0x9ed4d0, 0x9a6b3c, 0xb3a27e];
for (const k in BL) {
  const b = Uint8Array.from(atob(BL[k]), c => c.charCodeAt(0)).buffer, [nv] = new Uint32Array(b, 0, 2);
  const p = new Int16Array(b, 8, Math.min(nv * 3, 36)), q = new Uint8Array(b, 8 + nv * 9, nv * 4);
  RAW[k] = {nv, q, ni: new Uint32Array(b, 0, 2)[1]};
  const sig = nv + ':' + Array.from(p).join(',');
  if (!SIG.has(sig)) SIG.set(sig, k);
}
const palOf = C => KEYS8.map(k => C[k]);
function identify(g, unitC) {
  if (!g.index || !g.attributes.aCol) return null;
  const P = g.attributes.position.array, nv = P.length / 3;
  const k = SIG.get(nv + ':' + Array.from(P.slice(0, Math.min(nv * 3, 36))).map(x => Math.round(x * 4000)).join(','));
  if (!k) return null;
  const q = RAW[k].q, A = g.attributes.aCol.array;
  const fits = C => { for (let i = 0; i < nv; i += Math.max(1, nv >> 6)) { const key = q[i * 4], h = key < 8 ? C[KEYS8[key]] : FIX[key - 8], ao = q[i * 4 + 2] == 3 ? 1 : .42 + .58 * q[i * 4 + 3] / 255;
    for (let j = 0; j < 3; j++) if (Math.abs(A[i * 3 + j] - (h >> (16 - 8 * j) & 255) / 255 * ao) > .004) return false; } return true; };
  // 模型檔裡附一塊展示用的地面（零件編號 70）；舊版在遊戲裡會把那些三角形拿掉，索引數因此變少
  const ng = g.index.count < RAW[k].ni;
  if (fits(unitC)) return {key: k, ng};
  for (const n in MD.PAL) if (fits(MD.PAL[n])) return {key: k, ng, pal: palOf(MD.PAL[n])};
  return null;   // 顏色對不上任何色票：照原樣把顏色存進去
}
const r5 = x => Math.round(x * 1e5) / 1e5;
const ODD = {};   // 轉檔時遇到、目前格式存不下來的東西（種類 → 出現在哪些單位）
const odd = (k, f) => { (ODD[k] = ODD[k] || new Set()).add(f); };
Set.prototype.toJSON = function () { return [...this]; };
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
    if (o.isInstancedMesh) odd('InstancedMesh', file);
    else if (o.isPoints || o.isLine || o.isSprite) odd(o.type, file);
    else if (o.isMesh && !o.geometry.attributes.aCol) odd('沒有 aCol 的模型', file);
    else if (o.isMesh) {
      const k = blKey.get(o);
      const id = k ? null : identify(o.geometry, M.C);
      if (k) { n.bl = k; if (o.userData.box && !M.exact) n.hit = geo(o.userData.box); }
      else if (id) { n.bl = id.key; if (id.pal) n.pal = id.pal; if (id.ng) n.ng = 1; }
      else n.geo = geo(o.geometry);
      const u = o.material.uniforms;
      if (u && u.uObj) { n.obj = u.uObj.value; n.flag = u.uFlag.value; } else odd('不是標準材質', file);
      const df = Object.keys(o.material.defines || {}); if (df.length) { n.def = df; odd('材質開關 ' + df.join('+'), file); }
      if (o.material.side != 0) n.side = o.material.side;
      if (o.material.transparent) odd('半透明', file);
      if (o.userData.part) n.part = o.userData.part.key;
      if (o.userData.works) n.works = 1;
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
  data.pal = [M.C.a, M.C.b, M.C.c, M.C.d, M.C.m, M.C.dk, M.C.x, M.C.w, ...(M.C.fix || [])];      // fix：座機自己的黃銅、燈、玻璃、銅管、帆布（render/gfx.gd 的 FIX），有給就用黑色漆面 delete data.C;
  let off = 0; const tab = geos.map(g => { const e = [off, g.length]; off += pad4(g.length); return e; });
  const bin = Buffer.alloc(off); geos.forEach((g, i) => g.copy(bin, tab[i][0]));
  fs.writeFileSync(path.join(OUT, 'units', file + '.json'), JSON.stringify({nodes, geos: tab, data}));
  fs.writeFileSync(path.join(OUT, 'units', file + '.bin'), bin);
  console.log(file, nodes.length, '個節點', geos.length, '個方塊模型');
}

/* ---- 三、單位清單 ---- */
// 順序就是序號，地圖資料裡的小隊用它指單位。刪掉一種時由別種補上空出來的號碼（2026-12-28 主人刪掉舊 Pak 88，由哨站補上），改完要重跑 build_map.py。
// 種類代號：''＝掘墓者、u＝送葬者、t＝戰車、a＝榴彈砲、g＝機槍碉堡、h＝驅逐戰車、k＝反戰車砲、q＝四聯防空砲、s＝偵察機甲、z＝刺蝟、
// c＝指揮機、v＝大黃蜂、w＝三叉戟、d＝蚊式無人機、b＝禿鷹轟炸機、n＝蜘蛛、r＝裝甲列車車廂、y＝設施、o＝飛彈發射井、j＝雷達站、i＝諸神黃昏、
// e＝接管火砲與工事（emplace.js）、m＝機動載具（mobile.js）
const {EMP, emplace} = await import('../../abendrot-game/emplace.js');
const {MOB, vehicle} = await import('../../abendrot-game/mobile.js');
const P = MD.PAL;
const TY = [[P.slate, 'Totengräber Ausf.A', ''], [P.rust, 'Totengräber Ausf.B', ''], [P.moss, 'Bestatter', 'u'], [P.slate, 'Grabwächter', 't'], [P.conc, EMP.wach.n, 'e', {id: 'wach'}], [P.conc, EMP.mgb.n, 'e', {id: 'mgb'}],
  [P.rust, 'Totengräber Ausf.C', '', {msl: 1}], [P.slate, 'Grabwächter Ausf.R', 't', {msl: 1}], [P.moss, 'Fallbeil', 'h'], [P.conc, EMP.wachp.n, 'e', {id: 'wachp'}], [P.slate, EMP.q151.n, 'e', {id: 'q151'}], [P.moss, 'Totengräber Ausf.D', '', {how: 1}],
  [P.moss, 'Späher', 's'], [P.tan, 'Igel', 'z'], [P.slate, 'Dirigent', 'c'], [P.slate, 'Hornisse', 'v'], [P.moss, 'Dreizack', 'w'], [P.rust, 'Mücke', 'd'], [P.slate, 'Geier', 'b'], [P.moss, 'Spinne', 'n'],
  [P.slate, 'Panzerlok', 'r', {sub: 'L'}], [P.slate, 'Geschützwagen', 'r', {sub: 'G'}], [P.slate, 'Raketenwagen', 'r', {sub: 'M'}], [P.slate, 'Flakwagen', 'r', {sub: 'F'}],
  [P.conc, 'Treibstofflager', 'y'], [P.conc, 'Raketensilo', 'o'], [P.slate, 'Radarstation', 'j'], [P.slate, 'Götterdämmerung', 'i'], [P.conc, 'Flugzeughalle', 'y', {sub: 'H'}], [P.conc, 'Gefechtsstand', 'y', {sub: 'L'}],
  ...['c677', 'h669', 'r667', 'tbmg', 'tbmo', 'tbr35', 'fmg', 'gw34', 'ost', 'm272', 'fcp', 'pak43', 'pak40', 'nw41', 'fv38', 'opel', 'flak88', 'lefh', 'sfh', 'battgen'].map(id => [P.conc, EMP[id].n, 'e', {id}]),
  ...Object.keys(MOB).map(id => [P.slate, MOB[id].n.split(' ')[0], 'm', {id}])];
const make = (s, [C, n, k, o]) =>
  k == 'i' ? MD.goetter(s, C, n) : k == 'o' ? MD.silo(s, C, n) : k == 'j' ? MD.radar(s, C, n) : k == 'r' ? MD.zugCar(s, C, n, o.sub)
  : k == 'y' ? (o && o.sub == 'H' ? MD.hangar(s, C, n) : o && o.sub == 'L' ? MD.leitstand(s, C, n) : MD.depot(s, C, n))
  : k == 'n' ? MD.spinne(s, C, n) : k == 'b' ? MD.geier(s, C, n) : k == 'd' ? MD.muecke(s, C, n) : k == 'w' ? MD.dreizack(s, C, n) : k == 'v' ? MD.hornisse(s, C, n)
  : k == 'c' ? MD.dirigent(s, C, n) : k == 'z' ? MD.igel(s, C, n) : k == 's' ? MD.spaeher(s, C, n) : k == 'q' ? MD.quadAA(s, C, n) : k == 'h' ? MD.destroyer(s, C, n)
  : k == 'k' ? MD.atgun(s, C, n) : k == 't' ? MD.tank(s, C, n, o) : k == 'a' ? MD.artillery(s, C, n) : k == 'g' ? MD.bunker(s, C, n)
  : k == 'e' ? emplace(s, C, n, o.id, 0) : k == 'm' ? vehicle(s, C, n, o.id) : MD.enemy(s, C, n, k, o);
const slug = t => t.toLowerCase().replace(/ä/g, 'ae').replace(/ö/g, 'oe').replace(/ü/g, 'ue').replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');
const catalog = [];
// 座機用舊版的預設配備：右臂主砲、左臂機砲、背部飛彈、標準引擎
dumpUnit('player', s => MD.player(s, P.blk, {R: 'can', L: 'gat'}, 'msl', 'std', {R: 'std', L: 'std'}, 'none'));
// 座機的各種配備：每個選項各轉一份（其他欄位維持預設），遊戲裡比對它和預設座機的差異來組裝（scripts/units/player_builder.gd）
const DEF = {R: 'can', L: 'gat', atR: 'std', atL: 'std', back: 'msl', eng: 'std', ad: 'none'};
const variant = (file, o) => { const m = {...DEF, ...o}; dumpUnit(file, s => MD.player(s, P.blk, {R: m.R, L: m.L}, m.back, m.eng, {R: m.atR, L: m.atL}, m.ad)); };
for (const w of ['can', 'c88', 'gat', 'rkt']) for (const a of ['std', 'heavy', 'lite']) {
  variant(`pm_R_${w}_${a}`, {R: w, atR: a});
  variant(`pm_L_${w}_${a}`, {L: w, atL: a});
}
for (const b of ['msl', 'how', 'rep', 'amm', 'none']) variant(`pm_back_${b}`, {back: b});
for (const e of ['turbo', 'heavy']) variant(`pm_eng_${e}`, {eng: e, back: 'none'});   // 大型引擎佔掉背部，不能再掛背部裝備
for (const a of ['front', 'side', 'both']) variant(`pm_ad_${a}`, {ad: a});
TY.forEach((t, i) => {
  const file = t[2] == 'e' ? 'emp_' + t[3].id : t[2] == 'm' ? 'mob_' + t[3].id : slug(t[1]);
  dumpUnit(file, s => { const M = make(s, t); MD.eyes(M); return M; });
  catalog.push({id: i, file, name: t[1], kind: t[2], opt: t[3] || {}});
});
fs.writeFileSync(path.join(OUT, 'units', '_catalog.json'), JSON.stringify(catalog));
console.log('清單', catalog.length, '種；沒處理到的東西：', JSON.stringify(ODD));
