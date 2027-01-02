// 工作台介面：聲音（挑候選、配著遊戲畫面聽）、畫面（新舊兩版互換，在 look.js）、模型（轉著看、點部位留話）、台詞（在 lines.js）、送出。
import {Store} from './store.js';
import {Mixer} from './sound.js';
import {Stage} from './stage.js';
import {Look} from './look.js';
import {Lines} from './lines.js';
import {Bar} from './bar.js';

const $ = s => document.querySelector(s);
const h = (tag, attr = {}, ...kids) => {                       // 文字一律當文字放進去，不當成標記
  const e = document.createElement(tag);
  for (const k in attr) { const v = attr[k]; if (v == null || v === false) continue; if (k.startsWith('on')) e[k] = v; else if (k === 'class') e.className = v; else if (k === 'style') e.style.cssText = v; else if (k === 'data') Object.assign(e.dataset, v); else e.setAttribute(k, v === true ? '' : v); }
  e.append(...kids.flat().filter(x => x != null && x !== false)); return e;
};
const TAG = {old: '現在的', a: '甲', b: '乙', c: '丙', d: '丁', e: '戊', none: '都不要，再找'};
const PLAY = 'M5 3v18l16-9z', STOP = 'M4 4h16v16H4z';
const icon = d => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'), p = document.createElementNS('http://www.w3.org/2000/svg', 'path'); s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('aria-hidden', 'true'); p.setAttribute('d', d); s.append(p); return s; };

const D = {sound: null, model: null, review: [], look: [], lines: null};
const at = {tab: 'sound', sound: '', look: '', model: '', lines: '', cat: ''};
const store = new Store(fresh => { bar(); if (fresh) paint(true); else marks(); });
let mixer, stage, look, lines, dial, blind = false, order = [];

/* ── 哪些還沒決定 ── */
const cands = () => D.sound.items.filter(i => i.o.length > 1);
const picked = i => { const e = store.get('sound', i.id); return e.rev === i.rev ? e.pick || '' : ''; };
/* 第幾輪：定案的（done＝第幾輪定的）算下一輪；存檔裡是以前那幾輪的，就只留在「以前選過」，備註和「想換掉」不帶過來 */
const round = i => i.rev ?? (i.done ? i.done + 1 : 0);
const past = e => [...(e.log || []), ...(e.pick || e.note ? [{rev: e.rev || 1, label: e.label || '', note: e.note || ''}] : [])];
const state = i => { const e = store.get('sound', i.id); return (e.rev ?? 0) >= round(i) ? e : {log: past(e)}; };
const tell = (i, more) => { const e = store.get('sound', i.id); store.put('sound', i.id, {...((e.rev ?? 0) >= round(i) ? {} : {pick: '', label: '', note: '', want: false, log: past(e)}), name: i.name, ...(round(i) ? {rev: round(i)} : {}), ...more}); };
const waitS = () => cands().filter(i => !picked(i));
const judged = r => { const e = store.get('model', r.file); return e.rev === r.rev ? e.ok || '' : ''; };
const waitM = () => D.review.filter(r => !judged(r));
const pins = file => Object.entries(store.S.pins).filter(([, p]) => p.file === file && !p.gone).sort((a, b) => a[1].at - b[1].at);
const news = () => ['sound', 'look', 'model', 'pins', 'lines'].flatMap(k => Object.entries(store.S[k]).filter(([, e]) => (e.at || 0) > store.S.sent).map(([id, e]) => [k, id, e]));

