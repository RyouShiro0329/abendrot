// 粒子共用：運動、頂點（面向鏡頭的小片）與外形判定。顏色版和編號版都用這一份，兩張畫面才會切出一樣的形狀。
// 每顆粒子只在產生時寫一次資料（見 scripts/fx/particles.gd），位置、大小、淡出都在這裡依 clock（現在時間）推算。資料塞在實例的變換矩陣與顏色裡：
//   第 0 欄＝（大小、旋轉或拉長倍率、出現的時間）、第 1 欄＝初速、第 2 欄＝（壽命、塞在一起的顏色、種類×64＋亂數種子，不太吃霧的再加 512）、第 3 欄＝起點
//   實例顏色＝（不透明度，不淡出的加 2、壽命結束時放大幾倍、阻力、重力）
// 種類：0 煙塵、1 閃光、2 火花曳線、3 火焰、4 翻滾的火球（重砲與大爆炸）
//   種類 4：一團從白熱燒到橘紅、再冷成煙的火雲，表面一瘤一瘤的，受光面亮、背光面暗，縫裡最後才熄。不透明度那一格改放「前幾成的時間在燒」（0＝沒有火，只是土或煙）；顏色＝冷掉之後的煙色。
//   爆炸一開始衝得快、後來慢，所以放大也是先快後慢；過了三成壽命才開始從邊緣散掉。
#include "common.gdshaderinc"
uniform float clock;
uniform float veil = 0.;   // 鏡頭到座機的距離（0＝不用）。比這更近、又真的擋在座機前面的煙塵，改成稀疏的網點讓人看得穿
uniform vec3 veil_at;      // 座機的位置。往旁邊偏開的煙沒有擋到，照原本的樣子畫
varying vec2 v_u;
varying vec4 v_c;
varying vec4 v_m;   // 演到全程的幾成、種類、種子、還有多熱（後兩個給種類 4 用）
varying float v_clear;  // 1＝不太吃霧（後製看編號畫面決定）
varying float v_thin;   // 留下幾成像素（1＝全部）

void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz, v0 = MODEL_MATRIX[1].xyz, b = MODEL_MATRIX[2].xyz, pos = MODEL_MATRIX[3].xyz;
	float age = clock - a.z, life = b.x, mark = floor(b.z / 512.), kind = floor(b.z / 64.) - mark * 8., seed = mod(b.z, 64.);
	v_clear = mark;
	v_u = VERTEX.xy * 2.; NORMAL = vec3(0., 0., 1.);
	if (age < 0. || age >= life) {   // 還沒出現或已經消失：四個角縮成一點，放到鏡頭後面
		v_c = vec4(0.); v_m = vec4(0.); v_thin = 1.01; VERTEX = vec3(0., 0., 10.);
	} else {
		float u = age / life, grow = COLOR.g, drag = COLOR.b, fall = COLOR.a, al = COLOR.r;
		vec3 vel, g = vec3(0., fall, 0.);
		if (drag > .001) {             // 阻力加重力的公式解：趨近終端速度 g／drag
			float e = exp(-drag * age); vec3 vt = g / drag;
			vel = vt + (v0 - vt) * e; pos += vt * age + (v0 - vt) * (1. - e) / drag;
		} else { vel = v0 + g * age; pos += v0 * age + g * (age * age * .5); }
		float size = a.x * (1. + grow * u), heat = 0.;
		if (kind > 3.5) {
			float left = 1. - u; size = a.x * (1. + grow * (1. - left * left * left));
			heat = al > 0. ? clamp(1. - u / al, 0., 1.) : 0.; al = 1. - smoothstep(.3, 1., u) * .96;
		} else al = al > 1.5 ? al - 2. : al * (1. - u * u);
		v_c = vec4(mod(b.y, 256.), mod(floor(b.y / 256.), 256.), floor(b.y / 65536.), al * 255.) / 255.;
		v_m = vec4(u, kind, seed, heat);
		vec4 v = VIEW_MATRIX * vec4(pos, 1.);
		v_thin = 1.01;
		if (kind < .5 && veil > 0.) {
			vec3 me = (VIEW_MATRIX * vec4(veil_at, 1.)).xyz;
			float aside = length(v.xy * me.z / min(v.z, -.1) - me.xy) - size * .45 * me.z / min(v.z, -.1);   // 這團煙的邊緣在畫面上離座機多遠（換算成座機那個距離的公尺）
			v_thin = mix(.3, 1.01, max(smoothstep(veil - 1., veil + 2., -v.z), smoothstep(1.6, 3.2, aside)));
		}
		vec2 q = VERTEX.xy * size;
		if (kind > 1.5 && kind < 2.5) {   // 曳線：順著速度方向拉長
			vec3 d3 = (VIEW_MATRIX * vec4(vel, 0.)).xyz; d3 /= length(d3) + 1e-5;
			vec2 d = d3.xy; float l = length(d) + 1e-4; d /= l;
			q = d * VERTEX.y * a.y * size * max(l, .06) + vec2(-d.y, d.x) * VERTEX.x * size;
		} else { float c = cos(a.y), s = sin(a.y); q = vec2(c * q.x - s * q.y, s * q.x + c * q.y); }
		VERTEX = v.xyz + vec3(q, 0.);
		if (kind > .5 && kind < 1.5) VERTEX *= 1. - min(size * .45, 1.5) / max(length(VERTEX), 3.);   // 閃光往鏡頭挪一點（畫面上的位置不變），不會被自己的火球蓋住
	}
}

