// 單位與場景物件的表面：頂點帶色鍵、零件編號、材質種類、環境遮蔽（CUSTOM0），顏色由色票決定
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"

uniform vec3 pal[8];          // 這台單位的色票（sRGB 數值）
uniform float hit = 0.0;      // 中彈閃白
uniform float burn = 0.0;     // 燒焦程度
uniform float dark = 0.0;     // 發光件熄了（1＝沒電：探照燈的玻璃變暗）
// 合批畫的零件（units/warship.gd），這三個數值每一件不同，寫在 INSTANCE_CUSTOM 的 x、y、z；沒有合批的是 0
// 以下是戰地百科的檢視（ui/book/book_stage.gd 每幀設定）；戰場上都是預設值，不作用
uniform vec3 cut_eye;         // 切開：鏡頭位置
uniform vec3 cut_at;          // 切開：要看的部位中心
uniform float cut_r = 0.0;    // 切開：範圍（0＝不切）
uniform float ghost = 0.0;    // 透視：外殼畫成網點，這是鏤空的比例（0～1）
uniform vec4 armor = vec4(0.0);      // 裝甲檢視：正面、側面、背面、頂面的裝甲值（全 0＝不是裝甲檢視）
uniform vec3 armor_fwd = vec3(0.0, 0.0, 1.0);   // 這台單位的正面朝哪裡（世界座標）
uniform float armor_pen = 140.0;     // 拿來比的穿深（座機穿甲彈）
uniform float plain = 0.0;    // 線描：不管原本的顏色，全部當成淺色的素坯，只留板縫、鉚釘、格柵
const vec3 FIX[7] = vec3[7](vec3(.690, .541, .243), vec3(.906, .376, .290), vec3(.953, .851, .541), vec3(.945, .776, .353), vec3(.620, .831, .816), vec3(.604, .420, .235), vec3(.702, .635, .494));

varying vec3 v_col;
varying vec3 v_lp;
varying vec3 v_ln;
varying vec3 v_wp;
varying vec3 v_wn;
varying vec2 v_inf;
varying vec3 f_col;
varying float f_glow;
varying vec3 v_each;

