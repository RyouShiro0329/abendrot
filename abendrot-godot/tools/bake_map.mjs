// 地圖轉檔：把舊版實際跑起來的等級一戰區（l1n）匯出成 Godot 讀的資料，放在 data/map/l1n/。
//   terrain.bin  地面高度格點（和舊版地面網格同一組格點）
//   ground.bin   地面底圖（每 2 公尺一格：顏色＋地表種類）
//   masks.bin    通行資料（每 2 公尺一格：減速、深水、陡坡）
//   props.json ＋ props.bin  場景物件（樹籬、樹、房屋、障礙物…）的位置、資料與模型
//   grass.bin    草叢（同一個模型畫很多份）
//   foes.json    開場時敵方單位的位置（單位序號對應 assets/units/catalog.json）
//   map.json     地圖的其他資料（任務、登陸點、標示、小隊），之後的階段用
// 做法：用瀏覽器開舊版的測試頁 abendrot-game/dev.html（先跑 python3 build.py 產生），從場景裡把東西讀出來。
// 這樣拿到的是舊版「實際擺出來」的結果，包含建圖之後才做的調整（例如清掉工事周圍的樹籬）。
// 用法：cd abendrot-godot/tools && node bake_map.mjs
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright');
const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(HERE, '..', 'data', 'map', 'l1n');
fs.mkdirSync(OUT, {recursive: true});

/* ---- 地面底圖：地形模組是純計算，直接在 Node 算 ---- */
{
  const L = await import('../../renderer/l1ter.js');
  L.initL1();
  const {a, W, H} = L.bakeL1();
  const out = Buffer.alloc(8 + a.length); out.writeUInt32LE(W, 0); out.writeUInt32LE(H, 4); Buffer.from(a.buffer, a.byteOffset, a.length).copy(out, 8);
  fs.writeFileSync(path.join(OUT, 'ground.bin'), out);
  console.log('ground.bin', W, '×', H);
  // 通行資料（和底圖同一組格子）：每格 3 個位元組＝減速權重×100、旗標（1＝深水過不去、2＝爬不上去的陡坡）、減速原因的序號
  const names = [''], m = Buffer.alloc(8 + W * H * 3); m.writeUInt32LE(W, 0); m.writeUInt32LE(H, 4);
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const X = L.L1.X0 + (i + .5) * 2, z = L.L1.Z0 + (j + .5) * 2, [w, n] = L.slowW(X, z), o = 8 + (j * W + i) * 3;
    let ni = names.indexOf(n || ''); if (ni < 0) { ni = names.length; names.push(n); }
    m[o] = Math.max(0, Math.min(255, Math.round((w || 0) * 100))); m[o + 1] = (L.deepW(X, z) ? 1 : 0) | (L.rimW(X, z) ? 2 : 0); m[o + 2] = ni;
  }
  fs.writeFileSync(path.join(OUT, 'masks.bin'), m);
  fs.writeFileSync(path.join(OUT, 'masks.json'), JSON.stringify({slow_names: names, regions: L.L1.REG, region_names: L.L1.RN}));
  console.log('masks.bin 減速原因', names.length - 1, '種');
}

/* ---- 其餘從跑起來的遊戲讀 ---- */
const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--allow-file-access-from-files']});
const p = await (await b.newContext({viewport: {width: 800, height: 360}})).newPage();
p.on('pageerror', e => console.log('頁面錯誤', String(e)));
const chunks = {};
await p.exposeFunction('sink', (name, b64) => { (chunks[name] = chunks[name] || []).push(Buffer.from(b64, 'base64')); });
await p.goto('file://' + path.join(HERE, '..', '..', 'abendrot-game', 'dev.html'));
await p.waitForTimeout(5000);

