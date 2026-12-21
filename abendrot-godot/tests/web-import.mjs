// 舊版進度匯入測試：先在瀏覽器裡放一份模擬的舊版存檔，再用 ?import 開 Godot 網頁版，檢查主控台印出的匯入結果。
// 用法：先在 web 開本機伺服器（python3 -m http.server 8765 -d web），再 node tests/web-import.mjs
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright');
const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
const ctx = await b.newContext({viewport: {width: 800, height: 360}});
await ctx.addInitScript(() => {
  localStorage.setItem('abendrot-xp', '520');
  localStorage.setItem('abendrot-tree', JSON.stringify(['f1', 'f2', 'a1', '不存在的節點']));
  localStorage.setItem('abendrot-tree-v', '2');
  localStorage.setItem('abendrot-mod', JSON.stringify({armR: 'c88', armL: 'gat', back: 'how', eng: 'std', leg: 'std', arm: 'std', gat: 'std', 亂寫: 'x'}));
  localStorage.setItem('abendrot-load', JSON.stringify({ap: 40, he: 0, apds: 0}));
  localStorage.setItem('abendrot-set', JSON.stringify({px: 230, dith: 0.4, line: 1, vol: 0.6, mus: 0, snd: 1}));
});
const p = await ctx.newPage();
const lines = [];
p.on('console', m => { if (m.text().includes('匯入')) lines.push(m.text()); });
await p.goto('http://localhost:8765/index.html?import&menu=settings');
await p.waitForTimeout(25000);
await b.close();
console.log(lines.join('\n') || '沒有收到匯入訊息');
const t = lines.join(' ');
const ok = t.includes('經驗 520') && t.includes('"f1"') && t.includes('"f2"') && !t.includes('不存在') && t.includes('"armR": "c88"') && t.includes('"back": "how"') && t.includes('"px": 230');
console.log(ok ? '通過' : '失敗');
process.exit(ok ? 0 : 1);
