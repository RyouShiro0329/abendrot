// 受損圖：整個部位一個顏色（依耐久），只用法線做一點明暗，不吃場景光
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 tint : source_color = vec4(0.42, 0.78, 0.36, 1.0);
varying float v_shade;
void vertex() { vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); v_shade = dot(n, normalize(vec3(0.35, 0.8, -0.45))) * 0.5 + 0.5; }
void fragment() { ALBEDO = tint.rgb * (0.62 + 0.55 * v_shade); ALPHA = tint.a; }
