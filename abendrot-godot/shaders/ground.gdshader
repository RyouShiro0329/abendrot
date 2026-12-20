// 地面：土黃、枯草綠、泥褐，筆觸斜向拉長；陡坡露出岩層
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
varying vec3 v_wp;
varying vec3 v_wn;
varying vec3 f_col;
void vertex() { v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; v_wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 p = v_wp.xz;
	vec2 q = mat2(vec2(.86, .5), vec2(-.5, .86)) * p;
	float a = ns(vec3(q.x * .10, q.y * .22, 1.)) * .6 + ns(vec3(q.x * .33, q.y * .8, 4.)) * .4;
	float s = ns(vec3(q.x * .7, q.y * 3., 7.)), t = ns(vec3(q.x * 1.1, q.y * 5.2, 2.));
	vec3 och = vec3(.68, .59, .42), lit = vec3(.76, .68, .50), grs = vec3(.50, .54, .35), dg = vec3(.39, .45, .30);
	vec3 c = mix(och, lit, smoothstep(.5, .75, s));
	float gr = smoothstep(.44, .6, a + (s - .5) * .22); c = mix(c, mix(grs, dg, step(.6, t)), gr * .9);
	c = mix(c, c * .86, step(.7, t) * (1. - gr));
	c = mix(c, c * .8, step(.83, ns(vec3(p * 2.6, 9.))) * .6);
	float st = 1. - normalize(v_wn).y; float bd = fract(v_wp.y * 1.3 + ns(vec3(p * .4, 3.)) * .8);
	vec3 rk = mix(vec3(.55, .49, .41), vec3(.44, .39, .34), step(.62, bd)) * (.88 + .24 * s);
	c = mix(c, rk, smoothstep(.32, .5, st));
	f_col = c * .97;
	ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.;
}
void light() {
	DIFFUSE_LIGHT += to_linear(clamp(px_shade(f_col, v_wn.y, dot(NORMAL, LIGHT), ATTENUATION, normalize(v_wn), v_wp, FRAGCOORD.xy), 0., 1.));
}
