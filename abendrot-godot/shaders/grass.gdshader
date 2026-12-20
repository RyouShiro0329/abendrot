// 草叢（顏色畫面）：越高越亮，法線一律朝上，所以整叢受光一致
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "grass_common.gdshaderinc"
varying vec3 f_col;
void fragment() { f_col = v_col * (.72 + .5 * v_h); ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.; }
void light() {
	vec3 n = normalize(vec3(.1, 1., .1));
	DIFFUSE_LIGHT += to_linear(clamp(px_shade(f_col, n.y, dot(n, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.)).xyz)), ATTENUATION, n, v_wp, FRAGCOORD.xy), 0., 1.));
}
