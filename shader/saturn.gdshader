shader_type spatial;
render_mode unshaded, fog_disabled;
// Saturn. Die Wolken drehen sich. Tag, Nacht und der Schatten der Ringe stecken in einer zweiten Karte, die stehen bleibt
// (beide aus werkzeuge/saturn_backen.py).
#include "res://shader/licht.gdshaderinc"

uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tag : source_color, filter_linear_mipmap, repeat_enable;
uniform highp float umlauf = 0.0;
uniform highp float drehung = 0.0;
varying mediump float dunkel;
varying mediump vec3 ringschein; // Ringe werfen Licht auf die Nachtseite.
varying mediump vec3 dunst;
varying highp vec2 fest;

void vertex() {
	fest = UV;
	UV = gedreht(UV, umlauf, drehung);
	vec3 eigen = normalize(NORMAL / vec3(1.0, 0.902, 1.0));
	vec3 n = normalize(mat3(MODEL_MATRIX) * (NORMAL / vec3(1.0, 0.902, 1.0)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float rand = 1.0 - max(dot(n, v), 0.0);
	float r2 = rand * rand;
	dunkel = 1.0 - 0.55 * r2;
	ringschein = vec3(0.0477, 0.0502, 0.0571) * clamp(0.5 + eigen.y, 0.0, 1.0);
	dunst = vec3(0.16, 0.15, 0.13) * r2 * r2 * clamp(dot(n, sonne) + 0.1, 0.0, 1.0);
}

void fragment() {
	// Zwei Lichter werden als Lichtmengen zusammengezaehlt, nicht als Bildschirmwerte.
	mediump float t = texture(tag, fest).r;
	mediump vec3 licht = sqrt(vec3(1.346, 1.188, 0.994) * t * t + ringschein);
	ALBEDO = texture(karte, UV).rgb * licht * dunkel + dunst;
}
