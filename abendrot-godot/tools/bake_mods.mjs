// 整備改裝各選項的說明（照舊版 game.js 的 MODS）轉成 assets/data/mods.json。用法：cd abendrot-godot && node tools/bake_mods.mjs
import fs from 'fs';
const s = fs.readFileSync(new URL('../../abendrot-game/game.js', import.meta.url), 'utf8');
const a = s.indexOf('const MODS=[') + 11, b = s.indexOf(' ...SUBK.map', a);
const arr = eval(s.slice(a, b).trim().replace(/,\s*$/, '') + ']');
const out = {};
for (const g of arr) out[g.k] = {n: g.n, o: Object.fromEntries(g.o.map(o => [o.id, {n: o.n, d: o.d, t: o.t || ''}]))};
// 規則和舊版不一樣的說明：［分頁, 選項, 新的說明］（維修背包的規則見 battle/repair.gd；加掛裝甲見 battle/loadout.gd 的 COVER）
for (const [k, id, d] of [['back', 'rep', '背上一個工具箱，多帶 3 份備件（座機本來就有 2 份）。停車點一下「維修」是免費大修；按住「維修」才會用掉一份備件，時間縮短到三成五，並修回車體 25% 耐久。'],
  ['ad', 'front', '重 1.8 噸。前裝甲外面用支架再鎖一層鋼板：正面中彈時，前裝甲和車體的裝甲值都 +40，前裝甲耐久 +70%。打不掉，凹陷了停車維修就能敲平。正面對敵時最有用。'],
  ['ad', 'side', '重 2.6 噸。左右側裝甲各鎖一層間隙鋼板：側面中彈時，側裝甲和車體的裝甲值都 +30，側裝甲耐久 +70%。打不掉，凹陷了停車維修就能敲平。防側翼包抄和砲擊破片。'],
  ['ad', 'both', '重 4.4 噸。正面和兩側都鎖上加掛裝甲，最耐打也最重；背後沒有保護。']]) out[k].o[id].d = d;
// 只有 Godot 版有的選項（近距離重火力組，主人 2027-01-02）：［分頁, 選項, 名稱, 說明］。數值在 battle/arsenal.gd 的 CLOSE、RACK 與 battle/loadout.gd，改了要一起改，tests/close-arms.gd 會核對
const CLOSE = {
 sct: ['霰彈砲', '重 3.6 噸。一發散出 9 顆鋼珠，35 公尺內傷害完整，再遠就變小，60 公尺外打不到。貼近打輕型敵人，或重型敵人的側面、背後。轉輪 6 發，打空要重裝 4.2 秒，停火一下會自己補。共 24 發。'],
 flm: ['噴火器', '重 3.4 噸。按住就噴，30 公尺內不看裝甲厚薄，火焰移開後還會再燒 4 秒；燒不動混凝土，要燒射口和砲。燃料可以噴 30 秒。油瓶在外面，這隻手臂被打到停擺會燒到自己。'],
 pil: ['打樁機', '重 3 噸。火藥把鋼樁推出去，要走到貼身才打得到。幾乎什麼裝甲都打得穿，打混凝土傷害加倍。搆不到不會浪費樁。共 12 發，裝填 4 秒。'],
 mrl: ['多管火箭', '背上 24 根發射管，重 3.2 噸。一按齊射 8 發，蓋住瞄準點周圍 9 公尺，不會追蹤，45 公尺內打不到。打成群的敵人、火砲陣地。共 24 發，裝填 14 秒。'],
};
for (const [k, ids] of [['armR', ['sct', 'flm', 'pil']], ['armL', ['sct', 'flm', 'pil']], ['back', ['mrl']]]) for (const id of ids) out[k].o[id] = {n: CLOSE[id][0], d: CLOSE[id][1], t: ''};
fs.writeFileSync(new URL('../assets/data/mods.json', import.meta.url), JSON.stringify(out, null, 1));
console.log(Object.keys(out).join(' '));
