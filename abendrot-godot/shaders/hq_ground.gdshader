// 前進基地的地面（tools/blender/hq.py 的場景用）：混凝土停機坪、PSP 跑道板、方格鋼絲網（SMT）、泥地與草，上面是輪胎痕和油漬。
// 尺寸照實物：PSP 一片 3.05 × 0.38 公尺、三排洞、錯縫鋪；鋼絲網一格 7.6 公分；混凝土一塊 3.75 公尺。
// 花紋細過一格像素時改畫平均色，鏡頭慢慢擺的時候才不會閃。輪胎痕、油漬、草的分布讀遮罩圖（assets/maps/hq_ground.png，hq_land.py 畫的）。
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec3 rect = vec3(-48.4, -46.4, 76.8);      // 遮罩左上角 x、z，邊長（公尺）；和 hq_land.py 的 RECT 一樣
const vec4 PAD = vec4(-7.5, -7.5, 7.5, 7.5);       // 停機坪
const vec4 HALL = vec4(-14.9, -21.2, 4.9, -7.5);   // 機棚地板
const vec4 WAY = vec4(-60., 3.05, -7.5, 9.15);     // 跑道板滑行道：兩片長
const vec4 SMT = vec4(-16.5, -7.5, -7.5, 3.05);    // 鋼絲網
varying vec3 v_wp;
varying vec3 f_col;
float box(vec2 p, vec4 r) { vec2 d = max(r.xy - p, p - r.zw); return max(d.x, d.y); }      // 離方框的邊多遠（裡面是負的）
void vertex() { v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec2 p = v_wp.xz;
	vec3 m = texture(mask, (p - rect.xy) / rect.z).rgb;
	float fw = max(length(dFdx(p)), length(dFdy(p)));      // 一格像素蓋住地上幾公尺（最長的那個方向）
	vec2 fp = abs(dFdx(p)) + abs(dFdy(p));
	float big = ns(vec3(p * .35, 3.)), mid = ns(vec3(p * 1.5, 7.)), fine = ns(vec3(p * 6., 11.));
	// 泥：乾裂的淺塊、濕的深塊、小石子
	vec3 mud = mix(vec3(.47, .385, .27), vec3(.58, .49, .345), smoothstep(.3, .7, big * .5 + mid * .5));
	mud *= .93 + .12 * step(.55, fine); mud = mix(mud, vec3(.66, .60, .47), step(.90, ns(vec3(p * 9., 5.))) * .6);
	// 草：被踩禿的短草，一叢一叢
	float blade = ns(vec3(p.x * 7. + p.y * 2., p.y * 3.4, 2.));
	vec3 grass = mix(vec3(.385, .405, .235), vec3(.50, .48, .30), smoothstep(.35, .7, mid)); grass *= blade > .58 ? 1.13 : (blade < .32 ? .84 : 1.);
	float tuft = smoothstep(.42, .58, m.b + (mid - .5) * .5 + (fine - .5) * .25);
	vec3 c = mix(mud, grass, tuft);
	float hard = 0.;
	float jag = (fine - .5) * .14;
	if (box(p, SMT) < 0.) {          // 方格鋼絲網：貼在泥上，格子裡露出泥土；兩捲交疊的地方有一條深線
		vec2 g = abs(fract(p / .0762) - .5) / .5; float show = 1. - smoothstep(.022, .055, fw);
		float wire = max(step(.66, g.x), step(.66, g.y)) ;
		vec3 w = mix(c * .9 + vec3(.01, .015, .02), vec3(.50, .47, .41), .35);
		float lap = abs(mod(p.y + .9, 2.1) - 1.05);
		vec3 net = mix(mix(c, w, .55), mix(c * .86, vec3(.60, .56, .49), wire), show);
		if (lap < .07) net *= .68; else if (lap < .15) net *= 1.12;
		c = mix(c, net, step(.34, mid * .6 + big * .5)); hard = .3;
	}
	float way = box(p, WAY);
	if (way < 0.) {                  // 跑道板：長邊橫過車行方向；每一排錯開半片
		float row = floor(p.x / .381), u = fract(p.x / .381) * .381, off = mod(row, 2.) * 1.525, v = mod(p.y - WAY.y + off, 3.05), id = h1(vec3(row, floor((p.y - WAY.y + off) / 3.05), 3.));
		vec3 s = mix(vec3(.53, .50, .44), vec3(.62, .585, .51), id);
		s = mix(s, vec3(.55, .39, .26), .55 * smoothstep(.55, .8, ns(vec3(p.x * 2.2, p.y * .7, id * 9.))));      // 鏽
		float seam = 1. - smoothstep(.05, .14, fp.x), holes = 1. - smoothstep(.03, .075, fw);
		float edge = min(u, .381 - u);
		vec3 a = s;
		if (edge < .020) a = s * .45; else if (edge < .050) a = s * 1.16;                                        // 鉤槽接縫：一條暗縫，旁邊的捲邊反光
		else {                                                                                                  // 三排洞，中間兩條壓出來的溝
			vec2 h = vec2(mod(u - .0635 + .0423, .127) - .0423 - .0, mod(v, .1016) - .0508); h.x = abs(fract((u - .0) / .127) - .5) * .127;
			float r = length(vec2(h.x, h.y)); if (r < .030) a = mix(s * .86, mud * .48, holes); else if (r < .044) a = mix(s, s * 1.14, holes);
		}
		if (v < .035) a = s * .5;
		vec3 pl = mix(s * .84, a, seam);
		float over = smoothstep(.62, .74, mid * .55 + big * .45 + .16 * smoothstep(-.7, 0., way));      // 泥蓋過鋼板
		c = mix(pl, mix(mud, pl, .25), over); hard = 1. - over;
	}
	float pad = box(p, PAD) + jag, hall = box(p, HALL);
	if (pad < 0. || hall < 0.) {     // 混凝土：一塊一塊的深淺、填瀝青的縫、裂紋、磨白的地方；邊緣崩掉
		vec2 q = p / 3.75 + .5, cell = floor(q), e = min(fract(q), 1. - fract(q)) * 3.75; float id = h1(vec3(cell, 5.)), j = min(e.x, e.y);
		vec3 k = mix(vec3(.575, .55, .48), vec3(.655, .63, .555), id); k *= .94 + .12 * mid; k = mix(k, k * 1.08, step(.72, fine));
		float crack = abs(ns(vec3(p * .8, id * 20.)) - .5) + abs(ns(vec3(p * 3.1, 9.)) - .5) * .10;
		if (id > .45 && crack < .016 && j > .1) k *= .68;
		if (j < .035) k *= .46; else if (j < .075) k *= 1.07;
		if (hall < 0.) k *= .90;
		k = mix(k, mud, .5 * smoothstep(.60, .78, big * .4 + mid * .35 + .25 * smoothstep(-1.6, 0., pad)) * step(0., hall));
		if (pad > -.07 && hall > 0.) k *= .62;
		c = k; hard = 1.;
	}
	// 輪胎痕：軟地上壓出深溝和胎紋，硬地上是帶泥的印子
	float tread = .5 + .5 * step(.5, fract((p.x + p.y * .6) * 4.5 + mid)); tread = mix(.75, tread, 1. - smoothstep(.05, .12, fw));
	vec3 rut = mix(c * mix(.62, .86, tread), mix(c * .80, mud * .88, .5) * mix(.88, 1.03, tread), hard);
	c = mix(c, rut, smoothstep(.12, .5, m.r + (fine - .5) * .25) * mix(.95, .7, hard));
	float wet = smoothstep(.25, .6, m.g + (fine - .5) * .2); c = mix(c, c * vec3(.56, .53, .52), wet * .9); c = mix(c, c * .68, smoothstep(.72, .9, m.g));
	f_col = c;
	ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.; METALLIC = 0.;
}
void light() { DIFFUSE_LIGHT += to_linear(clamp(px_shade(f_col, 1., dot(NORMAL, LIGHT), ATTENUATION, vec3(0., 1., 0.), v_wp, FRAGCOORD.xy), 0., 1.)); }
