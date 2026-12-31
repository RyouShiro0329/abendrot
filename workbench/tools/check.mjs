// 工作台網頁的檢查。用法：node workbench/tools/check.mjs 網頁資料夾 [截圖資料夾]
// 查：版面不超出、按鈕夠大、每個聲音與影片都解得開而且一樣長、播放中換候選不中斷、播放列拖得動、新舊畫面播到一半互換、每一台模型都畫得出來、點部位留話、台詞每一句都有原文和中文、送出與重新開啟後還在。
import fs from 'node:fs'; import path from 'node:path'; import http from 'node:http'; import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright'), [dir, shots] = process.argv.slice(2), type = {html: 'text/html', json: 'application/json', webp: 'image/webp', mp4: 'video/mp4', mp3: 'audio/mpeg'};
if (shots) fs.mkdirSync(shots, {recursive: true});
let trial = null;                                            // 全部都選完了的時候：拿一項假裝還沒選（候選用同一個音檔），選聲音的功能照樣檢查得到
const srv = http.createServer((q, r) => {                      // 影片要能跳著讀，所以支援分段
  if (trial && q.url === '/data.json') { r.writeHead(200, {'content-type': type.json}); return r.end(JSON.stringify(D)); }
  if (trial && q.url.startsWith(`/a/${trial}_`) && !q.url.includes('_base')) q.url = `/a/${trial}_old.mp3`;
  const f = path.join(dir, decodeURIComponent(q.url.split('?')[0]).replace(/^\/$/, '/index.html')); let b; try { b = fs.readFileSync(f); } catch { r.writeHead(404); return r.end(); }
  const h = {'content-type': type[f.split('.').pop()] || 'application/octet-stream', 'accept-ranges': 'bytes'}, m = /bytes=(\d+)-(\d*)/.exec(q.headers.range || '');
  if (m) { const a = +m[1], z = m[2] ? +m[2] : b.length - 1; r.writeHead(206, {...h, 'content-range': `bytes ${a}-${z}/${b.length}`}); return r.end(b.subarray(a, z + 1)); }
  r.writeHead(200, h); r.end(b);
}).listen(0);
const url = `http://localhost:${srv.address().port}/`, br = await chromium.launch({args: ['--autoplay-policy=user-gesture-required']});
let bad = 0, n = 0; const ok = (c, t) => { n++; if (!c) bad++; console.log(c ? '通過' : '失敗', t); };
const errs = [];
// 假的頁面資料庫：確認寫得進去、重新開啟讀得回來
const fake = mem => { const D = mem; window.__db = D; window.claude = {use: async k => k === 'db' ? {doc: p => ({set: async v => { D[p] = JSON.parse(JSON.stringify(v)); }, get: async () => ({exists: p in D, data: () => D[p]})}), collection: c => ({get: async () => ({docs: Object.keys(D).filter(k => k.startsWith(c + '/')).map(k => ({id: k.slice(c.length + 1), data: () => D[k]}))})})} : null}; };
const open = async (w, h, mem, o = {}) => { const c = await br.newContext({viewport: {width: w, height: h}, hasTouch: true, deviceScaleFactor: 2, ...o}), p = await c.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && !/404/.test(m.text()) && errs.push(m.text().slice(0, 200))); p.on('response', r => r.status() >= 400 && !r.url().endsWith('/favicon.ico') && errs.push(r.status() + ' ' + r.url())); if (mem) await p.addInitScript(fake, mem); await p.goto(url); await p.waitForFunction(() => window.workbench?.D.review); return p; };
const fits = p => p.evaluate(() => {
  const out = [], W = innerWidth; if (document.documentElement.scrollWidth > W) out.push('整頁寬 ' + document.documentElement.scrollWidth);
  for (const e of document.querySelectorAll('main:not([hidden]) *, header *')) { const r = e.getBoundingClientRect(); if (!r.width || e.closest('.chips') || e.closest('#pinLayer') || e.closest('svg')) continue; if (r.right > W + 1 || r.left < -1) out.push('超出 ' + (e.id || e.className || e.tagName)); if (e.matches('button,input') && (r.height < 43.5 || r.width < 43.5)) out.push('太小 ' + (e.id || e.className || e.textContent) + ' ' + r.width.toFixed(0) + 'x' + r.height.toFixed(0)); if (e.scrollWidth > e.clientWidth + 1 && e.clientWidth && getComputedStyle(e).overflowX !== 'auto' && e.matches('button,p,h1,b,small,span')) out.push('字被切 ' + e.textContent.slice(0, 20)); }
  return [...new Set(out)];
});
// 用手指拖播放列到 f（0～1）；回傳真的拖到哪裡。back＝先拖過頭再拖回來
const drag = async (p, q, f, back) => {
  const b = await (await p.$(q)).boundingBox(), y = b.y + b.height / 2, x = k => b.x + 8 + (b.width - 16) * k, now = await p.$eval(q, e => e.value / 1000);
  await p.mouse.move(x(now), y); await p.mouse.down(); for (const k of back ? [.9, .7, f] : [(now + f) / 2, f]) { await p.mouse.move(x(k), y, {steps: 4}); await p.waitForTimeout(60); } const got = await p.$eval(q, e => e.value / 1000); await p.mouse.up(); return got;
};
const shot = async (p, f) => shots && p.screenshot({path: path.join(shots, f + '.png')});
const D = JSON.parse(fs.readFileSync(path.join(dir, 'data.json'))), R = JSON.parse(fs.readFileSync(path.join(dir, 'review.json'))), L = JSON.parse(fs.readFileSync(path.join(dir, 'look.json'))), M = JSON.parse(fs.readFileSync(path.join(dir, 'm/models.json'))), T = JSON.parse(fs.readFileSync(path.join(dir, 'lines.json')));

