shader_type spatial;
render_mode unshaded, fog_disabled;
// Planet oder Mond aus der Ferne. Alles ausser der Karte wird je Eckpunkt gerechnet.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 dunst : source_color = vec3(0.0); // Farbe des Luftsaums
uniform float hell = 1.5;
uniform float weich = 0.10; // Breite der Daemmerung
uniform float nacht = 0.008; // Resthelligkeit der Nachtseite
uniform vec3 stauchung = vec3(1.0);
uniform vec3 ton = vec3(1.0); // faerbt die Karte um
uniform highp float umlauf = 0.0;
uniform highp float drehung = 0.0;
uniform vec4 finster = vec4(0.0);
uniform float finster_aussen = 1.0;
uniform vec3 finster_licht = vec3(0.0);
varying mediump vec3 licht;
varying mediump vec3 luft;
void vertex() {
	UV = gedreht(UV, umlauf, drehung);
	vec3 n = normalize(mat3(MODEL_MATRIX) * (NORMAL / stauchung));
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float rand = 1.0 - max(dot(n, v), 0.0);
	float s = dot(n, sonne);
	float tag = smoothstep(-weich, 0.85, s);
	licht = ton * vec3(1.04, 1.0, 0.95) * (hell * tag * (1.0 - 0.45 * rand * rand) + nacht) * verfinstern(n, finster, finster_aussen, finster_licht);
	luft = dunst * (0.04 + rand * rand * rand) * smoothstep(-0.2, 0.4, s);
}
void fragment() { ALBEDO = texture(karte, UV).rgb * licht + luft; }
