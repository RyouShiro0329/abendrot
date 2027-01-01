// 編號畫面，一個網格裡有很多樣東西的版本（前進基地，tools/blender/hq.py）：物件編號寫在頂點資訊的第一格（15＋編號），
// 整個場景併成幾個網格畫，外輪廓還是一樣一樣分開。寫法和 ident.gdshader 一樣。
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
varying flat vec2 v_id;
void vertex() { v_id = vec2(CUSTOM0.y, CUSTOM0.x) * 255.; }
void fragment() {
	int n = (int(v_id.x + .5) & 63) + 64 * (int(v_id.y + .5) - 15);
	ALBEDO = (64. + 5. * vec3(float(n % 39), float((n / 39) % 39), float(n / 1521))) / 255.;
}