if (!D.items.some(i => i.o.length > 1)) {
  for (const [w, h] of [[360, 740], [915, 412]]) {
    const p = await open(w, h), i = D.items.find(x => x.mix) || D.items[0];
    for (const [name, go] of [['聲音清單', "workbench.go('sound')"], [i.name, `workbench.go('sound','${i.id}')`], ['送出', "workbench.go('send')"]]) { await p.evaluate(go); await p.waitForTimeout(250); const f = await fits(p); ok(!f.length, `${w}x${h} 聲音都選完時，${name}版面${f.length ? '：' + f.slice(0, 5).join('、') : ''}`); await shot(p, `${w}x${h}-選完-${name}`); }
    await p.context().close();
  }
  const i = D.items.find(x => x.far && !x.mix && x.sec > 3); trial = i.id; i.rev = (i.done || 0) + 1; delete i.done; i.o.push({...i.o[0], v: 'a', t: '檢查用的候選一'}, {...i.o[0], v: 'b', t: '檢查用的候選二'}, {...i.o[0], v: 'c', t: '檢查用的候選三'}); console.log('（聲音都選完了，用', i.name, '假裝還沒選來檢查）');
}

for (const [w, h] of [[360, 740], [412, 915], [915, 412], [1280, 800]]) {
  const p = await open(w, h), tag = `${w}x${h}`, many = D.items.find(i => i.o.length > 1);
  for (const [name, go] of [['聲音清單', () => workbench.go('sound')], ['挑聲音', `workbench.go('sound','${many.id}')`], ['已定案的聲音', "workbench.go('sound','gat')"], ['畫面清單', () => workbench.go('look')], ...(L.length ? [['畫面', `workbench.go('look','${L[0].id}')`]] : []), ['模型清單', () => { workbench.at.cat = 'land'; workbench.go('model'); }], ['模型', "workbench.go('model','mob_tm')"], ['台詞清單', () => workbench.go('lines')], ...T.groups.map(g => ['台詞・' + g.name, `workbench.go('lines','${g.id}')`]), ['送出', () => workbench.go('send')]]) {
    await p.evaluate(go); if (name === '模型') { await p.waitForFunction(() => document.querySelector('#wait').hidden); await p.evaluate(() => workbench.stage.render()); } await p.waitForTimeout(250);
    const f = await fits(p); ok(!f.length, `${tag} ${name}版面${f.length ? '：' + f.slice(0, 5).join('、') : ''}`); await shot(p, `${tag}-${name}`);
  }
  await p.context().close();
}