const info = await p.evaluate(async () => {
  const send = async (name, buf) => { const u = new Uint8Array(buf); for (let o = 0; o < u.length; o += 3 << 20) { let s = ''; const e = Math.min(u.length, o + (3 << 20)); for (let i = o; i < e; i += 8192) s += String.fromCharCode.apply(null, u.subarray(i, Math.min(e, i + 8192))); await sink(name, btoa(s)); } };
  const r4 = x => Math.round(x * 1e4) / 1e4;
  if (g.MAP.k != 'l1n') throw new Error('測試頁開的不是 l1n 地圖：' + g.MAP.k);

  // 一、高度格點：和舊版地面網格同一組格點（1040 × 1540 公尺，每格約 2.6 公尺）
  const NX = 401, NZ = 593, X0 = -520, Z0 = -770, DX = 1040 / 400, DZ = 1540 / 592;
  const hs = new Float32Array(NX * NZ);
  for (let j = 0; j < NZ; j++) for (let i = 0; i < NX; i++) hs[j * NX + i] = g.height(X0 + i * DX, Z0 + j * DZ);
  await send('terrain', hs.buffer);

  // 二、模型轉成共用格式：位置、法線、資訊（255、零件編號、材質種類、255）、顏色、索引；相同的頂點合併
  const pack = geo => {
    if (!geo.attributes.normal) geo.computeVertexNormals();
    const P = geo.attributes.position.array, N = geo.attributes.normal.array, C = geo.attributes.aCol ? geo.attributes.aCol.array : null, I = geo.attributes.aInf ? geo.attributes.aInf.array : null, ix = geo.index ? geo.index.array : null;
    const n = ix ? ix.length : P.length / 3, map = new Map(), vp = [], vn = [], vi = [], vc = [], idx = new Int32Array(n);
    for (let k = 0; k < n; k++) {
      const s = ix ? ix[k] : k;
      const key = Math.round(P[s * 3] * 1e3) + ',' + Math.round(P[s * 3 + 1] * 1e3) + ',' + Math.round(P[s * 3 + 2] * 1e3) + '|' + Math.round(N[s * 3] * 100) + ',' + Math.round(N[s * 3 + 1] * 100) + ',' + Math.round(N[s * 3 + 2] * 100) + '|' + (C ? Math.round(C[s * 3] * 255) + ',' + Math.round(C[s * 3 + 1] * 255) + ',' + Math.round(C[s * 3 + 2] * 255) : '') + '|' + (I ? I[s * 2] + ',' + I[s * 2 + 1] : '');
      let v = map.get(key);
      if (v === undefined) { v = vp.length / 3; map.set(key, v); vp.push(P[s * 3], P[s * 3 + 1], P[s * 3 + 2]); vn.push(N[s * 3], N[s * 3 + 1], N[s * 3 + 2]); vi.push(255, I ? I[s * 2] & 255 : 0, I ? I[s * 2 + 1] & 255 : 0, 255); if (C) vc.push(C[s * 3], C[s * 3 + 1], C[s * 3 + 2], 1); else vc.push(.5, .5, .5, 1); }
      idx[k] = v;
    }
    for (let k = 0; k < n; k += 3) { const t = idx[k + 1]; idx[k + 1] = idx[k + 2]; idx[k + 2] = t; }   // Godot 以順時針為正面
    const nv = vp.length / 3, buf = new ArrayBuffer(8 + nv * 44 + n * 4), dv = new DataView(buf);
    dv.setUint32(0, nv, true); dv.setUint32(4, n, true);
    new Float32Array(buf, 8, nv * 3).set(vp); new Float32Array(buf, 8 + nv * 12, nv * 3).set(vn); new Uint8Array(buf, 8 + nv * 24, nv * 4).set(vi); new Float32Array(buf, 8 + nv * 28, nv * 4).set(vc); new Int32Array(buf, 8 + nv * 44, n).set(idx);
    return buf;
  };
  const xf = o => { const e = {t: o.position.toArray().map(r4), q: o.quaternion.toArray().map(r4)}; if (o.scale.x != 1 || o.scale.y != 1 || o.scale.z != 1) e.s = o.scale.toArray().map(r4); return e; };

  // 三、場景物件
  const props = [], sizes = []; let off = 0, batch = [], batchLen = 0;
  const flush = async () => { if (!batch.length) return; const u = new Uint8Array(batchLen); let o = 0; for (const x of batch) { u.set(new Uint8Array(x), o); o += x.byteLength; } await send('props', u.buffer); batch = []; batchLen = 0; };
  const put = async geo => { const buf = pack(geo), e = [off, buf.byteLength]; off += buf.byteLength; batch.push(buf); batchLen += buf.byteLength; if (batchLen > 8 << 20) await flush(); return e; };
  const node = async m => { const e = xf(m); if (m.isMesh) { e.geo = await put(m.geometry); if (!m.visible) e.hide = 1; if (!m.layers.isEnabled(1)) e.noshadow = 1; } if (m.children.length) { e.kids = []; for (const c of m.children) e.kids.push(await node(c)); } return e; };
  for (const q of g.props) {
    const e = await node(q.mesh);
    Object.assign(e, {kind: q.kind, r: r4(q.r), col: q.col, x: r4(q.x), z: r4(q.z)});
    if (q.hp < 1e8) e.hp = q.hp;
    if (q.seg) e.seg = q.seg.map(a => Array.isArray(a) ? a.map(r4) : a);
    for (const k in q) if (!['mesh', 'm', 'r', 'hp', 'kind', 'col', 'x', 'z', 'seg'].includes(k)) { const v = q[k]; if (typeof v == 'number' || typeof v == 'string' || typeof v == 'boolean') (e.more = e.more || {})[k] = v; }
    props.push(e);
  }
  await flush();

  // 四、草叢
  let grass = null; const gm = g.props.grassMesh;
  if (gm) { g.props.grass(150, 300);   // 先把草地移到一塊乾的田裡再讀：在泥沼或水邊，草會被換成蘆葦的顏色，原本的顏色就讀不到了
    const buf = pack(gm.geometry); await send('grass', buf); await send('grass', gm.instanceMatrix.array.slice(0, gm.count * 16).buffer);
    const tint = gm.geometry.attributes.iTint; await send('grass', (tint ? tint.array.slice(0, gm.count * 3) : new Float32Array(gm.count * 3).fill(1)).buffer); grass = {geo: buf.byteLength, count: gm.count}; }

  // 五、敵方單位開場位置
  const foes = g.foes.map(M => ({id: M.grp.t[M.slot], name: M.name, x: r4(M.pos.x), y: r4(M.pos.y), z: r4(M.pos.z), yaw: r4(M.yaw), grp: M.grp.n || '', gi: M.grp.i, slot: M.slot}));

  // 六、地圖其他資料（函式存不下來，會被略過）
  const map = JSON.parse(JSON.stringify(g.MAP, (k, v) => typeof v == 'function' ? undefined : v));
  return {terrain: {NX, NZ, X0, Z0, DX, DZ}, props, grass, foes, map, player: g.P.pos.toArray().map(r4)};
});
await b.close();

