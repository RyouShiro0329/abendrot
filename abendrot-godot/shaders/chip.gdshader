// 碎塊：一堆小方塊，顏色來自實例顏色，光影照畫風規格
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
varying vec3 v_col;
varying vec3 v_wp;
varying vec3 v_wn;
void vertex() { v_col = COLOR.rgb; v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; v_wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.; }
void light() { DIFFUSE_LIGHT += to_linear(clamp(px_shade(v_col, v_wn.y, dot(NORMAL, LIGHT), ATTENUATION, normalize(v_wn), v_wp, FRAGCOORD.xy), 0., 1.)); }