{ // 影音
  const p = await open(412, 915), r = await p.evaluate(async items => {
    const c = new OfflineAudioContext(1, 48000, 48000), out = [], scenes = new Set();
    for (const i of items) for (const t of ['base', ...i.o.map(o => o.v)]) { try { const b = await c.decodeAudioData(await (await fetch(`a/${i.id}_${t}.mp3`)).arrayBuffer()), x = b.getChannelData(0); let m = 0; for (const v of x) m = Math.max(m, Math.abs(v)); if (Math.abs(b.duration - i.sec) > .08) out.push(`${i.id}_${t} 長度 ${b.duration.toFixed(2)}≠${i.sec}`); if (t !== 'base' && m < .02) out.push(`${i.id}_${t} 幾乎沒聲音 ${m.toFixed(3)}`); if (m > 1) out.push(`${i.id}_${t} 破音 ${m.toFixed(2)}`); } catch { out.push(`${i.id}_${t} 解不開`); } scenes.add(i.scene); }
    for (const s of scenes) { const v = document.createElement('video'); v.muted = true; v.src = `v/${s}.mp4`; const e = await new Promise(r => { v.onloadeddata = () => r(''); v.onerror = () => r('放不出來'); setTimeout(() => r('逾時'), 8000); }), i = items.find(x => x.scene === s); if (e || v.videoWidth !== 800 || Math.abs(v.duration - i.sec) > .08) out.push(`影片 ${s} ${e} ${v.videoWidth} ${v.duration}`); }
    return out;
  }, D.items); ok(!r.length, `${D.items.length} 項聲音與影片都解得開、長度一致${r.length ? '：' + r.join('、') : ''}`); await p.context().close();
}

if (L.length) { // 畫面的播放列：播到一半拖過去接著播，停住時拖就停在那一格
  const p = await open(412, 915); await p.evaluate(id => workbench.go('look', id), L[0].id); await p.click('#lBig'); await p.waitForFunction(() => workbench.look.at > .5, null, {timeout: 9000});
  const at = () => p.evaluate(() => ({t: workbench.look.at, run: !workbench.look.v.new.paused, text: document.querySelector('#lBar span').textContent})), to = await drag(p, '#lSeek', .6) * L[0].sec; await p.waitForTimeout(900); const a = await at(); ok(a.run && a.t > to && a.t < to + 3, `畫面播到一半拖到 ${to.toFixed(1)} 秒，放開就從那裡接著播（${a.text}）`);
  await p.click('#lBar button'); const back = await drag(p, '#lSeek', .25, true) * L[0].sec; await p.waitForTimeout(500); const b = await at(); ok(!b.run && Math.abs(b.t - back) < .08, '　停住時拖，停在那一格'); await shot(p, '畫面拖過去'); await p.context().close();
}

