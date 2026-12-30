// 船的浪花：平貼海面的一片，照船的外形畫出船頭推開的水、往兩側散開的艏波、貼著船舷的白邊、船尾螺旋槳的白浪。
// 花紋固定在世界座標上（船開過去，泡沫留在原地），鏤空不用半透明（docs/ART_STYLE.md）。船停下來 power 降到 0 就整片不見。
// 尺寸照 world/landing_craft.gd：船頭在 z=9、船尾 -9、半寬 3.2。
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
uniform float power = 0.0;     // 0＝停著，1＝全速
varying vec3 v_wp;
varying vec2 v_lp;
varying vec3 f_col;
void vertex() { v_lp = VERTEX.xz; v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	if (abs(v_lp.x) < 2.75 && abs(v_lp.y) < 8.8) discard;                             // 船身裡面沒有浪：船一歪，甲板比浪花低，白浪會從艙底透出來
	float x = abs(v_lp.x), z = v_lp.y, back = 9. - z, wob = ns(vec3(v_wp.xz * .55, TIME * .7)) - .5;
	float f = 0.;
	float arm = 3.3 + max(back, 0.) * .3 + wob * .9;                                  // 艏波：約 17 度往後散開，越遠越寬越淡
	f = max(f, (1. - smoothstep(.25, .55 + back * .045, abs(x - arm))) * step(0., back) * (1. - back / 34.));
	if (z > -9. && z < 9.2) f = max(f, 1. - smoothstep(.15, .95, x - 3.15 + wob * .5));                // 船舷白邊
	if (z > 8.6) f = max(f, 1.1 - smoothstep(.0, 1.7, z - 9. + wob + x * .12));                      // 船頭推開的水
	if (z < -8.6) { float w = 2.3 + (-9. - z) * .07; f = max(f, (1. - smoothstep(w * .55, w, x + wob)) * (1. - (-9. - z) / 27.)); }   // 船尾白浪
	float g = ns(vec3(v_wp.xz * vec2(1.5, .9), TIME * .5)) * .6 + ns(vec3(v_wp.xz * 3.4, TIME * .8 + 4.)) * .4;
	float k = f * power * 1.25 - g;
	if (k < 0.) discard;
	f_col = k > .22 ? vec3(.86, .88, .84) : vec3(.56, .68, .66);
	ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.;
}
void light() {
	DIFFUSE_LIGHT += to_linear(clamp(px_shade(f_col, 1., .9, ATTENUATION, vec3(0., 1., 0.), v_wp, FRAGCOORD.xy), 0., 1.));
}
