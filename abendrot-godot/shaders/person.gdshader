// 人物（顏色畫面）：固有色、法線從圖集讀，和車子用同一套 px_shade 打光
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "person_common.gdshaderinc"
uniform float hit = 0.0;
uniform float burn = 0.0;
varying vec3 f_col;
varying vec3 f_n;
varying vec3 f_w;

void vertex() {
	vec4 cell, photo;
	v_xy = VERTEX.xy * frame;
	VERTEX = person_vertex(v_xy, MODEL_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE.y, cell, photo);
	v_cell = cell; v_photo = photo;
}

void fragment() {
	vec4 t; float near;
	if (!person_texel(v_xy, v_cell, v_photo.z, t, near)) discard;
	vec3 v = person_shift(VERTEX, near * v_photo.w, PROJECTION_MATRIX);
	DEPTH = person_depth(v, PROJECTION_MATRIX);
	LIGHT_VERTEX = v;
	vec2 n = vec2(floor(t.g / 16.), mod(t.g, 16.)) / 7.5 - 1.;
	f_n = normalize(mat3(MODEL_MATRIX) * photo_axes(v_photo.x, v_photo.y) * vec3(n, sqrt(max(0., 1. - dot(n, n)))));
	f_w = (INV_VIEW_MATRIX * vec4(v, 1.)).xyz;
	vec3 c = texelFetch(atlas, ivec2(int(t.r), int(pal_y)), 0).rgb;
	f_col = mix(c, vec3(dot(c, vec3(.3, .5, .2))) * vec3(.34, .3, .28), burn);
	NORMAL = normalize(mat3(VIEW_MATRIX) * f_n);
	ALBEDO = vec3(1.); ROUGHNESS = 1.; SPECULAR = 0.; METALLIC = 0.;
}

void light() {
	vec3 c = px_shade(f_col, f_n.y, dot(NORMAL, LIGHT), ATTENUATION, f_n, f_w, FRAGCOORD.xy);
	if (hit > 0. && hit > bayer(FRAGCOORD.xy) * .9) c = mix(c, vec3(1., .96, .82), .85);
	DIFFUSE_LIGHT += to_linear(clamp(c, 0., 1.));
}
