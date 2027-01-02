shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Polarlicht: ein Ring um den Magnetpol, als Schimmer am Boden (UV2.x = 0) und als Vorhang darueber (1). Nur auf der Nachtseite.
// UV.x = Winkel um den Pol, UV.y = quer ueber den Schimmer oder Hoehe im Vorhang.
#include "res://shader/licht.gdshaderinc"
varying highp float a;
varying mediump vec3 v;
void vertex() {
	a = UV.x * TAU;
	float s = dot(normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz), sonne);
	v = vec3(UV.y, UV2.x, 1.0 - smoothstep(-0.16, 0.04, s));
}
void fragment() {
	highp float t = spielzeit * 0.35;
	mediump float wand = clamp(0.45 + 0.35 * sin(a * 3.0 + t * 0.3 + 2.2 * sin(a * 2.0 - t * 0.2)) + 0.35 * sin(a * 8.0 - t * 0.4), 0.0, 1.0);
	mediump float strahl = 0.66 + 0.20 * sin(a * 160.0 + t * 1.6 + 4.0 * sin(a * 17.0 + t)) + 0.14 * sin(a * 410.0 - t * 2.3);
	mediump float quer = 1.0 - (v.x * 2.0 - 1.0) * (v.x * 2.0 - 1.0);
	mediump float h = v.x;
	mediump vec3 schimmer = vec3(0.07, 0.30, 0.16) * (quer * quer * quer * (0.3 + 0.7 * wand));
	mediump vec3 vorhang = mix(vec3(0.20, 0.80, 0.42), vec3(0.50, 0.12, 0.40), smoothstep(0.12, 0.65, h)) * ((1.0 - h) * (1.0 - h) * wand * strahl);
	ALBEDO = mix(schimmer, vorhang, v.y) * v.z;
}
