// 把舊版百科的資料（game.js 裡的 WHO、PT、ROLEW、GEN、WTYP，加上接管火砲與機動部隊自動產生的說明）轉成 assets/data/book.json。
// 做法：把 game.js 裡定義這些表的那幾段原文取出來單獨執行（表裡的建模函式不會被呼叫），不必載入整個遊戲。
// 用法：cd abendrot-godot/tools && node bake_book.mjs      只在舊版百科文字有更新時才跑
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
globalThis.DEV = false;
const HERE = path.dirname(fileURLToPath(import.meta.url));
const T = await import('../../abendrot-game/node_modules/three/build/three.module.js');
const MD = await import('../../abendrot-game/models.js');
const {EMP} = await import('../../abendrot-game/emplace.js');
const {MOB} = await import('../../abendrot-game/mobile.js');
const {MODELS} = await import('../../abendrot-game/vmodels.js');
const lines = fs.readFileSync(path.join(HERE, '../../abendrot-game/game.js'), 'utf8').split('\n');
const at = s => lines.findIndex(l => l.startsWith(s));
const a0 = at('const LGM='), a1 = at('let wGen='), b0 = at('// 接管火砲與工事（等級一）也放進百科'), b1 = lines.findIndex((l, i) => i > b0 && l.startsWith('function '));
if (a0 < 0 || a1 < 0 || b0 < 0) throw new Error('找不到百科資料的位置，舊版 game.js 的寫法變了');
const src = lines.slice(a0, a1).join('\n').replace('let wSide', 'var wSide') + '\n' + lines.slice(b0, b1 < 0 ? b0 + 16 : b1).join('\n') + '\nreturn {WHO,PT,ROLEW,GEN,GENL,WTYP,WTYN,ptOf};';
const TY = new Proxy({}, {get: (_, k) => [0, EMP[k] ? EMP[k].n : String(k)]});
const out = new Function('T', 'PAL', 'EMP', 'MOB', 'MODELS', 'TY', 'EI', 'scene', 'mod', src)(T, MD.PAL, EMP, MOB, MODELS, TY, id => id, null, {});
const catalog = JSON.parse(fs.readFileSync(path.join(HERE, '../assets/units/catalog.json'), 'utf8'));
const TRAIN = {rl: 'panzerlok', rg: 'geschuetzwagen', rm: 'raketenwagen', rf: 'flakwagen'};
const fileOf = (w, full) => TRAIN[w] ? TRAIN[w] : w == 'p' ? 'player' : w.startsWith('x_m_') ? 'mob_' + w.slice(4) : w.startsWith('x_') ? 'emp_' + w.slice(2) : (catalog.find(c => c.name == full) || {}).file || '';
const list = [];
for (const w in out.WHO) {
  const [short, full, , , side] = out.WHO[w], file = fileOf(w, full);
  if (!file || !fs.existsSync(path.join(HERE, '../assets/units', file + '.scn'))) { console.log('略過（Godot 版沒有這個單位）', w, full); continue; }
  const parts = (out.PT[out.ptOf(w)] || []).map(p => [p[0], p[1], p[4]]);
  list.push({k: w, file, short, full, side, gen: out.GEN[w] || 0, typ: out.WTYP[w] || '', role: out.ROLEW[w] || '', parts});
}
fs.writeFileSync(path.join(HERE, '../assets/data/book.json'), JSON.stringify({gens: out.GENL, types: out.WTYN, list}));
console.log('百科', list.length, '筆');
