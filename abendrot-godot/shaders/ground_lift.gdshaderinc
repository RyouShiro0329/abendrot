// 地面的高低由顯示卡算：每一塊地共用同一張平的格子，高度從高度圖讀（world/terrain.gd）。
// 以前出擊的時候用程式把一百二十多萬個頂點一個一個算出來，手機要等好幾秒（主人 2027-01-01：「沒辦法點了就很順暢的進入」）。
// 顏色和編號兩個畫面要一模一樣，所以寫在這裡共用。
uniform bool lift = false;      // false＝網格自己就有高低（剪開坑口的那幾塊、外海那片平面）
uniform highp sampler2D height_tex : filter_nearest, repeat_disable;
uniform vec4 height_rect;       // 第一個格點的世界座標（x, z）、格距（x, z）
uniform bool has_shore = false;
uniform highp sampler2D coast_tex : filter_nearest, repeat_disable;      // 低潮線：從 coast_x 起每公尺一個 z
uniform float coast_x = 0.;
// 和 terrain.gd 的 _drawn() 一樣：低潮線以外的海床一律攤平在海面上
float ground_h(ivec2 g) {
	g = clamp(g, ivec2(0), textureSize(height_tex, 0) - 1);
	float h = texelFetch(height_tex, g, 0).r;
	if (h >= 0. || !has_shore) return h;
	int x = clamp(int(round(height_rect.x + float(g.x) * height_rect.z - coast_x)), 0, textureSize(coast_tex, 0).x - 1);
	return height_rect.y + float(g.y) * height_rect.w < texelFetch(coast_tex, ivec2(x, 0), 0).r ? 0. : h;
}
void ground_lift(mat4 model, inout vec3 v, inout vec3 n) {
	if (!lift) return;
	vec2 at = (model * vec4(v, 1.)).xz;
	ivec2 g = ivec2(round((at - height_rect.xy) / height_rect.zw));
	v.y = ground_h(g);
	n = normalize(vec3((ground_h(g - ivec2(1, 0)) - ground_h(g + ivec2(1, 0))) / (2. * height_rect.z), 1., (ground_h(g - ivec2(0, 1)) - ground_h(g + ivec2(0, 1))) / (2. * height_rect.w)));
}
