// 網頁版測試共用：等到畫面真的出現。不能只等固定秒數，沒有顯示卡的電腦載入戰場要一兩分鐘，等不夠就截到一片黑，以前這樣也算通過（2027-01-02）
import zlib from 'node:zlib';

// PNG 裡不同的像素值有幾種（只要分得出「一片黑」和「有畫面」，數到 2000 種就停）
export function colors(png) {
  const parts = []; let at = 8, w = 0, h = 0, ch = 3;
  while (at < png.length) {
    const n = png.readUInt32BE(at), type = png.toString('latin1', at + 4, at + 8), d = png.subarray(at + 8, at + 8 + n);
    if (type == 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); ch = d[9] == 6 ? 4 : 3; }
    if (type == 'IDAT') parts.push(d);
    at += 12 + n;
  }
  const raw = zlib.inflateSync(Buffer.concat(parts)), row = w * ch, seen = new Set();
  let prev = Buffer.alloc(row);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (row + 1)], cur = Buffer.from(raw.subarray(y * (row + 1) + 1, (y + 1) * (row + 1)));
    for (let i = 0; i < row; i++) {
      const a = i >= ch ? cur[i - ch] : 0, b = prev[i], c = i >= ch ? prev[i - ch] : 0;
      let add = 0;
      if (f == 1) add = a; else if (f == 2) add = b; else if (f == 3) add = (a + b) >> 1;
      else if (f == 4) { const q = a + b - c, pa = Math.abs(q - a), pb = Math.abs(q - b), pc = Math.abs(q - c); add = pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      cur[i] = (cur[i] + add) & 255;
    }
    for (let x = 0; x < row; x += ch * 3) { seen.add(cur.readUIntBE(x, 3)); if (seen.size >= 2000) return seen.size; }
    prev = cur;
  }
  return seen.size;
}

export const shot = (page, path) => page.screenshot({path, timeout: 180000});      // 載入時整頁會停住，截圖要等得夠久

// 按了出擊之後：先等選單收掉（一片黑），再等戰場真的畫出來。等不到就丟錯，測試算失敗。回傳總共等了幾秒
export async function battle(page, sec = 300) {
  const t0 = Date.now(); let gone = false, n = 0;
  while (Date.now() - t0 < sec * 1000) {
    n = colors(await page.screenshot({timeout: 180000}));
    if (n < 50) gone = true; else if (gone && n > 500) return Math.round((Date.now() - t0) / 1000);
    await new Promise(r => setTimeout(r, 700));
  }
  throw new Error(gone ? `出擊後等了 ${sec} 秒，戰場還是沒有畫面（${n} 種顏色）` : '按了出擊，畫面還停在選單');
}
