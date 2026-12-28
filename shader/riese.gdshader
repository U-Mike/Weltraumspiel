shader_type spatial;
render_mode unshaded, fog_disabled;
// Grosser Eiskoerper (Eisriese, Mond Daphnis) mit feiner Oberflaeche aus zwei Massstaeben.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D oberflaeche : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe = vec3(0.74, 0.82, 0.90);
uniform float risse = 0.0;  // gluehende Spalten
uniform float muster = 3.0;
varying mediump vec3 sonnig;
varying mediump vec3 grund;
varying mediump float s_;
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 ton = farbe * COLOR.rgb * 1.3;
	sonnig = ton * vec3(1.45, 1.36, 1.24);
	grund = ton * (scheinfarbe * max(dot(n, erdschein) * 0.6 + 0.4, 0.0) + vec3(0.035, 0.045, 0.06));
	s_ = dot(n, sonne);
}
void fragment() {
	float g = texture(oberflaeche, UV * muster).g;
	float k = texture(oberflaeche, UV * muster * 0.31).g;
	vec3 f = (sonnig * max(s_, 0.0) + grund) * (0.25 + 0.9 * g + 0.7 * k);
	ALBEDO = f + vec3(0.10, 0.75, 1.0) * risse * smoothstep(0.40, 0.30, k) * 1.2;
}
