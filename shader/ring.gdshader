shader_type spatial;
render_mode unshaded, fog_disabled;
// Navigationsring. zustand: 0 spaeter, 1 als Naechstes dran, 2 durchflogen.
#include "res://shader/licht.gdshaderinc"
uniform float zustand = 0.0;
varying mediump vec3 f;
void vertex() {
	float lauf = fract(COLOR.r * 8.0 - spielzeit * 0.9);
	float strich = smoothstep(0.35, 0.55, lauf);
	vec3 dran = mix(vec3(0.02, 0.20, 0.32), vec3(0.25, 1.5, 2.2), strich);
	vec3 spaeter = vec3(0.04, 0.22, 0.34);
	vec3 fertig = vec3(0.10, 0.75, 0.25);
	f = zustand < 0.5 ? spaeter : (zustand < 1.5 ? dran : fertig);
}
void fragment() { ALBEDO = f; }
