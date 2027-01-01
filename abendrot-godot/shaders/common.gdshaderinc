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

// 畫面顏色一律用螢幕上要看到的數值（sRGB）計算，輸出前才換成引擎要的值。
// 這個算繪器寫進畫面前會做 輸出＝max(1.055×值^(1/2.4)−0.055, 0)，所以吃光的材質先做反函數：
vec3 to_linear(vec3 c) { return pow((c + .055) / 1.055, vec3(2.4)); }
// 不吃光的材質還會先被做一次近似的「sRGB→線性」（值×(值×(值×0.3053+0.6822)+0.0125)），暗部會被壓掉（已實測）。
// 這裡用牛頓法把它反解回來，畫面上才會是原本要的數值。
vec3 to_unshaded(vec3 c) {
	vec3 l = to_linear(c), x = pow(l, vec3(1. / 2.2));
	for (int i = 0; i < 4; i++) {
		vec3 f = x * (x * (x * .305306011 + .682171111) + .012522878) - l;
		vec3 d = x * (x * .915918033 + 1.364342222) + .012522878;
		x = clamp(x - f / d, 0., 1.);
	}
	return x;
}

// 光影分階：底 0.27、朝上加 0.13、直射光 0.6；6 階加 4×4 網點；暗部偏冷紫、亮部偏暖黃
// lo、hi＝這個顏色在全暗、全亮時的樣子；一般的東西用下面的 px_shade
vec3 px_shade_to(vec3 b, vec3 lo, vec3 hi, float n_up, float n_dot_sun, float shadow, vec3 n, vec3 w, vec2 fc) {
	float L = .27 + .13 * n_up + .6 * max(n_dot_sun, 0.) * shadow;
	L += (bayer(fc) - .5) * .17 * px_dither;
	L = floor(L * 6. + .5) / 6.;
	vec3 c = L < .5 ? mix(lo, b, clamp(L / .5, 0., 1.)) : mix(b, hi, clamp((L - .5) / .4, 0., 1.));
	vec3 fd = px_flash.xyz - w; float r = max(length(fd), .05);
	float f = px_flash.w > .002 && r < 80. ? px_flash.w * (.35 + .65 * max(dot(n, fd / r), 0.)) / (1. + r * r * .12) : 0.;
	float steps = mix(24., 5., px_dither);      // 網點開：5 階加網點。網點關：階數要細，不然地上會出現一圈一圈的硬邊
	f = floor(f * steps + mix(.5, bayer(fc), px_dither)) / steps;
	return c + b * vec3(1.5, .95, .4) * f + vec3(.25, .12, 0.) * f * .4;
}
vec3 px_shade(vec3 b, float n_up, float n_dot_sun, float shadow, vec3 n, vec3 w, vec2 fc) {
	return px_shade_to(b, b * vec3(.36, .34, .43), b * 1.2 + vec3(.07, .055, .01), n_up, n_dot_sun, shadow, n, w, fc);
}
// 黑色漆面（座機）：暖黃加在黑底上會變成髒褐色，所以亮部只提亮、帶一點點橄欖；明暗拉得比一般的開，才看得出面的轉折
vec3 px_shade_coat(vec3 b, float n_up, float n_dot_sun, float shadow, vec3 n, vec3 w, vec2 fc) {
	return px_shade_to(b, b * vec3(.34, .34, .37), b * 1.5 + vec3(.034, .032, .022), n_up, n_dot_sun, shadow, n, w, fc);
}

// 百科的「切開」（ui/book/book_stage.gd）：看某個部位時，擋在鏡頭和它之間的東西不畫——像在外殼上開一個洞。
// eye 鏡頭位置、at 要看的部位中心、r 那個部位的大小；範圍是從鏡頭到部位的一個錐形（在畫面上是固定大小的圓），邊緣用網點收邊。
// 只切「比部位更靠近鏡頭」的東西，後面的（地板、後牆）留著當背景。r＝0 表示沒有在切（戰場上都是 0）。
bool book_cut(vec3 wp, vec3 eye, vec3 at, float r, vec2 fc) {
	vec3 ax = at - eye;
	float len = length(ax);
	ax /= max(len, .001);
	float t = dot(wp - eye, ax);
	if (t < 0. || t > len - r * .2) return false;
	float d = length(wp - eye - ax * t);
	return d < r * (t / len) * (.9 + .2 * bayer(fc));
}
