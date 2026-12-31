// 後製：外輪廓、零件線、上緣亮邊、天空、遠景霧、顏色分階。全畫面一片，畫在低解析度畫面的最後。
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D id_tex : filter_nearest, repeat_disable;
uniform float lines = 1.0;      // 邊線開關
uniform float quant = 1.0;      // 顏色分階開關
uniform float far = 170.0;
uniform vec2 fog_range = vec2(-1.0);   // 霧從多遠開始、到多遠全白（公尺）；負的＝照平常（鏡頭最遠距離的 55%～97%）
uniform float keyed = 0.0;      // 戰地百科的插圖：天空換成桃紅色的鑰匙，book_ink.gdshader 再把它變成透明
uniform int debug = 0;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

// 解開編號畫面：回傳（零件、物件、旗標），旗標 0＝一般、1＝粒子、2＝敵人
vec3 ident(vec2 uv) {
	ivec3 d = clamp(ivec3(round((texture(id_tex, uv).rgb * 255. - 64.) / 5.)), ivec3(0), ivec3(38));
	int n = d.r + 39 * d.g + 1521 * d.b;
	return vec3(float(n & 63), float((n >> 6) % 251), float(n / 16064));
}

float lin_depth(vec2 uv, mat4 ip) {
	float d = texture(depth_tex, uv).r;
	vec4 v = ip * vec4(vec3(uv, d) * 2. - 1., 1.);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1. / VIEWPORT_SIZE, uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	vec3 i = ident(uv);
	float dr = texture(depth_tex, uv).r;
	bool pt = i.b > .5 && i.b < 1.5;
	float z = lin_depth(uv, INV_PROJECTION_MATRIX);
	if (lines > .5 && !pt) {
		float dk = 0., in1 = 0., hi = 0.; bool red = false;
		// 上、右、下、左（畫面座標 y 朝下，所以「上」是 -y）
		vec2 D[4] = vec2[4](vec2(0., -1.), vec2(1., 0.), vec2(0., 1.), vec2(-1., 0.));
		for (int k = 0; k < 4; k++) {
			vec2 q = clamp(uv + D[k] * px, px * .5, 1. - px * .5);
			vec3 j = ident(q); if (j.b > .5 && j.b < 1.5) continue;
			float y = lin_depth(q, INV_PROJECTION_MATRIX);
			if (abs(j.g - i.g) > .5) { if (y < z) { dk = 1.; if (j.b > 1.5 && i.b < 1.5) red = true; } else if (k == 0) hi = 1.; }
			else if (i.g > .5) {
				if (abs(j.r - i.r) > .5) { if (z - y > .22) in1 = max(in1, .8); else if (k == 2 || k == 1) in1 = max(in1, .42); else if (k == 0) hi = max(hi, .8); }
				else if (z - y > .5) in1 = max(in1, .7);
			}
		}
		if (dk > 0.) c = red ? vec3(.86, .12, .10) : mix(c * .2, vec3(.15, .115, .09), .75);
		else if (in1 > 0.) c = mix(c, c * vec3(.34, .30, .32), in1);
		else if (hi > 0.) c = c * (1. + .22 * hi) + .03 * hi;
	}
	float y01 = 1. - uv.y;
	// 天空：黃昏漸層。Godot 4.7 的深度是反過來的（遠＝0），舊寫法 dr >= .99999 永遠不成立，天空整片被當成最遠的霧（2026-12-21 對照舊版時發現）；兩種都認
	if (dr <= .00001 || dr >= .99999) {
		c = mix(vec3(.93, .62, .36), vec3(.42, .33, .40), smoothstep(.35, 1., y01));
		c = mix(c, vec3(.98, .78, .48), (1. - smoothstep(0., .3, y01)) * .6);
	} else {                       // 遠景霧，分 5 階
		float f = fog_range.x < 0. ? smoothstep(far * .55, far * .97, z) : smoothstep(fog_range.x, fog_range.y, z);
		if (pt && i.r > .5) f *= .35;      // 過場裡遠處的爆炸：全照霧染的話，和天空一個顏色，看不出來
		c = mix(c, vec3(.80, .56, .38), floor(f * 5. + mix(.5, bayer(FRAGCOORD.xy), px_dither) * .999) / 5.);
	}
	if (quant > .5) c = floor(clamp(c, 0., 1.) * 20. + .5 + (bayer(FRAGCOORD.xy) - .5) * .5 * px_dither) / 20.;
	if (keyed > .5 && (dr <= .00001 || dr >= .99999)) c = vec3(1., 0., 1.);
	if (debug == 1) c = vec3(i.r / 63., fract(i.g * .37), i.b * .5);
	if (debug == 4) c = texture(screen_tex, uv).rgb;
	if (debug == 3) c = vec3(floor(uv.x * 64.) / 255., floor(uv.x * 256.) / 255., texture(screen_tex, uv).r);
	ALBEDO = to_unshaded(clamp(c, 0., 1.));
}
