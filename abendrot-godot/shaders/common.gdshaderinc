// 畫風共用函式。數值照 docs/ART_STYLE.md 的定案值，不要在別處另寫一套。
global uniform float px_dither;   // 網點開關（1＝開）
global uniform vec4 px_flash;     // 砲口閃光：xyz 位置、w 強度

float h1(vec3 p) { p = fract(p * .3183099 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float ns(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3. - 2. * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
const float BAYER[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
float bayer(vec2 fc) { ivec2 p = ivec2(fc) & ivec2(3); return (BAYER[p.y * 4 + p.x] + .5) / 16.; }

// 畫面顏色一律在 sRGB 數值上計算，輸出前才轉成引擎要的線性值
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + .055) / 1.055, vec3(2.4)), step(.04045, c)); }

// 光影分階：底 0.27、朝上加 0.13、直射光 0.6；6 階加 4×4 網點；暗部偏冷紫、亮部偏暖黃
vec3 px_shade(vec3 b, float n_up, float n_dot_sun, float shadow, vec3 n, vec3 w, vec2 fc) {
	float L = .27 + .13 * n_up + .6 * max(n_dot_sun, 0.) * shadow;
	L += (bayer(fc) - .5) * .17 * px_dither;
	L = floor(L * 6. + .5) / 6.;
	vec3 lo = b * vec3(.36, .34, .43), hi = b * 1.2 + vec3(.07, .055, .01);
	vec3 c = L < .5 ? mix(lo, b, clamp(L / .5, 0., 1.)) : mix(b, hi, clamp((L - .5) / .4, 0., 1.));
	vec3 fd = px_flash.xyz - w; float r = max(length(fd), .05);
	float f = px_flash.w > .002 && r < 80. ? px_flash.w * (.35 + .65 * max(dot(n, fd / r), 0.)) / (1. + r * r * .12) : 0.;
	f = floor(f * 5. + mix(.5, bayer(fc), px_dither)) / 5.;
	return c + b * vec3(1.5, .95, .4) * f + vec3(.25, .12, 0.) * f * .4;
}
