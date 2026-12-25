// 標題畫面的封面圖：偽裝網隨風擺動（主人 2026-12-23：偽裝網看起來像圖片，要整體都有在動的感覺）。
// 做法是取樣時把位置挪一點：偽裝網釘在上面的地方不動，越往下垂的網繩擺得越多；風大的時候（和雨斜的程度同一個節奏）擺得多。
// 座標是封面的 1774 × 887。edge 是偽裝網的下緣（＝掩體開口的上緣，和 ui/title_scene.gd 的 MASK 上面那一段同一組點），
// 垂下來的網繩比這條線再低一些，所以範圍往下多算 HANG。
// 試過讓左邊掛著的帆布也擺：它很暗、又在標題字後面的壓暗層底下，挪幾個像素畫面上完全沒有差別，所以沒做。
// 注意：smoothstep 的下限要小於上限（寫反的結果規格上不保證）；要反過來用就寫 1.0 - smoothstep(小, 大, x)。
shader_type canvas_item;
uniform float t = 0.0;
uniform vec3 gain = vec3(1.0);        // 亮度（開場淡入、閃電提亮）
uniform vec2 edge[7];
const vec2 COVER = vec2(1774.0, 887.0);
const float HANG = 70.0;

float edge_y(float x) {
	if (x <= edge[0].x) return edge[0].y + (edge[0].x - x) * 0.6;
	for (int i = 0; i < 6; i++) {
		if (x <= edge[i + 1].x) return mix(edge[i].y, edge[i + 1].y, (x - edge[i].x) / (edge[i + 1].x - edge[i].x));
	}
	return edge[6].y;
}

void fragment() {
	vec2 p = UV * COVER;
	float gust = 0.6 + 0.4 * sin(t * 0.85);
	float low = edge_y(p.x) + HANG;                                  // 垂掛的網繩最低到這裡
	float net = smoothstep(540.0, 640.0, p.x) * (1.0 - smoothstep(low - 26.0, low, p.y)) * pow(clamp(p.y / max(low, 1.0), 0.0, 1.0), 1.5);
	vec2 d = net * gust * vec2(sin(t * 1.15 + p.x * 0.011) * 4.6 + sin(t * 2.4 + p.x * 0.043 + p.y * 0.02) * 1.4, cos(t * 0.95 + p.x * 0.017) * 2.2);
	vec4 c = texture(TEXTURE, (p - d) / COVER);
	COLOR = vec4(c.rgb * gain, 1.0);
}
