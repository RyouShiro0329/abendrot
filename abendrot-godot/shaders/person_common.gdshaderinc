// 人物共用：一個人是一片立著的四邊形，依鏡頭方位、仰角、遠近從圖集挑一格（圖集格式見 tools/blender/people/photo.py 的 pack()）。
// 圖集的深度讓每個像素回到它在 3D 裡的位置：站在艙口裡，艙口前緣擋得住腰，伸到前面的手又不會被擋住。
#include "common.gdshaderinc"
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec4 levels[8];            // 各級：左上角 x、y，一格的寬、高（像素）
uniform float ppm[8];              // 各級：每公尺幾格，由大到小
uniform float row_el[8];           // 各排的仰角（弧度）
uniform float row_lean[8];         // 各排的圖往後倒多少（弧度）
uniform vec2 frame;                // 一格是幾公尺
uniform vec3 centre;               // 圖中央在人身上的位置（原點是腰）
uniform float span;                // 深度的範圍（±公尺）
uniform float pal_y;               // 色票那一列
uniform int rows = 2;
uniform int turns = 8;             // 一圈拍幾個方位
uniform int dir = 0;               // 第幾個方位、第幾排：people.gd 挑好（有遲滯，才不會來回抖）
uniform int row = 0;

varying vec2 v_xy;                 // 這一點在圖上的位置（公尺，中央是 0）
varying flat vec4 v_cell;          // 這一格的左上角 x、y，每公尺幾格（z），遠的時候零件併在一起（w＝1）
varying flat vec4 v_photo;         // 拍照的方位、仰角（弧度）、這一排的傾斜修正、人的大小

// 拍照時鏡頭的三個軸（人的座標）：右、上、朝鏡頭
mat3 photo_axes(float az, float el) {
	vec3 x = vec3(cos(az), 0., -sin(az)), z = vec3(sin(az) * cos(el), sin(el), cos(az) * cos(el));
	return mat3(x, cross(z, x), z);
}

// 四邊形的一角 → 人的座標
vec3 person_vertex(vec2 xy, mat4 model, mat4 inv_view, mat4 proj, float view_h, out vec4 cell, out vec4 photo) {
	bool flat_cam = proj[3][3] > .5;          // 正投影＝太陽在算影子：照太陽的方向挑圖，影子才是那個方向看過去的外形
	mat4 inv = inverse(model);
	vec3 eye = flat_cam ? normalize((inv * vec4(inv_view[2].xyz, 0.)).xyz) * 50. : (inv * vec4(inv_view[3].xyz, 1.)).xyz - centre;
	float az = atan(eye.x, eye.z), up = atan(eye.y, length(eye.xz));
	int d = dir, r = row;
	float turn = 6.2831853 / float(turns);
	if (flat_cam) {
		d = int(floor(az / turn + float(turns) + .5)) % turns; r = 0;
		for (int i = 1; i < rows; i++) if (abs(row_el[i] - up) < abs(row_el[r] - up)) r = i;
	}
	float size = length(model[1].xyz);
	float want = flat_cam ? 32. : abs(proj[1][1]) * view_h * .5 / max(length(eye), .1), el = row_el[r], lean = row_lean[r], a = float(d) * turn;
	int k = 0;
	for (int i = 1; i < 8; i++) if (ppm[i] >= want * .84) k = i;      // 挑「圖上一格≈畫面一格」的那一級
	vec4 c = levels[k];
	cell = vec4(c.x + float(d) * c.z, c.y + float(r) * c.w, ppm[k], ppm[k] < 40. ? 1. : 0.);
	photo = vec4(a, el, tan(el - lean), size);
	return centre + vec3(cos(az), 0., -sin(az)) * xy.x + (vec3(0., cos(lean), 0.) - vec3(sin(az), 0., cos(az)) * sin(lean)) * xy.y / cos(el - lean);
}

// 讀圖集的一格。回傳 false＝這裡沒有人；near＝比四邊形靠近鏡頭多少公尺
bool person_texel(vec2 xy, vec4 cell, float slope, out vec4 t, out float near) {
	ivec2 q = ivec2(floor(vec2(xy.x + frame.x * .5, frame.y * .5 - xy.y) * cell.z)), size = ivec2(round(frame * cell.z));
	t = vec4(0.); near = 0.;
	if (q.x < 0 || q.y < 0 || q.x >= size.x || q.y >= size.y) return false;
	t = floor(texelFetch(atlas, ivec2(cell.xy) + q, 0) * 255. + .5);
	near = ((t.b / 252.) * 2. - 1.) * span - xy.y * slope;
	return t.a > 16.;
}

// 往鏡頭的方向移 near 公尺（鏡頭座標）；影子則往後退，人才不會被自己的影子蓋住
vec3 person_shift(vec3 v, float near, mat4 proj) {
	if (proj[3][3] > .5) return v + vec3(0., 0., near - .35);
	return v * (1. - near / length(v));
}
float person_depth(vec3 v, mat4 proj) { vec4 c = proj * vec4(v, 1.); return c.z / c.w * .5 + .5; }
