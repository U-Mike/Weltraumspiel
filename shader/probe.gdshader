shader_type spatial;
render_mode unshaded, fog_disabled;
// Besonderes Eis: Felsnetz mit pulsierendem Leuchten im Inneren. Fuer Proben, Schwachstellen und Bergegut.
#include "res://shader/licht.gdshaderinc"
uniform vec3 leuchten : source_color = vec3(0.15, 0.9, 1.0);
uniform float staerke = 1.0;
uniform float treffer = 0.0;
varying mediump vec3 f;
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float vorn = max(dot(n, v), 0.0);
	float puls = 0.75 + 0.25 * sin(spielzeit * 5.0);
	f = beleuchten(vec3(0.62, 0.76, 0.86) * COLOR.r * 1.2, n, 0.05) * 0.8
		+ leuchten * (0.18 + 1.1 * vorn * vorn) * puls * staerke + vec3(1.0) * treffer * 0.7;
}
void fragment() { ALBEDO = f; }
