// 存檔：先存在這支手機，連得上頁面的資料庫就再存一份；同一筆照時間先後，新的贏。
// 五種資料：sound/<項目>、model/<檔名>、pins/<編號>、look/<場面>、lines/<場合>；送出時另外寫 meta/submit。
const KEY = 'abendrot-workbench', KINDS = ['sound', 'model', 'pins', 'look', 'lines'];

export class Store {
  constructor(onchange) { this.on = onchange; this.S = {...Object.fromEntries(KINDS.map(k => [k, {}])), sent: 0}; this.db = null; this.line = {}; this.state = 'wait'; try { const k = JSON.parse(localStorage.getItem(KEY) || '{}'); for (const x of KINDS) Object.assign(this.S[x], k[x]); this.S.sent = k.sent || 0; } catch {} }
  keep() { try { localStorage.setItem(KEY, JSON.stringify(this.S)); } catch {} }
  get(kind, id) { return this.S[kind][id] || {}; }
  put(kind, id, part) { this.S[kind][id] = {...this.S[kind][id], ...part, at: Date.now()}; this.keep(); this.push(kind, id); this.on(); }
  push(kind, id) {
    if (!this.db) return;
    const k = kind + '/' + id, v = {...this.S[kind][id]};
    this.line[k] = (this.line[k] || Promise.resolve()).then(() => this.db.doc(k).set(v)).then(() => this.set('ok'), () => this.set('local'));
  }
  set(s) { if (this.state !== s) { this.state = s; this.on(); } }
  async link() {
    try { this.db = await window.claude?.use?.('db') || null; } catch { this.db = null; }
    if (!this.db) return this.set('local');
    try {
      const got = await Promise.all([...KINDS, 'meta'].map(k => this.db.collection(k).get()));
      got[KINDS.length].docs.forEach(d => { if (d.id === 'submit') this.S.sent = Math.max(this.S.sent, Number(d.data().at) || 0); });
      KINDS.forEach((kind, i) => {
        const seen = {};
        got[i].docs.forEach(d => { const v = d.data(); seen[d.id] = v.at || 0; if ((v.at || 0) > (this.S[kind][d.id]?.at || 0)) this.S[kind][d.id] = v; });
        for (const id in this.S[kind]) if ((this.S[kind][id].at || 0) > (seen[id] || 0)) this.push(kind, id);
      });
      this.keep(); this.state = 'ok'; this.on(true);
    } catch { this.set('local'); }
  }
  async submit(text, count) {
    if (!this.db) throw new Error('local');
    await Promise.all(Object.values(this.line)); const at = Date.now();
    await this.db.doc('meta/submit').set({at, count, text}); this.S.sent = at; this.keep(); this.on();
  }
}
