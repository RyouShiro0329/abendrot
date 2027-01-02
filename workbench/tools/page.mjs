// 把工作台網頁組成一個資料夾，直接拿去更新頁面。
// 用法：node workbench/tools/page.mjs 模型資料夾 聲音資料夾 輸出資料夾 [--thumbs]
//   模型資料夾：export_models.gd 的輸出；聲音資料夾：pack.py 和 pack_look.py 的輸出（v/、a/、data.json、look.json）
//   --thumbs：重畫模型縮圖（用工作台自己的畫面拍，約一分鐘）；模型有增減或改過才需要
import fs from 'node:fs'; import path from 'node:path'; import http from 'node:http'; import {execFileSync} from 'node:child_process'; import {createRequire} from 'node:module'; import {fileURLToPath} from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url)), bench = path.dirname(here), root = path.dirname(bench), nm = path.join(root, 'abendrot-game/node_modules');
const [models, sounds, out] = process.argv.slice(2), redo = process.argv.includes('--thumbs'), src = path.join(bench, 'page');
fs.mkdirSync(path.join(out, 'm'), {recursive: true}); fs.mkdirSync(path.join(out, 'v'), {recursive: true}); fs.mkdirSync(path.join(out, 'a'), {recursive: true});
const copy = (a, b) => fs.copyFileSync(a, b);                 // 一律蓋過去：同樣長度的音檔大小一模一樣，不能用大小或時間判斷要不要換
for (const f of fs.readdirSync(models)) if (/\.bin$/.test(f)) copy(path.join(models, f), path.join(out, 'm', f));
const list = JSON.parse(fs.readFileSync(path.join(models, 'models.json'), 'utf8')); fs.writeFileSync(path.join(out, 'm/models.json'), JSON.stringify(list));
for (const d of ['v', 'a']) for (const f of fs.readdirSync(path.join(sounds, d))) copy(path.join(sounds, d, f), path.join(out, d, f));
for (const f of ['data.json', 'look.json']) copy(path.join(sounds, f), path.join(out, f)); for (const f of ['review.json', 'lines.json']) copy(path.join(bench, f), path.join(out, f));

// --only=檔名,檔名：只放討論中的模型，其他分頁清空（清單原稿留在倉庫，不加這個參數就是全部）
const only = process.argv.find(a => a.startsWith('--only='))?.slice(7).split(',');
if (only) {
  const edit = (f, k) => { const p = path.join(out, f), d = JSON.parse(fs.readFileSync(p, 'utf8')); fs.writeFileSync(p, JSON.stringify(k(d))); };
  edit('data.json', d => ({...d, items: []})); edit('look.json', () => []); edit('lines.json', d => ({...d, groups: []}));
  edit('review.json', d => d.filter(r => only.includes(r.file))); edit('m/models.json', d => ({...d, list: d.list.filter(m => only.includes(m.file))}));
}
const esbuild = createRequire(path.join(nm, 'x.js'))('esbuild');
const js = esbuild.buildSync({entryPoints: [path.join(src, 'app.js')], bundle: true, minify: true, write: false, format: 'iife', charset: 'utf8', target: 'es2021', alias: {three: path.join(nm, 'three/build/three.module.min.js')}}).outputFiles[0].text;
const page = fs.readFileSync(path.join(src, 'page.html'), 'utf8'), css = fs.readFileSync(path.join(src, 'style.css'), 'utf8');
// 像素字型只帶用得到的字
const text = page + ['app.js', 'look.js', 'lines.js'].map(f => fs.readFileSync(path.join(src, f), 'utf8')).join('') + ['data.json', 'look.json', 'review.json', 'lines.json', 'm/models.json'].map(f => fs.readFileSync(path.join(out, f), 'utf8')).join('') + '0123456789（）「」、。，：；？！　';
const parts = new Set([...text]);
for (const f of fs.readdirSync(path.join(out, 'm'))) if (f.endsWith('.bin')) { const b = fs.readFileSync(path.join(out, 'm', f)), h = JSON.parse(b.subarray(4, 4 + b.readUInt32LE(0))); for (const p of Object.values(h.parts || {})) for (const c of p.n || '') parts.add(c); }
const tmp = fs.mkdtempSync('/tmp/bench-'); fs.writeFileSync(tmp + '/t.txt', [...parts].join(''));
execFileSync('pyftsubset', [path.join(root, 'abendrot-godot/assets/fonts/px.woff2'), `--text-file=${tmp}/t.txt`, '--flavor=woff2', `--output-file=${tmp}/px.woff2`]);
const fill = (s, k, v) => s.split(k).join(v);
const html = fill(fill(page, '__CSS__', fill(css, '__FONT__', fs.readFileSync(tmp + '/px.woff2').toString('base64'))), '__JS__', js.replaceAll('</script', '<\\/script'));
fs.writeFileSync(path.join(out, 'index.html'), html);

