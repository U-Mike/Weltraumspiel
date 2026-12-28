shader_type spatial;
render_mode unshaded;
// Erde: Tag, Stadtlichter, Wolken, Meeresglanz und Luftsaum in einem Durchgang.
#include "res://shader/licht.gdshaderinc"

uniform sampler2D tagbild : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D daten : filter_linear_mipmap, repeat_enable; // R Wolken, G Nachtlichter, B Meer
varying vec3 n_welt;
varying vec3 blick;

void vertex() {
	n_welt = mat3(MODEL_MATRIX) * NORMAL;
	blick = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(n_welt);
	vec3 v = normalize(blick);
	float s = dot(n, sonne);
	float tag = smoothstep(-0.06, 0.22, s);
	vec3 land = texture(tagbild, UV).rgb;
	vec3 d = texture(daten, UV).rgb;
	float w = texture(daten, UV + vec2(spielzeit * 0.00012, 0.0)).r;
	float rand = 1.0 - max(dot(n, v), 0.0);
	float glanz = pow(max(dot(n, normalize(sonne + v)), 0.0), 60.0) * d.b * (1.0 - w);
	// Tief stehende Sonne faerbt Wolken und Land rot.
	vec3 licht = mix(vec3(1.25, 0.55, 0.25), vec3(1.3, 1.25, 1.18), smoothstep(0.0, 0.35, s)) * tag * (0.25 + 0.85 * max(s, 0.0));
	vec3 f = mix(land, vec3(0.92), w) * licht + vec3(1.0, 0.85, 0.6) * glanz * 0.55 * tag;
	f += vec3(1.0, 0.62, 0.26) * d.g * d.g * (1.0 - tag) * (1.0 - w * 0.75) * 1.5 + vec3(0.004, 0.007, 0.014);
	vec3 luft = vec3(0.22, 0.48, 1.0) * (0.06 + 0.95 * rand * rand * rand) * smoothstep(-0.18, 0.35, s);
	ALBEDO = f * (1.0 - 0.45 * rand * rand) + luft;
}
