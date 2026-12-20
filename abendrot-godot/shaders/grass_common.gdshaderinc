// 草叢共用：隨風擺動的頂點。顏色版和編號版都用這一份。
#include "common.gdshaderinc"
varying vec3 v_col;
varying vec3 v_wp;
varying float v_h;
void vertex() {
	v_col = COLOR.rgb; v_h = VERTEX.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float s = VERTEX.y * .28 * sin(TIME * 1.7 + w.x * .6 + w.z * .4);
	w.x += s; w.z += s * .5;
	v_wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