/* ── 上方分頁 ── 沒有東西的分頁不顯示（主人 2027-01-02：「工作臺只保留現在正在討論的部分就好」） */
const has = t => t === 'send' || !!{sound: D.sound.items, look: D.look, model: D.model.list, lines: D.lines.groups}[t]?.length;
function bar() {
  if (!D.sound) return;
  const n = {sound: waitS().length, look: look.wait().length, model: waitM().length, lines: lines.wait().length, send: news().length};
  document.querySelectorAll('#tabs button').forEach(b => { const t = b.dataset.t; b.hidden = !has(t); b.setAttribute('aria-current', at.tab === t ? 'page' : 'false'); b.querySelector('i').textContent = n[t] || ''; b.querySelector('i').hidden = !n[t]; });
}
function go(tab, id = '') {
  leave(); mixer?.stop(); look?.close(); lines?.close(); stage?.stop();
  if (tab !== at.tab || id !== at[tab]) at.scroll = {...at.scroll, [at.tab + (at[at.tab] ? '1' : '0')]: scrollY};
  at.tab = tab; if (tab !== 'send') at[tab] = id; save(); bar(); paint();
  scrollTo(0, id ? 0 : at.scroll?.[tab + '0'] || 0);
}
const save = () => { try { localStorage.setItem('abendrot-workbench-at', JSON.stringify({tab: at.tab, sound: at.sound, look: at.look, model: at.model, lines: at.lines})); } catch {} };
function paint(keep) {
  const typing = document.activeElement?.matches?.('input,textarea'); if (keep && typing) return marks();
  if (keep && (at.tab === 'sound' && at.sound || at.tab === 'look' && at.look || at.tab === 'model' && at.model || at.tab === 'lines' && at.lines)) return marks();
  for (const v of ['soundList', 'soundOne', 'lookList', 'lookOne', 'modelList', 'modelOne', 'linesList', 'linesOne', 'send']) $('#' + v).hidden = true;
  if (at.tab === 'sound') at.sound ? soundOne() : soundList();
  else if (at.tab === 'look') { if (at.look) { show('lookOne'); look.open(at.look) || go('look'); } else look.list(show('lookList')); }
  else if (at.tab === 'model') at.model ? modelOne() : modelList();
  else if (at.tab === 'lines') { if (at.lines) { show('linesOne'); lines.open(at.lines) || go('lines'); } else lines.list(show('linesList')); }
  else sendPage();
}
const show = id => { const e = $('#' + id); e.hidden = false; return e; };
function leave() { document.activeElement?.blur?.(); }

/* ── 聲音：清單 ── */
function soundRow(i) {
  const p = picked(i), e = state(i), many = i.o.length > 1;
  const s = many ? (p ? '選了' + TAG[p] : '等您選') : e.want ? '想換掉' : '已定案';
  return h('button', {class: 'row' + (many && !p ? ' hot' : ''), onclick: () => go('sound', i.id)},
    h('img', {src: `v/${i.scene}.webp`, alt: '', loading: 'lazy', width: 400, height: 180}),
    h('div', {}, h('b', {}, i.name), h('small', {}, i.when)), h('span', {class: many && !p || e.want ? 'gold' : ''}, s));
}
function soundList() {
  const box = show('soundList'), w = waitS(), out = [];
  if (w.length) out.push(h('h2', {}, `等您選　${w.length} 個`), h('div', {class: 'rows'}, w.map(soundRow)));
  const rest = D.sound.items.filter(i => !w.includes(i));
  for (const [k, name] of D.sound.cats) { const l = rest.filter(i => i.cat === k); if (l.length) out.push(h('h2', {}, name), h('div', {class: 'rows'}, l.map(soundRow))); }
  box.replaceChildren(...out);
}

