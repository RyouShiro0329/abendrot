// 網頁版冒煙測試：載入匯出的網頁版，從基地選單出擊進戰場，確認沒有錯誤訊息；拖左邊搖桿走一段、按一下主砲鍵，各截一張圖（要親眼看）。
// 用法：先在 build/web 開一個本機伺服器（python3 -m http.server 8765 -d build/web），再 node tests/web-smoke.mjs [輸出資料夾]
import {createRequire} from 'node:module';
import {battle, shot} from './web_wait.mjs';
const {chromium} = createRequire(import.meta.url)('playwright');
const out = process.argv[2] || '/tmp';
const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
const ctx = await b.newContext({viewport: {width: 800, height: 360}, deviceScaleFactor: 2, hasTouch: true, isMobile: true});
const p = await ctx.newPage();
const errs = [];
p.on('console', m => { if (m.type() == 'error') errs.push(m.text()); });
p.on('pageerror', e => errs.push(String(e)));
await p.goto('http://localhost:8765/index.html');
await p.waitForTimeout(20000);
const cdp = await ctx.newCDPSession(p);
const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', {type, touchPoints: type == 'touchEnd' ? [] : [{x, y, id: 1}]});
const tap = async (x, y) => { await touch('touchStart', x, y); await touch('touchEnd', x, y); };
// 開始畫面 →「開始」→ 基地主選單「出擊作戰」→「出擊」→ 登陸過場 → 戰場
await shot(p, out + '/web-0.png');
await tap(168, 238);                 // 開始畫面的「開始」
await p.waitForTimeout(2500);
await tap(160, 128);
await p.waitForTimeout(2500);
await tap(654, 311);                 // 出擊（選單改版後的位置；以前點舊位置，一直停在選單也算通過）
console.log(`出擊後 ${await battle(p)} 秒看到戰場`);
await shot(p, out + '/web-1.png');
await touch('touchStart', 60, 250);
for (let i = 1; i <= 10; i++) await touch('touchMove', 60, 250 - i * 6);
await p.waitForTimeout(4000);
await shot(p, out + '/web-2.png');
await touch('touchEnd', 60, 190);
// 按一下右下角的主砲鍵（放開時開火）
await touch('touchStart', 739, 295);
await touch('touchEnd', 739, 295);
await p.waitForTimeout(350);
await shot(p, out + '/web-3.png');
// 點小地圖開戰術地圖 → 選「偵察」→ 點地圖上的一格（截圖裡「確認派機」那顆鍵要出現「偵察 → 某一格」）
await tap(42, 57);
await p.waitForTimeout(600);
await tap(426, 213);
await p.waitForTimeout(300);
await tap(170, 150);
await p.waitForTimeout(500);
await shot(p, out + '/web-4.png');
await b.close();
console.log(errs.length ? '錯誤訊息：\n' + errs.join('\n') : '沒有錯誤訊息');
