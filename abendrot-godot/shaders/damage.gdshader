// 受損圖（照舊版 xr.js 的 XMOD／GHOST）：表面紋路與光影分階和戰場上的單位一樣（光從固定方向來，不吃場景光），
// 再把每個部位依耐久染色：原色與「染色×原色亮度」以 0.15：0.85 混合。被打掉的部位（ghost＝1）畫成網點半透明的青灰色殘影。
shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.42, 0.78, 0.36, 1.0);
uniform vec3 pal[8];          // 這個模型的色票（sRGB 數值）
uniform float ghost = 0.0;
uniform float hit = 0.0;      // 剛被打中閃白
const vec3 FIX[7] = vec3[7](vec3(.690, .541, .243), vec3(.906, .376, .290), vec3(.953, .851, .541), vec3(.945, .776, .353), vec3(.620, .831, .816), vec3(.604, .420, .235), vec3(.702, .635, .494));
const vec3 SUN_DIR = vec3(0.55, 0.95, 0.42);
varying vec3 v_col;
varying vec3 v_lp;
varying vec3 v_ln;
varying vec3 v_wn;
varying vec3 v_wp;
varying vec2 v_inf;
void vertex() {
	vec4 q = CUSTOM0 * 255.;
	q.z = mod(q.z + .5, 16.) - .5;      // 高 4 位是稜邊磨損（unit.gdshader），這裡用不到
	int key = int(q.x + .5);
	float ao = (q.z > 2.5 && q.z < 3.5) ? 1. : .42 + .58 * CUSTOM0.w;
	v_col = key > 14 ? COLOR.rgb : (key < 8 ? pal[key] : FIX[key - 8]) * ao;
	v_inf = q.yz;
	v_lp = VERTEX; v_ln = NORMAL;
	v_wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	vec3 c = v_col;
	if (ghost > .5) {
		float l = dot(c, vec3(.3, .5, .2));
		float f = 1. - abs(dot(normalize(NORMAL), normalize(-VERTEX)));
		f = .24 + .76 * f * f;
		if (bayer(FRAGCOORD.xy) > f) discard;
		ALBEDO = to_unshaded(clamp(mix(vec3(.30, .44, .50), vec3(.62, .80, .84), f) * (.75 + .5 * l), 0., 1.));
	} else {
		vec3 a = abs(v_ln), n = normalize(v_wn);
		float L = floor((.27 + .13 * n.y + .6 * max(dot(n, normalize(SUN_DIR)), 0.)) * 6. + .5) / 6.;   // 光影分階（同 px_shade，6 階）
		vec2 uv = a.x > a.y && a.x > a.z ? v_lp.zy : a.y > a.z ? v_lp.xz : v_lp.xy;
		float k = v_inf.y, g = ns(v_lp * 2.6 + v_inf.x);
		if (k > 2.5 && k < 3.5) c *= 1.15;
		else {
			c *= .84 + .3 * g;
			if (k > .5 && k < 1.5) {            // 裝甲板的板縫（同 unit.gdshader）
				vec2 q = fract(uv / .92 + .5) * .92; float e = min(q.x, q.y);
				if (e < .05) c *= .62; else if (e < .1) c *= 1.14;
			} else if (k > 3.5 && k < 4.5) { c *= fract(uv.x / .15) < .5 ? .45 : 1.2; }
			c = px_shade(c, n.y, dot(n, normalize(SUN_DIR)), 1., n, vec3(1e5), FRAGCOORD.xy);
		}
		float lum = dot(v_col, vec3(.3, .5, .2));
		// 染色也照光影分階明暗，才看得出面與面的轉折（舊版只有原色那 15% 有光影，小畫面上整台糊成一片）
		// 明暗的幅度拉大（暗面 0.45、亮面 1.3），板縫與紋路也留在染色裡（乘上原色相對自己亮度的變化），小畫面上才看得出裝甲板、砲管、履帶的層次
		float detail = clamp(dot(c, vec3(.3, .5, .2)) / max(lum * (.27 + .73 * L), .04), .55, 1.5);
		c = mix(c, tint.rgb * (.62 + .55 * lum) * (.22 + .82 * L) * mix(1., detail, .8), .88);
		if (hit > 0. && hit > bayer(FRAGCOORD.xy) * .9) c = mix(c, vec3(1., .96, .82), .85);
		ALBEDO = to_unshaded(clamp(c, 0., 1.));
	}
}
