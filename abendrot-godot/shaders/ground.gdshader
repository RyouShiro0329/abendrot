// 地面。有地圖底圖時：顏色與地表種類從底圖查，再依種類加上浪花、水流、犁溝、碎石等細節；陡坡露出岩層。
// 沒有底圖時（單位陳列場）：土黃與枯草綠相間的空地。筆觸一律斜向拉長。
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
#include "common.gdshaderinc"
uniform bool use_map = false;
uniform sampler2D ground_tex : filter_nearest, repeat_disable;
uniform vec4 ground_rect = vec4(-500., -750., 1000., 1500.);   // 底圖左上角的世界座標（x, z）與涵蓋範圍
uniform bool use_feat = false;                                 // 有地面細圖（每格 1 公尺）與距離圖：道路、河岸用距離畫，邊緣才會順
uniform sampler2D feat_tex : filter_linear, repeat_disable;     // 距離圖（線性取樣：距離是連續的）
uniform sampler2D feat_near : filter_nearest, repeat_disable;   // 同一張圖（最近點取樣：讀線的種類）
uniform bool use_field = false;                                // 有田的資料：田界與犁溝方向照資料畫
uniform sampler2D field_tex : filter_linear, repeat_disable;    // R＝離田界多遠（×25.5 公尺）
uniform sampler2D field_near : filter_nearest, repeat_disable;  // G＝犁溝方向（×π）
uniform sampler2D shore_tex : filter_nearest, repeat_disable;   // 低潮線：每公尺（東西向）一個南北座標，浪花與濕沙照它畫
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
		if (use_feat) jt = jt * .55 + (vec2(ns(vec3(P * 1.9, 5.)), ns(vec3(P * 1.9, 23.))) - .5) * .7;
		vec4 gt = texture(ground_tex, (P + jt * 1.3 - ground_rect.xy) / ground_rect.zw);
		float m = floor(gt.a * 255. + .5);
		c = gt.rgb;
		if (m == 3.) {            // 海：往岸邊推的浪花
			float u = P.y - texture(shore_tex, vec2((P.x - ground_rect.x) / ground_rect.z, .5)).r;
			float fo = fract((u * .16 + TIME * .18) + (s - .5) * .25);
			c = mix(c, vec3(.80, .82, .78), step(.86, fo) * smoothstep(-26., -2., u) * .8);
			c = mix(c, c * 1.12, step(.8, t) * .6);
		} else if (m == 4.) {     // 河：順流的亮紋
			float fo = fract(P.y * .08 - TIME * .25 + (s - .5) * .3);
			c = mix(c, c * 1.18 + .03, step(.88, fo) * .6);
			c = mix(c, c * .9, step(.75, t) * .5);
		} else if (!use_feat) {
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
		if (use_feat) {
			vec3 ft = texture(feat_tex, (P - ground_rect.xy) / ground_rect.zw).rgb * 255.;
			float kind = floor(texture(feat_near, (P - ground_rect.xy) / ground_rect.zw).g * 255. + .5);
			float bank = ft.b * .1;                                   // 到河心的距離（公尺）
			float big = ns(vec3(P * .045, 31.)), fine = ns(vec3(P * 2.6, 9.)), dab = ns(vec3(P * 3.3, 41.));
			if (m != 3. && m != 4.) {
				c *= .9 + .18 * a;
				if (m == 1.) {             // 田：一塊田一個方向的犁溝，深淺兩色；田邊留一圈雜草
					float fcoord, edge;
					if (use_field) {
						vec2 fuv = (P - ground_rect.xy) / ground_rect.zw;
						float fa = texture(field_near, fuv).g * 3.14159265;
						fcoord = P.x * cos(fa + 1.5708) + P.y * sin(fa + 1.5708);                  // 犁溝順著田塊的長邊
						edge = texture(field_tex, fuv).r * 25.5;
					} else {
						fcoord = fract(sin(dot(floor(P / 40.), vec2(12.9, 78.2))) * 437.5) > .5 ? P.x : P.y;
						vec2 fc = fract(vec2(P.x + 4. * sin(P.y * .045), P.y + 4. * sin(P.x * .05)) / 40.);
						edge = min(min(fc.x, 1. - fc.x), min(fc.y, 1. - fc.y)) * 40.;
					}
					float fur = fract(fcoord * .8 + (s - .5) * .18);
					c *= fur < .34 ? .84 : (fur > .72 ? 1.08 : .97);
					c = mix(c, c * 1.16 + .02, step(.86, dab) * .7);                        // 殘株
					if (edge < 1.3 + (s - .5) * 1.4) c = mix(vec3(.42, .50, .29), vec3(.36, .43, .25), step(.5, t));
				} else if (m == 2.) {      // 沙：平行岸線的波紋、近水的濕沙、零星卵石
					float u = P.y - texture(shore_tex, vec2((P.x - ground_rect.x) / ground_rect.z, .5)).r;
					float rip = fract(P.y * .38 + ns(vec3(P * .09, 3.)) * 3. + (s - .5) * .25);
					c *= (rip < .1 && big > .4) ? .92 : 1.;                                  // 波紋只在一塊一塊的地方出現，不要整片都是
					c *= .96 + .09 * step(.55, big);
					c = mix(c, c * vec3(.74, .76, .78), smoothstep(9., 2., u + (a - .5) * 5.));
					c = mix(c, vec3(.36, .34, .30), step(.93, fine) * .8);
					c = mix(c, c * 1.1, step(.9, dab) * .5);
				} else if (m == 10.) {     // 卵石堤：深淺相間的石頭
					float pb = ns(vec3(P * 4.2, 13.));
					c *= pb < .3 ? .74 : (pb > .68 ? 1.14 : .96);
				} else if (m == 11.) {     // 林地：落葉與暗土
					c *= .86 + .2 * a;
					c = mix(c, vec3(.27, .30, .19), step(.56, s) * .6);
					c = mix(c, vec3(.47, .42, .26), step(.88, dab) * .7);
				} else if (m == 7.) { c *= .94 + .1 * step(.5, ns(vec3(P * .4, 2.))); c = mix(c, c * .8, step(.85, ns(vec3(P * 1.3, 6.))) * .6); }
				else if (m == 9.) {        // 鎮上的鋪石
					vec2 cb = fract(P * vec2(1.6, 1.6) + vec2(floor(P.y * 1.6) * .5, 0.));
					c *= (cb.x < .12 || cb.y < .12) ? .78 : (.94 + .14 * step(.5, ns(vec3(floor(P * 1.6), 2.))));
				} else {                   // 草地：深淺三種草塊、斜向筆觸、零星枯草與野花
					c = big > .62 ? mix(c, vec3(.60, .60, .36), .45) : (big < .34 ? c * vec3(.84, .92, .82) : c);
					c = mix(c, c * .86, step(.7, t));
					c = mix(c, c * 1.12 + vec3(.02, .02, 0.), step(.8, s) * .55);
					c = mix(c, vec3(.74, .70, .46), step(.95, dab) * step(.5, big) * .8);
					c = mix(c, c * .78, step(.9, fine) * .5);
				}
				// 河岸：越靠近水越濕，最外一圈是踩爛的泥
				if (bank < 11.5 + (a - .5) * 3.) c = mix(c, mix(vec3(.37, .30, .21), vec3(.29, .25, .19), step(.5, t)), bank < 8.8 + (s - .5) * 1.6 ? .92 : .5);
			} else if (m == 4. && bank < 25. && bank > 5.2 + (s - .5) * 1.2) c = mix(c, c * 1.16 + .04, .7);   // 岸邊淺水
			// 線狀地物：用到中心線的距離畫（dr＝距離÷半寬），邊緣抖一點才不會像尺畫的
			float dr = ft.r * .01 + (s - .5) * .22 + (ns(vec3(P * .8, 51.)) - .5) * .2;
			if (kind > .5 && m != 3. && m != 4.) {
				if (kind == 1.) {          // 土路：兩道車轍、中間長草、路肩乾草
					vec3 rc = vec3(.50, .41, .31) * (.9 + .2 * a);
					if (dr < 1.) {
						c = rc;
						c = mix(c, c * 1.12, step(.75, t) * .6);
						if (abs(dr - .52) < .11) c = rc * (fine > .8 ? .62 : .76);                 // 車轍
						else if (dr < .2 && dab > .42) c = mix(vec3(.42, .49, .28), vec3(.50, .52, .31), step(.6, t));   // 中間的草
						c = mix(c, vec3(.62, .58, .50), step(.94, fine) * .8);                     // 碎石
						if (dr > .86) c = mix(c, vec3(.60, .55, .38), .6);
					} else if (dr < 1.3) c = mix(c, vec3(.56, .54, .34), step(.35, dab) * .7);
				} else if (kind == 2.) {   // 鋪面路：補丁、裂縫、路緣
					vec3 rc = vec3(.48, .455, .41);
					if (dr < 1.) {
						c = rc * (.93 + .12 * step(.5, ns(vec3(P * .5, 61.))));
						c = mix(c, c * .8, step(.86, ns(vec3(P * 1.4, 6.))) * .7);
						c = mix(c, c * 1.1, step(.8, t) * .5);
						if (dr < .1 && fract((P.x + P.y) * .12) < .5) c *= 1.12;                  // 路中央磨亮
						if (dr > .88) c = rc * .74;
					} else if (dr < 1.22) c = mix(c, vec3(.52, .50, .36), step(.4, dab) * .6);
				} else if (kind == 3.) {   // 鐵道：道碴
					if (dr < 1.) { float gb = ns(vec3(P * 5., 71.)); c = vec3(.38, .345, .315) * (gb < .3 ? .78 : (gb > .7 ? 1.16 : 1.)); }
					else if (dr < 1.35) c = mix(c, vec3(.44, .41, .33), step(.45, dab) * .7);
				} else if (kind == 4.) {   // 小徑：踩出來的窄土路
					if (dr < .9) c = vec3(.40, .33, .25) * (.9 + .24 * a) * (fine > .82 ? .8 : 1.);
					else if (dr < 1.5) c = mix(c, vec3(.52, .50, .32), step(.4, dab) * .6);
				} else if (kind == 5.) {   // 壕溝：溝底暗、溝緣翻出來的土亮
					if (dr < .55) c = vec3(.30, .25, .19) * (.9 + .2 * a);
					else if (dr < 1.) c = vec3(.46, .38, .28) * (.9 + .25 * s);
					else if (dr < 1.25) c = mix(c, vec3(.50, .43, .30), step(.4, dab) * .7);
				}
			}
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