void vertex() {
	v_each = INSTANCE_CUSTOM.xyz;
	vec4 q = CUSTOM0 * 255.;
	int key = int(q.x + .5);
	float ao = (q.z > 2.5 && q.z < 3.5) ? 1. : .42 + .58 * CUSTOM0.w;
	v_col = plain > .5 ? vec3(.93, .88, .76) * ao : key > 14 ? COLOR.rgb : (key < 8 ? pal[key] : FIX[key - 8]) * ao;
	v_inf = q.yz;
	v_lp = VERTEX; v_ln = NORMAL;
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	v_wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (cut_r > 0. && book_cut(v_wp, cut_eye, cut_at, cut_r, FRAGCOORD.xy)) discard;
	if (ghost > 0. && bayer(FRAGCOORD.xy) < ghost) discard;
	vec3 a = abs(v_ln), c = v_col;
	vec2 uv = a.x > a.y && a.x > a.z ? v_lp.zy : a.y > a.z ? v_lp.xz : v_lp.xy;
	float k = v_inf.y, g = ns(v_lp * 2.6 + v_inf.x), g2 = ns(v_lp * 9. + 3.);
	f_glow = 0.;
	if (plain > .5) {
		vec2 q = fract(uv / .92 + .5) * .92; float e = min(q.x, q.y);
		if (k > .5 && k < 1.5) { vec2 r = fract(uv / .23) * .23; if (e < .035) c *= .5; else if (e > .1 && e < .2 && length(r - .115) < .04) c *= .55; }
		else if (k > 3.5 && k < 4.5) c *= fract(uv.x / .15) < .4 ? .45 : 1.;
	} else if (k > 2.5 && k < 3.5) { bool off = max(dark, v_each.z) > .5; c *= off ? .3 : 1.15; f_glow = off ? 0. : 1.; }   // 發光件不吃光影
	else {
		c *= .84 + .3 * g;
		if (k > .5 && k < 1.5) {            // 裝甲板：雨痕、鏽斑、掉漆、板縫、鉚釘
			float st = ns(vec3(uv.x * 7., uv.y * .9, v_inf.x)); c *= 1. - .28 * smoothstep(.55, .85, st);
			c = mix(c, vec3(.42, .25, .14), .5 * step(.74, g) * step(.4, g2));
			c = mix(c, c * 1.5 + .1, step(.8, g2) * .6);
			vec2 q = fract(uv / .92 + .5) * .92; float e = min(q.x, q.y);
			if (e < .05) c *= .62; else if (e < .1) c *= 1.14;
			vec2 r = fract(uv / .23) * .23; if (e > .1 && e < .2 && length(r - .115) < .052) c *= 1.32;
		} else if (k > 1.5 && k < 2.5) { c *= .82 + .36 * step(.5, fract(v_lp.y * 1.5 + v_lp.z * 1.5)); c += .12 * step(.78, g2); }   // 砲鋼
		else if (k > 3.5 && k < 4.5) {      // 格柵：遠到一個像素塞得下半條紋的時候改畫平均色，不然整片會冒出水波紋、一轉動就閃（雷達站 7.4 公尺的天線一直在轉）
			float w = uv.x / .15; c *= mix(fract(w) < .5 ? .45 : 1.2, .82, smoothstep(.3, .5, fwidth(w)));
		}
		else if (k > 4.5 && k < 5.5) { c *= .8 + .4 * ns(vec3(uv.x * 1.5, uv.y * 11., v_inf.x)); c *= 1. - .3 * step(.76, g2); }   // 木板、石材
		else if (k > 6.5) { float st = ns(vec3(uv.x * 6., uv.y * .8, v_inf.x)); c *= 1. - .24 * smoothstep(.56, .85, st); c *= .96 + .07 * step(.5, ns(v_lp * 15.)); c = mix(c, vec3(.42, .25, .14), .5 * step(.77, g) * step(.42, g2)); c = mix(c, c * 1.4 + .07, step(.84, g2) * .5); }
		else if (k > 5.5) { c *= .86 + .28 * step(.5, fract(uv.x * 2.2 + g * .8)); }   // 帆布
		float lum = dot(c, vec3(.3, .5, .2));
		float soot = max(burn, v_each.y);
		if (soot > 0.) { float b = soot * (.72 + .6 * g); c = mix(c, vec3(lum) * vec3(.34, .3, .28) + vec3(.02), clamp(b, 0., .96)); }
	}
	if (armor.x > 0.) {                  // 裝甲檢視：照這一面的裝甲和穿深比，染成綠（打得穿）、黃（不一定）、紅（會跳彈），和準星的穿深指示同一套門檻
		vec3 n = normalize(v_wn);
		float f = dot(n, armor_fwd);
		float ar = abs(n.y) > .6 ? armor.w : (f > .5 ? armor.x : (f < -.5 ? armor.z : armor.y));
		float r = ar / max(armor_pen, 1.);   // 這一面的裝甲是穿深的幾成：越薄越綠，接近穿深轉黃，超過轉紅（漸層，才看得出哪一面比較薄）
		vec3 tone = r < .55 ? mix(vec3(.2, .8, .42), vec3(.62, .8, .3), smoothstep(.1, .55, r)) : (r < .9 ? mix(vec3(.62, .8, .3), vec3(.95, .76, .24), smoothstep(.55, .9, r)) : mix(vec3(.95, .76, .24), vec3(.86, .24, .2), smoothstep(.9, 1.1, r)));
		float lum = dot(c, vec3(.3, .5, .2));
		c = mix(c, tone * (plain > .5 ? .1 + .85 * lum : .5 + 1.15 * lum), .86);
	}
	f_col = c;
	ALBEDO = vec3(1.);
	ROUGHNESS = 1.; SPECULAR = 0.; METALLIC = 0.;
}

void light() {
	vec3 c = f_col;
	if (f_glow < .5) c = px_shade(c, v_wn.y, dot(NORMAL, LIGHT), ATTENUATION, normalize(v_wn), v_wp, FRAGCOORD.xy);
	float flash = max(hit, v_each.x);
	if (flash > 0. && flash > bayer(FRAGCOORD.xy) * .9) c = mix(c, vec3(1., .96, .82), .85);
	DIFFUSE_LIGHT += to_linear(clamp(c, 0., 1.));
}
