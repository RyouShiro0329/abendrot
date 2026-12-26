// 整備改裝各選項的說明（照舊版 game.js 的 MODS）轉成 assets/data/mods.json。用法：cd abendrot-godot && node tools/bake_mods.mjs
import fs from 'fs';
const s = fs.readFileSync(new URL('../../abendrot-game/game.js', import.meta.url), 'utf8');
const a = s.indexOf('const MODS=[') + 11, b = s.indexOf(' ...SUBK.map', a);
const arr = eval(s.slice(a, b).trim().replace(/,\s*$/, '') + ']');
const out = {};
for (const g of arr) out[g.k] = {n: g.n, o: Object.fromEntries(g.o.map(o => [o.id, {n: o.n, d: o.d, t: o.t || ''}]))};
// 規則和舊版不一樣的說明：［分頁, 選項, 新的說明］（維修背包的規則見 battle/repair.gd）
for (const [k, id, d] of [['back', 'rep', '背上一個工具箱，多帶 3 份備件（座機本來就有 2 份）。停車按「維修」是免費大修；修理中再按一次用掉一份備件，時間縮短到三成五，並修回車體 25% 耐久。背包被打掉，裡面的備件也沒了。']]) out[k].o[id].d = d;
fs.writeFileSync(new URL('../assets/data/mods.json', import.meta.url), JSON.stringify(out, null, 1));
console.log(Object.keys(out).join(' '));
