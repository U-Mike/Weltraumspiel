shader_type spatial;
render_mode unshaded, fog_disabled, cull_front;
// Himmel einer Welt mit Atmosphaere: Verlauf vom Horizont nach oben, heller um die Sonne.
#include "res://shader/licht.gdshaderinc"
uniform vec3 horizont : source_color;
uniform vec3 zenit : source_color;
uniform vec3 unten : source_color;
uniform vec3 schein : source_color;
varying mediump vec3 f;
void vertex() {
	vec3 r = normalize(VERTEX);
	f = mix(horizont, zenit, smoothstep(0.02, 0.62, r.y));
	f = mix(f, unten, smoothstep(0.0, -0.25, r.y));
	float s = max(dot(r, sonne), 0.0);
	f += schein * (s * s * s * s * 0.35 + pow(s, 40.0) * 0.6);
}
void fragment() { ALBEDO = f; }
