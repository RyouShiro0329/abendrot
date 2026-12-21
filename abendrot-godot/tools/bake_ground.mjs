// 地面細圖：直接用舊版的地形函式（renderer/l1ter.js，純計算）算出每 1 公尺一格的地面資料，放在 data/map/l1n/。
//   paint.bin  顏色＋地表種類（和 ground.bin 同一套種類編號，但每格 1 公尺，而且不含道路、鐵道、小徑：那些由 feat.bin 畫在上面；
//              ground.bin 仍是每 2 公尺、含道路，遊戲規則用）
//   feat.bin   每格 3 個位元組，給著色器畫出平滑的邊緣與細節：
//              R＝到最近一條線狀地物中心線的距離 ÷ 半寬（0～2.5 對應 0～250；255＝附近沒有）
//              G＝那條線的種類（1 土路、2 鋪面路、3 鐵道、4 小徑、5 壕溝；0＝沒有）
//              B＝到河道中心線的距離（0～25 公尺對應 0～250；255＝不在河邊）
// 為什麼：舊的底圖每格 2 公尺，道路、河岸、田邊畫出來都是鋸齒色塊。距離存成連續的數值，著色器用線性取樣就能畫出順的邊緣、車轍、路肩、河岸泥帶。
// 用法：cd abendrot-godot/tools && node bake_ground.mjs，再跑 godot --headless --path abendrot-godot -s tools/import_map.gd
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(HERE, '..', 'data', 'map', 'l1n');
const L = await import('../../renderer/l1ter.js');
L.initL1();
const L1 = L.L1, W = L1.X1 - L1.X0, H = L1.Z1 - L1.Z0;
const paint = Buffer.alloc(8 + W * H * 4), feat = Buffer.alloc(8 + W * H * 3, 255);
for (const b of [paint, feat]) { b.writeUInt32LE(W, 0); b.writeUInt32LE(H, 4); }
for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
  const X = L1.X0 + i + .5, z = L1.Z0 + j + .5, [c, m] = L.groundCol(X, z), o = 8 + (j * W + i) * 4, f = 8 + (j * W + i) * 3;
  paint[o] = c[0]; paint[o + 1] = c[1]; paint[o + 2] = c[2]; paint[o + 3] = m;
  feat[f + 1] = 0;
  if (z > L.shoreX(X) - 6) feat[f + 2] = Math.min(250, Math.round(Math.abs(X - L.xr(z)) * 10));
}
// 線狀地物：[折線, 半寬, 顏色, 地表種類, 細圖種類]。順序和舊版 bakeL1 相同（後面的蓋前面的）
const lines = [];
for (const r of L1.ROADS) lines.push([r.q, r.w, r.pv ? [122, 116, 104] : [128, 104, 78], 5, r.pv ? 2 : 1]);
lines.push([L1.RAIL, 2.6, [96, 88, 80], 6, 3], [L1.SPUR, 2.4, [96, 88, 80], 6, 3]);
for (const t of L1.TR) lines.push([t, 1.4, [92, 76, 58], 8, 4]);
for (const t of L1.DITCH) lines.push([t, 3.6, [104, 86, 64], 8, 5]);
for (const [pl, w, , , kind] of lines) for (let s = 0; s < pl.length - 1; s++) {
  const [ax, az] = pl[s], [bx, bz] = pl[s + 1], R = w * 2.5 + 1, dx = bx - ax, dz = bz - az, L2 = dx * dx + dz * dz || 1;
  for (let j = Math.max(0, Math.floor(Math.min(az, bz) - R - L1.Z0)); j <= Math.min(H - 1, Math.ceil(Math.max(az, bz) + R - L1.Z0)); j++)
    for (let i = Math.max(0, Math.floor(Math.min(ax, bx) - R - L1.X0)); i <= Math.min(W - 1, Math.ceil(Math.max(ax, bx) + R - L1.X0)); i++) {
      const X = L1.X0 + i + .5, z = L1.Z0 + j + .5;
      const t = Math.max(0, Math.min(1, ((X - ax) * dx + (z - az) * dz) / L2)), d = Math.hypot(X - ax - dx * t, z - az - dz * t);
      const o = 8 + (j * W + i) * 4, f = 8 + (j * W + i) * 3, m0 = paint[o + 3];
      if (m0 == 3 || m0 == 4 && feat[f + 2] < 68) continue;                 // 海與河道不蓋（橋上例外：橋上的格子本來就不是水）
      const v = Math.round(d / w * 100);
      if (v < 250 && (feat[f + 1] == 0 || v < feat[f])) { feat[f] = v; feat[f + 1] = kind; }
    }
}
fs.writeFileSync(path.join(OUT, 'paint.bin'), paint);
fs.writeFileSync(path.join(OUT, 'feat.bin'), feat);
console.log('paint.bin / feat.bin', W, '×', H);
