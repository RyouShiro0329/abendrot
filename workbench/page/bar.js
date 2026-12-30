// 影片下面的播放列：左邊播放、停住，中間拖到哪裡就從哪裡播，右邊是第幾秒。聲音頁和畫面頁共用。
// 拖的時候先停住，畫面跟著手指走；放開之後，原本在播的從那裡接著播，原本停著的停在那一格。
const clock = s => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

export class Bar {
  // who：{sec 全長, at 現在第幾秒, on 在播嗎, play(從第幾秒), stop(), show(第幾秒)＝只把畫面跳過去}
  constructor(box, who) {
    this.who = who; this.key = box.querySelector('button'); this.dial = box.querySelector('input'); this.text = box.querySelector('span'); this.held = this.was = false;
    this.key.onclick = () => who.on ? who.stop() : who.play();
    this.dial.oninput = () => { if (!this.held) { this.held = true; this.was = who.on; if (who.on) who.stop(); } who.show(this.want()); this.write(this.want()); };
    this.dial.onchange = () => this.drop();
    for (const e of ['pointerup', 'pointercancel', 'touchend']) this.dial.addEventListener(e, () => setTimeout(() => this.drop(), 60));      // 拖回原來的位置時不會有 change
  }
  want() { return this.dial.value / 1000 * this.who.sec; }
  drop() { if (!this.held) return; this.held = false; if (this.was) this.who.play(this.want()); }
  write(s) { const t = `${clock(s)}／${clock(this.who.sec)}`; if (this.text.textContent !== t) { this.text.textContent = t; this.dial.setAttribute('aria-valuetext', t); } }
  draw() {
    this.key.setAttribute('aria-pressed', this.who.on); this.key.setAttribute('aria-label', this.who.on ? '停住' : '播放');
    if (this.held) return; const s = Math.min(this.who.at, this.who.sec); this.dial.value = s / this.who.sec * 1000; this.write(s);
  }
}

/* 影片跳到第幾秒。手指拖得比影片跳得快：上一次跳完才跳下一次，中間的略過 */
export function seek(v, sec) {
  v.goal = sec; if (v.busy || !v.hasAttribute('src')) return; v.busy = true;
  const go = () => { const g = v.goal; v.goal = null; if (g == null || Math.abs(v.currentTime - g) < .01) { v.busy = false; return; } v.addEventListener('seeked', go, {once: true}); v.currentTime = g; };
  if (v.readyState) go(); else v.addEventListener('loadedmetadata', go, {once: true});
}
export const settle = v => { v.goal = null; v.busy = false; };