/* ── 聲音：一個 ── */
const cur = () => D.sound.items.find(i => i.id === at.sound);
function soundOne() {
  const i = cur(); if (!i) return go('sound'); show('soundOne'); const many = i.o.length > 1;
  $('#sName').textContent = i.name; $('#sWhen').textContent = i.when;
  $('#cards').replaceChildren(); mixer.set(i); order = i.o.map(o => o.v); if (blind && many) order.sort(() => Math.random() - .5);
  $('#cards').replaceChildren(...order.map((v, n) => card(i, i.o.find(o => o.v === v), n)));
  $('#far').hidden = !i.far; $('#solo').hidden = $('#war').hidden = !!i.mix; $('#blind').hidden = !many; $('#none').hidden = !many; $('#want').hidden = many;
  if (!i.far) mixer.opt.far = false;
  const e = state(i); $('#sNote').value = e.note || '';
  $('#sNote').placeholder = many ? '備註（可不填），例如：太長、再小聲一點' : '想換成什麼感覺（可不填）';
  const all = D.sound.items, n = all.indexOf(i); $('#sPrev').disabled = n === 0; $('#sNext').disabled = n === all.length - 1;
  const was = e.log || []; $('#sWas').hidden = !was.length; $('#sWas').textContent = '以前選過：' + was.map(w => `第 ${w.rev} 輪 ${w.label}${w.note ? '（' + w.note + '）' : ''}`).join('；');
  say('#sMsg', ''); marks();
}
const face = (o, n) => blind && order.length > 1 ? '第 ' + (n + 1) + ' 個' : TAG[o.v];
function card(i, o, n) {
  const many = i.o.length > 1;
  return h('div', {class: 'card' + (o.v === 'old' && !blind ? ' old' : ''), data: {v: o.v}},
    h('p', {}, h('b', {}, face(o, n)), blind && many ? '' : o.t),
    h('button', {class: 'scr', 'aria-label': '播放' + face(o, n), onclick: () => tap(o.v)}, h('canvas'), icon(PLAY)),
    many && h('button', {class: 'pick', onclick: () => pick(o.v)}, '選這個'));
}
const fail = () => say('#sMsg', '這個聲音載入失敗，請再點一次。還是不行就重新整理。', true);
function tap(v) { if (mixer.on && mixer.pick === v) mixer.stop(); else Promise.resolve(mixer.choose(v)).catch(fail); }
function pick(v) {
  const i = cur(); tell(i, {pick: v, label: v === 'none' ? TAG.none : TAG[v] + '：' + i.o.find(o => o.v === v).t});
  const next = waitS()[0]; say('#sMsg', v === 'none' ? '好，我再找別的。' : blind ? `選好了，這是「${TAG[v]}」。` : next ? '選好了。' : '都選完了，到「送出」按一下就好。');
}
function marks() {
  if (!D.sound) return;
  if (at.tab === 'sound' && at.sound) {
    const i = cur(), p = i && picked(i), e = i ? state(i) : {};
    document.querySelectorAll('#cards .card').forEach(c => { const v = c.dataset.v, k = c.querySelector('.pick'), on = p === v; c.classList.toggle('on', on); c.classList.toggle('live', mixer.pick === v && mixer.on); if (k) { k.textContent = on ? '已選' : '選這個'; k.setAttribute('aria-pressed', on); } c.querySelector('path').setAttribute('d', mixer.on && mixer.pick === v ? STOP : PLAY); });
    $('#none').setAttribute('aria-pressed', p === 'none'); $('#want').setAttribute('aria-pressed', !!e.want); $('#want').textContent = e.want ? '想換掉（已記下）' : '想換掉這個聲音';
    for (const k of ['solo', 'war', 'far', 'loop']) $('#' + k).setAttribute('aria-pressed', mixer.opt[k]); $('#blind').setAttribute('aria-pressed', blind);
    $('#big').hidden = mixer.on || mixer.at > .05 && mixer.at < i.sec - .1; waves();
  }
  if (at.tab === 'look' && at.look) look.marks();
  if (at.tab === 'model' && at.model) modelMarks();
  if (at.tab === 'lines' && at.lines) lines.marks();
  if (at.tab === 'send') sendPage();
}
function waves() {
  const i = cur(); if (!i) return; const css = getComputedStyle(document.documentElement), f = mixer.on || mixer.at > .05 ? mixer.at / i.sec : -1;
  document.querySelectorAll('#cards .card').forEach(c => {
    const cv = c.querySelector('canvas'), o = i.o.find(x => x.v === c.dataset.v), W = cv.clientWidth, H = cv.clientHeight, r = devicePixelRatio || 1; if (!W || !o) return;
    if (cv.width !== Math.round(W * r) || cv.height !== Math.round(H * r)) { cv.width = Math.round(W * r); cv.height = Math.round(H * r); }
    const x = cv.getContext('2d'), n = o.w.length, s = W / n, me = mixer.pick === o.v; x.setTransform(r, 0, 0, r, 0, 0); x.clearRect(0, 0, W, H);
    x.fillStyle = css.getPropertyValue(o.v === 'old' && !blind ? '--old' : '--gold').trim();
    o.w.forEach((p, j) => { const a = Math.max(1, Math.sqrt(p) * H * .46); x.globalAlpha = f < 0 || !me ? .75 : j / n <= f ? 1 : .35; x.fillRect(j * s, H / 2 - a, Math.max(1, s - 1), a * 2); });
    x.globalAlpha = 1; if (f >= 0 && me) { x.fillStyle = '#fff'; x.fillRect(Math.min(1, f) * W, 0, 2, H); }
  });
  dial.draw();
}
function loop() { if (mixer.on) { waves(); requestAnimationFrame(loop); } }
const say = (q, t, bad) => { const e = $(q); e.textContent = t; e.className = bad ? 'msg bad' : 'msg'; };
const step = k => { const l = D.sound.items; go('sound', l[l.findIndex(i => i.id === at.sound) + k]?.id || ''); };

