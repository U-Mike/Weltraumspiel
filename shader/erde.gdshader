shader_type spatial;
render_mode unshaded, fog_disabled;
// Erde. Tag, Nacht, Wolken und Glanz stecken fertig in der Karte (werkzeuge/erde_backen.py),
// der Luftsaum wird je Eckpunkt gerechnet. So bleibt je Bildpunkt fast nichts zu tun.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D karte : source_color, filter_linear_mipmap, repeat_enable;
varying mediump vec3 luft;
varying mediump float dunkel;

void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float rand = 1.0 - max(dot(n, v), 0.0);
	luft = vec3(0.22, 0.48, 1.0) * (0.06 + 0.95 * rand * rand * rand) * smoothstep(-0.18, 0.35, dot(n, sonne));
	dunkel = (1.0 - 0.45 * rand * rand) / 0.72;
}

void fragment() { ALBEDO = texture(karte, UV).rgb * dunkel + luft; }
