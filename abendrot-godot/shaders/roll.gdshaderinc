// 履帶與輪子怎麼動（unit.gdshader 與 ident.gdshader 共用，影子也照這個走）。
// 每個頂點帶著自己的動法（CUSTOM1、CUSTOM2），由 tools/roll_mesh.gd 補進網格；行走距離由 scripts/units/rolling.gd 設定。
// 沒開動過的車 roll 是 (0,0,0)，頂點、顏色都和沒有這套東西時一模一樣；網格沒帶資料的物件讀到預設值 (0,0,0,1)，c 是 0，也不受影響。
uniform vec3 roll = vec3(0.);         // x、y＝左側、右側往前走了多遠（網格自己的單位）；z＝泥和亮斑浮現的程度（開過幾公尺後是 1，停車也留著）

const int R_RING = 1, R_WHEEL = 7, R_LINK = 2, R_RISE = 3, R_SINK = 4, R_ROD = 5, R_BAND = 6;

vec2 r_turn(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }

// 移動一個頂點。how＝CUSTOM1、at＝CUSTOM2（各欄位的意思見 tools/roll_mesh.gd 開頭）；p、n＝位置與法線（車身側面圖用 y、z）；part＝零件編號。
// 回傳花紋座標：輪子是 (離輪心的 y、z÷半徑, 編號, 1)，履帶是 (第幾節, 一圈幾節, 節距, 2；帶身上要自己畫縫的是 3)，其他是 0。
// mixed＝顏色要從「停著時」換成「走動時」（CUSTOM2.w）多少
vec4 roll_move(vec4 how, vec4 at, inout vec3 p, inout vec3 n, inout float part, out float mixed) {
	mixed = 0.;
	int code = int(abs(how.w) + .5), kind = code & 7, extra = (code >> 3) & 63;
	if (roll.z <= 0. || kind == 0 || (kind == R_RING && how.z == 0.)) return vec4(0.);
	float dist = how.w > 0. ? roll.x : roll.y;
	mixed = roll.z;
	if (kind == R_WHEEL) {
		vec2 r = p.yz - how.xy;
		float a = dist * how.z, jump = at.y > 0. ? floor(a / at.y) * at.y : 0.;     // 只做了一半的齒圈：轉一齒就跳回來，花紋補上跳掉的角度
		p.yz = how.xy + r_turn(r, a - jump);
		n.yz = r_turn(n.yz, a - jump);
		return vec4(r_turn(r, -jump) * how.z, at.x, 1.);
	}
	if (kind == R_RING) {                   // 轉車台的走行輪：輪軸朝圓心，往橋轉的方向滾
		vec3 r = p - vec3(at.y, how.xy);
		vec2 go = normalize(vec2(how.y, -at.y)), side = vec2(-go.y, go.x), q = vec2(r.y, dot(r.xz, go)), m = vec2(n.y, dot(n.xz, go));
		vec2 q2 = r_turn(q, dist * how.z), m2 = r_turn(m, dist * how.z);
		vec2 flat_ = side * dot(r.xz, side) + go * q2.y, flat_n = side * dot(n.xz, side) + go * m2.y;
		p = vec3(at.y, how.xy) + vec3(flat_.x, q2.x, flat_.y);
		n = vec3(flat_n.x, m2.x, flat_n.y);
		return vec4(q * how.z, at.x, 1.);
	}
	if (kind == R_ROD) { p.yz += r_turn(how.xy, dist * how.z) - how.xy; return vec4(0.); }
	float d = dist / at.z, whole = floor(d), t = d - whole;
	whole = mod(whole, at.y);
	if (code >= 512) {                      // 零件編號兩個一組輪流用，節與節之間才描得出縫；編號要跟著板子走，不然每走一節縫就閃一次
		float back = at.x - whole; back += back < -.5 ? at.y : 0.;
		if (abs(fract(at.x + .25) - .25) > .01) part = floor(part * .5 + .01) * 2.;       // 併成一長條的板子：走動時不描固定的縫
		else if (mod(at.x - back, 2.) > .5) part += mod(part, 2.) > .5 ? -1. : 1.;
	}
	if (kind == R_BAND) return vec4(at.x - whole - t, at.y, at.z, (extra & 1) == 1 ? 3. : 2.);
	vec2 way;                               // 這一點往哪裡走
	if (abs(how.z) > 0.) {
		vec2 r = p.yz - how.xy;
		way = vec2(-r.y, r.x) * sign(how.z);
		p.yz = how.xy + r_turn(r, how.z * t);
		n.yz = r_turn(n.yz, how.z * t);
		way = r_turn(way, how.z * t);
	} else { way = how.xy; p.yz += way * t; }
	if (kind != R_LINK) {                   // 沿著朝外的方向沉進帶身，或從帶身裡長出來
		float deep = float(extra - 32) / 250. * (kind == R_SINK ? t : (1. - t) * roll.z);
		p.yz -= normalize(vec2(way.y, -way.x)) * deep;
	}
	mixed = max(roll.z * step(1., at.w), t * step(at.w, 1.));      // 敵方：陰影從這一節的漸漸變成下一節的；友軍：換成前後幾節的平均色
	return vec4(at.x - whole, at.y, at.z, 2.);
}

vec3 r_color(float packed) { float g = mod(packed, 65536.); return vec3(floor(packed / 65536.), floor(g / 256.), mod(g, 256.)) / 255.; }

float r_hash(float a, float b) { vec2 p = fract(vec2(a, b) * vec2(.1031, .1130) + .07); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }

// 花紋座標 → 是哪一節（跟著板子走的編號）。內插過的數字會差一點點，先湊回整數，不然同一節裡會冒出雜點
float r_link(vec4 r) { float n = floor(r.y + .5); return floor(mod(floor(r.x + .5) + .25, n)); }

// 履帶板與輪子上的泥和磨亮的地方：明暗倍率。疏密不規則，才看得出在動、往哪邊動；深淺收斂，不搶外輪廓
float roll_tone(vec4 r) {
	float c = 1.;
	if (r.w > 1.5) {
		float j = r_link(r), a = r_hash(floor(j / 3. + .1), floor(r.y + .5));          // 三節一組，相鄰幾組可能一樣，長短不一
		c = a < .30 ? .72 : a > .70 ? 1.26 : 1.;
		c *= .93 + .14 * r_hash(j, 5.);
		if (r.w > 2.5) { float e = abs(fract(r.x) - .5), w = fwidth(r.x); c *= mix(.62, 1., clamp(max((.5 - .07 - e) / max(w, .001) + .5, w * 2. - .4), 0., 1.)); }      // 節與節之間的縫
	} else if (r.w > .5) {
		float far = length(r.xy), q = ns(vec3(r.xy * 1.3 + 7., floor(r.z + .5) * 5.3));           // 糊在輪面上的泥、磨亮的地方：一塊一塊的，輪心不畫
		c = 1. + smoothstep(.2, .32, far) * (q < .40 ? -.24 : q > .60 ? .2 : 0.);
	}
	return mix(1., c, roll.z);
}