{
  const t = info.terrain, hs = Buffer.concat(chunks.terrain), out = Buffer.alloc(24 + hs.length);
  out.writeUInt32LE(t.NX, 0); out.writeUInt32LE(t.NZ, 4); out.writeFloatLE(t.X0, 8); out.writeFloatLE(t.Z0, 12); out.writeFloatLE(t.DX, 16); out.writeFloatLE(t.DZ, 20); hs.copy(out, 24);
  fs.writeFileSync(path.join(OUT, 'terrain.bin'), out);
}
fs.writeFileSync(path.join(OUT, 'props.bin'), Buffer.concat(chunks.props));
fs.writeFileSync(path.join(OUT, 'props.json'), JSON.stringify(info.props));
if (info.grass) { fs.writeFileSync(path.join(OUT, 'grass.bin'), Buffer.concat(chunks.grass)); fs.writeFileSync(path.join(OUT, 'grass.json'), JSON.stringify(info.grass)); }
fs.writeFileSync(path.join(OUT, 'foes.json'), JSON.stringify(info.foes));
fs.writeFileSync(path.join(OUT, 'map.json'), JSON.stringify({...info.map, player: info.player}));
const kinds = {}; for (const e of info.props) kinds[e.kind] = (kinds[e.kind] || 0) + 1;
console.log('物件', info.props.length, JSON.stringify(kinds), '模型資料', (fs.statSync(path.join(OUT, 'props.bin')).size / 1048576).toFixed(1), 'MB');
console.log('草叢', info.grass && info.grass.count, '敵方單位', info.foes.length, '地圖資料欄位', Object.keys(info.map).join(','));
