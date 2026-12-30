// 聲音台：影片沒有聲音，聲音是另外幾條一樣長的音軌（場面裡其他的聲音、現在用的、每個候選），全部同時播、只切音量，
// 所以播到一半換候選不會中斷，也不會對不上畫面。時間以影片實際顯示的那一格為準。
import {seek, settle} from './bar.js';

export class Mixer {
  constructor(video) {
    this.v = video; this.ctx = null; this.raw = new Map(); this.buf = new Map(); this.item = null; this.pick = 'old'; this.on = false; this.from = 0;      // from＝從第幾秒開始播
    this.opt = {solo: false, war: false, far: false, loop: true}; this.live = null; this.onchange = () => {};
    video.addEventListener('ended', () => { if (!this.on) return; this.cut(); if (this.opt.loop) this.again = setTimeout(() => { if (this.on) { this.from = 0; this.roll(); } }, 500); else this.stop(); });
  }
  url(id, t) { return t === 'battle' ? 'a/battle.mp3' : `a/${id}_${t}.mp3`; }
  fetch(u) { if (!this.raw.has(u)) this.raw.set(u, fetch(u).then(r => { if (!r.ok) throw new Error(u); return r.arrayBuffer(); }).catch(e => { this.raw.delete(u); throw e; })); return this.raw.get(u); }
  async sound(u) { if (!this.buf.has(u)) { const b = await this.ctx.decodeAudioData((await this.fetch(u)).slice(0)); this.buf.set(u, b); } return this.buf.get(u); }
  tracks(it) { return ['base', ...it.o.map(o => o.v)]; }
  warm(it) { this.tracks(it).forEach(t => this.fetch(this.url(it.id, t)).catch(() => {})); }
  set(it) { this.stop(); this.item = it; this.from = 0; settle(this.v); this.pick = it.o.length > 1 ? it.o[1].v : 'old'; this.buf.clear(); this.warm(it); this.v.src = `v/${it.scene}.mp4`; this.v.poster = `v/${it.scene}.webp`; }
  out() {
    if (this.bus) return this.bus;
    // 和遊戲網頁版一樣的防破音（abendrot-godot/tools/web_audio.js）
    const c = this.ctx, a = c.createGain(), p = c.createDynamicsCompressor(), w = c.createWaveShaper(), k = new Float32Array(1025);
    a.gain.value = .5; p.threshold.value = -12; p.knee.value = 6; p.ratio.value = 12; p.attack.value = .002; p.release.value = .15;
    for (let i = 0; i < 1025; i++) { const x = i / 512 - 1, m = Math.abs(x); k[i] = m < .8 ? x : Math.sign(x) * (.8 + .18 * Math.tanh((m - .8) / .18)); }
    w.curve = k; a.connect(p).connect(w).connect(c.destination); return this.bus = a;
  }
  plain() { if (!this.raw_out) { this.raw_out = this.ctx.createGain(); this.raw_out.connect(this.ctx.destination); } return this.raw_out; }      // 整段實況已經過遊戲的防破音，直接放
  level(t) { const o = this.opt; return t === 'battle' ? (o.war && !this.item.mix ? .8 : 0) : t === 'base' ? (o.solo ? 0 : 1) : t === this.pick ? (o.far ? .386 : 1) : 0; }
  /* .386＝遊戲的距離衰減 (1.12 - 100/170)^1.5，也就是 100 公尺外 */
  mix() { if (this.live) for (const t in this.live.g) this.live.g[t].gain.setTargetAtTime(this.level(t), this.ctx.currentTime, .012); }
  choose(v) { this.pick = v; this.mix(); if (!this.on) return this.play(); this.onchange(); }
  /* 只把畫面跳到第幾秒，下次從那裡播 */
  show(sec) { this.from = Math.min(sec, this.item.sec - .05); seek(this.v, this.from); this.onchange(); }
  async play(sec) {
    const it = this.item; if (sec != null) this.from = sec; else if (!this.v.goal && !this.v.seeking) this.from = this.v.currentTime; if (this.from > it.sec - .1) this.from = 0;      // 停住再播，從停的地方接下去；播完了就從頭
    this.on = true; this.onchange();
    try {
      this.ctx ??= new (window.AudioContext || window.webkitAudioContext)(); if (this.ctx.state !== 'running') await this.ctx.resume();
      const list = [...this.tracks(it), ...(this.opt.war ? ['battle'] : [])];
      await Promise.all(list.map(t => this.sound(this.url(it.id, t))));
      if (this.on && this.item === it) await this.roll();
    } catch (e) { if (this.item === it) { this.stop(); throw e; } }
  }
  async roll() {
    const v = this.v, from = this.from, run = this.run = (this.run || 0) + 1; this.cut(); settle(v); v.currentTime = from;
    try { await v.play(); } catch { if (this.on && run === this.run) this.fire(from); return; }       // 影片播不出來時，聲音照樣可以聽
    if (!v.requestVideoFrameCallback) return this.fire(v.currentTime);
    /* 等畫面真的動起來才放聲音（跳過去時會先來一格靜止的，或是還沒跳過去的舊畫面）；之後每一格都核對，影片卡住超過 0.09 秒就把聲音重新對上 */
    let off = 0, seen = 0;
    const frame = (now, m) => {
      if (!this.on || run !== this.run || v.ended) return;
      const sec = m.mediaTime + Math.max(0, performance.now() - m.expectedDisplayTime) / 1000, l = this.live;
      if (!l) { const gone = m.mediaTime - from; if (gone > .01 && gone < 1.5 || seen++ > 45) this.fire(sec); }
      else { off = Math.abs(l.sec + this.ctx.currentTime - l.t0 + .02 - sec) > .09 ? off + 1 : 0; if (off > 3 && this.ctx.currentTime - l.t0 > .4) { off = 0; this.fire(sec); } }
      v.requestVideoFrameCallback(frame);
    };
    v.requestVideoFrameCallback(frame);
  }
  fire(sec) {
    this.cut(); const c = this.ctx, t0 = c.currentTime + .02, lag = Math.min(.3, c.outputLatency || c.baseLatency || 0), live = {g: {}, s: [], t0, sec};
    for (const t of [...this.tracks(this.item), 'battle']) {
      const b = this.buf.get(this.url(this.item.id, t)); if (!b) continue;
      const s = c.createBufferSource(), g = c.createGain(); s.buffer = b; s.loop = t === 'battle'; g.gain.value = this.level(t); s.connect(g).connect(this.item.mix ? this.plain() : this.out());
      s.start(t0, Math.min(b.duration, Math.max(0, sec + .02 + lag))); live.g[t] = g; live.s.push(s);
    }
    this.live = live; this.onchange();
  }
  cut() { clearTimeout(this.again); this.live?.s.forEach(s => { try { s.stop(); } catch {} }); this.live = null; }
  stop() { this.on = false; this.cut(); this.v.pause(); this.onchange(); }
  async toggle(k) { this.opt[k] = !this.opt[k]; if (k === 'war' && this.opt.war && this.on) { await this.sound(this.url('', 'battle')); if (this.on && this.live) this.fire(this.live.sec + .02 + this.ctx.currentTime - this.live.t0); } this.mix(); this.onchange(); }
  get at() { return this.v.currentTime || 0; }
}