/* ── 模型：清單 ── */
const row = f => D.model.list.find(m => m.file === f);
function thumb(m) { const t = D.thumbs[m.file]; if (!t) return h('div', {class: 'th'}); const [i, cols, rows] = [t, D.thumbs.$[0], D.thumbs.$[1]]; return h('div', {class: 'th', style: `background-size:${cols * 100}% ${rows * 100}%;background-position:${(i - 1) % cols / Math.max(1, cols - 1) * 100}% ${Math.floor((i - 1) / cols) / Math.max(1, rows - 1) * 100}%`}); }
function modelCard(m, note) {
  const e = store.get('model', m.file), r = D.review.find(x => x.file === m.file), n = pins(m.file).length, v = r ? judged(r) : e.ok;
  const s = v === 'yes' ? '可以' : v === 'fix' ? '要改' : r ? '等您看' : '';
  return h('button', {class: 'cell' + (r && !v ? ' hot' : ''), onclick: () => go('model', m.file)}, thumb(m), h('b', {}, m.name), h('small', {}, note || (m.cat === 'land' ? m.group : D.model.gens[m.gen]?.split('・')[0] || '座機')), (s || n) ? h('em', {}, [s, n ? n + ' 則留言' : ''].filter(Boolean).join('　')) : null);
}
function modelList() {
  const box = show('modelList'), out = [], w = D.review;
  if (w.length) out.push(h('h2', {}, '等您看'), h('div', {class: 'grid'}, w.map(r => row(r.file) && modelCard(row(r.file), r.title))));
  if (D.model.list.length <= 12) {                     // 只放討論中的那幾台：不分類
    const l = D.model.list.filter(m => !w.some(r => r.file === m.file)); if (l.length) out.push(h('h2', {}, '同一組的其他樣子'), h('div', {class: 'grid'}, l.map(m => modelCard(m))));
    return box.replaceChildren(...out);
  }
  const cat = at.cat || 'leg';
  out.push(h('h2', {}, `全部模型　${D.model.list.length} 個`), h('div', {class: 'chips', role: 'group', 'aria-label': '分類'}, D.model.cats.map(([k, n]) => h('button', {'aria-pressed': k === cat, onclick: () => { at.cat = k; const x = $('#modelList .chips').scrollLeft; modelList(); $('#modelList .chips').scrollLeft = x; }}, n))));
  const l = D.model.list.filter(m => m.cat === cat);
  if (cat === 'land') for (const g of [...new Set(l.map(m => m.group))]) out.push(h('h3', {}, g), h('div', {class: 'grid'}, l.filter(m => m.group === g).map(m => modelCard(m))));
  else out.push(h('div', {class: 'grid'}, l.map(m => modelCard(m))));
  box.replaceChildren(...out);
}

