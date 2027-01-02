// 手機直拿測試：直拿時整個畫面轉 90 度，確認轉過來之後觸控位置仍然對得上（選單按鍵、搖桿、主砲鍵）。
// 橫向座標 (x, y) 轉到直拿螢幕上是 (螢幕寬 − y, x)。
// 用法：先在 web 開本機伺服器（python3 -m http.server 8765 -d web），再 node tests/web-portrait.mjs [截圖資料夾]
import {createRequire} from 'node:module';
import {battle, shot} from './web_wait.mjs';
const {chromium} = createRequire(import.meta.url)('playwright');
const out = process.argv[2] || '/tmp';
const W = 360, H = 800;
const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
const ctx = await b.newContext({viewport: {width: W, height: H}, deviceScaleFactor: 2, hasTouch: true, isMobile: true});
const p = await ctx.newPage();
const errs = [];
p.on('console', m => { if (m.type() == 'error') errs.push(m.text()); });
p.on('pageerror', e => errs.push(String(e)));
await p.goto('http://localhost:8765/index.html');
await p.waitForTimeout(20000);
const cdp = await ctx.newCDPSession(p);
const rot = (x, y) => ({x: W - y, y: x});
const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', {type, touchPoints: type == 'touchEnd' ? [] : [{...rot(x, y), id: 1}]});
const tap = async (x, y) => { await touch('touchStart', x, y); await touch('touchEnd', x, y); };
await tap(168, 238);                 // 開始畫面的「開始」
await p.waitForTimeout(2500);
await tap(160, 128);                 // 出擊作戰
await p.waitForTimeout(2500);
await shot(p, out + '/port-1.png');
await tap(654, 311);                 // 出擊（選單改版後的位置）
console.log(`出擊後 ${await battle(p)} 秒看到戰場`);
await touch('touchStart', 60, 250);  // 搖桿往前推
for (let i = 1; i <= 10; i++) await touch('touchMove', 60, 250 - i * 6);
await p.waitForTimeout(4000);
await touch('touchEnd', 60, 190);
await tap(739, 295);                 // 主砲鍵
await p.waitForTimeout(400);
await shot(p, out + '/port-2.png');
await b.close();
console.log(errs.length ? '錯誤訊息：\n' + errs.join('\n') : '沒有錯誤訊息');