if (L.length < 2) console.log('（畫面', L.length, '項，不到兩項，略過新舊互換的檢查）');
else { // 畫面：新舊一樣長、都有聲音，播到一半互換、慢速、拖時間、表態。第一項只有新版（solo）的時候，互換那幾項沒得查，其他照查
  const duo = !L[0].solo; if (!duo) console.log('（第一項只有新版，略過新舊互換的檢查）');
  const mem = {}, p = await open(412, 915, mem), r = await p.evaluate(async items => {
    const c = new OfflineAudioContext(1, 48000, 48000), out = [];
    for (const i of items) { const len = []; for (const k of i.solo ? ['new'] : ['old', 'new']) { const u = `v/look_${i.id}_${k}.mp4`, v = document.createElement('video'); v.muted = true; v.src = u; const e = await new Promise(r => { v.onloadeddata = () => r(''); v.onerror = () => r('放不出來'); setTimeout(() => r('逾時'), 8000); }); len.push(v.duration); if (e || v.videoWidth !== 800 || Math.abs(v.duration - i.sec) > .08) out.push(`${i.id} ${k} ${e} ${v.duration}`); try { const x = (await c.decodeAudioData(await (await fetch(u)).arrayBuffer())).getChannelData(0); let m = 0; for (const q of x) m = Math.max(m, Math.abs(q)); if (m < .02 || m > 1.05) out.push(`${i.id} ${k} 聲音 ${m.toFixed(2)}`); } catch { out.push(`${i.id} ${k} 沒有聲音`); } } if (!(await fetch(`v/look_${i.id}.webp`)).ok) out.push(i.id + ' 沒有封面'); }
    return out;
  }, L); ok(!r.length, `${L.length} 組新舊畫面都放得出來、一樣長、有聲音${r.length ? '：' + r.join('、') : ''}`);
  await p.waitForFunction(() => workbench.store.state === 'ok'); await p.evaluate(id => workbench.go('look', id), L[0].id); await p.click('#lBig');
  const now = () => p.evaluate(duo => { const l = workbench.look, a = l.v.new, b = l.v.old; return {n: a.currentTime, o: b.currentTime, seen: [a, b].map(v => getComputedStyle(v).visibility !== 'hidden'), loud: [a, b].map(v => !v.muted), run: !a.paused && (!duo || !b.paused), rate: a.playbackRate}; }, duo);
  await p.waitForFunction(duo => workbench.look.v.new.currentTime > .8 && (!duo || workbench.look.v.old.currentTime > .8), duo, {timeout: 9000}); const a = await now(); if (!duo) ok(a.run && a.seen[0] && a.loud[0], '播放時看得到也聽得到'); else ok(a.run && a.seen.join() === 'true,false' && a.loud.join() === 'true,false', '播放時只看到、只聽到新的'); 
  if (duo) {await p.click('#lOld'); await p.waitForTimeout(250); const b = await now(); ok(b.run && b.o > a.o && Math.abs(b.o - b.n) < .15 && b.seen.join() === 'false,true' && b.loud.join() === 'false,true', `播到一半換成現在的，不重來（差 ${(Math.abs(b.o - b.n) * 1000).toFixed(0)} 毫秒）`); }
  await p.click('#lSlow'); await p.waitForTimeout(100); ok((await now()).rate < .5, '慢速播放'); await p.click('#lSlow');
  await p.click('#lBar button'); await p.waitForTimeout(100); ok(!(await now()).run, '播放列的按鈕停得住'); const half = await drag(p, '#lSeek', .5, true); await p.waitForTimeout(400); const c = await now(); ok(!c.run && Math.abs(c.n - half * L[0].sec) < .05 && (!duo || Math.abs(c.n - c.o) < .05), '停住時拖播放列，停在那一格，兩版一起'); await shot(p, '畫面拖到一半');
  if (duo) { await p.click('#lNew'); ok((await now()).seen[0] && !(await now()).run, '停住時也能互換'); } await p.click('#l_fix'); await p.fill('#lNote', '煙再濃一點'); await p.evaluate(() => document.activeElement.blur()); await p.waitForTimeout(150);
  ok(await p.evaluate(id => __db['look/' + id]?.ok === 'fix' && __db['look/' + id].note === '煙再濃一點' && __db['look/' + id].rev, L[0].id), '表態與備註存進資料庫'); await p.click('#lNext'); ok(await p.evaluate(id => workbench.at.look === id && document.querySelector('#lNote').value === '', L[1].id), '下一個'); await p.click('#l_yes');
  await p.evaluate(() => workbench.go('send')); await p.click('#go'); await p.waitForFunction(() => __db['meta/submit']); const t = await p.evaluate(() => __db['meta/submit'].text); ok(t.includes(`${L[0].name}：新的再改（煙再濃一點）`) && t.includes(`${L[1].name}：用新的`), '畫面的表態也送得出去');
  const q = await open(412, 915, await p.evaluate(() => __db)); await q.waitForFunction(() => workbench.store.state === 'ok'); ok(await q.evaluate(n => workbench.look.wait().length === n, L.length - 2), '重新開啟後還在'); await q.context().close(); await p.context().close();
}

