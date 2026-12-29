shader_type spatial;
render_mode unshaded, fog_disabled;
// Schiff, Cockpit und Station. Farbe und vorberechnete Schatten stecken in den Eckpunkten.
// Alpha: 0 = matt, 0.5 = glaenzend, 0.6 = Hauptlack, 0.7 = Zierlack, 1 = leuchtet selbst.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D oberflaeche : filter_linear_mipmap, repeat_enable;
uniform float glut = 1.0;
uniform float streulicht = 0.02;
uniform float treffer = 0.0;
uniform vec3 haupt = vec3(0.66, 0.69, 0.74);
uniform vec3 zier = vec3(0.90, 0.30, 0.04);
varying mediump vec3 sonnig;
varying mediump vec3 grund;
varying mediump vec3 zusatz;
varying mediump float s_;

// Fast alles je Eckpunkt, denn Cockpit und Schiff fuellen einen grossen Teil des Bilds.
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 f = COLOR.rgb * 1.12;
	f *= COLOR.a > 0.55 && COLOR.a < 0.75 ? (COLOR.a < 0.65 ? haupt : zier) : vec3(1.0);
	float matt = 1.0 - step(0.75, COLOR.a);
	float glanz = step(0.25, COLOR.a) * matt;
	float rand = 1.0 - max(dot(n, v), 0.0);
	s_ = dot(n, sonne);
	float sp = pow(max(dot(n, normalize(sonne + v)), 0.0), 38.0) * step(0.0, s_);
	sonnig = f * vec3(1.45, 1.36, 1.24) * matt;
	grund = f * mix(vec3(glut * 1.6), scheinfarbe * max(dot(n, erdschein) * 0.6 + 0.4, 0.0) + streulicht, matt);
	zusatz = glanz * (vec3(1.0, 0.95, 0.85) * sp * 0.55 + vec3(0.05, 0.09, 0.15) * rand * rand * rand)
		+ vec3(0.3, 0.7, 1.0) * treffer * (0.15 + rand);
}

void fragment() { ALBEDO = (sonnig * max(s_, 0.0) + grund) * texture(oberflaeche, UV).r + zusatz; }
