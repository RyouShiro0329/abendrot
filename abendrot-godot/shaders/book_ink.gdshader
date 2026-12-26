// 戰地百科的插圖：把像素畫面（PixelView）畫成紙上的線描圖。背景透明，底下的紙和格線透得出來。
// ink＝1 線描（只留線條和淡淡的調子），0＝原本的顏色（原色、裝甲檢視）。lit＝1 時，有編號的像素就是正在看的部位，塗上土黃底。
// 介面風格的底是深色時（dark＝1）像藍圖那樣反過來：線條是亮的、機體是深色的底。
// 天空在 post.gdshader 換成桃紅色的鑰匙（keyed），這裡看到鑰匙就當成紙。
shader_type canvas_item;
uniform sampler2D id_tex : filter_nearest, repeat_disable;
uniform float ink = 1.0;
uniform float lit = 0.0;
uniform float dark = 0.0;                                     // 1＝底是深色的：線描改成亮線（藍圖）
uniform vec3 tone : source_color = vec3(.149, .133, .102);    // 線的顏色
const vec3 INK = vec3(.149, .133, .102);

// 解開編號圖（編法見 ident.gdshader）：回傳（有沒有編號、旗標）
vec2 ident(vec2 uv) {
	ivec3 d = clamp(ivec3(round((texture(id_tex, uv).rgb * 255. - 64.) / 5.)), ivec3(0), ivec3(38));
	int n = d.r + 39 * d.g + 1521 * d.b;
	return vec2(n > 0 ? 1. : 0., float(n / 16064));
}

bool paper(vec3 c) { return c.r > .97 && c.g < .03 && c.b > .97; }

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 i = ident(UV);
	if (paper(c)) {                      // 紙：只有緊貼著模型的那一圈畫外輪廓
		float edge = 0.;
		vec2 D[4] = vec2[4](vec2(0., -1.), vec2(1., 0.), vec2(0., 1.), vec2(-1., 0.));
		for (int k = 0; k < 4; k++) {
			vec2 q = clamp(UV + D[k] * px, px * .5, 1. - px * .5);
			vec2 j = ident(q);
			if (j.x > .5 && j.y != 1. && !paper(texture(TEXTURE, q).rgb)) edge = 1.;
		}
		COLOR = vec4(ink > .5 ? tone : mix(INK, tone, dark), edge * (ink > .5 ? 1. : 1. - dark * .45));
	} else if (i.y == 1.) COLOR = vec4(c, .92);      // 火光與煙
	else {
		float l = dot(c, vec3(.3, .55, .15));
		float a = clamp((.74 - l) * 1.5, 0., 1.);
		a = a * a * .55 + a * .45;                    // 亮部留白、線條壓深
		vec3 line = tone;
		float b = a;                                  // 線描用的濃淡
		if (dark > .5) {                              // 藍圖：比旁邊暗的那一格就是線條，畫成亮的；明暗只留一點點
			float near = 0.;
			vec2 D[4] = vec2[4](vec2(0., -1.), vec2(1., 0.), vec2(0., 1.), vec2(-1., 0.));
			for (int k = 0; k < 4; k++) {
				vec3 q = texture(TEXTURE, clamp(UV + D[k] * px, px * .5, 1. - px * .5)).rgb;
				if (!paper(q)) near = max(near, dot(q, vec3(.3, .55, .15)));
			}
			line = mix(tone * .09, tone, clamp((near - l) * 2.4 + clamp(l, 0., 1.) * .22, 0., 1.));
			b = 1.;
		}
		if (ink < .5) COLOR = vec4(c, lit > .5 && i.x < .5 ? .35 : 1.);
		else if (lit > .5) COLOR = i.x > .5 ? vec4(mix(vec3(.83, .66, .27), INK, a), 1.) : vec4(line, b * .42);
		else COLOR = vec4(line, b);
	}
}
