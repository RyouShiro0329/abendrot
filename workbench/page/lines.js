// 台詞：照遊戲裡的場合分組，每一句有誰講、中文字幕、原文、有沒有查到原句、出處。主人整組表態，要改哪一句就寫編號。
const NAME = {yes: '這組可以', fix: '這組要改'}, FROM = {real: '原句', form: '照格式', own: '自己編的'};

export class Lines {
  constructor(kit) {
    Object.assign(this, kit); const $ = this.$; this.item = null;
    for (const k in NAME) $('#t_' + k).onclick = () => this.judge(k);
    $('#tNote').onchange = e => this.store.put('lines', this.item.id, {name: this.item.name, note: e.target.value.trim(), ...(this.store.get('lines', this.item.id).rev == null ? {rev: this.item.rev} : {})});
    $('#tBack').onclick = () => this.go('lines'); $('#tPrev').onclick = () => this.step(-1); $('#tNext').onclick = () => this.step(1);
  }
  get items() { return this.data.groups; }
  said(i) { const e = this.store.get('lines', i.id); return e.rev === i.rev ? e.ok || '' : ''; }
  wait() { return this.items.filter(i => !this.said(i)); }
  text(e) { return e.ok || e.note ? `${e.name || ''}：${NAME[e.ok] || '備註'}${e.note ? '（' + e.note + '）' : ''}` : ''; }
  list(box) {
    const h = this.h, d = this.data, count = i => i.parts.reduce((n, p) => n + p.lines.length, 0);
    const row = i => h('button', {class: 'row bare' + (this.said(i) ? '' : ' hot'), onclick: () => this.go('lines', i.id)}, h('div', {}, h('b', {}, i.name), h('small', {}, `${count(i)} 句　${i.when}`)), h('span', {class: this.said(i) ? '' : 'gold'}, NAME[this.said(i)] || '等您看'));
    const w = this.wait(), done = this.items.filter(i => this.said(i)), part = (t, l) => l.length ? [h('h2', {}, t), h('div', {class: 'rows'}, l.map(row))] : [];
    box.replaceChildren(...part(`等您看　${w.length} 組`, w), ...part('看過的', done),
      ...(d.ways.length ? [h('h2', {}, '三國講話的差別'), ...d.ways.map(([t, ...p]) => h('section', {class: 'way'}, h('h3', {}, t), h('ul', {}, p.map(x => h('li', {}, x)))))] : []),
      ...(d.wrong.length ? [h('h2', {}, '常聽到，但那時候不這樣講'), h('div', {class: 'script'}, d.wrong.map(([a, why, b]) => h('div', {class: 'say'}, h('b', {}, a), h('p', {}, why), h('p', {class: 'dim'}, '改成：' + b))))] : []));
  }
  open(id) {
    const i = this.items.find(x => x.id === id), $ = this.$, h = this.h; if (!i) return false; if (this.item === i) { this.marks(); return true; }
    this.item = i; $('#tName').textContent = i.name; $('#tWhen').textContent = i.when; $('#tAsk').textContent = i.ask; $('#tNote').value = this.store.get('lines', i.id).note || ''; this.say('#tMsg', ''); let n = 0;
    $('#script').replaceChildren(...i.parts.map(p => h('section', {}, h('h2', {}, p.h), p.t ? h('p', {class: 'dim'}, p.t) : null, h('div', {class: 'script'}, p.lines.map(([who, zh, say, from, src]) =>
      h('div', {class: 'say'}, h('div', {class: 'who'}, h('i', {}, ++n), h('b', {}, who), h('em', {class: from}, FROM[from])), h('p', {class: 'zh'}, zh), h('p', {lang: p.lang}, say), src ? h('p', {class: 'dim'}, src) : null))))));
    const k = this.items.indexOf(i); $('#tPrev').disabled = !k; $('#tNext').disabled = k === this.items.length - 1; this.marks(); return true;
  }
  close() { this.item = null; }
  step(k) { const i = this.items[this.items.indexOf(this.item) + k]; if (i) this.go('lines', i.id); }
  judge(k) {
    const i = this.item, now = this.said(i); this.store.put('lines', i.id, {rev: i.rev, ok: now === k ? '' : k, name: i.name});
    this.say('#tMsg', now === k ? '' : k === 'fix' ? '好，備註寫一下第幾句、要怎麼改。' : this.wait().length ? '記下了。' : '都看完了，到「送出」按一下就好。');
  }
  marks() { if (this.item) for (const k in NAME) this.$('#t_' + k).setAttribute('aria-pressed', this.said(this.item) === k); }
}