// 淡出：不透明度 al 降到「這個像素的門檻」以下就挖掉。
//   網點開：門檻是 4×4 網點（舊版的樣子）。
//   網點關：門檻是一片不規則的雜訊，邊緣先破——煙會碎成一縷一縷散掉、火舌從外圍開始斷。
//   （以前網點關的時候門檻固定是 0.5：半透明的煙從頭到尾看不到，其他的到一半就整團突然消失。）
float fade_cut(vec2 fc, float d) {
	float n = ns(vec3(v_u * 4.2, v_m.z + 9.)) * .58 + ns(vec3(v_u * 11., v_m.z + 3.)) * .42;      // 大塊決定哪裡先破，細的那層把邊緣撕成絲
	float torn = smoothstep(.24, .76, n) * .68 + clamp(d, 0., 1.) * .3;
	return mix(torn, bayer(fc), px_dither);
}

// 火雲表面的瘤：一顆一顆圓圓鼓起來，彼此擠出縫（花椰菜的樣子）。soft 越小，瘤和瘤之間接得越柔（煙散開之後），越大縫越利（剛爆開）
// 回傳：xy＝這一點離附近的瘤心多遠（就是它的坡向）、z＝高度（0 縫～1 瘤頂）
vec3 lumps(vec2 p, float move, float soft) {
	vec2 cell = floor(p), lean = vec2(0.);
	float sum = 1e-5;
	for (int i = 0; i < 9; i++) {
		vec2 g = cell + vec2(float(i % 3) - 1., float(i / 3) - 1.);
		vec3 h = fract(vec3(g.xyx) * vec3(.1031, .1030, .0973)); h += dot(h, h.yzx + 33.33); h = fract((h.xxy + h.yzz) * h.zyx);
		vec2 to = p - g - .5 - .36 * sin(h.xy * 6.283 + move * (h.z + .5));      // 瘤心慢慢挪，看起來在翻滾
		float w = exp(-soft * dot(to, to));      // 照遠近混合附近幾顆，不是只挑最近的那一顆：接縫才不會像石頭
		sum += w; lean += to * w;
	}
	return vec3(lean / sum, clamp(1. + 1.4 * log(sum) / soft, 0., 1.));
}

