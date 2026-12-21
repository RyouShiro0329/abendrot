// 受損圖：每個部位依耐久染色，但保留模型原本的明暗細節（照舊版：原色與「染色×原色亮度」以 0.15：0.85 混合），不吃場景光
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 tint : source_color = vec4(0.42, 0.78, 0.36, 1.0);
uniform vec3 pal[8];          // 這個模型的色票（sRGB 數值）
const vec3 FIX[7] = vec3[7](vec3(.690, .541, .243), vec3(.906, .376, .290), vec3(.953, .851, .541), vec3(.945, .776, .353), vec3(.620, .831, .816), vec3(.604, .420, .235), vec3(.702, .635, .494));
varying vec3 v_col;
varying float v_shade;
void vertex() {
	vec4 q = CUSTOM0 * 255.;
	int key = int(q.x + .5);
	float ao = (q.z > 2.5 && q.z < 3.5) ? 1. : .42 + .58 * CUSTOM0.w;
	v_col = key > 14 ? COLOR.rgb : (key < 8 ? pal[key] : FIX[key - 8]) * ao;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_shade = dot(n, normalize(vec3(0.35, 0.8, -0.45))) * 0.5 + 0.5;
}
void fragment() {
	float lum = dot(v_col, vec3(0.299, 0.587, 0.114));
	vec3 c = mix(v_col, tint.rgb * (0.62 + 0.55 * lum), 0.85) * (0.55 + 0.6 * v_shade);
	ALBEDO = c;
	ALPHA = tint.a;
}