/* ── 模型：一台 ── */
let spot = null, open = '';
async function modelOne() {
  const m = row(at.model); if (!m) return go('model'); show('modelOne'); const r = D.review.find(x => x.file === m.file);
  $('#mName').textContent = m.name; $('#mInfo').textContent = [m.cat === 'land' ? m.group : D.model.gens[m.gen]?.replace('・', '　'), m.role].filter(Boolean).join('　');
  $('#mSize').textContent = `寬 ${m.size[0]}、高 ${m.size[1]}、長 ${m.size[2]} 公尺　${m.tri.toLocaleString()} 個三角面`;
  $('#mAsk').hidden = !r; $('#mAsk').textContent = r ? r.title + '：' + r.ask : ''; $('#mNote').value = store.get('model', m.file).note || '';
  spot = null; open = ''; partBox(); $('#wait').hidden = false; $('#wait').textContent = '載入模型…'; $('#ab').hidden = !r?.tag; $('#pinLayer').replaceChildren();
  try {
    stage ??= make(); resize(); const ok = await stage.show(m.file, {tag: r?.tag, mate: opt.mate}); if (!ok || at.model !== m.file) return;
    stage.frame(true); $('#wait').hidden = true; const c = stage.cur.can;
    $('#turW').hidden = !c.tur; $('#armW').hidden = !c.arm; $('#walk').hidden = !c.walk; $('#spin').hidden = !c.spin; $('#mate').hidden = m.file === 'player'; paints();
    const acts = stage.cur.head.acts || []; $('#acts').hidden = !acts.length; $('#acts').replaceChildren(...acts.map(a => h('button', {onclick: () => stage.play(a)}, a.n)));
    $('#tur').value = 0; $('#arm').value = 0; opt.near = true; modelMarks(); if (!document.hidden) stage.start();
  } catch (e) { console.error(e); $('#wait').textContent = '模型載入失敗，請退回去再點一次。'; }
}
const opt = {near: true, mate: false};
function make(cv = $('#gl')) { const s = new Stage(cv, n => fetch(`m/${n}.bin`).then(r => { if (!r.ok) throw new Error(n); return r.arrayBuffer(); })); s.ontap = hit; s.onframe = place; return s; }
function resize() { if (stage && at.model) { const b = $('#stage'); stage.size(b.clientWidth, b.clientHeight, devicePixelRatio || 1); } }
function hit(x, y) { const p = stage.pick(x, y); open = ''; spot = p; if (p) stage.blink(p.key); partBox(); modelMarks(); }
function partBox() {
  const b = $('#part'); if (open) { const p = store.S.pins[open]; b.replaceChildren(h('b', {}, '留言：' + (p.part || '整台')), h('p', {}, p.text), h('div', {class: 'btns'}, h('button', {onclick: () => { store.put('pins', open, {gone: true}); open = ''; partBox(); }}, '刪掉這則'))); return; }
  if (!spot) return b.replaceChildren(h('p', {class: 'dim'}, '點一下模型，看是哪個部位，也可以在那裡留話。一指轉動，兩指縮放和移動。'));
  const n = spot.part?.n || '車體', t = h('input', {type: 'text', id: 'pinText', placeholder: '這裡要怎麼改', 'aria-label': '留言內容', autocomplete: 'off', enterkeyhint: 'done', onkeydown: e => e.key === 'Enter' && add()});
  const add = () => { const v = t.value.trim(); if (!v) return t.focus(); const w = stage.view, r = D.review.find(x => x.file === at.model); store.put('pins', 'p' + Date.now().toString(36), {file: at.model, name: row(at.model).name, tag: stage.useAlt ? r?.tag || '' : '', part: n, text: v, node: spot.node, p: spot.at, cam: [w.yaw, w.pitch, w.dist, w.x, w.y, w.z].map(q => +q.toFixed(3)), tur: [stage.cur.yaw, stage.cur.pitch]}); spot = null; partBox(); };
  b.replaceChildren(h('b', {}, n), spot.part?.hp ? h('small', {}, `耐久 ${spot.part.hp}`) : '', spot.part?.text ? h('p', {}, spot.part.text) : '', h('div', {class: 'add'}, t, h('button', {onclick: add}, '留話')));
}
/* 座機的塗裝：點了整台換色（只有新版的檔案帶著塗裝） */
function paints() {
  const l = stage.cur?.head.paints, b = $('#paints'); b.hidden = !l; if (!l) return; const m = stage.cur; m.worn ??= l[0].id;
  b.replaceChildren(...l.map(p => h('button', {'aria-pressed': String(p.id === m.worn), onclick: () => { m.worn = p.id; stage.paint(p); paints(); }}, p.n)));
}
function modelMarks() {
  const m = row(at.model), r = D.review.find(x => x.file === at.model), v = r ? judged(r) : store.get('model', at.model).ok || ''; if (!m) return;
  $('#yes').setAttribute('aria-pressed', v === 'yes'); $('#fix').setAttribute('aria-pressed', v === 'fix');
  $('#near').setAttribute('aria-pressed', opt.near); $('#game').setAttribute('aria-pressed', !opt.near); $('#mate').setAttribute('aria-pressed', opt.mate);
  $('#walk').setAttribute('aria-pressed', !!stage?.walk); $('#spin').setAttribute('aria-pressed', !!stage?.spin);
  $('#abOld').setAttribute('aria-pressed', !stage?.useAlt); $('#abNew').setAttribute('aria-pressed', !!stage?.useAlt);
  const l = pins(at.model);
  $('#pinList').replaceChildren(...l.map(([id, p], n) => h('button', {class: 'pin', 'aria-pressed': id === open, onclick: () => visit(id)}, h('i', {}, n + 1), h('span', {}, h('b', {}, p.part), p.text))));
  $('#pinLayer').replaceChildren(...l.map(([id], n) => h('button', {data: {id}, 'aria-label': `第 ${n + 1} 則留言`, onclick: () => visit(id)}, n + 1)));
  if (stage) stage.dirty = true;
}
function visit(id) { const p = store.S.pins[id], w = stage.view; stage.swap(!!p.tag); [w.yaw, w.pitch, w.dist, w.x, w.y, w.z] = p.cam; stage.turn_to(...(p.tur || [0, 0])); spot = null; open = id; partBox(); modelMarks(); }
function place() { document.querySelectorAll('#pinLayer button').forEach(b => { const p = store.S.pins[b.dataset.id], s = p && (!!p.tag === stage.useAlt) && stage.spot(p.node, p.p); b.hidden = !s || s.back; if (s) { b.style.left = s.x * 100 + '%'; b.style.top = s.y * 100 + '%'; } }); }
function judge(v) { const m = row(at.model), r = D.review.find(x => x.file === at.model), now = r ? judged(r) : store.get('model', at.model).ok; store.put('model', at.model, {rev: r?.rev || 0, ok: now === v ? '' : v, name: m.name, title: r?.title || ''}); }
const stepM = k => { const m = row(at.model), l = D.review.some(r => r.file === m.file) && !at.cat ? D.review.map(r => row(r.file)) : D.model.list.filter(x => x.cat === m.cat), n = l.indexOf(m) + k; if (l[n]) go('model', l[n].file); };