{ // 台詞：欄位齊全、不是簡體字、編號對得上、表態與備註送得出去
  const bad = [], CN = /[这们说对时间车舰炮弹发声敌战机员开关进还没过来从两个让给与为门风飞东贝见长马鱼鸟龙齐应该谢谢请问题现实导术语种]/; for (const g of T.groups) for (const q of g.parts) for (const [i, l] of q.lines.entries()) if (l.length !== 5 || l.slice(0, 4).some(x => !x) || !['real', 'form', 'own'].includes(l[3]) || !/^(de|en-GB|en-US)$/.test(q.lang) || l[3] !== 'own' && !l[4]) bad.push(`${g.name}／${q.h} 第 ${i + 1} 句`);
  const zh = JSON.stringify(T).match(CN); ok(!bad.length && new Set(T.groups.map(g => g.id)).size === T.groups.length, `${T.groups.length} 組台詞、${T.groups.reduce((n, g) => n + g.parts.reduce((m, q) => m + q.lines.length, 0), 0)} 句，每一句都有誰講、中文、原文、出處${bad.length ? '：' + bad.join('、') : ''}`); ok(!zh, '台詞沒有簡體字' + (zh ? '：' + zh[0] : ''));
  if (T.groups.length > 1) {
    const mem = {}, p = await open(412, 915, mem), [a, b] = T.groups; await p.waitForFunction(() => workbench.store.state === 'ok'); await p.evaluate(id => workbench.go('lines', id), a.id);
    ok(await p.$$eval('#script .who i', e => e.every((x, k) => +x.textContent === k + 1)) && await p.$$eval('#script .say', e => e.length) === a.parts.reduce((n, q) => n + q.lines.length, 0), '一組裡的編號從頭連到尾');
    await p.click('#t_fix'); await p.fill('#tNote', '第 3 句換短一點'); await p.evaluate(() => document.activeElement.blur()); await p.click('#tNext'); ok(await p.evaluate(id => workbench.at.lines === id && document.querySelector('#tNote').value === '', b.id), '下一組'); await p.click('#t_yes'); await p.waitForTimeout(150);
    ok(await p.evaluate(id => { const e = __db['lines/' + id]; return e?.ok === 'fix' && e.note === '第 3 句換短一點' && e.rev > 0; }, a.id), '台詞的表態與備註存進資料庫');
    await p.evaluate(() => workbench.go('send')); await p.click('#go'); await p.waitForFunction(() => __db['meta/submit']); const t = await p.evaluate(() => __db['meta/submit'].text); ok(t.includes(`台詞\n${a.name}：這組要改（第 3 句換短一點）\n${b.name}：這組可以`), '台詞的表態也送得出去');
    const q = await open(412, 915, await p.evaluate(() => __db)); await q.waitForFunction(() => workbench.store.state === 'ok'); ok(await q.evaluate(n => workbench.lines.wait().length === n, T.groups.length - 2), '重新開啟後台詞還在'); await q.context().close(); await p.context().close();
  }
}

