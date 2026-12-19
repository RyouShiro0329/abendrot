/* ================= 1～4 人連線合作（主人 2026-12-18：參考零號病例即時版的做法） =================
   傳輸：net.js（照搬零號病例即時版）＝Firebase 開房＋WebRTC 手機直連，連不上改 Firebase 轉送；網址加 ?net=bc 改用 BroadcastChannel（同一個瀏覽器的分頁互連，測試用）
   房主說了算：敵人 AI、任務、區域連動、砲擊與空襲由隊長（房主）的手機計算，每秒 12 次把敵人位置送給隊員
   隊員：自己的移動、瞄準、開火在自己手機上算（手感不延遲）；打中敵人時把傷害送給隊長結算（自己畫面先扣血，打掉部位與擊毀以隊長為準）
   敵人打隊員：隊長的畫面上每位隊員都有一台「代理座機」，敵人照最近的人開火；打中代理座機時把命中送給那位隊員，由他自己算裝甲與損傷
   別人的砲彈：只畫出來（gh＝ghost），會打壞樹籬、房子，但不傷機體；傷害一律由開火的人或隊長算
   出擊：隊長按出擊時送出亂數種子，所有人用同一個種子產生敵人配置，敵人編號（nid）才會一樣 */
import { openNet } from './net.js';

export const MP = { on: false, host: false, client: false, net: null, R: new Map(), roster: [], applying: false, seed: 0, field: false, sel: null, NID: new Map(), nidN: 0, mod: null, msg: '', busy: false };
let H = null;
export function initMP(h) { H = h; }
const MAXP = 4, RATE = 1 / 12, SRATE = 1 / 15;
const testNet = /[?&]net=bc\b/.test(location.search);
const r2 = x => Math.round(x * 100) / 100, r3 = x => Math.round(x * 1000) / 1000;
const V3 = a => a ? [r2(a.x), r2(a.y), r2(a.z)] : null;
const $ = s => document.querySelector(s);

/* ---------- 名稱：隊長機、2 號機…（依加入順序） ---------- */
const SLOTN = ['隊長機', '2 號機', '3 號機', '4 號機'];
export function slotOf(id) { const i = MP.roster.findIndex(x => x.id === id); return i < 0 ? 0 : i; }
export const nameOf = id => SLOTN[slotOf(id)] || '隊員';
export const meName = () => MP.net ? nameOf(MP.net.me) : '';

