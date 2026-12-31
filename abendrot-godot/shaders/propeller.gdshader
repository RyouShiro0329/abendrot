// 轉到看不清楚的螺旋槳：一圓盤的網點，四片槳葉各拖著一段殘影，槳尖一圈黃（英國飛機的槳尖漆 4 吋黃漆，轉起來是一圈黃環）。
// 不用半透明，照疏密挖洞；沒有編號畫面，所以圓盤不會有外輪廓。模型是一片正方形（world/allies.gd 的 disc()），圓盤轉，殘影跟著轉
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"

const float BLADES = 4.;
const float HUB = .2;         // 整流罩以內不畫（占半徑的幾成）
const float TIP = .94;        // 從這裡到槳尖是黃漆
varying vec2 v_at;

void vertex() { v_at = VERTEX.xy; }

void fragment() {
	float r = length(v_at) * UV2.x;                                  // UV2.x＝半徑的倒數
	if (r > 1. || r < HUB) discard;
	float a = fract(atan(v_at.y, v_at.x) * BLADES / 6.2832);         // 離前一片槳葉多遠：1＝槳葉本身，往回越拖越淡
	float dense = .14 + .5 * smoothstep(.35, 1., a) * (1. - .35 * r);
	bool tip = r > TIP;
	if (tip) dense = max(dense, .42);
	if (bayer(FRAGCOORD.xy) > dense) discard;
	ALBEDO = to_unshaded(tip ? vec3(.80, .66, .26) : vec3(.23, .22, .20));
}