/* ── 送出 ── */
function told() {
  const s = [], l = [], m = [], t = [];
  for (const [k, , e] of news()) {
    if (k === 'sound') { if (e.pick || e.want || e.note) s.push(`${e.name || ''}：${e.pick ? e.label : e.want ? '想換掉' : '備註'}${e.note ? '（' + e.note + '）' : ''}`); }
    else if (k === 'look') { const x = look.text(e); if (x) l.push(x); }
    else if (k === 'lines') { const x = lines.text(e); if (x) t.push(x); }
    else if (k === 'model') { if (e.ok || e.note) m.push(`${e.name || ''}：${e.ok === 'yes' ? '可以' : e.ok === 'fix' ? '要改' : '備註'}${e.note ? '（' + e.note + '）' : ''}`); }
    else if (!e.gone) m.push(`${e.name || ''} 的${e.part || ''}：${e.text}`);
  }
  return [['聲音', s], ['畫面', l], ['模型', m], ['台詞', t]].filter(q => q[1].length);
}
const report = () => told().map(([t, l]) => t + '\n' + l.join('\n')).join('\n\n'), count = () => told().reduce((n, q) => n + q[1].length, 0);
function sendPage() {
  const box = show('send'), n = count(), left = [['聲音', 'sound', waitS()], ['畫面', 'look', look.wait()], ['模型', 'model', waitM()], ['台詞', 'lines', lines.wait()]].flatMap(([t, k, l]) => l.map(i => h('button', {onclick: () => go(k, i.id ?? i.file)}, `${t}：${i.name ?? i.title}`)));
  $('#sendSum').textContent = n ? `這次有 ${n} 項要送出。` : '還沒有新的選擇或留言。';
  $('#sendRest').textContent = left.length ? `還有 ${left.length} 項沒看，點一下直接過去。沒看完也可以先送。` : ''; $('#sendLeft').replaceChildren(...left);
  $('#sendList').replaceChildren(...told().map(([t, l]) => h('section', {}, h('h3', {}, t), h('ul', {}, l.map(q => h('li', {}, q))))));
  $('#go').disabled = !n; $('#copy').disabled = !n;
  $('#saved').textContent = store.state === 'ok' ? '每選一個就自動存好，關掉再回來會接著選。' : store.state === 'local' ? '現在只存在這支手機。請按「複製結果」，貼回對話給我。' : '';
}

