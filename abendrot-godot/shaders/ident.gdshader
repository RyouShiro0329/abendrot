// 編號畫面：紅＝零件編號、綠＝物件編號、藍＝旗標（1＝敵人，0.5＝粒子）。後製靠它找外輪廓與零件線。
shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// 編號不能直接當顏色寫：這個算繪器會把很暗的數值壓掉（已實測，20/255 以下明顯失真）。
// 所以把「零件 6 位元、物件、旗標」合成一個整數，拆成三個 39 進位的數字，各用 64～254 之間、每 5 一階的亮度存。
uniform float obj = 0.0;
uniform float flag = 0.0;     // 0＝一般、0.5＝粒子、1＝敵人
varying float v_part;
void vertex() { v_part = CUSTOM0.y * 255.; }
void fragment() {
	int n = (int(v_part + .5) & 63) + 64 * int(obj + .5) + 16064 * int(flag * 2. + .5);
	ivec3 d = ivec3(n % 39, (n / 39) % 39, n / 1521);
	ALBEDO = mix(vec3(0.), (64. + 5. * vec3(d)) / 255., step(.5, float(n)));
}
