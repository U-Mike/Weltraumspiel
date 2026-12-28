shader_type spatial;
render_mode unshaded, fog_disabled;
// Grosser Asteroid als eigener Knoten. So laesst Godot alles weg, was nicht im Blick liegt.
// Drehtempo und Farbton kommen aus der zufaelligen Grundlage des Knotens.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D oberflaeche : filter_linear_mipmap, repeat_enable;
uniform vec3 mitte;
uniform float feld = 300.0;
varying mediump vec3 sonnig;
varying mediump vec3 grund;
varying mediump float s_;

void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	vec3 zufall = MODEL_MATRIX[0].xyz / r;
	float w = spielzeit * zufall.x * 0.55;
	vec3 a = normalize(vec3(0.5, 0.8, 0.33));
	vec3 n = mat3(MODEL_MATRIX) * drehen(NORMAL, a, w) / r;
	vec3 hell;
	vec3 dunkel;
	fels_licht(COLOR.rgb, zufall.yz * 0.5 + 0.5, n, hell, dunkel);
	sonnig = hell;
	grund = dunkel;
	s_ = dot(n, sonne);
	// Am Feldrand auf null schrumpfen, damit nichts aufploppt.
	float sichtbar = smoothstep(feld * 0.5, feld * 0.40, distance(MODEL_MATRIX[3].xyz, mitte));
	VERTEX = drehen(VERTEX, a, w) * sichtbar;
}

void fragment() { ALBEDO = (sonnig * max(s_, 0.0) + grund) * (0.25 + 1.5 * texture(oberflaeche, UV).g); }