/* ── 開始 ── */
function wire() {
  document.querySelectorAll('#tabs button').forEach(b => b.onclick = () => go(b.dataset.t, b.dataset.t === at.tab || b.dataset.t === 'send' ? '' : at[b.dataset.t]));
  $('#sBack').onclick = () => go('sound'); $('#mBack').onclick = () => go('model');
  look = new Look({$, h, store, go, say, items: D.look}); lines = new Lines({$, h, store, go, say, data: D.lines}); mixer = new Mixer($('#video')); let was = false; mixer.onchange = () => { marks(); if (mixer.on && !was) requestAnimationFrame(loop); was = mixer.on; };
  dial = new Bar($('#sBar'), {get sec() { return cur().sec; }, get at() { return mixer.at; }, get on() { return mixer.on; }, play: s => mixer.play(s).catch(fail), stop: () => mixer.stop(), show: s => mixer.show(s)});
  const press = () => { if (mixer.on) mixer.stop(); else mixer.play().catch(fail); }; $('#big').onclick = press; $('#video').onclick = press;
  for (const k of ['solo', 'war', 'far', 'loop']) $('#' + k).onclick = () => mixer.toggle(k).catch(fail);
  $('#blind').onclick = () => { blind = !blind; soundOne(); }; $('#none').onclick = () => pick('none');
  $('#want').onclick = () => { const i = cur(); tell(i, {want: !state(i).want}); };
  $('#sNote').onchange = e => { const i = cur(); if (i) tell(i, {note: e.target.value.trim()}); };
  $('#sPrev').onclick = () => step(-1); $('#sNext').onclick = () => step(1); $('#mPrev').onclick = () => stepM(-1); $('#mNext').onclick = () => stepM(1);
  $('#near').onclick = () => { opt.near = true; stage.frame(true); modelMarks(); }; $('#game').onclick = () => { opt.near = false; stage.frame(false); modelMarks(); };
  $('#mate').onclick = async () => { opt.mate = !opt.mate; const [y, p] = [stage.cur.yaw, stage.cur.pitch], alt = stage.useAlt; await stage.show(at.model, {tag: D.review.find(r => r.file === at.model)?.tag, mate: opt.mate}); stage.swap(alt); stage.turn_to(y, p); stage.frame(opt.near); modelMarks(); };
  $('#walk').onclick = () => { stage.walk = !stage.walk; modelMarks(); }; $('#spin').onclick = () => { stage.spin = !stage.spin; modelMarks(); };
  $('#tur').oninput = e => stage.turn_to(-e.target.value * Math.PI / 180, null); $('#arm').oninput = e => stage.turn_to(null, e.target.value * Math.PI / 180);
  $('#abOld').onclick = () => { stage.swap(false); paints(); modelMarks(); }; $('#abNew').onclick = () => { stage.swap(true); paints(); modelMarks(); };
  $('#yes').onclick = () => judge('yes'); $('#fix').onclick = () => judge('fix');
  $('#mNote').onchange = e => store.put('model', at.model, {note: e.target.value.trim(), name: row(at.model).name});
  $('#go').onclick = async () => { const t = report(), n = count(); say('#sendMsg', '送出中…'); try { await store.submit(t, n); say('#sendMsg', '已送出。回到對話跟我說「選好了」，我就照您選的做。'); } catch { say('#sendMsg', '這裡沒辦法直接送出。請按「複製結果」，貼回對話給我。', true); } };
  $('#copy').onclick = async () => { try { await navigator.clipboard.writeText(report()); say('#sendMsg', '已複製，貼回對話給我就可以。'); } catch { say('#sendMsg', '這裡不能複製，請改按「送出」。', true); } };
  document.addEventListener('visibilitychange', () => { if (document.hidden) { leave(); mixer.stop(); look.stop(); stage?.stop(); } else if (at.tab === 'model' && at.model) stage?.start(); });
  new ResizeObserver(resize).observe($('#stage')); new ResizeObserver(() => at.tab === 'sound' && at.sound && waves()).observe($('#cards'));
}
async function start(old) {
  if (start.done) return; start.done = true;
  try { Object.assign(at, JSON.parse(localStorage.getItem('abendrot-workbench-at') || '{}')); } catch {}
  if (old?.tab) Object.assign(at, old);
  try {
    const j = u => fetch(u).then(r => { if (!r.ok) throw new Error(u); return r.json(); });
    [D.sound, D.model, D.thumbs, D.look, D.review, D.lines] = await Promise.all([j('data.json'), j('m/models.json'), j('thumbs.json'), j('look.json'), j('review.json'), j('lines.json')]);
  } catch { $('#boot').textContent = '資料載入失敗，請重新整理。'; return; }
  if (!has(at.tab) || at.tab === 'model' && at.model && !row(at.model)) { at.tab = ['model', 'sound', 'look', 'lines', 'send'].find(has); at.model = ''; }
  $('#boot').remove(); wire(); bar(); paint(); store.link();
}
window.workbench = {at, D, store, go, get stage() { return stage; }, get mixer() { return mixer; }, get look() { return look; }, get lines() { return lines; }, make};
window.claude?.hot?.snapshot(() => ({tab: at.tab, sound: at.sound, look: at.look, model: at.model, lines: at.lines, cat: at.cat}));
window.claude?.hot?.ready ? window.claude.hot.ready(start) : start({});