{ // 播放、換候選、選、留話、送出
  const mem = {}, p = await open(412, 915, mem), w = D.items.filter(i => i.o.length > 1), i = w.find(x => x.o.length > 2 && x.sec > 6) || w.find(x => x.o.length > 2) || w[0];
  await p.waitForFunction(() => workbench.store.state === 'ok'); await p.evaluate(id => workbench.go('sound', id), i.id);
  await p.click('#big'); await p.waitForFunction(() => workbench.mixer.live, null, {timeout: 9000}); await p.waitForTimeout(900);
  const drift = () => p.evaluate(() => { const m = workbench.mixer, l = m.live; return l && {a: l.sec + .02 + m.ctx.currentTime - l.t0, v: m.v.currentTime, pick: m.pick, n: l.s.length, g: Object.fromEntries(Object.entries(l.g).map(([k, g]) => [k, +g.gain.value.toFixed(2)]))}; });
  const a = await drift(); ok(a && Math.abs(a.a - a.v) < .12, `聲音和畫面對得上，差 ${a && (Math.abs(a.a - a.v) * 1000).toFixed(0)} 毫秒`);
  { const to = await drag(p, '#sSeek', .5), sec = to * i.sec; await p.waitForFunction(() => workbench.mixer.live, null, {timeout: 9000}); await p.waitForTimeout(700); const d = await drift(); ok(d && d.v > sec && d.v < sec + 3 && Math.abs(d.a - d.v) < .12, `播到一半把播放列拖到 ${sec.toFixed(1)} 秒，放開就從那裡接著播，聲音也對得上（差 ${d && (Math.abs(d.a - d.v) * 1000).toFixed(0)} 毫秒）`); await shot(p, '聲音拖到一半');
    await p.click('#sBar button'); const v = await p.evaluate(() => workbench.mixer.v.currentTime); await p.waitForTimeout(200); ok(!await drift(), '播放列的按鈕停得住'); await p.click('#sBar button'); await p.waitForFunction(() => workbench.mixer.live, null, {timeout: 9000}); const e = await drift(); ok(e.v >= v - .05 && e.v < v + 1.5, '再按就從停住的地方接下去');
    await p.click('#sBar button'); const back = await drag(p, '#sSeek', .1, true) * i.sec; await p.waitForTimeout(500); ok(!await drift() && Math.abs(await p.evaluate(() => workbench.mixer.v.currentTime) - back) < .08, '停住時拖，停在那一格'); await p.click('#sBar button'); await p.waitForFunction(() => workbench.mixer.live, null, {timeout: 9000}); await p.waitForTimeout(300); }
  const z = i.o.findLast(o => o.v !== a?.pick).v;      // 點「正在播的那個」是暫停，所以換到另一個（只剩一個候選時，一開始播的就是它）
  await p.click(`.card[data-v=${z}] .scr`); await p.waitForTimeout(250); const b = await drift();
  ok(b && b.pick === z && b.v > a.v && b.g[z] > .9 && b.g[a.pick] < .05, '播到一半換候選，不中斷、只聽得到新的那個');
  const j = i.mix || !i.far ? D.items.find(x => x.far && !x.mix && x.sec > 3) : i; if (j !== i) { ok(!await p.isVisible('#war') || !i.mix, '整段實況不能再疊戰場聲'); await p.evaluate(id => workbench.go('sound', id), j.id); await p.click('#big'); await p.waitForFunction(() => workbench.mixer.live, null, {timeout: 9000}); await p.waitForTimeout(400); }
  await p.click('#war'); await p.waitForTimeout(600); const c = await drift(); ok(c && c.g.battle > .7 && Math.abs(c.a - c.v) < .12, '加上戰場背景聲，畫面沒有重來');
  await p.click('#solo'); await p.waitForTimeout(150); ok((await drift()).g.base < .05, '只聽這個聲音'); await p.click('#solo');
  await p.click('#far'); await p.waitForTimeout(150); const far = await drift(); ok(Math.abs(far.g[far.pick] - .386) < .05, '100 公尺外變小聲'); await p.click('#far');
  if (j !== i) await p.evaluate(id => workbench.go('sound', id), i.id);
  await p.click('#blind'); const names = await p.$$eval('.card p', e => e.map(x => x.textContent)); ok(names.every((t, k) => t === `第 ${k + 1} 個`), '盲聽不顯示是哪一個'); await p.click('#blind');
  await p.click(`.card[data-v=${i.o[1].v}] .pick`); await p.fill('#sNote', '測試備註'); await p.evaluate(() => document.activeElement.blur()); await p.waitForTimeout(150);
  ok(await p.evaluate(id => __db['sound/' + id]?.pick && __db['sound/' + id].note === '測試備註' && __db['sound/' + id].rev, i.id), '選擇與備註存進資料庫');
  await p.evaluate(() => workbench.go('model', 'mob_tm')); await p.waitForFunction(() => document.querySelector('#wait').hidden); await p.evaluate(() => workbench.stage.render());
  const box = await (await p.$('#gl')).boundingBox(); await p.touchscreen.tap(box.x + box.width / 2, box.y + box.height / 2); await p.waitForTimeout(150);
  ok(await p.$('#pinText'), '點模型顯示部位：' + await p.$eval('#part', e => e.textContent.slice(0, 24))); await p.fill('#pinText', '這裡加厚'); await p.click('.add button'); await p.waitForTimeout(200);
  const pin = await p.evaluate(() => { workbench.stage.render(); const b = document.querySelector('#pinLayer button'); return b && {hidden: b.hidden, x: b.offsetLeft, y: b.offsetTop}; }); ok(pin && !pin.hidden && Math.abs(pin.x - box.width / 2) < 14 && Math.abs(pin.y - box.height / 2) < 14, '留話釘在點的位置'); await shot(p, '留話');
  const yaw = () => p.evaluate(() => workbench.stage.view.yaw), y0 = await yaw(); await p.mouse.move(box.x + 60, box.y + 60); await p.mouse.down(); await p.mouse.move(box.x + 160, box.y + 70, {steps: 5}); await p.mouse.up(); ok(Math.abs(await yaw() - y0) > .5, '拖曳轉得動'); await p.click('.pin'); ok(Math.abs(await yaw() - y0) < .01, '點留言回到當時的角度');
  await p.click('#yes'); await p.evaluate(() => workbench.go('send')); await shot(p, '送出前'); if (L.length) { const b = p.locator('#sendLeft button', {hasText: L[0].name}).first(); await b.click(); ok(await p.isVisible('#lookOne') && await p.$eval('#lName', e => e.textContent) === L[0].name, '送出頁點還沒看的項目，直接過去'); await p.evaluate(() => workbench.go('send')); } await p.click('#go'); await p.waitForFunction(() => __db['meta/submit']); const t = await p.evaluate(() => __db['meta/submit'].text); ok(t.includes(i.name) && t.includes('測試備註') && t.includes('這裡加厚') && t.includes('可以'), '送出的內容完整'); console.log(t.replace(/^/gm, '    '));
  const keep = await p.evaluate(() => __db), q = await open(412, 915, keep); await q.waitForFunction(() => workbench.store.state === 'ok'); await q.evaluate(id => workbench.go('sound', id), i.id); ok(await q.$eval(`.card[data-v=${i.o[1].v}]`, e => e.classList.contains('on')), '換一支手機開也看得到上次的選擇'); await q.context().close(); await p.context().close();
}

