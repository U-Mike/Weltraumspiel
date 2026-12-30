shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Staub zieht bei hohem Tempo zu Strichen aus und zeigt so die Fahrt.
#include "res://shader/licht.gdshaderinc"
uniform vec3 mitte;
uniform vec3 weg; // so weit ist das Schiff durch den Staub geflogen, im Kreis 0 bis feld
uniform vec3 fahrt; // Bewegung je Bildeindruck
uniform float feld = 70.0;
varying mediump float hell;
void vertex() {
	vec3 rel = mod(MODEL_MATRIX[3].xyz - weg + feld * 0.5, feld) - feld * 0.5;
	vec3 o = mitte + rel;
	vec3 zu = CAMERA_POSITION_WORLD - o;
	float l = length(zu);
	vec3 quer = normalize(cross(fahrt, zu) + vec3(1e-4, 0.0, 0.0));
	float dick = 0.018 + l * 0.0011;
	hell = smoothstep(feld * 0.5, feld * 0.3, length(rel)) * smoothstep(2.0, 7.0, l) * (0.35 + 0.65 * INSTANCE_CUSTOM.x);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + quer * VERTEX.x * dick * 2.0 + (fahrt + normalize(fahrt) * dick * 2.0) * VERTEX.y, 1.0);
}
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.55, 0.68, 0.85) * (1.0 - p.x) * (1.0 - p.y) * hell * 0.8;
}