if (redo || !fs.existsSync(path.join(out, 'thumbs.webp'))) {
  if (!fs.existsSync(path.join(out, 'thumbs.json'))) fs.writeFileSync(path.join(out, 'thumbs.json'), '{"$":[1,1]}');
  const {chromium} = createRequire(import.meta.url)('playwright'), type = {html: 'text/html', json: 'application/json', webp: 'image/webp', mp4: 'video/mp4', mp3: 'audio/mpeg'};
  const srv = http.createServer((q, r) => { const f = path.join(out, decodeURIComponent(q.url.split('?')[0]).replace(/^\/$/, '/index.html')); fs.readFile(f, (e, b) => { r.writeHead(e ? 404 : 200, {'content-type': type[f.split('.').pop()] || 'application/octet-stream'}); r.end(b); }); }).listen(0);
  const br = await chromium.launch(), pg = await br.newPage({viewport: {width: 480, height: 400}}); pg.on('console', m => m.type() === 'error' && console.log('［網頁］', m.text().slice(0, 400))); pg.on('pageerror', e => console.log('［網頁］', e.message)); await pg.goto(`http://localhost:${srv.address().port}/`); await pg.waitForFunction(() => window.workbench?.D.model);
  const files = list.list.map(m => m.file).filter(f => !only || only.includes(f)), W = 200, H = 140, cols = 12, rows = Math.ceil(files.length / cols);
  const png = await pg.evaluate(async ({files, W, H, cols, rows}) => {
    const cv = document.createElement('canvas'), st = window.workbench.make(cv), sheet = document.createElement('canvas'), x = sheet.getContext('2d'); sheet.width = W * cols; sheet.height = H * rows;
    st.rows = 0; st.size(W, H, 1); st.pipe.size(W, H); st.W = W; st.H = st.rows = H; st.cam.aspect = W / H; st.cam.updateProjectionMatrix();
    for (const [i, f] of files.entries()) { await st.show(f); st.framed = false; st.frame(true); st.view.dist *= .92; st.render(); x.drawImage(cv, i % cols * W, Math.floor(i / cols) * H); }
    return sheet.toDataURL('image/webp', .86).split(',')[1];
  }, {files, W, H, cols, rows});
  fs.writeFileSync(path.join(out, 'thumbs.webp'), Buffer.from(png, 'base64'));
  fs.writeFileSync(path.join(out, 'thumbs.json'), JSON.stringify({$: [cols, rows], ...Object.fromEntries(files.map((f, i) => [f, i + 1]))}));
  await br.close(); srv.close();
}
fs.rmSync(tmp, {recursive: true});
let n = 0, size = 0; const walk = d => { for (const f of fs.readdirSync(d, {withFileTypes: true})) f.isDirectory() ? walk(path.join(d, f.name)) : (n++, size += fs.statSync(path.join(d, f.name)).size); }; walk(out);
console.log('檔案', n, '個，共', (size / 1048576).toFixed(1), 'MB；網頁', (html.length / 1024).toFixed(0), 'KB');
