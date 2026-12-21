// 整備改裝各選項的說明（照舊版 game.js 的 MODS）轉成 assets/data/mods.json。用法：cd abendrot-godot && node tools/bake_mods.mjs
import fs from 'fs';
const s = fs.readFileSync(new URL('../../abendrot-game/game.js', import.meta.url), 'utf8');
const a = s.indexOf('const MODS=[') + 11, b = s.indexOf(' ...SUBK.map', a);
const arr = eval(s.slice(a, b).trim().replace(/,\s*$/, '') + ']');
const out = {};
for (const g of arr) out[g.k] = {n: g.n, o: Object.fromEntries(g.o.map(o => [o.id, {n: o.n, d: o.d, t: o.t || ''}]))};
fs.writeFileSync(new URL('../assets/data/mods.json', import.meta.url), JSON.stringify(out, null, 1));
console.log(Object.keys(out).join(' '));
