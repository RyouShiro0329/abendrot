// 手機直拿時拖曳轉視角的測試：在畫面上「左右」滑應該只轉方位、「上下」滑應該只改俯仰，而且方向不能反。
// 做法：進戰場後各滑一次，截圖給人看（port-look-0 滑之前、-1 往右滑之後、-2 再往上滑之後）。
// 用法：先在 web 開本機伺服器（python3 -m http.server 8765 -d web），再 node tests/web-portrait-look.mjs [截圖資料夾]
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright');
const out = process.argv[2] || '/tmp';
const W = 360, H = 800;
const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
const ctx = await b.newContext({viewport: {width: W, height: H}, deviceScaleFactor: 2, hasTouch: true, isMobile: true});
const p = await ctx.newPage();
await p.goto('http://localhost:8765/index.html');
await p.waitForTimeout(20000);
const cdp = await ctx.newCDPSession(p);
const rot = (x, y) => ({x: W - y, y: x});
const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', {type, touchPoints: type == 'touchEnd' ? [] : [{...rot(x, y), id: 1}]});
const tap = async (x, y) => { await touch('touchStart', x, y); await touch('touchEnd', x, y); };
const swipe = async (x0, y0, x1, y1) => { await touch('touchStart', x0, y0); for (let i = 1; i <= 12; i++) { await touch('touchMove', x0 + (x1 - x0) * i / 12, y0 + (y1 - y0) * i / 12); await p.waitForTimeout(60); } await touch('touchEnd', x1, y1); await p.waitForTimeout(1500); };
await tap(168, 238); await p.waitForTimeout(2500);
await tap(160, 128); await p.waitForTimeout(2500);
await tap(654, 311); await p.waitForTimeout(50000);   // 出擊，等載入與登陸過場
await p.screenshot({path: out + '/port-look-0.png'});
await swipe(380, 150, 500, 150);     // 在遊戲畫面上往右滑 120
await p.screenshot({path: out + '/port-look-1.png'});
await swipe(440, 190, 440, 120);     // 在遊戲畫面上往上滑 70
await p.screenshot({path: out + '/port-look-2.png'});
await b.close();
console.log('截圖完成');
