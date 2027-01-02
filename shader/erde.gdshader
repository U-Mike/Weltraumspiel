shader_type spatial;
render_mode unshaded, fog_disabled;
// Erde. In der Karte (werkzeuge/erde_backen.py) stecken Land und Meer, in ihrer Deckkraft die Lichter der Staedte.
// Die Wolken liegen in einer eigenen Karte und ziehen langsam nach Osten (zug = Umdrehungen gegenueber dem Boden).
// Tag, Nacht, Glanz und Luftsaum werden je Eckpunkt gerechnet. So bleibt je Bildpunkt fast nichts zu tun.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wolken : filter_linear_mipmap, repeat_enable;
uniform highp float zug = 0.0;
uniform highp float umlauf = 0.0;
uniform highp float drehung = 0.0;
varying vec2 oben;
varying mediump vec3 licht;
varying mediump vec3 luft;
varying mediump vec3 grund;
varying mediump vec3 staedte;
varying mediump vec3 glanz;

void vertex() {
	UV = gedreht(UV, umlauf, drehung);
	oben = vec2(UV.x - zug, UV.y);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float rand = 1.0 - max(dot(n, v), 0.0);
	float dunkel = 1.0 - 0.45 * rand * rand;
	float s = dot(n, sonne);
	float tag = smoothstep(-0.06, 0.22, s);
	luft = vec3(0.22, 0.48, 1.0) * (0.06 + 0.95 * rand * rand * rand) * smoothstep(-0.18, 0.35, s);
	grund = vec3(0.052, 0.085, 0.130) * dunkel; // Ganz schwarz ist die Nacht nie.
	dunkel *= 1.196;
	licht = wie_am_schirm(mix(vec3(1.25, 0.55, 0.25), vec3(1.3, 1.25, 1.18), smoothstep(0.0, 0.35, s)) * (tag * (0.25 + 0.85 * max(s, 0.0)))) * dunkel;
	staedte = wie_am_schirm(vec3(1.5, 0.93, 0.39) * (1.0 - tag)) * dunkel;
	glanz = vec3(0.76, 0.71, 0.60) * (pow(max(dot(n, normalize(sonne + v)), 0.0), 30.0) * tag * 0.8);
}

void fragment() {
	mediump vec4 k = texture(karte, UV);
	// Nur das Meer ist viel blauer als rot.
	float meer = clamp((k.b - k.r * 1.3) * 12.0 - 0.25, 0.0, 1.0);
	mediump float w = texture(wolken, oben).r;
	ALBEDO = max(max(mix(k.rgb * licht + glanz * meer, licht * 0.963, w), staedte * (k.a * (1.0 - 0.6 * w))), grund * (0.8 + 0.9 * w)) + luft; // Im Mondlicht schimmern die Wolken.
}
