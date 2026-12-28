shader_type spatial;
render_mode unshaded;
// Schiff, Cockpit und Station. Farbe und vorberechnete Schatten stecken in den Eckpunkten.
// Alpha: 0 = matt, 0.5 = glaenzend, 1 = leuchtet selbst.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D oberflaeche : filter_linear_mipmap, repeat_enable;
uniform float glut = 1.0;
uniform float streulicht = 0.02;
uniform float treffer = 0.0;
varying vec3 n_welt;
varying vec3 blick;

void vertex() {
	n_welt = mat3(MODEL_MATRIX) * NORMAL;
	blick = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(n_welt);
	vec3 f = COLOR.rgb * texture(oberflaeche, UV).r * 1.12;
	float glanz = step(0.25, COLOR.a);
	vec3 v = normalize(blick);
	float sp = pow(max(dot(n, normalize(sonne + v)), 0.0), 38.0) * step(0.0, dot(n, sonne));
	float rand = 1.0 - max(dot(n, v), 0.0);
	vec3 aus = beleuchten(f, n, streulicht) + glanz * (vec3(1.0, 0.95, 0.85) * sp * 0.55 + vec3(0.05, 0.09, 0.15) * rand * rand * rand);
	aus = mix(aus, COLOR.rgb * glut * 1.6, step(0.75, COLOR.a));
	ALBEDO = aus + vec3(0.3, 0.7, 1.0) * treffer * (0.15 + rand);
}
