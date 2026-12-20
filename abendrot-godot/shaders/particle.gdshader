// 粒子（顏色畫面）：煙、塵、閃光、火花、火焰。不吃光影，用網點或硬邊挖洞，不用半透明。
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, shadows_disabled;
#include "particle_common.gdshaderinc"
void fragment() {
	vec3 c = v_c.rgb;
	if (!particle_pixel(FRAGCOORD.xy, c)) discard;
	ALBEDO = to_unshaded(clamp(c, 0., 1.));
}
