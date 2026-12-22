// 標題畫面的封面圖：偽裝網與左邊掛著的帆布隨風擺動（主人 2026-12-23：偽裝網看起來像圖片，要整體都有在動的感覺）。
// 做法是取樣時把位置挪一點：偽裝網釘在上面的地方不動，越往下垂的邊緣擺得越多；風大的時候（和雨斜的程度同一個節奏）擺得多。
// 座標是封面的 1774 × 887。roof 是偽裝網下緣的幾個點（和 ui/title_scene.gd 滴水的位置同一組）。
shader_type canvas_item;
uniform float t = 0.0;
uniform vec3 gain = vec3(1.0);        // 亮度（開場淡入、閃電提亮）
uniform vec2 roof[12];
const vec2 COVER = vec2(1774.0, 887.0);

float roof_y(float x) {
	if (x <= roof[0].x) return roof[0].y + (roof[0].x - x) * 0.35;
	for (int i = 0; i < 11; i++) {
		if (x <= roof[i + 1].x) return mix(roof[i].y, roof[i + 1].y, (x - roof[i].x) / (roof[i + 1].x - roof[i].x));
	}
	return roof[11].y;
}

void fragment() {
	vec2 p = UV * COVER;
	float gust = 0.6 + 0.4 * sin(t * 0.85);
	// 偽裝網：下緣以上才算網；離下緣越近（垂下來的部分）擺得越多
	float ry = roof_y(p.x) + 16.0;
	float net = smoothstep(560.0, 660.0, p.x) * step(p.y, ry) * pow(clamp(p.y / max(ry, 1.0), 0.0, 1.0), 1.6);
	net *= smoothstep(ry, ry - 10.0, p.y) * 0.75 + 0.25;          // 最底下的網繩邊緣收一點，不要把後面的天空拉出破口
	vec2 d = net * gust * vec2(sin(t * 1.15 + p.x * 0.011) * 3.8 + sin(t * 2.4 + p.x * 0.043 + p.y * 0.02) * 1.2, cos(t * 0.95 + p.x * 0.017) * 2.0);
	// 左邊掛著的帆布：上面掛著不動，下襬輕輕晃
	vec2 q = (p - vec2(505.0, 330.0)) / vec2(125.0, 320.0);
	float tarp = smoothstep(1.0, 0.35, length(q)) * clamp((p.y - 60.0) / 560.0, 0.0, 1.0);
	d.x += tarp * gust * sin(t * 0.8 + p.y * 0.012) * 4.0;
	vec4 c = texture(TEXTURE, (p - d) / COVER);
	COLOR = vec4(c.rgb * gain, 1.0);
}
