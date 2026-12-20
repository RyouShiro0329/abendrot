// 草叢（編號畫面）：寫 0，和地面一樣不描邊，但會擋住後面物件的編號
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "grass_common.gdshaderinc"
void fragment() { ALBEDO = vec3(0.); }
