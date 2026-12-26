// 地面印記（腳印、彈坑焦痕）：平貼地面的小片，吃地面的光影。種類 0＝方形腳印，其他＝不規則的一攤。
// 實例資料的排法和粒子相同（見 particle_common.gdshaderinc）。
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, shadows_disabled, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
varying vec2 v_u;
varying vec4 v_c;
varying vec4 v_m;
varying vec3 v_wp;
varying vec3 f_col;
void vertex() {
	vec3 a = MODEL_MATRIX[0].xyz, pos = MODEL_MATRIX[3].xyz; vec2 sk = MODEL_MATRIX[2].xy;
	v_u = VERTEX.xy * 2.; v_c = COLOR; v_m = vec4(a.y, sk.y, sk.x, a.z);
	float c = cos(a.y), s = sin(a.y); vec2 q = vec2(VERTEX.x * a.x, VERTEX.y * a.x * a.z);
	vec2 w = vec2(c * q.x + s * q.y, -s * q.x + c * q.y), slope = MODEL_MATRIX[1].xy;      // 順著坡度貼
	v_wp = pos + vec3(w.x, dot(w, slope), w.y);
	VERTEX = (VIEW_MATRIX * vec4(v_wp, 1.)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1., -slope.y)), 0.)).xyz;
}
void fragment() {
	float d = length(v_u), al = v_c.a;
	if (v_m.y < .5) { if (abs(v_u.x) > .8 || abs(v_u.y) > .9) discard; }
	else {
		float g = ns(vec3(v_u * 3.2, v_m.z)); float an = atan(v_u.y, v_u.x); float ray = ns(vec3(cos(an) * 5., sin(an) * 5., v_m.z));
		d += (g - .5) * .4 + ray * .35; if (d > 1.) discard; al *= 1. - smoothstep(.35, 1., d);
	}
	if (al < mix(.5, bayer(FRAGCOORD.xy), px_dither)) discard;
	f_col = v_c.rgb;
	ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.;
}
void light() {
	DIFFUSE_LIGHT += to_linear(clamp(px_shade(f_col, 1., dot(NORMAL, LIGHT), ATTENUATION, vec3(0., 1., 0.), v_wp, FRAGCOORD.xy), 0., 1.));
}
