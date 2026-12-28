shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Splitter: fliegen vom Startort in Richtung INSTANCE_CUSTOM.yzw und schrumpfen. x = Startzeit.
#include "res://shader/licht.gdshaderinc"
varying mediump vec3 n_welt;
varying mediump float heiss;
void vertex() {
	float t = spielzeit - INSTANCE_CUSTOM.x;
	float g = length(MODEL_MATRIX[0].xyz) * clamp(1.0 - t / 1.5, 0.0, 1.0) * step(0.0, t);
	vec3 a = normalize(INSTANCE_CUSTOM.yzw + vec3(0.01, 0.0, 0.0));
	a = normalize(vec3(a.y, a.z, -a.x));
	float s = sin(t * 7.0);
	float c = cos(t * 7.0);
	vec3 p = VERTEX * c + cross(a, VERTEX) * s + a * dot(a, VERTEX) * (1.0 - c);
	n_welt = NORMAL * c + cross(a, NORMAL) * s + a * dot(a, NORMAL) * (1.0 - c);
	heiss = clamp(1.0 - t * 2.2, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + INSTANCE_CUSTOM.yzw * t + p * g, 1.0);
}
void fragment() {
	ALBEDO = beleuchten(stein_a * COLOR.rgb, normalize(n_welt), 0.02) + vec3(1.6, 0.55, 0.12) * heiss * heiss;
}
