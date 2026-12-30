// 畫面：同一個場面的新舊兩版。兩支影片一起播、只顯示和出聲其中一支，所以播到一半切換不會重來。
// 只有新版的（solo）沒有另一支可以換，切換鈕收起來。
// 影片本身就帶那一版整個場面的聲音。
import {Bar, seek, settle} from './bar.js';

const NAME = {yes: '用新的', fix: '新的再改', keep: '維持現在的'};

export class Look {
  constructor(kit) {
    Object.assign(this, kit); const $ = this.$; this.v = {old: $('#lOldV'), new: $('#lNewV')}; this.side = 'new'; this.on = false; this.slow = false; this.loop = true; this.item = null;
    for (const k in this.v) this.v[k].onended = () => { if (!this.on || k !== this.side) return; if (this.loop) this.play(0); else { this.on = false; this.marks(); } };
    $('#lBig').onclick = $('#lFilm').onclick = e => { e.stopPropagation(); this.on ? this.stop() : this.play(); };
    $('#lOld').onclick = () => this.flip('old'); $('#lNew').onclick = () => this.flip('new');
    $('#lSlow').onclick = () => { this.slow = !this.slow; this.rate(); this.marks(); }; $('#lLoop').onclick = () => { this.loop = !this.loop; this.marks(); };
    this.bar = new Bar($('#lBar'), this);
    for (const k in NAME) $('#l_' + k).onclick = () => this.judge(k);
    $('#lNote').onchange = e => this.store.put('look', this.item.id, {name: this.item.name, note: e.target.value.trim(), ...(this.store.get('look', this.item.id).rev == null ? {rev: this.item.rev} : {})});
    $('#lBack').onclick = () => this.go('look'); $('#lPrev').onclick = () => this.step(-1); $('#lNext').onclick = () => this.step(1);
  }
  said(i) { const e = this.store.get('look', i.id); return e.rev === i.rev ? e.ok || '' : ''; }
  wait() { return this.items.filter(i => !this.said(i)); }
  text(e) { return e.ok || e.note ? `${e.name || ''}：${NAME[e.ok] || '備註'}${e.note ? '（' + e.note + '）' : ''}` : ''; }
  list(box) {
    const h = this.h, w = this.wait(), row = i => h('button', {class: 'row' + (this.said(i) ? '' : ' hot'), onclick: () => this.go('look', i.id)}, h('img', {src: `v/look_${i.id}.webp`, alt: '', loading: 'lazy', width: 400, height: 180}), h('div', {}, h('b', {}, i.name), h('small', {}, i.when)), h('span', {class: this.said(i) ? '' : 'gold'}, NAME[this.said(i)] || '等您看'));
    const part = (t, l) => l.length ? [h('h2', {}, t), h('div', {class: 'rows'}, l.map(row))] : [];
    box.replaceChildren(...part(`等您看　${w.length} 個`, w), ...part('看過的', this.items.filter(i => this.said(i))), ...(this.items.length ? [] : [h('p', {}, '目前沒有要看的畫面。')]));
  }
  open(id) {
    const i = this.items.find(x => x.id === id), $ = this.$; if (!i) return false; if (this.item === i) { this.marks(); return true; }
    this.stop(); this.item = i; this.side = 'new'; $('#lName').textContent = i.name; $('#lWhen').textContent = i.when; $('#lAsk').textContent = i.ask; $('#lNote').value = this.store.get('look', i.id).note || ''; this.say('#lMsg', '');
    for (const k in this.v) { settle(this.v[k]); this.v[k].poster = `v/look_${i.id}.webp`; if (k === 'new' || !i.solo) this.v[k].src = `v/look_${i.id}_${k}.mp4`; else this.v[k].removeAttribute('src'); }
    $('#lOld').parentElement.hidden = !!i.solo;
    const n = this.items.indexOf(i); $('#lPrev').disabled = !n; $('#lNext').disabled = n === this.items.length - 1; this.rate(); this.marks(); return true;
  }
  close() { this.stop(); if (this.item) for (const k in this.v) { this.v[k].removeAttribute('src'); this.v[k].load(); } this.item = null; }
  step(k) { const n = this.items.indexOf(this.item) + k; if (this.items[n]) { this.close(); this.go('look', this.items[n].id); } }
  rate() { for (const k in this.v) { this.v[k].playbackRate = this.v[k].defaultPlaybackRate = this.slow ? .35 : 1; this.v[k].preservesPitch = false; } }
  play(at) {
    const a = this.v[this.side], b = this.v[this.side === 'new' ? 'old' : 'new']; if (at != null || a.ended || a.currentTime > this.item.sec - .1) a.currentTime = at || 0;
    settle(a); settle(b); b.currentTime = a.currentTime; a.muted = false; b.muted = true; this.on = true; this.marks(); this.rate();
    a.play().catch(e => { if (e.name === 'AbortError') return; this.stop(); this.say('#lMsg', '影片載入失敗，請再點一次。還是不行就重新整理。', true); }); b.play().catch(() => {}); requestAnimationFrame(() => this.tick());
  }
  get sec() { return this.item.sec; }
  get at() { return this.v[this.side].currentTime || 0; }
  show(sec) { for (const k in this.v) seek(this.v[k], Math.min(sec, this.item.sec - .05)); this.marks(); }
  stop() { this.on = false; for (const k in this.v) this.v[k].pause(); if (this.item) this.marks(); }
  flip(k) {
    if (k === this.side) return this.on || this.play(); const from = this.v[this.side], to = this.v[k];
    if (Math.abs(to.currentTime - from.currentTime) > .05) to.currentTime = from.currentTime;
    this.side = k; to.muted = false; from.muted = true; if (this.on && to.paused) to.play().catch(() => {}); this.marks();
  }
  tick() { if (!this.on) return; this.bar.draw(); requestAnimationFrame(() => this.tick()); }
  judge(k) {
    const i = this.item, now = this.said(i); this.store.put('look', i.id, {rev: i.rev, ok: now === k ? '' : k, name: i.name});
    this.say('#lMsg', now === k ? '' : k === 'fix' ? '好，備註寫一下要改哪裡。' : this.wait().length ? '記下了。' : '都看完了，到「送出」按一下就好。');
  }
  marks() {
    const i = this.item, $ = this.$; if (!i) return; const s = this.said(i); this.bar.draw();
    for (const k in this.v) this.v[k].classList.toggle('off', k !== this.side);
    $('#lOld').setAttribute('aria-pressed', this.side === 'old'); $('#lNew').setAttribute('aria-pressed', this.side === 'new'); $('#lSlow').setAttribute('aria-pressed', this.slow); $('#lLoop').setAttribute('aria-pressed', this.loop);
    for (const k in NAME) $('#l_' + k).setAttribute('aria-pressed', s === k); $('#lBig').hidden = this.on || this.v.new.currentTime > .05 && this.v.new.currentTime < i.sec - .1;
  }
}