{ // 新舊模型同角度互換、換一輪候選之後看得到上一輪選的
  const i = D.items.find(x => x.o.length > 1), c = await br.newContext({viewport: {width: 412, height: 915}, hasTouch: true}), p = await c.newPage(); p.on('pageerror', e => errs.push(e.message));
  const z = D.items.find(x => x.done); await p.addInitScript(fake, {['sound/' + i.id]: {at: 5, rev: i.rev - 1, pick: 'b', label: '乙：上一輪的', note: '舊備註', want: true}, ['sound/' + z.id]: {at: 6, rev: z.done, pick: 'old', label: '現在的', note: '舊備註', want: true}});
  await p.route('**/review.json', r => r.fulfill({json: [{file: 'mob_tm', rev: 2, tag: 'new', title: '新版', ask: '比較'}]})); await p.route('**/mob_tm__new.bin', r => r.fulfill({body: fs.readFileSync(path.join(dir, 'm/mob_tg.bin'))}));
  await p.goto(url); await p.waitForFunction(() => window.workbench?.store.state === 'ok'); await p.evaluate(id => workbench.go('sound', id), i.id); ok((await p.textContent('#sWas')).includes('上一輪的') && !await p.$('.card.on'), '換一輪候選後要重選，也看得到上一輪選的');
  ok(await p.inputValue('#sNote') === '' && (await p.textContent('#sWas')).includes('舊備註'), '上一輪的備註不會帶到這一輪，只留在紀錄');
  await p.fill('#sNote', '這輪的'); await p.evaluate(() => document.activeElement.blur()); await p.evaluate(id => { workbench.go('sound'); workbench.go('sound', id); }, i.id); ok(await p.inputValue('#sNote') === '這輪的' && !await p.$('.card.on'), '先寫備註再選也記得住，而且還算沒選');
  await p.evaluate(id => workbench.go('sound', id), z.id); ok(await p.inputValue('#sNote') === '' && await p.getAttribute('#want', 'aria-pressed') === 'false', '已定案的不再標成想換掉'); await p.click('#want'); ok(await p.getAttribute('#want', 'aria-pressed') === 'true', '已定案的還是可以再說想換掉');
  await p.evaluate(() => workbench.go('model', 'mob_tm')); await p.waitForFunction(() => document.querySelector('#wait').hidden); const look = () => p.evaluate(() => { const s = workbench.stage; s.render(); return [s.cv.toDataURL().length, s.view.yaw, s.view.dist, s.useAlt].join(); });
  const a = await look(); await p.click('#abNew'); const b = await look(); ok(a.split(',')[0] !== b.split(',')[0] && a.split(',').slice(1, 3).join() === b.split(',').slice(1, 3).join() && b.endsWith('true'), '新舊模型同一個角度互換'); await shot(p, '新舊互換'); await c.close();
}

