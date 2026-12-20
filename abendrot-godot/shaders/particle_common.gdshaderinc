// 粒子共用：頂點（面向鏡頭的小片）與外形判定。顏色版和編號版都用這一份，兩張畫面才會切出一樣的形狀。
// 每顆粒子的資料塞在實例的變換矩陣裡（見 scripts/fx/particle_field.gd）：
//   第 0 欄＝（大小、旋轉、拉長倍率）、第 1 欄＝速度、第 2 欄＝（亂數種子、種類）、第 3 欄＝位置；實例顏色＝顏色與不透明度
// 種類：0 煙塵、1 閃光、2 火花曳線、3 火焰
#include "common.gdshaderinc"
varying vec2 v_u;
varying vec4 v_c;
varying vec4 v_m;   // 旋轉、種類、種子、拉長

void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz, vel = MODEL_MATRIX[1].xyz, pos = MODEL_MATRIX[3].xyz;
	vec2 sk = MODEL_MATRIX[2].xy;
	v_u = VERTEX.xy * 2.; v_c = COLOR; v_m = vec4(a.y, sk.y, sk.x, a.z);
	vec4 v = VIEW_MATRIX * vec4(pos, 1.);
	vec2 q = VERTEX.xy * a.x;
	if (sk.y > 1.5 && sk.y < 2.5) {   // 曳線：順著速度方向拉長
		vec3 d3 = (VIEW_MATRIX * vec4(vel, 0.)).xyz; d3 /= length(d3) + 1e-5;
		vec2 d = d3.xy; float l = length(d) + 1e-4; d /= l;
		q = d * VERTEX.y * a.z * a.x * max(l, .06) + vec2(-d.y, d.x) * VERTEX.x * a.x;
	} else { float c = cos(a.y), s = sin(a.y); q = vec2(c * q.x - s * q.y, s * q.x + c * q.y); }
	VERTEX = v.xyz + vec3(q, 0.);
	NORMAL = vec3(0., 0., 1.);
}

// 回傳 false 表示這個像素要挖掉；c 會被改成這個像素的顏色
bool particle_pixel(vec2 fc, inout vec3 c) {
	float d = length(v_u), al = v_c.a, cut = mix(.5, bayer(fc), px_dither);
	if (v_m.y < .5) {
		d += (ns(vec3(v_u * 2.1, v_m.z)) - .5) * .75; if (d > .95 || al < cut) return false;
		float l = v_u.y * .5 + v_u.x * .35 + (ns(vec3(v_u * 3., v_m.z + 5.)) - .5) * .8; c *= l > .28 ? 1.35 : l < -.22 ? .68 : 1.;
	} else if (v_m.y < 1.5) {
		float an = atan(v_u.y, v_u.x); float s = .45 + .55 * pow(abs(cos(an * 3. + v_m.z)), 3.) + (ns(vec3(v_u * 4., v_m.z)) - .5) * .5;
		if (d > s || al < cut) return false;
		c = d < s * .45 ? vec3(1., .98, .85) : d < s * .75 ? vec3(1., .82, .36) : c;
	} else if (v_m.y < 2.5) {
		float w = mix(.25, 1., clamp(v_u.y * .5 + .5, 0., 1.)); if (abs(v_u.x) > w || al < cut) return false;
		c = abs(v_u.x) < .5 * w && v_u.y > -.3 ? vec3(1., .96, .74) : c;
	} else {
		d += (ns(vec3(v_u * 2.6, v_m.z)) - .5) * .5; if (d > .95 || al < cut) return false;
		c = d < .35 ? vec3(1., .93, .6) : d < .62 ? vec3(.98, .66, .22) : vec3(.78, .3, .12);
	}
	return true;
}
