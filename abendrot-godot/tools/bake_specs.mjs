// 只把單位規格表（abendrot-game/emplace.js、mobile.js 的 EMP、MOB）抄成 data/specs.json，不重做模型。
// 改了射程、裝填、傷害這類數字時用：node tools/bake_specs.mjs，再跑 godot --headless --path . -s tools/import_specs.gd
import fs from 'fs';
import path from 'path';
import {fileURLToPath} from 'url';
import {EMP} from '../../abendrot-game/emplace.js';
import {MOB} from '../../abendrot-game/mobile.js';
const here = path.dirname(fileURLToPath(import.meta.url)), out = {};
for (const [pre, tab] of [['emp_', EMP], ['mob_', MOB]])
  for (const id in tab) out[pre + id] = Object.fromEntries(Object.entries(tab[id]).filter(([, v]) => v != null && typeof v != 'function'));
fs.mkdirSync(path.join(here, '../data'), {recursive: true});
fs.writeFileSync(path.join(here, '../data/specs.json'), JSON.stringify(out));
console.log('規格', Object.keys(out).length, '種');
