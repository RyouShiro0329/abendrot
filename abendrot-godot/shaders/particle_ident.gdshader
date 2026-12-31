// 粒子（編號畫面）：形狀和顏色版相同，寫入「粒子」旗標，後製就不會在粒子上描邊。
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, shadows_disabled;
#include "particle_common.gdshaderinc"
void fragment() {
	vec3 c = v_c.rgb;
	if (!particle_pixel(FRAGCOORD.xy, c)) discard;
	ALBEDO = vec3(v_clear > .5 ? 244. : 239., 169., 114.) / 255.;   // 旗標＝粒子的編碼（見 ident.gdshader：n＝16064）；不太吃霧的零件編號是 1
}
