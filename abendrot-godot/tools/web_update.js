// 網頁版自動更新（主人 2026-12-21：「網頁版每次打開可以自動檢查有沒有最新版本 有就更新上去」）。
// 匯出時由 tools/export_web.sh 塞進 index.html 的 <head>，__BUILD__ 換成這次匯出的版本編號（index.pck 的雜湊）。
// 一、引擎下載 index.pck、index.wasm 時網址後面加 ?v=版本編號：換版就是新網址，瀏覽器不會拿快取裡的舊檔。
// 二、每次打開先抓一次 version.json（不走快取）；版本跟這頁不同，就帶著新版本編號重新載入一次。
// 存檔放在瀏覽器的 IndexedDB／localStorage，跟網址參數無關，更新不會動到。
(function () {
	var BUILD = '__BUILD__';
	if (BUILD.indexOf('__') === 0) return;          // 沒經過匯出腳本（本機直接開）就不做
	var raw = window.fetch;
	window.fetch = function (u, o) {
		if (typeof u === 'string' && /index\.(pck|wasm)$/.test(u)) u += '?v=' + BUILD;
		return raw.call(this, u, o);
	};
	try {
		raw.call(window, 'version.json?t=' + Date.now(), { cache: 'no-store' })
			.then(function (r) { return r.ok ? r.json() : null; })
			.then(function (j) {
				if (!j || !j.v || j.v === BUILD) return;
				var q = new URLSearchParams(location.search);
				if (q.get('v') === j.v) return;            // 已經換過一次還是舊頁（伺服器還沒更新完），不要一直重新載入
				q.set('v', j.v);
				location.replace(location.pathname + '?' + q.toString());
			})
			.catch(function () {});
	} catch (e) {}
})();
