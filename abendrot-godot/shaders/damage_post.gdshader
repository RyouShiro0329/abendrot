// 受損圖的後製（照舊版 pipe.inset）：外輪廓、部位之間的分界線、上緣亮邊，敵機的還有深藍格線底。
// 顏色來自受損圖小畫面本身（TEXTURE），編號來自同一個小畫面另外畫的編號圖（id_tex，每個部位一個物件編號）。
shader_type canvas_item;
uniform sampler2D id_tex : filter_nearest, repeat_disable;
uniform bool grid = true;          // 敵機：深藍格線底；座機：透明底
uniform float cell = 9.0;          // 格線間距（受損圖像素）

// 解開編號圖（編法見 ident.gdshader）：回傳（零件、物件），沒有東西的地方物件是 0
vec2 ident(vec2 uv) {
	vec4 t = texture(id_tex, uv);
	if (t.a < .5) return vec2(0.);
	ivec3 d = clamp(ivec3(round((t.rgb * 255. - 64.) / 5.)), ivec3(0), ivec3(38));
	int n = d.r + 39 * d.g + 1521 * d.b;
	return vec2(float(n & 63), float((n >> 6) % 251));
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE, uv = UV;
	vec4 c = texture(TEXTURE, uv);
	vec2 i = ident(uv);
	vec2 D[4] = vec2[4](vec2(0., -1.), vec2(1., 0.), vec2(0., 1.), vec2(-1., 0.));
	float edge = 0., seam = 0., hi = 0.;
	for (int k = 0; k < 4; k++) {
		vec2 j = ident(uv + D[k] * px);
		if (i.y < .5) { if (j.y > .5) edge = 1.; }                  // 機體外面一圈：深色外輪廓
		else if (abs(j.y - i.y) > .5) { if (j.y < .5) { if (k == 0) hi = 1.; } else if (k == 0 || k == 3) seam = 1.; }   // 不同部位交界
		else if (abs(j.x - i.x) > .5 && (k == 0 || k == 3)) seam = max(seam, .45);   // 同一部位的不同零件
	}
	if (edge > 0.) c = vec4(.09, .07, .055, 1.);
	else if (i.y > .5) {
		if (seam > 0.) c.rgb = mix(c.rgb, c.rgb * vec3(.34, .30, .32), seam * .85);
		else if (hi > 0.) c.rgb = c.rgb * 1.18 + .03;
	} else if (c.a < .5) {                                             // 底（殘影的網點空隙也算底）
		if (grid) {
			vec2 p = floor(uv / px);
			bool line = mod(p.x, cell) < 1. || mod(p.y, cell) < 1.;
			c = vec4(line ? vec3(.12, .19, .23) : vec3(.065, .1, .125), 1.);
		} else c = vec4(0.);
	}
	COLOR = c;
}
