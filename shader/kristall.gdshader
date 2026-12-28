shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shader/licht.gdshaderinc"
varying mediump vec3 f;
void vertex() {
	float w = spielzeit * 2.0 + INSTANCE_CUSTOM.x * 6.28;
	mat2 d = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w)));
	VERTEX.xz = d * VERTEX.xz;
	vec3 n = NORMAL;
	n.xz = d * n.xz;
	float l = max(dot(n, sonne), 0.0) + 0.35 * max(dot(n, normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz)), 0.0);
	f = vec3(0.10, 0.85, 1.0) * (0.35 + 1.3 * l) + vec3(0.8) * pow(l, 6.0);
}
void fragment() { ALBEDO = f; }
