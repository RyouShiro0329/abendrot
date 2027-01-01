// 雲端存檔實測（主人 2026-12-21 同意）：用一個匿名測試帳號對正式的 Firebase 專案讀寫，測完把測試文件與帳號刪掉。
// 檢查：上傳只改 abendrot-godot 這一項，舊版的項目與欄位原樣保留；雲端內容無法辨識時不會蓋掉它；下載拿得回來。
// 用法：先在 web 開本機伺服器（python3 -m http.server 8765 -d web），再 node tests/web-cloud.mjs [截圖資料夾]
// 要跑兩、三分鐘，不要加 timeout 也不要中途關掉：測試帳號是最後一步才刪，關掉就會留在正式專案裡，只能到 Firebase 主控台刪。
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright');
const out = process.argv[2] || '/tmp';
const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
const p = await (await b.newContext({viewport: {width: 800, height: 360}, deviceScaleFactor: 2})).newPage();
const errs = [];
p.on('pageerror', e => errs.push(String(e)));
await p.goto('http://localhost:8765/index.html?menu=cloud');
await p.waitForFunction(() => window.abCloud && JSON.parse(abCloud.state()).ready, null, {timeout: 90000});
const idle = () => p.waitForFunction(() => !JSON.parse(abCloud.state()).busy, null, {timeout: 60000});
const state = () => p.evaluate(() => JSON.parse(abCloud.state()));
const check = (name, ok, extra = '') => { console.log((ok ? '通過 ' : '失敗 ') + name + (extra ? '：' + extra : '')); if (!ok) process.exitCode = 1; };
let wiped = false;
try {
  await p.evaluate(() => abCloud.ghost()); await idle();
  let s = await state();
  check('匿名帳號登入', !!s.user && s.ghost, s.msg);
  const uid = s.user;
  // 遊戲自己的自動同步（scripts/cloud_sync.gd）：登入後自己上傳；別台裝置的進度，重開遊戲就自己接上
  const item = async () => { const d = await p.evaluate(() => abCloud._raw()); return d && d.payload ? JSON.parse(JSON.parse(d.payload)['abendrot-godot'] || 'null') : null; };
  let mine = null;
  for (let i = 0; i < 20 && !mine; i++) { await p.waitForTimeout(1500); mine = await item(); }
  check('登入後遊戲自己上傳', !!mine && mine.xp === 0 && !!mine.supply, mine ? '功勳 ' + mine.xp : '沒有上傳');
  await p.evaluate(([uid, t]) => abCloud._raw({uid, displayName: '測試', updatedAt: Date.now(), payload: JSON.stringify({'abendrot-godot': t})}), [uid, JSON.stringify({...mine, xp: 4321, supply: {...mine.supply, earned: 88}})]);
  await p.reload();
  let got = '';
  for (let i = 0; i < 40 && !got.includes('4321'); i++) { await p.waitForTimeout(1500); got = await p.evaluate(() => localStorage.getItem('abendrot-godot') || ''); }
  await p.waitForTimeout(2500); await p.screenshot({path: out + '/web-cloud-pull.png'});
  check('別台裝置的進度，重開遊戲自己接上（截圖上方要是上尉、88 張）', got.includes('4321') && (await item()).xp === 4321);
  // 以下測底層的讀寫：先讓遊戲自己的同步停手，免得兩邊搶著寫
  await p.evaluate(() => { for (const k of ['peek', 'push']) { abCloud['_' + k] = abCloud[k]; abCloud[k] = () => {}; } });
  await p.waitForTimeout(4000); await p.evaluate(() => abCloud.take());
  // 模擬舊版已經上傳過的存檔
  await p.evaluate(uid => abCloud._raw({uid, displayName: '測試', updatedAt: 1000, version: '0.89.0', xp: 5, total: 3, payload: JSON.stringify({'abendrot-xp': '5', 'abendrot-tree': '["f1"]'})}), uid);
  const sync = (op, ...a) => p.evaluate(async ([op, a]) => { await abCloud['_' + op](...a); return JSON.parse(abCloud.take()); }, [op, a]);
  await sync('push', '{"v":1,"xp":77}', '');
  let doc = await p.evaluate(() => abCloud._raw());
  let map = JSON.parse(doc.payload);
  check('上傳後舊版的項目還在', map['abendrot-xp'] === '5' && map['abendrot-tree'] === '["f1"]');
  check('上傳後新版的項目寫進去了', map['abendrot-godot'] === '{"v":1,"xp":77}');
  check('其他欄位原樣保留', doc.version === '0.89.0' && doc.xp === 5 && doc.total === 3 && doc.displayName === '測試' && doc.uid === uid && doc.updatedAt > 1000);
  check('下載拿得回來', (await sync('peek')).text === '{"v":1,"xp":77}');
  check('雲端和剛才看到的不一樣就不寫', (await sync('push', '{"v":1,"xp":78}', '')).moved === true);
  // 雲端內容壞掉時不能蓋掉它
  await p.evaluate(uid => abCloud._raw({uid, updatedAt: 2000, payload: '這不是 JSON'}), uid);
  const bad = await sync('push', '{"v":1,"xp":88}', ''); doc = await p.evaluate(() => abCloud._raw());
  check('雲端內容無法辨識時不上傳', doc.payload === '這不是 JSON' && (bad.stop || '').includes('無法辨識'), JSON.stringify(bad));
  await p.waitForTimeout(1500);
  await p.screenshot({path: out + '/web-cloud.png'});
} finally {
  try { wiped = await p.evaluate(() => abCloud._wipe()); } catch (e) { console.log('清除測試資料失敗：' + e); }
  check('測試文件與測試帳號已刪除', wiped === true);
  await b.close();
}
check('沒有頁面錯誤', errs.length == 0, errs.join(' | '));
