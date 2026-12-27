// 砲彈落點的警戒圈（scripts/battle/fall_mark.gd）：外圈＝爆風範圍，內圈隨砲彈接近往中心縮，縮過的地方鋪斜紋。
// 不用半透明：線條與斜紋是實色，其餘挖空。遠看時線條至少留一個多像素寬，不會斷成虛線。
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform float radius = 16.;
uniform float left = 1.;          // 1＝剛開火，0＝落地
const vec3 EDGE = vec3(.86, .12, .10);       // 和敵人外框同一種紅
const vec3 HOT = vec3(.98, .62, .16);
const vec3 HATCH = vec3(.62, .11, .08);
void vertex() {
	VERTEX.y += .12;
	// 往鏡頭方向拉近一點，貼著地面不會和地面互相閃爍，也不會被短草蓋掉；車輛和房屋還是擋得住
	vec4 e = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	float d = length(e.xyz);
	POSITION = PROJECTION_MATRIX * vec4(e.xyz * (1. - min(.5 / d, .3)), 1.);
}
void fragment() {
	float r = length(UV), px = max(fwidth(r), .001);
	float wide = max(.42, px * 1.3);
	float ring = left * (radius - 1.4);
	vec3 c = vec3(-1.);
	float tick = abs(fract(atan(UV.y, UV.x) / 6.2831853 * 16.) - .5) / 16. * 6.2831853 * r;      // 十六個朝內的短刻度
	if (r > radius - wide || (r > radius - 1.5 && tick < max(.16, px * .6))) c = EDGE;
	else if (abs(r - ring) < max(.26, px * .8)) c = HOT;
	else if (r > ring && r < radius - 1.7 && fract((UV.x + UV.y) / 2.4) < .25) c = HATCH;
	if (c.x < 0.) discard;
	ALBEDO = to_unshaded(c);
}
