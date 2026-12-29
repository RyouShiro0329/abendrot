// 粒子共用：運動、頂點（面向鏡頭的小片）與外形判定。顏色版和編號版都用這一份，兩張畫面才會切出一樣的形狀。
// 每顆粒子只在產生時寫一次資料（見 scripts/fx/particles.gd），位置、大小、淡出都在這裡依 clock（現在時間）推算。資料塞在實例的變換矩陣與顏色裡：
//   第 0 欄＝（大小、旋轉或拉長倍率、出現的時間）、第 1 欄＝初速、第 2 欄＝（壽命、塞在一起的顏色、種類×64＋亂數種子）、第 3 欄＝起點
//   實例顏色＝（不透明度，不淡出的加 2、壽命結束時放大幾倍、阻力、重力）
// 種類：0 煙塵、1 閃光、2 火花曳線、3 火焰
#include "common.gdshaderinc"
uniform float clock;
uniform float veil = 0.;   // 鏡頭到座機的距離（0＝不用）。比這更近、又真的擋在座機前面的煙塵，改成稀疏的網點讓人看得穿
uniform vec3 veil_at;      // 座機的位置。往旁邊偏開的煙沒有擋到，照原本的樣子畫
varying vec2 v_u;
varying vec4 v_c;
varying vec4 v_m;   // 旋轉、種類、種子、拉長
varying float v_thin;   // 留下幾成像素（1＝全部）

void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz, v0 = MODEL_MATRIX[1].xyz, b = MODEL_MATRIX[2].xyz, pos = MODEL_MATRIX[3].xyz;
	float age = clock - a.z, life = b.x, kind = floor(b.z / 64.), seed = b.z - kind * 64.;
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
		float size = a.x * (1. + grow * u);
		al = al > 1.5 ? al - 2. : al * (1. - u * u);
		v_c = vec4(mod(b.y, 256.), mod(floor(b.y / 256.), 256.), floor(b.y / 65536.), al * 255.) / 255.;
		v_m = vec4(a.y, kind, seed, a.y);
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

// 回傳 false 表示這個像素要挖掉；c 會被改成這個像素的顏色
bool particle_pixel(vec2 fc, inout vec3 c) {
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
