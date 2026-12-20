// 地面。有地圖底圖時：顏色與地表種類從底圖查，再依種類加上浪花、水流、犁溝、碎石等細節；陡坡露出岩層。
// 沒有底圖時（單位陳列場）：土黃與枯草綠相間的空地。筆觸一律斜向拉長。
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
uniform bool use_map = false;
uniform sampler2D ground_tex : filter_nearest, repeat_disable;
uniform vec4 ground_rect = vec4(-500., -750., 1000., 1500.);   // 底圖左上角的世界座標（x, z）與涵蓋範圍
uniform float mirror = 1.0;                                    // 東西鏡像（世界 x＝mirror × 底圖 X）
varying vec3 v_wp;
varying vec3 v_wn;
varying vec3 f_col;
void vertex() { v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; v_wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 p = v_wp.xz;
	vec2 q = mat2(vec2(.86, .5), vec2(-.5, .86)) * p;
	float a = ns(vec3(q.x * .10, q.y * .22, 1.)) * .6 + ns(vec3(q.x * .33, q.y * .8, 4.)) * .4;
	float s = ns(vec3(q.x * .7, q.y * 3., 7.)), t = ns(vec3(q.x * 1.1, q.y * 5.2, 2.));
	vec3 c;
	if (use_map) {
		vec2 P = vec2(p.x * mirror, p.y);
		vec2 jt = vec2(ns(vec3(P * .5, 11.)), ns(vec3(P * .5, 17.))) - .5;   // 格子邊界抖一下，不要一格一格的
		vec4 gt = texture(ground_tex, (P + jt * 1.3 - ground_rect.xy) / ground_rect.zw);
		float m = floor(gt.a * 255. + .5);
		c = gt.rgb;
		if (m == 3.) {            // 海：往岸邊推的浪花
			float u = P.y - (-665. + 7. * sin(P.x * .021 + .4));
			float fo = fract((u * .16 + TIME * .18) + (s - .5) * .25);
			c = mix(c, vec3(.80, .82, .78), step(.86, fo) * smoothstep(-26., -2., u) * .8);
			c = mix(c, c * 1.12, step(.8, t) * .6);
		} else if (m == 4.) {     // 河：順流的亮紋
			float fo = fract(P.y * .08 - TIME * .25 + (s - .5) * .3);
			c = mix(c, c * 1.18 + .03, step(.88, fo) * .6);
			c = mix(c, c * .9, step(.75, t) * .5);
		} else {
			c *= .88 + .2 * a; c = mix(c, c * .87, step(.72, t));
			if (m == 1.) {        // 田：一塊田一個方向的犁溝
				float fur = step(.5, fract((fract(sin(dot(floor(P / 40.), vec2(12.9, 78.2))) * 437.5) > .5 ? P.x : P.y) * .85 + (s - .5) * .15));
				c *= .92 + .12 * fur;
			} else if (m == 5.) { c *= .9 + .25 * s; }
			else if (m == 6.) { c *= .75 + .4 * step(.5, fract(P.x * 1.25 + P.y * 1.25)); }
			else if (m == 7.) { c *= .94 + .1 * step(.5, ns(vec3(P * .4, 2.))); c = mix(c, c * .8, step(.85, ns(vec3(P * 1.3, 6.))) * .6); }
			else if (m == 8.) { c *= .8 + .25 * s; }
			else if (m == 11.) { c = mix(c, vec3(.30, .36, .22), step(.6, s) * .5); }
			else { c = mix(c, c * .82, step(.83, ns(vec3(P * 2.6, 9.))) * .5); c = mix(c, vec3(.58, .57, .38), step(.78, s) * .35); }
		}
	} else {
		vec3 och = vec3(.68, .59, .42), lit = vec3(.76, .68, .50), grs = vec3(.50, .54, .35), dg = vec3(.39, .45, .30);
		c = mix(och, lit, smoothstep(.5, .75, s));
		float gr = smoothstep(.44, .6, a + (s - .5) * .22); c = mix(c, mix(grs, dg, step(.6, t)), gr * .9);
		c = mix(c, c * .86, step(.7, t) * (1. - gr));
		c = mix(c, c * .8, step(.83, ns(vec3(p * 2.6, 9.))) * .6);
	}
	float st = 1. - normalize(v_wn).y; float bd = fract(v_wp.y * 1.3 + ns(vec3(p * .4, 3.)) * .8);
	vec3 rk = mix(vec3(.55, .49, .41), vec3(.44, .39, .34), step(.62, bd)) * (.88 + .24 * s);
	c = mix(c, rk, smoothstep(.32, .5, st));
	f_col = c * .97;
	ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.;
}
void light() {
	DIFFUSE_LIGHT += to_linear(clamp(px_shade(f_col, v_wn.y, dot(NORMAL, LIGHT), ATTENUATION, normalize(v_wn), v_wp, FRAGCOORD.xy), 0., 1.));
}
