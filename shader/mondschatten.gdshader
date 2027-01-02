shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled;
// Schatten eines Monds auf seinem Planeten. Die Scheibe (Radius 1) wird entlang der Sonne auf die Kugel gelegt.
#include "res://shader/licht.gdshaderinc"
uniform vec3 neben;         // Mitte des Schattens neben der Linie zur Sonne, in Planetenradien
uniform float gross = 0.05; // Radius des Schattens
uniform float kern = 0.6;   // bis hierhin ganz dunkel
uniform float punkt = 0.0;  // winziger Kernschatten in der Mitte
uniform float kraft = 0.9;
varying mediump vec3 p; // Ort in der Scheibe, Deckkraft
void vertex() {
	vec3 q = normalize(cross(sonne, abs(sonne.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 o = neben + (q * VERTEX.x + cross(sonne, q) * VERTEX.y) * gross;
	float l = dot(o, o);
	p = vec3(VERTEX.xy, 1.0 - smoothstep(0.90, 1.0, l));
	VERTEX = (l < 1.0 ? o + sonne * sqrt(1.0 - l) : o / sqrt(l)) * 1.003;
}
void fragment() {
	float d = length(p.xy);
	float dunkel = max(kraft * (1.0 - smoothstep(kern, 1.0, d)), punkt > 0.0 ? 1.0 - smoothstep(punkt * 0.7, punkt, d) : 0.0);
	ALBEDO = vec3(1.0 - dunkel * p.z);
}