{ // 沒有資料庫
  const p = await open(412, 915, null, {permissions: ['clipboard-read', 'clipboard-write']}); await p.waitForFunction(() => workbench.store.state === 'local'); const i = D.items.find(x => x.o.length > 1); await p.evaluate(id => workbench.go('sound', id), i.id); await p.click('.card .pick'); await p.evaluate(() => workbench.go('send')); await p.click('#go'); await p.waitForTimeout(100); ok((await p.textContent('#sendMsg')).includes('複製結果'), '連不上資料庫時改請主人複製'); await p.click('#copy'); await p.waitForTimeout(100); ok((await p.evaluate(() => navigator.clipboard.readText())).includes(i.name), '複製得到結果'); await p.context().close();
}

{ // 每一台都畫得出來
  const p = await open(412, 915), r = await p.evaluate(async list => {
    workbench.go('model', 'player'); await new Promise(r => setTimeout(r, 800)); const s = workbench.stage, out = []; s.stop(); const c = document.createElement('canvas'); c.width = 96; c.height = 96; const x = c.getContext('2d', {willReadFrequently: true});
    for (const m of list) { try { await s.show(m.file); s.framed = false; s.frame(true); s.walk = s.cur.can.walk; s.turn_to(.6, .2); s.render(); x.drawImage(s.cv, 0, 0, 96, 96); const a = x.getImageData(0, 0, 96, 96).data; s.main.group.visible = false; s.pipe.draw(s.scene, s.cam, s.main.group.position); x.drawImage(s.cv, 0, 0, 96, 96); const b = x.getImageData(0, 0, 96, 96).data; let d = 0; for (let i = 0; i < a.length; i += 4) if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 24) d++; if (d < 60) out.push(m.file + ' ' + d); if (s.pipe.r.getContext().getError()) out.push(m.file + ' 繪圖錯誤'); } catch (e) { out.push(m.file + ' ' + e.message); } }
    return out;
  }, M.list); ok(!r.length, `${M.list.length} 台模型都畫得出來${r.length ? '：' + r.join('、') : ''}`); await p.context().close();
}
ok(!errs.length, '網頁沒有錯誤' + (errs.length ? '：' + [...new Set(errs)].slice(0, 4).join('｜') : '')); await br.close(); srv.close(); console.log('結束', n, '項，失敗', bad); process.exit(bad ? 1 : 0);
