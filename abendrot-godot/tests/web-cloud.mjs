// 雲端存檔實測（主人 2026-12-21 同意）：用一個匿名測試帳號對正式的 Firebase 專案讀寫，測完把測試文件與帳號刪掉。
// 檢查：上傳只改 abendrot-godot 這一項，舊版的項目與欄位原樣保留；雲端內容無法辨識時不會蓋掉它；下載拿得回來。
// 用法：先在 web 開本機伺服器（python3 -m http.server 8765 -d web），再 node tests/web-cloud.mjs [截圖資料夾]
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
  // 模擬舊版已經上傳過的存檔
  const uid = s.user;
  await p.evaluate(uid => abCloud._raw({uid, displayName: '測試', updatedAt: 1000, version: '0.89.0', xp: 5, total: 3, payload: JSON.stringify({'abendrot-xp': '5', 'abendrot-tree': '["f1"]'})}), uid);
  const sync = (op, ...a) => p.evaluate(async ([op, a]) => { await abCloud[op](...a); return JSON.parse(abCloud.take()); }, [op, a]);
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
