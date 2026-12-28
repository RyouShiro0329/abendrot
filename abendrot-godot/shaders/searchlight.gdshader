// 探照燈（scripts/battle/searchlight.gd）：同一支畫兩種東西。
// pool＝0：空中的光柱，中間密、邊緣疏，離燈越遠越淡；pool＝1：照在地上的光圈，中間密，邊緣一圈實線。
// 不用半透明：照網點挖空，亮的地方是實色（docs/ART_STYLE.md：煙、火用網點鏤空）。
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform float pool = 0.;
uniform float power = 1.;         // 剛點亮、快熄滅時變淡
uniform vec3 tint = vec3(.98, .94, .72);
varying vec3 v_n;
varying vec3 v_view;
void vertex() {
	vec4 e = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	v_n = mat3(MODELVIEW_MATRIX) * NORMAL;
	v_view = e.xyz;
	// 地上的光圈往鏡頭拉近一點，不和地面互相閃爍（和落點警戒圈同一個做法）
	float d = length(e.xyz);
	POSITION = PROJECTION_MATRIX * vec4(e.xyz * (1. - (pool > .5 ? min(.35 / d, .3) : 0.)), 1.);
}
void fragment() {
	float k;
	if (pool > .5) {
		float r = length(UV);
		if (r > 1.) discard;
		float px = max(fwidth(r), .001);
		k = r > 1. - max(.035, px * 1.2) ? 1. : mix(.5, .26, smoothstep(.2, .9, r));      // 邊緣一圈實線：遠看也分得出照到哪裡
	} else {
		float face = abs(dot(normalize(v_n), normalize(v_view)));
		k = smoothstep(.05, .9, face) * mix(.42, .10, UV.y);
	}
	if (bayer(FRAGCOORD.xy) > k * power) discard;
	ALBEDO = to_unshaded(tint);
}