// 種類 4：先決定外形，再看這一點多熱：熱的照燒紅的顏色，冷的照煙色打光
bool billow_pixel(vec2 fc, inout vec3 c) {
	float u = v_m.x, heat = v_m.w, r = length(v_u);
	vec2 at = vec2(v_m.z * 7.3, v_m.z * 3.1);
	vec2 bend = vec2(ns(vec3(v_u * 2.4, v_m.z)), ns(vec3(v_u * 2.4, v_m.z + 11.))) - .5;      // 把格子扭歪，瘤才不會大小一樣、排得整整齊齊
	float soft = mix(5., 13., heat);
	vec3 big = lumps(v_u * (2.2 - .5 * u) + bend * 1.1 + at, u * 3., soft), small = lumps(v_u * (5.4 - 1.4 * u) + bend * 2.6 + at.yx, u * 5., soft);
	float grain = ns(vec3(v_u * 13., v_m.z + u * 4.)) - .5;      // 最細的那一層：撕碎的煙絲、水沫
	float d = r - big.z * .2 - small.z * .09 + .22 + bend.x * .3 + grain * .1 * (1. + u);      // 邊緣也是一瘤一瘤的
	if (d > .8 || v_c.a < fade_cut(fc, d)) return false;
	vec3 n = normalize(vec3(v_u * .85 + big.xy * 1.2 + small.xy * .8, .8));      // 整團是一顆球，上面鼓著大瘤、小瘤
	float lit = dot(n, vec3(.47, .66, .58)) * .9 + (big.z * .6 + small.z * .4 - .5) * .3 + grain * .22;      // 光從右上方來，縫裡暗
	vec3 smoke = c * mix(vec3(.56, .54, .6), vec3(1.38, 1.32, 1.22), clamp(lit, 0., 1.));
	float t = heat * 1.62 - r * .36 - (big.z * .62 + small.z * .38 - .4) * .42 * smoothstep(1., .55, heat);      // 瘤頂先冷，火最後剩在縫裡
	vec3 fire = t > .95 ? mix(vec3(1., .86, .42), vec3(1., .985, .86), min((t - .95) * 4., 1.)) : t > .62 ? mix(vec3(.99, .56, .15), vec3(1., .86, .42), (t - .62) / .33) : t > .34 ? mix(vec3(.72, .24, .08), vec3(.99, .56, .15), (t - .34) / .28) : vec3(.72, .24, .08);
	fire *= .86 + .2 * lit;
	c = heat > 0. ? mix(smoke, fire, smoothstep(.14, .34, t)) : smoke;
	return true;
}

// 回傳 false 表示這個像素要挖掉；c 會被改成這個像素的顏色
bool particle_pixel(vec2 fc, inout vec3 c) {
	if (v_m.y > 3.5) return billow_pixel(fc, c);
	if (bayer(fc) > v_thin) return false;      // 擋在座機前面的煙塵：固定用網點鏤空，和設定裡的網點開關無關
	float d = length(v_u), al = v_c.a;
	if (v_m.y < .5) {
		d += (ns(vec3(v_u * 2.1, v_m.z)) - .5) * .75; if (d > .95 || al < fade_cut(fc, d)) return false;
		float l = v_u.y * .5 + v_u.x * .35 + (ns(vec3(v_u * 3., v_m.z + 5.)) - .5) * .8; c *= l > .28 ? 1.35 : l < -.22 ? .68 : 1.;
	} else if (v_m.y < 1.5) {
		float an = atan(v_u.y, v_u.x); float s = .45 + .55 * pow(abs(cos(an * 3. + v_m.z)), 3.) + (ns(vec3(v_u * 4., v_m.z)) - .5) * .5;
		if (d > s || al < fade_cut(fc, d)) return false;
		c = d < s * .45 ? vec3(1., .98, .85) : d < s * .75 ? vec3(1., .82, .36) : c;
	} else if (v_m.y < 2.5) {
		float w = mix(.25, 1., clamp(v_u.y * .5 + .5, 0., 1.)); if (abs(v_u.x) > w || al < fade_cut(fc, abs(v_u.y))) return false;
		c = abs(v_u.x) < .5 * w && v_u.y > -.3 ? vec3(1., .96, .74) : c;
	} else {   // 火焰：剛噴出來是白熱的，越冷亮的部分越小、外圍轉成暗紅
		d += (ns(vec3(v_u * 2.6, v_m.z)) - .5) * .5; if (d > .95 || al < fade_cut(fc, d)) return false;
		float hot = clamp(al, 0., 1.);
		c = d < .06 + .38 * hot ? vec3(1., .94, .66) : d < .16 + .56 * hot ? vec3(1., .74, .27) : d < .4 + .5 * hot ? vec3(.95, .47, .14) : vec3(.7, .27, .11);
	}
	return true;
}
