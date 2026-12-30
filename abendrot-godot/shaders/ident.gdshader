// 編號畫面：紅＝零件編號、綠＝物件編號、藍＝旗標（1＝敵人，0.5＝粒子）。後製靠它找外輪廓與零件線。
shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
#include "roll.gdshaderinc"
// 編號不能直接當顏色寫：這個算繪器會把很暗的數值壓掉（已實測，20/255 以下明顯失真）。
// 所以把「零件 6 位元、物件、旗標」合成一個整數，拆成三個 39 進位的數字，各用 64～254 之間、每 5 一階的亮度存。
uniform float obj = 0.0;
uniform float flag = 0.0;     // 0＝一般、0.5＝粒子、1＝敵人
// 戰地百科的切開與透視（和 unit.gdshader 同一組；被切掉或畫成網點的外殼不能留下外輪廓）
uniform vec3 cut_eye;
uniform vec3 cut_at;
uniform float cut_r = 0.0;
uniform float ghost = 0.0;
varying float v_part;
varying vec3 v_wp;
void vertex() {
	float moving;
	v_part = CUSTOM0.y * 255.;
	roll_move(CUSTOM1, CUSTOM2, VERTEX, NORMAL, v_part, moving);      // 履帶與輪子：和 unit.gdshader 走到同一個位置
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	if (cut_r > 0. && book_cut(v_wp, cut_eye, cut_at, cut_r, FRAGCOORD.xy)) discard;
	if (ghost > 0.) discard;
	int n = (int(v_part + .5) & 63) + 64 * int(obj + .5) + 16064 * int(flag * 2. + .5);
	ivec3 d = ivec3(n % 39, (n / 39) % 39, n / 1521);
	ALBEDO = mix(vec3(0.), (64. + 5. * vec3(d)) / 255., step(.5, float(n)));
}
