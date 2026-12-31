// 人物（編號畫面）：外形和顏色版相同，寫法和 ident.gdshader 一樣。遠的時候把零件併成皮膚、帽子、衣服三種，不然一兩格一條線會糊成黑的
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "person_common.gdshaderinc"
uniform float obj = 0.0;
uniform float flag = 0.0;
const int FAR[8] = int[8](0, 1, 2, 3, 1, 3, 3, 2);

void vertex() {
	vec4 cell, photo;
	v_xy = VERTEX.xy * frame;
	VERTEX = person_vertex(v_xy, MODEL_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE.y, cell, photo);
	v_cell = cell; v_photo = photo;
}

void fragment() {
	vec4 t; float near;
	if (!person_texel(v_xy, v_cell, v_photo.z, t, near)) discard;
	DEPTH = person_depth(person_shift(VERTEX, near * v_photo.w, PROJECTION_MATRIX), PROJECTION_MATRIX);
	int part = int(t.a) / 32;
	if (v_cell.w > .5) part = FAR[part];
	int n = 40 + part + 64 * int(obj + .5) + 16064 * int(flag * 2. + .5);
	ALBEDO = (64. + 5. * vec3(float(n % 39), float((n / 39) % 39), float(n / 1521))) / 255.;
}