/* ---------- 亂數種子：出擊時所有人用同一個種子產生敵人 ---------- */
export function seeded(seed, fn) {
  const R0 = Math.random; let s = seed >>> 0 || 1;
  Math.random = () => { s = (s + 0x6D2B79F5) >>> 0; let t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  try { return fn(); } finally { Math.random = R0; }
}

/* ---------- 敵人編號 ---------- */
export function reg(M) { M.nid = MP.nidN++; MP.NID.set(M.nid, M); }
export function resetIds() { MP.nidN = 0; MP.NID.clear(); }
const byNid = n => MP.NID.get(n);

/* ---------- 機體參照（傳到別台手機時用）：['f',敵人編號] 或 ['p',玩家連線編號] ---------- */
function ref(M) {
  if (!M) return null; const P = H.P();
  if (M === P) return ['p', MP.net.me];
  if (M.remote) return ['p', M.peer];
  if (M.nid != null) return ['f', M.nid];
  return null;
}
function deref(r) {
  if (!r) return null;
  if (r[0] === 'f') return byNid(r[1]) || null;
  if (r[1] === MP.net.me) return H.P();
  const R = MP.R.get(r[1]); return R ? R.M : null;
}
const partRef = p => p && p.mech ? [ref(p.mech), p.key] : null;
const dePart = a => { if (!a) return null; const M = deref(a[0]); return M && M.parts[a[1]] || null; };

/* ---------- 代理座機（別人的座機在我的畫面上） ---------- */
export const mechs = () => [...MP.R.values()].filter(R => R.M).map(R => R.M);
export const alivePl = P0 => [P0, ...mechs()].filter(M => M && M.alive && !M.gone);
export function tgt(M, P0) {   // 敵人挑目標：最近的活著的玩家；原本的目標還在 1.25 倍距離內就不換
  const c = alivePl(P0); if (!c.length) return P0;
  let best = null, bd = 1e9; for (const X of c) { const d = X.pos.distanceTo(M.pos); if (d < bd) { bd = d; best = X; } }
  const o = M.mpT; if (o && c.includes(o) && o.pos.distanceTo(M.pos) < bd * 1.25) return o;
  M.mpT = best; return best;
}
export const rndPl = P0 => { const c = alivePl(P0); return c.length ? c[Math.random() * c.length | 0] : P0; };
function mkProxy(id, mod, x, z, yaw) {
  const M = H.mkPlayer(mod, x, z, yaw); M.remote = true; M.peer = id; M.grace = H.now() + 8;
  const tag = document.createElement('div'); tag.className = 'mpt'; tag.hidden = true; tag.textContent = nameOf(id); $('#app').append(tag);
  MP.R.set(id, { id, M, tag, s: null, mod }); return M;
}
function dropProxy(id) { const R = MP.R.get(id); if (!R) return; if (R.M) { R.M.gone = true; H.drop(R.M); } R.tag.remove(); MP.R.delete(id); }
export function clearProxies() { for (const id of [...MP.R.keys()]) dropProxy(id); }

/* ---------- 開房、加入 ---------- */
function bind(net) {
  MP.net = net; MP.on = true;
  net.on('peers', list => {
    // 名單照連線先後：房主第一個，其他照加入順序（房主收到「報到」時決定）
    if (MP.host) { const ids = new Set(list.map(x => x.id)); MP.roster = MP.roster.filter(x => ids.has(x.id)); hostRoster(); }
    ui();
  });
  net.on('link', () => ui());
  net.on('leave', id => {
    if (MP.client && id === net.hostId) { hostGone(); return; }
    if (MP.host) { MP.roster = MP.roster.filter(x => x.id !== id); hostRoster(); }
    if (MP.R.has(id)) { H.banner(nameOf(id) + ' 離線'); dropProxy(id); }
    ui();
  });
  net.on('msg', (from, o) => { try { onMsg(from, o); } catch (e) { console.error(e); } });
}
function hostRoster() {
  if (!MP.roster.length || MP.roster[0].id !== MP.net.me) MP.roster = [{ id: MP.net.me, mod: H.mod() }, ...MP.roster.filter(x => x.id !== MP.net.me)];
  MP.roster[0].mod = H.mod(); MP.roster[0].rank = H.rank();
  MP.net.bcast({ t: 'ros', r: MP.roster.map(x => ({ id: x.id, mod: x.mod, rank:x.rank, ready:!!x.ready })) });
  for (const R of MP.R.values()) R.tag.textContent = nameOf(R.id);
  ui();
}
export async function openRoom() {
  if (MP.busy || MP.on) return; MP.busy = true; MP.msg = '開房中…'; ui();
  try {
    for (let i = 0; i < 4; i++) {
      const code = String(1000 + Math.random() * 9000 | 0);
      try { const net = await openNet({ code, host: true, name: 'host', test: testNet }); MP.host = true; MP.client = false; bind(net); MP.roster = []; hostRoster(); MP.msg = ''; break; }
      catch (e) { if (e.message !== 'busy') throw e; }
    }
    if (!MP.on) MP.msg = '房號都被占用，請再按一次。';
  } catch (e) { console.error(e); MP.msg = noNet(e); }
  MP.busy = false; ui();
}
export async function joinRoom(code) {
  if (MP.busy || MP.on) return; if (!/^\d{4}$/.test(code)) { MP.msg = '請輸入四位數字的房號。'; ui(); return; }
  MP.busy = true; MP.msg = '連線中…'; ui();
  try { const net = await openNet({ code, host: false, name: 'crew', test: testNet }); MP.client = true; MP.host = false; bind(net); MP.msg = '找到房間，等待隊長回應…'; hello(); }
  catch (e) { console.error(e); MP.msg = e.message === 'nohost' ? '找不到這個房間，請確認房號。' : noNet(e); }
  MP.busy = false; ui();
}
const noNet = () => '無法連線，請稍後再試。';
function hello() {   // 隊員報到：直連或轉送接通前送出的會丟掉，所以每秒補送到隊長回應為止
  if (!MP.client) return; const n = MP.net; if (!n || MP.ok) return;
  if (n.hostId) n.send(n.hostId, { t: 'hi', rank:H.rank(), mod: H.mod() });
  setTimeout(hello, 1000);
}
export async function leaveRoom() {
  const n = MP.net; if (!n) return;
  if (MP.field) H.endField({ fail: '離開房間' }, true);
  clearProxies(); Object.assign(MP, { on: false, host: false, client: false, net: null, roster: [], ok: false, field: false, sel: null, msg: '' });
  try { await n.close(); } catch (e) { }
  H.hqUI(); ui();
}
function hostGone() {
  const was = MP.field; clearProxies(); const n = MP.net;
  Object.assign(MP, { on: false, host: false, client: false, net: null, roster: [], ok: false, field: false, sel: null, msg: '隊長離線，房間已關閉。' });
  try { n.close(); } catch (e) { }
  if (was) H.endField({ fail: '隊長離線' }, false);
  H.hqUI(); ui();
}

/* ---------- 隊長選的地圖、任務、登陸點同步給隊員 ---------- */
export function selChanged() { if (MP.host && MP.net) MP.net.bcast({ t: 'sel', s: H.getSel() }); }

/* ---------- 出擊 ---------- */
export function hostGo() {   // 隊長按出擊：送出種子與名單，自己也用同一個種子
  MP.seed = (Math.random() * 2 ** 31) | 0;
  const d = { t: 'go', seed: MP.seed, mir: Math.random() < .5 ? 1 : -1, s: H.getSel(), r: MP.roster.map(x => ({ id: x.id, mod: x.mod, rank:x.rank, ready:!!x.ready })) };
  for(const x of d.r)x.ready=false; MP.roster = d.r; MP.net.bcast(d); return d;
}
// 隊員間隔 10 公尺：登陸艇寬 5.6 公尺，並排搶灘時船與船之間留 4 公尺（主人 2026-12-19 要幾個人就幾艘登陸艇）
export const slotPos = (x, z, i) => [x + [0, 10, -10, 20][i], z];
export function startField(p0) {   // 出擊後（reset 完成）建立隊友的代理座機
  MP.field = true; clearProxies(); const P = H.P();
  MP.roster.forEach((x, i) => { if (x.id === MP.net.me) return; const [px, pz] = slotPos(p0[0], p0[1], i); mkProxy(x.id, x.mod, px, pz, P.yaw); });
  MP.sendT = 0; MP.snapT = 0; MP.hpT = 0; MP.last = new Map(); MP.dirty = new Set();
}
export function stopField() { MP.field = false; clearProxies(); }

/* ---------- 每一格 ---------- */
export function step(dt) {
  if (!MP.on || !MP.field) return;
  const P = H.P(), n = MP.net;
  MP.sendT -= dt;
  if (MP.sendT <= 0 && P) {
    MP.sendT = SRATE; MP.hpT -= SRATE;
    const s = { t: 'st', x: r2(P.pos.x), y: r2(P.pos.y), z: r2(P.pos.z), yw: r3(P.yaw), ty: r3(P.ty), pt: r3(P.pitch), vx: r2(P.vel.x), vz: r2(P.vel.z), al: P.alive ? 1 : 0, rc: r2(P.recoil || 0) };
    if (MP.hpT <= 0) { MP.hpT = .4; const h = {}; for (const k in P.parts) h[k] = Math.round(P.parts[k].alive ? Math.max(1, P.parts[k].hp) : 0); s.hp = h; }
    if (MP.host) { s.w = n.me; n.bcast(s, true); } else if (n.hostId) n.send(n.hostId, s, true);
  }
  // 代理座機：平滑移到收到的位置
  const k = Math.min(1, dt * 10);
  for (const R of MP.R.values()) {
    const M = R.M, s = R.s; if (!M || !s) continue;
    M.pos.x += (s.x - M.pos.x) * k; M.pos.z += (s.z - M.pos.z) * k;
    if (Math.hypot(s.x - M.pos.x, s.z - M.pos.z) > 12) { M.pos.x = s.x; M.pos.z = s.z; }
    M.vel.set(s.vx, 0, s.vz); M.yaw = lerpA(M.yaw, s.yw, k); M.ty = lerpA(M.ty, s.ty, k); M.pitch += (s.pt - M.pitch) * k;
    if (s.rc > M.recoil + .2) M.recoil = s.rc;
  }
  if (MP.host) {
    MP.snapT -= dt; if (MP.snapT <= 0) { MP.snapT = RATE; snap(); }
    MP.phT = (MP.phT || 0) - dt; if (MP.phT <= 0 && MP.dirty.size) { MP.phT = .2; sendHP(); }
  }
}
export function tags() {   // 隊友頭上的名牌
  if (!MP.field) return;
  for (const R of MP.R.values()) {
    const M = R.M; if (!M || !M.root.visible) { R.tag.hidden = true; continue; }
    const q = M.pos.clone(); q.y += 4.2; const [x, y, ok] = H.proj2(q);
    R.tag.hidden = !ok; if (ok) { R.tag.style.transform = `translate(${x | 0}px,${y | 0}px) translate(-50%,-100%)`; R.tag.classList.toggle('dead', !M.alive); }
  }
}
const lerpA = (a, b, k) => a + Math.atan2(Math.sin(b - a), Math.cos(b - a)) * k;

/* ---------- 隊長：敵人快照 ---------- */
function snap() {
  const L = MP.last, now = H.now(), full = !(MP.fullT > now);
  if (full) MP.fullT = now + 1.5;
  const e = [];
  for (const M of H.foes()) {
    if (!M.alive || M.nid == null) continue;
    const a = [M.nid, r2(M.pos.x), r2(M.pos.y), r2(M.pos.z), r3(M.yaw), r3(M.ty || 0), r3(M.pitch || 0), r2(M.vel ? M.vel.x : 0), r2(M.vel ? M.vel.z : 0)];
    // 等級一機動部隊（mobile.js）：飛行高度、報喪人雲梯、輓歌發射框
    if (M.kind == 'm') a.push(r2(M.bodyH), r2(M.up || 0), r2(M.rka || 0));
    const o = L.get(M.nid);
    if (!full && o && (o[10] || 0) == (a[10] || 0) && (o[11] || 0) == (a[11] || 0) && Math.abs(o[1] - a[1]) + Math.abs(o[3] - a[3]) < .03 && Math.abs(o[4] - a[4]) + Math.abs(o[5] - a[5]) + Math.abs(o[6] - a[6]) < .01 && Math.abs(o[7]) + Math.abs(o[8]) < .01) continue;
    L.set(M.nid, a); e.push(a);
  }
  const gs = H.groups().map(g => g.state == 'fight' ? 1 : 0).join('');
  MP.net.bcast({ t: 'es', e, gs }, true);
}
export function dirty(M) { if (MP.host && MP.field && M.nid != null) MP.dirty.add(M); }
function sendHP() {
  const a = [];
  for (const M of MP.dirty) { const h = {}; for (const k in M.parts) h[k] = Math.round(M.parts[k].hp); a.push([M.nid, h]); }
  MP.dirty.clear(); MP.net.bcast({ t: 'ph', a });
}
/* ---------- 隊員：套用敵人快照 ---------- */
export function clientFoes(dt) {
  const k = Math.min(1, dt * 8);
  for (const M of H.foes()) {
    const s = M.mpS; if (!s || !M.alive) continue;
    M.pos.x += (s[1] - M.pos.x) * k; M.pos.z += (s[3] - M.pos.z) * k; M.pos.y = s[2];
    if (Math.hypot(s[1] - M.pos.x, s[3] - M.pos.z) > 15) { M.pos.x = s[1]; M.pos.z = s[3]; }
    M.yaw = lerpA(M.yaw, s[4], k); M.ty = lerpA(M.ty || 0, s[5], k); M.pitch = (M.pitch || 0) + (s[6] - (M.pitch || 0)) * k;
    if (M.vel) M.vel.set(s[7], 0, s[8]);
    if (s.length > 9) { M.bodyH += (s[9] - M.bodyH) * k; if (M.anim && M.sp.mode == 'obs') { M.up = s[10]; M.anim(2 + 8 * M.up); } if (M.rkF) for (const g of M.rkF) g.rotation.x = -(.15 + .5 * s[11]); if (M.propM) M.propM.rotation.z += dt * 40; if (M.rotG) { M.rotG[0].rotation.y += dt * 20; M.rotG[1].rotation.y -= dt * 20; } }
  }
}

/* ---------- 開火畫面同步 ---------- */
// 自己（或隊長的敵人）開了一槍：送給別人畫出來
export function shot(M, from, d, spd, o) {
  if (!MP.field || MP.applying) return; const P = H.P();
  if (M === P) { const m = { t: 'fs', w: ref(M), f: V3(from), d: [r3(d.x), r3(d.y), r3(d.z)], s: spd, o: { big: o && o.big ? 1 : 0, nm: o && o.nm ? 1 : 0 } }; fwd(m); }
  else if (MP.host && (!M || M.nid != null)) MP.net.bcast({ t: 'fs', w: ref(M), f: V3(from), d: [r3(d.x), r3(d.y), r3(d.z)], s: spd, o: { big: o && o.big ? 1 : 0, nm: o && o.nm ? 1 : 0 } });
}
export function rocket(r) {
  if (!MP.field || MP.applying) return; const P = H.P(), M = r.M;
  const o = {}; for (const k of ['big', 'sr', 'sd', 'str', 'he']) if (r[k] != null) o[k] = r[k];
  if (r.mark) o.mark = V3(r.mark); if (r.home) o.home = partRef(r.home);
  const m = { t: 'fr', w: ref(M), p: V3(r.p), v: V3(r.v), o };
  if (M === P) fwd(m); else if (MP.host && (!M || M.nid != null)) MP.net.bcast(m);
}
function fwd(m) { const n = MP.net; if (MP.host) n.bcast(m); else if (n.hostId) n.send(n.hostId, m); }

/* ---------- 傷害 ---------- */
// 隊員打中敵人：送給隊長結算（自己畫面先扣血）
export function hurtFoe(p, pen, dmg, nv, dir, at, big) { MP.net.send(MP.net.hostId, { t: 'dm', n: p.mech.nid, k: p.key, pen, dmg: r2(dmg), nv: V3(nv), d: V3(dir), at: V3(at), big: big ? 1 : 0 }); }
export function splFoe(T, at, R, dmg, skip) { MP.net.send(MP.net.hostId, { t: 'sp', n: T.nid, at: V3(at), R, dmg: r2(dmg), sk: skip ? skip.key : null }); }
// 隊長：敵人打中隊員的代理座機 → 送給那位隊員
export function hitRemote(M, p, pen, dmg, nv, dir, at, big) { MP.net.send(M.peer, { t: 'hit', k: p.key, pen, dmg: r2(dmg), nv: V3(nv), d: V3(dir), at: V3(at), big: big ? 1 : 0 }); }
export function splRemote(M, at, R, dmg) { MP.net.send(M.peer, { t: 'spl', at: V3(at), R, dmg: r2(dmg) }); }
// 隊長：打掉部位、擊毀
export function pb(p, dir) { if (MP.host && MP.field && !MP.applying && p.mech.nid != null) MP.net.bcast({ t: 'pb', n: p.mech.nid, k: p.key, d: V3(dir) }); }
export function kl(M, ammo, self) { if (MP.host && MP.field && !MP.applying && M.nid != null) MP.net.bcast({ t: 'kl', n: M.nid, am: ammo ? 1 : 0, z: M.kind == 'z' ? 1 : 0, sf: self ? 1 : 0 }); }
export function raid(g, gi) { if (MP.host && MP.field) MP.net.bcast({ t: 'rg', g, gi }); }
// 隊長結束這次出擊（撤離或座機被擊毀後返回基地）
export function hostEnd(m) { if (MP.host && MP.field) MP.net.bcast({ t: 'end', done: m.done ? 1 : 0, fail: m.fail || '' }); }
export const hostDown = () => { const R = MP.net && MP.R.get(MP.net.hostId); return !!(R && R.M && !R.M.alive); };
export function ev() { if (MP.client && MP.net && MP.net.hostId) MP.net.send(MP.net.hostId, { t: 'ev' }); }
export function bye() { if (MP.client && MP.field && MP.net && MP.net.hostId) MP.net.send(MP.net.hostId, { t: 'bye' }); }

/* ---------- 收訊 ---------- */
function apply(fn) { MP.applying = true; try { fn(); } finally { MP.applying = false; } }
function onMsg(from, o) {
  const n = MP.net, v = H.v;
  switch (o.t) {
    case 'supportReq':
      if(MP.field&&MP.host&&o.seed===MP.seed&&MP.roster.some(r=>r.id===from))H.requestSupport(from,o.o)
      return
    case 'supportEvent':
      if(MP.field&&MP.client&&from===n.hostId&&o.seed===MP.seed)H.applySupport(o.event)
      return
    case 'hi':   // 隊長收到隊員報到
      if (!MP.host) return;
      if (MP.field) { n.send(from, { t: 'no', why: '隊長已經在作戰中，等這場結束再加入。' }); return; }
      if (!MP.roster.some(x => x.id === from)) { if (MP.roster.length >= MAXP) { n.send(from, { t: 'no', why: '房間已滿（最多 4 人）。' }); return; } MP.roster.push({ id: from, mod: o.mod, rank:crewRank(o.rank) }); }
      else MP.roster.find(x => x.id === from).mod = o.mod;
      hostRoster(); n.send(from, { t: 'sel', s: H.getSel() }); return;
    case 'no': if (MP.client) { MP.msg = o.why; leaveRoom().then(() => { MP.msg = o.why; ui(); }); } return;
    case 'ros': if (MP.client) { MP.ok = true; MP.roster = o.r; if (MP.msg.startsWith('找到房間')) MP.msg = ''; for (const R of MP.R.values()) R.tag.textContent = nameOf(R.id); ui(); } return;
    case 'ready': {
      if (!MP.host || MP.field) return;
      const x=MP.roster.find(x=>x.id===from);
      if(x){x.ready=o.ready===true;hostRoster()}
      return;
    }
    case 'mod': if (MP.host) { const x = MP.roster.find(x => x.id === from); if (x) { x.mod = o.mod; x.rank=crewRank(o.rank); x.ready=false; hostRoster(); } } return;
    case 'sel': if (MP.client) { MP.sel = o.s; H.setSel(o.s); ui(); } return;
    case 'go': if (MP.client) { MP.roster = o.r; MP.seed = o.seed; H.clientGo(o); } return;
    case 'st': {
      const w = MP.host ? from : o.w; if (w === n.me) return;
      if (MP.host) { o.w = from; n.bcast(o, true, from); }
      const R = MP.R.get(w); if (!R || !R.M) return; R.s = o;
      if (o.hp) apply(() => { for (const k in o.hp) { const p = R.M.parts[k]; if (!p) continue; p.hp = o.hp[k]; if (o.hp[k] <= 0 && p.alive) H.breakPart(p, v(0, 1, 0), true); } });
      if (!o.al && R.M.alive) apply(() => H.kill(R.M, false));
      return;
    }
    case 'fs': {
      if (MP.host && from !== n.me) n.bcast(o, false, from);
      const M = deref(o.w); if (M === H.P()) return;
      if (M && M.nid != null && o.o.big) M.recoil = Math.max(M.recoil || 0, 1.2);
      apply(() => H.ghostShot(M, v(...o.f), v(...o.d), o.s, o.o)); return;
    }
    case 'fr': {
      if (MP.host && from !== n.me) n.bcast(o, false, from);
      const M = deref(o.w); if (M && M === H.P()) return;
      const x = { ...o.o }; if (x.mark) x.mark = v(...x.mark); if (x.home) x.home = dePart(x.home); if (!x.home) delete x.home;
      apply(() => H.ghostRocket(M, v(...o.p), v(...o.v), x)); return;
    }
    case 'dm': { if (!MP.host) return; const M = byNid(o.n); if (!M || !M.alive || !M.parts[o.k]) return; H.hurtFrom(M.parts[o.k], o.pen, o.dmg, v(...o.nv), v(...o.d), v(...o.at), !!o.big); dirty(M); return; }
    case 'sp': { if (!MP.host) return; const M = byNid(o.n); if (!M || !M.alive) return; H.splash(M, v(...o.at), o.R, o.dmg, o.sk ? M.parts[o.sk] : null); dirty(M); return; }
    case 'hit': { const P = H.P(); if (!P || !P.alive || !P.parts[o.k]) return; H.hurtMe(P.parts[o.k], o.pen, o.dmg, v(...o.nv), v(...o.d), v(...o.at), !!o.big); return; }
    case 'spl': { const P = H.P(); if (!P || !P.alive) return; H.splash(P, v(...o.at), o.R, o.dmg); return; }
    case 'es': {
      if (!MP.client) return;
      for (const a of o.e) { const M = byNid(a[0]); if (M) { if (!M.mpS) { M.pos.set(a[1], a[2], a[3]); } M.mpS = a; } }
      const G = H.groups(); for (let i = 0; i < G.length && i < o.gs.length; i++) { const f = o.gs[i] === '1'; if (f && G[i].state != 'fight') G[i].state = 'fight'; else if (!f && G[i].state == 'fight') G[i].state = 'patrol'; }
      return;
    }
    case 'ph': { if (!MP.client) return; for (const [nid, h] of o.a) { const M = byNid(nid); if (!M) continue; for (const k in h) if (M.parts[k] && M.parts[k].alive) M.parts[k].hp = h[k]; } H.dia(); return; }
    case 'pb': { if (!MP.client) return; const M = byNid(o.n); const p = M && M.parts[o.k]; if (p && p.alive) apply(() => H.breakPart(p, v(...o.d))); return; }
    case 'kl': { if (!MP.client) return; const M = byNid(o.n); if (M && M.alive) apply(() => o.z ? H.zDie(M, !!o.sf) : H.kill(M, !!o.am)); return; }
    case 'rg': { if (!MP.client) return; apply(() => H.raid(o.g, o.gi)); return; }
    case 'end': { if (!MP.client || !MP.field) return; H.endField({ done: !!o.done, fail: o.fail }, false); return; }
    case 'ev': { if (!MP.host || !MP.field) return; const P = H.P(); if (P && P.alive) return; H.banner(nameOf(from) + ' 撤離，全隊返回'); H.rest0(); return; }
    case 'bye': { if (!MP.host) return; if (MP.R.has(from)) { H.banner(nameOf(from) + ' 撤離'); dropProxy(from); } return; }
  }
}
export function modChanged() { if (MP.client && MP.net && MP.net.hostId) MP.net.send(MP.net.hostId, { t: 'mod', rank:H.rank(), mod: H.mod() }); else if (MP.host) hostRoster(); }

/* ---------- 基地「連線合作」頁 ---------- */
let code = '';
export function ui() {
  const el = $('#hqr'); if (!el) return; H && H.goBtn && H.goBtn();
  const n = MP.net;
  el.classList.toggle('assembled',MP.on);
  el.innerHTML = '<header><button id="roomBack">返回基地</button><h2>聯合作戰指揮室</h2><span></span></header>';
  el.querySelector('#roomBack').onclick=()=>$('#hqn [data-h=mp]').click();
  const head=el.querySelector('header span');
  if (!MP.on) {
    head.textContent='小隊編制　1 – 4 人';
    el.insertAdjacentHTML('beforeend',`
    <div class="createRoom"><small>01　／　隊長</small><h3>建立小隊</h3>
      <p>選擇作戰任務，率領小隊出擊。</p>
      <button class="primary" id="mpo" ${MP.busy?'disabled':''}>建立房間</button>
      <p role="status">${esc(MP.msg)}</p>
    </div>
    <div class="joinRoom"><small>02　／　輸入房號</small>
      <div class="digits" aria-label="四位數房號">${code.padEnd(4,' ').split('').map(c=>`<b>${c}</b>`).join('')}</div>
      <div class="kp">${[1,2,3,4,5,6,7,8,9,'清除',0,'←'].map(k=>`<button data-k="${k}">${k}</button>`).join('')}</div>
      <button id="mpj" class="primary" ${MP.busy||code.length!==4?'disabled':''}>加入房間</button>
    </div>`);
    el.querySelector('#mpo').onclick = () => openRoom();
    el.querySelector('#mpj').onclick = () => joinRoom(code);
    for (const b of el.querySelectorAll('.kp button')) b.onclick = () => { const k = b.dataset.k; if (k == '清除') code = ''; else if (k == '←') code = code.slice(0, -1); else if (code.length < 4) code += k; ui(); };
    return;
  }

  head.innerHTML=`房號　<strong>${esc(n.code)}</strong>`;
  const me=MP.roster.find(x=>x.id===n.me);
  const bays=SLOTN.map((name,i)=>{
    const x=MP.roster[i];
    const state=i===0?'隊長':x?.ready?'已準備':'整備中';
    return `<div class="bay ${!x?'vacant':x.id===n.me?'mine':''}">
      <small>0${i+1}　${x?esc(x.rank):''}</small>
      ${x?`<div>${name}${x.id===n.me?' · 我':''}<span class="${x.ready?'ready':''}">${state}</span></div>`:'<div>等待加入</div>'}
    </div>`
  }).join('');
  const mission=MP.host||MP.sel?H.selText():'等待隊長選擇';
  el.insertAdjacentHTML('beforeend',`<div class="bays">${bays}</div>
    <footer><button id="mpx">離開房間</button>
    <div><small>作戰任務　／　${MP.roster.length} 人</small><p>${esc(MP.msg||mission)}</p></div>
    <button class="primary" id="briefing" ${me?'':'disabled'}>${MP.host?'選擇作戰':me?.ready?'取消準備':'準備就緒'}</button></footer>`);
  el.querySelector('#briefing').onclick=()=>{
    if(MP.host)$('#hqn [data-h=sortie]').click();
    else if(me)n.send(n.hostId,{t:'ready',ready:!me.ready});
  };
  el.querySelector('#mpx').onclick=()=>leaveRoom();
}
const crewRank=r=>typeof r==='string'?r.slice(0,8):'';
const esc = s => String(s || '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
