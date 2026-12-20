// 單位與場景物件的表面：頂點帶色鍵、零件編號、材質種類、環境遮蔽（CUSTOM0），顏色由色票決定
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"

uniform vec3 pal[8];          // 這台單位的色票（sRGB 數值）
uniform float hit = 0.0;      // 中彈閃白
uniform float burn = 0.0;     // 燒焦程度
const vec3 FIX[7] = vec3[7](vec3(.690, .541, .243), vec3(.906, .376, .290), vec3(.953, .851, .541), vec3(.945, .776, .353), vec3(.620, .831, .816), vec3(.604, .420, .235), vec3(.702, .635, .494));

varying vec3 v_col;
varying vec3 v_lp;
varying vec3 v_ln;
varying vec3 v_wp;
varying vec3 v_wn;
varying vec2 v_inf;
varying vec3 f_col;
varying float f_glow;

void vertex() {
	vec4 q = CUSTOM0 * 255.;
	int key = int(q.x + .5);
	float ao = (q.z > 2.5 && q.z < 3.5) ? 1. : .42 + .58 * CUSTOM0.w;
	v_col = key > 14 ? COLOR.rgb : (key < 8 ? pal[key] : FIX[key - 8]) * ao;
	v_inf = q.yz;
	v_lp = VERTEX; v_ln = NORMAL;
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	v_wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 a = abs(v_ln), c = v_col;
	vec2 uv = a.x > a.y && a.x > a.z ? v_lp.zy : a.y > a.z ? v_lp.xz : v_lp.xy;
	float k = v_inf.y, g = ns(v_lp * 2.6 + v_inf.x), g2 = ns(v_lp * 9. + 3.);
	f_glow = 0.;
	if (k > 2.5 && k < 3.5) { c *= 1.15; f_glow = 1.; }   // 發光件不吃光影
	else {
		c *= .84 + .3 * g;
		if (k > .5 && k < 1.5) {            // 裝甲板：雨痕、鏽斑、掉漆、板縫、鉚釘
			float st = ns(vec3(uv.x * 7., uv.y * .9, v_inf.x)); c *= 1. - .28 * smoothstep(.55, .85, st);
			c = mix(c, vec3(.42, .25, .14), .5 * step(.74, g) * step(.4, g2));
			c = mix(c, c * 1.5 + .1, step(.8, g2) * .6);
			vec2 q = fract(uv / .92 + .5) * .92; float e = min(q.x, q.y);
			if (e < .05) c *= .62; else if (e < .1) c *= 1.14;
			vec2 r = fract(uv / .23) * .23; if (e > .1 && e < .2 && length(r - .115) < .052) c *= 1.32;
		} else if (k > 1.5 && k < 2.5) { c *= .82 + .36 * step(.5, fract(v_lp.y * 1.5 + v_lp.z * 1.5)); c += .12 * step(.78, g2); }   // 砲鋼
		else if (k > 3.5 && k < 4.5) { c *= fract(uv.x / .15) < .5 ? .45 : 1.2; }   // 格柵
		else if (k > 4.5 && k < 5.5) { c *= .8 + .4 * ns(vec3(uv.x * 1.5, uv.y * 11., v_inf.x)); c *= 1. - .3 * step(.76, g2); }   // 木板、石材
		else if (k > 6.5) { float st = ns(vec3(uv.x * 6., uv.y * .8, v_inf.x)); c *= 1. - .24 * smoothstep(.56, .85, st); c *= .96 + .07 * step(.5, ns(v_lp * 15.)); c = mix(c, vec3(.42, .25, .14), .5 * step(.77, g) * step(.42, g2)); c = mix(c, c * 1.4 + .07, step(.84, g2) * .5); }
		else if (k > 5.5) { c *= .86 + .28 * step(.5, fract(uv.x * 2.2 + g * .8)); }   // 帆布
		float lum = dot(c, vec3(.3, .5, .2));
		if (burn > 0.) { float b = burn * (.72 + .6 * g); c = mix(c, vec3(lum) * vec3(.34, .3, .28) + vec3(.02), clamp(b, 0., .96)); }
	}
	f_col = c;
	ALBEDO = vec3(1.);
	ROUGHNESS = 1.; SPECULAR = 0.; METALLIC = 0.;
}

void light() {
	vec3 c = f_col;
	if (f_glow < .5) c = px_shade(c, v_wn.y, dot(NORMAL, LIGHT), ATTENUATION, normalize(v_wn), v_wp, FRAGCOORD.xy);
	if (hit > 0. && hit > bayer(FRAGCOORD.xy) * .9) c = mix(c, vec3(1., .96, .82), .85);
	DIFFUSE_LIGHT += to_linear(clamp(c, 0., 1.));
}
