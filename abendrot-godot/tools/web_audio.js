// 網頁版的防破音。瀏覽器版的 Godot 用「取樣」方式播音效，引擎裡的壓縮與限制器（scripts/audio/sound.gd 的 _guard）不會作用，
// 所以在聲音送到喇叭之前，由瀏覽器自己的壓縮器接一手。匯出時由 tools/export_web.sh 塞進 index.html 的 <head>。
(function () {
	var Out = window.AudioDestinationNode;
	if (!Out || !window.AudioNode) return;
	var raw = AudioNode.prototype.connect;
	var guards = new WeakMap();                     // 每個 AudioContext 一個
	function guard(ctx) {
		var g = guards.get(ctx);
		if (g) return g;
		var before = ctx.createGain(), press = ctx.createDynamicsCompressor(), after = ctx.createWaveShaper();
		before.gain.value = 0.5;                    // 瀏覽器的壓縮器會自動補音量，先降下來才不會越補越大聲
		press.threshold.value = -12;
		press.knee.value = 6;
		press.ratio.value = 12;
		press.attack.value = 0.002;
		press.release.value = 0.15;
		var n = 1025, curve = new Float32Array(n);  // 最後一關：0.8 以下照原樣，超過的圓滑收在 0.98 以內
		for (var i = 0; i < n; i++) {
			var x = i / (n - 1) * 2 - 1, a = Math.abs(x);
			curve[i] = a < 0.8 ? x : (x < 0 ? -1 : 1) * (0.8 + 0.18 * Math.tanh((a - 0.8) / 0.18));
		}
		after.curve = curve;
		raw.call(before, press);
		raw.call(press, after);
		raw.call(after, ctx.destination);
		guards.set(ctx, before);
		return before;
	}
	AudioNode.prototype.connect = function (to, a, b) {
		if (to instanceof Out) {
			window.soundGuard = (window.soundGuard || 0) + 1;      // 接了幾條（tests/web-sound.mjs 看的）
			raw.call(this, guard(this.context), a || 0);
			return to;
		}
		return raw.apply(this, arguments);
	};
})();
