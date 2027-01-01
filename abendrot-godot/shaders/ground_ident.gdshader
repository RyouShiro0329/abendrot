// 地面在編號畫面裡是 0（不描邊）：和 ident.gdshader 的物件編號 0 一樣全黑，只差高低從高度圖讀。
shader_type spatial;
render_mode unshaded, cull_back;
#include "ground_lift.gdshaderinc"
void vertex() { ground_lift(MODEL_MATRIX, VERTEX, NORMAL); }
void fragment() { ALBEDO = vec3(0.); }
