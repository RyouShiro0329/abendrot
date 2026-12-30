// 用法：node play.mjs 網頁資料夾 截圖資料夾 項目,項目　　手機直拿、橫拿各開一次，真的播放，查錯誤、左右滑出去、舊備註
import fs from 'node:fs'; import path from 'node:path'; import http from 'node:http'; import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright'), [dir, shots, ids] = process.argv.slice(2); fs.mkdirSync(shots, {recursive: true});
const type = {html: 'text/html', json: 'application/json', webp: 'image/webp', mp4: 'video/mp4', mp3: 'audio/mpeg'};
const srv = http.createServer((q, r) => { const f = path.join(dir, decodeURIComponent(q.url.split('?')[0]).replace(/^\/$/, '/index.html')); let b; try { b = fs.readFileSync(f); } catch { r.writeHead(404); return r.end(); } const h = {'content-type': type[f.split('.').pop()] || 'application/octet-stream', 'accept-ranges': 'bytes'}, m = /bytes=(\d+)-(\d*)/.exec(q.headers.range || ''); if (m) { const a = +m[1], z = m[2] ? +m[2] : b.length - 1; r.writeHead(206, {...h, 'content-range': `bytes ${a}-${z}/${b.length}`}); return r.end(b.subarray(a, z + 1)); } r.writeHead(200, h); r.end(b); }).listen(0);
const fake = D => { window.__db = D; window.claude = {use: async k => k === 'db' ? {doc: p => ({set: async v => { D[p] = v; }, get: async () => ({exists: p in D, data: () => D[p]})}), collection: c => ({get: async () => ({docs: Object.keys(D).filter(k => k.startsWith(c + '/')).map(k => ({id: k.slice(c.length + 1), data: () => D[k]}))})})} : null}; };
const br = await chromium.launch(), errs = [];
for (const [w, h] of [[412, 915], [915, 412]]) {
  const c = await br.newContext({viewport: {width: w, height: h}, hasTouch: true, isMobile: true, deviceScaleFactor: 2}), p = await c.newPage();
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); p.on('response', r => r.status() >= 400 && !r.url().endsWith('favicon.ico') && errs.push(r.status() + ' ' + r.url()));
  await p.addInitScript(fake, Object.fromEntries(ids.split(',').map(i => ['sound/' + i, {at: 5, rev: 1, pick: 'a', label: '甲', note: '舊備註', want: true}])));
  await p.goto(`http://localhost:${srv.address().port}/`); await p.waitForFunction(() => window.workbench?.store.state === 'ok');
  for (const id of ids.split(',')) {
    await p.evaluate(i => workbench.go('sound', i), id); await p.click('#big'); await p.waitForFunction(() => workbench.mixer.live, null, {timeout: 9000}); await p.waitForTimeout(4200);
    const s = await p.evaluate(() => { const m = workbench.mixer, l = m.live; return {影片秒: +m.v.currentTime.toFixed(2), 差毫秒: Math.round(Math.abs(l.sec + .02 + m.ctx.currentTime - l.t0 - m.v.currentTime) * 1000), 整頁寬: document.documentElement.scrollWidth, 備註: document.querySelector('#sNote').value, 想換掉: document.querySelector('#want').getAttribute('aria-pressed'), 說明: document.querySelector('.card p')?.textContent}; });
    console.log(`${w}x${h}`, id, JSON.stringify(s)); await p.screenshot({path: `${shots}/播放-${w}x${h}-${id}.png`});
    await p.evaluate(() => scrollTo(300, 0)); if (await p.evaluate(() => scrollX)) errs.push(`${w}x${h} ${id} 會左右滑`);
  }
  await c.close();
}
console.log('錯誤', errs.length, errs); await br.close(); srv.close(); process.exit(errs.length ? 1 : 0);
