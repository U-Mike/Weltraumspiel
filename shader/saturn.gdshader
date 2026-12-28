shader_type spatial;
render_mode unshaded, fog_disabled;
// Saturn. Licht und Ringschatten stecken fertig in der Karte (werkzeuge/saturn_backen.py),
// hier wird nur der Rand der Scheibe dunkler und bekommt einen Hauch Dunst.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_enable;
varying mediump float dunkel;
varying mediump vec3 dunst;

void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * (NORMAL / vec3(1.0, 0.902, 1.0)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float rand = 1.0 - max(dot(n, v), 0.0);
	float r2 = rand * rand;
	dunkel = (1.0 - 0.55 * r2) / 0.80;
	dunst = vec3(0.16, 0.15, 0.13) * r2 * r2 * clamp(dot(n, sonne) + 0.1, 0.0, 1.0);
}

void fragment() { ALBEDO = texture(karte, UV).rgb * dunkel + dunst; }
