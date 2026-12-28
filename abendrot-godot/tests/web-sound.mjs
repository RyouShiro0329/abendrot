// 網頁版的防破音（tools/web_audio.js）：遊戲真的有接上，而且把很大聲的訊號送進去也不會超過上限；小聲的不會被改得不成比例。
// 用法：先 python3 -m http.server 8765 -d web，再 node tests/web-sound.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage({ viewport: { width: 960, height: 480 } });
await page.goto('http://127.0.0.1:8765/index.html');
await page.waitForFunction(() => window.soundGuard > 0, null, { timeout: 90000 }).catch(() => {});
const r = await page.evaluate(async () => {
	const lines = window.soundGuard || 0;
	async function run(loud) {            // 0.5 秒 440 赫茲，回傳最大振幅
		const c = new OfflineAudioContext(1, 24000, 48000), o = c.createOscillator(), g = c.createGain();
		o.frequency.value = 440; g.gain.value = loud;
		o.connect(g); g.connect(c.destination); o.start();
		const d = (await c.startRendering()).getChannelData(0);
		let top = 0;
		for (let i = 4800; i < d.length; i++) top = Math.max(top, Math.abs(d[i]));
		return top;
	}
	return { lines, quiet: await run(.1), normal: await run(.5), loud: await run(1.5), huge: await run(5) };
});
await browser.close();
const f = (x) => x.toFixed(2);
const ok = r.lines > 0 && r.huge < .985 && r.loud < .985 && r.normal > r.quiet * 2 && r.quiet > .05;
console.log(`${ok ? '通過' : '失敗'}　網頁版防破音：接了 ${r.lines} 條；送進 0.10、0.50、1.50、5.00，出來 ${f(r.quiet)}、${f(r.normal)}、${f(r.loud)}、${f(r.huge)}（上限 1）`);
process.exit(ok ? 0 : 1);
